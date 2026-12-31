# Ultimate Strength Index (USI)

John F. Ehlers’ Ultimate Strength Index (USI) is a momentum oscillator that measures the imbalance between filtered upward and downward changes in a single price series. It reports one dimensionless value between −1 and +1. A **fresh** reading of +0.50 means the filtered upward strength is three times the downward strength. A **held** reading of +0.50 says only that this was the ratio at the last successful update.

The distinction matters even on a simple price chart. Starting from a flat history, a jump from 100 to 110 leaves USI at zero. Starting from alternating prices of 99 and 100, the same jump leaves USI(28) near +0.96, even after the price has been flat for hundreds of observations. The difference lies in the downward strength available at the jump.

This entry describes the guarded November 2024 algorithm as implemented by zpano (`ultimateStrengthIndex`, mnemonic `ulsi`). Each reading includes the latest accepted observation and uses no future data. Later observations do not revise it.

## History and development

Wilder’s Relative Strength Index (RSI) compares gains and losses in the same instrument, not performance against a benchmark (Wilder, 1978). Ehlers (2022) centered that comparison on zero and used a Hann window to give more weight to changes near the middle of a finite history. He called the result RSIH, also referred to as MyRSIH. Its smoothness comes at a cost: the newest change receives little weight.

In April 2024, Ehlers (2024a) described the [Ultimate Smoother](../ultimate-smoother/readme.md), which subtracts an estimate of fast fluctuations from its input. In November he applied a separate copy to each side of the RSI calculation. The USI article’s compact formula shows the substitution; its EasyLanguage listings also specify a **four-bar mean before each smoother** and a **condition on both strengths before division** (Ehlers, 2024b, “Computation” and the two EasyLanguage sidebars). Those details determine when the line can move.

The three figures in the November article compare USI(28) with MyRSIH(14), contrast periods 28 and 112, and compare USI with its own value two bars earlier. Figures 1–3 below revisit those questions on a different record. They do not reproduce the original charts.

## Purpose and trading applications

The market studies use the repository’s [ANT one-minute closing prices](../../shared/data/ant.csv), supplied as trade records. They process all earlier rows, retain the last 2,048 and show 421 observations on December 11, 2026, from 09:15 through 16:15 in the file’s local clock. The price is available at the close of each observed minute. Volume is unused. A delay counts records, not elapsed minutes across a gap.

### Direction and persistence

At 09:45, USI(28) was −0.0305. At 09:46, the close rose from 115.735 to 116.40 and the index crossed to +0.3849. Both strengths passed the update condition. This is a change in the measured balance, not the time of the price low: the close had already been 114.89 at 09:38.

![Three USI periods follow the same ANT prices; the 112-sample line stays on one side of zero for longer stretches.](assets/s01.svg)

*Figure 1. ANT close above and USI below. Short dashes denote 14, solid 28 and long dashes 112. The center line marks equal strengths on a fresh calculation.* [Interactive chart](assets/s01.html)

| Critical period | Sign changes | Positive / negative readings | Longest positive / negative run | Held readings |
|---:|---:|---:|---:|---:|
| 14 | 55 | 233 / 188 | 29 / 23 | 102 |
| 28 | 45 | 247 / 174 | 32 / 16 | 60 |
| 112 | 18 | 263 / 158 | 70 / 66 | 0 |

All counts refer to the visible window. A crossing requires a change between successive nonzero signs; an intervening zero does not count as another crossing. Run lengths include held readings. The hold count comes from the two filtered strengths, not from counting identical plotted values.

The distinction is visible at 09:47. USI(28) reached +0.8870, then held through 09:54. The close dipped to 116.12, rose to 118.195 and fell to 117.57 during those seven held observations. At 09:48 the filtered downward strength was **negative**, about −0.0147. The flat line did not mean the balance was unchanged.

### How early is a crossing?

Ehlers (2024b, Figure 1) described USI(28) crossing zero about three bars before MyRSIH(14) in his example. On ANT, the 09:46 upward crossing preceded RSIH’s by two observations. Other crossings had no nearby counterpart.

![USI turns above zero before RSIH near the early low and also makes additional crossings.](assets/s02.svg)

*Figure 2. ANT with USI(28), solid, and centered Hann RSI(14), dashed. Both use the same closes and signed scale.* [Interactive chart](assets/s02.html)

Of 45 USI crossings, 31 paired with the 31 RSIH crossings. The median lead was **two samples**, ranging from zero to four. The comparison pairs same-direction crossings within six observations, choosing the smallest absolute separation first, then the earlier USI and RSIH events to break ties. Each event is used once. The 14 unmatched USI crossings are part of the result: the two lines do not simply differ by a fixed delay. The matching window is an analytical choice, not an indicator parameter.

### Turning versus crossing zero

The difference $I_t-I_{t-2}$ compares today’s balance with its value two observations earlier. A change from negative to positive means the index has begun to gain over this interval. Both readings can still be negative.

![The current and delayed USI lines cross near local turns even when both are below zero.](assets/s03.svg)

*Figure 3. ANT with USI(28), solid, and the same line delayed two records, dashed. The delayed line is a study overlay, not a second indicator output.* [Interactive chart](assets/s03.html)

At 09:42, USI was −0.6588 against −0.7964 at 09:40. The difference had turned positive four observations before USI crossed zero. At 09:30 the same type of turn occurred at a close of 119.42, yet the close fell to 114.89 by 09:38. The difference changed sign 65 times in the window, compared with 45 zero crossings of USI itself. A turn in the oscillator does not establish a turn in price.

## Intuition

Imagine a balance with a separate measuring instrument on each side. One receives the size of each rise, the other the size of each fall. A small rise and a large fall are not two equal votes: their magnitudes matter. Each instrument first averages four observations and then subtracts its estimate of rapid fluctuations. Subtracting a rapidly changing component permits a slow component to pass with little delay, but the subtraction can temporarily produce a negative reading. An ordinary balance with physical weights cannot do that.

![Up and down changes follow matching but separate averaging and smoothing paths before one conditional division.](assets/strength-paths.svg)

*Figure 4. Calculation schematic. The two smoothers have identical coefficients but independent memories. The display can hold while both memories advance.*

The display refreshes only if **each** side exceeds 0.01 in input units. One very strong reading cannot compensate for a weak reading on the other side. Inside the refresh region, a point on the diagonal gives zero. Outside it, even the sign of the display depends on the past.

![Both strengths must be strictly beyond the dashed lines; crossing either boundary into the shaded hold region preserves the previous index.](assets/conditional-balance.svg)

*Figure 5. The decision in filtered strength coordinates. The threshold lines belong to the hold region. The diagonal marks equal strengths, not a price trend line.*

## Parameters

| Public setting | Domain and default | Interpretation |
|---|---|---|
| `length` ($P$) | Finite real number ≥ 1; default 14 | Critical period in samples of both recursive smoothers. Fractional values such as 28.5 are valid. |
| `barComponent` | Bar component; close | One selected value per bar. |
| `quoteComponent` | Quote component; midpoint | One selected value per quote. |
| `tradeComponent` | Trade component; price | One selected value per trade, as in Figures 1–3. |

Only the selector for the supplied record type applies. A scalar series needs no selector. Changing the component can change the units in which the threshold acts. The four-sample preliminary window and 0.01 cutoff are fixed, not tuning parameters.

The published listing defaults to 14. Periods 28 and 112 are Ehlers’ swing and trend examples, not alternative defaults (Ehlers, 2024b, Figures 1–2). A larger $P$ moves the smoother’s transition toward slower oscillations and extends its memory. It neither prescribes a waiting period of $P$ samples nor guarantees smaller USI swings. Figure 13 shows a counterexample. Values below two are legal configurations, not resolvable cycle lengths in sampled data.

## Mathematical formulation

### From price changes to a signed balance

Let $t$ count accepted samples from zero, with $x_t$ the current input. Set the first change to zero; thereafter use the difference from the preceding accepted input. Define upward and downward strength magnitudes by

$$
\Delta_0=0,\qquad \Delta_t=x_t-x_{t-1}\quad(t\ge1),\qquad
SU_t=\max(\Delta_t,0),\quad SD_t=\max(-\Delta_t,0).
$$

These are changes in input units, not percentage returns. An unchanged input contributes zero to both sides. For generic averaged gains $G$ and loss magnitudes $L$ with positive sum, the conventional 0–100 ratio $R=100G/(G+L)$ can be centered as

$$
2\frac{R}{100}-1=\frac{2G-(G+L)}{G+L}=\frac{G-L}{G+L}.
$$

Ehlers changes how the two strengths are averaged **before** taking this ratio. Filtering a completed RSI instead would give each past ratio a weight independent of how much movement produced it.

### The two filters

On each side, set unobserved strengths to zero and divide by four even at startup:

$$
A^u_t=\frac14\sum_{k=0}^{3}SU_{t-k},\qquad
A^d_t=\frac14\sum_{k=0}^{3}SD_{t-k}.
$$

For example, a single upward change of 10 contributes 2.5 to the upward average on four successive samples. Use the following coefficients for both paths, with the angle in radians:

$$
\theta=\frac{\sqrt{2}\,\pi}{P},\quad a=e^{-\theta},\quad
c_2=2a\cos\theta,\quad c_3=-a^2,\quad c_1=\frac{1+c_2-c_3}{4}.
$$

For either average $A$, write $Y$ for its smoothed value. Set $Y_t=A_t$ at $t=0,1,2$. From index 3 onward, use

$$
\begin{aligned}
Y_t={}&(1-c_1)A_t+(2c_1-c_2)A_{t-1}-(c_1+c_3)A_{t-2}\\
     &+c_2Y_{t-1}+c_3Y_{t-2}.
\end{aligned}
$$

The first line uses **averages** and the second uses previous **outputs**. Retain both histories on each side, including the pass-through samples. Call the resulting outputs $U_t$ and $D_t$. [Appendix A](#appendix-a-cancellation-and-delay) derives the recurrence from the cancellation filter.

### Update or hold

With $I_{-1}=0$ and $\varepsilon=0.01$, the displayed USI is

$$
I_t=\begin{cases}
\dfrac{U_t-D_t}{U_t+D_t}, & U_t+D_t\ne0,\quad U_t>\varepsilon,\quad D_t>\varepsilon,\\[5pt]
I_{t-1}, & \text{otherwise}.
\end{cases}
$$

The nonzero-sum test is redundant for two finite strengths above the cutoff but is retained in the listing. A successful calculation has $|U_t-D_t|<U_t+D_t$, so the ratio lies strictly between −1 and +1 in exact arithmetic. Holding an earlier value preserves that property. No clipping is needed. On a fresh reading, $U_t/D_t=(1+I_t)/(1-I_t)$, which gives the three-to-one interpretation of +0.50.

The first accepted observation yields zero and primes the indicator. A held output still advances the previous price, both averages and both filters. A missing `NaN` sample instead returns `NaN` without advancing any state. Infinite inputs and nonfinite arithmetic are invalid. Reset clears the histories and the stored reading. [Appendix C](#appendix-c-worked-startup) gives a numerical example.

Equivalently, where the condition passes, the numerator is the filtered **signed change** and the denominator is the filtered **absolute change**. This follows from linearity before division. [Appendix B](#appendix-b-directional-movement-and-scale) derives the corresponding gate and explains why rescaling an input can change the result.

## Step response

The synthetic charts label successive samples one minute apart for display only. Index zero is midnight on January 1, 2000. All experiments start with a reset and run continuously across each transition. The upper trace is the input; the lower pane uses the same −1 to +1 references and line styles as Figure 1.

### A jump with no prior declines

![A step from 100 to 110 leaves all three USI traces exactly at zero.](assets/s04.svg)

*Figure 6. Samples 0–127 equal 100 and 128–383 equal 110. USI(14), USI(28) and USI(112) coincide.* [Interactive chart](assets/s04.html)

The downward path receives only zeros, so $D_t=0$ at every sample. The upward path responds, but the display never refreshes. All 384 outputs are zero for each setting. A rising ramp from reset has the same problem. Price-tracking measures such as percentage overshoot or time to reach 90% of the new price are undefined for this comparison.

### The same jump with an active history

Now alternate 99 and 100 for 512 observations, ending at 100. At index 512 jump to 110 and hold for 512 observations. The initial alternation gives both sides a recent history of movement; the three pre-jump readings are within $1.1\times10^{-8}$ of zero.

![The three readings rise at the same jump but stop at distinct positive levels while the price remains fixed.](assets/s05.svg)

*Figure 7. Last 32 alternating samples and all 512 samples at 110. The jump at 08:32 is offset zero.* [Interactive chart](assets/s05.html)

| Period | First reading at jump | Last refresh offset | Peak and final reading | Subsequent holds |
|---:|---:|---:|---:|---:|
| 14 | 0.4636 | 3 | 0.9787 | 508 |
| 28 | 0.3033 | 5 | 0.9603 | 506 |
| 112 | 0.0983 | 19 | 0.8985 | 492 |

For USI(28), $D_t$ falls from 0.0342 at offset 5 to −0.0178 at offset 6. The line stops moving because the filtered decline has become too small, not because the upward filter has settled. Neither side receives another nonzero change. Their responses decay toward zero while the last accepted ratio remains on display.

![Downward strength drops below the cutoff at offset six; both strengths decay but USI stays at its offset-five reading.](assets/gate-persistence.svg)

*Figure 8. Detail of Figure 7 for period 28. The upper dotted reference is 0.01 in price units. Shading starts at the first failed update after the jump.*

### When the price reverses

Replace the jump with 256 increments of +0.25 and then 256 of −0.25 after the same alternating history. Price peaks at 164 at index 767. Index 768 is the first lower sample, not the high itself.

![The index holds across much of each ramp and refreshes briefly around the change in direction.](assets/s06.svg)

*Figure 9. Last 544 samples of the reversal experiment. The first decline occurs at 12:48.* [Interactive chart](assets/s06.html)

Counting that decline as offset zero, the first refresh occurs at offsets 0, 1 and 2 for periods 14, 28 and 112. The first negative readings follow at offsets 3, 3 and 9. At the end of the decline the displays still read −0.5699, −0.7241 and −0.8983. Even the two settings that cross together retain different estimates of strength.

## Frequency response

### What one strength path passes

After startup, each path from raw strength to filtered strength is a fixed linear filter. A sinusoidal component at frequency $f$ cycles per sample emerges with its amplitude multiplied by the magnitude of the filter response. A magnitude of one preserves the amplitude; a magnitude above one amplifies it. This statement applies to a component of **strength**, not directly to the price waveform.

![The smoother has a peak above unity. Including the four-sample mean reduces that peak and introduces a null at one quarter cycle per sample.](assets/strength-path-response.svg)

*Figure 10. Magnitude versus frequency for each Ultimate Smoother alone and with preprocessing. The dotted curve below is the four-sample mean alone. The horizontal scale doubles in frequency at each tick.*

Four equally spaced samples of a four-sample sinusoid add to zero. The preliminary mean therefore cancels that component at $f=1/4$, whatever the smoother period. It also cancels alternating signs at $f=1/2$. On the plotted grid the combined paths reach peak magnitudes of 1.183, 1.247 and 1.270 for periods 14, 28 and 112. A filter that can amplify some components need not keep a nonnegative input nonnegative.

![The longer smoother has a higher group-delay peak at a lower frequency. Adding the four-sample mean shifts all three curves up by 1.5 samples.](assets/strength-path-delay.svg)

*Figure 11. Group delay of the linear stages, in samples, from 1/1024 to 1/8 cycle per sample. The plot stops before the first zero of the mean, where phase is undefined.*

Group delay describes the delay of a narrow band of neighboring frequencies. The smoother alone approaches zero delay at very low frequencies, but the preliminary mean adds 1.5 samples. The combined period-112 path reaches nearly 20 samples of group delay on this grid. Neither number predicts when USI will next cross zero. The change of sign, division and hold rule prevent a single linear response from describing the complete oscillator.

### Response to specified periodic prices

The next five studies apply a noiseless price waveform

$$
x_t=100+A\sin(2\pi t/T),\qquad 0\le t<2048.
$$

Here $T$ is the **input cycle length**, distinct from the smoother period $P$. Each trial repeats one sampled cycle and starts at 100 with positive slope. Measurements use the last 1,024 samples, always whole cycles. Across the trials, readings one cycle apart in this half differ by less than $2\times10^{-14}$. Repeating a constant held value also passes this test, so the refresh count is essential.

![With an eight-sample price cycle, all settings refresh continuously but the longest period produces the smallest oscillation.](assets/s07.svg)

*Figure 12. Period 8, amplitude 2. The last eight cycles are shown.* [Interactive chart](assets/s07.html)

At $T=8$ both sides contribute often enough for every reading to refresh. Increasing $P$ from 14 to 112 reduces the peak-to-peak range from 1.5065 to 0.1916. Slowing the price cycle produces a different ordering.

![At period 32, USI(14) resembles a square wave, USI(28) has long plateaus and USI(112) changes continuously.](assets/s08.svg)

*Figure 13. Period 32, amplitude 2. The last four cycles are shown.* [Interactive chart](assets/s08.html)

USI(14) refreshes only at cycle indices 10 and 26. At index 10, two observations after the price peak, the reading jumps **up** to +0.5781. At index 26, two observations after the trough, it jumps **down** to −0.5781. The newly admitted ratio still favors the preceding move. In contrast, USI(112) refreshes on every observation and has the largest range of the three. A shorter smoother has not produced a more current display.

![At period 128, the shorter two settings remain at zero; the longest holds alternating positive and negative levels.](assets/s09.svg)

*Figure 14. Period 128, amplitude 2. The last two cycles are shown. The 14 and 28 traces coincide at zero.* [Interactive chart](assets/s09.html)

Slowing the cycle at fixed amplitude reduces each price increment and separates the runs of gains and losses. At $T=128$ neither shorter setting passes the gate even once in the full trial. Period 112 admits just four updates per cycle in the measurement window.

| $T$ | $A$ | $P$ | Peak-to-peak USI | Refreshes per cycle | Longest hold, samples | Crossing offset, samples |
|---:|---:|---:|---:|---:|---:|---:|
| 8 | 2 | 14 | 1.5065 | 8 | 0 | 4 |
| 8 | 2 | 28 | 0.7643 | 8 | 0 | 4 |
| 8 | 2 | 112 | 0.1916 | 8 | 0 | 4 |
| 32 | 2 | 14 | 1.1562 | 2 | 15 | 18 |
| 32 | 2 | 28 | 0.7898 | 4 | 14 | 5 |
| 32 | 2 | 112 | 1.2408 | 32 | 0 | 9 |
| 128 | 2 | 14, 28 | 0 | 0 | 1,024 | — |
| 128 | 2 | 112 | 0.4422 | 4 | 62 | 13 |

Offsets count forward from a price peak to a downward crossing, or from a trough to an upward crossing, modulo one cycle. Both directions give the same offset here. An offset of 18 on a 32-sample cycle means the opposite extremum has already passed. It is a timing observation, not a phase-delay estimate. A dash means no crossing; 1,024 is the measurement horizon, not a bound on how long a hold can last.

### Changing amplitude without changing period

![Doubling price amplitude leaves the three USI traces visually unchanged from the period-32 baseline.](assets/s10.svg)

*Figure 15. Period 32, amplitude 4. Compare the final four cycles with Figure 13.* [Interactive chart](assets/s10.html)

Doubling the amplitude from 2 to 4 leaves the measured refresh patterns unchanged. Across all three settings, the largest pointwise USI difference in the measurement window is less than $1.1\times10^{-14}$. The same cancellation of scale does not hold for an arbitrarily small input.

![The price still oscillates around 100 at amplitude 0.05, but all three USI traces stay at zero.](assets/s11.svg)

*Figure 16. Period 32, amplitude 0.05. All three readings coincide at zero over the final four cycles.* [Interactive chart](assets/s11.html)

With amplitude 0.05, all three settings record zero refreshes, zero range and no crossing in the last 1,024 observations. The largest possible one-step change is $2A\sin(\pi/T)\approx0.00980$. That alone does not prove the result because the smoother can amplify components. The measured filtered strengths establish that the two tests never pass together.

## Interpretation and limitations

A sign change tells when the **displayed** balance changed sides. Its absence can mean that the same side continues to dominate or that a new comparison is unavailable. Neither the current price nor the oscillator line alone distinguishes those cases. Inspecting both filtered strengths, or reconstructing them from the same history, does.

The ANT example shows fewer crossings at the longer period. The periodic experiments show why this does not establish a universal ordering of responsiveness. The longer filter sometimes preserves enough of the weaker side to allow a fresh calculation when the shorter filters cannot. Period selection changes both the filtered values and the occasions on which they can be compared.

Price denomination and sampling interval matter. Quoting the same path in cents rather than dollars changes the meaning of 0.01. Sampling less often changes the sequence of differences, including which rises and declines cancel within a sample. A comparison across instruments should establish comparable input units, histories and refresh rates before interpreting equal index values as equal evidence. A trading rule would additionally require a specified execution time, costs and out-of-sample evaluation. The crossing counts here measure none of those.

## References

[BibTeX](references.bib)

Ehlers, J. F. (2022, January). (Yet another) improved RSI. *Technical Analysis of Stocks & Commodities, 40*(1), 26–28. [Publisher record](https://store.traders.com/stcov402yani.html)

Ehlers, J. F. (2024a, April). The ultimate smoother. *Technical Analysis of Stocks & Commodities, 42*(4), 8–15. [Publisher record](https://store.traders.com/stcov428ulsm.html)

Ehlers, J. F. (2024b, November). Ultimate strength index (USI). *Technical Analysis of Stocks & Commodities, 42*(11), 8–12. [Publisher record](https://store.traders.com/stcov428ulst.html)

Technical Analysis, Inc. (2024, November). Traders’ tips. *Technical Analysis of Stocks & Commodities, 42*(11), 46–52. [Publisher record](https://store.traders.com/stcov424trti8.html)

Wilder, J. W., Jr. (1978). *New concepts in technical trading systems*. Trend Research. [Book record](https://books.google.com/books/about/New_Concepts_in_Technical_Trading_System.html?id=WesJAQAAMAAJ)

## Appendix A. Cancellation and delay

Let $q=z^{-1}$ denote a one-sample delay. For the steady-state linear path, subtract the two-pole high-pass response from the unchanged input (Ehlers, 2024a):

$$
\begin{aligned}
H_{\rm US}(q)&=1-\frac{c_1(1-q)^2}{1-c_2q-c_3q^2}\\
&=\frac{(1-c_1)+(2c_1-c_2)q-(c_1+c_3)q^2}{1-c_2q-c_3q^2}.
\end{aligned}
$$

Multiplying the output by the denominator and moving its delayed terms to the right gives [the two-filter recurrence](#the-two-filters). The poles in the $z$ plane are $ae^{\pm i\theta}$. Since $0<a<1$, past disturbances decay. This transfer function does not prescribe the first three pass-through samples.

At $q=1$ the subtracted term vanishes. At $q=-1$ it equals one because $4c_1=1+c_2-c_3$. Thus the smoother passes a constant and rejects an alternation. With $q=e^{-i\omega}$ and $\omega=2\pi f$, the subtracted term vanishes quadratically as $\omega$ approaches zero. The limiting phase slope, and hence the smoother’s limiting group delay, is zero.

The preliminary average factors into two pairs:

$$
H_4(q)=\frac{(1+q)(1+q^2)}{4}
=e^{-3i\omega/2}\cos(\omega/2)\cos\omega,\qquad H_{\rm path}=H_4H_{\rm US}.
$$

Between zeros the real cosine factors have constant sign. The phase of the mean therefore has slope $-3/2$. Group delay $-d\arg H/d\omega$ adds under multiplication, giving the 1.5-sample difference in Figure 11. The figures sample 128 points per octave and estimate the smoother’s phase derivative from the phase of the ratio at $f\pm10^{-7}$ cycles per sample, divided by the angular frequency separation with a minus sign.

## Appendix B. Directional movement and scale

Let $\mathcal F$ include the four-sample mean, smoother and their common linear initialization. The two identities $SU-SD=\Delta$ and $SU+SD=|\Delta|$ imply

$$
N_t=\mathcal F(\Delta)_t=U_t-D_t,\qquad
M_t=\mathcal F(|\Delta|)_t=U_t+D_t.
$$

Recover the two strengths as $(M_t+N_t)/2$ and $(M_t-N_t)/2$. The smaller is $(M_t-|N_t|)/2$. Consequently the [refresh condition](#update-or-hold) in exact arithmetic is

$$
M_t>|N_t|+2\varepsilon.
$$

Only then is $I_t=N_t/M_t$. For a translated and positively rescaled input $x'_t=b+s x_t$, both $M_t$ and $N_t$ acquire the factor $s$. The ratio cancels it, but the condition becomes $M_t>|N_t|+2\varepsilon/s$. This is the source of the contrast between Figures 15 and 16. For numerical reproduction, evaluate the two original strength paths directly: near equality, rearranged floating-point expressions can select different branches.

## Appendix C. Worked startup

For $P=14$, the coefficients $(c_1,c_2,c_3)$ are approximately $(0.72838446,1.38344207,-0.53009578)$. The following sequence uses full precision internally. The first row establishes the baseline; the fourth is the first recursive update.

| Index | Price | $SU$ | $SD$ | $A^u$ | $A^d$ | $U$ | $D$ | USI |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 0 | 100 | 0 | 0 | 0 | 0 | 0 | 0 | 0 (held) |
| 1 | 102 | 2 | 0 | 0.50 | 0 | 0.50 | 0 | 0 (held) |
| 2 | 101 | 0 | 1 | 0.50 | 0.25 | 0.50 | 0.25 | 0.333333 |
| 3 | 103 | 2 | 0 | 1.00 | 0.25 | 0.635808 | 0.432096 | 0.190758 |

At index 2, the ratio is $(0.50-0.25)/(0.50+0.25)=1/3$. At index 3, the downward average stays at 0.25 while its filtered value rises. The index falls even though the price rises. This is an effect of the [recursive histories](#the-two-filters).

The strict boundary can be tested before recursion. From reset, prices $(0,0.04,-0.04)$ give strengths $(0.01,0.02)$ at index 2. The output holds at zero. Prices $(0,0.0404,-0.0396)$ instead give $(0.0101,0.02)$ and a fresh reading of approximately −0.328904.

## Appendix D. Published and platform variants

The November listings differ even where they share the same indicator name (Ehlers, 2024b; Technical Analysis, Inc., 2024, accompanying platform code).

| Listing | Distinguishing choices |
|---|---|
| Article and TradeStation | Length 14; four-sample averages; strict 0.01 tests and previous-value retention. The exponent uses 1.414 and 3.14159, while the cosine takes degrees. Recursion starts at one-based `CurrentBar` 4. |
| TradingView, PineCoders | The input control starts at 28. The threshold is the instrument’s minimum tick. The smoother switches to recursion at zero-based index 4. |
| NinjaTrader | Skips the first price, uses an initially partial-window mean and starts the smoother recurrence at zero-based index 4. Retains the strict 0.01 tests. |
| zpano, plotted here | Uses full-precision square root and pi, zero-filled strength histories, a fixed divisor of four and recursion from zero-based index 3. The first input is a baseline, not a change from price zero. |

The explicit seed makes a standalone record reproducible; it does not reconstruct any chart platform’s undisclosed prehistory. Identical period labels do not guarantee identical readings.

## Appendix E. Reproducing the figures

From the repository root, with Go, Python 3.10+, Node.js and a locally resolvable Playwright installation with Chromium:

```bash
(cd go && go build ./cmd/istudy)
cd notes/indicators/john-ehlers/ultimate-strength-index
bash assets/run.sh --svg
```

Omit `--svg` to rebuild the HTML, numerical checks and original diagrams without a browser. The [runner](assets/run.sh) regenerates the scalar CSVs from [the exact recipes](assets/inputs.py), runs the numbered study settings, then invokes [the independent calculations](assets/analysis.py) and [diagram generator](assets/figures.py). The second line in `s03` is shifted by the runner after calculation, leaving the first two exported points unavailable. Running that settings file alone does not apply the shift.

The checker replays the full price histories, compares the saved chart values and timestamps, and measures the gates independently of the plotted line. For the RSIH control it weights the latest 14 changes, newest first, by $1-\cos(2\pi k/15)$ for $k=1,\ldots,14$, then divides the signed weighted sum by the absolute-movement weighted sum, retaining the prior reading if the latter is zero (Ehlers, 2022). The interactive files contain the chart data and viewer; the CSVs and scripts are needed for regeneration, not viewing.
