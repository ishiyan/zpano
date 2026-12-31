# Ultimate Smoother (ULSM)

The Ultimate Smoother estimates the current level of a scalar series by subtracting a high-pass estimate of its rapid fluctuations. It returns one value in the input's units. On closing prices, the value for a bar becomes available at its close. Later observations do not revise it.

This causal, second-order infinite impulse response (IIR) filter can follow a straight rising or falling line exactly. **When the slope changes, the smoother can continue in the old direction and exceed every observed price.** Both behaviors come from the same subtraction. This entry describes the full-precision, three-sample initialization used by zpano's `ultimateSmoother`.

## History and development

Ehlers (2004, chap. 13, Figure 13.8) presented a two-pole Super Smoother driven by the current input. In a later treatment of sampling noise, he drove the filter with the average of the current and preceding observations (Ehlers, 2014, Figure 1 and the SuperSmoother code sidebar). That later [Super Smoother](../super-smoother/readme.md) is the comparison here.

In April 2024, Ehlers presented a different way to reduce delay: put a two-pole filter in the path **subtracted** from the price. His Figures 3 and 4 show the construction and a 20-bar example (Ehlers, 2024). The author's manuscript gives the high-pass and Ultimate Smoother functions separately (Ehlers, n.d., Listings 3 and 5). The accompanying platform examples differ in their first few outputs (Technical Analysis, Inc., 2024).

## Purpose and trading applications

The slope of the line describes the direction of the filtered level. The gap between price and the line measures the component removed by the filter. These answer different questions: a positive slope can coexist with a price below the line.

![The three estimates rise together in the afternoon but separate as the price turns down around 15:00.](assets/s01.svg)

*Figure 1. ANT one-minute trade prices as supplied in the [shared dataset](../../shared/data/ant.csv), 11 December 2026, 09:15–16:15 local clock time. Short dashes: ULSM(10); solid: ULSM(20); long dashes: ULSM(40). All lines use the same earlier history and price scale.* [Interactive chart](assets/s01.html)

From 14:30 to 15:00 the price rose from 119.82 to 121.66. ULSM(20) rose from 119.914 to 121.605. At 15:01 the price **fell** to 121.57, while the estimate **rose** to 121.671, above the price at both times. At 15:02 even the longer ULSM(40) was still rising, from 121.608 to 121.623, as price fell to 121.21. A change of side relative to the line can come from movement in the line itself.

### Tracking and smoothness

Compare ULSM(20) with the Super Smoother at the same critical period and an exponential moving average (EMA). The EMA gives the current input weight $\alpha=3/20=0.15$, following Ehlers (n.d., Listing 2). This is not the usual 20-sample span convention $2/21$. The chart legend reports the library's rounded equivalent span of 12 alongside the actual weight.

![The Ultimate Smoother follows the opening decline more closely than the other estimates but also makes a deeper turn.](assets/s03.svg)

*Figure 2. The same trades and interval as Figure 1. Solid: ULSM(20); short dashes: Super Smoother(20); long dashes: EMA with weight 0.15. Equal nominal settings do not imply equal attenuation.* [Interactive chart](assets/s03.html)

Two measurements separate closeness from smoothness. The first averages the absolute distance from the simultaneous price over the 421 selected observations. The second averages the absolute change in each line over the 420 adjacent pairs. Both are in price units.

| Series | Mean absolute distance from price | Mean absolute one-sample change |
|---|---:|---:|
| Price | 0 | 0.1812 |
| ULSM(10) | 0.1380 | 0.1333 |
| ULSM(20) | 0.2063 | 0.1028 |
| ULSM(40) | 0.2806 | 0.0711 |
| Super Smoother(20) | 0.3202 | 0.0611 |
| EMA, $\alpha=0.15$ | 0.2894 | 0.0511 |

ULSM(20) stays closer to price than either comparison filter in this interval, but moves more from one observation to the next. Closeness to the current price says nothing about error against the next price. The raw price itself wins the first comparison by definition.

## Intuition

Ehlers (2024) traced his approach to filters built with inductors and capacitors. In a damped circuit, stored energy can keep the output moving after the driving voltage stops changing. Here the two preceding filter outputs carry memory forward. A sudden change can leave a correction that persists, reverses sign and decays even if the price stays fixed. That motion belongs to the measuring instrument. It requires no corresponding force in the market.

![A direct path carries the input to a plus sign. A high-pass path carries a correction to a minus sign.](assets/highpass-cancellation.svg)

*Figure 3. Equivalent signal paths, shown schematically. The implementation combines them into one recurrence. The high-pass correction is not a second published line.*

The correction responds to **changes in slope**. A price that rises by exactly one unit on every observation has no such change. An input alternating between positive and negative one changes slope every time. The filter leaves the first input alone and, after a transient, cancels the second. Between these extremes the timing of the correction matters. Subtracting a wave that is partly out of phase with the input can enlarge the result.

## Parameters

| Public setting | Domain and units | Default | Effect |
|---|---|---|---|
| `period` ($P$) | Finite real number ≥ 1, in samples | 20 | Sets the damping and rotation of the recursive response. |
| `barComponent` | Supported bar field or derived component | Close | Selects the scalar from each bar. |
| `quoteComponent` | Supported quote component | Mid | Selects the scalar from each quote. |
| `tradeComponent` | Price or volume | Price | Selects the scalar from each trade. |

Only the selector for the supplied entity applies. Direct scalar input needs none of them. A value of 10.5 sets the coefficients without rounding to 10 or 11. A value of 1 is legal, although a one-sample oscillation cannot be distinguished from a constant at this sampling rate. The shortest distinct sinusoidal period is two samples.

The **critical period** is a design parameter, not a window length, a startup count or necessarily the cycle period at half power. Increasing it from 10 to 40 reduces the motion in Figure 1 but prolongs the response to a new level in Figure 4. A sample is an accepted observation. On irregular trades, 20 samples need not span 20 minutes.

## Mathematical formulation

Let $x_t$ be the current scalar, $y_t$ its filtered value and $h_t=x_t-y_t$ the component removed. Count accepted inputs from $t=0$. Compute the following constants once, with angles in radians:

$$
\begin{aligned}
\theta &= \frac{\sqrt{2}\,\pi}{P}, & a_1 &= e^{-\theta},\\
c_2 &= 2a_1\cos\theta, & c_3 &= -a_1^2,\\
c_1 &= \frac{1+c_2-c_3}{4}.
\end{aligned}
$$

The printed EasyLanguage function uses $1.414$ and $3.14159$ in the exponential and a cosine of $1.414\times180/P$ **degrees** (Ehlers, n.d., Listing 5). The library uses full-precision $\sqrt{2}$ and $\pi$ in both calculations. The normalization of $c_1$ makes the high-pass gain exactly one at the alternating frequency in exact arithmetic.

### From two paths to one update

The difference between successive increments is $\Delta^2 x_t=(x_t-x_{t-1})-(x_{t-1}-x_{t-2})$. It drives the high-pass correction:

$$
h_t=c_1\Delta^2 x_t+c_2h_{t-1}+c_3h_{t-2}.
$$

Substitute $h_{t-j}=x_{t-j}-y_{t-j}$ in the two feedback terms. Subtracting the result from $x_t$ gives the single update used from $t=3$ onward:

$$
\begin{aligned}
y_t={}&(1-c_1)x_t+(2c_1-c_2)x_{t-1}-(c_1+c_3)x_{t-2}\\
     &+c_2y_{t-1}+c_3y_{t-2}.
\end{aligned}
$$

The first row uses raw inputs; the second uses filtered outputs. The final plus sign is intentional: $c_3$ is already negative. Shift both histories only after evaluating the whole expression. Two past inputs and two past outputs suffice, regardless of $P$. Feedback can carry an observation's influence far beyond those two samples.

### Initialization and gaps

Set $y_t=x_t$ for $t=0,1,2$, equivalently $h_t=0$. Each value enters both histories. The first input therefore gives a valid output, but only the fourth uses the recurrence. Reset clears the histories and count, keeping the coefficients. Starting a new calculation at the left edge of a chart need not reproduce the corresponding section of a longer calculation.

The [research prototype](../../../../readme/indicators/john-ehlers/ultimate-smoother/description.md) rejects all nonfinite inputs. In the [Go](../../../../go/indicators/johnehlers/ultimatesmoother/ultimatesmoother.go) and [TypeScript](../../../../ts/indicators/john-ehlers/ultimate-smoother/ultimate-smoother.ts) library updates, a missing `NaN` returns `NaN` for that observation without advancing the count or changing the last valid state. An infinity or a nonfinite calculated result signals an error before the histories change. Zero and negative inputs are valid.

The TradeStation example starts recursion at one-based bar 4. The published TradingView example tests zero-based `bar_index >= 4`, leaving **four** inputs unchanged (Technical Analysis, Inc., 2024, TradeStation and TradingView sections). This distinction can matter more than coefficient rounding near the beginning of a record.

### Worked example

At $P=20$, $\theta\approx0.222144146908$ and $a_1\approx0.800799923182$. The resulting coefficients are $c_1\approx0.800881178709$, $c_2\approx1.562244197866$ and $c_3\approx-0.641280516968$. The first five [reference closes](../../../../ts/indicators/john-ehlers/ultimate-smoother/testdata.ts) give the following values. Display rounding does not enter the histories.

| $t$ | Input $x_t$ | Correction $h_t$ | Output $y_t$ |
|---:|---:|---:|---:|
| 0 | 91.500 | 0 | 91.500 |
| 1 | 94.815 | 0 | 94.815 |
| 2 | 94.375 | 0 | 94.375 |
| 3 | 95.095 | 0.929022167302 | 94.165977832698 |
| 4 | 93.780 | −0.178433708115 | 93.958433708115 |

At $t=3$ the increment changes from $-0.440$ to $+0.720$, so $h_3=1.160c_1$. At $t=4$ it changes from $+0.720$ to $-1.315$, so $h_4=-2.035c_1+c_2h_3$. The negative correction puts the output above the input. Using the printed constants instead gives $y_3\approx94.165946569060$; a four-sample pass-through gives $95.095$.

## Step response

The input stays at 100 for indices 0–127, jumps to 110 at index 128 and stays there through 383. Each filter runs continuously. Offset $k=0$ denotes the first new input, not the last old one. Because the old correction is zero, the first new correction is $10c_1$ and the first output is $100+10(1-c_1)$.

![The short-period filter rises first. All three overshoot 110 by about two units before returning to the new level.](assets/s02.svg)

*Figure 4. [Step input](assets/step-up.csv) in scalar units. The vertical marker at July 1 denotes index 128. Dates are synthetic labels, and connecting segments are not extra observations. Line styles follow Figure 1.* [Interactive chart](assets/s02.html)

All three respond at offset zero, using a change exceeding $10^{-9}$ units as the threshold. Unity constant gain fixes the target at 110. Overshoot is the peak excess divided by the **ten-unit change**, not by 110. Settling is the earliest offset after which all remaining values through $k=255$ lie in $[109.8,110.2]$.

| $P$ | First output | First $k$ at or above 110 | Peak (offset) | Overshoot | Settling offset |
|---:|---:|---:|---:|---:|---:|
| 10 | 103.5768 | 2 | 112.1150 (3) | 21.15% | 8 |
| 20 | 101.9912 | 4 | 112.0713 (7) | 20.71% | 16 |
| 40 | 101.0512 | 7 | 112.0779 (14) | 20.78% | 31 |

The first change agrees with the coefficient calculation. The correction receives opposite second differences, $+10$ and $-10$, on consecutive samples, then no further drive. Its stored response changes sign, pushing the output above 110. The subsequent troughs are 109.9089, 109.9101 and 109.9101 at offsets 10, 21 and 42. These dips are below the target, not below the starting level. All three final errors are under $5\times10^{-12}$ units. Increasing $P$ stretches the excursion much more than it changes the height.

![ULSM crosses the new level first and overshoots most. The Super Smoother overshoots slightly and the EMA approaches from below.](assets/s04.svg)

*Figure 5. Identical step, axes and observation horizon. Solid: ULSM(20); short dashes: Super Smoother(20); long dashes: EMA with weight 0.15.* [Interactive chart](assets/s04.html)

The three lines first reach 109, or 90% of the move, at offsets 3, 8 and 14 respectively. The Super Smoother peaks at 110.4315 at offset 13 and settles at 19. The EMA closes 15% of the remaining gap on each update, never overshoots and settles at 24. Judging by the first crossing alone would miss ULSM(20)'s much larger excursion.

### A slope reversal

A level jump and a change of slope are different stimuli. The [ramp](assets/ramp-reversal.csv) rises from 100 by 0.25 per sample to 131.75 at index 127, repeats 131.75 at 128 and then falls by 0.25 per sample to 100 at 255.

![The lines coincide on the ascent. The slower estimates peak above 131.75 after the descent starts.](assets/s05.svg)

*Figure 6. Detail around the flat interval ending at index 128 (July 1). The navigator shows the full synthetic input. Units and styles follow Figure 4.* [Interactive chart](assets/s05.html)

On the ascent all three estimates match the input to within $4\times10^{-13}$ units. The two successive changes of slope each give $\Delta^2x_t=-0.25$. ULSM(10) peaks at 131.911 at index 128, ULSM(20) at 132.013 at 129 and ULSM(40) at 132.177 at 130. The input is already down to 131.25 at the last peak. The same filter can track a ramp without delay and still turn late. [Appendix B](#appendix-b-ramp-tracking-and-delay) explains why.

## Frequency response

For a sinusoid of period $T$ samples, the angular frequency is $\omega=2\pi/T$ radians per sample. Gain is the output amplitude divided by the input amplitude after transients decay. Phase describes the displacement within the cycle. With $z^{-1}$ denoting a one-sample delay, the high-pass subtraction gives

$$
H(z)=1-\frac{c_1(1-z^{-1})^2}{1-c_2z^{-1}-c_3z^{-2}}.
$$

At zero frequency, $z=1$ and the correction vanishes. At the Nyquist frequency, $z=-1$ and the correction has gain $4c_1/(1+c_2-c_3)=1$ with no phase shift, so the output vanishes. [Appendix A](#appendix-a-poles-and-zeros) derives these properties from the recurrence.

![Each response has a small gain peak above zero decibels and increasing attenuation toward the two-sample period.](assets/fr01.svg)

*Figure 7. ULSM(10, 20, 40), with the styles of Figure 1. Amplitude relative to each filter's first nonzero Fourier bin and wrapped phase in degrees. Period increases to the right on a logarithmic scale. The exact two-sample null has no defined phase and is not plotted.* [Interactive chart](assets/fr01.html)

The largest measured bin and the theoretical half-power point answer different questions. The former is a discrete observation. The latter solves $\lvert H(e^{i\omega})\rvert^2=1/2$ relative to unity constant gain, on the side toward shorter periods.

| $P$ | Peak bin | Peak period (samples) | Peak relative to bin 1 (dB) | Half-power period (samples) |
|---:|---:|---:|---:|---:|
| 10 | 78 | 13.13 | +2.00 | 5.41 |
| 20 | 40 | 25.60 | +2.06 | 10.01 |
| 40 | 20 | 51.20 | +2.07 | 19.59 |

At $T=P=20$ the absolute amplitude ratio is **1.218**, not $1/\sqrt{2}$. A 20-sample oscillation grows by about 22% even though the output looks smoother overall. The critical period labels the design, not a boundary beyond which every oscillation shrinks.

![At long periods ULSM has less phase displacement, but at eight samples it attenuates less than either comparison filter.](assets/fr02.svg)

*Figure 8. Amplitude and phase for the three filters in Figure 5. Identical frequency bins and input impulse; each amplitude uses its own bin-1 reference.* [Interactive chart](assets/fr02.html)

| Filter | 32-sample phase | Phase delay (samples) | 8-sample amplitude (dB) |
|---|---:|---:|---:|
| ULSM(20) | −14.04° | 1.25 | −5.16 |
| Super Smoother(20) | −50.21° | 4.46 | −16.27 |
| EMA, $\alpha=0.15$ | −44.91° | 3.99 | −13.64 |

The 32-sample wave is delayed least by ULSM(20), but the eight-sample wave survives much more strongly. The comparison uses Ehlers' settings, not matched cutoffs: the Super Smoother and EMA have half-power periods of 20.08 and 38.58 samples respectively. [Appendix C](#appendix-c-reproducing-the-studies) gives the measurement procedure.

## Interpretation and limitations

Ehlers' description of zero passband lag (2024, Figure 4) has a precise low-frequency limit: group delay tends to zero as frequency tends to zero. It is not an identity at every frequency in the passband. Figure 8 measures a nonzero delay even for a cycle longer than the critical period.

A crossover can reflect a new price movement, the decay of a previous correction, or both. Figure 5 produces crossings with **no further change in price**. Likewise, applying the smoother to another indicator preserves that indicator's units but need not preserve its bounds. Clipping a smoothed oscillator back into its nominal range would produce a different, nonlinear calculation.

The filter cannot recover movements lost in sampling. It cannot distinguish unwanted noise from a meaningful movement at the same frequency. Evaluating a trading rule would require a specified decision time, execution assumptions, costs and observations outside the interval used to choose the rule. The line measures a filtered level, not the probability that the current direction will persist.

## References

[BibTeX](references.bib)

Ehlers, J. (n.d.). *The ultimate smoother*. MESA Software. [Author manuscript](https://www.mesasoftware.com/papers/UltimateSmoother.pdf)

Ehlers, J. F. (2004). *Cybernetic analysis for stocks and futures: Cutting-edge DSP technology to improve your trading*. John Wiley & Sons. [Publisher catalog](https://www.wiley-vch.de/en/areas-interest/finance-economics-law/finance-investments-13fi/trading-13fi4/cybernetic-analysis-for-stocks-and-futures-978-0-471-46307-8)

Ehlers, J. F. (2014, January). Predictive and successful indicators. *Technical Analysis of Stocks & Commodities, 32*(1), 16–25. [Article record](https://store.traders.com/stcov321pran.html)

Ehlers, J. F. (2024, April). The ultimate smoother. *Technical Analysis of Stocks & Commodities, 42*(4), 8–15. [Article record](https://store.traders.com/stcov428ulsm.html)

Technical Analysis, Inc. (2024, April). Traders’ tips. *Technical Analysis of Stocks & Commodities, 42*(4), 46–52. [Issue record](https://store.traders.com/stcov424trti3.html)

## Appendix A. Poles and zeros

Let $q=z^{-1}$ and $D(q)=1-c_2q-c_3q^2$. For the recursive part operating from zero state, the transformed correction satisfies $D(q)H_{\mathrm{HP}}(z)=c_1(1-q)^2$. Subtracting from the direct path and expanding gives

$$
H(z)=\frac{(1-c_1)+(2c_1-c_2)q-(c_1+c_3)q^2}{D(q)}.
$$

The denominator factors as $(1-a_1e^{i\theta}q)(1-a_1e^{-i\theta}q)$. Its roots in the $z$ plane, the poles, are $a_1e^{\pm i\theta}$. For a finite positive $P$, $0<a_1<1$ in exact arithmetic. A disturbance therefore has a decaying envelope proportional to $a_1^k$ after $k$ samples. Its decay time to $1/e$ of the envelope is $-1/\ln a_1=P/(\sqrt{2}\pi)$ samples. This is not the 2% settling time measured in the [step experiment](#step-response). Very large periods can bring the poles too close to unity for the coefficients to remain well resolved in finite precision.

Multiplying the numerator by $z^2$ gives $(1-c_1)(z+1)(z-z_0)$, where $z_0=(c_1+c_3)/(1-c_1)$. A sinusoid corresponds to a point on the unit circle. A zero on that circle cancels its frequency; a zero strictly inside does not.

![The two poles lie inside the unit circle. One zero lies on the circle at minus one and the other inside near the poles.](assets/pole-zero-diagram.svg)

*Figure 9. Complex plane for ULSM(20), with equal real and imaginary scales. Crosses mark poles and circles mark zeros. The double zero at positive one belongs to the subtracted high-pass filter, not to the smoother.*

## Appendix B. Ramp tracking and delay

For $x_t=A+Bt$, $\Delta^2x_t=0$. The initial corrections are all zero, so the feedback recurrence gives $h_t=0$ by induction. A constant is the special case $B=0$. If the slope starts only after some other history, the old correction must first decay, as in the [reversal study](#a-slope-reversal).

The same second difference explains the low-frequency behavior. Near zero, $1-e^{-i\omega}=i\omega+O(\omega^2)$, while $D(1)=1-c_2-c_3>0$. Thus

$$
H(e^{i\omega})=1+\frac{c_1}{D(1)}\omega^2+O(\omega^3).
$$

The leading change is real and positive. It accounts for gain above unity near zero without a first-order phase shift. For continuous phase $\phi(\omega)=\arg H(e^{i\omega})$ in radians, the phase delay of a sinusoid is $-\phi(\omega)/\omega$ and the group delay of a narrow band is $-d\phi/d\omega$. Since $\phi(\omega)=O(\omega^3)$ here, both delays tend to zero. Neither limit specifies the time of a peak after an abrupt change.

## Appendix C. Reproducing the studies

The [market settings](../../shared/data/ant-settings.json) feed earlier records to the filters, emit the last 2,048 trades and select the visible interval separately. Both comparisons use the supplied trade price without inferring high, low or adjustment history. The synthetic inputs come from the [step](assets/step-up.json) and [ramp](assets/ramp-reversal.json) recipes.

The first valid output is too early to start an impulse test. The default `ifres` probe would feed one zero and place the impulse in the pass-through branch. The [local frequency helper](assets/response.go) instead feeds **128 zeros** to each library filter before a single impulse of 1,000 followed by 1,023 zeros. It uses the shared Go Fourier calculation and labels each bin with its actual normalized frequency $2k/N$. For $N=1024$, the retained bins are $k=1,\ldots,511$ and the cycle period is $N/k$. Neither DC nor Nyquist is a measured bin.

For complex transform values $F_k$, the chart reports $20\log_{10}(\lvert F_k\rvert/\lvert F_1\rvert)$ and wrapped phase. Bin 1 is close to DC but not identical to it. The analytical comparison filters, using the notation of Appendix A, are

$$
H_{\mathrm{SS}}(z)=\frac{(1-c_2-c_3)(1+q)}{2D(q)},\qquad
H_{\mathrm{EMA}}(z)=\frac{\alpha}{1-(1-\alpha)q}.
$$

Evaluating the three formulas at $\omega=2\pi k/N$ and using the same amplitude reference reproduces the plotted bins within $2\times10^{-12}$ dB and $10^{-10}$ degrees. Doubling the impulse record to 2,048 samples and comparing common frequencies with the same reference changes the results by less than $3\times10^{-12}$ dB and $2\times10^{-10}$ degrees. The half-power periods in the [frequency study](#frequency-response) use the continuous formulas, not rounded bin positions.

From the repository root, with Go, Node.js and [Playwright with Chromium](../../shared/skills/indicator-description/references/indicator-study.md) available:

```sh
(cd go && go build ./cmd/istudy)
bash notes/indicators/john-ehlers/ultimate-smoother/assets/run.sh --svg
```

The [runner](assets/run.sh) regenerates both CSVs and the seven standalone HTML charts. Omit `--svg` to skip browser export. Figures 3 and 9 are independent SVG diagrams.
