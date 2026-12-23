# FM Demodulator (FMD)

John F. Ehlers' FM timing waveform from *A Technical Description of Market
Data for Traders*, Technical Analysis of Stocks & Commodities, May 2021.

## Parameters and inputs

- `period`: integer at least 1, default 30. Coefficients must remain numerically
  resolvable and stable. This is a filter design period, not an output warmup.
- `input_mode` (`inputMode` in camelCase APIs/JSON): `close_open` (default) or
  `close_difference`, fixed for an instance.

The default input is the completed bar's Close−Open. The alternative uses
successive closes and returns NaN for its first close. Quote updates use Ask−Bid
in paired mode and successive mid-prices in difference mode. Scalar and trade
updates use zero paired movement or successive values/prices respectively.
The default mnemonic is `fmd(30)`; the alternative is
`fmd(30,close_difference)`. There are no configurable component selectors.

## Streaming calculation

With derivative `d`, compute `h = clip(10*d, -1, 1)`. Gain 10 and the limiter
bounds are fixed. Compute coefficients once at construction using full-precision
square root of 2 and pi:

```
a1 = exp(-sqrt(2)*pi/period)
c2 = 2*a1*cos(sqrt(2)*pi/period)
c3 = -a1*a1
c1 = 1-c2-c3
```

The first TWO derivative observations return raw `d` and seed the output
history, while limited `h` seeds separate input history. Starting with the
third derivative:

```
output = c1*(h+h_previous)/2 + c2*output_previous + c3*output_two_back
```

Preserve this evaluation order and binary64 state without rounding. Work and
storage are O(1). A missing first close-only difference does not advance the
smoother startup. Reset clears all observation histories and restores NaN.
Invalid inputs and arithmetic overflow are rejected before state is committed.

There is one scalar oscillator output in its own pane. The plotting zero line
is not an output. The result is NOT constrained to [-1,1]: raw startup seeds
and two-pole overshoot can exceed the limited input range. It is a timing
waveform, not a calibrated frequency or a trading recommendation.

## Reference data and sources

All 14 supplied periods (30, 1, 2, 3, 5, 8, 10, 14, 20, 48, 60, 100, 126,
252) use the same 252 close/open pairs. Fixture files are copied unchanged from
`to-convert/john-ehlers/fm-demodulator/`; expected values use 15 significant
export digits. Tests compare against these fixed values, never regenerate them.

- Ehlers, John F. (2021). *A Technical Description of Market Data for Traders*.
  Technical Analysis of Stocks & Commodities, 39(5), 8–14.
- [MESA AM/FM paper](https://www.mesasoftware.com/papers/AMFM.pdf).
- [May 2021 Traders' Tips](https://www.traders.com/Documentation/FEEDbk_docs/2021/05/TradersTips.html).
- Ehlers, John F. (2013). *Cycle Analytics for Traders*, chapters 3 and 7. Wiley.

The reference intentionally replaces the article's rounded constants 1.414
and 3.14159 with full-precision sqrt(2) and pi.
