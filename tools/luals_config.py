"""Write the LuaLS settings for the gate from the editor's settings.

.luarc.json reads spec/, so a reference search in an editor or in Serena
finds the calls in the specs. LuaLS has no types for the busted
assertions and reports about 1,000 problems in spec/, so the gate does
not check that folder. LuaLS takes one settings file for the whole
workspace. make lua writes a second file for the gate:

    python3 -m tools.luals_config .luarc.json build/luarc.check.json
"""
from __future__ import annotations

import json
import pathlib
import sys

IGNORE = "workspace.ignoreDir"


def check_config(config: dict) -> dict:
    """The settings for the gate: the editor's settings, without spec/."""
    return {**config, IGNORE: [*config.get(IGNORE, []), "spec"]}


def problem(config: object) -> str | None:
    if not isinstance(config, dict):
        return "the settings are not a JSON object"
    if not isinstance(config.get(IGNORE, []), list):
        return f"{IGNORE} is not a list"
    return None


def main(argv: list[str]) -> int:
    if len(argv) != 2:
        print("usage: python3 -m tools.luals_config <settings> <gate settings>",
              file=sys.stderr)
        return 1
    source, target = map(pathlib.Path, argv)
    try:
        config = json.loads(source.read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        print(f"{source}: {error}", file=sys.stderr)
        return 1
    found = problem(config)
    if found:
        print(f"{source}: {found}", file=sys.stderr)
        return 1
    try:
        target.parent.mkdir(parents=True, exist_ok=True)
        # A write goes through a link to the file behind it. Remove the
        # link, so the write makes a new file here.
        if target.is_symlink():
            target.unlink()
        target.write_text(json.dumps(check_config(config), indent=2) + "\n", encoding="utf-8")
    except OSError as error:
        print(f"{target}: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
