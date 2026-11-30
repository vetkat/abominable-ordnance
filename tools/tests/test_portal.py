from tools import portal


def test_a_success_updates_the_page():
    assert portal.outcome('{"success": true}') == (
        0, "the portal description is up to date")


def test_an_unknown_mod_is_skipped_until_the_first_upload():
    code, message = portal.outcome('{"error": "UnknownMod", "message": "no such mod"}')
    assert code == 0
    assert "not on the portal yet" in message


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
