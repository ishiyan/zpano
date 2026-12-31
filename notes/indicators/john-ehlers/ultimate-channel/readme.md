# Ultimate Channel (ULCH)

The Ultimate Channel measures two things about a price series: its smoothed level and the range it has recently covered from one bar to the next. One [Ultimate Smoother](../ultimate-smoother/readme.md) filters closing prices. Another filters **true range**, the span needed to include both the current high–low interval and the previous close. Adding and subtracting a multiple of this second reading gives the channel boundaries. All four readings are in price units.

The channel for a completed bar includes that bar. A close outside the channel therefore compares price with boundaries that have already responded to the move. Comparing the same close with yesterday’s boundaries answers a different question.

## History and development

In April 2024, John F. Ehlers described a way to smooth a series by subtracting an estimate of its rapid fluctuations. The aim was to reduce the delay in tracking slower movements (Ehlers, 2024b). In May he applied the construction to two familiar price envelopes (Ehlers, 2024a).

The version of the Keltner Channel that Ehlers took as his starting point used an exponential moving average for the center and average true range for the width. He replaced **both** averaging operations with Ultimate Smoothers, retaining separate periods. He called the second output smooth true range (STR). It is not Wilder’s average true range with a different name: the filters assign different weights to the same range observations (Ehlers, n.d.-a, Code Listing 1).

The companion [Ultimate Bands](../ultimate-bands/readme.md) use the same center but measure the root mean square of recent differences between each close and its own smoothed value. That distinction matters even when the two envelopes look alike. Widening a bar without changing its close can widen the Channel while leaving the Bands unchanged (Ehlers, n.d.-a, Code Listing 2).

## Purpose and trading applications

The slope of the center describes the direction of the filtered price. The STR pane shows how the scale of movement is changing. Reading the two together helps distinguish a price move away from the center from a boundary moving toward the price.

![SPY rises across the sample, with several closes below the lower line. The range expands in February even as the center resumes its rise.](assets/s01.svg)

*Figure 1. SPDR S&P 500 ETF Trust (SPY), 93 daily bars, November 1, 2023–March 15, 2024. Raw prices in dollars per share from McAllister (2024), with 128 earlier sessions for initialization. The solid center and STR use periods of 20 bars. Dashed boundaries are one STR from the center.* [Interactive chart](assets/s01.html)

Ehlers (n.d.-a, “Use and Application”) suggested following the direction of the smoother and treating a break through the opposite boundary as a possible exit. On December 29, the center rose from 477.39 to 477.62 while SPY closed at 475.31, just below the new lower boundary of 475.34. The close remained below the lower line through January 4, when it reached 467.28. A close-based rule could register the first break only once the December 29 bar was complete.

On November 24 the close also passed below a rising channel, but **the price went up**. Since the previous session on November 22, the close had risen from 455.02 to 455.30. The center rose by 0.76 and STR fell by 0.55. Together they lifted the lower boundary from 454.30 to 455.61, overtaking the close. A downside crossing alone does not establish a fall in price. Figure 6 enlarges this interval.

## Intuition

### What the range includes

Imagine placing the jaws of a caliper at the day’s high and low, then opening one jaw just far enough to include yesterday’s close. If that close is already inside the bar, neither jaw moves. A gap above the close extends the lower end; a gap below it extends the upper end.

![A prior close of 100 lies inside 98–102, below 110–112 and above 88–90. Both gaps extend a two-unit bar to twelve units.](assets/true-range.svg)

*Figure 2. Three illustrative bars on the same price scale. Blue marks the observed interval, dashed amber its extension to the previous close, and the green bracket the true range.*

The two gaps in Figure 2 have opposite directions but identical true ranges. The span also says nothing about how often price traversed the interval, or whether any trade occurred inside the gap. It measures the extent of the move, not the distance traveled along the intrabar path.

### What the filters remember

![The close goes to one smoother and the true range to another. Only the range output is multiplied before the two outputs are combined.](assets/channel-construction.svg)

*Figure 3. Calculation for the default closing-price input. The two histories remain separate even when their periods are equal.*

Each smoother behaves like a damped measuring instrument. After its input jumps and stops, the reading can pass the new level, reverse and settle. The two instruments can receive very different disturbances from one event. A jump to a new, perfectly steady price permanently changes the level but gives the range instrument just one jolt. Conversely, repeated wide bars that always close at the same price disturb only the range instrument.

The analogy has a limit. A physical caliper cannot open to a negative distance. The filter can produce a negative estimate after an abrupt contraction because it subtracts a fluctuating component from its input. The distinction becomes visible in Figure 9.

## Parameters

The example in Ehlers (n.d.-a, Figure 1) and the library defaults both use $(P,R,m)=(20,20,1)$. The periods set coefficients, not counts of observations to retain. A period of 10.5 is valid; a period of 1 is a permitted numerical limit, not a resolvable one-bar cycle.

| Setting | Domain and units | Default | Effect |
|---|---|---|---|
| `length` $P$ | Finite real ≥ 1, bars | 20 | Controls the response of the center to price changes. |
| `strLength` $R$ | Finite real ≥ 1, bars | 20 | Controls the response of STR to changes in range. |
| `numStrs` $m$ | Finite real ≥ 0, dimensionless | 1 | Multiplies the signed displacement without changing either filter. |
| `barComponent` $x_t$ | Supported bar component | Close | Selects the center input only. The range still uses the actual high, low and previous close. |

### Changing the center period

![The five-bar center turns down sooner around the new year than the sixty-bar center. There is only one STR trace.](assets/s03.svg)

*Figure 4. Same SPY bars and history as Figure 1. Center periods 5 (short dashes), 20 (solid) and 60 (long dashes), with $R=20$ and $m=1$. Both panes use dollars per share.* [Interactive chart](assets/s03.html)

From December 28 to 29 the five-bar center fell from 477.24 to 476.18. The 20- and 60-bar centers were still rising. By January 4 the three estimates were 466.56, 472.12 and 478.67 against a close of 467.28. Changing $P$ can therefore change even the sign of the slope. It cannot alter STR, shown once for all three settings.

### Changing the range period

![The short-period STR responds sharply to the February 22 gap. The two longer-period readings continue to rise the next day.](assets/s04.svg)

*Figure 5. SPY, same interval and units. The common center uses $P=20$. The lower pane compares $R=5,20,60$ with the line patterns of Figure 4; $m=1$.* [Interactive chart](assets/s04.html)

On February 22 true range was 11.28. The next day it was just 3.03. The five-bar STR eased from 8.08 to 7.89, but the 20-bar reading climbed from 5.85 to 6.55 and the 60-bar reading from 5.10 to 5.45. A rising STR need not mean the latest bar covered more ground than its predecessor.

### Changing the multiplier

![The November 14 close clears the inner upper line but not the other two. On November 24 the lower one-STR boundary moves above the close.](assets/s05.svg)

*Figure 6. SPY, November 8–December 1, 2023, enlarged from the same run. The dotted center and STR use 20 bars. Boundary pairs are at 0.5 (short dashes), 1 (solid) and 2 (long dashes) times STR, in dollars per share.* [Interactive chart](assets/s05.html)

On November 14 the close of 448.73 exceeded the half-STR upper line at 447.30, but not the one-STR line at 449.92 or the two-STR line at 455.15. The multiplier changes the threshold, not the estimate of movement. With $m=0$ both lines coincide with the center and the STR reading remains available.

## Mathematical formulation

### From a bar to a range

Index valid bars by $t=0,1,\ldots$. Let $H_t,L_t,C_t$ denote the current high, low and close. For the published channel the center input is $x_t=C_t$. Without a preceding close, the standalone calculation starts with $\mathrm{TR}_0=H_0-L_0$. Subsequently the smallest interval containing the current bar and the previous close has length

$$
\mathrm{TR}_t=\max(H_t,C_{t-1})-\min(L_t,C_{t-1}).
$$

If the previous close is below the low, the length is $H_t-C_{t-1}$; if above the high, it is $C_{t-1}-L_t$. Otherwise it is $H_t-L_t$. Taking the largest of the three possible pairwise distances gives the equivalent expression

$$
\mathrm{TR}_t=\max\bigl(H_t-L_t,\;|H_t-C_{t-1}|,\;|L_t-C_{t-1}|\bigr).
$$

For example, on November 14 SPY traded from 446.09 to 450.06 after a close of 440.19. The bar spanned 3.97, but the true range was $450.06-440.19=9.87$. With prior filter history the resulting 20-bar STR was 5.2322, not 9.87.

### One smoothing operation

Write $y_t=\mathcal U_Q(v)_t$ for a smoother applied to the stream $v$ with period $Q$. Its coefficients are

$$
\begin{aligned}
\theta &= \sqrt{2}\,\pi/Q, & a &= e^{-\theta},\\
c_2 &= 2a\cos\theta, & c_3 &= -a^2, & c_1 &= (1+c_2-c_3)/4.
\end{aligned}
$$

For $t=0,1,2$, return $y_t=v_t$ and store both input and output history. Beginning with the fourth valid sample, use

$$
\begin{aligned}
y_t={}&(1-c_1)v_t+(2c_1-c_2)v_{t-1}-(c_1+c_3)v_{t-2}\\
      &+c_2y_{t-1}+c_3y_{t-2}.
\end{aligned}
$$

The first line uses inputs; the second uses earlier **outputs**. The final coefficient $c_3$ is already negative. [Appendix A](#appendix-a-the-complementary-smoother) derives this recurrence by subtracting a highpass estimate. The library uses full-precision $\sqrt{2}$ and $\pi$ in radians rather than the printed 1.414 and 3.14159 and degree-based cosine (Ehlers, n.d.-b, Code Listing 5).

### From two readings to two boundaries

Advance each history once. The center $M_t$ and smoothed true range $S_t$ give the named upper and lower outputs $U_t$ and $D_t$:

$$
\begin{aligned}
M_t&=\mathcal U_P(x)_t, & S_t&=\mathcal U_R(\mathrm{TR})_t,\\
U_t&=M_t+mS_t, & D_t&=M_t-mS_t.
\end{aligned}
$$

Save $C_t$ for the next bar only after computing the current range. On November 14, $M_t=444.6888$ and $S_t=5.2322$ to four decimals. With $m=1$, the boundaries were 449.92 and 439.46. The pair determines its midpoint and signed separation:

$$
\frac{U_t+D_t}{2}=M_t,\qquad U_t-D_t=2mS_t.
$$

The geometric width is $2m|S_t|$. When $m>0$ and $S_t<0$, the output called upper lies **below** the output called lower. Sorting the pair gives a drawable interval but loses the sign. Clamping STR to zero would instead erase the interval. The two operations are not equivalent.

### Availability and exceptional inputs

All four numbers are available on the first valid bar. For example, the first two bars in Figure 2, taken consecutively with closes of 100 and 111, give $(M,S,U,D)=(100,4,104,96)$ and $(111,12,123,99)$ at unit multiplier. The first three readings initialize the filters; immediate availability does not imply that earlier history would have made no difference.

The library requires $L_t\le C_t\le H_t$. A missing required value (`NaN`) returns unavailable readings without advancing either history or replacing the previous close. The next valid bar therefore spans any intervening gap. Infinite values, invalid ordering and arithmetic overflow are errors. Reset clears both histories and the previous close. Appending completed bars does not revise earlier readings; restarting with a different history can change them.

Scalar, quote and trade updates treat the selected value as high, low and close together. After the first bar this gives an absolute change, not an observed high–low range. The quote and trade defaults are midpoint and trade price. A nonprice component such as volume is not dimensionally compatible with a price range in a bar-based channel.

## Step response

### A new price level

For the first 128 synthetic bars, open, high, low and close are all 100. At index 128 they all rise to 110 and stay there for 256 bars. The change has offset zero. There is no reset. The center receives a permanent step of 10, but true range is 10 only on the jump bar and zero everywhere else.

![Three centers overshoot 110 at different times. The common range response peaks one bar after the price jump, then briefly falls below zero.](assets/s02.svg)

*Figure 7. Price step, $P=5,20,60$ with $R=20$ and $m=1$. The upper pane shows price and centers; the lower shows STR. Dates on the synthetic charts are index labels, not market sessions. The view enlarges the transition; measurements use the full record.* [Interactive chart](assets/s02.html)

| $P$ | Center at offset 0 | Highest center | Peak offset | Overshoot | Settling offset |
|---:|---:|---:|---:|---:|---:|
| 5 | 105.7807 | 112.0312 | 1 | 20.31% | 4 |
| 20 | 101.9912 | 112.0713 | 7 | 20.71% | 16 |
| 60 | 100.7137 | 112.0789 | 21 | 20.79% | 47 |

Every center moves on the jump bar. Overshoot is the excess above 110 as a percentage of the ten-unit change. Settling is the first offset from which every remaining reading through offset 255 lies within $110\pm0.20$. Increasing the period moves the peak much later without materially reducing its height in this test.

The first STR is 1.9912 on the jump bar. It peaks at 3.5059 one bar later, dips to −0.2960 at offset 11 and stays within 0.20 of zero from offset 14. The delayed maximum does not mark a second price jump. With $P=R=20$ the difference between consecutive center readings equals STR in this particular experiment: the input to the range filter is exactly the first difference of the increasing step. A falling step would give the same range pulse but the opposite price change.

### A new range at the same price

Now hold the open and close at 100. For 128 bars the high and low are 101 and 99. For the next 256 they are 105 and 95. Every previous close is inside its next bar, so true range steps from 2 to 10 without a gap.

![The bars extend farther above and below an unchanged center. All three smoothed ranges overshoot 10 before settling.](assets/s06.svg)

*Figure 8. Sustained expansion at offset zero. Center period 20, range periods 5, 20 and 60, multiplier 1. The vertical strokes show high and low; all values are in price units.* [Interactive chart](assets/s06.html)

| $R$ | STR at offset 0 | Highest STR | Peak offset | Settling offset |
|---:|---:|---:|---:|---:|
| 5 | 6.6246 | 11.6250 | 1 | 4 |
| 20 | 3.5930 | 11.6570 | 7 | 16 |
| 60 | 2.5710 | 11.6631 | 21 | 47 |

The center stays at 100. Here the settling tolerance is 0.16, again 2% of the change. The offsets agree with Figure 7 because each matched pair of filters receives the same step shape, just shifted and scaled. The final boundaries are 110 and 90 even though every close is 100. Ultimate Bands on the same closing prices would have zero tracking error throughout.

### When the boundaries exchange places

For 50 bars set the high to 150 and the low to 50, then set both to 100 for 80 bars. The open and close remain 100. The default STR now responds to a downward step from 100 to zero.

![The named upper line crosses below the lower line as STR becomes negative. The shaded interval continues to span the two lines.](assets/s07.svg)

*Figure 9. Range contraction at index 50, $(P,R,m)=(20,20,1)$. The short-dashed line is the named upper output, the long-dashed line the lower output. The fill uses ordered endpoints. The lower pane retains the sign of STR.* [Interactive chart](assets/s07.html)

STR drops to 80.0881 at offset zero, first becomes negative at offset 4 and reaches −20.7129 at offset 7. The 20.71% overshoot from Figure 7 now appears **below zero**. At that minimum the named upper value is 79.2871 and the named lower value is 120.7129. The graphical band spans 79.2871 to 120.7129 in ascending order. From offset 16 through 79, STR stays within two units of zero.

The shaded channel appears to expand again after it pinches shut. Not a single bar in that expansion has a nonzero range. It is the filter’s response to the earlier contraction.

## Frequency response

Each smoother has a linear frequency response after initialization. The transformation from a price path to true range does not: reversing a price movement can leave its range unchanged. A single gain and phase curve cannot describe the complete channel. The following comparisons use specified periodic inputs instead.

Let all four prices on each bar equal $C_t=100+A\cos(2\pi t/T)$, where $T$ is the input cycle in bars, distinct from the two filter periods. True range after the first bar is $|C_t-C_{t-1}|$. Taking the absolute value folds the downward half of the movement upward. For the even cycles used here, range repeats twice per price cycle. [Appendix B](#appendix-b-true-range-under-periodic-excitation) derives the waveform and its mean.

![Ten price cycles appear above twenty shorter oscillations in smoothed range. The five-bar range trace has the largest swing.](assets/s08.svg)

*Figure 10. Eight-bar cosine, amplitude 4 about 100. The upper pane compares the input with the 20-bar center. The lower pane shows STR for $R=5,20,60$; $m=1$. The view shows the final 80 bars.* [Interactive chart](assets/s08.html)

![With a 64-bar price cycle the center swings slightly farther than the price. The 20-bar range trace dips below zero near turns.](assets/s09.svg)

*Figure 11. Same experiment with a 64-bar cycle, enlarged to the final 256 bars. The two charts have different vertical scales. Compare amplitudes in price units using the table.* [Interactive chart](assets/s09.html)

Each run contains 1,024 bars. Measurements discard the first 512, leaving 64 complete short cycles or eight long ones. The center column gives the amplitude at the driving frequency; the final three columns give STR amplitudes at **twice** that frequency. These are sinusoidal components, not half the measured peak-to-peak range.

| Cycle $T$ | Center amplitude | Mean STR, all $R$ | STR amplitude, $R=5$ | $R=20$ | $R=60$ |
|---:|---:|---:|---:|---:|---:|
| 8 | 2.2100 | 2.0000 | 1.0673 | 0.2638 | 0.0869 |
| 64 | 4.3520 | 0.2500 | 0.1704 | 0.2066 | 0.1287 |

The short cycle traverses the same price distance in one eighth the time. Its mean range is consequently eight times larger. The center attenuates the eight-bar oscillation but amplifies the 64-bar one slightly. Likewise, at the 32-bar range cycle in Figure 11, the 20-bar smoother produces a larger component than the five-bar smoother. Increasing the period does not reduce the response at every frequency.

In Figure 11 the 20-bar STR reaches −0.0096 despite nonnegative raw ranges. In both studies the STR component at the original price frequency is below $10^{-12}$ price units. Repeating each run at amplitude 1 divides the STR series and the center’s excursions from 100 by four. This scaling holds for these inputs; it does not restore the sign discarded by the absolute value.

## Interpretation and limitations

A boundary moves for two reasons. For the lower line, $\Delta D_t=\Delta M_t-m\Delta S_t$. A rising center and a contracting positive STR reinforce each other, as on November 24. For the upper line the same changes oppose each other. A chart of the boundaries alone can obscure which measurement changed.

Three distinctions limit what a crossing can establish:

- **Range and direction.** A gap in either direction can increase STR. The size of a gap also depends on the session boundary, the bar interval and whether prices have been adjusted consistently. These studies use raw prices, not total returns.
- **Signed reading and visible width.** During an inversion the fill can widen while STR falls. A rule that compares with the named lower line is then different from one that compares with the lesser endpoint.
- **Distance and probability.** One STR measures a filtered price span. It is neither a standard deviation nor a confidence limit. Doubling the multiplier doubles the displacement, not a probability of containment.

The SPY examples describe selected observations. Evaluating an exit rule would also require a position definition, a crossing convention, executable prices, costs and evidence outside the illustration period. Neither the low-frequency behavior of the smoother nor a same-bar crossing supplies those results.

## References

[BibTeX](references.bib)

Ehlers, J. (n.d.-a). *Ultimate channel and ultimate bands*. MESA Software. [Author manuscript](https://www.mesasoftware.com/papers/UltimateChannel.pdf)

Ehlers, J. (n.d.-b). *The ultimate smoother*. MESA Software. [Author manuscript](https://www.mesasoftware.com/papers/UltimateSmoother.pdf)

Ehlers, J. F. (2024a, May). Ultimate channels and ultimate bands. *Technical Analysis of Stocks & Commodities, 42*(5), 8–11. [Publisher record](https://store.traders.com/stcov428ulch.html)

Ehlers, J. F. (2024b, April). The ultimate smoother. *Technical Analysis of Stocks & Commodities, 42*(4), 8–15. [Publisher record](https://store.traders.com/stcov428ulsm.html)

McAllister, R. (2024, May). *EhlersUltimateChannelsAndBands.xlsm* [Excel workbook]. Technical Analysis, Inc. [Original workbook](https://www.traders.com/Documentation/FEEDbk_docs/2024/05/images/code/EhlersUltimateChannelsAndBands.xlsm) · [Data used here](assets/spy-daily.csv)

Technical Analysis, Inc. (2024, May). Traders’ tips. *Technical Analysis of Stocks & Commodities, 42*(5), 42–48. [Publisher record](https://store.traders.com/stcov424trti4.html)

## Appendix A. The complementary smoother

The construction in [One smoothing operation](#one-smoothing-operation) subtracts the highpass output $h_t$ from the input $v_t$. The highpass starts at zero for the three pass-through samples. Its recurrence is driven by a second difference (Ehlers, n.d.-b, Code Listings 3 and 5):

$$
h_t=c_1(v_t-2v_{t-1}+v_{t-2})+c_2h_{t-1}+c_3h_{t-2}.
$$

Substitute $h_{t-k}=v_{t-k}-y_{t-k}$ for both past outputs into $y_t=v_t-h_t$. The weights on the three inputs become $1-c_1$, $2c_1-c_2$ and $-(c_1+c_3)$; the output feedback terms retain $c_2,c_3$. This gives the combined recurrence in the body without computing a separate highpass stream.

For the linear recurrence with zero initial state, let $z^{-1}$ mean one bar of delay. Collecting terms gives

$$
H_Q(z)=1-\frac{c_1(1-z^{-1})^2}{1-c_2z^{-1}-c_3z^{-2}}.
$$

The denominator factors as $(1-ae^{i\theta}z^{-1})(1-ae^{-i\theta}z^{-1})$. The two poles have magnitude $a=e^{-\theta}<1$ in exact arithmetic. A disturbance can oscillate while its envelope decays as $a^k$ after $k$ bars. The envelope falls by a factor of $e$ in $Q/(\sqrt{2}\pi)$ bars. That decay scale is not a priming requirement or a settling time.

For a constant input, $z=1$ makes the subtracted numerator zero, so $H_Q(1)=1$. For a two-bar alternation, $z=-1$ makes the subtracted fraction $4c_1/(1+c_2-c_3)=1$, so $H_Q(-1)=0$. Near zero angular frequency $\omega$, the squared difference gives

$$
H_Q(e^{i\omega})=1+O(\omega^2),\qquad
\lim_{\omega\to0}-\frac{d}{d\omega}\arg H_Q(e^{i\omega})=0.
$$

This is zero **limiting group delay**: the slope of phase tends to zero for very slow oscillations. It is not zero delay at every period. Nor does the formula bound the gain by one. The step peaks in Figure 7 and the 64-bar center amplitude in Figure 11 illustrate the consequences.

## Appendix B. True range under periodic excitation

For the [periodic studies](#frequency-response) let $\omega=2\pi/T$. With high and low equal to the close, subtraction of adjacent cosines gives, for $t\ge1$,

$$
\begin{aligned}
C_t-C_{t-1}&=-2A\sin(\omega/2)\sin(\omega t-\omega/2),\\
\mathrm{TR}_t&=2|A\sin(\omega/2)|\,|\sin(\omega t-\omega/2)|.
\end{aligned}
$$

Advancing $T/2$ samples changes the sign of the inner sine but leaves its absolute value unchanged. For these even, integer periods and zero starting phase the samples include both extrema. From peak to trough they travel $2A$ in one direction and then $2A$ back. Thus the mean absolute change over a complete cycle is $4A/T$ for $A\ge0$. The unity constant gain in Appendix A preserves this mean after transients. With $A=4$, this predicts 2 and 0.25, as observed. A different sampling phase need not include the extrema; a nonzero intrabar range can change the calculation entirely.

For $N$ samples covering whole cycles, the amplitude reported for period $q>2$ is

$$
B(q)=\frac{2}{N}\left|\sum_{k=0}^{N-1}(y_k-\bar y)e^{-2\pi i k/q}\right|.
$$

Here $N=512$, $q=T$ for the center and $q=T/2$ for STR. The constant term cancels over whole cycles. The absolute value in the range calculation can also produce higher harmonics; $B(T/2)$ describes just one component.

## Appendix C. Versions and reproduction

The May TradeStation listing uses the previous close directly and starts the smoother recurrence on one-based bar 4. The accompanying TradingView Pine v5 listing uses `ta.tr`, a 1.414 approximation and recursion from zero-based index 4. The extra pass-through sample and platform history can change early readings (Technical Analysis, Inc., 2024, TradeStation and TradingView sections). The references use the publisher’s May pagination, 8–11; the archived transcription begins on page 9. The two MESA manuscripts carry no publication date.

The `ultimateChannel` factory returns center, STR, named upper, named lower and ordered band, in that order. See the [Go implementation](../../../../go/indicators/johnehlers/ultimatechannel/ultimatechannel.go), [TypeScript implementation](../../../../ts/indicators/john-ehlers/ultimate-channel/ultimate-channel.ts) and [boundary reversal test](../../../../ts/indicators/john-ehlers/ultimate-channel/ultimate-channel.spec.ts). The charts suppress duplicate outputs except where the shaded band and signed lines convey different information.

The [SPY extract](assets/spy-daily.csv) comes from the archived May spreadsheet (McAllister, 2024), sheet `InputPriceData`, cells `B16:G236`, reversed into chronological order. The columns are date, raw open, high, low, close and volume. Volume does not enter the indicator. The first 128 observations begin May 1, 2023. Each market study processes all 221 rows before displaying the last 93 or a selection within them. Changing the view does not restart the filters.

From the repository root, with Go, Node.js and Python 3.10 or later:

```bash
(cd go && go build -o istudy ./cmd/istudy)
cd notes/indicators/john-ehlers/ultimate-channel
bash assets/run.sh --svg
python3 assets/measure.py
```

The [runner](assets/run.sh) regenerates the synthetic bars and builds standalone HTML charts from the numbered JSON settings. SVG export requires Node-resolvable Playwright and Chromium; omit `--svg` for HTML alone. The [input generator](assets/inputs.py) needs no workbook for a normal run. To recreate the market extract, pass the archived March 15, 2024 data snapshot as the single argument to `python3 assets/inputs.py`. It reads saved worksheet values without executing macros.

The [measurement script](assets/measure.py) runs the studies in a temporary directory, checks dates and scalar readings against the three-distance range formula and complementary highpass, verifies the ordered band, and repeats the zero-multiplier and unit-amplitude controls. The absolute tolerance of $10^{-11}$ price units allows for different arithmetic order in the equivalent recurrences. Reported readings use the samples, not interpolated chart positions.
