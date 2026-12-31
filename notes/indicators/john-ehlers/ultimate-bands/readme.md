# Ultimate Bands (ULB)

Ultimate Bands measure how far a price series has been straying from its [Ultimate Smoother](../ultimate-smoother/readme.md). The center follows the smoother. The upper and lower boundaries sit an equal distance above and below it, normally a multiple of the root mean square (RMS) of recent tracking errors. All four quantities have the units of the input.

Each price is compared with **its own center at the time**, not with today's center. A price that advances by the same amount at every observation can therefore trace a rising line with no band width at all. A single abrupt change can leave wide bands after price has stopped moving.

## History and development

Ehlers (2024b) introduced the Ultimate Smoother in April 2024 as a way to reduce the delay introduced by smoothing. Instead of averaging the input directly, the filter subtracts an estimate of its rapidly changing component. In May, Ehlers (2024a) applied this construction to two price envelopes. The distinction between them lies in what sets their width.

- **Ultimate Channel** smooths true range, which includes the current high and low and gaps from the previous close. Its range filter can have a different period from its center.
- **Ultimate Bands** use a single series. The center is recursive, but the width uses an equally weighted window of squared deviations. One length controls both.

The May discussion compares Ultimate Bands with Bollinger Bands. The difference goes beyond replacing the moving average in the middle. Conventional Bollinger Bands measure the dispersion of a window of prices about their common mean. Ehlers' second code listing instead pairs each close with its historical smoother value and sums the squared differences. There is no second Ultimate Smoother acting on those squares (Ehlers, n.d.-a, Code Listings 1–2). That listing defines the variant here. [Appendix C](#appendix-c-versions-and-reproduction) distinguishes two platform implementations.

## Purpose and trading applications

The center answers a question about direction: is the estimated level rising or falling? The boundary answers a different question: is the current departure from that level large compared with the departures recorded recently? Ehlers (n.d.-a, “Use and Application”) proposed following the direction of the center and using a breach on the opposite side as an exit. A close outside the envelope establishes a displacement, not the duration of the move.

![ANT price falls sharply after 09:30. The center turns upward while the tracking-error scale is still increasing.](assets/s01.svg)

*Figure 1. ANT one-minute trade prices, December 11, 2026, 09:15–16:15 on the supplied local clock. The green center and dashed boundaries use length 20 and multiplier 1. The lower pane shows residual RMS in price units. Gray bars show volume, which the calculation ignores.* [Interactive chart](assets/s01.html)

Two downward crossings in Figure 1 started with a rising center. [Figure 4](#multiplier-and-containment) shows the same observations at a larger scale.

| Local time | Price | Center | Lower boundary | What followed |
|---|---:|---:|---:|---|
| 13:47 | 119.1900 | 119.3305 | 119.2274 | Price returned inside at 13:48 at 119.3900. |
| 13:54 | 119.6609 | 119.8061 | 119.7141 | Five consecutive observations closed below the lower band, ending at 119.2000 at 13:58. |

Both preceding closes were inside. The first breach lasted one observation; the second persisted even as the lower boundary fell. At 13:59 price returned inside at 119.3213, still well below the price at the second crossing. Reentry can result from movement of the boundary as well as recovery of the price.

These are comparisons of completed observations with boundaries calculated **including** those observations. A boundary known before the next close would be the preceding boundary, a different test. Neither comparison establishes an executable stop price. Assessing an exit rule would require a position definition, execution timing, costs and independent observations.

## Intuition

An RMS meter connected to the difference between a moving target and a tracking device measures how far the device misses. Errors in opposite directions both contribute because the meter squares them. A large miss counts heavily, then ceases to contribute directly when it leaves the measurement window. The meter cannot tell which way the target moved from the error magnitude alone.

![On a four-point ramp the four historical centers coincide with prices, but measuring from the final center creates three nonzero distances.](assets/residual-window.svg)

*Figure 2. Four prices rising by one unit per sample. With exact tracking and a fresh start the left-hand RMS is zero. Replacing the four historical centers with the last center gives 1.871. The right-hand calculation illustrates the change of reference; it is not a Bollinger Bands calculation.*

In Ultimate Bands, the tracking device is itself calculated from price. Changing its period changes the errors presented to the meter. A wide envelope can reflect poor tracking of a turn, persistent short-period movement or one old shock. The width alone cannot distinguish them.

## Parameters

| Control | Domain and units | Default | Effect |
|---|---|---|---|
| `length` $N$ | Integer ≥ 1, samples | 20 | Sets the critical period of the center and the number of squared errors in the window. |
| `numStandardDeviations` $m$ | Finite real ≥ 0, dimensionless | 1 | Multiplies the scale to obtain the distance to each boundary. Does not change the center or scale. |
| Input | One scalar per observation | Bar close, quote midpoint or trade price | The chosen component supplies both the center and the error. No volume or high–low range is required. |

The defaults reproduce the published example (Ehlers, n.d.-a, Figure 2). Lengths 10 and 40 and the alternative multipliers below are comparisons, not recommendations. A sample is an accepted observation, not necessarily a fixed interval of clock time.

### Changing the shared length

![The three centers track the morning turn differently, while the 40-sample RMS peaks later than the shorter two.](assets/s03.svg)

*Figure 3. Same 421 ANT observations as Figure 1. Centers above and RMS below for 10 (short dashes), 20 (solid) and 40 (long dashes) samples. The multiplier is 1. The synthetic comparisons use the same line styles.* [Interactive chart](assets/s03.html)

| Length | Mean RMS | Maximum RMS | Local time of maximum |
|---:|---:|---:|---|
| 10 | 0.1723 | 0.6705 | 09:39 |
| 20 | 0.2558 | 0.8323 | 09:49 |
| 40 | 0.3542 | 0.9938 | 10:06 |

The longer settings produced larger average widths in this interval. The difference cannot be attributed to averaging more squares alone: each setting also produced a different center. The isolated shock in Figure 7 reverses the ordering of peak widths.

### Multiplier and containment

![At 13:47 and 13:54 price passes the one-RMS lower boundary but remains above the two-RMS boundary.](assets/s04.svg)

*Figure 4. ANT, 13:40–14:05, from the same calculation window. The three pairs lie 0.5 (short dashes), 1 (solid) and 2 (long dashes) RMS units from one 20-sample center. The lower pane is common to all three.* [Interactive chart](assets/s04.html)

At 13:54 the distance below the center was 0.1452, or about 1.58 times the RMS of 0.0920. This close was outside the first two envelopes and inside the third. Across the full **09:15–16:15** selection, 260, 135 and 25 of 421 observations respectively lay strictly outside. These counts measure occupancy, not the number of separate crossings. Widening a fixed envelope can only remove outside observations; the counts do not estimate future coverage.

## Mathematical formulation

Let $t$ count accepted samples from zero, $x_t$ denote the selected price, and $M_t$ the center. Each update produces one center, then one error, then, if a full window is available, a scale and a pair of boundaries.

![The current center feeds both the subtraction and the boundaries. The error squares alone pass through a finite window.](assets/bands-construction.svg)

*Figure 5. The same length sets two kinds of memory. The smoother depends recursively on prior outputs. The sum contains exactly the most recent N error squares.*

### Center and seed

Write the angle in radians and define the decay factor and three coefficients:

$$
\begin{aligned}
\theta &= \sqrt{2}\,\pi/N, & a &= \exp(-\theta),\\
c_2 &= 2a\cos\theta, & c_3 &= -a^2,\\
c_1 &= (1+c_2-c_3)/4.
\end{aligned}
$$

For $t=0,1,2$, set $M_t=x_t$. Store the input and output histories even on these pass-through samples. From $t=3$ onward use

$$
\begin{aligned}
M_t={}&(1-c_1)x_t+(2c_1-c_2)x_{t-1}-(c_1+c_3)x_{t-2}\\
     &+c_2M_{t-1}+c_3M_{t-2}.
\end{aligned}
$$

The last two terms feed past **centers** back into the calculation. The preceding three terms use raw prices. This is the combined form of the subtraction described in [Appendix A](#appendix-a-the-residual-and-a-periodic-input). The implementation uses full-precision constants in place of the printed 1.414 and 3.14159 and converts the degree-based cosine to radians (Ehlers, n.d.-b, Code Listing 5).

### Scale and boundaries

Record the error $e_t=x_t-M_t$ before advancing to the next input. At $t\ge N-1$, sum the newest square and the preceding $N-1$ squares:

$$
Q_t=\sum_{k=0}^{N-1}e_{t-k}^2,\qquad
\sigma_t=\begin{cases}
\sqrt{Q_t/N}, & Q_t>0,\\
\sigma_{t-1}, & Q_t=0.
\end{cases}
$$

The stored scale starts at zero. The conditional assignment in the EasyLanguage listing matters: an exactly zero sum **retains** the last scale, even if that scale was positive (Ehlers, n.d.-a, Code Listing 2). A tiny positive sum instead produces a new, tiny scale. With an all-zero first window the scale is zero. The square root restores price units after averaging squared price differences.

The half-width is $w_t=m\sigma_t$. Upper and lower boundaries and total width are

$$
U_t=M_t+w_t,\qquad L_t=M_t-w_t,\qquad U_t-L_t=2m\sigma_t.
$$

The label `standardDeviation` refers to $\sigma_t$, not to $w_t$. No residual mean is subtracted and no sample-size correction is applied. [Appendix B](#appendix-b-dispersion-and-the-crossing-bound) shows the difference and derives a limit on crossings.

### Availability and exceptional inputs

The center is available immediately. The first three errors are genuine zeros and count toward the window. Before sample $N-1$, the scale and both boundaries are unavailable, not zero. For $N=20$ the first complete result is at index 19. Even $m=0$ requires this history, after which both boundaries equal the center. For $N=1$ the first output is already complete; a one-sample window is an algebraic edge case, not a resolvable one-sample cycle.

A missing value (`NaN`) returns unavailable outputs without advancing either history. Infinite inputs and arithmetic overflow are errors. Reset clears the histories and stored scale. Appending samples does not revise earlier results, but starting the calculation with different prehistory can change them.

## Step response

Consider 128 observations at 100 followed by 256 at 110, with no reset at the change. Offset zero is index 128. Since the first new price enters the center with weight $1-c_1$, the first center is $100+10(1-c_1)$. Only one error is nonzero in exact arithmetic, so the first RMS is $10c_1/\sqrt N$.

For $N=20$, the center is 101.9912 and the error is 8.0088. The RMS is 1.7908. With $m=1$, the boundaries are approximately 100.2004 and 103.7820. The new price is already outside, although its own error has widened the envelope.

![The three centers overshoot 110 by similar amounts at different times. The RMS falls abruptly when the initial error leaves each window.](assets/s02.svg)

*Figure 6. Permanent step, with centers above and RMS below. The display enlarges the transition; measurements include all 256 post-step samples. Dates on all synthetic charts label observations, not market sessions.* [Interactive chart](assets/s02.html)

| $N$ | First center | Overshoot (% of step) | Peak offset | Settling offset | Peak RMS | RMS at offset $N$ |
|---:|---:|---:|---:|---:|---:|---:|
| 10 | 103.5768 | 21.15% | 3 | 8 | 2.3352 | 1.1524 |
| 20 | 101.9912 | 20.71% | 7 | 16 | 2.3621 | 1.5405 |
| 40 | 101.0512 | 20.78% | 14 | 31 | 2.3693 | 1.9005 |

The center responds at offset zero in all cases. Overshoot is the excess above 110 divided by the ten-unit step, not by the final price. Settling begins at the first offset after which the center stays within 110 ± 0.2 through offset 255. All three centers subsequently dip to about 109.91 after their peaks. This damped movement comes from the recursive filter; the input never falls below 110 after the jump.

The RMS starts and ends near zero, so a percentage of its net change would be misleading. Its peak occurs at offset $N-1$ in each run. The next observation removes the first large error from the window. In exact arithmetic the change in the sum is $Q_t-Q_{t-1}=e_t^2-e_{t-N}^2$. The drop depends on the departing error as much as the incoming one.

### One isolated observation

![The isolated spike is gone after one sample. Elevated RMS persists for about one window, with the shortest window producing the highest peak.](assets/s05.svg)

*Figure 7. One sample at 110 at index 128, with 128 samples at 100 before it and 255 at 100 after it. Same lengths, multiplier and units as Figure 6.* [Interactive chart](assets/s05.html)

The first observation is indistinguishable from the permanent step. On the next observation price returns to 100, but the center still carries part of the spike. Peak RMS values for lengths 10, 20 and 40 are now 2.7936, 2.1084 and 1.5366. The short window gives the isolated disturbance more weight. For length 20 the RMS falls from 2.1084 to 1.1129 when the first error expires. The remaining width records the center's response to the spike.

### Sustained change in dispersion

![A larger oscillation about an unchanged mean raises the residual scale to a lasting new level instead of producing a single pulse.](assets/s06.svg)

*Figure 8. An eight-sample sine wave about 100 changes amplitude from 1 to 4 at index 512. The change is at a zero crossing; the first different price occurs at 513. All 1,024 samples form one continuous run.* [Interactive chart](assets/s06.html)

Over samples 256–511 and 768–1023, the 20-sample RMS changes from 0.6983 to 2.7932. The fourfold increase persists because every cycle supplies new errors. At length 10 the RMS varies within each cycle: its range changes from 0.5527–0.6372 to 2.2110–2.5488. This variation occurs even with constant amplitude on either side of the change.

## Frequency response

The center and the residual have linear frequency responses after initialization. The boundaries do not: squaring, taking a square root and retaining a value at zero break linear superposition. A response curve for the center would omit the changing distance to each boundary.

For a settled sinusoid with amplitude $A$ and angular frequency $\omega$, let $H_e$ denote the response of the residual filter. Its sinusoidal error has amplitude $B=A\lvert H_e(e^{j\omega})\rvert$. Squaring the error produces a constant term and an oscillation at twice the frequency. A window covering whole cycles of that oscillation gives the constant scale $B/\sqrt{2}$; a partial cycle can leave a ripple. [Appendix A](#appendix-a-the-residual-and-a-periodic-input) gives the finite-window expression.

![On the fast sine wave the ten-sample RMS oscillates but the twenty- and forty-sample scales are flat.](assets/s07.svg)

*Figure 9. Period 8, amplitude 2, mean 100. The final 64 samples show eight cycles. The square of the residual repeats every four samples.* [Interactive chart](assets/s07.html)

![On the slow sine wave all three centers closely follow price, but their tracking errors and RMS ranges differ substantially.](assets/s08.svg)

*Figure 10. Period 64, otherwise identical to Figure 9. The final 128 samples show two cycles. The RMS axis is rescaled; compare numerical values rather than panel heights.* [Interactive chart](assets/s08.html)

Each run starts at zero phase and contains 1,024 noiseless observations. The table uses indices 512–1023, an integer number of cycles in both runs. **Cycle RMS** measures all 512 residuals together. **Rolling RMS** is the range of the actual indicator over those same observations.

| Period | $N$ | Cycle RMS | Rolling RMS |
|---:|---:|---:|---:|
| 8 | 10 | 1.1929 | 1.1055–1.2744 |
| 8 | 20 | 1.3966 | 1.3966–1.3966 |
| 8 | 40 | 1.4131 | 1.4131–1.4131 |
| 64 | 10 | 0.0346 | 0.0135–0.0470 |
| 64 | 20 | 0.1375 | 0.1000–0.1667 |
| 64 | 40 | 0.5146 | 0.4660–0.5589 |

At period 8, lengths 20 and 40 span five and ten complete cycles of the squared error. At period 64 the squared error repeats every 32 samples, so none of the windows cancels the ripple. The 20-sample cycle RMS falls by about a factor of ten between the two inputs despite identical price amplitude. Yet at $m=1$ every case has 256 of 512 observations outside. Equal occupancy can conceal very different tracking errors.

## Interpretation and limitations

The most direct counterexample to interpreting band width as price movement is a sustained linear trend. The residual filter responds to second differences. A ramp has constant first differences, so it supplies no new forcing to the residual. Reversing its slope changes that immediately.

![Price and centers coincide on the rising ramp, then diverge at the reversal. RMS peaks highest for the longest length.](assets/s09.svg)

*Figure 11. Two 128-sample ramps from 100 to 131.75 and back at 0.25 price units per sample. Indices 127 and 128 both equal 131.75. The lower pane shows the response to the turn.* [Interactive chart](assets/s09.html)

During the first 128 observations the maximum absolute tracking error across lengths was below $4\times10^{-13}$ price units. At the second equal high, the 20-sample center had already risen to 131.9502, above every input. After the turn, peak RMS values were 0.1860, 0.3759 and 0.7541 for lengths 10, 20 and 40. The slopes on either side have the same magnitude. The elevated width reflects the change of direction and the time needed for the center to follow it.

Consequently, a narrow band can accompany a large directional move. A wide one can survive a return to a fixed price. A boundary does not represent a Gaussian confidence limit, and low delay for a slowly varying center does not remove the finite memory of the width. Changing the sampling interval, component or length changes which movements count as tracking errors.

## References

[BibTeX](references.bib)

Ehlers, J. (n.d.-a). *Ultimate channel and ultimate bands*. MESA Software. [Author manuscript](https://www.mesasoftware.com/papers/UltimateChannel.pdf)

Ehlers, J. (n.d.-b). *The ultimate smoother*. MESA Software. [Author manuscript](https://www.mesasoftware.com/papers/UltimateSmoother.pdf)

Ehlers, J. F. (2024a, May). Ultimate channels and ultimate bands. *Technical Analysis of Stocks & Commodities, 42*(5), 8–11. [Publisher record](https://store.traders.com/stcov428ulch.html)

Ehlers, J. F. (2024b, April). The ultimate smoother. *Technical Analysis of Stocks & Commodities, 42*(4), 8–15. [Publisher record](https://store.traders.com/stcov428ulsm.html)

Technical Analysis, Inc. (2024, May). Traders’ tips. *Technical Analysis of Stocks & Commodities, 42*(5), 42–48. [Publisher record](https://store.traders.com/stcov424trti4.html)

## Appendix A. The residual and a periodic input

Subtract the center recurrence from $x_t$ and collect the terms in $x_{t-1}-M_{t-1}$ and $x_{t-2}-M_{t-2}$. This gives the complementary high-pass filter (Ehlers, n.d.-b, Code Listings 3 and 5):

$$
e_t=c_1(x_t-2x_{t-1}+x_{t-2})+c_2e_{t-1}+c_3e_{t-2}.
$$

The initial three errors vanish. Hence a linear ramp starting at the first sample is tracked exactly in real arithmetic. A later slope change excites a transient whose characteristic roots are $a\exp(\pm j\theta)$, where $j^2=-1$. Their magnitude $a<1$ explains the decay in [Figure 6](#step-response).

With $z^{-1}$ denoting a one-sample delay, the ratio of the residual to the input in the transform domain is

$$
H_e(z)=1-H_{\mathrm{US}}(z)=\frac{c_1(1-z^{-1})^2}{1-c_2z^{-1}-c_3z^{-2}}.
$$

For a settled input $x_t=b+A\sin(\omega t)$ of period $P>2$, set $\omega=2\pi/P$ and $z=\exp(j\omega)$. Write the residual as $e_t=B\sin(\omega t+\phi)$ with $B=A\lvert H_e(z)\rvert$ and $\phi=\arg H_e(z)$. Applying $2\sin^2 u=1-\cos(2u)$ and summing the finite geometric series gives

$$
\begin{aligned}
\frac{Q_t}{N}
&=\frac{B^2}{2}\left[1-\frac{1}{N}\sum_{k=0}^{N-1}\cos(2\omega t+2\phi-2\omega k)\right]\\
&=\frac{B^2}{2}\left[1-\frac{\sin(N\omega)}{N\sin\omega}
\cos\big(2\omega t+2\phi-(N-1)\omega\big)\right].
\end{aligned}
$$

When $2N/P$ is an integer, the sine in the numerator vanishes. Otherwise the partial window generally leaves some phase dependence. This is a prediction for one settled input, not a transfer function for the bands. The zero-sum condition still applies when converting $Q_t$ into a scale.

## Appendix B. Dispersion and the crossing bound

Let $\bar e_t$ be the mean of the $N$ errors in the current window. Expanding the centered squares and using $\sum_{k=0}^{N-1}e_{t-k}=N\bar e_t$ gives

$$
\frac{Q_t}{N}=\frac{1}{N}\sum_{k=0}^{N-1}(e_{t-k}-\bar e_t)^2+\bar e_t^2.
$$

Thus RMS includes any persistent offset. For errors 1, 1, 1 and 1, centered standard deviation is zero while RMS is one. The identity describes the raw mean square, not a previously stored scale retained at zero.

Every square is nonnegative and the window includes the current error. For $Q_t>0$,

$$
e_t^2\le Q_t=N\sigma_t^2,\qquad \lvert e_t\rvert\le\sqrt N\,\sigma_t.
$$

If $Q_t=0$, the current error is zero and the inequality still holds. Consequently **a strict same-sample breach is impossible for $m\ge\sqrt N$** in exact arithmetic. The first step observation in Figure 6 attains the bound because the preceding errors vanish. At $N=1,m=1$ a nonzero error places the price exactly on a boundary. Neither result applies to a comparison with yesterday's bands.

## Appendix C. Versions and reproduction

The May TradeStation listing uses all $N$ paired errors and retains the scale on a zero sum. The accompanying TradingView Pine v5 listing calls `ta.stdev` on the residuals, subtracting their window mean, and begins recursion at zero-based index 4 rather than 3 (Technical Analysis, Inc., 2024, TradeStation and TradingView sections). These variants need not agree even with identical visible settings. The magazine references use publisher pagination; the MESA manuscripts are undated.

The `ultimateBands` factory exposes center, residual scale, upper, lower and a band containing the same two boundaries, in that order. The [Go calculation](../../../../go/indicators/johnehlers/ultimatebands/ultimatebands.go) and [TypeScript calculation](../../../../ts/indicators/john-ehlers/ultimate-bands/ultimate-bands.ts) sum squares newest first on each update. The study settings suppress duplicate representations of the boundaries. At multiplier 1 the RMS pane also gives the half-width.

The [market settings](../../shared/data/ant-settings.json) read [ANT trade records](../../shared/data/ant.csv) in supplied order, warm up on preceding rows and emit the last 2,048. Zooming changes the display, not the history. Counts use both endpoints of the 421-observation interval. Synthetic time labels are placeholders; index zero always denotes the first value. The [step](assets/step-up.json) and [reversal](assets/ramp-reversal.json) use the shared generator. The [remaining signal definitions](assets/signals.cjs) specify the impulse and phase-aligned sine waves.

From the repository root, with Go, Node.js and Python 3.10+ available:

```bash
(cd go && go build -o istudy ./cmd/istudy)
cd notes/indicators/john-ehlers/ultimate-bands
bash assets/run.sh --svg
python3 assets/measure.py
```

The [runner](assets/run.sh) regenerates the CSV inputs and standalone HTML charts. The `--svg` option requires Node-resolvable Playwright and Chromium; omit it for HTML alone. The [measurement script](assets/measure.py) recomputes the studies, checks the centers and widths against the complementary high-pass recurrence, and reports the statistics used in the figures. Its absolute tolerance of $10^{-11}$ price units allows for different arithmetic order in the two recurrences. It checks the periodic RMS against the analytical gain separately. All measurements use sample values, not interpolated chart positions.
