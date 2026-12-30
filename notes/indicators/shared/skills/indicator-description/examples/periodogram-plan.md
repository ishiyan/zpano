# Example outline: Autocorrelation periodogram

**Destination:** `notes/indicators/john-ehlers/auto-correlation-periodogram/` · `autoCorrelationPeriodogram`. Inspect existing `s01` and runner before assigning stems. The labels below are roles, not instructions to overwrite the existing comparison.

**Provenance.** Use the local research description and investigation as leads. Verify Ehlers' *Cycle Analytics for Traders*, Chapter 8, Listing 8-3, and the September 2016 *Measuring Market Cycles* article and code sidebar against their actual editions. Check the angle convention, source-specific defaults and later corrections. Seek the exact book and magazine covers.

**Definition and trading use.** Distinguish the heatmap column from the scalar period estimate in samples. Which periods are prominent in the recent window? When does the apparent dominant period move between competing peaks? A reported period is neither a forecast of the next turning point nor proof of a persistent oscillator.

**Intuition and formulation.** Illustrate the comparison of a signal with delayed copies, then how contributions at different lags reinforce or cancel for a candidate period. Multiple signals can have similar lag structure. Explain filtering, lag correlation, projection, temporal smoothing, normalization and dominant-cycle selection. Put the full source-variant derivation in an appendix. Verify zero-variance guards, warmup, weak-signal behavior and whether enhancement affects the estimator or only the display.

**Baseline:** `source: article`, `minPeriod: 8`, `maxPeriod: 48`, `averagingLength: 3`, `enhanceResolution: false`. Contrast `averagingLength: 6` with all other parameters fixed. Use matching period axes, color scales and initialization. For a separate book/article comparison use 10–48 for both, not two different default ranges.

| Figure | Proposed input | Measurement |
|---|---|---|
| Market pair | Shared ANT window, baseline and contrast in aligned heatmaps with the dominant period overlaid. | At two dates compare visible ridges, estimated period and changes with averaging. Check for existing settings that differ from baseline. |
| Step pair | Scalar step from 100 to 110, 512 samples on each plateau, `sampleCount: 1024`. | Determine when a transient ridge appears, how long it persists, and what the algorithm reports during quiet intervals. Do not interpret a fallback period as a cycle or a period value as price overshoot. |
| Tone pair | 1024 samples of a [period-24 sinusoid](../references/synthetic-data.md), center 100, amplitude 2, no noise, zero starting phase. Discard 544 samples and compare the last 20 whole cycles. | Check the modal ridge, median error in the period output and gaps. Do not force the point estimate to equal the brightest bin. |
| Sweep pair | [Linear period sweep](../recipes/linear-period-sweep.json), periods 8 to 40 over 1024 sweep samples after 96 warmup samples. | Compare known instantaneous period with unshifted estimates for both settings. Identify boundary effects and unavailable readings. |

**Limits and approval.** These are empirical studies, not `ifres` charts. A spectrum of the input is not the frequency response of the estimator. Propose [multiple tones](../recipes/three-sinusoids.json) only if needed to clarify resolution after studying individual tones. Ask which existing assets to retain if a conflict remains.
