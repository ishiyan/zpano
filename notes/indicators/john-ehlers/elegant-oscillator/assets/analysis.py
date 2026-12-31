import cmath
import json
import math
import runpy
from pathlib import Path

from figures import draw
from inputs import tone


EDGES = (10, 20, 30)


def coefficients(edge, printed=False):
    angle = (1.414 if printed else math.sqrt(2)) * math.pi / edge
    radius = math.exp(-1.414 * 3.14159 / edge if printed else -angle)
    first = 2 * radius * math.cos(angle)
    second = -radius * radius
    return 1 - first - second, first, second


def calculate(prices, edge, printed=False):
    feed, first, second = coefficients(edge, printed)
    change = [None, None] + [new - old for old, new in zip(prices, prices[2:])]
    rms = [None] * 51
    limited = [0.0] * 51
    result = [0.0] * 51
    for index in range(51, len(prices)):
        energy = math.fsum(value * value for value in change[index - 49:index + 1])
        rms.append(math.sqrt(energy / 50))
        limited.append(math.tanh(change[index] / rms[-1]) if rms[-1] else 0.0)
        result.append(feed * (limited[-1] + limited[-2]) / 2 + first * result[-1] + second * result[-2])
    result[:51] = [None] * 51
    return change, rms, limited, result


def projection(values, period, harmonic=1):
    assert len(values) % period == 0
    weights = [cmath.exp(-1j * math.tau * harmonic * index / period) for index in range(period)]
    return 2 * sum(value * weights[index % period] for index, value in enumerate(values)) / len(values)


def fixtures():
    data = runpy.run_path('../../../../../py/indicators/john_ehlers/elegant_oscillator/test_testdata.py')
    prices = data['INPUT_CLOSE']
    for edge in (1, 2, 3, 5, 8, 10, 15, 20, 20.5, 30, 50, 252):
        expected = data['EXPECTED_BE' + str(edge).replace('.', '_')]
        values = calculate(prices, edge)[-1]
        assert len(expected) == len(values) == 252 and all(map(math.isnan, expected[:51]))
        assert all(map(math.isfinite, expected[51:])) and all(value is None for value in values[:51])
        error = max(abs(left - right) for left, right in zip(expected[51:], values[51:]))
        assert error < 1e-13, (edge, error)
    stages = calculate(prices, 20)
    rounded = calculate(prices, 20, True)[-1]
    print('Fixture at 51:', [stage[51] for stage in stages])
    print('Printed constants, maximum change:', max(abs(left - right) for left, right in zip(stages[-1][51:], rounded[51:])))


def check_study(number, filename):
    html = Path(f's{number:02}.html').read_text(encoding='utf-8')
    series = json.JSONDecoder().raw_decode(html.rsplit('loadFile(', 1)[1])[0]['series']
    rows = series['ant' if number == 1 else 'input']['data']
    source = [line.split(';') for line in Path(filename).read_text().splitlines()]
    prices = [float(row[1]) for row in source]
    assert prices[-len(rows):] == [row.get('price', row.get('value')) for row in rows]
    assert all(row['time'] == raw[0].replace(' ', 'T') + ':00' for row, raw in zip(rows, source[-len(rows):]))
    results = {}
    for edge in EDGES:
        points = series[f'elosc-{edge}']['data']
        assert len(rows) == len(points) and all(row['time'] == point['time'] for row, point in zip(rows, points))
        change, rms, _, values = calculate(prices, edge)
        actual = [point['value'] for point in points]
        pairs = list(zip(actual, values[-len(rows):]))
        assert all((left is None) == (right is None) for left, right in pairs)
        error = max(abs(left - right) for left, right in pairs if left is not None)
        assert error < 1e-13, (number, edge, error)
        results[edge] = values
        print(f's{number:02} P={edge} max error {error:.2g}', end=': ')
        if number == 1:
            visible = [point for point in points if '2026-12-11T09:15' <= point['time'] < '2026-12-11T16:16']
            crossings = sum(left['value'] * right['value'] < 0 for left, right in zip(visible, visible[1:]))
            assert crossings == {10: 61, 20: 37, 30: 21}[edge]
            print('zero crossings', crossings)
        elif number == 2:
            tail = values[128:]
            assert change[128:130] == [10, 10] and rms[179] == 0 and not any(values[51:128])
            threshold = 0.02 * max(tail)
            settle = 1 + max(index for index, value in enumerate(tail) if abs(value) > threshold)
            print('first, peak, offset, trough, offset, settle, at +51:', tail[0], max(tail), tail.index(max(tail)),
                  min(tail), tail.index(min(tail)), settle, tail[51])
        elif number == 3:
            assert abs(values[-1] - math.tanh(1)) < 1e-13
            print('peak, offset, last:', max(values[128:]), values.index(max(values[128:])) - 128, values[-1])
        elif number == 4:
            assert not any(values[51:])
            print('zero throughout')
        elif number == 9:
            reference = calculate([100 + 2 * tone(index, 20) for index in range(1024)], edge)[-1]
            differences = [abs(left - right) for left, right in zip(values[512:], reference[512:])]
            print('RMS at 511, 512, 563:', *(rms[index] for index in (511, 512, 563)),
                  'max deviation, offset, last offset > 0.001:', max(differences), differences.index(max(differences)),
                  max(index for index, value in enumerate(differences) if value > 0.001))
        else:
            periods = {5: (8,), 6: (20,), 7: (64,), 8: (20,), 10: (8, 64)}[number]
            for period in periods:
                component = projection(values[640:], period)
                print('period, amplitude, phase°:', period, abs(component), math.degrees(cmath.phase(component)))
                if len(periods) == 1:
                    peak = max(range(period), key=lambda index: values[640 + index])
                    print('3rd, peak offset:', abs(projection(values[640:], period, 3)),
                          (peak + period // 2) % period - period // 2)
    return results


def sweep():
    curves = {edge: [] for edge in EDGES}
    for period in range(4, 129):
        count = period * math.ceil(640 / period)
        prices = [100 + 2 * tone(index, period) for index in range(2 * count)]
        for edge in EDGES:
            output = calculate(prices, edge)[-1][count:]
            assert max(abs(left - right) for left, right in zip(output, output[period:])) < 1e-13
            component = projection(output, period)
            curves[edge].append((period, abs(component), math.degrees(cmath.phase(component))))
    for edge, points in curves.items():
        print('Closest to zero phase:', edge, min(points, key=lambda point: abs(point[2])))
    return curves


if __name__ == '__main__':
    fixtures()
    files = ['../../../shared/data/ant', 'step-up', 'ramp', 'alternating', 'tone-8-a2', 'tone-20-a2',
             'tone-64-a2', 'tone-20-a4', 'amplitude-step', 'mixture']
    studies = {number: check_study(number, name + '.csv') for number, name in enumerate(files, 1)}
    for edge in EDGES:
        assert max(abs(left - right) for left, right in zip(studies[6][edge][51:], studies[8][edge][51:])) < 1e-13
    draw(coefficients, calculate, sweep())
