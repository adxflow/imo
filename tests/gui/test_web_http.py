"""HTTP smoke test using only Python's standard library and an empty IMO DB."""
from html.parser import HTMLParser
from urllib.parse import urlencode
from urllib.request import Request, urlopen
from urllib.error import HTTPError, URLError
from http.client import HTTPResponse
import re
import socket
import time

BASE = "http://127.0.0.1:8088"


class View(HTMLParser):
    def __init__(self, source):
        super().__init__(convert_charrefs=True)
        self.fields = {}
        self.buttons = {}
        self.button_id = None
        self.button_label = []
        self.rows = []
        self.select_name = None
        self.feed(source)

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if tag == "input" and "name" in a:
            if a.get("type") != "checkbox" or "checked" in a:
                self.fields[a["name"]] = a.get("value", "")
        if tag == "select":
            self.select_name = a.get("name")
            if self.select_name:
                self.fields[self.select_name] = "0"
        if tag == "option" and self.select_name and "selected" in a:
            self.fields[self.select_name] = a.get("value", "")
        action = re.fullmatch(r"natSend\((\d+),(\d+)\)", a.get("onclick", ""))
        if tag == "button" and action:
            self.button_id = int(action[1])
            self.button_label = []
        if tag == "tr" and action:
            self.rows.append((int(action[1]), int(action[2])))

    def handle_endtag(self, tag):
        if tag == "button" and self.button_id is not None:
            self.buttons.setdefault("".join(self.button_label).strip(), []).append(
                self.button_id
            )
            self.button_id = None
        if tag == "select":
            self.select_name = None

    def handle_data(self, data):
        if self.button_id is not None:
            self.button_label.append(data)


def request(path="/", data=None, headers=None):
    if data is not None:
        data = urlencode(data).encode("utf-8")
    req = Request(BASE + path, data=data, headers=headers or {})
    with urlopen(req, timeout=6) as response:
        assert response.status == 200
        return response.read().decode("utf-8")


def rejected(path, data=None, headers=None):
    try:
        request(path, data, headers)
    except HTTPError as exc:
        assert exc.code == 403, exc.code
    else:
        raise AssertionError("Unexpectedly accepted a non-local request")

def raw_http(*chunks, status=200):
    """Send raw fragments and verify the response framing (in bytes)."""
    with socket.create_connection(("127.0.0.1", 8088), timeout=6) as sock:
        for i, chunk in enumerate(chunks):
            sock.sendall(chunk)
            if i + 1 < len(chunks):
                time.sleep(0.03)
        response = HTTPResponse(sock)
        response.begin()
        assert response.status == status, (response.status, status)
        assert response.getheader("Connection") == "close"
        assert response.getheader("Cache-Control") == "no-store"
        assert response.getheader("X-Frame-Options") == "DENY"
        assert "frame-ancestors 'none'" in response.getheader("Content-Security-Policy")
        body = response.read()
        assert len(body) == int(response.getheader("Content-Length"))
        return body.decode("utf-8")


HOST = b"Host: 127.0.0.1:8088\r\n"
FORM = (
    b"POST /event HTTP/1.1\r\n" + HOST
    + b"Origin: http://127.0.0.1:8088\r\n"
    + b"Content-Type: application/x-www-form-urlencoded\r\n"
)


def form_header(body):
    return FORM + b"Content-Length: " + str(len(body)).encode("ascii") + b"\r\n\r\n"


def send(view, target, row=0, fragmented=False, **changes):
    values = dict(view.fields)
    values.update(changes)
    values["event_target"] = str(target)
    values["event_row"] = str(row)
    if fragmented:
        body = urlencode(values).encode("ascii")
        header = form_header(body)
        mid = len(body) // 2
        return raw_http(header[:19], header[19:-1], header[-1:] + body[:mid], body[mid:])
    return request("/event", values, {"Origin": BASE})


for attempt in range(50):
    try:
        html = request()
        break
    except (URLError, OSError):
        time.sleep(0.1)
else:
    raise RuntimeError("NAT Web did not start")

assert "ADX | Immobilienverwaltung" in html
assert "Übersicht" in html
rejected("/", headers={"Host": "example.invalid:8088"})
rejected("/event", {"event_target": "0"}, {"Origin": "https://example.invalid"})
rejected("/event", {"event_target": "0"})  # missing Origin

# Exercise the new native HTTP parser before any business events are dispatched.
fragmented_get = raw_http(b"GET / HT", b"TP/1.1\r\nHo", b"st: 127.0.0.1:8088\r\n\r", b"\n")
assert "ADX | Immobilienverwaltung" in fragmented_get
assert "Übersicht" in raw_http(b"GET / HTTP/1.0\r\n" + HOST + b"\r\n")
raw_http(b"GET /missing HTTP/1.1\r\n" + HOST + b"\r\n", status=404)
raw_http(b"PUT / HTTP/1.1\r\n" + HOST + b"\r\n", status=405)
raw_http(b"GET / HTTP/1.1\r\n" + HOST + HOST + b"\r\n", status=400)
raw_http(b"GET / HTTP/1.1\r\n" + HOST + b" folded: x\r\n\r\n", status=400)
raw_http(b"GET / HTTP/1.1\r\n" + HOST + b"Transfer-Encoding: chunked\r\n\r\n", status=400)
raw_http(FORM + b"Content-Length: 0\r\nContent-Length: 0\r\n\r\n", status=400)
raw_http(FORM + b"Content-Length: +0\r\n\r\n", status=400)
raw_http(FORM + b"\r\n", status=411)
raw_http(FORM + b"Content-Length: 262145\r\n\r\n", status=413)
raw_http(FORM.replace(b"application/x-www-form-urlencoded", b"application/json") +
         b"Content-Length: 0\r\n\r\n", status=415)
large = b"GET / HTTP/1.1\r\n" + HOST + b"X-Test: "
raw_http(large + b"a" * (16384 - len(large)), status=431)
for bad_form in (b"revision=%ZZ", b"revision=%", b"revision=1&revision=2",
                 b"revision=%00", b"novalue"):
    raw_http(form_header(bad_form) + bad_form, status=400)
assert "ADX | Immobilienverwaltung" in request()


# The existing NAT navigation must run on the original IMO owner task.
view = View(html)
html = send(view, view.buttons["Liegenschaften"][0])
assert "Neue Liegenschaft" in html
view = View(html)
entry, = (name for name in view.fields if re.fullmatch(r"v\d+", name))
name = "Web Test + <&> Ä"
old_view = view
html = send(view, view.buttons["Speichern"][0], fragmented=True, **{entry: name})
assert "Gespeichert." in html
assert "Web Test + &lt;&amp;&gt; Ä" in html
assert name not in html
view = View(html)
assert len(view.rows) == 1

# Replaying the pre-save form must not insert a duplicate or use a stale row.
html = send(old_view, old_view.buttons["Speichern"][0], **{entry: name})
view = View(html)
assert len(view.rows) == 1
assert "Previous view expired" in html

# Select a row, verify that the editor received the correct entity.
html = send(view, *view.rows[0])
assert "Liegenschaft #1" in html
view = View(html)
assert name in view.fields.values()

# Standard confirmation is deliberately unsupported and fails closed.
html = send(view, view.buttons["Löschen"][0])
assert "cancelled" in html
view = View(html)
assert len(view.rows) == 1

# Navigation and filter widgets must work in the existing rent page.
html = send(view, view.buttons["Mietforderungen"][0])
assert "Neue Mietforderung" in html
assert "Jahr" in html
view = View(html)
assert len(view.fields) > 3
html = send(view, 0)
assert "NAT Web session ended" in html
print("PASS: native Ada HTTP framing, fragmented requests, limits, origin checks, navigation, CRUD save, escaping, stale form and safe close")
