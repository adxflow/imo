"""Real IPv4 TCP interoperability and stress tests for the standalone Ada module."""
from concurrent.futures import ThreadPoolExecutor
import contextlib
import os
from pathlib import Path
import select
import socket
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
BIN = Path(os.environ.get("NAT_NET_BIN_DIR", ROOT / "bin/net/enabled"))
HOST = "127.0.0.1"
TIMEOUT = 15
BINARY = bytes(range(256))


def env_int(name, default, low, high):
    value = int(os.environ.get(name, str(default)))
    if not low <= value <= high:
        raise ValueError(f"{name} must be in {low}..{high}")
    return value


def read_exact(sock, size):
    data = bytearray()
    while len(data) < size:
        chunk = sock.recv(min(size - len(data), 65536))
        if not chunk:
            raise AssertionError(f"Unexpected EOF: {len(data)}/{size} bytes")
        data.extend(chunk)
    return bytes(data)


def echo_one(port, data, fragment=False):
    with socket.create_connection((HOST, port), timeout=TIMEOUT) as sock:
        if fragment:
            # Exercise arbitrary fragments independent of TCP receive boundaries.
            step = 173
            for i in range(0, len(data), step):
                part = data[i:i + step]
                sock.sendall(part)
                assert read_exact(sock, len(part)) == part
        else:
            sock.sendall(data)
            assert read_exact(sock, len(data)) == data
        sock.shutdown(socket.SHUT_WR)
        assert sock.recv(1) == b"", "Expected EOF after half-close"


@contextlib.contextmanager
def ada_server(connections):
    with tempfile.TemporaryFile() as log:
        proc = subprocess.Popen(
            [str(BIN / "net_echo_server"), "0", str(connections)],
            cwd=ROOT, stdout=subprocess.PIPE, stderr=log,
        )
        failed = False
        try:
            # Read the actual ephemeral port published by the server, no race
            # with a separately reserved/released port or other local service.
            assert select.select([proc.stdout], [], [], 5)[0], "Server startup timed out"
            line = proc.stdout.readline().decode("ascii").strip()
            assert line.startswith("PORT:"), line
            port = int(line.split(":", 1)[1])
            assert 0 < port < 65536
            yield proc, port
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
            if proc.stdout:
                proc.stdout.close()
            if failed:
                log.seek(0)
                print(log.read().decode(errors="replace"))


def fd_count(pid):
    try:
        return len(list(Path(f"/proc/{pid}/fd").iterdir()))
    except OSError:
        return None


def rss_kib(pid):
    try:
        for line in Path(f"/proc/{pid}/status").read_text().splitlines():
            if line.startswith("VmRSS:"):
                return int(line.split()[1])
    except OSError:
        pass
    return None


def ada_client_against_python():
    # The Ada client must also work against an independent TCP implementation.
    with socket.socket() as listener:
        listener.bind((HOST, 0))
        listener.listen(1)
        listener.settimeout(5)
        proc = subprocess.Popen(
            [str(BIN / "net_echo_client"), str(listener.getsockname()[1])],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE,
        )
        try:
            with listener.accept()[0] as sock:
                sock.settimeout(5)
                message = b"Hello NAT.Net!"
                assert read_exact(sock, len(message)) == message
                # Ada must half-close its write direction before reading our reply.
                assert sock.recv(1) == b"", "Ada client did not send EOF"
                for part in (message[:1], message[1:4], message[4:]):
                    sock.sendall(part)
                    time.sleep(0.01)
            out, err = proc.communicate(timeout=5)
            assert proc.returncode == 0, err.decode(errors="replace")
            assert out.strip() == message
        finally:
            if proc.poll() is None:
                proc.kill()
                proc.communicate(timeout=5)
    print("PASS: Ada client half-close and reply against independent Python TCP listener", flush=True)


def large_ada_send():
    """One Ada Send of >1 MiB, receiving a fragmented reply from Python."""
    pattern = BINARY * 4096 + BINARY[:37]
    with socket.socket() as listener:
        listener.bind((HOST, 0))
        listener.listen(1)
        listener.settimeout(5)
        proc = subprocess.Popen(
            [str(BIN / "net_echo_client"), str(listener.getsockname()[1]), str(len(pattern))],
            stdout=subprocess.PIPE, stderr=subprocess.PIPE,
        )
        try:
            with listener.accept()[0] as sock:
                sock.settimeout(10)
                # The peer drains the entire send before responding, so it
                # cannot deadlock with an echo server's outstanding writes.
                assert read_exact(sock, len(pattern)) == pattern
                assert sock.recv(1) == b"", "Ada client did not half-close"
                for i in range(0, len(pattern), 4093):
                    sock.sendall(pattern[i:i + 4093])
            out, err = proc.communicate(timeout=10)
            assert proc.returncode == 0, err.decode(errors="replace")
            assert out.strip() == b"Binary echo OK"
        finally:
            if proc.poll() is None:
                proc.kill()
                proc.communicate(timeout=5)
    print("PASS: single >1 MiB Ada Send and independent fragmented binary reply", flush=True)


def stress():
    count = env_int("NAT_NET_REQUESTS", 2000, 2, 1000000)
    workers = min(env_int("NAT_NET_WORKERS", 8, 1, 16), count - count // 2)
    # Five initial connections + the exact load count + a final recovery check.
    with ada_server(count + 6) as (proc, port):
        before = fd_count(proc.pid)
        ada = subprocess.run([str(BIN / "net_echo_client"), str(port)],
                             capture_output=True, timeout=10)
        assert ada.returncode == 0, ada.stderr.decode(errors="replace")
        assert ada.stdout.strip() == b"Hello NAT.Net!"
        echo_one(port, BINARY * 4096 + b"\x00\xff", fragment=True)
        echo_one(port, b"")
        # A stalled connection is timed out, then the server accepts the next one.
        with socket.create_connection((HOST, port), timeout=8) as sock:
            assert sock.recv(1) == b"", "Idle connection was not closed on timeout"
        with socket.create_connection((HOST, port), timeout=TIMEOUT) as sock:
            sock.sendall(b"disconnect immediately")
        print("PASS: Ada/Python interoperability, >1 MiB binary stream, half-close, idle and early disconnect", flush=True)

        # Wait until the sequential server has released the abandoned socket.
        time.sleep(0.15)
        rss_before = rss_kib(proc.pid)

        def one(i):
            token = f"net-{i:08d}|".encode("ascii")
            echo_one(port, token + BINARY * (1 + i % 8))

        sequential = count // 2
        t = time.perf_counter()
        for i in range(sequential):
            one(i)
        elapsed = time.perf_counter() - t
        print(f"PASS: {sequential:,} sequential connections; {sequential / max(elapsed, 1e-9):,.0f}/s", flush=True)

        def client(index):
            for i in range(sequential + index, count, workers):
                one(i)

        t = time.perf_counter()
        with ThreadPoolExecutor(max_workers=workers) as pool:
            list(pool.map(client, range(workers)))
        elapsed = time.perf_counter() - t
        print(f"PASS: {count - sequential:,} connections, {workers} concurrent clients; "
              f"{(count - sequential) / max(elapsed, 1e-9):,.0f}/s", flush=True)
        assert proc.poll() is None, "Server stopped during load"
        if before is not None:
            for _ in range(40):
                after = fd_count(proc.pid)
                if after is not None and after <= before:
                    break
                time.sleep(0.05)
            else:
                raise AssertionError(f"Socket descriptors leaked: {before} -> {after}")
            print(f"PASS: idle descriptors {before} -> {after}", flush=True)
        rss_after = rss_kib(proc.pid)
        if rss_before is not None and rss_after is not None:
            print(f"INFO: RSS {rss_before:,} -> {rss_after:,} KiB", flush=True)
        echo_one(port, b"after load")
        assert proc.wait(timeout=5) == 0, "Server did not finish exact connection count"
    print(f"PASS: all {count:,} binary echoes matched and server shut down", flush=True)


if __name__ == "__main__":
    ada_client_against_python()
    large_ada_send()
    stress()
