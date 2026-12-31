"""Check the plotted series against a complementary high-pass and summarize the studies."""

import cmath
import json
import math
import os
from pathlib import Path
import statistics
import subprocess
import tempfile


ASSETS = Path(__file__).resolve().parent
ISTUDY = os.environ.get('ISTUDY', ASSETS.parents[4] / 'go/istudy')


def coefficients(length):
    angle = math.sqrt(2) * math.pi / length
    decay = math.exp(-angle)
    second = 2 * decay * math.cos(angle)
    third = -decay ** 2
    return (1 + second - third) / 4, second, third


def check_series(prices, centers, widths, length):
    first, second, third = coefficients(length)
    errors = [0.0] * 3
    for index in range(3, len(prices)):
        change = prices[index] - 2 * prices[index - 1] + prices[index - 2]
        errors.append(first * change + second * errors[-1] + third * errors[-2])
    scale = 0.0
    start = len(prices) - len(centers)
    for index, (price, center, width) in enumerate(zip(prices[start:], centers, widths, strict=True), start):
        assert abs(price - center - errors[index]) < 1e-11
        if index < length - 1:
            assert width is None
            continue
        total = math.fsum(error ** 2 for error in errors[index + 1 - length:index + 1])
        if total:
            scale = math.sqrt(total / length)
        assert abs(width - scale) < 1e-11


def summarize(stem, series):
    market = 'ant' in series
    rows = series['ant' if market else 'input']['data']
    prices = [row['price' if market else 'value'] for row in rows]
    times = [row['time'] for row in rows]

    def values(key):
        data = series[key]['data']
        assert [row['time'] for row in data] == times
        return [row['value'] for row in data]

    full_prices = prices
    if market:
        view = [index for index, time in enumerate(times)
                if '2026-12-11T09:15:00' <= time <= '2026-12-11T16:15:00']
        assert len(view) == 421
        history = (ASSETS / '../../../shared/data/ant.csv').read_text().splitlines()
        full_prices = [float(row.split(';')[1]) for row in history]
        assert full_prices[-len(prices):] == prices
    for length in ([20] if stem in ('s01', 's04') else [10, 20, 40]):
        centers = values(f'ulb-{length}-1')
        widths = values(f'ulb-sd-{length}-1')
        check_series(full_prices, centers, widths, length)
        print(stem, length, end=': ')
        if market:
            peak = max(view, key=widths.__getitem__)
            print('mean, peak, time', statistics.mean(widths[index] for index in view), widths[peak], times[peak])
            if stem in ('s01', 's04'):
                for multiplier in ([1] if stem == 's01' else [0.5, 1, 2]):
                    suffix = str(multiplier).replace('.', '-')
                    upper = values(f'ulb-upper-20-{suffix}')
                    lower = values(f'ulb-lower-20-{suffix}')
                    for index in view:
                        assert upper[index] == centers[index] + multiplier * widths[index]
                        assert lower[index] == centers[index] - multiplier * widths[index]
                    print('  multiplier, outside', multiplier, sum(not lower[index] <= prices[index] <= upper[index] for index in view))
            continue
        if stem in ('s02', 's05', 's09'):
            tail = widths[128:]
            print('first center, peak RMS, offset, RMS at N', centers[128], max(tail), tail.index(max(tail)), tail[length])
            if stem == 's02':
                response = centers[128:]
                settle = 1 + max(index for index, level in enumerate(response) if abs(level - 110) > 0.2)
                print('  overshoot %, offset, settle', 10 * (max(response) - 110), response.index(max(response)), settle)
        elif stem == 's06':
            print('RMS ranges', [(min(part), max(part)) for part in (widths[256:512], widths[768:])])
        else:
            period = 8 if stem == 's07' else 64
            first, second, third = coefficients(length)
            delay = cmath.exp(-2j * math.pi / period)
            gain = first * (1 - delay) ** 2 / (1 - second * delay - third * delay ** 2)
            errors = [price - center for price, center in zip(prices[512:], centers[512:])]
            cycle_rms = math.sqrt(statistics.mean(error ** 2 for error in errors))
            assert abs(cycle_rms - math.sqrt(2) * abs(gain)) < 1e-11
            print('cycle RMS, width range, outside', cycle_rms, min(widths[512:]), max(widths[512:]),
                  sum(abs(error) > width for error, width in zip(errors, widths[512:])))


if __name__ == '__main__':
    with tempfile.TemporaryDirectory() as directory:
        prefix = Path(directory) / 'chart'
        for settings in sorted(ASSETS.glob('s[0-9][0-9].json')):
            subprocess.run([ISTUDY, settings, prefix], check=True, stdout=subprocess.DEVNULL)
            summarize(settings.stem, json.loads((Path(directory) / 'chart-data.json').read_text())['series'])
