"""Regenerate the scalar series and istudy settings with the standard library."""

import json
import math
from datetime import datetime, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parent
EDGES = (10, 20, 50)
STYLES = {
    10: ('#ffb74d', '5,2'), 20: ('#81e6c0', ''), 50: ('#b3a5ff', '10,3'),
    150: ('#68d8ff', ''), 200: ('#ff9caa', '3,3'),
}
ANT = '../../../shared/data/ant-settings.json'
START = datetime(2000, 1, 1)


def stamp(index):
    return (START + timedelta(minutes=index)).strftime('%Y-%m-%d %H:%M')


def tone(index, period):
    return math.cos(math.tau * (index % period) / period)


def oscillator(edge):
    color, dash = STYLES[edge]
    line = dict(group='unosc', mnemonic=f'B = {edge}', color=color, width=1.9)
    if dash:
        line['dash'] = dash
    if edge in (20, 150):
        line['horizontals'] = [dict(value=0, color='#9ba8b7')]
    return dict(identifier='universalOscillator', key=f'unosc-{edge}',
                params=dict(bandEdge=edge), outputs={'0': line})


def study(number, title, **settings):
    settings['description'] = f'{title} · Universal Oscillator · dimensionless'
    path = ROOT / f's{number:02}.json'
    path.write_text(json.dumps(settings, indent=4, ensure_ascii=False) + '\n')


def scalar(number, name, title, values, last=None, selection=None):
    filename = name + '.csv'
    with (ROOT / filename).open('w') as stream:
        for index, price in enumerate(values):
            stream.write(f'{stamp(index)};{price}\n')
    data = dict(file=filename, mnemonic=title)
    if last:
        data.update(last=last, warmup=True)
    if number == 2:
        data.update(type='scalar', key='input', delimiter=';', hasHeader=False)
        layout = dict(nav=False, interpolation='linear', timeTicksFormat='%H:%M',
                      pricePaneHeight=155, indicatorPaneHeight=230, margin=dict(right=48))
        study(number, title, data=data, layout=layout, indicators=[oscillator(edge) for edge in EDGES])
    else:
        layout = {}
        if selection:
            layout['selection'] = {'from': stamp(selection[0]), 'to': stamp(selection[1])}
        study(number, title, include='s02.json', data=data, layout=layout)


def main():
    layout = dict(linearView='line', interpolation='linear', timeTicksFormat='%H:%M',
                  pricePaneHeight=255, indicatorPaneHeight=260, volumeInPricePane=False)
    study(1, 'ANT one-minute closes', include=ANT, layout=layout,
          indicators=[oscillator(edge) for edge in EDGES])
    scalar(2, 'step-up', 'Step 100 to 110 at 02:08', [100] * 128 + [110] * 256)
    for number, period, amplitude, visible in [(3, 8, 2, 64), (4, 20, 2, 100),
                                                (5, 64, 2, 256), (6, 20, 4, 100)]:
        scalar(number, f'tone-{period}-a{amplitude}', f'Period {period}, A = {amplitude}',
               [100 + amplitude * tone(index, period) for index in range(2048)], last=visible)
    scalar(7, 'amplitude-step', 'Period 20, A = 4 to 1 at 17:04',
           [100 + (4 if index < 1024 else 1) * tone(index, 20) for index in range(2048)],
           selection=(960, 1280))
    scalar(8, 'ramp', 'Ramp 100 to 116, slope 0.125',
           [100 + min(max(index - 127, 0), 128) / 8 for index in range(384)])
    scalar(9, 'alternating', 'Alternating 98 and 102', [98, 102] * 64, last=32)
    study(10, 'ANT one-minute closes · longer periods', include='s01.json',
          indicators=[oscillator(edge) for edge in (50, 150, 200)])
    line = oscillator(50)
    line['outputs']['0']['horizontals'] = [dict(value=0, color='#9ba8b7')]
    average = dict(identifier='simpleMovingAverage', key='sma-50', params=dict(length=50),
                   pane='price', outputs={'0': dict(mnemonic='SMA 50', color='#ffb74d', width=2)})
    study(11, 'ANT one-minute closes · SMA comparison', include='s01.json', indicators=[average, line])
    scalar(12, 'mixture', 'Periods 8 and 64, A = 2 each',
           [100 + 2 * tone(index, 8) + 2 * tone(index, 64) for index in range(2048)], last=256)


if __name__ == '__main__':
    main()
