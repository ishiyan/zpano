"""Recompute the studies and check them against the complementary highpass."""

import cmath
import csv
import json
import math
import os
from pathlib import Path
from statistics import mean
import subprocess
from tempfile import TemporaryDirectory


ASSETS = Path(__file__).resolve().parent
ISTUDY = os.environ.get('ISTUDY', ASSETS.parents[4] / 'go/istudy')
TOLERANCE = 1e-11


def smooth(samples, period):
    angle = math.sqrt(2) * math.pi / period
    decay = math.exp(-angle)
    second = 2 * decay * math.cos(angle)
    third = -decay ** 2
    first = (1 + second - third) / 4
    rapid = [0.0] * 3
    for index in range(3, len(samples)):
        difference = samples[index] - 2 * samples[index - 1] + samples[index - 2]
        rapid.append(first * difference + second * rapid[-1] + third * rapid[-2])
    return [sample - error for sample, error in zip(samples, rapid, strict=True)]


def study(settings, directory):
    prefix = directory / 'chart'
    subprocess.run([ISTUDY, settings, prefix], check=True, stdout=subprocess.DEVNULL)
    series = json.loads((directory / 'chart-data.json').read_text())['series']
    config = json.loads(settings.read_text())
    with (settings.parent / config['data']['file']).open() as source:
        rows = list(csv.reader(source, delimiter=';'))
    closes = [float(row[4]) for row in rows]
    ranges = []
    for index, row in enumerate(rows):
        high, low = map(float, row[2:4])
        assert low <= closes[index] <= high
        previous = closes[index - 1] if index else closes[0]
        ranges.append(max(high - low, abs(high - previous), abs(low - previous)))
    count = config['data'].get('last', len(rows))
    times = [row[0] for row in rows[-count:]]
    for item in series.values():
        assert [point['time'][:10] for point in item['data']] == times
    assert [point['close'] for point in series['input']['data']] == closes[-count:]
    values = {item['mnemonic']: [point['value'] for point in item['data']]
              for item in series.values() if item['type'] == 'scalar'}
    for indicator in config['indicators']:
        params = indicator['params']
        center = smooth(closes, params['length'])[-count:]
        span = smooth(ranges, params['strLength'])[-count:]
        shift = [params['numStrs'] * value for value in span]
        upper = [level + offset for level, offset in zip(center, shift, strict=True)]
        lower = [level - offset for level, offset in zip(center, shift, strict=True)]
        for index, expected in enumerate((center, span, upper, lower)):
            output = indicator['outputs'][str(index)]
            if output.get('enabled', True):
                actual = values[output['mnemonic']]
                errors = (abs(left - right) for left, right in zip(actual, expected, strict=True))
                assert max(errors) < TOLERANCE
    for item in series.values():
        if item['type'] == 'band':
            for point, upper, lower in zip(item['data'], values['Upper'], values['Lower'], strict=True):
                assert [point['lower'], point['upper']] == sorted([upper, lower])
    return times, closes[-count:], ranges[-count:], values


def excursion(values, target, tolerance):
    outside = [index for index, value in enumerate(values) if abs(value - target) > tolerance]
    peak = max(values)
    trough = min(values)
    print(f'first {values[0]:.6f}, peak {peak:.6f} at {values.index(peak)}, '
          f'minimum {trough:.6f} at {values.index(trough)}, settles at {max(outside, default=-1) + 1}')


def amplitude(values, period):
    return 2 * abs(sum(value * cmath.exp(-1j * math.tau * index / period)
                       for index, value in enumerate(values))) / len(values)


def control(settings, directory, reference, period=None):
    config = json.loads(settings.read_text())
    if period:
        data = directory / 'unit.csv'
        with data.open('w') as destination, (ASSETS / config['data']['file']).open() as source:
            writer = csv.writer(destination, delimiter=';')
            for index, row in enumerate(csv.reader(source, delimiter=';')):
                price = 100 + math.cos(math.tau * index / period)
                writer.writerow([row[0], price, price, price, price])
    else:
        data = ASSETS / config['data']['file']
        config['indicators'][0]['params']['numStrs'] = 0
    config['data']['file'] = str(data)
    path = directory / 'control.json'
    path.write_text(json.dumps(config))
    values = study(path, directory)[3]
    if period:
        for label, samples in values.items():
            baseline = 100 if label.startswith('Center') else 0
            for small, large in zip(samples, reference[label], strict=True):
                assert abs(4 * (small - baseline) - (large - baseline)) < TOLERANCE
    else:
        assert values['Upper'] == values['Lower'] == values['Center 20'] == reference['Center 20']
        assert values['STR 20'] == reference['STR 20']


def report(directory):
    for settings in sorted(ASSETS.glob('s[0-9][0-9].json')):
        stem = settings.stem
        times, closes, ranges, values = study(settings, directory)
        print(stem, len(times), 'bars')
        if stem in ('s01', 's03', 's04', 's05'):
            print('Date, close, TR,', ', '.join(values))
            for day in ('2023-11-14', '2023-11-22', '2023-11-24', '2023-11-27', '2023-12-28',
                        '2023-12-29', '2024-01-04', '2024-02-22', '2024-02-23'):
                index = times.index(day)
                print(day, *(round(series[index], 6) for series in (closes, ranges, *values.values())))
            if stem == 's01':
                control(settings, directory, values)
        elif stem in ('s02', 's06'):
            for label, samples in values.items():
                if stem == 's06' and label == 'Center 20':
                    assert all(abs(value - 100) < TOLERANCE for value in samples)
                    continue
                print(label, end=': ')
                target = 10 if stem == 's06' else (110 if label.startswith('Center') else 0)
                excursion(samples[128:], target, 0.16 if stem == 's06' else 0.2)
        elif stem == 's07':
            span = values['STR 20'][50:]
            excursion(span, 0, 2)
            print('First negative offset:', next(index for index, value in enumerate(span) if value < 0))
        else:
            period = 8 if stem == 's08' else 64
            control(settings, directory, values, period)
            for label, samples in values.items():
                print(label, 'mean, fundamental, second harmonic, minimum:', mean(samples),
                      amplitude(samples, period), amplitude(samples, period / 2), min(samples))


if __name__ == '__main__':
    with TemporaryDirectory() as temporary:
        report(Path(temporary))
