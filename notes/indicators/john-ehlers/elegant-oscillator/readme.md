# Elegant Oscillator (ELOSC)

John F. Ehlers’ Elegant Oscillator measures the direction and relative size of recent price changes. It divides the latest two-sample change by the root mean square (RMS) of the last 50 such changes, compresses large ratios with the inverse Fisher transform and smooths the result. The output is one dimensionless line centered on a zero reference.

A positive reading means that the filtered changes favor the upside. It does not specify how many points price has gained. Multiplying **every** price by ten produces the same reading, whereas multiplying only the latest move by ten can change it substantially. Each value includes the current observation. Later observations do not revise it.

## History and development

Ehlers (2002) used the Fisher transform to sharpen turning points in a scaled oscillator. He subsequently applied its inverse to compress the range of an indicator (Ehlers, 2004). The two operations serve different purposes: the forward transform expands the ends of a bounded scale; the inverse reduces sensitivity to large inputs.

Ehlers (2021) examined how differencing redistributes the energy of market fluctuations across frequencies. In the February 2022 Elegant Oscillator he combined a two-sample difference with the inverse transform and a SuperSmoother. His comparison of price and oscillator peaks suggested that suppressing differences in amplitude could preserve useful timing information (Ehlers, 2022, Figure 1). The degree of alignment depends on the period of the movement, as the [frequency experiments](#frequency-response) show.

John Robinson’s TradeStation contribution reproduced the core equations in the same issue (Technical Analysis, Inc., 2022, TradeStation section). The figures here use the library’s full-precision coefficients and an explicit startup convention. [Appendix D](#appendix-d-implementation-and-reproduction) identifies the differences that affect comparisons with published charts.

## Purpose and trading applications

For swing timing, three events matter separately: the oscillator turns, it crosses zero, and price changes direction. An oscillator trough marks a change from falling to rising **relative movement**. The line can still be negative, and price can still make a lower low.

![The three lines turn together near the opening decline but cross zero at different times.](assets/s01.svg)

*Figure 1. ANT one-minute closing prices from the [shared trade fixture](../../shared/data/ant-settings.json), 11 December 2026, 09:15–16:15 local clock. The chart retains the last 2,048 records after processing earlier history. Price is above and ELOSC below. Throughout the studies, short dashes denote BandEdge 10, a solid line 20 and long dashes 30.* [Interactive chart](assets/s01.html)

At 09:38 price reached a local low of 114.89. The three oscillator troughs came at 09:38, 09:39 and 09:40 respectively. The default line reached −0.7074 at 09:39, but only the 09:40 observation established that it had turned up. At 09:45 the line was still negative at −0.0409, although price had recovered to 115.735. A zero crossing and a trough describe different stages of that recovery.

At 13:25 the default line peaked at +0.5168 with price at 118.56. It fell to +0.0523 by 13:30, when price was **higher**, at 118.595. Price reached 119.73 by 13:50. The fading oscillator marked a pause in upward movement, not a sustained reversal.

Counting strictly opposite signs on successive records within the visible interval gives 61, 37 and 21 crossings for periods 10, 20 and 30. A longer period suppressed many brief sign changes. That count says nothing about which omitted crossings would have been profitable.

## Intuition

The difference between two positions tells more about motion than either position alone. Moving the origin changes neither the difference nor its sign. The same holds for a price series shifted by a constant. Unlike a physical velocity, the difference here is not divided by elapsed time. Two accepted observations can span a session break.

![The current two-sample change feeds both the numerator and the 50-change RMS divisor before limiting and smoothing.](assets/signal-chain.svg)

*Figure 2. Signal path for one accepted observation. The branch returns a measure of recent size, not a second public output.*

The RMS stage acts like automatic gain control. After a quiet interval the same change drives the limiter harder. The current change also raises its own divisor, so the amplifier cannot assign an arbitrarily large ratio to a single jump.

![A two-point increase produces a soft-limited value near one after quiet movement and below one half after larger fluctuations.](assets/rms-normalization.svg)

*Figure 3. Two constructed windows, each ending with a two-point increase. The preceding 49 differences have magnitude 0.5 or 4. Their signs do not affect the divisor. The final column is the input to the smoother, not its output.*

The smoother behaves like a damped instrument: it can keep moving after the drive weakens. A peak in the displayed line can therefore reflect the instrument’s memory. The price need not have any corresponding physical inertia.

## Parameters

The factory identifier is `elegantOscillator`; the default mnemonic is `elosc(20)`. The published input is the close. The library accepts any scalar series; its bar, quote and trade defaults are close, midpoint and price respectively. No volume is required.

| Quantity | Domain and units | Default or fixed value | Effect |
|---|---|---|---|
| `bandEdge`, $P$ | Finite real, at least 1 sample | 20 | Increasing the smoothing period generally weakens fast swings and prolongs transients. |
| Difference lag | Samples | 2, fixed | Cancels constant levels and exact sample-to-sample alternation. |
| RMS window | Actual differences | 50, fixed | Sets how long a large change participates in the scale estimate. |

Ehlers (2022) chose 20 with a nominal monthly cycle in mind. On minute observations it is still 20 samples, not a month. The comparison settings 10 and 30 are experimental choices. Fractions such as 20.5 change the coefficients without rounding. The minimum accepted value does not imply that a cycle shorter than two samples can be resolved. Very large settings need long settling histories and can lose coefficient precision.

## Mathematical formulation

Let $x_t$ denote the chosen input at accepted observation $t$, starting at zero. All histories below include the current observation when their index is $t$.

### Change and scale

The difference spans two intervals and retains price units. There is no division by two:

$$
d_t=x_t-x_{t-2},\qquad
R_t=\sqrt{\frac{1}{50}\sum_{k=0}^{49}d_{t-k}^2}.
$$

The divisor measures distance from zero, not dispersion about the window mean. Expanding the population variance gives $R_t^2=\sigma_{d,t}^2+\bar d_t^2$. A sequence of identical positive differences has zero variance but positive RMS. Calling the ratio a number of standard deviations would miss precisely this case.

$$
n_t=\begin{cases}
d_t/R_t,&R_t>0,\\
0,&R_t=0.
\end{cases}
$$

With nonzero energy the sum contains $d_t^2$ itself, so $|n_t|\leq\sqrt{50}$. Equality requires the other 49 differences to vanish. With zero energy the library supplies a neutral input, without a floor or a remembered previous divisor. The smoother retains its own history.

### Soft limiting

For $-1<w<1$ the Fisher transform is $F=\tfrac12\ln((1+w)/(1-w))$. Exponentiating gives $e^{2F}(1-w)=1+w$. Solving for $w$ and inserting the normalized difference directly in place of $F$ gives

$$
f_t=\frac{e^{2n_t}-1}{e^{2n_t}+1}=\tanh(n_t).
$$

There is no preceding forward transform. The derivative of $\tanh n$ is $1-\tanh^2 n$: the slope is one at zero and approaches zero at both extremes. Doubling the ratio from 1 to 2 moves the limiter from 0.762 to 0.964; doubling it again to 4 adds only about 0.035.

![The inverse Fisher curve bends gradually, while hard clipping creates corners at minus and plus one.](assets/inverse-fisher.svg)

*Figure 4. Three mappings of the same dimensionless input. The identity continues outside the displayed range. The [published limiter comparison](#appendix-c-the-limiter-comparison) used different input scales.*

### Recursive smoothing

For the full-precision version, take the angle in radians and compute the coefficients once:

$$
\begin{aligned}
\theta&=\sqrt{2}\pi/P, & a_1&=e^{-\theta},\\
c_2&=2a_1\cos\theta, & c_3&=-a_1^2,\\
c_1&=1-c_2-c_3.
\end{aligned}
$$

The average of two successive limited values drives the SuperSmoother. Its two previous outputs supply the feedback:

$$
y_t=\frac{c_1(f_t+f_{t-1})}{2}+c_2y_{t-1}+c_3y_{t-2}.
$$

The last term is added with its **negative** coefficient. If all the inputs and outputs have settled to constants, substitution gives $(1-c_2-c_3)y=c_1 f$, hence $y=f$. That finite gain distinguishes smoothing from cumulative integration. The zero reference is a drawing aid; $y_t$ is the sole output. It is not clipped.

### Initialization and missing observations

The first difference needs three actual prices. At index 51, differences 2 through 51 fill the first window. Until then the internal limiter and filter histories are zero, while the first 51 published values are `NaN`. The **52nd accepted sample** produces $y_{51}=c_1 f_{51}/2$ immediately, even on a flat series. This is availability, not evidence of settling.

A missing `NaN` returns `NaN` without shifting any history. Infinity is invalid. Reset clears the accepted count, price history, squared differences and recursive state. A stream with missing records therefore measures lags in accepted samples, not calendar intervals.

### Price scale and a sustained trend

Under $x'_t=ax_t+b$ with constant $a\ne0$, the differences become $ad_t$ and RMS becomes $|a|R_t$. The normalized input changes only by the sign of $a$. Odd symmetry of the limiter and linearity of the zero-initialized smoother give $y'_t=\operatorname{sgn}(a)y_t$ in exact arithmetic.

For a ramp $x_t=u+vt$ with nonzero slope, every full-window difference eventually equals $2v$. The divisor is then $2|v|$, so $y_t$ approaches $\operatorname{sgn}(v)\tanh(1)$ regardless of slope magnitude. Differencing removes a constant level, not a sustained trend.

![The lines rise past one at the onset of the ramp and settle below one as price continues to climb.](assets/s03.svg)

*Figure 5. After 128 samples at 100, price increases by 0.1 at each of 384 updates. Synthetic clocks throughout advance one minute per sample from midnight on 1 January 2025. Only the sampled values enter the calculation.* [Interactive chart](assets/s03.html)

The first changes enter a mostly quiet RMS window and drive the limiter close to one. The three outputs peak at 1.0403, 1.0250 and 1.0047, respectively 6, 12 and 18 samples after the first increase. All finish at 0.761594 to six decimals. The **limiter** stays inside ±1; the **oscillator** need not. [Appendix B](#appendix-b-filter-memory) explains the overshoot.

## Step response

Suppose price rises once and never changes again. Unlike a ramp, this produces just two positive differences. Let offset zero be index 128, the first sample at 110 after 128 at 100. The filter is already primed and at rest. The experiment continues through offset 255 without resetting.

![A step to a permanently higher price generates a brief positive excursion followed by a small negative lobe.](assets/s02.svg)

*Figure 6. Step from 100 to 110 at 02:08. The gap at the beginning of the oscillator pane is the unavailable startup interval.* [Interactive chart](assets/s02.html)

At offsets 0 and 1 the differences are both 10. Their squared sums are 100 and 200, giving normalized values $\sqrt{50}$ and 5. The limiter is nearly saturated twice. At offset 2 it returns to zero, although the two-input average still includes the preceding pulse. The last nonzero square leaves the RMS window at offset 51.

![The derivative and limiter stop after two samples, while the RMS and recursive output follow different decay paths.](assets/step-decomposition.svg)

*Figure 7. Step detail for $P=20$. The RMS remains at 2 through offset 49, falls to $\sqrt{2}$ at 50 and vanishes at 51. The smoother is already near zero by then.*

| $P$ | First output | Peak (offset) | Minimum (offset) | Within 2% from offset | Output at offset 51 |
|---:|---:|---:|---:|---:|---:|
| 10 | 0.12660 | 0.53750 (2) | −0.02321 (9) | 12 | −1.43 × 10⁻¹⁰ |
| 20 | 0.03952 | 0.28017 (4) | −0.01215 (18) | 23 | −0.00001025 |
| 30 | 0.01891 | 0.18897 (5) | −0.00816 (27) | 34 | +0.00029683 |

Every line responds on the changed sample. Since both the baseline and the limit are zero, the settling band is ±2% of each line’s own peak. The table gives the first offset after which **all** remaining samples through 255 stay inside that band. The negative lobe is filter motion: price never falls. Dividing by a final change of zero to calculate percentage overshoot would be meaningless.

## Frequency response

### Two linear stages

The difference removes a constant and also removes a sequence alternating every sample. The SuperSmoother passes a constant and weakens rapid changes. [Appendix A](#appendix-a-differencing-and-whitening) and [Appendix B](#appendix-b-filter-memory) derive these two responses.

![The difference peaks at a quarter cycle per sample; the smoother passes slow movements and rejects rapid ones.](assets/linear-components.svg)

*Figure 8. Magnitude of each linear stage in isolation, from zero to half a cycle per sample. The intervening RMS division and nonlinear limiter prevent their product from describing the complete oscillator.*

![Prices alternate by four points but every two-sample difference and every primed oscillator value is zero.](assets/s04.svg)

*Figure 9. Final 32 of 512 alternating prices, 98 and 102. The three output lines coincide at zero.* [Interactive chart](assets/s04.html)

This period-two input has the fastest possible alternation on a regular sample grid. Every price equals the one two observations earlier. The entire sequence looks like a constant to the difference stage. A flat oscillator alone cannot establish that price was quiet.

### Response to specified periodic inputs

In each trial the input is $x_t=100+A\cos(2\pi t/T)$, with initial phase zero. Here $T$ is the **input period**, distinct from the filter setting $P$. The first three trials use $A=2$. Each contains 1,280 samples; measurements use indices 640–1279, an integer number of cycles in each case. The charts show shorter excerpts for legibility. Compare the printed scales, not the apparent heights of separately scaled panes.

![The eight-sample wave is much weaker after smoothing with period 30 than with period 10.](assets/s05.svg)

*Figure 10. Period 8, final 64 samples. The default oscillator peaks two samples after price.* [Interactive chart](assets/s05.html)

![The three settings put the crest before or after the corresponding price maximum.](assets/s06.svg)

*Figure 11. Period 20, final 120 samples. The default crest follows the price maximum by one sample.* [Interactive chart](assets/s06.html)

![For the long swing the oscillator peaks before the crest of the input at every setting.](assets/s07.svg)

*Figure 12. Period 64, final 256 samples. The default maximum occurs 13 samples before the next price maximum.* [Interactive chart](assets/s07.html)

The fundamental is the part of the output oscillating at the input frequency. For a measured interval of $L$ samples, define

$$
C_y=\frac{2}{L}\sum_{t=t_0}^{t_0+L-1}(y_t-\bar y)e^{-2\pi i t/T}.
$$

The constant term cancels over whole cycles. The table gives **output amplitude** $|C_y|$, not gain, and phase $\arg(C_y/C_x)$ in degrees using the same projection on price. Positive phase means a lead. Peak offsets are measured separately from the sampled waveform, positive for a later peak.

| $T$ | $P=10$: amplitude / phase | $P=20$: amplitude / phase | $P=30$: amplitude / phase | Peak offsets for 10, 20, 30 |
|---:|---:|---:|---:|---:|
| 8 | 0.515 / −43.4° | 0.151 / −80.1° | 0.068 / −91.4° | +1, +2, +2 |
| 20 | 0.951 / +36.3° | 0.693 / −9.7° | 0.398 / −40.0° | −2, +1, +2 |
| 64 | 0.988 / +75.9° | 0.983 / +62.8° | 0.965 / +48.6° | −15, −13, −9 |

For $T=64$ and $P=20$, the phase lead corresponds to 11.16 samples, not the 13-sample crest lead. The output is no longer a pure cosine: the component at three times the input frequency has amplitude 0.0835. Harmonics reshape the crest, and the chart samples it only at integer times.

![The fundamental phase crosses zero at a different input period for each smoother setting.](assets/periodic-response.svg)

*Figure 13. Independent cosine trials of amplitude 2 at every integer period from 4 through 128. Each trial discards the smallest whole number of cycles covering at least 640 samples, then measures an equally long interval. Successive cycles agree within $10^{-13}$ in the measured interval.*

The closest sampled approaches to zero phase occur at periods **12, 22 and 32** for settings 10, 20 and 30 respectively. At the default, the measured phase at period 22 is −0.44°. At shorter periods the smoother’s delay can dominate; at longer periods the difference’s lead can dominate. Near alignment is possible without a universal zero-lag property.

### Changing amplitude and history

![Doubling the price amplitude from the outset reproduces the output waveforms in Figure 11.](assets/s08.svg)

*Figure 14. Period 20, amplitude 4, final 120 of 1,280 samples. Compare Figure 11, where amplitude is 2.* [Interactive chart](assets/s08.html)

The second price series equals twice the first minus 100. All corresponding finite outputs agree to within $10^{-13}$ for each setting. A change of amplitude partway through the series is different: the old history remains in the divisor.

![At the amplitude change the oscillator departs briefly from its repeating pattern before recovering.](assets/s09.svg)

*Figure 15. Period 20, amplitude 2 up to index 511 and 8 from index 512 (08:32). The chart shows indices 452–652 of 1,024.* [Interactive chart](assets/s09.html)

RMS rises from 0.8740 at index 511 to 1.0775 at 512. The first two differences across the change mix old and new amplitudes. At 563 the entire window consists of differences at the new scale and RMS is 3.4961. Against an unchanged amplitude-2 control, the default output differs most by 0.3993 at offset 3. The last difference exceeding 0.001 occurs at offset 54. The filter remembers the transition beyond the replacement of the RMS window.

### Two movements sharing a divisor

![The faster wave dominates the oscillator even though both input components have equal price amplitude.](assets/s10.svg)

*Figure 16. Two cosines of periods 8 and 64, each with amplitude 2 and zero phase, added about 100. Final 256 of 1,280 samples; projections use the final 640.* [Interactive chart](assets/s10.html)

For $P=20$, the eight-sample component changes little, from 0.1508 alone to 0.1492 in the mixture. The 64-sample component falls from 0.9833 to 0.0996. Its phase changes from +62.8° to +59.9°. The fast wave produces much larger two-sample changes and therefore supplies most of the energy in the common divisor. Smoothing it away later cannot restore the sensitivity lost earlier. Adding the two separate oscillator outputs would give a very different result.

## Interpretation and limitations

The sign summarizes recent filtered direction. A move toward zero indicates weakening in that measurement, whether caused by a smaller numerator, a larger divisor or the smoother’s own motion. The step experiment shows that even a change of sign need not imply a price reversal. The ramp shows why a sustained high reading need not imply exhaustion.

The choice of measurement matters. The forward Fisher transform emphasizes extremes of an already scaled input. The [SuperSmoother](../super-smoother/readme.md) alone can retain price units. Ehlers’ [Ultimate Oscillator](../ultimate-oscillator/readme.md) normalizes the difference between two filter outputs. ELOSC instead scales and limits a two-sample change **before** smoothing it.

An apparent lead on a regular wave is compatible with using only present and past observations. Confirmation of a local maximum requires a later decline. A strategy would need a precise confirmation rule, an execution time, costs and independent evaluation. The oscillator supplies none of these, nor a probability of reversion.

## References

[BibTeX](references.bib)

Ehlers, J. F. (2002, November). Using the Fisher transform. *Technical Analysis of Stocks & Commodities, 20*(11), 40–42. [Publisher record](https://store.traders.com/v2040usfistr.html)

Ehlers, J. F. (2004, May). The inverse Fisher transform. *Technical Analysis of Stocks & Commodities, 22*(5), 38–40, 42. [Publisher record](https://store.traders.com/v223infitrby.html)

Ehlers, J. F. (2021, May). A technical description of market data for traders. *Technical Analysis of Stocks & Commodities, 39*(5), 8–14. [Publisher record](https://store.traders.com/stcov398tede.html)

Ehlers, J. F. (2022, February). Inverse Fisher transform redux: An elegant oscillator. *Technical Analysis of Stocks & Commodities, 40*(2), 20–23. [Publisher record](https://store.traders.com/stcov402infi.html)

Technical Analysis, Inc. (2022, February). Traders’ tips. *Technical Analysis of Stocks & Commodities, 40*(2), 50–56. [Publisher record](https://store.traders.com/stcov405trti1.html)

## Appendix A. Differencing and whitening

Write $q=z^{-1}$ for a one-sample delay and $\omega$ for angular frequency in radians per sample. On a complex sinusoid a delay multiplies the input by $e^{-i\omega}$. The response of the [two-sample difference](#change-and-scale) is therefore

$$
D(z)=1-q^2,\qquad D(e^{i\omega})=2i\sin(\omega)e^{-i\omega}.
$$

The magnitude vanishes at zero and at $\pi$ and peaks at $\pi/2$. For small positive frequencies, the magnitude is approximately $2\omega$. If input power is proportional to $1/\omega^2$ over that region, multiplication by $4\sin^2\omega$ makes the result approximately flat. This conditional flattening is the whitening argument, not a claim of independent observations or a flat spectrum at all frequencies.

## Appendix B. Filter memory

Collecting the delayed outputs on the left of the [smoothing recurrence](#recursive-smoothing) gives

$$
H_{SS}(z)=\frac{(c_1/2)(1+q)}{1-c_2q-c_3q^2}.
$$

The numerator cancels exact alternation. The denominator factors as $(1-a_1e^{i\theta}q)(1-a_1e^{-i\theta}q)$. Both poles have radius $a_1<1$ in exact arithmetic. After the drive stops, a damped oscillation remains. Increasing $P$ brings the radius closer to one and slows the decay. A negative lobe means the impulse weights are not all positive, so the recurrence is not a convex average of bounded values. Figure 5 demonstrates the consequence.

## Appendix C. The limiter comparison

Ehlers (2022, Figure 2 and accompanying listing) used a separate six-term smoother for the hard and soft paths. For a sequence $u$ its output is

$$
\frac{u_t+2u_{t-1}+3u_{t-2}+3u_{t-3}+2u_{t-4}+u_{t-5}}{12}.
$$

The weights come from cascading three- and four-sample means: $(1+q+q^2)(1+q+q^2+q^3)/12$. Their symmetry places the center 2.5 samples back. Unlike the recursive smoother these weights are nonnegative and sum to one.

The soft path uses $u_t=\tanh(d_t/R_t)$ for positive RMS. The hard path clips **raw** $d_t$ to ±1 price unit. Changing the price unit changes that threshold’s meaning. The example varies normalization as well as limiter shape; [Figure 4](#soft-limiting) holds the input scale fixed. Neither comparison line is a second ELOSC output.

## Appendix D. Implementation and reproduction

### Which variant is plotted?

The [Go](../../../../go/indicators/johnehlers/elegantoscillator/elegantoscillator.go) and [TypeScript](../../../../ts/indicators/john-ehlers/elegant-oscillator/elegant-oscillator.ts) implementations use full-precision constants. The article and TradeStation use $1.414\times3.14159/P$ in the negative exponent and $1.414\times180/P$ **degrees** in the cosine. With identical startup, substituting these printed constants changes the default output by at most 0.00013561 on the [252-close fixture](../../../../py/indicators/john_ehlers/elegant_oscillator/test_testdata.py). This is a comparison calculation, not a public coefficient switch.

The original listing forces its first two chart outputs to zero and assumes access to chart history. It leaves division by an all-zero RMS unspecified. The library instead requires 50 actual differences and uses the neutral branch described above. The research prototype rejects missing prices, whereas the library skips `NaN` without advancing time. The MetaStock listing substitutes a normalized value of one at zero RMS, and the TradingView listing exposes the RMS length and supplies fallback history (Technical Analysis, Inc., 2022, MetaStock and TradingView sections). Matching the name and period alone does not reconcile these variants.

For numerical reproduction, sum the 50 squares newest first, use the exponential ratio and multiply the limiter sum by $c_1$ before dividing by two. At fixture index 51, $d=-1.685$, $R\approx3.014482210927774$ and $f\approx-0.507211553544146$. With $P=20$ the first output is $-0.0200440670989905$. Every 252-observation case has 51 missing and 201 finite values, including the fractional setting 20.5.

### Regenerating the evidence

From the repository root, with Go, Node.js, Python 3 and Playwright with Chromium available:

```sh
(cd go && go build ./cmd/istudy)
cd notes/indicators/john-ehlers/elegant-oscillator
bash assets/run.sh --svg
```

Omit `--svg` to rebuild the inputs, HTML, measurements and explanatory diagrams without launching Chromium. The [runner](assets/run.sh) uses [deterministic inputs](assets/inputs.py) and the ten numbered settings. The [independent calculation](assets/analysis.py) uses accurate batch sums and the hyperbolic tangent, checks the published chart samples and timestamps, and compares the twelve fixture settings 1, 2, 3, 5, 8, 10, 15, 20, 20.5, 30, 50 and 252 with absolute tolerance $10^{-13}$. It supplies the measurements for the [six explanatory diagrams](assets/figures.py).
