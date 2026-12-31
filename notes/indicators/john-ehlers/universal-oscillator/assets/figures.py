"""Make the seven explanatory SVGs from equations and the scalar studies."""

import math
from html import escape

from analysis import response, stages, sweep
from inputs import EDGES, ROOT, STYLES

INK = '#eff5ff'
MUTED = '#b5c9dd'
GREEN, GOLD, VIOLET = '#81e6c0', '#ffb74d', '#b3a5ff'


class Diagram:
    def __init__(self, title, subtitle, height):
        self.parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="{height}" '
                      f'viewBox="0 0 1000 {height}" font-family="Arial, sans-serif">',
                      f'<title>{escape(title)}</title><desc>{escape(subtitle)}</desc>',
                      '<rect width="100%" height="100%" fill="#101c2b"/>']
        self.text(34, 42, title, INK, 27)
        self.text(34, 75, subtitle, MUTED, 19)

    def text(self, left, top, label, color=INK, size=18, anchor='start'):
        self.parts.append(f'<text x="{left}" y="{top}" font-size="{size}" text-anchor="{anchor}" '
                          f'fill="{color}">{escape(str(label))}</text>')

    def path(self, points, color, dash='', width=2.6):
        coords = ' '.join(f'{left:.2f},{top:.2f}' for left, top in points)
        self.parts.append(f'<polyline points="{coords}" fill="none" stroke="{color}" '
                          f'stroke-width="{width}" stroke-dasharray="{dash or "none"}"/>')

    def panel(self, top, label, ticks, levels, lines, height=135, marker=None):
        def horizontal(value):
            return 100 + 845 * (value - ticks[0]) / (ticks[-1] - ticks[0])

        def vertical(value):
            return top + height * (levels[-1] - value) / (levels[-1] - levels[0])

        self.text(100, top - 15, label, MUTED, 19)
        for level in levels:
            position = vertical(level)
            self.text(85, position + 6, f'{level:g}', MUTED, 17, 'end')
            self.path([(100, position), (945, position)], '#637990' if not level else '#32465a', width=1)
        for tick in ticks:
            position = horizontal(tick)
            self.path([(position, top), (position, top + height)], '#32465a', width=1)
            self.text(position, top + height + 24, f'{tick:g}', MUTED, 17, 'middle')
        if marker is not None:
            self.path([(horizontal(marker), top), (horizontal(marker), top + height)], INK, '4,4', 1.5)
        for points, color, dash in lines:
            self.path([(horizontal(index), vertical(value)) for index, value in points], color, dash)

    def legend(self, labels):
        for index, (label, color, dash) in enumerate(labels):
            left = 100 + 286 * index
            self.path([(left, 110), (left + 52, 110)], color, dash)
            self.text(left + 65, 116, label)

    def save(self, name):
        (ROOT / f'{name}.svg').write_text('\n'.join(self.parts + ['</svg>', '']), encoding='utf-8')


def schematics():
    chart = Diagram('From price to relative momentum', 'Each stage includes the current observation. Only the last stage removes the units.', 292)
    stages_text = [('Price', 'current and prior', 'price units'), ('Difference', 'two changes / 2', 'points per bar'),
                   ('SuperSmoother', 'band edge B', 'points per bar'), ('Peak control', 'filtered / peak', '−1 to +1')]
    for index, labels in enumerate(stages_text):
        center = 137 + 242 * index
        chart.parts.append(f'<rect x="{center - 102}" y="110" width="204" height="144" rx="10" fill="#20354b"/>')
        for offset, text in enumerate(labels):
            chart.text(center, 149 + offset * 37, text, (GREEN, INK, MUTED)[offset], (22, 19, 17)[offset], 'middle')
        if index < 3:
            chart.text(center + 121, 192, '→', GOLD, 30, 'middle')
    chart.save('signal-chain')

    chart = Diagram('Which changes survive the average?', 'Three consecutive prices give two adjacent changes and one signed rate per observation.', 343)
    for column, heading in enumerate(('Prices', 'One-bar changes', 'Average')):
        chart.text(100 + 325 * column, 126, heading, MUTED)
    for index, row in enumerate([('100 → 102 → 104', '+2 and +2', '+2   steady rise'),
                                 ('100 → 110 → 110', '+10 and 0', '+5   single jump'),
                                 ('98  → 102 → 98', '+4 and −4', '  0   cancellation')]):
        for column, cell in enumerate(row):
            chart.text(100 + 325 * column, 178 + 57 * index, cell, [INK, GOLD, GREEN][column], 22)
    chart.save('two-bar-difference')

    chart = Diagram('A factor of two in period', 'Low-frequency approximation: the differencer halves amplitude and quarters power per octave.', 350)
    for column, header in enumerate(('Input model', 'Power ratio', 'Amplitude ratio', 'Output power ratio')):
        chart.text([45, 287, 493, 710][column], 135, header, MUTED, 19)
    for index, (name, exponent) in enumerate([('White', 0), ('Pink', 1), ('Brownian', 2)]):
        power = 2**exponent
        row = (name, f'× {power}', f'× {math.sqrt(power):.3g}', f'× {power / 4:g}')
        for column, cell in enumerate(row):
            chart.text([45, 287, 493, 710][column], 189 + 56 * index, cell, [INK, VIOLET, GOLD, GREEN][column], 23)
    chart.save('spectral-whitening')


def transients():
    for step in (True, False):
        name = 'step-up' if step else 'amplitude-step'
        prices = [float(row.split(';')[1]) for row in (ROOT / f'{name}.csv').read_text().splitlines()]
        changes, filtered, peaks, values = stages(prices, 20)
        origin = 128 if step else 1024
        ticks = [-5, 0, 5, 10, 15, 20, 25, 30, 35, 40] if step else [-20, 0, 40, 80, 120, 160, 200]

        def trace(series, color, dash=''):
            return [(offset, series[origin + offset]) for offset in range(ticks[0], ticks[-1] + 1)], color, dash

        title = 'Two pulses, then a damped reversal' if step else 'A smaller cycle inherits a larger peak'
        subtitle = 'B = 20   /   Horizontal axes: observations from the change at the dotted line.'
        chart = Diagram(title, subtitle, 768 if step else 555)
        chart.legend([('Filtered change F', GREEN, ''), ('Peak P', GOLD, '8,4'), ('Ratio U', VIOLET, '')])
        top = 175
        if step:
            chart.panel(top, 'Two-bar difference / 2  ·  points per bar', ticks, [0, 2.5, 5], [trace(changes, INK)], marker=0)
            top += 210
        levels = [-0.2, 0, 0.5, 1, 1.5] if step else [-1, -0.5, 0, 0.5, 1]
        chart.panel(top, 'Filtered change and envelope  ·  points per bar', ticks, levels,
                    [trace(filtered, GREEN), trace(peaks, GOLD, '8,4')], marker=0)
        chart.panel(top + 210, 'Normalized output  ·  dimensionless', ticks, [-0.1, 0.5, 1] if step else [-1, 0, 1],
                    [trace(values, VIOLET)], marker=0)
        chart.save('step-decomposition' if step else 'agc-envelope')


def responses():
    legend = [(f'B = {edge}', *STYLES[edge]) for edge in EDGES]
    chart = Diagram('Transmission before peak normalization', 'Absolute amplitude gain per unit input. Horizontal axes: cycles per observation.', 558)
    chart.legend(legend)
    grid = [index / 1000 for index in range(501)]
    ticks = [0, 0.1, 0.2, 0.25, 0.3, 0.4, 0.5]
    chart.panel(175, 'Two-bar difference / 2', ticks, [0, 0.5, 1],
                [([(freq, math.sin(math.tau * freq)) for freq in grid], INK, '')])
    chart.panel(385, 'Difference followed by SuperSmoother', ticks, [0, 0.1, 0.2, 0.3, 0.4, 0.5],
                [([(freq, abs(response(edge, freq))) for freq in grid], *STYLES[edge]) for edge in EDGES])
    chart.save('linear-response')

    chart = Diagram('What survives peak normalization?', 'Separate cosine runs, amplitude 2. Horizontal axes: cycle length in observations.', 772)
    chart.legend(legend)
    measures = list(sweep())
    for index, (metric, title, levels) in enumerate([(0, 'Fundamental amplitude  ·  oscillator units', [0.95, 1.1, 1.25, 1.4]),
                                                   (1, 'Phase relative to price  ·  degrees', [-150, -90, 0, 90]),
                                                   (3, 'Residual RMS / fundamental RMS  ·  percent', [0, 4, 8, 12])]):
        chart.panel(175 + 210 * index, title, [4, 20, 40, 60, 80, 100, 128], levels,
                    [([(period, row[edge][metric]) for period, row in measures], *STYLES[edge]) for edge in EDGES])
    chart.save('periodic-response')


if __name__ == '__main__':
    schematics()
    transients()
    responses()
