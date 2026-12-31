import cmath
import math
from pathlib import Path
from xml.sax.saxutils import escape


INK = '#edf4fc'
MUTED = '#b0c2d6'
MINT = '#81e6c0'
AMBER = '#ffb74d'
LILAC = '#b3a5ff'
BLUE = '#77cfff'
STYLES = {10: (AMBER, '6 4'), 20: (MINT, ''), 30: (LILAC, '13 5')}


class Figure:
    def __init__(self, title, description, height):
        self.parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="1080" height="{height}" viewBox="0 0 1080 {height}">',
                      f'<title>{escape(title)}</title><desc>{escape(description)}</desc>',
                      '<rect width="100%" height="100%" fill="#101925"/>']
        self.text(36, 43, title, 26, INK, 'start')

    def text(self, left, top, label, size=18, color=MUTED, anchor='middle'):
        self.parts.append(f'<text x="{left}" y="{top}" font-family="Arial, sans-serif" font-size="{size}" '
                          f'text-anchor="{anchor}" fill="{color}">{escape(str(label))}</text>')

    def line(self, points, color, dash='', width=3):
        coords = ' '.join(f'{left:.2f},{top:.2f}' for left, top in points)
        pattern = f' stroke-dasharray="{dash}"' if dash else ''
        self.parts.append(f'<polyline points="{coords}" fill="none" stroke="{color}" stroke-width="{width}"{pattern}/>')

    def legend(self, items):
        for index, (label, color, dash) in enumerate(items):
            left = 45 + 990 * index / len(items)
            self.line([(left, 80), (left + 48, 80)], color, dash)
            self.text(left + 60, 86, label, 18, INK, 'start')

    def axes(self, top, height, horizontal, vertical, title, units):
        self.text(88, top - 18, title, 19, INK, 'start')
        self.text(1030, top - 18, units, 17, MUTED, 'end')

        def position(sample, value):
            left = 88 + 942 * (sample - horizontal[0]) / (horizontal[-1] - horizontal[0])
            above = height * (vertical[-1] - value) / (vertical[-1] - vertical[0])
            return left, top + above

        for sample in horizontal:
            left, bottom = position(sample, vertical[0])
            self.line([(left, top), (left, bottom)], '#304254', width=1)
            self.text(left, bottom + 25, sample, 16)
        for value in vertical:
            left, above = position(horizontal[0], value)
            self.line([(left, above), (1030, above)], '#718498' if value == 0 else '#304254', width=1)
            self.text(left - 12, above + 6, value, 16, MUTED, 'end')
        return position

    def save(self, name):
        Path(name + '.svg').write_text('\n'.join(self.parts + ['</svg>', '']), encoding='utf-8')


def signal_chain():
    figure = Figure('From price to a dimensionless swing', 'Schematic: the current difference also enters its own RMS divisor.', 308)
    stages = [('Price', 'current sample', 'price units'), ('Difference', 'now − two ago', 'price units'),
              ('Normalize', 'divide by RMS', 'dimensionless'), ('Soft limit', 'inverse Fisher', 'inside ±1'),
              ('Smooth', 'two-pole filter', 'unclipped')]
    for index, (name, action, units) in enumerate(stages):
        left = 32 + 209 * index
        figure.parts.append(f'<rect x="{left}" y="83" width="180" height="112" rx="9" fill="#1b2c40"/>')
        figure.text(left + 90, 113, name, 21, MINT)
        figure.text(left + 90, 145, action, 17, INK)
        figure.text(left + 90, 174, units, 16)
        if index:
            figure.text(left - 14, 146, '→', 25, BLUE)
    figure.line([(331, 195), (331, 246), (540, 246), (540, 199)], BLUE, width=2)
    figure.line([(533, 208), (540, 199), (547, 208)], BLUE, width=2)
    figure.text(436, 278, 'RMS of the latest 50 differences, including the current one', 18, BLUE)
    figure.save('signal-chain')


def limiters():
    figure = Figure('Three ways to pass a normalized difference', 'The soft limiter bends before one and approaches its limits gradually.', 515)
    figure.legend([('Identity', BLUE, '3 5'), ('Hard clip at ±1', AMBER, '10 5'), ('Inverse Fisher', MINT, '')])
    position = figure.axes(145, 319, range(-3, 4), [-1.5, -1, -0.5, 0, 0.5, 1, 1.5], 'Output', 'Normalized difference →')
    figure.line([position(-1.5, -1.5), position(1.5, 1.5)], BLUE, '3 5')
    figure.line([position(value, max(-1, min(1, value))) for value in (-3, -1, 1, 3)], AMBER, '10 5')
    figure.line([position(index / 50, math.tanh(index / 50)) for index in range(-150, 151)], MINT)
    figure.save('inverse-fisher')


def normalization():
    figure = Figure('The same +2 move after two different histories', 'Each row has 49 equal-magnitude prior differences followed by +2.', 343)
    for left, label in [(40, 'Previous 49 differences'), (428, 'Now'), (575, 'RMS'), (733, 'Ratio'), (928, 'Soft limit')]:
        figure.text(left, 96, label, 18, MUTED, 'start')
    for baseline, magnitude, color in [(164, 0.5, MINT), (261, 4, AMBER)]:
        rms = math.sqrt((49 * magnitude**2 + 4) / 50)
        for index in range(49):
            left = 42 + index * 7
            figure.line([(left, baseline), (left, baseline - magnitude * 10)], color, width=4)
        figure.line([(443, baseline), (443, baseline - 20)], BLUE, width=10)
        figure.text(40, baseline + 24, f'Magnitude {magnitude}', 16, color, 'start')
        figure.text(443, baseline + 24, '+2', 16, BLUE)
        for left, value in [(595, rms), (755, 2 / rms), (960, math.tanh(2 / rms))]:
            figure.text(left, baseline - 4, f'{value:.3f}', 25, color)
    figure.text(40, 322, 'Bar height represents magnitude in price units. The ratio and soft limit have no units.', 16, MUTED, 'start')
    figure.save('rms-normalization')


def step_response(calculate):
    figure = Figure('A permanent price step produces a temporary pulse', 'The difference lasts two samples, RMS lasts 51, and the filter decays independently.', 705)
    change, rms, limited, output = calculate([100] * 128 + [110] * 256, 20)
    figure.legend([('Difference', BLUE, ''), ('RMS', AMBER, '8 4'), ('Soft limit', LILAC, '12 4'), ('ELOSC, P = 20', MINT, '')])
    for top, height, ticks, label, series in [
        (140, 112, [0, 2, 5, 10], 'Price units', [(change, BLUE, ''), (rms, AMBER, '8 4')]),
        (335, 108, [0, 0.5, 1], 'Soft limit', [(limited, LILAC, '12 4')]),
        (525, 130, [-0.05, 0, 0.1, 0.2, 0.3], 'Oscillator', [(output, MINT, '')]),
    ]:
        position = figure.axes(top, height, [-4, 0, 4, 10, 20, 30, 40, 51, 60], ticks, label, 'Samples since step →')
        for values, color, dash in series:
            figure.line([position(offset, values[128 + offset]) for offset in range(-4, 61)], color, dash)
    figure.save('step-decomposition')


def frequency(coefficients, curves):
    figure = Figure('Two linear stages, measured separately', 'The difference cancels both ends of the band. The smoother attenuates fast oscillations.', 640)
    figure.legend([(f'P = {edge}', *style) for edge, style in STYLES.items()])
    ticks = [0, 0.05, 0.1, 0.15, 0.2, 0.25, 0.3, 0.35, 0.4, 0.45, 0.5]
    frequencies = [index / 800 for index in range(401)]
    position = figure.axes(145, 165, ticks, [0, 0.5, 1, 1.5, 2], 'Two-sample difference · magnitude', 'Cycles per sample →')
    figure.line([position(freq, 2 * math.sin(math.tau * freq)) for freq in frequencies], BLUE)
    position = figure.axes(402, 183, ticks, [0, 0.25, 0.5, 0.75, 1], 'SuperSmoother · magnitude', 'Cycles per sample →')
    for edge, style in STYLES.items():
        feed, first, second = coefficients(edge)
        points = []
        for freq in frequencies:
            delay = cmath.exp(-1j * math.tau * freq)
            response = feed * (1 + delay) / (2 * (1 - first * delay - second * delay**2))
            points.append(position(freq, abs(response)))
        figure.line(points, *style)
    figure.save('linear-components')

    figure = Figure('Periodic trials of the complete oscillator', 'Each point uses a separate cosine with amplitude two. Positive phase means a lead.', 680)
    figure.legend([(f'P = {edge}', *style) for edge, style in STYLES.items()])
    for column, top, ticks, label in [(1, 145, [0, 0.25, 0.5, 0.75, 1], 'Fundamental amplitude · dimensionless'),
                                      (2, 425, [-135, -90, -45, 0, 45, 90], 'Phase relative to price · degrees')]:
        position = figure.axes(top, 196, [4, 8, 16, 24, 32, 48, 64, 80, 96, 112, 128], ticks, label, 'Period in samples →')
        for edge, points in curves.items():
            figure.line([position(point[0], point[column]) for point in points], *STYLES[edge])
    figure.save('periodic-response')


def draw(coefficients, calculate, curves):
    signal_chain()
    limiters()
    normalization()
    step_response(calculate)
    frequency(coefficients, curves)
