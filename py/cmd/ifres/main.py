from __future__ import annotations

import json
import math
import sys
from pathlib import Path

from py.cmd.istudy.main import resolve_output_paths
from py.cmd.istudy.study import _allocate_unique_key, _slugify_identifier

from py.indicators.core.frequency_response import FrequencyResponse, Component, calculate
from py.indicators.core.indicator import Indicator
from py.indicators.core.descriptors import descriptor_of
from py.indicators.core.input_requirement import InputRequirement
from py.indicators.core.outputs.shape import Shape
from py.indicators.factory.factory import create_indicator

# Reuse the identifier map and param conversion from icalc.
from py.cmd.icalc.main import _IDENTIFIER_MAP, _convert_params

SIGNAL_LENGTH = 1024
MAX_WARMUP = 10000
PHASE_DEGREES_UNWRAPPING_LIMIT = 179.0


class _IndicatorUpdater:
    """Adapts an Indicator to the frequency_response Updater protocol."""

    def __init__(self, ind: Indicator) -> None:
        self._ind = ind

    def metadata(self):
        return self._ind.metadata()

    def update(self, sample: float) -> float:
        return self._ind.update(sample)  # type: ignore[attr-defined]


def _detect_warmup(updater, ind: Indicator) -> int:
    """Feed zeros into the indicator until it is primed."""
    for i in range(MAX_WARMUP):
        if ind.is_primed():
            return i
        updater.update(0.0)
    return MAX_WARMUP


def _print_component(name: str, c: Component) -> None:
    n = len(c.data)
    print(f"  {name:<25s} min={c.min:10.4f}  max={c.max:10.4f}", end='')

    if n == 0:
        print()
        return

    preview = 3
    if n <= preview * 2:
        print(f"  data={c.data}", end='')
    else:
        print(f"  data=[{c.data[0]:.4f} {c.data[1]:.4f} {c.data[2]:.4f} "
              f"... {c.data[n-3]:.4f} {c.data[n-2]:.4f} {c.data[n-1]:.4f}]", end='')

    print()


def _print_frequency_response(fr: FrequencyResponse, warmup: int) -> None:
    print(f"=== {fr.label} (warmup={warmup}) ===")
    print(f"  Spectrum length: {len(fr.normalized_frequency)}")

    _print_component("PowerPercent", fr.power_percent)
    _print_component("PowerDecibel", fr.power_decibel)
    _print_component("AmplitudePercent", fr.amplitude_percent)
    _print_component("AmplitudeDecibel", fr.amplitude_decibel)
    _print_component("PhaseDegrees", fr.phase_degrees)
    _print_component("PhaseDegreesUnwrapped", fr.phase_degrees_unwrapped)

    print()


def _component(source: Component) -> dict:
    def finite(value: float) -> float | None:
        return value if math.isfinite(value) else None

    return {"min": finite(source.min), "max": finite(source.max),
            "data": [finite(value) for value in source.data]}


def run(args: list[str]) -> None:
    summary = args[:1] == ['--summary']
    if summary:
        args = args[1:]
    if not 1 <= len(args) <= 2 or (summary and len(args) != 1):
        raise ValueError('usage: ifres <settings.json> [output-prefix-or-dir] | ifres --summary <settings.json>')
    raw = json.loads(Path(args[0]).read_text(encoding='utf-8'))
    config = {'indicators': raw} if isinstance(raw, list) else raw
    if not isinstance(config, dict):
        raise ValueError('expected settings object or array')
    entries = config.get('indicators')
    layout = config.get('layout', {})
    length = config.get('signalLength', SIGNAL_LENGTH)
    description = config.get('description', '')
    if not isinstance(entries, list) or not entries or not isinstance(layout, dict):
        raise ValueError('expected a nonempty indicators array and an optional layout object')
    if not isinstance(description, str):
        raise ValueError('description must be a string')
    if not isinstance(length, int) or length < 4 or length & (length - 1):
        raise ValueError('signalLength must be a power of two >= 4')

    series = {}
    used: set[str] = set()
    for index, entry in enumerate(entries):
        if not isinstance(entry, dict) or not isinstance(entry.get('identifier'), str):
            raise ValueError(f'indicators[{index}] requires an identifier string')
        name = entry['identifier']
        ident = _IDENTIFIER_MAP.get(name)
        if ident is None:
            raise ValueError(f'unknown indicator identifier: {name}')
        descriptor = descriptor_of(ident)
        if descriptor is None or descriptor.input_requirement != InputRequirement.SCALAR_INPUT:
            raise ValueError(f'{name} requires non-scalar input')
        if not isinstance(entry.get('params', {}), dict) or not isinstance(entry.get('key', ''), str):
            raise ValueError(f'{name}: expected object params and string key')
        params = _convert_params(entry.get('params', {})) or None
        probe = create_indicator(ident, params)
        outputs = probe.metadata().outputs
        if not hasattr(probe, 'update') or not outputs or outputs[0].shape != Shape.SCALAR:
            raise ValueError(f'{name} requires a scalar update method')
        warmup = _detect_warmup(_IndicatorUpdater(probe), probe)
        updater = _IndicatorUpdater(create_indicator(ident, params))
        response = calculate(length, updater, warmup, PHASE_DEGREES_UNWRAPPING_LIMIT)
        if summary:
            _print_frequency_response(response, warmup)
            continue
        key = entry.get('key', '').strip() or _slugify_identifier(response.label) or f'series-{index + 1}'
        series[_allocate_unique_key(key, used)] = {
            'mnemonic': response.label, 'warmup': warmup,
            'powerPercent': _component(response.power_percent),
            'powerDecibel': _component(response.power_decibel),
            'amplitudePercent': _component(response.amplitude_percent),
            'amplitudeDecibel': _component(response.amplitude_decibel),
            'phaseDegrees': _component(response.phase_degrees),
            'phaseDegreesUnwrapped': _component(response.phase_degrees_unwrapped),
        }
    if summary:
        return
    data = {'description': description, 'signalLength': length,
            'frequencies': response.normalized_frequency, 'series': series}
    paths = resolve_output_paths(args[1] if len(args) == 2 else '', 'fres')
    Path(paths[0]).parent.mkdir(parents=True, exist_ok=True)
    for path, document in zip(paths, (data, layout)):
        Path(path).write_text(json.dumps(document, allow_nan=False), encoding='utf-8')


def main() -> None:
    try:
        run(sys.argv[1:])
    except (ValueError, TypeError, OSError, ArithmeticError) as error:
        sys.exit(f'ifres: {error}')


if __name__ == '__main__':
    main()
