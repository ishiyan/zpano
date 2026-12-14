from __future__ import annotations

import contextlib
import io
import json
import math
import os
import tempfile
import unittest

from py.cmd.istudy.csv_parser import (
    DataKind,
    UtcTimestamp,
    parse_csv,
    parse_timestamp,
)
from py.cmd.istudy.main import resolve_output_paths, run
from py.cmd.istudy.study import build_study, parse_study_config


class TestIStudyPython(unittest.TestCase):
    def test_lars_von_thienen_heatmap_data(self) -> None:
        lines = []
        for i in range(140):
            price = 100.0 + i * 0.15 + 10.0 * math.sin(2.0 * math.pi * i / 18.0)
            lines.append(f"2024-01-01T{i // 60:02d}:{i % 60:02d}:00Z;{price:.4f};1000")
        records = parse_csv("\n".join(lines), DataKind.TRADE, ";", False)

        for identifier, heatmap_count in (("goertzelCycleSpectrum", 3), ("completeCycleScanner", 2)):
            with self.subTest(identifier=identifier):
                params = {"window": 128, "minPeriod": 5, "maxPeriod": 48, "smoothing": 1600.0}
                if identifier == "goertzelCycleSpectrum":
                    params["step"] = 1
                cfg = parse_study_config(json.dumps({
                    "data": {"file": "synthetic.csv", "type": "trade", "dataTimeZone": "UTC"},
                    "indicators": [{"identifier": identifier, "params": params}],
                }))
                data_doc, layout_doc = build_study(cfg, records)
                data = json.loads(json.dumps(data_doc, allow_nan=False))
                heatmaps = [series for series in data["series"].values() if series["type"] == "heatmap"]
                self.assertEqual(len(heatmaps), heatmap_count)
                self.assertEqual(sum("heatmap" in pane for pane in layout_doc["indicatorPanes"]), heatmap_count)
                for series in heatmaps:
                    self.assertEqual(len(series["data"]), 140)
                    for i, point in enumerate(series["data"]):
                        with self.subTest(series=series["mnemonic"], column=i):
                            self.assertEqual(point["parameterFirst"], 5)
                            self.assertEqual(point["parameterLast"], 48)
                            self.assertEqual(point["parameterResolution"], 1)
                            if i < 127:
                                self.assertIsNone(point["valueMin"])
                                self.assertIsNone(point["valueMax"])
                                self.assertTrue(all(value is None for value in point["values"]))
                                continue
                            self.assertEqual(len(point["values"]), 44)
                            self.assertTrue(all(value is not None for value in point["values"]))
                            self.assertAlmostEqual(point["valueMin"], min(point["values"]), places=13)
                            self.assertAlmostEqual(point["valueMax"], max(point["values"]), places=13)

    def test_parse_timestamp_valid(self) -> None:
        cases = [
            ("1999/01/04", "1999-01-04T00:00:00Z"),
            ("1999/01/04 00:00", "1999-01-04T00:00:00Z"),
            ("1999/01/04 00:00:00", "1999-01-04T00:00:00Z"),
            ("1999/01/04 00:00:00.0000000", "1999-01-04T00:00:00Z"),
            ("1999-01-04", "1999-01-04T00:00:00Z"),
            ("1999-01-04 00:00", "1999-01-04T00:00:00Z"),
            ("1999-01-04 00:00:00", "1999-01-04T00:00:00Z"),
            ("1999-01-04 00:00:00.0000000", "1999-01-04T00:00:00Z"),
            ("19990104", "1999-01-04T00:00:00Z"),
            ("19990104 00:00", "1999-01-04T00:00:00Z"),
            ("19990104 00:00:00", "1999-01-04T00:00:00Z"),
            ("19990104 00:00:00.0000000", "1999-01-04T00:00:00Z"),
            ("2020-02-29T14:35:09.5Z", "2020-02-29T14:35:09.5Z"),
            ("2020-06-15 09:30:01.03125", "2020-06-15T09:30:01.03125Z"),
            ("2020-06-15T09:30:01.1234567Z", "2020-06-15T09:30:01.1234567Z"),
            ("1999-01-04T0430", "1999-01-04T04:30:00Z"),
            ("19990104T043030.25Z", "1999-01-04T04:30:30.25Z"),
            ("1999-01-04T10:00+02", "1999-01-04T08:00:00Z"),
            ("1999-01-04 10:00:00-05:30", "1999-01-04T15:30:00Z"),
            ("1999-01-04T10:00:00.100+0130", "1999-01-04T08:30:00.1Z"),
        ]
        for raw_input, expected_iso in cases:
            with self.subTest(raw_input=raw_input):
                parsed = parse_timestamp(raw_input)
                self.assertEqual(parsed.format_utc(), expected_iso)

    def test_parse_timestamp_invalid(self) -> None:
        invalid_inputs = [
            "",
            "1999010",
            "1999/01-04",
            "1999-01/04",
            "1999-02-29",
            "2021-04-31",
            "2021-13-01",
            "2021-00-10",
            "1999-01-04_00:00",
            "1999-01-04 04:30.5",
            "1999-01-04 0430.5",
            "1999-01-04 0430:00",
            "1999-01-04 04:3000",
            "1999-01-04 00:00:00.",
            "1999-01-04 00:00:00.12345678",
            "1999-01-04 24:00:00",
            "1999-01-04 12:60:00",
            "1999-01-04 12:00:60",
            "1999-01-04 12:00:00+2",
            "1999-01-04 12:00:00+24:00",
            "1999-01-04 12:00:00+02:60",
            "1999-01-04 12:00:00UTC",
        ]
        for invalid in invalid_inputs:
            with self.subTest(invalid=invalid):
                with self.assertRaises(ValueError):
                    parse_timestamp(invalid)

    def test_parse_csv_entities_and_config_validation(self) -> None:
        ohlcv_csv = (
            "\ufeff# sample comment\n"
            "date;open;high;low;close;volume\n"
            "1999/01/04 00:00:00.0000000;168;176.1;167.5;176.1;1222\n"
            "// second comment\n"
            "1999/01/05;176.1;180.0;175.0;179.5\n"
        )
        bars = parse_csv(ohlcv_csv, DataKind.OHLCV, ";", True)
        self.assertEqual(len(bars), 2)
        self.assertTrue(bars[0].has_bar_volume)
        self.assertFalse(bars[1].has_bar_volume)

        quotes = parse_csv(
            "2024-01-01T10:00:00Z;101.0;100.0;200;300\n",
            DataKind.QUOTE,
            ";",
            False,
        )
        self.assertEqual(len(quotes), 1)
        assert quotes[0].quote is not None
        self.assertAlmostEqual(quotes[0].quote.ask_price, 101.0, places=13)
        self.assertAlmostEqual(quotes[0].quote.bid_price, 100.0, places=13)

        with self.assertRaises(ValueError):
            parse_study_config('{"data":{"file":"a.csv","type":"ohlcv"},"indicators":[],"extra":1}')
        with self.assertRaises(ValueError):
            parse_study_config('{"data":{"file":"a.csv","type":"ohlcv"},"indicators":[]} {}')
        with self.assertRaises(ValueError):
            parse_study_config('{"data":{"file":"a.csv","type":"ohlcv","last":0},"indicators":[]}')

    def test_warmup_overrides_and_cli(self) -> None:
        csv_lines = []
        for day in range(1, 21):
            csv_lines.append(
                f"2020-01-{day:02d};{100 + day};{102 + day};{99 + day};{101 + day};{1000 + day}"
            )
        records = parse_csv("\n".join(csv_lines), DataKind.OHLCV, ";", False)

        cfg_warm = parse_study_config(
            json.dumps(
                {
                    "data": {"file": "bars.csv", "type": "ohlcv", "last": 5, "warmup": True},
                    "indicators": [{"identifier": "simpleMovingAverage", "params": {"length": 10}}],
                }
            )
        )
        data_warm, _ = build_study(cfg_warm, records)
        sma_warm = list(data_warm["series"].values())[1]["data"]
        self.assertEqual(len(sma_warm), 5)
        self.assertIsNotNone(sma_warm[0]["value"])

        cfg_cold = parse_study_config(
            json.dumps(
                {
                    "data": {"file": "bars.csv", "type": "ohlcv", "last": 12, "warmup": False},
                    "indicators": [{"identifier": "simpleMovingAverage", "params": {"length": 10}}],
                }
            )
        )
        data_cold, _ = build_study(cfg_cold, records)
        sma_cold = list(data_cold["series"].values())[1]["data"]
        self.assertIsNone(sma_cold[0]["value"])
        self.assertIsNotNone(sma_cold[9]["value"])

        self.assertEqual(
            resolve_output_paths("out/my-study.json"),
            ("out/my-study-data.json", "out/my-study-layout.json"),
        )

        with tempfile.TemporaryDirectory() as temp_dir:
            settings_file = os.path.join(os.path.dirname(__file__), "settings.json")
            rdsa_csv = os.path.normpath(
                os.path.join(
                    os.path.dirname(__file__),
                    "../../../to-convert/indicator-study/input/xams_rdsa_gb00b03mlx29.csv",
                )
            )
            if not os.path.exists(rdsa_csv):
                return
            out_prefix = os.path.join(temp_dir, "rdsa")
            with contextlib.redirect_stdout(io.StringIO()):
                run([settings_file, out_prefix])
            with open(out_prefix + "-data.json", "r", encoding="utf-8") as handle:
                loaded = json.load(handle)
            self.assertEqual(loaded["series"]["rdsa"]["type"], "bar")
            self.assertEqual(len(loaded["series"]["rdsa"]["data"]), 5550)

    def test_quote_study_and_overrides(self) -> None:
        csv_text = (
            "2024-01-01T10:00:00Z;101.0;100.0;200;300\n"
            "2024-01-01T10:01:00Z;102.0;101.0;250;350\n"
            "2024-01-01T10:02:00Z;103.0;102.0;260;360\n"
            "2024-01-01T10:03:00Z;104.0;103.0;270;370\n"
        )
        records = parse_csv(csv_text, DataKind.QUOTE, ";", False)
        cfg = parse_study_config(
            json.dumps(
                {
                    "data": {"file": "quotes.csv", "type": "quote", "key": "book"},
                    "layout": {"nav": False, "linearView": "bars"},
                    "indicators": [
                        {
                            "identifier": "bollingerBands",
                            "params": {"length": 3},
                            "key": "bb",
                            "outputs": {
                                "0": {"enabled": False},
                                "2": {"enabled": False},
                                "3": {"group": "shared_osc", "color": "#112233"},
                                "4": {
                                    "group": "shared_osc",
                                    "renderAs": "lineArea",
                                    "baseline": 0.5,
                                },
                            },
                        }
                    ],
                }
            )
        )
        data_doc, layout_doc = build_study(cfg, records)
        self.assertEqual(len(data_doc["series"]), 5)
        self.assertNotIn("navigationPane", layout_doc)
        self.assertIs(layout_doc["nav"], False)
        self.assertEqual(len(layout_doc["indicatorPanes"]), 1)
        pane = layout_doc["indicatorPanes"][0]
        self.assertEqual(pane["lines"][0]["color"], "#112233")
        self.assertEqual(pane["lineAreas"][0]["value"], 0.5)


class TestDataTimeZone(unittest.TestCase):
    def test_posix_day_number_boundaries(self) -> None:
        from .timezone import _Future
        cases = [
            ("STD0DST,60/2,300/2", "2027-03-01T12:00:00Z", 0),
            ("STD0DST,60/2,300/2", "2027-03-02T12:00:00Z", 3600),
            ("STD0DST,60/2,300/2", "2028-03-01T12:00:00Z", 3600),
            ("STD0DST,J59/2,J300/2", "2028-02-28T12:00:00Z", 3600),
            ("STD0DST,J60/2,J300/2", "2028-02-29T12:00:00Z", 0),
        ]
        for footer, raw, expected in cases:
            with self.subTest(footer=footer, timestamp=raw):
                self.assertEqual(_Future(footer).offset_at(parse_timestamp(raw).epoch_seconds), expected)

    def test_shared_timezone_fixtures(self) -> None:
        from pathlib import Path
        fixtures = json.loads((Path(__file__).resolve().parents[3] / "testdata/istudy/timezones.json").read_text())
        for case in fixtures["valid"] + fixtures["invalid"]:
            with self.subTest(zone=case["zone"], timestamp=case["input"]):
                def evaluate():
                    cfg = parse_study_config(json.dumps({
                        "data": {"file": "input.csv", "type": "scalar", "dataTimeZone": case["zone"]},
                        "indicators": [],
                    }))
                    records = parse_csv(case["input"] + ";1", DataKind.SCALAR, ";", False)
                    return build_study(cfg, records)[0]["series"]["input"]["data"][0]["time"]
                if "expected" in case:
                    self.assertEqual(evaluate(), case["expected"])
                else:
                    with self.assertRaises(ValueError):
                        evaluate()

    def test_dst_filter_bounds(self) -> None:
        from .timezone import DataTimeZone
        from .csv_parser import resolve_filter
        zone = DataTimeZone("America/New_York")
        for date in ("2026-03-08", "2026-11-01"):
            upper = resolve_filter(date, zone, True)
            end = resolve_filter(date + "T23:59:59.9999999", zone)
            self.assertEqual(upper.epoch_seconds, end.epoch_seconds)
            self.assertEqual(upper.nanosecond - end.nanosecond, 99)
        self.assertEqual(resolve_filter("2026-11-01T01:30:00-04:00", zone).format_utc(), "2026-11-01T05:30:00Z")


class TestLayoutViewerSettings(unittest.TestCase):
    def test_shared_layout_fixtures(self) -> None:
        from pathlib import Path
        from .csv_parser import parse_data_kind
        fixtures = json.loads((Path(__file__).resolve().parents[3] / "testdata/istudy/layouts.json").read_text())

        def at_path(value, path):
            for part in path:
                value = value[part]
            return value

        def subset(actual, expected):
            if isinstance(expected, dict):
                for key, value in expected.items():
                    subset(actual[key], value)
            else:
                self.assertEqual(actual, expected)

        for case in fixtures["cases"]:
            with self.subTest(case=case["name"]):
                cfg = parse_study_config(json.dumps(case["settings"]))
                records = parse_csv(case["csv"], parse_data_kind(cfg.data.type), ";", False)
                previous = None
                for _ in range(2):
                    layout = build_study(cfg, records)[1]
                    if previous is not None:
                        self.assertEqual(layout, previous)
                    previous = layout
                    if "expected" in case:
                        self.assertEqual(layout, case["expected"])
                    if "expectedSubset" in case:
                        subset(layout, case["expectedSubset"])
                    for check in case.get("expectedCounts", []):
                        self.assertEqual(len(at_path(layout, check["path"])), check["value"])
                    for check in case.get("arraySuffixes", []):
                        self.assertEqual(at_path(layout, check["path"])[-len(check["value"]):], check["value"])
        for invalid in fixtures["invalidSettings"]:
            with self.assertRaises(ValueError):
                parse_study_config(json.dumps(invalid))


if __name__ == "__main__":
    unittest.main()
