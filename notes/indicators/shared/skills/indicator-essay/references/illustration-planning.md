# Decide what deserves a figure

Write a question for each proposed figure. If two questions have the same answer, combine them. If the reader cannot tell the alternatives apart at essay width, split them. A chart is an experiment, not proof of profitability.

## Select experiments

| Family | Informative comparison | Common mistake |
|---|---|---|
| Fixed linear smoother | Real price with short/default/long windows; settled step; response versus period with phase. | Treating smooth appearance as predictive accuracy. |
| Adaptive filter | Same trend at two noise levels, a reversal, then a changing period. Include state or effective length if exposed. | Calling a single impulse a universal transfer function. |
| Momentum, differences | Ramps with a common slope, a slope break, a step, and for linear differences the passband. | Calling decay back to zero “failure to follow price.” |
| Bounded oscillator | Trending versus alternating changes, persistence beyond a threshold, two lookbacks on matched scales. | Treating a threshold as a scheduled reversal or plotting filter phase for a ratio. |
| Bands, volatility | Constant mean with a known dispersion change; isolated spike versus sustained variability. | Interpreting empirical band containment as a guaranteed probability. |
| Dominant period | Known fixed period then a slow period sweep. Compare tracking lag, bias, range limits and warmup. | Equating a smooth point estimate with evidence for one true cycle. |
| Spectrum, heatmap | Stationary tones separately and together; chirp; optional controlled noise. Keep scale and gradient comparable. | Assuming three inputs guarantee three visible ridges or comparing normalized colors as absolute power. |
| Volume or OHLC | Change volume with prices fixed, or change range while holding closes fixed. Supply all required fields. | Reconstructing an observed high/low from a closing trade. |

Start with a real usage example (`s01`), normally the shared ANT window. Use published settings where supported, the **actual** library default and one or two contrasting values. Don't call an arbitrary sweep “commonly used.” A single series is better than fictitious parameters for a parameterless indicator. Choose a compatible alternative dataset when required. For a crowded output, group related lines by units, split alternative heatmaps vertically, and move secondary settings to `s02` or later.

Change one variable at a time unless testing an explicit interaction. For a fair comparison hold the data, selection, initialization, palette, y-domain and units fixed where appropriate. Keep line identity across market, step and frequency views. Consider a color plus a dash for distinctions. Test readability at the final article width. Do not rely on hover or a color name alone.

## Measure a step

Prime the slowest configuration on the first plateau before the transition. Retain enough of the second plateau to distinguish settling from truncation. Show the unsmoothed input and count the first changed observation as $k=0$. Define the normalized response for a unity-gain smoother by

$$
r_k=\frac{y_{t_0+k}-x_{\rm before}}{x_{\rm after}-x_{\rm before}}.
$$

Report overshoot $100\max(0,\max_k r_k-1)$ percent of the step and any excursion below the initial level $100\max(0,-\min_k r_k)$. If reporting rise time, give the crossing convention (e.g. first sampled 10% and 90%). Define a settling band and report the earliest sample after which **all remaining observed** samples stay in it. If the run is short, say “not settled in this window.” For non-unity gain, normalize to the justified steady-state levels instead; for a differentiator discuss the transient and return to baseline. Derive monotonicity or ringing from the weights or poles where possible.

## From evidence to figure

1. Record the prediction and the invalidating outcome in the [plan](../templates/essay-plan.md). Decide which numerical check will distinguish them. Measure from generated samples, not pixels or smoothed paths.
2. Run the [study](indicator-study.md), [synthetic](synthetic-data.md) or [response](frequency-response.md) recipe. Compare the export with its settings. Check a date, a sample or a known response value directly. If unexpected, verify units, field mapping, seeds, clipping and warmup before changing the experiment.
3. If a diagram explains more than another plot, author a separate `assets/weights.svg`, `assets/filter-path.svg` or similarly descriptive file. Give it a `viewBox`, intrinsic dimensions, dark background, contrast, legible labels, `<title>` and `<desc>`. Use original geometry and self-contained paths/text; no remote fonts, scripts or raster screenshots. Label a schematic as schematic. Don't redraw a published figure as if it were measured here.
4. Embed a relative Markdown image. A linked image can open its HTML study; label it as a downloadable local viewer, not a hosted interactive site. Use sequential figure numbers across all asset types. Keep the caption factual and explain the implication in prose.

```md
![A ten-sample mean reaches the new plateau before the twenty-sample mean.](assets/s02.svg)

*Figure 2. A step from 100 to 110 after 128 constant samples. Both lines use trailing, equally weighted observations.* [Interactive study](assets/s02.html) · [Settings](assets/s02.json)
```

Adapt this example to the actual series. Reference a time or interval in the discussion; avoid “as you can see.”
