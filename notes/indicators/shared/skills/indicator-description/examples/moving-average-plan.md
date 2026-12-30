# Example outline: Simple moving average (SMA)

**Destination:** `notes/indicators/common/simple-moving-average/` · `simpleMovingAverage`. This is a proposed investigation, not a report of measured results.

**Definition and history.** An equally weighted trailing mean of $N$ observations estimates recent level in the input's units. Separate the history of averaging from evidence of its use as a trading rule. Verify original editions and early technical-analysis publications. Do not assign a single inventor on the strength of a later textbook.

**Use and intuition.** Which recent prices determine whether the average rises? Compare a trend with a reversal and look for a rising average during a falling price interval. Draw two overlapping windows, labeling the entering and departing samples. A balance of equal masses explains the mean; it cannot recover the order of prices within the window. A trailing window is not a centered estimate available in real time.

**Parameters and mathematics.** Check the integer length restriction, component defaults, priming and missing samples. Treat 10, 20 and 40 as experimental lengths. Derive the recurrence by subtraction and the delay on a ramp by summing index ages. Derive the finite geometric sum for the frequency response in Appendix A; retain zeros and passband delay in the body.

| Figure | Settings and comparison | Prediction and check |
|---|---|---|
| `s01` | [Market settings](../templates/study.json), ANT one-minute trade series, shared selection and warmup. Overlay all lengths on price. | Compare the change in the 20-sample mean at a selected timestamp with the incoming minus departing price divided by 20. Do not assume a counterexample occurs in this window. |
| `s02` | [Step settings](../templates/step-response.json), [standard step](../recipes/step-up.json), same lengths and colors. | First changes should be 1, 0.5 and 0.25. Expect no overshoot and completion at offsets 9, 19 and 39. Verify the plateau and counts. |
| `fr01` | [Response settings](../templates/frequency-response.json), 1024 samples, amplitude dB and wrapped phase versus period. | Expect first nulls at periods 10, 20 and 40, not necessarily sampled exactly. Compare an actual FFT bin with the finite sum relative to bin 1; check passband delays of 4.5, 9.5 and 19.5 samples. |

**Limitations and approval.** Explain why a longer averaging interval rejects some oscillations yet reacts more slowly to a new level. Verify sources and permitted covers. Confirm the three studies and optional window diagram before generation.
