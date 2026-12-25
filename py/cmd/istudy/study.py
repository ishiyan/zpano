from __future__ import annotations

from dataclasses import dataclass, field
from enum import IntEnum
import json
import math
import os
from typing import Any, Optional

from py.cmd.icalc.main import _IDENTIFIER_MAP, _convert_params
from py.entities.bar import Bar
from py.entities.quote import Quote
from py.entities.scalar import Scalar
from py.entities.trade import Trade
from py.indicators.core.descriptors import descriptor_of
from py.indicators.core.indicator import Indicator
from py.indicators.core.outputs.band import Band
from py.indicators.core.outputs.heatmap import Heatmap
from py.indicators.core.outputs.levels import Levels
from py.indicators.core.outputs.polyline import Polyline
from py.indicators.core.outputs.shape import Shape
from py.indicators.core.pane import Pane
from py.indicators.core.role import Role
from py.indicators.factory.factory import create_indicator

from .layout import merge_layout, viewer_options
from .timezone import DataTimeZone
from .csv_parser import (
    resolve_filter,
    resolve_records,
    CsvRecord,
    DataKind,
    data_kind_series_type,
    parse_data_kind,
)

_DEFAULT_LINE_PALETTE = [
    "#2196F3",
    "#FF9800",
    "#4CAF50",
    "#ef5350",
    "#9C27B0",
    "#00BCD4",
    "#795548",
    "#607D8B",
]

_DEFAULT_BAND_PALETTE = [
    "rgba(33,150,243,0.12)",
    "rgba(255,152,0,0.12)",
    "rgba(76,175,80,0.12)",
    "rgba(156,39,176,0.12)",
    "rgba(0,188,212,0.12)",
]

_DEFAULT_AREA_PALETTE = [
    "rgba(38,166,154,0.35)",
    "rgba(33,150,243,0.30)",
    "rgba(255,152,0,0.30)",
    "rgba(156,39,176,0.30)",
]

_TOP_KEYS = {"description", "data", "layout", "indicators"}
_DATA_KEYS = {
    "dataTimeZone",
    "file",
    "type",
    "delimiter",
    "hasHeader",
    "key",
    "mnemonic",
    "description",
    "from",
    "to",
    "last",
    "warmup",
}
_INDICATOR_KEYS = {
    "identifier",
    "params",
    "key",
    "pane",
    "horizontals",
    "outputs",
}
_HORIZONTAL_KEYS = {"value", "color", "width", "dash"}
_OUTPUT_OVERRIDE_KEYS = {
    "enabled",
    "key",
    "mnemonic",
    "pane",
    "group",
    "renderAs",
    "baseline",
    "color",
    "width",
    "dash",
    "interpolation",
    "gradient",
    "invertGradient",
    "horizontals",
}


class PaneDestination(IntEnum):
    PRICE = 1
    OWN = 2
    NONE = 3


@dataclass
class HorizontalSpec:
    value: float
    color: str = ""
    width: float = 0.0
    dash: str = ""


@dataclass
class OutputOverride:
    enabled: Optional[bool] = None
    key: str = ""
    mnemonic: str = ""
    pane: str = ""
    group: str = ""
    render_as: str = ""
    baseline: Optional[float] = None
    color: str = ""
    width: Optional[float] = None
    dash: str = ""
    interpolation: str = ""
    gradient: Any = None
    invert_gradient: Optional[bool] = None
    horizontals: list[HorizontalSpec] = field(default_factory=list)


@dataclass
class IndicatorConfig:
    identifier: str
    params: Optional[dict[str, Any]] = None
    key: str = ""
    pane: str = ""
    horizontals: list[HorizontalSpec] = field(default_factory=list)
    outputs: dict[str, OutputOverride] = field(default_factory=dict)


@dataclass
class DataConfig:
    data_time_zone: str = "local"
    file: str = ""
    type: str = ""
    delimiter: str = ""
    has_header: bool = False
    key: str = ""
    mnemonic: str = ""
    description: str = ""
    from_ts: Optional[str] = None
    to_ts: Optional[str] = None
    last: Optional[int] = None
    warmup: Optional[bool] = None


@dataclass
class LayoutOptions:
    viewer_options: dict[str, Any] = field(default_factory=dict)
    width: Any = None
    width_min: Optional[int] = None
    width_max: Optional[int] = None
    axis_left: Optional[bool] = None
    axis_right: Optional[bool] = None
    crosshair: Optional[bool] = None
    volume_in_price_pane: Optional[bool] = None
    linear_view: str = ""
    nav: Optional[bool] = None
    time_ticks_format: str = ""
    time_annotation_format: str = ""
    time_ticks: Optional[int] = None
    price_pane_height: Any = None
    indicator_pane_height: Any = None
    heatmap_pane_height: Any = None
    interpolation: str = ""


@dataclass
class StudyConfig:
    description: str
    data: DataConfig
    layout: LayoutOptions
    indicators: list[IndicatorConfig]


@dataclass
class _PreliminaryOutput:
    output_idx: int
    mnemonic: str
    description: str
    out_shape: Shape
    role: Optional[Role]
    dest: PaneDestination
    override: OutputOverride
    has_override: bool


@dataclass
class _ResolvedOutputSpec:
    indicator_idx: int
    output_idx: int
    series_key: str
    mnemonic: str
    description: str
    output_shape: Shape
    role: Optional[Role]
    target_pane: PaneDestination
    group_key: str
    override: OutputOverride
    has_override: bool


def _check_allowed_keys(obj: dict[str, Any], allowed: set[str], context: str) -> None:
    for key in obj:
        if key not in allowed:
            raise ValueError(f'decode config: unknown field "{key}" in {context}')


def _expect_str(obj: dict[str, Any], key: str, default: str = "") -> str:
    val = obj.get(key)
    if val is None:
        return default
    if not isinstance(val, str):
        raise ValueError(f"decode config: {key} must be a string")
    return val


def _expect_opt_str(obj: dict[str, Any], key: str) -> Optional[str]:
    if key not in obj or obj[key] is None:
        return None
    val = obj[key]
    if not isinstance(val, str):
        raise ValueError(f"decode config: {key} must be a string or null")
    return val


def _expect_bool(obj: dict[str, Any], key: str, default: bool = False) -> bool:
    if key not in obj or obj[key] is None:
        return default
    val = obj[key]
    if not isinstance(val, bool):
        raise ValueError(f"decode config: {key} must be a boolean")
    return val


def _expect_opt_bool(obj: dict[str, Any], key: str) -> Optional[bool]:
    if key not in obj or obj[key] is None:
        return None
    val = obj[key]
    if not isinstance(val, bool):
        raise ValueError(f"decode config: {key} must be a boolean or null")
    return val


def _expect_opt_int(obj: dict[str, Any], key: str) -> Optional[int]:
    if key not in obj or obj[key] is None:
        return None
    val = obj[key]
    if isinstance(val, bool) or not isinstance(val, int):
        raise ValueError(f"decode config: {key} must be an integer or null")
    return val


def _expect_num(obj: dict[str, Any], key: str, default: float = 0.0) -> float:
    if key not in obj or obj[key] is None:
        return default
    val = obj[key]
    if isinstance(val, bool) or not isinstance(val, (int, float)):
        raise ValueError(f"decode config: {key} must be a number")
    fval = float(val)
    if not math.isfinite(fval):
        raise ValueError(f"decode config: {key} must be finite")
    return fval


def _expect_opt_num(obj: dict[str, Any], key: str) -> Optional[float]:
    if key not in obj or obj[key] is None:
        return None
    val = obj[key]
    if isinstance(val, bool) or not isinstance(val, (int, float)):
        raise ValueError(f"decode config: {key} must be a number or null")
    fval = float(val)
    if not math.isfinite(fval):
        raise ValueError(f"decode config: {key} must be finite")
    return fval


def _parse_horizontals(raw_list: Any, context: str) -> list[HorizontalSpec]:
    if raw_list is None:
        return []
    if not isinstance(raw_list, list):
        raise ValueError(f"decode config: {context}.horizontals must be an array")
    specs: list[HorizontalSpec] = []
    for idx, item in enumerate(raw_list):
        if not isinstance(item, dict):
            raise ValueError(f"decode config: {context}.horizontals[{idx}] must be an object")
        _check_allowed_keys(item, _HORIZONTAL_KEYS, f"{context}.horizontals[{idx}]")
        specs.append(
            HorizontalSpec(
                value=_expect_num(item, "value", 0.0),
                color=_expect_str(item, "color", ""),
                width=_expect_num(item, "width", 0.0),
                dash=_expect_str(item, "dash", ""),
            )
        )
    return specs


def _parse_output_override(raw_obj: Any, context: str) -> OutputOverride:
    if not isinstance(raw_obj, dict):
        raise ValueError(f"decode config: {context} must be an object")
    _check_allowed_keys(raw_obj, _OUTPUT_OVERRIDE_KEYS, context)
    return OutputOverride(
        enabled=_expect_opt_bool(raw_obj, "enabled"),
        key=_expect_str(raw_obj, "key", ""),
        mnemonic=_expect_str(raw_obj, "mnemonic", ""),
        pane=_expect_str(raw_obj, "pane", ""),
        group=_expect_str(raw_obj, "group", ""),
        render_as=_expect_str(raw_obj, "renderAs", ""),
        baseline=_expect_opt_num(raw_obj, "baseline"),
        color=_expect_str(raw_obj, "color", ""),
        width=_expect_opt_num(raw_obj, "width"),
        dash=_expect_str(raw_obj, "dash", ""),
        interpolation=_expect_str(raw_obj, "interpolation", ""),
        gradient=raw_obj.get("gradient"),
        invert_gradient=_expect_opt_bool(raw_obj, "invertGradient"),
        horizontals=_parse_horizontals(raw_obj.get("horizontals"), context),
    )


def parse_study_config(raw_json: str | bytes) -> StudyConfig:
    return parse_study_settings(decode_study_settings(raw_json))


def _reject_json_constant(constant: str) -> None:
    raise ValueError(f"decode config: invalid JSON constant {constant}")


def decode_study_settings(raw_json: str | bytes) -> dict[str, Any]:
    text = raw_json.decode("utf-8") if isinstance(raw_json, bytes) else raw_json
    stripped = text.lstrip()
    if stripped == "":
        raise ValueError("decode config: empty JSON input")

    decoder = json.JSONDecoder(parse_constant=_reject_json_constant)
    try:
        root, end_idx = decoder.raw_decode(stripped, 0)
    except json.JSONDecodeError as err:
        raise ValueError(f"decode config: {err}") from err

    if stripped[end_idx:].strip() != "":
        raise ValueError("decode config: unexpected trailing JSON content")

    if not isinstance(root, dict):
        raise ValueError("decode config: top-level JSON value must be an object")
    return root


def parse_study_settings(root: dict[str, Any]) -> StudyConfig:
    _check_allowed_keys(root, _TOP_KEYS, "root")

    description = _expect_str(root, "description", "")

    raw_data = root.get("data")
    if raw_data is None:
        data_obj: dict[str, Any] = {}
    elif isinstance(raw_data, dict):
        data_obj = raw_data
    else:
        raise ValueError("decode config: data must be an object")
    _check_allowed_keys(data_obj, _DATA_KEYS, "data")

    data_cfg = DataConfig(
        data_time_zone=_expect_str(data_obj, "dataTimeZone", "local"),
        file=_expect_str(data_obj, "file", ""),
        type=_expect_str(data_obj, "type", ""),
        delimiter=_expect_str(data_obj, "delimiter", ""),
        has_header=_expect_bool(data_obj, "hasHeader", False),
        key=_expect_str(data_obj, "key", ""),
        mnemonic=_expect_str(data_obj, "mnemonic", ""),
        description=_expect_str(data_obj, "description", ""),
        from_ts=_expect_opt_str(data_obj, "from"),
        to_ts=_expect_opt_str(data_obj, "to"),
        last=_expect_opt_int(data_obj, "last"),
        warmup=_expect_opt_bool(data_obj, "warmup"),
    )

    if data_cfg.file.strip() == "":
        raise ValueError("data.file is required")
    if data_cfg.type.strip() == "":
        raise ValueError("data.type is required")
    if data_cfg.last is not None and data_cfg.last <= 0:
        raise ValueError("data.last must be greater than 0")

    raw_layout = root.get("layout")
    if raw_layout is None:
        layout_obj: dict[str, Any] = {}
    elif isinstance(raw_layout, dict):
        layout_obj = raw_layout
    else:
        raise ValueError("decode config: layout must be an object")

    layout_opts = LayoutOptions(
        viewer_options=viewer_options(layout_obj),
        width=layout_obj.get("width"),
        width_min=_expect_opt_int(layout_obj, "widthMin"),
        width_max=_expect_opt_int(layout_obj, "widthMax"),
        axis_left=_expect_opt_bool(layout_obj, "axisLeft"),
        axis_right=_expect_opt_bool(layout_obj, "axisRight"),
        crosshair=_expect_opt_bool(layout_obj, "crosshair"),
        volume_in_price_pane=_expect_opt_bool(layout_obj, "volumeInPricePane"),
        linear_view=_expect_str(layout_obj, "linearView", ""),
        nav=_expect_opt_bool(layout_obj, "nav"),
        time_ticks_format=_expect_str(layout_obj, "timeTicksFormat", ""),
        time_annotation_format=_expect_str(layout_obj, "timeAnnotationFormat", ""),
        time_ticks=_expect_opt_int(layout_obj, "timeTicks"),
        price_pane_height=layout_obj.get("pricePaneHeight"),
        indicator_pane_height=layout_obj.get("indicatorPaneHeight"),
        heatmap_pane_height=layout_obj.get("heatmapPaneHeight"),
        interpolation=_expect_str(layout_obj, "interpolation", ""),
    )

    if "indicators" not in root or root["indicators"] is None:
        raise ValueError("indicators is required")
    raw_indicators = root["indicators"]
    if not isinstance(raw_indicators, list):
        raise ValueError("decode config: indicators must be an array")

    indicators: list[IndicatorConfig] = []
    for ind_idx, raw_ind in enumerate(raw_indicators):
        if not isinstance(raw_ind, dict):
            raise ValueError(f"decode config: indicators[{ind_idx}] must be an object")
        _check_allowed_keys(raw_ind, _INDICATOR_KEYS, f"indicators[{ind_idx}]")
        ident_name = _expect_str(raw_ind, "identifier", "")
        raw_params = raw_ind.get("params")
        params_dict: Optional[dict[str, Any]] = None
        if raw_params is not None:
            if not isinstance(raw_params, dict):
                raise ValueError(f"decode config: indicators[{ind_idx}].params must be an object")
            params_dict = raw_params

        raw_outputs = raw_ind.get("outputs")
        outputs_map: dict[str, OutputOverride] = {}
        if raw_outputs is not None:
            if not isinstance(raw_outputs, dict):
                raise ValueError(f"decode config: indicators[{ind_idx}].outputs must be an object")
            for out_key, out_val in raw_outputs.items():
                outputs_map[out_key] = _parse_output_override(
                    out_val, f"indicators[{ind_idx}].outputs[{out_key}]"
                )

        indicators.append(
            IndicatorConfig(
                identifier=ident_name,
                params=params_dict,
                key=_expect_str(raw_ind, "key", ""),
                pane=_expect_str(raw_ind, "pane", ""),
                horizontals=_parse_horizontals(
                    raw_ind.get("horizontals"), f"indicators[{ind_idx}]"
                ),
                outputs=outputs_map,
            )
        )

    return StudyConfig(
        description=description,
        data=data_cfg,
        layout=layout_opts,
        indicators=indicators,
    )


def resolve_delimiter(raw: str) -> str:
    if raw == "":
        return ";"
    if len(raw) != 1:
        raise ValueError(f'data.delimiter must be a single character, got "{raw}"')
    return raw


def _parse_pane_destination(raw: str, fallback: Pane) -> PaneDestination:
    lowered = raw.strip().lower()
    if lowered == "":
        if fallback == Pane.PRICE:
            return PaneDestination.PRICE
        return PaneDestination.OWN
    if lowered == "price":
        return PaneDestination.PRICE
    if lowered == "own":
        return PaneDestination.OWN
    if lowered == "none":
        return PaneDestination.NONE
    raise ValueError(f'invalid pane "{raw}" (expected price, own, or none)')


def _select_window_indices(
    records: list[CsvRecord], cfg: DataConfig, zone: Optional[DataTimeZone] = None
) -> tuple[list[int], list[int]]:
    zone = zone or DataTimeZone(cfg.data_time_zone)
    from_time = None
    if cfg.from_ts is not None and cfg.from_ts.strip() != "":
        try:
            from_time = resolve_filter(cfg.from_ts, zone)
        except ValueError as err:
            raise ValueError(f'invalid data.from "{cfg.from_ts}": {err}') from err

    to_time = None
    if cfg.to_ts is not None and cfg.to_ts.strip() != "":
        try:
            to_time = resolve_filter(cfg.to_ts, zone, True)
        except ValueError as err:
            raise ValueError(f'invalid data.to "{cfg.to_ts}": {err}') from err

    if from_time is not None and to_time is not None and from_time > to_time:
        raise ValueError("data.from must not be after data.to")

    window_indices: list[int] = []
    for idx, rec in enumerate(records):
        ts = rec.timestamp
        if from_time is not None and ts < from_time:
            continue
        if to_time is not None and ts > to_time:
            continue
        window_indices.append(idx)

    if cfg.last is not None and len(window_indices) > cfg.last:
        window_indices = window_indices[len(window_indices) - cfg.last :]

    warmup = True if cfg.warmup is None else cfg.warmup
    if not warmup or len(window_indices) == 0:
        return window_indices, window_indices

    last_window_idx = window_indices[-1]
    feed_indices: list[int] = []
    for idx in range(last_window_idx + 1):
        if to_time is not None and records[idx].timestamp > to_time:
            continue
        feed_indices.append(idx)

    return window_indices, feed_indices


def _update_indicator_with_record(
    indicator: Indicator, kind: DataKind, rec: CsvRecord
) -> list[Any]:
    if kind == DataKind.OHLCV and rec.bar is not None:
        return indicator.update_bar(
            Bar(
                rec.bar.time,
                rec.bar.open,
                rec.bar.high,
                rec.bar.low,
                rec.bar.close,
                rec.bar.volume,
            )
        )
    if kind == DataKind.TRADE and rec.trade is not None:
        return indicator.update_trade(
            Trade(rec.trade.time, rec.trade.price, rec.trade.volume)
        )
    if kind == DataKind.QUOTE and rec.quote is not None:
        return indicator.update_quote(
            Quote(
                rec.quote.time,
                rec.quote.bid_price,
                rec.quote.ask_price,
                rec.quote.bid_size,
                rec.quote.ask_size,
            )
        )
    if rec.scalar is not None:
        return indicator.update_scalar(Scalar(rec.scalar.time, rec.scalar.value))
    return []


def _slugify_identifier(raw: str) -> str:
    parts: list[str] = []
    prev_dash = False
    for char in raw.strip().lower():
        if ("a" <= char <= "z") or ("0" <= char <= "9") or char == "_":
            parts.append(char)
            prev_dash = False
        elif char == "%":
            if len(parts) > 0 and not prev_dash:
                parts.append("-")
            parts.append("pct")
            prev_dash = False
        else:
            if len(parts) > 0 and not prev_dash:
                parts.append("-")
                prev_dash = True
    return "".join(parts).strip("-")


def _derive_primary_key(cfg: DataConfig) -> str:
    trimmed = cfg.key.strip()
    if trimmed != "":
        return trimmed
    base = os.path.basename(cfg.file)
    stem, _ = os.path.splitext(base)
    slug = _slugify_identifier(stem)
    return slug if slug != "" else "price"


def _derive_output_key(
    indicator_key: str,
    indicator_mnemonic: str,
    output_mnemonic: str,
    output_idx: int,
    output_count: int,
    override: OutputOverride,
) -> str:
    trimmed_ov_key = override.key.strip()
    if trimmed_ov_key != "":
        return trimmed_ov_key
    trimmed_ind_key = indicator_key.strip()
    if trimmed_ind_key != "":
        if output_count <= 1:
            return trimmed_ind_key
        if output_mnemonic.startswith(indicator_mnemonic):
            raw_suffix = output_mnemonic[len(indicator_mnemonic) :]
            suffix = _slugify_identifier(raw_suffix)
            if suffix != "":
                return f"{trimmed_ind_key}-{suffix}"
        return f"{trimmed_ind_key}-{output_idx}"
    slug = _slugify_identifier(output_mnemonic)
    return slug if slug != "" else f"series-{output_idx}"


def _allocate_unique_key(candidate: str, used: set[str]) -> str:
    if candidate not in used:
        used.add(candidate)
        return candidate
    counter = 2
    while True:
        suffixed = f"{candidate}-{counter}"
        if suffixed not in used:
            used.add(suffixed)
            return suffixed
        counter += 1


def _resolve_own_pane_group_key(
    ind_idx: int,
    out_idx: int,
    out_shape: Shape,
    role: Optional[Role],
    explicit_group: str,
    overlay_heatmap_and_lines: bool,
    has_own_oscillator: bool,
    has_own_bounded_oscillator: bool,
) -> str:
    trimmed_group = explicit_group.strip()
    if trimmed_group != "":
        return f"custom:{trimmed_group}"

    if overlay_heatmap_and_lines and out_shape in (Shape.HEATMAP, Shape.SCALAR):
        return f"ind:{ind_idx}:heatmap_overlay"

    if out_shape == Shape.HEATMAP:
        return f"ind:{ind_idx}:heatmap:{out_idx}"

    bucket = "other"
    if role in (Role.OSCILLATOR, Role.HISTOGRAM):
        bucket = "oscillator"
    elif role == Role.BOUNDED_OSCILLATOR:
        bucket = "bounded_oscillator"
    elif role in (Role.SIGNAL, Role.ENVELOPE):
        if has_own_bounded_oscillator and not has_own_oscillator:
            bucket = "bounded_oscillator"
        elif has_own_oscillator:
            bucket = "oscillator"
        elif has_own_bounded_oscillator:
            bucket = "bounded_oscillator"
        else:
            bucket = "signal_envelope"
    elif role == Role.DIRECTIONAL:
        bucket = "directional"
    elif role == Role.VOLATILITY:
        bucket = "volatility"
    elif role == Role.CYCLE_PERIOD:
        bucket = "cycle_period"
    elif role == Role.CYCLE_PHASE:
        bucket = "cycle_phase"
    elif role == Role.REGIME_FLAG:
        bucket = "regime_flag"
    elif role == Role.REVERSAL:
        bucket = "reversal"
    elif role == Role.CORRELATION:
        bucket = "correlation"
    elif role == Role.VOLUME_FLOW:
        bucket = "volume_flow"
    elif role == Role.FRACTAL_DIMENSION:
        bucket = "fractal_dimension"
    elif role in (Role.DISTRIBUTION, Role.POLYLINE, Role.SUPPORT_RESISTANCE):
        bucket = "distribution"

    return f"ind:{ind_idx}:{bucket}"


def _resolve_output_specs(
    configs: list[IndicatorConfig],
    indicators: list[Indicator],
    used_keys: set[str],
) -> list[_ResolvedOutputSpec]:
    all_specs: list[_ResolvedOutputSpec] = []

    for ind_idx, ind in enumerate(indicators):
        cfg = configs[ind_idx]
        meta = ind.metadata()
        desc = descriptor_of(meta.identifier)

        output_count = len(meta.outputs)
        if desc is not None and len(desc.outputs) > output_count:
            output_count = len(desc.outputs)

        for raw_key in cfg.outputs:
            try:
                parsed_idx = int(raw_key)
            except ValueError as err:
                raise ValueError(
                    f'indicator[{ind_idx}] ({cfg.identifier}): invalid output index "{raw_key}" (valid 0..{max(output_count - 1, 0)})'
                ) from err
            if str(parsed_idx) != raw_key or parsed_idx < 0 or parsed_idx >= output_count:
                raise ValueError(
                    f'indicator[{ind_idx}] ({cfg.identifier}): invalid output index "{raw_key}" (valid 0..{max(output_count - 1, 0)})'
                )

        prelim: list[_PreliminaryOutput] = []
        own_heatmap_count = 0
        own_scalar_count = 0
        has_own_oscillator = False
        has_own_bounded_oscillator = False

        for out_idx in range(output_count):
            out_shape = Shape.SCALAR
            out_role: Optional[Role] = None
            out_pane = Pane.OWN
            mnemonic = f"{meta.mnemonic}[{out_idx}]"
            description = meta.description

            if out_idx < len(meta.outputs):
                out_meta = meta.outputs[out_idx]
                if out_meta.mnemonic != "":
                    mnemonic = out_meta.mnemonic
                if out_meta.description != "":
                    description = out_meta.description
                out_shape = out_meta.shape

            if desc is not None and out_idx < len(desc.outputs):
                out_desc = desc.outputs[out_idx]
                out_shape = out_desc.shape
                out_role = out_desc.role
                out_pane = out_desc.pane

            key_str = str(out_idx)
            has_ov = key_str in cfg.outputs
            ov = cfg.outputs[key_str] if has_ov else OutputOverride()
            if has_ov and ov.enabled is not None and not ov.enabled:
                continue

            pane_choice = ov.pane if (has_ov and ov.pane != "") else cfg.pane
            try:
                dest = _parse_pane_destination(pane_choice, out_pane)
            except ValueError as err:
                raise ValueError(
                    f"indicator[{ind_idx}] ({cfg.identifier}) output {out_idx}: {err}"
                ) from err

            if has_ov and ov.render_as != "" and ov.render_as not in ("line", "lineArea"):
                raise ValueError(
                    f'indicator[{ind_idx}] ({cfg.identifier}) output {out_idx}: invalid renderAs "{ov.render_as}" (expected line or lineArea)'
                )

            if dest == PaneDestination.OWN and (not has_ov or ov.group == ""):
                if out_shape == Shape.HEATMAP:
                    own_heatmap_count += 1
                if out_shape == Shape.SCALAR:
                    own_scalar_count += 1
                if out_role == Role.OSCILLATOR:
                    has_own_oscillator = True
                if out_role == Role.BOUNDED_OSCILLATOR:
                    has_own_bounded_oscillator = True

            prelim.append(
                _PreliminaryOutput(
                    output_idx=out_idx,
                    mnemonic=mnemonic,
                    description=description,
                    out_shape=out_shape,
                    role=out_role,
                    dest=dest,
                    override=ov,
                    has_override=has_ov,
                )
            )

        overlay_heatmap_and_lines = own_heatmap_count == 1 and own_scalar_count > 0

        for item in prelim:
            display_mnemonic = item.mnemonic
            if item.has_override and item.override.mnemonic.strip() != "":
                display_mnemonic = item.override.mnemonic.strip()

            base_key = _derive_output_key(
                cfg.key,
                meta.mnemonic,
                item.mnemonic,
                item.output_idx,
                output_count,
                item.override,
            )
            series_key = _allocate_unique_key(base_key, used_keys)

            group_key = ""
            if item.dest == PaneDestination.OWN:
                group_key = _resolve_own_pane_group_key(
                    ind_idx,
                    item.output_idx,
                    item.out_shape,
                    item.role,
                    item.override.group,
                    overlay_heatmap_and_lines,
                    has_own_oscillator,
                    has_own_bounded_oscillator,
                )

            all_specs.append(
                _ResolvedOutputSpec(
                    indicator_idx=ind_idx,
                    output_idx=item.output_idx,
                    series_key=series_key,
                    mnemonic=display_mnemonic,
                    description=item.description,
                    output_shape=item.out_shape,
                    role=item.role,
                    target_pane=item.dest,
                    group_key=group_key,
                    override=item.override,
                    has_override=item.has_override,
                )
            )

    return all_specs


def _is_finite(val: float) -> bool:
    return math.isfinite(val)


def _json_num(val: int | float) -> int | float:
    if isinstance(val, bool):
        return int(val)
    if isinstance(val, int):
        return val
    if math.isfinite(val) and val.is_integer() and -9007199254740991.0 <= val <= 9007199254740991.0:
        return int(val)
    return val


def _nullable_num(val: float) -> Optional[int | float]:
    if not _is_finite(val):
        return None
    return _json_num(val)


def _build_series_entry_dict(
    series_type: str,
    mnemonic: str,
    description: str,
    data: list[Any],
    annotation_type: str = "",
) -> dict[str, Any]:
    entry: dict[str, Any] = {"type": series_type}
    if mnemonic != "":
        entry["mnemonic"] = mnemonic
    if description != "":
        entry["description"] = description
    if annotation_type != "":
        entry["annotationType"] = annotation_type
    entry["data"] = data
    return entry


def _build_primary_series_data(
    kind: DataKind,
    records: list[CsvRecord],
    window_indices: list[int],
    window_times: list[str],
) -> list[dict[str, Any]]:
    points: list[dict[str, Any]] = []
    if kind == DataKind.OHLCV:
        for pos, rec_idx in enumerate(window_indices):
            rec = records[rec_idx]
            assert rec.bar is not None
            point: dict[str, Any] = {
                "time": window_times[pos],
                "open": _json_num(rec.bar.open),
                "high": _json_num(rec.bar.high),
                "low": _json_num(rec.bar.low),
                "close": _json_num(rec.bar.close),
            }
            if rec.has_bar_volume:
                point["volume"] = _json_num(rec.bar.volume)
            points.append(point)
        return points

    if kind == DataKind.TRADE:
        for pos, rec_idx in enumerate(window_indices):
            rec = records[rec_idx]
            assert rec.trade is not None
            point = {
                "time": window_times[pos],
                "price": _json_num(rec.trade.price),
            }
            if rec.has_trade_volume:
                point["volume"] = _json_num(rec.trade.volume)
            points.append(point)
        return points

    if kind == DataKind.QUOTE:
        for pos, rec_idx in enumerate(window_indices):
            rec = records[rec_idx]
            assert rec.quote is not None
            point = {
                "time": window_times[pos],
                "askPrice": _json_num(rec.quote.ask_price),
                "bidPrice": _json_num(rec.quote.bid_price),
            }
            if rec.has_quote_sizes:
                point["askSize"] = _json_num(rec.quote.ask_size)
                point["bidSize"] = _json_num(rec.quote.bid_size)
            points.append(point)
        return points

    if kind == DataKind.SCALAR:
        for pos, rec_idx in enumerate(window_indices):
            rec = records[rec_idx]
            assert rec.scalar is not None
            points.append(
                {
                    "time": window_times[pos],
                    "value": _json_num(rec.scalar.value),
                }
            )
        return points

    return points


def _build_indicator_series_entry(
    spec: _ResolvedOutputSpec,
    emitted_outputs: list[list[list[Any]]],
    window_indices: list[int],
    window_times: list[str],
) -> dict[str, Any]:
    if spec.output_shape == Shape.BAND:
        band_points: list[dict[str, Any]] = []
        for pos in range(len(window_indices)):
            row_out = emitted_outputs[pos][spec.indicator_idx]
            upper_val: Optional[int | float] = None
            lower_val: Optional[int | float] = None
            if spec.output_idx < len(row_out):
                candidate = row_out[spec.output_idx]
                if isinstance(candidate, Band) and not candidate.is_empty():
                    upper_val = _nullable_num(candidate.upper)
                    lower_val = _nullable_num(candidate.lower)
            band_points.append(
                {
                    "time": window_times[pos],
                    "upper": upper_val,
                    "lower": lower_val,
                }
            )
        return _build_series_entry_dict(
            "band", spec.mnemonic, spec.description, band_points
        )

    if spec.output_shape == Shape.HEATMAP:
        heatmap_points: list[dict[str, Any]] = []
        fallback_first = 0.0
        fallback_last = 0.0
        fallback_res = 0.0
        has_fallback = False

        for pos in range(len(window_indices)):
            row_out = emitted_outputs[pos][spec.indicator_idx]
            if spec.output_idx < len(row_out):
                candidate = row_out[spec.output_idx]
                if isinstance(candidate, Heatmap):
                    if _is_finite(candidate.parameter_first) and _is_finite(
                        candidate.parameter_last
                    ):
                        fallback_first = candidate.parameter_first
                        fallback_last = candidate.parameter_last
                        if (
                            _is_finite(candidate.parameter_resolution)
                            and candidate.parameter_resolution > 0
                        ):
                            fallback_res = candidate.parameter_resolution
                        has_fallback = True
                        break

        for pos in range(len(window_indices)):
            row_out = emitted_outputs[pos][spec.indicator_idx]
            param_first = fallback_first
            param_last = fallback_last
            param_res = fallback_res
            min_val: Optional[int | float] = None
            max_val: Optional[int | float] = None
            values_list: list[Optional[int | float]] = []

            if spec.output_idx < len(row_out):
                candidate = row_out[spec.output_idx]
                if isinstance(candidate, Heatmap):
                    if _is_finite(candidate.parameter_first):
                        param_first = candidate.parameter_first
                    elif not has_fallback:
                        param_first = 0.0
                    if _is_finite(candidate.parameter_last):
                        param_last = candidate.parameter_last
                    elif not has_fallback:
                        param_last = 0.0
                    if (
                        _is_finite(candidate.parameter_resolution)
                        and candidate.parameter_resolution > 0
                    ):
                        param_res = candidate.parameter_resolution
                    if not candidate.is_empty():
                        min_val = _nullable_num(candidate.value_min)
                        max_val = _nullable_num(candidate.value_max)
                        values_list = [_nullable_num(raw_v) for raw_v in candidate.values]

            hm_point: dict[str, Any] = {
                "time": window_times[pos],
                "parameterFirst": _json_num(param_first),
                "parameterLast": _json_num(param_last),
            }
            if param_res != 0.0:
                hm_point["parameterResolution"] = _json_num(param_res)
            hm_point["valueMin"] = min_val
            hm_point["valueMax"] = max_val
            hm_point["values"] = values_list
            heatmap_points.append(hm_point)

        return _build_series_entry_dict(
            "heatmap", spec.mnemonic, spec.description, heatmap_points
        )

    if spec.output_shape == Shape.LEVELS:
        level_points: list[dict[str, Any]] = []
        for pos in range(len(window_indices) - 1, -1, -1):
            row_out = emitted_outputs[pos][spec.indicator_idx]
            if spec.output_idx >= len(row_out):
                continue
            candidate = row_out[spec.output_idx]
            if not isinstance(candidate, Levels) or candidate.is_empty():
                continue
            for lv in candidate.levels:
                if _is_finite(lv.value):
                    level_points.append({"value": _json_num(lv.value)})
            break
        return _build_series_entry_dict(
            "annotation",
            spec.mnemonic,
            spec.description,
            level_points,
            annotation_type="hline-multi",
        )

    if spec.output_shape == Shape.POLYLINE:
        segments: list[dict[str, Any]] = []
        for pos in range(len(window_indices) - 1, -1, -1):
            row_out = emitted_outputs[pos][spec.indicator_idx]
            if spec.output_idx >= len(row_out):
                continue
            candidate = row_out[spec.output_idx]
            if not isinstance(candidate, Polyline) or len(candidate.points) < 2:
                continue
            for pt_idx in range(len(candidate.points) - 1):
                pt1 = candidate.points[pt_idx]
                pt2 = candidate.points[pt_idx + 1]
                win_idx1 = pos - pt1.offset
                win_idx2 = pos - pt2.offset
                if (
                    win_idx1 < 0
                    or win_idx1 >= len(window_times)
                    or win_idx2 < 0
                    or win_idx2 >= len(window_times)
                ):
                    continue
                if not _is_finite(pt1.value) or not _is_finite(pt2.value):
                    continue
                segments.append(
                    {
                        "time1": window_times[win_idx1],
                        "value1": _json_num(pt1.value),
                        "time2": window_times[win_idx2],
                        "value2": _json_num(pt2.value),
                    }
                )
            break
        return _build_series_entry_dict(
            "annotation",
            spec.mnemonic,
            spec.description,
            segments,
            annotation_type="line",
        )

    scalar_points: list[dict[str, Any]] = []
    for pos in range(len(window_indices)):
        row_out = emitted_outputs[pos][spec.indicator_idx]
        val_num: Optional[int | float] = None
        if spec.output_idx < len(row_out):
            candidate = row_out[spec.output_idx]
            if isinstance(candidate, Scalar):
                val_num = _nullable_num(candidate.value)
        scalar_points.append(
            {
                "time": window_times[pos],
                "value": val_num,
            }
        )
    return _build_series_entry_dict(
        "scalar", spec.mnemonic, spec.description, scalar_points
    )


def _serialize_horizontal(spec: HorizontalSpec) -> dict[str, Any]:
    out: dict[str, Any] = {"value": _json_num(spec.value)}
    if spec.color != "":
        out["color"] = spec.color
    if spec.width != 0.0:
        out["width"] = _json_num(spec.width)
    if spec.dash != "":
        out["dash"] = spec.dash
    return out


def _new_pane_state(height: Any, series: Optional[list[str]] = None) -> dict[str, Any]:
    return {
        "series": series or [],
        "height": _json_num(height) if isinstance(height, (int, float)) else height,
        "valueFormat": ",.2f",
        "valueMarginPercentageFactor": 0.05,
        "heatmap": None,
        "bands": [],
        "lineAreas": [],
        "horizontals": [],
        "lines": [],
        "annotations": [],
    }


def _finalize_pane_dict(state: dict[str, Any]) -> dict[str, Any]:
    pane: dict[str, Any] = {}
    if len(state["series"]) > 0:
        pane["series"] = state["series"]
    if state["height"] is not None:
        pane["height"] = state["height"]
    if state["valueFormat"] != "":
        pane["valueFormat"] = state["valueFormat"]
    pane["valueMarginPercentageFactor"] = state["valueMarginPercentageFactor"]
    if state["heatmap"] is not None:
        pane["heatmap"] = state["heatmap"]
    if len(state["bands"]) > 0:
        pane["bands"] = state["bands"]
    if len(state["lineAreas"]) > 0:
        pane["lineAreas"] = state["lineAreas"]
    if len(state["horizontals"]) > 0:
        pane["horizontals"] = state["horizontals"]
    if len(state["lines"]) > 0:
        pane["lines"] = state["lines"]
    if len(state["annotations"]) > 0:
        pane["annotations"] = state["annotations"]
    return pane


def _build_study_layout(
    cfg: StudyConfig,
    primary_key: str,
    specs: list[_ResolvedOutputSpec],
) -> dict[str, Any]:
    opts = cfg.layout
    default_interp = opts.interpolation.strip() or "linear"
    price_height = 300 if opts.price_pane_height is None else opts.price_pane_height
    ind_height = 80 if opts.indicator_pane_height is None else opts.indicator_pane_height
    hm_height = 120 if opts.heatmap_pane_height is None else opts.heatmap_pane_height

    price_pane = _new_pane_state(price_height, series=[primary_key])
    indicator_panes: list[dict[str, Any]] = []
    pane_index_by_group: dict[str, int] = {}
    first_own_pane_by_indicator: dict[int, int] = {}

    line_color_idx = 0
    band_color_idx = 0
    area_color_idx = 0

    def next_line_color(custom: str) -> str:
        nonlocal line_color_idx
        trimmed = custom.strip()
        if trimmed != "":
            return trimmed
        chosen = _DEFAULT_LINE_PALETTE[line_color_idx % len(_DEFAULT_LINE_PALETTE)]
        line_color_idx += 1
        return chosen

    def next_band_color(custom: str) -> str:
        nonlocal band_color_idx
        trimmed = custom.strip()
        if trimmed != "":
            return trimmed
        chosen = _DEFAULT_BAND_PALETTE[band_color_idx % len(_DEFAULT_BAND_PALETTE)]
        band_color_idx += 1
        return chosen

    def next_area_color(custom: str) -> str:
        nonlocal area_color_idx
        trimmed = custom.strip()
        if trimmed != "":
            return trimmed
        chosen = _DEFAULT_AREA_PALETTE[area_color_idx % len(_DEFAULT_AREA_PALETTE)]
        area_color_idx += 1
        return chosen

    def append_spec_to_pane(pane_state: dict[str, Any], spec: _ResolvedOutputSpec) -> None:
        interp = spec.override.interpolation.strip() or default_interp
        line_width = 1.5
        if spec.override.width is not None and spec.override.width > 0:
            line_width = spec.override.width

        if spec.output_shape == Shape.HEATMAP:
            gradient = "viridis" if spec.override.gradient is None else spec.override.gradient
            invert = (
                False
                if spec.override.invert_gradient is None
                else spec.override.invert_gradient
            )
            hm_overlay: dict[str, Any] = {"series": spec.series_key}
            if gradient != "":
                hm_overlay["gradient"] = gradient
            hm_overlay["invertGradient"] = invert
            pane_state["heatmap"] = hm_overlay
            pane_state["height"] = (
                _json_num(hm_height) if isinstance(hm_height, (int, float)) else hm_height
            )
            pane_state["valueFormat"] = ",.0f"

        elif spec.output_shape == Shape.BAND:
            band_overlay: dict[str, Any] = {
                "series": spec.series_key,
                "color": next_band_color(spec.override.color),
            }
            if interp != "":
                band_overlay["interpolation"] = interp
            pane_state["bands"].append(band_overlay)

        elif spec.output_shape in (Shape.LEVELS, Shape.POLYLINE):
            ann_type = "hline-multi" if spec.output_shape == Shape.LEVELS else "line"
            ann_overlay: dict[str, Any] = {
                "type": ann_type,
                "series": spec.series_key,
            }
            chosen_color = next_line_color(spec.override.color)
            if chosen_color != "":
                ann_overlay["color"] = chosen_color
            if line_width != 0.0:
                ann_overlay["width"] = _json_num(line_width)
            if spec.override.dash != "":
                ann_overlay["dash"] = spec.override.dash
            pane_state["annotations"].append(ann_overlay)

        else:
            render_as_area = spec.override.render_as == "lineArea" or (
                spec.override.render_as == "" and spec.role == Role.HISTOGRAM
            )
            if render_as_area:
                baseline = 0.0 if spec.override.baseline is None else spec.override.baseline
                area_overlay: dict[str, Any] = {
                    "series": spec.series_key,
                    "value": _json_num(baseline),
                    "color": next_area_color(spec.override.color),
                }
                if interp != "":
                    area_overlay["interpolation"] = interp
                pane_state["lineAreas"].append(area_overlay)
            else:
                line_overlay: dict[str, Any] = {"series": spec.series_key}
                chosen_color = next_line_color(spec.override.color)
                if chosen_color != "":
                    line_overlay["color"] = chosen_color
                if line_width != 0.0:
                    line_overlay["width"] = _json_num(line_width)
                if spec.override.dash != "":
                    line_overlay["dash"] = spec.override.dash
                if interp != "":
                    line_overlay["interpolation"] = interp
                pane_state["lines"].append(line_overlay)

        for horiz in spec.override.horizontals:
            pane_state["horizontals"].append(_serialize_horizontal(horiz))

    for spec in specs:
        if spec.target_pane == PaneDestination.NONE:
            continue
        if spec.target_pane == PaneDestination.PRICE:
            append_spec_to_pane(price_pane, spec)
        elif spec.target_pane == PaneDestination.OWN:
            if spec.group_key not in pane_index_by_group:
                pane_idx = len(indicator_panes)
                pane_index_by_group[spec.group_key] = pane_idx
                indicator_panes.append(_new_pane_state(ind_height))
            else:
                pane_idx = pane_index_by_group[spec.group_key]

            if (
                spec.indicator_idx not in first_own_pane_by_indicator
                and spec.output_shape != Shape.HEATMAP
            ):
                first_own_pane_by_indicator[spec.indicator_idx] = pane_idx
            append_spec_to_pane(indicator_panes[pane_idx], spec)
            if spec.indicator_idx not in first_own_pane_by_indicator:
                first_own_pane_by_indicator[spec.indicator_idx] = pane_idx

    for ind_idx, ind_cfg in enumerate(cfg.indicators):
        if len(ind_cfg.horizontals) == 0:
            continue
        serialized_horiz = [_serialize_horizontal(horiz) for horiz in ind_cfg.horizontals]
        if ind_idx in first_own_pane_by_indicator:
            target_idx = first_own_pane_by_indicator[ind_idx]
            indicator_panes[target_idx]["horizontals"].extend(serialized_horiz)
        elif ind_cfg.pane.strip().lower() == "price":
            price_pane["horizontals"].extend(serialized_horiz)

    width = "100%" if opts.width is None else opts.width
    if isinstance(width, (int, float)) and not isinstance(width, bool):
        width = _json_num(width)
    width_min = opts.width_min
    if width_min is None and opts.width_max is None:
        width_min = 600

    axis_left = True if opts.axis_left is None else opts.axis_left
    axis_right = False if opts.axis_right is None else opts.axis_right
    crosshair = True if opts.crosshair is None else opts.crosshair
    volume_in_price = (
        True if opts.volume_in_price_pane is None else opts.volume_in_price_pane
    )
    show_nav = True if opts.nav is None else opts.nav
    time_ann_fmt = opts.time_annotation_format.strip() or "%Y-%m-%d"
    time_ticks_fmt = opts.time_ticks_format.strip() or "%Y-%m-%d"

    layout_doc: dict[str, Any] = {}
    if cfg.description != "":
        layout_doc["description"] = cfg.description
    layout_doc["width"] = width
    if width_min is not None:
        layout_doc["widthMin"] = width_min
    if opts.width_max is not None:
        layout_doc["widthMax"] = opts.width_max
    layout_doc["margin"] = {"left": 0, "top": 5, "right": 0, "bottom": 5}
    layout_doc["axisLeft"] = axis_left
    layout_doc["axisRight"] = axis_right
    layout_doc["crosshair"] = crosshair
    layout_doc["volumeInPricePane"] = volume_in_price
    if opts.linear_view != "":
        layout_doc["linearView"] = opts.linear_view
    layout_doc["timeAnnotationFormat"] = time_ann_fmt
    layout_doc["timeTicksFormat"] = time_ticks_fmt
    if opts.time_ticks is not None:
        layout_doc["timeTicks"] = opts.time_ticks
    if not show_nav:
        layout_doc["nav"] = False
    layout_doc["pricePane"] = _finalize_pane_dict(price_pane)
    layout_doc["indicatorPanes"] = [
        _finalize_pane_dict(pane_state) for pane_state in indicator_panes
    ]
    if show_nav:
        layout_doc["navigationPane"] = {
            "height": 30,
            "hasLine": False,
            "hasArea": True,
            "hasTimeAxis": True,
        }

    return merge_layout(layout_doc, opts.viewer_options)


def build_study(
    cfg: StudyConfig, records: list[CsvRecord]
) -> tuple[dict[str, Any], dict[str, Any]]:
    kind = parse_data_kind(cfg.data.type)
    zone = DataTimeZone(cfg.data.data_time_zone)
    records = resolve_records(records, zone)
    window_indices, feed_indices = _select_window_indices(records, cfg.data, zone)

    indicators: list[Indicator] = []
    for ind_idx, entry in enumerate(cfg.indicators):
        ident = _IDENTIFIER_MAP.get(entry.identifier)
        if ident is None:
            raise ValueError(
                f'indicator[{ind_idx}] ({entry.identifier}): unknown indicator identifier "{entry.identifier}"'
            )
        converted_params = _convert_params(entry.params) if entry.params else None
        try:
            ind = create_indicator(ident, converted_params if converted_params else None)
        except Exception as err:
            raise ValueError(
                f"indicator[{ind_idx}] ({entry.identifier}): {err}"
            ) from err
        indicators.append(ind)

    used_keys: set[str] = set()
    primary_key = _allocate_unique_key(_derive_primary_key(cfg.data), used_keys)
    primary_mnemonic = cfg.data.mnemonic.strip() or primary_key

    specs = _resolve_output_specs(cfg.indicators, indicators, used_keys)

    emit_position_by_record = {
        rec_idx: win_pos for win_pos, rec_idx in enumerate(window_indices)
    }
    emitted_outputs: list[list[list[Any]]] = [
        [[] for _ in range(len(indicators))] for _ in range(len(window_indices))
    ]

    for rec_idx in feed_indices:
        rec = records[rec_idx]
        win_pos = emit_position_by_record.get(rec_idx)
        for ind_idx, ind in enumerate(indicators):
            out = _update_indicator_with_record(ind, kind, rec)
            if win_pos is not None:
                emitted_outputs[win_pos][ind_idx] = out

    window_times = [records[rec_idx].time_text for rec_idx in window_indices]

    series_dict: dict[str, Any] = {
        primary_key: _build_series_entry_dict(
            data_kind_series_type(kind),
            primary_mnemonic,
            cfg.data.description,
            _build_primary_series_data(kind, records, window_indices, window_times),
        )
    }

    for spec in specs:
        if spec.target_pane == PaneDestination.NONE:
            continue
        series_dict[spec.series_key] = _build_indicator_series_entry(
            spec, emitted_outputs, window_indices, window_times
        )

    data_doc: dict[str, Any] = {}
    if cfg.description != "":
        data_doc["description"] = cfg.description
    data_doc["series"] = series_dict

    layout_doc = _build_study_layout(cfg, primary_key, specs)
    return data_doc, layout_doc


def marshal_indented_json(doc: Any) -> str:
    return json.dumps(doc, indent=2, ensure_ascii=False) + "\n"
