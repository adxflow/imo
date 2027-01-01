"""Real, loopback-only NAT.Web response, failure and load tests.

No retries, no external traffic, no service dependency and no artificial
throughput threshold. The server is synchronous: parallel clients test its
accept queue and connection lifecycle, not simultaneous handler execution.
"""
from concurrent.futures import ThreadPoolExecutor
import http.client
import math
import os
from pathlib import Path
import select
import socket
import subprocess
import time
from urllib.parse import urlencode

from test_web_server import ROOT, request, server

PORT = 8089
HOST = b"Host: 127.0.0.1:8089\r\n"
CRLF = b"\r\n"
MAX_BODY = 256 * 1024
MAX_HEADER = 16 * 1024
FORM = (
    b"POST /form HTTP/1.1\r\n" + HOST
    + b"Content-Type: application/x-www-form-urlencoded\r\n"
)
BINARY = bytes(range(256))


def read_until_close(sock):
    chunks = []
    size = 0
    while True:
        chunk = sock.recv(65536)
        if not chunk:
            break
        size += len(chunk)
        assert size <= 2 * 1024 * 1024, "Unexpectedly oversized test response"
        chunks.append(chunk)
    return b"".join(chunks)


def raw_exchange(*chunks, status=200, head=False):
    """Check the wire response all the way through TCP EOF, not just HTTPResponse.read()."""
    with socket.create_connection(("127.0.0.1", PORT), timeout=15) as sock:
        for i, chunk in enumerate(chunks):
            sock.sendall(chunk)
            if i + 1 < len(chunks):
                time.sleep(0.02)
        wire = read_until_close(sock)
    header_block, sep, body = wire.partition(CRLF + CRLF)
    assert sep, f"Missing HTTP header boundary: {wire[:150]!r}"
    lines = header_block.split(CRLF)
    assert lines[0].startswith(f"HTTP/1.1 {status} ".encode("ascii")), lines[0]
    headers = {}
    for line in lines[1:]:
        name, sep, value = line.partition(b":")
        assert sep and name, line
        key = name.decode("ascii").lower()
        assert key not in headers, f"Duplicate response header: {key}"
        headers[key] = value.strip().decode("latin-1")
    assert headers["connection"].lower() == "close"
    assert headers["cache-control"] == "no-store"
    assert headers["x-frame-options"] == "DENY"
    assert headers["x-content-type-options"] == "nosniff"
    assert "frame-ancestors 'none'" in headers["content-security-policy"]
    assert "transfer-encoding" not in headers
    if head or status in (204, 304):
        assert body == b"", "A body was sent for a bodyless HTTP response"
        if status in (204, 304):
            assert "content-length" not in headers
    else:
        assert int(headers["content-length"]) == len(body), (headers, len(body))
    return body, headers


def get_wire(path, method=b"GET", extra=b""):
    return method + b" " + path + b" HTTP/1.1\r\n" + HOST + extra + CRLF


def form_wire(body):
    return FORM + b"Content-Length: " + str(len(body)).encode("ascii") + CRLF + CRLF + body


def request_count():
    return int(request(PORT, "/request-count")[0])


def response_tests():
    body, headers = raw_exchange(get_wire(b"/metadata"), status=202)
    assert body == "Antwort + Ä".encode("utf-8")
    assert headers["content-type"] == "text/plain; charset=utf-8"
    assert headers["x-nat-test"] == "replacement"

    body, headers = raw_exchange(get_wire(b"/redirect"), status=302)
    assert body == b"" and headers["location"] == "/hello?name=Ada"
    body, headers = raw_exchange(get_wire(b"/not-modified"), status=304)
    assert body == b"" and headers["etag"] == '"nat-test"'
    raw_exchange(get_wire(b"/empty"), status=204)
    body, headers = raw_exchange(get_wire(b"/missing", method=b"HEAD"), status=404, head=True)
    assert int(headers["content-length"]) == len(b"not found")

    target = b"/inspect?name=Ada%20%2B%20%C3%84"
    body, _ = raw_exchange(get_wire(target, extra=b"x-TeSt: Mixed Case\r\n"))
    expected = b"GET|/inspect|" + target + b"||Mixed Case|" + "Ada + Ä".encode("utf-8")
    assert body == expected, body

    # Response larger than socket chunks, including all 256 byte values.
    large = BINARY * 4096 + BINARY[:17]
    body, headers = raw_exchange(get_wire(b"/large"))
    assert body == large
    assert headers["content-type"] == "application/octet-stream"
    body, headers = raw_exchange(get_wire(b"/large", method=b"HEAD"), head=True)
    assert body == b"" and int(headers["content-length"]) == len(large)

    # Maximum permitted request body, byte for byte including NUL.
    body = BINARY * (MAX_BODY // len(BINARY))
    echoed, headers = request(PORT, "/binary-echo", "POST", body,
                              {"Content-Type": "application/octet-stream"})
    assert echoed == body and headers["content-type"] == "application/octet-stream"

    # Explicitly fragment the request line, header terminator and body.
    payload = BINARY * 128 + b"!"
    header = (b"POST /binary-echo HTTP/1.1\r\n" + HOST
              + b"Content-Type: application/octet-stream\r\n"
              + b"Content-Length: " + str(len(payload)).encode("ascii") + CRLF + CRLF)
    echoed, _ = raw_exchange(header[:2], header[2:-1], header[-1:] + payload[:11],
                             payload[11:4103], payload[4103:])
    assert echoed == payload

    # Exact maximum header size (including the final blank line).
    prefix = b"GET /hello?name=limit HTTP/1.1\r\n" + HOST + b"X-Pad: "
    body, _ = raw_exchange(prefix + b"x" * (MAX_HEADER - len(prefix) - 4) + CRLF + CRLF)
    assert body == b"Hello limit"
    print("PASS: real response framing, status/headers, HEAD/204/304, 1 MiB binary response, "
          "256 KiB body, fragmented data and exact header limit", flush=True)


def rejection_tests():
    before = request_count()
    prefix = b"GET /hello HTTP/1.1\r\n" + HOST + b"X-Pad: "
    invalid = [
        (b"GET / HTTP/2.0\r\n" + HOST + CRLF, 400),
        (b"GET http://127.0.0.1:8089/ HTTP/1.1\r\n" + HOST + CRLF, 400),
        (b"GET / HTTP/1.1\r\n\r\n", 403),
        (b"GET / HTTP/1.1\r\nHost: example.invalid:8089\r\n\r\n", 403),
        (get_wire(b"/hello", extra=b"Origin: https://example.invalid\r\n"), 403),
        (get_wire(b"/hello", extra=HOST), 400),
        (get_wire(b"/hello", extra=b" folded: invalid\r\n"), 400),
        (get_wire(b"/hello", extra=b"Bad-Header\r\n"), 400),
        (get_wire(b"/hello", extra=b"X-Test: a\x00b\r\n"), 400),
        (get_wire(b"/hello", extra=b"Transfer-Encoding: chunked\r\n"), 400),
        (get_wire(b"/hello", extra=b"Content-Encoding: gzip\r\n"), 400),
        (get_wire(b"/hello", extra=b"Expect: 100-continue\r\n"), 417),
        (get_wire(b"/hello", extra=b"Content-Length: 0\r\ncontent-length: 0\r\n"), 400),
        (get_wire(b"/hello", extra=b"Content-Length: -1\r\n"), 400),
        (get_wire(b"/hello", extra=b"Content-Length: 1x\r\n"), 400),
        (get_wire(b"/hello", extra=b"Content-Length: 1\r\n"), 400),
        (FORM + CRLF, 411),
        (FORM + b"Content-Length: 262145\r\n\r\n", 413),
        (FORM + b"Content-Length: 9999999999999999999999999\r\n\r\n", 413),
        (prefix + b"x" * (MAX_HEADER - len(prefix)), 431),
        (get_wire(b"/hello?name=%GG"), 400),
        (get_wire(b"/hello?name=%00"), 400),
        (get_wire(b"/hello?name=1&name=2"), 400),
        (form_wire(b"name=%"), 400),
        (form_wire(b"name=%00"), 400),
        (form_wire(b"name=a&name=b"), 400),
        (form_wire(b"no-equals"), 400),
    ]
    for wire, status in invalid:
        raw_exchange(wire, status=status)
    _, headers = raw_exchange(get_wire(b"/hello", method=b"TRACE"), status=405)
    assert headers["allow"] == "GET, POST, PUT, PATCH, DELETE, HEAD, OPTIONS"
    # Both counter queries are dispatched; none of the rejected requests may reach the handler.
    assert request_count() == before + 1, "Rejected request reached the application"
    print(f"PASS: {len(invalid) + 1} malformed/forbidden requests; no application dispatch", flush=True)


def connection_tests():
    before = request_count()
    incomplete = (
        b"GET /hello HTTP/1.1\r\n" + HOST,  # no terminating blank line
        FORM + b"Content-Length: 200\r\n\r\nname=partial",  # incomplete body
    )
    for data in incomplete:
        with socket.create_connection(("127.0.0.1", PORT), timeout=8) as sock:
            sock.sendall(data)
            # The receive timeout/overall deadline must close a stalled request.
            # The current transport can close silently or return 408.
            try:
                reply = read_until_close(sock)
            except ConnectionResetError:
                reply = b""
            assert not reply or reply.startswith(b"HTTP/1.1 408 "), reply[:100]
        # An orderly early disconnect must also be handled without dispatch.
        with socket.create_connection(("127.0.0.1", PORT), timeout=8) as sock:
            sock.sendall(data)
    # Even regular fragments cannot extend the total request deadline.
    with socket.create_connection(("127.0.0.1", PORT), timeout=8) as sock:
        start = time.monotonic()
        sock.sendall(b"GET /hello HTTP/1.1\r\n" + HOST + b"X-Pad: ")
        reply = b""
        try:
            while time.monotonic() - start < 8:
                if select.select([sock], [], [], 0.5)[0]:
                    reply = read_until_close(sock)
                    break
                sock.sendall(b"x")
            else:
                raise AssertionError("Fragmented request exceeded its total deadline")
        except (ConnectionResetError, BrokenPipeError):
            pass
        assert 4 <= time.monotonic() - start < 8, "Unexpected total request deadline"
        assert not reply or reply.startswith(b"HTTP/1.1 408 "), reply[:100]
    assert request_count() == before + 1, "Incomplete request reached the application"

    # A client may go away while a large response is being written.
    with socket.create_connection(("127.0.0.1", PORT), timeout=8) as sock:
        sock.sendall(get_wire(b"/large"))
        assert sock.recv(128), "Expected response to start"
    assert request(PORT, "/hello?name=recovered")[0] == b"Hello recovered"
    print("PASS: stalled headers/body, total read deadline, early disconnects, abandoned response and recovery", flush=True)


def env_int(name, default, minimum, maximum):
    value = int(os.environ.get(name, str(default)))
    if not minimum <= value <= maximum:
        raise ValueError(f"{name} must be between {minimum} and {maximum}")
    return value


def fd_count(pid):
    try:
        return len(list(Path(f"/proc/{pid}/fd").iterdir()))
    except (OSError, PermissionError):
        return None


def rss_kib(pid):
    try:
        for line in Path(f"/proc/{pid}/status").read_text().splitlines():
            if line.startswith("VmRSS:"):
                return int(line.split()[1])
    except OSError:
        pass
    return None


def load_one(i):
    # Unique request/response data catches lost, duplicated or crossed responses.
    token = f"req-{i:08d}"
    payload = (BINARY * (1 + i % 8)) if i % 2 else b""
    method = "POST" if i % 2 else "GET"
    started = time.perf_counter()
    body, headers = request(PORT, "/load?" + urlencode({"id": token}), method,
                            body=payload if method == "POST" else None,
                            headers={"Content-Type": "application/octet-stream"} if payload else None)
    elapsed = time.perf_counter() - started
    assert body == token.encode("ascii") + b"|" + payload, token
    assert headers["x-request-id"] == token, (token, headers)
    assert headers["content-type"] == "application/octet-stream"
    return elapsed


def phase(label, latencies, elapsed):
    values = sorted(latencies)

    def percentile(p):
        return values[max(0, math.ceil(len(values) * p) - 1)] * 1000

    print(f"PASS: {label}: {len(values):,} requests, {elapsed:.2f} s, "
          f"{len(values) / max(elapsed, 1e-9):,.1f} req/s; "
          f"p50 {percentile(.50):.2f} ms, p95 {percentile(.95):.2f} ms, "
          f"p99 {percentile(.99):.2f} ms, max {values[-1] * 1000:.2f} ms",
          flush=True)


def load_tests(proc):
    count = env_int("NAT_HTTP_REQUESTS", 10000, 2, 1000000)
    workers = min(env_int("NAT_HTTP_WORKERS", 8, 1, 16), count - count // 2)
    assert int(request(PORT, "/load-count")[0]) == 0
    time.sleep(0.1)
    fds_before, rss_before = fd_count(proc.pid), rss_kib(proc.pid)

    sequential = count // 2
    started = time.perf_counter()
    sequential_times = [load_one(i) for i in range(sequential)]
    phase("sequential load", sequential_times, time.perf_counter() - started)

    def client(index):
        return [load_one(i) for i in range(sequential + index, count, workers)]

    started = time.perf_counter()
    with ThreadPoolExecutor(max_workers=workers) as pool:
        parallel_times = [t for result in pool.map(client, range(workers)) for t in result]
    phase(f"{workers} parallel clients", parallel_times, time.perf_counter() - started)

    assert len(sequential_times) + len(parallel_times) == count
    assert int(request(PORT, "/load-count")[0]) == count, "Server-side request count mismatch"
    assert proc.poll() is None, "Server stopped during load"
    assert request(PORT, "/hello?name=after-load")[0] == b"Hello after-load"
    # Linux-specific idle descriptor check. Report RSS, but do not assume a
    # particular memory allocator or impose a hardware-dependent RSS limit.
    if fds_before is not None:
        for _ in range(40):
            fds_after = fd_count(proc.pid)
            if fds_after is not None and fds_after <= fds_before:
                break
            time.sleep(0.05)
        else:
            raise AssertionError(f"Open descriptors did not return to baseline: {fds_before} -> {fds_after}")
        print(f"PASS: idle file descriptors {fds_before} -> {fds_after}", flush=True)
    else:
        print("SKIP: Linux /proc file descriptor measurement unavailable", flush=True)
    rss_after = rss_kib(proc.pid)
    if rss_before is not None and rss_after is not None:
        print(f"INFO: server RSS {rss_before:,} -> {rss_after:,} KiB", flush=True)
    print(f"PASS: all {count:,} requests matched exact responses and server count", flush=True)


def lifecycle_tests():
    binary = ROOT / "bin/test_web_server"
    # An occupied port must fail cleanly without affecting the first server.
    with server("test_web_server", PORT) as proc:
        duplicate = subprocess.run([str(binary)], cwd=ROOT, capture_output=True, timeout=5)
        assert duplicate.returncode != 0, "Duplicate listener unexpectedly started"
        assert b"Cannot start NAT Web" in duplicate.stderr, duplicate.stderr
        assert request(PORT, "/hello?name=still-running")[0] == b"Hello still-running"
        assert request(PORT, "/stop", "POST", body=b"")[0] == b"stopped"
        assert proc.wait(timeout=5) == 0

    # A time-based Continue callback must also stop a server with no clients.
    # No readiness connection is made: this specifically tests idle Accept.
    with socket.socket() as sock:
        sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        sock.bind(("127.0.0.1", PORT))
    idle = subprocess.run([str(binary), "--idle-stop"], cwd=ROOT,
                          capture_output=True, timeout=5)
    assert idle.returncode == 0, idle.stderr
    assert b"NAT Web:" in idle.stdout, idle.stdout
    print("PASS: duplicate listener failure and idle Continue shutdown", flush=True)

    # Callback exceptions must propagate, release the listener and close the client.
    with server("test_web_server", PORT) as proc:
        try:
            request(PORT, "/raise")
        except (http.client.RemoteDisconnected, ConnectionResetError):
            pass
        else:
            raise AssertionError("Callback exception did not terminate request")
        assert proc.wait(timeout=5) != 0, "Expected unhandled callback failure"
    # Re-bind the same port twice after the exceptional exit and stop normally.
    for _ in range(2):
        with server("test_web_server", PORT) as proc:
            assert request(PORT, "/hello?name=restarted")[0] == b"Hello restarted"
            assert request(PORT, "/stop", "POST", body=b"")[0] == b"stopped"
            assert proc.wait(timeout=5) == 0
    print("PASS: handler exception propagation, cleanup, two rebinds and graceful shutdown", flush=True)


def main():
    with server("test_web_server", PORT) as proc:
        response_tests()
        rejection_tests()
        connection_tests()
        load_tests(proc)
        assert request(PORT, "/stop", "POST", body=b"")[0] == b"stopped"
        assert proc.wait(timeout=5) == 0
    lifecycle_tests()
    print("PASS: NAT.Web real HTTP response, robustness and load suite", flush=True)


if __name__ == "__main__":
    main()
