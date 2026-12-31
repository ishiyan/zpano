import cmath
import math
from pathlib import Path


STYLES = {
    (10, 2): ('#ffb74d', '5 3'), (20, 2): ('#81e6c0', 'none'), (30, 2): ('#b3a5ff', '11 4'),
    (20, 1.4): ('#ff96a8', '5 3'), (20, 4): ('#74c3ff', '11 4'),
}


def label(left, top, text, anchor='start', size=17, color='#dce8f4'):
    return (f'<text x="{left}" y="{top}" text-anchor="{anchor}" '
            f'font-size="{size}" fill="{color}">{text}</text>')


def save(name, title, description, panels, cases=()):
    height = 118 + len(panels) * 254
    parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="{height}" viewBox="0 0 1000 {height}">',
             f'<title>{title}</title><desc>{description}</desc>',
             '<rect width="100%" height="100%" fill="#101923"/><g font-family="Arial, sans-serif">',
             label(30, 36, title, size=23), label(30, 66, description, size=16, color='#b1c4d5')]
    for index, case in enumerate(cases):
        color, dash = STYLES[case]
        left = 560 + index * 140
        parts.append(f'<path d="M{left} 30h42" stroke="{color}" stroke-width="3" stroke-dasharray="{dash}"/>')
        parts.append(label(left + 50, 36, f'{case[0]} / {case[1]}'))
    for index, (quantity, ticks, curves) in enumerate(panels):
        top = 113 + index * 254
        parts.append(label(30, top - 14, quantity))
        horizontal = [2**power for power in range(1, 9)] if cases else range(0, 201, 25)

        def position(value):
            fraction = (math.log2(value) - 1) / 7 if cases else value / 200
            return 78 + 872 * fraction

        def ordinate(value):
            return top + 178 * (ticks[-1] - value) / (ticks[-1] - ticks[0])

        for tick in horizontal:
            left = position(tick)
            parts.append(f'<path d="M{left} {top}v178" stroke="#314354"/>')
            parts.append(label(left, top + 201, tick, 'middle'))
        for tick in ticks:
            level = ordinate(tick)
            color = '#758799' if tick == 0 else '#314354'
            parts.append(f'<path d="M78 {level}h872" stroke="{color}"/>')
            parts.append(label(65, level + 6, f'{tick:g}', 'end'))
        for (color, dash), points in curves:
            coordinates = []
            for moment, value in points:
                assert ticks[0] <= value <= ticks[-1], (quantity, value)
                coordinates.append(f'{position(moment):.2f},{ordinate(value):.2f}')
            parts.append(f'<polyline fill="none" stroke="{color}" stroke-width="2.6" '
                         f'stroke-dasharray="{dash}" points="{" ".join(coordinates)}"/>')
    axis = 'Period (samples per cycle, logarithmic scale)' if cases else 'Samples since the step'
    parts.extend([label(514, height - 19, axis, 'middle'), '</g></svg>'])
    Path(name + '.svg').write_text('\n'.join(parts) + '\n', encoding='utf-8')


def draw(response, edges, widths, step):
    gains = {}
    phases = []
    delays = []
    for case in dict.fromkeys(edges + widths):
        grid = [response(*case, index / 8192) for index in range(4097)]
        assert abs(grid[0]) == 0 and abs(grid[-1]) < 1e-14
        peak = max(range(len(grid)), key=lambda index: abs(grid[index]))
        print(case, 'peak gain, period', abs(grid[peak]), 8192 / peak)
        gains[case] = [(8192 / index, abs(grid[index])) for index in range(4096, 31, -1)]
        if case in edges:
            valid = [index for index in range(4095, 31, -1) if abs(grid[index]) >= 0.05]
            phases.append((STYLES[case], [(8192 / index, math.degrees(cmath.phase(grid[index])))
                                          for index in valid]))
            delays.append((STYLES[case], [(8192 / index, -cmath.phase(grid[index + 1] / grid[index - 1])
                                           * 4096 / math.tau) for index in valid]))
    for name, settings, title in [('edge', edges, 'Changing the short period'),
                                  ('width', widths, 'Changing the period ratio')]:
        save('raw-frequency-' + name, title, 'Raw difference before RMS division. Key: band edge / bandwidth.',
             [('Amplitude gain (output / input)', [0, .2, .4, .6, .8, 1, 1.2],
               [(STYLES[case], gains[case]) for case in settings])], settings)
    save('raw-phase-delay', 'Timing of the raw difference',
         'Only frequencies with raw gain of at least 0.05 are shown. Key: band edge / bandwidth.',
         [('Phase relative to input (degrees)', [-90, -45, 0, 45, 90, 135, 180], phases),
          ('Group delay (samples)', [0, 5, 10, 15, 20], delays)], edges)
    panels = []
    for values, title, ticks, color in zip(step, ['Raw difference (price)', 'Trailing RMS (price)', 'ULOSC (RMS units)'],
                                           [[-3, -2, -1, 0, 1, 2, 3, 4], [0, .25, .5, .75, 1], [-3, 0, 3, 6, 9, 12]],
                                           ['#ffb74d', '#74c3ff', '#81e6c0']):
        panels.append((title, ticks, [((color, 'none'), enumerate(values[:201]))]))
    save('step-decomposition', 'One price change, three time scales',
         '20 / 2 · Price rises from 100 to 110 at offset 0. The first changed sample leaves the RMS window at 100.', panels)
