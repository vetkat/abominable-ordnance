"""Each third-party gate fails on a planted mistake.

These tests run the real tools with this repository's settings. A test
skips when its tool is not installed, so CI's tools job skips most of
them. CI runs the gates themselves in the text and lua jobs.

The tests with the marker gates do not skip. make gates runs them after
it builds the API folder, and CI's lua job runs make gates.
"""
import json
import os
import pathlib
import re
import shutil
import subprocess

import pytest

ROOT = pathlib.Path(__file__).resolve().parents[2]
CSPELL = ROOT / "node_modules/.bin/cspell"
CONFIG = ROOT / "cspell.json"


def need(tool):
    return pytest.mark.skipif(shutil.which(tool) is None, reason=f"{tool} is not installed")


needs_cspell = pytest.mark.skipif(not CSPELL.exists(), reason="run npm ci first")


@needs_cspell
def test_cspell_flags_an_american_spelling():
    from tools import text_check
    found = text_check.spelling(CSPELL, CONFIG, {"bad.md": "The color is red.\n"})
    assert [(f.path, f.line, f.excerpt) for f in found] == [("bad.md", 1, "color")]


@needs_cspell
def test_cspell_accepts_the_british_spelling():
    from tools import text_check
    assert text_check.spelling(CSPELL, CONFIG, {"good.md": "The colour is red.\n"}) == []


def run(args, cwd=ROOT):
    return subprocess.run(args, cwd=cwd, capture_output=True, text=True)


@need("mdl")
def test_mdl_fails_on_a_heading_without_a_space(tmp_path):
    bad = tmp_path / "bad.md"
    bad.write_text("#Heading\n")
    result = run(["mdl", str(bad)])
    assert result.returncode != 0 and "MD018" in result.stdout


@need("luacheck")
def test_luacheck_fails_on_a_new_global(tmp_path):
    bad = tmp_path / "bad.lua"
    bad.write_text("larvae = 1\n")
    result = run(["luacheck", "--config", str(ROOT / ".luacheckrc"), str(bad)])
    assert result.returncode != 0


@need("lychee")
def test_lychee_fails_on_a_missing_local_file(tmp_path):
    bad = tmp_path / "bad.md"
    bad.write_text("[gone](missing.md)\n")
    result = run(["lychee", "--offline", "--no-progress", str(bad)])
    assert result.returncode != 0


@need("lychee")
def test_lychee_passes_a_good_local_link(tmp_path):
    (tmp_path / "there.md").write_text("# There\n")
    good = tmp_path / "good.md"
    good.write_text("[there](there.md)\n")
    assert run(["lychee", "--offline", "--no-progress", str(good)]).returncode == 0


def test_missing_cspell_says_what_to_do(tmp_path):
    from tools import text_check
    assert text_check.missing_tools(tmp_path) == [
        "cspell is missing: run `npm ci`, then try again"]
    assert text_check.missing_tools(ROOT) == [] or not CSPELL.exists()


STYLUA = ROOT / "node_modules/.bin/stylua"
FOUR_SPACES = "if ready then\n    return 1\nend\n"
TWO_SPACES = "if ready then\n  return 1\nend\n"


def stylua_check(tmp_path, source):
    assert STYLUA.exists(), "StyLua is missing: run `npm ci`, then try again"
    path = tmp_path / "sample.lua"
    path.write_text(source, encoding="utf-8")
    return run([str(STYLUA), "--config-path", str(ROOT / "stylua.toml"),
                "--check", str(path)])


@pytest.mark.gates
def test_stylua_fails_on_four_space_indents(tmp_path):
    assert stylua_check(tmp_path, FOUR_SPACES).returncode != 0


@pytest.mark.gates
def test_stylua_passes_two_space_indents(tmp_path):
    # StyLua's default indent is a tab. This passes only when StyLua reads
    # the repository's stylua.toml.
    result = stylua_check(tmp_path, TWO_SPACES)
    assert result.returncode == 0, result.stdout + result.stderr


LIBRARY = ROOT / ".factorio-api/factorio"


BAD_EVENT = "script.on_event(defines.events.on_entity_dyed, function() end)\n"


def luals_check(tmp_path, files):
    """Run the LuaLS gate of make lua in a new folder with these files."""
    from tools import luals_config
    luals = shutil.which("lua-language-server")
    assert luals, "lua-language-server is missing: see README.md"
    assert LIBRARY.exists(), "the API folder is missing: run make gates"
    work = tmp_path / "work"
    work.mkdir()
    config = json.loads((ROOT / ".luarc.json").read_text(encoding="utf-8"))
    config["runtime.plugin"] = str(LIBRARY / "plugin.lua")
    config["workspace.library"] = [str(LIBRARY / "library")]
    (work / ".luarc.json").write_text(json.dumps(config), encoding="utf-8")
    assert luals_config.main([str(work / ".luarc.json"), str(work / "check.json")]) == 0
    for name, text in files.items():
        (work / name).parent.mkdir(parents=True, exist_ok=True)
        (work / name).write_text(text, encoding="utf-8")
    return run([luals, "--check", ".", "--checklevel=Warning", "--configpath",
                "check.json", "--logpath", str(tmp_path / "log")], cwd=work)


@pytest.mark.gates
def test_luals_fails_on_an_unknown_event(tmp_path):
    result = luals_check(tmp_path, {"control.lua": BAD_EVENT})
    assert result.returncode == 1
    assert "undefined-field" in result.stdout + result.stderr


@pytest.mark.gates
def test_luals_passes_a_known_event(tmp_path):
    result = luals_check(tmp_path, {"control.lua": BAD_EVENT.replace("dyed", "died")})
    assert result.returncode == 0, result.stdout + result.stderr


@pytest.mark.gates
def test_luals_skips_a_problem_in_a_spec(tmp_path):
    # .luarc.json reads spec/ for the editor. The gate must not, because
    # LuaLS has no types for the busted assertions.
    result = luals_check(tmp_path, {"control.lua": "return 1\n",
                                    "spec/bad_spec.lua": BAD_EVENT})
    assert result.returncode == 0, result.stdout + result.stderr


@pytest.mark.gates
def test_luals_still_fails_on_the_mod_next_to_a_bad_spec(tmp_path):
    result = luals_check(tmp_path, {"control.lua": BAD_EVENT,
                                    "spec/bad_spec.lua": BAD_EVENT})
    assert result.returncode == 1
    output = result.stdout + result.stderr
    assert "control.lua" in output and "bad_spec.lua" not in output


def planned(target):
    """The commands that a Make target runs, with those of the targets it
    calls. CI's tools job has no busted, so the plan names one. make
    tools runs this test, and its flags must not reach this make: they
    add lines to the plan. CI's tools job has no API folder either, so
    -o keeps the commands that build it out of the plan."""
    return subprocess.run(["make", "--no-print-directory", "-n", "-o", ".factorio-api/stamp",
                           "BUSTED=busted", target],
                          cwd=ROOT, env=PLAIN_MAKE_ENV, capture_output=True, text=True,
                          check=True).stdout.splitlines()


def test_make_lua_checks_with_the_gate_settings():
    lines = planned("lua")
    write = "python3 -m tools.luals_config .luarc.json build/luarc.check.json"
    check = [line for line in lines if line.startswith("lua-language-server ")]
    assert len(check) == 1, lines
    assert "--configpath build/luarc.check.json" in check[0]
    assert write in lines and lines.index(write) < lines.index(check[0])


def test_styluaignore_lists_every_luacheck_exclusion():
    luacheck = (ROOT / ".luacheckrc").read_text(encoding="utf-8")
    block = re.search(r"exclude_files = \{(.*?)\}", luacheck, re.S).group(1)
    excluded = {p[:-2] for p in re.findall(r'"([^"]+)"', block)}
    ignored = set((ROOT / ".styluaignore").read_text(encoding="utf-8").split())
    assert excluded == ignored


# A hook exports GIT_DIR and GIT_INDEX_FILE, and they would point the git
# calls below at the repository being committed.
NO_GIT_ENV = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
# For a make that must not get the flags or the job slots of a make that
# runs these tests.
PLAIN_MAKE_ENV = {k: v for k, v in NO_GIT_ENV.items()
                  if k not in ("MAKEFLAGS", "MFLAGS", "MAKELEVEL")}
BAD_LUA = "stray_global = 1\nlocal t = {\n        1,\n}\nreturn t\n"


def lua_checks(tmp_path, files, tracked, target="lua", count=2):
    """Run the luacheck and StyLua commands of a Make target in a new
    repository with these files, of which git tracks only some."""
    work = tmp_path / "repo"
    work.mkdir()
    for name in ("Makefile", ".luacheckrc", "stylua.toml", ".styluaignore"):
        shutil.copy(ROOT / name, work / name)
    (work / ".factorio-version").write_text("2.1.24\n", encoding="utf-8")
    (work / "package-lock.json").write_text("{}\n", encoding="utf-8")
    (work / "node_modules").symlink_to(ROOT / "node_modules")
    for name, text in files.items():
        (work / name).parent.mkdir(parents=True, exist_ok=True)
        (work / name).write_text(text, encoding="utf-8")
    subprocess.run(["git", "init", "-q"], cwd=work, env=NO_GIT_ENV, check=True)
    subprocess.run(["git", "add", "--", *tracked], cwd=work, env=NO_GIT_ENV, check=True)
    planned = subprocess.run(["make", "-n", target], cwd=work, env=NO_GIT_ENV,
                             capture_output=True, text=True, check=True).stdout
    commands = [line for line in planned.splitlines()
                if line.startswith(("luacheck ", "node_modules/.bin/stylua "))]
    assert len(commands) == count, planned
    return [subprocess.run(c, shell=True, cwd=work, env=NO_GIT_ENV,
                           capture_output=True, text=True) for c in commands]


@pytest.mark.gates
def test_the_lua_checks_skip_a_file_that_git_does_not_track(tmp_path):
    # A folder of scratch files in the working tree once blocked every
    # commit, because luacheck read its Lua files.
    files = {"core/good.lua": "return 1\n", "scratch/bad.lua": BAD_LUA}
    for result in lua_checks(tmp_path, files, tracked=["core/good.lua"]):
        assert result.returncode == 0, result.stdout + result.stderr


@pytest.mark.gates
def test_the_lua_checks_still_fail_on_a_tracked_file(tmp_path):
    files = {"core/good.lua": "return 1\n", "core/bad.lua": BAD_LUA}
    luacheck, stylua = lua_checks(tmp_path, files, tracked=list(files))
    assert luacheck.returncode != 0 and "stray_global" in luacheck.stdout
    assert stylua.returncode != 0 and "core/bad.lua" in stylua.stdout + stylua.stderr


@pytest.mark.gates
def test_the_lua_checks_keep_the_exclusions_for_tracked_files(tmp_path):
    # The fixtures are tracked and wrong on purpose. A file named on the
    # command line must still obey .luacheckrc and .styluaignore.
    files = {"core/good.lua": "return 1\n", "spec/fixtures/bad.lua": BAD_LUA}
    for result in lua_checks(tmp_path, files, tracked=list(files)):
        assert result.returncode == 0, result.stdout + result.stderr


@pytest.mark.gates
def test_make_format_rewrites_only_tracked_files_outside_the_exclusions(tmp_path):
    files = {"core/bad.lua": BAD_LUA, "scratch/bad.lua": BAD_LUA,
             "spec/fixtures/bad.lua": BAD_LUA}
    [stylua] = lua_checks(tmp_path, files, target="format", count=1,
                          tracked=["core/bad.lua", "spec/fixtures/bad.lua"])
    assert stylua.returncode == 0, stylua.stdout + stylua.stderr
    after = {name: (tmp_path / "repo" / name).read_text(encoding="utf-8") for name in files}
    assert after["core/bad.lua"] != BAD_LUA
    assert after["scratch/bad.lua"] == after["spec/fixtures/bad.lua"] == BAD_LUA


COVERAGE = ["luacov", "python3 -m tools.coverage_floor build/luacov.report.out"]


def test_the_commit_gate_runs_the_unit_tests_without_coverage():
    # The line hook of luacov makes the unit tests about 25 times slower.
    lines = planned("fast")
    busted = [line for line in lines if "busted" in line]
    assert len(busted) == 1 and "--coverage" not in busted[0], lines
    assert not set(COVERAGE) & set(lines)


def test_make_coverage_runs_the_unit_tests_with_the_coverage_floor():
    lines = planned("coverage")
    busted = [i for i, line in enumerate(lines) if "busted" in line and "--coverage" in line]
    assert len(busted) == 1, lines
    assert lines[busted[0] + 1:] == COVERAGE


def test_make_check_keeps_the_coverage_floor():
    assert set(COVERAGE) <= set(planned("check"))


def test_the_commit_gate_runs_all_its_steps_at_the_same_time():
    # -j without a number: the steps are few, and each has a target.
    lines = planned("fast")
    calls = [line for line in lines if line.endswith(" text lua tools")]
    assert len(calls) == 1 and " -j " in calls[0], lines


# The steps of the commit gate. Each step is a target of its own, so make
# -j runs the steps of one part at the same time: the unit tests beside
# LuaLS, and mdl beside the text check.
STEPS = {
    "text": ["text-mdl", "text-check", "text-links"],
    "lua": ["lua-luacheck", "lua-format", "lua-types", "lua-unit"],
    "tools": ["tools-tests", "tools-version"],
}


@pytest.mark.parametrize("part", STEPS)
def test_each_part_of_the_commit_gate_only_names_its_steps(part):
    makefile = (ROOT / "Makefile").read_text(encoding="utf-8")
    [steps] = re.findall(rf"^{part}:(.*)\n(?!\t)", makefile, re.M)
    assert steps.split() == STEPS[part]
    phony = " ".join(re.findall(r"^\.PHONY:(.*)$", makefile, re.M)).split()
    assert set(STEPS[part]) <= set(phony)


def first_words(target):
    return [line.split()[0] for line in planned(target)]


def test_make_text_and_make_lua_run_the_same_checks_as_before():
    # Without -j, a part runs its steps in the order of the list.
    assert first_words("text") == ["mdl", "python3", "lychee"]
    assert first_words("lua") == ["luacheck", "node_modules/.bin/stylua", "mkdir", "python3",
                                  "lua-language-server", "busted"]


def test_make_tools_runs_the_tests_on_all_cores():
    lines = planned("tools")
    assert 'python3 -m pytest -n auto -m "not gates"' in lines
    assert lines[-1] == "python3 -m tools.check_version"


def test_make_tools_says_what_to_do_without_pytest_xdist(tmp_path):
    # Without the message, pytest only says that it does not know -n.
    fake = tmp_path / "bin/python3"
    fake.parent.mkdir()
    fake.write_text('#!/bin/sh\n[ "$1" = -c ] && exit 1\ntouch ran-pytest\n', encoding="utf-8")
    fake.chmod(0o755)
    shutil.copy(ROOT / "Makefile", tmp_path)
    (tmp_path / ".factorio-version").write_text("2.1.0\n", encoding="utf-8")
    env = PLAIN_MAKE_ENV | {"PATH": f"{fake.parent}{os.pathsep}{PLAIN_MAKE_ENV['PATH']}"}
    done = subprocess.run(["make", "tools"], cwd=tmp_path, env=env, capture_output=True, text=True)
    assert done.returncode != 0 and "pytest-xdist is missing" in done.stdout + done.stderr
    assert not (tmp_path / "ran-pytest").exists()


def test_the_git_hook_runs_the_commit_gate():
    hook = (ROOT / ".githooks/pre-commit").read_text(encoding="utf-8")
    assert hook.rstrip().endswith("\nexec make fast")


STUB = """#!/bin/sh
echo "start $(basename "$0") $*" >> "$STUB_LOG"
sleep 0.05
echo "end $(basename "$0") $*" >> "$STUB_LOG"
"""
STUBS = ["mdl", "lychee", "luacheck", "lua-language-server", "busted", "luacov",
         "python3", "curl", "node_modules/.bin/stylua", "node_modules/.bin/fmtk",
         "tools/ingame.sh"]


def stub_repo(tmp_path, stub):
    """Put the Makefile, a current API stamp and a stub for each tool in
    tmp_path. Give back the environment for a make that finds the stubs."""
    for name in STUBS:
        path = tmp_path / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(stub, encoding="utf-8")
        path.chmod(0o755)
    shutil.copy(ROOT / "Makefile", tmp_path)
    for name in (".factorio-version", "package-lock.json", ".factorio-api/stamp"):
        path = tmp_path / name
        path.parent.mkdir(exist_ok=True)
        path.write_text("2.1.0\n", encoding="utf-8")
    return PLAIN_MAKE_ENV | {"PATH": f"{tmp_path}{os.pathsep}{PLAIN_MAKE_ENV['PATH']}",
                             "HOME": str(tmp_path)}


def part_of_check(command):
    """The prerequisite of make check that runs a stub command."""
    if command.startswith("ingame.sh"):
        return "ingame"
    if "--coverage" in command or command.startswith(("luacov", "python3 -m tools.coverage_floor")):
        return "coverage"
    return "gates" if command == "python3 -m pytest -m gates" else "fast"


@pytest.mark.gates
def test_make_check_runs_its_parts_one_at_a_time_under_j(tmp_path):
    # make -j check must not start the unit tests with coverage while the
    # commit gate runs them: each part waits for the part before it. The
    # test runs make check with stub tools. It takes about a second, so it
    # has the marker gates and stays out of the git hook.
    log = tmp_path / "log"
    env = stub_repo(tmp_path, STUB) | {"STUB_LOG": str(log)}
    subprocess.run(["make", "-j4", "BUSTED=busted", "check"], cwd=tmp_path, env=env,
                   capture_output=True, text=True, check=True)
    # The log has a line at the start and at the end of each command. So
    # each part must appear once, with all its lines together.
    parts = [part_of_check(line.partition(" ")[2])
             for line in log.read_text(encoding="utf-8").splitlines()]
    order = [part for i, part in enumerate(parts) if i == 0 or part != parts[i - 1]]
    assert order == ["fast", "gates", "coverage", "ingame"], parts


def ingame_mode(tmp_path, args, env):
    """What make ingame gives to a stub of tools/ingame.sh: the number of
    arguments, then one argument on each line."""
    script = tmp_path / "tools/ingame.sh"
    script.parent.mkdir()
    script.write_text('#!/bin/sh\nprintf "%s\\n" "$#" "$@" > seen\n', encoding="utf-8")
    script.chmod(0o755)
    shutil.copy(ROOT / "Makefile", tmp_path)
    (tmp_path / ".factorio-version").write_text("2.1.0\n", encoding="utf-8")
    subprocess.run(["make", *args, "ingame"], cwd=tmp_path, env=env,
                   capture_output=True, text=True, check=True)
    return (tmp_path / "seen").read_text(encoding="utf-8")


@pytest.mark.parametrize("mode", ["", "base", "x; touch INJECTED", "$(touch INJECTED)", 'a" b',
                                  "a'; touch INJECTED; '"])
def test_make_ingame_gives_the_mode_to_the_script_as_one_word(tmp_path, mode):
    # The shell of the recipe must not read MODE as code, and the script
    # gets MODE as typed. tools/ingame.sh refuses a mode that it does not
    # know.
    assert ingame_mode(tmp_path, ["MODE=" + mode], PLAIN_MAKE_ENV) == f"1\n{mode}\n"
    assert not (tmp_path / "INJECTED").exists()


def test_make_does_not_expand_a_mode_from_the_environment(tmp_path):
    mode = "$(shell touch INJECTED)"
    assert ingame_mode(tmp_path, [], PLAIN_MAKE_ENV | {"MODE": mode}) == f"1\n{mode}\n"
    assert not (tmp_path / "INJECTED").exists()


# The first command of each step of the commit gate, as the stub below
# names it: the tool, or the module that python3 runs.
STEP_COMMANDS = {"mdl", "tools.text_check", "lychee", "luacheck", "stylua", "tools.luals_config",
                 "busted", "pytest", "tools.check_version"}
# The stub leaves a file with its name in $STARTED and then waits until
# all nine steps have left one. So it only ends when the nine steps run
# at the same time. After 5 seconds it gives up and fails.
WAITING_STUB = """#!/bin/sh
name=$(basename "$0")
if [ "$name" = python3 ]; then
  [ "$1" = -c ] && exit 0
  name=$2
fi
[ "$name" = lua-language-server ] && exit 0
touch "$STARTED/$name"
tries=0
while [ "$(ls "$STARTED" | wc -l)" -lt 9 ]; do
  tries=$((tries + 1))
  [ "$tries" -gt 100 ] && exit 1
  sleep 0.05
done
"""


def test_the_commit_gate_runs_its_nine_steps_at_the_same_time(tmp_path):
    started = tmp_path / "started"
    started.mkdir()
    env = stub_repo(tmp_path, WAITING_STUB) | {"STARTED": str(started)}
    done = subprocess.run(["make", "BUSTED=busted", "fast"], cwd=tmp_path, env=env,
                          capture_output=True, text=True)
    assert {path.name for path in started.iterdir()} == STEP_COMMANDS
    assert done.returncode == 0, done.stdout + done.stderr
