from datetime import datetime, timedelta
from math import cos, tau
from pathlib import Path


def save(name, values):
    start = datetime(2025, 1, 1)
    with Path(f'{name}.csv').open('w', encoding='utf-8') as output:
        for index, value in enumerate(values):
            stamp = start + timedelta(minutes=index)
            output.write(f'{stamp:%Y-%m-%d %H:%M};{value}\n')


def tone(index, period):
    return cos(tau * (index % period) / period)


save('step-up', [100] * 128 + [110] * 512)
for periods, amplitude in [((8,), 2), ((25,), 2), ((100,), 2), ((25,), 4), ((8, 25, 100), 2)]:
    name = 'tone-' + '-'.join(map(str, periods)) + f'-a{amplitude}'
    save(name, (100 + amplitude * sum(tone(index, period) for period in periods)
                for index in range(2000)))
save('amplitude-step', (100 + (2 if index < 1000 else 6) * tone(index, 25)
                        for index in range(2000)))
