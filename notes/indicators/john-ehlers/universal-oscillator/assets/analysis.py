"""Reconstruct internal stages, validate the embedded studies and report measurements."""

import cmath
import json
import math
import runpy
from itertools import groupby

from inputs import EDGES, ROOT, tone


def coefficients(edge, printed=False):
    angle = (1.414 if printed else math.sqrt(2)) * math.pi / edge
    radius = math.exp(-1.414 * 3.14159 / edge if printed else -angle)
    second = 2 * radius * math.cos(angle)
    third = -radius * radius
    return 1 - second - third, second, third


def stages(prices, edge, printed=False):
    first, second, third = coefficients(edge, printed)
    changes = [0, 0] + [(now - prior) / 2 for now, prior in zip(prices[2:], prices)]
    filtered = [0.0] * len(prices)
    peaks = [1e-7]
    values = [None] * 3
    for index in range(1, len(prices)):
        if index >= 3:
            filtered[index] = (first * (changes[index] + changes[index - 1]) / 2
                               + second * filtered[index - 1] + third * filtered[index - 2])
        peaks.append(max(abs(filtered[index]), 0.991 * peaks[-1]))
        if index >= 3:
            values.append(filtered[index] / peaks[-1] if peaks[-1] else values[-1])
    return changes, filtered, peaks, values


def response(edge, frequency):
    first, second, third = coefficients(edge)
    delay = cmath.exp(-1j * math.tau * frequency)
    return first * (1 - delay) * (1 + delay)**2 / (4 * (1 - second * delay - third * delay**2))


def project(values, period):
    assert len(values) % period == 0
    return 2 * sum(value * cmath.exp(-1j * math.tau * (index % period) / period)
                   for index, value in enumerate(values)) / len(values)


def metrics(values, period):
    harmonic = project(values, period)
    residual = [value - (harmonic * cmath.exp(1j * math.tau * (index % period) / period)).real
                for index, value in enumerate(values)]
    rms = math.sqrt(sum(value**2 for value in residual) / len(values))
    return (abs(harmonic), math.degrees(cmath.phase(harmonic)), max(values) - min(values),
            100 * rms * math.sqrt(2) / abs(harmonic),
            100 * sum(abs(value) >= 0.95 for value in values) / len(values))


def sweep():
    for period in range(4, 129):
        start = math.ceil(1024 / period) * period
        prices = [100 + 2 * tone(index, period) for index in range(2 * start)]
        results = {}
        for edge in EDGES:
            _, filtered, _, values = stages(prices, edge)
            assert abs(project(filtered[start:], period) - 2 * response(edge, 1 / period)) < 1e-13
            assert max(abs(value - values[index - period]) for index, value in enumerate(values[start:], start)) < 1e-12
            results[edge] = metrics(values[start:], period)
        yield period, results


def check_series(points, rows, expected):
    assert len(points) == len(rows)
    assert all(point['time'] == row['time'] for point, row in zip(points, rows))
    pairs = list(zip([point['value'] for point in points], expected[-len(rows):]))
    assert all((actual is None) == (wanted is None) for actual, wanted in pairs)
    return max(abs(actual - wanted) for actual, wanted in pairs if actual is not None)


def crossings(values):
    return [index for index in range(1, len(values)) if values[index] * values[index - 1] < 0]


def fixtures():
    reference = runpy.run_path(str(ROOT / '../../../../../py/indicators/john_ehlers/universal_oscillator/test_testdata.py'))
    prices = reference['INPUT_CLOSE']
    for edge in (2, 4, 5, 10, 20, 20.5, 30, 50, 100, 150, 200, 252):
        expected = reference['EXPECTED_BE' + str(edge).replace('.', '_')]
        actual = stages(prices, edge)[-1]
        assert len(expected) == len(actual) == 252
        assert all(math.isnan(wanted) == (value is None) for wanted, value in zip(expected, actual))
        assert max(abs(left - right) for left, right in zip(expected[3:], actual[3:])) < 1e-13
    precise = stages(prices, 20)[-1]
    printed = stages(prices, 20, printed=True)[-1]
    print('B=20 maximum change with printed coefficients:',
          max(abs(left - right) for left, right in zip(precise[3:], printed[3:])))


def market(rows, series, prices, values, number):
    selected = [index for index, row in enumerate(rows) if '2026-12-11T09:15' <= row['time'] < '2026-12-11T16:16']
    clocks = [rows[index]['time'][11:16] for index in selected]
    visible = [values[index] for index in selected]
    closes = [rows[index]['price'] for index in selected]
    longest = max((list(group) for _, group in groupby(range(len(visible)), lambda index: visible[index] > 0)), key=len)
    print('crossings, longest run, price, near bound:', len(crossings(visible)), clocks[longest[0]], clocks[longest[-1]],
          closes[longest[0]], closes[longest[-1]], sum(abs(value) >= 0.95 for value in visible))
    if number == 11:
        averages = [math.fsum(prices[index - 49:index + 1]) / 50 for index in range(len(prices) - len(rows), len(prices))]
        assert check_series(series['sma-50']['data'], rows, averages) < 1e-10
        spread = [rows[index]['price'] - averages[index] for index in selected]
        print('SMA crosses, disagreements, total:', len(crossings(spread)),
              sum(left * right < 0 for left, right in zip(spread, visible)), len(visible))
        print('UNOSC crossings (time, price, SMA, U):', [(clocks[index], closes[index], round(averages[selected[index]], 3),
                                                        round(visible[index], 4)) for index in crossings(visible)])


def study(number):
    stem = f's{number:02}'
    html = (ROOT / f'{stem}.html').read_text()
    series = json.JSONDecoder().raw_decode(html.rsplit('loadFile(', 1)[1])[0]['series']
    is_market = 'ant' in series
    rows = series['ant' if is_market else 'input']['data']
    source = ROOT / ('../../../shared/data/ant.csv' if is_market else json.loads((ROOT / f'{stem}.json').read_text())['data']['file'])
    records = [line.split(';') for line in source.read_text().splitlines()]
    prices = [float(record[1]) for record in records]
    assert prices[-len(rows):] == [row.get('price', row.get('value')) for row in rows]
    assert all(row['time'] == record[0].replace(' ', 'T') + ':00' for row, record in zip(rows, records[-len(rows):]))
    for edge in {10: (50, 150, 200), 11: (50,)}.get(number, EDGES):
        changes, filtered, peaks, values = stages(prices, edge)
        error = check_series(series[f'unosc-{edge}']['data'], rows, values)
        assert error < 1e-13, (stem, edge, error)
        print(f'{stem} B={edge} error={error:.2g}', end='  ')
        if is_market:
            market(rows, series, prices, values[-len(rows):], number)
        elif number == 2:
            tail = values[128:]
            assert not any(values[3:128]) and changes[128:] == [5, 5] + [0] * 254
            print('first, first below +1, negative, minimum, offset, within 0.02:', tail[0],
                  next(index for index, value in enumerate(tail) if value < 1), crossings(tail)[0], min(tail),
                  tail.index(min(tail)), 1 + max(index for index, value in enumerate(tail) if abs(value) > 0.02))
        elif number in (3, 4, 5, 6):
            period = {3: 8, 4: 20, 5: 64, 6: 20}[number]
            start = period * math.ceil(1024 / period)
            stop = len(values) // period * period
            print('F amplitude, U amplitude, phase, range, residual %, occupancy %:',
                  abs(project(filtered[start:stop], period)), *metrics(values[start:stop], period))
            if number == 6:
                control = stages([100 + 2 * tone(index, 20) for index in range(2048)], edge)[-1]
                print('scale difference:', max(abs(left - right) for left, right in zip(values[start:], control[start:])))
        elif number == 7:
            print('peak before, reset offsets through +159, max |U| at +40…59:', peaks[1023],
                  [index for index, value in enumerate(values[1024:1184]) if abs(value) == 1],
                  max(map(abs, values[1064:1084])))
        elif number == 8:
            print('F at 255, U at 255, minimum after stop:', filtered[255], values[255], min(values[256:]))
        elif number == 9:
            assert not any(values[3:])
            print('zero')
        else:
            print('mixture components:', *(abs(project(values[1024:], period)) for period in (8, 64)))


if __name__ == '__main__':
    fixtures()
    for number in range(1, 13):
        study(number)
    print('Verified periods:', len(list(sweep())))
