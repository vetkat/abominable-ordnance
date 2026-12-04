"""Static checks on the workflows and the Makefile, for rules that only fail on GitHub."""
import os
import pathlib
import re
import subprocess

import yaml

from tools import pr_checks

ROOT = pathlib.Path(__file__).resolve().parents[2]


def read(name):
    return (ROOT / ".github/workflows" / name).read_text(encoding="utf-8")


def makefile():
    return (ROOT / "Makefile").read_text(encoding="utf-8")


def test_make_fast_leaves_out_the_gate_tests():
    text = makefile()
    assert 'python3 -m pytest -n auto -m "not gates"' in text
    assert "python3 -m pytest -m gates" in text
    recipe = re.search(r"\ncheck:\n(?:\t.*\n)+", text)
    assert recipe and "\t$(MAKE) --no-print-directory gates\n" in recipe.group(0)


def test_lua_and_gates_depend_on_the_api_folder():
    text = makefile()
    assert "\nlua-types: $(API)/stamp\n" in text
    assert "\ngates: $(API)/stamp\n" in text


def test_each_outside_action_is_pinned_to_a_commit():
    # A tag can move to other code. A full commit SHA cannot. The comment
    # after the SHA gives the version, and Dependabot updates both.
    pinned = re.compile(r"[\w.-]+/[\w./-]+@[0-9a-f]{40} # v\d+\.\d+\.\d+")
    actions = [
        (path.name, action)
        for path in sorted((ROOT / ".github").rglob("*.y*ml"))
        for line in path.read_text(encoding="utf-8").splitlines()
        for _, found, action in [line.partition("uses: ")]
        if found and not action.startswith("./")
    ]
    assert actions
    for name, action in actions:
        assert pinned.fullmatch(action), f"{name}: {action}"


def test_dependabot_waits_a_week_and_opens_one_pr():
    (update,) = yaml.safe_load(
        (ROOT / ".github/dependabot.yml").read_text(encoding="utf-8"))["updates"]
    assert update["package-ecosystem"] == "github-actions"
    assert update["cooldown"] == {"default-days": 7}
    assert update["groups"] == {"actions": {"patterns": ["*"]}}


def test_check_uses_no_secrets():
    assert "secrets." not in read("check.yml")


def test_pr_checks_run_again_when_title_or_labels_change():
    assert ("types: [opened, synchronize, reopened, edited, labeled, unlabeled]"
            in read("check.yml"))


def test_all_checks_needs_every_job():
    text = read("check.yml")
    assert "needs: [text, lua, tools, ingame, pr]" in text


def test_each_gate_job_calls_its_make_target():
    text = read("check.yml")
    for target in ["make text", "make lua", "make tools", "make ingame"]:
        assert target in text


def test_lua_job_installs_luals_and_runs_the_gate_tests():
    text = read("check.yml")
    lua_job = text[text.index("\n  lua:\n"):text.index("\n  tools:\n")]
    assert "lua-language-server-3.19.2-linux-x64.tar.gz" in lua_job
    assert "sha256sum -c" in lua_job
    assert "path: .factorio-api" in lua_job
    assert "touch .factorio-api/stamp" in lua_job
    assert "run: npm ci" in lua_job
    # Ubuntu's own Python refuses pip install, so the job sets up Python.
    assert "uses: actions/setup-python@" in lua_job
    assert "make gates" in lua_job
    # The git hook runs the unit tests without coverage, so this job is
    # where the coverage floor holds.
    assert "\n      - run: make coverage\n" in lua_job


def test_check_can_be_called_by_the_release():
    assert "workflow_call:" in read("check.yml")
def test_release_calls_check():
    assert "uses: ./.github/workflows/check.yml" in read("release.yml")


def test_release_checks_that_the_tag_is_on_main():
    assert "merge-base --is-ancestor" in read("release.yml")


def test_weekly_checks_links_only():
    text = read("weekly.yml")
    assert "links:" in text and "schedule:" in text
    assert "factorio_version" not in text and "factorio-version:" not in text


def version_jobs():
    data = yaml.safe_load(read("factorio-version.yml"))
    return data, data["jobs"]


def step_runs(job):
    return "\n".join(step.get("run", "") for step in job["steps"])


def test_factorio_version_runs_daily_and_moves_the_pin():
    data, jobs = version_jobs()
    assert data[True]["schedule"] == [{"cron": "17 6 * * *"}]
    runs = step_runs(jobs["bump"])
    assert "python3 -m tools.factorio_version" in runs
    assert 'gh pr merge "$pr" --auto --squash' in runs


def test_only_the_keepalive_job_can_enable_workflows():
    data, jobs = version_jobs()
    assert "permissions" not in data or data["permissions"] == {}
    assert jobs["keepalive"]["permissions"] == {"actions": "write"}
    assert jobs["bump"]["permissions"] == {"contents": "read"}
    runs = step_runs(jobs["keepalive"])
    assert "for file in factorio-version.yml weekly.yml; do" in runs
    assert "actions/workflows/$file/enable" in runs


def test_the_app_token_is_made_only_for_a_new_version_and_never_stored():
    _, jobs = version_jobs()
    steps = jobs["bump"]["steps"]
    checkout = next(s for s in steps if s.get("uses", "").startswith("actions/checkout"))
    assert checkout["with"]["persist-credentials"] is False
    app = next(s for s in steps if s.get("uses", "").startswith("actions/create-github-app-token"))
    assert app["if"] == "steps.pin.outputs.version"
    # v2 has no client-id, and v3 deprecates app-id.
    assert re.search(r"create-github-app-token@[0-9a-f]{40} # v3\.",
                     read("factorio-version.yml"))
    assert app["with"]["client-id"] == "${{ vars.AO_BOT_CLIENT_ID }}"
    assert "app-id" not in app["with"]
    assert app["with"]["permission-contents"] == "write"
    assert app["with"]["permission-pull-requests"] == "write"
    pr = steps[-1]
    assert pr["if"] == "steps.pin.outputs.version"
    assert pr["env"]["GH_TOKEN"] == "${{ steps.app.outputs.token }}"


def test_untrusted_values_reach_the_shell_through_env_only():
    _, jobs = version_jobs()
    for job in jobs.values():
        for step in job["steps"]:
            assert "${{" not in step.get("run", ""), step


def test_the_bot_pr_reuses_one_branch_from_this_repository():
    runs = step_runs(version_jobs()[1]["bump"])
    assert 'branch="ci/factorio-version"' in runs
    assert 'git push --force origin "$branch"' in runs
    assert "isCrossRepository" in runs


def test_the_bot_pr_body_passes_the_pr_check():
    runs = step_runs(version_jobs()[1]["bump"])
    body = runs[runs.index("<<BODY"):runs.index("\nBODY")]
    assert pr_checks.review_problems(body, [], "ao-bot[bot]") == []
    assert pr_checks.title_problems("ci: test Factorio 2.1.25") == []


def test_push_runs_check_on_main_only():
    # A push run on a PR branch would report a second all-checks that
    # skips the pr job, and could hide a failing PR check.
    assert 'push:\n    branches: [main]\n' in read("check.yml")


def test_check_cancels_a_pr_run_only_for_a_new_commit():
    # A label or description change keeps the commit. If it cancelled the
    # running check, that run's all-checks would fail on the commit that
    # still counts, and GitHub kept such a PR blocked after the checks
    # passed (PR #67). A new push moves to a new commit, where the old
    # run's result no longer counts, so only a push cancels.
    concurrency = yaml.safe_load(read("check.yml"))["concurrency"]
    assert concurrency["group"] == "${{ github.workflow }}-${{ github.event_name }}-${{ github.ref }}"
    assert concurrency["cancel-in-progress"] == (
        "${{ github.event_name == 'pull_request' && github.event.action == 'synchronize' }}")


def test_a_red_bot_pr_fails_the_daily_run_after_the_retest():
    runs = step_runs(version_jobs()[1]["bump"])
    assert "| python3 -m tools.pr_status" in runs
    # The branch is pushed again first, so a fix on main gets a new test.
    assert runs.index("tools.pr_status") < runs.index("git push --force")
    assert runs.rstrip().endswith('[ "$red" = 0 ]')


def test_a_red_bot_pr_mentions_the_owner_once_per_version():
    runs = step_runs(version_jobs()[1]["bump"])
    assert version_jobs()[1]["bump"]["steps"][-1]["run"].startswith("set -o pipefail")
    assert 'marker="<!-- factorio-version red $VERSION -->"' in runs
    assert '@$GITHUB_REPOSITORY_OWNER' in runs
    assert 'grep -qF "$marker"' in runs


def test_the_portal_script_sends_the_long_description():
    script = (ROOT / "tools/portal_details.sh").read_text(encoding="utf-8")
    assert '-F "description=<mod-description-long.md"' in script
    # Text from info.json is sent as a plain string, never read as a file.
    assert '--form-string "summary=$SUMMARY"' in script
    assert "python3 -m tools.portal" in script


def test_the_portal_script_stops_without_a_key():
    done = subprocess.run(["sh", "tools/portal_details.sh"], cwd=ROOT, capture_output=True,
                          text=True, env={"PATH": os.environ["PATH"]})
    assert done.returncode == 2
    assert "FACTORIO_API_KEY is not set" in done.stderr


def send_step():
    steps = yaml.safe_load(read("description.yml"))["jobs"]["description"]["steps"]
    return next(step for step in steps if step.get("name") == "Send the description")


def test_a_change_to_the_description_on_main_reaches_the_portal():
    workflow = yaml.safe_load(read("description.yml"))
    triggers = workflow[True]  # PyYAML reads the key "on" as True.
    assert triggers["push"] == {"branches": ["main"], "paths": ["mod-description-long.md"]}
    assert "workflow_dispatch" in triggers
    assert workflow["permissions"] == {"contents": "read"}
    assert workflow["jobs"]["description"]["environment"] == "mod-portal"
    assert send_step()["env"] == {
        "FACTORIO_API_KEY": "${{ secrets.FACTORIO_API_KEY }}",
        "MOD_ON_PORTAL": "${{ vars.MOD_ON_PORTAL }}",
    }


def run_send_step(tmp_path, key):
    # The step runs in an empty folder, so a call to the script fails with
    # "no such file", which proves that the step made the call.
    env = {"PATH": os.environ["PATH"], "FACTORIO_API_KEY": key}
    return subprocess.run(["sh", "-c", send_step()["run"]], cwd=tmp_path,
                          capture_output=True, text=True, env=env)


def test_the_description_waits_for_the_key(tmp_path):
    # Until the environment has the key, a merged text edit must not fail
    # the push run on main.
    done = run_send_step(tmp_path, "")
    assert done.returncode == 0
    assert "::notice::" in done.stdout


def test_the_description_is_sent_once_there_is_a_key(tmp_path):
    done = run_send_step(tmp_path, "a-key")
    assert done.returncode != 0
    assert "portal_details.sh" in done.stderr


def download_steps():
    """Each workflow step that runs curl, as (workflow, step name, script)."""
    found = []
    for path in sorted((ROOT / ".github/workflows").glob("*.yml")):
        jobs = yaml.safe_load(path.read_text(encoding="utf-8"))["jobs"]
        for job in jobs.values():
            for step in job.get("steps", []):
                if "curl " in step.get("run", ""):
                    found.append((path.name, step.get("name"), step["run"]))
    return found


def test_each_curl_in_a_workflow_step_tries_again_and_checks_the_file():
    # GitHub's release downloads failed twice in two days with HTTP 618,
    # and each time a rerun passed. curl now tries again by itself, five
    # times in about 30 seconds. It writes a file and never a pipe: a
    # second try into a pipe would send the start of the file twice. The
    # checksum catches a wrong file.
    steps = download_steps()
    assert {(w, n) for w, n, _ in steps} == {
        ("check.yml", "Install lychee"), ("check.yml", "Install lua-language-server"),
        ("weekly.yml", "Install lychee")}
    for workflow, name, script in steps:
        lines = [line.strip() for line in script.splitlines()]
        curls = [i for i, line in enumerate(lines) if "curl " in line]
        assert len(curls) == 1, (workflow, name)
        curl = lines[curls[0]]
        assert "--retry 5 --retry-all-errors" in curl, (workflow, name)
        assert " -o " in curl and "|" not in curl and not curl.endswith("\\"), (workflow, name)
        # The check comes straight after the download, before any use.
        assert re.fullmatch(r'echo "[0-9a-f]{64}  \S+" \| sha256sum -c',
                            lines[curls[0] + 1]), (workflow, name)


def test_both_workflows_install_the_same_lychee():
    [check] = [s for w, n, s in download_steps() if (w, n) == ("check.yml", "Install lychee")]
    [weekly] = [s for w, n, s in download_steps() if (w, n) == ("weekly.yml", "Install lychee")]
    assert check == weekly


def test_the_tools_job_installs_pytest_xdist():
    # make tools runs pytest with -n, which pytest-xdist provides.
    steps = yaml.safe_load(read("check.yml"))["jobs"]["tools"]["steps"]
    assert {"run": "pip install pytest pytest-xdist pyyaml"} in steps
