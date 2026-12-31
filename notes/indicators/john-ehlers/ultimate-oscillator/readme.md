# Ultimate Oscillator (ULOSC)

John F. Ehlers’ Ultimate Oscillator measures a selected range of price fluctuations relative to their own recent size. It subtracts the outputs of two highpass filters applied to the same price and divides the difference by its trailing 100-sample root mean square (RMS). A reading of $-2$ means that the difference is negative and twice its current RMS in magnitude. It says nothing by itself about the number of price points lost.

The result is one dimensionless line. Each reading includes the current observation and uses no later data. Appending observations does not revise earlier readings. This is Ehlers’ two-filter oscillator, not Larry Williams’ Ultimate Oscillator, which compares buying pressure with true range over several windows.

## History and development

In *The Ultimate Smoother*, Ehlers (2024) sought to reduce smoothing delay by estimating the fast component of price and subtracting it from price itself. The remainder follows slower movements. In *The Ultimate Oscillator*, Ehlers (2025) changed the subtraction: both terms now come from highpass filters. The difference emphasizes movements of intermediate duration. The [Ultimate Smoother](../ultimate-smoother/readme.md) and the raw oscillator are related algebraically, as shown in [Appendix A](#appendix-a-filter-response-and-memory).

Ehlers illustrated the close alignment of oscillator and price extrema on daily E-mini S&P 500 futures in 2024 (2025, Figure 1). His description of a lag-free oscillator raises two separate questions: can the line turn near a price extremum, and can that turn be identified at the instant it occurs? The market example below separates those questions. The frequency experiments examine whether the alignment holds across wavelengths.

The April 2025 *Traders’ Tips* implementations also explain two frequently encountered settings. John Robinson’s TradeStation listing uses 20 and 2, as does the article’s indicator listing. Marsten Parker’s RealTest reproduction of the chart uses 30 and 2 (Technical Analysis, Inc., 2025, TradeStation and RealTest sections). Neither setting changes the 100-sample RMS window.

## Purpose and trading applications

The sign identifies which highpass output is larger. Ehlers (2025, “How to Interpret the UltimateOscillator”) associated positive readings with bullish conditions and negative readings with bearish ones. The qualification is the time scale: even during a sustained rise, the selected component can turn negative several times.

![Three oscillator lines turn near the opening decline and recovery but differ in their later crossings.](assets/s01.svg)

*Figure 1. ANT one-minute closes from the [shared trade fixture](../../shared/data/ant-settings.json), 11 December 2026, 09:15–16:15 on the fixture’s local clock. Price above, oscillator in RMS units below. The key gives short period / bandwidth: 10 / 2 (short dashes), 20 / 2 (solid) and 30 / 2 (long dashes). All use the same prior history.* [Interactive chart](assets/s01.html)

The solid line reached $-5.675$ at 09:37. Price made a local low of 114.89 one observation later. During the recovery the oscillator peaked at $+3.502$ at 09:51; price reached 118.195 at 09:52. In both instances the oscillator extremum appears one minute early on the completed chart. In both instances the next close was needed to confirm the turn.

The afternoon decline illustrates the risk of treating that sequence as a rule. At 15:08 the oscillator made a local low of $-2.520$ and then rose. Price was 121.0665. Seven observations later price was down to 120.3716, yet the second oscillator low was less negative, at $-2.401$. A smaller relative excursion did not prevent a lower price.

Three comparisons serve different purposes:

- **Direction:** A crossing of zero changes the sign of the filtered difference. It need not coincide with a change in the direction of the last price move.
- **Turning:** Write $\Delta O_t=O_t-O_{t-1}$. A change from $\Delta O_{t-1}>0$ to $\Delta O_t<0$ identifies a strict local peak at $t-1$, even if both readings are positive. A plateau needs a separate tie rule.
- **Size:** Comparing $|O_t|$ with one compares today’s difference with its own RMS. An excursion can persist. In Figure 1 the default reading stayed below $-2$ from 15:07 through 15:16 inclusive.

These comparisons describe completed observations. Evaluating a trading rule would require specifying execution after confirmation, transaction costs and a test on observations not used to choose the rule.

## Intuition

### What the two filters disagree about

Imagine two audio channels playing the same recording. One suppresses the bass. The other suppresses the bass and much of the midrange. Subtracting the second channel from the first removes the treble they reproduce alike and leaves much of the midrange. Here a longer period means a lower cutoff frequency, so the **longer-period** highpass admits more of the slower motion.

![A single input splits into 40- and 20-sample highpasses. The shorter-period output is subtracted from the longer-period output.](assets/parallel-cancellation.svg)

*Figure 2. Parallel paths at the default settings. The two paths see the same price history. Passing the output of one into the other would multiply their responses rather than subtract them.*

In an audio crossover, energy stored in capacitors and inductors affects what happens after the drive changes. In the digital filter, two previous outputs carry that memory. A single jump can therefore produce a sequence of alternating excursions even if the next hundred prices are identical. The memory belongs to the measurement; the price need not be oscillating. Nor does the audio analogy imply a sharp division into bands: two paths of equal amplitude may still disagree in phase.

### What the scale removes

The RMS acts like an automatic level control. It measures the size of the difference, including the very sample being scaled. Consider two histories that both end with a raw difference of $+2$.

![A final value of two gives a reading of ten after zeros and one after signals of magnitude two.](assets/rms-normalization.svg)

*Figure 3. Two hypothetical windows of raw signals. The present square contributes four in both cases. The previous 99 squares determine how unusual that contribution is.*

The reverse ambiguity matters just as much. Doubling every fluctuation doubles the raw signal and its RMS together. The final line loses the price scale. A reading alone cannot distinguish a quiet, regular swing from a much larger copy of the same swing.

## Parameters

The factory identifier is `ultimateOscillatorEhlers`. The chart key uses **edge / bandwidth** as a pair of settings, not as a division. One sample means one accepted observation, not necessarily one minute or one trading day.

| Control | Domain and units | Default | Effect |
|---|---|---|---|
| `bandEdge`, $E$ | Finite real, at least 1 sample | 20 | Short critical period. Increasing it shifts both transitions toward longer movements. |
| `bandwidth`, $W$ | Finite real ratio, at least 1.4 | 2 | Multiplies the short period to set the long one. Increasing it leaves the short period fixed. |
| RMS length, $N$ | Fixed at 100 samples | 100 | Sets the history for relative size, not a filter edge. Not a factory parameter. |
| `barComponent` | One bar component | Close | Source for bars. |
| `quoteComponent` | One quote component | Mid | Source for quotes. |
| `tradeComponent` | One trade component | Price | Source for trades, including Figure 1. |

A scalar needs no component selection. The calculation requires neither volume nor a high–low range. Both periods may be fractional; their product $WE$ must remain finite. The lower bound of 1 on $E$ is a library constraint, not evidence that a one-sample cycle can be resolved. The shortest distinguishable wavelength of uniformly sampled real data is two samples. Ehlers (2025, “Code for the UltimateOscillator”) recommended a minimum ratio of 1.4; the library enforces it.

The two critical periods are $WE$ and $E$. Since frequency in cycles per sample is the reciprocal of period, the nominal band runs from $1/(WE)$ to $1/E$. Doubling the ratio adds one octave of separation: the width is $\log_2 W$ octaves. These are design frequencies, not measured half-power points.

![At the same short period the wider setting changes the shape and number of excursions.](assets/s02.svg)

*Figure 4. The same 421 observations as Figure 1. At edge 20, ratios 1.4 (short dashes), 2 (solid) and 4 (long dashes) give long periods of 28, 40 and 80 samples. All three denominators still use 100 signal samples.* [Interactive chart](assets/s02.html)

The table counts strictly opposite signs on adjacent visible observations and samples strictly outside $[-1,1]$. Each setting has its own denominator. The default row belongs to both figures.

| Edge / bandwidth | Critical periods | Sign changes | Samples outside ±1 |
|---|---:|---:|---:|
| 10 / 2 | 10–20 | 69 | 140 |
| 20 / 2 | 20–40 | 41 | 134 |
| 30 / 2 | 30–60 | 23 | 116 |
| 20 / 1.4 | 20–28 | 47 | 144 |
| 20 / 4 | 20–80 | 25 | 129 |

Moving both periods out reduced the crossing count in this interval. Moving just the long period out also reduced it, although that change **widens** the nominal band. Neither count measures how much raw movement passed through. Figure 9 shows why the distinction matters.

## Mathematical formulation

### Two recurrences on one input

Let $t$ start at zero and count valid inputs $x_t$. For each critical period $P$ in $\{WE,E\}$ calculate the following constants once. Angles are in radians.

$$
\begin{aligned}
\theta_P &= \frac{\sqrt{2}\,\pi}{P}, & a_P &= e^{-\theta_P},\\
c_{2,P} &= 2a_P\cos\theta_P, & c_{3,P} &= -a_P^2,\\
c_{1,P} &= \frac{1+c_{2,P}-c_{3,P}}{4}.
\end{aligned}
$$

The latest price change minus the preceding change is $d_t=(x_t-x_{t-1})-(x_{t-1}-x_{t-2})$. The filter uses the expanded second difference and feeds back the last two outputs of **that path**:

$$
\begin{aligned}
h_0(P)&=h_1(P)=h_2(P)=0,\\
h_t(P)&=c_{1,P}(x_t-2x_{t-1}+x_{t-2})
+c_{2,P}h_{t-1}(P)+c_{3,P}h_{t-2}(P),\quad t\ge3,\\
S_t&=h_t(WE)-h_t(E).
\end{aligned}
$$

Store the input prices even during the three zero outputs. The coefficient $c_{3,P}$ already carries its minus sign. The second difference vanishes for a constant or an unbroken linear ramp, so with these seeds both give zero throughout in exact arithmetic. A ramp that starts after a flat stretch has a change of slope and does excite the filters.

### Window, guards and first output

The raw difference $S_t$ still has price units. Insert its square, including each of the first three zeros. Before $t=99$ publish no value (`NaN`). At $t=99$ and thereafter, sum exactly 100 squares from newest to oldest, including the one just inserted:

$$
Q_t=\sum_{k=0}^{99}S_{t-k}^2.
$$

Start the retained RMS and oscillator at zero. First update the RMS, then use the **updated** divisor to publish the oscillator:

$$
R_t=\begin{cases}
\sqrt{Q_t/100},&Q_t\ne0,\\
R_{t-1},&Q_t=0,
\end{cases}
\qquad
O_t=\begin{cases}
S_t/R_t,&R_t\ne0,\\
O_{t-1},&R_t=0.
\end{cases}
$$

The two conditions in the original listings serve different purposes (Ehlers, 2025, indicator and RMS listings). An initially flat window leaves both states at zero. A later all-zero window retains any positive previous RMS; the oscillator then becomes zero **by division**. No clipping, minimum positive divisor or subtraction of a rolling mean occurs.

The first result is available on valid observation 100, regardless of $WE$. This is a complete denominator, not proof that a long filter has settled. A missing `NaN` returns `NaN` without advancing either path or the window. Infinities are rejected. A reset clears both histories, the window, the retained results and the observation count. A missing observation therefore differs from an observed zero price.

### Worked first reading

In the [252-close fixture](../../../../py/indicators/john_ehlers/ultimate_oscillator/test_testdata.py), the three closes ending at index 99 are 111.875, 110.595 and 118.125. The current second difference is $118.125-2(110.595)+111.875=8.810$. Starting at index zero and applying both recurrences with the default settings gives:

| Quantity at index 99 | Value |
|---|---:|
| Long highpass, $h_{99}(40)$ | −1.072651898714 |
| Short highpass, $h_{99}(20)$ | 3.663617921655 |
| Difference, $S_{99}$ | −4.736269820369 |
| RMS of $S_0,\ldots,S_{99}$ | 2.019292183630 |
| Ratio, $O_{99}$ | −2.345509906275 |

The ratio uses unrounded intermediate values. After 99 missing outputs this series has 153 published readings. The zero reference on the charts is not a second output.

### Scale and range

For a window with $Q_t>0$, the denominator contains the current square. Consequently

$$
|O_t|=\frac{10|S_t|}{\sqrt{Q_t}}\le10.
$$

Equality requires the other 99 signals to be zero. This bound follows from including the present sample, not from a rule limiting what the line may display. The denominator also differs from standard deviation: the mean square equals the population variance **plus the square of the window mean**. Rejecting a constant input does not require every finite window to average to zero. [Appendix B](#appendix-b-what-normalization-preserves) derives the identity and the scale invariances.

## Step response

Consider a price of 100 for 128 samples followed by 110 for 512 samples. The first plateau primes every setting and leaves both paths at zero. The step occurs at zero-based index 128, denoted by offset $k=0$. The second difference is $+10$ there, $-10$ at $k=1$ and zero thereafter. Anything later comes from the two feedback paths and the moving divisor.

At the jump, $S_{128}=10(c_{1,WE}-c_{1,E})$. The preceding 99 squares vanish, so $R_{128}=|S_{128}|/10$. For all five settings the difference is positive: each oscillator immediately reaches **+10**, even though the raw responses differ. The same calculation would hold for a smaller upward step with a nonzero representable response. The apparent extreme comes from the quiet history.

![All three settings jump to ten, then reverse sign at different offsets while price stays at 110.](assets/s03.svg)

*Figure 5. Step at 02:08, synthetic clock. Short periods 10, 20 and 30 with ratio 2. The initial gap covers the 99 unpublished values. The price stays at 110 through offset 511.* [Interactive chart](assets/s03.html)

![A broader band postpones the first negative excursion and reduces its magnitude on this step.](assets/s04.svg)

*Figure 6. Same step, short period 20 and ratios 1.4, 2 and 4. The three lines coincide at the jump. Subsequent values are in RMS units, not percentages of the price change.* [Interactive chart](assets/s04.html)

| Edge / bandwidth | First negative offset | Most negative value | Offset of minimum | Largest absolute value, offsets 412–511 |
|---|---:|---:|---:|---:|
| 10 / 2 | 5 | −2.950 | 8 | 0.0000000022 |
| 20 / 2 | 10 | −2.113 | 15 | 0.000187 |
| 30 / 2 | 15 | −1.734 | 23 | 0.00453 |
| 20 / 1.4 | 8 | −2.577 | 13 | 0.00000103 |
| 20 / 4 | 15 | −1.156 | 26 | 0.03223 |

The default reading first becomes negative ten samples after a **permanent increase** in price. There was no price decline. A negative excursion need not even require a negative latest price change. A tracking filter’s percentage overshoot and 10–90% rise time are inappropriate here because the oscillator is not trying to reach 110.

![The raw difference turns negative while the RMS still rises. The RMS falls sharply only when the strongest samples roll out.](assets/step-decomposition.svg)

*Figure 7. First 201 offsets of the default step. The upper two scales are in price units, the bottom one in RMS units. The initial square leaves the window at offset 100.*

The raw difference rises from 0.940 at the jump to 3.104 at offset 5. Over the same interval the RMS rises from 0.094 to 0.731, so the ratio **falls** from 10 to 4.249. The first square leaving the window changes the RMS from 0.98555 at offset 99 to 0.98106 at 100. The removal of the larger subsequent squares has a greater effect.

At offset 300 the default raw signal is about $-4.18\times10^{-14}$, but the RMS is also small, about $2.33\times10^{-10}$. Their ratio is still about $-0.000179$. The raw signal decays toward zero. Dividing two decaying quantities does not establish a zero limit for their ratio. The last column reports a finite observation interval, not a settling guarantee.

## Frequency response

### What survives before normalization

For a sinusoid of frequency $f$ cycles per sample, put $\omega=2\pi f$ and $z=e^{i\omega}$. Delaying a sinusoid by one sample multiplies its complex representation by $z^{-1}$. Applying this to the recurrence gives the steady-state responses

$$
H_P(z)=\frac{c_{1,P}(1-z^{-1})^2}{1-c_{2,P}z^{-1}-c_{3,P}z^{-2}},
\qquad B(z)=H_{WE}(z)-H_E(z).
$$

The raw amplitude gain is $|B(z)|$, the magnitude **after** complex subtraction, not the difference between the two magnitudes. Both paths reject a constant and both reproduce a perfectly alternating input in steady state. Subtraction therefore cancels both extremes. Between them, unequal gains and unequal phases both contribute.

![Increasing the edge moves the raw gain peak from about 12 to 37 samples per cycle.](assets/raw-frequency-edge.svg)

*Figure 8. Raw amplitude gain at ratio 2. Period increases to the right, so frequency decreases. The sampled peaks for edges 10, 20 and 30 occur at periods 12.43, 24.53 and 36.74, respectively.*

![The widest ratio produces a raw peak above unity, whereas the narrowest peaks near 0.4.](assets/raw-frequency-width.svg)

*Figure 9. Raw amplitude gain at edge 20. For ratios 1.4, 2 and 4, the sampled maxima are 0.400, 0.735 and 1.063. A gain of one means the output and input sinusoidal amplitudes match.*

At ratio 4, a narrow range of inputs is amplified even though the construction subtracts one path from another. Two sinusoidal outputs that reach their peaks at different times can have a larger difference than either amplitude alone would suggest. The curves describe $S_t$, not the published $O_t$.

### Phase and delay

Phase compares corresponding positions within a cycle. For the convention $\cos(\omega t+\phi)$, positive $\phi$ advances the crest relative to the input. The phase delay is $-\phi/\omega$ samples on a chosen phase branch. Group delay, $-d\phi/d\omega$, instead describes the displacement of the envelope of a sufficiently narrow group of nearby frequencies.

![Raw phase changes sign with period, and group delay varies considerably even within a single setting.](assets/raw-phase-delay.svg)

*Figure 10. Phase and group delay of the three raw differences in Figure 8. The curves omit gains below 0.05; phase at an exact null is undefined. The cutoff is a display choice, not an indicator parameter.*

For the default pair a 25-sample cosine has phase $+19.83^\circ$, a crest advance of about 1.38 samples modulo a cycle. At period 8 the phase is $-63.78^\circ$, a delay of about 1.42 samples. Near period 25 the group delay is about 7.59 samples. A phase advance of one repeating component neither predicts an unexpected jump nor eliminates the need for a later observation to confirm an extremum.

### What survives after normalization

The published line does not have a single linear frequency response. Doubling the input fluctuations generally leaves the line unchanged rather than doubling it. To measure this effect, the next four studies use 2,000 noiseless observations of $100+A\cos(2\pi t/T)$, with period $T$ and zero initial phase. Measurements use the last 1,000 samples. The charts show the last 200. Synthetic timestamps advance one minute per observation and carry no market meaning.

![The short-period input is attenuated in the raw signal but still produces large regular normalized fluctuations.](assets/s05.svg)

*Figure 11. Period 8, amplitude 2, ULOSC 20 / 2. The raw gain is only 0.289. The largest sampled oscillator magnitude is 1.339.* [Interactive chart](assets/s05.html)

![At period 25 the oscillator crests shortly before the corresponding price crests.](assets/s06.svg)

*Figure 12. Period 25, amplitude 2, same settings. The raw gain is 0.734, near its maximum. The normalized line reaches about −1.414 at its troughs.* [Interactive chart](assets/s06.html)

![Two cycles of a slow input produce a large normalized line despite little raw transmission.](assets/s07.svg)

*Figure 13. Period 100, amplitude 2. The default raw gain falls to 0.120, but the RMS falls with it. The phase shift is about +140°.* [Interactive chart](assets/s07.html)

![Doubling the input amplitude at period 25 reproduces the normalized line from Figure 12.](assets/s08.svg)

*Figure 14. Period 25, amplitude 4. The input scale changes. The oscillator’s range and timing match Figure 12 to the displayed precision.* [Interactive chart](assets/s08.html)

| Period | Input amplitude | Raw gain | Signal RMS | Fitted oscillator amplitude |
|---:|---:|---:|---:|---:|
| 8 | 2 | 0.28869 | 0.40827 | 1.41421 |
| 25 | 2 | 0.73450 | 1.03873 | 1.41421 |
| 100 | 2 | 0.12046 | 0.17036 | 1.41421 |
| 25 | 4 | 0.73450 | 2.07747 | 1.41421 |

For these periods the window contains a whole number of cycles of the **squared** sinusoid. A steady raw tone of nonzero amplitude $D$ then has RMS $D/\sqrt{2}$. Division removes $D$, leaving amplitude $\sqrt{2}$ even outside the nominal band. The fitted amplitude measures the entire waveform; discrete observations may miss its exact crest, as at period 8. [Appendix B](#appendix-b-what-normalization-preserves) explains when this cancellation fails.

### Competing movements

The isolated-tone result does not mean the filter has lost its selectivity. When several components occur together, they share a **single** divisor. The next input adds all three cosines, each of amplitude 2, to the same center of 100.

![The short setting follows the eight-sample ripples more strongly, whereas the long setting retains more of the slow swing.](assets/s09.svg)

*Figure 15. Periods 8, 25 and 100 together. The last 200 samples contain one repeat of the complete input. The lines use the three edge settings from Figure 1.* [Interactive chart](assets/s09.html)

| Edge / bandwidth | Fitted amplitude at 8 | At 25 | At 100 |
|---|---:|---:|---:|
| 10 / 2 | 1.144 | 0.819 | 0.058 |
| 20 / 2 | 0.507 | 1.300 | 0.213 |
| 30 / 2 | 0.366 | 1.260 | 0.523 |

The largest fitted component moves from period 8 to period 25 as the short edge moves from 10 to 20. The 100-sample component remains present at every setting. Squaring a mixture introduces cross-products, so its rolling RMS can change even when all three source amplitudes are constant. The table measures components of the final line, not three independent gains.

### A sudden change of amplitude

![The oscillator temporarily grows after the input amplitude triples, then returns to its earlier scale.](assets/s10.svg)

*Figure 16. Period 25, amplitude 2 until index 999 and 6 from index 1000 (16:40). The visible interval is indices 900–1200. Phase continues unchanged. The transition occurs at a cosine crest, so it also introduces a level discontinuity.* [Interactive chart](assets/s10.html)

The RMS changes only from 1.039 to 1.044 on the first larger observation. The largest subsequent positive reading is 2.759 at index 1023. At 1099 the window contains only post-change signals, but the filters still reflect the transition: the RMS is 3.007, short of its eventual 3.116. Once settled, the output amplitude is again $\sqrt{2}$. Changing the scale of the whole history and changing it partway through are different experiments.

## Interpretation and limitations

For a short-lived move, the recent history of the denominator matters as much as the selected wavelengths. The step reached the algebraic bound after complete quiet. The larger swings in Figure 16 did not, because they followed an already active signal. A reading of two is neither a two-standard-deviation probability statement nor a universal reversal threshold.

Use the distinction between measurements to choose a comparison. The Ultimate Smoother estimates a price level. A raw bandpass retains the magnitude of fluctuations in price units. The Ultimate Strength Index compares smoothed advances and declines. ULOSC measures the signed difference of two filtered prices relative to its own RMS. It cannot recover absolute volatility or identify a unique dominant period from a single reading.

Short histories, irregular sampling and changes of session can all change the interpretation of a period in samples. Very long periods can leave substantial startup transients after the first valid reading. Even with a long, regular history, an oscillator extremum records a turn in the **scaled difference**. The price can continue in its previous direction.

## References

[BibTeX](references.bib)

Ehlers, J. F. (2024, April). The ultimate smoother. *Technical Analysis of Stocks & Commodities, 42*(4), 8–15. [Publisher’s article and code index](https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/)

Ehlers, J. F. (2025, April). The ultimate oscillator. *Technical Analysis of Stocks & Commodities, 43*(4), 8–13. [Publisher’s article and code index](https://technical.traders.com/traderstips/articles/the-ultimate-oscillator-0000008632/)

Technical Analysis, Inc. (2025, April). *Traders’ tips: April 2025*. Traders.com. [Platform implementations](https://traders.com/Documentation/FEEDbk_docs/2025/04/TradersTips.html)

## Appendix A. Filter response and memory

For the [raw frequency response](#frequency-response), let $q=z^{-1}$ and $D_P(q)=1-c_{2,P}q-c_{3,P}q^2$. Moving the two delayed output terms to the left of the recurrence leaves $D_P(q)$ multiplying the output and $c_{1,P}(1-q)^2$ multiplying the input. Thus

$$
\begin{aligned}
H_P(z)&=\frac{c_{1,P}(1-q)^2}{D_P(q)},\\
B(z)&=\frac{(1-q)^2\left[c_{1,WE}D_E(q)-c_{1,E}D_{WE}(q)\right]}
{D_{WE}(q)D_E(q)}.
\end{aligned}
$$

The denominator is generally fourth order. At $z=1$ the double zero in each numerator rejects a constant. At $z=-1$ each gain is $4c_{1,P}/(1+c_{2,P}-c_{3,P})=1$, so the difference is zero. For the complementary Ultimate Smoother response $U_P=1-H_P$ (Ehlers, 2024), subtraction gives $B=U_E-U_{WE}$. This identity concerns filter responses, not the startup policies of two separately initialized library instances.

Substitution of the coefficients factors the denominator as

$$
D_P(q)=(1-a_P e^{i\theta_P}q)(1-a_P e^{-i\theta_P}q).
$$

The poles, the two roots in $z$, have radius $a_P<1$ for finite positive $P$ in exact arithmetic. A free oscillation has an envelope proportional to $a_P^k=e^{-k\sqrt{2}\pi/P}$. Its amplitude falls by a factor of $e$ every $P/(\sqrt{2}\pi)$ samples, about 9.00 samples for $P=40$. Two stored outputs can therefore encode memory lasting much longer than two observations. Extremely large periods can lose coefficient resolution in floating-point arithmetic.

Figures 8–10 evaluate the complex difference on $f_j=j/8192$, $0\le j\le4096$. The logarithmic plots show periods 2–256. The peak search uses the full grid; quoted periods are grid estimates. For adjacent angular spacing $\delta=2\pi/8192$, the displayed group delay uses $-\arg(B_{j+1}/B_{j-1})/(2\delta)$, a centered approximation avoiding a phase-wrap subtraction. No delay is assigned at the two nulls.

## Appendix B. What normalization preserves

Let $\bar S_t$ be the average of the 100 signals in the window and $\sigma_t^2$ their population variance. Expanding the squared deviations and using $\sum_{k=0}^{99}S_{t-k}=100\bar S_t$ gives

$$
\sigma_t^2=\frac{1}{100}\sum_{k=0}^{99}(S_{t-k}-\bar S_t)^2
=\frac{Q_t}{100}-\bar S_t^2.
$$

Where the RMS is freshly calculated, $R_t^2=\sigma_t^2+\bar S_t^2$. A retained divisor after an all-zero window is a state variable, not a fresh RMS. Under $x'_t=b+cx_t$ with identical initialization, the second difference removes $b$ and multiplies both paths by $c$. For $c\ne0$, $S'_t=cS_t$ and $R'_t=|c|R_t$, so positive scaling preserves the ratio and negative scaling reverses its sign. At $c=0$ the flat-input rule applies.

For a settled raw signal $S_t=D\cos(\omega t+\phi)$ with $D>0$, the double-angle identity gives

$$
\frac{Q_t}{100}=\frac{D^2}{2}\left[1+\frac{1}{100}
\sum_{k=0}^{99}\cos(2\omega(t-k)+2\phi)\right].
$$

For $0<\omega<\pi$, the cosine sum vanishes if $200/T$ is an integer, where $T=2\pi/\omega$. This includes periods 8, 25 and 100 in [Figures 11–14](#what-survives-after-normalization). For other periods a moving divisor can distort the waveform. At a true filter null there is no surviving steady tone to normalize.

The fitted amplitude of $M=1000$ output samples covering complete cycles is the magnitude of the complex projection

$$
\frac{2}{M}\sum_{k=0}^{M-1} O_{1000+k}\,e^{-2\pi i k/T}.
$$

It measures only the component at $T$, not the entire peak-to-peak range. Figure 15 applies the same projection separately at each input period.

## Appendix C. Reproduction and variants

The [TypeScript implementation](../../../../ts/indicators/john-ehlers/ultimate-oscillator/ultimate-oscillator.ts) and [Go implementation](../../../../go/indicators/johnehlers/ultimateoscillator/ultimateoscillator.go) use binary64 values of $\pi$ and $\sqrt{2}$ and one radian angle for both exponential and cosine. The EasyLanguage highpass listing uses 1.414 and 3.14159 in the exponential and a degree-based cosine (Ehlers, 2025). Its one-based fourth bar corresponds to index 3. The charts use the library constants, three startup zeros and a full window without invented prehistory.

The platform listings are not interchangeable (Technical Analysis, Inc., 2025). PineCoders’ TradingView version starts recursion at zero-based index 4, leaving four startup zeros. William Golson’s MetaStock listing takes the RMS of closes rather than of the difference. Adding a constant to prices changes that divisor. A platform with prior history can also show a value on the first visible bar even though a newly initialized stream cannot.

From the repository root, with Go, Python 3.10+ and Node.js installed:

```sh
(cd go && go build -o istudy ./cmd/istudy)
cd notes/indicators/john-ehlers/ultimate-oscillator
bash assets/run.sh --svg
```

The SVG export uses Node-resolvable Playwright and its Chromium browser. Without them, omit `--svg` and use **Save SVG** in each standalone HTML viewer. The [runner](assets/run.sh) uses the shared `istudy` wrapper, not a linear frequency-response estimator for the normalized oscillator.

- [Input recipes](assets/inputs.py) generate the seven scalar CSVs. Market settings read the shared ANT fixture, retaining its last 2,048 records after warming up on earlier records. Figures 1 and 4 select a smaller interval without resetting the oscillator.
- [Measurement script](assets/analysis.py) checks timestamps, missing positions and exported values against a separate batch calculation using a high-accuracy sum of each window. It prints the worked example, sign counts, step offsets, projections and peak gains. The production paths instead accumulate the 100 squares newest first.
- [Analytical plots](assets/figures.py) use the raw transfer function and the step calculation. Figures 2 and 3 are standalone explanatory drawings. The numbered settings, HTML and SVG files share a stem; the figure numbers follow reading order.
