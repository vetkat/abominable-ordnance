"""The data stage reads data.raw with a built key in one typed function.

LuaLS gives data.raw[kind][name] the type of every prototype class when
the code builds the prototype type, kind. Its check of an assignment from such a value is
slow: two functions without a return type took the check from 5 to 17
seconds. So each data-stage file keeps the lookup in one function with a
---@return table? line, and the other code calls that function.
"""
import pathlib
import re

import pytest

ROOT = pathlib.Path(__file__).resolve().parents[2]
BUILT_KEY = re.compile(r"data\.raw\s*\[\s*[^\"'\]\s]")


def loose_lookups(source):
    """The numbers of the lines that read data.raw with a built key
    outside the first line of a function that returns a table."""
    lines = source.splitlines()
    return [number for number, line in enumerate(lines, start=1)
            if BUILT_KEY.search(line) and not line.lstrip().startswith("--")
            and not (number > 2 and lines[number - 2].startswith("local function ")
                     and lines[number - 3].startswith("---@return table"))]


def test_a_lookup_in_a_typed_function_passes():
    source = ("---@return table?\nlocal function raw(kind, name)\n"
              "  return (data.raw[kind] or {})[name]\nend\n"
              'local planets = data.raw["planet"]\nlocal ammo = data.raw.ammo\n')
    assert loose_lookups(source) == []


def test_a_lookup_without_a_return_type_fails():
    source = "-- A note.\nlocal function raw(kind)\n  return data.raw[kind]\nend\n"
    assert loose_lookups(source) == [3]


def test_a_return_type_that_is_not_a_table_fails():
    # ---@return any gives LuaLS no type, so the check stays slow.
    source = "---@return any\nlocal function raw(kind)\n  return data.raw[kind]\nend\n"
    assert loose_lookups(source) == [3]


def test_a_space_before_the_key_does_not_hide_a_lookup():
    assert loose_lookups("local kind = 'item'\nlocal all = data.raw [kind]\n") == [2]


def test_a_comment_about_a_lookup_passes():
    assert loose_lookups("-- data.raw[kind] is slow to check.\n") == []


def test_a_lookup_outside_a_function_fails():
    assert loose_lookups("local kind = 'item'\nlocal all = data.raw[kind]\n") == [2]


DATA_STAGE = sorted(p.name for p in ROOT.glob("data*.lua"))


def test_the_data_stage_has_files_to_check():
    assert "data.lua" in DATA_STAGE


@pytest.mark.parametrize("name", DATA_STAGE)
def test_the_data_stage_keeps_each_built_lookup_in_a_typed_function(name):
    loose = loose_lookups((ROOT / name).read_text(encoding="utf-8"))
    assert loose == [], (
        f"{name} reads data.raw with a built key on the lines {loose}. Put the "
        "lookup on the first line of a `local function` that has "
        "`---@return table?` on the line above it, and call that function.")
