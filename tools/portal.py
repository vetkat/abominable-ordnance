"""Read the mod portal's answer to an edit of the mod's details.

    curl ... | python3 -m tools.portal

tools/portal_details.sh pipes the answer of the edit_details call here.
The exit code tells the workflow whether the page is up to date.
"""
from __future__ import annotations

import json
import os
import sys

# The key needs this permission to edit the page (https://factorio.com/profile).
EDIT_PERMISSION = "ModPortal: Edit Mods"


def outcome(answer: str, on_portal: bool = False) -> tuple[int, str]:
    """The exit code and the message for one portal answer.

    on_portal is true once the maintainer has uploaded the first release,
    so the portal must know the mod.
    """
    try:
        data = json.loads(answer)
    except json.JSONDecodeError:
        return 1, f"edit_details failed: the answer is not JSON: {answer[:200]!r}"
    if not isinstance(data, dict):
        return 1, f"edit_details failed: unexpected answer {data!r}"
    if data.get("success"):
        return 0, "the portal description is up to date"
    error = data.get("error", "?")
    if error == "UnknownMod" and not on_portal:
        # The first release goes to the portal by hand. Until then, the
        # page does not exist, and a text edit on main is not an error.
        return 0, ("::warning::the mod is not on the portal yet, so there is no "
                   "page to update. After the first upload by hand, set the "
                   "repository variable MOD_ON_PORTAL to true.")
    message = f"edit_details failed: {error}: {data.get('message', '')}"
    if error in ("InvalidApiKey", "Forbidden"):
        message += f" The key may lack the {EDIT_PERMISSION!r} permission."
    return 1, message


def main() -> int:
    on_portal = os.environ.get("MOD_ON_PORTAL") == "true"
    code, message = outcome(sys.stdin.read(), on_portal)
    print(message, file=sys.stderr if code else sys.stdout)
    return code


if __name__ == "__main__":
    raise SystemExit(main())
