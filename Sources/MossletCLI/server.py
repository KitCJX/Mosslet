"""HTTP transport for the native Mosslet command API, on a private Unix socket."""
import fcntl
import json
import os
from pathlib import Path
import socketserver
import stat
import subprocess
import sys
from http.server import BaseHTTPRequestHandler

READS = {"world", "status", "mates", "journal", "family"}
WRITES = {"do": "action", "feed": "food", "move": "habitat", "breed": "mate", "play": None, "clean": None}


class Request(BaseHTTPRequestHandler):
    server_version = "Mosslet/1"
    timeout = 5

    def log_message(self, *_):
        pass

    def reply(self, status, data):
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(data)

    def problem(self, status, code, message):
        payload = {"error": {"code": code, "message": message}}
        self.reply(status, json.dumps(payload, ensure_ascii=False).encode())

    def dispatch(self):
        verb = self.path.removeprefix("/v1/") if self.path.startswith("/v1/") else ""
        if verb not in READS and verb not in WRITES:
            return self.problem(404, "not_found", "Unknown API route")
        if (self.command == "GET") != (verb in READS):
            return self.problem(405, "method_not_allowed", "Use GET to read and POST to play")
        args = []
        if self.command == "POST":
            if self.headers.get("Transfer-Encoding"):
                return self.problem(400, "invalid_request", "Use Content-Length")
            try:
                length = int(self.headers.get("Content-Length", "0"))
            except ValueError:
                return self.problem(400, "invalid_request", "Invalid Content-Length")
            if not 0 <= length <= 4096:
                return self.problem(413, "body_too_large", "Request body limit is 4096 bytes")
            if length and self.headers.get_content_type() != "application/json":
                return self.problem(415, "invalid_content_type", "Use application/json")
            try:
                body = json.loads(self.rfile.read(length)) if length else {}
            except (ValueError, RecursionError):
                return self.problem(400, "invalid_request", "Invalid JSON")
            key = WRITES[verb]
            if not isinstance(body, dict) or set(body) != ({key} if key else set()):
                return self.problem(400, "invalid_request", f"Expected {key or 'an empty object'}")
            if key:
                value = body[key]
                if not isinstance(value, str) or not value or not value.isascii() or value.startswith("-") or "\x00" in value:
                    return self.problem(400, "invalid_request", f"Invalid {key}")
                args = [value]
        try:
            result = subprocess.run([self.server.cli, "--json", verb, *args], capture_output=True)
        except OSError:
            return self.problem(503, "backend_unavailable", "Cannot start the native backend")
        if result.returncode == 0:
            return self.reply(200, result.stdout)
        status = {2: 400, 3: 409, 4: 503}.get(result.returncode, 500)
        try:
            json.loads(result.stderr)
        except ValueError:
            return self.problem(500, "backend_error", "Native backend failed")
        self.reply(status, result.stderr)

    do_GET = do_POST = dispatch


class Server(socketserver.ThreadingMixIn, socketserver.UnixStreamServer):
    daemon_threads = True


def serve(path, cli):
    os.umask(0o077)
    path.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    with open(path.with_suffix(".lock"), "a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            sys.exit("Mosslet API is already running for this save")
        if os.path.lexists(path):
            if not stat.S_ISSOCK(path.lstat().st_mode):
                sys.exit(f"Path exists and is not a socket: {path}")
            path.unlink()
        with Server(str(path), Request) as server:
            path.chmod(0o600)
            server.cli = cli
            try:
                print(f'Mosslet API ready. curl --unix-socket "{path}" http://localhost/v1/status', flush=True)
                while True:
                    server.handle_request()  # Block in accept until a client arrives.
            finally:
                path.unlink(missing_ok=True)


if __name__ == "__main__":
    try:
        serve(Path(sys.argv[1]), sys.argv[2])
    except KeyboardInterrupt:
        pass
    except OSError as error:
        sys.exit(f"Mosslet API: {error}")
