# Example plan: relative strength index

`notes/indicators/welles-wilder/relative-strength-index/` · `relativeStrengthIndex` · **Working motto:** “Overbought is a reading, not a departure time.”

**Question.** If every change is positive, what mechanism would make RSI predict the next negative change? Contrast a crossing with a stay above the line. A balance of two leaky reservoirs remembers the direction of recent flows, not the future supply.

**Evidence.** Verify Wilder's original publication and threshold usage, distinguish his smoothing from a rolling simple average, and compare the five ports' initialization. Derive gains and losses from increments, their seed and recursion, then $100G/(G+L)$. Check the actual small-denominator branch, including a flat run: the implementation can return zero rather than a conventionally assumed neutral 50. No need for an appendix unless comparing alternative seeds.

| Stem | Experiment and reading |
|---|---|
| `s01` | Shared ANT trade study. Put lengths 7, 14 (default) and 28 in one own-pane group, identical 0–100 scale, distinct colors, horizontals at 30 and 70. Look for a return through a threshold and a persistent excursion; count samples before discussing timing. |
| `s02` | Local scalar recipe: 320 samples, `sawtooth`, linear shape, bidirectional, `waveformSamples: 160`, `repetitionsCount: 1`, amplitude 10, minimum 100, no noise. Inspect sustained gains and the first losses after reversal. Measure the first valid reading and latency to cross 70 on the way down. |
| `s03` only if needed | 160 samples at 100 followed by a second plateau also at 100 (step recipe with both levels equal). Check the flat-input convention separately from a long decaying history. |

Skip generic step overshoot and frequency plots. Rectification and normalization make a single linear gain curve misleading. End by separating directional persistence from a forecast of reversal.
