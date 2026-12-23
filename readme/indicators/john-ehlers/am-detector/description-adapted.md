# AM Detector (AMD)

John F. Ehlers' amplitude modulation detector from **A Technical Description of
Market Data for Traders**, Technical Analysis of Stocks & Commodities, May 2021.

For a completed bar, let `d[t] = close[t] - open[t]`. The detector computes
`envelope[t] = max(abs(d[t-j]), j=0..E-1)` and
`value[t] = sum(envelope[t-j], j=0..A-1) / A`.
The default envelope length E is 4 and average length A is 8. Both must be
positive integers. Changing the window constants is the reference's research
extension to the article. The result is volatility in price units, independent
of movement direction. It belongs in its own chart pane.

Only complete observed windows contribute. Paired mode first produces a value
at zero-based index `E+A-2`; defaults have ten NaNs followed by a value on the
11th observation. For E=A=1 the first output is the absolute candle body.
`close_difference` instead uses successive closes. Its first observation only
establishes a previous close, so its first numeric index is `E+A-1`.

All ports sum complete envelopes newest to oldest with ordinary binary64
addition on every update. No partial averages, fabricated history, or rolling
sums are used. Storage and work are bounded by O(E+A). A constant difference
produces its absolute magnitude once primed. A default-window isolated spike
of 8 produces `1,2,3,4,4,4,4,4,3,2,1`, then zero.

The input mode is fixed at construction. Bars use Close/Open in paired mode,
quotes use Ask/Bid, and scalars/trades use the same price for open and close
(zero movement). Close-to-close mode uses bar Close, quote Mid, scalar Value,
or trade Price. Paired bars exclude opening gaps; successive closes include
them. Entity updates return one scalar at the input timestamp.

Reset clears all observations and output while retaining configuration. Inputs
and candidate arithmetic must remain finite; rejected updates do not consume
observations or alter current output. Checked APIs in Go, Zig, and Rust report
errors; their conventional update wrappers panic on errors. Python and
TypeScript raise exceptions. Output availability uses NaN until priming.

The mnemonic is `amd(E,A)` in paired mode and
`amd(E,A,close_difference)` in the alternate mode. The short name is AMD.
Every port tests all 16 supplied reference cases against unchanged fixtures,
including the final-only (4,249)/(252,1) cases and all-NaN (4,250) case.
The default 252-bar fixture ends at 1.6775.
