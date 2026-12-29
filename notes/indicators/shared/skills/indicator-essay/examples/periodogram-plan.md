# Example plan: autocorrelation periodogram

`notes/indicators/john-ehlers/auto-correlation-periodogram/` · `autoCorrelationPeriodogram` · **Working motto:** “The market has a metronome. Nobody has agreed to wind it.”

**Question.** When is a period estimate a useful horizon, and when does one number conceal several candidates? Begin with a heatmap and a line that looks more certain than the ridge. Compare the spreading of a spectral line with a short listening window. Prices need not contain a persistent oscillator.

**Evidence.** Check the actual article and book listings identified in the local investigation, especially the Fourier angle, search bounds, score normalization, enhancement and period weighting. Resolve article defaults (minimum 8) versus book (10), maximum 48, averaging length 3, enhancement off. Verify the priming count and both output shapes in each port. The existing `s01` is a customized study, not necessarily the default. Preserve it unless the user requests replacement. Derive lag correlation and the projection before the weighted estimate; move coefficient details to an appendix.

| Stem | Experiment and reading |
|---|---|
| `s01` | Inspect existing ANT article setting (3–48, averaging 3, enhanced). Keep the period line on the same period axis as the heatmap. Locate a concentrated and a diffuse interval if present. |
| `s02` | [Sweep](../recipes/linear-period-sweep.json), 96 warmup samples then 1024 samples sweeping 8–40. Use article mode 3–48, averaging 3, enhancement off. Plot a sequential dark-to-hot gradient and thin white line. Compare late versus early tracking error; inspect edges and startup separately. |
| `s03` | [Three tones](../recipes/three-sinusoids.json), same settings. Compare bins near 8, 16 and 32 against single-tone controls. A single ridge or a blended estimate is a finding, not an export failure. |
| `s04` if needed | Repeat `s03` changing only enhancement. Keep gradient and ordinate identical. Check whether display contrast changed, estimates changed, or both. |

If comparing sources directly, use an additional matched 10–48 experiment rather than attributing search-band differences to the source. No `ifres` or step: a time-varying spectral estimate is not a scalar LTI filter. End with what would justify shortening a lookback and what would discourage doing so.
