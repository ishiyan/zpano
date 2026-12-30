# Three treatments of the same material

These passages illustrate editorial decisions. They are not historical evidence, a bibliography or substitute captions. Check the relevant sources and charts before stating observations in an entry.

## Definition

**Weak:** The moving average is a powerful and popular tool for identifying trends.

**Essay:** What does a twenty-day average remember about the first of those days? Exactly as much as it remembers about the last.

**Entry:** The simple moving average (SMA) is the arithmetic mean of the most recent $N$ observations, including the current observation. Each contributes a weight of $1/N$. When applied to closing prices, the result has the same units as the price.

## Historical attribution

**Weak:** Wilder was the first to discover overbought markets.

**Essay:** The name “relative strength” invites a search for a second security. Wilder's calculation contains only one.

**Entry:** Wilder (1978) described the relative strength index (RSI) in *New Concepts in Technical Trading Systems*. In this construction, the comparison is between gains and losses in one series. It does not require the price of a benchmark security.

The entry attributes a particular description without asserting priority for a broader idea. In an actual article verify the edition and supply the matching reference and BibTeX record.

## Derivation and interpretation

**Weak:** The formula clearly shows that the average follows the trend.

**Essay:** The average rose on a down day. The missing observation was the one that left the window.

**Entry:** Consecutive windows of length $N$ share $N-1$ observations. Subtracting their sums cancels these observations, leaving

$$
y_t-y_{t-1}=\frac{x_t-x_{t-N}}{N}.
$$

The sign of the change therefore depends on the incoming and departing prices. A decline from 103 to 102 still raises a 20-sample average by 0.10 if the departing price was 100.

## Intuition and its boundary

**Weak:** Smoothing gives the market inertia.

**Essay:** A thermometer carried indoors takes time to agree with the room. The room need not be getting warmer.

**Entry:** A first-order smoother behaves like a thermometer whose reading closes a fixed fraction of the remaining temperature difference at each observation. After a sudden change to a constant input, the output continues to move. This persistence belongs to the measuring process; it does not imply persistence in the input.

## Chart interpretation

**Weak:** The longer average is smoother but a little slower.

**Essay:** Price has completed its entire journey by the time the longer average takes its first quarter-point step.

**Entry:** For the step from 100 to 110, the first affected values of the 10- and 40-sample averages are 101 and 100.25, respectively. Each new observation replaces one pre-step value. The averages reach 110 on the tenth and fortieth post-change observations, counting the first changed sample as one. Neither exceeds 110 because each output is a convex combination of the two levels.

## Questions and limitations

**Weak:** An RSI above 70 signals that a reversal is imminent.

**Essay:** The oscillator has reached the top of its scale. The price has made no such commitment.

**Entry:** An RSI above 70 indicates that smoothed gains account for more than 70% of the sum of smoothed gains and losses, provided the denominator is positive and the ratio is evaluated. The reading does not determine the size of the next change. Multiplying both smoothed quantities by the same positive factor leaves the ratio unchanged outside the numerical guard, so histories with different magnitudes can produce the same reading.
