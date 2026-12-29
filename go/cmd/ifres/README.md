# `ifres` — frequency-response chart data

All five `ifres` commands now write chart JSON by default. **Migration:** for the previous text preview, use `ifres --summary settings.json`. The included `run-me.sh` examples still produce `output.txt` using this mode. Do not redirect the default command's stdout to capture chart data.

```text
ifres settings.json [output-prefix-or-dir]
ifres --summary settings.json
```

The default pair is `fres-data.json` and `fres-layout.json` in the working directory. An existing directory or a path ending in `/` selects the destination directory. A prefix such as `out/fr01` gives `out/fr01-data.json` and `out/fr01-layout.json`. As in `istudy`, a trailing `-data.json`, `-layout.json`, `.data.json`, `.layout.json` or `.json` is removed from a prefix. Parent directories are created as needed. Choose a destination distinct from your inputs.

## Settings

```json
{
  "description": "Short and long moving averages",
  "signalLength": 1024,
  "indicators": [
    { "key": "short", "identifier": "simpleMovingAverage", "params": { "length": 10 } },
    { "key": "long", "identifier": "simpleMovingAverage", "params": { "length": 40 } }
  ],
  "layout": {
    "xMode": "period", "xScale": "log",
    "charts": [{ "yMode": "amplitudeDb" }, { "yMode": "phaseDeg" }]
  }
}
```

`indicators` is a nonempty array. A legacy top-level array is also accepted. Supply a factory `identifier` and optional `params` object for each scalar-input filter with scalar first output. A nonblank `key` overrides the mnemonic-based slug. Repeated keys are suffixed `-2`, `-3`, etc. Use nonnumeric keys for predictable JavaScript enumeration. `signalLength` defaults to 1024 and must be a power of two ≥ 4. `description` is optional. The optional `layout` object passes through unchanged; without one the layout file contains `{}`.

The data file includes `description`, `signalLength`, a common `frequencies` array and an ordered `series` object. Each entry contains the `mnemonic`, detected `warmup`, and `powerPercent`, `powerDecibel`, `amplitudePercent`, `amplitudeDecibel`, `phaseDegrees`, `phaseDegreesUnwrapped`. Each component has `min`, `max` and `data` with `signalLength / 2 - 1` aligned samples. Non-finite values become `null`. For normalization, limits and display conventions see the [chart guide](../../../notes/indicators/shared/skills/indicator-essay/references/frequency-response.md).

## Build and compare from the repository root

```sh
(cd go && go build ./cmd/ifres)
(cd rs && cargo build --bin ifres)
(cd zig && zig build ifres-exe)
(cd ts && npm run build)
python3 testdata/ifres/verify_charts.py
```

The test runs these builds plus `python3 -m py.cmd.ifres` on temporary inputs. Use `--rust rs/target/release/ifres` for a release build. To bundle one chart, run `notes/indicators/shared/make-fres.sh <assets-directory> fr01` with `fr01.json` in that directory. `IFRES` may override the default Go binary.
