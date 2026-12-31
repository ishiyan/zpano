from datetime import datetime, timedelta
from math import sin, tau
from pathlib import Path


def recipes():
    yield 'step-up', [100] * 128 + [110] * 256
    alternating = [99, 100] * 256
    yield 'active-step', alternating + [110] * 512
    ascent = [100 + step / 4 for step in range(1, 257)]
    descent = [164 - step / 4 for step in range(1, 257)]
    yield 'reversal', alternating + ascent + descent
    for period, amplitude in [(8, 2), (32, 2), (128, 2), (32, 4), (32, 0.05)]:
        cycle = [100 + amplitude * sin(tau * index / period) for index in range(period)]
        yield f'tone-{period}-a{amplitude}', cycle * (2048 // period)


if __name__ == '__main__':
    start = datetime(2000, 1, 1)
    for stem, samples in recipes():
        with Path(__file__).with_name(stem + '.csv').open('w') as output:
            for index, value in enumerate(samples):
                stamp = start + timedelta(minutes=index)
                output.write(f'{stamp:%Y-%m-%d %H:%M};{value}\n')
