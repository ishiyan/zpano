from datetime import datetime, timedelta
from math import cos, tau
from pathlib import Path


def tone(index, period):
    return cos(tau * (index % period) / period)


def save(name, values):
    start = datetime(2025, 1, 1)
    with Path(f'{name}.csv').open('w', encoding='utf-8') as output:
        for index, value in enumerate(values):
            stamp = start + timedelta(minutes=index)
            output.write(f'{stamp:%Y-%m-%d %H:%M};{value}\n')


if __name__ == '__main__':
    save('step-up', [100] * 128 + [110] * 256)
    save('ramp', [100] * 128 + [100 + index / 10 for index in range(1, 385)])
    save('alternating', [98, 102] * 256)
    for period, amplitude in [(8, 2), (20, 2), (64, 2), (20, 4)]:
        save(f'tone-{period}-a{amplitude}', (100 + amplitude * tone(index, period) for index in range(1280)))
    save('amplitude-step', (100 + (2 if index < 512 else 8) * tone(index, 20) for index in range(1024)))
    save('mixture', (100 + 2 * tone(index, 8) + 2 * tone(index, 64) for index in range(1280)))
