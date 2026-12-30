# John Ehlers’ Autocorrelation Periodogram: A Cycle That Isn't There

> The average of two notes is under no obligation to be playing.

At 10:36 the dominant cycle was 16.37 bars. At 12:23 it was 16.37 bars again. If I gave an oscillator half the measured period, rounded to the nearest bar, I'd use eight bars both times. Then I checked how much of a 16-bar cycle the instrument had actually found.

At 12:23 the score for 16 bars was **1**, the highest possible. At 10:36 it was **0.000501**.

![ANT price and volume above a periodogram. Near 10:36 the white line leaves a ridge above 20 bars for one at 10; near 12:23 it follows a single ridge around 16.](assets/s01.svg)

*Figure 1. ANT, December 11, 2026, 09:15–16:15, fixture-local time. One-minute trade prices above; candidate periods in bars below. Article calculation, 3–48 bars, three observations per correlation, enhancement on.* [Interactive study](assets/s01.html) · [Settings](assets/s01.json)

Read the lower pane **vertically** first. At any one time, each row asks how well a particular period accounts for a pattern of similarities in recent prices. Pale cells score higher than dark ones in the same column. Read horizontally to follow a ridge through time. The thin white line is a second output of the Autocorrelation Periodogram (ACP): the estimated *dominant cycle*, in bars. It doesn't have to follow the brightest row.

I took the two columns out of the chart, turned them on their sides and kept the numerical scale fixed.

![Two spectra on identical axes. At 10:36 the centroid falls between a peak at 10 and a group at 21–23. At 12:23 it falls among the qualifying bars at 15–18.](assets/centroid.svg)

*Figure 2. Scores from Figure 1 before the viewer maps them to colors. Gold marks the maximum, pink the other qualifying periods, gray the excluded periods and cyan the weighted mean. The dashed line is the 0.25 cutoff.*

At 10:36 I'd have had to explain why I chose a period in the gap. At 12:23 I could have pointed to a cluster around 16 that had been there for several observations. Neither column told me whether prices were about to rise. One gave me a much better reason to try eight bars.

I picked that pair after looking at the data. To see how unusual the first reading was, I rounded the white line to the nearest whole period at **every** close in the selection, then asked whether that row qualified to help calculate the line. It failed on **58 of 421** closes. That's a property of these settings on this interval, not a failure rate for the market.

[The measurement](#listening-for-a-note) · [The arithmetic of 16.37](#how-to-get-1637) · [Two recipes](#two-recipes) · [Controlled signals](#give-it-one-note) · [The lookback decision](#back-to-eight-bars) · [Calculation details](#appendix-a-the-roofing-filter) · [Reproduction](#reproducing-the-studies)

## Listening for a note

How long a recording would you want before naming a note? A longer recording helps separate two nearby pitches. If the player is sliding a finger up the string, the extra music belongs partly to a pitch they've stopped playing. And if two people are playing, what exactly is the pitch of the recording?

Ehlers (2016, “Indicator Tuning”) asks a related question about an oscillator. On a sine wave it takes half a cycle to travel from trough to crest. Over that interval all the price changes have the same sign. A much longer window starts including changes in the opposite direction. This is his argument for trying half a measured period in a stochastic oscillator or RSI. It's a reason to measure a time scale, not a proof that any prices in Figure 1 came from a vibrating string.

We could try estimating the advance of phase between successive bars. Twenty degrees per bar would give $360/20=18$ bars per turn. A noisy phase difference is an awkward denominator, particularly near zero. We could instead project a stretch of prices onto sinusoids. Now we have to choose how much older music to include, and decide what to do with the trend.

Ehlers (2013, ch. 7; 2016, “It's No Easy Feat”) adds another objection. Suppose the amplitude of a price swing doubles when its period doubles. That's $20\log_{10}2\approx6.02$ dB per octave. In a spectrum of prices the slower swing has a considerable head start. He calls this *spectral dilation*. It's a model of how amplitude can scale, not a law that every pair of market swings obeys.

His answer here is to measure resemblance before looking for a frequency. In the same article he discusses maximum entropy spectral analysis (MESA) as an alternative. The figures here use no maximum entropy model. We can account for every row with a filter, a handful of correlations and two sums.

## A price meets its former self

Let $t$ count accepted observations, including the one just closed. Let $x_t$ be the input price. A high-pass filter attenuates very slow moves; a low-pass SuperSmoother attenuates very fast ones. Ehlers calls the combination a *roofing filter*. Call its output $f_t$. The cutoffs are gradual. Changing the shortest period from the article's 8 to Figure 1's 3 changes the signal fed to the estimator, not just the bottom label on the chart. [Appendix A](#appendix-a-the-roofing-filter) gives both filters.

For a lag of ten, put these two rows on a piece of paper:

$$
\begin{array}{ccc}
f_t & f_{t-1} & f_{t-2} \\
f_{t-10} & f_{t-11} & f_{t-12}.
\end{array}
$$

Subtract each row's own mean. Divide each centered row by its length in the Euclidean sense. The dot product of the two resulting unit vectors is the Pearson correlation $\rho_t(10)$. Move the bottom row back another observation and do it again. The result is a sequence indexed by **lag**, all available at the same close.

Why might a cycle survive this operation? For a clean cosine $f_t=A\cos(\omega t+\phi)$, average over a whole number of complete cycles, with period greater than two samples. The mean is zero. Write the current angle as $u$. The product with a delayed copy is

$$
A^2\cos u\cos(u-\omega\ell)
=\frac{A^2}{2}\left[\cos(\omega\ell)+\cos(2u-\omega\ell)\right].
$$

The second cosine averages away. Both variances are $A^2/2$, so for nonzero amplitude we get $\rho(\ell)=\cos(\omega\ell)$. One period back, perfect agreement. Half a period back, perfect opposition, if that lag is an integer. The amplitude has disappeared and the period has survived.

Now look at the piece of paper. **There are only three numbers in each row.** That's the default in both published recipes. We just averaged over a complete cycle to explain a calculation that usually doesn't. Three points on a locally straight rising stretch can correlate almost perfectly with three points on another rising stretch. Neither stretch need contain a turn.

Multiplying the entire signal by a common nonzero factor still cancels in the correlation. Multiplying just one component of a mixture generally doesn't. This is where I'd stop short of inferring unbiased recovery of all the amplitudes from the fact that correlation is bounded.

## The transform runs sideways

Freeze the clock at $t$. For each candidate period $p$ between the integer limits $L$ and $H$, ask how well a sinusoid fits the **lag sequence**. With angles in radians and the usual negative sign for the forward transform,

$$
F_t(p)=\sum_{\ell=3}^{H}\rho_t(\ell)e^{-i2\pi\ell/p}=C_t(p)-iS_t(p).
$$

Here $C$ is the sum against cosine and $S$ the sum against sine with the same positive angle. Reversing the sign convention conjugates the answer. It leaves $Q_t(p)=C_t(p)^2+S_t(p)^2$ unchanged. We have lost the angle by keeping the magnitude. There's no phase of the next market turn in the resulting period estimate.

Why transform correlations at all? In the classical Wiener–Khinchin relation, for a zero-mean stationary process with absolutely summable autocovariance $\gamma$, the spectral density in cycles per sample is $\sum_{\ell=-\infty}^{\infty}\gamma(\ell)e^{-i2\pi\nu\ell}$ at frequency $\nu$ (Khintchine, 1934; Wiener, 1930). The resemblance is useful. The differences matter: these are short, separately normalized Pearson windows, the projection uses only positive lags 3 through $H$, and Ehlers does something further to its magnitude.

The quantity $Q$ is *already* a squared magnitude. Both listings square it again and smooth each period independently through time:

$$
R_t(p)=0.2\,Q_t(p)^2+0.8\,R_{t-1}(p)
=0.2\,|F_t(p)|^4+0.8\,R_{t-1}(p).
$$

Double a projection's magnitude and its new contribution is sixteen times as large. Yesterday's score retains four fifths of its weight. This explains why I call the result a *score* even where the listings call it power. It isn't a decomposition of price variance.

There's a second trap in the period axis. Neighboring rows are a bar apart, but their frequencies differ by

$$
\frac{1}{p}-\frac{1}{p+1}=\frac{1}{p(p+1)}.
$$

With $H=48$ there are 46 projection terms. From the first lag to the last, the test waves for periods 8 and 9 slip by $45/72=0.625$ of a turn relative to one another. For 40 and 41 the slip is only $45/1640\approx0.027$ of a turn. We can print both labels very precisely. The two long-period questions we asked of the data were almost identical.

## How to get 16.37

In article mode divide $R_t(p)$ by the largest score in the current column to get $P_t(p)$, or set all scores to zero if the maximum is zero. Figure 1 has enhancement switched on, so its weights are $W_t(p)=P_t(p)^3$. Keep the periods in $\mathcal S_t=\{p:W_t(p)\geq0.25\}$. When the set is nonempty the white line is

$$
D_t=\frac{\sum_{p\in\mathcal S_t}pW_t(p)}{\sum_{p\in\mathcal S_t}W_t(p)}.
$$

Think of a beam marked off in bars. Put a mass equal to each qualifying score at its period. The beam balances where the moments sum to zero: $\sum_p(p-D_t)W_t(p)=0$. Solving that equation gives the line. No mass is required at the balance point.

At 10:36 the four qualifying masses give, with weights rounded here,

$$
\frac{10+21(0.405841)+22(0.428941)+23(0.313372)}
{1+0.405841+0.428941+0.313372}\approx16.37076.
$$

The 10-bar row beats any one of the other three. Together the three outweigh it. At 12:23 the four positions are 15, 16, 17 and 18, with weights 0.402257, 1, 0.796913 and 0.263484. They balance at 16.37424. Even counting how many rows participated wouldn't distinguish these two cases.

Notice what we averaged: **periods**, not frequencies. Halfway between 10 and 20 bars is 15 bars. Halfway between their frequencies is 0.075 cycles per bar, or about 13.33 bars. A center of gravity needs a choice of ruler.

## Two recipes

The book came first. Chapter 8 of *Cycle Analytics for Traders* (Ehlers, 2013, pp. 91–114) develops autocorrelation in Listing 8-2 and the periodogram in Listing 8-3. The EasyLanguage sidebar of “Measuring Market Cycles” (Ehlers, 2016) changes more than the bottom of the chart. Here is how I distinguish the two calculations used in these studies.

| Choice | Book, corrected Listing 8-3 | Article, library default |
|---|---|---|
| Default periods and SuperSmoother cutoff | 10–48 inclusive, 39 rows; cutoff 10 | 8–48 inclusive, 41 rows; cutoff 8 |
| High-pass filter | Two poles, cutoff 48 | One pole, cutoff 48 |
| Pearson length; projection lags | 3; 3–48 | 3; 3–48 |
| Divisor for normalization | Larger of current peak and 0.995 times previous divisor | Current peak |
| Centroid cutoff | 0.50 | 0.25 |
| Optional enhancement, off by default | Square **after** estimating, for display only | Cube **before** selecting and weighting rows |

The article's sidebar computes the dominant period but plots the spectrum. Here the heatmap comes first and the fractional period second, so we can inspect both. Rounding belongs to the user of the estimate. For example, McCrary's (2016) accompanying TradeStation strategy takes the ceiling of the period for a CCI calculation. That choice is not in the centroid.

**Which book calculation?** The Chapter 8 transcription I could check has $370\ell/p$ degrees in both projections. That gives a nominal $p$-bar wave $370/360$ turns in $p$ bars. Chapter 11's related estimators and the article use 360. These studies use one complete turn, $2\pi$, in both profiles. I couldn't establish whether 370 originated in print or in transcription. The chapter's discussion also mentions a decay of 0.991; the book profile follows the listing's 0.995. The distinction has a measurable consequence: without a new maximum, the divisor halves in about 138 bars at 0.995, versus 77 at 0.991.

### What did enhancement enhance?

I turned off just the cube in Figure 1. A monotone transformation can't move the maximum of a column. It can move the balance point considerably.

![ANT with enhancement off. Broader patches and excursions of the period line appear around 11:05 and 14:30.](assets/s02.svg)

*Figure 3. Same prices, history, 3–48 range and averaging length as Figure 1. Article enhancement off.* [Interactive study](assets/s02.html) · [Settings](assets/s02.json)

Cubing first makes the effective cutoff on the original score $\sqrt[3]{0.25}\approx0.62996$. It also redistributes the surviving weights. The 20-bar score at 10:36 was 0.61959. Its cube, 0.23786, just missed. There were eleven contributors without enhancement and four with it.

| Across the same 421 closes | Off | On |
|---|---:|---:|
| Mean number of qualifying periods | 9.71 | 4.16 |
| Rounded estimate outside the qualifying set | 115 | 58 |
| Estimate at 10:36, bars | 18.84128 | 16.37076 |
| Estimate at 12:23, bars | 16.46915 | 16.37424 |

The median absolute change was 0.76 bars, the largest 16.85. A control labeled *resolution* has changed the time scale I'd hand to another indicator, without adding a single observation to the recording.

## Give it one note

Before deciding which picture I prefer, I'd like a price whose period I know. I used $x_t=100+5\cos(2\pi t/20)$ for 768 samples, starting at $t=0$. Here and in the other synthetic figures the dates are labels supplied by the generator. Count samples, not calendar days.

![A steady cosine above a ridge that starts high, descends and settles near 20 samples.](assets/s03.svg)

*Figure 4. One 20-sample tone. Article defaults: 8–48, three-point correlations, no enhancement. The first 50 outputs are unavailable.* [Interactive study](assets/s03.html) · [Settings](assets/s03.json) · [Input](assets/tone.csv)

The first public estimate, at index 50, was **38.83**. The tone hadn't changed. The filter had started with zeros and the first input was 105. The leading edge is a rather good argument against equating “enough samples to calculate” with “settled.”

For a separate settled comparison I discarded indices 0–255. In **all 512 remaining columns**, the strongest row was 20. The centroid, however, ranged from 20.3625 to 20.4879, averaging 20.4251. At index 256 the qualifying rows ran from 17 to 24. There were three below the peak and four above it. The small ripple in the estimate repeats with the changing position of the three-point window on the wave.

For naming this particular note the brightest row did better than the weighted mean. A steady, correctly identified note is a fairly generous test. Let's move it.

## Stretching the recording

I held the period at 8 for 96 observations and then increased it linearly to 40 over 1,024 observations. For sweep index $j=0,\ldots,1023$ the prescribed period is $p_j=8+32j/1023$. The generator **adds** $2\pi/p_j$ to the phase before taking each cosine. Inserting $p_j$ into $\cos(2\pi j/p_j)$ would give a different experiment.

![The input slows down. The white period estimate generally climbs with it, but the red band spreads and the estimate ripples toward the long-period end.](assets/s04.svg)

*Figure 5. Noiseless sweep around 100 with amplitude 5. Article, 3–48, averaging 3, enhancement off. The 8-sample start is inside the search range.* [Interactive study](assets/s04.html) · [Settings](assets/s04.json) · [Input](assets/linear-period-sweep.csv)

I expected tracking to get worse as the note lengthened. Define error as $D_{96+j}-p_j$, without shifting the estimate backwards to make it fit. Define ridge width as the number of consecutive qualifying integer rows containing the maximum, stopping at the first gap on either side. Each row of the table covers 256 sweep observations.

| Sweep indices | Approximate period | Mean error, samples | Mean absolute error, samples | Mean ridge width, rows |
|---|---:|---:|---:|---:|
| 0–255 | 8–16 | −0.808 | 0.808 | 2.61 |
| 256–511 | 16–24 | −0.486 | 0.508 | 7.48 |
| 512–767 | 24–32 | +0.430 | 0.586 | 15.53 |
| 768–1023 | 32–40 | +0.745 | 0.916 | 21.89 |

The width behaved much as I'd expected. The error didn't. It **fell** in the second quarter. Then the estimate, still looking exclusively backwards at shorter periods, began to run *above* the prescribed period on average. A fixed delay on a rising ramp would give the opposite sign. We already saw an upward displacement on a perfectly stationary tone. A changing signal, unequal frequency spacing, finite limits and thresholding all enter this measurement; the table doesn't separate their contributions.

By the last quarter a mean error under one sample coexisted with a ridge about 22 rows wide. So much for reading the width of the red patch as an error bar.

## Three notes and one answer

I first played three tones separately, each with amplitude 2 around 100. Then I added them, keeping the baseline at 100:

$$
x_t=100+2\cos(2\pi t/8)+2\cos(2\pi t/16)+2\cos(2\pi t/32).
$$

![Three superposed cosines make a repeating pattern with several turns. After startup the periodogram shows a single narrow stripe at 8.](assets/s05.svg)

*Figure 6. Equal amplitudes, zero initial phases, 768 samples. Same estimator as Figure 5. The pattern in the upper pane repeats every 32 samples.* [Interactive study](assets/s05.html) · [Settings](assets/s05.json) · [Input](assets/three-sinusoids.csv)

Again I scored indices 256–767. The results were more decisive than I expected.

| Injected period | Strongest row when played alone | Mean score at that period in the mixture | Times strongest in the mixture |
|---|---|---:|---:|
| 8 | 8 throughout | 1.000000 | 512 |
| 16 | 16 throughout | 0.009412 | 0 |
| 32 | 31–34, depending on phase | 0.001357 | 0 |

Eight was the **only** qualifying row in every one of the 512 columns. The line was exactly 8. If I'd saved only the estimated periods, I couldn't have distinguished the mixture from the 8-sample control.

The tones are harmonically related, so I tried periods 11, 19 and 31 with the same amplitudes, phases and sample count. Eleven won all 512 columns; this time the centroid moved between 10.88 and 11.40. That rules out a simple explanation that requires the three periods to be successive doublings. It doesn't establish that the shortest period always wins.

There's a reason to suspect the short window. Over three samples a slow cosine often looks like a short straight line. Near a zero crossing the steepest slope of $A\cos(2\pi t/p)$ has magnitude $2\pi A/p$ in the continuous interpolation. At equal amplitude the 8-sample tone can change four times as fast as the 32-sample tone. Subtracting each local mean emphasizes those changes. The roofing filter also changes relative amplitudes, and the fourth power magnifies differences in projections. Equal amplitudes at the input never guaranteed equal votes at the output.

## A line that remembers

The book has a second way of producing an impressively steady answer. It can remember the last one.

![ANT over two periodograms. The lower book line remains horizontal from 13:37 through 15:00 while both the upper article estimate and lower heatmap move.](assets/s06.svg)

*Figure 7. ANT as in Figure 1. Article above book, both 10–48, averaging 3, enhancement off. The common lower bound also matches the SuperSmoother cutoffs.* [Interactive study](assets/s06.html) · [Settings](assets/s06.json)

Write $r_t=\max_p R_t(p)$. The article divides by $r_t$. Whenever there's any positive score, one row therefore gets 1, even on a poor day for cycles. The book uses a form of automatic gain control, like a receiver that turns the gain down promptly after a loud transmission and restores it slowly:

$$
A_t=\max(r_t,0.995A_{t-1}),\qquad P_t(p)=R_t(p)/A_t\quad(A_t>0).
$$

At 13:36 the book's highest normalized score was 0.5680. The centroid was 13.52650 bars. A minute later the maximum fell to 0.4592. No row reached the book's 0.5 cutoff. At 14:00 the best score was just 0.2664, but the line still read 13.52650. It stayed there through 15:00: **84 consecutive closes without a fresh estimate**. At 15:01 it updated to 10.

The bright patch near 14:30 in the lower pane makes a useful objection. How can it be bright if nothing qualified? The viewer stretches each column from its own minimum to its own maximum before applying the gradient. It can put the hottest color on a weak maximum. I used the numerical heatmap values, not colors, to test the cutoff. Figure 2 uses a fixed vertical scale for precisely this reason.

Of 421 book columns, 212 had no qualifying row. The median absolute difference between the two period estimates was 1.07 bars; the mean was 4.76. Matching the search bounds removes one confounder, but the high-pass filter, normalization and threshold still differ. This isn't an isolated test of the high-pass filter.

I also repeated the comparison with enhancement on. The book line didn't move at any close. The article line changed by more than $10^{-12}$ bars at 383 closes. In the book the optional square comes after the weighing. In the article the cube goes on the scale.

## An orchestra of nobody

For a final control I set both plateaus of a step generator to 100 and added uniform pseudorandom noise. The input was $100+(2U_t-1)$, with $U_t$ from the shared Mulberry32 generator, seed 1729. No sinusoid, no trend, no change of level. I went back to the article defaults used for the 20-sample tone.

![Seeded noise above a heatmap whose brightest row stays at the lower bound of 8 through much of the displayed middle interval.](assets/s07.svg)

*Figure 8. Part of a 2,048-sample noise record, selected to show its longest run at one peak period. Dates are synthetic. Article, 8–48, averaging 3, enhancement off.* [Interactive study](assets/s07.html) · [Settings](assets/s07.json) · [Input](assets/noise.csv)

In the 1,792 observations from index 256 onward, 8 was the strongest row 557 times. The longest uninterrupted run was **108 samples**, indices 893–1000, labeled June 6 through November 2, 2028. Within that run the centroid itself sat exactly at 8 for 64 consecutive samples, indices 901–964. Across the full scored interval only two maxima were at 40 or above. The median absolute change of the line from one sample to the next was just 0.053 bars.

That long run sits at the shortest allowed period. I wouldn't describe it as the recovery of an eight-bar oscillator. The noise is filtered, consecutive calculations reuse much of their history, and each score carries 80% of its previous value forward. These aren't 108 independent witnesses. Nor is one chosen seed a false-alarm study. It supplies a counterexample to the idea that a persistent, narrow ridge by itself proves a periodic input.

## Back to eight bars

Here's a test I can apply at the close without knowing what the next bar will do. In Figure 1, take half the estimated period, rounding to the nearest integer with halves up. Before using that lookback on the **next** observation, require the following on each of the last three completed columns:

- The qualifying periods form one uninterrupted group, and the rounded centroid belongs to it.
- The strongest row is the same across the three columns and isn't either search boundary.

If either check fails, leave the existing lookback alone. This is my diagnostic, not a parameter recommendation from Ehlers. In book mode I'd first require a fresh centroid. Even in article mode, accepting this test is no reason to place an order. It checks whether a proposed horizon describes the recent spectrum. It says nothing about phase, direction, execution costs or expected return.

At 10:34 and 10:35 the peak was 22. At 10:36 it was 10, with another group still at 21–23. I would leave the lookback alone. Only afterwards do we learn that at 10:37 the estimate dropped to 10 exactly.

At 12:21, 12:22 and 12:23 the peak was 16 each time. The first two groups spanned 15–17 and the last 15–18. Eight bars was a defensible experiment for the next observation. I didn't need the fourth decimal place to make that distinction. I needed the column the decimal came from.

## Appendix A: The roofing filter

Use radians throughout. Let $z^{-1}$ delay a sequence by one accepted sample. The high-pass stage should reject a constant, so start with a difference, $1-z^{-1}$. Give it a real pole $b$ by dividing by $1-bz^{-1}$. At $z=-1$ the difference has gain 2 and the denominator becomes $1+b$, so the multiplier $(1+b)/2$ makes the gain there unity. The article chooses

$$
\theta=2\pi/H,\qquad b=\frac{1-\sin\theta}{\cos\theta},\qquad
G_A(z)=\frac{1+b}{2}\frac{1-z^{-1}}{1-bz^{-1}}.
$$

Multiply through by the denominator to recover the update for the high-pass output $h_t$:

$$
h_t=\frac{1+b}{2}(x_t-x_{t-1})+b h_{t-1}.
$$

The book uses two such sections with a different pole. Write

$$
\theta_B=\frac{2\pi}{\sqrt{2}H},\qquad
\alpha=\frac{\cos\theta_B+\sin\theta_B-1}{\cos\theta_B},\qquad b_B=1-\alpha.
$$

Squaring the section gives a second zero at constant input and a repeated pole:

$$
G_B(z)=\left[\frac{1+b_B}{2}\frac{1-z^{-1}}{1-b_Bz^{-1}}\right]^2,
$$

$$
h_t=(1-\alpha/2)^2(x_t-2x_{t-1}+x_{t-2})+2b_B h_{t-1}-b_B^2h_{t-2}.
$$

Near zero frequency each difference contributes a factor approximately proportional to frequency. Doubling a very low frequency therefore roughly doubles the one-pole amplitude response and quadruples the two-pole response. That's why the choice matters if the input itself grows toward long periods.

Both versions finish with the two-pole SuperSmoother (Ehlers, 2013, Eq. 3-3). Put $u=\sqrt{2}\pi/L$ and $a=e^{-u}$. Multiplying the factors for conjugate poles $ae^{\pm iu}$ gives $1-2a\cos(u)z^{-1}+a^2z^{-2}$. In recurrence notation set

$$
c_2=2a\cos u,\qquad c_3=-a^2,\qquad c_1=1-c_2-c_3.
$$

The numerator averages two consecutive inputs, giving a zero at $z=-1$. The choice of $c_1$ makes the low-pass section's gain at $z=1$ equal to one:

$$
G_{SS}(z)=\frac{c_1(1+z^{-1})/2}{1-c_2z^{-1}-c_3z^{-2}},\qquad
f_t=c_1\frac{h_t+h_{t-1}}{2}+c_2f_{t-1}+c_3f_{t-2}.
$$

The product $G_A G_{SS}$ or $G_B G_{SS}$ describes the linear front end. It cannot describe the normalization, selection or memory of the complete period estimator. That's why there's no single frequency-response curve or step-settling time for the ACP here.

## Appendix B: From a window to a column

The studies use the `autoCorrelationPeriodogram` identifier. These are the numerical controls, distinct from the choice of input field and display options.

| Setting | Admissible values | Effect |
|---|---|---|
| `source` | `article` (default) or `book` | Selects the entire recipe, including the order of enhancement |
| `minPeriod` ($L$) | Integer at least 3 and below $H$; omitted means 8 or 10 respectively | First row and low-pass cutoff period |
| `maxPeriod` ($H$) | Integer at least 5 and above $L$; default 48 | Last row, high-pass cutoff period and largest lag |
| `averagingLength` | Integer at least 2, or 0; default 3 | Fixed Pearson length, or the lag itself when zero |
| `enhanceResolution` | Boolean, default false | Article cube before the centroid or book display square afterwards |

The coefficients must remain finite and stable. Custom bounds generalize the published examples. Calculations use full-precision $\pi$ and $\sqrt{2}$ rather than the rounded constants in the listings.

For each lag $\ell=0,\ldots,H$ use $M$ pairs, with $M$ fixed or $M=\ell$ as selected. Define $X_j=f_{t-j}$ and $Y_j=f_{t-\ell-j}$ for $0\leq j<M$. Let $S_x,S_y,S_{xx},S_{yy},S_{xy}$ be the sums of $X_j,Y_j,X_j^2,Y_j^2,X_jY_j$, respectively, newest pair first. Expanding the centered dot product gives $S_{xy}-S_xS_y/M$ for $M>0$. Expanding the squared lengths in the same way and clearing the common factors yields

$$
V=(M S_{xx}-S_x^2)(M S_{yy}-S_y^2),\qquad
\rho_t(\ell)=\frac{M S_{xy}-S_xS_y}{\sqrt V}\quad\text{if }V>0.
$$

Otherwise **retain the preceding correlation at this lag**, initially zero. This also handles the empty lag-zero window in lag-dependent mode. There is no small positive constant added to the denominator. Only lags 3 through $H$ enter the projection, regardless of $L$.

Compute the projection and smoothed fourth power as in [The transform runs sideways](#the-transform-runs-sideways). Normalize using the selected divisor; a zero divisor gives an all-zero column. No minimum is subtracted in the numerical estimator. The remaining operations can be written compactly:

| Profile | Weights for the centroid | Include when | Returned spectrum |
|---|---|---|---|
| Article, plain | $P$ | $P\geq0.25$ | $P$ |
| Article, enhanced | $P^3$ | $P^3\geq0.25$ | $P^3$ |
| Book, plain | $P$ | $P\geq0.5$ | $P$ |
| Book, enhanced | $P$ | $P\geq0.5$ | $P^2$ |

The article also checks whether the column peak and the sum of included weights reach 0.25. One qualifying row suffices for both. With no qualifying rows retain the previous estimate, leaving it unavailable if none has ever existed. For the enhanced book **display**, the equivalent eligibility test is thus a displayed score of at least $0.5^2=0.25$, but the weights are still unsquared.

The first output contains $H-L+1$ dimensionless scores in increasing period order, spacing one bar. The second is the unrounded estimate in bars. The heatmap colors add no units: neither a decibel scale nor probabilities are implied.

## Appendix C: How much history is enough?

At lag $H$, the oldest of $M$ partners is $f_{t-H-M+1}$. Counting both endpoints takes $H+M$ accepted samples. When $M=\ell$ the furthest reach is $2H$. Thus the first public column with $H=48$ and $M=3$ appears on sample **51**, index **50**. Setting the averaging length to zero moves it to sample **96**, index **95**. This is a history requirement, not the age of all information in the calculation.

The standalone calculation initializes absent prices, filter states, correlations, smoothed scores and the normalization reference to zero. It updates them from the first finite sample, masking the outputs until that history is full. The initial internal period of zero isn't a valid estimate. A centroid computed during warmup can subsequently be held. On an all-zero stream the primed spectrum is zero and the period remains unavailable. A positive constant has an initial jump from the assumed zero prehistory, just as in Figure 4.

A missing input (`NaN`) yields an empty column and unavailable period for that observation without advancing any state, including the decay of the book divisor. Reset restores the initial conditions. Later prices never revise an earlier calculated column. Missing observations and market closures are reasons to keep the unit **bars** rather than convert the result uncritically to elapsed minutes.

## Reproducing the studies

From the repository root, with Go and Node.js available:

```sh
(cd go && go build ./cmd/istudy)
cd notes/indicators/john-ehlers/auto-correlation-periodogram
bash assets/run.sh --svg
```

The SVG step needs Node-resolvable Playwright and its Chromium build. Omit `--svg` to rebuild just the inputs and self-contained HTML studies. The interactive links are local files: download and open in a browser if a repository viewer shows source. [The runner](assets/run.sh) uses the shared generator with the [tone](assets/tone.json), [sweep](../../shared/skills/indicator-essay/recipes/linear-period-sweep.json), [mixture](../../shared/skills/indicator-essay/recipes/three-sinusoids.json) and [noise](assets/noise.json) recipes. Figure 2 is a separate vector drawing from the two saved columns, not a screenshot.

The [ANT settings](../../shared/data/ant-settings.json) feed earlier history, emit the final 2,048 observations and select the stated 421 closes inclusively. The trade price is the input; volume is shown for context. For a numerical check, run `../../../../go/istudy assets/s01.json /tmp/acp` from the essay directory. In `/tmp/acp-data.json`, match the heatmap and scalar by timestamp. Row $p$ is `values[p - parameterFirst]`. Use the stored observations rather than the interpolated line or a sampled pixel.

For the single-component controls in Figure 6, retain one component at a time in a copy of the mixture recipe, setting `minimalValue` to 98 to keep the mean at 100. For the second mixture replace only the periods. Use the same generator and Figure 6 settings with the new CSV. For the extra comparison in Figure 7, set `enhanceResolution` to `true` in **both** indicator entries of a copy of its settings. The 383 changes count absolute differences above $10^{-12}$, not changes rounded to whole bars.

**Numerical check.** I generated the figures with the Go calculator and replayed Figure 4 in all five implementations. Input values, output timestamps, missing positions and column lengths agreed. Every implementation picked 20 as the strongest period on all 512 settled observations. Across the whole record the largest absolute differences from Go were $3.84\times10^{-13}$ bars in the estimate and $1.75\times10^{-13}$ in a spectral cell. This check does not establish agreement to 13 decimal places or cover every configuration.

## References

Ehlers, J. F. (2013). *Cycle analytics for traders: Advanced technical trading concepts*. Wiley. [https://doi.org/10.1002/9781118728611](https://doi.org/10.1002/9781118728611)

Ehlers, J. F. (2016, September). Measuring market cycles. *Technical Analysis of Stocks & Commodities, 34*(9), 11–16.

Khintchine, A. (1934). Korrelationstheorie der stationären stochastischen Prozesse. *Mathematische Annalen, 109*(1), 604–615. [https://doi.org/10.1007/BF01449156](https://doi.org/10.1007/BF01449156)

McCrary, D. (2016, September). [TradeStation: September 2016](https://www.traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html). *Traders' Tips, Technical Analysis of Stocks & Commodities*.

Wiener, N. (1930). Generalized harmonic analysis. *Acta Mathematica, 55*, 117–258. [https://doi.org/10.1007/BF02546511](https://doi.org/10.1007/BF02546511)

[BibTeX](references.bib)
