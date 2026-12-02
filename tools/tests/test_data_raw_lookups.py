"""The data stage reads data.raw with a built key in one typed function.

LuaLS gives data.raw[kind][name] the type of every prototype class when
the code builds kind. Its check of an assignment from such a value is
slow: two functions without a return type took the check from 5 to 17
seconds. So each data-stage file keeps the lookup in one function with a
---@return line, and the other code calls that function.
"""
import pathlib
import re

import pytest

ROOT = pathlib.Path(__file__).resolve().parents[2]
BUILT_KEY = re.compile(r"data\.raw\[[^\"'\]]")


def loose_lookups(source):
    """The numbers of the lines that read data.raw with a built key
    outside the first line of a function with a return type."""
    lines = source.splitlines()
    return [number for number, line in enumerate(lines, start=1)
            if BUILT_KEY.search(line)
            and not (number > 2 and lines[number - 2].startswith("local function ")
                     and lines[number - 3].startswith("---@return "))]


def test_a_lookup_in_a_typed_function_passes():
    source = ("---@return table?\nlocal function raw(kind, name)\n"
              "  return (data.raw[kind] or {})[name]\nend\n"
              'local planets = data.raw["planet"]\nlocal ammo = data.raw.ammo\n')
    assert loose_lookups(source) == []


def test_a_lookup_without_a_return_type_fails():
    source = "-- A note.\nlocal function raw(kind)\n  return data.raw[kind]\nend\n"
    assert loose_lookups(source) == [3]


def test_a_lookup_outside_a_function_fails():
    assert loose_lookups("local kind = 'item'\nlocal all = data.raw[kind]\n") == [2]


@pytest.mark.parametrize("name", sorted(p.name for p in ROOT.glob("data*.lua")))
def test_the_data_stage_keeps_each_built_lookup_in_a_typed_function(name):
    assert loose_lookups((ROOT / name).read_text(encoding="utf-8")) == []
