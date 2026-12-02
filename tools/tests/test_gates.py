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
    add lines to the plan."""
    env = {k: v for k, v in NO_GIT_ENV.items() if k not in ("MAKEFLAGS", "MFLAGS", "MAKELEVEL")}
    return subprocess.run(["make", "--no-print-directory", "-n", "BUSTED=busted", target],
                          cwd=ROOT, env=env, capture_output=True, text=True,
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


def test_the_commit_gate_runs_its_three_targets_at_the_same_time():
    lines = planned("fast")
    calls = [line for line in lines if line.endswith(" text lua tools")]
    assert len(calls) == 1 and " -j3 " in calls[0], lines


def test_the_git_hook_runs_the_commit_gate():
    hook = (ROOT / ".githooks/pre-commit").read_text(encoding="utf-8")
    assert hook.rstrip().endswith("\nexec make fast")
