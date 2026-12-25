# `istudy` — `settings.json` Configuration Reference

`istudy` reads a JSON study configuration file, loads historical market data from a CSV file, evaluates the configured technical indicators, and writes two JSON files (`study-data.json` and `study-layout.json`) compatible with `indicator-study/index.html`.

## CLI Usage

```bash
istudy <settings.json> [output-prefix-or-dir]
```

- **1 argument (`istudy settings.json`)**: writes `./study-data.json` and `./study-layout.json` in the current working directory.
- **Directory 2nd argument (`istudy settings.json ./out/` or existing directory `./out`)**: writes `./out/study-data.json` and `./out/study-layout.json` (creating parent directories if needed).
- **Prefix 2nd argument (`istudy settings.json ./out/rdsa`)**: writes `./out/rdsa-data.json` and `./out/rdsa-layout.json` (any trailing `-data.json`, `-layout.json`, `.data.json`, `.layout.json`, or `.json` suffix is stripped automatically).

**Running per language:**
- **Go**: `cd go && go run ./cmd/istudy cmd/istudy/settings.json cmd/istudy/`
- **Python**: `PYTHONPATH=. python3 -m py.cmd.istudy py/cmd/istudy/settings.json py/cmd/istudy/`
- **TypeScript**: `cd ts && npm run build && node --loader ./loader.js dist/cmd/istudy/main.js cmd/istudy/settings.json cmd/istudy/`
- **Zig**: `cd zig && zig build istudy -- src/cmd/istudy/settings.json src/cmd/istudy/`
- **Rust**: `cd rs && cargo run --release --bin istudy -- src/cmd/istudy/settings.json src/cmd/istudy/`

All five implementations parse each settings file as a JSON object and validate the resolved settings against the tool schema, including checks for unknown tool properties. `layout` accepts additional viewer settings, including new annotation types, and copies them into the generated layout.

---

## Top-Level Structure

```json
{
  "description": "Optional study description",
  "data": { ... },
  "layout": { ... },
  "indicators": [ ... ]
}
```

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `include` | `string` | No | omitted | Path to a shared JSON settings file. Each file can include one other file. |
| `description` | `string` | No | `""` | Study description copied to `study-data.json` and `study-layout.json`. |
| `data` | `object` | **Yes, after includes** | — | Input CSV path, entity type, series metadata, and optional windowing. |
| `layout` | `object` | No | `{}` | Chart-level presentation defaults and pane heights. |
| `indicators` | `array` | **Yes, after includes** | — | Ordered list of indicators to evaluate. `[]` is valid and an effective value of `null` is invalid. |

### Shared Settings

Keep common data and layout in `common.json`.

```json
{
  "data": { "file": "./data/ant.csv", "type": "trade", "last": 2048 },
  "layout": { "margin": { "left": 0, "right": 35 }, "axisRight": false }
}
```

An individual study can use these settings and provide its own indicators and overrides.

```json
{
  "include": "./common.json",
  "data": { "last": 1024 },
  "layout": { "margin": { "right": 45 } },
  "indicators": [
    { "identifier": "simpleMovingAverage", "params": { "length": 20 } }
  ]
}
```

The resolved study keeps `data.file`, `data.type`, `layout.margin.left`, and `layout.axisRight` from `common.json`. Its own `data.last` and `layout.margin.right` take precedence. Nested objects merge field by field. Arrays, scalars, and explicit `null` replace inherited values in full. For example, `"annotations": []` clears inherited annotations. The resolved layout then applies to the generated chart using the overlay rules below.

An `include` must be a nonblank path string. Relative paths resolve from the directory of the settings file declaring them. Absolute paths work as well. A shared file can include another shared file, with the nearest value taking precedence. Cycles are rejected. Each file can supply part of the settings, and the required fields are checked after all includes are merged.

---

## `data` Object

Configures the primary market data series read from CSV.

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `file` | `string` | **Yes** | — | Path to the CSV file. Relative paths resolve from the directory of the settings file that supplies `data.file`, then fall back to the current working directory. |
| `dataTimeZone` | `string \| null` | No | `"local"` | CSV clock-time zone: `"local"`, `"UTC"`/`"Z"`, a fixed offset, or an IANA name such as `"America/New_York"`. Replaces any CSV zone while keeping its clock time. |
| `type` | `string` | **Yes** | — | Case-insensitive entity kind: `"ohlcv"` (alias `"bar"`), `"trade"`, `"quote"`, or `"scalar"`. |
| `delimiter` | `string` | No | `";"` | Single UTF-8 character used to split CSV columns (e.g. `";"`, `","`, `"\t"`). |
| `hasHeader` | `boolean` | No | `false` | When `true`, skips the first non-empty, non-comment row. |
| `key` | `string` | No | CSV filename stem | Identifier used as the primary series key in `study-data.json` and `pricePane.series` (fallback `"price"`). |
| `mnemonic` | `string` | No | `data.key` | Display label shown in chart legends (e.g. `"RDSA@XAMS, GB00B03MLX29, 1D"`). |
| `description` | `string` | No | `""` | Series description shown in the viewer's Series Info panel. |
| `from` | `string \| null` | No | `null` | Inclusive start timestamp filter using the CSV timestamp syntax below. Timezone-free bounds use `dataTimeZone`; explicit offsets retain their own instant. |
| `to` | `string \| null` | No | `null` | Inclusive end timestamp filter. Timezone-free bounds use `dataTimeZone`; explicit offsets retain their own instant. Date-only bounds include the entire day through local `23:59:59.999999999`, including DST changes. |
| `last` | `integer \| null` | No | `null` | Positive integer (`> 0`). Keeps only the final `last` records after applying `from`/`to`. |
| `warmup` | `boolean \| null` | No | `true` | When `true`, CSV rows before the emitted `[from, to]` / `last` window still feed indicators so outputs are primed at the left edge of the chart. When `false`, indicators are fed only the emitted window. |

### CSV Row Formats

- Leading UTF-8 BOM (`\uFEFF`), blank lines, and comment lines starting with `#` or `//` are ignored.
- All numeric fields must be finite floating-point numbers (`NaN` and `±Inf` are rejected).

| `data.type` | Columns | Column Order | Emitted `series[key].type` |
|-------------|---------|--------------|----------------------------|
| `"ohlcv"` / `"bar"` | 5 or 6 | `time;open;high;low;close[;volume]` | `"bar"` |
| `"trade"` | 2 or 3 | `time;price[;volume]` | `"trade"` |
| `"quote"` | 3 or 5 | `time;askPrice;bidPrice[;askSize;bidSize]` | `"quote"` |
| `"scalar"` | 2 | `time;value` | `"scalar"` |

> **Note on `"quote"` column order**: Column 2 is `askPrice` (`Quote.Ask`) and column 3 is `bidPrice` (`Quote.Bid`), followed optionally by `askSize` and `bidSize` (both present or both empty).

### Timestamp Syntax (`column 1`, `data.from`, `data.to`)

```text
YYYY{/|-|}MM{/|-|}DD[{ |T}hh{:|}mm[{:|}ss[.d..ddddddd]][Z|±hh|±hh:mm|±hhmm]]
```

- **Date**: `YYYY/MM/DD`, `YYYY-MM-DD`, or `YYYYMMDD` (date separators must match; mixed forms like `1999/01-04` are rejected).
- **Date/time separator**: single space `' '` or `'T'` when a time component is present.
- **Time**: `hh:mm` or `hhmm`, optionally followed by `:ss` or `ss` (colon usage must be consistent between minutes and seconds).
- **Fractional seconds**: optional `.` followed by `1` to `7` digits after seconds (e.g. `.5`, `.125`, `.0000000`). Fractional minutes such as `04:30.5` are rejected.
- **Timezone**: optional `Z`, `±hh`, `±hh:mm`, or `±hhmm`. With the default `"local"` setting, timezone-free CSV timestamps produce JSON without a suffix; explicit `Z` or numeric offsets are retained. Numeric offsets are formatted as `±HH:MM`, and fractional seconds retain their precision with trailing zeros removed.

### Data Time Zone

```json
"data": {
  "file": "prices.csv",
  "type": "ohlcv",
  "dataTimeZone": "America/New_York"
}
```

`dataTimeZone` defaults to `"local"` when omitted, null, or blank. `"local"` means the output carries the CSV's clock time and optional offset; it does not look up the generator machine's timezone. Browsers interpret timestamps without a suffix in the viewer's local timezone.

An override replaces the CSV timezone without converting its clock time. For example, `2026-01-15T09:00:00+04:00` with `"America/New_York"` becomes `2026-01-15T09:00:00-05:00`. Summer timestamps receive `-04:00`. `"UTC"` or `"Z"` emits a `Z` suffix, and fixed offsets accept the same numeric syntax as CSV timestamps.

Timezone-free `from`/`to` bounds use the configured data zone. Bounds with explicit offsets retain their own instant, allowing a repeated DST time to be selected explicitly. Named-zone CSV timestamps and timezone-free bounds must identify exactly one instant: repeated or nonexistent clock times fail with line or field context.

All five implementations read the installed IANA TZif database, including historical transitions and POSIX future rules. Set `TZDIR` to its root directory; otherwise `/usr/share/zoneinfo` is used. Local, UTC, and fixed-offset modes require no database. Unknown zones, unavailable or malformed files, and offsets that cannot be represented as browser-compatible `±HH:MM` fail explicitly. No external time-zone packages are required.

---

## `layout` Object

Chart settings and viewer options merged into `study-layout.json` after generating the automatic layout.

| Field | Type | Default | Description |
|-------|------|---------|-------------|
| `width` | `string \| number` | `"100%"` | Chart width (CSS percentage string or pixel width). |
| `widthMin` | `integer \| null` | `600` | Minimum chart width in pixels (defaults to `600` only when both `widthMin` and `widthMax` are omitted). |
| `widthMax` | `integer \| null` | omitted | Maximum chart width in pixels. |
| `axisLeft` | `boolean \| null` | `true` | Show Y axis on the left side of panes. |
| `axisRight` | `boolean \| null` | `false` | Show Y axis on the right side of panes. |
| `crosshair` | `boolean \| null` | `true` | Enable interactive crosshair and axis readouts. |
| `volumeInPricePane` | `boolean \| null` | `true` | Render volume bars in the price pane when volume data is present. |
| `linearView` | `string` | omitted | Default view mode for non-bar or linear series: `"candlesticks"`, `"bars"`, `"line"`, `"area"`, or `"dots"`. |
| `nav` | `boolean \| null` | `true` | Show the bottom navigation/brush zoom pane. Setting `false` suppresses its generated defaults; explicitly supplied `navigationPane` options are still copied. |
| `timeTicksFormat` | `string` | `"%Y-%m-%d"` | D3 time format string for X-axis tick labels. |
| `timeAnnotationFormat` | `string` | `"%Y-%m-%d"` | D3 time format string for crosshair time labels. |
| `timeTicks` | `integer \| null` | omitted | Target X-axis tick count (auto-computed by viewer when omitted). |
| `pricePaneHeight` | `number \| string` | `300` | Height of `pricePane` (pixels or percentage string such as `"35%"`). |
| `indicatorPaneHeight` | `number \| string` | `80` | Default height of standard `indicatorPanes` entries. |
| `heatmapPaneHeight` | `number \| string` | `120` | Default height of `indicatorPanes` entries containing a heatmap. |
| `interpolation` | `string` | `"linear"` | Default curve interpolation for lines, bands, and lineAreas: `"linear"`, `"step"`, `"stepBefore"`, `"stepAfter"`, `"natural"`, `"basis"`, `"catmullRom"`, or `"cardinal"`. |
| `pricePane` | `object \| null` | generated | Viewer options merged into the generated price pane, including `annotations`, `valueFormat`, `valueTicks`, and height constraints. |
| `indicatorPanes` | `object[] \| null` | generated | Customize generated indicator panes by position. Additional entries append manual panes; `{}` leaves a generated pane unchanged. |
| `navigationPane` | `object \| null` | generated | Viewer navigation options merged over its generated defaults. |
| Additional viewer fields | any JSON value | omitted | Copied at the same location, for example `margin`, `selection`, and future viewer options. |

### Viewer Settings and Annotations

```json
"layout": {
  "pricePane": {
    "annotations": [
      {
        "type": "zone-daily",
        "timeZone": "local",
        "zones": [{ "from": "09:30", "to": "16:00", "color": "rgba(33, 150, 243, 0.07)" }]
      },
      {
        "type": "vline-daily",
        "timeZone": "local",
        "width": 3,
        "times": [{ "time": "20:00", "color": "#607D8B" }]
      }
    ]
  }
}
```

Explicit viewer values override generated defaults, including explicit `null` values. Objects merge recursively. Pane `annotations`, `lines`, `bands`, `lineAreas`, and `horizontals` append after generated overlays; `series` combines references without duplicates. `indicatorPanes` merges by index, preserving panes that have no corresponding override. Other arrays, such as `selection`, copy as supplied.

Annotation objects and their nested fields are passed through without interpreting their times or timezone settings. The tool consumes `pricePaneHeight`, `indicatorPaneHeight`, `heatmapPaneHeight`, and `interpolation` to configure generation; these four keys are omitted from the output root. An explicit `pricePane.height` or `indicatorPanes[i].height` takes precedence over a generated height.


---

## `indicators[]` Entries

Each item in `indicators` instantiates one indicator from `zpano/indicators/factory` and maps its outputs into `study-data.json` and `study-layout.json`.

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `identifier` | `string` | **Yes** | — | camelCase indicator identifier (same identifiers used in `icalc` and `iconf`, e.g. `"simpleMovingAverage"`, `"bollingerBands"`, `"goertzelSpectrum"`). |
| `params` | `object \| null` | No | `{}` | Indicator parameter object passed directly to `factory.New`. Omitted or `{}` uses the indicator's default parameters. |
| `key` | `string` | No | auto-slugged | Series key (for single-output indicators) or prefix (`<key>-<outputSuffix>` for multi-output indicators). Collisions automatically append `-2`, `-3`, etc. |
| `pane` | `string` | No | descriptor | Overrides target pane for all outputs of this indicator: `"price"`, `"own"`, or `"none"` (`"none"` suppresses both data and layout output). |
| `horizontals` | `horizontal[]` | No | `[]` | Horizontal reference levels added to the indicator's first non-heatmap `"own"` pane (or `pricePane` if `pane` is `"price"`). |
| `outputs` | `object` | No | `{}` | Map of 0-based output index strings (`"0"`, `"1"`, ...) to per-output overrides (see below). Invalid/out-of-range indices return an error. |

### `horizontals[]` Item

`horizontals` expand the pane's Y-axis domain so reference levels (such as RSI `30`/`70`) always remain visible.

| Field | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `value` | `number` | **Yes** | — | Y-axis reference level. |
| `color` | `string` | No | viewer default (`"#999"`) | CSS stroke color (e.g. `"#ef5350"`). |
| `width` | `number` | No | viewer default (`1`) | Stroke width in pixels. |
| `dash` | `string` | No | `""` | SVG `stroke-dasharray` pattern (e.g. `"3,3"`). |

### `indicators[].outputs["<index>"]` Override Object

Fine-grained overrides for an individual output of a single- or multi-output indicator (keyed by `"0"`, `"1"`, ... matching `Metadata().Outputs` order).

| Field | Type | Default | Description |
|-------|------|---------|-------------|
| `enabled` | `boolean \| null` | `true` | Set `false` to exclude this output from `study-data.json` and `study-layout.json`. |
| `key` | `string` | auto-derived | Explicit series key for this specific output. |
| `mnemonic` | `string` | indicator mnemonic | Overrides the legend label for this output. |
| `pane` | `string` | `indicators[].pane` or descriptor | Per-output pane placement: `"price"`, `"own"`, or `"none"`. |
| `group` | `string` | role-based auto group | Custom group tag for `"own"` pane outputs. All `"own"` outputs (even from different indicators) with the same non-empty `group` share one indicator pane. |
| `renderAs` | `string` | `"lineArea"` for `Histogram`, else `"line"` | For scalar outputs: `"line"` or `"lineArea"`. |
| `baseline` | `number \| null` | `0` | Baseline Y value used when `renderAs` resolves to `"lineArea"`. |
| `color` | `string` | palette rotation | CSS stroke/fill color for the line, band, lineArea, or annotation. |
| `width` | `number \| null` | `1.5` | Stroke width (`> 0`) for lines and annotations. |
| `dash` | `string` | `""` | SVG `stroke-dasharray` for lines and annotations. |
| `interpolation` | `string` | `layout.interpolation` | Curve interpolation override for this output. |
| `gradient` | `string \| string[]` | `"viridis"` | Heatmap color scheme name (e.g. `"viridis"`, `"inferno"`, `"magma"`, `"plasma"`, `"cool"`, `"greys"`) or custom array of CSS colors (e.g. `["#000000", "#0000ff", "#00ffff", "#ffffff"]`). |
| `invertGradient` | `boolean \| null` | `false` | Reverses the heatmap color gradient when `true`. |
| `horizontals` | `horizontal[]` | `[]` | Horizontal reference lines added specifically to this output's pane. |

---

## Auto-Layout & Output Shape Mapping

When no overrides are supplied, `istudy` uses `core.DescriptorOf(identifier)` to map each output automatically:

1. **Output Shapes → `study-data.json` Series Types**:
   - `Scalar` → `"type": "scalar"` (`{ time, value }`, warmup `NaN` → `null`; rendered in `lines` or `lineAreas` when `Role == Histogram`).
   - `Band` → `"type": "band"` (`{ time, upper, lower }`, warmup → `null` bounds; rendered in `bands`).
   - `Heatmap` → `"type": "heatmap"` (`{ time, parameterFirst, parameterLast, parameterResolution, valueMin, valueMax, values }`, warmup → `valueMin: null, valueMax: null, values: []`; rendered in `heatmap`).
   - `Levels` → `"type": "annotation"`, `"annotationType": "hline-multi"` from the latest non-empty bar (`[{ value }]`).
   - `Polyline` → `"type": "annotation"`, `"annotationType": "line"` from the latest non-empty bar (`[{ time1, value1, time2, value2 }]`).
2. **Automatic `"own"` Pane Grouping**:
   - Outputs with `Pane == Price` (e.g. moving averages, Bollinger upper/middle/lower/band, support/resistance levels) are overlaid on `pricePane`.
   - Companion `Own`-pane outputs of an indicator stay together (e.g. `Oscillator` + `Signal` + `Histogram` + `Envelope` in MACD/SineWave, or `BoundedOscillator` + `Signal` in Stochastic).
   - Incompatible `Own`-pane roles on the same indicator (such as Bollinger `bandWidth` (`Volatility`) vs `percentBand` (`BoundedOscillator`), or `CyclePeriod` vs `CyclePhase`) are split into separate `indicatorPanes` so their Y-axes do not clash.
   - If an indicator has **one** `Own` `Heatmap` and one or more `Own` `Scalar` outputs (e.g. `coronaSignalToNoiseRatio`, `autoCorrelationPeriodogram`), the scalar line(s) are overlaid directly on the heatmap pane. If an indicator has **multiple** `Heatmap` outputs (e.g. `completeCycleScanner`, `goertzelCycleSpectrum`), each heatmap receives its own pane.

---

## Examples

### 1. Minimal Configuration

```json
{
  "data": {
    "file": "../../../to-convert/indicator-study/input/xams_rdsa_gb00b03mlx29.csv",
    "type": "ohlcv"
  },
  "indicators": [
    { "identifier": "exponentialMovingAverage", "params": { "length": 20 } },
    { "identifier": "relativeStrengthIndex", "params": { "length": 14 } }
  ]
}
```

### 2. Windowed Study with Full-History Warmup and Output Overrides

```json
{
  "description": "RDSA 2021 study (252 bars, primed on 2000–2020 history)",
  "data": {
    "file": "../../../to-convert/indicator-study/input/xams_rdsa_gb00b03mlx29.csv",
    "type": "ohlcv",
    "key": "rdsa",
    "mnemonic": "RDSA@XAMS, GB00B03MLX29, 1D",
    "to": "2021-12-31",
    "last": 252,
    "warmup": true
  },
  "layout": {
    "interpolation": "natural",
    "pricePaneHeight": 320
  },
  "indicators": [
    {
      "identifier": "bollingerBands",
      "params": { "length": 20, "upperMultiplier": 2.0, "lowerMultiplier": 2.0 },
      "key": "bb20",
      "outputs": {
        "0": { "enabled": false },
        "2": { "enabled": false },
        "3": {
          "horizontals": [
            { "value": 0.1, "color": "#ef5350", "width": 0.5 },
            { "value": 0.3, "color": "#ef5350", "width": 0.5 }
          ]
        },
        "4": {
          "horizontals": [
            { "value": 0.5, "color": "#26a69a", "width": 0.5, "dash": "3,3" }
          ]
        }
      }
    },
    {
      "identifier": "goertzelSpectrum",
      "params": { "length": 64, "minPeriod": 2, "maxPeriod": 28, "spectrumResolution": 10 },
      "outputs": {
        "0": {
          "gradient": ["#000000", "#0000ff", "#00ffff", "#ffffff"],
          "invertGradient": false
        }
      }
    }
  ]
}
```

### 3. Corona Heatmaps from Minute Closes

For CSV rows formatted as `time;price;volume`, use `trade` input. Each
indicator publishes a heatmap at output index `0`. With minute closes,
`usePreviousValueForRange` gives Corona SNR a noise input based on the
absolute price change since the previous accepted close.

```json
{
  "data": { "file": "minute-closes.csv", "type": "trade" },
  "indicators": [
    { "identifier": "coronaSpectrum" },
    {
      "identifier": "coronaSignalToNoiseRatio",
      "params": { "usePreviousValueForRange": true }
    },
    { "identifier": "coronaSwingPosition" },
    { "identifier": "coronaTrendVigor" }
  ]
}
```

### Time-Zone Regression Checks

The shared cases in `testdata/istudy/timezones.json` run in all five native test suites. After building the CLIs and TypeScript, run the end-to-end comparison from the repository root:

```bash
python3 testdata/istudy/verify_timezones.py --go /tmp/istudy_go \
  --rust rs/target/debug/istudy --zig zig/zig-out/bin/istudy
```

`--go`, `--rust`, and `--zig` accept the paths to the built executables. The check compares generated timestamps, output shapes, windowing, DST bounds, and numerical values across UTC and Amsterdam host zones. It also exercises `TZDIR`, malformed data, and TZif historical/future rules.


### Layout Regression Checks

`testdata/istudy/layouts.json` contains the daily-session annotation example and cases combining viewer options with generated indicator overlays. All five native suites exercise these fixtures. After building the CLIs and TypeScript, compare their complete JSON output with:

```bash
python3 testdata/istudy/verify_layouts.py --go /tmp/istudy_layout_go \
  --rust rs/target/debug/istudy --zig zig/zig-out/bin/istudy
```

### Shared Settings Regression Checks

After building the three native executables and running `npm run build` in `ts`, run the include checks from the repository root. The checks compare both generated JSON documents with equivalent standalone studies and verify that invalid include chains produce an error.

```bash
python3 testdata/istudy/verify_includes.py --go /tmp/istudy-go \
  --rust rs/target/debug/istudy --zig zig/zig-out/bin/istudy
```
