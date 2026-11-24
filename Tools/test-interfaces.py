"""Run against a packaged CLI, with a disposable save and no desktop session required."""
import concurrent.futures
import contextlib
import http.client
import json
import os
from pathlib import Path
import socket
import subprocess
import sys
import tempfile
import time

exe = str(Path(sys.argv[1]).resolve())


class UnixHTTP(http.client.HTTPConnection):
    def connect(self):
        self.sock = socket.socket(socket.AF_UNIX)
        self.sock.settimeout(5)
        self.sock.connect(self.host)


def run(save):
    env = {**os.environ, "MOSSLET_SAVE_DIRECTORY": str(save)}
    sock = save / "api.sock"

    def cli(*args, expected=0):
        result = subprocess.run([exe, "--json", *args], capture_output=True, env=env, timeout=10)
        assert result.returncode == expected, (args, result.returncode, result.stderr)
        return json.loads(result.stderr if expected else result.stdout)

    def request(method, path, body=None, expected=200):
        with contextlib.closing(UnixHTTP(str(sock))) as conn:
            encoded = None if body is None else json.dumps(body).encode()
            conn.request(method, "/v1/" + path, encoded, {"Content-Type": "application/json"})
            reply = conn.getresponse()
            data = reply.read()
            assert reply.status == expected, (path, reply.status, data)
            return json.loads(data)

    # Reading creates a first pet when only the CLI is installed/running.
    first = cli("status")["pet"]
    assert first["stage"] == "egg"
    with subprocess.Popen([exe, "serve"], env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE) as server:
        try:
            for _ in range(150):
                if sock.exists():
                    break
                if server.poll() is not None:
                    raise AssertionError(server.stderr.read())
                time.sleep(.02)
            assert (sock.stat().st_mode & 0o777) == 0o600
            assert request("GET", "status")["pet"]["id"] == first["id"]
            assert request("GET", "mates") == []
            assert request("POST", "feed", {"food": "berry"}, 409)["error"]["code"] == "stillAnEgg"
            assert request("GET", "missing", expected=404)["error"]["code"] == "not_found"
            request("GET", "play", expected=405)
            request("POST", "move", {"habitat": "ocean"}, 400)
            request("POST", "play", {"extra": 1}, 400)
            assert cli("feed", "leaf", expected=3)["error"]["code"] == "stillAnEgg"

            def mixed_play(i):
                return cli("play") if i % 2 else request("POST", "play", {})
            with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
                list(pool.map(mixed_play, range(32)))
            assert cli("status")["pet"]["plays"] == 32
            request("POST", "move", {"habitat": "water"})
            assert cli("status")["pet"]["habitat"] == "water"
            cli("clean")
            assert request("GET", "journal")["records"][0]["cleans"] == 1

            # Set age only in this disposable v1 save to exercise the multi-day lifecycle.
            path = save / "garden.json"
            world = json.loads(path.read_text())
            for field in ["born", "settled"]:
                world["pet"][field] -= 3600
            path.write_text(json.dumps(world))
            cli("feed", "berry")
            assert request("POST", "feed", {"food": "leaf"})["pet"]["meals"] == {"berry": 1, "leaf": 1}
            world = json.loads(path.read_text())
            world["pet"]["born"] -= 73 * 3600
            world["pet"]["settled"] -= 73 * 3600
            path.write_text(json.dumps(world))
            assert cli("status")["pet"]["stage"] == "adult"
            mates = request("GET", "mates")
            assert len(mates) == 2 and cli("mates") == mates
            child = request("POST", "breed", {"mate": mates[0]["id"]})["pet"]
            assert cli("family")["generations"][0]["childID"] == child["id"]
            assert request("GET", "family")["current"]["id"] == child["id"]
            assert child["generation"] == 2 and child["id"] != first["id"]
            request("POST", "breed", {"mate": mates[0]["id"]}, 409)
            assert len(cli("journal")["records"]) == 2
            assert sum(row["discovered"] for row in request("GET", "journal")["species"]) == 1
        finally:
            server.terminate()
            server.wait(timeout=5)
    assert cli("status")["pet"]["id"] == child["id"]


with tempfile.TemporaryDirectory(prefix="mosslet-", dir="/tmp") as tmp:
    run(Path(tmp))
print("Passed headless CLI and HTTP gameplay, v1 save, lineage, errors and 32 concurrent actions.")
