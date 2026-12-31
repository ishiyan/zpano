import cmath
import json
import math
import runpy
from pathlib import Path

from figures import draw


def coefficients(period):
    angle = math.sqrt(2) * math.pi / period
    radius = math.exp(-angle)
    feedback = 2 * radius * math.cos(angle)
    return (1 + feedback + radius**2) / 4, feedback, -radius**2


def response(edge, width, frequency):
    delay = cmath.exp(-math.tau * 1j * frequency)

    def path(period):
        scale, first, second = coefficients(period)
        return scale * (1 - delay)**2 / (1 - first * delay - second * delay**2)

    return path(edge * width) - path(edge)


def calculate(prices, edge, width):
    def highpass(period):
        scale, first, second = coefficients(period)
        values = [0.0] * 3
        for index in range(3, len(prices)):
            change = prices[index] - 2 * prices[index - 1] + prices[index - 2]
            values.append(scale * change + first * values[-1] + second * values[-2])
        return values

    long = highpass(edge * width)
    short = highpass(edge)
    raw = [slow - fast for slow, fast in zip(long, short)]
    rms = [None] * 99
    output = [None] * 99
    divisor = oscillator = 0.0
    for index in range(99, len(prices)):
        total = math.fsum(value**2 for value in raw[index - 99:index + 1])
        if total:
            divisor = math.sqrt(total / 100)
        if divisor:
            oscillator = raw[index] / divisor
        rms.append(divisor)
        output.append(oscillator)
    return long, short, raw, rms, output


def projection(values, period):
    return 2 * sum(value * cmath.exp(-math.tau * 1j * (index % period) / period)
                   for index, value in enumerate(values)) / len(values)


def study(number, cases, filename):
    html = Path(f's{number:02}.html').read_text(encoding='utf-8')
    data = json.JSONDecoder().raw_decode(html.rsplit('loadFile(', 1)[1])[0]['series']
    records = data['ant' if number <= 2 else 'input']['data']
    prices = [float(row.split(';')[1]) for row in Path(filename).read_text().splitlines()]
    assert prices[-len(records):] == [row.get('price', row.get('value')) for row in records]
    for edge, width in cases:
        key = f'ulosc-{edge}-{width}'.replace('.', '-')
        points = data[key]['data']
        long, short, raw, rms, result = calculate(prices, edge, width)
        expected = result[-len(records):]
        assert len(points) == len(records)
        assert all(point['time'] == record['time'] for point, record in zip(points, records))
        actual = [point['value'] for point in points]
        assert all((left is None) == (right is None) for left, right in zip(expected, actual))
        error = max(abs(left - right) for left, right in zip(expected, actual) if left is not None)
        assert error < 1e-13, (number, key, error)
        print(f's{number:02} {edge}/{width} max chart difference {error:.2g}', end=': ')
        if number <= 2:
            visible = [value for record, value in zip(records, actual)
                       if '2026-12-11T09:15' <= record['time'][:16] <= '2026-12-11T16:15']
            print(len(visible), 'samples, crossings', sum(left * right < 0 for left, right in zip(visible, visible[1:])),
                  'outside ±1', sum(abs(value) > 1 for value in visible), 'range', min(visible), max(visible))
        elif number <= 4:
            tail = actual[128:]
            assert actual[99:128] == [0] * 29 and abs(tail[0] - 10) < 1e-13
            print('negative at', next(offset for offset, value in enumerate(tail) if value < 0),
                  'min', min(tail), 'at', tail.index(min(tail)), 'last 100 peak', max(map(abs, tail[-100:])))
        elif number <= 8:
            period = [8, 25, 100, 25][number - 5]
            gain = response(edge, width, 1 / period)
            amplitude = 4 if number == 8 else 2
            assert abs(projection(raw[-1000:], period) - amplitude * gain) < 1e-12
            assert max(abs(first - second) for first, second in zip(result[1000:1400], result[1600:])) < 1e-12
            print('gain, phase°, RMS, fitted amplitude, range', abs(gain), math.degrees(cmath.phase(gain)),
                  rms[-1], abs(projection(result[-1000:], period)), min(actual), max(actual))
        elif number == 9:
            print('fitted amplitudes at 8, 25, 100', [abs(projection(result[-1000:], period)) for period in (8, 25, 100)])
        else:
            print('peak', max(actual[1000:]), 'at', actual.index(max(actual[1000:])),
                  'RMS at 999, 1000, 1099, 1999', [rms[index] for index in (999, 1000, 1099, 1999)])


if __name__ == '__main__':
    fixture = runpy.run_path('../../../../../py/indicators/john_ehlers/ultimate_oscillator/test_testdata.py')
    example = calculate(fixture['INPUT_CLOSE'], 20, 2)
    print('Fixture index 99:', [series[99] for series in example])
    assert abs(example[-1][99] - fixture['EXPECTED_BE20_BW2'][99]) < 1e-13
    edges = [(10, 2), (20, 2), (30, 2)]
    widths = [(20, 1.4), (20, 2), (20, 4)]
    for number, settings in enumerate([edges, widths], 1):
        study(number, settings, '../../../shared/data/ant.csv')
        study(number + 2, settings, 'step-up.csv')
    for number, name in enumerate(['tone-8-a2', 'tone-25-a2', 'tone-100-a2', 'tone-25-a4',
                                   'tone-8-25-100-a2', 'amplitude-step'], 5):
        study(number, edges if number == 9 else [(20, 2)], name + '.csv')
    step = calculate([100] * 128 + [110] * 512, 20, 2)
    for offset in (0, 5, 99, 100, 150, 200, 300, 511):
        print('Step', offset, [series[128 + offset] for series in step[2:]])
    draw(response, edges, widths, [series[128:] for series in step[2:]])
