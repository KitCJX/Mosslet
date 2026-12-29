"""Run against a packaged CLI, with a disposable save and no desktop session required."""
import concurrent.futures
import contextlib
import datetime
import http.client
import itertools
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
    env.pop("MOSSLET_LANGUAGE", None)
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

    def status_text(language=None):
        options = env if language is None else {**env, "MOSSLET_LANGUAGE": language}
        return subprocess.check_output([exe, "status"], text=True, env=options)

    original = (save / "garden.json").read_bytes()
    assert "Generation 1 · Egg · Meadow" in status_text()
    assert "Care for your pet from Terminal" in subprocess.check_output([exe, "help"], text=True, env=env)
    intro = cli("world")
    assert intro["activities"][0]["title"] == "Today"
    assert not any("\u0e00" <= ch <= "\u0e7f" for ch in json.dumps(intro, ensure_ascii=False))
    thai = subprocess.check_output([exe, "world", "today", "--json"], env={**env, "MOSSLET_LANGUAGE": "th"})
    assert json.loads(thai)["title"] == "วันนี้"
    assert "รุ่น 1 · ไข่ · ทุ่งหญ้า" in status_text("th")
    assert "Generation 1 · Egg · Meadow" in status_text("fr")
    assert (save / "garden.json").read_bytes() == original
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
            assert request("GET", "world")["activities"][0]["title"] == "Today"
            error = request("POST", "feed", {"food": "berry"}, 409)["error"]
            assert error["code"] == "stillAnEgg" and "hatch" in error["message"]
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

            # Reproduce a pre-expansion save and age only this disposable pet.
            path = save / "garden.json"
            world = json.loads(path.read_text())
            world["version"] = 1
            world.pop("land", None)
            world["pet"].pop("story", None)
            for field in ["born", "settled"]:
                world["pet"][field] -= 3600
            path.write_text(json.dumps(world))
            original_v1 = path.read_bytes()
            assert cli("world")["coins"] == 18 and path.read_bytes() == original_v1
            cli("feed", "berry")
            assert (save / "garden-v1.backup.json").read_bytes() == original_v1
            assert json.loads(path.read_text())["version"] == 2
            assert request("POST", "feed", {"food": "leaf"})["pet"]["meals"] == {"berry": 1, "leaf": 1}
            def move(action, expected=200):
                return request("POST", "do", {"action": action}, expected)

            def available(report):
                return {choice["id"] for group in report["activities"]
                        for choice in group["options"] if not choice.get("locked")}

            assert available(cli("world")) == available(request("GET", "world"))
            assert "fish" in available(cli("world"))
            request("POST", "do", {"action": "--help"}, 400)
            request("POST", "do", {"action": "parcel", "cost": 0}, 400)
            identical = path.read_bytes()
            assert move("invent", 409)["error"]["code"] == "unavailable"
            assert cli("do", "harvest", expected=3)["error"]["code"] == "unavailable"
            assert path.read_bytes() == identical
            assert move("fish")["game"] == "fish"
            for i, key in enumerate(["reel", "slack", "reel", "slack", "reel"]):
                report = move(key) if i % 2 else cli("do", key)
            assert report["inventory"]["fish"] == 1
            assert move("reward")["chapter"] == 1
            notes = cli("do", "train")["pattern"]
            assert move("hide")["pattern"] == []
            for note in notes:
                report = move("note" + str(note))
            assert report["courage"] == 1
            assert cli("do", "dig")["game"] == "dig"
            assert "game" not in move("quit-round")
            move("forage")
            cli("do", "cook-soup")
            move("sell-soup")
            cli("do", "buy-lamp")
            move("place-lamp")
            move("greet")
            assert cli("do", "invite-pip")["guest"] == "Pip"
            assert move("plant")["inventory"]["seed"] >= 1
            assert cli("do", "water")["plot"]["boosted"]
            assert move("go-grove")["trip"]["kind"] == "grove"
            move("return", 409)
            world = json.loads(path.read_text())
            for key in ("plot", "trip"):
                world["land"][key]["ready"] -= 7200
            path.write_text(json.dumps(world))

            def harvest(i):
                result = subprocess.run([exe, "--json", "do", "harvest"], env=env, capture_output=True)
                return result.returncode
            with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
                assert sorted(pool.map(harvest, range(6))) == [0, 3, 3, 3, 3, 3]
            assert move("return")["inventory"]["moonseed"] >= 1
            assert cli("world")["inventory"]["fruit"] == 3
            assert move("cook-pie")["inventory"]["pie"] == 1
            assert cli("do", "reward")["chapter"] == 2
            assert len(cli("world", "atlas")["description"]) > 40
            # Advance only a scheduled job in this disposable save. Each move still
            # goes through the packaged backend and its real validation.
            def finish(job):
                doc = json.loads(path.read_text())
                doc["land"][job]["ready"] -= 14400
                path.write_text(json.dumps(doc))

            assert move("reward")["chapter"] == 3
            assert cli("do", "reward")["chapter"] == 4
            move("buy-fish")
            move("buy-fish")
            move("gift")
            assert move("reward")["chapter"] == 5
            cli("do", "craft-boat")
            move("go-reef")
            finish("trip")
            assert cli("do", "return")["inventory"]["shell"] == 1
            assert move("reward")["chapter"] == 6
            notes = move("train")["pattern"]
            cli("do", "hide")
            for note in notes:
                cli("do", f"note{note}")
            move("go-peak")
            finish("trip")
            assert "detour" in available(cli("world"))
            cli("do", "detour")
            finish("trip")
            assert "kite" in move("return")["discoveries"]
            assert move("reward")["chapter"] == 7
            move("craft-lens")
            cli("do", "go-moon")
            finish("trip")
            move("return")
            assert cli("do", "reward")["chapter"] == 8
            move("nest")
            finish("nest")
            assert cli("do", "hatch")["companion"] in ("glowbug", "puff", "minnow")
            assert move("reward")["chapter"] == 9

            for action in ("plant-moon", "plant"):
                move(action)
                finish("plot")
                cli("do", "harvest")
            goal = move("jam")["pattern"][0]
            heat = {"stir": 1, "stoke": 3, "cool": -2}
            steps = next(seq for seq in itertools.product(heat, repeat=3)
                         if sum(heat[k] for k in seq) + 4 == goal)
            for step in steps:
                cli("do", step)
            assert request("GET", "world")["inventory"]["jam"] == 1
            # Simulate travel by shifting the pet’s lifetime and care timestamps.
            world = json.loads(path.read_text())
            for key in ("born", "settled", "fed", "played", "cleaned"):
                world["pet"][key] -= 48 * 3600
            path.write_text(json.dumps(world))
            assert cli("world")["illness"] == "dust"
            cells = move("scan")["cells"]
            assert len(cells) == 9 and sum(cells) == 1
            assert "illness" not in cli("do", f"heal{cells.index(1) + 1}")
            world = json.loads(path.read_text())
            world["pet"]["born"] -= 73 * 3600
            world["pet"]["settled"] -= 73 * 3600
            path.write_text(json.dumps(world))
            adult = cli("status")["pet"]
            assert adult["stage"] == "adult" and adult["form"] == "Coral Otter"
            assert "นากปะการัง" in status_text("th")
            assert request("GET", "status")["pet"]["form"] == "Coral Otter"
            mates = request("GET", "mates")
            assert len(mates) == 2 and cli("mates") == mates
            child = request("POST", "breed", {"mate": mates[0]["id"]})["pet"]
            assert cli("world")["decor"] == {"water": "lamp"}
            assert request("GET", "world")["inventory"]["pie"] == 1
            assert cli("family")["generations"][0]["childID"] == child["id"]
            assert request("GET", "family")["current"]["id"] == child["id"]
            assert child["generation"] == 2 and child["id"] != first["id"]
            request("POST", "breed", {"mate": mates[0]["id"]}, 409)
            assert len(cli("journal")["records"]) == 2
            assert sum(row["discovered"] for row in request("GET", "journal")["species"]) == 1
            # Simulate Songkran only in the disposable family's monotonic game clock.
            world = json.loads(path.read_text())
            swift_epoch = datetime.datetime(2001, 1, 1, tzinfo=datetime.timezone.utc)
            world["land"]["last"] = (datetime.datetime(2098, 4, 14, 12).astimezone() - swift_epoch).total_seconds()
            world["land"]["dates"].pop("keepsake-songkran", None)
            path.write_text(json.dumps(world))
            assert "Songkran" in cli("world", "festivals")["description"]
            before = path.read_bytes()
            assert move("wear-songkran", 409)["error"]["code"] == "unavailable"
            assert path.read_bytes() == before
            cli("clean")
            day = request("GET", "world")["festivals"]
            assert "songkran" in day["found"] and "songkran" in day["unlocked"]
            assert move("wear-songkran")["festivals"]["pinned"] == "songkran"
            assert "wear-auto" in available(cli("world"))
            assert "pinned" not in cli("do", "wear-auto")["festivals"]
        finally:
            server.terminate()
            server.wait(timeout=5)
    assert cli("status")["pet"]["id"] == child["id"]


with tempfile.TemporaryDirectory(prefix="mosslet-", dir="/tmp") as tmp:
    run(Path(tmp))
print("Passed headless CLI and HTTP gameplay, English and Thai reports, migration, nine chapters, festival outfits, lineage, 32 concurrent plays and 6 competing harvests.")
