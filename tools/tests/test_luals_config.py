"""The LuaLS settings for the editor and for the gate.

.luarc.json reads spec/, so a reference search in an editor or in Serena
finds the calls in the specs. The gate does not check spec/, because
LuaLS has no types for the busted assertions. make lua writes the gate's
settings from .luarc.json with tools.luals_config.
"""
import json
import pathlib

import pytest

from tools import luals_config

ROOT = pathlib.Path(__file__).resolve().parents[2]


def test_the_gate_settings_skip_spec():
    config = {"runtime.version": "Lua 5.2", "workspace.ignoreDir": ["build"]}
    assert luals_config.check_config(config) == {
        "runtime.version": "Lua 5.2", "workspace.ignoreDir": ["build", "spec"]}


def test_the_gate_settings_leave_the_editor_settings_unchanged():
    config = {"workspace.ignoreDir": ["build"]}
    luals_config.check_config(config)
    assert config == {"workspace.ignoreDir": ["build"]}


def test_settings_without_a_list_get_one():
    assert luals_config.check_config({}) == {"workspace.ignoreDir": ["spec"]}


def test_the_editor_settings_read_spec():
    # With spec in this list, a reference search misses every call in a
    # spec, and a rename leaves the specs with the old name.
    config = json.loads((ROOT / ".luarc.json").read_text(encoding="utf-8"))
    assert "spec" not in config["workspace.ignoreDir"]


# The folders that LuaLS does not read, in the editor and in the gate.
# None of them holds code of the mod.
IGNORED = {".factorio-api", "tools", "build", "node_modules", "docs",
           ".lua", ".luarocks", ".install"}


def test_the_editor_settings_ignore_only_the_known_folders():
    # A folder of the mod in this list, such as core, would pass the gate
    # without a check.
    config = json.loads((ROOT / ".luarc.json").read_text(encoding="utf-8"))
    assert set(config["workspace.ignoreDir"]) == IGNORED


def test_main_writes_the_gate_settings(tmp_path):
    source = tmp_path / ".luarc.json"
    source.write_text('{"workspace.ignoreDir": ["build"]}', encoding="utf-8")
    target = tmp_path / "build" / "luarc.check.json"
    assert luals_config.main([str(source), str(target)]) == 0
    assert json.loads(target.read_text(encoding="utf-8")) == {
        "workspace.ignoreDir": ["build", "spec"]}


@pytest.mark.parametrize("text", ["{", "[]", '{"workspace.ignoreDir": "spec"}'])
def test_main_refuses_settings_it_cannot_use(tmp_path, capsys, text):
    source = tmp_path / ".luarc.json"
    source.write_text(text, encoding="utf-8")
    target = tmp_path / "luarc.check.json"
    assert luals_config.main([str(source), str(target)]) == 1
    assert not target.exists()
    assert str(source) in capsys.readouterr().err


def test_main_refuses_a_missing_file(tmp_path, capsys):
    source = tmp_path / ".luarc.json"
    assert luals_config.main([str(source), str(tmp_path / "out.json")]) == 1
    assert str(source) in capsys.readouterr().err



def test_main_refuses_a_target_it_cannot_write(tmp_path, capsys):
    source = tmp_path / ".luarc.json"
    source.write_text("{}", encoding="utf-8")
    (tmp_path / "build").write_text("a file, not a folder", encoding="utf-8")
    target = tmp_path / "build" / "luarc.check.json"
    assert luals_config.main([str(source), str(target)]) == 1
    assert str(target) in capsys.readouterr().err


def test_main_replaces_a_link_and_leaves_the_file_behind_it(tmp_path):
    # A link in place of the gate's settings must not send the write to
    # another file.
    source = tmp_path / ".luarc.json"
    source.write_text("{}", encoding="utf-8")
    other = tmp_path / "other.json"
    other.write_text("keep", encoding="utf-8")
    target = tmp_path / "luarc.check.json"
    target.symlink_to(other)
    assert luals_config.main([str(source), str(target)]) == 0
    assert other.read_text(encoding="utf-8") == "keep"
    assert not target.is_symlink()
    assert json.loads(target.read_text(encoding="utf-8")) == {"workspace.ignoreDir": ["spec"]}


def test_main_leaves_the_other_name_of_a_hard_link(tmp_path):
    source = tmp_path / ".luarc.json"
    source.write_text("{}", encoding="utf-8")
    other = tmp_path / "other.json"
    other.write_text("keep", encoding="utf-8")
    target = tmp_path / "luarc.check.json"
    target.hardlink_to(other)
    assert luals_config.main([str(source), str(target)]) == 0
    assert other.read_text(encoding="utf-8") == "keep"


def test_main_does_not_make_the_file_that_a_broken_link_names(tmp_path):
    source = tmp_path / ".luarc.json"
    source.write_text("{}", encoding="utf-8")
    other = tmp_path / "other.json"
    target = tmp_path / "luarc.check.json"
    target.symlink_to(other)
    assert luals_config.main([str(source), str(target)]) == 0
    assert not other.exists() and target.is_file() and not target.is_symlink()
