# Universal Oscillator (UNOSC)

John F. Ehlers’ Universal Oscillator measures the direction of smoothed price changes and their size relative to a recent peak. It averages the last two one-bar changes, smooths that average and divides it by a peak that can rise immediately but falls slowly. The result is one dimensionless line between −1 and +1. Each reading includes the current observation. Later observations do not revise it.

A reading of +1 means that positive filtered momentum has reached the current peak reference. A small move after a quiet interval can qualify; a larger move after a shock may not. The reading tells neither how many points price has gained nor when it will turn.

## History and development

Ehlers (2013, Equation 3-3 and Figure 5.9) described the [SuperSmoother](../super-smoother/readme.md) and a way to normalize swings of varying size. His Quotient Transform subsequently used both techniques, with a recursive high-pass filter before smoothing and a nonlinear transformation after normalization (Ehlers, 2014).

In *Whiter Is Brighter*, Ehlers (2015) started from a model in which slow price fluctuations have greater amplitude than fast ones. He proposed compensating for that imbalance before selecting the movements of interest. The Universal Oscillator uses a two-bar price difference instead of the earlier recursive high-pass filter and reports the normalized result directly. The January TradeStation listing reproduces this sequence; its alerts are separate from the measurement (Technical Analysis, Inc., 2015, TradeStation section).

The later [Elegant Oscillator](../elegant-oscillator/readme.md) also starts with a two-bar change. It scales changes by their root mean square, applies the inverse Fisher transform and **then** smooths them (Ehlers, 2022). In the Universal Oscillator, the peak detector acts **after** smoothing. It remembers the size of the movement that passed through the filter.

## Purpose and trading applications

### How persistent is the direction?

Read the sign first. A positive value means that the smoothed two-bar change is positive. To see whether the sign persists through brief pullbacks, compare the same observations at several band-edge periods, denoted by $B$.

![Three oscillator lines follow the same ANT closes; short reversals interrupt the faster line more often.](assets/s01.svg)

*Figure 1. ANT one-minute closing trades, December 11, 2026, 09:15–16:15 in the supplied local clock. Price above; dimensionless readings for B = 10, 20 and 50 below. Earlier records warm up all three calculations.* [Interactive chart](assets/s01.html)

Across these 421 observations, the lines changed sign 61, 33 and 18 times, respectively. A crossing here requires opposite signs on adjacent observations. From 13:07 through 13:57, the 20-bar line stayed positive while price rose from 117.6899 to 119.2087. That describes the balance of movement over the interval, not a sequence of uninterrupted price increases.

### Is a zero crossing the same as a moving-average crossing?

Ehlers (2015, Figure 4) compared the 50-bar oscillator with price relative to a 50-bar simple moving average (SMA). Both can identify a sustained rise, but the SMA compares **levels** and the oscillator filters **changes**.

![Price remains above its moving average through several crossings of the oscillator’s zero line.](assets/s11.svg)

*Figure 2. Same ANT interval. The upper pane adds a trailing 50-observation SMA in price units; the lower pane shows the oscillator at B = 50.* [Interactive chart](assets/s11.html)

At 10:46 the oscillator turned slightly negative (−0.0026) while price was 119.76, still above the SMA of 118.963. It turned positive at 10:48 and negative again at 10:49. Across the selection the price-minus-SMA series changed sign 34 times, and its sign disagreed with the oscillator on 64 observations. Neither series can stand in for the other in a crossing rule.

## Intuition

![Price feeds an average change, a smoother and a peak detector. Units cancel only in the final division.](assets/signal-chain.svg)

*Figure 3. Signal path for a price series sampled once per bar. The peak detector and the numerator use the same filtered change.*

**Price as position.** Imagine reading a distance marker at equal time intervals. The difference between the first and third readings divided by two gives average velocity over two intervals. A return to the starting point gives zero even if the intermediate excursion was large. The same cancellation occurs in prices; no physical law makes a market continue moving at that velocity.

![A steady rise survives averaging, a single jump contributes half its size and two opposite changes cancel.](assets/two-bar-difference.svg)

*Figure 4. Three price sequences and their signed rates in points per observation. The intermediate price cancels in each average.*

**Noise with memory.** A smoothing circuit retains part of each previous input. Feeding unrelated fluctuations into it produces a series in which neighboring readings resemble one another. Ehlers’ model uses an exponential moving average in place of the circuit. Differencing partly reverses the smoothing. Calling the result “white” describes a spectral aim, not a demonstration that market observations are independent.

**Automatic volume control.** A loud sound can raise a recorder’s peak reference in an instant. If the reference falls slowly, the next quiet sound initially registers as a small fraction of that peak. Here the filtered price change plays the role of the audio signal. As the reference falls, the same repeating movement can produce larger readings even when its amplitude has not increased. The [amplitude experiment](#what-happens-when-amplitude-falls) isolates this effect.

## Parameters

The single mathematical control, `bandEdge` ($B$), is the SuperSmoother’s critical period in accepted observations. The library accepts finite real values of at least 2, including fractional settings such as 20.5. The default is 20. A smaller value admits more rapid variation; a larger one suppresses more of it and changes the timing of turns. The transition is gradual. $B$ is neither the length of a moving window nor a count of observations required before publication.

The fixed peak decay is 0.991 per accepted observation. The one-time initial peak is $10^{-7}$ in the units of the filtered change. Neither is rescaled when $B$ changes. A bar defaults to its close, a trade to its price and a quote to its midpoint. The calculation requires no volume. On irregularly spaced data an observation is not a fixed amount of elapsed time.

![The 150- and 200-bar settings hold their signs through swings that reverse the 50-bar line.](assets/s10.svg)

*Figure 5. ANT selection from Figure 1, B = 50, 150 and 200. Each line has its own peak history.* [Interactive chart](assets/s10.html)

Ehlers (2015) used 20 for shorter movements and 50 for a trend illustration, and discussed 150–200 for longer trends. In Figure 5 the crossing counts fell from 18 to 6 to 4. Yet the counts of readings within 0.05 of either bound **rose** from 65 to 159 to 213. A smoother line need not occupy a narrower range. The 0.95 magnitude threshold is a descriptive choice, not a trading parameter.

## Mathematical formulation

Let $p_t$ be the current price, numbering accepted observations from 1. All delays below count observations, not calendar intervals.

### From a market model to two differences

Ehlers (2015, “The Market Model”) generated a synthetic series from random inputs $r_t$ between 0 and 100:

$$
s_1=50,\qquad s_t=0.004r_t+0.996s_{t-1}.
$$

Solving for the input gives $r_t=(s_t-0.996s_{t-1})/0.004$. Replacing 0.996 by 1 and dropping the scale factor suggests taking a one-bar difference of observed prices. This is an approximation, not the exact inverse. Neither model coefficient enters the oscillator.

A one-bar difference doubles the amplitude of a strictly alternating sequence. Averaging adjacent differences removes that effect:

$$
w_t=\frac{(p_t-p_{t-1})+(p_{t-1}-p_{t-2})}{2}
    =\frac{p_t-p_{t-2}}{2}.
$$

The gain on slow cycles is approximately proportional to frequency. Whether that flattens the spectrum depends on the spectrum of the input. [Appendix A](#appendix-a-what-whitening-requires) distinguishes amplitude from power.

### SuperSmoother

Compute the angle $\beta$ in radians and the decay radius $a$ once for a given $B$. The two-pole recurrence uses the current and previous differences, followed by feedback from two prior outputs (Ehlers, 2013, Equation 3-3):

$$
\begin{aligned}
\beta &= \sqrt{2}\pi/B, & a &= e^{-\beta},\\
c_2 &= 2a\cos\beta, & c_3 &= -a^2,\\
c_1 &= 1-c_2-c_3,\\
F_t &= c_1\frac{w_t+w_{t-1}}{2}+c_2 F_{t-1}+c_3 F_{t-2}.
\end{aligned}
$$

The second average is intentional. It suppresses alternating changes at the smoother input. The coefficient $c_3$ is already negative. For a constant input $w$, substitution of $F_t=F_{t-1}=F_{t-2}=w$ satisfies the recurrence because the three coefficients sum to one. A steady price slope therefore survives smoothing.

### Automatic gain control

Let $P_t$ denote the peak reference, $d=0.991$ its decay factor and $U_t$ the Universal Oscillator. Set $U_0=0$. Decay the previous reference **before** comparing it with the current magnitude:

$$
P_1=10^{-7},\qquad P_t=\max(dP_{t-1},|F_t|)\quad(t\ge2).
$$

$$
U_t=\begin{cases}
F_t/P_t,&P_t\ne0,\\
U_{t-1},&P_t=0.
\end{cases}
$$

Since $P_t\ge |F_t|$, division bounds the result without clipping. If the previous peak is 1 and the next filtered change is 0.995, it beats the decayed reference of 0.991. The new ratio is +1 even though the change is smaller than the old peak. A zero reference retains the previous result; with the positive seed this branch is unnecessary in exact arithmetic.

Between resets the reference falls geometrically. Its half-life is $\ln(0.5)/\ln(0.991)\approx76.67$ observations, independent of $B$. [Appendix C](#appendix-c-envelope-memory-and-scaling) derives the decay choice and the limits of scale invariance.

### Startup and worked example

Store the first two prices with $w_1=w_2=0$. Compute and retain $w_3$, but force $F_1=F_2=F_3=0$. Seed the peak on the first observation and decay it on the second and third. The library hides all three results. The first visible value uses $F_4=c_1(w_4+w_3)/2$, regardless of $B$.

At $B=20$, the coefficients are approximately 0.07903632, 1.56224420 and −0.64128052. The first six closes in the library’s reference series give the following values; rounding is for display only.

| Observation | Price | Average change | Filtered change | Peak | Published result |
|---:|---:|---:|---:|---:|---:|
| 1 | 91.500 | 0 | 0 | 0.0000001 | — |
| 2 | 94.815 | 0 | 0 | 0.0000000991 | — |
| 3 | 94.375 | 1.4375 | 0 | 0.0000000982081 | — |
| 4 | 95.095 | 0.1400 | 0.062340 | 0.062340 | 1 |
| 5 | 93.780 | −0.2975 | 0.091166 | 0.091166 | 1 |
| 6 | 94.625 | −0.2350 | 0.081403 | 0.090346 | 0.901017 |

On observation 5 the average change is already negative, but the filter still sets a positive peak. On observation 6 the reference declines to $0.991\times0.091166\approx0.090346$. The positive quotient measures the residual filtered movement, not the sign of the newest difference.

A missing sample (`NaN`) returns a missing result without advancing the count, shifting history or decaying the peak. The next accepted sample follows the last accepted one. Infinite input and nonfinite intermediate arithmetic are invalid; the update does not commit partial state. Reset clears history and restarts the three-observation startup. A constant series from reset publishes zeros from observation 4 onward.

## Step response

### A single jump

Hold price at 100 for 128 samples, then at 110 for 256 samples without resetting the indicator. In this and subsequent experiments, sample indices start at zero. The first changed sample, index 128, defines offset 0. The synthetic clock advances one minute per sample and serves only as a label.

![All settings immediately reach the upper bound, then decline and briefly turn negative while price stays at 110.](assets/s02.svg)

*Figure 6. Scalar step at 02:08. Price above and oscillator units below, B = 10, 20 and 50. Segments connect discrete observations.* [Interactive chart](assets/s02.html)

The first two differences after the jump are both 5. Every subsequent difference is zero. The smoother averages consecutive differences, so its forcing term before multiplication by $c_1$ is 2.5, 5, 2.5, then zero. The remaining motion comes from the filter’s own feedback.

![The two difference pulses create a rounded filtered peak. The envelope follows the rise but not the fall, flattening the top of the ratio.](assets/step-decomposition.svg)

*Figure 7. First 41 post-step observations and five preceding observations at B = 20. The peak and filtered change share the same units. The lower trace is their ratio.*

At $B=20$ the first filtered value is only $2.5c_1\approx0.19759$, but it already exceeds the decayed seed. The ratio reaches +1 at offset 0 and stays there while the filtered signal rises to about 1.401. The normalized peak conceals that increase.

| B | Consecutive +1 readings from offset 0 | First negative offset | Minimum (offset) | Within ±0.02 thereafter |
|---:|---:|---:|---:|---:|
| 10 | 3 | 8 | −0.0460 (9) | 12 |
| 20 | 5 | 15 | −0.0492 (18) | 24 |
| 50 | 10 | 36 | −0.0596 (45) | 60 |

The last column is the earliest offset that meets the band through offset 255. For these settings the filter’s oscillations decay faster than the peak reference, so the limiting ratio is zero, as it was before the step. Percentage overshoot relative to a change in the final reading would divide by zero. The brief negative excursion is especially revealing: price never fell. The gap example in Ehlers (2015, Figure 5) does not imply that the oscillator removes gaps.

### Continued movement and alternating movement

![A constant upward slope holds the oscillator near +1; the return to a flat price produces a short negative excursion.](assets/s08.svg)

*Figure 8. Scalar input at 100 for 128 observations, then 128 increments of 0.125 and 128 unchanged observations at 116. B = 10, 20 and 50.* [Interactive chart](assets/s08.html)

On a ramp $p_t=q+mt$, subtraction gives $w_t=m$. At the last rising observation, all three filtered changes are within 0.000001 of 0.125 and all three ratios equal +1. A constant rate of ascent can therefore give the same reading as the first observation after a jump. Only their subsequent paths distinguish them.

![Alternating prices leave all three oscillator lines coincident at zero.](assets/s09.svg)

*Figure 9. Final 32 of 128 observations alternating between 98 and 102, B = 10, 20 and 50. The three output traces coincide.* [Interactive chart](assets/s09.html)

Each price in Figure 9 matches the price two observations earlier. Every published value is exactly zero, as it would be for an unchanged price. Zero measures the absence of a net filtered change here, not an absence of volatility.

## Frequency response

### What reaches the peak detector?

The first two stages are linear once the startup overrides end. Write $f$ for cycles per observation, $\omega=2\pi f$ for radians per observation and $z^{-1}$ for one sample of delay. The difference has response

$$
H_W(e^{i\omega})=\frac{1-e^{-2i\omega}}{2}=i e^{-i\omega}\sin\omega.
$$

Its gain $|\sin\omega|$ is zero at a constant level and at the fastest representable oscillation (the Nyquist frequency, 0.5 cycles per sample). The maximum is one at a four-sample cycle. The SuperSmoother then attenuates shorter cycles, moving the strongest response of the combined filter toward longer periods.

![The differencer peaks at a four-sample period. Larger band edges shift and reduce the combined peak.](assets/linear-response.svg)

*Figure 10. Absolute amplitude gain for the difference alone and for the cascade before normalization, B = 10, 20 and 50. The two panels use different vertical scales. [Appendix B](#appendix-b-linear-response-and-delay) derives the curves.*

### What appears on the chart?

The peak reference depends on the input, so no single transfer function describes the complete oscillator. Instead, supply one cosine at a time:

$$
p_n=100+A\cos(2\pi n/T),\qquad n=0,\ldots,2047.
$$

Use amplitude $A=2$ and period $T$ in observations. Discard the first 1,024 samples for measurement and keep complete cycles aligned to the starting phase. Figures 11–13 show shorter excerpts for legibility.

![Despite different timing, each setting reaches both bounds on the short cycle.](assets/s03.svg)

*Figure 11. Period 8, final 64 observations. The oscillator at B = 50 trails the price cycle more than at B = 10.* [Interactive chart](assets/s03.html)

![The short setting leads the 20-sample price cycle while the long setting lags.](assets/s04.svg)

*Figure 12. Period 20, final 100 observations. The default band edge equals the input period.* [Interactive chart](assets/s04.html)

![All three oscillator lines turn before the corresponding price extremes of the slow cosine.](assets/s05.svg)

*Figure 13. Period 64, final 256 observations. A phase lead on this repeating signal does not imply knowledge of future observations.* [Interactive chart](assets/s05.html)

The fundamental is the sinusoidal component at the input frequency. The table compares its amplitude in $F$ (points per observation) with its amplitude in $U$ (dimensionless). Positive phase indicates a lead relative to the price cosine. The residual percentage is the root mean square of the fitting error divided by the root mean square of the fitted fundamental, multiplied by 100. Occupancy counts observations at or beyond ±0.95 as a percentage of the measured interval.

| T | B | Filtered amplitude | Output amplitude | Phase | Residual | Occupancy |
|---:|---:|---:|---:|---:|---:|---:|
| 8 | 10 | 0.7416 | 1.0097 | −43.3° | 1.02% | 25% |
| 8 | 20 | 0.2174 | 1.0258 | −79.9° | 1.07% | 25% |
| 8 | 50 | 0.0352 | 1.0237 | −99.9° | 0.93% | 25% |
| 20 | 10 | 0.5971 | 1.0312 | +37.0° | 2.29% | 30% |
| 20 | 20 | 0.4352 | 1.0370 | −9.0° | 2.56% | 30% |
| 20 | 50 | 0.0972 | 1.0341 | −64.6° | 2.39% | 20% |
| 64 | 10 | 0.1959 | 1.0772 | +75.8° | 6.52% | 34.38% |
| 64 | 20 | 0.1950 | 1.0769 | +62.7° | 6.49% | 34.38% |
| 64 | 50 | 0.1673 | 1.0769 | +18.3° | 6.49% | 37.5% |

At period 8, changing $B$ from 10 to 50 reduces the filtered amplitude by a factor of about 21. Yet the published peak-to-peak range is 2 in **all nine** runs. Each isolated cycle sets its own reference. A fitted fundamental can exceed one in amplitude because the remaining components reshape its peaks; the actual samples never exceed the bounds.

![Fundamental amplitudes nearly coincide at long periods, while phase depends strongly on band edge and residual distortion increases.](assets/periodic-response.svg)

*Figure 14. Separate runs for every integer period from 4 through 128, A = 2. Each run warms up for at least 1,024 samples and measures an equal number of samples in whole cycles. These are measured responses, not linear gains.*

Longer half-cycles allow more decay between peaks. The changing denominator reshapes the oscillation even when the numerator is sinusoidal. At short periods, the sampling grid may miss one extremum: at $T=5$, $B=20$ the observed range is only 1.832. The two-unit range in the table is not universal.

### What happens when amplitude falls?

First double the amplitude of the entire 20-sample cosine, keeping its center at 100. Positive scaling should cancel once the signal determines both numerator and denominator.

![The larger price oscillation produces the same normalized traces as the smaller one.](assets/s06.svg)

*Figure 15. Period 20, amplitude 4 throughout, final 100 observations. Compare Figure 12, amplitude 2.* [Interactive chart](assets/s06.html)

At $B=20$ the filtered amplitude doubles from 0.4352 to 0.8704. After warmup, the largest pointwise change in the ratio across all three settings is below $5\times10^{-15}$. Now reduce the amplitude **within** a run, preserving the old peak.

![After the price amplitude falls, the oscillator initially shrinks and then expands again despite the unchanged smaller price cycle.](assets/s07.svg)

*Figure 16. Period 20, amplitude 4 through index 1023 and 1 from index 1024 (17:04), with no reset. Indices 960–1280 of 2,048 are shown.* [Interactive chart](assets/s07.html)

![The envelope falls while the filtered signal settles to a smaller amplitude. The ratio regains its full range as the envelope approaches the new peaks.](assets/agc-envelope.svg)

*Figure 17. Internal stages of Figure 16 at B = 20. Offset 0 marks the change in amplitude, not a restart of the cosine.*

At offsets 40–59 the largest absolute reading at $B=20$ is only 0.4301. The next contact with either bound occurs at offset 156. The corresponding offsets for $B=10$ and 50 are 153 and 159 **after the initial transition**. At $B=50$ there is also a +1 reading at offset 0 itself: the slower filter still carries the earlier movement. The old peak takes roughly $\ln(1/4)/\ln(0.991)\approx153.3$ samples to fall to one quarter without resets. Filter memory and the timing of sampled crests explain why the observed contacts need not fall exactly there.

### Two simultaneous cycles

![The fast oscillation dominates the short setting and the slow oscillation dominates the long setting.](assets/s12.svg)

*Figure 18. Two zero-phase cosines of periods 8 and 64, each of amplitude 2, added to 100. Final 256 of 2,048 observations; measurements use the final 1,024.* [Interactive chart](assets/s12.html)

At $B=10$, the measured amplitudes in the output at periods 8 and 64 are 0.867 and 0.220. At $B=20$ they are 0.593 and 0.523. At $B=50$ they are 0.187 and 0.938. Unlike the separate experiments, both movements now compete for **one** peak reference. Adding two independently normalized outputs would miss this change in relative prominence.

## Interpretation and limitations

The sign answers a directional question; distance from zero answers a question about scale **relative to the current envelope**. A near-zero reading after a shock can reflect a large denominator. A sustained +1 can represent a steady rise rather than an impending reversal. Inspect the price path and its recent range before comparing two equal readings.

The choice of differencer matters. The two-pole high-pass stage of a Roofing filter has two zeros at zero frequency and eventually removes a ramp. The Universal Oscillator retains its slope. The Even Better Sinewave uses a recursive one-pole high-pass stage and three-sample power normalization instead of the decaying peak (Ehlers, 2013, Chapters 7 and 12). Similar-looking bounded lines can retain very different histories.

The oscillator neither detects sessions nor distinguishes a gap from a continuous move of the same sampled size. Its timing varies with cycle length. The ANT example describes one selected interval, not the results of an executable strategy. Assessing a crossing rule would require fixed execution assumptions, costs and independent observations. The oscillator alone measures neither reversal probability nor expected return.

## References

[BibTeX](references.bib)

Ehlers, J. F. (2013). *[Cycle analytics for traders: Advanced technical trading concepts](https://www.wiley.com/en-us/cycle-analytics-for-traders-advanced-technical-trading-concepts-downloadable-software-p-9781118728604)*. John Wiley & Sons.

Ehlers, J. F. (2014, August). The quotient transform. *Technical Analysis of Stocks & Commodities, 32*(8), 26–29.

Ehlers, J. F. (2015, January). [Whiter is brighter](https://store.traders.com/stcov331whis.html). *Technical Analysis of Stocks & Commodities, 33*(1), 16–22.

Ehlers, J. F. (2022, February). [Inverse Fisher transform redux: An elegant oscillator](https://store.traders.com/stcov402infi.html). *Technical Analysis of Stocks & Commodities, 40*(2), 20–23.

Technical Analysis, Inc. (2015, January). [Traders’ tips](https://technical.traders.com/traderstips/articles/whiter-is-brighter-0000006598/). *Technical Analysis of Stocks & Commodities, 33*(1), 54–60.

## Appendix A: What whitening requires

For the [two-bar difference](#from-a-market-model-to-two-differences), the gain near zero frequency is $|\sin(2\pi f)|\approx2\pi f$. Power scales as the square of amplitude gain. If the price power spectral density is $S_p(f)=C f^{-\alpha}$ over some low-frequency band, then

$$
S_w(f)=\sin^2(2\pi f)S_p(f)\approx4\pi^2 C f^{2-\alpha}.
$$

![On doubling the period, only the input with four times the power gives equal output power in the low-frequency approximation.](assets/spectral-whitening.svg)

*Figure 19. Ratios at half the frequency relative to the original frequency. Input amplitude density is the square root of power density. The last column refers only to the differencer.*

Pink noise in the power-density convention has $\alpha=1$, so doubling the period multiplies amplitude density by $\sqrt{2}$, not 2. The amplitude doubling described by Ehlers (2015) corresponds to $\alpha=2$, the Brownian slope, for which the approximation gives flat output power. This distinction is also apparent from the change of two in the spectral exponent under differentiation (Ehlers, 2013, Chapter 6).

The synthetic moving average itself has gain $0.004/|1-0.996e^{-i\omega}|$. Its denominator squared is $0.004^2+2(0.996)(1-\cos\omega)$. Where the second term dominates and $\omega$ is small, amplitude varies roughly as $1/\omega$; at zero frequency the gain is one. The model does not produce an exact power law at all frequencies. Neither smoothing nor the subsequent normalization preserves a flat spectrum in general.

## Appendix B: Linear response and delay

For the settled recurrence, replacing each lag by a power of $z^{-1}$ and collecting output terms gives

$$
H_{SS}(z)=\frac{c_1(1+z^{-1})}{2(1-c_2z^{-1}-c_3z^{-2})}.
$$

Multiply by $(1-z^{-2})/2$ and factor the difference of squares to obtain the response in [Figure 10](#what-reaches-the-peak-detector):

$$
H_{\mathrm{linear}}(z)=\frac{c_1(1-z^{-1})(1+z^{-1})^2}{4(1-c_2z^{-1}-c_3z^{-2})}.
$$

There is one zero at $z=1$ and a double zero at $z=-1$. The poles $ae^{\pm i\beta}$ lie inside the unit circle since $0<a<1$. After the step forcing ends, the filtered response is a damped sinusoid with magnitude bounded by a constant times $a^k$ at offset $k$. The peak can fall no faster than $d^k$. Thus $a<d$ suffices for the ratio to approach zero, as it does for all three step settings. This argument does not establish the same result for arbitrarily long band edges.

The [periodic measurements](#what-appears-on-the-chart) use the complex coefficient of a series $y_n$ over $N$ samples spanning whole cycles:

$$
C_T=\frac{2}{N}\sum_{n=0}^{N-1}y_n e^{-2\pi i n/T}.
$$

The fitted component is $\operatorname{Re}(C_T e^{2\pi i n/T})$. Its amplitude is $|C_T|$ and its phase relative to the zero-phase input is $\arg C_T$. A phase of −9° at period 20 corresponds to half a sample of delay at that frequency. It is not the group delay, which depends on the derivative of continuous phase with respect to angular frequency. Neither quantity describes all price turns. No phase is assigned at a null.

## Appendix C: Envelope memory and scaling

Repeated substitution into the [peak recurrence](#automatic-gain-control) gives, for $t\ge2$,

$$
P_t=\max\left(d^{t-1}P_1,\ \max_{2\le j\le t}d^{t-j}|F_j|\right).
$$

Every previous peak competes with a geometrically reduced weight. There is no fixed expiry date. Adding a constant to all prices cancels in the difference. Multiplying all deviations by a positive factor multiplies every filtered magnitude by that factor, but leaves the initial seed unchanged. The factor cancels in the ratio once a signal term dominates in both runs. A tiny first movement may still be divided by the decaying seed: it is not a permanent lower bound.

Ehlers (2013, Figure 5.9 and accompanying derivation) compared decay over half-cycles of 10 and 48 observations. Allowing a 1.5 dB decline gives

$$
20\log_{10}(d^{24}/d^5)=-1.5,\qquad d^{19}=10^{-0.075},\qquad d\approx0.990952.
$$

The supplied chapter transcription prints −0.75 in the intermediate exponent; dividing −1.5 by 20 gives −0.075, consistent with the stated ratio of about 0.841. The algorithm uses the chosen constant **0.991**, not the unrounded design value.

## Appendix D: Implementation and reproduction

The charts use the library’s `universalOscillator` factory and its single output, `unosc(20)` at the default. The [Go implementation](../../../../go/indicators/johnehlers/universaloscillator/universaloscillator.go) and [TypeScript implementation](../../../../ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts) use full-precision $\sqrt{2}$ and $\pi$ rather than the printed 1.414 and 3.14159. The original listing plots the three startup zeros; the library marks them unavailable. The difference at observation 3 must still be retained for observation 4.

On the [252 reference closes](../../../../py/indicators/john_ehlers/universal_oscillator/test_testdata.py), using the printed constants instead changes the default output by as much as 0.00023804. The reconstruction checks all twelve reference settings from 2 through 252, including 20.5, with an absolute tolerance of $10^{-13}$ and identical missing positions.

The TradeStation listing checks for a positive period, whereas the library requires at least 2. The January eSignal listing uses a one-sample lag and passes a degree-valued argument to a radian cosine (Technical Analysis, Inc., 2015, TradeStation and eSignal sections). The MetaStock listing in the supplied January code collection compares against the previous peak before decay. Comparing 0.995 to an undecayed peak of 1 and then dividing by 0.991 would exceed the intended bound.

The market charts read [ANT trades](../../shared/data/ant.csv) with the [shared settings](../../shared/data/ant-settings.json). They calculate through earlier rows, retain the last 2,048 and initially display the stated local interval. No session reset or extra price adjustment is applied. All synthetic series are deterministic scalars. [Input generation](assets/inputs.py) writes the nine CSVs and twelve study definitions. The [runner](assets/run.sh) uses the shared study viewer; the HTML files contain their data and can be opened offline.

From the repository root, with Go, Node.js, Python 3 and a Node-resolvable Playwright installation with Chromium:

```sh
export ISTUDY="$(mktemp -d)/istudy"
(cd go && go build -o "$ISTUDY" ./cmd/istudy)
cd notes/indicators/john-ehlers/universal-oscillator
python3 -B assets/inputs.py
bash assets/run.sh --svg
python3 -B assets/analysis.py
python3 -B assets/figures.py
```

Omit `--svg` to rebuild only the interactive charts without Chromium. [Analysis](assets/analysis.py) compares the embedded input values, timestamps, missing positions and oscillator values with a separate reconstruction. It checks the moving average against direct window sums, projects the settled tones and tests convergence against the preceding cycle. [Figure generation](assets/figures.py) draws the seven explanatory diagrams from the same equations and stimuli.
