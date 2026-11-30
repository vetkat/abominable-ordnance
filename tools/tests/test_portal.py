import io
import json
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


URL = "https://direct.mods-data.factorio.com/upload/mod/abc?token=xyz"


def test_init_upload_gives_the_upload_url():
    assert portal.upload_target('{"upload_url": "%s"}' % URL) == (0, URL)


def test_an_upload_url_outside_factorio_is_refused():
    # The zip must go nowhere else, whatever the answer says.
    for url in ["http://direct.mods-data.factorio.com/upload", "https://factorio.com.evil.example/x",
                "https://evil.example/factorio.com", "ftp://mods.factorio.com/x", "",
                "https://factorio.com@evil.example/x", "https://mods.factorio.com:8443/x",
                "https://{evil.example,a}.factorio.com/x", "https://evil.example\\.factorio.com/x",
                " https://mods.factorio.com/x", "https://mods.factorio.com/x y", "https://[x/y"]:
        code, message = portal.upload_target(json.dumps({"upload_url": url}))
        assert code == 1, url
        assert "upload URL" in message


def test_init_upload_names_the_upload_permission_for_a_bad_key():
    code, message = portal.upload_target('{"error": "InvalidApiKey", "message": "bad key"}')
    assert code == 1
    assert "ModPortal: Upload Mods" in message


def test_init_upload_fails_for_an_unknown_mod_and_for_noise():
    for answer in ['{"error": "UnknownMod"}', "<html>", "[]", "{}", ""]:
        code, message = portal.upload_target(answer)
        assert code == 1, answer
        assert message.startswith("init_upload failed")


def test_a_strange_answer_is_never_echoed():
    # It can hold the one-time upload URL in a shape the code does not know.
    for answer in ['["%s"]' % URL, "not json %s" % URL, '{"upload_url": ["%s"]}' % URL]:
        for read in (portal.upload_target, portal.upload_result, portal.outcome):
            code, message = read(answer)
            assert code == 1
            assert "token" not in message and "direct.mods-data" not in message


def test_an_accepted_upload_passes_and_a_refused_one_fails():
    assert portal.upload_result('{"success": true}') == (0, "the mod portal has the release")
    code, message = portal.upload_result('{"error": "InvalidModRelease", "message": "exists"}')
    assert code == 1
    assert "InvalidModRelease" in message and "exists" in message
    assert portal.upload_result("")[0] == 1


def run_main(monkeypatch, capsys, argv, answer):
    monkeypatch.setattr(sys, "stdin", io.StringIO(answer))
    code = portal.main(argv)
    out = capsys.readouterr()
    return code, out.out, out.err


def test_main_init_prints_only_the_url(monkeypatch, capsys):
    code, out, err = run_main(monkeypatch, capsys, ["init"], '{"upload_url": "%s"}' % URL)
    assert (code, out.strip(), err) == (0, URL, "")


def test_main_check_keeps_the_one_time_url_out_of_the_log(monkeypatch, capsys):
    code, out, err = run_main(monkeypatch, capsys, ["check"], '{"upload_url": "%s"}' % URL)
    assert code == 0
    assert "token" not in out + err and "direct.mods-data" not in out + err
    assert "the key can upload" in out


def test_main_check_fails_for_a_bad_key(monkeypatch, capsys):
    code, out, err = run_main(monkeypatch, capsys, ["check"], '{"error": "InvalidApiKey"}')
    assert code == 1 and "ModPortal: Upload Mods" in err


def test_main_init_reports_a_failure_on_stderr(monkeypatch, capsys):
    code, out, err = run_main(monkeypatch, capsys, ["init"], '{"error": "InvalidApiKey"}')
    assert code == 1 and out == "" and "init_upload failed" in err


def test_main_uploaded_reads_the_upload_answer(monkeypatch, capsys):
    assert run_main(monkeypatch, capsys, ["uploaded"], '{"success": true}')[0] == 0
    assert run_main(monkeypatch, capsys, ["uploaded"], '{"error": "x"}')[0] == 1


def test_main_refuses_an_unknown_mode(monkeypatch, capsys):
    assert run_main(monkeypatch, capsys, ["oops"], "{}")[0] == 2
