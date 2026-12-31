"""Build the synthetic OHLC bars and optionally extract the archived SPY sample."""

import csv
import math
import sys
from datetime import date, timedelta
from pathlib import Path
from xml.etree import ElementTree
from zipfile import ZipFile


ASSETS = Path(__file__).resolve().parent


def save(name, rows):
    with (ASSETS / f'{name}.csv').open('w', newline='') as destination:
        csv.writer(destination, delimiter=';', lineterminator='\n').writerows(rows)


def synthetic(name, samples):
    start = date(2025, 1, 1)
    save(name, ((start + timedelta(days=index), close, close + span / 2,
                 close - span / 2, close) for index, (close, span) in enumerate(samples)))


def extract_spy(workbook):
    with ZipFile(workbook) as archive:
        sheet = ElementTree.fromstring(archive.read('xl/worksheets/sheet2.xml'))
    bars = []
    for row in sheet.findall('{*}sheetData/{*}row'):
        if not 16 <= int(row.get('r')) <= 236:
            continue
        cells = {cell.get('r')[0]: cell.findtext('{*}v') for cell in row.findall('{*}c')
                 if cell.get('r')[1:].isdigit()}
        day = date(1899, 12, 30) + timedelta(days=int(cells['B']))
        bars.append((day, *(float(cells[column]) for column in 'CDEF'), int(cells['G'])))
    bars.reverse()
    if len(bars) != 221 or bars[0][0] != date(2023, 5, 1) or bars[-1][0] != date(2024, 3, 15):
        raise ValueError('Expected the March 15, 2024 snapshot of InputPriceData')
    save('spy-daily', bars)


if __name__ == '__main__':
    if len(sys.argv) > 1:
        extract_spy(sys.argv[1])
    synthetic('step-up', [(100, 0)] * 128 + [(110, 0)] * 256)
    synthetic('expansion', [(100, 2)] * 128 + [(100, 10)] * 256)
    synthetic('contraction', [(100, 100)] * 50 + [(100, 0)] * 80)
    for period in (8, 64):
        synthetic(f'tone-{period}', ((100 + 4 * math.cos(math.tau * index / period), 0)
                                     for index in range(1024)))
