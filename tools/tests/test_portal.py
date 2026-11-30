import io
import sys

import pytest

from tools import portal


def test_a_success_updates_the_page():
    assert portal.outcome('{"success": true}') == (
        0, "the portal description is up to date")


def test_an_unknown_mod_is_skipped_until_the_first_upload():
    code, message = portal.outcome('{"error": "UnknownMod", "message": "no such mod"}')
    assert code == 0
    assert message.startswith("::warning::")
    assert "not on the portal yet" in message


def test_an_unknown_mod_fails_once_the_mod_is_on_the_portal():
    # Then UnknownMod means a wrong name or account, and the page would
    # miss its AI statement without anyone noticing.
    code, message = portal.outcome('{"error": "UnknownMod"}', on_portal=True)
    assert code == 1
    assert "UnknownMod" in message


def test_main_reads_whether_the_mod_is_on_the_portal(monkeypatch):
    monkeypatch.setattr(sys, "stdin", io.StringIO('{"error": "UnknownMod"}'))
    monkeypatch.setenv("MOD_ON_PORTAL", "true")
    assert portal.main() == 1


def test_a_bad_key_fails_and_names_the_permission():
    code, message = portal.outcome('{"error": "InvalidApiKey", "message": "bad key"}')
    assert code == 1
    assert "ModPortal: Edit Mods" in message


def test_another_error_fails_with_the_portal_message():
    code, message = portal.outcome('{"error": "InvalidRequest", "message": "too long"}')
    assert code == 1
    assert "InvalidRequest" in message and "too long" in message


def test_an_answer_that_is_not_json_fails():
    code, message = portal.outcome("<html>502</html>")
    assert code == 1
    assert "not JSON" in message


def test_another_error_gets_no_permission_hint():
    _, message = portal.outcome('{"error": "InvalidRequest", "message": "too long"}')
    assert portal.EDIT_PERMISSION not in message


def test_forbidden_names_the_permission():
    code, message = portal.outcome('{"error": "Forbidden"}')
    assert code == 1
    assert portal.EDIT_PERMISSION in message


# An empty answer is what a failed curl leaves. It must fail the send.
@pytest.mark.parametrize("answer", ["", "[]", "null", '{"success": false}'])
def test_an_answer_without_success_fails(answer):
    code, _ = portal.outcome(answer)
    assert code == 1


def test_main_fails_on_stderr_for_a_bad_answer(monkeypatch, capsys):
    monkeypatch.setattr(sys, "stdin", io.StringIO('{"error": "InvalidApiKey"}'))
    assert portal.main() == 1
    out = capsys.readouterr()
    assert "edit_details failed" in out.err and out.out == ""


def test_main_succeeds_on_stdout(monkeypatch, capsys):
    monkeypatch.setattr(sys, "stdin", io.StringIO('{"success": true}'))
    assert portal.main() == 0
    assert "up to date" in capsys.readouterr().out


def test_main_skips_an_unknown_mod_without_the_variable(monkeypatch, capsys):
    # The default in CI before the first upload.
    monkeypatch.setattr(sys, "stdin", io.StringIO('{"error": "UnknownMod"}'))
    monkeypatch.delenv("MOD_ON_PORTAL", raising=False)
    assert portal.main() == 0
    assert "::warning::" in capsys.readouterr().out
