# Example plan: simple moving average

`notes/indicators/common/simple-moving-average/` · `simpleMovingAverage` · **Working motto:** “The oldest price gets a vote right up to the instant it's evicted.”

**Question.** Can today's price fall while its average rises? Open on the departing sample, derive $N(y_t-y_{t-1})=x_t-x_{t-N}$, then look for a contrary move on ANT. Compare a price crossing with a slope change, neither of which orders a trade. A boxcar remembers an abrupt jump even if the market had no inertia at all.

**Evidence.** Verify default 20, integer bounds, first full window, missing samples and rolling arithmetic in the five ports. Check the distinction between an old mathematical technique and later trading applications; don't assign an inventor from an indicator directory. Seek an original signal-processing treatment for the finite sum. Derive the moving sum and ramp delay in the text; put the geometric-series transform and phase jumps in an appendix.

| Stem | Experiment and reading |
|---|---|
| `s01` | [Market template](../templates/study.json), trade price, inherited warmup/selection. Compare 10 (orange), 20 (green), 40 (violet). Find a turn and a contrary-slope example from the data. If none occurs in view, use a worked sequence rather than claiming one. |
| `s02` | [Step](../recipes/step-up.json), same lengths/colors, 128 constant samples first. At the change expect 101, 100.5, 100.25; full plateau at offsets 9, 19, 39. Any overshoot merits checking priming and interpolation. |
| `fr01` | [Response template](../templates/frequency-response.json), 1024 samples, log period, amplitude dB and wrapped phase. Check first notches near periods 10, 20 and 40, and main-lobe delays 4.5, 9.5 and 19.5 samples. Don't read phase at a notch. |

Finish with the cost of equal votes and the difference between delay on a ramp and delay at an arbitrary turning point. A chirp would add little here.
