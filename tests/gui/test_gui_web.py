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


def request(data=None):
    connection = http.client.HTTPConnection(HOST, timeout=5)
    try:
        if data is None:
            connection.request("GET", "/")
        else:
            connection.request("POST", "/event", urlencode(data), {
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

    if data is not None and "NAT Web session ended." not in html:
        assert status == 303 and location == "/" and html == ""
        return request()
    assert status == 200, status
    return html


def click(html, caption, **fields):
    revision = re.search(r"name='revision' value='(\d+)'", html).group(1)
    for target, content in re.findall(
            r"onclick='natSend\((\d+),0\)'[^>]*>(.*?)</button>", html, re.S):
        if re.sub(r"<[^>]+>", "", content) == caption:
            return request(dict(revision=revision, event_target=target,
                                event_row=0, **fields))
    raise AssertionError(f"Missing button: {caption}")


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
            assert (f"<td>{SECOND_NAME}</td>" in page) == persisted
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
    print(f"PASS: IMO Web ({sys.argv[2]}), navigation, redirect, safe refresh and replay, selector zero, diagnostics, save, reopen and shutdown")
