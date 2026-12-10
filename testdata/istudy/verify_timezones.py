"""Compare istudy CLI output across all five languages using shared fixtures.

Run after building the CLIs and TypeScript:
python3 testdata/istudy/verify_timezones.py --go /tmp/istudy_go \
    --rust rs/target/debug/istudy --zig zig/zig-out/bin/istudy
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta
import json
import math
import os
from pathlib import Path
import struct
import subprocess
import sys
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[2]


def compare(expected, actual, path="JSON"):
    if isinstance(expected, dict):
        assert isinstance(actual, dict) and expected.keys() == actual.keys(), path
        for key in expected:
            compare(expected[key], actual[key], f"{path}.{key}")
    elif isinstance(expected, (list, tuple)):
        assert isinstance(actual, (list, tuple)) and len(expected) == len(actual), path
        for i, (a, b) in enumerate(zip(expected, actual)):
            compare(a, b, f"{path}[{i}]")
    elif isinstance(expected, (int, float)) and not isinstance(expected, bool):
        assert isinstance(actual, (int, float)) and math.isclose(expected, actual, rel_tol=0, abs_tol=1e-13), (path, expected, actual)
    else:
        assert expected == actual, (path, expected, actual)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--filter", default="", help="Only run cases whose label contains this text")
    for language in ("go", "rust", "zig"):
        parser.add_argument(f"--{language}", required=True, type=lambda p: str(Path(p).resolve()))
    args = parser.parse_args()
    commands = {
        "go": [args.go], "rust": [args.rust], "zig": [args.zig],
        "python": [sys.executable, "-m", "py.cmd.istudy"],
        "typescript": ["node", "--loader", str(ROOT / "ts/loader.js"), str(ROOT / "ts/dist/cmd/istudy/main.js")],
    }
    fixtures = json.loads((ROOT / "testdata/istudy/timezones.json").read_text())
    jobs = []
    for case in fixtures["valid"] + fixtures["invalid"]:
        jobs.append((f'{case["zone"]}: {case["input"]}', {
            "data": {"file": "input.csv", "type": "scalar", "dataTimeZone": case["zone"]}, "indicators": [],
        }, case["input"] + ";1\n", case.get("expected"), "expected" not in case, None))

    indicators = [
        {"identifier": "simpleMovingAverage", "params": {"length": 3}, "key": "sma"},
        {"identifier": "bollingerBands", "params": {"length": 3}, "key": "bb"},
        {"identifier": "goertzelSpectrum", "params": {"length": 8, "minPeriod": 2, "maxPeriod": 8}, "key": "spectrum"},
        {"identifier": "movingMiniMax", "params": {"m": 1, "n": 5}, "key": "minimax"},
    ]
    for kind in ("scalar", "ohlcv", "trade", "quote"):
        rows = []
        for i in range(24):
            date = datetime(2026, 7, 15, 9) + timedelta(minutes=i)
            stamp = date.isoformat() + (".1234567+04:00" if kind == "trade" else "")
            price = 100 + (i % 7)
            numbers = {
                "scalar": [price], "trade": [price, 10],
                "ohlcv": [price - 1, price + 2, price - 2, price, 10],
                "quote": [price + 1, price - 1, 10, 20],
            }[kind]
            rows.append(stamp + ";" + ";".join(map(str, numbers)))
        data = {"file": "input.csv", "type": kind, "key": "input", "last": 8, "warmup": True}
        if kind in ("trade", "quote"):
            data.update(dataTimeZone="America/New_York", **{"from": "2026-07-15T13:02:00Z", "to": "2026-07-15T09:20:00"})
        jobs.append((kind + " output shapes/window/warmup", {"data": data, "indicators": indicators}, "\n".join(rows), None, False, None))
    for date, hours in [("2026-03-08", [0, 1, 3, 4, 12, 23]), ("2026-11-01", [0, 2, 3, 4, 12, 23])]:
        rows = "\n".join(f"{date}T{hour:02d}:59:59.9999999;{i+1}" for i, hour in enumerate(hours))
        jobs.append((date + " inclusive DST day", {
            "data": {"file": "input.csv", "type": "scalar", "dataTimeZone": "America/New_York", "from": date, "to": date},
            "indicators": [{"identifier": "simpleMovingAverage", "params": {"length": 2}}],
        }, rows, None, False, None))
    for value in (None, "", "local"):
        jobs.append((f"optional setting {value!r}", {"data": {"file": "input.csv", "type": "scalar", "dataTimeZone": value}, "indicators": []}, "2026-01-15T09:00:00;1", "2026-01-15T09:00:00", False, None))
    for value in (True, 123, [], {}):
        jobs.append((f"invalid setting type {value!r}", {"data": {"file": "input.csv", "type": "scalar", "dataTimeZone": value}, "indicators": []}, "2026-01-15T09:00:00;1", None, True, None))

    with TemporaryDirectory(prefix="istudy-timezones-") as temp:
        task_root = Path(temp)
        zone_root = task_root / "zoneinfo"
        zone_root.mkdir()
        # Synthetic TZif v2 files exercise POSIX rules not used by New York.
        header = b"TZif2" + bytes(15) + struct.pack(">6I", 0, 0, 0, 0, 2, 8)
        block = struct.pack(">iBBiBB", 0, 0, 0, 3600, 1, 4) + b"STD\0DST\0"
        for name, footer in {
            "Julian": "STD0DST,J60/2,J300/2",
            "Ordinal": "STD0DST,60/2,300/2",
            "Extended": "STD0DST,M3.5.0/-2,M10.5.0/26",
        }.items():
            (zone_root / name).write_bytes(header + block + header + block + b"\n" + footer.encode() + b"\n")
            rows = "\n".join(f"{year}-{day}T12:00:00;1" for year in (2027, 2028, 2060) for day in ("01-15", "03-01", "03-02", "07-15", "11-15"))
            jobs.append((f"TZDIR/{name} future rules", {"data": {"file": "input.csv", "type": "scalar", "dataTimeZone": name}, "indicators": []}, rows, None, False, zone_root))
        header_v1 = b"TZif\0" + bytes(15) + struct.pack(">6I", 0, 0, 0, 1, 1, 4)
        (zone_root / "Version1").write_bytes(header_v1 + struct.pack(">iBiBB", -1, 0, 19800, 0, 0) + b"STD\0")
        header_v3 = b"TZif3" + header[5:]
        (zone_root / "Version3").write_bytes(header_v3 + block + header_v3 + block + b"\nSTD0DST,M3.5.0/-2,M10.5.0/26\n")
        for name in ("Version1", "Version3"):
            rows = "1940-01-15T09:00:00;1\n2060-07-15T09:00:00;2"
            jobs.append((f"TZDIR/{name}", {"data": {"file": "input.csv", "type": "scalar", "dataTimeZone": name}, "indicators": []}, rows, None, False, zone_root))
        (zone_root / "Broken").write_bytes(b"invalid TZif")
        (zone_root / "BrokenFooter").write_bytes(header + block + header + block + b"\nSTD0DST,M13.1.0,M10.1.0\n")
        for name, error in [("Broken", True), ("BrokenFooter", True), ("local", False), ("UTC", False), ("+05:45", False), ("America/New_York", True)]:
            jobs.append((f"TZDIR missing/malformed {name}", {"data": {"file": "input.csv", "type": "scalar", "dataTimeZone": name}, "indicators": []}, "2026-01-15T09:00:00;1", None, error, zone_root))

        jobs = [job for job in jobs if args.filter in job[0]]
        runs = 0
        with ThreadPoolExecutor(max_workers=5) as pool:
            for host_zone in ("UTC", "Europe/Amsterdam"):
                for index, (label, cfg, content, expected_time, error, tzdir) in enumerate(jobs):
                    directory = task_root / f"{host_zone.replace('/', '-')}-{index}"
                    directory.mkdir()
                    settings = directory / "settings.json"
                    settings.write_text(json.dumps(cfg))
                    (directory / "input.csv").write_text(content)
                    environment = dict(os.environ, TZ=host_zone, TZDIR=str(tzdir or "/usr/share/zoneinfo"), PYTHONPATH=str(ROOT))

                    def execute(item):
                        language, command = item
                        output = directory / language
                        completed = subprocess.run(command + [str(settings), str(output) + "/"], cwd=ROOT, env=environment, capture_output=True, text=True, timeout=30)
                        if error:
                            assert completed.returncode != 0, (label, language, "expected error")
                            assert not (output / "study-data.json").exists(), (label, language, "partial output")
                            return None
                        assert completed.returncode == 0, (label, language, completed.stderr)
                        data = json.loads((output / "study-data.json").read_text())
                        layout = json.loads((output / "study-layout.json").read_text())
                        if expected_time:
                            assert next(iter(data["series"].values()))["data"][0]["time"] == expected_time, (label, language, data)
                        return data, layout

                    results = list(pool.map(execute, commands.items()))
                    for language, result in zip(commands, results):
                        if not error:
                            compare(results[0], result, f"{label}: {language}")
                    runs += len(commands)
                    if (index + 1) % 20 == 0:
                        print(f"{host_zone}: {index + 1}/{len(jobs)} cases passed", flush=True)
        print(f"Passed {len(jobs)} cases across five CLIs and two host zones ({runs} runs).", flush=True)

        subprocess.run(["node", "-e", "for(const s of ['2026-01-15T09:00:00','2026-07-15T09:00:00']) {if(new Date(s).getHours()!==9) process.exit(1);}"], env=dict(os.environ, TZ="Europe/Amsterdam"), check=True)
        print("Amsterdam browser date parsing preserves timezone-free clock times.", flush=True)


if __name__ == "__main__":
    main()
