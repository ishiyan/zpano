package main

import (
	"encoding/json"
	"fmt"
	"math"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func syntheticOHLCVRecords(count int) []csvRecord {
	var builder strings.Builder
	start := time.Date(2021, 1, 1, 0, 0, 0, 0, time.UTC)
	for idx := range count {
		ts := start.AddDate(0, 0, idx).Format("2006/01/02 00:00:00.0000000")
		wave := 10.0 * math.Sin(2*math.Pi*float64(idx)/18.0)
		closePrice := 100.0 + float64(idx)*0.15 + wave
		openPrice := closePrice - 0.6
		highPrice := closePrice + 1.4
		lowPrice := closePrice - 1.5
		volume := 10000 + idx*50
		fmt.Fprintf(&builder, "%s;%.4f;%.4f;%.4f;%.4f;%d\n", ts, openPrice, highPrice, lowPrice, closePrice, volume)
	}

	records, err := parseCSV(strings.NewReader(builder.String()), kindOHLCV, ';', false)
	if err != nil {
		panic(err)
	}
	return records
}

func TestBuildStudySchemaAndPaneGrouping(t *testing.T) {
	t.Parallel()

	records := syntheticOHLCVRecords(90)
	configJSON := `{
	  "description": "Synthetic study",
	  "data": {
	    "file": "synthetic.csv",
	    "type": "ohlcv",
	    "key": "synth",
	    "mnemonic": "SYNTH 1D"
	  },
	  "indicators": [
	    {
	      "identifier": "bollingerBands",
	      "params": { "length": 10, "upperMultiplier": 2.0, "lowerMultiplier": 2.0 }
	    },
	    {
	      "identifier": "exponentialMovingAverage",
	      "params": { "length": 8 }
	    },
	    {
	      "identifier": "relativeStrengthIndex",
	      "params": { "length": 14 },
	      "horizontals": [
	        { "value": 70, "color": "#ef5350", "width": 0.5, "dash": "3,3" },
	        { "value": 30, "color": "#26a69a", "width": 0.5, "dash": "3,3" }
	      ]
	    },
	    {
	      "identifier": "movingAverageConvergenceDivergence",
	      "params": { "fastLength": 12, "slowLength": 26, "signalLength": 9 }
	    },
	    {
	      "identifier": "goertzelSpectrum",
	      "params": { "length": 32, "minPeriod": 2, "maxPeriod": 20, "spectrumResolution": 1 }
	    }
	  ]
	}`

	cfg, err := parseStudyConfig([]byte(configJSON))
	if err != nil {
		t.Fatalf("parseStudyConfig failed: %v", err)
	}

	dataFile, layoutFile, err := buildStudy(cfg, records)
	if err != nil {
		t.Fatalf("buildStudy failed: %v", err)
	}

	if len(dataFile.Series) == 0 || dataFile.Series[0].key != "synth" {
		t.Fatalf("expected primary series 'synth' first, got %+v", dataFile.Series)
	}

	dataJSON, err := marshalIndentedJSON(dataFile)
	if err != nil {
		t.Fatalf("marshal data JSON failed: %v", err)
	}
	layoutJSON, err := marshalIndentedJSON(layoutFile)
	if err != nil {
		t.Fatalf("marshal layout JSON failed: %v", err)
	}

	var parsedData map[string]any
	if err := json.Unmarshal(dataJSON, &parsedData); err != nil {
		t.Fatalf("unmarshal data JSON failed: %v", err)
	}
	seriesMap, ok := parsedData["series"].(map[string]any)
	if !ok {
		t.Fatalf("expected series object in data JSON")
	}

	var parsedLayout map[string]any
	if err := json.Unmarshal(layoutJSON, &parsedLayout); err != nil {
		t.Fatalf("unmarshal layout JSON failed: %v", err)
	}
	if _, hasSeries := parsedLayout["series"]; hasSeries {
		t.Fatalf("layout JSON must not contain top-level series key")
	}

	if len(layoutFile.PricePane.Lines) != 4 {
		t.Fatalf("expected 4 pricePane lines (3 BB + 1 EMA), got %d", len(layoutFile.PricePane.Lines))
	}
	if len(layoutFile.PricePane.Bands) != 1 {
		t.Fatalf("expected 1 pricePane band (BB), got %d", len(layoutFile.PricePane.Bands))
	}

	if len(layoutFile.IndicatorPanes) != 5 {
		t.Fatalf("expected 5 indicatorPanes (BB bw, BB %%b, RSI, MACD, Goertzel), got %d", len(layoutFile.IndicatorPanes))
	}

	rsiPane := layoutFile.IndicatorPanes[2]
	if len(rsiPane.Horizontals) != 2 {
		t.Fatalf("expected 2 horizontals on RSI pane, got %d", len(rsiPane.Horizontals))
	}

	macdPane := layoutFile.IndicatorPanes[3]
	if len(macdPane.Lines) != 2 || len(macdPane.LineAreas) != 1 {
		t.Fatalf("expected MACD pane to have 2 lines and 1 histogram lineArea, got lines=%d lineAreas=%d",
			len(macdPane.Lines), len(macdPane.LineAreas))
	}
	if macdPane.LineAreas[0].Value != 0 {
		t.Fatalf("expected MACD histogram baseline 0, got %v", macdPane.LineAreas[0].Value)
	}

	goertzelPane := layoutFile.IndicatorPanes[4]
	if goertzelPane.Heatmap == nil || goertzelPane.Heatmap.Gradient != "viridis" {
		t.Fatalf("expected viridis heatmap on Goertzel pane, got %+v", goertzelPane.Heatmap)
	}

	hmSeries := seriesMap[goertzelPane.Heatmap.Series].(map[string]any)
	hmData := hmSeries["data"].([]any)
	firstHM := hmData[0].(map[string]any)
	if firstHM["valueMin"] != nil || firstHM["valueMax"] != nil || len(firstHM["values"].([]any)) != 0 {
		t.Fatalf("expected warmup heatmap entry with null min/max and empty values, got %+v", firstHM)
	}
	lastHM := hmData[len(hmData)-1].(map[string]any)
	if lastHM["valueMin"] == nil || len(lastHM["values"].([]any)) == 0 {
		t.Fatalf("expected primed heatmap entry at end of series, got %+v", lastHM)
	}
}

func TestBuildStudyHeatmapOverlayAndMultiHeatmapSplit(t *testing.T) {
	t.Parallel()

	records := syntheticOHLCVRecords(120)
	configJSON := `{
	  "data": { "file": "synthetic.csv", "type": "ohlcv" },
	  "indicators": [
	    { "identifier": "coronaSignalToNoiseRatio", "params": {} },
	    { "identifier": "completeCycleScanner", "params": {} }
	  ]
	}`

	cfg, err := parseStudyConfig([]byte(configJSON))
	if err != nil {
		t.Fatalf("parseStudyConfig failed: %v", err)
	}

	_, layoutFile, err := buildStudy(cfg, records)
	if err != nil {
		t.Fatalf("buildStudy failed: %v", err)
	}

	if len(layoutFile.IndicatorPanes) < 3 {
		t.Fatalf("expected at least 3 indicator panes, got %d", len(layoutFile.IndicatorPanes))
	}

	coronaPane := layoutFile.IndicatorPanes[0]
	if coronaPane.Heatmap == nil || len(coronaPane.Lines) != 1 {
		t.Fatalf("expected Corona SNR pane to overlay 1 line on 1 heatmap, got heatmap=%v lines=%d",
			coronaPane.Heatmap, len(coronaPane.Lines))
	}

	heatmapPaneCount := 0
	for _, pane := range layoutFile.IndicatorPanes[1:] {
		if pane.Heatmap != nil {
			heatmapPaneCount++
		}
	}
	if heatmapPaneCount != 2 {
		t.Fatalf("expected CompleteCycleScanner's 2 heatmaps in separate panes, got %d", heatmapPaneCount)
	}
}

func TestBuildStudyLarsVonThienenHeatmapData(t *testing.T) {
	t.Parallel()

	for _, test := range []struct {
		identifier   string
		params       string
		heatmapCount int
	}{
		{"goertzelCycleSpectrum", `{"window":128,"minPeriod":5,"maxPeriod":48,"step":1,"smoothing":1600.0}`, 3},
		{"completeCycleScanner", `{"window":128,"minPeriod":5,"maxPeriod":48,"smoothing":1600.0}`, 2},
	} {
		t.Run(test.identifier, func(t *testing.T) {
			t.Parallel()

			configJSON := fmt.Sprintf(`{
			  "data": {"file":"synthetic.csv","type":"ohlcv"},
			  "indicators": [{"identifier":%q,"params":%s}]
			}`, test.identifier, test.params)
			cfg, err := parseStudyConfig([]byte(configJSON))
			if err != nil {
				t.Fatal(err)
			}
			dataFile, _, err := buildStudy(cfg, syntheticOHLCVRecords(140))
			if err != nil {
				t.Fatal(err)
			}
			rawData, err := marshalIndentedJSON(dataFile)
			if err != nil {
				t.Fatal(err)
			}
			var decoded struct {
				Series map[string]struct {
					Type string         `json:"type"`
					Data []heatmapPoint `json:"data"`
				} `json:"series"`
			}
			if err := json.Unmarshal(rawData, &decoded); err != nil {
				t.Fatal(err)
			}

			heatmapCount := 0
			for key, series := range decoded.Series {
				if series.Type != "heatmap" {
					continue
				}
				heatmapCount++
				if len(series.Data) != 140 {
					t.Fatalf("%s: expected 140 heatmap columns, got %d", key, len(series.Data))
				}
				for i, point := range series.Data {
					if point.ParameterFirst != 5 || point.ParameterLast != 48 || point.ParameterResolution != 1 {
						t.Fatalf("%s column %d: incorrect parameter axis: %+v", key, i, point)
					}
					if i < 127 {
						if point.ValueMin != nil || point.ValueMax != nil {
							t.Fatalf("%s column %d: expected null warmup min/max: %+v", key, i, point)
						}
						for j, value := range point.Values {
							if value != nil {
								t.Fatalf("%s column %d: warmup value %d is not null", key, i, j)
							}
						}
						continue
					}
					if point.ValueMin == nil || point.ValueMax == nil || len(point.Values) != 44 {
						t.Fatalf("%s column %d: expected primed heatmap with 44 values: %+v", key, i, point)
					}
					minimum, maximum := math.Inf(1), math.Inf(-1)
					for j, value := range point.Values {
						if value == nil {
							t.Fatalf("%s column %d: value %d is null", key, i, j)
						}
						minimum = min(minimum, *value)
						maximum = max(maximum, *value)
					}
					if *point.ValueMin != minimum || *point.ValueMax != maximum {
						t.Fatalf("%s column %d: min/max do not match heatmap values", key, i)
					}
				}
			}
			if heatmapCount != test.heatmapCount {
				t.Fatalf("expected %d heatmap series, got %d", test.heatmapCount, heatmapCount)
			}
		})
	}
}

func TestBuildStudyLevelsAndPolylineAnnotations(t *testing.T) {
	t.Parallel()

	records := syntheticOHLCVRecords(120)
	configJSON := `{
	  "data": { "file": "synthetic.csv", "type": "ohlcv" },
	  "indicators": [
	    { "identifier": "quantumPriceLevels", "params": { "lookback": 60 } },
	    { "identifier": "movingMiniMax", "params": { "m": 4, "n": 40, "numExtrema": 3 } }
	  ]
	}`

	cfg, err := parseStudyConfig([]byte(configJSON))
	if err != nil {
		t.Fatalf("parseStudyConfig failed: %v", err)
	}

	dataFile, layoutFile, err := buildStudy(cfg, records)
	if err != nil {
		t.Fatalf("buildStudy failed: %v", err)
	}

	hasHLineMulti := false
	hasLineSegments := false
	for _, item := range dataFile.Series {
		if item.entry.Type == "annotation" && item.entry.AnnotationType == "hline-multi" {
			if pts, ok := item.entry.Data.([]levelAnnotationPoint); ok && len(pts) > 0 {
				hasHLineMulti = true
			}
		}
		if item.entry.Type == "annotation" && item.entry.AnnotationType == "line" {
			if segs, ok := item.entry.Data.([]lineAnnotationPoint); ok && len(segs) > 0 {
				hasLineSegments = true
			}
		}
	}

	if !hasHLineMulti {
		t.Fatalf("expected non-empty hline-multi annotation series from quantumPriceLevels")
	}
	if !hasLineSegments {
		t.Fatalf("expected non-empty line annotation series from movingMiniMax")
	}
	if len(layoutFile.PricePane.Annotations) == 0 {
		t.Fatalf("expected support/resistance annotations on pricePane")
	}
}

func TestBuildStudyWindowFilteringAndWarmup(t *testing.T) {
	t.Parallel()

	records := syntheticOHLCVRecords(40)

	warmConfig := `{
	  "data": {
	    "file": "synthetic.csv",
	    "type": "ohlcv",
	    "from": "2021-01-15",
	    "to": "2021-01-30",
	    "last": 10,
	    "warmup": true
	  },
	  "indicators": [
	    { "identifier": "simpleMovingAverage", "params": { "length": 10 } }
	  ]
	}`

	cfgWarm, err := parseStudyConfig([]byte(warmConfig))
	if err != nil {
		t.Fatalf("parseStudyConfig warm failed: %v", err)
	}
	dataWarm, _, err := buildStudy(cfgWarm, records)
	if err != nil {
		t.Fatalf("buildStudy warm failed: %v", err)
	}

	smaWarmPoints := dataWarm.Series[1].entry.Data.([]scalarPoint)
	if len(smaWarmPoints) != 10 {
		t.Fatalf("expected 10 windowed points, got %d", len(smaWarmPoints))
	}
	if smaWarmPoints[0].Value == nil {
		t.Fatalf("expected first windowed SMA value to be primed when warmup=true")
	}
	if smaWarmPoints[len(smaWarmPoints)-1].Time != "2021-01-30T00:00:00" {
		t.Fatalf("expected last window timestamp 2021-01-30T00:00:00, got %s", smaWarmPoints[len(smaWarmPoints)-1].Time)
	}

	coldConfig := strings.Replace(warmConfig, `"warmup": true`, `"warmup": false`, 1)
	cfgCold, err := parseStudyConfig([]byte(coldConfig))
	if err != nil {
		t.Fatalf("parseStudyConfig cold failed: %v", err)
	}
	dataCold, _, err := buildStudy(cfgCold, records)
	if err != nil {
		t.Fatalf("buildStudy cold failed: %v", err)
	}
	smaColdPoints := dataCold.Series[1].entry.Data.([]scalarPoint)
	if smaColdPoints[0].Value != nil {
		t.Fatalf("expected first SMA point to be null when warmup=false, got %v", *smaColdPoints[0].Value)
	}
	if smaColdPoints[9].Value == nil {
		t.Fatalf("expected 10th SMA point to be primed when length=10 and warmup=false")
	}
}

func TestBuildStudyQuoteAndOverrides(t *testing.T) {
	t.Parallel()

	csvText := "2024-01-01T10:00:00Z;101.0;100.0;200;300\n" +
		"2024-01-01T10:01:00Z;102.0;101.0;250;350\n" +
		"2024-01-01T10:02:00Z;103.0;102.0;260;360\n" +
		"2024-01-01T10:03:00Z;104.0;103.0;270;370\n"
	records, err := parseCSV(strings.NewReader(csvText), kindQuote, ';', false)
	if err != nil {
		t.Fatalf("parseCSV quote failed: %v", err)
	}

	configJSON := `{
	  "data": { "file": "quotes.csv", "type": "quote", "key": "book" },
	  "layout": { "nav": false, "linearView": "bars" },
	  "indicators": [
	    {
	      "identifier": "bollingerBands",
	      "params": { "length": 3 },
	      "key": "bb",
	      "outputs": {
	        "0": { "enabled": false },
	        "2": { "enabled": false },
	        "3": { "group": "shared_osc", "color": "#112233" },
	        "4": { "group": "shared_osc", "renderAs": "lineArea", "baseline": 0.5 }
	      }
	    }
	  ]
	}`

	cfg, err := parseStudyConfig([]byte(configJSON))
	if err != nil {
		t.Fatalf("parseStudyConfig failed: %v", err)
	}
	dataFile, layoutFile, err := buildStudy(cfg, records)
	if err != nil {
		t.Fatalf("buildStudy failed: %v", err)
	}

	if len(dataFile.Series) != 5 {
		t.Fatalf("expected 5 series (1 quote + 4 enabled BB outputs), got %d", len(dataFile.Series))
	}
	if layoutFile.NavigationPane != nil || layoutFile.Nav == nil || *layoutFile.Nav {
		t.Fatalf("expected navigationPane disabled when nav=false")
	}
	if len(layoutFile.IndicatorPanes) != 1 {
		t.Fatalf("expected custom group 'shared_osc' to merge BB own outputs into 1 pane, got %d", len(layoutFile.IndicatorPanes))
	}
	pane := layoutFile.IndicatorPanes[0]
	if len(pane.Lines) != 1 || pane.Lines[0].Color != "#112233" || len(pane.LineAreas) != 1 || pane.LineAreas[0].Value != 0.5 {
		t.Fatalf("unexpected custom pane overlays: %+v", pane)
	}
}

func TestRunCLIAndRDSAIntegration(t *testing.T) {
	tempDir := t.TempDir()
	csvPath := filepath.Join(tempDir, "sample.csv")
	csvContent := "2022/01/03;10;12;9;11;1000\n2022/01/04;11;13;10;12;1200\n2022/01/05;12;14;11;13;1400\n"
	if err := os.WriteFile(csvPath, []byte(csvContent), 0o644); err != nil {
		t.Fatalf("write sample csv: %v", err)
	}

	settingsPath := filepath.Join(tempDir, "settings.json")
	settingsContent := `{
	  "data": { "file": "sample.csv", "type": "ohlcv" },
	  "indicators": [
	    { "identifier": "simpleMovingAverage", "params": { "length": 2 } }
	  ]
	}`
	if err := os.WriteFile(settingsPath, []byte(settingsContent), 0o644); err != nil {
		t.Fatalf("write settings.json: %v", err)
	}

	outDir := filepath.Join(tempDir, "out")
	if err := run([]string{settingsPath, outDir + string(filepath.Separator)}); err != nil {
		t.Fatalf("run with directory output failed: %v", err)
	}
	if _, err := os.Stat(filepath.Join(outDir, "study-data.json")); err != nil {
		t.Fatalf("expected study-data.json in outDir: %v", err)
	}
	if _, err := os.Stat(filepath.Join(outDir, "study-layout.json")); err != nil {
		t.Fatalf("expected study-layout.json in outDir: %v", err)
	}

	prefixPath := filepath.Join(tempDir, "custom")
	if err := run([]string{settingsPath, prefixPath}); err != nil {
		t.Fatalf("run with prefix output failed: %v", err)
	}
	if _, err := os.Stat(filepath.Join(tempDir, "custom-data.json")); err != nil {
		t.Fatalf("expected custom-data.json: %v", err)
	}
	if _, err := os.Stat(filepath.Join(tempDir, "custom-layout.json")); err != nil {
		t.Fatalf("expected custom-layout.json: %v", err)
	}

	rdsaCSV := filepath.Clean("../../../to-convert/indicator-study/input/xams_rdsa_gb00b03mlx29.csv")
	if _, err := os.Stat(rdsaCSV); os.IsNotExist(err) {
		t.Skipf("skipping RDSA integration check: %s not present", rdsaCSV)
	}

	rdsaOutPrefix := filepath.Join(tempDir, "rdsa-study")
	if err := run([]string{"settings.json", rdsaOutPrefix}); err != nil {
		t.Fatalf("run against default settings.json failed: %v", err)
	}

	rawData, err := os.ReadFile(rdsaOutPrefix + "-data.json")
	if err != nil {
		t.Fatalf("read generated rdsa data json: %v", err)
	}
	var decoded struct {
		Series map[string]struct {
			Type string            `json:"type"`
			Data []json.RawMessage `json:"data"`
		} `json:"series"`
	}
	if err := json.Unmarshal(rawData, &decoded); err != nil {
		t.Fatalf("unmarshal generated rdsa data json: %v", err)
	}
	rdsaSeries, exists := decoded.Series["rdsa"]
	if !exists || rdsaSeries.Type != "bar" || len(rdsaSeries.Data) != 5550 {
		t.Fatalf("expected rdsa bar series with 5550 entries, got exists=%v type=%q len=%d",
			exists, rdsaSeries.Type, len(rdsaSeries.Data))
	}
}
