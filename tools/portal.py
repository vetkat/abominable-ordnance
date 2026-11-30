"""Read the mod portal's answers.

    curl ... | python3 -m tools.portal                 an edit of the page
    curl ... | python3 -m tools.portal init            the start of an upload
    curl ... | python3 -m tools.portal check           the same, as a key test
    curl ... | python3 -m tools.portal uploaded        the upload of the zip

tools/portal_details.sh pipes the answer of the edit_details call here,
and tools/publish_mod.sh the answers of the two upload calls. The exit
code tells the workflow whether the call worked.
"""
from __future__ import annotations

import json
import os
import re
import sys
from collections.abc import Sequence

# The key needs this permission to edit the page (https://factorio.com/profile).
EDIT_PERMISSION = "ModPortal: Edit Mods"
# And this one to add a release.
UPLOAD_PERMISSION = "ModPortal: Upload Mods"


# An https address at factorio.com, with no user, port or character that
# curl could read as more than one address.
UPLOAD_URL = re.compile(r"https://(?:[a-z0-9-]+\.)*factorio\.com(?:/[A-Za-z0-9._~%!$&'()*+,;=:@/?-]*)?")


def _answer(call: str, answer: str) -> tuple[dict | None, str]:
    """The answer as a dict, or None and why it is not one. The message
    never quotes the answer: it can hold the one-time upload URL.
    """
    try:
        data = json.loads(answer)
    except json.JSONDecodeError:
        return None, f"{call} failed: the answer is not JSON ({len(answer)} characters)"
    if not isinstance(data, dict):
        return None, f"{call} failed: the answer is a {type(data).__name__}, not an object"
    return data, ""


def _error(call: str, data: dict, permission: str | None = None) -> str:
    error = data.get("error", "?")
    message = f"{call} failed: {error}: {data.get('message', '')}"
    if permission and error in ("InvalidApiKey", "Forbidden"):
        message += f" The key may lack the {permission!r} permission."
    return message


def outcome(answer: str, on_portal: bool = False) -> tuple[int, str]:
    """The exit code and the message for one answer of edit_details.

    on_portal is true once the maintainer has uploaded the first release,
    so the portal must know the mod.
    """
    data, why = _answer("edit_details", answer)
    if data is None:
        return 1, why
    if data.get("success"):
        return 0, "the portal description is up to date"
    if data.get("error") == "UnknownMod" and not on_portal:
        # The first release goes to the portal by hand. Until then, the
        # page does not exist, and a text edit on main is not an error.
        return 0, ("::warning::the mod is not on the portal yet, so there is no "
                   "page to update. After the first upload by hand, set the "
                   "repository variable MOD_ON_PORTAL to true.")
    return 1, _error("edit_details", data, EDIT_PERMISSION)


def upload_target(answer: str) -> tuple[int, str]:
    """The exit code, and the upload URL or the message, for the answer of
    init_upload. The URL works once and needs no key, so it is a secret.
    """
    data, why = _answer("init_upload", answer)
    if data is None:
        return 1, why
    if "upload_url" not in data:
        return 1, _error("init_upload", data, UPLOAD_PERMISSION)
    url = data["upload_url"]
    # The zip goes only to Factorio, whatever the answer says.
    if not isinstance(url, str) or not UPLOAD_URL.fullmatch(url):
        return 1, "init_upload failed: the upload URL is not an https address at factorio.com"
    return 0, url


def upload_result(answer: str) -> tuple[int, str]:
    """The exit code and the message for the answer to the zip upload."""
    data, why = _answer("the upload", answer)
    if data is None:
        return 1, why
    if data.get("success"):
        return 0, "the mod portal has the release"
    return 1, _error("the upload", data)


def main(argv: Sequence[str] = ()) -> int:
    mode = argv[0] if argv else "edit"
    answer = sys.stdin.read()
    if mode == "edit":
        code, message = outcome(answer, os.environ.get("MOD_ON_PORTAL") == "true")
    elif mode in ("init", "check"):
        code, message = upload_target(answer)
        if code == 0 and mode == "check":
            message = "the key can upload, and the portal knows the mod"
    elif mode == "uploaded":
        code, message = upload_result(answer)
    else:
        code, message = 2, "usage: python3 -m tools.portal [init | check | uploaded]"
    print(message, file=sys.stderr if code else sys.stdout)
    return code


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
