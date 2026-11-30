"""Read the mod portal's answer to an edit of the mod's details.

    curl ... | python3 -m tools.portal

tools/portal_details.sh pipes the answer of the edit_details call here.
The exit code tells the workflow whether the page is up to date.
"""
from __future__ import annotations

import json
import sys

# The key needs this permission to edit the page (https://factorio.com/profile).
EDIT_PERMISSION = "ModPortal: Edit Mods"


def outcome(answer: str) -> tuple[int, str]:
    """The exit code and the message for one portal answer."""
    try:
        data = json.loads(answer)
    except json.JSONDecodeError:
        return 1, f"edit_details failed: the answer is not JSON: {answer[:200]!r}"
    if not isinstance(data, dict):
        return 1, f"edit_details failed: unexpected answer {data!r}"
    if data.get("success"):
        return 0, "the portal description is up to date"
    error = data.get("error", "?")
    if error == "UnknownMod":
        # The first release goes to the portal by hand. Until then, the
        # page does not exist, and a text edit on main is not an error.
        return 0, ("the mod is not on the portal yet, so there is no page "
                   "to update. Upload the first release by hand.")
    message = f"edit_details failed: {error}: {data.get('message', '')}"
    if error in ("InvalidApiKey", "Forbidden"):
        message += f" The key may lack the {EDIT_PERMISSION!r} permission."
    return 1, message


def main() -> int:
    code, message = outcome(sys.stdin.read())
    print(message, file=sys.stderr if code else sys.stdout)
    return code


if __name__ == "__main__":
    raise SystemExit(main())
