"""Exercise the real browser adapter using temporary SQLite data and HTTP."""
import http.client
from pathlib import Path
import re
import select
import subprocess
import sys
import tempfile
from urllib.parse import urlencode

HOST = "127.0.0.1:8088"
NAME = "Web smoke property"
SECOND_NAME = "Second web smoke property"


def request(data=None, path="/event", expected_status=None):
    connection = http.client.HTTPConnection(HOST, timeout=5)
    try:
        if data is None:
            connection.request("GET", "/")
        else:
            connection.request("POST", path, urlencode(data), {
                "Origin": "http://" + HOST,
                "Content-Type": "application/x-www-form-urlencoded",
            })
        response = connection.getresponse()
        html = response.read().decode("utf-8")
        status = response.status
        location = response.getheader("Location")
        assert response.getheader("Cache-Control") == "no-store"
    finally:
        connection.close()

    if expected_status is not None:
        assert status == expected_status, status
        return html
    if data is not None and "NAT Web session ended." not in html:
        assert status == 303 and location == "/" and html == ""
        return request()
    assert status == 200, status
    return html


def revision(html):
    return re.search(r"name='revision' value='(\d+)'", html).group(1)


def click(html, caption, **fields):
    for target, content in re.findall(
            r"onclick='natSend\((\d+),0\)'[^>]*>(.*?)</button>", html, re.S):
        if re.sub(r"<[^>]+>", "", content) == caption:
            return request(dict(revision=revision(html), event_target=target,
                                event_row=0, **fields))
    raise AssertionError(f"Missing button: {caption}")


def select_row(html, name):
    for target, row, cells in re.findall(
            r"<tr[^>]*onclick='natSend\((\d+),(\d+)\)'[^>]*>(.*?)</tr>", html, re.S):
        if f"<td>{name}</td>" in cells:
            return request(dict(revision=revision(html), event_target=target, event_row=row))
    raise AssertionError(f"Missing row: {name}")


def answer(html, decision, expected_status=None):
    return request(dict(revision=revision(html), decision=decision),
                   path="/confirm", expected_status=expected_status)


def check_confirmation(page):
    page = select_row(page, SECOND_NAME)
    field = re.search(r"<input type='text' name='(v\d+)'", page).group(1)
    first = click(page, "Löschen", **{field: SECOND_NAME})
    assert "Datensatz löschen" in first and "wirklich löschen?" in first
    assert "value='cancel' autofocus" in first and "value='accept'" in first
    # The current application is rendered beneath a separate, native modal.
    background, dialog = first.split("<dialog id='nat-confirm'", 1)
    assert "<body class='nat-modal'>" in background
    assert "body.nat-modal::before" in background
    assert "inert aria-hidden='true'>" in background
    assert "Verwaltung der Liegenschaften" in background
    assert f"<td>{SECOND_NAME}</td>" in background
    assert background.endswith("</form>")
    assert "open role='alertdialog' aria-modal='true'" in dialog
    assert "action='/confirm'" in dialog and "action='/event'" not in dialog
    assert "modal.showModal()" in dialog and "e.preventDefault()" in dialog
    assert "modal.querySelector('button[value=cancel]').click()" in dialog
    assert revision(background) == revision(dialog)
    assert request() == first

    # A modal owns the event loop: no other application action may dispatch.
    assert click(page, "Liegenschaften", **{field: SECOND_NAME}) == first
    assert answer(first, "invalid") == first
    page = answer(first, "cancel")
    assert f"<td>{SECOND_NAME}</td>" in page
    assert "<dialog id='nat-confirm'" not in page
    assert "inert aria-hidden='true'>" not in page

    second = click(page, "Löschen", **{field: SECOND_NAME})
    assert revision(second) != revision(first)
    assert answer(first, "accept") == second
    page = answer(second, "accept")
    assert f"<td>{SECOND_NAME}</td>" not in page
    assert f"<td>{NAME}</td>" in page and "Gelöscht." in page
    answer(second, "accept", expected_status=404)
    assert request() == page
    return page


def check_banking(page, create, persisted):
    page = click(page, "Bankkonten")
    account = "Synthetic bank account"
    assert (f"<td>{account}</td>" in page) == persisted
    if create:
        fields = re.findall(r"<input type='text' name='(v\d+)'", page)
        assert len(fields) == 7, fields
        page = click(page, "Speichern", **dict(zip(fields, (
            account, "Example bank", "Example holder", "DE89370400440532013000", "", "EUR", ""))))
        assert f"<td>{account}</td>" in page
        page = click(page, "Umsatzimport")
        field = re.search(r"<input type='text' name='(v\d+)'", page).group(1)
        filename = str(Path(__file__).resolve().parents[1] / "fixtures" / "bank_camt_v8.csv")
        page = click(page, "Importieren", **{field: filename})
        assert "4 neu, 0 bereits vorhanden, 1 vorgemerkt" in page
        page = click(page, "Importieren", **{field: filename})
        assert "0 neu, 4 bereits vorhanden, 1 vorgemerkt" in page
    page = click(page, "Kontoumsätze")
    expected = 4 if create or persisted else 0
    assert f"{expected} Kontoumsätze" in page
    assert (page.count("<td>Müller</td>") == 4) == (expected == 4)
    return page


def check_session(executable, work, create, persisted):
    with subprocess.Popen([executable], cwd=work, stdout=subprocess.PIPE,
                          stderr=subprocess.STDOUT, text=True) as process:
        try:
            assert select.select([process.stdout], [], [], 10)[0], "Startup timeout"
            startup = process.stdout.readline().strip()
            assert startup == f"NAT Web: http://{HOST}/", startup
            dashboard = request()
            assert "ADX | Immobilienverwaltung" in dashboard
            page = click(dashboard, "Liegenschaften")
            assert "Verwaltung der Liegenschaften" in page
            row = f"<td>{NAME}</td>"
            assert (row in page) == persisted
            assert f"<td>{SECOND_NAME}</td>" not in page
            if create:
                for name in (NAME, SECOND_NAME):
                    field = re.search(r"<input type='text' name='(v\d+)'", page).group(1)
                    old_page = page
                    page = click(page, "Speichern", **{field: name})
                    assert f"<td>{name}</td>" in page and "Gespeichert." in page

                    # A reload is now a GET and cannot repeat the save.
                    assert request() == page
                    # A stale POST (e.g. another tab or a replay) must not
                    # save twice, nor mutate any current widget state.
                    page = click(old_page, "Speichern", **{field: name})
                    assert "Previous view expired. No action was performed;" in page
                    assert page.count(f"<td>{name}</td>") == 1

                # Two properties leave the parent selector without a selection.
                # A disabled selected option would be omitted from form data.
                page = click(page, "Gebäude")
                selector = re.search(r"<select name='(v\d+)'[^>]*>(.*?)</select>", page, re.S)
                assert selector and "<option value='0' selected hidden>" in selector.group(2)
                field = selector.group(1)
                page = click(page, "Liegenschaften", **{field: "999"})
                assert f"Invalid browser request ({field}): Selector index outside available choices" in page
                assert "Verwaltung der Gebäude" in page
                page = click(page, "Liegenschaften", **{field: "not-an-index"})
                assert f"Invalid browser request ({field}):" in page

                page = click(page, "Liegenschaften", **{field: "0"})
                assert "Invalid browser request" not in page
                assert "Verwaltung der Liegenschaften" in page and row in page
                page = check_confirmation(page)

            page = check_banking(page, create, persisted)
            ended = click(page, "NAT Web beenden")
            assert "NAT Web session ended." in ended
            assert process.wait(timeout=5) == 0
            log = process.stdout.read()
            if create:
                assert f"Invalid browser request ({field}):" in log
                assert "CONSTRAINT_ERROR" in log
        finally:
            if process.poll() is None:
                process.kill()
                process.wait()


if __name__ == "__main__":
    executable = str(Path(sys.argv[1]).resolve())
    persistent = sys.argv[2] == "sqlite"
    with tempfile.TemporaryDirectory() as work:
        check_session(executable, work, create=True, persisted=False)
        check_session(executable, work, create=False, persisted=persistent)
    print(f"PASS: IMO Web ({sys.argv[2]}), navigation, redirect, safe refresh and replay, selector zero, diagnostics, save, modal cancel/accept/replay, reopen and shutdown")
