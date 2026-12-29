"""Check the ifres JSON and summary contracts through all five executables."""

import argparse
import json
import math
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory


ROOT = Path(__file__).resolve().parents[2]
COMPONENTS = ('powerDecibel', 'powerPercent', 'amplitudeDecibel', 'amplitudePercent',
              'phaseDegrees', 'phaseDegreesUnwrapped')


def check(command: list[str], directory: Path) -> dict:
    directory.mkdir()
    settings = directory / 'settings.json'

    def invoke(*args: str, valid: bool = True) -> str:
        result = subprocess.run(command + list(args), cwd=directory, capture_output=True,
                                text=True, timeout=30, env=os.environ | {'PYTHONPATH': str(ROOT)})
        if valid != (result.returncode == 0):
            raise AssertionError(f'{command}: {args} {settings.read_text()} {result.stderr}')
        return result.stdout

    entry = {'identifier': 'simpleMovingAverage', 'params': {'length': 5}}
    settings.write_text(json.dumps([entry]))
    summary = invoke('--summary', settings.name)
    assert 'sma(5) (warmup=5)' in summary and 'Spectrum length: 511' in summary
    assert not (directory / 'fres-data.json').exists()
    invoke(settings.name)
    legacy = json.loads((directory / 'fres-data.json').read_text())
    assert legacy['signalLength'] == 1024 and len(legacy['frequencies']) == 511
    assert json.loads((directory / 'fres-layout.json').read_text()) == {}

    layout = {'charts': [{'title': 'Phase “A”', 'yMode': 'phaseDeg', 'series': ['z', 'sma-5']}],
              'crosshair': False, 'lines': [{'series': 'z', 'width': 1.5}]}
    config = {'description': 'SMA / EMA', 'signalLength': 64, 'layout': layout,
              'indicators': [entry | {'key': 'z'}, entry, entry,
                             {'identifier': 'exponentialMovingAverage', 'params': {'length': 7}, 'key': 'a'}]}
    settings.write_text(json.dumps(config, ensure_ascii=False))
    invoke(settings.name, 'out/figure-layout.json')
    result = json.loads((directory / 'out/figure-data.json').read_text())
    assert json.loads((directory / 'out/figure-layout.json').read_text()) == layout
    assert result['description'] == config['description'] and result['signalLength'] == 64
    assert list(result['series']) == ['z', 'sma-5', 'sma-5-2', 'a']
    assert result['frequencies'] == [index / 31 for index in range(1, 32)]
    assert result['series']['z'] == result['series']['sma-5'] == result['series']['sma-5-2']
    assert math.isclose(result['series']['z']['phaseDegrees']['data'][0], -11.25, abs_tol=1e-13)
    for series in result['series'].values():
        for name in COMPONENTS:
            component = series[name]
            assert len(component['data']) == 31
            assert all(value is None or math.isfinite(value)
                       for value in [component['min'], component['max'], *component['data']])
    invoke(settings.name, 'folder/')
    assert result == json.loads((directory / 'folder/fres-data.json').read_text())
    settings.write_text(json.dumps({'signalLength': 4, 'indicators': [entry | {'params': {'length': 4}}]}))
    invoke(settings.name, 'zero')
    zero = json.loads((directory / 'zero-data.json').read_text())['series']['sma-4']
    for name in ('powerDecibel', 'amplitudeDecibel', 'powerPercent', 'amplitudePercent'):
        assert zero[name]['data'] == [None] and zero[name]['max'] is None
    for invalid in [[], {}, {'indicators': [entry], 'signalLength': 30},
                    {'indicators': [entry], 'layout': []}, [{'identifier': 'unknown'}],
                    [entry | {'params': []}], [{'identifier': 'autoCorrelationPeriodogram'}]]:
        settings.write_text(json.dumps(invalid))
        invoke(settings.name, 'bad', valid=False)
        assert not list(directory.glob('bad-*.json'))
    return result


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    for name, path in [('go', 'go/ifres'), ('rust', 'rs/target/debug/ifres'), ('zig', 'zig/zig-out/bin/ifres')]:
        parser.add_argument('--' + name, type=Path, default=ROOT / path)
    args = parser.parse_args()
    commands = {
        'Go': [str(args.go.resolve())],
        'Python': [sys.executable, '-m', 'py.cmd.ifres'],
        'TypeScript': ['node', '--loader', str(ROOT / 'ts/loader.js'), str(ROOT / 'ts/dist/cmd/ifres/main.js')],
        'Rust': [str(args.rust.resolve())],
        'Zig': [str(args.zig.resolve())],
    }
    with TemporaryDirectory(prefix='ifres-') as tmp:
        results = {name: check(command, Path(tmp) / name) for name, command in commands.items()}
    for language, result in results.items():
        for key, reference in results['Go']['series'].items():
            actual = result['series'][key]
            for field in ('mnemonic', 'warmup'):
                assert actual[field] == reference[field], (language, key, field)
            for name in COMPONENTS:
                for field in ('min', 'max', 'data'):
                    expected = reference[name][field]
                    observed = actual[name][field]
                    pairs = zip(expected, observed) if field == 'data' else [(expected, observed)]
                    for left, right in pairs:
                        assert left == right or abs(left - right) <= 1e-13, (language, key, name, field, left, right)
        print(f'{language}: chart and summary contracts passed')


if __name__ == '__main__':
    main()
