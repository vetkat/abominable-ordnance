"""tools/publish_mod.sh uploads the built zip to the mod portal. The tests
run it with a fake curl, so nothing leaves the machine."""
import json
import os
import pathlib
import stat
import subprocess

import yaml

ROOT = pathlib.Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "tools/publish_mod.sh"
INFO = json.loads((ROOT / "info.json").read_text(encoding="utf-8"))
ZIP_NAME = f"{INFO['name']}_{INFO['version']}.zip"
URL = "https://direct.mods-data.factorio.com/upload/mod/abc?token=xyz"

FAKE_CURL = """#!/bin/sh
# Logs the arguments and the standard input of each call on one line,
# then answers by the URL, the last argument.
stdin=
case " $* " in *" @- "*) stdin=$(cat) ;; esac
printf '%s | stdin=%s\\n' "$*" "$stdin" >> "$CURL_LOG"
for last; do :; done
case "$last" in
  *init_upload) printf '%s' "$INIT_ANSWER"; exit "${INIT_EXIT:-0}" ;;
  *) printf '%s' "$UPLOAD_ANSWER"; exit "${UPLOAD_EXIT:-0}" ;;
esac
"""


def zip_file(tmp_path, name=ZIP_NAME):
    """A zip in a build folder, with the name that info.json gives."""
    build = tmp_path / "build"
    build.mkdir(exist_ok=True)
    path = build / name
    path.write_bytes(b"zip")
    return str(path)


def run(tmp_path, args, key="the-key", init=None, upload='{"success": true}', **extra):
    fake = tmp_path / "bin"
    fake.mkdir(exist_ok=True)
    curl = fake / "curl"
    curl.write_text(FAKE_CURL, encoding="utf-8")
    curl.chmod(curl.stat().st_mode | stat.S_IEXEC)
    log = tmp_path / "curl.log"
    if log.exists():
        log.unlink()
    env = {
        "PATH": f"{fake}:{os.environ['PATH']}", "CURL_LOG": str(log),
        "INIT_ANSWER": init if init is not None else json.dumps({"upload_url": URL}),
        "UPLOAD_ANSWER": upload, "FACTORIO_API_KEY": key, **extra,
    }
    done = subprocess.run(["sh", str(SCRIPT), *args], cwd=ROOT, env=env,
                          capture_output=True, text=True)
    calls = log.read_text(encoding="utf-8").splitlines() if log.exists() else []
    return done, calls


def said(done):
    return done.stdout + done.stderr


def test_a_release_goes_to_the_upload_url_without_the_key(tmp_path):
    path = zip_file(tmp_path)
    done, calls = run(tmp_path, [path])
    assert done.returncode == 0, done.stderr
    assert len(calls) == 2
    init, upload = calls
    args, stdin = init.split(" | stdin=")
    # The key goes to curl on standard input, so no process list shows it.
    assert stdin == "Authorization: Bearer the-key"
    assert "the-key" not in args
    assert f"mod={INFO['name']}" in args
    assert args.endswith("https://mods.factorio.com/api/v2/mods/releases/init_upload")
    # The one-time URL is the only credential of the second call.
    assert "the-key" not in upload and "Authorization" not in upload
    assert upload.split(" | stdin=")[0].endswith(URL)
    assert f'file=@"{path}"' in upload
    assert "--globoff" in upload and "--proto =https" in upload
    assert "the-key" not in said(done)
    assert "token" not in said(done) and "direct.mods-data" not in said(done)


def test_a_check_asks_for_an_upload_url_and_uploads_nothing(tmp_path):
    done, calls = run(tmp_path, ["--check"])
    assert done.returncode == 0, done.stderr
    assert len(calls) == 1 and "init_upload | stdin=" in calls[0]
    assert "token" not in said(done) and "direct.mods-data" not in said(done)


def test_a_check_fails_for_a_rejected_key(tmp_path):
    done, calls = run(tmp_path, ["--check"], init='{"error": "InvalidApiKey"}')
    assert done.returncode != 0
    assert len(calls) == 1
    assert "ModPortal: Upload Mods" in done.stderr


def test_a_failed_init_stops_before_the_upload(tmp_path):
    for init, extra in [('{"error": "InvalidApiKey"}', {}), ("", {}),
                        (json.dumps({"upload_url": URL}), {"INIT_EXIT": "7"})]:
        done, calls = run(tmp_path, [zip_file(tmp_path)], init=init, **extra)
        assert done.returncode != 0, init
        assert len(calls) == 1, init


def test_a_refused_or_broken_upload_fails_the_run(tmp_path):
    done, calls = run(tmp_path, [zip_file(tmp_path)],
                      upload='{"error": "InvalidModRelease", "message": "exists"}')
    assert done.returncode != 0 and len(calls) == 2
    assert "InvalidModRelease" in done.stderr
    done, calls = run(tmp_path, [zip_file(tmp_path)], upload="", UPLOAD_EXIT="28")
    assert done.returncode != 0 and len(calls) == 2


def test_a_zip_of_another_version_is_refused_before_any_call(tmp_path):
    done, calls = run(tmp_path, [zip_file(tmp_path, f"{INFO['name']}_0.0.1.zip")])
    assert done.returncode == 2
    assert calls == []
    assert ZIP_NAME in done.stderr


def test_a_missing_zip_is_refused_before_any_call(tmp_path):
    done, calls = run(tmp_path, [str(tmp_path / "build" / ZIP_NAME)])
    assert done.returncode == 2 and calls == []
    assert "no such file" in done.stderr


def test_no_key_and_a_wrong_argument_count_stop_before_any_call(tmp_path):
    path = zip_file(tmp_path)
    done, calls = run(tmp_path, [path], key="")
    assert done.returncode == 2 and calls == []
    assert "FACTORIO_API_KEY is not set" in done.stderr
    for args in ([], [path, path]):
        done, calls = run(tmp_path, args)
        assert done.returncode == 2 and calls == [], args
        assert "usage" in done.stderr


WORKFLOW = ROOT / ".github/workflows/release.yml"
KEY_ENV = {"FACTORIO_API_KEY": "${{ secrets.FACTORIO_API_KEY }}"}


def release():
    return yaml.safe_load(WORKFLOW.read_text(encoding="utf-8"))


def test_a_tag_uploads_to_the_portal_after_the_github_release():
    job = release()["jobs"]["publish"]
    assert job["needs"] == "release"
    # A manual run never uploads: nobody can withdraw a portal release.
    assert job["if"] == "github.event_name == 'push'"
    assert job["environment"] == "mod-portal"
    steps = job["steps"]
    assert steps[0]["with"]["persist-credentials"] is False
    assert steps[-1]["env"] == KEY_ENV
    assert steps[-1]["run"] == "sh tools/publish_mod.sh build/*.zip"


def test_a_manual_run_can_check_the_key_and_publishes_nothing():
    wf = release()
    modes = wf[True]["workflow_dispatch"]["inputs"]["mode"]
    assert modes["options"] == ["dry-run", "check-credentials"]
    assert modes["default"] == "dry-run"
    job = wf["jobs"]["credentials"]
    assert job["if"] == "inputs.mode == 'check-credentials'"
    assert job["environment"] == "mod-portal"
    assert job["steps"][-1]["env"] == KEY_ENV
    assert job["steps"][-1]["run"] == "sh tools/publish_mod.sh --check"
    # The checks and the build run for a tag and a dry run only.
    assert wf["jobs"]["checks"]["if"] == "github.event_name == 'push' || inputs.mode == 'dry-run'"


def test_only_the_two_portal_steps_see_the_key():
    wf = release()
    assert "env" not in wf
    for name, job in wf["jobs"].items():
        assert "secrets" not in job, name
        if name not in ("publish", "credentials"):
            assert "environment" not in job, name
    # The key appears twice in the file: once in each portal step.
    assert WORKFLOW.read_text(encoding="utf-8").count("secrets.") == 2


def test_a_second_run_keeps_the_github_release_and_goes_on():
    # "Re-run all jobs" after a failed upload must reach the upload again.
    step = release()["jobs"]["release"]["steps"][-1]
    assert step["run"].startswith('gh release view "$GITHUB_REF_NAME"')
    assert "|| gh release create" in step["run"]


def test_the_wiki_waits_for_the_portal_upload():
    # The wiki describes a version only when players can get it.
    assert release()["jobs"]["wiki"]["needs"] == ["release", "publish"]
