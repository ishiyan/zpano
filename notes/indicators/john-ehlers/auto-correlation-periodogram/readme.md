# Autocorrelation Periodogram (ACP)

John Ehlers’ **Autocorrelation Periodogram** estimates how many observations make up a recurring price movement. At each sample it compares filtered prices with delayed copies of themselves, then looks for repetition **across delays**. The result is a column of relative intensities, one for each candidate period, and a separate estimate of the dominant cycle in samples.

The distinction matters. In the market example below, two settings give their highest intensity to period 10 at the same instant. One reports a dominant cycle of 9.70 samples, the other 17.95. The line is a weighted average of qualifying periods, not the location of the brightest cell.

The default here is the September 2016 article profile. The corrected book profile uses a different filter and can retain a previous estimate even when no period currently qualifies. Both use the latest accepted observation and earlier data only. Appending observations does not revise earlier outputs.

## History and development

In *Cycle Analytics for Traders*, Ehlers (2013, chapter 8, pp. 102–109) moved from displaying correlations at successive lags to estimating the periods present in those correlations. In Listing 8-2 the vertical coordinate is a **delay**. In Listing 8-3 it is a **candidate cycle length**. A delay of 24 samples can give strong agreement for a 12-sample oscillation as well as a 24-sample one. The periodogram uses the pattern across many delays to distinguish them.

In *Measuring Market Cycles*, Ehlers (2016) applied the estimate to the choice of indicator lengths. The [EasyLanguage sidebar](https://traders.com/files/Ehlers1609.html) uses a one-pole high-pass filter, starts the spectrum at eight samples and normalizes against the strongest bin on the current observation. The book's two-pole filter, ten-sample lower bound and slowly decaying reference level produce a different measurement. [Appendix B](#appendix-b-source-choices) separates these choices from implementation conventions.

## Purpose and trading applications

An oscillator's lookback determines how much of a swing it compares. On a sinusoid, the trip from trough to peak lasts half a cycle. Ehlers (2016, “Indicator Tuning”) proposed about half the measured period for the relative strength index (RSI) and stochastic oscillator, and a full period for the commodity channel index (CCI). A 24-sample reading would suggest lengths of 12 and 24 respectively. This argument assumes a recognizable swing; it does not establish which length performs best on a given market.

![The enhanced spectrum moves toward longer periods early in the session and returns to a shorter ridge later.](assets/s01.svg)

*Figure 1. ANT fixture, 11 December 2026, 09:15–16:15 local labels. One-minute closing prices and volume above; article spectrum and white dominant-cycle line in samples below. This overview uses periods 3–48, three observations per correlation and enhancement on, not the defaults.* [Interactive chart](assets/s01.html)

The median estimate was 23.68 samples from 09:30 through 10:00 and 12.56 from 11:00 through 11:30. The latter interval had period 13 as the strongest bin in 19 of 31 columns. A lookback based on the first interval would span almost twice as many observations as one based on the second. Neither interval supplies the phase needed to date the next turn.

### What changes when the correlation window grows?

![The three- and six-sample estimates track one another near 11:15 but separate near 14:15 even though both have a bright short-period ridge.](assets/s02.svg)

*Figure 2. Same ANT window and input. Article profile, periods 8–48, enhancement off. Upper spectrum: three-sample correlations (A). Lower: six-sample correlations (B). The white lines show fractional periods, with linear joins.* [Interactive chart](assets/s02.html)

At 11:15 the two lines read 12.14 and 12.20 samples. At 14:15 both ridges peaked at 10, yet the lines differed by 8.24 samples. Longer averaging did not consistently smooth the estimate: over the 420 changes between the 421 displayed observations, the mean absolute change rose from 0.640 to 0.668 samples. Figure 5 shows how a small change in weights produced the larger separation.

**Reading the colors.** The viewer stretches each nonconstant column from its own minimum to its maximum. Dark means relatively weak **within that column**; the pale end of the gradient means relatively strong. The colors are neither decibels nor price amplitudes. This display convention can hide a fall in the entire column, particularly in the book profile. The measurements here use the numerical outputs before that color mapping. Empty warmup columns are gaps, not zero readings.

## Intuition

### Delayed copies

An echo of a regular pulse train aligns with the original when its delay equals the spacing of the pulses. The ACP creates its own delayed copies; there is no separate echo in the market. For a cosine of period $p$, a delay of $p/2$ reverses the sign. A delay of $p$ restores the original values.

![A dashed cosine shifts by zero, three, six and twelve samples relative to a period-12 reference.](assets/lag-correlation.svg)

*Figure 3. Ideal period-12 cosine. Correlations use one complete cycle of 12 distinct samples; the repeated endpoint closes the drawing. The default three-point windows need not give these values.*

For a whole number of complete cycles, the product identity $2\cos u\cos v=\cos(u-v)+\cos(u+v)$ explains the result. With phase difference $2\pi\ell/p$, the sum-phase term averages to zero. The product average is then $A^2\cos(2\pi\ell/p)/2$ for amplitude $A$. Each window has variance $A^2/2$, so for nonzero amplitude the correlation is

$$
\rho(\ell)=\cos(2\pi\ell/p).
$$

This cancellation addresses what Ehlers (2013, chapter 7) calls **spectral dilation**: larger swings at longer periods can dominate a spectrum of prices. Scaling both windows by the same nonzero factor does not change their correlation. Scaling just one component of a mixture changes the shape of the windows and can change the result.

### Reinforcement across delays

The next comparison uses a different horizontal axis. At a single time, multiply the correlations at successive lags by a candidate cosine and add the products. A match makes the contributions reinforce one another. At a different period, positive and negative terms can cancel.

![Over twelve lags the period-12 cosine products sum to six, while the period-6 products cancel.](assets/lag-projection.svg)

*Figure 4. Illustrative cosine projection of the ideal correlations in Figure 3, restricted to lags 3–14. At period 12 the products are squared cosines. At period 6 their sum is zero. The actual calculation also includes a sine projection and normally continues through lag 48.*

### Balancing the qualifying periods

Imagine putting a mass at each qualifying position on a beam. Position is period; mass is the bin's weight. The balance point can lie in an empty part of the beam.

![Only periods 9 and 10 qualify with three observations. Four additional bars from 27 through 30 qualify with six, pulling the estimate toward 18.](assets/spectral-centroid.svg)

*Figure 5. Two numerical columns from Figure 2 at 14:15, before color rescaling. The horizontal dashed line is the inclusion threshold of 0.25. The vertical marker is the balance point.*

In A, period 9 carries weight 0.42216 and period 10 carries 1. Their balance point is approximately $(9\times0.42216+10)/1.42216=9.703$. In B, the weights at 27–30 range from 0.257 to 0.268. Together they carry slightly more weight than the peak at 10. They move the estimate to 17.946 even though the weight at 18 is only 0.0041. Rounding that estimate to 18 would select a lookback with little direct support in the spectrum.

## Parameters

The factory identifier is `autoCorrelationPeriodogram`. A scalar enters directly. The default components are close for a bar, midpoint for a quote and price for a trade. `barComponent`, `quoteComponent` and `tradeComponent` select alternatives. The market studies use trade price; volume appears for context and does not enter the calculation.

| Control | Domain and default | Effect |
|---|---|---|
| `source` | `article` (default) or `book` | Selects the high-pass filter, normalization, threshold and enhancement order together. |
| `minPeriod` ($L$) | Integer $3\le L<H$; article 8, book 10 | Shortest candidate and SuperSmoother cutoff in samples. Raising it also attenuates more short-period motion. |
| `maxPeriod` ($H$) | Integer $H\ge5$ and $H>L$; 48 | Longest candidate, high-pass cutoff and greatest lag. Raising it extends the history and changes the filter. |
| `averagingLength` ($M$) | Integer 0 or at least 2; 3 | Number of paired samples per correlation. Zero uses the lag itself. One sample cannot establish variance. |
| `enhanceResolution` | Boolean; `false` | Cubes the article weights before selection, or squares only the book display after selection. |

The bounds are inclusive. Defaults give 41 article bins or 39 book bins. Changing a bound is not equivalent to zooming a chart. In particular, Figures 1 and 2 differ in both the lower cutoff and enhancement, so they do not isolate either control.

The controlled studies use the article profile over 8–48: **A** is the default, **B** changes only $M$ to 6, and **C** changes only enhancement to `true`. The separate source comparison fixes both ranges at 10–48.

## Mathematical formulation

Let $t$ count accepted finite samples from zero, $x_t$ be the current input, $\ell$ a delay and $p$ a candidate period in samples. Angles are in radians. The following steps specify the two profiles implemented by the library, including the startup and zero-denominator rules.

### 1. Restrict the range of movements

The roofing filter first suppresses slow movement with a high-pass filter, then suppresses rapid fluctuations with a two-pole SuperSmoother. For the **article** profile, set

$$
\theta=2\pi/H,\qquad b=\frac{1-\sin\theta}{\cos\theta},\qquad
h_t=\frac{1+b}{2}(x_t-x_{t-1})+b h_{t-1}.
$$

For the **book** profile, instead use

$$
\begin{aligned}
\theta_B&=\frac{2\pi}{\sqrt{2}H},\qquad
\alpha=\frac{\cos\theta_B+\sin\theta_B-1}{\cos\theta_B},\\
h_t&=(1-\alpha/2)^2(x_t-2x_{t-1}+x_{t-2})\\
&\quad +2(1-\alpha)h_{t-1}-(1-\alpha)^2h_{t-2}.
\end{aligned}
$$

Both profiles then compute the filtered sample $f_t$ using the current and previous high-pass outputs (Ehlers, 2013, equation 3-3):

$$
\begin{aligned}
u&=\sqrt{2}\pi/L,\qquad a=e^{-u},\\
c_2&=2a\cos u,\qquad c_3=-a^2,\qquad c_1=1-c_2-c_3,\\
f_t&=c_1(h_t+h_{t-1})/2+c_2f_{t-1}+c_3f_{t-2}.
\end{aligned}
$$

The two cutoffs describe transitions, not sharp boundaries. [Appendix A](#appendix-a-roofing-filter-response) derives the response of this linear stage.

### 2. Correlate overlapping histories

For $\ell=0,\ldots,H$, take $m=M$ if $M>0$ and $m=\ell$ otherwise. Pair the two sequences

$$
X_j=f_{t-j},\qquad Y_j=f_{t-\ell-j},\qquad j=0,\ldots,m-1.
$$

Sum the pairs from newest to oldest. Write $S_x=\sum X_j$, $S_y=\sum Y_j$, $S_{xx}=\sum X_j^2$, $S_{yy}=\sum Y_j^2$ and $S_{xy}=\sum X_jY_j$. Subtracting the means gives $\sum(X_j-\bar X)(Y_j-\bar Y)=S_{xy}-S_xS_y/m$ for $m>0$. Multiplying the centered sums by $m$ cancels the common scale in Pearson's ratio:

$$
\begin{aligned}
V&=(mS_{xx}-S_x^2)(mS_{yy}-S_y^2),\\
\rho_t(\ell)&=\begin{cases}
(mS_{xy}-S_xS_y)/\sqrt V,&V>0,\\
\rho_{t-1}(\ell),&V\le0.
\end{cases}
\end{aligned}
$$

A flat window therefore retains the previous correlation at that lag. With lag-dependent windows, lags 0 and 1 stay at their initial zero; neither participates in the projection. Use the signed correlations directly, without shifting them to a color scale.

### 3. Project the lag sequence and smooth through time

At every integer $p=L,\ldots,H$, form the two sums

$$
\begin{aligned}
C_t(p)&=\sum_{\ell=3}^{H}\rho_t(\ell)\cos(2\pi\ell/p),\\
S_t(p)&=\sum_{\ell=3}^{H}\rho_t(\ell)\sin(2\pi\ell/p),\\
Q_t(p)&=C_t(p)^2+S_t(p)^2,\\
R_t(p)&=0.2\,Q_t(p)^2+0.8\,R_{t-1}(p).
\end{aligned}
$$

The sine and cosine terms allow either phase to contribute. $Q$ is already squared magnitude. Squaring it again means a twofold ratio of projection magnitudes gives a sixteenfold ratio of new contributions to $R$. The recursion averages each period **through time**, not across adjacent periods. This finite projection of short-window correlations, followed by fourth-power weighting, differs from both a Fourier transform of prices and a classical spectrum obtained from autocovariances.

### 4. Normalize and select

Let $r_t=\max_p R_t(p)$. The book uses automatic gain control: the reference rises immediately to a new maximum but can fall by only 0.5% per accepted sample. The article starts afresh at each sample.

$$
A_t=\begin{cases}
r_t,&\text{article},\\
\max(r_t,0.995A_{t-1}),&\text{book},
\end{cases}
\qquad
P_t(p)=\begin{cases}
R_t(p)/A_t,&A_t>0,\\
0,&A_t=0.
\end{cases}
$$

No minimum is subtracted. Let $W$ denote the centroid weight, $Z$ the returned heatmap intensity and $\tau$ the inclusion threshold. All powers in the table apply to one bin at the current sample.

| Profile | Enhancement | $W$ | $\tau$ | $Z$ |
|---|---|---:|---:|---:|
| Article | Off | $P$ | 0.25 | $P$ |
| Article | On | $P^3$ | 0.25 | $P^3$ |
| Book | Off | $P$ | 0.50 | $P$ |
| Book | On | $P$ | 0.50 | $P^2$ |

Cubing in the article profile raises the effective cutoff on $P$ to $\sqrt[3]{0.25}\approx0.630$. It preserves the ordering of bins but changes both membership and relative weights. Squaring in the book profile cannot change the period estimate.

### 5. Return the column and the period

Let $\mathcal S_t=\{p:W_t(p)\ge\tau\}$. The dominant cycle is

$$
D_t=\begin{cases}
\displaystyle\frac{\sum_{p\in\mathcal S_t}pW_t(p)}{\sum_{p\in\mathcal S_t}W_t(p)},&\mathcal S_t\ne\varnothing,\\
D_{t-1},&\mathcal S_t=\varnothing.
\end{cases}
$$

Any included article bin already satisfies the sidebar's peak and total-weight tests. Until the first successful division, the estimate is unavailable. Thereafter an empty set **holds** the last estimate. A newly computed estimate lies between the shortest and longest contributing periods, with no rounding.

Output 0 is the timestamped heatmap: position $i$ stores $Z_t(L+i)$ for $i=0,\ldots,H-L$, with unit period spacing and the column's actual minimum and maximum. Output 1 is $D_t$ at the same time. A value of 1 on the heatmap is a relative intensity; a value of 24 on the line means 24 samples per cycle.

### Initialization and missing data

Start with zero prior inputs, filter states, correlations, smoothed powers and normalization reference, and no valid centroid. Update every stage from the first accepted sample, including during warmup. At lag $H$ the oldest required filtered observation is $H+m-1$ places behind the current sample. The required count is therefore

$$
N=\begin{cases}H+M,&M>0,\\2H,&M=0.\end{cases}
$$

Before sample count $N$, the public column is empty and its extrema and the period are unavailable (`NaN`). With $H=48$ the default needs 51 samples. The first column appears at zero-based index 50 for A and C, 53 for B's six-point window, or 95 for lag-dependent averaging. Filling the history does not guarantee that the filters have settled or a centroid exists.

A `NaN` input produces a gap without advancing any state, including gain decay. The next finite sample immediately follows the previous accepted one in this calculation. Reset restores the initial conditions. An all-zero stream produces a zero column after priming and no period. A constant **nonzero** stream makes a step from the assumed zero prehistory, with quite different consequences.

## Step response

A single price change has no repetition interval. Nevertheless, the ACP reports a period on both sides of the change. The input here is 100 for samples 0–511 and 110 for samples 512–1023. Neither calculation resets at the jump.

![Both spectra retain a bright band around period 32 on constant plateaus. The three-point estimate dips farther after the jump.](assets/s03.svg)

*Figure 6. Scalar step at index 512 (08:32 on the synthetic clock). Upper spectrum A, lower B. The blank left edges mark warmup. The band near 32 on either plateau is not a cycle in the input.* [Interactive chart](assets/s03.html)

The filtered response to a step decays. Once the faster filter components have subsided, the remaining tail is approximately a geometric sequence. Delaying such a sequence multiplies it by a positive constant. Pearson correlation can therefore stay close to **one at every lag** even as the absolute signal becomes tiny. If variance vanishes altogether, the previous correlations survive. The projection starts at lag 3 and ends at 48, so a nearly constant lag sequence does not cancel at every candidate period.

Both estimates were 32.679 samples immediately before the jump. The table measures offsets from index 512, with the changed input at offset zero. The return criterion is a distance of at most 0.01 sample from the pre-step estimate for the remainder of the 512-sample observation window.

| Measurement | A: three points | B: six points |
|---|---:|---:|
| First departure greater than 0.01 | +3 | +3 |
| Minimum period (offset) | 26.216 (+16) | 31.370 (+17) |
| Maximum period (offset) | 33.744 (+35) | 36.546 (+12) |
| First sustained return within 0.01 | +72 | +74 |
| Final period | 32.679 | 32.679 |

The line returns to the same apparent period, not to an unavailable reading. The price has changed by 10 units; the line has units of samples. A percentage price overshoot would have no meaning here. [Appendix C](#appendix-c-reproducing-the-studies) gives a direct check of the unexpected plateau value.

## Frequency response

Pearson division, power normalization and threshold selection make the complete ACP nonlinear. Doubling a sinusoid's amplitude need not double either output. The following experiments measure period error for specified inputs rather than assigning the estimator a gain or phase curve. Only the roofing stage has the linear response derived in Appendix A.

### A fixed period

The first input is $x_t=100+2\cos(2\pi t/24)$ for 1,024 samples. After discarding 544 samples, the remaining 480 contain 20 complete cycles. A correct ridge and a correct point estimate are separate tests.

![The strongest ridge stays close to 24. Cubing narrows it but leaves a small oscillation in the period estimate.](assets/s04.svg)

*Figure 7. Noise-free 24-sample cosine, zero starting phase. Spectra from top to bottom: A, B and C. All three panels include startup; the table uses indices 544–1023 only.* [Interactive chart](assets/s04.html)

| Setting | Columns peaking at 24 | Range of $D_t$ | Median absolute error | Standard deviation of $D_t$ |
|---|---:|---:|---:|---:|
| A · default | 480/480 | 24.509–25.274 | 0.923 | 0.281 |
| B · six points | 320/480 | 24.458–25.173 | 0.724 | 0.285 |
| C · enhanced | 480/480 | 23.846–24.813 | 0.227 | 0.382 |

All periods and errors are in samples. In A the peak was correct in every column, but the line was always above 24. In the final column, bins 20–31 qualified and period 25 had weight 0.9974, almost the weight of period 24. The longer side of the ridge pulled the estimate to 25.257. C reduced the median number of qualifying bins from 12 to 7 and reduced the median error, but its line varied more. B's other 160 maxima were at 23.

### A changing period

The second input begins with 12 cycles at period 8. The next 1,024 samples use a period increasing linearly from 8 to 40, a center of 100 and amplitude 5. For sweep index $k=0,\ldots,1023$, the generator advances phase **before** evaluating each sample:

$$
p_k=8+32k/1023,\qquad \phi_k=\phi_{k-1}+2\pi/p_k,\qquad
x_{96+k}=100+5\cos\phi_k,\qquad \phi_{-1}=0.
$$

![Both ridges climb from 8 toward 40 samples and broaden as the input period increases.](assets/s05.svg)

*Figure 8. Linear sweep of period, not frequency. A above B. The first 96 samples prime both estimators before the sweep begins at 01:36 on the synthetic clock.* [Interactive chart](assets/s05.html)

At the lower boundary there are no bins below 8. Near the upper end, the 46 lags used for projection cover only slightly more than one 40-sample cycle. The broadening ridge is consistent with having fewer repetitions available to discriminate nearby periods.

![Enhancement leaves the ridge location intact and narrows its bright region, but the estimated period differs from the default.](assets/s06.svg)

*Figure 9. Same sweep, A above C. The lower pane cubes the weights before taking the centroid. The brightest bin is unchanged by cubing.* [Interactive chart](assets/s06.html)

The error is $D_{96+k}-p_k$, with no time shift or fitted delay. The crossing columns give the offset, in samples, between the estimate's first reading at or above each level and the corresponding first crossing by the input. Negative offsets indicate an earlier crossing.

| Setting | Median error | Median absolute error | At 16 | At 24 | At 32 | Final estimate |
|---|---:|---:|---:|---:|---:|---:|
| A | −0.331 | 0.658 | +24 | −2 | −56 | 39.304 |
| B | −0.421 | 0.671 | +26 | −1 | −55 | 38.975 |
| C | −0.813 | 0.847 | +32 | +10 | −40 | 40.207 |

All 1,024 estimates were available for each setting. Enhancement reduced the median qualifying count from 11 to 6, yet **increased** the median absolute error, reversing the result for the fixed tone. The changing signs of the crossing offsets also rule out using a single delay to explain all three crossings. An early crossing can arise from the weights extending toward longer periods; it is not evidence of anticipation.

### Two simultaneous periods

The final synthetic input adds two equal-amplitude components with zero initial phases:

$$
x_t=100+2\cos(2\pi t/16)+2\cos(2\pi t/29).
$$

![A modulated input produces one prominent ridge near 16 in both panes, without a comparable ridge near 29.](assets/s08.svg)

*Figure 10. Periods 16 and 29, A above C. The chart selects the last 464 of 2,048 samples, one joint repeat of the input. The navigator retains the full record.* [Interactive chart](assets/s08.html)

Both settings peaked at 16 in **all 464 columns**. A's estimate ranged from 15.889 to 16.803; C's from 15.813 to 16.552. In A the largest normalized weight at 29 was only 0.0489. No bin from 26 through 32 reached even 0.053, far below the 0.25 cutoff. The second component was present at exactly the same input amplitude as the first, yet the line never moved to the midpoint. The weighted average can fall between competing peaks only if both contribute enough weight.

## Interpretation and limitations

### When a level line is an old estimate

Holding the range fixed at 10–48 separates the two source profiles from their different default lower bounds. It does not isolate a single cause: filter order, normalization and inclusion threshold still change together.

![The book line stays horizontal across changing ridges between 13:37 and 15:00; the article line moves.](assets/s07.svg)

*Figure 11. Same ANT input and selection as Figure 2. Article above, corrected book below; both use three-point correlations and no enhancement. The viewer rescales each column independently.* [Interactive chart](assets/s07.html)

At 13:36 the book profile estimated 13.5265 samples. From 13:37 through 15:00, **84 consecutive columns** had no weight reaching 0.5. The period remained 13.5265 throughout. At 14:15 the brightest bin was at 10, but its numerical weight was only 0.1431. At 15:01 the maximum rose to 0.5927 and the estimate changed to 10. In total, 212 of the 421 displayed book columns fell below the inclusion threshold.

The article profile has the opposite interpretive problem. Whenever the smoothed spectrum has a positive maximum, at least one bin gets weight 1. A bright band can persist on an unchanging price, as in Figure 6. In the book profile the strongest current bin may instead fail to qualify. A line that hardly moves can mean strongly repeated structure, a decaying filter tail, or no new qualifying observation.

### Resolution, sampling and use

Adjacent integer periods are not equally spaced in frequency. The difference $1/p-1/(p+1)=1/[p(p+1)]$ shrinks as $p$ increases. More labels at the slow end do not provide more observed cycles. A sharper color boundary cannot separate periods that the underlying comparison did not resolve.

One sample means one accepted observation. On irregular records, or across missing observations and session breaks, a period of 20 need not mean 20 elapsed minutes. The market example is one selected interval, not a test of trading returns. A decision using its closing price can use the measurement only once that price is available.

For an adaptive lookback, the practical distinction is between a **new, well-supported estimate** and a number that is merely available. The column shows which periods contributed; the line discards their separation. Neither output gives the direction, phase or remaining lifetime of a price swing.

## References

[BibTeX](references.bib)

Ehlers, J. F. (2013). *Cycle analytics for traders: Advanced technical trading concepts*. John Wiley & Sons. [Publisher's catalog and contents](https://www.wiley.com/en-us/cycle-analytics-for-traders-advanced-technical-trading-concepts-downloadable-software-p-9781118728604)

Ehlers, J. F. (2016, September). Measuring market cycles. *Technical Analysis of Stocks & Commodities, 34*(9), 10–16. [Issue catalog](https://store.traders.com/ch9s2012.html) · [EasyLanguage sidebar](https://traders.com/files/Ehlers1609.html)

McCrary, D. (2016, September). TradeStation: September 2016 [AutoLength CCI strategy source code]. In *Traders’ Tips*. Technical Analysis of Stocks & Commodities. [TradeStation contribution](https://traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html)

## Appendix A. Roofing filter response

In the [filter equations](#1-restrict-the-range-of-movements), represent a one-sample delay by $q=z^{-1}$. With zero initial values the article recurrence gives $(1-bq)H(z)=(1+b)(1-q)X(z)/2$, where $H(z)$ here denotes the transform of the high-pass output. Collecting the delayed terms in the other two recurrences in the same way gives

$$
\begin{aligned}
G_A(z)&=\frac{(1+b)(1-q)}{2(1-bq)},\\
G_B(z)&=\frac{(1-\alpha/2)^2(1-q)^2}{[1-(1-\alpha)q]^2},\\
G_{SS}(z)&=\frac{c_1(1+q)}{2(1-c_2q-c_3q^2)}.
\end{aligned}
$$

The cascade multiplies $G_A$ or $G_B$ by $G_{SS}$. At zero frequency, $q=1$ and the high-pass numerator vanishes. The book has a double zero there. At the alternating-sample frequency, $q=-1$ and the SuperSmoother input average vanishes. For an intermediate period $p$, substitute $q=e^{-2\pi i/p}$ to obtain the steady-state complex response of the roofing filter. The Pearson windows operate on that filtered sequence, not its gain alone.

## Appendix B. Source choices

The [two formulations](#mathematical-formulation) follow the article sidebar and a corrected interpretation of the book code. The details below affect reproducibility.

- **Fourier angle.** The available transcription of Listing 8-3 has $370\ell/p$ degrees. A candidate period $p$ must complete one turn in $p$ lags. Chapter 11's repeated estimators and the 2016 sidebar use $360\ell/p$. The book profile uses that complete turn, $2\pi\ell/p$. The transcription alone cannot establish whether the discrepancy originated in print.
- **Reference decay.** The chapter 8 prose describes 0.991, while Listing 8-3 uses 0.995. Chapter 11 contains both. The book profile follows Listing 8-3. The optional display square there is disabled by default.
- **Precision and startup.** The library uses full-precision $\pi$, $\sqrt{2}$ and its reciprocal rather than the listings' rounded constants. Zero prehistory, the public warmup mask and the explicit zero-power branch specify behavior that the chart listings leave implicit. A zero normalization reference returns a zero column, not a division by zero.
- **Output versus strategy.** The article computes the period but plots the spectrum. The library returns both. McCrary's (2016) TradeStation example sets a lower bound of one and rounds the period upward for CCI. Those are choices made by the consuming strategy, not part of the ACP.
- **Publication labels.** The publisher's September issue catalog gives *Measuring Market Cycles*, pp. 10–16; the research transcription starts at p. 11. The separate online sidebar is headed *Past Market Cycles*. The reference uses the issue catalog's title and pagination and links the code separately.

## Appendix C. Reproducing the studies

The [runner](assets/run.sh) regenerates the [step](assets/step-up.json), [tone](assets/tone-24.json), [sweep](assets/linear-period-sweep.json) and [mixture](assets/two-tones.json) CSVs from the saved recipes. Synthetic clock labels start at midnight on 2 January 2025 and advance one minute per sample. They label array positions, not market observations. The formulas in this entry include the center offsets: the generator's `minimalValue` is the center **minus** the sum of component amplitudes.

The market studies inherit the [shared ANT settings](../../shared/data/ant-settings.json). Earlier rows prime the calculation before the last 2,048 records are emitted. The selection in Figures 1, 2 and 11 only changes the visible interval. Figure 1 retains its original date-only ticks and curved line joins. Figure 2 supplies intraday ticks for the same interval. Measurements use actual samples, never interpolated points.

From the repository root, with Go and Node.js available:

```sh
(cd go && go build ./cmd/istudy)
entry=notes/indicators/john-ehlers/auto-correlation-periodogram
bash "$entry/assets/run.sh" --svg
```

SVG export requires Node-resolvable Playwright and its Chromium build. Without `--svg`, the runner rebuilds the standalone HTML studies only. To inspect the unscaled columns and period estimates for Figure 5, run `go/istudy "$entry/assets/s02.json" /tmp/acp-check` and open `/tmp/acp-check-data.json`. Select the rows timestamped `2026-12-11T14:15:00`. For each heatmap, add `parameterFirst` to the zero-based array position to recover the period.

The error tables use unrounded values, population standard deviations and the ordinary median (average of the middle pair for an even count). For the sweep, the first scheduled crossings of 16, 24 and 32 occur at $k=256,512,768$. For A the corresponding estimate crossings are $280,510,712$. No observations are shifted to improve agreement.

**Plateau check.** Substitute $\rho(\ell)=1$ in the [projection](#3-project-the-lag-sequence-and-smooth-through-time). Summing the 46 consecutive unit phasors as a geometric series gives

$$
\left|\sum_{\ell=3}^{48}e^{2\pi i\ell/p}\right|
=\left|\frac{\sin(46\pi/p)}{\sin(\pi/p)}\right|.
$$

Raise this magnitude to the fourth power, normalize by its maximum over 8–48 and take the centroid of weights at least 0.25. The peak is at 32 and the centroid is 32.679 samples, matching the observed [step plateaus](#step-response) to three decimals. Here the number comes from the finite set of delays and the weighting rule, not a periodic price movement.
