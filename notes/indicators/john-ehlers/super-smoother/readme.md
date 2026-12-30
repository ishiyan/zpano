# Ehlers’ Super Smoother (SS)

The **Super Smoother** estimates the current level of a sampled series. It averages the latest two observations, then combines that average with its two previous outputs. Applied to closing prices, it produces one line in price units, available at each close after initialization. Later observations do not revise earlier values.

This is John F. Ehlers’ fixed, two-pole **SuperSmoother** with a two-sample input average. It is a low-pass filter: slow movements pass through relatively unchanged, while rapid fluctuations shrink. An exactly alternating component disappears in steady state. The line can continue rising after price has turned down, or even exceed a new level that price has never crossed.

## History and development

Two filters appear under almost the same name. In *Cybernetic Analysis for Stocks and Futures*, Ehlers (2004, chap. 13, Figure 13.8) fed the current price directly into a two-pole recursive filter. His example used the midpoint of the high and low and a period of 15. The same chapter also described a three-pole design.

In *Cycle Analytics for Traders*, Ehlers (2013, chap. 3, Equation 3-3) retained the two feedback terms but replaced the current price with the mean of two consecutive prices. This modification cancels the fastest alternating movement representable by regularly sampled data. It costs half a sample of delay. The **input average**, rather than the choice of 10 or 15, distinguishes the two equations.

Ehlers (2014, Figure 1 and the SuperSmoother code sidebar) used closing prices and a ten-bar setting to illustrate the trade-off between noise attenuation and lag. The comparison here uses that version. It is neither the earlier direct-input filter nor an adaptive filter that changes its coefficients as prices arrive.

## Purpose and trading applications

A price chart and its smoothed line answer different questions. Price records the latest observation. The line shows how much of that observation survives when combined with recent history. Comparing several settings helps distinguish a brief fluctuation from a move that lasts long enough to affect all three estimates.

![The three lines follow the morning decline, but the longest setting turns last near the low.](assets/s01.svg)

*Figure 1. ANT one-minute closing prices in the [shared trade dataset](../../shared/data/ant.csv), December 11, 2026, 09:15–16:15 local clock time. Price is blue; SS(5) has short dashes, SS(10) is solid green and SS(20) has long dashes. The chart retains 2,048 observations and processes earlier records before that window.* [Interactive chart](assets/s01.html) · [Settings](assets/s01.json)

Two intervals near the open illustrate why the direction of the line needs context. Values are rounded only for display.

| Local time | Price | SS(5) | SS(10) | SS(20) |
|---|---:|---:|---:|---:|
| 09:30 | 119.42 | 118.20 | 117.96 | 118.11 |
| 09:32 | 117.89 | 118.91 | 118.59 | 118.28 |
| 09:38 | 114.89 | 115.02 | 115.74 | 117.08 |
| 09:41 | 115.36 | 115.07 | 114.93 | 115.86 |

**A sustained move.** From 09:32 to 09:38 the price fell by 3.00. All three estimates declined. At 09:38 the shortest setting was only 0.13 above price, while the longest was still 2.19 above it. A trader using SS(20) as the local price level would see a much larger displacement from that level.

**A misleading slope.** From 09:30 to 09:32 the price fell by 1.53, yet SS(10) rose by 0.63. The price had just jumped from 117.60 at 09:29 to 119.42. The filter was still responding to that jump. At 09:41 the opposite occurred: price had recovered from the low while SS(10) and SS(20) were still falling. A slope or a crossing alone cannot establish that a reversal will persist.

The output can also serve as the input to another indicator. For example, a rate of change computed from smoothed prices measures changes in the estimated level. It cannot report the full size of a one-sample move that the smoother has already attenuated.

## Intuition

Ehlers (2014) described a design inspired by inductors and capacitors. In a damped electrical circuit, energy can pass between magnetic and electric storage while resistance dissipates it. After a voltage change, the measured voltage can pass its final value, reverse and settle, even when the driving voltage has stopped changing.

Here the input plays the role of the drive. Two stored outputs carry the history of the response. The feedback coefficients determine how rapidly a disturbance decays and when its contribution changes sign. Figure 2 shows the calculation, not an electrical schematic.

![Two delayed internal results feed back into a sum with the scaled mean of adjacent inputs.](assets/filter-structure.svg)

*Figure 2. Signal flow for one accepted observation. Each delay stores one sample. The feedback path takes its value before the decision to report an output.*

The input average does a different job. It preserves a constant, trails a steady ramp by half a sample and cancels equal deviations of opposite sign. The highlighted pairs in Figure 3 show that the result belongs to the **later** observation: no future price is needed.

![A pair of 3 and 4 gives 3.5, while minus one and plus one give zero.](assets/nyquist-cancellation.svg)

*Figure 3. Adjacent means before feedback. The first column on the right is empty because the diagram uses only pairs present in the six displayed inputs. The streaming filter supplies its own initial history.*

The alternating sequence and a sequence of zeros have the same pairwise averages. Once the effect of initialization has decayed, the output cannot distinguish them. A quiet line therefore need not mean a quiet market. Likewise, the apparent inertia after a jump belongs to the filter; the price need not have any physical tendency to continue moving.

## Parameters

The factory identifier is `superSmoother`. The only mathematical control, `shortestCyclePeriod` ($L$), is a finite real number of samples, at least 2. Its default is 10. Fractional values such as 10.5 change the coefficients without rounding. The research notation `period` refers to this same quantity.

The setting describes a **cycle duration**, not the number of observations retained or a sharp boundary between cycles that survive and cycles that disappear. Increasing $L$ moves the transition toward longer cycles. Figures 1, 4 and 5 use 5, 10 and 20 to show the effect of doubling it. The short setting is a comparison, not Ehlers’ recommendation. Even the valid boundary $L=2$ cannot pass a two-sample alternation: the input average always cancels it.

The filter accepts a scalar. For a bar, quote or trade, `barComponent`, `quoteComponent` and `tradeComponent` select that scalar. The respective defaults are close, bid–ask midpoint and trade price. Figure 1 uses trade price. A sample means one accepted observation, not necessarily one minute of elapsed time.

## Mathematical formulation

Let $t$ count accepted samples from zero, $x_t$ be the selected input and $y_t$ the internal filtered value. For a fixed $L$, compute a rotation angle $\beta$ in radians and a decay factor $a$ once:

$$
\beta=\frac{\sqrt{2}\pi}{L},\qquad a=e^{-\beta}.
$$

The two feedback coefficients describe a damped oscillation. Their sum determines how much of a constant input the feedback supplies. The remaining weight must come from the input, so

$$
c_2=2a\cos\beta,\qquad c_3=-a^2,\qquad c_1=1-c_2-c_3.
$$

For each new sample, form the adjacent mean $m_t$ and then the output:

$$
\begin{aligned}
m_t&=\frac{x_t+x_{t-1}}{2},\\
y_t&=c_1m_t+c_2y_{t-1}+c_3y_{t-2}.
\end{aligned}
$$

Use both **old** output values before shifting the history. Retain $x_t$, $y_t$ and $y_{t-1}$ for the next calculation. The work and storage per update do not grow with $L$. The negative coefficient $c_3$ means the result need not lie between the inputs, unlike an average with nonnegative weights.

For a constant $x_t=C$ with both previous outputs equal to $C$, substitution gives $y_t=(c_1+c_2+c_3)C=C$. This explains the normalization. [Appendix A](#appendix-a-from-analog-poles-to-the-digital-recurrence) derives the feedback coefficients and shows why disturbances decay.

### Initialization and missing observations

At the first finite input set $x_{-1}=y_{-1}=y_{-2}=x_0$. Evaluate the equation even at $t=0$ and $t=1$. Store those results but return a missing value (`NaN`) for both. The third accepted sample, $t=2$, produces the first visible value for every period. **Available does not mean settled.** A long-period setting can still reflect the seed many samples later.

A missing input (`NaN`) returns `NaN` without changing history, the last valid result or the count. The next finite sample is adjacent to the preceding finite one for this calculation. Zero and negative finite inputs are valid. Infinite inputs are rejected before any update. Reset clears the history and count but retains the chosen parameters.

For the first three [reference closes](../../../../ts/indicators/john-ehlers/super-smoother/testdata.ts), 91.500, 94.815 and 94.375, SS(10) first reports **92.7696354780799**. [Appendix C](#appendix-c-initialization-and-numerical-reproduction) works through the hidden values and shows how another seed changes the answer.

## Step response

An instantaneous rise followed by a flat price separates the filter’s response from any further market movement. The input is 100 at indices 0–127 and 110 at indices 128–383. There is no noise or reset at the jump. All three filters report 100 immediately before it.

![SS(5) and SS(10) crest before SS(20); all three rise above the constant target of 110.](assets/s02.svg)

*Figure 4. Step from 100 to 110 in input units. The vertical marker is index 128, offset zero. The main pane enlarges the transition; the navigator covers the full record. Dates are synthetic labels. Lines connect discrete observations.* [Interactive chart](assets/s02.html) · [Recipe](assets/step-up.json) · [Settings](assets/s02.json)

At the jump the two input values average to 105, but both feedback values are still 100. The first output is therefore $105c_1+100(c_2+c_3)=100+5c_1$. Every setting responds at offset zero, even though SS(20) initially moves less than 4% of the way to the target.

The table uses $k=t-128$. The 10% and 90% columns give the first offsets at or above 101 and 109. Rise time is their difference. Settling is the earliest offset from which every remaining output through $k=255$ stays within 0.20 of 110, or 2% of the jump.

| Filter | Output at 0 | 10% | 90% | Rise time | Peak (offset) | Overshoot | Settled from |
|---|---:|---:|---:|---:|---:|---:|---:|
| SS(5) | 103.253 | 0 | 2 | 2 | 110.411 (3) | 4.11% | 4 |
| SS(10) | 101.266 | 0 | 4 | 4 | 110.431 (6) | 4.31% | 9 |
| SS(20) | 100.395 | 1 | 8 | 7 | 110.431 (13) | 4.31% | 19 |

Overshoot is the excess above 110 divided by the **ten-unit change**, not by the final price. No output fell below the starting level after the jump. After their peaks the three lines dipped to 109.9818, 109.9815 and 109.9814 at offsets 6, 13 and 27 respectively. Those small dips below the target are easier to measure in the arrays than to see in the chart. All final errors were below $2\times10^{-13}$ input units.

For a settled linear filter, let $h_j$ denote its response to a unit impulse at offset $j$. A step is a sequence of such impulses, so the change at offset $k$ is $10\sum_{j=0}^k h_j$. The sum tends to one, but here it first exceeds one. Negative later contributions bring it back down. SS(20) takes much longer than SS(5) to settle without materially reducing the peak excursion. A longer period does not guarantee less overshoot.

## Frequency response

The step tests an abrupt change. A sinusoid tests how much of a repeated movement survives and how far its peaks shift. Let $T$ be the input cycle duration in samples, distinct from the coefficient setting $L$. A one-sample delay multiplies a sinusoid by $z^{-1}$, where $z=e^{i\omega}$ and $\omega=2\pi/T$. Substituting the delays into the recurrence and collecting the output terms gives the transfer function

$$
H(z)=\frac{(c_1/2)(1+z^{-1})}{1-c_2z^{-1}-c_3z^{-2}}.
$$

At zero frequency ($z=1$), numerator and denominator both equal $c_1$: constant levels pass unchanged. At the Nyquist frequency, one half-cycle per sample ($z=-1$), the numerator is zero. This cancellation is exact in steady state. The remaining response to an alternation switched on at a particular instant is a decaying transient.

![At eight samples per cycle the short setting retains most of the oscillation and the longest setting removes most of it.](assets/fr01.svg)

*Figure 5. Amplitude in decibels relative to the first Fourier bin and wrapped phase in degrees for SS(5), SS(10) and SS(20). Period increases to the right on a logarithmic scale. The leftmost point is near, not at, Nyquist.* [Interactive chart](assets/fr01.html) · [Settings](assets/fr01.json)

At an eight-sample period, Fourier bin 128 of 1,024, the three measured amplitudes were −0.86, −5.61 and −16.27 dB. In input units a sinusoid of amplitude one leaves approximately 0.906, 0.524 and 0.154 respectively. The corresponding phases were −39.83°, −88.54° and −125.23°. SS(10) thus retains about half the amplitude and shifts the cycle by almost a quarter turn.

The **half-power period** is where amplitude first falls to $1/\sqrt{2}$ of its zero-frequency value as frequency increases. Solving the digital response gives 5.374, 10.170 and 20.083 samples. These are close to the settings but not identical. At exactly ten samples SS(10) is already at −3.16 dB rather than −3.01 dB.

Delay also depends on what is being measured. The phase delay of a ten-sample sinusoid through SS(10) is 2.075 samples. The group delay near zero frequency, which also describes the eventual lag on a steady ramp, is 1.825 samples. Neither is the six-sample offset of the step peak. Ehlers’ approximate lag comparisons (2013, chap. 3, “SuperSmoother Filter Applications”) should not be read as a maximum delay for every frequency. [Appendix B](#appendix-b-amplitude-phase-and-group-delay) derives these distinctions.

### Comparison with other smoothers

Ehlers (2013, chap. 3) compared SS(10) with a five-sample simple moving average (SMA). Figure 6 retains that comparison and adds an exponential moving average (EMA) matched to the **actual half-power frequency** of SS(10). Matching one point makes the cutoff comparable without assuming the remaining responses coincide.

![The exponential average has less phase shift at long periods but attenuates short periods less. The simple mean has two deep notches.](assets/fr02.svg)

*Figure 6. SS(10), SMA(5) and EMA with smoothing factor 0.4506554341. Same axes and normalization as Figure 5. The sharp phase changes at the SMA notches do not represent usable delay measurements.* [Interactive chart](assets/fr02.html) · [Settings](assets/fr02.json)

| Filter | Half-power period (samples) | Low-frequency delay (samples) | Gain at 4 samples (dB) | Gain at 2 samples (dB) |
|---|---:|---:|---:|---:|
| SS(10) | 10.170 | 1.825 | −17.21 | Exact zero amplitude |
| SMA(5) | 11.092 | 2.000 | −13.98 | −13.98 |
| Matched EMA | 10.170 | 1.219 | −8.07 | −10.73 |

The table uses the analytical response relative to constant input. At a four-sample period SS(10) attenuates about 9.15 dB more than the matched EMA. **The EMA has less low-frequency delay**, by about 0.61 samples. Rejecting more short-period movement and responding earlier to a slow change are different objectives.

The SMA cancels cycles of exactly 5 and 2.5 samples because its five terms span whole cycles. Between those zeros some shorter movements reappear. At a five-sample period the SMA rejects the entire sinusoid, whereas SS(10) passes about 22% of its amplitude. No filter in the comparison dominates at every period.

## Interpretation and limitations

- **Slope and displacement.** A rising line can reflect an earlier jump. A price below the filter can reflect a declining market, lag after a turn or overshoot after a rise. Figure 4 produces a crossing without a single price reversal.
- **Sampling.** The two-sample zero rejects alternation in the recorded series. Once sampling has made a higher-frequency movement indistinguishable from a slower one, smoothing cannot recover the original movement. Changing the sampling interval changes the elapsed duration represented by $L$.
- **History.** Two hidden outputs are an availability rule, not a measure of settling. Comparisons started at different dates can disagree near their beginnings. At extremely large $L$, subtraction in $1-c_2-c_3$ can also lose numerical precision.
- **Further processing.** Cascading two fixed linear filters multiplies their gains and adds their phases. A nonlinear downstream indicator needs its own test. Neither the filtered series nor this single market session establishes the profitability of a rule based on it.

## References

[BibTeX](references.bib)

Ehlers, J. F. (2004). *Cybernetic analysis for stocks and futures: Cutting-edge DSP technology to improve your trading*. Wiley. [Publisher catalog](https://www.wiley-vch.de/en/areas-interest/finance-economics-law/cybernetic-analysis-for-stocks-and-futures-978-0-471-46307-8)

Ehlers, J. F. (2013). *Cycle analytics for traders: Advanced technical trading concepts*. Wiley. [https://doi.org/10.1002/9781118728611](https://doi.org/10.1002/9781118728611)

Ehlers, J. F. (2014, January). Predictive and successful indicators. *Technical Analysis of Stocks & Commodities, 32*(1), 16–25. [Article record](https://store.traders.com/stcov321pran.html)

Technical Analysis, Inc. (2014, January). Traders’ tips. *Technical Analysis of Stocks & Commodities, 32*(1), 56–60. [Issue record](https://store.traders.com/stcov325trti.html) · [Online listings](https://www.traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html)

## Appendix A. From analog poles to the digital recurrence

The analog prototype explains the choice of poles, not the entire digital filter. With one sample as the time unit and $\omega_c=2\pi/L$, a second-order Butterworth low-pass has transfer function

$$
H_a(s)=\frac{\omega_c^2}{s^2+\sqrt{2}\,\omega_c s+\omega_c^2}.
$$

The roots of the denominator are $s_\pm=-\beta\pm i\beta$. A free mode $e^{st}$ advances by a factor $e^s$ per sample. The sampled modes therefore have factors $p_\pm=a e^{\pm i\beta}$, where $a=e^{-\beta}$. Multiplying the two factors of the digital denominator gives

$$
\begin{aligned}
(1-p_+z^{-1})(1-p_-z^{-1})
&=1-2a\cos\beta\,z^{-1}+a^2z^{-2}\\
&=1-c_2z^{-1}-c_3z^{-2}.
\end{aligned}
$$

For every permitted finite $L$, $0<a<1$ in exact arithmetic. Both poles are inside the unit circle, so the effect of any initial discrepancy decays with an envelope proportional to $a^t$. Larger $L$ brings $a$ closer to one. That is why the longer settings in Figure 4 take more samples to settle.

The pole calculation does not choose the numerator. Giving the direct-input version constant gain one requires the numerator $c_1=1-c_2-c_3$. Multiplying by $(1+z^{-1})/2$ preserves that gain and supplies the extra zero in Equation 3-3. Multiplying the resulting transfer equation by its denominator and replacing each delay by the corresponding past observation recovers the [streaming recurrence](#mathematical-formulation).

## Appendix B. Amplitude, phase and group delay

Write $D(\omega)=1-c_2e^{-i\omega}-c_3e^{-2i\omega}$. Factoring the input mean gives

$$
\frac{1+e^{-i\omega}}{2}=e^{-i\omega/2}\cos(\omega/2).
$$

For $0\leq\omega<\pi$, the cosine is positive. The mean contributes a phase of $-\omega/2$ and therefore half a sample of delay. At $\pi$ its amplitude vanishes and phase is undefined. For the complete filter,

$$
\begin{aligned}
\lvert H\rvert^2&=\frac{c_1^2\cos^2(\omega/2)}{\lvert D(\omega)\rvert^2},\\
\phi(\omega)&=-\omega/2-\arg D(\omega).
\end{aligned}
$$

Phase delay $-\phi/\omega$ measures a sinusoid’s shift. Group delay $-d\phi/d\omega$ describes the shift of a narrow band of nearby frequencies. Take phase continuously where the response is nonzero. Since $D(0)=c_1$ and $D'(0)=i(c_2+2c_3)$, the identity $d\arg D/d\omega=\operatorname{Im}(D'/D)$ gives

$$
\tau(0)=\frac12+\frac{c_2+2c_3}{c_1}.
$$

The same expression follows without complex numbers. Substitute a ramp $x_t=t$ and its settled output $y_t=t-\tau$ into the recurrence. The terms in $t$ cancel, leaving $c_1\tau=c_1/2+c_2+2c_3$. For SS(5), SS(10) and SS(20) the resulting delays are 0.777, 1.825 and 4.039 samples.

### Matching the comparison filters

Solve $\lvert H\rvert^2=1/2$ for the first positive crossing. Bisection on $[0,\pi]$ for SS(10) gives $\omega_h/(2\pi)=0.0983266410$ cycles per sample. For the EMA, $y_t=\alpha x_t+(1-\alpha)y_{t-1}$, so

$$
\lvert H_{\mathrm{EMA}}\rvert^2=
\frac{\alpha^2}{\alpha^2+2(1-\alpha)(1-\cos\omega)}.
$$

Setting this to one half at $\omega_h$ and writing $d=1-\cos\omega_h$ gives the positive root $\alpha=\sqrt{d^2+2d}-d=0.45065543409703324$. The EMA’s ramp delay is $(1-\alpha)/\alpha$. For the SMA, average the five factors $e^{-ij\omega}$ for $j=0,\ldots,4$. The average age is two samples. Solve for its half-power point between zero and its first null at $2\pi/5$.

### Reading the Fourier grid

For Figures 5 and 6, `ifres` primes each filter with zeros, then records an impulse of 1,000 followed by zeros for a total of $N=1024$ samples. SS requires three zero updates to become primed. The transform uses bins $k=1,\ldots,511$; neither zero frequency nor Nyquist is included. Amplitude in decibels is $20\log_{10}(\lvert H_k\rvert/\lvert H_1\rvert)$, not a ratio to an observed constant input.

The viewer maps the last retained bin to a displayed period of two, so its labels use $1022/k$ rather than the exact $1024/k$. For example, bin 128 is exactly eight samples per cycle. At bin 511 SS(10) measures −70.39 dB, not the theoretical zero at bin 512. The SMA zeros also lie between bins. Phase through a null has no interpretation.

Across the plotted series the computed amplitudes agreed with the analytical responses normalized to bin 1 within $10^{-9}$ dB. Repeating with 2,048 samples and comparing equal frequencies after removing the different first-bin reference gave the same bound. The curves describe the filters, not the frequency content of ANT prices.

## Appendix C. Initialization and numerical reproduction

For $L=10$, the coefficients rounded for display are $c_1=0.253194801612$, $c_2=1.158045899831$ and $c_3=-0.411240701443$. Use unrounded values for the calculation. The printed EasyLanguage examples use degree-based cosines and approximate constants; the library uses radians, $\sqrt{2}$ and $\pi$.

| Index | Input | Adjacent mean | Internal result | Reported result |
|---:|---:|---:|---:|---:|
| 0 | 91.500 | 91.5000 | 91.500000 | Missing |
| 1 | 94.815 | 93.1575 | 91.919670 | Missing |
| 2 | 94.375 | 94.5950 | 92.769635 | 92.769635 |

At index 1 the feedback still represents 91.500, so $y_1=91.500+c_1(93.1575-91.500)$. At index 2, $y_2=c_1(94.595)+c_2y_1+c_3(91.500)$. Hiding $y_1$ does not remove it from this equation.

Tomasz Janeczko’s AmiBroker listing in *Traders’ Tips* (Technical Analysis, Inc., 2014, “AmiBroker” section) starts its loop at index 2 with the first two finite prices in the output array. Holding the coefficients fixed and substituting 94.815 for $y_1$ raises the third result to 96.122560. This difference comes from the seed alone, not from rounding the coefficients. The [TypeScript implementation](../../../../ts/indicators/john-ehlers/super-smoother/super-smoother.ts) and [Go implementation](../../../../go/indicators/johnehlers/supersmoother/supersmoother.go) use the hidden-history convention described here.

### Rebuilding the figures

From the repository root, build the Go tools and regenerate the deterministic step and charts. The checked-in CSV is sufficient for rerunning the chart command alone.

```sh
(cd go && go build ./cmd/istudy && go build ./cmd/ifres)
assets=notes/indicators/john-ehlers/super-smoother/assets
node notes/indicators/shared/skills/indicator-description/scripts/generate-synthetic.cjs "$assets/step-up.json" "$assets/step-up.csv"
bash "$assets/run.sh" --svg
```

The export requires Node.js, a resolvable Playwright package and its Chromium build. Omit `--svg` to build only the four standalone HTML viewers. Figures 2 and 3 are original standalone SVG diagrams. To inspect numerical values, run `go/istudy` or `go/ifres` with the corresponding settings file and a temporary output prefix; the tools write separate data and layout JSON files.
