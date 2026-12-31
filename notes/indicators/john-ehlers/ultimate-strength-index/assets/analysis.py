import json
import math
from itertools import groupby
from pathlib import Path
from statistics import median

from inputs import recipes


ROOT = Path(__file__).resolve().parent
LENGTHS = (14, 28, 112)


def coefficients(length):
    angle = math.sqrt(2) * math.pi / length
    radius = math.exp(-angle)
    first = 2 * radius * math.cos(angle)
    second = -radius * radius
    return (1 + first - second) / 4, first, second


def filtered(strengths, length):
    scale, first, second = coefficients(length)
    averages = [sum(strengths[max(0, index - 3):index + 1][::-1]) / 4
                for index in range(len(strengths))]
    result = averages[:3]
    for index in range(3, len(averages)):
        result.append((1 - scale) * averages[index] + (2 * scale - first) * averages[index - 1]
                      - (scale + second) * averages[index - 2] + first * result[-1] + second * result[-2])
    return result


def calculate(prices, length):
    changes = [0] + [after - before for before, after in zip(prices, prices[1:])]
    upward = filtered([max(change, 0) for change in changes], length)
    downward = filtered([max(-change, 0) for change in changes], length)
    output, gate = [], []
    reading = 0
    for gain, loss in zip(upward, downward):
        gate.append(min(gain, loss) > 0.01)
        if gate[-1]:
            reading = (gain - loss) / (gain + loss)
        output.append(reading)
    return output, gate, upward, downward


def hann(prices):
    weights = [1 - math.cos(math.tau * lag / 15) for lag in range(1, 15)]
    changes = [after - before for before, after in zip(prices, prices[1:])]
    output = [0] * 14
    for index in range(14, len(prices)):
        terms = [weight * change for weight, change in zip(weights, changes[index - 14:index][::-1])]
        total = sum(map(abs, terms))
        output.append(sum(terms) / total if total else output[-1])
    return output


def check(number, prices, expected):
    html = (ROOT / f's{number:02}.html').read_text()
    series = json.JSONDecoder().raw_decode(html.rsplit('loadFile(', 1)[1])[0]['series']
    records = series.pop('ant' if number < 4 else 'input')['data']
    assert [row.get('value', row.get('price')) for row in records] == prices[-len(records):]
    assert series.keys() == expected.keys()
    for key, values in expected.items():
        points = series[key]['data']
        assert [point['time'] for point in points] == [row['time'] for row in records]
        actual = [point['value'] for point in points]
        target = values[-len(actual):]
        if key == 'lagged':
            assert actual[:2] == [None, None]
            actual, target = actual[2:], target[2:]
        error = max(abs(left - right) for left, right in zip(actual, target, strict=True))
        assert error < 1e-13, (number, key, error)
    print(f's{number:02}: checked {len(records)} displayed records × {len(expected)} series')


def crossings(values):
    previous = 0
    events = []
    for index, value in enumerate(values):
        if value * previous < 0:
            events.append((index, value > 0))
        if value:
            previous = value
    return events


def longest(flags):
    return max((len(list(run)) for flag, run in groupby(flags) if flag), default=0)


def market():
    rows = (ROOT / '../../../shared/data/ant.csv').read_text().splitlines()
    prices = [float(row.split(';')[1]) for row in rows]
    visible = slice(next(index for index, row in enumerate(rows) if row.startswith('2026-12-11 09:15')),
                    next(index for index, row in enumerate(rows) if row.startswith('2026-12-11 16:15')) + 1)
    paths = {length: calculate(prices, length) for length in LENGTHS}
    current = paths[28][0]
    delayed = [None, None] + current[:-2]
    comparison = hann(prices)
    check(1, prices, {f'usi{length}': paths[length][0] for length in LENGTHS})
    check(2, prices, {'usi28': current, 'hann': comparison})
    check(3, prices, {'usi28': current, 'lagged': delayed})
    print('Selection:', len(rows[visible]), 'records')
    for length, (output, gate, *_) in paths.items():
        values = output[visible]
        positive = [value > 0 for value in values]
        negative = [value < 0 for value in values]
        print(length, 'crossings, positive, negative, longest +/−, holds:', len(crossings(values)),
              sum(positive), sum(negative), longest(positive), longest(negative), gate[visible].count(False))
    events = crossings(current[visible])
    other = crossings(comparison[visible])
    candidates = sorted((abs(left - right), left, right) for left, rising in events
                        for right, upward in other if rising == upward and abs(left - right) <= 6)
    used, paired, offsets = set(), set(), []
    for _, left, right in candidates:
        if left not in used and right not in paired:
            used.add(left)
            paired.add(right)
            offsets.append(right - left)
    print('USI lead vs Hann:', sorted(offsets), 'median', median(offsets),
          'unmatched USI/Hann', len(events) - len(used), len(other) - len(paired))
    spread = [now - prior for now, prior in zip(current[visible], delayed[visible])]
    print('Delayed crossings:', len(crossings(spread)))
    for index, _ in crossings(spread)[:10]:
        print(rows[visible][index][:16], 'price, USI, delayed:', prices[visible][index],
              current[visible][index], delayed[visible][index])


def stimuli():
    reference = {}
    for number, (stem, prices) in enumerate(recipes(), 4):
        paths = {length: calculate(prices, length) for length in LENGTHS}
        check(number, prices, {f'usi{length}': paths[length][0] for length in LENGTHS})
        for length, (output, gate, upward, downward) in paths.items():
            if number == 4:
                assert prices[127:129] == [100, 110] and not any(output) and not any(gate)
            elif number in (5, 6):
                tail = output[512:]
                updates = [index for index, flag in enumerate(gate[512:]) if flag]
                print(length, 'before, first, peak, peak offset, end:', output[511], tail[0], max(tail),
                      tail.index(max(tail)), tail[-1], 'update offsets:', updates, 'crossings:', crossings(tail))
            else:
                period = int(stem.split('-')[1])
                values = output[1024:]
                accepted = gate[1024:]
                discrepancy = max(abs(left - right) for left, right in zip(values, values[period:]))
                offsets = sorted({(index - (3 if rising else 1) * period // 4) % period
                                  for index, rising in crossings(values)})
                print(length, 'range, accepted/cycle, longest hold, offsets, cycle error:',
                      max(values) - min(values), sum(accepted) * period / len(values),
                      longest(not flag for flag in accepted), offsets, discrepancy)
                if number == 8:
                    reference[length] = values
                if number == 10:
                    print('Max change vs A=2:', max(abs(left - right) for left, right in zip(reference[length], values)))


if __name__ == '__main__':
    market()
    stimuli()
