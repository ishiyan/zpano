from __future__ import annotations

import os
import sys

from .csv_parser import load_csv_file, parse_data_kind
from .study import (
    build_study,
    marshal_indented_json,
    parse_study_config,
    resolve_delimiter,
)

_STRIP_SUFFIXES = (
    "-data.json",
    "-layout.json",
    ".data.json",
    ".layout.json",
    ".json",
)


def resolve_input_file(settings_path: str, configured_path: str) -> str:
    if os.path.isabs(configured_path):
        return configured_path
    settings_dir = os.path.dirname(settings_path)
    from_settings_dir = (
        os.path.join(settings_dir, configured_path) if settings_dir != "" else configured_path
    )
    if os.path.exists(from_settings_dir):
        return from_settings_dir
    if os.path.exists(configured_path):
        return configured_path
    return from_settings_dir


def resolve_output_paths(output_arg: str) -> tuple[str, str]:
    trimmed = output_arg.strip()
    if trimmed == "":
        return "study-data.json", "study-layout.json"

    if trimmed.endswith("/") or trimmed.endswith(os.sep):
        return (
            os.path.join(trimmed, "study-data.json"),
            os.path.join(trimmed, "study-layout.json"),
        )
    if os.path.isdir(trimmed):
        return (
            os.path.join(trimmed, "study-data.json"),
            os.path.join(trimmed, "study-layout.json"),
        )

    for suffix in _STRIP_SUFFIXES:
        if trimmed.endswith(suffix):
            base = trimmed[: -len(suffix)]
            if base != "":
                trimmed = base
                break

    return trimmed + "-data.json", trimmed + "-layout.json"


def run(args: list[str]) -> None:
    if len(args) < 1 or len(args) > 2:
        raise ValueError("usage: istudy <settings.json> [output-prefix-or-dir]")

    settings_path = args[0]
    try:
        with open(settings_path, "r", encoding="utf-8") as handle:
            raw_settings = handle.read()
    except OSError as err:
        raise ValueError(f'read settings "{settings_path}": {err}') from err

    try:
        cfg = parse_study_config(raw_settings)
    except ValueError as err:
        raise ValueError(f"{settings_path}: {err}") from err

    delimiter = resolve_delimiter(cfg.data.delimiter)
    kind = parse_data_kind(cfg.data.type)
    csv_path = resolve_input_file(settings_path, cfg.data.file)
    records = load_csv_file(csv_path, kind, delimiter, cfg.data.has_header)
    data_doc, layout_doc = build_study(cfg, records)

    out_arg = args[1] if len(args) == 2 else ""
    data_out_path, layout_out_path = resolve_output_paths(out_arg)

    parent_dir = os.path.dirname(data_out_path)
    if parent_dir not in ("", "."):
        os.makedirs(parent_dir, exist_ok=True)

    with open(data_out_path, "w", encoding="utf-8") as data_handle:
        data_handle.write(marshal_indented_json(data_doc))

    with open(layout_out_path, "w", encoding="utf-8") as layout_handle:
        layout_handle.write(marshal_indented_json(layout_doc))

    print(f"wrote {data_out_path} and {layout_out_path}")


def main(argv: list[str] | None = None) -> int:
    cli_args = sys.argv[1:] if argv is None else argv
    try:
        run(cli_args)
    except Exception as err:
        print(f"istudy: {err}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
