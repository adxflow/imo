"""Standalone NAT.Web API smoke tests; no GUI or database."""
import contextlib
import http.client
from pathlib import Path
import socket
import subprocess
import sys
import tempfile
import time
from urllib.parse import urlencode

ROOT = Path(__file__).resolve().parents[2]


def request(port, path, method="GET", body=None, headers=None, status=200, timeout=15):
    conn = http.client.HTTPConnection("127.0.0.1", port, timeout=timeout)
    try:
        conn.request(method, path, body=body, headers=headers or {})
        response = conn.getresponse()
        data = response.read()
        assert response.status == status, (path, method, response.status, status, data)
        if method != "HEAD" and status not in (204, 304):
            assert int(response.getheader("Content-Length")) == len(data)
        assert response.getheader("Connection") == "close"
        return data, dict((k.lower(), v) for k, v in response.getheaders())
    finally:
        conn.close()


@contextlib.contextmanager
def server(binary, port):
    # Do not accidentally probe or shut down an unrelated service.
    with socket.socket() as sock:
        sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        sock.bind(("127.0.0.1", port))
    with tempfile.TemporaryFile() as log:
        proc = subprocess.Popen([str(ROOT / "bin" / binary)], cwd=ROOT,
                                stdout=log, stderr=subprocess.STDOUT)
        failed = False
        try:
            for _ in range(50):
                if proc.poll() is not None:
                    raise RuntimeError(f"{binary} exited during startup: {proc.returncode}")
                try:
                    with socket.create_connection(("127.0.0.1", port), timeout=0.1):
                        break
                except OSError:
                    time.sleep(0.1)
            else:
                raise RuntimeError("Server did not start")
            yield proc
        except BaseException:
            failed = True
            raise
        finally:
            if proc.poll() is None:
                proc.terminate()
                try:
                    proc.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    proc.kill()
                    proc.wait(timeout=5)
            if failed:
                log.seek(0)
                print(log.read().decode(errors="replace"), file=sys.stderr)


def main():
    # Minimal example: Run with the default (null) Continue callback.
    with server("web_server", 8088):
        body, headers = request(8088, "/")
        assert body == b"<h1>Hello World!</h1>"
        assert headers["content-type"] == "text/html; charset=utf-8"

    # Standalone HTTP API: custom port, response metadata, data and lifecycle.
    with server("test_web_server", 8089) as proc:
        path = "/hello?" + urlencode({"name": "Ada + Ä"})
        body, headers = request(8089, path, headers={"X-Test": "case-insensitive"})
        assert body.decode() == "Hello Ada + Ä"
        assert headers["x-nat-test"] == "case-insensitive"
        head, head_headers = request(8089, path, method="HEAD")
        assert head == b""
        assert head_headers["content-length"] == str(len(body))

        payload = '{"text":"Ä + <&>"}'.encode("utf-8")
        for method in ("POST", "PUT", "PATCH", "DELETE"):
            body, headers = request(8089, "/echo", method, body=payload,
                                    headers={"Content-Type": "application/json"},
                                    status=201 if method == "POST" else 200)
            assert body == payload and headers["x-method"] == method
            assert headers["content-type"] == "application/json"

        body, headers = request(8089, "/echo", method="OPTIONS")
        assert body == b"" and headers["x-method"] == "OPTIONS"

        form = urlencode({"name": "Ada + Ä", "note": "<&>"}).encode("ascii")
        body, _ = request(8089, "/form?name=query", "POST", form,
                          {"Content-Type": "application/x-www-form-urlencoded"})
        assert body.decode() == "Ada + Ä|<&>"

        body, _ = request(8089, "/empty", status=204)
        assert body == b""
        request(8089, "/missing", status=404)
        request(8089, "/hello", headers={"Host": "example.invalid:8089"}, status=403)
        request(8089, "/hello", headers={"Origin": "https://example.invalid"}, status=403)
        request(8089, "/hello?name=%ZZ", status=400)
        request(8089, "/hello?name=1&name=2", status=400)
        # A handler replies before entering the nested loop, remains on
        # the same listener, then resumes without a second outer response.
        body, _ = request(8089, "/nested")
        assert body == b"nested started"
        request(8089, "/hello", status=404)
        for expected in (b"1", b"2"):
            body, _ = request(8089, "/nested-finish", "POST", body=b"")
            assert body == expected
        body, _ = request(8089, "/nested-count")
        assert body == b"2"

        request(8089, "/stop", "POST", body=b"")
        assert proc.wait(timeout=5) == 0

    # Failure inside a nested handler propagates and releases the listener.
    with server("test_web_server", 8089) as proc:
        assert request(8089, "/nested")[0] == b"nested started"
        try:
            request(8089, "/nested-raise")
        except (http.client.RemoteDisconnected, ConnectionResetError):
            pass
        else:
            raise AssertionError("Nested handler exception did not propagate")
        assert proc.wait(timeout=5) != 0
    with server("test_web_server", 8089) as proc:
        request(8089, "/stop", "POST", body=b"")
        assert proc.wait(timeout=5) == 0

    print("PASS: standalone NAT.Web, optional Continue, custom port, headers, methods, forms, JSON, HEAD, nested event loops, exception cleanup and shutdown")


if __name__ == "__main__":
    main()
