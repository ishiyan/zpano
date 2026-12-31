import cmath
import math
from html import escape

from analysis import LENGTHS, ROOT, calculate, coefficients
from inputs import recipes


INK = '#e6edf5'
MUTED = '#bacadc'
GRID = '#344457'
MINT = '#81e6c0'
AMBER = '#ffbb63'
ROSE = '#ff95a8'
STYLES = [(AMBER, '6 3'), (MINT, ''), ('#bbaaff', '12 4')]


class Graphic:
    def __init__(self, height, title, description):
        self.items = [f'<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="{height}" '
                      f'viewBox="0 0 1000 {height}" font-family="Arial, sans-serif">',
                      f'<title>{escape(title)}</title><desc>{escape(description)}</desc>',
                      f'<rect width="1000" height="{height}" fill="#101923"/>']
        self.text(35, 39, title, 24, INK, 'start')

    def text(self, left, top, label, size=17, color=MUTED, anchor='middle'):
        self.items.append(f'<text x="{left}" y="{top}" text-anchor="{anchor}" '
                          f'font-size="{size}" fill="{color}">{escape(str(label))}</text>')

    def rect(self, left, top, width, height, color):
        self.items.append(f'<rect x="{left}" y="{top}" width="{width}" height="{height}" fill="{color}"/>')

    def line(self, points, color=GRID, dash='', width=1):
        coords = ' '.join(f'{left:.2f},{top:.2f}' for left, top in points)
        self.items.append(f'<polyline points="{coords}" fill="none" stroke="{color}" '
                          f'stroke-width="{width}" stroke-dasharray="{dash or "none"}"/>')

    def save(self, name):
        (ROOT / f'{name}.svg').write_text('\n'.join(self.items + ['</svg>', '']))


def paths():
    chart = Graphic(340, 'Two strength paths, one stored reading',
                    'Up and down magnitudes enter separate filters. Only the reading can be held.')
    for top, color, expression, symbol in [(104, MINT, 'max(Δ, 0)', 'U'), (192, ROSE, 'max(−Δ, 0)', 'D')]:
        chart.line([(105, 148), (105, top), (699, top)], color, width=2)
        for left, width, label in [(142, 121, expression), (300, 130, '4-bar mean'), (467, 174, 'Ultimate (P)')]:
            chart.rect(left, top - 26, width, 52, '#1e3043')
            chart.text(left + width / 2, top + 6, label, 18, color)
            chart.line([(left - 11, top - 5), (left - 3, top), (left - 11, top + 5)], color, width=2)
        chart.text(669, top - 10, symbol, 18, color)
        chart.line([(690, top - 5), (699, top), (690, top + 5)], color, width=2)
    chart.text(68, 155, 'Δ', 23, INK)
    chart.line([(83, 148), (105, 148)], INK, width=2)
    chart.rect(700, 78, 260, 140, '#1e3043')
    chart.text(830, 108, 'Both above 0.01?', 20, INK)
    chart.text(830, 151, 'Yes: (U − D) / (U + D)', 18, MINT)
    chart.text(830, 193, 'No: keep prior USI', 18, AMBER)
    chart.line([(35, 254), (960, 254)])
    chart.text(500, 299, 'Every accepted sample advances both filters, even when the display stays fixed.', 20, INK)
    chart.save('strength-paths')


def gate():
    chart = Graphic(465, 'Which strength pairs refresh the display?',
                    'Only points strictly above and right of the dashed threshold lines update USI.')
    chart.rect(115, 80, 350, 300, '#492d3a')
    chart.rect(215, 80, 250, 200, '#183f3c')
    for index in range(8):
        left = 115 + index * 50
        chart.text(left, 405, f'{(index - 1) / 100:.2f}', 15)
        if index < 7:
            chart.text(101, 385 - index * 50, f'{(index - 1) / 100:.2f}', 15, anchor='end')
    chart.line([(215, 80), (215, 380)], AMBER, '6 4', 2)
    chart.line([(115, 280), (465, 280)], AMBER, '6 4', 2)
    chart.line([(215, 280), (415, 80)], MUTED, '3 4', 2)
    chart.text(290, 441, 'Upward strength U', 18, INK)
    chart.text(115, 70, 'Downward strength D', 16, INK, 'start')
    chart.text(279, 128, 'USI < 0', 18, MINT)
    chart.text(402, 238, 'USI > 0', 18, MINT)
    chart.text(295, 341, 'HOLD', 21, ROSE)
    for top, label, color, detail in [(112, 'Refresh', MINT, 'U > 0.01 and D > 0.01'),
                                     (218, 'Balance', INK, 'U = D inside the refresh region'),
                                     (324, 'Hold the previous reading', ROSE, 'Either strength ≤ 0.01, including equality')]:
        chart.text(516, top, label, 22, color, 'start')
        chart.text(516, top + 35, detail, 18, MUTED, 'start')
    chart.save('conditional-balance')


def smoother(length, frequency):
    scale, first, second = coefficients(length)
    delay = cmath.exp(-1j * math.tau * frequency)
    return 1 - scale * (1 - delay)**2 / (1 - first * delay - second * delay**2)


def group_delay(length, frequency):
    step = 1e-7
    ratio = smoother(length, frequency + step) / smoother(length, frequency - step)
    return -cmath.phase(ratio) / (2 * step * math.tau)


def linear(delay_plot):
    measure = 'Group delay (samples)' if delay_plot else 'Magnitude (output / input)'
    chart = Graphic(650, f'{measure} · one linear strength path',
                    'The upper plot isolates the smoother. The lower plot includes the four-sample mean.')
    for index, (length, (color, dash)) in enumerate(zip(LENGTHS, STYLES)):
        left = 94 + 166 * index
        chart.line([(left, 75), (left + 46, 75)], color, dash, 3)
        chart.text(left + 54, 81, f'P = {length}', 17, color, 'start')
    chart.line([(617, 75), (663, 75)], INK, '2 4', 2)
    chart.text(671, 81, 'Four-sample mean alone', 17, INK, 'start')
    octaves = 7 if delay_plot else 9
    samples = 128 * octaves
    ticks = [0, 5, 10, 15, 20, 25, 30] if delay_plot else [0, 0.3, 0.6, 0.9, 1.2, 1.5]
    for panel, label in enumerate(['Ultimate Smoother alone', 'Four-sample mean followed by Ultimate Smoother']):
        top = 135 + panel * 255
        chart.text(85, top - 12, label, 18, INK, 'start')
        def row(value):
            return top + 182 * (1 - value / ticks[-1])
        for tick in ticks:
            chart.line([(85, row(tick)), (965, row(tick))])
            chart.text(73, row(tick) + 5, tick, 15, anchor='end')
        for octave in range(octaves + 1):
            left = 85 + 880 * octave / octaves
            chart.line([(left, top), (left, top + 182)])
            if panel:
                chart.text(left, top + 206, f'1/{2**(10 - octave)}', 15)
        for length, (color, dash) in [*zip(LENGTHS, STYLES), (None, (INK, '2 4'))]:
            if length is None and not panel:
                continue
            points = []
            for index in range(samples + 1):
                frequency = 2**(index / 128 - 10)
                if delay_plot:
                    value = group_delay(length, frequency) if length else 0
                    value += panel * 1.5
                else:
                    value = abs(smoother(length, frequency)) if length else 1
                    if panel:
                        value *= abs(math.cos(math.pi * frequency) * math.cos(math.tau * frequency))
                assert 0 <= value <= ticks[-1], (length, frequency, value)
                points.append((85 + 880 * index / samples, row(value)))
            chart.line(points, color, dash, 2.5)
            print(label, length, 'maximum on grid:', (row(0) - min(point[1] for point in points)) * ticks[-1] / 182)
    chart.text(525, 630, 'Frequency (cycles per sample, logarithmic)', 18, INK)
    chart.save('strength-path-delay' if delay_plot else 'strength-path-response')


def persistence():
    output, accepted, upward, downward = calculate(dict(recipes())['active-step'], 28)
    assert [index for index, flag in enumerate(accepted[512:]) if flag] == list(range(6))
    chart = Graphic(565, 'USI(28) after the step from 100 to 110',
                    'The last update is at offset five. At six the downward filter turns negative.')
    chart.text(86, 80, 'Upward U (solid) and downward D (dashed) · price units', 18, INK, 'start')
    chart.text(86, 342, 'Displayed USI · dimensionless', 18, INK, 'start')
    for top, ticks, traces in [(98, [-0.5, 0, 0.5, 1, 1.5, 2, 2.5], [(upward, MINT, ''), (downward, ROSE, '7 4')]),
                               (360, [0, 0.25, 0.5, 0.75, 1], [(output, AMBER, '')])]:
        height = 195 if top == 98 else 120
        def row(value):
            return top + height * (ticks[-1] - value) / (ticks[-1] - ticks[0])
        chart.rect(285, top, 680, height, '#263041')
        for tick in ticks:
            chart.line([(85, row(tick)), (965, row(tick))])
            chart.text(73, row(tick) + 6, tick, 16, anchor='end')
        for offset in range(-4, 41, 4):
            left = 165 + 20 * offset
            chart.line([(left, top), (left, top + height)])
            if top == 360:
                chart.text(left, 507, offset)
        chart.line([(285, top), (285, top + height)], INK, '3 3', 1.5)
        if top == 98:
            chart.line([(85, row(0.01)), (965, row(0.01))], AMBER, '2 4', 2)
            chart.text(933, 149, 'Hold from offset 6', 21, INK, 'end')
            chart.text(933, 181, 'D = −0.0178 at 6; threshold = 0.01', 17, AMBER, 'end')
        else:
            chart.text(933, 418, 'USI remains at +0.9603', 20, AMBER, 'end')
        for series, color, dash in traces:
            chart.line([(165 + 20 * offset, row(series[512 + offset])) for offset in range(-4, 41)], color, dash, 3)
    chart.text(525, 545, 'Samples from the jump', 18, INK)
    chart.save('gate-persistence')


if __name__ == '__main__':
    paths()
    gate()
    linear(False)
    linear(True)
    persistence()
