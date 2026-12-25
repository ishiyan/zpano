package main

import (
	"bytes"
	"cmp"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"math"
	"path/filepath"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
	"zpano/indicators/core/outputs/shape"
	"zpano/indicators/factory"
)

var defaultLinePalette = []string{
	"#2196F3",
	"#FF9800",
	"#4CAF50",
	"#ef5350",
	"#9C27B0",
	"#00BCD4",
	"#795548",
	"#607D8B",
}

var defaultBandPalette = []string{
	"rgba(33,150,243,0.12)",
	"rgba(255,152,0,0.12)",
	"rgba(76,175,80,0.12)",
	"rgba(156,39,176,0.12)",
	"rgba(0,188,212,0.12)",
}

var defaultAreaPalette = []string{
	"rgba(38,166,154,0.35)",
	"rgba(33,150,243,0.30)",
	"rgba(255,152,0,0.30)",
	"rgba(156,39,176,0.30)",
}

type studyConfig struct {
	Description string            `json:"description"`
	Data        dataConfig        `json:"data"`
	Layout      layoutOptions     `json:"layout"`
	Indicators  []indicatorConfig `json:"indicators"`
}

type dataConfig struct {
	File         string  `json:"file"`
	DataTimeZone string  `json:"dataTimeZone"`
	Type         string  `json:"type"`
	Delimiter    string  `json:"delimiter"`
	HasHeader    bool    `json:"hasHeader"`
	Key          string  `json:"key"`
	Mnemonic     string  `json:"mnemonic"`
	Description  string  `json:"description"`
	From         *string `json:"from"`
	To           *string `json:"to"`
	Last         *int    `json:"last"`
	Warmup       *bool   `json:"warmup"`
}

type layoutOptions struct {
	viewerOptions        map[string]any `json:"-"`
	Width                any            `json:"width"`
	WidthMin             *int           `json:"widthMin"`
	WidthMax             *int           `json:"widthMax"`
	AxisLeft             *bool          `json:"axisLeft"`
	AxisRight            *bool          `json:"axisRight"`
	Crosshair            *bool          `json:"crosshair"`
	VolumeInPricePane    *bool          `json:"volumeInPricePane"`
	LinearView           string         `json:"linearView"`
	Nav                  *bool          `json:"nav"`
	TimeTicksFormat      string         `json:"timeTicksFormat"`
	TimeAnnotationFormat string         `json:"timeAnnotationFormat"`
	TimeTicks            *int           `json:"timeTicks"`
	PricePaneHeight      any            `json:"pricePaneHeight"`
	IndicatorPaneHeight  any            `json:"indicatorPaneHeight"`
	HeatmapPaneHeight    any            `json:"heatmapPaneHeight"`
	Interpolation        string         `json:"interpolation"`
}

type indicatorConfig struct {
	Identifier  core.Identifier           `json:"identifier"`
	Params      json.RawMessage           `json:"params"`
	Key         string                    `json:"key"`
	Pane        string                    `json:"pane"`
	Horizontals []horizontalSpec          `json:"horizontals"`
	Outputs     map[string]outputOverride `json:"outputs"`
}

type outputOverride struct {
	Enabled        *bool            `json:"enabled"`
	Key            string           `json:"key"`
	Mnemonic       string           `json:"mnemonic"`
	Pane           string           `json:"pane"`
	Group          string           `json:"group"`
	RenderAs       string           `json:"renderAs"`
	Baseline       *float64         `json:"baseline"`
	Color          string           `json:"color"`
	Width          *float64         `json:"width"`
	Dash           string           `json:"dash"`
	Interpolation  string           `json:"interpolation"`
	Gradient       any              `json:"gradient"`
	InvertGradient *bool            `json:"invertGradient"`
	Horizontals    []horizontalSpec `json:"horizontals"`
}

type horizontalSpec struct {
	Value float64 `json:"value"`
	Color string  `json:"color,omitempty"`
	Width float64 `json:"width,omitempty"`
	Dash  string  `json:"dash,omitempty"`
}

type studyDataFile struct {
	Description string        `json:"description,omitempty"`
	Series      orderedSeries `json:"series"`
}

type namedSeries struct {
	key   string
	entry seriesEntry
}

type orderedSeries []namedSeries

func (series orderedSeries) MarshalJSON() ([]byte, error) {
	var buffer bytes.Buffer
	buffer.WriteByte('{')
	for idx, item := range series {
		if idx > 0 {
			buffer.WriteByte(',')
		}
		keyBytes, err := marshalNoEscape(item.key)
		if err != nil {
			return nil, err
		}
		valBytes, err := marshalNoEscape(item.entry)
		if err != nil {
			return nil, err
		}
		buffer.Write(keyBytes)
		buffer.WriteByte(':')
		buffer.Write(valBytes)
	}
	buffer.WriteByte('}')
	return buffer.Bytes(), nil
}

type seriesEntry struct {
	Type           string `json:"type"`
	Mnemonic       string `json:"mnemonic,omitempty"`
	Description    string `json:"description,omitempty"`
	Color          string `json:"color,omitempty"`
	AnnotationType string `json:"annotationType,omitempty"`
	Data           any    `json:"data"`
}

type barPoint struct {
	Time   string   `json:"time"`
	Open   float64  `json:"open"`
	High   float64  `json:"high"`
	Low    float64  `json:"low"`
	Close  float64  `json:"close"`
	Volume *float64 `json:"volume,omitempty"`
}

type tradePoint struct {
	Time   string   `json:"time"`
	Price  float64  `json:"price"`
	Volume *float64 `json:"volume,omitempty"`
}

type quotePoint struct {
	Time     string   `json:"time"`
	AskPrice float64  `json:"askPrice"`
	BidPrice float64  `json:"bidPrice"`
	AskSize  *float64 `json:"askSize,omitempty"`
	BidSize  *float64 `json:"bidSize,omitempty"`
}

type scalarPoint struct {
	Time  string   `json:"time"`
	Value *float64 `json:"value"`
}

type bandPoint struct {
	Time  string   `json:"time"`
	Upper *float64 `json:"upper"`
	Lower *float64 `json:"lower"`
}

type heatmapPoint struct {
	Time                string     `json:"time"`
	ParameterFirst      float64    `json:"parameterFirst"`
	ParameterLast       float64    `json:"parameterLast"`
	ParameterResolution float64    `json:"parameterResolution,omitempty"`
	ValueMin            *float64   `json:"valueMin"`
	ValueMax            *float64   `json:"valueMax"`
	Values              []*float64 `json:"values"`
}

type levelAnnotationPoint struct {
	Value float64 `json:"value"`
	Label string  `json:"label,omitempty"`
}

type lineAnnotationPoint struct {
	Time1  string  `json:"time1"`
	Value1 float64 `json:"value1"`
	Time2  string  `json:"time2"`
	Value2 float64 `json:"value2"`
}

type studyLayoutFile struct {
	viewerOptions        map[string]any  `json:"-"`
	Description          string          `json:"description,omitempty"`
	Width                any             `json:"width"`
	WidthMin             *int            `json:"widthMin,omitempty"`
	WidthMax             *int            `json:"widthMax,omitempty"`
	Margin               layoutMargin    `json:"margin"`
	AxisLeft             bool            `json:"axisLeft"`
	AxisRight            bool            `json:"axisRight"`
	Crosshair            bool            `json:"crosshair"`
	VolumeInPricePane    bool            `json:"volumeInPricePane"`
	LinearView           string          `json:"linearView,omitempty"`
	TimeAnnotationFormat string          `json:"timeAnnotationFormat,omitempty"`
	TimeTicksFormat      string          `json:"timeTicksFormat,omitempty"`
	TimeTicks            *int            `json:"timeTicks,omitempty"`
	Nav                  *bool           `json:"nav,omitempty"`
	PricePane            layoutPane      `json:"pricePane"`
	IndicatorPanes       []layoutPane    `json:"indicatorPanes"`
	NavigationPane       *navigationPane `json:"navigationPane,omitempty"`
}

type layoutMargin struct {
	Left   int `json:"left"`
	Top    int `json:"top"`
	Right  int `json:"right"`
	Bottom int `json:"bottom"`
}

type navigationPane struct {
	Height      int  `json:"height"`
	HasLine     bool `json:"hasLine"`
	HasArea     bool `json:"hasArea"`
	HasTimeAxis bool `json:"hasTimeAxis"`
}

type layoutPane struct {
	Series                      []string            `json:"series,omitempty"`
	Height                      any                 `json:"height,omitempty"`
	ValueFormat                 string              `json:"valueFormat,omitempty"`
	ValueMarginPercentageFactor float64             `json:"valueMarginPercentageFactor"`
	Heatmap                     *heatmapOverlay     `json:"heatmap,omitempty"`
	Bands                       []bandOverlay       `json:"bands,omitempty"`
	LineAreas                   []lineAreaOverlay   `json:"lineAreas,omitempty"`
	Horizontals                 []horizontalSpec    `json:"horizontals,omitempty"`
	Lines                       []lineOverlay       `json:"lines,omitempty"`
	Annotations                 []annotationOverlay `json:"annotations,omitempty"`
}

type lineOverlay struct {
	Series        string  `json:"series"`
	Mnemonic      string  `json:"mnemonic,omitempty"`
	Color         string  `json:"color,omitempty"`
	Width         float64 `json:"width,omitempty"`
	Dash          string  `json:"dash,omitempty"`
	Interpolation string  `json:"interpolation,omitempty"`
}

type bandOverlay struct {
	Series        string `json:"series"`
	Mnemonic      string `json:"mnemonic,omitempty"`
	Color         string `json:"color"`
	Interpolation string `json:"interpolation,omitempty"`
}

type lineAreaOverlay struct {
	Series        string  `json:"series"`
	Mnemonic      string  `json:"mnemonic,omitempty"`
	Value         float64 `json:"value"`
	Color         string  `json:"color"`
	Interpolation string  `json:"interpolation,omitempty"`
}

type heatmapOverlay struct {
	Series         string `json:"series"`
	Mnemonic       string `json:"mnemonic,omitempty"`
	Gradient       any    `json:"gradient,omitempty"`
	InvertGradient bool   `json:"invertGradient"`
}

type annotationOverlay struct {
	Type   string  `json:"type"`
	Series string  `json:"series"`
	Color  string  `json:"color,omitempty"`
	Width  float64 `json:"width,omitempty"`
	Dash   string  `json:"dash,omitempty"`
}

func parseStudyConfig(rawJSON []byte) (*studyConfig, error) {
	decoder := json.NewDecoder(bytes.NewReader(rawJSON))
	decoder.DisallowUnknownFields()

	var cfg studyConfig
	if err := decodeStudyJSON(decoder, &cfg); err != nil {
		return nil, err
	}

	if strings.TrimSpace(cfg.Data.File) == "" {
		return nil, errors.New("data.file is required")
	}
	if strings.TrimSpace(cfg.Data.Type) == "" {
		return nil, errors.New("data.type is required")
	}
	if strings.TrimSpace(cfg.Data.DataTimeZone) == "" {
		cfg.Data.DataTimeZone = "local"
	}
	if cfg.Data.Last != nil && *cfg.Data.Last <= 0 {
		return nil, errors.New("data.last must be greater than 0")
	}
	if cfg.Indicators == nil {
		return nil, errors.New("indicators is required")
	}

	return &cfg, nil
}

func decodeStudyJSON(decoder *json.Decoder, dst any) error {
	if err := decoder.Decode(dst); err != nil {
		return fmt.Errorf("decode config: %w", err)
	}
	var trailing any
	if err := decoder.Decode(&trailing); !errors.Is(err, io.EOF) {
		return errors.New("decode config: unexpected trailing JSON content")
	}
	return nil
}

func resolveDelimiter(raw string) (rune, error) {
	if raw == "" {
		return ';', nil
	}
	ch, size := utf8.DecodeRuneInString(raw)
	if ch == utf8.RuneError || size != len(raw) {
		return 0, fmt.Errorf("data.delimiter must be a single character, got %q", raw)
	}
	return ch, nil
}

type resolvedOutputSpec struct {
	indicatorIdx int
	outputIdx    int
	seriesKey    string
	mnemonic     string
	description  string
	outputShape  shape.Shape
	role         core.Role
	targetPane   paneDestination
	groupKey     string
	override     outputOverride
	hasOverride  bool
}

type paneDestination int

const (
	destPrice paneDestination = iota + 1
	destOwn
	destNone
)

func parsePaneDestination(raw string, fallback core.Pane) (paneDestination, error) {
	switch strings.ToLower(strings.TrimSpace(raw)) {
	case "":
		if fallback == core.Price {
			return destPrice, nil
		}
		return destOwn, nil
	case "price":
		return destPrice, nil
	case "own":
		return destOwn, nil
	case "none":
		return destNone, nil
	default:
		return 0, fmt.Errorf("invalid pane %q (expected price, own, or none)", raw)
	}
}

func buildStudy(cfg *studyConfig, records []csvRecord) (*studyDataFile, *studyLayoutFile, error) {
	kind, err := parseDataKind(cfg.Data.Type)
	if err != nil {
		return nil, nil, err
	}

	zone, err := loadDataTimeZone(cfg.Data.DataTimeZone)
	if err != nil {
		return nil, nil, err
	}
	records = append([]csvRecord(nil), records...)
	for idx := range records {
		rec := &records[idx]
		rec.timestamp, rec.timeText, err = zone.resolve(rec.clock, false)
		if err != nil {
			return nil, nil, fmt.Errorf("line %d: %w", rec.lineNumber, err)
		}
		rec.bar.Time = rec.timestamp
		rec.quote.Time = rec.timestamp
		rec.trade.Time = rec.timestamp
		rec.scalar.Time = rec.timestamp
	}
	windowIndices, feedIndices, err := selectWindowIndicesWithZone(records, cfg.Data, zone)
	if err != nil {
		return nil, nil, err
	}

	indicators := make([]core.Indicator, len(cfg.Indicators))
	for indIdx, entry := range cfg.Indicators {
		paramsText := strings.TrimSpace(string(entry.Params))
		if paramsText == "" || paramsText == "null" {
			paramsText = "{}"
		}
		ind, createErr := factory.New(entry.Identifier, paramsText)
		if createErr != nil {
			return nil, nil, fmt.Errorf("indicator[%d] (%s): %w", indIdx, entry.Identifier, createErr)
		}
		indicators[indIdx] = ind
	}

	usedKeys := make(map[string]bool)
	primaryKey := derivePrimaryKey(cfg.Data)
	primaryKey = allocateUniqueKey(primaryKey, usedKeys)
	primaryMnemonic := cmp.Or(strings.TrimSpace(cfg.Data.Mnemonic), primaryKey)

	specs, err := resolveOutputSpecs(cfg.Indicators, indicators, usedKeys)
	if err != nil {
		return nil, nil, err
	}

	emitPositionByRecord := make(map[int]int, len(windowIndices))
	for winPos, recIdx := range windowIndices {
		emitPositionByRecord[recIdx] = winPos
	}

	emittedOutputs := make([][]core.Output, len(windowIndices))
	for winPos := range emittedOutputs {
		emittedOutputs[winPos] = make([]core.Output, len(indicators))
	}

	for _, recIdx := range feedIndices {
		rec := &records[recIdx]
		winPos, shouldEmit := emitPositionByRecord[recIdx]
		for indIdx, ind := range indicators {
			out := updateIndicatorWithRecord(ind, kind, rec)
			if shouldEmit {
				emittedOutputs[winPos][indIdx] = out
			}
		}
	}

	allFormattedTimes := make([]string, len(records))
	for idx := range records {
		allFormattedTimes[idx] = records[idx].timeText
	}

	windowTimes := make([]string, len(windowIndices))
	for winPos, recIdx := range windowIndices {
		windowTimes[winPos] = allFormattedTimes[recIdx]
	}

	var seriesList orderedSeries
	seriesList = append(seriesList, namedSeries{
		key: primaryKey,
		entry: seriesEntry{
			Type:        kind.seriesType(),
			Mnemonic:    primaryMnemonic,
			Description: cfg.Data.Description,
			Data:        buildPrimarySeriesData(kind, records, windowIndices, windowTimes),
		},
	})

	for _, spec := range specs {
		if spec.targetPane == destNone {
			continue
		}
		entry := buildIndicatorSeriesEntry(spec, emittedOutputs, windowIndices, windowTimes)
		seriesList = append(seriesList, namedSeries{
			key:   spec.seriesKey,
			entry: entry,
		})
	}

	dataFile := &studyDataFile{
		Description: cfg.Description,
		Series:      seriesList,
	}
	layoutFile := buildStudyLayout(cfg, primaryKey, specs)

	return dataFile, layoutFile, nil
}

func selectWindowIndices(records []csvRecord, cfg dataConfig) ([]int, []int, error) {
	zone, err := loadDataTimeZone(cfg.DataTimeZone)
	if err != nil {
		return nil, nil, err
	}
	return selectWindowIndicesWithZone(records, cfg, zone)
}

func selectWindowIndicesWithZone(records []csvRecord, cfg dataConfig, zone *dataTimeZone) ([]int, []int, error) {
	var hasFrom bool
	var fromTime time.Time
	if cfg.From != nil && strings.TrimSpace(*cfg.From) != "" {
		parsedFrom, err := zone.filter(*cfg.From, false)
		if err != nil {
			return nil, nil, fmt.Errorf("invalid data.from %q: %w", *cfg.From, err)
		}
		hasFrom = true
		fromTime = parsedFrom
	}

	var hasTo bool
	var toTime time.Time
	if cfg.To != nil && strings.TrimSpace(*cfg.To) != "" {
		parsedTo, err := zone.filter(*cfg.To, true)
		if err != nil {
			return nil, nil, fmt.Errorf("invalid data.to %q: %w", *cfg.To, err)
		}
		hasTo = true
		toTime = parsedTo
	}

	if hasFrom && hasTo && fromTime.After(toTime) {
		return nil, nil, errors.New("data.from must not be after data.to")
	}

	windowIndices := make([]int, 0, len(records))
	for idx := range records {
		ts := records[idx].timestamp
		if hasFrom && ts.Before(fromTime) {
			continue
		}
		if hasTo && ts.After(toTime) {
			continue
		}
		windowIndices = append(windowIndices, idx)
	}

	if cfg.Last != nil && len(windowIndices) > *cfg.Last {
		windowIndices = windowIndices[len(windowIndices)-*cfg.Last:]
	}

	warmup := true
	if cfg.Warmup != nil {
		warmup = *cfg.Warmup
	}

	if !warmup || len(windowIndices) == 0 {
		return windowIndices, windowIndices, nil
	}

	lastWindowRecordIdx := windowIndices[len(windowIndices)-1]
	feedIndices := make([]int, 0, lastWindowRecordIdx+1)
	for idx := 0; idx <= lastWindowRecordIdx; idx++ {
		if hasTo && records[idx].timestamp.After(toTime) {
			continue
		}
		feedIndices = append(feedIndices, idx)
	}

	return windowIndices, feedIndices, nil
}

func parseUpperBoundTimestamp(raw string) (time.Time, error) {
	trimmed := strings.TrimSpace(raw)
	parsed, err := parseTimestamp(trimmed)
	if err != nil {
		return time.Time{}, err
	}
	if !strings.ContainsAny(trimmed, " T") {
		return parsed.Add(24*time.Hour - time.Nanosecond), nil
	}
	return parsed, nil
}

func updateIndicatorWithRecord(ind core.Indicator, kind dataKind, rec *csvRecord) core.Output {
	switch kind {
	case kindOHLCV:
		barCopy := rec.bar
		return ind.UpdateBar(&barCopy)
	case kindTrade:
		tradeCopy := rec.trade
		return ind.UpdateTrade(&tradeCopy)
	case kindQuote:
		quoteCopy := rec.quote
		return ind.UpdateQuote(&quoteCopy)
	case kindScalar:
		scalarCopy := rec.scalar
		return ind.UpdateScalar(&scalarCopy)
	default:
		scalarCopy := rec.scalar
		return ind.UpdateScalar(&scalarCopy)
	}
}

func resolveOutputSpecs(
	configs []indicatorConfig,
	indicators []core.Indicator,
	usedKeys map[string]bool,
) ([]resolvedOutputSpec, error) {
	var allSpecs []resolvedOutputSpec

	for indIdx, ind := range indicators {
		cfg := configs[indIdx]
		meta := ind.Metadata()
		desc, hasDesc := core.DescriptorOf(meta.Identifier)

		outputCount := len(meta.Outputs)
		if hasDesc && len(desc.Outputs) > outputCount {
			outputCount = len(desc.Outputs)
		}

		for rawKey := range cfg.Outputs {
			parsedIdx, convErr := strconv.Atoi(rawKey)
			if convErr != nil || parsedIdx < 0 || parsedIdx >= outputCount {
				return nil, fmt.Errorf(
					"indicator[%d] (%s): invalid output index %q (valid 0..%d)",
					indIdx,
					cfg.Identifier,
					rawKey,
					max(outputCount-1, 0),
				)
			}
		}

		type preliminaryOutput struct {
			outputIdx   int
			mnemonic    string
			description string
			outShape    shape.Shape
			role        core.Role
			dest        paneDestination
			override    outputOverride
			hasOverride bool
		}

		var prelim []preliminaryOutput
		ownHeatmapCount := 0
		ownScalarCount := 0
		hasOwnOscillator := false
		hasOwnBoundedOscillator := false

		for outIdx := range outputCount {
			outShape := shape.Scalar
			var outRole core.Role
			outPane := core.Own
			mnemonic := fmt.Sprintf("%s[%d]", meta.Mnemonic, outIdx)
			description := meta.Description

			if outIdx < len(meta.Outputs) {
				outMeta := meta.Outputs[outIdx]
				if outMeta.Mnemonic != "" {
					mnemonic = outMeta.Mnemonic
				}
				if outMeta.Description != "" {
					description = outMeta.Description
				}
				if outMeta.Shape.IsKnown() {
					outShape = outMeta.Shape
				}
			}
			if hasDesc && outIdx < len(desc.Outputs) {
				od := desc.Outputs[outIdx]
				outShape = od.Shape
				outRole = od.Role
				outPane = od.Pane
			}

			ov, hasOv := cfg.Outputs[strconv.Itoa(outIdx)]
			if hasOv && ov.Enabled != nil && !*ov.Enabled {
				continue
			}

			paneChoice := cfg.Pane
			if hasOv && ov.Pane != "" {
				paneChoice = ov.Pane
			}
			dest, paneErr := parsePaneDestination(paneChoice, outPane)
			if paneErr != nil {
				return nil, fmt.Errorf("indicator[%d] (%s) output %d: %w", indIdx, cfg.Identifier, outIdx, paneErr)
			}
			if hasOv && ov.RenderAs != "" && ov.RenderAs != "line" && ov.RenderAs != "lineArea" {
				return nil, fmt.Errorf(
					"indicator[%d] (%s) output %d: invalid renderAs %q (expected line or lineArea)",
					indIdx,
					cfg.Identifier,
					outIdx,
					ov.RenderAs,
				)
			}

			if dest == destOwn && (!hasOv || ov.Group == "") {
				if outShape == shape.Heatmap {
					ownHeatmapCount++
				}
				if outShape == shape.Scalar {
					ownScalarCount++
				}
				if outRole == core.Oscillator {
					hasOwnOscillator = true
				}
				if outRole == core.BoundedOscillator {
					hasOwnBoundedOscillator = true
				}
			}

			prelim = append(prelim, preliminaryOutput{
				outputIdx:   outIdx,
				mnemonic:    mnemonic,
				description: description,
				outShape:    outShape,
				role:        outRole,
				dest:        dest,
				override:    ov,
				hasOverride: hasOv,
			})
		}

		overlayHeatmapAndLines := ownHeatmapCount == 1 && ownScalarCount > 0

		for _, item := range prelim {
			displayMnemonic := item.mnemonic
			if item.hasOverride && strings.TrimSpace(item.override.Mnemonic) != "" {
				displayMnemonic = strings.TrimSpace(item.override.Mnemonic)
			}

			baseKey := deriveOutputKey(cfg.Key, meta.Mnemonic, item.mnemonic, item.outputIdx, outputCount, item.override)
			seriesKey := allocateUniqueKey(baseKey, usedKeys)

			groupKey := ""
			if item.dest == destOwn {
				groupKey = resolveOwnPaneGroupKey(
					indIdx,
					item.outputIdx,
					item.outShape,
					item.role,
					item.override.Group,
					overlayHeatmapAndLines,
					hasOwnOscillator,
					hasOwnBoundedOscillator,
				)
			}

			allSpecs = append(allSpecs, resolvedOutputSpec{
				indicatorIdx: indIdx,
				outputIdx:    item.outputIdx,
				seriesKey:    seriesKey,
				mnemonic:     displayMnemonic,
				description:  item.description,
				outputShape:  item.outShape,
				role:         item.role,
				targetPane:   item.dest,
				groupKey:     groupKey,
				override:     item.override,
				hasOverride:  item.hasOverride,
			})
		}
	}

	return allSpecs, nil
}

func resolveOwnPaneGroupKey(
	indIdx, outIdx int,
	outShape shape.Shape,
	role core.Role,
	explicitGroup string,
	overlayHeatmapAndLines bool,
	hasOwnOscillator bool,
	hasOwnBoundedOscillator bool,
) string {
	if trimmed := strings.TrimSpace(explicitGroup); trimmed != "" {
		return fmt.Sprintf("custom:%s", trimmed)
	}

	if overlayHeatmapAndLines && (outShape == shape.Heatmap || outShape == shape.Scalar) {
		return fmt.Sprintf("ind:%d:heatmap_overlay", indIdx)
	}

	if outShape == shape.Heatmap {
		return fmt.Sprintf("ind:%d:heatmap:%d", indIdx, outIdx)
	}

	bucket := "other"
	switch role {
	case core.Oscillator, core.Histogram:
		bucket = "oscillator"
	case core.BoundedOscillator:
		bucket = "bounded_oscillator"
	case core.Signal, core.Envelope:
		switch {
		case hasOwnBoundedOscillator && !hasOwnOscillator:
			bucket = "bounded_oscillator"
		case hasOwnOscillator:
			bucket = "oscillator"
		case hasOwnBoundedOscillator:
			bucket = "bounded_oscillator"
		default:
			bucket = "signal_envelope"
		}
	case core.Directional:
		bucket = "directional"
	case core.Volatility:
		bucket = "volatility"
	case core.CyclePeriod:
		bucket = "cycle_period"
	case core.CyclePhase:
		bucket = "cycle_phase"
	case core.RegimeFlag:
		bucket = "regime_flag"
	case core.Reversal:
		bucket = "reversal"
	case core.Correlation:
		bucket = "correlation"
	case core.VolumeFlow:
		bucket = "volume_flow"
	case core.FractalDimension:
		bucket = "fractal_dimension"
	case core.Distribution, core.Polyline, core.SupportResistance:
		bucket = "distribution"
	}

	return fmt.Sprintf("ind:%d:%s", indIdx, bucket)
}

func derivePrimaryKey(cfg dataConfig) string {
	if trimmed := strings.TrimSpace(cfg.Key); trimmed != "" {
		return trimmed
	}
	base := filepath.Base(cfg.File)
	ext := filepath.Ext(base)
	stem := strings.TrimSuffix(base, ext)
	slug := slugifyIdentifier(stem)
	return cmp.Or(slug, "price")
}

func deriveOutputKey(
	indicatorKey, indicatorMnemonic, outputMnemonic string,
	outputIdx, outputCount int,
	ov outputOverride,
) string {
	if trimmed := strings.TrimSpace(ov.Key); trimmed != "" {
		return trimmed
	}
	if trimmedIndKey := strings.TrimSpace(indicatorKey); trimmedIndKey != "" {
		if outputCount <= 1 {
			return trimmedIndKey
		}
		suffix, hasPrefix := strings.CutPrefix(outputMnemonic, indicatorMnemonic)
		suffix = slugifyIdentifier(suffix)
		if hasPrefix && suffix != "" {
			return trimmedIndKey + "-" + suffix
		}
		return fmt.Sprintf("%s-%d", trimmedIndKey, outputIdx)
	}
	slug := slugifyIdentifier(outputMnemonic)
	return cmp.Or(slug, fmt.Sprintf("series-%d", outputIdx))
}

func slugifyIdentifier(raw string) string {
	var builder strings.Builder
	prevDash := false

	for _, ch := range strings.ToLower(strings.TrimSpace(raw)) {
		switch {
		case (ch >= 'a' && ch <= 'z') || (ch >= '0' && ch <= '9') || ch == '_':
			builder.WriteRune(ch)
			prevDash = false
		case ch == '%':
			if builder.Len() > 0 && !prevDash {
				builder.WriteByte('-')
			}
			builder.WriteString("pct")
			prevDash = false
		default:
			if builder.Len() > 0 && !prevDash {
				builder.WriteByte('-')
				prevDash = true
			}
		}
	}

	return strings.Trim(builder.String(), "-")
}

func allocateUniqueKey(candidate string, used map[string]bool) string {
	if !used[candidate] {
		used[candidate] = true
		return candidate
	}
	counter := 2
	for {
		suffixed := fmt.Sprintf("%s-%d", candidate, counter)
		if !used[suffixed] {
			used[suffixed] = true
			return suffixed
		}
		counter++
	}
}

func buildPrimarySeriesData(
	kind dataKind,
	records []csvRecord,
	windowIndices []int,
	windowTimes []string,
) any {
	switch kind {
	case kindOHLCV:
		points := make([]barPoint, len(windowIndices))
		for pos, recIdx := range windowIndices {
			rec := &records[recIdx]
			var volPtr *float64
			if rec.hasBarVolume {
				volVal := rec.bar.Volume
				volPtr = &volVal
			}
			points[pos] = barPoint{
				Time:   windowTimes[pos],
				Open:   rec.bar.Open,
				High:   rec.bar.High,
				Low:    rec.bar.Low,
				Close:  rec.bar.Close,
				Volume: volPtr,
			}
		}
		return points

	case kindTrade:
		points := make([]tradePoint, len(windowIndices))
		for pos, recIdx := range windowIndices {
			rec := &records[recIdx]
			var volPtr *float64
			if rec.hasTradeVolume {
				volVal := rec.trade.Volume
				volPtr = &volVal
			}
			points[pos] = tradePoint{
				Time:   windowTimes[pos],
				Price:  rec.trade.Price,
				Volume: volPtr,
			}
		}
		return points

	case kindQuote:
		points := make([]quotePoint, len(windowIndices))
		for pos, recIdx := range windowIndices {
			rec := &records[recIdx]
			var askSizePtr *float64
			var bidSizePtr *float64
			if rec.hasQuoteSizes {
				askSz := rec.quote.AskSize
				bidSz := rec.quote.BidSize
				askSizePtr = &askSz
				bidSizePtr = &bidSz
			}
			points[pos] = quotePoint{
				Time:     windowTimes[pos],
				AskPrice: rec.quote.Ask,
				BidPrice: rec.quote.Bid,
				AskSize:  askSizePtr,
				BidSize:  bidSizePtr,
			}
		}
		return points

	case kindScalar:
		points := make([]scalarPoint, len(windowIndices))
		for pos, recIdx := range windowIndices {
			val := records[recIdx].scalar.Value
			points[pos] = scalarPoint{
				Time:  windowTimes[pos],
				Value: &val,
			}
		}
		return points

	default:
		return []scalarPoint{}
	}
}

func buildIndicatorSeriesEntry(
	spec resolvedOutputSpec,
	emittedOutputs [][]core.Output,
	windowIndices []int,
	windowTimes []string,
) seriesEntry {
	switch spec.outputShape {
	case shape.Band:
		points := make([]bandPoint, len(windowIndices))
		for pos := range windowIndices {
			rowOut := emittedOutputs[pos][spec.indicatorIdx]
			var upperPtr *float64
			var lowerPtr *float64
			if spec.outputIdx < len(rowOut) {
				if bandVal, ok := rowOut[spec.outputIdx].(*outputs.Band); ok && bandVal != nil && !bandVal.IsEmpty() {
					upperPtr = nullableFloat(bandVal.Upper)
					lowerPtr = nullableFloat(bandVal.Lower)
				}
			}
			points[pos] = bandPoint{
				Time:  windowTimes[pos],
				Upper: upperPtr,
				Lower: lowerPtr,
			}
		}
		return seriesEntry{
			Type:        "band",
			Mnemonic:    spec.mnemonic,
			Description: spec.description,
			Data:        points,
		}

	case shape.Heatmap:
		points := make([]heatmapPoint, len(windowIndices))
		fallbackFirst := 0.0
		fallbackLast := 0.0
		fallbackRes := 0.0
		hasFallback := false

		for pos := range windowIndices {
			rowOut := emittedOutputs[pos][spec.indicatorIdx]
			if spec.outputIdx < len(rowOut) {
				if hmVal, ok := rowOut[spec.outputIdx].(*outputs.Heatmap); ok && hmVal != nil {
					if isFiniteFloat(hmVal.ParameterFirst) && isFiniteFloat(hmVal.ParameterLast) {
						fallbackFirst = hmVal.ParameterFirst
						fallbackLast = hmVal.ParameterLast
						if isFiniteFloat(hmVal.ParameterResolution) && hmVal.ParameterResolution > 0 {
							fallbackRes = hmVal.ParameterResolution
						}
						hasFallback = true
						break
					}
				}
			}
		}

		for pos := range windowIndices {
			rowOut := emittedOutputs[pos][spec.indicatorIdx]
			pFirst := fallbackFirst
			pLast := fallbackLast
			pRes := fallbackRes
			var minPtr *float64
			var maxPtr *float64
			values := []*float64{}

			if spec.outputIdx < len(rowOut) {
				if hmVal, ok := rowOut[spec.outputIdx].(*outputs.Heatmap); ok && hmVal != nil {
					if isFiniteFloat(hmVal.ParameterFirst) {
						pFirst = hmVal.ParameterFirst
					} else if !hasFallback {
						pFirst = 0
					}
					if isFiniteFloat(hmVal.ParameterLast) {
						pLast = hmVal.ParameterLast
					} else if !hasFallback {
						pLast = 0
					}
					if isFiniteFloat(hmVal.ParameterResolution) && hmVal.ParameterResolution > 0 {
						pRes = hmVal.ParameterResolution
					}
					if !hmVal.IsEmpty() {
						minPtr = nullableFloat(hmVal.ValueMin)
						maxPtr = nullableFloat(hmVal.ValueMax)
						values = make([]*float64, len(hmVal.Values))
						for valIdx, rawVal := range hmVal.Values {
							values[valIdx] = nullableFloat(rawVal)
						}
					}
				}
			}

			points[pos] = heatmapPoint{
				Time:                windowTimes[pos],
				ParameterFirst:      pFirst,
				ParameterLast:       pLast,
				ParameterResolution: pRes,
				ValueMin:            minPtr,
				ValueMax:            maxPtr,
				Values:              values,
			}
		}

		return seriesEntry{
			Type:        "heatmap",
			Mnemonic:    spec.mnemonic,
			Description: spec.description,
			Data:        points,
		}

	case shape.Levels:
		points := []levelAnnotationPoint{}
		for pos := len(windowIndices) - 1; pos >= 0; pos-- {
			rowOut := emittedOutputs[pos][spec.indicatorIdx]
			if spec.outputIdx >= len(rowOut) {
				continue
			}
			levelsVal, ok := rowOut[spec.outputIdx].(*outputs.Levels)
			if !ok || levelsVal == nil || levelsVal.IsEmpty() {
				continue
			}
			for _, lv := range levelsVal.Levels {
				if isFiniteFloat(lv.Value) {
					points = append(points, levelAnnotationPoint{Value: lv.Value})
				}
			}
			break
		}
		return seriesEntry{
			Type:           "annotation",
			AnnotationType: "hline-multi",
			Mnemonic:       spec.mnemonic,
			Description:    spec.description,
			Data:           points,
		}

	case shape.Polyline:
		segments := []lineAnnotationPoint{}
		for pos := len(windowIndices) - 1; pos >= 0; pos-- {
			rowOut := emittedOutputs[pos][spec.indicatorIdx]
			if spec.outputIdx >= len(rowOut) {
				continue
			}
			polyVal, ok := rowOut[spec.outputIdx].(*outputs.Polyline)
			if !ok || polyVal == nil || len(polyVal.Points) < 2 {
				continue
			}
			for ptIdx := range len(polyVal.Points) - 1 {
				pt1 := polyVal.Points[ptIdx]
				pt2 := polyVal.Points[ptIdx+1]
				winIdx1 := pos - pt1.Offset
				winIdx2 := pos - pt2.Offset
				if winIdx1 < 0 || winIdx1 >= len(windowTimes) || winIdx2 < 0 || winIdx2 >= len(windowTimes) {
					continue
				}
				if !isFiniteFloat(pt1.Value) || !isFiniteFloat(pt2.Value) {
					continue
				}
				segments = append(segments, lineAnnotationPoint{
					Time1:  windowTimes[winIdx1],
					Value1: pt1.Value,
					Time2:  windowTimes[winIdx2],
					Value2: pt2.Value,
				})
			}
			break
		}
		return seriesEntry{
			Type:           "annotation",
			AnnotationType: "line",
			Mnemonic:       spec.mnemonic,
			Description:    spec.description,
			Data:           segments,
		}

	default:
		points := make([]scalarPoint, len(windowIndices))
		for pos := range windowIndices {
			rowOut := emittedOutputs[pos][spec.indicatorIdx]
			var valPtr *float64
			if spec.outputIdx < len(rowOut) {
				if scalarVal, ok := rowOut[spec.outputIdx].(entities.Scalar); ok {
					valPtr = nullableFloat(scalarVal.Value)
				}
			}
			points[pos] = scalarPoint{
				Time:  windowTimes[pos],
				Value: valPtr,
			}
		}
		return seriesEntry{
			Type:        "scalar",
			Mnemonic:    spec.mnemonic,
			Description: spec.description,
			Data:        points,
		}
	}
}

func buildStudyLayout(
	cfg *studyConfig,
	primaryKey string,
	specs []resolvedOutputSpec,
) *studyLayoutFile {
	opts := cfg.Layout
	defaultInterp := cmp.Or(strings.TrimSpace(opts.Interpolation), "linear")
	priceHeight := opts.PricePaneHeight
	if priceHeight == nil {
		priceHeight = 300
	}
	indHeight := opts.IndicatorPaneHeight
	if indHeight == nil {
		indHeight = 80
	}
	hmHeight := opts.HeatmapPaneHeight
	if hmHeight == nil {
		hmHeight = 120
	}

	pricePane := layoutPane{
		Series:                      []string{primaryKey},
		Height:                      priceHeight,
		ValueFormat:                 ",.2f",
		ValueMarginPercentageFactor: 0.05,
	}

	indicatorPanes := []layoutPane{}
	paneIndexByGroup := make(map[string]int)
	firstOwnPaneByIndicator := make(map[int]int)

	lineColorIdx := 0
	bandColorIdx := 0
	areaColorIdx := 0

	nextLineColor := func(custom string) string {
		if trimmed := strings.TrimSpace(custom); trimmed != "" {
			return trimmed
		}
		chosen := defaultLinePalette[lineColorIdx%len(defaultLinePalette)]
		lineColorIdx++
		return chosen
	}
	nextBandColor := func(custom string) string {
		if trimmed := strings.TrimSpace(custom); trimmed != "" {
			return trimmed
		}
		chosen := defaultBandPalette[bandColorIdx%len(defaultBandPalette)]
		bandColorIdx++
		return chosen
	}
	nextAreaColor := func(custom string) string {
		if trimmed := strings.TrimSpace(custom); trimmed != "" {
			return trimmed
		}
		chosen := defaultAreaPalette[areaColorIdx%len(defaultAreaPalette)]
		areaColorIdx++
		return chosen
	}

	appendSpecToPane := func(pane *layoutPane, spec resolvedOutputSpec) {
		interp := cmp.Or(strings.TrimSpace(spec.override.Interpolation), defaultInterp)
		lineWidth := 1.5
		if spec.override.Width != nil && *spec.override.Width > 0 {
			lineWidth = *spec.override.Width
		}

		switch spec.outputShape {
		case shape.Heatmap:
			gradient := spec.override.Gradient
			if gradient == nil {
				gradient = "viridis"
			}
			invert := false
			if spec.override.InvertGradient != nil {
				invert = *spec.override.InvertGradient
			}
			pane.Heatmap = &heatmapOverlay{
				Series:         spec.seriesKey,
				Gradient:       gradient,
				InvertGradient: invert,
			}
			pane.Height = hmHeight
			pane.ValueFormat = ",.0f"

		case shape.Band:
			pane.Bands = append(pane.Bands, bandOverlay{
				Series:        spec.seriesKey,
				Color:         nextBandColor(spec.override.Color),
				Interpolation: interp,
			})

		case shape.Levels:
			pane.Annotations = append(pane.Annotations, annotationOverlay{
				Type:   "hline-multi",
				Series: spec.seriesKey,
				Color:  nextLineColor(spec.override.Color),
				Width:  lineWidth,
				Dash:   spec.override.Dash,
			})

		case shape.Polyline:
			pane.Annotations = append(pane.Annotations, annotationOverlay{
				Type:   "line",
				Series: spec.seriesKey,
				Color:  nextLineColor(spec.override.Color),
				Width:  lineWidth,
				Dash:   spec.override.Dash,
			})

		default:
			renderAsArea := spec.override.RenderAs == "lineArea" ||
				(spec.override.RenderAs == "" && spec.role == core.Histogram)
			if renderAsArea {
				baseline := 0.0
				if spec.override.Baseline != nil {
					baseline = *spec.override.Baseline
				}
				pane.LineAreas = append(pane.LineAreas, lineAreaOverlay{
					Series:        spec.seriesKey,
					Value:         baseline,
					Color:         nextAreaColor(spec.override.Color),
					Interpolation: interp,
				})
			} else {
				pane.Lines = append(pane.Lines, lineOverlay{
					Series:        spec.seriesKey,
					Color:         nextLineColor(spec.override.Color),
					Width:         lineWidth,
					Dash:          spec.override.Dash,
					Interpolation: interp,
				})
			}
		}

		if len(spec.override.Horizontals) > 0 {
			pane.Horizontals = append(pane.Horizontals, spec.override.Horizontals...)
		}
	}

	for _, spec := range specs {
		switch spec.targetPane {
		case destNone:
			continue
		case destPrice:
			appendSpecToPane(&pricePane, spec)
		case destOwn:
			paneIdx, exists := paneIndexByGroup[spec.groupKey]
			if !exists {
				paneIdx = len(indicatorPanes)
				paneIndexByGroup[spec.groupKey] = paneIdx
				indicatorPanes = append(indicatorPanes, layoutPane{
					Height:                      indHeight,
					ValueFormat:                 ",.2f",
					ValueMarginPercentageFactor: 0.05,
				})
			}
			if _, recorded := firstOwnPaneByIndicator[spec.indicatorIdx]; !recorded && spec.outputShape != shape.Heatmap {
				firstOwnPaneByIndicator[spec.indicatorIdx] = paneIdx
			}
			appendSpecToPane(&indicatorPanes[paneIdx], spec)
			if _, recorded := firstOwnPaneByIndicator[spec.indicatorIdx]; !recorded {
				firstOwnPaneByIndicator[spec.indicatorIdx] = paneIdx
			}
		}
	}

	for indIdx, indCfg := range cfg.Indicators {
		if len(indCfg.Horizontals) == 0 {
			continue
		}
		if paneIdx, ok := firstOwnPaneByIndicator[indIdx]; ok {
			indicatorPanes[paneIdx].Horizontals = append(indicatorPanes[paneIdx].Horizontals, indCfg.Horizontals...)
		} else if strings.EqualFold(strings.TrimSpace(indCfg.Pane), "price") {
			pricePane.Horizontals = append(pricePane.Horizontals, indCfg.Horizontals...)
		}
	}

	width := opts.Width
	if width == nil {
		width = "100%"
	}
	widthMin := opts.WidthMin
	if widthMin == nil && opts.WidthMax == nil {
		defaultMin := 600
		widthMin = &defaultMin
	}

	axisLeft := boolOrDefault(opts.AxisLeft, true)
	axisRight := boolOrDefault(opts.AxisRight, false)
	crosshair := boolOrDefault(opts.Crosshair, true)
	volumeInPrice := boolOrDefault(opts.VolumeInPricePane, true)
	showNav := boolOrDefault(opts.Nav, true)

	var navFlag *bool
	var navPane *navigationPane
	if showNav {
		navPane = &navigationPane{
			Height:      30,
			HasLine:     false,
			HasArea:     true,
			HasTimeAxis: true,
		}
	} else {
		falseVal := false
		navFlag = &falseVal
	}

	return &studyLayoutFile{
		viewerOptions:        opts.viewerOptions,
		Description:          cfg.Description,
		Width:                width,
		WidthMin:             widthMin,
		WidthMax:             opts.WidthMax,
		Margin:               layoutMargin{Left: 0, Top: 5, Right: 0, Bottom: 5},
		AxisLeft:             axisLeft,
		AxisRight:            axisRight,
		Crosshair:            crosshair,
		VolumeInPricePane:    volumeInPrice,
		LinearView:           opts.LinearView,
		TimeAnnotationFormat: cmp.Or(strings.TrimSpace(opts.TimeAnnotationFormat), "%Y-%m-%d"),
		TimeTicksFormat:      cmp.Or(strings.TrimSpace(opts.TimeTicksFormat), "%Y-%m-%d"),
		TimeTicks:            opts.TimeTicks,
		Nav:                  navFlag,
		PricePane:            pricePane,
		IndicatorPanes:       indicatorPanes,
		NavigationPane:       navPane,
	}
}

func boolOrDefault(ptr *bool, fallback bool) bool {
	if ptr != nil {
		return *ptr
	}
	return fallback
}

func isFiniteFloat(val float64) bool {
	return !math.IsNaN(val) && !math.IsInf(val, 0)
}

func nullableFloat(val float64) *float64 {
	if !isFiniteFloat(val) {
		return nil
	}
	copied := val
	return &copied
}

func marshalNoEscape(target any) ([]byte, error) {
	var buffer bytes.Buffer
	encoder := json.NewEncoder(&buffer)
	encoder.SetEscapeHTML(false)
	if err := encoder.Encode(target); err != nil {
		return nil, err
	}
	return bytes.TrimSuffix(buffer.Bytes(), []byte("\n")), nil
}

func marshalIndentedJSON(target any) ([]byte, error) {
	var buffer bytes.Buffer
	encoder := json.NewEncoder(&buffer)
	encoder.SetEscapeHTML(false)
	encoder.SetIndent("", "  ")
	if err := encoder.Encode(target); err != nil {
		return nil, err
	}
	return buffer.Bytes(), nil
}
