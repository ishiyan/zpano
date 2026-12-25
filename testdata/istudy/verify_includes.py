"""Exercise settings inheritance through all five istudy executables."""

import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory


def write_settings(path: Path, settings: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(settings), encoding="utf-8")


def make_fixtures(root: Path) -> tuple[list[tuple[str, str]], list[tuple[str, str]]]:
    base_indicator = {"identifier": "simpleMovingAverage", "key": "shared-sma", "params": {"length": 2}}
    study_indicator = {"identifier": "simpleMovingAverage", "key": "study-sma", "params": {"length": 2}}
    common_data = {"file": "./prices.csv", "type": "scalar", "last": 1}
    common_layout = {
        "axisRight": True,
        "margin": {"left": 12, "right": 35},
        "pricePane": {"annotations": [{"type": "vline-daily", "times": [{"time": "20:00"}]}]},
    }
    write_settings(root / "shared/market/common.json", {
        "description": "Shared settings",
        "data": common_data,
        "layout": common_layout,
        "indicators": [base_indicator],
    })
    write_settings(root / "shared/middle.json", {
        "include": "market/common.json",
        "data": {"last": 2},
        "layout": {"margin": {"top": 7}, "pricePane": {"height": 250}},
    })

    for location, first_price in (("shared/market", 11), ("studies", 21)):
        csv = "".join(f"2026-12-11 09:{30 + index};{first_price + index}\n" for index in range(3))
        (root / location).mkdir(parents=True, exist_ok=True)
        (root / location / "prices.csv").write_text(csv, encoding="utf-8")

    write_settings(root / "studies/inherited.json", {
        "include": "../shared/middle.json",
        "description": "Local study",
        "data": {"last": None},
        "layout": {"axisRight": False, "margin": {"right": 0}, "pricePane": {"annotations": []}},
        "indicators": [study_indicator],
    })
    write_settings(root / "studies/inherited-flat.json", {
        "description": "Local study",
        "data": {"file": "../shared/market/prices.csv", "type": "scalar"},
        "layout": {
            "axisRight": False,
            "margin": {"left": 12, "right": 0, "top": 7},
            "pricePane": {"height": 250, "annotations": []},
        },
        "indicators": [study_indicator],
    })
    write_settings(root / "studies/override.json", {
        "include": str(root / "shared/middle.json"),
        "data": {"file": "./prices.csv"},
        "indicators": [],
    })
    write_settings(root / "studies/override-flat.json", {
        "description": "Shared settings",
        "data": {"file": "./prices.csv", "type": "scalar", "last": 2},
        "layout": {
            "axisRight": True,
            "margin": {"left": 12, "right": 35, "top": 7},
            "pricePane": {"height": 250, "annotations": common_layout["pricePane"]["annotations"]},
        },
        "indicators": [],
    })
    (root / "fallback.csv").write_text("2026-12-11 09:30;31\n", encoding="utf-8")
    write_settings(root / "shared/fallback.json", {"data": {"file": "fallback.csv", "type": "scalar"}})
    write_settings(root / "studies/fallback.json", {"include": "../shared/fallback.json", "indicators": []})
    write_settings(root / "studies/fallback-flat.json", {
        "data": {"file": str(root / "fallback.csv"), "type": "scalar"}, "indicators": [],
    })
    (root / "shared/market/subdir").mkdir()
    (root / "studies/market-link").symlink_to("../shared/market/subdir", target_is_directory=True)
    write_settings(root / "studies/symlink-parent.json", {"include": "market-link/../common.json"})
    write_settings(root / "studies/symlink-parent-flat.json", {
        "description": "Shared settings",
        "data": common_data | {"file": "../shared/market/prices.csv"},
        "layout": common_layout,
        "indicators": [base_indicator],
    })
    valid = [
        (f"studies/{name}.json", f"studies/{name}-flat.json")
        for name in ("inherited", "override", "fallback", "symlink-parent")
    ]

    invalid = []
    for index, include in enumerate(("", " \t\n", None, True, [], {})):
        path = f"invalid-include-{index}.json"
        write_settings(root / path, {"include": include})
        invalid.append((path, "include must be a nonblank path string"))

    # A relative include should fail even when that filename exists in the working directory.
    write_settings(root / "missing-base.json", {"data": common_data})
    write_settings(root / "studies/missing.json", {"include": "missing-base.json"})
    invalid.append(("studies/missing.json", str(Path("studies/missing-base.json"))))

    for name, contents in (("malformed", "{}, {}"), ("non-object", "[]")):
        (root / f"shared/{name}-base.json").write_text(contents, encoding="utf-8")
        write_settings(root / f"{name}.json", {"include": f"shared/{name}-base.json"})
        invalid.append((f"{name}.json", f"{name}-base.json"))

    write_settings(root / "direct-cycle.json", {"include": "./direct-cycle.json"})
    write_settings(root / "indirect-cycle.json", {"include": "shared/cycle-link.json"})
    write_settings(root / "shared/cycle-link.json", {"include": "../cycle-alias.json"})
    (root / "cycle-alias.json").symlink_to("indirect-cycle.json")
    invalid.extend((path, "include cycle") for path in ("direct-cycle.json", "indirect-cycle.json"))

    write_settings(root / "missing-indicators.json", {"include": "shared/middle.json", "indicators": None})
    write_settings(root / "unknown-field.json", {"include": "shared/middle.json", "data": {"File": "prices.csv"}})
    invalid.extend((("missing-indicators.json", "indicators"), ("unknown-field.json", "unknown")))
    return valid, invalid


def verify(
    command: list[str],
    root: Path,
    valid: list[tuple[str, str]],
    invalid: list[tuple[str, str]],
    env: dict[str, str],
) -> None:
    for settings, standalone in valid:
        documents = []
        for path in (settings, standalone):
            prefix = root / "output" / Path(path).stem
            result = subprocess.run(command + [path, str(prefix)], cwd=root, env=env, capture_output=True, text=True, timeout=30)
            if result.returncode != 0:
                raise AssertionError(f"{path}: {result.stderr}")
            documents.append([
                json.loads(Path(f"{prefix}-{name}.json").read_text(encoding="utf-8"))
                for name in ("data", "layout")
            ])
        if documents[0] != documents[1]:
            raise AssertionError(f"{settings}: study data or layout differs from {standalone}")

    for settings, diagnostic in invalid:
        prefix = root / "invalid-output" / Path(settings).stem
        result = subprocess.run(command + [settings, str(prefix)], cwd=root, env=env, capture_output=True, text=True, timeout=30)
        if result.returncode == 0 or diagnostic not in result.stderr.lower():
            raise AssertionError(f"{settings}: expected {diagnostic!r} in error, got {result.stderr!r}")
        if any(Path(f"{prefix}-{name}.json").exists() for name in ("data", "layout")):
            raise AssertionError(f"{settings}: invalid settings produced output")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("go", "rust", "zig"):
        parser.add_argument(f"--{name}", required=True, type=Path)
    args = parser.parse_args()
    repo = Path(__file__).resolve().parents[2]
    env = os.environ | {"PYTHONPATH": str(repo)}
    commands = {
        "Go": [str(args.go.resolve())],
        "Python": [sys.executable, "-m", "py.cmd.istudy"],
        "TypeScript": ["node", "--loader", str(repo / "ts/loader.js"), str(repo / "ts/dist/cmd/istudy/main.js")],
        "Zig": [str(args.zig.resolve())],
        "Rust": [str(args.rust.resolve())],
    }
    with TemporaryDirectory(prefix="istudy-includes-") as tmp:
        for language, command in commands.items():
            root = Path(tmp) / language
            valid, invalid = make_fixtures(root)
            try:
                verify(command, root, valid, invalid, env)
            except AssertionError as err:
                raise SystemExit(f"{language}: {err}") from err
            print(f"{language}: {len(valid)} valid and {len(invalid)} invalid include cases passed", flush=True)


if __name__ == "__main__":
    main()
