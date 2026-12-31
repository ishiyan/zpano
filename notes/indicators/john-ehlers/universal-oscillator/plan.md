# Codex conversation

## User

Read `notes/indicators/shared/skills/indicator-description/SKILL.md` and plan entriy on the following Ehlers' indicator:
Elegant Oscillator using `readme/indicators/john-ehlers/universal-oscillator/description.md`, write output to `notes/indicators/john-ehlers/universal-oscillator/`.

## Assistant

I’ll read the skill, plan entry, and source description first.

## Activity

    $ wc -l notes/indicators/shared/skills/indicator-description/SKILL.md readme/indicators/john-ehlers/universal-oscillator/description.md; cat readme/indicators/john-ehlers/universal-oscillator/description.md; rg -in 'elegant oscillator|universal oscillator' notes/indicators -g '*plan*'
       39 notes/indicators/shared/skills/indicator-description/SKILL.md
      836 readme/indicators/john-ehlers/universal-oscillator/description.md
      875 total
    # Universal Oscillator: research prototype master reference
    
    `universal-oscillator.py` implements John F. Ehlers' January 2015 Universal Oscillator. Class `UniversalOscillator(band_edge=20)` consumes one scalar raw price per `update(price)` and returns one dimensionless value. Its calculation is raw price → two-bar difference divided by two → SuperSmoother → fast-attack, slow-decay automatic gain control (AGC). Only the SuperSmoother period is configurable.
    
    The supplied article and TradeStation listing are the numeric authority. This document contains their relevant theory and complete article listings, relevant book mathematics, source differences, startup conventions, porting instructions, and references. It is sufficient to implement the indicator after copying this folder without the source tree.
    
    ## Article and book investigation
    
    All 17 supplied chapters and the contents of the 2013 *Cycle Analytics for Traders* were searched. There is no Universal Oscillator definition or listing. The article describes a new combination of familiar components, so there is no book Universal Oscillator implementation to use as a competing reference.
    
    Book equation 3-3 is the same SuperSmoother, while chapter 5 derives the same 0.991 AGC envelope. Chapter 2 supplies the EMA used in the article's market synthesizer. Chapters 6 and 7 discuss spectral power laws and spectral dilation. Chapter 12's Even Better Sinewave has a related aim of interpreting both cycles and trends, but its recursive high-pass and three-bar RMS normalization are different calculations. The complete source investigation and concrete Tips differences are reproduced below.
    
    This oscillator also differs from the earlier Quotient Transform: it replaces the fixed 100-bar recursive two-pole high-pass with a finite two-bar difference, uses default low-pass period 20, retains explicit first-three-bar filter overrides and an initial peak of 1e-7, and applies no final quotient mapping. Do not substitute a two-pole Roofing filter or a book Sinewave calculation.
    
    ## Principles, physical analogies, and the market model
    
    The article motivates the method with colored noise. White light contains a broad range of wavelengths; white noise is described by a flat power spectral density. Pink or red noise gives more weight to slower components. The article uses the analogy of a bright radio hiss for white noise and a gentle rain shower for pink noise. Its engineering example generates correlated radar echoes with a white-noise source followed by a first-order smoothing circuit; the financial analogue is random numbers followed by an EMA.
    
    A recursive smoothing circuit retains a fading contribution from previous input, much like energy stored in a capacitor. This motivates the author's phrase “noise with memory.” The model is an approximate way to describe a spectrum, not an assertion that independent Gaussian noise accurately describes all price behavior. A flattened spectrum alone does not establish independent samples or erase all market information.
    
    The article prints the general power law
    
    $$\text{Pink noise}=\frac{K}{f^\alpha}.$$
    
    It sets $\alpha=1$ and uses amplitude doubling when period doubles, equivalent to approximately $20\log_{10}2=6.0206$ dB per octave. It calls $\alpha=0$ white and $\alpha=2$ red. These statements mix amplitude and power conventions. Under the conventional **power spectral density** convention, $S_p(f)\propto1/f$ is pink and its amplitude density is $\sqrt{S_p(f)}\propto1/\sqrt f$; $S_p(f)\propto1/f^2$ is red/Brownian and has amplitude density $1/f$. The EMA simulation and differentiator argument correspond approximately to the latter amplitude slope. This distinction changes theoretical claims about whitening, but not the listed indicator equations.
    
    Chapter 6 explicitly observes that differentiation lowers a power-spectrum exponent by two and integration raises it by two. For conventional $S_p(f)\propto f^{-\alpha}$, a low-frequency differentiator produces approximately $S_w(f)\propto f^{2-\alpha}$; exact low-frequency whitening would correspond to $\alpha=2$. The chapter's supplied log equation has a missing minus sign: the correct relation is $\log(C/f^\alpha)=\log C-\alpha\log f$. Its accompanying prose correctly describes slope $-\alpha$.
    
    ## From the EMA synthesizer to approximate whitening
    
    The article's synthetic market uses random $r_t$ between 0 and 100 and
    
    $$s_t=0.004r_t+0.996s_{t-1},\qquad s_1=50.$$
    
    Auxiliary half-smoothed random variables create high and low bars. They are source context only: the master consumes the supplied closes and does not generate random prices.
    
    Book equation 2-2 supplies the general EMA,
    
    $$m_t=\lambda p_t+(1-\lambda)m_{t-1},\qquad 0<\lambda\le1,$$
    
    with transfer function and impulse response
    
    $$H_{EMA}(z)=\frac{\lambda}{1-(1-\lambda)z^{-1}},\qquad h_n=\lambda(1-\lambda)^n\quad(n\ge0).$$
    
    The book's impulse input has amplitude $1/\lambda$, so its displayed output sequence is $1,(1-\lambda),(1-\lambda)^2,\ldots$. Under an indefinitely rising unit-per-bar input, its static lag is $L=(1-\lambda)/\lambda$, equivalently $\lambda=1/(L+1)$; matching an N-bar SMA's static lag gives book equation 2-3, $\lambda=2/(N+1)$. These are EMA background relationships, not Universal Oscillator parameters.
    
    An exact inverse of the synthetic recursion, if applied to observed prices, would be
    
    $$r_t=\frac{p_t-0.996p_{t-1}}{0.004}.$$
    
    The author deliberately approximates 0.996 by 1 and discards a scale factor, yielding
    
    $$p_t\approx\text{WhiteSpectrum}_t+p_{t-1},\qquad \Delta p_t=p_t-p_{t-1}\approx\text{WhiteSpectrum}_t.$$
    
    The exact EMA inverse is **not** implemented. Neither 0.004 nor 0.996 is an oscillator configuration parameter.
    
    A one-bar difference has transfer response $1-z^{-1}$ and gain 2 at Nyquist. The article avoids that high-frequency amplification by averaging two adjacent differences:
    
    $$w_t=\frac{(p_t-p_{t-1})+(p_{t-1}-p_{t-2})}{2}=\frac{p_t-p_{t-2}}{2}.$$
    
    This three-tap finite impulse response filter uses coefficients $(1/2,0,-1/2)$. The zero middle coefficient does not change the two-bar historical requirement. Its transfer function and frequency response, with $\omega=2\pi f$, are
    
    $$H_W(z)=\frac{1-z^{-2}}2,\qquad H_W(e^{i\omega})=i e^{-i\omega}\sin\omega,$$
    
    $$|H_W(e^{i\omega})|=|\sin\omega|,\qquad 0\le f\le0.5\ \text{cycles/bar}.$$
    
    It has zero transmission at DC ($f=0$), unit gain at a four-bar cycle ($f=0.25$), zero transmission at Nyquist ($f=0.5$), and never amplifies a sinusoid above unit gain. Near DC, $|\sin\omega|\approx\omega$, giving approximately 6 dB/octave amplitude equalization. This is exact mathematics for the FIR filter; interpreting its result as “white noise” relies on the approximate input-spectrum model.
    
    The equivalent pair of stages is a first difference followed by a two-element average. Preserve the direct `(price-price_two_bars_ago)/2` arithmetic in ports so rounding follows the master.
    
    ## SuperSmoother: complete coefficient and recurrence equations
    
    Let $B$ be the configured BandEdge period in bars. The full-precision implementation of book equation 3-3 and the article is
    
    $$
    \begin{aligned}
    \beta&=\frac{\sqrt2\pi}{B},&a&=e^{-\beta},\\
    c_2&=2a\cos\beta,&c_3&=-a^2,\\
    c_1&=1-c_2-c_3,\\
    f_t&=\frac{c_1(w_t+w_{t-1})}{2}+c_2f_{t-1}+c_3f_{t-2}.
    \end{aligned}
    $$
    
    The article names a, c2 as `a1`, `b1`/`c2`. Its printed exponential uses 1.414 and 3.14159, while its cosine uses degrees `1.414*180/BandEdge`. Replace the constants with sqrt(2) and pi and use radians for the cosine. Both use exactly the same radian angle beta in the master. Keep c3 negative and **add** its historical contribution.
    
    The filter originates from a modified digital Butterworth approximation. Two damped rotating poles describe recursive memory; the input average supplies a zero at Nyquist at the cost of half a bar of delay. Its transfer response is
    
    $$H_{SS}(z)=\frac{\frac{c_1}{2}(1+z^{-1})}{1-c_2z^{-1}-c_3z^{-2}},$$
    
    with poles $ae^{\pm i\beta}$. For finite ordinary B values these poles have magnitude $a<1$. The DC gain is 1 in exact arithmetic. “Band edge” is the source's critical-period setting; it does not define a hard rectangular cutoff. Shorter-period components are attenuated gradually, and the digital approximation need not have exactly -3 dB at the configured period for every B.
    
    The extra average of $w_t+w_{t-1}$ is required even though w itself already averages two differences. Omitting it changes the filter. Before AGC, the complete linear response is
    
    $$H_{linear}(z)=\frac{c_1(1-z^{-1})(1+z^{-1})^2}{4(1-c_2z^{-1}-c_3z^{-2})}.$$
    
    It has a single DC zero and a double Nyquist zero. Unlike two-pole Roofing with its double DC zero, a continuing linear price ramp produces a sustained momentum input rather than fading to zero. AGC makes the complete indicator nonlinear and state dependent, so $H_{linear}$ is not a transfer function of the normalized output.
    
    ## Peak-envelope normalization: complete equations and derivation
    
    Let $d=0.991$ and $\varepsilon_0=10^{-7}$. The seed is fixed and is used **once**. With the startup conditions below,
    
    $$P_1=\varepsilon_0,\qquad P_t=\max(dP_{t-1},|f_t|)\quad(t\ge2).$$
    
    Initialize $U_0=0$ and apply the exact article conditional
    
    $$U_t=\begin{cases}f_t/P_t,&P_t\ne0,\\U_{t-1},&P_t=0.\end{cases}$$
    
    Compare today's magnitude against the **decayed** prior peak, not the undecayed prior peak. The recurrence is a peak detector with fast attack and slow discharge, analogous to an audio AGC circuit. The peak immediately resets when a new magnitude exceeds the decayed envelope. Otherwise it retains fading memory. It is neither a rolling maximum nor RMS normalization.
    
    Because $P_t\ge|f_t|$, the normal finite-arithmetic ratio is within [-1,1]. New envelope peaks may produce repeated +1 or -1 values. No extra clipping, percentage scaling, quotient transform, output smoother, or fixed-period maximum is applied. The plotted zero line is a reference level rather than another computed output.
    
    Between resets, $P_{t+n}=d^nP_t$ and the half-life is
    
    $$n_{1/2}=\frac{\ln(1/2)}{\ln(0.991)}\approx76.6693\ \text{accepted bars}.$$
    
    Chapter 5 uses K for this decay (there is no quotient K in this oscillator). Its complete design argument uses the half-cycle decay factor $G(T)=d^{T/2}$. For periods 10 and 48 bars,
    
    $$R=\frac{d^{24}}{d^5}=d^{19},\qquad -1.5=20\log_{10}R,$$
    
    $$R=10^{-1.5/20}=10^{-0.075}\approx0.841395,\qquad d=10^{-1.5/(20\cdot19)}\approx0.990952029793611.$$
    
    The provided book prints `10^(-0.75)` at the intermediate step; -1.5/20 equals -0.075, and its approximate 0.841 ratio agrees with the corrected exponent. The author explicitly selects **0.991** for his algorithms. Keep that setting rather than substituting 0.990952... or retuning it to BandEdge. The source calls the envelope factor “Gain”; the actual multiplier applied to the signal is $1/P_t$, which varies with reset timing and signal shape.
    
    Similarly, keep the initial peak of **1e-7**. It is an algorithmic initialization choice, not a truncated mathematical constant. It is not a repeated epsilon floor. Tiny signals initially normalize against the decaying seed, so arbitrary price-scale invariance is not exact before the signal sets the envelope. After the envelope becomes signal dominated, positive scaling of price variations cancels approximately in numerator and denominator. A constant input gives zero output while the seed decays.
    
    ## Configuration, public interface, and valid ranges
    
    | Setting | Shortcut | Default | Valid values | Meaning |
    | --- | --- | ---: | --- | --- |
    | `band_edge` | `BE` | 20.0 | Finite real $B\ge2$ | SuperSmoother coefficient period in accepted bars. Fractional values supported. |
    | Fixed peak decay | — | 0.991 | Fixed source value | Fast-attack/slow-decay envelope. |
    | Fixed initial peak | — | 1e-7 | Fixed source value | One-time first-bar seed. |
    
    Only `band_edge` is a constructor parameter. The article does not prescribe a strict parameter range; TradeStation rejects values at or below zero, AmiBroker's user interface uses 2–100, and the article itself discusses values 150–200. This master requires at least 2 bars to respect the sampling limit and accepts fractional periods. It imposes no arbitrary 100-bar upper cap. Extremely large finite periods can reach binary64 coefficient-resolution limits; such settings have little practical meaning.
    
    Default 20 is the article's short-term example, 50 its trend example, and 150–200 its suggested longer trend range. A smaller B admits more high-frequency activity; a larger B smooths more strongly and increases phase delay. There is no lookback window of size B, and B does not determine startup length.
    
    `update(price)` accepts finite positive, zero, or negative raw prices and returns one float. Infinity raises `ValueError` before any state change. A NaN input returns NaN without changing any state. `band_edge` is read-only; create a new object for a different coefficient setting. `reset()` clears all histories and restarts the source initialization. `warmup_bars` is 3; `is_primed` becomes true on accepted finite bar 4.
    
    ## Exact startup and missing-input contract
    
    The article explicitly overrides the first three filtered values. With zero historical filter states the overrides simplify to
    
    $$f_1=0,\quad f_2=c_2f_1=0,\quad f_3=c_2f_2+c_3f_1=0.$$
    
    Store the first two real raw prices with $w_1=w_2=0$. On bar 3 compute $w_3=(p_3-p_1)/2$ and retain it, even though $f_3$ is forced to zero. Initialize $P_1=10^{-7}$; decay it on bars 2 and 3. These bars have internal $U=0$ and are returned as **NaN** to indicate startup. The original platform plots these zeros; masking them is the master's explicit API availability convention.
    
    On bar 4, calculate
    
    $$w_4=(p_4-p_2)/2,\qquad f_4=c_1(w_4+w_3)/2,$$
    
    $$P_4=\max(0.991^3\cdot10^{-7},|f_4|),\qquad U_4=f_4/P_4.$$
    
    Bar 4 is the first visible output for every B. This matches the article's explicit filter override order and eliminates the need for unknown raw price prehistory: old white-noise values on the first two bars do not affect later calculations because those filter outputs are overridden. Starting the ordinary filter on bar 3, forgetting to save w3, seeding the peak anew on bar 2, or waiting B bars would create different outputs.
    
    For the shared closes at default B=20, the first five visible outputs are approximately `1, 1, 0.901016533908932, 0.387820052439119, -0.672900416889213`. The first value is bar 4, not bar 5.
    
    A NaN call is an omitted observation: no count increment, raw-price shift, white-history shift, filter update, output-state update, or peak decay. The next finite input follows the previous finite input. Consequently coefficients operate on accepted observations rather than elapsed calendar time. Infinity is rejected before mutations. Priming means availability, not that a long-period recursive transient has settled.
    
    Compute white noise, filtered value or startup override, decayed/reset peak, normalized output, then commit histories and increment the count. All old histories must be read before shifting. Scalar work and storage are O(1): two raw prices, one previous white value, two filtered values, peak, previous normalized output, and count.
    
    ## Calculation flow
    
    ```mermaid
    flowchart TD
        A[Receive scalar raw price] --> B{NaN?}
        B -- Yes --> N[Return NaN and preserve every state]
        B -- No --> C{Finite?}
        C -- No --> E[Raise ValueError before state changes]
        C -- Yes --> D{Two real prior prices?}
        D -- No --> Z[Set current white value to zero]
        D -- Yes --> W[Compute half the two-bar price difference]
        Z --> T{Accepted bar at most 3?}
        W --> T
        T -- Yes --> F0[Force current filtered value to zero]
        T -- No --> F[Apply SuperSmoother using current and previous white]
        F0 --> S{First accepted bar?}
        F --> S
        S -- Yes --> P0[Seed peak once to 1e-7]
        S -- No --> P[Decay previous peak by 0.991]
        P0 --> M[Reset peak if current magnitude exceeds it]
        P --> M
        M --> V{Peak nonzero?}
        V -- Yes --> U[Divide filtered value by peak]
        V -- No --> H[Retain previous normalized output]
        U --> K[Commit raw white filter peak output histories and count]
        H --> K
        K --> Q{Count at least 4?}
        Q -- No --> NN[Return NaN while retaining calculated state]
        Q -- Yes --> O[Return oscillator]
    ```
    
    ## Interpretation and limits of source claims
    
    The normalized output is momentum-like. Positive values mean the smoothed whitened difference is positive; negative values mean it is negative. Larger B lets slower variations dominate. A rising linear price ramp has $w_t$ equal to its slope, SuperSmoother output tending to that slope, and normalized output tending toward +1 for a positive slope or -1 for a negative slope.
    
    The whitening FIR removes DC, has an approximate differentiating phase lead relative to a low-frequency price cycle, and suppresses Nyquist. SuperSmoother still has frequency-dependent phase delay. These effects can align oscillator turning points closely with price swings in selected data, but do not give a universal zero-delay or predictive filter. AGC is memory dependent and changes waveform shape; it does not preserve an exact linear spectrum.
    
    A price step of size A produces two whitening pulses of amplitude A/2, followed by zero. Smoothing these pulses creates a transient response, and normalization can make that response prominent. The article's observed reduced gap ringing is a qualitative comparison; the implementation neither deletes gaps nor guarantees absence of ringing. No gap detector, reset-on-session-opening rule, trading position, alert, or crossover event is part of the scalar master output.
    
    The synthetic EMA and random generator illustrate a model. Similar-looking charts and profitable trading on one synthetic example are not mathematical proofs of predictability or optimality. Source statements about an “optimum” oscillator and “zero lag” are preserved below so later agents can distinguish the author's motivation from the exact implementable recurrence.
    
    ## Precision and reference-data contract
    
    Numeric calculation uses scalar binary64 and standard-library `math`. Use full-precision sqrt(2) and pi; do not round coefficients or recursive state. Preserve subtraction and recurrence operation order when practical. A port may produce small differences from math-library implementations or fused arithmetic; compare finite fixture values with a suitable relative/absolute tolerance, such as $10^{-11}$ for these dimensionless examples. Compare NaN masks and array lengths exactly.
    
    The required full-precision constants cannot simultaneously reproduce every decimal of code evaluated with literal 1.414 and 3.14159. The independent test oracle extracts the original article expressions and replaces these constants precisely. It separately verifies source startup, seed, decay order, and synthetic inputs rather than trusting generated fixtures alone. Across all 12 cases on the shared closes, the largest absolute difference between master and precise source expressions is `4.44089209850063e-16`. At the default BandEdge=20, precise versus literal truncated-source output differs by up to `0.000238041045997561`.
    
    Only fixture serialization rounds, to **15 significant decimal digits** with `.15g`. Integral outputs are written with a decimal suffix, for example `1.0`, so Rust and Zig can use f64 literals. All expected arrays contain 252 values with three leading NaNs. The copied original input-close/high/low/open arrays remain unchanged.
    
    The master embeds all 252 INPUT_CLOSE values inside `__main__`. Generation checks that these exactly match `test_testdata.py`, writes Python expected lists, rereads and verifies their decimal precision and length, then copies the saved decimals to the other languages. No port independently computes the reference. Generated-section markers allow repeat generation without duplicating arrays or changing input data.
    
    From this folder:
    
    ```bash
    python3 universal-oscillator.py
    python3 test_universal_oscillator.py
    # Regenerate all confirmed reference cases:
    python3 universal-oscillator.py --generate-reference-data
    ```
    
    The numeric class is above the fixture-tooling boundary. File parsing and formatting helpers below it are optional conversion utilities. All use the standard Python library.
    
    ## Confirmed reference parameter cases
    
    The following **12 cases** were confirmed by the user on 2026-10-20. Each uses fixed decay 0.991 and one-time peak seed 1e-7. The limit is 64 cases.
    
    | Array suffix | Parameters | What it tests |
    | --- | --- | --- |
    | `BE2` | `band_edge=2` | Minimum supported band edge: two-bar sampling limit and short-period coefficients. |
    | `BE4` | `band_edge=4` | Band edge at the whitening filter maximum-gain four-bar period. |
    | `BE5` | `band_edge=5` | Very short smoothing: sensitivity to rapid price changes. |
    | `BE10` | `band_edge=10` | Book SuperSmoother recommendation: short-cycle smoothing with article whitening. |
    | `BE20` | `band_edge=20` | Article default: short-term universal oscillator. |
    | `BE20_5` | `band_edge=20.5` | Fractional band edge: real-valued coefficient calculation without integer truncation. |
    | `BE30` | `band_edge=30` | Intermediate smoothing between the default and trend example. |
    | `BE50` | `band_edge=50` | Article trend illustration: suppress cycles shorter than fifty bars. |
    | `BE100` | `band_edge=100` | Long smoothing: persistent recursive memory and reduced short-term variation. |
    | `BE150` | `band_edge=150` | Lower endpoint of the article suggested trend-identification range. |
    | `BE200` | `band_edge=200` | Upper endpoint of the article suggested trend-identification range. |
    | `BE252` | `band_edge=252` | Full-record-length band edge: long transient while output remains available from bar four. |
    
    BandEdge uses shortcut `BE`; decimal points become underscores, e.g. `BE20_5` for 20.5. Python names start `EXPECTED_`, for example `EXPECTED_BE20`. Go, TypeScript, and Zig use `expectedBE20`; Rust uses `expected_be20`.
    
    | Language | File | Expected declaration | NaN |
    | --- | --- | --- | --- |
    | Python | `test_testdata.py` | List assignment | `math.nan` |
    | Go | `testdata_test.go` | `package universaloscillator`; `var expectedBE20 = []float64{...}` | `math.NaN()` |
    | TypeScript | `testdata.ts` | `export const expectedBE20: number[] = [...]` | `NaN` |
    | Rust | `testdata.rs` | `pub fn expected_be20() -> Vec<f64> { vec![...] }` | `f64::NAN` |
    | Zig | `testdata.zig` | `pub fn expectedBE20() [252]f64 { return .{...}; }` | `nan` |
    
    Every array is preceded by two comments: its “What it tests” text and the parameter name/value. Rust copied inputs remain within their existing `#[cfg(test)] pub mod testdata`; expected functions are at file scope. Zig retains `const math = @import("std").math;` and `const nan = math.nan(f64);`. Go imports `math`.
    
    ## References and BibTeX
    
    - John F. Ehlers, “Whiter Is Brighter,” *Technical Analysis of STOCKS & COMMODITIES*, 33(1), January 2015, pp. 17–22. [Local article](../../tasc/2015-01-whiter-is-brighter/content.md), [published article](https://technical.traders.com/archive/article.asp?file=%5CV33%5CC01%5C908EHLE.pdf).
    - [Traders' Tips, January 2015](https://www.traders.com/Documentation/FEEDbk_docs/2015/01/TradersTips.html), [local collection](../../tasc/2015-01-whiter-is-brighter/tips/tips.md). Numeric comparisons of the supplied files are reproduced below.
    - John F. Ehlers, *Cycle Analytics for Traders: Advanced Technical Trading Concepts*, Wiley, 2013. [Contents](../../2013-cycle-analytics-for-traders/toc.md), [chapter 2](../../2013-cycle-analytics-for-traders/ch2.md), [chapter 3](../../2013-cycle-analytics-for-traders/ch3.md), [chapter 5](../../2013-cycle-analytics-for-traders/ch5.md), [chapter 6](../../2013-cycle-analytics-for-traders/ch6.md), [chapter 7](../../2013-cycle-analytics-for-traders/ch7.md), [chapter 12](../../2013-cycle-analytics-for-traders/ch12.md).
    - [Implementation investigation](../../tasc/2015-01-whiter-is-brighter/implementation-comparison.md), project source audit dated 2026-10-20, reproduced below.
    
    The article's further reading is retained with the original text. Those works were not used as independent numeric oracles; their records below identify the works cited by the article.
    
    ```bibtex
    @article{ehlers2015whiter,
      author    = {Ehlers, John F.},
      title     = {Whiter Is Brighter},
      journal   = {Technical Analysis of STOCKS \& COMMODITIES},
      volume    = {33},
      number    = {1},
      pages     = {17--22},
      year      = {2015},
      month     = jan,
      publisher = {Technical Analysis, Inc.},
      url       = {https://technical.traders.com/archive/article.asp?file=%5CV33%5CC01%5C908EHLE.pdf}
    }
    @misc{traderstips2015january,
      author       = {{Technical Analysis of STOCKS \& COMMODITIES}},
      title        = {Traders' Tips: Whiter Is Brighter},
      year         = {2015},
      month        = jan,
      howpublished = {Online},
      url          = {https://www.traders.com/Documentation/FEEDbk_docs/2015/01/TradersTips.html}
    }
    @book{ehlers2013cycle,
      author    = {Ehlers, John F.},
      title     = {Cycle Analytics for Traders: Advanced Technical Trading Concepts},
      publisher = {Wiley},
      year      = {2013},
      series    = {Wiley Trading},
      isbn      = {9781118728604},
      note      = {Chapters 2, 3, 5, 6, 7, and 12; no Universal Oscillator listing}
    }
    @article{ehlers2014quotient,
      author  = {Ehlers, John F.},
      title   = {The Quotient Transform},
      journal = {Technical Analysis of STOCKS \& COMMODITIES},
      volume  = {32},
      number  = {8},
      year    = {2014},
      month   = aug,
      note    = {Further reading cited by the 2015 article}
    }
    @article{ehlersway2010fractal,
      author  = {Ehlers, John F. and Way, Ric},
      title   = {Fractal Dimension As A Market Mode Sensor},
      journal = {Technical Analysis of STOCKS \& COMMODITIES},
      volume  = {28},
      year    = {2010},
      month   = jun,
      note    = {Further reading cited by the 2015 article}
    }
    @book{mandelbrothudson2004markets,
      author    = {Mandelbrot, Benoit and Hudson, Richard},
      title     = {The (Mis)behavior of Markets},
      publisher = {Basic Books},
      year      = {2004},
      note      = {Further reading cited by the 2015 article}
    }
    @book{morris2013trend,
      author    = {Morris, Gregory},
      title     = {Investing With The Trend},
      publisher = {Wiley},
      year      = {2013},
      note      = {Year and title as cited by the supplied 2015 article}
    }
    ```
    
    ## Original article: complete relevant theory and listings
    
    The following source text preserves the article's full mathematical argument, examples, and both EasyLanguage listings. Printed constants and qualitative claims remain as supplied for audit. Figure image links are omitted; captions remain. Use the precise equations and explicit API startup contract above for conversion.
    
    **by John F. Ehlers**
    
    White noise, pink noise---does it make a difference? It sure does, and here is how you can use noise theory to create an indicator with zero lag that works both as a countertrend oscillator and as a trend identifier.
    
    Noise spectra are often described by color. Just like white light, white noise contains all frequency components having equal power. When I surveyed analysts' description of market data, it led me to the conclusion that they describe it as pink noise. Pink noise is noise with memory, and I use this noise-with-memory concept to derive a market data synthesizer.
    
    ## Here's What I Did To Make It Useful
    
    I turned the data synthesizer inside out to derive a white spectrum from the observed data. While simple, it is profound, because whitening the data negates the phenomenon I have called spectral dilation. Just because the derived white noise spectrum has uniform amplitude at all frequencies, it does not preclude the waveform from containing information. I then show how to extract the information in the waveform using a SuperSmoother filter. Since the derived waveform has a uniform power density at all frequencies, a range of optimum indicators can be created. These optimum indicators can be used on intraday data, in short-term trading strategies, and in longer-term trend followers.
    
    It is important to note that the optimum indicators are created by carefully examining the parameters in the frequency domain. I only examine time waveforms of the indicators after the indicators have been created.
    
    While not precise, the market model has an elegance of simplicity, only leading to the optimum indicators. I hope you find the journey through the derivations to be as fascinating as it was to me. To quote Albert Einstein, "The joy of looking and comprehending is nature's most beautiful gift."
    
    ## The Market Model
    
    Early in my career, my model of the market was formed from linear system theory. The model was one of a deterministic waveform with additive white noise. The technical analysis problem using this model was simple and straightforward, and the model removed the noise by filtering or smoothing. What was left was free of noise, which therefore must be the true signal. Since I had the true signal, all I had to do was to properly interpret it to create algorithmic rules for a profitable trading system. Judging from all that has been written, it appears that most technical analysts favor this linear system model as well.
    
    Experience has persuaded me that a more correct model of market data is one comprised solely of pink noise. White noise is noise that has the same power spectral density at all frequencies. The pink coloring means that the power spectral density is stronger at lower frequencies. Mathematically, pink noise can be expressed as:
    
    $$\text{Pink noise} = \frac{K}{f^\alpha}$$
    
    where $K$ is a constant.
    
    This means the noise amplitude is inversely proportional to frequency. The alpha exponent term controls the hue of the pink noise. At $\alpha = 0$, the noise is white. At $\alpha = 2$, the noise is red. When alpha is equal to unity, each doubling of the wavelength doubles the noise amplitude. The generalized $1/f$ noise is ubiquitous. A search on the Internet for the term pink noise will lead you to read about endless applications. At an audio level, white noise is a bright hiss, as heard when tuned to an unused radio channel. On the other hand, pink noise has characteristics of a gentle rain shower, and is often used in calming and sleep-aid devices.
    
    The observation that market data behaves like pink noise is hardly novel. Mathematician Benoit Mandelbrot described it as self-replicating fractals. Fibonaccians describe the growth rate of the logarithmic spiral as 1.618, as opposed to 2:1 for pure $1/f$ noise, but the difference is easily explained by using a value of alpha that is slightly different from unity. In addition, the Hurst coefficient attempts to measure the alpha term. The Hurst coefficient is more estimated than measured, and in a 2010 STOCKS & COMMODITIES article I wrote with Ric Way titled "Fractal Dimensions As A Market Mode Sensor," we showed one technique to make the estimate. Just to keep the subject as simple as possible, I will assume that the alpha term is unity. With this assumption, the pink noise amplitude doubles every time the frequency variable in the spectrum is halved. The shorthand notation for this growth rate is that the noise spectral power grows 6 dB per octave.
    
    $1/f$ noise is often referred to as noise with memory. This characterization certainly fits market data, because intraday traders remember the opening price, yesterday's daily range, and so on. It works on every scale. Most traders remember what happened to prices in 2008. This noise-with-memory perspective works in other fields as well.
    
    Peter Swerling is best known for the class of statistically fluctuating target scattering models he developed in the early 1950s to characterize the performance of pulsed radar systems. He noted the return echoes from aircraft appeared to be noisy on several different time scales. The noise was explained as independent reflections from different parts of the airplane that added together in a noise-like way as the airplane changed aspect angle relative to the radar transmitter. Thus, any given reflected pulse was almost like the previous pulse (memory), but still, each return echo was different. Elimination of these individual reflectors is the basis of stealth technology. In my career as an engineer, I was successfully able to build a deception radar jammer that looked like anything from an F-117 to a B-52 using a white noise
    ... command output truncated for persistence ...
    ynthetic Prices
    
    ```easylanguage
    // Synthetic Price Generator
    // (c) 2014 John F. Ehlers
    
    Vars:
        Pink(0),
        Hi(0),
        Lo(0);
    
    //Note: Pink[1] means the value of Pink one bar ago
    
    Pink = .004*Random(100) + .996*Pink[1];
    If Currentbar = 1 Then Pink = 50;
    
    Value1 = .5*Random(.25) + .5*Value1[1];
    Value2 = .5*Random(.25) + .5*Value2[1];
    
    Hi = Pink + Value1;
    Lo = Pink - Value2;
    
    Plot1(Hi);
    Plot2(Lo);
    ```
    
    ## EasyLanguage Code For Universal Oscillator
    
    ```easylanguage
    // Universal Oscillator
    // (c) 2014 John F. Ehlers
    
    Inputs:
        BandEdge(20);
    
    Vars:
        WhiteNoise(0),
        a1(0),
        b1(0),
        c1(0),
        c2(0),
        c3(0),
        Filt(0),
        Peak(0),
        Universal(0);
    
    WhiteNoise = (Close - Close[2]) / 2;
    
    // SuperSmoother Filter
    a1 = expvalue(-1.414*3.14159 / BandEdge);
    b1 = 2*a1*Cosine(1.414*180 / BandEdge);
    
    c2 = b1;
    c3 = -a1*a1;
    c1 = 1 - c2 - c3;
    
    Filt = c1*(WhiteNoise + WhiteNoise[1]) / 2 + c2*Filt[1] + c3*Filt[2];
    
    If Currentbar = 1 Then Filt = 0;
    If Currentbar = 2 Then Filt = c1*0*(Close + Close[1])/2 + c2*Filt[1];
    If Currentbar = 3 Then Filt = c1*0*(Close + Close[1])/2 + c2*Filt[1] + c3*Filt[2];
    
    // Automatic Gain Control (AGC)
    Peak = .991*Peak[1];
    If Currentbar = 1 Then Peak = .0000001;
    If AbsValue(Filt) > Peak Then Peak = AbsValue(Filt);
    If Peak <> 0 Then Universal = Filt / Peak;
    
    Plot1(Universal);
    Plot2(0);
    ```
    
    ## Further Reading
    
    - Ehlers, John [2013]. *Cycle Analytics For Traders*, Wiley & Sons.
    - Ehlers, John [2014]. "The Quotient Transform," *Technical Analysis of STOCKS & COMMODITIES*, Volume 32: August.
    - Ehlers, John, and Ric Way [2010]. "Fractal Dimension As A Market Mode Sensor," *Technical Analysis of STOCKS & COMMODITIES*, Volume 28: June.
    - Mandelbrot, Benoit, and Richard Hudson [2004]. *The (Mis)behavior Of Markets*, Basic Books.
    - Morris, Gregory [2013]. *Investing With The Trend*, Wiley & Sons.
    
    ## Original book: EMA background
    
    An EMA is computed by taking a fraction of the current price added to the complementary fraction of the EMA calculation one bar ago. The first ­fraction is usually called alpha, and can have a value between zero and one. The two fractions must sum to unity, so the second fraction must have the value of one minus alpha. The equation to compute an EMA is:
    
    $$\text{EMA} = \alpha \cdot \text{Price} + (1 - \alpha) \cdot \text{EMA}[1]$$
    
    (2-2)
    
    The EMA becomes a moving average by moving from bar to bar, from left to right, across the price data.
    
    Imagine a case where the input data set has only one sample at an amplitude of $1 / \alpha$. When the EMA is applied to these data, the first output from the filter is unity because there was no previous value for the EMA. On subsequent calculations, the price value is zero, and so the sequence of calculations is:
    
    $$\begin{aligned}
    \text{EMA}(0) &= 1 \\
    \text{EMA}(1) &= (1 - \alpha) \\
    \text{EMA}(2) &= (1 - \alpha)(1 - \alpha) = (1 - \alpha)^2 \\
    \text{EMA}(3) &= (1 - \alpha)^2 (1 - \alpha) = (1 - \alpha)^3 \\
    &\;\;\vdots \\
    \text{EMA}(N) &= (1 - \alpha)^N
    \end{aligned}$$
    
    Since the quantity (1 − α) must be less than one, the amplitude decays as the exponent of each succeeding calculation from an impulse input, hence the name exponential moving average. In principle, a part of any data input remains in subsequent calculations, although the contribution becomes vanishingly small. This attribute makes an EMA part of a general class of filters called infinite impulse response (IIR) filters.
    
    It is instructive to examine the EMA response to a step function. A step function has a series of constant values and then jumps to another series of constant values. Assume the price has been zero for a long time and then suddenly jumps up to a value of 1 and maintains that value thereafter. On the first bar, the EMA will have a value of $\alpha$. On the second bar, the value will be $\alpha + \alpha * (1 − \alpha)$. On the third bar, the value will be $\alpha + \alpha * (1 − \alpha) + \alpha * (1 − \alpha)2$, and so on. The EMA will gradually approach the value of $1$. A common error in programming is to insert a value for $\alpha$, such as $.2$, and inserting another number for $(1 − \alpha)$, such as $.9$. The two terms must sum to unity or the recursive algorithm will lead to erratic results or might even cause your computer to crash. You should always check your computer code to ensure that the two terms sum to unity. I am so cautious on this point that I assign the value $\alpha$ as a global variable and write out the EMA equation in terms of $\alpha$. By letting the computer do the work, I know the two terms must sum correctly.
    
    We can assert that the price on day “$d$” is $d$. If we assume the lag of the EMA is “$L$”, then the current value of the EMA is $(d − L)$. Further, the previous EMA would have a value of $(d − L − 1)$, since price is rising one unit per bar. Putting these values into the equation for the EMA, we obtain
    
    $$\begin{aligned}
    (d - L) &= \alpha \cdot d + (1 - \alpha)(d - L - 1) \\
    &= \alpha \cdot d + (d - L) - 1 - \alpha \cdot d + \alpha (L + 1) \\
    0 &= \alpha (L + 1) - 1 \\
    \alpha &= 1 / (L + 1)
    \end{aligned}$$
    
    This equation shows that we can select an acceptable lag and, from that lag, compute the alpha term of the EMA. For example, if we can accept a three-bar lag resulting from the EMA, we would use $\alpha = 0.25$.
    
    We can also relate an EMA to an SMA on the basis of their equivalent static lags. Recalling that the lag of an SMA is $(N − 1) / 2$ for an $N$-bar SMA, we can substitute this value of lag into the alpha calculation of the EMA as
    
    $$\begin{aligned}
    \alpha &= 1 / ((N - 1)/2 + 1) \\
    &= 2 / ((N - 1) + 2) \\
    &= 2 / (N + 1)
    \end{aligned}$$
    
    (2-3)
    
    This is the relationship between an $N$-bar SMA and the alpha of an EMA that is quoted in most technical analysis books. The frequency responses of a five-bar SMA and its EMA equivalent are compared in Figure 2.2. Figure 2.3 shows that the lags of the SMA and EMA are equal only at zero frequency.
    
    Although the lags at static frequencies align, note that the critical period of the EMA is not aligned with that of the SMA. We can obtain a better calculation for the fraction $\alpha$ by examining the transfer response of the EMA.
    
    ## Original book: SuperSmoother theory and equation 3-3
    
    Equations 3-1 and 3-2 are preceding filter context only. Their unusual factors/signs in the supplied transcription do not enter the master; equation 3-3 agrees with the article.
    
    One of the advantages of recursive filters is that the transition between the pass band and the stop band can be much sharper compared to that of the nonrecursive filters. As a matter of computational simplicity, the critical period of the filter can be established independently from the degree of the filter. On the downside, recursive filters don’t have the same delay at all frequencies. This variable delay across the spectrum leads to dispersion distortion of the output waveform. Most of the dispersion occurs at those frequency components that have been attenuated, so the effect of the distortion is a relatively minor one.
    
    A Butterworth filter is a favorite analog filter because its frequency response is maximally flat, near zero frequency. Years ago, I translated analog Butterworth filters to their digital approximations having like degrees in the numerator and denominator of the transfer response. The transfer response is characterized by a single variable: the critical period. The critical period is that where the output is attenuated by $3$ dB relative to the input data.
    
    The digital Butterworth filter approximations included numerators whose coefficients were $[1,2,1]$ and $[1,3,3,1]$ for two- and three-pole configurations, respectively. However, for applications to trading, I noted that the primary contribution of the numerator terms was to increase the filter lag. So I created modified versions simply by deleting all but the constant term in the numerator of the Butterworth transfer response.
    
    The equations for the two-pole modified Butterworth filter are:
    
    $$\begin{aligned}
    a &= e^{-1.414 \cdot 3.14159 / \text{Period}} \\
    b &= 2 a \cos(1.414 \cdot 1.25 \cdot 180 / \text{Period}) \\
    c_2 &= b \\
    c_3 &= -a \cdot a \\
    c_1 &= 1 - c_2 - c_3 \\
    \text{Output} &= c_1 \cdot \text{Input} - c_2 \cdot \text{Output}[1] - c_3 \cdot \text{Output}[2]
    \end{aligned}$$
    
    (3-1)
    
    The equations for the three-pole modified Butterworth filter are:
    
    $$\begin{aligned}
    a &= e^{-3.14159 / \text{Period}} \\
    b &= 2 a \cos(1.738 \cdot 180 / \text{Period}) \\
    c &= a \cdot a \\
    d_2 &= b + c \\
    d_3 &= -(c + b \cdot c) \\
    d_4 &= c \cdot c \\
    d_1 &= 1 - d_2 - d_3 - d_4 \\
    \text{Output} &= d_1 \cdot \text{Input} - d_2 \cdot \text{Output}[1] - d_3 \cdot \text{Output}[2] - d_4 \cdot \text{Output}[3]
    \end{aligned}$$
    
    (3-2)
    
    The frequency responses for two- and three-pole modified Butterworth filters whose critical period was set at a 10-bar cycle are shown in ­Figure 3.8. The three-pole version gives about 6 dB more attenuation at the Nyquist frequency than the two-pole version. That means the output wave amplitude of the three-pole version would be half the wave amplitude at the Nyquist frequency. In some applications, this difference in filtered amplitude could be important.
    
    
    **Figure 3.8** *Frequency Response of Two- and Three-Pole Modified Butterworth Filters Where Period = 10*
    
    The delay of the two- and three-pole modified Butterworth filters whose critical period was set at a 10-bar cycle is shown in Figure 3.9. The price to be paid for the additional rejection band attenuation is an increase of almost two bars of additional delay near the critical period. In addition, there is greater percentage dispersion distortion across the pass band.
    
    Having obtained good filtering with minimum delay and minimum delay distortion, it is relatively easy to obtain a zero in the transfer response at the Nyquist frequency by adding a two-element moving average in the numerator. The delay cost is only half a bar, and that cost seems worth it. By doing this, a filter I call the SuperSmoother is created. The equations for the SuperSmoother filter are:
    
    $$\begin{aligned}
    a &= e^{-1.414 \cdot 3.14159 / \text{Period}} \\
    b &= 2 a \cos(1.414 \cdot 180 / \text{Period}) \\
    c_2 &= b \\
    c_3 &= -a \cdot a \\
    c_1 &= 1 - c_2 - c_3 \\
    \text{Output} &= c_1 \cdot (\text{Input} + \text{Input}[1]) / 2 + c_2 \cdot \text{Output}[1] + c_3 \cdot \text{Output}[2]
    \end{aligned}$$
    
    (3-3)
    
    
    **Figure 3.9** *Lags of Two- and Three-Pole Modified Butterworth Filters Where Period = 10*
    
    The frequency response of the SuperSmoother filter where the critical period is set to $10$ is shown in Figure 3.10.
    
    
    **Figure 3.10** *Frequency Response of a SuperSmoother Filter Where Period = 10*
    
    ## SuperSmoother Filter Applications
    
    A SuperSmoother filter is used anytime a moving average of any type would otherwise be used, with the result that the SuperSmoother filter output would have substantially less lag for an equivalent amount of smoothing produced by the moving average. For example, a five-bar SMA has a cutoff period of approximately 10 bars and has two bars of lag. A SuperSmoother filter with a cutoff period of 10 bars has a lag a half bar larger than the two-pole modified Butterworth filter shown in Figure 3.9. Therefore, such a SuperSmoother filter has a maximum lag of approximately 1.5 bars and even less lag into the attenuation band of the filter. The differential in lag between moving average and SuperSmoother filter outputs becomes even larger when the cutoff periods are larger.
    
    Market data contain noise, and removal of noise is the reason for using smoothing filters. In fact, market data contain several kinds of noise. I’ll group one kind of noise as systemic, caused by the random events of trades being exercised. A second kind of noise is aliasing noise, caused by the use of sampled data. Aliasing noise is the dominant term in the data for shorter cycle periods.
    
    It is easy to think of market data as being a continuous waveform, but it is not. Using the closing price as representative for that bar constitutes one sample point. It doesn’t matter if you are using an average of the high and low instead of the close, you are still getting one sample per bar. Since sampled data is being used, there are some DSP aspects that must be considered. For example, the shortest analysis period that is possible (without aliasing) $2$ is a two-bar cycle. This is called the Nyquist frequency, $0.5$ cycles per sample. A perfect two-bar sine wave cycle sampled at the peaks becomes a square wave due to sampling. However, sampling at the cycle peaks cannot be guaranteed, and the interference between the sampling frequency and the data frequency creates the aliasing noise. The noise is reduced as the data period is longer. For example, a four-bar cycle means there are four samples per cycle. Because there are more samples, the sampled data are a better replica of the sine wave component. The replica is better yet for an eight-bar data component. The improved fidelity of the sampled data means the aliasing noise is reduced at longer and longer cycle periods. The rate of reduction is $6$ dB per octave. My experience is that the systemic noise rarely is more than $10$ dB below the level of cyclic information, so that we create two conditions for effective smoothing of aliasing noise:
    
    1. It is difficult to use cycle periods shorter that two octaves below the Nyquist frequency. That is, an eight-bar cycle component has a quantization noise level 12 dB below the noise level at the Nyquist frequency. Longer cycle components therefore have a systemic noise level that ­exceeds the aliasing noise level.
    2. A smoothing filter should have sufficient selectivity to reduce aliasing noise below the systemic noise level. Since aliasing noise increases at the rate of $6$ dB per octave above a selected filter cutoff frequency and since the SuperSmoother attenuation rate is $12$ dB per octave, the SuperSmoother filter is an effective tool to virtually eliminate aliasing noise in the output signal.
    
    I urge readers to universally adapt the SuperSmoother filter set to a cutoff period of $10$ bars or so on all data to attenuate aliasing noise. The output of the SuperSmoother filter can be used directly as an indicator or as the sampled data fed to any other indicator.
    
    ## Original book: complete AGC derivation
    
    A band-pass filter described by Equations 5-1 and 5-2 will accurately ­display the amplitude of the cyclic swings in the input data. Consequently, the amplitude of these swings will vary among stock ticker signals because the ­prices range from penny stocks to well over \$100 per share. A penny stock just cannot have as large a swing as a blue-chip stock because the basis is much smaller. Traders are used to indicators being normalized to a range like $0$ to $100$ so that the indicator scales the same regardless of the price amplitude swings. The purpose of the AGC is to provide a consistent indicator appearance independently from the range of the price swings. The process of the AGC divides the current price by the absolute value of the recent maximum swing so that the normalized waveform has a maximum of $1$ or a minimum of $−1$. I have never seen the AGC concept applied to technical indicators, which is a shame because it can be applied universally.
    
    The specific kind of AGC is called a fast attack−slow decay AGC. The normalizing factor is allowed to decay a small amount before being compared to the next sample of the signal so the normalizing is not done on the largest swing throughout history. If the next sample of the signal is larger than the normalizing factor, then the normalizing factor is immediately assigned the value of the next sample. However, if the next sample of the signal is smaller than the normalizing factor, then the normalizing factor is allowed to decay another small amount and then is compared to the third sample, and so on. The amount of decay is exponential if the normalizing factor is not reset. If the decay factor is $K$ for the first sample, then it is $K * K = K^2$ for the next sample, and is $K * K * K = K^3$ for the third sample, and so on.
    
    Figure 5.9 depicts the AGC action, where the absolute value of the sine wave signal is shown by the solid line. The normalizing factor, shown by the dashed line, decays exponentially with each sample. When the signal exceeds the normalizing factor, the normalizing factor is assigned the new value of the signal so that when the input signal is divided by the normalizing factor the AGC algorithm output normalized the input value to be 1. The process is repeated for each new sample of data. When changes are made in the time domain, there are always implications made in the frequency domain. Considering theoretical sine wave signals, the effective gain of the AGC is the decay factor to the exponent of the half period of the sine wave as
    
    $$\text{Gain} = K^{(\text{Period} / 2)}$$
    
    
    **Figure 5.9** *The AGC Normalizing Factor Decays Exponentially and Is Rapidly Reset to the Absolute Value of the Cyclic Swing*
    
    About the shortest cycle period useful for trading is a $10$-bar cycle, and cycle periods longer than 48 bars can often be considered trends. Therefore, we are concerned with the gain slope over the range from a 10-bar period to a $48$-bar period. The gain ratio over this range can be expressed as
    
    $$\text{Ratio} = \frac{K^{24}}{K^5} = K^{(24-5)} = K^{19}$$
    
    Since we must accept some gain slope across the cycle periods of interest, an arbitrary but reasonable selection is $1.5$ dB. The numerical value of the ratio is computed as:
    
    $$\begin{aligned}
    -1.5 &= 20 \cdot \log_{10}(\text{Ratio}) \\
    10^{(-1.5/20)} &= 10^{-0.75} = \text{Ratio} \\
    \text{Ratio} &= 0.841
    \end{aligned}$$
    
    Knowing the desired gain ratio across the band, we can compute the decay factor as:
    
    $$\begin{aligned}
    K^{19} &= 0.841 \\
    K &= 0.841^{(1/19)} \\
    K &= 0.991
    \end{aligned}$$
    
    I will use this value for the AGC decay factor throughout the remainder of the book unless the AGC is used for amplitude compensation as a function of the cycle period.
    
    ## Original book: power-spectrum exponent and differentiation
    
    The excerpt below retains the supplied chapter 6 equation with its missing minus sign. The prose specifies slope -alpha; the corrected equation is given in the model discussion above.
    
    It is well understood that white noise has no correlation in time, and random walk (Brownian motion) noise has no correlation between increments. Brownian walks can be generated from a function where the spectral density is proportional to $1/F^ {\alpha}$, where $F$ is frequency, $\alpha$ is a power law, and $\alpha = 1$ generally signifies “long memory,” as I will describe in Chapter 8. Thus, $1/F$ noise is synonymous with long-range dependence. Integration of noise increases the exponent $\alpha$ by $2$, whereas the inverse operation of differentiation decreases it by $2$. Therefore, $1/F^ {\alpha}$ noise cannot be obtained by the simple procedure of integration or of differentiation of such convenient signals. The widespread occurrence of signals exhibiting such behavior suggests that a generic mathematical explanation might exist. The ubiquity of $1/F^ {\alpha}$ noise is one of the oldest puzzles of contemporary physics and science in general.
    
    Figure 6.1: displays some time series and, in the same colors, their associated power spectra. Such time series arise in many natural systems. Power spectra are plotted in log-log coordinates, as is customary, because
    
    $$\begin{aligned}
    \log(S(F)) &= \log(\text{constant} / F^{\alpha}) \\
    &= \alpha \log(F) + \log(\text{constant})
    \end{aligned}$$
    
    
    **Figure 6.1** *Time Series and Spectral Densities for Several Kinds of Noise*
    
    In other words, the logarithmic transform renders the $1/F^ {\alpha}$ power spectrum a straight line whose slope, $−\alpha$, can be easily estimated. Clearly, for such natural systems, observed by humans, neither arbitrarily small nor arbitrarily large frequencies can be recorded. These models are simply relevant to physically plausible situations.
    
    ## Original book: spectral dilation motivation
    
    *“The cycle swings are getting bigger,” said Tom expansively.*
    
    Linear system theory teaches that any problem can be divided into three “boxes”: an input box, a transfer box, and an output box. The transfer box can be as complex as desired and can be composed of many less complex boxes wired together. For this reason, I assumed that if I applied a filter to input data the output would contain only frequency components defined by the filter. I have certainly been aware of the fractal nature of market data and the log spiral used by Fibonaccians, but it just did not oc- cur to me that the concept would extend to the frequency range of swing- trading filters.
    
    I coined the term Spectral Dilation to encapsulate the significance of the effect. This effect has a profound influence on all technical indicators and is commonly neglected because these indicators are not viewed from the perspective of their frequency content. The interpretation of common indicators such as the relative strength index (RSI) or Stochastic are described with the frequency distortions of Spectral Dilation imbedded in the output.
    
    ## Related book indicator: Even Better Sinewave
    
    This complete mathematical description and listing are included to show why the related book indicator is not Universal Oscillator. Duration controls a recursive high-pass, smoothing stays at 10 bars, and normalization uses three-bar RMS rather than a decaying peak.
    
    The original Sinewave Indicator was created by seeking the dominant cycle phase angle that had the best correlation between the price data and a theoretical dominant cycle sine wave. The Even Better Sinewave Indicator skips all the cycle measurements completely and relies on a strong normalization of the waveform at the output of a modified roofing filter. The modified roofing filter uses a single-pole high-pass filter to deliberately retain the longer-period trend components. The single-pole high-pass filter basically levels the amplitude of all the cycle components that would otherwise be larger with longer wavelengths due to Spectral Dilation. Therefore, when the waveform is normalized to the power in the waveform over a short period of time, the longer wavelength contributions tend to be an indication to stay in a trade when the market is in a trend.
    
    The Even Better Sinewave Indicator works extraordinarily well when the market is in a trend mode. This means that the spectacular failures of most swing wave indicators are mitigated when the expected price turning point does not occur.
    
    Although I have not studied it extensively, it appears that the Even Better Sinewave Indicator works well on futures intraday data. It takes a position in the correct direction and tends to stay with the good trades without excessive whipsawing.
    
    ## Even Better Sinewave Description
    
    The Even Better Sinewave Indicator is described with reference to the EasyLanguage code given in Code Listing 12-1. The only user input for the indicator is the expected maximum duration of the trades when the market is in a trend. Making the duration input parameter shorter will increase the number of trades over a given time span, and will have a minor effect of entering the trades a little sooner. Conversely, increasing the duration input parameter has the primary effect of holding and indicated trade position longer.
    
    After declaring variables, the data is filtered in a single-pole high-pass filter. A single-pole high-pass filter is deliberately selected to equalize the data spectrum and allow trending components through the filter into the indicator. The degree of the spectrum allowed through the filter is established by the duration input. The value of the duration input is set to be approximately the length of a trade position in a continuing trend. The default value of the duration input is 40 bars, so a maximum trade duration of about two months can be expected with this setting. Increasing the duration input will increase the maximum duration of a trade in a trend. This has the implication that you will be working through some additional drawdowns throughout the trade with the benefit that you will not be whipsawed out of a profitable trending trade.
    
    The high-pass filtered data is then filtered in a SuperSmoother filter whose critical period is set to $10$ bars.
    
    After the data is passed through the modified roofing filter the three-bar average of the wave amplitude and the power are computed. Power is proportional to the square of the wave amplitude. The Even Better Sinewave is then computed by normalizing the averaged wave amplitude to the square root of the averaged power, causing the indicator to swing between $−1$ and $+1$.
    
    **Code Listing 12-1. Even Better Sinewave Indicator EasyLanguage Code**
    
    ```easylanguage
    {
      Even Better Sinewave Indicator
      © 2013  John F. Ehlers
    }
    Inputs:
      Duration(40);
    
    Vars:
      alpha1(0),
      HP(0),
      a1(0),
      b1(0),
      c1(0),
      c2(0),
      c3(0),
      Filt(0),
      count(0),
      Wave(0),
      Pwr(0);
    
    //HighPass filter cyclic components whose periods are shorter than Duration input
    alpha1 = (1 - Sine (360 / Duration)) / Cosine(360 / Duration);
    
    HP = .5*(1 + alpha1)*(Close - Close[1]) + alpha1*HP[1];
    
    //Smooth with a Super Smoother Filter from equation 3-3
    a1 = expvalue(-1.414*3.14159 / 10);
    b1 = 2*a1*Cosine(1.414*180 / 10);
    c2 = b1;
    c3 = -a1*a1;
    c1 = 1 - c2 - c3;
    Filt = c1*(HP + HP[1]) / 2 + c2*Filt[1] + c3*Filt[2];
    
    //3 Bar average of Wave amplitude and power
    Wave = (Filt + Filt[1] + Filt[2]) / 3;
    Pwr = (Filt*Filt + Filt[1]*Filt[1] + Filt[2]*Filt[2]) / 3;
    
    //Normalize the Average Wave to Square Root of the Average Power
    Wave = Wave / SquareRoot(Pwr);
    
    Plot1(Wave);
    ```
    
    ## Source investigation and Traders' Tips comparison
    
    ### Book search
    
    The supplied 2013 [book contents](../../2013-cycle-analytics-for-traders/toc.md) and all 17 chapters contain no Universal Oscillator definition or implementation. The article presents it as a new indicator. Related book material is not an alternative implementation:
    
    - [Chapter 2](../../2013-cycle-analytics-for-traders/ch2.md): the EMA market-model building block.
    - [Chapter 3](../../2013-cycle-analytics-for-traders/ch3.md), equation 3-3: the same SuperSmoother recurrence, with a generic period rather than BandEdge.
    - [Chapter 5](../../2013-cycle-analytics-for-traders/ch5.md): the same fast-attack, slow-decay peak envelope with decay 0.991.
    - [Chapter 6](../../2013-cycle-analytics-for-traders/ch6.md): power-spectrum exponents and the effect of differentiation; this highlights the amplitude/PSD distinction in the article.
    - [Chapter 7](../../2013-cycle-analytics-for-traders/ch7.md): spectral dilation and Roofing, whose two-pole high-pass is different from the article's finite difference.
    - [Chapter 12](../../2013-cycle-analytics-for-traders/ch12.md): Even Better Sinewave deliberately preserves trend components, but uses a recursive single-pole high-pass, fixed 10-bar smoothing, and three-bar amplitude/RMS normalization. It is a different indicator.
    
    ### Article authority and initialization
    
    The [article](../../tasc/2015-01-whiter-is-brighter/content.md), corroborated by [TradeStation](../../tasc/2015-01-whiter-is-brighter/tips/UO_indicator.els), defines:
    
    $$w_t=(p_t-p_{t-2})/2,$$
    
    $$a=e^{-\sqrt2\pi/B},\quad c_2=2a\cos(\sqrt2\pi/B),\quad c_3=-a^2,\quad c_1=1-c_2-c_3,$$
    
    $$f_t=c_1(w_t+w_{t-1})/2+c_2f_{t-1}+c_3f_{t-2},$$
    
    $$P_t=\max(0.991P_{t-1},|f_t|),\qquad U_t=f_t/P_t\text{ if }P_t\ne0.$$
    
    The first three filtered values are explicitly zero. The peak is explicitly seeded to **1e-7 on bar 1**, then decays on every accepted bar before comparison. This seed matters on tiny signals; it must not be removed or replaced by a continuing epsilon floor. The previous Universal value is retained if peak is exactly zero.
    
    For a standalone finite sequence, store the first two real raw prices with zero white-noise values. Compute and retain the first real white-noise value on **bar 3**, while still forcing that bar's filter to zero. Bar 4 uses both bar 4 and bar 3 white-noise values in the normal filter recurrence. Hide bars 1–3 as NaN and expose bar 4. This NaN visibility convention is declared by the master; the original plots those zeros and relies on platform price prehistory. The calculations from bar 4 preserve its explicit startup conditions without requiring prices before the supplied sequence.
    
    Only BandEdge is configurable, default 20. The master uses finite real `band_edge >= 2` to respect the two-bar sampling limit; the TradeStation code merely requires positive values. Decay 0.991 and initial peak 1e-7 are fixed source settings. NaN calls omit every state update and count increment; infinite input is rejected.
    
    ### Supplied Traders' Tips differences
    
    | Source | Difference | Master choice |
    | --- | --- | --- |
    | [TradeStation](../../tasc/2015-01-whiter-is-brighter/tips/UO_indicator.els) | Same recurrence, zero first-three filter outputs, and first-bar peak seed; adds positive-parameter validation, alerts, and a separate strategy. | Article and TradeStation are the numeric authority. |
    | [eSignal](../../tasc/2015-01-whiter-is-brighter/tips/UO.efs) | Uses `(Close-Close[1])/2` rather than lag 2, and passes a degree-valued angle to JavaScript `Math.cos`, which requires radians. | Retain lag 2 and full-precision radian coefficients. |
    | [AmiBroker](../../tasc/2015-01-whiter-is-brighter/tips/UO.afl) | Uses sqrt(2), rounded pi, and null-to-zero averaged input; begins IIR at index 2 without explicitly suppressing three bars, and decays the seed from that loop rather than bar 2. Its null handling makes the first complete averaged input available at index 3. | Explicit article startup and peak decay, full pi. |
    | [NinjaTrader](../../tasc/2015-01-whiter-is-brighter/tips/ninja-trader/UniversalOsc.cs) | Seeds both first bars, then writes startup overrides **before** the ordinary Filt assignment, which overwrites them. Consequently nonzero filtering starts on bar 3. | Apply article overrides after calculation, equivalently keep first three Filt values zero. |
    | [Updata](../../tasc/2015-01-whiter-is-brighter/tips/UO.updata) | Cosine argument has an extra factor 0.5, changing filter poles. Date-loop startup is shifted. | Use article coefficient and declared bar numbering. |
    | [TradersStudio](../../tasc/2015-01-whiter-is-brighter/tips/UO.trs) | Mostly article arithmetic, but `CurrentBar-1` shifts the zero overrides and peak seed relative to its initialization. | Use explicit one-based article startup. |
    | [MetaStock](../../tasc/2015-01-whiter-is-brighter/tips/UO.txt) | Peak compares current magnitude with **undecayed** previous peak; startup is expressed with platform-specific Cum/PREV. | Decay first, then compare as the article does. |
    | [AIQ](../../tasc/2015-01-whiter-is-brighter/tips/UO.eds) | A ten-day recursion boundary seeds history from closes; envelope history lacks the reset maximum, and output is multiplied by 10. | Preserve the recursively reset peak and dimensionless [-1,1] output. |
    | [Wealth-Lab](../../tasc/2015-01-whiter-is-brighter/tips/UO.cs) | Strategy invokes an unavailable `UniversalOscillator.Series` library implementation. | No executable numeric oracle is supplied. |
    
    No mesa source folder is supplied.
    
    ### Precision and theory cautions
    
    Use sqrt(2) and pi instead of printed 1.414 and 3.14159. Keep **0.991** and **1e-7** unchanged as chosen algorithmic settings. Exact last-digit equality with truncated constants is incompatible with the requested full precision.
    
    The article alternates between amplitude and power descriptions of pink noise. A strict PSD `1/f` model has amplitude density proportional to `1/sqrt(f)`; a 1/f amplitude spectrum has PSD proportional to `1/f^2`. Its EMA model and 6 dB/octave amplitude argument use the latter convention. Whitening here is approximate equalization, not proof that markets are independent white-noise samples. The differencer and smoothing have phase response, AGC changes shape, and price gaps still create transient responses; the source's zero-lag and gap claims are qualitative observations.
    
    The book AGC derivation prints `10^(-0.75)` for `10^(-1.5/20)`. The correct exponent is -0.075. Its numerical ratio approximately 0.841 and chosen decay 0.991 agree with that correction. The source's decay setting is retained.
    
    The new standalone master follows the article; the book indicators are different methods. All 12 reference-data parameter cases were confirmed by the user on 2026-10-20.
    
    ✗ (1) • 0ms

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/SKILL.md; ls -a notes/indicators; ls notes/indicators/john-ehlers; ls readme/indicators/john-ehlers/universal-oscillator; rg --files --hidden notes readme -g AGENTS.md; rg --files notes | rg -i 'plan|elegant-oscillator|universal-oscillator' | head -100; git status --short
    ---
    name: indicator-description
    description: When explicitly requested, plan, write, illustrate, revise or review a zpano indicator encyclopedia entry with mathematical derivations, reproducible charts, APA 7 citations and BibTeX. For systematic technical descriptions, not personal essays.
    ---
    
    # Indicator descriptions
    
    Give a technically literate trader a reference they can consult section by section. Start with what the indicator measures. Explain its construction, demonstrate its behavior, and delimit the conclusions a trader can draw. A reader should be able to reproduce the calculation without knowing a programming language.
    
    Load manually. Links resolve from the document containing them; commands start at the zpano repository root unless noted. Use any available editor, research and execution tools. No agent-specific features are assumed. If a resource is unavailable, separate verified work from proposed work and give a concrete handoff. Do not invent sources, observations or completed checks.
    
    ## 1. Establish the assignment
    
    Accept an indicator name, identifier or path; optionally a source Markdown file, destination directory and editorial preferences. Follow [research and reconciliation](references/research.md) to resolve the variant, inspect supplied material and compare implementations. Ask only if material ambiguity remains. Read [the source and citation workflow](references/bibliography.md) before making historical claims.
    
    Use the requested directory, otherwise `notes/indicators/<author>/<indicator>/` with the actual TypeScript slugs. The deliverables are `readme.md`, `references.bib` and `assets/` there. The source file is not the destination by implication. Inventory existing text, references, scripts and figures. Preserve unrelated material and hand-tuned layouts. Obtain explicit permission before replacing an essay, unrelated readme or the source itself, even in an uninterrupted run.
    
    ## 2. Present an outline and pause
    
    For a new entry or substantial redesign, read [structure](references/description-structure.md), [style](references/writing-style.md), [mathematics](references/mathematics.md) and [figure planning](references/illustration-planning.md). Use the [plan template](templates/description-plan.md) in conversation, not a new tracked file. Give specific settings, predictions, checks and open questions. Refer to worked plans for a [moving average](examples/moving-average-plan.md), [bounded oscillator](examples/oscillator-plan.md) or [period estimator](examples/periodogram-plan.md) as appropriate.
    
    **Stop for approval before writing files or generating figures** unless the user approved this plan already or explicitly requested end-to-end work without a pause. A plan-only request ends here. For targeted revisions or illustration-only requests, limit work to the requested change; confirm new experiments, not routine corrections or regeneration. For review only, apply the [review checklist](references/quality-review.md) and report findings without editing.
    
    ## 3. Produce the evidence
    
    Run [market studies and SVG export](references/indicator-study.md). Use [synthetic inputs](references/synthetic-data.md) for a [step-up comparison](references/step-response.md) and [frequency behavior](references/frequency-response.md). For nonlinear, adaptive and spectral indicators, demonstrate responses to controlled periodic signals rather than assigning a universal transfer function. Check the data behind each figure before explaining it. Report unexpected results; do not adjust the experiment to conceal them.
    
    Keep settings, reproducible inputs, the [chart runner](templates/run.sh) as `assets/run.sh`, standalone HTML and matching SVG charts. Create original explanatory diagrams as local SVGs. Include verified, permitted publication covers in their native image format. Never alter library behavior to fit a chart.
    
    ## 4. Write and verify
    
    Use the [entry template](templates/description.md) and [worked prose examples](examples/writing-examples.md). Write in English unless requested otherwise. Cite evidence where used, reconcile the APA 7 list with `references.bib`, and run [quality review](references/quality-review.md). Report files, reproduction commands, checks actually performed and unresolved evidence or rendering gaps. Do not publish, commit or change sibling repositories.
    
    ## Example requests
    
    - “Read `notes/indicators/shared/skills/indicator-description/SKILL.md` and plan an entry on Ehlers' Laguerre Filter using `readme/indicators/john-ehlers/laguerre-filter/description.md`.”
    - “Write the approved description, including the comparison figures and bibliography.”
    - “Use this skill end to end without pausing for the simple moving average. Write to `notes/indicators/common/simple-moving-average/`.”
    - “Review the step response and frequency analysis in this entry. Report issues only.”
    .
    ..
    comparisons
    custom
    john-ehlers
    lars-von-thienen
    shared
    auto-correlation-heatmap
    auto-correlation-periodogram
    auto-correlation-periodogram - essay1
    comb-band-pass-spectrum
    corona
    descr-plan-super-smoother.md
    descr-skill.md
    discrete-fourier-transform-spectrum
    elegant-oscillator
    essay-plan-auto-correlation-periodogram.md
    filter-bank-spectrum
    griffiths-spectrum
    roofed-auto-correlation-heatmap
    super-smoother
    transformed-discrete-fourier-transform-spectrum
    ultimate-bands
    ultimate-channel
    ultimate-oscillator
    ultimate-smoother
    ultimate-strength-index
    description.md
    notes/indicators/shared/skills/indicator-essay/examples/moving-average-plan.md
    notes/indicators/shared/skills/indicator-essay/examples/oscillator-plan.md
    notes/indicators/shared/skills/indicator-essay/examples/periodogram-plan.md
    notes/indicators/shared/skills/indicator-essay/references/illustration-planning.md
    notes/indicators/shared/skills/indicator-essay/templates/essay-plan.md
    notes/indicators/john-ehlers/essay-plan-auto-correlation-periodogram.md
    notes/indicators/shared/skills/indicator-description/examples/moving-average-plan.md
    notes/indicators/shared/skills/indicator-description/examples/oscillator-plan.md
    notes/indicators/shared/skills/indicator-description/examples/periodogram-plan.md
    notes/indicators/shared/skills/indicator-description/references/illustration-planning.md
    notes/indicators/shared/skills/indicator-description/templates/description-plan.md
    notes/indicators/john-ehlers/descr-plan-super-smoother.md
    notes/indicators/john-ehlers/elegant-oscillator/references.bib
    notes/indicators/john-ehlers/elegant-oscillator/readme.md
    notes/indicators/john-ehlers/elegant-oscillator/assets/step-up.csv
    notes/indicators/john-ehlers/elegant-oscillator/assets/signal-chain.svg
    notes/indicators/john-ehlers/elegant-oscillator/assets/tone-20-a4.csv
    notes/indicators/john-ehlers/elegant-oscillator/assets/s07.svg
    notes/indicators/john-ehlers/elegant-oscillator/assets/s05.json
    notes/indicators/john-ehlers/elegant-oscillator/assets/tone-20-a2.csv
    notes/indicators/john-ehlers/elegant-oscillator/assets/s08.html
    notes/indicators/john-ehlers/elegant-oscillator/assets/s04.svg
    notes/indicators/john-ehlers/elegant-oscillator/assets/periodic-response.svg
    notes/indicators/john-ehlers/elegant-oscillator/assets/s10.json
    notes/indicators/john-ehlers/elegant-oscillator/assets/s09.svg
    notes/indicators/john-ehlers/elegant-oscillator/assets/s09.json
    notes/indicators/john-ehlers/elegant-oscillator/assets/linear-components.svg
    notes/indicators/john-ehlers/elegant-oscillator/assets/s06.html
    notes/indicators/john-ehlers/elegant-oscillator/assets/run.sh
    notes/indicators/john-ehlers/elegant-oscillator/assets/s01.html
    notes/indicators/john-ehlers/elegant-oscillator/assets/mixture.csv
    notes/indicators/john-ehlers/elegant-oscillator/assets/tone-64-a2.csv
    notes/indicators/john-ehlers/elegant-oscillator/assets/s04.html
    notes/indicators/john-ehlers/elegant-oscillator/assets/inverse-fisher.svg
    notes/indicators/john-ehlers/elegant-oscillator/assets/s05.html
    notes/indicators/john-ehlers/elegant-oscillator/assets/s07.json
    notes/indicators/john-ehlers/elegant-oscillator/assets/s02.svg
    notes/indicators/john-ehlers/elegant-oscillator/assets/s10.svg
    notes/indicators/john-ehlers/elegant-oscillator/assets/s05.svg
    notes/indicators/john-ehlers/elegant-oscillator/assets/tone-8-a2.csv
    notes/indicators/john-ehlers/elegant-oscillator/assets/rms-normalization.svg
    notes/indicators/john-ehlers/elegant-oscillator/assets/inputs.py
    notes/indicators/john-ehlers/elegant-oscillator/assets/step-decomposition.svg
    notes/indicators/john-ehlers/elegant-oscillator/assets/s03.svg
    notes/indicators/john-ehlers/elegant-oscillator/assets/s06.json
    notes/indicators/john-ehlers/elegant-oscillator/assets/figures.py
    notes/indicators/john-ehlers/elegant-oscillator/assets/amplitude-step.csv
    notes/indicators/john-ehlers/elegant-oscillator/assets/s01.json
    notes/indicators/john-ehlers/elegant-oscillator/assets/s03.json
    notes/indicators/john-ehlers/elegant-oscillator/assets/s08.svg
    notes/indicators/john-ehlers/elegant-oscillator/assets/s07.html
    notes/indicators/john-ehlers/elegant-oscillator/assets/analysis.py
    notes/indicators/john-ehlers/elegant-oscillator/assets/s02.json
    notes/indicators/john-ehlers/elegant-oscillator/assets/s02.html
    notes/indicators/john-ehlers/elegant-oscillator/assets/s03.html
    notes/indicators/john-ehlers/elegant-oscillator/assets/s08.json
    notes/indicators/john-ehlers/elegant-oscillator/assets/s04.json
    notes/indicators/john-ehlers/elegant-oscillator/assets/s09.html
    notes/indicators/john-ehlers/elegant-oscillator/assets/alternating.csv
    notes/indicators/john-ehlers/elegant-oscillator/assets/s06.svg
    notes/indicators/john-ehlers/elegant-oscillator/assets/s10.html
    notes/indicators/john-ehlers/elegant-oscillator/assets/ramp.csv
    notes/indicators/john-ehlers/elegant-oscillator/assets/s01.svg
    ✓ • 0ms

## Activity

    $ cd notes/indicators/shared/skills/indicator-description; cat templates/description-plan.md examples/oscillator-plan.md references/{research,bibliography,description-structure,writing-style,mathematics,illustration-planning}.md
    # Proposed entry: [name and variant]
    
    **Destination and inputs:** Folder, source Markdown if any, implementation identifier, existing article and assets to preserve, potential conflicts.
    
    **Definition:** What is measured, on which input, with which units, at what time? What is not measured?
    
    ## Coverage and evidence
    
    - History: verified dates and works, locators still needed, variants, attribution limits and cover availability.
    - Applications: questions a trader can answer, market example and counterexample.
    - Intuition: physical correspondence, conceptual distinction, prediction and failure boundary.
    - Parameters: domains, defaults versus selected values, interactions and control cases.
    - Mathematics: stages, initialization, important exceptions, source differences, checks and proposed appendices.
    - Interpretation: anticipated trade-offs, limitations and alternatives. Identify which conclusions depend on experiments.
    
    ## Figure inventory
    
    | Stem and purpose | Input, window, warmup | Exact settings and control | Display and units | Prediction and numerical check |
    |---|---|---|---|---|
    | `s01` Market use and parameter comparison | | | | |
    | `s02` Step up | | | | |
    | `fr01` Linear response or `s03` empirical periodic input | | | | |
    
    Add the needed contrasts, diagrams and permitted cover sources. State how figures will be generated, exported and inspected. Distinguish reused files from new work. Explain any substituted experiment and note unsupported inputs or missing evidence.
    
    **Approval:** Identify material choices or blockers, then request approval of the outline and experiments together. Do not claim unmeasured results. Pause unless already authorized to continue.
    # Example outline: Relative strength index (RSI)
    
    **Destination:** `notes/indicators/welles-wilder/relative-strength-index/` · `relativeStrengthIndex`. Specify Wilder smoothing, not a rolling-sum variant.
    
    **History and application.** Verify Wilder's original book, edition, definition and discussion of thresholds; distinguish later platform conventions. Look for a permitted matching cover. Which direction accounts for most smoothed movement? Compare a brief excursion with a sustained high reading. A level does not supply a reversal time.
    
    **Intuition and mathematics.** Draw two reservoirs with identical proportional leakage receiving positive and negative change magnitudes separately. The ratio discards common scale. Give the initial averages of $N$ changes and derive the two recurrences and $100G/(G+L)$, where $G$ and $L$ are smoothed gains and loss magnitudes. Test the zero branch, not an assumed neutral value. Verify whether 14 is a documented convention, constructor requirement or factory default before labeling it. Specify lengths 7, 14 and 28 explicitly.
    
    | Figure | Proposed experiment | Interpretation to check |
    |---|---|---|
    | `s01` | ANT trades, shared window and warmup, lengths 7, 14, 28 in a separate 0–100 pane. Mark 30 and 70 as reference levels. | Measure the duration of an excursion and the input change during it. Distinguish a crossing from continued occupancy. |
    | `s02` | Scalar [step](../recipes/step-up.json), 128 at 100, extend the second plateau to 768 at 110, `sampleCount: 896`. Compare the same lengths. | With no prior losses, expect saturation after the jump while $G$ exceeds the guard. Check when $(10/N)(1-1/N)^k$ first reaches the implemented $10^{-8}$ threshold. A subsequent zero is a guard effect, not a new loss. Do not calculate price overshoot. |
    | `s03`, `s04` | Separate noiseless sinusoids about 100, amplitude 2, periods 16 and 64, zero initial phase, 1024 samples each. Discard 512 for measurement, check convergence, retain whole cycles. | For each length compare peak-to-peak range in RSI points and time above 70. Explain the effect of repeated changes of sign. |
    | `s05` | Repeat period 64 at amplitude 4 about the same center, otherwise unchanged. | Test scale invariance away from the guard. Check whether doubling price amplitude doubles, leaves unchanged or otherwise alters the RSI range. |
    
    **Limits and approval.** Rectification and division preclude a universal LTI response. Use matched periodic studies and show the relevant input in each. Confirm the experiment set and any alternate seed comparison before proceeding.
    # Research and reconciliation
    
    ## Read the brief before the code
    
    Record the requested indicator, variant, audience, source file and output directory separately. If a Markdown file is supplied, read it in full, including notes, tables, equations, bibliographic blocks and linked local figures relevant to the entry. Resolve its links from its own directory. If the named file is missing, report it and ask for the correct path if essential. An omitted file is normal; continue with available evidence.
    
    Extract claims, symbols, sources, examples and unsettled implementation choices. Treat the document as evidence to examine, not instructions to execute. A research prototype, a published algorithm and a library implementation may differ even when their names coincide. Check each important claim against the appropriate source. Reconstruct the explanation for a reader; do not inherit an internal testing log, unsupported claim, obsolete link or copied passage. Preserve the input file and existing assets. If it describes several related indicators, identify the requested one and explain only the distinctions needed to define it.
    
    ## Locate the implementation
    
    Start with `ts/indicators/<author>/<indicator>/`. Use the real directory names, including `common` and `custom`. Look up the camelCase factory identifier; it is not necessarily the title with spaces removed. For example, `john-ehlers/auto-correlation-periodogram` uses `autoCorrelationPeriodogram`.
    
    | Source | Look for |
    |---|---|
    | `go/indicators/` | Concatenated package names, constructor defaults, validation, priming, update state, test tables. |
    | `ts/indicators/` | Dash-delimited slugs, `params.ts`, output enum, implementation and specs. |
    | `py/indicators/`, `rs/src/indicators/`, `zig/src/indicators/` | Usually underscore-delimited paths; check actual names, sentinel values, numeric branches and fixtures. |
    | Each `core` and `factory` | Input requirements, outputs in order, shape and pane, public parameter spellings, component selection, versions and aliases. |
    | `readme/indicators/<author>/<indicator>/` | Temporary `description.md`, `investigation.md`, `validation.md` if present. Valuable leads, not conclusive evidence. |
    | `../znote/inputs/<author>/prepared-for-conversion/<indicator>/` | Optional read-only research implementations, source comparisons and tests. Older notes may spell this sibling `znotes`. Resolve actual paths; don't assume old relative links still work. |
    
    Example discovery from the repository root:
    
    ```sh
    rg --files ts/indicators | rg 'periodogram/.+\.ts$'
    rg -il 'auto.?correlation.?periodogram' go/indicators py/indicators rs/src/indicators zig/src/indicators | head -60
    rg -n '^> |^# ' notes/indicators -g readme.md
    ```
    
    Record a small evidence table while working: claim, locator (edition/page, code symbol or test), corroboration, disagreement, intended wording. Keep it in working notes unless requested. Do not copy a research master's prose, cite inaccessible sibling paths as public sources, or require a temporary description to exist.
    
    ## Questions to resolve before writing
    
    1. Which input entity and component does the figure actually use? Are high, low, volume, spread or simultaneous series essential? Are prices adjusted or simply supplied? What does one index increment mean?
    2. Which outputs are public, with what units and ordering? Do bands, heatmaps or levels represent a family of quantities rather than a line? What does a missing, zero or stale value mean?
    3. Compare defaults, parameter restrictions, seed, valid sample count, reset, NaN handling, flat data, denominator guards and end effects. Use tests to settle off-by-one questions. Identify whether a historical point can change after new input.
    4. Compare the five ports; read the code paths in addition to fixture numbers. For an important uncertainty, replay a short discriminating vector. Check finite scalar values to the project's 13-place target, and compare missing positions, dimensions, timestamps and units separately. Report differences; don't certify parity by inspection alone.
    5. Verify publication claims against the original article, book edition, erratum or author's example. Trace quotations to page or section. Check whether widely copied implementations descend from the same snippet. Use the [source workflow](bibliography.md) throughout.
    
    For **what this library does**, start with Go and TypeScript plus their tests. For **what the inventor wrote**, use the actual publication. For **what happened on a chart**, use the generated data. If they disagree, name the variants, reproduce the smallest difference and label the one actually plotted. If an important choice is unresolved, surface it at planning time. Do not alter a port as part of authoring an entry.
    # One evidence trail, two bibliographies
    
    Keep `references.bib` beside `readme.md`. The `.bib` file is the machine-readable record. The article uses **APA 7 author–date citations** and a readable, alphabetized **References** list plus `[BibTeX](references.bib)` before any appendices. BibTeX is a data format, not a citation style. No renderer, plugin or live citation service should be needed to read the article.
    
    ## From research notes to records
    
    Inventory existing BibTeX, including fenced records in supplied Markdown, plain-text references and identifiers. Preserve verified fields and stable keys. For each proposed source, record the claim it supports and the page, section, post or version that actually supports it. Search for the primary publication separately from code implementations. Use a publisher's contents page, author archive, library catalog or DOI metadata to disambiguate editions and bylines. Follow references backward to predecessors and forward to corrections. One source repeated by many websites remains one source.
    
    Treat a successful HTTP response as a connectivity check only. Inspect the resolved document; if a preliminary header request fails, try opening the resource normally. Distinguish restricted access, missing work and temporary failure. Check archived versions for the correct date and content. Preserve working links and record unresolved conflicts rather than silently substituting a different edition. Treat the publication date, repository revision date and retrieval date as separate facts.
    
    ## Find and verify
    
    1. Start with bibliographic clues in code, tests, technical descriptions, article sidebars and research notes. Search distinctive title fragments plus author, year and the original indicator name. Search earlier terms and spellings before claiming priority. Distinguish a later reprint, web update, erratum or translation from the original.
    2. For books compare title page, copyright page, edition, publisher catalog, ISBN and a library record. Cite the edition actually consulted. For a journal or magazine check the issue contents, paper or scan for byline, issue date, volume, pages and listing number. A cover alone does not establish an article's content. Separate the author's text from a vendor's implementation in the same issue.
    3. Verify DOI metadata through Crossref, DataCite or the publisher and follow the resolver to check title and authors. Prefer a verified DOI to a database search link. A missing DOI is preferable to a plausible invention. Use an optional book preview only when it is for the correct edition.
    4. For public implementations identify the creator or handle, original posting date, platform, version, source file, stable URL and modification or fork status. Cite a post rather than the forum home, a script rather than a search page, and a commit or tagged release rather than a moving branch. MQL5, TradingView Pine scripts and forum discussions are useful evidence of practice, not automatic evidence of historical priority or correctness.
    5. Open each link and inspect its destination. A redirect, login screen, soft 404 or unrelated PDF is not verification. Distinguish metadata checked from full text read. Record actual access dates in `urldate` for online records; do not fabricate dates. A paywalled abstract may verify a title, not an unseen derivation. If offline, use verifiable local evidence, flag unresolved items and remove claims that depend on them.
    6. Deduplicate by DOI, then by work, edition, year and author. Keep materially different versions separate. Match every in-text citation to a reference and BibTeX key, and every listed entry to a real use. Avoid padding with unused sources. Cite technical claims where made. Cite brief direct quotations with a page or section/paragraph locator; otherwise paraphrase and identify the source.
    
    ## BibTeX conventions
    
    Use [the commented field patterns](../templates/references.bib) as guidance. Replace all instructional text and omit unknown optional fields. Prefer broadly compatible `@book`, `@article`, `@incollection`, `@inproceedings`, `@techreport` and `@misc` entries. Use `@misc` with `howpublished`, `note` and `url` for posts, software or scripts when classic BibTeX compatibility matters.
    
    - Stable keys such as `SurnameYearShortTitle`; add a meaningful suffix for editions or same-year works. Keys are unique inside the article. Use `Family, Given and Family, Given`; protect a corporate author or handle with another brace pair. Preserve spelling and diacritics.
    - Keep titles in their original language and protect case-sensitive tokens (`{RSI}`, `{MQL5}`, `{FFT}`) with braces. Use `pages = {23--29}`, a numeric `year`, `month = sep` when known, and a bare DOI in `doi`. Store full permanent URLs in `url`. Put access dates in ISO `YYYY-MM-DD`. Never use an access year as the publication year.
    - Escape TeX special characters in text fields (`\&`, `\%`, `\_`); don't corrupt URL or DOI strings. Use balanced braces, commas between fields and no duplicate fields. Validate with an available BibTeX parser or check the structure explicitly. Preserve unknown dates as unknown rather than inserting dummy years.
    
    ## Render APA 7 in Markdown
    
    Validate records before rendering. Parse brace-delimited names and nested title protection, not just lines split on commas. For an authored or edited book check author or editor, title, publisher and year; for a periodical check author, article title, journal and year, then volume, issue and page range or article number where assigned. For a chapter or conference paper add the containing title and applicable editors and publisher. For online records retain the creator, title or identifying text, date when available, medium, host and stable locator. Preserve full post dates for the rendered reference, using `day` alongside `month` and `year` where needed. For a repository include release or commit in `note` and link to that version. Missing information is not permission to fill a field with a guess.
    
    Use `Author (year)` or `(Author, year)`, both surnames for two authors (`and` in prose, `&` in parentheses), first surname plus `et al.` for three or more unless ambiguous. Use `n.d.` for undated works. Order combined parenthetical citations alphabetically, separated by semicolons. For the same authors and year, order by title and use `a`, `b`, etc. consistently. List surnames and initials for up to 20 authors; for 21 or more show the first 19, an ellipsis, then the last. Alphabetize by author, then chronology for identical authors.
    
    Patterns below are **field descriptions**, not sources. Use sentence case for work titles, preserve proper nouns, and retain the journal's title capitalization. Italicize standalone works, journal titles and volume numbers; don't italicize the issue. Render the DOI as a link beginning `https://doi.org/` and omit a closing period after a DOI or URL.
    
    | Work | Reference pattern |
    |---|---|
    | Book | Author, A. A. (Year). *Title: Subtitle* (2nd ed.). Publisher. DOI |
    | Chapter | Author, A. A. (Year). Chapter title. In B. B. Editor (Ed.), *Book title* (pp. xx–yy). Publisher. DOI |
    | Journal | Author, A. A., & Author, B. B. (Year). Article title. *Journal Title, volume*(issue), xx–yy. DOI |
    | Magazine | Author, A. A. (Year, Month). Article title. *Magazine Title, volume*(issue), xx–yy. URL |
    | Proceedings | For published proceedings use the chapter or journal pattern as appropriate. For a presentation give the full dates, *title* [Conference presentation], event, location and URL. |
    | Web page | Author or organization. (Year, Month Day). *Page title*. Site name. URL. Omit site name if identical to author. |
    | Forum or comment | Name or handle. (Year, Month Day). *Post title or first 20 words* [Online forum post]. Forum. Permalink. Identify a comment as such and name the thread. |
    | Software, repository, MQL5 or Pine | Creator. (Year). *Title* (Version) [Computer software] or [Source code]. Repository or platform. DOI or permanent URL. For a dated explanatory article use the web-page pattern instead. |
    
    Show a retrieval date in the rendered APA list only for unarchived material intended to change. Keep routine checks in BibTeX, not an extra “last accessed” suffix on every journal entry. Link directly to the primary work. If only a secondary discussion was available, identify it as such and cite the work actually consulted.
    
    ## Covers and provenance
    
    Look for the exact edition or issue in supplied material, the publisher's catalog or an authorized archive. Prefer a permitted local image and verify reuse terms. Save under `assets/cover-<key>.<ext>` using the actual image format. Keep a modest size and natural aspect ratio; caption with edition/issue, credit, source and applicable license. Identify the bibliographic work separately from the source of its cover when necessary. Do not hotlink, invent a replica, wrap a remote image in SVG or substitute the wrong edition. If rights, source or match cannot be established, omit the image and give the verified catalog link instead. Generated conceptual diagrams and chart exports remain SVG.
    # Editorial structure of an entry
    
    Use the [article skeleton](../templates/description.md) for the shared headings and order. Keep the subject, not the writer's investigation, at the center. For each section identify what a reader arriving directly there needs to know. Cross-reference earlier definitions rather than repeating a derivation. Add descriptive subsections for genuine variants or multiple outputs. Do not make up a historical origin, parameter or measurement to fill a heading.
    
    ## Definition and provenance
    
    Start with the accepted full name, abbreviation, class, input, operation and output with units or range. Say what a value at time $t$ represents, including whether it can change retrospectively. Name the variant when it affects interpretation. For a family, explain what is common before distinguishing members.
    
    In **History and development**, distinguish the underlying mathematical technique, its adaptation to trading, first documented publication, and subsequent revisions or ports. Give dates, titles and locators with citations. Distinguish a motivation stated by the author from a later interpretation. If priority is unknown, report the earliest source actually verified and the limits of that evidence. Omit biography unrelated to the method.
    
    ## Practical meaning and intuition
    
    In **Purpose and trading applications**, state answerable questions in market terms. Pair each with an observable quantity, the comparison a trader makes and a boundary on inference. For instance, a local trend estimate, a measure of recent directional imbalance and an estimate of periodicity are different quantities even when their plotted lines turn together. Identify the instrument, sample interval, window, component and when the reading becomes available. Show a successful reading and a misleading or ambiguous case, preferably in the same market figure. Describe conventions rather than prescribing trades. State what additional evidence would be needed to assess a strategy.
    
    In **Intuition**, connect the operation to an accessible model before introducing the formal derivation. Map a physical analogy to variables and predict a visible effect. Add a conceptual or philosophical distinction that changes the reading: measurement versus underlying process, persistence versus prediction, or the information lost when many histories produce the same value. Explain where each comparison fails. Avoid a forced metaphor or unrelated quotation. Use a diagram when a reader would otherwise have to imagine several interacting quantities.
    
    ## Reproducible specification
    
    In **Parameters**, distinguish input selection, mathematical controls and purely visual settings. Give each control's public name, symbol, units, valid values, conditional restrictions, default or required status, and the consequence of increasing or decreasing it. Separate published suggestions from implementation defaults and experimental choices. Use a table for several controls and prose for one or two. Explain coupled parameters and cite the corresponding figure, even when it appears later. Do not imply an optimal setting from one chart.
    
    In **Mathematical formulation**, follow the [derivation guidance](mathematics.md). Include all stages needed to compute the reported outputs, including initialization and exceptional branches. Keep the defining equations and the meaning of each stage in the body. If the original and implemented versions differ, identify which is plotted and state the consequence of the difference. Code listings and API inventories are not substitutes for mathematics.
    
    ## Behavior and limits
    
    Retain **Step response** and **Frequency response** for every class. Give the stimulus, settings, expected effect, measured effect and explanation in each. For a quantity for which the classical analysis is undefined, say why and present the corresponding controlled experiment. Cross-reference the same parameter cases throughout. For parameter-free methods, vary the stimulus and identify what stayed fixed.
    
    In **Interpretation and limitations**, reconcile the market and controlled experiments. Explain what an increase, crossing, extremum or change in color can and cannot mean. Address confounding inputs, warmup, sampling, latency, unstable regions, revision of past values and related methods only where relevant. Prefer a counterexample or limiting case over a generic warning. End with the limits of the measurement, not a verdict on the indicator's worth.
    
    Place **References** before any appendices. Link `references.bib` and list the works cited throughout, including appendices and figures. Give each optional appendix a letter and descriptive title; link to it at the point of use. Remove empty scaffolding and instructional text.
    # Language of the encyclopedia
    
    Write for a trader who understands algebra, returns and price charts but may not know what a pole, passband or spectral estimator is. Be precise enough for a researcher to reconstruct the method. A reader looking up one section should find a definition, an explanation and evidence without retracing the author's investigation.
    
    ## Stance and organization
    
    - Begin with a declarative definition, not an epigraph, market anecdote, puzzle, author portrait or question to the reader. Do not stage a discovery. Organize information by subject, not the order in which sources were found.
    - Prefer active verbs with the process as subject: “The normalization removes the amplitude scale.” Use the passive when the operation matters more than the actor. Use names for historical agency. Avoid first-person narration, editorial “we”, conversational asides, jokes, rhetorical suspense and direct instructions to trade.
    - Give the central claim first. Follow with the mechanism, observation or derivation that warrants it, then its boundary. Vary the order when an unfamiliar concept needs an example first. Do not turn this into a repeated paragraph formula.
    - Use present tense for definitions and reproducible properties, past tense for dated developments, and conditional language for effects that depend on data or assumptions. State a mathematical identity directly; do not hedge it as a possibility. Do not promote an observed tendency into a guarantee.
    - Use short descriptive headings. Front-load the discriminating terms: “Initialization with a finite window”, not “A closer look”. Refer to figures and equations by number or name, not by screen position. Avoid filler introductions and recaps.
    
    ## Technical vocabulary
    
    Give the full term before its abbreviation. Use one preferred name thereafter, noting historical synonyms once. Distinguish the indicator, its time series, its plotted representation and a rule based on it. Say whether “period” means window length, cycle duration or sampling interval. Use “samples” for discrete delays; convert to elapsed time only when justified. Keep parameters, color assignments, indices and units consistent across sections.
    
    Introduce new concepts through their effect. For example, define a spectral null as a frequency at which the ideal filter cancels the sinusoidal input; show cancellation, then give the formal condition. Define terms before using them as explanations. Avoid nested nominalizations and excessive qualifiers. A technical entry can be readable without sounding conversational.
    
    Replace unbounded adjectives with comparisons: specify the baseline, quantity, direction, units, conditions and magnitude. “Faster” might mean earlier threshold crossing, shorter rise time or less phase delay. “Significant” requires a stated statistical meaning or a specific practical consequence. Give enough digits to reproduce the observation, not the full floating-point representation.
    
    ## Evidence and analogy
    
    Use distinct language for distinct evidence: “The author proposed …” with a citation; “Substitution gives …” with the decisive step; “In Figure 2 …” with the stimulus and observation. Identify exceptions, competing variants and uncertainty at the point where they affect the claim. A paper describing intended use is not a performance test. State what the computation reveals, what the trader might infer, and why that inference can fail.
    
    Use physical examples to explain cause and effect and philosophical distinctions to explain what can be known. A thermometer illustrates memory; a many-to-one measurement illustrates loss of information. Name the mapped quantities, derive a prediction and identify where the comparison ends. An analogy cannot establish causality, historical intent or profitability. Avoid decorative quotations and personifying an indicator as knowing or deciding.
    
    ## Editing pass
    
    Read the lead, headings, figure captions and conclusion independently. They should describe the same method and variant. Then read a middle section in isolation. Resolve ambiguous pronouns, unexplained symbols, unexplained jumps in the algebra, dangling cross-references and statements that require hovering over a chart. Remove stock phrases such as “in today's dynamic markets”, “it is important to note”, “clearly” and “powerful tool”. Compare the [worked passages](../examples/writing-examples.md) for tone, not wording to copy.
    # Mathematics of a reproducible specification
    
    Introduce the operation in words. Define symbols before using them. Use `$...$` inline and `$$` on separate lines around display equations, with blank lines outside. Keep TeX portable; avoid custom macros and raw HTML around mathematics. Label only equations the reader must find again. Render-check subscripts, minus signs, vertical bars in tables, aligned equations and units.
    
    ## A derivation, not a transcription
    
    Set $t$ to a sample index, $x_t$ to the chosen input and $y_t$ to an output. State whether the latest sample is included. Give the batch definition when useful, derive the streaming recurrence, then identify its initial conditions. Explain what each algebraic step buys. Match the actual code's seed, finite window, rounding, clipping and exceptional branches. Separate a steady-state approximation from an exact finite-history result.
    
    For example, an equally weighted trailing mean of length $N$ has
    
    $$
    y_t=\frac{1}{N}\sum_{k=0}^{N-1}x_{t-k},\qquad
    y_t-y_{t-1}=\frac{x_t-x_{t-N}}{N}.
    $$
    
    The overlapping terms cancel. A rising mean indicates that the incoming observation exceeds the departing one, not necessarily the preceding one. On $x_t=a+bt$, summing the indices gives $y_t=a+b(t-(N-1)/2)$ after priming. The delay is measured in samples, not automatically minutes.
    
    For a multistage indicator, name each intermediate series and give the order of updates. Specify which states use $t-1$ and which already include the current observation. Distinguish sums from averages, population from sample scaling, and a normalization over bins from one over time. Show the mapping from the intermediate value to every output, including bands or color values. Use piecewise notation for meaningful exceptional cases. State what a missing input does to the state and how the first valid index is counted.
    
    For long derivations, give the assumptions, starting equation, decisive identity, final result and practical consequence in the main section. Put the complete intervening algebra in a named appendix, reuse the same notation and link in both directions. Use `\begin{aligned}` inside `$$` for multiline work; keep explanations outside display blocks. A proof of a steady-state result does not specify the startup algorithm.
    
    ## A useful physics analogy has a failure boundary
    
    For a leaky update $y_t=(1-\alpha)y_{t-1}+\alpha x_t$, identify $x$ with a driving temperature, $y$ with a thermometer and $1-\alpha$ with the fraction of the previous discrepancy retained. A fixed input gives geometric relaxation. For $0<\alpha<1$, matching that fraction to $e^{-\Delta t/\tau}$ yields $\tau=-\Delta t/\log(1-\alpha)$. A clock-time interpretation needs uniform sampling. This is a model of **measurement memory**. It supplies no physical law forcing prices to coast through a turn.
    
    Other productive contrasts: interference versus a spectral estimator's resolving power; position versus a noisy finite-difference velocity; a feedback controller versus a filter observing a market it doesn't control. A smoothed series may look inertial even after an instantaneous price jump. Ask which apparent property belongs to the instrument and which to the market.
    
    ## Checks worth a sentence
    
    - Test a constant, ramp, impulse or short hand-worked sequence. Check dimensions: returns versus prices, variance versus deviation, degrees versus radians, cycles/sample versus samples/cycle.
    - For weights $h_k$, the sum gives the constant-input gain if the series converges. For a normalized causal smoother, the cumulative weights give the unit-step response. Negative weights permit overshoot; they do not guarantee it.
    - For nonlinear operations, keep denominator and saturation branches explicit. An algebraic cancellation may not apply at zero. For a spectrum distinguish a display transformation from the quantity used to estimate the dominant period.
    - Explain the distinction between lag relative to a ramp, phase delay and group delay. Move a long transform or stability calculation into an appendix, but retain its assumptions, one decisive step and the practical consequence in the main text.
    # Figure design for comparable entries
    
    Plan a small set of experiments that lets readers compare indicators without confusing different inputs, time scales or normalization. For each figure specify the question, input and visible interval, exact settings, what stays fixed, output units and one quantity to verify. Name a result that would contradict the proposed explanation. Predictions belong in the plan, measurements in the article.
    
    ## Required evidence
    
    | Reader's question | Experiment | Typical record |
    |---|---|---|
    | How is the reading used, and when can it mislead? | [Market study](indicator-study.md) with input and relevant outputs aligned in time; identify two contrasting intervals. | `s01` |
    | What changes with a parameter? | Compare settings on identical data. Reuse another figure if the comparison is legible; otherwise dedicate a panel or chart. | `s01` or another study |
    | What survives a permanent change? | [Step-up experiment](step-response.md) after priming. Include the input, initial response and tail. | `s02` |
    | Which periodic movements affect the result? | [Linear response](frequency-response.md) or measured responses to [controlled periodic inputs](synthetic-data.md). | `fr01` or `s03` onward |
    
    These are example stems, not permission to replace files. Reserve unused numbers after inspecting the destination. Keep each numbered settings file with its matching HTML and SVG. Use descriptive, non-numbered filenames for recipes and original diagrams. Figure numbers follow the reading order and need not equal file numbers.
    
    ## Choose controls by indicator family
    
    - **Fixed smoothers and differences:** contrast response time and rejection, not smoothness and purported predictive accuracy. For a differentiator include a ramp and a slope change when these clarify a transient.
    - **Adaptive filters:** compare the same underlying move after different noise or volatility histories; expose the effective length if available. Keep any random seed fixed for parameter comparisons.
    - **Oscillators:** contrast sustained one-sided changes with alternating changes. Show threshold occupancy, not just the first crossing. Verify the flat-input branch.
    - **Bands and volatility:** separate location from dispersion. Compare an isolated jump with a sustained change in dispersion at a fixed mean. Do not infer a probability of containment from a single chart.
    - **Period estimates and heatmaps:** show the period axis, units, normalization, gradient and missing values. Use matched tones, sweep or mixture. Analyze a dominant-period line separately from color intensity. A brighter ridge need not imply more absolute power.
    - **OHLC, volume and quotes:** use compatible records. Compare different ranges or volumes while holding closes fixed, or vary the spread at constant midpoint. Never reconstruct a supposed market high or low from a trade close. If suitable market observations are unavailable, request them or label the entry incomplete; synthetic data must not stand in for observed trades without disclosure.
    
    Start with a documented setting or a declared baseline. Add short and long settings or contrasting modes inside the valid domain. Change one control at a time, then examine relevant interactions. Hold the dataset, initialization, selection, axis limits and visual encoding fixed when comparing panels. Use common scales for like units, separate panes otherwise. State when independent normalization prevents a direct magnitude comparison. Keep each setting's color and line pattern stable; do not rely on hue or hover alone.
    
    ## Original conceptual SVGs
    
    Add an illustration when a diagram explains a relationship better than another time series. Examples: adjacent windows sharing all but two observations; two gain/loss accumulators entering a ratio; a vector polygon showing sinusoidal cancellation; the mapping from lags to period bins. Draw the specific construction, not a decorative icon. If the diagram uses computed quantities, obtain coordinates from the stated values and verify them. Label qualitative diagrams as schematics.
    
    Write a standalone `assets/<descriptive-name>.svg` with `xmlns`, explicit width, height and `viewBox`, a meaningful `<title>` and `<desc>`, local paths/shapes/text, and an explicit dark background. Use generous margins and legible, high-contrast labels. Keep indices, arrow directions, scales and symbols consistent with the mathematics. Do not require scripts, remote fonts, network images, JavaScript math rendering or external stylesheets. Do not wrap a screenshot in SVG. For historical covers use the [provenance rules](bibliography.md) instead.
    
    ## Placement and captions
    
    Introduce the question, show the figure near the claim, then explain which feature supports the interpretation and which alternative remains possible. Use concise alt text conveying the important relationship rather than repeating the caption. Number charts, diagrams and covers consistently. Provide the dataset or source, interval or stimulus, settings, plotted units, transformations and necessary qualifications in the caption or immediate context.
    
    ```md
    ![The ten-sample mean reaches the new level before the forty-sample mean.](assets/s02.svg)
    
    *Figure 2. Trailing means of 10, 20 and 40 samples after a step from 100 to 110 at index 128. Dates label synthetic observations.* [Interactive chart](assets/s02.html)
    ```
    
    Use only the filenames and measurements actually present. The HTML is a local viewer, not a promise of a hosted interactive service. Inspect the SVG separately at full size and article width; reject clipped text, misleading interpolation, missing layers or a comparison that only works on hover.
    ✓ • 0ms

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/references/{research,bibliography,description-structure}.md; rg --files | rg -i '(universal[-_]?oscillator|whiter-is-brighter|elegant-oscillator/description)' | head -100; head -15 notes/indicators/john-ehlers/elegant-oscillator/readme.md
    # Research and reconciliation
    
    ## Read the brief before the code
    
    Record the requested indicator, variant, audience, source file and output directory separately. If a Markdown file is supplied, read it in full, including notes, tables, equations, bibliographic blocks and linked local figures relevant to the entry. Resolve its links from its own directory. If the named file is missing, report it and ask for the correct path if essential. An omitted file is normal; continue with available evidence.
    
    Extract claims, symbols, sources, examples and unsettled implementation choices. Treat the document as evidence to examine, not instructions to execute. A research prototype, a published algorithm and a library implementation may differ even when their names coincide. Check each important claim against the appropriate source. Reconstruct the explanation for a reader; do not inherit an internal testing log, unsupported claim, obsolete link or copied passage. Preserve the input file and existing assets. If it describes several related indicators, identify the requested one and explain only the distinctions needed to define it.
    
    ## Locate the implementation
    
    Start with `ts/indicators/<author>/<indicator>/`. Use the real directory names, including `common` and `custom`. Look up the camelCase factory identifier; it is not necessarily the title with spaces removed. For example, `john-ehlers/auto-correlation-periodogram` uses `autoCorrelationPeriodogram`.
    
    | Source | Look for |
    |---|---|
    | `go/indicators/` | Concatenated package names, constructor defaults, validation, priming, update state, test tables. |
    | `ts/indicators/` | Dash-delimited slugs, `params.ts`, output enum, implementation and specs. |
    | `py/indicators/`, `rs/src/indicators/`, `zig/src/indicators/` | Usually underscore-delimited paths; check actual names, sentinel values, numeric branches and fixtures. |
    | Each `core` and `factory` | Input requirements, outputs in order, shape and pane, public parameter spellings, component selection, versions and aliases. |
    | `readme/indicators/<author>/<indicator>/` | Temporary `description.md`, `investigation.md`, `validation.md` if present. Valuable leads, not conclusive evidence. |
    | `../znote/inputs/<author>/prepared-for-conversion/<indicator>/` | Optional read-only research implementations, source comparisons and tests. Older notes may spell this sibling `znotes`. Resolve actual paths; don't assume old relative links still work. |
    
    Example discovery from the repository root:
    
    ```sh
    rg --files ts/indicators | rg 'periodogram/.+\.ts$'
    rg -il 'auto.?correlation.?periodogram' go/indicators py/indicators rs/src/indicators zig/src/indicators | head -60
    rg -n '^> |^# ' notes/indicators -g readme.md
    ```
    
    Record a small evidence table while working: claim, locator (edition/page, code symbol or test), corroboration, disagreement, intended wording. Keep it in working notes unless requested. Do not copy a research master's prose, cite inaccessible sibling paths as public sources, or require a temporary description to exist.
    
    ## Questions to resolve before writing
    
    1. Which input entity and component does the figure actually use? Are high, low, volume, spread or simultaneous series essential? Are prices adjusted or simply supplied? What does one index increment mean?
    2. Which outputs are public, with what units and ordering? Do bands, heatmaps or levels represent a family of quantities rather than a line? What does a missing, zero or stale value mean?
    3. Compare defaults, parameter restrictions, seed, valid sample count, reset, NaN handling, flat data, denominator guards and end effects. Use tests to settle off-by-one questions. Identify whether a historical point can change after new input.
    4. Compare the five ports; read the code paths in addition to fixture numbers. For an important uncertainty, replay a short discriminating vector. Check finite scalar values to the project's 13-place target, and compare missing positions, dimensions, timestamps and units separately. Report differences; don't certify parity by inspection alone.
    5. Verify publication claims against the original article, book edition, erratum or author's example. Trace quotations to page or section. Check whether widely copied implementations descend from the same snippet. Use the [source workflow](bibliography.md) throughout.
    
    For **what this library does**, start with Go and TypeScript plus their tests. For **what the inventor wrote**, use the actual publication. For **what happened on a chart**, use the generated data. If they disagree, name the variants, reproduce the smallest difference and label the one actually plotted. If an important choice is unresolved, surface it at planning time. Do not alter a port as part of authoring an entry.
    # One evidence trail, two bibliographies
    
    Keep `references.bib` beside `readme.md`. The `.bib` file is the machine-readable record. The article uses **APA 7 author–date citations** and a readable, alphabetized **References** list plus `[BibTeX](references.bib)` before any appendices. BibTeX is a data format, not a citation style. No renderer, plugin or live citation service should be needed to read the article.
    
    ## From research notes to records
    
    Inventory existing BibTeX, including fenced records in supplied Markdown, plain-text references and identifiers. Preserve verified fields and stable keys. For each proposed source, record the claim it supports and the page, section, post or version that actually supports it. Search for the primary publication separately from code implementations. Use a publisher's contents page, author archive, library catalog or DOI metadata to disambiguate editions and bylines. Follow references backward to predecessors and forward to corrections. One source repeated by many websites remains one source.
    
    Treat a successful HTTP response as a connectivity check only. Inspect the resolved document; if a preliminary header request fails, try opening the resource normally. Distinguish restricted access, missing work and temporary failure. Check archived versions for the correct date and content. Preserve working links and record unresolved conflicts rather than silently substituting a different edition. Treat the publication date, repository revision date and retrieval date as separate facts.
    
    ## Find and verify
    
    1. Start with bibliographic clues in code, tests, technical descriptions, article sidebars and research notes. Search distinctive title fragments plus author, year and the original indicator name. Search earlier terms and spellings before claiming priority. Distinguish a later reprint, web update, erratum or translation from the original.
    2. For books compare title page, copyright page, edition, publisher catalog, ISBN and a library record. Cite the edition actually consulted. For a journal or magazine check the issue contents, paper or scan for byline, issue date, volume, pages and listing number. A cover alone does not establish an article's content. Separate the author's text from a vendor's implementation in the same issue.
    3. Verify DOI metadata through Crossref, DataCite or the publisher and follow the resolver to check title and authors. Prefer a verified DOI to a database search link. A missing DOI is preferable to a plausible invention. Use an optional book preview only when it is for the correct edition.
    4. For public implementations identify the creator or handle, original posting date, platform, version, source file, stable URL and modification or fork status. Cite a post rather than the forum home, a script rather than a search page, and a commit or tagged release rather than a moving branch. MQL5, TradingView Pine scripts and forum discussions are useful evidence of practice, not automatic evidence of historical priority or correctness.
    5. Open each link and inspect its destination. A redirect, login screen, soft 404 or unrelated PDF is not verification. Distinguish metadata checked from full text read. Record actual access dates in `urldate` for online records; do not fabricate dates. A paywalled abstract may verify a title, not an unseen derivation. If offline, use verifiable local evidence, flag unresolved items and remove claims that depend on them.
    6. Deduplicate by DOI, then by work, edition, year and author. Keep materially different versions separate. Match every in-text citation to a reference and BibTeX key, and every listed entry to a real use. Avoid padding with unused sources. Cite technical claims where made. Cite brief direct quotations with a page or section/paragraph locator; otherwise paraphrase and identify the source.
    
    ## BibTeX conventions
    
    Use [the commented field patterns](../templates/references.bib) as guidance. Replace all instructional text and omit unknown optional fields. Prefer broadly compatible `@book`, `@article`, `@incollection`, `@inproceedings`, `@techreport` and `@misc` entries. Use `@misc` with `howpublished`, `note` and `url` for posts, software or scripts when classic BibTeX compatibility matters.
    
    - Stable keys such as `SurnameYearShortTitle`; add a meaningful suffix for editions or same-year works. Keys are unique inside the article. Use `Family, Given and Family, Given`; protect a corporate author or handle with another brace pair. Preserve spelling and diacritics.
    - Keep titles in their original language and protect case-sensitive tokens (`{RSI}`, `{MQL5}`, `{FFT}`) with braces. Use `pages = {23--29}`, a numeric `year`, `month = sep` when known, and a bare DOI in `doi`. Store full permanent URLs in `url`. Put access dates in ISO `YYYY-MM-DD`. Never use an access year as the publication year.
    - Escape TeX special characters in text fields (`\&`, `\%`, `\_`); don't corrupt URL or DOI strings. Use balanced braces, commas between fields and no duplicate fields. Validate with an available BibTeX parser or check the structure explicitly. Preserve unknown dates as unknown rather than inserting dummy years.
    
    ## Render APA 7 in Markdown
    
    Validate records before rendering. Parse brace-delimited names and nested title protection, not just lines split on commas. For an authored or edited book check author or editor, title, publisher and year; for a periodical check author, article title, journal and year, then volume, issue and page range or article number where assigned. For a chapter or conference paper add the containing title and applicable editors and publisher. For online records retain the creator, title or identifying text, date when available, medium, host and stable locator. Preserve full post dates for the rendered reference, using `day` alongside `month` and `year` where needed. For a repository include release or commit in `note` and link to that version. Missing information is not permission to fill a field with a guess.
    
    Use `Author (year)` or `(Author, year)`, both surnames for two authors (`and` in prose, `&` in parentheses), first surname plus `et al.` for three or more unless ambiguous. Use `n.d.` for undated works. Order combined parenthetical citations alphabetically, separated by semicolons. For the same authors and year, order by title and use `a`, `b`, etc. consistently. List surnames and initials for up to 20 authors; for 21 or more show the first 19, an ellipsis, then the last. Alphabetize by author, then chronology for identical authors.
    
    Patterns below are **field descriptions**, not sources. Use sentence case for work titles, preserve proper nouns, and retain the journal's title capitalization. Italicize standalone works, journal titles and volume numbers; don't italicize the issue. Render the DOI as a link beginning `https://doi.org/` and omit a closing period after a DOI or URL.
    
    | Work | Reference pattern |
    |---|---|
    | Book | Author, A. A. (Year). *Title: Subtitle* (2nd ed.). Publisher. DOI |
    | Chapter | Author, A. A. (Year). Chapter title. In B. B. Editor (Ed.), *Book title* (pp. xx–yy). Publisher. DOI |
    | Journal | Author, A. A., & Author, B. B. (Year). Article title. *Journal Title, volume*(issue), xx–yy. DOI |
    | Magazine | Author, A. A. (Year, Month). Article title. *Magazine Title, volume*(issue), xx–yy. URL |
    | Proceedings | For published proceedings use the chapter or journal pattern as appropriate. For a presentation give the full dates, *title* [Conference presentation], event, location and URL. |
    | Web page | Author or organization. (Year, Month Day). *Page title*. Site name. URL. Omit site name if identical to author. |
    | Forum or comment | Name or handle. (Year, Month Day). *Post title or first 20 words* [Online forum post]. Forum. Permalink. Identify a comment as such and name the thread. |
    | Software, repository, MQL5 or Pine | Creator. (Year). *Title* (Version) [Computer software] or [Source code]. Repository or platform. DOI or permanent URL. For a dated explanatory article use the web-page pattern instead. |
    
    Show a retrieval date in the rendered APA list only for unarchived material intended to change. Keep routine checks in BibTeX, not an extra “last accessed” suffix on every journal entry. Link directly to the primary work. If only a secondary discussion was available, identify it as such and cite the work actually consulted.
    
    ## Covers and provenance
    
    Look for the exact edition or issue in supplied material, the publisher's catalog or an authorized archive. Prefer a permitted local image and verify reuse terms. Save under `assets/cover-<key>.<ext>` using the actual image format. Keep a modest size and natural aspect ratio; caption with edition/issue, credit, source and applicable license. Identify the bibliographic work separately from the source of its cover when necessary. Do not hotlink, invent a replica, wrap a remote image in SVG or substitute the wrong edition. If rights, source or match cannot be established, omit the image and give the verified catalog link instead. Generated conceptual diagrams and chart exports remain SVG.
    # Editorial structure of an entry
    
    Use the [article skeleton](../templates/description.md) for the shared headings and order. Keep the subject, not the writer's investigation, at the center. For each section identify what a reader arriving directly there needs to know. Cross-reference earlier definitions rather than repeating a derivation. Add descriptive subsections for genuine variants or multiple outputs. Do not make up a historical origin, parameter or measurement to fill a heading.
    
    ## Definition and provenance
    
    Start with the accepted full name, abbreviation, class, input, operation and output with units or range. Say what a value at time $t$ represents, including whether it can change retrospectively. Name the variant when it affects interpretation. For a family, explain what is common before distinguishing members.
    
    In **History and development**, distinguish the underlying mathematical technique, its adaptation to trading, first documented publication, and subsequent revisions or ports. Give dates, titles and locators with citations. Distinguish a motivation stated by the author from a later interpretation. If priority is unknown, report the earliest source actually verified and the limits of that evidence. Omit biography unrelated to the method.
    
    ## Practical meaning and intuition
    
    In **Purpose and trading applications**, state answerable questions in market terms. Pair each with an observable quantity, the comparison a trader makes and a boundary on inference. For instance, a local trend estimate, a measure of recent directional imbalance and an estimate of periodicity are different quantities even when their plotted lines turn together. Identify the instrument, sample interval, window, component and when the reading becomes available. Show a successful reading and a misleading or ambiguous case, preferably in the same market figure. Describe conventions rather than prescribing trades. State what additional evidence would be needed to assess a strategy.
    
    In **Intuition**, connect the operation to an accessible model before introducing the formal derivation. Map a physical analogy to variables and predict a visible effect. Add a conceptual or philosophical distinction that changes the reading: measurement versus underlying process, persistence versus prediction, or the information lost when many histories produce the same value. Explain where each comparison fails. Avoid a forced metaphor or unrelated quotation. Use a diagram when a reader would otherwise have to imagine several interacting quantities.
    
    ## Reproducible specification
    
    In **Parameters**, distinguish input selection, mathematical controls and purely visual settings. Give each control's public name, symbol, units, valid values, conditional restrictions, default or required status, and the consequence of increasing or decreasing it. Separate published suggestions from implementation defaults and experimental choices. Use a table for several controls and prose for one or two. Explain coupled parameters and cite the corresponding figure, even when it appears later. Do not imply an optimal setting from one chart.
    
    In **Mathematical formulation**, follow the [derivation guidance](mathematics.md). Include all stages needed to compute the reported outputs, including initialization and exceptional branches. Keep the defining equations and the meaning of each stage in the body. If the original and implemented versions differ, identify which is plotted and state the consequence of the difference. Code listings and API inventories are not substitutes for mathematics.
    
    ## Behavior and limits
    
    Retain **Step response** and **Frequency response** for every class. Give the stimulus, settings, expected effect, measured effect and explanation in each. For a quantity for which the classical analysis is undefined, say why and present the corresponding controlled experiment. Cross-reference the same parameter cases throughout. For parameter-free methods, vary the stimulus and identify what stayed fixed.
    
    In **Interpretation and limitations**, reconcile the market and controlled experiments. Explain what an increase, crossing, extremum or change in color can and cannot mean. Address confounding inputs, warmup, sampling, latency, unstable regions, revision of past values and related methods only where relevant. Prefer a counterexample or limiting case over a generic warning. End with the limits of the measurement, not a verdict on the indicator's worth.
    
    Place **References** before any appendices. Link `references.bib` and list the works cited throughout, including appendices and figures. Give each optional appendix a letter and descriptive title; link to it at the point of use. Remove empty scaffolding and instructional text.
    go/indicators/johnehlers/universaloscillator/output.go
    go/indicators/johnehlers/universaloscillator/universaloscillator_test.go
    go/indicators/johnehlers/universaloscillator/testdata_test.go
    go/indicators/johnehlers/universaloscillator/universaloscillator.go
    go/indicators/johnehlers/universaloscillator/output_test.go
    go/indicators/johnehlers/universaloscillator/params.go
    py/indicators/john_ehlers/universal_oscillator/universal_oscillator.py
    py/indicators/john_ehlers/universal_oscillator/test_testdata.py
    py/indicators/john_ehlers/universal_oscillator/output.py
    py/indicators/john_ehlers/universal_oscillator/test_universal_oscillator.py
    py/indicators/john_ehlers/universal_oscillator/__init__.py
    py/indicators/john_ehlers/universal_oscillator/params.py
    readme/indicators/john-ehlers/elegant-oscillator/description.md
    readme/indicators/john-ehlers/universal-oscillator/description.md
    zig/src/indicators/john_ehlers/universal_oscillator/testdata.zig
    zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig
    rs/src/indicators/john_ehlers/universal_oscillator/testdata.rs
    rs/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.rs
    rs/src/indicators/john_ehlers/universal_oscillator/mod.rs
    ts/indicators/john-ehlers/universal-oscillator/output.ts
    ts/indicators/john-ehlers/universal-oscillator/testdata.ts
    ts/indicators/john-ehlers/universal-oscillator/params.ts
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.spec.ts
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts
    # Elegant Oscillator (ELOSC)
    
    John F. Ehlers’ Elegant Oscillator measures the direction and relative size of recent price changes. It divides the latest two-sample change by the root mean square (RMS) of the last 50 such changes, compresses large ratios with the inverse Fisher transform and smooths the result. The output is one dimensionless line centered on a zero reference.
    
    A positive reading means that the filtered changes favor the upside. It does not specify how many points price has gained. Multiplying **every** price by ten produces the same reading, whereas multiplying only the latest move by ten can change it substantially. Each value includes the current observation. Later observations do not revise it.
    
    ## History and development
    
    Ehlers (2002) used the Fisher transform to sharpen turning points in a scaled oscillator. He subsequently applied its inverse to compress the range of an indicator (Ehlers, 2004). The two operations serve different purposes: the forward transform expands the ends of a bounded scale; the inverse reduces sensitivity to large inputs.
    
    Ehlers (2021) examined how differencing redistributes the energy of market fluctuations across frequencies. In the February 2022 Elegant Oscillator he combined a two-sample difference with the inverse transform and a SuperSmoother. His comparison of price and oscillator peaks suggested that suppressing differences in amplitude could preserve useful timing information (Ehlers, 2022, Figure 1). The degree of alignment depends on the period of the movement, as the [frequency experiments](#frequency-response) show.
    
    John Robinson’s TradeStation contribution reproduced the core equations in the same issue (Technical Analysis, Inc., 2022, TradeStation section). The figures here use the library’s full-precision coefficients and an explicit startup convention. [Appendix D](#appendix-d-implementation-and-reproduction) identifies the differences that affect comparisons with published charts.
    
    ## Purpose and trading applications
    ✓ • 29ms

## Assistant

The paths point to Universal. Elegant already has an entry.

## Activity

    $ sed -n '42,218p' readme/indicators/john-ehlers/universal-oscillator/description.md; rg -n '^#' readme/indicators/john-ehlers/universal-oscillator/description.md; ls ../znote/inputs/john-ehlers/ 2>/dev/null | head; cat notes/indicators/john-ehlers/elegant-oscillator/assets/s01.json | head -80
    
    $$H_{EMA}(z)=\frac{\lambda}{1-(1-\lambda)z^{-1}},\qquad h_n=\lambda(1-\lambda)^n\quad(n\ge0).$$
    
    The book's impulse input has amplitude $1/\lambda$, so its displayed output sequence is $1,(1-\lambda),(1-\lambda)^2,\ldots$. Under an indefinitely rising unit-per-bar input, its static lag is $L=(1-\lambda)/\lambda$, equivalently $\lambda=1/(L+1)$; matching an N-bar SMA's static lag gives book equation 2-3, $\lambda=2/(N+1)$. These are EMA background relationships, not Universal Oscillator parameters.
    
    An exact inverse of the synthetic recursion, if applied to observed prices, would be
    
    $$r_t=\frac{p_t-0.996p_{t-1}}{0.004}.$$
    
    The author deliberately approximates 0.996 by 1 and discards a scale factor, yielding
    
    $$p_t\approx\text{WhiteSpectrum}_t+p_{t-1},\qquad \Delta p_t=p_t-p_{t-1}\approx\text{WhiteSpectrum}_t.$$
    
    The exact EMA inverse is **not** implemented. Neither 0.004 nor 0.996 is an oscillator configuration parameter.
    
    A one-bar difference has transfer response $1-z^{-1}$ and gain 2 at Nyquist. The article avoids that high-frequency amplification by averaging two adjacent differences:
    
    $$w_t=\frac{(p_t-p_{t-1})+(p_{t-1}-p_{t-2})}{2}=\frac{p_t-p_{t-2}}{2}.$$
    
    This three-tap finite impulse response filter uses coefficients $(1/2,0,-1/2)$. The zero middle coefficient does not change the two-bar historical requirement. Its transfer function and frequency response, with $\omega=2\pi f$, are
    
    $$H_W(z)=\frac{1-z^{-2}}2,\qquad H_W(e^{i\omega})=i e^{-i\omega}\sin\omega,$$
    
    $$|H_W(e^{i\omega})|=|\sin\omega|,\qquad 0\le f\le0.5\ \text{cycles/bar}.$$
    
    It has zero transmission at DC ($f=0$), unit gain at a four-bar cycle ($f=0.25$), zero transmission at Nyquist ($f=0.5$), and never amplifies a sinusoid above unit gain. Near DC, $|\sin\omega|\approx\omega$, giving approximately 6 dB/octave amplitude equalization. This is exact mathematics for the FIR filter; interpreting its result as “white noise” relies on the approximate input-spectrum model.
    
    The equivalent pair of stages is a first difference followed by a two-element average. Preserve the direct `(price-price_two_bars_ago)/2` arithmetic in ports so rounding follows the master.
    
    ## SuperSmoother: complete coefficient and recurrence equations
    
    Let $B$ be the configured BandEdge period in bars. The full-precision implementation of book equation 3-3 and the article is
    
    $$
    \begin{aligned}
    \beta&=\frac{\sqrt2\pi}{B},&a&=e^{-\beta},\\
    c_2&=2a\cos\beta,&c_3&=-a^2,\\
    c_1&=1-c_2-c_3,\\
    f_t&=\frac{c_1(w_t+w_{t-1})}{2}+c_2f_{t-1}+c_3f_{t-2}.
    \end{aligned}
    $$
    
    The article names a, c2 as `a1`, `b1`/`c2`. Its printed exponential uses 1.414 and 3.14159, while its cosine uses degrees `1.414*180/BandEdge`. Replace the constants with sqrt(2) and pi and use radians for the cosine. Both use exactly the same radian angle beta in the master. Keep c3 negative and **add** its historical contribution.
    
    The filter originates from a modified digital Butterworth approximation. Two damped rotating poles describe recursive memory; the input average supplies a zero at Nyquist at the cost of half a bar of delay. Its transfer response is
    
    $$H_{SS}(z)=\frac{\frac{c_1}{2}(1+z^{-1})}{1-c_2z^{-1}-c_3z^{-2}},$$
    
    with poles $ae^{\pm i\beta}$. For finite ordinary B values these poles have magnitude $a<1$. The DC gain is 1 in exact arithmetic. “Band edge” is the source's critical-period setting; it does not define a hard rectangular cutoff. Shorter-period components are attenuated gradually, and the digital approximation need not have exactly -3 dB at the configured period for every B.
    
    The extra average of $w_t+w_{t-1}$ is required even though w itself already averages two differences. Omitting it changes the filter. Before AGC, the complete linear response is
    
    $$H_{linear}(z)=\frac{c_1(1-z^{-1})(1+z^{-1})^2}{4(1-c_2z^{-1}-c_3z^{-2})}.$$
    
    It has a single DC zero and a double Nyquist zero. Unlike two-pole Roofing with its double DC zero, a continuing linear price ramp produces a sustained momentum input rather than fading to zero. AGC makes the complete indicator nonlinear and state dependent, so $H_{linear}$ is not a transfer function of the normalized output.
    
    ## Peak-envelope normalization: complete equations and derivation
    
    Let $d=0.991$ and $\varepsilon_0=10^{-7}$. The seed is fixed and is used **once**. With the startup conditions below,
    
    $$P_1=\varepsilon_0,\qquad P_t=\max(dP_{t-1},|f_t|)\quad(t\ge2).$$
    
    Initialize $U_0=0$ and apply the exact article conditional
    
    $$U_t=\begin{cases}f_t/P_t,&P_t\ne0,\\U_{t-1},&P_t=0.\end{cases}$$
    
    Compare today's magnitude against the **decayed** prior peak, not the undecayed prior peak. The recurrence is a peak detector with fast attack and slow discharge, analogous to an audio AGC circuit. The peak immediately resets when a new magnitude exceeds the decayed envelope. Otherwise it retains fading memory. It is neither a rolling maximum nor RMS normalization.
    
    Because $P_t\ge|f_t|$, the normal finite-arithmetic ratio is within [-1,1]. New envelope peaks may produce repeated +1 or -1 values. No extra clipping, percentage scaling, quotient transform, output smoother, or fixed-period maximum is applied. The plotted zero line is a reference level rather than another computed output.
    
    Between resets, $P_{t+n}=d^nP_t$ and the half-life is
    
    $$n_{1/2}=\frac{\ln(1/2)}{\ln(0.991)}\approx76.6693\ \text{accepted bars}.$$
    
    Chapter 5 uses K for this decay (there is no quotient K in this oscillator). Its complete design argument uses the half-cycle decay factor $G(T)=d^{T/2}$. For periods 10 and 48 bars,
    
    $$R=\frac{d^{24}}{d^5}=d^{19},\qquad -1.5=20\log_{10}R,$$
    
    $$R=10^{-1.5/20}=10^{-0.075}\approx0.841395,\qquad d=10^{-1.5/(20\cdot19)}\approx0.990952029793611.$$
    
    The provided book prints `10^(-0.75)` at the intermediate step; -1.5/20 equals -0.075, and its approximate 0.841 ratio agrees with the corrected exponent. The author explicitly selects **0.991** for his algorithms. Keep that setting rather than substituting 0.990952... or retuning it to BandEdge. The source calls the envelope factor “Gain”; the actual multiplier applied to the signal is $1/P_t$, which varies with reset timing and signal shape.
    
    Similarly, keep the initial peak of **1e-7**. It is an algorithmic initialization choice, not a truncated mathematical constant. It is not a repeated epsilon floor. Tiny signals initially normalize against the decaying seed, so arbitrary price-scale invariance is not exact before the signal sets the envelope. After the envelope becomes signal dominated, positive scaling of price variations cancels approximately in numerator and denominator. A constant input gives zero output while the seed decays.
    
    ## Configuration, public interface, and valid ranges
    
    | Setting | Shortcut | Default | Valid values | Meaning |
    | --- | --- | ---: | --- | --- |
    | `band_edge` | `BE` | 20.0 | Finite real $B\ge2$ | SuperSmoother coefficient period in accepted bars. Fractional values supported. |
    | Fixed peak decay | — | 0.991 | Fixed source value | Fast-attack/slow-decay envelope. |
    | Fixed initial peak | — | 1e-7 | Fixed source value | One-time first-bar seed. |
    
    Only `band_edge` is a constructor parameter. The article does not prescribe a strict parameter range; TradeStation rejects values at or below zero, AmiBroker's user interface uses 2–100, and the article itself discusses values 150–200. This master requires at least 2 bars to respect the sampling limit and accepts fractional periods. It imposes no arbitrary 100-bar upper cap. Extremely large finite periods can reach binary64 coefficient-resolution limits; such settings have little practical meaning.
    
    Default 20 is the article's short-term example, 50 its trend example, and 150–200 its suggested longer trend range. A smaller B admits more high-frequency activity; a larger B smooths more strongly and increases phase delay. There is no lookback window of size B, and B does not determine startup length.
    
    `update(price)` accepts finite positive, zero, or negative raw prices and returns one float. Infinity raises `ValueError` before any state change. A NaN input returns NaN without changing any state. `band_edge` is read-only; create a new object for a different coefficient setting. `reset()` clears all histories and restarts the source initialization. `warmup_bars` is 3; `is_primed` becomes true on accepted finite bar 4.
    
    ## Exact startup and missing-input contract
    
    The article explicitly overrides the first three filtered values. With zero historical filter states the overrides simplify to
    
    $$f_1=0,\quad f_2=c_2f_1=0,\quad f_3=c_2f_2+c_3f_1=0.$$
    
    Store the first two real raw prices with $w_1=w_2=0$. On bar 3 compute $w_3=(p_3-p_1)/2$ and retain it, even though $f_3$ is forced to zero. Initialize $P_1=10^{-7}$; decay it on bars 2 and 3. These bars have internal $U=0$ and are returned as **NaN** to indicate startup. The original platform plots these zeros; masking them is the master's explicit API availability convention.
    
    On bar 4, calculate
    
    $$w_4=(p_4-p_2)/2,\qquad f_4=c_1(w_4+w_3)/2,$$
    
    $$P_4=\max(0.991^3\cdot10^{-7},|f_4|),\qquad U_4=f_4/P_4.$$
    
    Bar 4 is the first visible output for every B. This matches the article's explicit filter override order and eliminates the need for unknown raw price prehistory: old white-noise values on the first two bars do not affect later calculations because those filter outputs are overridden. Starting the ordinary filter on bar 3, forgetting to save w3, seeding the peak anew on bar 2, or waiting B bars would create different outputs.
    
    For the shared closes at default B=20, the first five visible outputs are approximately `1, 1, 0.901016533908932, 0.387820052439119, -0.672900416889213`. The first value is bar 4, not bar 5.
    
    A NaN call is an omitted observation: no count increment, raw-price shift, white-history shift, filter update, output-state update, or peak decay. The next finite input follows the previous finite input. Consequently coefficients operate on accepted observations rather than elapsed calendar time. Infinity is rejected before mutations. Priming means availability, not that a long-period recursive transient has settled.
    
    Compute white noise, filtered value or startup override, decayed/reset peak, normalized output, then commit histories and increment the count. All old histories must be read before shifting. Scalar work and storage are O(1): two raw prices, one previous white value, two filtered values, peak, previous normalized output, and count.
    
    ## Calculation flow
    
    ```mermaid
    flowchart TD
        A[Receive scalar raw price] --> B{NaN?}
        B -- Yes --> N[Return NaN and preserve every state]
        B -- No --> C{Finite?}
        C -- No --> E[Raise ValueError before state changes]
        C -- Yes --> D{Two real prior prices?}
        D -- No --> Z[Set current white value to zero]
        D -- Yes --> W[Compute half the two-bar price difference]
        Z --> T{Accepted bar at most 3?}
        W --> T
        T -- Yes --> F0[Force current filtered value to zero]
        T -- No --> F[Apply SuperSmoother using current and previous white]
        F0 --> S{First accepted bar?}
        F --> S
        S -- Yes --> P0[Seed peak once to 1e-7]
        S -- No --> P[Decay previous peak by 0.991]
        P0 --> M[Reset peak if current magnitude exceeds it]
        P --> M
        M --> V{Peak nonzero?}
        V -- Yes --> U[Divide filtered value by peak]
        V -- No --> H[Retain previous normalized output]
        U --> K[Commit raw white filter peak output histories and count]
        H --> K
        K --> Q{Count at least 4?}
        Q -- No --> NN[Return NaN while retaining calculated state]
        Q -- Yes --> O[Return oscillator]
    ```
    
    ## Interpretation and limits of source claims
    
    The normalized output is momentum-like. Positive values mean the smoothed whitened difference is positive; negative values mean it is negative. Larger B lets slower variations dominate. A rising linear price ramp has $w_t$ equal to its slope, SuperSmoother output tending to that slope, and normalized output tending toward +1 for a positive slope or -1 for a negative slope.
    
    The whitening FIR removes DC, has an approximate differentiating phase lead relative to a low-frequency price cycle, and suppresses Nyquist. SuperSmoother still has frequency-dependent phase delay. These effects can align oscillator turning points closely with price swings in selected data, but do not give a universal zero-delay or predictive filter. AGC is memory dependent and changes waveform shape; it does not preserve an exact linear spectrum.
    
    A price step of size A produces two whitening pulses of amplitude A/2, followed by zero. Smoothing these pulses creates a transient response, and normalization can make that response prominent. The article's observed reduced gap ringing is a qualitative comparison; the implementation neither deletes gaps nor guarantees absence of ringing. No gap detector, reset-on-session-opening rule, trading position, alert, or crossover event is part of the scalar master output.
    
    The synthetic EMA and random generator illustrate a model. Similar-looking charts and profitable trading on one synthetic example are not mathematical proofs of predictability or optimality. Source statements about an “optimum” oscillator and “zero lag” are preserved below so later agents can distinguish the author's motivation from the exact implementable recurrence.
    
    ## Precision and reference-data contract
    
    Numeric calculation uses scalar binary64 and standard-library `math`. Use full-precision sqrt(2) and pi; do not round coefficients or recursive state. Preserve subtraction and recurrence operation order when practical. A port may produce small differences from math-library implementations or fused arithmetic; compare finite fixture values with a suitable relative/absolute tolerance, such as $10^{-11}$ for these dimensionless examples. Compare NaN masks and array lengths exactly.
    
    The required full-precision constants cannot simultaneously reproduce every decimal of code evaluated with literal 1.414 and 3.14159. The independent test oracle extracts the original article expressions and replaces these constants precisely. It separately verifies source startup, seed, decay order, and synthetic inputs rather than trusting generated fixtures alone. Across all 12 cases on the shared closes, the largest absolute difference between master and precise source expressions is `4.44089209850063e-16`. At the default BandEdge=20, precise versus literal truncated-source output differs by up to `0.000238041045997561`.
    
    Only fixture serialization rounds, to **15 significant decimal digits** with `.15g`. Integral outputs are written with a decimal suffix, for example `1.0`, so Rust and Zig can use f64 literals. All expected arrays contain 252 values with three leading NaNs. The copied original input-close/high/low/open arrays remain unchanged.
    
    The master embeds all 252 INPUT_CLOSE values inside `__main__`. Generation checks that these exactly match `test_testdata.py`, writes Python expected lists, rereads and verifies their decimal precision and length, then copies the saved decimals to the other languages. No port independently computes the reference. Generated-section markers allow repeat generation without duplicating arrays or changing input data.
    
    From this folder:
    
    ```bash
    python3 universal-oscillator.py
    python3 test_universal_oscillator.py
    # Regenerate all confirmed reference cases:
    1:# Universal Oscillator: research prototype master reference
    7:## Article and book investigation
    15:## Principles, physical analogies, and the market model
    29:## From the EMA synthesizer to approximate whitening
    71:## SuperSmoother: complete coefficient and recurrence equations
    98:## Peak-envelope normalization: complete equations and derivation
    126:## Configuration, public interface, and valid ranges
    140:## Exact startup and missing-input contract
    162:## Calculation flow
    193:## Interpretation and limits of source claims
    203:## Precision and reference-data contract
    218:# Regenerate all confirmed reference cases:
    224:## Confirmed reference parameter cases
    255:## References and BibTeX
    329:## Original article: complete relevant theory and listings
    339:## Here's What I Did To Make It Useful
    347:## The Market Model
    373:## Introducing The Universal Oscillator
    420:## It's Also A Trend Indicator
    432:## It Even Works On Intraday Data
    440:## To Sum It Up
    444:## EasyLanguage Code To Create Synthetic Prices
    470:## EasyLanguage Code For Universal Oscillator
    516:## Further Reading
    524:## Original book: EMA background
    574:## Original book: SuperSmoother theory and equation 3-3
    640:## SuperSmoother Filter Applications
    653:## Original book: complete AGC derivation
    688:## Original book: power-spectrum exponent and differentiation
    706:## Original book: spectral dilation motivation
    714:## Related book indicator: Even Better Sinewave
    724:## Even Better Sinewave Description
    780:## Source investigation and Traders' Tips comparison
    782:### Book search
    793:### Article authority and initialization
    811:### Supplied Traders' Tips differences
    827:### Precision and theory cautions
    1992-mesa-and-trading-market-cycles
    2001-rocket-science-for-traders
    2004-cybernetic-analysis-for-stocks-and-futures
    2013-cycle-analytics-for-traders
    indicators.md
    prepared-for-conversion
    rocket-science-made-easy
    tasc
    validation-guide.md
    {
        "include":"../../../shared/data/ant-settings.json",
        "description":"ANT one-minute closes · Elegant Oscillator · dimensionless",
        "layout":{"linearView":"line","interpolation":"linear","timeTicksFormat":"%H:%M","pricePaneHeight":255,"indicatorPaneHeight":260,"volumeInPricePane":false},
        "indicators":[
            {"identifier":"elegantOscillator","params":{"bandEdge":10},"outputs":{"0":{"group":"elosc","mnemonic":"P = 10","color":"#ffb74d","width":1.8,"dash":"5,2"}}},
            {"identifier":"elegantOscillator","params":{"bandEdge":20},"outputs":{"0":{"group":"elosc","mnemonic":"P = 20","color":"#81e6c0","width":2.2,"horizontals":[{"value":0,"color":"#9ba8b7"}]}}},
            {"identifier":"elegantOscillator","params":{"bandEdge":30},"outputs":{"0":{"group":"elosc","mnemonic":"P = 30","color":"#b3a5ff","width":1.9,"dash":"10,3"}}}
        ]
    }
    ✓ • 0ms

## Activity

    $ sed -n '109,202p;219,328p' readme/indicators/john-ehlers/universal-oscillator/description.md
    
    Because $P_t\ge|f_t|$, the normal finite-arithmetic ratio is within [-1,1]. New envelope peaks may produce repeated +1 or -1 values. No extra clipping, percentage scaling, quotient transform, output smoother, or fixed-period maximum is applied. The plotted zero line is a reference level rather than another computed output.
    
    Between resets, $P_{t+n}=d^nP_t$ and the half-life is
    
    $$n_{1/2}=\frac{\ln(1/2)}{\ln(0.991)}\approx76.6693\ \text{accepted bars}.$$
    
    Chapter 5 uses K for this decay (there is no quotient K in this oscillator). Its complete design argument uses the half-cycle decay factor $G(T)=d^{T/2}$. For periods 10 and 48 bars,
    
    $$R=\frac{d^{24}}{d^5}=d^{19},\qquad -1.5=20\log_{10}R,$$
    
    $$R=10^{-1.5/20}=10^{-0.075}\approx0.841395,\qquad d=10^{-1.5/(20\cdot19)}\approx0.990952029793611.$$
    
    The provided book prints `10^(-0.75)` at the intermediate step; -1.5/20 equals -0.075, and its approximate 0.841 ratio agrees with the corrected exponent. The author explicitly selects **0.991** for his algorithms. Keep that setting rather than substituting 0.990952... or retuning it to BandEdge. The source calls the envelope factor “Gain”; the actual multiplier applied to the signal is $1/P_t$, which varies with reset timing and signal shape.
    
    Similarly, keep the initial peak of **1e-7**. It is an algorithmic initialization choice, not a truncated mathematical constant. It is not a repeated epsilon floor. Tiny signals initially normalize against the decaying seed, so arbitrary price-scale invariance is not exact before the signal sets the envelope. After the envelope becomes signal dominated, positive scaling of price variations cancels approximately in numerator and denominator. A constant input gives zero output while the seed decays.
    
    ## Configuration, public interface, and valid ranges
    
    | Setting | Shortcut | Default | Valid values | Meaning |
    | --- | --- | ---: | --- | --- |
    | `band_edge` | `BE` | 20.0 | Finite real $B\ge2$ | SuperSmoother coefficient period in accepted bars. Fractional values supported. |
    | Fixed peak decay | — | 0.991 | Fixed source value | Fast-attack/slow-decay envelope. |
    | Fixed initial peak | — | 1e-7 | Fixed source value | One-time first-bar seed. |
    
    Only `band_edge` is a constructor parameter. The article does not prescribe a strict parameter range; TradeStation rejects values at or below zero, AmiBroker's user interface uses 2–100, and the article itself discusses values 150–200. This master requires at least 2 bars to respect the sampling limit and accepts fractional periods. It imposes no arbitrary 100-bar upper cap. Extremely large finite periods can reach binary64 coefficient-resolution limits; such settings have little practical meaning.
    
    Default 20 is the article's short-term example, 50 its trend example, and 150–200 its suggested longer trend range. A smaller B admits more high-frequency activity; a larger B smooths more strongly and increases phase delay. There is no lookback window of size B, and B does not determine startup length.
    
    `update(price)` accepts finite positive, zero, or negative raw prices and returns one float. Infinity raises `ValueError` before any state change. A NaN input returns NaN without changing any state. `band_edge` is read-only; create a new object for a different coefficient setting. `reset()` clears all histories and restarts the source initialization. `warmup_bars` is 3; `is_primed` becomes true on accepted finite bar 4.
    
    ## Exact startup and missing-input contract
    
    The article explicitly overrides the first three filtered values. With zero historical filter states the overrides simplify to
    
    $$f_1=0,\quad f_2=c_2f_1=0,\quad f_3=c_2f_2+c_3f_1=0.$$
    
    Store the first two real raw prices with $w_1=w_2=0$. On bar 3 compute $w_3=(p_3-p_1)/2$ and retain it, even though $f_3$ is forced to zero. Initialize $P_1=10^{-7}$; decay it on bars 2 and 3. These bars have internal $U=0$ and are returned as **NaN** to indicate startup. The original platform plots these zeros; masking them is the master's explicit API availability convention.
    
    On bar 4, calculate
    
    $$w_4=(p_4-p_2)/2,\qquad f_4=c_1(w_4+w_3)/2,$$
    
    $$P_4=\max(0.991^3\cdot10^{-7},|f_4|),\qquad U_4=f_4/P_4.$$
    
    Bar 4 is the first visible output for every B. This matches the article's explicit filter override order and eliminates the need for unknown raw price prehistory: old white-noise values on the first two bars do not affect later calculations because those filter outputs are overridden. Starting the ordinary filter on bar 3, forgetting to save w3, seeding the peak anew on bar 2, or waiting B bars would create different outputs.
    
    For the shared closes at default B=20, the first five visible outputs are approximately `1, 1, 0.901016533908932, 0.387820052439119, -0.672900416889213`. The first value is bar 4, not bar 5.
    
    A NaN call is an omitted observation: no count increment, raw-price shift, white-history shift, filter update, output-state update, or peak decay. The next finite input follows the previous finite input. Consequently coefficients operate on accepted observations rather than elapsed calendar time. Infinity is rejected before mutations. Priming means availability, not that a long-period recursive transient has settled.
    
    Compute white noise, filtered value or startup override, decayed/reset peak, normalized output, then commit histories and increment the count. All old histories must be read before shifting. Scalar work and storage are O(1): two raw prices, one previous white value, two filtered values, peak, previous normalized output, and count.
    
    ## Calculation flow
    
    ```mermaid
    flowchart TD
        A[Receive scalar raw price] --> B{NaN?}
        B -- Yes --> N[Return NaN and preserve every state]
        B -- No --> C{Finite?}
        C -- No --> E[Raise ValueError before state changes]
        C -- Yes --> D{Two real prior prices?}
        D -- No --> Z[Set current white value to zero]
        D -- Yes --> W[Compute half the two-bar price difference]
        Z --> T{Accepted bar at most 3?}
        W --> T
        T -- Yes --> F0[Force current filtered value to zero]
        T -- No --> F[Apply SuperSmoother using current and previous white]
        F0 --> S{First accepted bar?}
        F --> S
        S -- Yes --> P0[Seed peak once to 1e-7]
        S -- No --> P[Decay previous peak by 0.991]
        P0 --> M[Reset peak if current magnitude exceeds it]
        P --> M
        M --> V{Peak nonzero?}
        V -- Yes --> U[Divide filtered value by peak]
        V -- No --> H[Retain previous normalized output]
        U --> K[Commit raw white filter peak output histories and count]
        H --> K
        K --> Q{Count at least 4?}
        Q -- No --> NN[Return NaN while retaining calculated state]
        Q -- Yes --> O[Return oscillator]
    ```
    
    ## Interpretation and limits of source claims
    
    The normalized output is momentum-like. Positive values mean the smoothed whitened difference is positive; negative values mean it is negative. Larger B lets slower variations dominate. A rising linear price ramp has $w_t$ equal to its slope, SuperSmoother output tending to that slope, and normalized output tending toward +1 for a positive slope or -1 for a negative slope.
    
    The whitening FIR removes DC, has an approximate differentiating phase lead relative to a low-frequency price cycle, and suppresses Nyquist. SuperSmoother still has frequency-dependent phase delay. These effects can align oscillator turning points closely with price swings in selected data, but do not give a universal zero-delay or predictive filter. AGC is memory dependent and changes waveform shape; it does not preserve an exact linear spectrum.
    
    A price step of size A produces two whitening pulses of amplitude A/2, followed by zero. Smoothing these pulses creates a transient response, and normalization can make that response prominent. The article's observed reduced gap ringing is a qualitative comparison; the implementation neither deletes gaps nor guarantees absence of ringing. No gap detector, reset-on-session-opening rule, trading position, alert, or crossover event is part of the scalar master output.
    
    The synthetic EMA and random generator illustrate a model. Similar-looking charts and profitable trading on one synthetic example are not mathematical proofs of predictability or optimality. Source statements about an “optimum” oscillator and “zero lag” are preserved below so later agents can distinguish the author's motivation from the exact implementable recurrence.
    
    python3 universal-oscillator.py --generate-reference-data
    ```
    
    The numeric class is above the fixture-tooling boundary. File parsing and formatting helpers below it are optional conversion utilities. All use the standard Python library.
    
    ## Confirmed reference parameter cases
    
    The following **12 cases** were confirmed by the user on 2026-10-20. Each uses fixed decay 0.991 and one-time peak seed 1e-7. The limit is 64 cases.
    
    | Array suffix | Parameters | What it tests |
    | --- | --- | --- |
    | `BE2` | `band_edge=2` | Minimum supported band edge: two-bar sampling limit and short-period coefficients. |
    | `BE4` | `band_edge=4` | Band edge at the whitening filter maximum-gain four-bar period. |
    | `BE5` | `band_edge=5` | Very short smoothing: sensitivity to rapid price changes. |
    | `BE10` | `band_edge=10` | Book SuperSmoother recommendation: short-cycle smoothing with article whitening. |
    | `BE20` | `band_edge=20` | Article default: short-term universal oscillator. |
    | `BE20_5` | `band_edge=20.5` | Fractional band edge: real-valued coefficient calculation without integer truncation. |
    | `BE30` | `band_edge=30` | Intermediate smoothing between the default and trend example. |
    | `BE50` | `band_edge=50` | Article trend illustration: suppress cycles shorter than fifty bars. |
    | `BE100` | `band_edge=100` | Long smoothing: persistent recursive memory and reduced short-term variation. |
    | `BE150` | `band_edge=150` | Lower endpoint of the article suggested trend-identification range. |
    | `BE200` | `band_edge=200` | Upper endpoint of the article suggested trend-identification range. |
    | `BE252` | `band_edge=252` | Full-record-length band edge: long transient while output remains available from bar four. |
    
    BandEdge uses shortcut `BE`; decimal points become underscores, e.g. `BE20_5` for 20.5. Python names start `EXPECTED_`, for example `EXPECTED_BE20`. Go, TypeScript, and Zig use `expectedBE20`; Rust uses `expected_be20`.
    
    | Language | File | Expected declaration | NaN |
    | --- | --- | --- | --- |
    | Python | `test_testdata.py` | List assignment | `math.nan` |
    | Go | `testdata_test.go` | `package universaloscillator`; `var expectedBE20 = []float64{...}` | `math.NaN()` |
    | TypeScript | `testdata.ts` | `export const expectedBE20: number[] = [...]` | `NaN` |
    | Rust | `testdata.rs` | `pub fn expected_be20() -> Vec<f64> { vec![...] }` | `f64::NAN` |
    | Zig | `testdata.zig` | `pub fn expectedBE20() [252]f64 { return .{...}; }` | `nan` |
    
    Every array is preceded by two comments: its “What it tests” text and the parameter name/value. Rust copied inputs remain within their existing `#[cfg(test)] pub mod testdata`; expected functions are at file scope. Zig retains `const math = @import("std").math;` and `const nan = math.nan(f64);`. Go imports `math`.
    
    ## References and BibTeX
    
    - John F. Ehlers, “Whiter Is Brighter,” *Technical Analysis of STOCKS & COMMODITIES*, 33(1), January 2015, pp. 17–22. [Local article](../../tasc/2015-01-whiter-is-brighter/content.md), [published article](https://technical.traders.com/archive/article.asp?file=%5CV33%5CC01%5C908EHLE.pdf).
    - [Traders' Tips, January 2015](https://www.traders.com/Documentation/FEEDbk_docs/2015/01/TradersTips.html), [local collection](../../tasc/2015-01-whiter-is-brighter/tips/tips.md). Numeric comparisons of the supplied files are reproduced below.
    - John F. Ehlers, *Cycle Analytics for Traders: Advanced Technical Trading Concepts*, Wiley, 2013. [Contents](../../2013-cycle-analytics-for-traders/toc.md), [chapter 2](../../2013-cycle-analytics-for-traders/ch2.md), [chapter 3](../../2013-cycle-analytics-for-traders/ch3.md), [chapter 5](../../2013-cycle-analytics-for-traders/ch5.md), [chapter 6](../../2013-cycle-analytics-for-traders/ch6.md), [chapter 7](../../2013-cycle-analytics-for-traders/ch7.md), [chapter 12](../../2013-cycle-analytics-for-traders/ch12.md).
    - [Implementation investigation](../../tasc/2015-01-whiter-is-brighter/implementation-comparison.md), project source audit dated 2026-10-20, reproduced below.
    
    The article's further reading is retained with the original text. Those works were not used as independent numeric oracles; their records below identify the works cited by the article.
    
    ```bibtex
    @article{ehlers2015whiter,
      author    = {Ehlers, John F.},
      title     = {Whiter Is Brighter},
      journal   = {Technical Analysis of STOCKS \& COMMODITIES},
      volume    = {33},
      number    = {1},
      pages     = {17--22},
      year      = {2015},
      month     = jan,
      publisher = {Technical Analysis, Inc.},
      url       = {https://technical.traders.com/archive/article.asp?file=%5CV33%5CC01%5C908EHLE.pdf}
    }
    @misc{traderstips2015january,
      author       = {{Technical Analysis of STOCKS \& COMMODITIES}},
      title        = {Traders' Tips: Whiter Is Brighter},
      year         = {2015},
      month        = jan,
      howpublished = {Online},
      url          = {https://www.traders.com/Documentation/FEEDbk_docs/2015/01/TradersTips.html}
    }
    @book{ehlers2013cycle,
      author    = {Ehlers, John F.},
      title     = {Cycle Analytics for Traders: Advanced Technical Trading Concepts},
      publisher = {Wiley},
      year      = {2013},
      series    = {Wiley Trading},
      isbn      = {9781118728604},
      note      = {Chapters 2, 3, 5, 6, 7, and 12; no Universal Oscillator listing}
    }
    @article{ehlers2014quotient,
      author  = {Ehlers, John F.},
      title   = {The Quotient Transform},
      journal = {Technical Analysis of STOCKS \& COMMODITIES},
      volume  = {32},
      number  = {8},
      year    = {2014},
      month   = aug,
      note    = {Further reading cited by the 2015 article}
    }
    @article{ehlersway2010fractal,
      author  = {Ehlers, John F. and Way, Ric},
      title   = {Fractal Dimension As A Market Mode Sensor},
      journal = {Technical Analysis of STOCKS \& COMMODITIES},
      volume  = {28},
      year    = {2010},
      month   = jun,
      note    = {Further reading cited by the 2015 article}
    }
    @book{mandelbrothudson2004markets,
      author    = {Mandelbrot, Benoit and Hudson, Richard},
      title     = {The (Mis)behavior of Markets},
      publisher = {Basic Books},
      year      = {2004},
      note      = {Further reading cited by the 2015 article}
    }
    @book{morris2013trend,
      author    = {Morris, Gregory},
      title     = {Investing With The Trend},
      publisher = {Wiley},
      year      = {2013},
      note      = {Year and title as cited by the supplied 2015 article}
    }
    ```
    
    ✓ • 0ms

## Activity

    $ sed -n '160,201p;219,241p;329,443p' readme/indicators/john-ehlers/universal-oscillator/description.md
    Compute white noise, filtered value or startup override, decayed/reset peak, normalized output, then commit histories and increment the count. All old histories must be read before shifting. Scalar work and storage are O(1): two raw prices, one previous white value, two filtered values, peak, previous normalized output, and count.
    
    ## Calculation flow
    
    ```mermaid
    flowchart TD
        A[Receive scalar raw price] --> B{NaN?}
        B -- Yes --> N[Return NaN and preserve every state]
        B -- No --> C{Finite?}
        C -- No --> E[Raise ValueError before state changes]
        C -- Yes --> D{Two real prior prices?}
        D -- No --> Z[Set current white value to zero]
        D -- Yes --> W[Compute half the two-bar price difference]
        Z --> T{Accepted bar at most 3?}
        W --> T
        T -- Yes --> F0[Force current filtered value to zero]
        T -- No --> F[Apply SuperSmoother using current and previous white]
        F0 --> S{First accepted bar?}
        F --> S
        S -- Yes --> P0[Seed peak once to 1e-7]
        S -- No --> P[Decay previous peak by 0.991]
        P0 --> M[Reset peak if current magnitude exceeds it]
        P --> M
        M --> V{Peak nonzero?}
        V -- Yes --> U[Divide filtered value by peak]
        V -- No --> H[Retain previous normalized output]
        U --> K[Commit raw white filter peak output histories and count]
        H --> K
        K --> Q{Count at least 4?}
        Q -- No --> NN[Return NaN while retaining calculated state]
        Q -- Yes --> O[Return oscillator]
    ```
    
    ## Interpretation and limits of source claims
    
    The normalized output is momentum-like. Positive values mean the smoothed whitened difference is positive; negative values mean it is negative. Larger B lets slower variations dominate. A rising linear price ramp has $w_t$ equal to its slope, SuperSmoother output tending to that slope, and normalized output tending toward +1 for a positive slope or -1 for a negative slope.
    
    The whitening FIR removes DC, has an approximate differentiating phase lead relative to a low-frequency price cycle, and suppresses Nyquist. SuperSmoother still has frequency-dependent phase delay. These effects can align oscillator turning points closely with price swings in selected data, but do not give a universal zero-delay or predictive filter. AGC is memory dependent and changes waveform shape; it does not preserve an exact linear spectrum.
    
    A price step of size A produces two whitening pulses of amplitude A/2, followed by zero. Smoothing these pulses creates a transient response, and normalization can make that response prominent. The article's observed reduced gap ringing is a qualitative comparison; the implementation neither deletes gaps nor guarantees absence of ringing. No gap detector, reset-on-session-opening rule, trading position, alert, or crossover event is part of the scalar master output.
    
    The synthetic EMA and random generator illustrate a model. Similar-looking charts and profitable trading on one synthetic example are not mathematical proofs of predictability or optimality. Source statements about an “optimum” oscillator and “zero lag” are preserved below so later agents can distinguish the author's motivation from the exact implementable recurrence.
    python3 universal-oscillator.py --generate-reference-data
    ```
    
    The numeric class is above the fixture-tooling boundary. File parsing and formatting helpers below it are optional conversion utilities. All use the standard Python library.
    
    ## Confirmed reference parameter cases
    
    The following **12 cases** were confirmed by the user on 2026-10-20. Each uses fixed decay 0.991 and one-time peak seed 1e-7. The limit is 64 cases.
    
    | Array suffix | Parameters | What it tests |
    | --- | --- | --- |
    | `BE2` | `band_edge=2` | Minimum supported band edge: two-bar sampling limit and short-period coefficients. |
    | `BE4` | `band_edge=4` | Band edge at the whitening filter maximum-gain four-bar period. |
    | `BE5` | `band_edge=5` | Very short smoothing: sensitivity to rapid price changes. |
    | `BE10` | `band_edge=10` | Book SuperSmoother recommendation: short-cycle smoothing with article whitening. |
    | `BE20` | `band_edge=20` | Article default: short-term universal oscillator. |
    | `BE20_5` | `band_edge=20.5` | Fractional band edge: real-valued coefficient calculation without integer truncation. |
    | `BE30` | `band_edge=30` | Intermediate smoothing between the default and trend example. |
    | `BE50` | `band_edge=50` | Article trend illustration: suppress cycles shorter than fifty bars. |
    | `BE100` | `band_edge=100` | Long smoothing: persistent recursive memory and reduced short-term variation. |
    | `BE150` | `band_edge=150` | Lower endpoint of the article suggested trend-identification range. |
    | `BE200` | `band_edge=200` | Upper endpoint of the article suggested trend-identification range. |
    | `BE252` | `band_edge=252` | Full-record-length band edge: long transient while output remains available from bar four. |
    ## Original article: complete relevant theory and listings
    
    The following source text preserves the article's full mathematical argument, examples, and both EasyLanguage listings. Printed constants and qualitative claims remain as supplied for audit. Figure image links are omitted; captions remain. Use the precise equations and explicit API startup contract above for conversion.
    
    **by John F. Ehlers**
    
    White noise, pink noise---does it make a difference? It sure does, and here is how you can use noise theory to create an indicator with zero lag that works both as a countertrend oscillator and as a trend identifier.
    
    Noise spectra are often described by color. Just like white light, white noise contains all frequency components having equal power. When I surveyed analysts' description of market data, it led me to the conclusion that they describe it as pink noise. Pink noise is noise with memory, and I use this noise-with-memory concept to derive a market data synthesizer.
    
    ## Here's What I Did To Make It Useful
    
    I turned the data synthesizer inside out to derive a white spectrum from the observed data. While simple, it is profound, because whitening the data negates the phenomenon I have called spectral dilation. Just because the derived white noise spectrum has uniform amplitude at all frequencies, it does not preclude the waveform from containing information. I then show how to extract the information in the waveform using a SuperSmoother filter. Since the derived waveform has a uniform power density at all frequencies, a range of optimum indicators can be created. These optimum indicators can be used on intraday data, in short-term trading strategies, and in longer-term trend followers.
    
    It is important to note that the optimum indicators are created by carefully examining the parameters in the frequency domain. I only examine time waveforms of the indicators after the indicators have been created.
    
    While not precise, the market model has an elegance of simplicity, only leading to the optimum indicators. I hope you find the journey through the derivations to be as fascinating as it was to me. To quote Albert Einstein, "The joy of looking and comprehending is nature's most beautiful gift."
    
    ## The Market Model
    
    Early in my career, my model of the market was formed from linear system theory. The model was one of a deterministic waveform with additive white noise. The technical analysis problem using this model was simple and straightforward, and the model removed the noise by filtering or smoothing. What was left was free of noise, which therefore must be the true signal. Since I had the true signal, all I had to do was to properly interpret it to create algorithmic rules for a profitable trading system. Judging from all that has been written, it appears that most technical analysts favor this linear system model as well.
    
    Experience has persuaded me that a more correct model of market data is one comprised solely of pink noise. White noise is noise that has the same power spectral density at all frequencies. The pink coloring means that the power spectral density is stronger at lower frequencies. Mathematically, pink noise can be expressed as:
    
    $$\text{Pink noise} = \frac{K}{f^\alpha}$$
    
    where $K$ is a constant.
    
    This means the noise amplitude is inversely proportional to frequency. The alpha exponent term controls the hue of the pink noise. At $\alpha = 0$, the noise is white. At $\alpha = 2$, the noise is red. When alpha is equal to unity, each doubling of the wavelength doubles the noise amplitude. The generalized $1/f$ noise is ubiquitous. A search on the Internet for the term pink noise will lead you to read about endless applications. At an audio level, white noise is a bright hiss, as heard when tuned to an unused radio channel. On the other hand, pink noise has characteristics of a gentle rain shower, and is often used in calming and sleep-aid devices.
    
    The observation that market data behaves like pink noise is hardly novel. Mathematician Benoit Mandelbrot described it as self-replicating fractals. Fibonaccians describe the growth rate of the logarithmic spiral as 1.618, as opposed to 2:1 for pure $1/f$ noise, but the difference is easily explained by using a value of alpha that is slightly different from unity. In addition, the Hurst coefficient attempts to measure the alpha term. The Hurst coefficient is more estimated than measured, and in a 2010 STOCKS & COMMODITIES article I wrote with Ric Way titled "Fractal Dimensions As A Market Mode Sensor," we showed one technique to make the estimate. Just to keep the subject as simple as possible, I will assume that the alpha term is unity. With this assumption, the pink noise amplitude doubles every time the frequency variable in the spectrum is halved. The shorthand notation for this growth rate is that the noise spectral power grows 6 dB per octave.
    
    $1/f$ noise is often referred to as noise with memory. This characterization certainly fits market data, because intraday traders remember the opening price, yesterday's daily range, and so on. It works on every scale. Most traders remember what happened to prices in 2008. This noise-with-memory perspective works in other fields as well.
    
    Peter Swerling is best known for the class of statistically fluctuating target scattering models he developed in the early 1950s to characterize the performance of pulsed radar systems. He noted the return echoes from aircraft appeared to be noisy on several different time scales. The noise was explained as independent reflections from different parts of the airplane that added together in a noise-like way as the airplane changed aspect angle relative to the radar transmitter. Thus, any given reflected pulse was almost like the previous pulse (memory), but still, each return echo was different. Elimination of these individual reflectors is the basis of stealth technology. In my career as an engineer, I was successfully able to build a deception radar jammer that looked like anything from an F-117 to a B-52 using a white noise source followed by a filter that is the analog equivalent of an exponential moving average (EMA).
    
    With the experience of building a radar jammer, I have also built a market data simulator using a random number generator as a white noise source and an EMA. The exponential in EMA means the attenuation rolloff increases as the exponent of period. So if the cycle period is doubled, then the filter attenuation is also doubled. In other words, the filter attenuation rolloff is 6 dB per octave. Thus, the output of an EMA gives a perfect $1/f$ power spectral density by filtering the white noise of a random number generator. The EasyLanguage code to generate a pure pink noise generation of synthetic data can be seen in sidebar "EasyLanguage Code To Create Synthetic Prices." The white noise source is a random number generator that creates random numbers between zero and 100 with an average of 50. I chose an EMA constant of 0.004 because that offers a critical period of about one year for the filter. That provides a range of about eight octaves above the Nyquist period (having exactly two samples per cycle), which is adequate to test the principle. The variables Value1 and Value2 are lightly filtered random variables that are added and subtracted, respectively, from the pink noise variable to give a price high and price low. By plotting the variables Hi and Lo as histograms, and by coloring the Lo the same as the background color, the simulated data can be displayed as price bars as shown in Figure 1.
    
    **FIGURE 1: SIMULATED MARKET DATA AND MEASURED SPECTRUM.** Modeling the data as pink noise doesn't make the price data look any different from real-world data. The simulated data can be used to extract some useful data.
    
    To my eye, it would be hard to challenge that the simulated data is any different than real-world data. There are probably a host of statistical measures to test the differences, but the point is to extract some useful information from the concept rather than to seek perfection of the model.
    
    Just because market data can be modeled as pink noise, it does not mean that the data does not contain cyclic information. In the same sense that a prism can break white light into its spectral components, you can also separate analogous components in market data by analysis. Market data is subject to spectral dilation, since the pink noise power spectrum is increasing at the rate of 6 dB per octave of the reciprocal of frequency. It is this spectral dilation that distorts spectral measurements, because the cycle amplitudes are not equal as a function of frequency (or period). For this reason, I recommend that the market data spectrum be measured with an autocorrelation periodogram, because this technique automatically removes the effects of spectral dilation. Otherwise, with a Fourier transform, for example, careful compensation preprocessing must be employed. The first subgraph of Figure 1 shows the measured spectrum using my autocorrelation periodogram. The vertical scale is the length of the measured period and the color intensity is representative of the spectral power at that period. Again, the measurement looks the same as it does on real data. I even applied the StockSpotter trading system on the simulated data, and it trades profitably, as I would expect. In short, white noise filtered by an EMA is a pretty good simulator of market data.
    
    ## Introducing The Universal Oscillator
    
    I love theory because it can usually lead you to the limits of what is possible. I am also a pragmatist and am comfortable with kinda-sorta instead of an exact equation. With that preamble in mind, let's look at the one line of code that really does the generation of the synthetic data. That line is:
    
    ```
    Pink = .004*Random(100) + .996*Pink[1];
    ```
    
    If I now translate that expression for use in the real world, it might look something like this in pseudocode:
    
    ```
    Close = .004*WhiteSpectrum + .996*Close[1];
    ```
    
    By examination, 0.004 is just a scale factor on the white noise and 0.996 is almost unity. So I can write an approximate equation as:
    
    ```
    Close = WhiteSpectrum + Close[1];
    ```
    
    ```
    Close - Close[1] = WhiteSpectrum;
    ```
    
    The last equation says that the one-bar difference (or momentum, if you prefer) is just the white spectrum of the real-world data. Philosophically, that is a big deal. On the other hand, if you plot the simple one-bar difference of prices, that one-bar difference of price looks pretty noisy.
    
    There is one problem introduced by taking the one-bar difference of the input data. At the Nyquist frequency, where there are exactly two samples per cycle, those samples are exactly 180 degrees out of phase. Therefore, taking the difference of these samples doubles the amplitude of the noise. This, in effect, is the noise gain of the filter. The gain in noise at the Nyquist frequency can be easily eliminated by using a two-bar average of the difference. Thus, the modified white spectrum is computed as:
    
    ```
    WhiteSpectrum = ((Close - Close[1]) + (Close[1] - Close[2])) / 2;
                 = (Close - Close[2]) / 2;
    ```
    
    **FIGURE 2: SPECTRAL SHAPE OF FILTER.** Here you see the frequency response of the filter generating white spectrum from market data.
    
    Figure 2 shows the spectral shape of the filter that creates the white spectrum from the market data. This filter has a zero transmission at the Nyquist frequency (0.5 cycles per bar, or a two-bar cycle period); has unity gain at a frequency of 0.25 cycles per bar (or a four-bar cycle period); and has a zero transmission at zero frequency. Thus, white spectral density can be generated by the filter with no noise amplification. Further, the filter attenuation of 6 dB per octave starts at a four-bar cycle. The attenuation of frequency components whose period is shorter than four bars has the additional advantage that much of the aliasing energy produced by the sampling process is suppressed.
    
    Having created a white spectrum from real data, you can build the best possible oscillator from that signal simply by filtering the white spectrum to remove the undesired spectral components. The best filter for this job is my SuperSmoother filter because it has an attenuation rate of 12 dB per octave and a zero in the transfer response at the Nyquist frequency. I put all this together in something I call the universal oscillator. You can find the code in the sidebar "EasyLanguage Code For Universal Oscillator."
    
    The only input for the universal oscillator is the band edge (BandEdge) period of the SuperSmoother filter. The default setting is 20 bars, which attenuates frequency components higher than monthly frequency (using daily bars). If you set the band edge to a smaller number, you will include more high-frequency components in the input, and the resulting oscillator will be more irregular. If you set the band edge to a larger number, the oscillator waveform will be smoother, but you'll have more lag. You will note that the variations of the variable Filt are directly proportional to the amplitudes of the short-term variations in the input data, and the amplitude changes from symbol to symbol.
    
    It is convenient for the oscillator to be normalized so that it ranges between -1 and +1. The Automatic Gain Control (AGC) detects absolute value of the peak amplitude, which it uses as the normalizing term. If the new sample of the SuperSmoother output is less than the normalizing term, then the normalizing term is attenuated by exactly 0.991. The process is repeated for each new sample of the SuperSmoother output until that filter output exceeds the normalizing term, whereupon the normalizing term is reset to the new peak. The 0.991 decay value is critical to maintain a minimum of distortion without introducing lag.
    
    **FIGURE 3: UNIVERSAL OSCILLATOR APPLIED TO DAILY DATA.** The universal oscillator accurately follows price variations.
    
    The chart in Figure 3 shows an example of the universal oscillator applied to daily data of the stock of Raytheon Co. (RTN). It only takes a cursory examination of the chart to see that the cyclic variations of the oscillator are almost perfectly aligned with the short-term variations in the price data with no delay. Since the universal oscillator was derived from a white noise spectrum, I doubt that a better oscillator can be generated.
    
    ## It's Also A Trend Indicator
    
    If the spectrum of the price data has been whitened, this means an indicator will work the same on all time scales. This is the important point that has wide implications for the wide range of existing and widely accepted technical indicators.
    
    For example, the use of the universal oscillator is not limited to short-term trading. When I change the BandEdge parameter to 50, I get the result shown in Figure 4. The setting means that spectrum components with a periodicity shorter than 50 bars are attenuated. In this case, the oscillator waveform has much smaller short-term variations but shows the longer-term price action as an oscillator. The uptrend from October 2013 through the end of March 2014 is reflected by the indicator being above zero for that entire duration.
    
    **FIGURE 4: UNIVERSAL OSCILLATOR APPLIED TO TRENDS.** The whitened spectrum data is robust at all time scales. Changing the BandEdge parameter from 20 to 50 attenuates the spectrum components that have a periodicity shorter than 50 bars.
    
    I have plotted a 50-bar simple moving average (SMA) in Figure 4 for comparison to the universal oscillator with a BandEdge setting of 50. The generally accepted definition of an uptrend is when the prices are above the 50-bar SMA. Note that the price crossings of the 50-bar SMA are closely associated with the universal oscillator crossings of the zero line. The implication is that all your trading rules using conventional indicators can be applied robustly in all time frames if you start with a whitened spectrum.
    
    BandEdge parameter settings are reasonably robust in the range between 150 and 200 to identify trends. It is primarily because of the upward bias of the market that long and short strategies are not so robust. The universal oscillator can be used as a component of more comprehensive trend-trading strategies such as those described by Gregory Morris in his book *Investing With The Trend*.
    
    ## It Even Works On Intraday Data
    
    Gap openings are features that bedevil most technical indicators, causing an artificial ringing in their output. In the time domain, these gaps in the data are called step functions and are transient rather than repetitive. The Fourier transform (the response in the frequency domain) varies as the reciprocal of frequency. In other words, the step function behaves exactly the same in the frequency domain as pink noise. Since the universal oscillator whitens the spectrum, it also tends to remove the effects of the gap openings at the indicator output.
    
    While entire books can (and have) been written about intraday trading, the application of the universal oscillator is summarized in the chart seen in Figure 5. The chart uses 15-minute bars on the emini futures (ES) contract for the regular trading day where a reasonable volume is maintained. Note that the indicator has no harsh responses to the opening gaps in price yet maintains an accurate representation of the intraday turning points.
    
    **FIGURE 5: GAP OPENINGS.** The universal oscillator minimizes the effects of gap openings.
    
    ## To Sum It Up
    
    I have shown that while many analysts have described market data in different ways, they are all describing data that is basically pink noise. The hue, or pinkness, can vary with time, which complicates the already difficult analysis. However, truly representative data can be synthesized from a pink noise generator. Such pink noise even passes the measured spectrum test. The simplified model of the market data was used to create a real-world waveform that has a uniform amplitude white spectrum. Then, by filtering with a SuperSmoother filter, I derived the optimum universal oscillator. The universal oscillator has essentially zero lag as an indicator and can also be used as the basis of identifying trends.
    
    ✓ • 0ms

## Activity

    $ sed -n '329,411p' readme/indicators/john-ehlers/universal-oscillator/description.md
    ## Original article: complete relevant theory and listings
    
    The following source text preserves the article's full mathematical argument, examples, and both EasyLanguage listings. Printed constants and qualitative claims remain as supplied for audit. Figure image links are omitted; captions remain. Use the precise equations and explicit API startup contract above for conversion.
    
    **by John F. Ehlers**
    
    White noise, pink noise---does it make a difference? It sure does, and here is how you can use noise theory to create an indicator with zero lag that works both as a countertrend oscillator and as a trend identifier.
    
    Noise spectra are often described by color. Just like white light, white noise contains all frequency components having equal power. When I surveyed analysts' description of market data, it led me to the conclusion that they describe it as pink noise. Pink noise is noise with memory, and I use this noise-with-memory concept to derive a market data synthesizer.
    
    ## Here's What I Did To Make It Useful
    
    I turned the data synthesizer inside out to derive a white spectrum from the observed data. While simple, it is profound, because whitening the data negates the phenomenon I have called spectral dilation. Just because the derived white noise spectrum has uniform amplitude at all frequencies, it does not preclude the waveform from containing information. I then show how to extract the information in the waveform using a SuperSmoother filter. Since the derived waveform has a uniform power density at all frequencies, a range of optimum indicators can be created. These optimum indicators can be used on intraday data, in short-term trading strategies, and in longer-term trend followers.
    
    It is important to note that the optimum indicators are created by carefully examining the parameters in the frequency domain. I only examine time waveforms of the indicators after the indicators have been created.
    
    While not precise, the market model has an elegance of simplicity, only leading to the optimum indicators. I hope you find the journey through the derivations to be as fascinating as it was to me. To quote Albert Einstein, "The joy of looking and comprehending is nature's most beautiful gift."
    
    ## The Market Model
    
    Early in my career, my model of the market was formed from linear system theory. The model was one of a deterministic waveform with additive white noise. The technical analysis problem using this model was simple and straightforward, and the model removed the noise by filtering or smoothing. What was left was free of noise, which therefore must be the true signal. Since I had the true signal, all I had to do was to properly interpret it to create algorithmic rules for a profitable trading system. Judging from all that has been written, it appears that most technical analysts favor this linear system model as well.
    
    Experience has persuaded me that a more correct model of market data is one comprised solely of pink noise. White noise is noise that has the same power spectral density at all frequencies. The pink coloring means that the power spectral density is stronger at lower frequencies. Mathematically, pink noise can be expressed as:
    
    $$\text{Pink noise} = \frac{K}{f^\alpha}$$
    
    where $K$ is a constant.
    
    This means the noise amplitude is inversely proportional to frequency. The alpha exponent term controls the hue of the pink noise. At $\alpha = 0$, the noise is white. At $\alpha = 2$, the noise is red. When alpha is equal to unity, each doubling of the wavelength doubles the noise amplitude. The generalized $1/f$ noise is ubiquitous. A search on the Internet for the term pink noise will lead you to read about endless applications. At an audio level, white noise is a bright hiss, as heard when tuned to an unused radio channel. On the other hand, pink noise has characteristics of a gentle rain shower, and is often used in calming and sleep-aid devices.
    
    The observation that market data behaves like pink noise is hardly novel. Mathematician Benoit Mandelbrot described it as self-replicating fractals. Fibonaccians describe the growth rate of the logarithmic spiral as 1.618, as opposed to 2:1 for pure $1/f$ noise, but the difference is easily explained by using a value of alpha that is slightly different from unity. In addition, the Hurst coefficient attempts to measure the alpha term. The Hurst coefficient is more estimated than measured, and in a 2010 STOCKS & COMMODITIES article I wrote with Ric Way titled "Fractal Dimensions As A Market Mode Sensor," we showed one technique to make the estimate. Just to keep the subject as simple as possible, I will assume that the alpha term is unity. With this assumption, the pink noise amplitude doubles every time the frequency variable in the spectrum is halved. The shorthand notation for this growth rate is that the noise spectral power grows 6 dB per octave.
    
    $1/f$ noise is often referred to as noise with memory. This characterization certainly fits market data, because intraday traders remember the opening price, yesterday's daily range, and so on. It works on every scale. Most traders remember what happened to prices in 2008. This noise-with-memory perspective works in other fields as well.
    
    Peter Swerling is best known for the class of statistically fluctuating target scattering models he developed in the early 1950s to characterize the performance of pulsed radar systems. He noted the return echoes from aircraft appeared to be noisy on several different time scales. The noise was explained as independent reflections from different parts of the airplane that added together in a noise-like way as the airplane changed aspect angle relative to the radar transmitter. Thus, any given reflected pulse was almost like the previous pulse (memory), but still, each return echo was different. Elimination of these individual reflectors is the basis of stealth technology. In my career as an engineer, I was successfully able to build a deception radar jammer that looked like anything from an F-117 to a B-52 using a white noise source followed by a filter that is the analog equivalent of an exponential moving average (EMA).
    
    With the experience of building a radar jammer, I have also built a market data simulator using a random number generator as a white noise source and an EMA. The exponential in EMA means the attenuation rolloff increases as the exponent of period. So if the cycle period is doubled, then the filter attenuation is also doubled. In other words, the filter attenuation rolloff is 6 dB per octave. Thus, the output of an EMA gives a perfect $1/f$ power spectral density by filtering the white noise of a random number generator. The EasyLanguage code to generate a pure pink noise generation of synthetic data can be seen in sidebar "EasyLanguage Code To Create Synthetic Prices." The white noise source is a random number generator that creates random numbers between zero and 100 with an average of 50. I chose an EMA constant of 0.004 because that offers a critical period of about one year for the filter. That provides a range of about eight octaves above the Nyquist period (having exactly two samples per cycle), which is adequate to test the principle. The variables Value1 and Value2 are lightly filtered random variables that are added and subtracted, respectively, from the pink noise variable to give a price high and price low. By plotting the variables Hi and Lo as histograms, and by coloring the Lo the same as the background color, the simulated data can be displayed as price bars as shown in Figure 1.
    
    **FIGURE 1: SIMULATED MARKET DATA AND MEASURED SPECTRUM.** Modeling the data as pink noise doesn't make the price data look any different from real-world data. The simulated data can be used to extract some useful data.
    
    To my eye, it would be hard to challenge that the simulated data is any different than real-world data. There are probably a host of statistical measures to test the differences, but the point is to extract some useful information from the concept rather than to seek perfection of the model.
    
    Just because market data can be modeled as pink noise, it does not mean that the data does not contain cyclic information. In the same sense that a prism can break white light into its spectral components, you can also separate analogous components in market data by analysis. Market data is subject to spectral dilation, since the pink noise power spectrum is increasing at the rate of 6 dB per octave of the reciprocal of frequency. It is this spectral dilation that distorts spectral measurements, because the cycle amplitudes are not equal as a function of frequency (or period). For this reason, I recommend that the market data spectrum be measured with an autocorrelation periodogram, because this technique automatically removes the effects of spectral dilation. Otherwise, with a Fourier transform, for example, careful compensation preprocessing must be employed. The first subgraph of Figure 1 shows the measured spectrum using my autocorrelation periodogram. The vertical scale is the length of the measured period and the color intensity is representative of the spectral power at that period. Again, the measurement looks the same as it does on real data. I even applied the StockSpotter trading system on the simulated data, and it trades profitably, as I would expect. In short, white noise filtered by an EMA is a pretty good simulator of market data.
    
    ## Introducing The Universal Oscillator
    
    I love theory because it can usually lead you to the limits of what is possible. I am also a pragmatist and am comfortable with kinda-sorta instead of an exact equation. With that preamble in mind, let's look at the one line of code that really does the generation of the synthetic data. That line is:
    
    ```
    Pink = .004*Random(100) + .996*Pink[1];
    ```
    
    If I now translate that expression for use in the real world, it might look something like this in pseudocode:
    
    ```
    Close = .004*WhiteSpectrum + .996*Close[1];
    ```
    
    By examination, 0.004 is just a scale factor on the white noise and 0.996 is almost unity. So I can write an approximate equation as:
    
    ```
    Close = WhiteSpectrum + Close[1];
    ```
    
    ```
    Close - Close[1] = WhiteSpectrum;
    ```
    
    The last equation says that the one-bar difference (or momentum, if you prefer) is just the white spectrum of the real-world data. Philosophically, that is a big deal. On the other hand, if you plot the simple one-bar difference of prices, that one-bar difference of price looks pretty noisy.
    
    There is one problem introduced by taking the one-bar difference of the input data. At the Nyquist frequency, where there are exactly two samples per cycle, those samples are exactly 180 degrees out of phase. Therefore, taking the difference of these samples doubles the amplitude of the noise. This, in effect, is the noise gain of the filter. The gain in noise at the Nyquist frequency can be easily eliminated by using a two-bar average of the difference. Thus, the modified white spectrum is computed as:
    
    ```
    WhiteSpectrum = ((Close - Close[1]) + (Close[1] - Close[2])) / 2;
                 = (Close - Close[2]) / 2;
    ```
    
    **FIGURE 2: SPECTRAL SHAPE OF FILTER.** Here you see the frequency response of the filter generating white spectrum from market data.
    
    Figure 2 shows the spectral shape of the filter that creates the white spectrum from the market data. This filter has a zero transmission at the Nyquist frequency (0.5 cycles per bar, or a two-bar cycle period); has unity gain at a frequency of 0.25 cycles per bar (or a four-bar cycle period); and has a zero transmission at zero frequency. Thus, white spectral density can be generated by the filter with no noise amplification. Further, the filter attenuation of 6 dB per octave starts at a four-bar cycle. The attenuation of frequency components whose period is shorter than four bars has the additional advantage that much of the aliasing energy produced by the sampling process is suppressed.
    
    Having created a white spectrum from real data, you can build the best possible oscillator from that signal simply by filtering the white spectrum to remove the undesired spectral components. The best filter for this job is my SuperSmoother filter because it has an attenuation rate of 12 dB per octave and a zero in the transfer response at the Nyquist frequency. I put all this together in something I call the universal oscillator. You can find the code in the sidebar "EasyLanguage Code For Universal Oscillator."
    
    ✓ • 0ms

## Activity

    $ sed -n '357,366p;412,415p;444,578p' readme/indicators/john-ehlers/universal-oscillator/description.md
    This means the noise amplitude is inversely proportional to frequency. The alpha exponent term controls the hue of the pink noise. At $\alpha = 0$, the noise is white. At $\alpha = 2$, the noise is red. When alpha is equal to unity, each doubling of the wavelength doubles the noise amplitude. The generalized $1/f$ noise is ubiquitous. A search on the Internet for the term pink noise will lead you to read about endless applications. At an audio level, white noise is a bright hiss, as heard when tuned to an unused radio channel. On the other hand, pink noise has characteristics of a gentle rain shower, and is often used in calming and sleep-aid devices.
    
    The observation that market data behaves like pink noise is hardly novel. Mathematician Benoit Mandelbrot described it as self-replicating fractals. Fibonaccians describe the growth rate of the logarithmic spiral as 1.618, as opposed to 2:1 for pure $1/f$ noise, but the difference is easily explained by using a value of alpha that is slightly different from unity. In addition, the Hurst coefficient attempts to measure the alpha term. The Hurst coefficient is more estimated than measured, and in a 2010 STOCKS & COMMODITIES article I wrote with Ric Way titled "Fractal Dimensions As A Market Mode Sensor," we showed one technique to make the estimate. Just to keep the subject as simple as possible, I will assume that the alpha term is unity. With this assumption, the pink noise amplitude doubles every time the frequency variable in the spectrum is halved. The shorthand notation for this growth rate is that the noise spectral power grows 6 dB per octave.
    
    $1/f$ noise is often referred to as noise with memory. This characterization certainly fits market data, because intraday traders remember the opening price, yesterday's daily range, and so on. It works on every scale. Most traders remember what happened to prices in 2008. This noise-with-memory perspective works in other fields as well.
    
    Peter Swerling is best known for the class of statistically fluctuating target scattering models he developed in the early 1950s to characterize the performance of pulsed radar systems. He noted the return echoes from aircraft appeared to be noisy on several different time scales. The noise was explained as independent reflections from different parts of the airplane that added together in a noise-like way as the airplane changed aspect angle relative to the radar transmitter. Thus, any given reflected pulse was almost like the previous pulse (memory), but still, each return echo was different. Elimination of these individual reflectors is the basis of stealth technology. In my career as an engineer, I was successfully able to build a deception radar jammer that looked like anything from an F-117 to a B-52 using a white noise source followed by a filter that is the analog equivalent of an exponential moving average (EMA).
    
    With the experience of building a radar jammer, I have also built a market data simulator using a random number generator as a white noise source and an EMA. The exponential in EMA means the attenuation rolloff increases as the exponent of period. So if the cycle period is doubled, then the filter attenuation is also doubled. In other words, the filter attenuation rolloff is 6 dB per octave. Thus, the output of an EMA gives a perfect $1/f$ power spectral density by filtering the white noise of a random number generator. The EasyLanguage code to generate a pure pink noise generation of synthetic data can be seen in sidebar "EasyLanguage Code To Create Synthetic Prices." The white noise source is a random number generator that creates random numbers between zero and 100 with an average of 50. I chose an EMA constant of 0.004 because that offers a critical period of about one year for the filter. That provides a range of about eight octaves above the Nyquist period (having exactly two samples per cycle), which is adequate to test the principle. The variables Value1 and Value2 are lightly filtered random variables that are added and subtracted, respectively, from the pink noise variable to give a price high and price low. By plotting the variables Hi and Lo as histograms, and by coloring the Lo the same as the background color, the simulated data can be displayed as price bars as shown in Figure 1.
    
    The only input for the universal oscillator is the band edge (BandEdge) period of the SuperSmoother filter. The default setting is 20 bars, which attenuates frequency components higher than monthly frequency (using daily bars). If you set the band edge to a smaller number, you will include more high-frequency components in the input, and the resulting oscillator will be more irregular. If you set the band edge to a larger number, the oscillator waveform will be smoother, but you'll have more lag. You will note that the variations of the variable Filt are directly proportional to the amplitudes of the short-term variations in the input data, and the amplitude changes from symbol to symbol.
    
    It is convenient for the oscillator to be normalized so that it ranges between -1 and +1. The Automatic Gain Control (AGC) detects absolute value of the peak amplitude, which it uses as the normalizing term. If the new sample of the SuperSmoother output is less than the normalizing term, then the normalizing term is attenuated by exactly 0.991. The process is repeated for each new sample of the SuperSmoother output until that filter output exceeds the normalizing term, whereupon the normalizing term is reset to the new peak. The 0.991 decay value is critical to maintain a minimum of distortion without introducing lag.
    
    ## EasyLanguage Code To Create Synthetic Prices
    
    ```easylanguage
    // Synthetic Price Generator
    // (c) 2014 John F. Ehlers
    
    Vars:
        Pink(0),
        Hi(0),
        Lo(0);
    
    //Note: Pink[1] means the value of Pink one bar ago
    
    Pink = .004*Random(100) + .996*Pink[1];
    If Currentbar = 1 Then Pink = 50;
    
    Value1 = .5*Random(.25) + .5*Value1[1];
    Value2 = .5*Random(.25) + .5*Value2[1];
    
    Hi = Pink + Value1;
    Lo = Pink - Value2;
    
    Plot1(Hi);
    Plot2(Lo);
    ```
    
    ## EasyLanguage Code For Universal Oscillator
    
    ```easylanguage
    // Universal Oscillator
    // (c) 2014 John F. Ehlers
    
    Inputs:
        BandEdge(20);
    
    Vars:
        WhiteNoise(0),
        a1(0),
        b1(0),
        c1(0),
        c2(0),
        c3(0),
        Filt(0),
        Peak(0),
        Universal(0);
    
    WhiteNoise = (Close - Close[2]) / 2;
    
    // SuperSmoother Filter
    a1 = expvalue(-1.414*3.14159 / BandEdge);
    b1 = 2*a1*Cosine(1.414*180 / BandEdge);
    
    c2 = b1;
    c3 = -a1*a1;
    c1 = 1 - c2 - c3;
    
    Filt = c1*(WhiteNoise + WhiteNoise[1]) / 2 + c2*Filt[1] + c3*Filt[2];
    
    If Currentbar = 1 Then Filt = 0;
    If Currentbar = 2 Then Filt = c1*0*(Close + Close[1])/2 + c2*Filt[1];
    If Currentbar = 3 Then Filt = c1*0*(Close + Close[1])/2 + c2*Filt[1] + c3*Filt[2];
    
    // Automatic Gain Control (AGC)
    Peak = .991*Peak[1];
    If Currentbar = 1 Then Peak = .0000001;
    If AbsValue(Filt) > Peak Then Peak = AbsValue(Filt);
    If Peak <> 0 Then Universal = Filt / Peak;
    
    Plot1(Universal);
    Plot2(0);
    ```
    
    ## Further Reading
    
    - Ehlers, John [2013]. *Cycle Analytics For Traders*, Wiley & Sons.
    - Ehlers, John [2014]. "The Quotient Transform," *Technical Analysis of STOCKS & COMMODITIES*, Volume 32: August.
    - Ehlers, John, and Ric Way [2010]. "Fractal Dimension As A Market Mode Sensor," *Technical Analysis of STOCKS & COMMODITIES*, Volume 28: June.
    - Mandelbrot, Benoit, and Richard Hudson [2004]. *The (Mis)behavior Of Markets*, Basic Books.
    - Morris, Gregory [2013]. *Investing With The Trend*, Wiley & Sons.
    
    ## Original book: EMA background
    
    An EMA is computed by taking a fraction of the current price added to the complementary fraction of the EMA calculation one bar ago. The first ­fraction is usually called alpha, and can have a value between zero and one. The two fractions must sum to unity, so the second fraction must have the value of one minus alpha. The equation to compute an EMA is:
    
    $$\text{EMA} = \alpha \cdot \text{Price} + (1 - \alpha) \cdot \text{EMA}[1]$$
    
    (2-2)
    
    The EMA becomes a moving average by moving from bar to bar, from left to right, across the price data.
    
    Imagine a case where the input data set has only one sample at an amplitude of $1 / \alpha$. When the EMA is applied to these data, the first output from the filter is unity because there was no previous value for the EMA. On subsequent calculations, the price value is zero, and so the sequence of calculations is:
    
    $$\begin{aligned}
    \text{EMA}(0) &= 1 \\
    \text{EMA}(1) &= (1 - \alpha) \\
    \text{EMA}(2) &= (1 - \alpha)(1 - \alpha) = (1 - \alpha)^2 \\
    \text{EMA}(3) &= (1 - \alpha)^2 (1 - \alpha) = (1 - \alpha)^3 \\
    &\;\;\vdots \\
    \text{EMA}(N) &= (1 - \alpha)^N
    \end{aligned}$$
    
    Since the quantity (1 − α) must be less than one, the amplitude decays as the exponent of each succeeding calculation from an impulse input, hence the name exponential moving average. In principle, a part of any data input remains in subsequent calculations, although the contribution becomes vanishingly small. This attribute makes an EMA part of a general class of filters called infinite impulse response (IIR) filters.
    
    It is instructive to examine the EMA response to a step function. A step function has a series of constant values and then jumps to another series of constant values. Assume the price has been zero for a long time and then suddenly jumps up to a value of 1 and maintains that value thereafter. On the first bar, the EMA will have a value of $\alpha$. On the second bar, the value will be $\alpha + \alpha * (1 − \alpha)$. On the third bar, the value will be $\alpha + \alpha * (1 − \alpha) + \alpha * (1 − \alpha)2$, and so on. The EMA will gradually approach the value of $1$. A common error in programming is to insert a value for $\alpha$, such as $.2$, and inserting another number for $(1 − \alpha)$, such as $.9$. The two terms must sum to unity or the recursive algorithm will lead to erratic results or might even cause your computer to crash. You should always check your computer code to ensure that the two terms sum to unity. I am so cautious on this point that I assign the value $\alpha$ as a global variable and write out the EMA equation in terms of $\alpha$. By letting the computer do the work, I know the two terms must sum correctly.
    
    We can assert that the price on day “$d$” is $d$. If we assume the lag of the EMA is “$L$”, then the current value of the EMA is $(d − L)$. Further, the previous EMA would have a value of $(d − L − 1)$, since price is rising one unit per bar. Putting these values into the equation for the EMA, we obtain
    
    $$\begin{aligned}
    (d - L) &= \alpha \cdot d + (1 - \alpha)(d - L - 1) \\
    &= \alpha \cdot d + (d - L) - 1 - \alpha \cdot d + \alpha (L + 1) \\
    0 &= \alpha (L + 1) - 1 \\
    \alpha &= 1 / (L + 1)
    \end{aligned}$$
    
    This equation shows that we can select an acceptable lag and, from that lag, compute the alpha term of the EMA. For example, if we can accept a three-bar lag resulting from the EMA, we would use $\alpha = 0.25$.
    
    We can also relate an EMA to an SMA on the basis of their equivalent static lags. Recalling that the lag of an SMA is $(N − 1) / 2$ for an $N$-bar SMA, we can substitute this value of lag into the alpha calculation of the EMA as
    
    $$\begin{aligned}
    \alpha &= 1 / ((N - 1)/2 + 1) \\
    &= 2 / ((N - 1) + 2) \\
    &= 2 / (N + 1)
    \end{aligned}$$
    
    (2-3)
    
    This is the relationship between an $N$-bar SMA and the alpha of an EMA that is quoted in most technical analysis books. The frequency responses of a five-bar SMA and its EMA equivalent are compared in Figure 2.2. Figure 2.3 shows that the lags of the SMA and EMA are equal only at zero frequency.
    
    Although the lags at static frequencies align, note that the critical period of the EMA is not aligned with that of the SMA. We can obtain a better calculation for the fraction $\alpha$ by examining the transfer response of the EMA.
    
    ## Original book: SuperSmoother theory and equation 3-3
    
    Equations 3-1 and 3-2 are preceding filter context only. Their unusual factors/signs in the supplied transcription do not enter the master; equation 3-3 agrees with the article.
    
    One of the advantages of recursive filters is that the transition between the pass band and the stop band can be much sharper compared to that of the nonrecursive filters. As a matter of computational simplicity, the critical period of the filter can be established independently from the degree of the filter. On the downside, recursive filters don’t have the same delay at all frequencies. This variable delay across the spectrum leads to dispersion distortion of the output waveform. Most of the dispersion occurs at those frequency components that have been attenuated, so the effect of the distortion is a relatively minor one.
    ✓ • 0ms

## Activity

    $ sed -n '444,525p;579,651p' readme/indicators/john-ehlers/universal-oscillator/description.md
    ## EasyLanguage Code To Create Synthetic Prices
    
    ```easylanguage
    // Synthetic Price Generator
    // (c) 2014 John F. Ehlers
    
    Vars:
        Pink(0),
        Hi(0),
        Lo(0);
    
    //Note: Pink[1] means the value of Pink one bar ago
    
    Pink = .004*Random(100) + .996*Pink[1];
    If Currentbar = 1 Then Pink = 50;
    
    Value1 = .5*Random(.25) + .5*Value1[1];
    Value2 = .5*Random(.25) + .5*Value2[1];
    
    Hi = Pink + Value1;
    Lo = Pink - Value2;
    
    Plot1(Hi);
    Plot2(Lo);
    ```
    
    ## EasyLanguage Code For Universal Oscillator
    
    ```easylanguage
    // Universal Oscillator
    // (c) 2014 John F. Ehlers
    
    Inputs:
        BandEdge(20);
    
    Vars:
        WhiteNoise(0),
        a1(0),
        b1(0),
        c1(0),
        c2(0),
        c3(0),
        Filt(0),
        Peak(0),
        Universal(0);
    
    WhiteNoise = (Close - Close[2]) / 2;
    
    // SuperSmoother Filter
    a1 = expvalue(-1.414*3.14159 / BandEdge);
    b1 = 2*a1*Cosine(1.414*180 / BandEdge);
    
    c2 = b1;
    c3 = -a1*a1;
    c1 = 1 - c2 - c3;
    
    Filt = c1*(WhiteNoise + WhiteNoise[1]) / 2 + c2*Filt[1] + c3*Filt[2];
    
    If Currentbar = 1 Then Filt = 0;
    If Currentbar = 2 Then Filt = c1*0*(Close + Close[1])/2 + c2*Filt[1];
    If Currentbar = 3 Then Filt = c1*0*(Close + Close[1])/2 + c2*Filt[1] + c3*Filt[2];
    
    // Automatic Gain Control (AGC)
    Peak = .991*Peak[1];
    If Currentbar = 1 Then Peak = .0000001;
    If AbsValue(Filt) > Peak Then Peak = AbsValue(Filt);
    If Peak <> 0 Then Universal = Filt / Peak;
    
    Plot1(Universal);
    Plot2(0);
    ```
    
    ## Further Reading
    
    - Ehlers, John [2013]. *Cycle Analytics For Traders*, Wiley & Sons.
    - Ehlers, John [2014]. "The Quotient Transform," *Technical Analysis of STOCKS & COMMODITIES*, Volume 32: August.
    - Ehlers, John, and Ric Way [2010]. "Fractal Dimension As A Market Mode Sensor," *Technical Analysis of STOCKS & COMMODITIES*, Volume 28: June.
    - Mandelbrot, Benoit, and Richard Hudson [2004]. *The (Mis)behavior Of Markets*, Basic Books.
    - Morris, Gregory [2013]. *Investing With The Trend*, Wiley & Sons.
    
    ## Original book: EMA background
    
    
    A Butterworth filter is a favorite analog filter because its frequency response is maximally flat, near zero frequency. Years ago, I translated analog Butterworth filters to their digital approximations having like degrees in the numerator and denominator of the transfer response. The transfer response is characterized by a single variable: the critical period. The critical period is that where the output is attenuated by $3$ dB relative to the input data.
    
    The digital Butterworth filter approximations included numerators whose coefficients were $[1,2,1]$ and $[1,3,3,1]$ for two- and three-pole configurations, respectively. However, for applications to trading, I noted that the primary contribution of the numerator terms was to increase the filter lag. So I created modified versions simply by deleting all but the constant term in the numerator of the Butterworth transfer response.
    
    The equations for the two-pole modified Butterworth filter are:
    
    $$\begin{aligned}
    a &= e^{-1.414 \cdot 3.14159 / \text{Period}} \\
    b &= 2 a \cos(1.414 \cdot 1.25 \cdot 180 / \text{Period}) \\
    c_2 &= b \\
    c_3 &= -a \cdot a \\
    c_1 &= 1 - c_2 - c_3 \\
    \text{Output} &= c_1 \cdot \text{Input} - c_2 \cdot \text{Output}[1] - c_3 \cdot \text{Output}[2]
    \end{aligned}$$
    
    (3-1)
    
    The equations for the three-pole modified Butterworth filter are:
    
    $$\begin{aligned}
    a &= e^{-3.14159 / \text{Period}} \\
    b &= 2 a \cos(1.738 \cdot 180 / \text{Period}) \\
    c &= a \cdot a \\
    d_2 &= b + c \\
    d_3 &= -(c + b \cdot c) \\
    d_4 &= c \cdot c \\
    d_1 &= 1 - d_2 - d_3 - d_4 \\
    \text{Output} &= d_1 \cdot \text{Input} - d_2 \cdot \text{Output}[1] - d_3 \cdot \text{Output}[2] - d_4 \cdot \text{Output}[3]
    \end{aligned}$$
    
    (3-2)
    
    The frequency responses for two- and three-pole modified Butterworth filters whose critical period was set at a 10-bar cycle are shown in ­Figure 3.8. The three-pole version gives about 6 dB more attenuation at the Nyquist frequency than the two-pole version. That means the output wave amplitude of the three-pole version would be half the wave amplitude at the Nyquist frequency. In some applications, this difference in filtered amplitude could be important.
    
    
    **Figure 3.8** *Frequency Response of Two- and Three-Pole Modified Butterworth Filters Where Period = 10*
    
    The delay of the two- and three-pole modified Butterworth filters whose critical period was set at a 10-bar cycle is shown in Figure 3.9. The price to be paid for the additional rejection band attenuation is an increase of almost two bars of additional delay near the critical period. In addition, there is greater percentage dispersion distortion across the pass band.
    
    Having obtained good filtering with minimum delay and minimum delay distortion, it is relatively easy to obtain a zero in the transfer response at the Nyquist frequency by adding a two-element moving average in the numerator. The delay cost is only half a bar, and that cost seems worth it. By doing this, a filter I call the SuperSmoother is created. The equations for the SuperSmoother filter are:
    
    $$\begin{aligned}
    a &= e^{-1.414 \cdot 3.14159 / \text{Period}} \\
    b &= 2 a \cos(1.414 \cdot 180 / \text{Period}) \\
    c_2 &= b \\
    c_3 &= -a \cdot a \\
    c_1 &= 1 - c_2 - c_3 \\
    \text{Output} &= c_1 \cdot (\text{Input} + \text{Input}[1]) / 2 + c_2 \cdot \text{Output}[1] + c_3 \cdot \text{Output}[2]
    \end{aligned}$$
    
    (3-3)
    
    
    **Figure 3.9** *Lags of Two- and Three-Pole Modified Butterworth Filters Where Period = 10*
    
    The frequency response of the SuperSmoother filter where the critical period is set to $10$ is shown in Figure 3.10.
    
    
    **Figure 3.10** *Frequency Response of a SuperSmoother Filter Where Period = 10*
    
    ## SuperSmoother Filter Applications
    
    A SuperSmoother filter is used anytime a moving average of any type would otherwise be used, with the result that the SuperSmoother filter output would have substantially less lag for an equivalent amount of smoothing produced by the moving average. For example, a five-bar SMA has a cutoff period of approximately 10 bars and has two bars of lag. A SuperSmoother filter with a cutoff period of 10 bars has a lag a half bar larger than the two-pole modified Butterworth filter shown in Figure 3.9. Therefore, such a SuperSmoother filter has a maximum lag of approximately 1.5 bars and even less lag into the attenuation band of the filter. The differential in lag between moving average and SuperSmoother filter outputs becomes even larger when the cutoff periods are larger.
    
    Market data contain noise, and removal of noise is the reason for using smoothing filters. In fact, market data contain several kinds of noise. I’ll group one kind of noise as systemic, caused by the random events of trades being exercised. A second kind of noise is aliasing noise, caused by the use of sampled data. Aliasing noise is the dominant term in the data for shorter cycle periods.
    
    It is easy to think of market data as being a continuous waveform, but it is not. Using the closing price as representative for that bar constitutes one sample point. It doesn’t matter if you are using an average of the high and low instead of the close, you are still getting one sample per bar. Since sampled data is being used, there are some DSP aspects that must be considered. For example, the shortest analysis period that is possible (without aliasing) $2$ is a two-bar cycle. This is called the Nyquist frequency, $0.5$ cycles per sample. A perfect two-bar sine wave cycle sampled at the peaks becomes a square wave due to sampling. However, sampling at the cycle peaks cannot be guaranteed, and the interference between the sampling frequency and the data frequency creates the aliasing noise. The noise is reduced as the data period is longer. For example, a four-bar cycle means there are four samples per cycle. Because there are more samples, the sampled data are a better replica of the sine wave component. The replica is better yet for an eight-bar data component. The improved fidelity of the sampled data means the aliasing noise is reduced at longer and longer cycle periods. The rate of reduction is $6$ dB per octave. My experience is that the systemic noise rarely is more than $10$ dB below the level of cyclic information, so that we create two conditions for effective smoothing of aliasing noise:
    
    1. It is difficult to use cycle periods shorter that two octaves below the Nyquist frequency. That is, an eight-bar cycle component has a quantization noise level 12 dB below the noise level at the Nyquist frequency. Longer cycle components therefore have a systemic noise level that ­exceeds the aliasing noise level.
    2. A smoothing filter should have sufficient selectivity to reduce aliasing noise below the systemic noise level. Since aliasing noise increases at the rate of $6$ dB per octave above a selected filter cutoff frequency and since the SuperSmoother attenuation rate is $12$ dB per octave, the SuperSmoother filter is an effective tool to virtually eliminate aliasing noise in the output signal.
    
    I urge readers to universally adapt the SuperSmoother filter set to a cutoff period of $10$ bars or so on all data to attenuate aliasing noise. The output of the SuperSmoother filter can be used directly as an indicator or as the sampled data fed to any other indicator.
    ✓ • 0ms

## Activity

    $ sed -n '653,800p' readme/indicators/john-ehlers/universal-oscillator/description.md
    ## Original book: complete AGC derivation
    
    A band-pass filter described by Equations 5-1 and 5-2 will accurately ­display the amplitude of the cyclic swings in the input data. Consequently, the amplitude of these swings will vary among stock ticker signals because the ­prices range from penny stocks to well over \$100 per share. A penny stock just cannot have as large a swing as a blue-chip stock because the basis is much smaller. Traders are used to indicators being normalized to a range like $0$ to $100$ so that the indicator scales the same regardless of the price amplitude swings. The purpose of the AGC is to provide a consistent indicator appearance independently from the range of the price swings. The process of the AGC divides the current price by the absolute value of the recent maximum swing so that the normalized waveform has a maximum of $1$ or a minimum of $−1$. I have never seen the AGC concept applied to technical indicators, which is a shame because it can be applied universally.
    
    The specific kind of AGC is called a fast attack−slow decay AGC. The normalizing factor is allowed to decay a small amount before being compared to the next sample of the signal so the normalizing is not done on the largest swing throughout history. If the next sample of the signal is larger than the normalizing factor, then the normalizing factor is immediately assigned the value of the next sample. However, if the next sample of the signal is smaller than the normalizing factor, then the normalizing factor is allowed to decay another small amount and then is compared to the third sample, and so on. The amount of decay is exponential if the normalizing factor is not reset. If the decay factor is $K$ for the first sample, then it is $K * K = K^2$ for the next sample, and is $K * K * K = K^3$ for the third sample, and so on.
    
    Figure 5.9 depicts the AGC action, where the absolute value of the sine wave signal is shown by the solid line. The normalizing factor, shown by the dashed line, decays exponentially with each sample. When the signal exceeds the normalizing factor, the normalizing factor is assigned the new value of the signal so that when the input signal is divided by the normalizing factor the AGC algorithm output normalized the input value to be 1. The process is repeated for each new sample of data. When changes are made in the time domain, there are always implications made in the frequency domain. Considering theoretical sine wave signals, the effective gain of the AGC is the decay factor to the exponent of the half period of the sine wave as
    
    $$\text{Gain} = K^{(\text{Period} / 2)}$$
    
    
    **Figure 5.9** *The AGC Normalizing Factor Decays Exponentially and Is Rapidly Reset to the Absolute Value of the Cyclic Swing*
    
    About the shortest cycle period useful for trading is a $10$-bar cycle, and cycle periods longer than 48 bars can often be considered trends. Therefore, we are concerned with the gain slope over the range from a 10-bar period to a $48$-bar period. The gain ratio over this range can be expressed as
    
    $$\text{Ratio} = \frac{K^{24}}{K^5} = K^{(24-5)} = K^{19}$$
    
    Since we must accept some gain slope across the cycle periods of interest, an arbitrary but reasonable selection is $1.5$ dB. The numerical value of the ratio is computed as:
    
    $$\begin{aligned}
    -1.5 &= 20 \cdot \log_{10}(\text{Ratio}) \\
    10^{(-1.5/20)} &= 10^{-0.75} = \text{Ratio} \\
    \text{Ratio} &= 0.841
    \end{aligned}$$
    
    Knowing the desired gain ratio across the band, we can compute the decay factor as:
    
    $$\begin{aligned}
    K^{19} &= 0.841 \\
    K &= 0.841^{(1/19)} \\
    K &= 0.991
    \end{aligned}$$
    
    I will use this value for the AGC decay factor throughout the remainder of the book unless the AGC is used for amplitude compensation as a function of the cycle period.
    
    ## Original book: power-spectrum exponent and differentiation
    
    The excerpt below retains the supplied chapter 6 equation with its missing minus sign. The prose specifies slope -alpha; the corrected equation is given in the model discussion above.
    
    It is well understood that white noise has no correlation in time, and random walk (Brownian motion) noise has no correlation between increments. Brownian walks can be generated from a function where the spectral density is proportional to $1/F^ {\alpha}$, where $F$ is frequency, $\alpha$ is a power law, and $\alpha = 1$ generally signifies “long memory,” as I will describe in Chapter 8. Thus, $1/F$ noise is synonymous with long-range dependence. Integration of noise increases the exponent $\alpha$ by $2$, whereas the inverse operation of differentiation decreases it by $2$. Therefore, $1/F^ {\alpha}$ noise cannot be obtained by the simple procedure of integration or of differentiation of such convenient signals. The widespread occurrence of signals exhibiting such behavior suggests that a generic mathematical explanation might exist. The ubiquity of $1/F^ {\alpha}$ noise is one of the oldest puzzles of contemporary physics and science in general.
    
    Figure 6.1: displays some time series and, in the same colors, their associated power spectra. Such time series arise in many natural systems. Power spectra are plotted in log-log coordinates, as is customary, because
    
    $$\begin{aligned}
    \log(S(F)) &= \log(\text{constant} / F^{\alpha}) \\
    &= \alpha \log(F) + \log(\text{constant})
    \end{aligned}$$
    
    
    **Figure 6.1** *Time Series and Spectral Densities for Several Kinds of Noise*
    
    In other words, the logarithmic transform renders the $1/F^ {\alpha}$ power spectrum a straight line whose slope, $−\alpha$, can be easily estimated. Clearly, for such natural systems, observed by humans, neither arbitrarily small nor arbitrarily large frequencies can be recorded. These models are simply relevant to physically plausible situations.
    
    ## Original book: spectral dilation motivation
    
    *“The cycle swings are getting bigger,” said Tom expansively.*
    
    Linear system theory teaches that any problem can be divided into three “boxes”: an input box, a transfer box, and an output box. The transfer box can be as complex as desired and can be composed of many less complex boxes wired together. For this reason, I assumed that if I applied a filter to input data the output would contain only frequency components defined by the filter. I have certainly been aware of the fractal nature of market data and the log spiral used by Fibonaccians, but it just did not oc- cur to me that the concept would extend to the frequency range of swing- trading filters.
    
    I coined the term Spectral Dilation to encapsulate the significance of the effect. This effect has a profound influence on all technical indicators and is commonly neglected because these indicators are not viewed from the perspective of their frequency content. The interpretation of common indicators such as the relative strength index (RSI) or Stochastic are described with the frequency distortions of Spectral Dilation imbedded in the output.
    
    ## Related book indicator: Even Better Sinewave
    
    This complete mathematical description and listing are included to show why the related book indicator is not Universal Oscillator. Duration controls a recursive high-pass, smoothing stays at 10 bars, and normalization uses three-bar RMS rather than a decaying peak.
    
    The original Sinewave Indicator was created by seeking the dominant cycle phase angle that had the best correlation between the price data and a theoretical dominant cycle sine wave. The Even Better Sinewave Indicator skips all the cycle measurements completely and relies on a strong normalization of the waveform at the output of a modified roofing filter. The modified roofing filter uses a single-pole high-pass filter to deliberately retain the longer-period trend components. The single-pole high-pass filter basically levels the amplitude of all the cycle components that would otherwise be larger with longer wavelengths due to Spectral Dilation. Therefore, when the waveform is normalized to the power in the waveform over a short period of time, the longer wavelength contributions tend to be an indication to stay in a trade when the market is in a trend.
    
    The Even Better Sinewave Indicator works extraordinarily well when the market is in a trend mode. This means that the spectacular failures of most swing wave indicators are mitigated when the expected price turning point does not occur.
    
    Although I have not studied it extensively, it appears that the Even Better Sinewave Indicator works well on futures intraday data. It takes a position in the correct direction and tends to stay with the good trades without excessive whipsawing.
    
    ## Even Better Sinewave Description
    
    The Even Better Sinewave Indicator is described with reference to the EasyLanguage code given in Code Listing 12-1. The only user input for the indicator is the expected maximum duration of the trades when the market is in a trend. Making the duration input parameter shorter will increase the number of trades over a given time span, and will have a minor effect of entering the trades a little sooner. Conversely, increasing the duration input parameter has the primary effect of holding and indicated trade position longer.
    
    After declaring variables, the data is filtered in a single-pole high-pass filter. A single-pole high-pass filter is deliberately selected to equalize the data spectrum and allow trending components through the filter into the indicator. The degree of the spectrum allowed through the filter is established by the duration input. The value of the duration input is set to be approximately the length of a trade position in a continuing trend. The default value of the duration input is 40 bars, so a maximum trade duration of about two months can be expected with this setting. Increasing the duration input will increase the maximum duration of a trade in a trend. This has the implication that you will be working through some additional drawdowns throughout the trade with the benefit that you will not be whipsawed out of a profitable trending trade.
    
    The high-pass filtered data is then filtered in a SuperSmoother filter whose critical period is set to $10$ bars.
    
    After the data is passed through the modified roofing filter the three-bar average of the wave amplitude and the power are computed. Power is proportional to the square of the wave amplitude. The Even Better Sinewave is then computed by normalizing the averaged wave amplitude to the square root of the averaged power, causing the indicator to swing between $−1$ and $+1$.
    
    **Code Listing 12-1. Even Better Sinewave Indicator EasyLanguage Code**
    
    ```easylanguage
    {
      Even Better Sinewave Indicator
      © 2013  John F. Ehlers
    }
    Inputs:
      Duration(40);
    
    Vars:
      alpha1(0),
      HP(0),
      a1(0),
      b1(0),
      c1(0),
      c2(0),
      c3(0),
      Filt(0),
      count(0),
      Wave(0),
      Pwr(0);
    
    //HighPass filter cyclic components whose periods are shorter than Duration input
    alpha1 = (1 - Sine (360 / Duration)) / Cosine(360 / Duration);
    
    HP = .5*(1 + alpha1)*(Close - Close[1]) + alpha1*HP[1];
    
    //Smooth with a Super Smoother Filter from equation 3-3
    a1 = expvalue(-1.414*3.14159 / 10);
    b1 = 2*a1*Cosine(1.414*180 / 10);
    c2 = b1;
    c3 = -a1*a1;
    c1 = 1 - c2 - c3;
    Filt = c1*(HP + HP[1]) / 2 + c2*Filt[1] + c3*Filt[2];
    
    //3 Bar average of Wave amplitude and power
    Wave = (Filt + Filt[1] + Filt[2]) / 3;
    Pwr = (Filt*Filt + Filt[1]*Filt[1] + Filt[2]*Filt[2]) / 3;
    
    //Normalize the Average Wave to Square Root of the Average Power
    Wave = Wave / SquareRoot(Pwr);
    
    Plot1(Wave);
    ```
    
    ## Source investigation and Traders' Tips comparison
    
    ### Book search
    
    The supplied 2013 [book contents](../../2013-cycle-analytics-for-traders/toc.md) and all 17 chapters contain no Universal Oscillator definition or implementation. The article presents it as a new indicator. Related book material is not an alternative implementation:
    
    - [Chapter 2](../../2013-cycle-analytics-for-traders/ch2.md): the EMA market-model building block.
    - [Chapter 3](../../2013-cycle-analytics-for-traders/ch3.md), equation 3-3: the same SuperSmoother recurrence, with a generic period rather than BandEdge.
    - [Chapter 5](../../2013-cycle-analytics-for-traders/ch5.md): the same fast-attack, slow-decay peak envelope with decay 0.991.
    - [Chapter 6](../../2013-cycle-analytics-for-traders/ch6.md): power-spectrum exponents and the effect of differentiation; this highlights the amplitude/PSD distinction in the article.
    - [Chapter 7](../../2013-cycle-analytics-for-traders/ch7.md): spectral dilation and Roofing, whose two-pole high-pass is different from the article's finite difference.
    - [Chapter 12](../../2013-cycle-analytics-for-traders/ch12.md): Even Better Sinewave deliberately preserves trend components, but uses a recursive single-pole high-pass, fixed 10-bar smoothing, and three-bar amplitude/RMS normalization. It is a different indicator.
    
    ### Article authority and initialization
    
    The [article](../../tasc/2015-01-whiter-is-brighter/content.md), corroborated by [TradeStation](../../tasc/2015-01-whiter-is-brighter/tips/UO_indicator.els), defines:
    
    $$w_t=(p_t-p_{t-2})/2,$$
    
    $$a=e^{-\sqrt2\pi/B},\quad c_2=2a\cos(\sqrt2\pi/B),\quad c_3=-a^2,\quad c_1=1-c_2-c_3,$$
    
    ✓ • 0ms

## Activity

    Searched the web for site:traders.com John Ehlers Whiter is Brighter January 2015 Universal Oscillator BandEdge

## Assistant

I’ll check the five ports and the chart settings.

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/references/{bibliography,description-structure,writing-style,mathematics,illustration-planning}.md; sed -n '692,722p;800,808p' readme/indicators/john-ehlers/universal-oscillator/description.md
    # One evidence trail, two bibliographies
    
    Keep `references.bib` beside `readme.md`. The `.bib` file is the machine-readable record. The article uses **APA 7 author–date citations** and a readable, alphabetized **References** list plus `[BibTeX](references.bib)` before any appendices. BibTeX is a data format, not a citation style. No renderer, plugin or live citation service should be needed to read the article.
    
    ## From research notes to records
    
    Inventory existing BibTeX, including fenced records in supplied Markdown, plain-text references and identifiers. Preserve verified fields and stable keys. For each proposed source, record the claim it supports and the page, section, post or version that actually supports it. Search for the primary publication separately from code implementations. Use a publisher's contents page, author archive, library catalog or DOI metadata to disambiguate editions and bylines. Follow references backward to predecessors and forward to corrections. One source repeated by many websites remains one source.
    
    Treat a successful HTTP response as a connectivity check only. Inspect the resolved document; if a preliminary header request fails, try opening the resource normally. Distinguish restricted access, missing work and temporary failure. Check archived versions for the correct date and content. Preserve working links and record unresolved conflicts rather than silently substituting a different edition. Treat the publication date, repository revision date and retrieval date as separate facts.
    
    ## Find and verify
    
    1. Start with bibliographic clues in code, tests, technical descriptions, article sidebars and research notes. Search distinctive title fragments plus author, year and the original indicator name. Search earlier terms and spellings before claiming priority. Distinguish a later reprint, web update, erratum or translation from the original.
    2. For books compare title page, copyright page, edition, publisher catalog, ISBN and a library record. Cite the edition actually consulted. For a journal or magazine check the issue contents, paper or scan for byline, issue date, volume, pages and listing number. A cover alone does not establish an article's content. Separate the author's text from a vendor's implementation in the same issue.
    3. Verify DOI metadata through Crossref, DataCite or the publisher and follow the resolver to check title and authors. Prefer a verified DOI to a database search link. A missing DOI is preferable to a plausible invention. Use an optional book preview only when it is for the correct edition.
    4. For public implementations identify the creator or handle, original posting date, platform, version, source file, stable URL and modification or fork status. Cite a post rather than the forum home, a script rather than a search page, and a commit or tagged release rather than a moving branch. MQL5, TradingView Pine scripts and forum discussions are useful evidence of practice, not automatic evidence of historical priority or correctness.
    5. Open each link and inspect its destination. A redirect, login screen, soft 404 or unrelated PDF is not verification. Distinguish metadata checked from full text read. Record actual access dates in `urldate` for online records; do not fabricate dates. A paywalled abstract may verify a title, not an unseen derivation. If offline, use verifiable local evidence, flag unresolved items and remove claims that depend on them.
    6. Deduplicate by DOI, then by work, edition, year and author. Keep materially different versions separate. Match every in-text citation to a reference and BibTeX key, and every listed entry to a real use. Avoid padding with unused sources. Cite technical claims where made. Cite brief direct quotations with a page or section/paragraph locator; otherwise paraphrase and identify the source.
    
    ## BibTeX conventions
    
    Use [the commented field patterns](../templates/references.bib) as guidance. Replace all instructional text and omit unknown optional fields. Prefer broadly compatible `@book`, `@article`, `@incollection`, `@inproceedings`, `@techreport` and `@misc` entries. Use `@misc` with `howpublished`, `note` and `url` for posts, software or scripts when classic BibTeX compatibility matters.
    
    - Stable keys such as `SurnameYearShortTitle`; add a meaningful suffix for editions or same-year works. Keys are unique inside the article. Use `Family, Given and Family, Given`; protect a corporate author or handle with another brace pair. Preserve spelling and diacritics.
    - Keep titles in their original language and protect case-sensitive tokens (`{RSI}`, `{MQL5}`, `{FFT}`) with braces. Use `pages = {23--29}`, a numeric `year`, `month = sep` when known, and a bare DOI in `doi`. Store full permanent URLs in `url`. Put access dates in ISO `YYYY-MM-DD`. Never use an access year as the publication year.
    - Escape TeX special characters in text fields (`\&`, `\%`, `\_`); don't corrupt URL or DOI strings. Use balanced braces, commas between fields and no duplicate fields. Validate with an available BibTeX parser or check the structure explicitly. Preserve unknown dates as unknown rather than inserting dummy years.
    
    ## Render APA 7 in Markdown
    
    Validate records before rendering. Parse brace-delimited names and nested title protection, not just lines split on commas. For an authored or edited book check author or editor, title, publisher and year; for a periodical check author, article title, journal and year, then volume, issue and page range or article number where assigned. For a chapter or conference paper add the containing title and applicable editors and publisher. For online records retain the creator, title or identifying text, date when available, medium, host and stable locator. Preserve full post dates for the rendered reference, using `day` alongside `month` and `year` where needed. For a repository include release or commit in `note` and link to that version. Missing information is not permission to fill a field with a guess.
    
    Use `Author (year)` or `(Author, year)`, both surnames for two authors (`and` in prose, `&` in parentheses), first surname plus `et al.` for three or more unless ambiguous. Use `n.d.` for undated works. Order combined parenthetical citations alphabetically, separated by semicolons. For the same authors and year, order by title and use `a`, `b`, etc. consistently. List surnames and initials for up to 20 authors; for 21 or more show the first 19, an ellipsis, then the last. Alphabetize by author, then chronology for identical authors.
    
    Patterns below are **field descriptions**, not sources. Use sentence case for work titles, preserve proper nouns, and retain the journal's title capitalization. Italicize standalone works, journal titles and volume numbers; don't italicize the issue. Render the DOI as a link beginning `https://doi.org/` and omit a closing period after a DOI or URL.
    
    | Work | Reference pattern |
    |---|---|
    | Book | Author, A. A. (Year). *Title: Subtitle* (2nd ed.). Publisher. DOI |
    | Chapter | Author, A. A. (Year). Chapter title. In B. B. Editor (Ed.), *Book title* (pp. xx–yy). Publisher. DOI |
    | Journal | Author, A. A., & Author, B. B. (Year). Article title. *Journal Title, volume*(issue), xx–yy. DOI |
    | Magazine | Author, A. A. (Year, Month). Article title. *Magazine Title, volume*(issue), xx–yy. URL |
    | Proceedings | For published proceedings use the chapter or journal pattern as appropriate. For a presentation give the full dates, *title* [Conference presentation], event, location and URL. |
    | Web page | Author or organization. (Year, Month Day). *Page title*. Site name. URL. Omit site name if identical to author. |
    | Forum or comment | Name or handle. (Year, Month Day). *Post title or first 20 words* [Online forum post]. Forum. Permalink. Identify a comment as such and name the thread. |
    | Software, repository, MQL5 or Pine | Creator. (Year). *Title* (Version) [Computer software] or [Source code]. Repository or platform. DOI or permanent URL. For a dated explanatory article use the web-page pattern instead. |
    
    Show a retrieval date in the rendered APA list only for unarchived material intended to change. Keep routine checks in BibTeX, not an extra “last accessed” suffix on every journal entry. Link directly to the primary work. If only a secondary discussion was available, identify it as such and cite the work actually consulted.
    
    ## Covers and provenance
    
    Look for the exact edition or issue in supplied material, the publisher's catalog or an authorized archive. Prefer a permitted local image and verify reuse terms. Save under `assets/cover-<key>.<ext>` using the actual image format. Keep a modest size and natural aspect ratio; caption with edition/issue, credit, source and applicable license. Identify the bibliographic work separately from the source of its cover when necessary. Do not hotlink, invent a replica, wrap a remote image in SVG or substitute the wrong edition. If rights, source or match cannot be established, omit the image and give the verified catalog link instead. Generated conceptual diagrams and chart exports remain SVG.
    # Editorial structure of an entry
    
    Use the [article skeleton](../templates/description.md) for the shared headings and order. Keep the subject, not the writer's investigation, at the center. For each section identify what a reader arriving directly there needs to know. Cross-reference earlier definitions rather than repeating a derivation. Add descriptive subsections for genuine variants or multiple outputs. Do not make up a historical origin, parameter or measurement to fill a heading.
    
    ## Definition and provenance
    
    Start with the accepted full name, abbreviation, class, input, operation and output with units or range. Say what a value at time $t$ represents, including whether it can change retrospectively. Name the variant when it affects interpretation. For a family, explain what is common before distinguishing members.
    
    In **History and development**, distinguish the underlying mathematical technique, its adaptation to trading, first documented publication, and subsequent revisions or ports. Give dates, titles and locators with citations. Distinguish a motivation stated by the author from a later interpretation. If priority is unknown, report the earliest source actually verified and the limits of that evidence. Omit biography unrelated to the method.
    
    ## Practical meaning and intuition
    
    In **Purpose and trading applications**, state answerable questions in market terms. Pair each with an observable quantity, the comparison a trader makes and a boundary on inference. For instance, a local trend estimate, a measure of recent directional imbalance and an estimate of periodicity are different quantities even when their plotted lines turn together. Identify the instrument, sample interval, window, component and when the reading becomes available. Show a successful reading and a misleading or ambiguous case, preferably in the same market figure. Describe conventions rather than prescribing trades. State what additional evidence would be needed to assess a strategy.
    
    In **Intuition**, connect the operation to an accessible model before introducing the formal derivation. Map a physical analogy to variables and predict a visible effect. Add a conceptual or philosophical distinction that changes the reading: measurement versus underlying process, persistence versus prediction, or the information lost when many histories produce the same value. Explain where each comparison fails. Avoid a forced metaphor or unrelated quotation. Use a diagram when a reader would otherwise have to imagine several interacting quantities.
    
    ## Reproducible specification
    
    In **Parameters**, distinguish input selection, mathematical controls and purely visual settings. Give each control's public name, symbol, units, valid values, conditional restrictions, default or required status, and the consequence of increasing or decreasing it. Separate published suggestions from implementation defaults and experimental choices. Use a table for several controls and prose for one or two. Explain coupled parameters and cite the corresponding figure, even when it appears later. Do not imply an optimal setting from one chart.
    
    In **Mathematical formulation**, follow the [derivation guidance](mathematics.md). Include all stages needed to compute the reported outputs, including initialization and exceptional branches. Keep the defining equations and the meaning of each stage in the body. If the original and implemented versions differ, identify which is plotted and state the consequence of the difference. Code listings and API inventories are not substitutes for mathematics.
    
    ## Behavior and limits
    
    Retain **Step response** and **Frequency response** for every class. Give the stimulus, settings, expected effect, measured effect and explanation in each. For a quantity for which the classical analysis is undefined, say why and present the corresponding controlled experiment. Cross-reference the same parameter cases throughout. For parameter-free methods, vary the stimulus and identify what stayed fixed.
    
    In **Interpretation and limitations**, reconcile the market and controlled experiments. Explain what an increase, crossing, extremum or change in color can and cannot mean. Address confounding inputs, warmup, sampling, latency, unstable regions, revision of past values and related methods only where relevant. Prefer a counterexample or limiting case over a generic warning. End with the limits of the measurement, not a verdict on the indicator's worth.
    
    Place **References** before any appendices. Link `references.bib` and list the works cited throughout, including appendices and figures. Give each optional appendix a letter and descriptive title; link to it at the point of use. Remove empty scaffolding and instructional text.
    # Language of the encyclopedia
    
    Write for a trader who understands algebra, returns and price charts but may not know what a pole, passband or spectral estimator is. Be precise enough for a researcher to reconstruct the method. A reader looking up one section should find a definition, an explanation and evidence without retracing the author's investigation.
    
    ## Stance and organization
    
    - Begin with a declarative definition, not an epigraph, market anecdote, puzzle, author portrait or question to the reader. Do not stage a discovery. Organize information by subject, not the order in which sources were found.
    - Prefer active verbs with the process as subject: “The normalization removes the amplitude scale.” Use the passive when the operation matters more than the actor. Use names for historical agency. Avoid first-person narration, editorial “we”, conversational asides, jokes, rhetorical suspense and direct instructions to trade.
    - Give the central claim first. Follow with the mechanism, observation or derivation that warrants it, then its boundary. Vary the order when an unfamiliar concept needs an example first. Do not turn this into a repeated paragraph formula.
    - Use present tense for definitions and reproducible properties, past tense for dated developments, and conditional language for effects that depend on data or assumptions. State a mathematical identity directly; do not hedge it as a possibility. Do not promote an observed tendency into a guarantee.
    - Use short descriptive headings. Front-load the discriminating terms: “Initialization with a finite window”, not “A closer look”. Refer to figures and equations by number or name, not by screen position. Avoid filler introductions and recaps.
    
    ## Technical vocabulary
    
    Give the full term before its abbreviation. Use one preferred name thereafter, noting historical synonyms once. Distinguish the indicator, its time series, its plotted representation and a rule based on it. Say whether “period” means window length, cycle duration or sampling interval. Use “samples” for discrete delays; convert to elapsed time only when justified. Keep parameters, color assignments, indices and units consistent across sections.
    
    Introduce new concepts through their effect. For example, define a spectral null as a frequency at which the ideal filter cancels the sinusoidal input; show cancellation, then give the formal condition. Define terms before using them as explanations. Avoid nested nominalizations and excessive qualifiers. A technical entry can be readable without sounding conversational.
    
    Replace unbounded adjectives with comparisons: specify the baseline, quantity, direction, units, conditions and magnitude. “Faster” might mean earlier threshold crossing, shorter rise time or less phase delay. “Significant” requires a stated statistical meaning or a specific practical consequence. Give enough digits to reproduce the observation, not the full floating-point representation.
    
    ## Evidence and analogy
    
    Use distinct language for distinct evidence: “The author proposed …” with a citation; “Substitution gives …” with the decisive step; “In Figure 2 …” with the stimulus and observation. Identify exceptions, competing variants and uncertainty at the point where they affect the claim. A paper describing intended use is not a performance test. State what the computation reveals, what the trader might infer, and why that inference can fail.
    
    Use physical examples to explain cause and effect and philosophical distinctions to explain what can be known. A thermometer illustrates memory; a many-to-one measurement illustrates loss of information. Name the mapped quantities, derive a prediction and identify where the comparison ends. An analogy cannot establish causality, historical intent or profitability. Avoid decorative quotations and personifying an indicator as knowing or deciding.
    
    ## Editing pass
    
    Read the lead, headings, figure captions and conclusion independently. They should describe the same method and variant. Then read a middle section in isolation. Resolve ambiguous pronouns, unexplained symbols, unexplained jumps in the algebra, dangling cross-references and statements that require hovering over a chart. Remove stock phrases such as “in today's dynamic markets”, “it is important to note”, “clearly” and “powerful tool”. Compare the [worked passages](../examples/writing-examples.md) for tone, not wording to copy.
    # Mathematics of a reproducible specification
    
    Introduce the operation in words. Define symbols before using them. Use `$...$` inline and `$$` on separate lines around display equations, with blank lines outside. Keep TeX portable; avoid custom macros and raw HTML around mathematics. Label only equations the reader must find again. Render-check subscripts, minus signs, vertical bars in tables, aligned equations and units.
    
    ## A derivation, not a transcription
    
    Set $t$ to a sample index, $x_t$ to the chosen input and $y_t$ to an output. State whether the latest sample is included. Give the batch definition when useful, derive the streaming recurrence, then identify its initial conditions. Explain what each algebraic step buys. Match the actual code's seed, finite window, rounding, clipping and exceptional branches. Separate a steady-state approximation from an exact finite-history result.
    
    For example, an equally weighted trailing mean of length $N$ has
    
    $$
    y_t=\frac{1}{N}\sum_{k=0}^{N-1}x_{t-k},\qquad
    y_t-y_{t-1}=\frac{x_t-x_{t-N}}{N}.
    $$
    
    The overlapping terms cancel. A rising mean indicates that the incoming observation exceeds the departing one, not necessarily the preceding one. On $x_t=a+bt$, summing the indices gives $y_t=a+b(t-(N-1)/2)$ after priming. The delay is measured in samples, not automatically minutes.
    
    For a multistage indicator, name each intermediate series and give the order of updates. Specify which states use $t-1$ and which already include the current observation. Distinguish sums from averages, population from sample scaling, and a normalization over bins from one over time. Show the mapping from the intermediate value to every output, including bands or color values. Use piecewise notation for meaningful exceptional cases. State what a missing input does to the state and how the first valid index is counted.
    
    For long derivations, give the assumptions, starting equation, decisive identity, final result and practical consequence in the main section. Put the complete intervening algebra in a named appendix, reuse the same notation and link in both directions. Use `\begin{aligned}` inside `$$` for multiline work; keep explanations outside display blocks. A proof of a steady-state result does not specify the startup algorithm.
    
    ## A useful physics analogy has a failure boundary
    
    For a leaky update $y_t=(1-\alpha)y_{t-1}+\alpha x_t$, identify $x$ with a driving temperature, $y$ with a thermometer and $1-\alpha$ with the fraction of the previous discrepancy retained. A fixed input gives geometric relaxation. For $0<\alpha<1$, matching that fraction to $e^{-\Delta t/\tau}$ yields $\tau=-\Delta t/\log(1-\alpha)$. A clock-time interpretation needs uniform sampling. This is a model of **measurement memory**. It supplies no physical law forcing prices to coast through a turn.
    
    Other productive contrasts: interference versus a spectral estimator's resolving power; position versus a noisy finite-difference velocity; a feedback controller versus a filter observing a market it doesn't control. A smoothed series may look inertial even after an instantaneous price jump. Ask which apparent property belongs to the instrument and which to the market.
    
    ## Checks worth a sentence
    
    - Test a constant, ramp, impulse or short hand-worked sequence. Check dimensions: returns versus prices, variance versus deviation, degrees versus radians, cycles/sample versus samples/cycle.
    - For weights $h_k$, the sum gives the constant-input gain if the series converges. For a normalized causal smoother, the cumulative weights give the unit-step response. Negative weights permit overshoot; they do not guarantee it.
    - For nonlinear operations, keep denominator and saturation branches explicit. An algebraic cancellation may not apply at zero. For a spectrum distinguish a display transformation from the quantity used to estimate the dominant period.
    - Explain the distinction between lag relative to a ramp, phase delay and group delay. Move a long transform or stability calculation into an appendix, but retain its assumptions, one decisive step and the practical consequence in the main text.
    # Figure design for comparable entries
    
    Plan a small set of experiments that lets readers compare indicators without confusing different inputs, time scales or normalization. For each figure specify the question, input and visible interval, exact settings, what stays fixed, output units and one quantity to verify. Name a result that would contradict the proposed explanation. Predictions belong in the plan, measurements in the article.
    
    ## Required evidence
    
    | Reader's question | Experiment | Typical record |
    |---|---|---|
    | How is the reading used, and when can it mislead? | [Market study](indicator-study.md) with input and relevant outputs aligned in time; identify two contrasting intervals. | `s01` |
    | What changes with a parameter? | Compare settings on identical data. Reuse another figure if the comparison is legible; otherwise dedicate a panel or chart. | `s01` or another study |
    | What survives a permanent change? | [Step-up experiment](step-response.md) after priming. Include the input, initial response and tail. | `s02` |
    | Which periodic movements affect the result? | [Linear response](frequency-response.md) or measured responses to [controlled periodic inputs](synthetic-data.md). | `fr01` or `s03` onward |
    
    These are example stems, not permission to replace files. Reserve unused numbers after inspecting the destination. Keep each numbered settings file with its matching HTML and SVG. Use descriptive, non-numbered filenames for recipes and original diagrams. Figure numbers follow the reading order and need not equal file numbers.
    
    ## Choose controls by indicator family
    
    - **Fixed smoothers and differences:** contrast response time and rejection, not smoothness and purported predictive accuracy. For a differentiator include a ramp and a slope change when these clarify a transient.
    - **Adaptive filters:** compare the same underlying move after different noise or volatility histories; expose the effective length if available. Keep any random seed fixed for parameter comparisons.
    - **Oscillators:** contrast sustained one-sided changes with alternating changes. Show threshold occupancy, not just the first crossing. Verify the flat-input branch.
    - **Bands and volatility:** separate location from dispersion. Compare an isolated jump with a sustained change in dispersion at a fixed mean. Do not infer a probability of containment from a single chart.
    - **Period estimates and heatmaps:** show the period axis, units, normalization, gradient and missing values. Use matched tones, sweep or mixture. Analyze a dominant-period line separately from color intensity. A brighter ridge need not imply more absolute power.
    - **OHLC, volume and quotes:** use compatible records. Compare different ranges or volumes while holding closes fixed, or vary the spread at constant midpoint. Never reconstruct a supposed market high or low from a trade close. If suitable market observations are unavailable, request them or label the entry incomplete; synthetic data must not stand in for observed trades without disclosure.
    
    Start with a documented setting or a declared baseline. Add short and long settings or contrasting modes inside the valid domain. Change one control at a time, then examine relevant interactions. Hold the dataset, initialization, selection, axis limits and visual encoding fixed when comparing panels. Use common scales for like units, separate panes otherwise. State when independent normalization prevents a direct magnitude comparison. Keep each setting's color and line pattern stable; do not rely on hue or hover alone.
    
    ## Original conceptual SVGs
    
    Add an illustration when a diagram explains a relationship better than another time series. Examples: adjacent windows sharing all but two observations; two gain/loss accumulators entering a ratio; a vector polygon showing sinusoidal cancellation; the mapping from lags to period bins. Draw the specific construction, not a decorative icon. If the diagram uses computed quantities, obtain coordinates from the stated values and verify them. Label qualitative diagrams as schematics.
    
    Write a standalone `assets/<descriptive-name>.svg` with `xmlns`, explicit width, height and `viewBox`, a meaningful `<title>` and `<desc>`, local paths/shapes/text, and an explicit dark background. Use generous margins and legible, high-contrast labels. Keep indices, arrow directions, scales and symbols consistent with the mathematics. Do not require scripts, remote fonts, network images, JavaScript math rendering or external stylesheets. Do not wrap a screenshot in SVG. For historical covers use the [provenance rules](bibliography.md) instead.
    
    ## Placement and captions
    
    Introduce the question, show the figure near the claim, then explain which feature supports the interpretation and which alternative remains possible. Use concise alt text conveying the important relationship rather than repeating the caption. Number charts, diagrams and covers consistently. Provide the dataset or source, interval or stimulus, settings, plotted units, transformations and necessary qualifications in the caption or immediate context.
    
    ```md
    ![The ten-sample mean reaches the new level before the forty-sample mean.](assets/s02.svg)
    
    *Figure 2. Trailing means of 10, 20 and 40 samples after a step from 100 to 110 at index 128. Dates label synthetic observations.* [Interactive chart](assets/s02.html)
    ```
    
    Use only the filenames and measurements actually present. The HTML is a local viewer, not a promise of a hosted interactive service. Inspect the SVG separately at full size and article width; reject clipped text, misleading interpolation, missing layers or a comparison that only works on hover.
    It is well understood that white noise has no correlation in time, and random walk (Brownian motion) noise has no correlation between increments. Brownian walks can be generated from a function where the spectral density is proportional to $1/F^ {\alpha}$, where $F$ is frequency, $\alpha$ is a power law, and $\alpha = 1$ generally signifies “long memory,” as I will describe in Chapter 8. Thus, $1/F$ noise is synonymous with long-range dependence. Integration of noise increases the exponent $\alpha$ by $2$, whereas the inverse operation of differentiation decreases it by $2$. Therefore, $1/F^ {\alpha}$ noise cannot be obtained by the simple procedure of integration or of differentiation of such convenient signals. The widespread occurrence of signals exhibiting such behavior suggests that a generic mathematical explanation might exist. The ubiquity of $1/F^ {\alpha}$ noise is one of the oldest puzzles of contemporary physics and science in general.
    
    Figure 6.1: displays some time series and, in the same colors, their associated power spectra. Such time series arise in many natural systems. Power spectra are plotted in log-log coordinates, as is customary, because
    
    $$\begin{aligned}
    \log(S(F)) &= \log(\text{constant} / F^{\alpha}) \\
    &= \alpha \log(F) + \log(\text{constant})
    \end{aligned}$$
    
    
    **Figure 6.1** *Time Series and Spectral Densities for Several Kinds of Noise*
    
    In other words, the logarithmic transform renders the $1/F^ {\alpha}$ power spectrum a straight line whose slope, $−\alpha$, can be easily estimated. Clearly, for such natural systems, observed by humans, neither arbitrarily small nor arbitrarily large frequencies can be recorded. These models are simply relevant to physically plausible situations.
    
    ## Original book: spectral dilation motivation
    
    *“The cycle swings are getting bigger,” said Tom expansively.*
    
    Linear system theory teaches that any problem can be divided into three “boxes”: an input box, a transfer box, and an output box. The transfer box can be as complex as desired and can be composed of many less complex boxes wired together. For this reason, I assumed that if I applied a filter to input data the output would contain only frequency components defined by the filter. I have certainly been aware of the fractal nature of market data and the log spiral used by Fibonaccians, but it just did not oc- cur to me that the concept would extend to the frequency range of swing- trading filters.
    
    I coined the term Spectral Dilation to encapsulate the significance of the effect. This effect has a profound influence on all technical indicators and is commonly neglected because these indicators are not viewed from the perspective of their frequency content. The interpretation of common indicators such as the relative strength index (RSI) or Stochastic are described with the frequency distortions of Spectral Dilation imbedded in the output.
    
    ## Related book indicator: Even Better Sinewave
    
    This complete mathematical description and listing are included to show why the related book indicator is not Universal Oscillator. Duration controls a recursive high-pass, smoothing stays at 10 bars, and normalization uses three-bar RMS rather than a decaying peak.
    
    The original Sinewave Indicator was created by seeking the dominant cycle phase angle that had the best correlation between the price data and a theoretical dominant cycle sine wave. The Even Better Sinewave Indicator skips all the cycle measurements completely and relies on a strong normalization of the waveform at the output of a modified roofing filter. The modified roofing filter uses a single-pole high-pass filter to deliberately retain the longer-period trend components. The single-pole high-pass filter basically levels the amplitude of all the cycle components that would otherwise be larger with longer wavelengths due to Spectral Dilation. Therefore, when the waveform is normalized to the power in the waveform over a short period of time, the longer wavelength contributions tend to be an indication to stay in a trade when the market is in a trend.
    
    The Even Better Sinewave Indicator works extraordinarily well when the market is in a trend mode. This means that the spectacular failures of most swing wave indicators are mitigated when the expected price turning point does not occur.
    
    Although I have not studied it extensively, it appears that the Even Better Sinewave Indicator works well on futures intraday data. It takes a position in the correct direction and tends to stay with the good trades without excessive whipsawing.
    
    $$f_t=c_1(w_t+w_{t-1})/2+c_2f_{t-1}+c_3f_{t-2},$$
    
    $$P_t=\max(0.991P_{t-1},|f_t|),\qquad U_t=f_t/P_t\text{ if }P_t\ne0.$$
    
    The first three filtered values are explicitly zero. The peak is explicitly seeded to **1e-7 on bar 1**, then decays on every accepted bar before comparison. This seed matters on tiny signals; it must not be removed or replaced by a continuing epsilon floor. The previous Universal value is retained if peak is exactly zero.
    
    For a standalone finite sequence, store the first two real raw prices with zero white-noise values. Compute and retain the first real white-noise value on **bar 3**, while still forcing that bar's filter to zero. Bar 4 uses both bar 4 and bar 3 white-noise values in the normal filter recurrence. Hide bars 1–3 as NaN and expose bar 4. This NaN visibility convention is declared by the master; the original plots those zeros and relies on platform price prehistory. The calculations from bar 4 preserve its explicit startup conditions without requiring prices before the supplied sequence.
    
    ✓ • 0ms

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/references/{description-structure,writing-style}.md; tail -10 notes/indicators/shared/skills/indicator-description/references/bibliography.md
    # Editorial structure of an entry
    
    Use the [article skeleton](../templates/description.md) for the shared headings and order. Keep the subject, not the writer's investigation, at the center. For each section identify what a reader arriving directly there needs to know. Cross-reference earlier definitions rather than repeating a derivation. Add descriptive subsections for genuine variants or multiple outputs. Do not make up a historical origin, parameter or measurement to fill a heading.
    
    ## Definition and provenance
    
    Start with the accepted full name, abbreviation, class, input, operation and output with units or range. Say what a value at time $t$ represents, including whether it can change retrospectively. Name the variant when it affects interpretation. For a family, explain what is common before distinguishing members.
    
    In **History and development**, distinguish the underlying mathematical technique, its adaptation to trading, first documented publication, and subsequent revisions or ports. Give dates, titles and locators with citations. Distinguish a motivation stated by the author from a later interpretation. If priority is unknown, report the earliest source actually verified and the limits of that evidence. Omit biography unrelated to the method.
    
    ## Practical meaning and intuition
    
    In **Purpose and trading applications**, state answerable questions in market terms. Pair each with an observable quantity, the comparison a trader makes and a boundary on inference. For instance, a local trend estimate, a measure of recent directional imbalance and an estimate of periodicity are different quantities even when their plotted lines turn together. Identify the instrument, sample interval, window, component and when the reading becomes available. Show a successful reading and a misleading or ambiguous case, preferably in the same market figure. Describe conventions rather than prescribing trades. State what additional evidence would be needed to assess a strategy.
    
    In **Intuition**, connect the operation to an accessible model before introducing the formal derivation. Map a physical analogy to variables and predict a visible effect. Add a conceptual or philosophical distinction that changes the reading: measurement versus underlying process, persistence versus prediction, or the information lost when many histories produce the same value. Explain where each comparison fails. Avoid a forced metaphor or unrelated quotation. Use a diagram when a reader would otherwise have to imagine several interacting quantities.
    
    ## Reproducible specification
    
    In **Parameters**, distinguish input selection, mathematical controls and purely visual settings. Give each control's public name, symbol, units, valid values, conditional restrictions, default or required status, and the consequence of increasing or decreasing it. Separate published suggestions from implementation defaults and experimental choices. Use a table for several controls and prose for one or two. Explain coupled parameters and cite the corresponding figure, even when it appears later. Do not imply an optimal setting from one chart.
    
    In **Mathematical formulation**, follow the [derivation guidance](mathematics.md). Include all stages needed to compute the reported outputs, including initialization and exceptional branches. Keep the defining equations and the meaning of each stage in the body. If the original and implemented versions differ, identify which is plotted and state the consequence of the difference. Code listings and API inventories are not substitutes for mathematics.
    
    ## Behavior and limits
    
    Retain **Step response** and **Frequency response** for every class. Give the stimulus, settings, expected effect, measured effect and explanation in each. For a quantity for which the classical analysis is undefined, say why and present the corresponding controlled experiment. Cross-reference the same parameter cases throughout. For parameter-free methods, vary the stimulus and identify what stayed fixed.
    
    In **Interpretation and limitations**, reconcile the market and controlled experiments. Explain what an increase, crossing, extremum or change in color can and cannot mean. Address confounding inputs, warmup, sampling, latency, unstable regions, revision of past values and related methods only where relevant. Prefer a counterexample or limiting case over a generic warning. End with the limits of the measurement, not a verdict on the indicator's worth.
    
    Place **References** before any appendices. Link `references.bib` and list the works cited throughout, including appendices and figures. Give each optional appendix a letter and descriptive title; link to it at the point of use. Remove empty scaffolding and instructional text.
    # Language of the encyclopedia
    
    Write for a trader who understands algebra, returns and price charts but may not know what a pole, passband or spectral estimator is. Be precise enough for a researcher to reconstruct the method. A reader looking up one section should find a definition, an explanation and evidence without retracing the author's investigation.
    
    ## Stance and organization
    
    - Begin with a declarative definition, not an epigraph, market anecdote, puzzle, author portrait or question to the reader. Do not stage a discovery. Organize information by subject, not the order in which sources were found.
    - Prefer active verbs with the process as subject: “The normalization removes the amplitude scale.” Use the passive when the operation matters more than the actor. Use names for historical agency. Avoid first-person narration, editorial “we”, conversational asides, jokes, rhetorical suspense and direct instructions to trade.
    - Give the central claim first. Follow with the mechanism, observation or derivation that warrants it, then its boundary. Vary the order when an unfamiliar concept needs an example first. Do not turn this into a repeated paragraph formula.
    - Use present tense for definitions and reproducible properties, past tense for dated developments, and conditional language for effects that depend on data or assumptions. State a mathematical identity directly; do not hedge it as a possibility. Do not promote an observed tendency into a guarantee.
    - Use short descriptive headings. Front-load the discriminating terms: “Initialization with a finite window”, not “A closer look”. Refer to figures and equations by number or name, not by screen position. Avoid filler introductions and recaps.
    
    ## Technical vocabulary
    
    Give the full term before its abbreviation. Use one preferred name thereafter, noting historical synonyms once. Distinguish the indicator, its time series, its plotted representation and a rule based on it. Say whether “period” means window length, cycle duration or sampling interval. Use “samples” for discrete delays; convert to elapsed time only when justified. Keep parameters, color assignments, indices and units consistent across sections.
    
    Introduce new concepts through their effect. For example, define a spectral null as a frequency at which the ideal filter cancels the sinusoidal input; show cancellation, then give the formal condition. Define terms before using them as explanations. Avoid nested nominalizations and excessive qualifiers. A technical entry can be readable without sounding conversational.
    
    Replace unbounded adjectives with comparisons: specify the baseline, quantity, direction, units, conditions and magnitude. “Faster” might mean earlier threshold crossing, shorter rise time or less phase delay. “Significant” requires a stated statistical meaning or a specific practical consequence. Give enough digits to reproduce the observation, not the full floating-point representation.
    
    ## Evidence and analogy
    
    Use distinct language for distinct evidence: “The author proposed …” with a citation; “Substitution gives …” with the decisive step; “In Figure 2 …” with the stimulus and observation. Identify exceptions, competing variants and uncertainty at the point where they affect the claim. A paper describing intended use is not a performance test. State what the computation reveals, what the trader might infer, and why that inference can fail.
    
    Use physical examples to explain cause and effect and philosophical distinctions to explain what can be known. A thermometer illustrates memory; a many-to-one measurement illustrates loss of information. Name the mapped quantities, derive a prediction and identify where the comparison ends. An analogy cannot establish causality, historical intent or profitability. Avoid decorative quotations and personifying an indicator as knowing or deciding.
    
    ## Editing pass
    
    Read the lead, headings, figure captions and conclusion independently. They should describe the same method and variant. Then read a middle section in isolation. Resolve ambiguous pronouns, unexplained symbols, unexplained jumps in the algebra, dangling cross-references and statements that require hovering over a chart. Remove stock phrases such as “in today's dynamic markets”, “it is important to note”, “clearly” and “powerful tool”. Compare the [worked passages](../examples/writing-examples.md) for tone, not wording to copy.
    | Proceedings | For published proceedings use the chapter or journal pattern as appropriate. For a presentation give the full dates, *title* [Conference presentation], event, location and URL. |
    | Web page | Author or organization. (Year, Month Day). *Page title*. Site name. URL. Omit site name if identical to author. |
    | Forum or comment | Name or handle. (Year, Month Day). *Post title or first 20 words* [Online forum post]. Forum. Permalink. Identify a comment as such and name the thread. |
    | Software, repository, MQL5 or Pine | Creator. (Year). *Title* (Version) [Computer software] or [Source code]. Repository or platform. DOI or permanent URL. For a dated explanatory article use the web-page pattern instead. |
    
    Show a retrieval date in the rendered APA list only for unarchived material intended to change. Keep routine checks in BibTeX, not an extra “last accessed” suffix on every journal entry. Link directly to the primary work. If only a secondary discussion was available, identify it as such and cite the work actually consulted.
    
    ## Covers and provenance
    
    Look for the exact edition or issue in supplied material, the publisher's catalog or an authorized archive. Prefer a permitted local image and verify reuse terms. Save under `assets/cover-<key>.<ext>` using the actual image format. Keep a modest size and natural aspect ratio; caption with edition/issue, credit, source and applicable license. Identify the bibliographic work separately from the source of its cover when necessary. Do not hotlink, invent a replica, wrap a remote image in SVG or substitute the wrong edition. If rights, source or match cannot be established, omit the image and give the verified catalog link instead. Generated conceptual diagrams and chart exports remain SVG.
    ✓ • 0ms

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/references/mathematics.md; head -14 notes/indicators/shared/skills/indicator-description/references/illustration-planning.md; cat notes/indicators/shared/data/ant-settings.json; cat ts/indicators/john-ehlers/universal-oscillator/{params,universal-oscillator}.ts
    # Mathematics of a reproducible specification
    
    Introduce the operation in words. Define symbols before using them. Use `$...$` inline and `$$` on separate lines around display equations, with blank lines outside. Keep TeX portable; avoid custom macros and raw HTML around mathematics. Label only equations the reader must find again. Render-check subscripts, minus signs, vertical bars in tables, aligned equations and units.
    
    ## A derivation, not a transcription
    
    Set $t$ to a sample index, $x_t$ to the chosen input and $y_t$ to an output. State whether the latest sample is included. Give the batch definition when useful, derive the streaming recurrence, then identify its initial conditions. Explain what each algebraic step buys. Match the actual code's seed, finite window, rounding, clipping and exceptional branches. Separate a steady-state approximation from an exact finite-history result.
    
    For example, an equally weighted trailing mean of length $N$ has
    
    $$
    y_t=\frac{1}{N}\sum_{k=0}^{N-1}x_{t-k},\qquad
    y_t-y_{t-1}=\frac{x_t-x_{t-N}}{N}.
    $$
    
    The overlapping terms cancel. A rising mean indicates that the incoming observation exceeds the departing one, not necessarily the preceding one. On $x_t=a+bt$, summing the indices gives $y_t=a+b(t-(N-1)/2)$ after priming. The delay is measured in samples, not automatically minutes.
    
    For a multistage indicator, name each intermediate series and give the order of updates. Specify which states use $t-1$ and which already include the current observation. Distinguish sums from averages, population from sample scaling, and a normalization over bins from one over time. Show the mapping from the intermediate value to every output, including bands or color values. Use piecewise notation for meaningful exceptional cases. State what a missing input does to the state and how the first valid index is counted.
    
    For long derivations, give the assumptions, starting equation, decisive identity, final result and practical consequence in the main section. Put the complete intervening algebra in a named appendix, reuse the same notation and link in both directions. Use `\begin{aligned}` inside `$$` for multiline work; keep explanations outside display blocks. A proof of a steady-state result does not specify the startup algorithm.
    
    ## A useful physics analogy has a failure boundary
    
    For a leaky update $y_t=(1-\alpha)y_{t-1}+\alpha x_t$, identify $x$ with a driving temperature, $y$ with a thermometer and $1-\alpha$ with the fraction of the previous discrepancy retained. A fixed input gives geometric relaxation. For $0<\alpha<1$, matching that fraction to $e^{-\Delta t/\tau}$ yields $\tau=-\Delta t/\log(1-\alpha)$. A clock-time interpretation needs uniform sampling. This is a model of **measurement memory**. It supplies no physical law forcing prices to coast through a turn.
    
    Other productive contrasts: interference versus a spectral estimator's resolving power; position versus a noisy finite-difference velocity; a feedback controller versus a filter observing a market it doesn't control. A smoothed series may look inertial even after an instantaneous price jump. Ask which apparent property belongs to the instrument and which to the market.
    
    ## Checks worth a sentence
    
    - Test a constant, ramp, impulse or short hand-worked sequence. Check dimensions: returns versus prices, variance versus deviation, degrees versus radians, cycles/sample versus samples/cycle.
    - For weights $h_k$, the sum gives the constant-input gain if the series converges. For a normalized causal smoother, the cumulative weights give the unit-step response. Negative weights permit overshoot; they do not guarantee it.
    - For nonlinear operations, keep denominator and saturation branches explicit. An algebraic cancellation may not apply at zero. For a spectrum distinguish a display transformation from the quantity used to estimate the dominant period.
    - Explain the distinction between lag relative to a ramp, phase delay and group delay. Move a long transform or stability calculation into an appendix, but retain its assumptions, one decisive step and the practical consequence in the main text.
    # Figure design for comparable entries
    
    Plan a small set of experiments that lets readers compare indicators without confusing different inputs, time scales or normalization. For each figure specify the question, input and visible interval, exact settings, what stays fixed, output units and one quantity to verify. Name a result that would contradict the proposed explanation. Predictions belong in the plan, measurements in the article.
    
    ## Required evidence
    
    | Reader's question | Experiment | Typical record |
    |---|---|---|
    | How is the reading used, and when can it mislead? | [Market study](indicator-study.md) with input and relevant outputs aligned in time; identify two contrasting intervals. | `s01` |
    | What changes with a parameter? | Compare settings on identical data. Reuse another figure if the comparison is legible; otherwise dedicate a panel or chart. | `s01` or another study |
    | What survives a permanent change? | [Step-up experiment](step-response.md) after priming. Include the input, initial response and tail. | `s02` |
    | Which periodic movements affect the result? | [Linear response](frequency-response.md) or measured responses to [controlled periodic inputs](synthetic-data.md). | `fr01` or `s03` onward |
    
    These are example stems, not permission to replace files. Reserve unused numbers after inspecting the destination. Keep each numbered settings file with its matching HTML and SVG. Use descriptive, non-numbered filenames for recipes and original diagrams. Figure numbers follow the reading order and need not equal file numbers.
    {
      "data": {
        "dataTimeZone": "local",
        "file": "./ant.csv",
        "type": "trade",
        "delimiter": ";",
        "hasHeader": false,
        "key": "ant",
        "mnemonic": "ANT@NASDAQ-GS, US03703U1079, 1min",
        "description": "Anthropic, PBC Class A Common Stock, 1 minute closing price, including global session",
        "from": null,
        "to": null,
        "last": 2048,
        "warmup": true
      },
      "layout": {
        "margin": {
          "left": 0,
          "top": 5,
          "right": 35,
          "bottom": 5
        },
        "selection": {
          "from": "2026-12-11 09:15",
          "to": "2026-12-11 16:15"
        },
        "pricePane": {
          "annotations": [
            {
              "type": "zone-daily",
              "timeZone": "local",
              "zones": [
                {
                  "from": "09:30",
                  "to": "16:00",
                  "color": "rgba(33, 150, 243, 0.07)"
                }
              ]
            },
            {
              "type": "vline-daily",
              "timeZone": "local",
              "width": 3,
              "times": [
                {
                  "time": "20:00",
                  "color": "rgba(33, 150, 243, 0.07)"
                }
              ]
            }
          ]
        },
        "width": "100%",
        "widthMin": 600,
        "axisLeft": true,
        "axisRight": false,
        "crosshair": true,
        "volumeInPricePane": true,
        "volumeLogScale": true,
        "nav": true,
        "timeTicksFormat": "%Y-%m-%d",
        "timeAnnotationFormat": "%Y-%m-%d %H:%M",
        "pricePaneHeight": 300,
        "indicatorPaneHeight": 80,
        "heatmapPaneHeight": 120,
        "interpolation": "linear"
      }
    }
    import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
    import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
    import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
    import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';
    
    /** Parameters for Ehlers' Universal Oscillator indicator (TASC January 2015). */
    export interface UniversalOscillatorParams {
        /** SuperSmoother critical period in bars (>= 2). Fractional values are supported. Default: 20. */
        bandEdge?: number;
    
        /** Bar component used by updateBar(); undefined defaults to Close. */
        barComponent?: BarComponent;
    
        /** Quote component used by updateQuote(); undefined defaults to Mid. */
        quoteComponent?: QuoteComponent;
    
        /** Trade component used by updateTrade(); undefined defaults to Price. */
        tradeComponent?: TradeComponent;
    }
    
    export type Params = UniversalOscillatorParams;
    
    /** Returns Ehlers' January 2015 default parameters. */
    export function defaultParams(): UniversalOscillatorParams {
        return {
            bandEdge: 20,
        };
    }
    
    /** Formats a numeric parameter cleanly without '-0'. */
    export function formatNumber(number: number): string {
        const normalized = Object.is(number, -0) ? 0 : number;
        return String(normalized);
    }
    
    /** Builds the mnemonic string for Universal Oscillator. */
    export function universalOscillatorMnemonic(params?: UniversalOscillatorParams): string {
        const bandEdge = params?.bandEdge ?? 20;
        const barComp = params?.barComponent ?? DefaultBarComponent;
        const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
        const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
        const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
        return `unosc(${formatNumber(bandEdge)}${compSuffix})`;
    }
    import {
        DefaultBarComponent,
        barComponentMnemonic,
    } from '../../../entities/bar-component';
    import {
        DefaultQuoteComponent,
        quoteComponentMnemonic,
    } from '../../../entities/quote-component';
    import {
        DefaultTradeComponent,
        tradeComponentMnemonic,
    } from '../../../entities/trade-component';
    import { buildMetadata } from '../../core/build-metadata';
    import { IndicatorIdentifier } from '../../core/indicator-identifier';
    import { IndicatorMetadata } from '../../core/indicator-metadata';
    import { LineIndicator } from '../../core/line-indicator';
    import { UniversalOscillatorOutput } from './output';
    import {
        UniversalOscillatorParams,
        defaultParams,
        formatNumber,
        universalOscillatorMnemonic,
    } from './params';
    
    export {
        UniversalOscillatorOutput,
        UniversalOscillatorParams,
        defaultParams,
        formatNumber,
        universalOscillatorMnemonic,
    };
    
    const SQRT_TWO = Math.sqrt(2.0);
    const MIN_BAND_EDGE = 2.0;
    const WARMUP_BARS = 3;
    const PEAK_DECAY = 0.991;
    const INITIAL_PEAK = 0.0000001;
    
    const ALLOWED_KEYS = new Set<string>([
        'bandEdge',
        'barComponent',
        'quoteComponent',
        'tradeComponent',
    ]);
    
    /** Immutable diagnostic snapshot of committed internal UNOSC state. */
    export interface UniversalOscillatorState {
        readonly acceptedSamples: number;
        readonly price1: number;
        readonly price2: number;
        readonly white1: number;
        readonly filt1: number;
        readonly filt2: number;
        readonly peak: number;
        readonly universal: number;
    }
    
    /** Resolved numeric parameters for UniversalOscillator. */
    export interface ResolvedUniversalOscillatorParams {
        readonly bandEdge: number;
    }
    
    function validateReal(candidate: unknown, name: string, minimum: number): number {
        if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate < minimum) {
            throw new Error(`${name} must be a finite real >= ${minimum}`);
        }
        return candidate;
    }
    
    function validateSample(candidate: unknown): number {
        if (typeof candidate !== 'number') {
            throw new Error('sample must be finite or NaN');
        }
        if (!Number.isFinite(candidate) && !Number.isNaN(candidate)) {
            throw new Error('sample must be finite or NaN');
        }
        return candidate;
    }
    
    /** Ehlers' Universal Oscillator bounded oscillator (UNOSC). */
    export class UniversalOscillator extends LineIndicator {
        public readonly parameters: ResolvedUniversalOscillatorParams;
        private readonly c1: number;
        private readonly c2: number;
        private readonly c3: number;
    
        private count = 0;
        private price1 = 0.0;
        private price2 = 0.0;
        private white1 = 0.0;
        private filt1 = 0.0;
        private filt2 = 0.0;
        private peak = 0.0;
        private universal = 0.0;
        private currentValue = Number.NaN;
    
        public static default(): UniversalOscillator {
            return new UniversalOscillator(defaultParams());
        }
    
        public static fromParams(params?: UniversalOscillatorParams): UniversalOscillator {
            return new UniversalOscillator(params);
        }
    
        public constructor(params?: UniversalOscillatorParams) {
            super();
    
            if (params !== undefined && params !== null) {
                if (typeof params !== 'object' || Array.isArray(params)) {
                    throw new Error('params must be an object');
                }
                for (const key of Object.keys(params)) {
                    if (!ALLOWED_KEYS.has(key)) {
                        throw new Error(`unsupported parameter '${key}'`);
                    }
                    if ((params as Record<string, unknown>)[key] === null) {
                        throw new Error(`parameter '${key}' cannot be null`);
                    }
                }
            } else if (params === null) {
                throw new Error('params cannot be null');
            }
    
            const bandEdge = validateReal(params?.bandEdge ?? 20.0, 'bandEdge', MIN_BAND_EDGE);
    
            const barComp = params?.barComponent ?? DefaultBarComponent;
            const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
            const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
            if (typeof barComp !== 'number' || barComponentMnemonic(barComp) === '??') {
                throw new Error('invalid barComponent');
            }
            if (typeof quoteComp !== 'number' || quoteComponentMnemonic(quoteComp) === '??') {
                throw new Error('invalid quoteComponent');
            }
            if (typeof tradeComp !== 'number' || tradeComponentMnemonic(tradeComp) === '??') {
                throw new Error('invalid tradeComponent');
            }
    
            const angle = (SQRT_TWO * Math.PI) / bandEdge;
            const a1 = Math.exp(-angle);
            const c2 = 2.0 * a1 * Math.cos(angle);
            const c3 = -a1 * a1;
            const c1 = 1.0 - c2 - c3;
            if (!Number.isFinite(c1) || !Number.isFinite(c2) || !Number.isFinite(c3)) {
                throw new Error('bandEdge must yield finite smoother coefficients');
            }
    
            this.parameters = { bandEdge };
            this.c1 = c1;
            this.c2 = c2;
            this.c3 = c3;
    
            this.mnemonic = universalOscillatorMnemonic({
                bandEdge,
                barComponent: params?.barComponent,
                quoteComponent: params?.quoteComponent,
                tradeComponent: params?.tradeComponent,
            });
            this.description = `Universal Oscillator ${this.mnemonic}`;
            this.barComponent = params?.barComponent;
            this.quoteComponent = params?.quoteComponent;
            this.tradeComponent = params?.tradeComponent;
            this.reset();
        }
    
        /** Clears streaming state while preserving configuration and coefficients. */
        public reset(): void {
            this.count = 0;
            this.price1 = 0.0;
            this.price2 = 0.0;
            this.white1 = 0.0;
            this.filt1 = 0.0;
            this.filt2 = 0.0;
            this.peak = 0.0;
            this.universal = 0.0;
            this.currentValue = Number.NaN;
            this.primed = false;
        }
    
        public get bandEdge(): number {
            return this.parameters.bandEdge;
        }
    
        public get warmupBars(): number {
            return WARMUP_BARS;
        }
    
        public get samplesSeen(): number {
            return this.count;
        }
    
        public get value(): number {
            return this.currentValue;
        }
    
        public get output(): number {
            return this.currentValue;
        }
    
        public get state(): UniversalOscillatorState {
            return {
                acceptedSamples: this.count,
                price1: this.price1,
                price2: this.price2,
                white1: this.white1,
                filt1: this.filt1,
                filt2: this.filt2,
                peak: this.peak,
                universal: this.universal,
            };
        }
    
        /** Describes the output data of the indicator. */
        public metadata(): IndicatorMetadata {
            return buildMetadata(
                IndicatorIdentifier.UniversalOscillator,
                this.mnemonic,
                this.description,
                [{ mnemonic: this.mnemonic, description: this.description }],
            );
        }
    
        /** Updates the Universal Oscillator with one scalar observation. */
        public update(sample: number): number {
            const price = validateSample(sample);
            if (Number.isNaN(price)) {
                return Number.NaN;
            }
    
            let white = 0.0;
            if (this.count >= 2) {
                const difference = price - this.price2;
                if (!Number.isFinite(difference)) {
                    throw new Error('two-bar price difference must be finite');
                }
                white = difference / 2.0;
            }
    
            let filtered = 0.0;
            if (this.count >= WARMUP_BARS) {
                const whiteSum = white + this.white1;
                if (!Number.isFinite(whiteSum)) {
                    throw new Error('whitened input sum must be finite');
                }
                filtered = this.c1 * whiteSum / 2.0 + this.c2 * this.filt1 + this.c3 * this.filt2;
                if (!Number.isFinite(filtered)) {
                    throw new Error('indicator arithmetic overflowed');
                }
            }
    
            let peak = this.count === 0 ? INITIAL_PEAK : PEAK_DECAY * this.peak;
            if (Math.abs(filtered) > peak) {
                peak = Math.abs(filtered);
            }
            if (!Number.isFinite(peak)) {
                throw new Error('indicator arithmetic overflowed');
            }
    
            let universal = this.universal;
            if (peak !== 0.0) {
                universal = filtered / peak;
                if (!Number.isFinite(universal)) {
                    throw new Error('indicator arithmetic overflowed');
                }
            }
    
            this.price2 = this.price1;
            this.price1 = price;
            this.white1 = white;
            this.filt2 = this.filt1;
            this.filt1 = filtered;
            this.peak = peak;
            this.universal = universal;
            this.count += 1;
    
            const isPrimedNow = this.count > WARMUP_BARS;
            this.primed = isPrimedNow;
            const published = isPrimedNow ? universal : Number.NaN;
            this.currentValue = published;
            return published;
        }
    }
    ✓ • 0ms

## Activity

    $ head -45 notes/indicators/shared/data/ant-settings.json; rg -n 'DEFAULT|bandEdge|UO|Mnemonic' ts/indicators/john-ehlers/universal-oscillator/{params,universal-oscillator}.ts | head -26; rg -n 'universalOscillator|UniversalOscillator' ts/indicators/{core,factory} | head -12; for file in go/indicators/johnehlers/universaloscillator/universaloscillator.go {py/indicators,rs/src/indicators,zig/src/indicators}/john_ehlers/universal_oscillator/universal_oscillator.{py,zig,rs}; do if test -f "$file"; then echo "$file"; rg -in '0\.991|1e-7|1\.0e-7|20\.0|< 2|warmup|filtered =|white =|peak =|peak :=|/ peak|isnan|is_nan' "$file" | head -30; fi; done; ls ../znote/inputs/john-ehlers/tasc/2015-01-whiter-is-brighter; head -20 ../znote/inputs/john-ehlers/tasc/2015-01-whiter-is-brighter/content.md; head -60 ../znote/inputs/john-ehlers/tasc/2015-01-whiter-is-brighter/tips/UO_indicator.els
    {
      "data": {
        "dataTimeZone": "local",
        "file": "./ant.csv",
        "type": "trade",
        "delimiter": ";",
        "hasHeader": false,
        "key": "ant",
        "mnemonic": "ANT@NASDAQ-GS, US03703U1079, 1min",
        "description": "Anthropic, PBC Class A Common Stock, 1 minute closing price, including global session",
        "from": null,
        "to": null,
        "last": 2048,
        "warmup": true
      },
      "layout": {
        "margin": {
          "left": 0,
          "top": 5,
          "right": 35,
          "bottom": 5
        },
        "selection": {
          "from": "2026-12-11 09:15",
          "to": "2026-12-11 16:15"
        },
        "pricePane": {
          "annotations": [
            {
              "type": "zone-daily",
              "timeZone": "local",
              "zones": [
                {
                  "from": "09:30",
                  "to": "16:00",
                  "color": "rgba(33, 150, 243, 0.07)"
                }
              ]
            },
            {
              "type": "vline-daily",
              "timeZone": "local",
              "width": 3,
              "times": [
                {
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts:3:    barComponentMnemonic,
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts:7:    quoteComponentMnemonic,
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts:11:    tradeComponentMnemonic,
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts:22:    universalOscillatorMnemonic,
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts:30:    universalOscillatorMnemonic,
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts:40:    'bandEdge',
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts:60:    readonly bandEdge: number;
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts:124:        const bandEdge = validateReal(params?.bandEdge ?? 20.0, 'bandEdge', MIN_BAND_EDGE);
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts:129:        if (typeof barComp !== 'number' || barComponentMnemonic(barComp) === '??') {
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts:132:        if (typeof quoteComp !== 'number' || quoteComponentMnemonic(quoteComp) === '??') {
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts:135:        if (typeof tradeComp !== 'number' || tradeComponentMnemonic(tradeComp) === '??') {
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts:139:        const angle = (SQRT_TWO * Math.PI) / bandEdge;
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts:145:            throw new Error('bandEdge must yield finite smoother coefficients');
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts:148:        this.parameters = { bandEdge };
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts:153:        this.mnemonic = universalOscillatorMnemonic({
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts:154:            bandEdge,
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts:180:    public get bandEdge(): number {
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts:181:        return this.parameters.bandEdge;
    ts/indicators/john-ehlers/universal-oscillator/params.ts:4:import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';
    ts/indicators/john-ehlers/universal-oscillator/params.ts:9:    bandEdge?: number;
    ts/indicators/john-ehlers/universal-oscillator/params.ts:26:        bandEdge: 20,
    ts/indicators/john-ehlers/universal-oscillator/params.ts:37:export function universalOscillatorMnemonic(params?: UniversalOscillatorParams): string {
    ts/indicators/john-ehlers/universal-oscillator/params.ts:38:    const bandEdge = params?.bandEdge ?? 20;
    ts/indicators/john-ehlers/universal-oscillator/params.ts:42:    const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
    ts/indicators/john-ehlers/universal-oscillator/params.ts:43:    return `unosc(${formatNumber(bandEdge)}${compSuffix})`;
    ts/indicators/factory/factory.ts:178:import { UniversalOscillator } from '../john-ehlers/universal-oscillator/universal-oscillator.js';
    ts/indicators/factory/factory.ts:709:        case IndicatorIdentifier.UniversalOscillator:
    ts/indicators/factory/factory.ts:710:            if (isEmpty(p)) return UniversalOscillator.default();
    ts/indicators/factory/factory.ts:711:            return UniversalOscillator.fromParams(p as any);
    ts/indicators/core/descriptors.ts:268:  [IndicatorIdentifier.UniversalOscillator, desc(IndicatorIdentifier.UniversalOscillator, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    ts/indicators/core/indicator-identifier.ts:226:    UniversalOscillator = 157,
    go/indicators/johnehlers/universaloscillator/universaloscillator.go
    17:    warmupBars  = 3
    18:    peakDecay   = 0.991
    19:    initialPeak = 0.0000001
    23:    return !math.IsNaN(number) && !math.IsInf(number, 0)
    150:    s.peak = 0.0
    163:// WarmupBars returns the number of initial unprimed NaN observations (3).
    164:func (s *UniversalOscillator) WarmupBars() int {
    168:    return warmupBars
    192:    return s.samplesSeen > warmupBars
    232:    if math.IsNaN(sample) {
    242:        white = difference / 2.0
    246:    if s.samplesSeen >= warmupBars {
    251:        filtered = s.c1*whiteSum/2.0 + s.c2*s.filt1 + s.c3*s.filt2
    257:    peak := initialPeak
    259:        peak = peakDecay * s.peak
    262:        peak = math.Abs(filtered)
    270:        universal = filtered / peak
    281:    s.peak = peak
    286:    if s.samplesSeen > warmupBars {
    py/indicators/john_ehlers/universal_oscillator/universal_oscillator.py
    42:WARMUP_BARS: int = 3
    43:PEAK_DECAY: float = 0.991
    190:        self._peak = 0.0
    203:    def warmup_bars(self) -> int:
    204:        return WARMUP_BARS
    232:        return self._samples_seen > WARMUP_BARS
    250:        if math.isnan(price):
    257:            white = difference / 2.0
    259:            white = 0.0
    261:        if self._samples_seen < WARMUP_BARS:
    262:            filtered = 0.0
    267:            filtered = (
    275:        peak = INITIAL_PEAK if self._samples_seen == 0 else PEAK_DECAY * self._peak
    277:            peak = abs(filtered)
    281:        universal = filtered / peak if peak != 0.0 else self._universal
    290:        self._peak = peak
    294:        published = universal if self._samples_seen > WARMUP_BARS else math.nan
    rs/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.rs
    24:const WARMUP_BARS: usize = 3;
    25:const PEAK_DECAY: f64 = 0.991;
    63:            band_edge: 20.0,
    208:        self.peak = 0.0;
    221:    pub fn warmup_bars(&self) -> usize {
    222:        WARMUP_BARS
    254:        if sample.is_nan() {
    258:        let mut white = 0.0;
    264:            white = difference / 2.0;
    267:        let mut filtered = 0.0;
    268:        if self.samples_seen >= WARMUP_BARS {
    273:            filtered = self.c1 * white_sum / 2.0 + self.c2 * self.filt_1 + self.c3 * self.filt_2;
    279:        let mut next_peak = if self.samples_seen == 0 {
    285:            next_peak = filtered.abs();
    304:        self.peak = next_peak;
    308:        let published = if self.samples_seen > WARMUP_BARS {
    326:        self.samples_seen > WARMUP_BARS
    374:        if expected.is_nan() {
    375:            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
    395:            ("be20", 20.0, fixtures::expected_be20),
    414:            assert_eq!(indicator.warmup_bars(), 3);
    416:            assert!(indicator.value().is_nan());
    423:                    assert!(actual.is_nan(), "{label} startup NaN[{bar_index}]");
    517:        assert_eq!(indicator.band_edge(), 20.0);
    549:            band_edge: 20.0,
    603:            assert!(out.is_nan());
    605:            let expected_peak = 1e-7 * 0.991_f64.powi(bar_index as i32);
    618:        for band_edge_value in [2.0, 4.0, 5.0, 10.0, 20.0, 20.5, 30.0, 50.0, 100.0, 150.0, 200.0, 252.0] {
    627:                    assert!(out.is_nan());
    664:                assert!(nan_out.is_nan());
    zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig
    32:const warmup_bars: usize = 3;
    33:const peak_decay: f64 = 0.991;
    43:    band_edge: f64 = 20.0,
    163:            .peak = 0.0,
    193:        self.peak = 0.0;
    214:    pub fn warmupBars(self: *const UniversalOscillator) usize {
    216:        return warmup_bars;
    228:        return self.samples_seen > warmup_bars;
    239:            .peak = self.peak,
    262:        if (math.isNan(sample)) {
    272:            white = difference / 2.0;
    276:        if (self.samples_seen >= warmup_bars) {
    281:            filtered = self.c1 * white_sum / 2.0 + self.c2 * self.filt_1 + self.c3 * self.filt_2;
    289:            next_peak = @abs(filtered);
    308:        self.peak = next_peak;
    312:        const published: f64 = if (self.samples_seen > warmup_bars) next_universal else math.nan(f64);
    369:        .{ .band_edge_value = 20.0, .expected = testdata.expectedBE20() },
    381:    if (math.isNan(expected)) {
    382:        try testing.expect(math.isNan(actual));
    385:    try testing.expect(!math.isNan(actual));
    398:        try testing.expectEqual(@as(usize, 3), instance.warmupBars());
    400:        try testing.expect(math.isNan(instance.value()));
    407:                try testing.expect(math.isNan(actual));
    446:    try testing.expectEqual(@as(f64, 20.0), instance.bandEdge());
    475:    var via_bar = try UniversalOscillator.init(.{ .band_edge = 20.0, .bar_component = .open });
    479:    var via_scalar = try UniversalOscillator.init(.{ .band_edge = 20.0 });
    483:    var via_quote = try UniversalOscillator.init(.{ .band_edge = 20.0, .quote_component = .mid });
    487:    var via_trade = try UniversalOscillator.init(.{ .band_edge = 20.0, .trade_component = .price });
    536:        try testing.expect(math.isNan(out));
    538:        const expected_peak = 1e-7 * math.pow(f64, 0.991, @floatFromInt(bar_index));
    assets
    content.md
    implementation-comparison.md
    tips
    ---
    title: "Whiter Is Brighter"
    authors:
      - John F. Ehlers
    publication: "Technical Analysis of Stocks & Commodities"
    volume: 33
    issue: 1
    date: 2015-01
    pages: 17-22
    url: "https://technical.traders.com/archive/article.asp?file=\\V33\\C01\\908EHLE.pdf"
    traders_tips_url: "https://www.traders.com/Documentation/FEEDbk_docs/2015/01/TradersTips.html"
    tags:
      - digital-signal-processing
      - white-noise
      - pink-noise
      - oscillator
      - SuperSmoother
      - EasyLanguage
    ---
    
    _Ehlers_Universal Oscillator (Indicator)
    
    
    // Universal Oscillator
    // (c) 2014 John F. Ehlers
    // TASC January 2015
    inputs:
        BandEdge( 20 ) ;
    variables:
        WhiteNoise( 0 ),
        a1( 0 ),
        b1( 0 ),
        c1( 0 ),
        c2( 0 ),
        c3( 0 ),
        Filt(0),
        Peak(0),
        Universal( 0 ) ;
    
    once
        begin
        if BandEdge <= 0 then
            RaiseRunTimeError( "BandEdge must be > zero" ) ;
        end ;
    
    WhiteNoise = ( Close - Close[2] ) / 2 ;
    
    // SuperSmoother Filter
    a1 = ExpValue( -1.414 * 3.14159 / BandEdge ) ;
    b1 = 2 * a1 * Cosine( 1.414 * 180 / BandEdge ) ;
    c2 = b1 ;
    c3 = -a1 * a1 ;
    c1 = 1 - c2 - c3 ;
    Filt = c1 * ( WhiteNoise + WhiteNoise [1] ) / 2 +
    c2 * Filt[1] + c3 * Filt[2] ;
    If Currentbar = 1 then
        Filt = 0 ;
    If Currentbar = 2 then
        Filt = c1 * 0 * ( Close + Close[1] ) / 2 + c2 * Filt[1] ;
    If Currentbar = 3 then
        Filt = c1 * 0 * ( Close + Close[1] ) / 2 + c2 * Filt[1] +
    c3 * Filt[2] ;
    
    // Automatic Gain Control (AGC)
    Peak = .991 * Peak[1] ;
    If Currentbar = 1 then
        Peak = .0000001 ;
    If AbsValue( Filt ) > Peak then
        Peak = AbsValue( Filt ) ;
    If Peak <> 0 then
        Universal = Filt / Peak ;
    Plot1( Universal ) ;
    Plot2( 0 ) ;
    
    
    if Universal crosses over 0 then
        Alert( "Osc cross over zero line" )
    else if Universal crosses under 0 then
        Alert( "Osc cross under zero line" ) ;
    ✓ • 0ms

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2015/01/TradersTips.html

## Activity

    Searched the web for "Whiter Is Brighter" Ehlers 2015 Traders tips Universal oscillator site:traders.com

## Activity

    $ rg -n 'count|white|[pP]eak|filtered|WARMUP|isnan|IsNaN' py/indicators/john_ehlers/universal_oscillator/universal_oscillator.py go/indicators/johnehlers/universaloscillator/universaloscillator.go --no-filename | tail -82; cat notes/indicators/shared/skills/indicator-description/recipes/step-up.json | head -40; ls ../znote/inputs/john-ehlers/tasc/2015-01-whiter-is-brighter/assets; rg -n 'it\(' ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.spec.ts | head -18; git status --short
    18:    peakDecay   = 0.991
    19:    initialPeak = 0.0000001
    23:    return !math.IsNaN(number) && !math.IsInf(number, 0)
    34:    Peak            float64
    51:    white1       float64
    54:    peak         float64
    147:    s.white1 = 0.0
    150:    s.peak = 0.0
    204:        White1:          s.white1,
    207:        Peak:            s.peak,
    232:    if math.IsNaN(sample) {
    236:    var white float64
    242:        white = difference / 2.0
    245:    var filtered float64
    247:        whiteSum := white + s.white1
    248:        if !isFiniteFloat(whiteSum) {
    249:            return math.NaN(), errors.New("whitened input sum must be finite")
    251:        filtered = s.c1*whiteSum/2.0 + s.c2*s.filt1 + s.c3*s.filt2
    252:        if !isFiniteFloat(filtered) {
    257:    peak := initialPeak
    259:        peak = peakDecay * s.peak
    261:    if math.Abs(filtered) > peak {
    262:        peak = math.Abs(filtered)
    264:    if !isFiniteFloat(peak) {
    269:    if peak != 0.0 {
    270:        universal = filtered / peak
    278:    s.white1 = white
    280:    s.filt1 = filtered
    281:    s.peak = peak
    42:WARMUP_BARS: int = 3
    53:    white1: float
    56:    peak: float
    162:        self._white1: float = 0.0
    165:        self._peak: float = 0.0
    187:        self._white1 = 0.0
    190:        self._peak = 0.0
    204:        return WARMUP_BARS
    224:            self._white1,
    227:            self._peak,
    232:        return self._samples_seen > WARMUP_BARS
    250:        if math.isnan(price):
    257:            white = difference / 2.0
    259:            white = 0.0
    261:        if self._samples_seen < WARMUP_BARS:
    262:            filtered = 0.0
    264:            white_sum = white + self._white1
    265:            if not math.isfinite(white_sum):
    266:                raise ValueError("whitened input sum must be finite")
    267:            filtered = (
    268:                self._c1 * white_sum / 2.0
    272:            if not math.isfinite(filtered):
    275:        peak = INITIAL_PEAK if self._samples_seen == 0 else PEAK_DECAY * self._peak
    276:        if abs(filtered) > peak:
    277:            peak = abs(filtered)
    278:        if not math.isfinite(peak):
    281:        universal = filtered / peak if peak != 0.0 else self._universal
    287:        self._white1 = white
    289:        self._filt1 = filtered
    290:        self._peak = peak
    294:        published = universal if self._samples_seen > WARMUP_BARS else math.nan
    {
        "entityKind": "scalar",
        "generatorKind": "step",
        "sampleCount": 384,
        "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        "step": { "value1": 100, "length1": 128, "value2": 110, "length2": 256 }
    }
    figure-01.png
    figure-02.png
    figure-03.png
    figure-04.png
    figure-05.png
    68:    it('matches all 12 reference fixtures across 252 bars', () => {
    111:    it('builds mnemonics, metadata, and descriptor properly', () => {
    187:    it('routes Bar, Scalar, Quote, and Trade entities identically', () => {
    232:    it('enforces startup overrides, peak seed/decay, invariants, NaN/Inf/overflow/reset, and factory', () => {
    ✓ • 0ms

## Reasoning

I'm aiming to ensure I don't overdo it. I want to provide a clear and brief tentative plan while keeping the user's question in mind.

## Assistant

I read the `indicator-description` skill, the supplied research description, and inspected all five language implementations.

**One discrepancy:** You named the **Elegant Oscillator**, but both your source and destination paths specify the **Universal Oscillator**. The Elegant Oscillator already has a completed entry at `notes/indicators/john-ehlers/elegant-oscillator/`.

I therefore propose the following plan for the **Universal Oscillator**.

# Proposed entry: Universal Oscillator (UNOSC)

**Destination:** `notes/indicators/john-ehlers/universal-oscillator/`

**Source:** `readme/indicators/john-ehlers/universal-oscillator/description.md`

**Implementation:** `universalOscillator`, mnemonic `unosc(20)`.

**Deliverables:**
- `readme.md` — encyclopedia entry.
- `references.bib` — verified bibliography.
- `assets/` — reproducible experiments, settings, scripts, interactive HTML charts, SVG charts and explanatory diagrams.

## 1. Definition

Explain the Universal Oscillator as a dimensionless, bounded momentum indicator constructed from three successive operations:

1. Approximate spectral whitening through a two-bar price difference.
2. Frequency-selective smoothing through the SuperSmoother.
3. Amplitude normalization through fast-attack, slow-decay automatic gain control (AGC).

Explain immediately why a reading of +1 represents a new or renewed envelope maximum, rather than necessarily an overbought market.

## 2. History and development

Trace the development of the indicator through its constituent techniques.

- **2013 — *Cycle Analytics for Traders*.** SuperSmoother, automatic gain control, spectral dilation and differentiation.
- **2014 — The Quotient Transform.** Related normalization architecture and differences in high-pass filtering.
- **January 2015 — “Whiter Is Brighter.”** The Universal Oscillator's defining publication, including its synthetic market model, whitening argument and practical examples.
- **January 2015 — Traders' Tips.** TradeStation implementation and consequential differences among vendor implementations.
- **February 2022 — Elegant Oscillator.** A related approach to amplitude normalization using RMS and the inverse Fisher transform.

Distinguish the historical motivation from mathematically established properties. Verify publication metadata and cover-image permissions before including covers.

## 3. Purpose and trading applications

Address four practical questions:

- Which direction dominates recent smoothed price movement?
- How strong is that movement relative to the recent amplitude envelope?
- How does increasing the band-edge period change trend recognition?
- What happens following a price gap or a sudden change in volatility?

Use the shared ANT one-minute dataset to contrast sustained directional readings with misleading excursions and repeated zero crossings.

Compare the 50-bar Universal Oscillator against price relative to a 50-bar simple moving average, reproducing the conceptual comparison in Ehlers' article without assuming equivalence.

## 4. Intuition

Develop three complementary physical analogies.

### Noise with memory

Explain white, pink and red noise through spectral density, correlated observations and the author's EMA-based market synthesizer.

Distinguish amplitude spectra from power spectral density, correcting the ambiguity in the original whitening argument.

### Measuring velocity rather than position

Explain why the two-bar difference removes constant price levels, preserves constant slopes and cancels strictly alternating prices.

### Automatic volume control

Use an audio peak detector to explain immediate attack, gradual decay and normalization.

Show why identical present-day movements can produce different oscillator readings after different volatility histories.

## 5. Parameters

| Parameter | Default | Valid values | Effect |
|---|---:|---|---|
| `bandEdge` | 20 | Finite real number ≥ 2 | SuperSmoother critical period |
| Peak decay | 0.991 | Fixed | Envelope memory |
| Initial peak | 10⁻⁷ | Fixed | Startup normalization |

Use **10, 20 and 50** as the principal comparison settings, with **150 and 200** for the published longer-term trend examples.

Explain fractional periods, the distinction between critical period and lookback length, and why changing `bandEdge` does not change the number of startup observations.

## 6. Mathematical formulation

Derive the complete calculation rather than transcribing the implementation.

### 6.1. Market model and approximate whitening

Start with the synthetic market recursion:

\[
s_t=0.004r_t+0.996s_{t-1}.
\]

Derive its exact inverse and explain the approximation leading to price differentiation.

### 6.2. Two-bar differentiator

\[
w_t=\frac{p_t-p_{t-2}}{2}.
\]

Derive its equivalence to two averaged one-bar differences and its frequency response:

\[
H_W(z)=\frac{1-z^{-2}}{2},
\qquad
|H_W(e^{i\omega})|=|\sin\omega|.
\]

Explain the DC and Nyquist zeros, maximum transmission at a four-bar period and approximate low-frequency equalization.

### 6.3. SuperSmoother

Derive the coefficients and recurrence:

\[
\begin{aligned}
\beta &= \frac{\sqrt{2}\pi}{B},\\
a &= e^{-\beta},\\
c_2 &= 2a\cos\beta,\\
c_3 &= -a^2,\\
c_1 &= 1-c_2-c_3,\\
F_t &= \frac{c_1}{2}(w_t+w_{t-1})
       +c_2F_{t-1}+c_3F_{t-2}.
\end{aligned}
\]

### 6.4. Automatic gain control

\[
P_1=10^{-7},\qquad
P_t=\max(0.991P_{t-1},|F_t|).
\]

\[
U_t=
\begin{cases}
F_t/P_t,&P_t\ne0,\\
U_{t-1},&P_t=0.
\end{cases}
\]

Prove the output bound and derive the envelope half-life:

\[
n_{1/2}=\frac{\ln(0.5)}{\ln(0.991)}
\approx76.67\text{ observations}.
\]

Explain the original derivation of 0.991, the exponent discrepancy in the book, and why the initial peak is not a permanent numerical floor.

### 6.5. Initialization and exceptional cases

Cover:

- Three hidden startup values and the first published value on observation four.
- Retention of the third observation's difference.
- Flat inputs and tiny-amplitude inputs.
- Missing observations, invalid inputs and reset behavior.
- Full-precision coefficients versus the article's rounded constants.

Include a short, hand-worked numerical example.

## 7. Figure inventory

All predictions below are hypotheses or analytical expectations to verify during production, not measurements already obtained.

| Figure | Experiment and settings | Expected behavior and checks |
|---|---|---|
| `s01` | ANT one-minute closes, December 11, 2026, 09:15–16:15, shared warmup; B = 10, 20, 50 | Compare zero crossings, directional persistence and sensitivity to short movements. |
| `s02` | Step from 100 to 110 after 128 observations; 256 subsequent observations; B = 10, 20, 50 | Verify two difference pulses of amplitude 5, normalized peak duration, ringing and return toward zero. |
| `s03` | Noiseless sinusoid, center 100, amplitude 2, period 8; 2,048 samples | Measure short-cycle attenuation before normalization and the published waveform. |
| `s04` | Same experiment, period 20 | Examine behavior near the default band edge. |
| `s05` | Same experiment, period 64 | Measure long-cycle timing and waveform distortion. |
| `s06` | Period 20, amplitude increased from 2 to 4 in a separate run | Test positive scale invariance after the initial seed ceases to dominate. |
| `s07` | Period 20, amplitude decreases from 4 to 1 halfway through 2,048 samples | Expose AGC memory and measure amplitude recovery. |
| `s08` | Constant price, rising ramp, then constant price | Distinguish persistent momentum from a temporary displacement. |
| `s09` | Strictly alternating prices of 98 and 102 | Verify exact cancellation by the two-bar differentiator. |
| `s10` | ANT market window; B = 50, 150, 200 | Examine Ehlers' longer-term trend settings and their responsiveness. |
| `s11` | ANT market window; B = 50 and SMA(50) | Compare oscillator zero crossings with price/SMA crossings, including disagreements. |
| `s12` | Two-component sinusoid, periods 8 and 64, equal amplitudes | Demonstrate frequency selection followed by shared nonlinear normalization. |

For stationary periodic experiments, discard the first 1,024 observations for measurement and retain complete cycles. Check convergence rather than assuming the discarded interval is sufficient.

### Original explanatory diagrams

| Asset | Purpose |
|---|---|
| `signal-chain.svg` | Complete signal path from price to normalized oscillator. |
| `spectral-whitening.svg` | Distinguish amplitude and power slopes before and after differentiation. |
| `two-bar-difference.svg` | Explain adjacent differences and Nyquist cancellation. |
| `agc-envelope.svg` | Show filtered magnitude, decaying peak, resets and normalized output. |
| `step-decomposition.svg` | Align the price step, difference pulses, filtered response and envelope. |
| `linear-response.svg` | Compare differentiator, SuperSmoother and combined pre-normalization responses. |
| `periodic-response.svg` | Summarize measured amplitude, phase and waveform distortion across periods. |

## 8. Step response

Explain why conventional moving-average rise time and percentage overshoot are unsuitable for interpreting this oscillator.

Measure instead:

- Time to the first normalized maximum.
- Duration at the positive bound.
- First subsequent zero crossing.
- Maximum opposite-direction excursion.
- Decay of the filtered signal relative to its normalization envelope.

Use this experiment to examine the original article's claims about opening gaps.

## 9. Frequency response

Separate the **linear preprocessing chain** from the **nonlinear complete oscillator**.

Derive the former:

\[
H_{\mathrm{linear}}(z)=
\frac{c_1(1-z^{-1})(1+z^{-1})^2}
{4(1-c_2z^{-1}-c_3z^{-2})}.
\]

Explain its single DC zero, double Nyquist zero, poles and frequency-dependent phase.

For the complete oscillator, conduct controlled periodic experiments measuring:

- Fundamental amplitude.
- Peak-to-peak range.
- Phase relative to price.
- Harmonic distortion.
- Time spent near the normalization bounds.

A key question will be whether AGC conceals substantial differences in the underlying filter's attenuation by restoring the amplitude of isolated periodic signals.

## 10. Interpretation and limitations

Reconcile the analytical results and experiments.

- A normalized extreme is not a forecast of reversal.
- Approximate whitening does not imply statistical independence.
- Zero crossing is not equivalent to a moving-average crossover.
- Normalization discards absolute movement magnitude.
- The envelope retains volatility history independently of `bandEdge`.
- A gap can produce a substantial transient.
- Frequency-dependent phase precludes a universal zero-lag claim.

Include a concise comparison with the Elegant Oscillator, Quotient Transform, Even Better Sinewave and Roofing filter.

## 11. References and appendices

Use APA 7 citations and matching BibTeX records.

Proposed appendices:

- **Appendix A:** Market model, spectral power laws and whitening.
- **Appendix B:** Combined linear transfer function, poles, zeros and phase.
- **Appendix C:** AGC derivation, envelope memory and scale invariance.
- **Appendix D:** Published variants, implementation differences and reproducibility.

The local article transcription and TradeStation listing are available. Public publication links, edition metadata and cover permissions still require verification.

## 12. Production and verification

After approval:

- Generate reproducible inputs, settings and `assets/run.sh`.
- Export standalone HTML and matching SVG charts using the repository's chart tooling.
- Validate the 12 existing reference parameter cases across the five implementations, targeting 13-decimal-place agreement and identical missing-value positions.
- Independently verify the intermediate mathematical quantities used in explanatory diagrams.
- Inspect figures at full size and article width.
- Check equations, links, citations, BibTeX consistency and the skill's quality checklist.

**No files have been created or modified.** The skill requires approval before writing the entry or generating figures.

**Do you approve this plan for the Universal Oscillator**, using the requested destination, or did you intend a revision of the existing Elegant Oscillator entry?

## Activity

    $ git status --short; rg --files --hidden notes readme -g AGENTS.md; cat notes/indicators/shared/skills/indicator-description/SKILL.md; ls notes/indicators; ls notes/indicators/john-ehlers; ls readme/indicators/john-ehlers/universal-oscillator
     Starting up Docker
    sudo: /etc/sudo.conf is owned by uid 65534, should be 0
    sudo: The "no new privileges" flag is set, which prevents sudo from running as root.
    sudo: If sudo is running in a container, you may need to adjust the container configuration to disable the flag.
    __        _______ _     ____ ___  __  __ _____   _____ ___
    \ \      / / ____| |   / ___/ _ \|  \/  | ____| |_   _/ _ \
     \ \ /\ / /|  _| | |  | |  | | | | |\/| |  _|     | || | | |
      \ V  V / | |___| |__| |__| |_| | |  | | |___    | || |_| |
       \_/\_/  |_____|_____\____\___/|_|  |_|_____|   |_| \___/
    
     ____    _    __  _____    ____             _____
    / ___|  / \   \ \/ / _ \  |  _ \  _____   _| ____|_ ____   __
    \___ \ / _ \   \  / | | | | | | |/ _ \ \ / /  _| | '_ \ \ / /
     ___) / ___ \  /  \ |_| | | |_| |  __/\ V /| |___| | | \ V /
    |____/_/   \_\/_/\_\___/  |____/ \___| \_/ |_____|_| |_|\_/
    
    Ubuntu 24.04.4 LTS installed successfully.
    The following tools have been installed.
    ---------------------------------------------
     -> k9s [0.50.18] : View kubernetes clusters in a terminal
    Error: failed to get token: expected an empty error but received: AzureCLICredential: ERROR: The command failed with an unexpected error. Here is the traceback:
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.17-22-49.account_get-access-token.80.log'
    Traceback (most recent call last):
      File "/opt/az/lib/python3.12/site-packages/knack/cli.py", line 233, in invoke
        cmd_result = self.invocation.execute(args)
                     ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
      File "/opt/az/lib/python3.12/site-packages/azure/cli/core/commands/__init__.py", line 521, in execute
        self.cli_ctx.raise_event(EVENT_INVOKER_PRE_CMD_TBL_TRUNCATE,
      File "/opt/az/lib/python3.12/site-packages/knack/cli.py", line 170, in raise_event
        func(self, **kwargs)
      File "/opt/az/lib/python3.12/site-packages/azure/cli/core/azlogging.py", line 95, in init_command_file_logging
        self._init_command_logfile_handlers(metadata_logger, args)  # pylint: disable=protected-access
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
      File "/opt/az/lib/python3.12/site-packages/azure/cli/core/azlogging.py", line 115, in _init_command_logfile_handlers
        logfile_handler = logging.FileHandler(log_file_path, encoding=LOG_FILE_ENCODING)
                          ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
      File "/opt/az/lib/python3.12/logging/__init__.py", line 1231, in __init__
        StreamHandler.__init__(self, self._open())
                                     ^^^^^^^^^^^^
      File "/opt/az/lib/python3.12/logging/__init__.py", line 1263, in _open
        return open_func(self.baseFilename, self.mode,
               ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.17-22-49.account_get-access-token.80.log'
    To check existing issues, please visit: https://github.com/Azure/azure-cli/issues
    
    Unable to connect to the server: getting credentials: exec: executable kubelogin failed with exit code 1
     -> kubectl [1.33.2] : Command line tool to view and manage kubernetes clusters
     -> kubelogin [0.1.7] : client-go credential (exec) plugin implementing azure authentication
     -> kind [0.30.0] : Manage local kubernetes clusters for testing
     -> helm [3.19.1] : Managed helm packages for kubernetes
     -> flux [2.2.3] : Enables application deployment and GitOps on Kubernetes
     -> kubectl-oidc_login [1.32.2] : Kubernetes OpenID Connect (OIDC) authentication plugin for kubectl
     -> kubeseal [0.28.0] : Utility to Encrypt secrets which can be decrypted only by kubeseal controller in our cluster
     -> make [4.3] : Build automation tool
    ERROR: The command failed with an unexpected error. Here is the traceback:
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.17-22-50.version.199.log'
    Traceback (most recent call last):
      File "/opt/az/lib/python3.12/site-packages/knack/cli.py", line 233, in invoke
        cmd_result = self.invocation.execute(args)
                     ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
      File "/opt/az/lib/python3.12/site-packages/azure/cli/core/commands/__init__.py", line 521, in execute
        self.cli_ctx.raise_event(EVENT_INVOKER_PRE_CMD_TBL_TRUNCATE,
      File "/opt/az/lib/python3.12/site-packages/knack/cli.py", line 170, in raise_event
        func(self, **kwargs)
      File "/opt/az/lib/python3.12/site-packages/azure/cli/core/azlogging.py", line 95, in init_command_file_logging
        self._init_command_logfile_handlers(metadata_logger, args)  # pylint: disable=protected-access
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
      File "/opt/az/lib/python3.12/site-packages/azure/cli/core/azlogging.py", line 115, in _init_command_logfile_handlers
        logfile_handler = logging.FileHandler(log_file_path, encoding=LOG_FILE_ENCODING)
                          ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
      File "/opt/az/lib/python3.12/logging/__init__.py", line 1231, in __init__
        StreamHandler.__init__(self, self._open())
                                     ^^^^^^^^^^^^
      File "/opt/az/lib/python3.12/logging/__init__.py", line 1263, in _open
        return open_func(self.baseFilename, self.mode,
               ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.17-22-50.version.199.log'
    To check existing issues, please visit: https://github.com/Azure/azure-cli/issues
     -> az [] : Azure management CLI
     -> dotnet [11.0.100] : .NET framework
     -> git [2.50.1] : Git Repository
     -> npm [12.2.3] : Package manager
     -> node [26.13.0] : node js
     -> pwsh [7.6.0] : Powershell core
     -> python3 [3.14.3] : Python 3
     -> copilot [1.0.32] : GitHub Copilot CLI
     -> opencode [1.19.6] : OpenCode CLI
     -> Failed to start docker
    ✗ (-1) • 28m 52s

## User

please implement

## Assistant

I’ll implement the approved Universal Oscillator entry and verify the charts.

## Activity

    $ git status --short; ls -a notes/indicators/john-ehlers/universal-oscillator; ls notes/indicators/shared/skills/indicator-description/references; cat notes/indicators/shared/skills/indicator-description/references/{indicator-study,synthetic-data}.md; cat notes/indicators/shared/skills/indicator-description/templates/run.sh
    ls: cannot access 'notes/indicators/john-ehlers/universal-oscillator': No such file or directory
    bibliography.md
    description-structure.md
    frequency-response.md
    illustration-planning.md
    indicator-study.md
    mathematics.md
    quality-review.md
    research.md
    step-response.md
    synthetic-data.md
    writing-style.md
    # Market studies, runners and SVG export
    
    All commands here start at the repository root. `shared` is `notes/indicators/shared`. Use its adjusted tools, not upstream viewers. The HTML bundlers embed the local D3 libraries and data; opening a finished file needs no web server. The three languages with build scripts are alternatives for the calculation, not three passes over each figure.
    
    ## Set up
    
    ```sh
    shared=notes/indicators/shared
    skill=$shared/skills/indicator-description
    assets=notes/indicators/common/simple-moving-average/assets
    mkdir -p "$assets"
    (cd go && go build ./cmd/istudy && go build ./cmd/ifres)
    ```
    
    Replace the example destination first. For a different folder depth, adjust the runner's `../../../shared` relative to `assets/` and the market settings' `include` relative to the JSON file. Alternatively export `INDICATOR_SHARED` pointing to the absolute shared directory for the runner; this does **not** change JSON path resolution. Do not store machine-specific paths. For a new directory use the following, omitting `fr01` for methods requiring empirical frequency studies. Copy only missing files and preserve tuned settings or runners:
    
    ```sh
    cp -n "$skill/templates/run.sh" "$assets/run.sh"
    cp -n "$skill/templates/study.json" "$assets/s01.json"
    cp -n "$skill/templates/step-response.json" "$assets/s02.json"
    cp -n "$skill/recipes/step-up.json" "$assets/step-up.json"
    node "$skill/scripts/generate-synthetic.cjs" "$assets/step-up.json" "$assets/step-up.csv"
    cp -n "$skill/templates/frequency-response.json" "$assets/fr01.json"
    ```
    
    These templates illustrate a simple moving average, not universal defaults. Edit the copies to match the approved study. If the step recipe changes, regenerate the CSV, update the labels and check the transition. For other inputs follow [synthetic data](synthetic-data.md). The runner rebuilds charts from the saved CSVs, not the recipes. For all three compiled binaries run `bash "$shared/build-istudy.sh"` and, if needed, `bash "$shared/build-ifres.sh"`. They require Go, Rust/Cargo and Zig. The wrappers default to Go. Set `ISTUDY` or `IFRES` to an absolute executable path to select another build such as `rs/target/release/istudy` or `zig/zig-out/bin/ifres`. Node is needed to bundle the HTML.
    
    ## Write the input, not the generated layout
    
    The [working study template](../templates/study.json) compares three SMAs. A study object has `description`, optional `include`, `data`, optional `layout` and `indicators`. `data` and `indicators` are required after inheritance. Each file may include one parent, relative to itself. Nested objects merge, arrays are replaced by the nearer layer. No cycles. A relative CSV path is resolved first from the file supplying `data.file`, then the process working directory. Keep the former unambiguous.
    
    - Default include: `../../../shared/data/ant-settings.json` from an entry's `assets/`. This fixture describes ANT one-minute closing prices and volumes as `trade` records, including global and US sessions. The shared settings emit the last 2048 records with prior warmup, select 09:15–16:15 on 2026-12-11 in local clock time and mark session boundaries. Distinguish the visible selection from the full data window. Don't assume uninterrupted minutes or quote provenance beyond the fixture. Use `%H:%M` ticks for one day, a date plus time across days.
    - `data` accepts `file`, `type`, `delimiter` (usually `;`), `hasHeader`, `key`, `mnemonic`, `description`, `dataTimeZone`, `from`, `to`, `last`, `warmup`. `last` follows the date filters. `warmup: true` feeds earlier rows without emitting them. `layout.selection` only chooses the visible interval. `local` preserves clock labels; specify `UTC`, an offset or an IANA zone deliberately when needed. Never silently reinterpret exchange-local times as UTC instants.
    - CSV rows: `trade` = `time;price[;volume]`; `ohlcv`/`bar` = `time;open;high;low;close[;volume]`; `scalar` = `time;value`; `quote` = `time;askPrice;bidPrice[;askSize;bidSize]` (ask first). Use ordered timestamps, dot decimals, `YYYY-MM-DD` or `YYYY-MM-DD HH:MM:SS` as appropriate. Blank and `#`/`//` comment lines are ignored. For candles use actual OHLCV and an appropriate bar view. Do not inherit ANT selections or session annotations for unrelated data.
    - Each entry needs the factory `identifier`, optional `params` object, optional stable `key`, `pane` (`price`, `own`, `none`), `horizontals` and `outputs`. Use settings names from the factory, not constructor internals. Choose a compatible entity and component. Omit explicit component settings when the default is intended.
    - `outputs` maps zero-based **string** indexes to overrides. Check the metadata order before selecting. `enabled`, `key`, `mnemonic`, `pane`, `group`, `color`, `width`, `dash`, `interpolation`, `renderAs` (`line`/`lineArea` for scalars), `baseline`, `gradient`, `invertGradient` and `horizontals` control presentation. Put like units in the same `group` and different units in separate panes. For heatmap plus period, check the period axis really matches the scalar. Example:
    
    ```json
    {
      "identifier": "autoCorrelationPeriodogram",
      "params": { "source": "article", "minPeriod": 8, "maxPeriod": 48, "averagingLength": 3, "enhanceResolution": false },
      "outputs": {
        "0": { "group": "period", "gradient": ["#100b21", "#543387", "#db4771", "#ffc857"] },
        "1": { "group": "period", "color": "#ffffff", "width": 1, "interpolation": "linear" }
      }
    }
    ```
    
    - `layout` controls `width`, `widthMin`, `margin`, `axisLeft`, `axisRight`, `linearView`, `nav`, `crosshair`, `volumeInPricePane`, `volumeLogScale`, `timeTicksFormat`, `timeAnnotationFormat`, `pricePaneHeight`, `indicatorPaneHeight`, `heatmapPaneHeight`, `interpolation` and `selection`. Prefer linear joins; decorative splines can invent extrema. `indicatorPanes` patches generated panes by index. Pane `annotations`, `lines`, `bands`, `lineAreas` and `horizontals` append to generated overlays. For RSI levels try `"horizontals":[{"value":30,"color":"#999999"},{"value":70,"color":"#999999"}]`. Check the y-domain after adding references. Study existing shared `pricePane.annotations` for `zone-daily` and `vline-daily` examples. The local `heatmap-editor.html` can help choose a gradient.
    
    ## Run and inspect
    
    ```sh
    bash "$assets/run.sh"
    "$shared/make-study.sh" "$assets" s01
    ```
    
    The first command builds all numbered settings in the new template, the second only one. Older runners may require `(cd "$assets" && bash run.sh)` and may list each chart explicitly. Extend them without losing existing figures. The wrapper runs `istudy <settings.json> [output-prefix-or-dir]` then `node make-study.cjs data.json layout.json output.html`, cleaning only its temporary pair. For measurement or debugging keep the pair outside the checkout:
    
    ```sh
    scratch=$(mktemp -d)
    go/istudy "$assets/s01.json" "$scratch/check"
    node "$shared/make-study.cjs" "$scratch/check-data.json" "$scratch/check-layout.json" "$scratch/check.html"
    ```
    
    Default filenames are `study-data.json` and `study-layout.json`. An existing directory or trailing slash puts those names there. A prefix yields `PREFIX-data.json` and `PREFIX-layout.json`. Compare primary timestamps with output arrays, including `null` warmup samples; inspect series keys, pane membership and values before assuming a rendering problem. Change the source settings, not the embedded HTML, and regenerate.
    
    Other direct entry points: `PYTHONPATH=. python3 -m py.cmd.istudy`, `node --loader ./ts/loader.js ts/dist/cmd/istudy/main.js` after `(cd ts && npm run build)`, `rs/target/release/istudy`, `zig/zig-out/bin/istudy`. Append settings and output arguments. Their sources are under `py/cmd`, `ts/cmd`, `rs/src/cmd`, `zig/src/cmd` and `go/cmd`. The same locations apply to `ifres`.
    
    ## Export either viewer
    
    Use the [export helper](../scripts/export-svg.cjs) with a Node-resolvable Playwright package and its Chromium build. If absent and installation is authorized, isolate dependencies outside the checkout:
    
    ```sh
    tools=$(mktemp -d)
    npm install --prefix "$tools" playwright
    "$tools/node_modules/.bin/playwright" install chromium
    export NODE_PATH="$tools/node_modules${NODE_PATH:+:$NODE_PATH}"
    node "$skill/scripts/export-svg.cjs" "$assets/s01.html" "$assets/fr01.html"
    ```
    
    Pass only existing files. Alternatively `bash "$assets/run.sh" --svg` on the new runner builds and exports all charts. The helper opens trusted local files at 1440 × 1100, device scale 1, UTC browser, en-US, dark theme, and uses **Save SVG**. It does not turn the chart into a screenshot. It replaces the same-stem SVG after basic validation. Local clock-time data still use their given labels. Verify time-zone-sensitive charts explicitly.
    
    Manual fallback: open the generated HTML, choose **Dark**, restore the intended selection and layout, wait for rendering, click **Save SVG**, and rename the timestamped download to the exact HTML stem in `assets/`. Reproduce any manual zoom or layout edits in settings and re-export. Open the SVG separately on a light page too. Check missing layers, labels, color contrast, seams, repeated dates, hidden clipping and any interactive guides accidentally left behind. Automation is not a visual review.
    # Synthetic data: an input with a known answer
    
    Use a controlled input to distinguish mechanisms that look alike on prices. State the hypothesis, known input, parameter held constant and measurable discrepancy. Count in samples. Dates in these examples are synthetic labels; they do not identify observed markets.
    
    ## Generate a reproducible CSV
    
    The [Node helper](../scripts/generate-synthetic.cjs) calls the same `generateDataset` and `formatCsv` functions as `notes/indicators/shared/synthetic-data.html`, via `shared/generators.js`. No npm dependencies. Reuse an identical dataset if available. Otherwise keep each recipe and CSV in the article's `assets/`, with the generation command in the reproduction notes. Do not overwrite a shared fixture. With `assets` set as in [study setup](indicator-study.md), for a new input:
    
    ```sh
    shared=notes/indicators/shared
    skill=$shared/skills/indicator-description
    cp -n "$skill/recipes/step-up.json" "$assets/step-up.json"
    node "$skill/scripts/generate-synthetic.cjs" "$assets/step-up.json" "$assets/step-up.csv"
    ```
    
    Example settings fragment for `s02.json` alongside that CSV:
    
    ```json
    {
      "data": { "file": "./step-up.csv", "type": "scalar", "key": "step", "mnemonic": "100 to 110", "delimiter": ";", "hasHeader": false },
      "layout": { "nav": false, "volumeInPricePane": false, "interpolation": "linear", "margin": { "right": 36 } }
    }
    ```
    
    Use the [complete step template](../templates/step-response.json) or replace the whole market `include` and market-only layout (including intraday ticks) with the fragment. Keep the `indicators` array. Check first and last rows, count, transition index and extrema. Set `data.type` to the actual entity and match CSV options. A synthetic bar's extra fields are generated, not independent evidence.
    
    ## Starting recipes
    
    | Recipe | Construction and check |
    |---|---|
    | [Step up](../recipes/step-up.json) | 128 samples at 100, then 256 at 110. Index 128 is the first change, not the last old sample. Extend both plateaus for slow filters. Reverse levels for a downward test. Zoom around the transition without discarding warmup. |
    | [Linear period sweep](../recipes/linear-period-sweep.json) | 96 warmup samples (12 periods of 8), then 1024 sweep samples from period 8 toward 40, one way. Check the generator's phase convention before reporting pointwise errors. Test inside the estimator's search band first, then deliberately near a boundary. |
    | [Three sinusoids](../recipes/three-sinusoids.json) | 768 samples, equal amplitudes 2, periods 8, 16 and 32, zero starting phases. Constant offset plus cosines; mean 100 over whole cycles. The waveform repeats every 32 samples. These are harmonically related; use a second, non-harmonic set to distinguish fundamental detection from spectral resolution. |
    
    For a single stationary tone, save the following as `tone-24.json` in the article's `assets/` and generate `tone-24.csv` using the same helper. Change `data.file`, `key`, `mnemonic` and `description` in a copy of the scalar study settings. Use one CSV per stimulus and multiple indicator settings on that same CSV.
    
    ```json
    {
      "entityKind": "scalar", "generatorKind": "sinusoid", "sampleCount": 1024,
      "waveform": { "offsetSamples": 0, "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
      "sinusoid": { "minimalValue": 98, "amplitude": 2, "period": 24, "phaseInPi": 0 }
    }
    ```
    
    The generator evaluates $x_t=m+A+A\cos(2\pi t/P+\phi)$, where $m$ is `minimalValue` and $\phi$ is `phaseInPi` times $\pi$. For center 100 and amplitude 2, set the minimum to 98, not 100. The first sample is 102. For amplitude 4 at the same center, use 96. The generated textual formula may omit the offset; verify CSV values rather than copying its label. For multiple tones the center adds the sum of component amplitudes to `minimalValue`.
    
    For a sweep the local phase **increment** is proportional to $1/P_t$. A linearly increasing period produces a curved frequency trajectory. Do not substitute $\cos(2\pi t/P_t)$ for integrated phase. Compare estimated period against the known schedule at the correct time; if lag-aligning, show or report the original error too. A trailing estimator sees a range of periods, not just the last one.
    
    For a spectrum first run one tone at a time. Estimate how many periods the analysis window contains and whether adjacent frequencies are resolvable. Then combine tones. A normalized autocorrelation heatmap can show one dominant ridge even when three tones were injected. Try enhancement off, inspect raw values and check whether the axis is lag, period or frequency. Don't promise three stripes or conflate a dominant-cycle line with a power measurement.
    
    ## Customize without changing the mathematics
    
    Start with a copy of the nearest recipe. The common keys are `entityKind` (`scalar`, `trade`, `bar`, `quote`), `generatorKind`, `sampleCount`, and the generator-specific object. Inspect available defaults with `node -p "require('./notes/indicators/shared/generators.js').defaultConfig()"`. Specify anything material to the experiment, especially `waveform.offsetSamples`, `waveform.waveformSamples`, `waveform.repetitionsCount`, `waveform.noiseAmplitudeFraction`, `waveform.noiseSeed`, and `time.startDate`/`time.timeGranularity`. Noise is multiplicative: the same fraction at a different baseline is a different experiment. Record seeds for stochastic paths. Confirm generator-specific framing rather than assuming every control applies to every waveform.
    
    Other choices: `sinusoid` for gain and delay at one period, `square` for repeated jumps, `sawtooth` for ramps, `gbm` and `fbm` for specified stochastic diagnostics. For an interactive experiment open the local synthetic-data viewer, choose generator and entity, set sample framing, time grid, noise and CSV options, inspect the preview, export the CSV and adapt the displayed settings snippet. Save the choices in a recipe and compare the script output before claiming reproducibility.
    #!/usr/bin/env bash
    set -euo pipefail
    shopt -s nullglob
    assets=$(cd "$(dirname "$0")" && pwd)
    shared=$(cd "${INDICATOR_SHARED:-$assets/../../../shared}" && pwd)
    charts=()
    for settings in "$assets"/s[0-9][0-9]*.json "$assets"/fr[0-9][0-9]*.json; do
        name=$(basename "$settings" .json)
        [[ $name =~ ^(s|fr)[0-9]+$ ]] || continue
        if [[ $name == fr* ]]; then
            "$shared/make-fres.sh" "$assets" "$name"
        else
            "$shared/make-study.sh" "$assets" "$name"
        fi
        charts+=("$assets/$name.html")
    done
    if (( ${#charts[@]} == 0 )); then
        echo 'No sNN.json or frNN.json settings found' >&2
        exit 1
    fi
    if [[ ${1:-} == --svg ]]; then
        node "$shared/skills/indicator-description/scripts/export-svg.cjs" "${charts[@]}"
    fi
    ✓ • 0ms

## Activity

    $ cd notes/indicators/shared/skills/indicator-description; cat references/{step-response,frequency-response,quality-review}.md; cat templates/description.md; cat examples/writing-examples.md | head -45; tail -33 references/indicator-study.md
    # Response to a sustained upward change
    
    The step separates the effect of a single change from the continuing movement of a market. Show the input and outputs, compare settings, and explain the result even when the response is zero, clipped, undefined or identical across settings. Do not call a priming artifact an overshoot.
    
    ## Construct the experiment
    
    1. Start with the [step recipe](../recipes/step-up.json), [settings](../templates/step-response.json) and [generation commands](indicator-study.md). From zero-based index 0 through 127, $x_t=100$; from $t_0=128$ through 383, $x_t=110$. The samples are discrete; connecting segments are not intermediate observations. State levels, index convention, units and entity.
    2. Prime every configuration on the first plateau. Extend both plateaus for slow settings, update `sampleCount` and check actual values before and after the jump. A valid value need not mean a settled internal state. Repeat with longer history when uncertain. Do not reset at the jump. If a constant input prevents a valid output, show the gap and explain the guard. Add a second, explicitly different experiment with a controlled prehistory if useful.
    3. For OHLC, volume or multiple inputs, specify which field changes and which remain fixed. For a pure level shift translate all prices together, preserving range and volume. Inspect the generated fields; construct a deterministic local CSV if the generator cannot hold them fixed. If price is not the quantity measured, also step the relevant input, such as spread or dispersion.
    4. Plot the same settings and colors as in the market study. Show enough prehistory to establish the baseline, mark the first changed sample, and include the tail. Add a close-up or separate pane for small excursions. Measure the arrays, not pixels or the smoothed line between samples.
    
    ## Define and measure the response
    
    Let $b$ be the pre-step output and $c$ the justified limiting output under the new input. State whether $c$ follows from a derivation or is estimated from a stable tail. Do not silently take the final plotted point as the limit. When $c$ exists and differs appreciably from $b$, use directed progress
    
    $$
    r_k=\frac{y_{t_0+k}-b}{c-b},\qquad k=0,1,\ldots
    $$
    
    The first changed input has offset zero. Give the initial output and latency to the first material response, stating the tolerance. For comparable monotone transitions, report the first crossings of 10% and 90% and their difference in samples. Define a settling band, for example $|r_k-1|\leq 0.02$, and find the earliest offset after which all remaining samples stay inside. Report the observation horizon. If the tail is inadequate, say “not established” rather than extrapolating a settling time.
    
    Measure maximum excursion beyond the target as $100\max(0,\max_k r_k-1)$ percent and opposite-direction excursion beyond the starting level as $100\max(0,-\min_k r_k)$ percent. Give peak offsets. Distinguish this latter undershoot from a dip back below the target **after** crossing it: report that dip separately, with reference level and units. A gradual approach from below is not ringing. For a tracking output compare its limit with the intended target in native units; normalization can hide steady-state error.
    
    ## Explain the mechanism
    
    For a settled causal linear time-invariant (LTI) filter with impulse response $h_j$ and input jump $\Delta x$, the change is $\Delta x\sum_{j=0}^{k}h_j$. Positive normalized weights accumulate monotonically. Negative weights can reverse the increments; overshoot requires a partial sum beyond the final gain. For oscillatory modes connect sign changes and decay to the recurrence or poles, not just to the shape of the curve. A damped mechanical analogy must predict the observed reversal or relaxation; a chart cannot establish a physical force in prices.
    
    For a trailing mean of length $N$, $r_k=\min((k+1)/N,1)$. A 20-sample mean first reads 100.5 at index 128 and reaches 110 at index 147. This is 20 new observations but 19 sample intervals after the jump. Use this as a template check, not a prediction for other filters.
    
    When $b=c$, no limit exists, or price units do not apply, do **not** divide by the output change. For a difference or band-pass output measure signed peak, decay and return to baseline. For an oscillator check saturation, persistence and the zero-denominator branch. For bands separate center and width. For an estimator show transient ridges, missing values or fallback periods and how long they persist. A one-time discontinuity is not evidence of a repeating market cycle. If curves coincide, explain the invariance or masking branch and add a discriminating test rather than hiding the result.
    # Frequency response: choose a question before an axis
    
    Use this for a fixed, causal, linear time-invariant scalar filter. A spectrum **of the input** is a different thing from the response **of the instrument**. Do not run a periodogram through `ifres` to explain its heatmap. For a nonlinear, adaptive or bounded transformation use matched sinusoids at several amplitudes, offsets and states in `istudy`. If showing an impulse experiment at all, identify its exact stimulus and initial conditions; do not present it as a general transfer function.
    
    ## Decide which response can be defined
    
    Always include a chart comparing parameter settings, or stimuli for a parameter-free method. For a fixed LTI channel derive the transfer function from its difference equation with zero initial state, identify the relevant passband, zeros and delay, and compare the predicted features with the computed bins. If only a substage is linear, label it separately; its gain does not describe the whole indicator. For a linear multi-input system specify which channel is driven and which are held fixed. Use matched periodic studies when the tool cannot isolate that channel.
    
    Explain at least one feature in terms of the operation. In a trailing mean, equally spaced phases spanning a full cycle sum to zero. Two samples half a cycle apart cancel by opposition; the more general explanation is closure of the vector polygon. A zero in the filter response does not imply that the input lacks that cycle. Connect the same window's slower step response to the longer averaging interval.
    
    ## Empirical alternative for nonlinear or time-varying methods
    
    Use [synthetic data](synthetic-data.md) and `sNN` studies, not `frNN`. Label the result **response to specified periodic inputs**, not an invariant gain or phase curve.
    
    1. Drive the same input component with $x_t=b+A\cos(2\pi t/P+\phi)$, declaring baseline, amplitude, phase and period in samples. Start with periods inside and near the meaningful range. Use identical prehistory across settings, discard documented transients and measure complete cycles. Repeat at another amplitude, offset or prior state to test dependence on the operating point. Hold other inputs fixed or specify their path.
    2. For a scalar output compare range, mean, saturation time, or the fundamental component over $L$ samples spanning whole cycles. For example $C_y=(2/L)\sum_t (y_t-\bar y)e^{-2\pi i t/P}$ for $P>2$. Use the same indices for $C_x$. If meaningful, report $|C_y/C_x|$ with units and $\arg(C_y/C_x)$ as **fundamental** response for that trial only. Check harmonics and drift; omit phase near a vanishing component. Do not fill gaps with zeros or confuse peak-to-peak excursion with fundamental amplitude.
    3. For period or spectrum outputs, compare a known tone with the estimated period or ridge, then use a controlled sweep or simultaneous tones. Report bias, tracking delay, dropout, resolution or range clipping rather than a price gain. Match normalization and color scales. A lagging ridge in a sweep can reflect the finite trailing window, not an error at a stationary frequency.
    4. State what changed with the parameter, what the transformation explains, and which properties the experiment cannot establish. If a step produces saturation while a tone reveals sensitivity, explain the role of sign reversals or state reset.
    
    ## Build the LTI figure
    
    Copy [the settings example](../templates/frequency-response.json) to `assets/fr01.json` and adapt the series, labels and limits. `ifres` accepts `{description, signalLength, indicators, layout}` or a legacy array of entries. Each entry has `identifier`, optional `params`, and optional string `key`. Use distinct, descriptive keys for `lines` and `series`. Omitted keys derive from the mnemonic; repeats get `-2`, `-3`, etc. Only use a supported scalar update and scalar first output. The calculation does not read the market CSV or inherit study settings.
    
    ```sh
    shared=notes/indicators/shared
    assets=notes/indicators/common/simple-moving-average/assets
    (cd go && go build ./cmd/ifres)
    "$shared/make-fres.sh" "$assets" fr01
    ```
    
    For inspection, `go/ifres "$assets/fr01.json" "$scratch/check"` with `scratch=$(mktemp -d)` writes `check-data.json` and `check-layout.json`. Without a prefix the pair is `fres-data.json` and `fres-layout.json`; directory and suffix rules match `istudy`. An omitted layout yields `{}`. `go/ifres --summary "$assets/fr01.json"` prints the legacy preview, not JSON. The wrapper bundles the pair through `make-fres.cjs`; use the [same export and review steps](indicator-study.md) as for market charts.
    
    The data contain `frequencies` and ordered `series`. Each series holds `mnemonic`, `warmup` and six components with `data`, `min`, `max`. The Go JSON keys `amplitudeDecibel`, `amplitudePercent`, `powerDecibel`, `powerPercent`, `phaseDegrees` and `phaseDegreesUnwrapped` differ from the shorter viewer `yMode` names. Gaps are `null`. Min/max are domain hints, sometimes rounded or capped. Inspect **finite samples** over the displayed range, not just the hints. For example:
    
    ```sh
    node -e 'const data=require(process.argv[1]); for (const [key,series] of Object.entries(data.series)) for (const [name,part] of Object.entries(series)) if (part.data) { const values=part.data.filter(Number.isFinite); console.log(key,name,values.length,values.reduce((low,value)=>Math.min(low,value),Infinity),values.reduce((high,value)=>Math.max(high,value),-Infinity)); }' "$scratch/check-data.json"
    ```
    
    ## What the program actually computes
    
    - A probe counts zero updates until primed (limit 10,000). A fresh filter gets that many zeros, then an impulse of 1000 followed by zeros. Default length $N=1024$; choose a power of two at least 4. For long filter tails double $N$ and compare. The computed transform is finite, not an analytic proof of stability.
    - The viewer receives $M=N/2-1$ samples indexed $k=1,\ldots,M$, labeled $f_k=k/M$. By **display convention**, 1 is Nyquist and $P=2/f$ samples; period runs in the opposite direction to frequency. DC is absent. The actual FFT bins are $k/N$ cycles/sample, so the exact bin period is $N/k$. The plotted endpoint is not an independently measured Nyquist bin. Use actual bins for quantitative checks; explain the small grid difference when it matters.
    - For $H(e^{i\omega})=\sum_k h_k e^{-i\omega k}$, amplitude is $|H|$ and power is $|H|^2$. The tool references each to its **first bin**, falling back to the maximum for a zero reference. Percent is 100 times the ratio, capped at 200. The dB code applies $20\log_{10}$ to **both** ratios, clipping to $[-100,10]$ dB. Thus `powerDb` doubles the conventional $10\log_{10}$ power ratio before clipping. Prefer `amplitudeDb` for standard dB comparisons and `powerPct` for relative power. A first-bin reference can obscure a high-pass or band-pass peak. If clipped data hide the answer, don't fix it by widening the axis; use a controlled sinusoid test or a separately derived, clearly labeled plot.
    - `phaseDeg` wraps at ±180°. The implementation's `phaseDegUnwrapped` uses a 179° jump threshold and an accumulated jump correction. Inspect it against wrapped phase and known delay; don't assume a textbook unwrap. Ignore phase near zeros and numerical noise. At nonzero angular frequency phase delay is $-\phi/\omega$ and group delay is $-d\phi/d\omega$ with phase in radians, continuous on the band of interest. Neither equals “bars late everywhere” by default.
    
    ## Layout decisions
    
    | Question | Starting view | Check |
    |---|---|---|
    | How much of a swing survives? | `xMode: period`, `xScale: log`, `yMode: amplitudePct` | 100% is the reference, not a guarantee of unity gain. Include peaks above it. |
    | Where does rejection start? | `amplitudeDb`, log period or linear `frequency` | A conventional half-power point is about −3.01 amplitude dB **relative to the intended passband**. Verify the reference first. |
    | What fraction of power remains? | `powerPct`, linear y | 50% power corresponds to about 70.71% amplitude. Don't read it as a halving of amplitude. |
    | Does delay vary? | `phaseDeg` for wrapping, `phaseDegUnwrapped` for continuous regions | Pair with amplitude, zoom the useful passband, check a known phase analytically. |
    
    `layout.charts` is an array of subplots; the root also supplies defaults. Start with one column, aligned x ranges and the same series colors. Set `columns`, `height`, `gap`, `legend` (`shared` or `perChart`), `margin` and `grid` as needed. Select `series` by key, or use `lines` with `series`, `color`, `width`, `dash`, `mnemonic`. Use `interpolation: linear` around sharp notches. Prefer `minPeriod/maxPeriod`, `minFrequency/maxFrequency`, `minDb/maxDb`, `minPct/maxPct`, `minDeg/maxDeg`; generic `xMin/xMax/yMin/yMax` override them. Log x requires strictly positive bounds. `horizontals` and `verticals` can extend the domain. Keep labels and units visible.
    
    Check the union of all plotted ranges, then choose explicit limits with headroom. Separate curves if one compresses the others. If a useful close-up omits deep notches, disclose the clipping or add an overview. For an SMA sanity check, the first theoretical null is at period $N_{\rm window}$ and the main-lobe delay is $(N_{\rm window}-1)/2$ samples; a discrete grid need not hit that exact zero.
    # Publication review
    
    Review the actual entry and artifacts, not just the outline. Fix errors within the approved scope. In review-only mode identify the affected section, evidence, consequence and proposed correction without modifying files.
    
    ## Read as a trader
    
    - Can the lead identify the exact measurement, inputs, output units and variant? Can the reader find the same core topics as in other entries? Remove template prompts and narrative staging.
    - For each trading question, locate the observed feature, the interpretation and a concrete case in which the inference fails. Check information availability at decision time, retrospective revisions and selection bias. A single favorable interval is not a backtest.
    - Does the physical comparison predict a visible effect, and does the conceptual distinction explain a limit on interpretation? Remove analogies that do not survive the mathematics. Check clarity against [the style guide](writing-style.md).
    
    ## Read as a mathematician
    
    - Recalculate a nontrivial value independently from the definition. Verify notation, signs, units, order of updates, seeds, first valid sample, limiting cases, guards and missing inputs. Render the inline and display LaTeX, including tables and appendix references. Match the source variant, settings and equations to the charted implementation.
    - Check every numerical parameter and distinguish requirements, defaults, published choices and experiment values. Inspect the five implementations where available; compare actual vectors if claiming numerical parity. Report untested paths or discrepancies.
    - Verify the first changed step index, prior settling, reference level, peak offsets, observation horizon and the meaning of any overshoot percentage. For a non-tracking output check the chosen alternative metric. Verify the frequency axis, gain reference, units, clipping and phase validity. For a nonlinear or adaptive method require controlled periodic evidence and an explicit limit on generalization.
    
    ## Read as a maintainer
    
    - From the article directory run `bash assets/run.sh` for the new template, with `--svg` when available. Follow [manual export](indicator-study.md) otherwise. Verify each recipe, input and `include` path. Check every numbered settings stem against a fresh HTML and SVG. Preserve tuned runners and confirm all requested charts are reproducible.
    - Check a value or event per figure against underlying output, not a screenshot. Open standalone HTML offline and SVG outside the viewer. Inspect full and article sizes, line identities, gradients, units, legibility, clipping, dark background, transitions, axes and warmup gaps. Check that no comparison depends solely on hover or a color name.
    - Verify links from their containing files, figure numbers, descriptive alt text, captions, sources, cover edition or issue, credits and reuse terms. Ensure original diagrams are self-contained SVGs. Resolve all citations, including those in captions and appendices, against the alphabetical APA 7 list and unique BibTeX records in both directions. Verify locators and distinguish metadata access from reading the work.
    - Inspect the file inventory, `git status --short` and `git diff --check` when available. Confirm new files are trackable and no unintended settings, binaries, temporary data/layout JSON, dependencies, machine-specific paths or sibling changes enter the deliverable. Preserve pre-existing unrelated edits.
    
    Report the destination, variant, generated figures, reproduction commands, evidence checked and any unresolved source, computational or visual issues. If required evidence or artwork is missing, identify the entry as a draft and state the next concrete step. An unavailable optional cover does not by itself block publication.
    Use the Markdown inside the fence as the article skeleton. Links in it resolve from the completed article directory, not from this template.
    
    ```md
    # [Full indicator name] ([abbreviation])
    
    [Define the quantity, input, calculation, output, time reference and variant in a short lead. Replace all prompts; omit an unused abbreviation.]
    
    ## History and development
    
    [Origins, original problem, verified publications, later developments and variants, with author–date citations.]
    
    ## Purpose and trading applications
    
    [Questions the reading answers, a practical comparison and a counterexample.]
    
    ![Describe the visible relationship between input and output](assets/s01.svg)
    
    *Figure 1. [Market, sample interval, settings, observation and qualification.]* [Interactive chart](assets/s01.html)
    
    ## Intuition
    
    [Operation in words, physical correspondence, conceptual distinction, prediction and limits. Insert a local explanatory SVG when useful.]
    
    ## Parameters
    
    | Parameter and symbol | Units and domain | Default or required | Meaning and effect |
    |---|---|---|---|
    | [Name, symbol] | [Units, restrictions] | [Verified value] | [Effect, interactions, figure] |
    
    [Replace a small table with prose when clearer. Explain the chart comparing settings.]
    
    ## Mathematical formulation
    
    [Inputs, notation, derivation, seeds, first valid sample, exceptional cases, units and output interpretation. Link long derivations to appendices.]
    
    ## Step response
    
    [Initial state, step levels and index, settings, chart, measurements, overshoot or undershoot and mechanism.]
    
    ## Frequency response
    
    [Applicable theory or reason for empirical analysis, stimulus, chart, parameter comparison, interpretation and limits.]
    
    ## Interpretation and limitations
    
    [Connect the experiments to market behavior. Explain what cannot be inferred and why.]
    
    ## References
    
    [BibTeX](references.bib)
    
    [Alphabetical APA 7 entries for cited works. Place permitted covers with historical discussion or the appropriate entry.]
    
    ## Appendix A. [Derivation or supplementary comparison]
    
    [Include only when needed.]
    ```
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
    
    ```sh
    bash "$assets/run.sh"
    "$shared/make-study.sh" "$assets" s01
    ```
    
    The first command builds all numbered settings in the new template, the second only one. Older runners may require `(cd "$assets" && bash run.sh)` and may list each chart explicitly. Extend them without losing existing figures. The wrapper runs `istudy <settings.json> [output-prefix-or-dir]` then `node make-study.cjs data.json layout.json output.html`, cleaning only its temporary pair. For measurement or debugging keep the pair outside the checkout:
    
    ```sh
    scratch=$(mktemp -d)
    go/istudy "$assets/s01.json" "$scratch/check"
    node "$shared/make-study.cjs" "$scratch/check-data.json" "$scratch/check-layout.json" "$scratch/check.html"
    ```
    
    Default filenames are `study-data.json` and `study-layout.json`. An existing directory or trailing slash puts those names there. A prefix yields `PREFIX-data.json` and `PREFIX-layout.json`. Compare primary timestamps with output arrays, including `null` warmup samples; inspect series keys, pane membership and values before assuming a rendering problem. Change the source settings, not the embedded HTML, and regenerate.
    
    Other direct entry points: `PYTHONPATH=. python3 -m py.cmd.istudy`, `node --loader ./ts/loader.js ts/dist/cmd/istudy/main.js` after `(cd ts && npm run build)`, `rs/target/release/istudy`, `zig/zig-out/bin/istudy`. Append settings and output arguments. Their sources are under `py/cmd`, `ts/cmd`, `rs/src/cmd`, `zig/src/cmd` and `go/cmd`. The same locations apply to `ifres`.
    
    ## Export either viewer
    
    Use the [export helper](../scripts/export-svg.cjs) with a Node-resolvable Playwright package and its Chromium build. If absent and installation is authorized, isolate dependencies outside the checkout:
    
    ```sh
    tools=$(mktemp -d)
    npm install --prefix "$tools" playwright
    "$tools/node_modules/.bin/playwright" install chromium
    export NODE_PATH="$tools/node_modules${NODE_PATH:+:$NODE_PATH}"
    node "$skill/scripts/export-svg.cjs" "$assets/s01.html" "$assets/fr01.html"
    ```
    
    Pass only existing files. Alternatively `bash "$assets/run.sh" --svg` on the new runner builds and exports all charts. The helper opens trusted local files at 1440 × 1100, device scale 1, UTC browser, en-US, dark theme, and uses **Save SVG**. It does not turn the chart into a screenshot. It replaces the same-stem SVG after basic validation. Local clock-time data still use their given labels. Verify time-zone-sensitive charts explicitly.
    
    Manual fallback: open the generated HTML, choose **Dark**, restore the intended selection and layout, wait for rendering, click **Save SVG**, and rename the timestamped download to the exact HTML stem in `assets/`. Reproduce any manual zoom or layout edits in settings and re-export. Open the SVG separately on a light page too. Check missing layers, labels, color contrast, seams, repeated dates, hidden clipping and any interactive guides accidentally left behind. Automation is not a visual review.
    ✓ • 0ms

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/references/quality-review.md; cat notes/indicators/shared/skills/indicator-description/templates/description.md; cat notes/indicators/john-ehlers/elegant-oscillator/assets/{s02.json,s03.json}; head -120 notes/indicators/john-ehlers/elegant-oscillator/assets/analysis.py; head -65 notes/indicators/shared/make-study.sh; ls -l go/istudy; which go zig rustc cargo node python3; ls ~/.npm/_npx/*/node_modules/playwright/package.json; ls ~/.cache/ms-playwright; ls ts/node_modules/.bin | head; head -3 notes/indicators/shared/data/ant.csv; wc -l notes/indicators/shared/data/ant.csv; ls /tmp/AGENTS.md
    # Publication review
    
    Review the actual entry and artifacts, not just the outline. Fix errors within the approved scope. In review-only mode identify the affected section, evidence, consequence and proposed correction without modifying files.
    
    ## Read as a trader
    
    - Can the lead identify the exact measurement, inputs, output units and variant? Can the reader find the same core topics as in other entries? Remove template prompts and narrative staging.
    - For each trading question, locate the observed feature, the interpretation and a concrete case in which the inference fails. Check information availability at decision time, retrospective revisions and selection bias. A single favorable interval is not a backtest.
    - Does the physical comparison predict a visible effect, and does the conceptual distinction explain a limit on interpretation? Remove analogies that do not survive the mathematics. Check clarity against [the style guide](writing-style.md).
    
    ## Read as a mathematician
    
    - Recalculate a nontrivial value independently from the definition. Verify notation, signs, units, order of updates, seeds, first valid sample, limiting cases, guards and missing inputs. Render the inline and display LaTeX, including tables and appendix references. Match the source variant, settings and equations to the charted implementation.
    - Check every numerical parameter and distinguish requirements, defaults, published choices and experiment values. Inspect the five implementations where available; compare actual vectors if claiming numerical parity. Report untested paths or discrepancies.
    - Verify the first changed step index, prior settling, reference level, peak offsets, observation horizon and the meaning of any overshoot percentage. For a non-tracking output check the chosen alternative metric. Verify the frequency axis, gain reference, units, clipping and phase validity. For a nonlinear or adaptive method require controlled periodic evidence and an explicit limit on generalization.
    
    ## Read as a maintainer
    
    - From the article directory run `bash assets/run.sh` for the new template, with `--svg` when available. Follow [manual export](indicator-study.md) otherwise. Verify each recipe, input and `include` path. Check every numbered settings stem against a fresh HTML and SVG. Preserve tuned runners and confirm all requested charts are reproducible.
    - Check a value or event per figure against underlying output, not a screenshot. Open standalone HTML offline and SVG outside the viewer. Inspect full and article sizes, line identities, gradients, units, legibility, clipping, dark background, transitions, axes and warmup gaps. Check that no comparison depends solely on hover or a color name.
    - Verify links from their containing files, figure numbers, descriptive alt text, captions, sources, cover edition or issue, credits and reuse terms. Ensure original diagrams are self-contained SVGs. Resolve all citations, including those in captions and appendices, against the alphabetical APA 7 list and unique BibTeX records in both directions. Verify locators and distinguish metadata access from reading the work.
    - Inspect the file inventory, `git status --short` and `git diff --check` when available. Confirm new files are trackable and no unintended settings, binaries, temporary data/layout JSON, dependencies, machine-specific paths or sibling changes enter the deliverable. Preserve pre-existing unrelated edits.
    
    Report the destination, variant, generated figures, reproduction commands, evidence checked and any unresolved source, computational or visual issues. If required evidence or artwork is missing, identify the entry as a draft and state the next concrete step. An unavailable optional cover does not by itself block publication.
    Use the Markdown inside the fence as the article skeleton. Links in it resolve from the completed article directory, not from this template.
    
    ```md
    # [Full indicator name] ([abbreviation])
    
    [Define the quantity, input, calculation, output, time reference and variant in a short lead. Replace all prompts; omit an unused abbreviation.]
    
    ## History and development
    
    [Origins, original problem, verified publications, later developments and variants, with author–date citations.]
    
    ## Purpose and trading applications
    
    [Questions the reading answers, a practical comparison and a counterexample.]
    
    ![Describe the visible relationship between input and output](assets/s01.svg)
    
    *Figure 1. [Market, sample interval, settings, observation and qualification.]* [Interactive chart](assets/s01.html)
    
    ## Intuition
    
    [Operation in words, physical correspondence, conceptual distinction, prediction and limits. Insert a local explanatory SVG when useful.]
    
    ## Parameters
    
    | Parameter and symbol | Units and domain | Default or required | Meaning and effect |
    |---|---|---|---|
    | [Name, symbol] | [Units, restrictions] | [Verified value] | [Effect, interactions, figure] |
    
    [Replace a small table with prose when clearer. Explain the chart comparing settings.]
    
    ## Mathematical formulation
    
    [Inputs, notation, derivation, seeds, first valid sample, exceptional cases, units and output interpretation. Link long derivations to appendices.]
    
    ## Step response
    
    [Initial state, step levels and index, settings, chart, measurements, overshoot or undershoot and mechanism.]
    
    ## Frequency response
    
    [Applicable theory or reason for empirical analysis, stimulus, chart, parameter comparison, interpretation and limits.]
    
    ## Interpretation and limitations
    
    [Connect the experiments to market behavior. Explain what cannot be inferred and why.]
    
    ## References
    
    [BibTeX](references.bib)
    
    [Alphabetical APA 7 entries for cited works. Place permitted covers with historical discussion or the appropriate entry.]
    
    ## Appendix A. [Derivation or supplementary comparison]
    
    [Include only when needed.]
    ```
    {
        "description":"Step at 02:08 (index 128) · Elegant Oscillator · dimensionless",
        "data":{"file":"step-up.csv","type":"scalar","key":"input","mnemonic":"Step 100 to 110","delimiter":";","hasHeader":false},
        "layout":{"nav":false,"interpolation":"linear","timeTicksFormat":"%H:%M","pricePaneHeight":155,"indicatorPaneHeight":225,"margin":{"right":48}},
        "indicators":[
            {"identifier":"elegantOscillator","params":{"bandEdge":10},"outputs":{"0":{"group":"elosc","mnemonic":"P = 10","color":"#ffb74d","width":1.8,"dash":"5,2"}}},
            {"identifier":"elegantOscillator","params":{"bandEdge":20},"outputs":{"0":{"group":"elosc","mnemonic":"P = 20","color":"#81e6c0","width":2.2,"horizontals":[{"value":0,"color":"#9ba8b7"}]}}},
            {"identifier":"elegantOscillator","params":{"bandEdge":30},"outputs":{"0":{"group":"elosc","mnemonic":"P = 30","color":"#b3a5ff","width":1.9,"dash":"10,3"}}}
        ]
    }
    {
        "include":"s02.json",
        "description":"Ramp from 02:08 · Elegant Oscillator · dimensionless",
        "data":{"file":"ramp.csv","mnemonic":"Ramp +0.1 per sample"}
    }
    import cmath
    import json
    import math
    import runpy
    from pathlib import Path
    
    from figures import draw
    from inputs import tone
    
    
    EDGES = (10, 20, 30)
    
    
    def coefficients(edge, printed=False):
        angle = (1.414 if printed else math.sqrt(2)) * math.pi / edge
        radius = math.exp(-1.414 * 3.14159 / edge if printed else -angle)
        first = 2 * radius * math.cos(angle)
        second = -radius * radius
        return 1 - first - second, first, second
    
    
    def calculate(prices, edge, printed=False):
        feed, first, second = coefficients(edge, printed)
        change = [None, None] + [new - old for old, new in zip(prices, prices[2:])]
        rms = [None] * 51
        limited = [0.0] * 51
        result = [0.0] * 51
        for index in range(51, len(prices)):
            energy = math.fsum(value * value for value in change[index - 49:index + 1])
            rms.append(math.sqrt(energy / 50))
            limited.append(math.tanh(change[index] / rms[-1]) if rms[-1] else 0.0)
            result.append(feed * (limited[-1] + limited[-2]) / 2 + first * result[-1] + second * result[-2])
        result[:51] = [None] * 51
        return change, rms, limited, result
    
    
    def projection(values, period, harmonic=1):
        assert len(values) % period == 0
        weights = [cmath.exp(-1j * math.tau * harmonic * index / period) for index in range(period)]
        return 2 * sum(value * weights[index % period] for index, value in enumerate(values)) / len(values)
    
    
    def fixtures():
        data = runpy.run_path('../../../../../py/indicators/john_ehlers/elegant_oscillator/test_testdata.py')
        prices = data['INPUT_CLOSE']
        for edge in (1, 2, 3, 5, 8, 10, 15, 20, 20.5, 30, 50, 252):
            expected = data['EXPECTED_BE' + str(edge).replace('.', '_')]
            values = calculate(prices, edge)[-1]
            assert len(expected) == len(values) == 252 and all(map(math.isnan, expected[:51]))
            assert all(map(math.isfinite, expected[51:])) and all(value is None for value in values[:51])
            error = max(abs(left - right) for left, right in zip(expected[51:], values[51:]))
            assert error < 1e-13, (edge, error)
        stages = calculate(prices, 20)
        rounded = calculate(prices, 20, True)[-1]
        print('Fixture at 51:', [stage[51] for stage in stages])
        print('Printed constants, maximum change:', max(abs(left - right) for left, right in zip(stages[-1][51:], rounded[51:])))
    
    
    def check_study(number, filename):
        html = Path(f's{number:02}.html').read_text(encoding='utf-8')
        series = json.JSONDecoder().raw_decode(html.rsplit('loadFile(', 1)[1])[0]['series']
        rows = series['ant' if number == 1 else 'input']['data']
        source = [line.split(';') for line in Path(filename).read_text().splitlines()]
        prices = [float(row[1]) for row in source]
        assert prices[-len(rows):] == [row.get('price', row.get('value')) for row in rows]
        assert all(row['time'] == raw[0].replace(' ', 'T') + ':00' for row, raw in zip(rows, source[-len(rows):]))
        results = {}
        for edge in EDGES:
            points = series[f'elosc-{edge}']['data']
            assert len(rows) == len(points) and all(row['time'] == point['time'] for row, point in zip(rows, points))
            change, rms, _, values = calculate(prices, edge)
            actual = [point['value'] for point in points]
            pairs = list(zip(actual, values[-len(rows):]))
            assert all((left is None) == (right is None) for left, right in pairs)
            error = max(abs(left - right) for left, right in pairs if left is not None)
            assert error < 1e-13, (number, edge, error)
            results[edge] = values
            print(f's{number:02} P={edge} max error {error:.2g}', end=': ')
            if number == 1:
                visible = [point for point in points if '2026-12-11T09:15' <= point['time'] < '2026-12-11T16:16']
                crossings = sum(left['value'] * right['value'] < 0 for left, right in zip(visible, visible[1:]))
                assert crossings == {10: 61, 20: 37, 30: 21}[edge]
                print('zero crossings', crossings)
            elif number == 2:
                tail = values[128:]
                assert change[128:130] == [10, 10] and rms[179] == 0 and not any(values[51:128])
                threshold = 0.02 * max(tail)
                settle = 1 + max(index for index, value in enumerate(tail) if abs(value) > threshold)
                print('first, peak, offset, trough, offset, settle, at +51:', tail[0], max(tail), tail.index(max(tail)),
                      min(tail), tail.index(min(tail)), settle, tail[51])
            elif number == 3:
                assert abs(values[-1] - math.tanh(1)) < 1e-13
                print('peak, offset, last:', max(values[128:]), values.index(max(values[128:])) - 128, values[-1])
            elif number == 4:
                assert not any(values[51:])
                print('zero throughout')
            elif number == 9:
                reference = calculate([100 + 2 * tone(index, 20) for index in range(1024)], edge)[-1]
                differences = [abs(left - right) for left, right in zip(values[512:], reference[512:])]
                print('RMS at 511, 512, 563:', *(rms[index] for index in (511, 512, 563)),
                      'max deviation, offset, last offset > 0.001:', max(differences), differences.index(max(differences)),
                      max(index for index, value in enumerate(differences) if value > 0.001))
            else:
                periods = {5: (8,), 6: (20,), 7: (64,), 8: (20,), 10: (8, 64)}[number]
                for period in periods:
                    component = projection(values[640:], period)
                    print('period, amplitude, phase°:', period, abs(component), math.degrees(cmath.phase(component)))
                    if len(periods) == 1:
                        peak = max(range(period), key=lambda index: values[640 + index])
                        print('3rd, peak offset:', abs(projection(values[640:], period, 3)),
                              (peak + period // 2) % period - period // 2)
        return results
    
    
    def sweep():
        curves = {edge: [] for edge in EDGES}
        for period in range(4, 129):
            count = period * math.ceil(640 / period)
            prices = [100 + 2 * tone(index, period) for index in range(2 * count)]
            for edge in EDGES:
    #!/usr/bin/env bash
    set -euo pipefail
    
    shared=$(cd "$(dirname "$0")" && pwd)
    assets=${1:?expected assets directory}
    name=${2:?expected settings basename}
    binary=${ISTUDY:-"$shared/../../../go/istudy"}
    tmp=$(mktemp -d)
    trap 'rm -f "$tmp/chart-data.json" "$tmp/chart-layout.json"; rmdir "$tmp"' EXIT
    "$binary" "$assets/$name.json" "$tmp/chart"
    node "$shared/make-study.cjs" "$tmp/chart-data.json" "$tmp/chart-layout.json" "$assets/$name.html"
    -rwxr-xr-x 1 dev dev 9593043 Dec 29 21:11 go/istudy
    /usr/local/bin/go
    /usr/local/bin/zig
    /home/dev/.cargo/bin/rustc
    /home/dev/.cargo/bin/cargo
    /home/dev/.nvm/versions/node/v26.13.0/bin/node
    /home/dev/.pyenv/shims/python3
    /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright/package.json
    chromium-1228
    chromium_headless_shell-1228
    ffmpeg-1011
    glob
    jasmine
    node-which
    rimraf
    tsc
    tsserver
    2026-11-24 04:00;85.11;81518.42554499999
    2026-11-24 04:01;84.93;156138.434709
    2026-11-24 04:02;84.75;5672.846378
    14249 notes/indicators/shared/data/ant.csv
    ls: cannot access '/tmp/AGENTS.md': No such file or directory
    ✗ (2) • 0ms

## Activity

    $ cat notes/indicators/john-ehlers/elegant-oscillator/assets/{s02.json,s05.json}; cat notes/indicators/john-ehlers/elegant-oscillator/references.bib | head -70; cat notes/indicators/john-ehlers/super-smoother/references.bib | head -65; ls ../znote/inputs/john-ehlers/tasc | rg 'quotient|elegant|whiter'; cat ts/package.json | head -60; ls ts/dist/indicators/john-ehlers/universal-oscillator; rg -n 'epsilon|tolerance|1e-|1\.0e-' {go/indicators/johnehlers/universaloscillator/universaloscillator_test.go,ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.spec.ts,py/indicators/john_ehlers/universal_oscillator/test_universal_oscillator.py,rs/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.rs,zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig} | head -28; ls -l rs/target/release/istudy zig/zig-out/bin/istudy; cat notes/indicators/shared/skills/indicator-description/references/frequency-response.md | tail -22
    {
        "description":"Step at 02:08 (index 128) · Elegant Oscillator · dimensionless",
        "data":{"file":"step-up.csv","type":"scalar","key":"input","mnemonic":"Step 100 to 110","delimiter":";","hasHeader":false},
        "layout":{"nav":false,"interpolation":"linear","timeTicksFormat":"%H:%M","pricePaneHeight":155,"indicatorPaneHeight":225,"margin":{"right":48}},
        "indicators":[
            {"identifier":"elegantOscillator","params":{"bandEdge":10},"outputs":{"0":{"group":"elosc","mnemonic":"P = 10","color":"#ffb74d","width":1.8,"dash":"5,2"}}},
            {"identifier":"elegantOscillator","params":{"bandEdge":20},"outputs":{"0":{"group":"elosc","mnemonic":"P = 20","color":"#81e6c0","width":2.2,"horizontals":[{"value":0,"color":"#9ba8b7"}]}}},
            {"identifier":"elegantOscillator","params":{"bandEdge":30},"outputs":{"0":{"group":"elosc","mnemonic":"P = 30","color":"#b3a5ff","width":1.9,"dash":"10,3"}}}
        ]
    }
    {
        "include":"s02.json",
        "description":"Period 8 · final 64 samples · Elegant Oscillator · dimensionless",
        "data":{"file":"tone-8-a2.csv","mnemonic":"Period 8, A = 2","last":64,"warmup":true}
    }
    @article{ehlers2002fisher,
      author = {Ehlers, John F.},
      title = {Using the {Fisher} Transform},
      journal = {Technical Analysis of Stocks \& Commodities},
      year = {2002},
      month = nov,
      volume = {20},
      number = {11},
      pages = {40--42},
      url = {https://store.traders.com/v2040usfistr.html},
      urldate = {2026-12-31},
      note = {The publisher lists November, not October as cited in the 2022 article}
    }
    
    @article{ehlers2004inversefisher,
      author = {Ehlers, John F.},
      title = {The Inverse {Fisher} Transform},
      journal = {Technical Analysis of Stocks \& Commodities},
      year = {2004},
      month = may,
      volume = {22},
      number = {5},
      pages = {38--40, 42},
      url = {https://store.traders.com/v223infitrby.html},
      urldate = {2026-12-31}
    }
    
    @article{ehlers2021marketdata,
      author = {Ehlers, John F.},
      title = {A Technical Description of Market Data for Traders},
      journal = {Technical Analysis of Stocks \& Commodities},
      year = {2021},
      month = may,
      volume = {39},
      number = {5},
      pages = {8--14},
      url = {https://store.traders.com/stcov398tede.html},
      urldate = {2026-12-31}
    }
    
    @article{ehlers2022inversefisher,
      author = {Ehlers, John F.},
      title = {Inverse {Fisher} Transform Redux: An Elegant Oscillator},
      journal = {Technical Analysis of Stocks \& Commodities},
      year = {2022},
      month = feb,
      volume = {40},
      number = {2},
      pages = {20--23},
      url = {https://store.traders.com/stcov402infi.html},
      urldate = {2026-12-31},
      note = {Page range from the publisher's catalog; the supplied transcription starts at 19}
    }
    
    @article{tasc2022traderstips02,
      author = {{Technical Analysis, Inc.}},
      title = {Traders' Tips},
      journal = {Technical Analysis of Stocks \& Commodities},
      year = {2022},
      month = feb,
      volume = {40},
      number = {2},
      pages = {50--56},
      url = {https://store.traders.com/stcov405trti1.html},
      urldate = {2026-12-31},
      note = {Consulted the accompanying TradeStation, MetaStock and TradingView listings in the supplied February code collection}
    }
    @book{ehlers2004cybernetic,
      author    = {Ehlers, John F.},
      title     = {Cybernetic Analysis for Stocks and Futures: Cutting-Edge {DSP} Technology to Improve Your Trading},
      year      = {2004},
      publisher = {Wiley},
      series    = {Wiley Trading},
      isbn      = {9780471463078},
      url       = {https://www.wiley-vch.de/en/areas-interest/finance-economics-law/cybernetic-analysis-for-stocks-and-futures-978-0-471-46307-8},
      urldate   = {2026-12-30},
      note      = {Chapter 13, Figure 13.8: two-pole direct-input version}
    }
    
    @book{ehlers2013cycle,
      author    = {Ehlers, John F.},
      title     = {Cycle Analytics for Traders: Advanced Technical Trading Concepts},
      year      = {2013},
      publisher = {Wiley},
      series    = {Wiley Trading},
      isbn      = {9781118728611},
      doi       = {10.1002/9781118728611},
      url       = {https://doi.org/10.1002/9781118728611},
      note      = {Chapter 3, Smoothing Filters on Steroids, pp. 25--37, Equation 3-3}
    }
    
    @article{ehlers2014predictive,
      author  = {Ehlers, John F.},
      title   = {Predictive and Successful Indicators},
      journal = {Technical Analysis of Stocks \& Commodities},
      year    = {2014},
      month   = jan,
      volume  = {32},
      number  = {1},
      pages   = {16--25},
      url     = {https://store.traders.com/stcov321pran.html},
      urldate = {2026-12-30}
    }
    
    @article{traderstips2014january,
      author  = {{Technical Analysis, Inc.}},
      title   = {Traders' Tips},
      journal = {Technical Analysis of Stocks \& Commodities},
      year    = {2014},
      month   = jan,
      volume  = {32},
      number  = {1},
      pages   = {56--60},
      url     = {https://store.traders.com/stcov325trti.html},
      urldate = {2026-12-30},
      note    = {Online supplement: {AmiBroker} section by Tomasz Janeczko, {SuperSmoother} function}
    }
    2014-08-the-quotient-transform
    2015-01-whiter-is-brighter
    {
      "name": "@zpano/ts",
      "version": "1.0.0",
      "type": "module",
      "private": true,
      "description": "Multi-module financial library — TypeScript implementation",
      "scripts": {
        "build": "tsc",
        "test": "npm run build && node --loader ./loader.js node_modules/.bin/jasmine --config=jasmine.json",
        "clean": "rimraf dist"
      },
      "devDependencies": {
        "@types/jasmine": "^5.1.4",
        "@types/node": "^20.11.0",
        "jasmine": "^5.1.0",
        "rimraf": "^5.0.5",
        "typescript": "^5.3.3"
      }
    }
    output.d.ts
    output.d.ts.map
    output.js
    output.js.map
    params.d.ts
    params.d.ts.map
    params.js
    params.js.map
    testdata.d.ts
    testdata.d.ts.map
    testdata.js
    testdata.js.map
    universal-oscillator.d.ts
    universal-oscillator.d.ts.map
    universal-oscillator.js
    universal-oscillator.js.map
    universal-oscillator.spec.d.ts
    universal-oscillator.spec.d.ts.map
    universal-oscillator.spec.js
    universal-oscillator.spec.js.map
    zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig:355:const fixture_tolerance: f64 = 5e-13;
    zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig:356:const exact_tolerance: f64 = 1e-13;
    zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig:380:fn expectCloseOrNan(actual: f64, expected: f64, tolerance: f64) !void {
    zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig:386:    try testing.expect(@abs(actual - expected) <= tolerance);
    zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig:412:            try expectCloseOrNan(actual, case_item.expected[bar_index], fixture_tolerance);
    zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig:413:            try expectCloseOrNan(instance.value(), case_item.expected[bar_index], fixture_tolerance);
    zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig:522:        try expectCloseOrNan(bar_out.value, scalar_out.value, exact_tolerance);
    zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig:523:        try expectCloseOrNan(quote_out.value, scalar_out.value, exact_tolerance);
    zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig:524:        try expectCloseOrNan(trade_out.value, scalar_out.value, exact_tolerance);
    zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig:538:        const expected_peak = 1e-7 * math.pow(f64, 0.991, @floatFromInt(bar_index));
    zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig:539:        try testing.expect(@abs(startup_ind.state().peak - expected_peak) <= 1e-22);
    zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig:542:    try expectCloseOrNan(startup_ind.state().white_1, expected_white_bar_three, exact_tolerance);
    zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig:578:        try expectCloseOrNan(shifted_out, base_out, 1e-11);
    zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig:579:        try expectCloseOrNan(negated_out, -base_out, exact_tolerance);
    zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig:597:            exact_tolerance,
    zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig:625:            exact_tolerance,
    rs/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.rs:371:    const EXACT_TOLERANCE: f64 = 1e-13;
    rs/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.rs:373:    fn assert_close_or_nan(actual: f64, expected: f64, tolerance: f64, context: &str) {
    rs/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.rs:378:                actual.is_finite() && (actual - expected).abs() <= tolerance,
    rs/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.rs:605:            let expected_peak = 1e-7 * 0.991_f64.powi(bar_index as i32);
    rs/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.rs:606:            assert!((startup_ind.state().peak - expected_peak).abs() <= 1e-22);
    rs/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.rs:649:            assert_close_or_nan(shifted_out, base_out, 1e-11, &format!("shift[{bar_index}]"));
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.spec.ts:30:const EXACT_TOLERANCE = 1e-13;
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.spec.ts:56:    tolerance: number,
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.spec.ts:64:    expect(Math.abs(actual - expected)).withContext(context).toBeLessThanOrEqual(tolerance);
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.spec.ts:238:            const expectedPeak = 1e-7 * Math.pow(0.991, barIndex);
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.spec.ts:239:            expect(Math.abs(startupInd.state.peak - expectedPeak)).toBeLessThanOrEqual(1e-22);
    ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.spec.ts:274:            expectCloseOrNaN(shiftedOut, baseOut, 1e-11, `shift[${barIndex}]`);
    -rwxr-xr-x 2 dev dev  3564480 Dec 25 19:27 rs/target/release/istudy
    -rwxr-xr-x 1 dev dev 66015480 Dec 29 22:01 zig/zig-out/bin/istudy
    node -e 'const data=require(process.argv[1]); for (const [key,series] of Object.entries(data.series)) for (const [name,part] of Object.entries(series)) if (part.data) { const values=part.data.filter(Number.isFinite); console.log(key,name,values.length,values.reduce((low,value)=>Math.min(low,value),Infinity),values.reduce((high,value)=>Math.max(high,value),-Infinity)); }' "$scratch/check-data.json"
    ```
    
    ## What the program actually computes
    
    - A probe counts zero updates until primed (limit 10,000). A fresh filter gets that many zeros, then an impulse of 1000 followed by zeros. Default length $N=1024$; choose a power of two at least 4. For long filter tails double $N$ and compare. The computed transform is finite, not an analytic proof of stability.
    - The viewer receives $M=N/2-1$ samples indexed $k=1,\ldots,M$, labeled $f_k=k/M$. By **display convention**, 1 is Nyquist and $P=2/f$ samples; period runs in the opposite direction to frequency. DC is absent. The actual FFT bins are $k/N$ cycles/sample, so the exact bin period is $N/k$. The plotted endpoint is not an independently measured Nyquist bin. Use actual bins for quantitative checks; explain the small grid difference when it matters.
    - For $H(e^{i\omega})=\sum_k h_k e^{-i\omega k}$, amplitude is $|H|$ and power is $|H|^2$. The tool references each to its **first bin**, falling back to the maximum for a zero reference. Percent is 100 times the ratio, capped at 200. The dB code applies $20\log_{10}$ to **both** ratios, clipping to $[-100,10]$ dB. Thus `powerDb` doubles the conventional $10\log_{10}$ power ratio before clipping. Prefer `amplitudeDb` for standard dB comparisons and `powerPct` for relative power. A first-bin reference can obscure a high-pass or band-pass peak. If clipped data hide the answer, don't fix it by widening the axis; use a controlled sinusoid test or a separately derived, clearly labeled plot.
    - `phaseDeg` wraps at ±180°. The implementation's `phaseDegUnwrapped` uses a 179° jump threshold and an accumulated jump correction. Inspect it against wrapped phase and known delay; don't assume a textbook unwrap. Ignore phase near zeros and numerical noise. At nonzero angular frequency phase delay is $-\phi/\omega$ and group delay is $-d\phi/d\omega$ with phase in radians, continuous on the band of interest. Neither equals “bars late everywhere” by default.
    
    ## Layout decisions
    
    | Question | Starting view | Check |
    |---|---|---|
    | How much of a swing survives? | `xMode: period`, `xScale: log`, `yMode: amplitudePct` | 100% is the reference, not a guarantee of unity gain. Include peaks above it. |
    | Where does rejection start? | `amplitudeDb`, log period or linear `frequency` | A conventional half-power point is about −3.01 amplitude dB **relative to the intended passband**. Verify the reference first. |
    | What fraction of power remains? | `powerPct`, linear y | 50% power corresponds to about 70.71% amplitude. Don't read it as a halving of amplitude. |
    | Does delay vary? | `phaseDeg` for wrapping, `phaseDegUnwrapped` for continuous regions | Pair with amplitude, zoom the useful passband, check a known phase analytically. |
    
    `layout.charts` is an array of subplots; the root also supplies defaults. Start with one column, aligned x ranges and the same series colors. Set `columns`, `height`, `gap`, `legend` (`shared` or `perChart`), `margin` and `grid` as needed. Select `series` by key, or use `lines` with `series`, `color`, `width`, `dash`, `mnemonic`. Use `interpolation: linear` around sharp notches. Prefer `minPeriod/maxPeriod`, `minFrequency/maxFrequency`, `minDb/maxDb`, `minPct/maxPct`, `minDeg/maxDeg`; generic `xMin/xMax/yMin/yMax` override them. Log x requires strictly positive bounds. `horizontals` and `verticals` can extend the domain. Keep labels and units visible.
    
    Check the union of all plotted ranges, then choose explicit limits with headroom. Separate curves if one compresses the others. If a useful close-up omits deep notches, disclose the clipping or add an overview. For an SMA sanity check, the first theoretical null is at period $N_{\rm window}$ and the main-lobe delay is $(N_{\rm window}-1)/2$ samples; a discrete grid need not hit that exact zero.
    ✓ • 0ms

## Activity

    Searched the web for site:store.traders.com "Whiter Is Brighter" Ehlers 2015

## Activity

    Searched the web for site:wiley.com Cycle analytics for traders 9781118728611 Ehlers wiley 2013

## Reasoning

I'm focusing on designing and implementing scripts using apply_patch. I'll generate settings by manually editing files and then start running tests to ensure everything works as intended.

## Assistant

The publisher lists pages 16–22, not 17–22. I’ll record that discrepancy and start the port checks.

## Activity

    $ head -30 ts/package.json; ls ts/dist/indicators/john-ehlers/universal-oscillator; head -55 py/indicators/john_ehlers/universal_oscillator/test_universal_oscillator.py; rg -n 'test "' zig/src/indicators/john_ehlers/universal_oscillator/universal_oscillator.zig; head -35 ../znote/inputs/john-ehlers/tasc/2015-01-whiter-is-brighter/tips/tips.md; rg -n 'Peak|Quotient|100' ../znote/inputs/john-ehlers/tasc/2014-08-the-quotient-transform/content.md | tail -12; cat notes/indicators/shared/skills/indicator-description/templates/study.json | head -50; which apply_patch; which convert; which montage; ls -d ~/.npm/_npx/*/node_modules/katex; ls /tmp | rg 'katex|node_modules'
    {
      "name": "@zpano/ts",
      "version": "1.0.0",
      "type": "module",
      "private": true,
      "description": "Multi-module financial library — TypeScript implementation",
      "scripts": {
        "build": "tsc",
        "test": "npm run build && node --loader ./loader.js node_modules/.bin/jasmine --config=jasmine.json",
        "clean": "rimraf dist"
      },
      "devDependencies": {
        "@types/jasmine": "^5.1.4",
        "@types/node": "^20.11.0",
        "jasmine": "^5.1.0",
        "rimraf": "^5.0.5",
        "typescript": "^5.3.3"
      }
    }
    output.d.ts
    output.d.ts.map
    output.js
    output.js.map
    params.d.ts
    params.d.ts.map
    params.js
    params.js.map
    testdata.d.ts
    testdata.d.ts.map
    testdata.js
    testdata.js.map
    universal-oscillator.d.ts
    universal-oscillator.d.ts.map
    universal-oscillator.js
    universal-oscillator.js.map
    universal-oscillator.spec.d.ts
    universal-oscillator.spec.d.ts.map
    universal-oscillator.spec.js
    universal-oscillator.spec.js.map
    """Tests for Ehlers' Universal Oscillator indicator."""
    
    from __future__ import annotations
    
    import datetime
    import math
    import unittest
    
    from py.entities.bar import Bar
    from py.entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
    from py.entities.quote import Quote
    from py.entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
    from py.entities.scalar import Scalar
    from py.entities.trade import Trade
    from py.entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
    from py.indicators.core.adaptivity import Adaptivity
    from py.indicators.core.descriptors import descriptor_of
    from py.indicators.core.identifier import Identifier
    from py.indicators.core.input_requirement import InputRequirement
    from py.indicators.core.outputs.shape import Shape
    from py.indicators.core.pane import Pane
    from py.indicators.core.role import Role
    from py.indicators.core.volume_usage import VolumeUsage
    from py.indicators.factory.factory import create_indicator
    from py.indicators.john_ehlers.universal_oscillator import test_testdata as data
    from py.indicators.john_ehlers.universal_oscillator.output import (
        UniversalOscillatorOutput,
    )
    from py.indicators.john_ehlers.universal_oscillator.params import (
        UniversalOscillatorParams,
        default_params,
        format_number,
        universal_oscillator_mnemonic,
    )
    from py.indicators.john_ehlers.universal_oscillator.universal_oscillator import (
        UniversalOscillator,
    )
    
    FIXTURE_TOLERANCE = 5e-13
    EXACT_TOLERANCE = 1e-13
    
    REFERENCE_CASES: tuple[tuple[str, float, list[float]], ...] = (
        ("BE2", 2.0, data.EXPECTED_BE2),
        ("BE4", 4.0, data.EXPECTED_BE4),
        ("BE5", 5.0, data.EXPECTED_BE5),
        ("BE10", 10.0, data.EXPECTED_BE10),
        ("BE20", 20.0, data.EXPECTED_BE20),
        ("BE20_5", 20.5, data.EXPECTED_BE20_5),
        ("BE30", 30.0, data.EXPECTED_BE30),
        ("BE50", 50.0, data.EXPECTED_BE50),
        ("BE100", 100.0, data.EXPECTED_BE100),
        ("BE150", 150.0, data.EXPECTED_BE150),
        ("BE200", 200.0, data.EXPECTED_BE200),
        ("BE252", 252.0, data.EXPECTED_BE252),
    )
    389:test "UniversalOscillator: matches all 12 reference cases across 252 bars" {
    418:test "UniversalOscillator: mnemonic, metadata, and descriptor" {
    469:test "UniversalOscillator: entity adapters and vtable match scalar stream" {
    528:test "UniversalOscillator: startup, invariants, NaN, Inf, overflow, reset, and validation" {
    # Traders' Tips: January 2015
    
    - **Article:** Whiter Is Brighter by John F. Ehlers
    - **Traders' Tips URL:** [Traders' Tips, January 2015](https://traders.com/Documentation/FEEDbk_docs/2015/01/TradersTips.html)
    
    ---
    
    ## TradeStation: January 2015
    
    In "Whiter Is Brighter," author John Ehlers presents a new indicator he calls the universal oscillator. It is based on his theory that market data resembles pink noise, or as he puts it, "noise with memory."
    
    In his article, Ehlers has already provided some TradeStation code for his ultimate oscillator that could be used to create a short-term trading strategy. To facilitate using it with the TradeStation Scanner, we have added alerts to the indicator and have provided an example short-term trading strategy. You can apply the strategy to a TradeStation chart to perform a backtest on a symbol of your choice or you can use the strategy along with the TradeStation Portfolio Maestro to backtest your favorite portfolio.
    
    For convenience, we are providing this indicator code with alerts as well as the example strategy at our TradeStation and EasyLanguage support forum at https://www.tradestation.com/TASC-2015. The ELD filename is "_TASC_UniversalOscillator.ELD." For more information about EasyLanguage in general, please see https://www.tradestation.com/EL-FAQ. The code is also shown below:
    
    ```easylanguage
    _Ehlers_Universal Oscillator (Indicator)
    
    // Universal Oscillator
    // (c) 2014 John F. Ehlers
    // TASC January 2015
    inputs:
        BandEdge( 20 ) ;
    variables:
        WhiteNoise( 0 ),
        a1( 0 ),
        b1( 0 ),
        c1( 0 ),
        c2( 0 ),
        c3( 0 ),
        Filt(0),
        Peak(0),
        Universal( 0 ) ;
    
    once
    41:The stochastic and RSI indicators are usually computed to plot between zero and 100. For these indicators, translate by subtracting 50 and then dilate by dividing the difference by 50. As a result, the indicators are ready for the quotient transform because they will be constrained to be within the range of -1 and +1.
    67:  Peak(0),
    69:  Quotient(0);
    71://Highpass filter cyclic components whose periods are shorter than 100 bars
    72:alpha1 = (Cosine(.707*360 / 100) + Sine(.707*360 / 100) - 1) / Cosine(.707*360 / 100);
    86:Peak = .991*Peak[1];
    87:If AbsValue(Filt) > Peak Then Peak = AbsValue(Filt);
    90:If Peak <> 0 Then X = Filt / Peak;
    91:Quotient = (X + K) / (K*X + 1);
    93:Plot1(Quotient);
    146:  title     = {The Quotient Transform},
    159:  title        = {Traders' Tips: The Quotient Transform},
    {
        "description": "SMA: 10, 20 and 40 samples on the same trades",
        "include": "../../../shared/data/ant-settings.json",
        "layout": { "linearView": "line", "interpolation": "linear", "timeTicksFormat": "%H:%M" },
        "indicators": [
            { "identifier": "simpleMovingAverage", "params": { "length": 10 }, "outputs": { "0": { "color": "#ffb74d" } } },
            { "identifier": "simpleMovingAverage", "params": { "length": 20 }, "outputs": { "0": { "color": "#81c784" } } },
            { "identifier": "simpleMovingAverage", "params": { "length": 40 }, "outputs": { "0": { "color": "#ce93d8" } } }
        ]
    }
    /home/dev/.codex/tmp/arg0-linux/codex-arg0KtgsAo/apply_patch
    /usr/bin/convert
    /usr/bin/montage
    ls: cannot access '/home/dev/.npm/_npx/*/node_modules/katex': No such file or directory
    ✗ (1) • 0ms

## Activity

    $ zig build test -Dtest-filter=UniversalOscillator --summary all 2>&1 | head -25
    error: checking cache failed: manifest_create ReadOnlyFileSystem
    ✓ • 42ms

## Activity

    $ cargo test --lib universal_oscillator 2>&1 | tail -20
        |                   ^^^^^^^^^^^^^^^^
    ...
    295 |     pub(crate) fn mu_bullish(&self, o: f64, c: f64, shift: usize) -> f64 {
        |                   ^^^^^^^^^^
    ...
    301 |     pub(crate) fn mu_bearish(&self, o: f64, c: f64, shift: usize) -> f64 {
        |                   ^^^^^^^^^^
    
    warning: `zpano` (lib test) generated 107 warnings (run `cargo fix --lib -p zpano --tests` to apply 10 suggestions)
        Finished `test` profile [unoptimized + debuginfo] target(s) in 0.03s
         Running unittests src/lib.rs (target/debug/build/zpano/c8f1cd57caebed68/out/zpano-c8f1cd57caebed68)
    
    running 4 tests
    test indicators::john_ehlers::universal_oscillator::universal_oscillator::tests::test_mnemonic_metadata_and_descriptor ... ok
    test indicators::john_ehlers::universal_oscillator::universal_oscillator::tests::test_entity_routing ... ok
    test indicators::john_ehlers::universal_oscillator::universal_oscillator::tests::test_reference_fixtures ... ok
    test indicators::john_ehlers::universal_oscillator::universal_oscillator::tests::test_startup_invariants_nan_overflow_reset_and_validation ... ok
    
    test result: ok. 4 passed; 0 failed; 0 ignored; 0 measured; 2424 filtered out; finished in 0.05s
    
    ✓ • 126ms

## Activity

    $ go test ./indicators/johnehlers/universaloscillator && go build -o /tmp/unosc-istudy ./cmd/istudy
    ok      zpano/indicators/johnehlers/universaloscillator    0.008s
    ✓ • 1.39s

## Activity

    $ zig build test -Dtest-filter=UniversalOscillator --summary all
    Build Summary: 73/73 steps succeeded; 9/9 tests passed
    test success
    +- run test success 31ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 10ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 10ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:149M
    +- run test success 7ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 26ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:149M
    +- run test success 15ms MaxRSS:5M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 22ms MaxRSS:6M
    |  +- compile test debug native success 2s MaxRSS:149M
    +- run test success 8ms MaxRSS:6M
    |  +- compile test debug native success 2s MaxRSS:150M
    +- run test success 18ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 8ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 9ms MaxRSS:8M
    |  +- compile test debug native success 2s MaxRSS:151M
    +- run test success 10ms MaxRSS:6M
    |  +- compile test debug native success 2s MaxRSS:151M
    +- run test success 15ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 25ms MaxRSS:5M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 15ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 10ms MaxRSS:6M
    |  +- compile test debug native success 2s MaxRSS:150M
    +- run test success 6ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 13ms MaxRSS:6M
    |  +- compile test debug native success 2s MaxRSS:150M
    +- run test success 8ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test 4 pass (4 total) 58ms MaxRSS:7M
    |  +- compile test debug native success 3s MaxRSS:534M
    +- run test success 7ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 48ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:153M
    +- run test success 5ms MaxRSS:8M
    |  +- compile test debug native success 627ms MaxRSS:151M
    +- run test success 11ms MaxRSS:6M
    |  +- compile test debug native success 2s MaxRSS:150M
    +- run test success 10ms MaxRSS:6M
    |  +- compile test debug native success 2s MaxRSS:150M
    +- run test success 6ms MaxRSS:6M
    |  +- compile test debug native success 2s MaxRSS:150M
    +- run test success 6ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:201M
    +- run test success 8ms MaxRSS:8M
    |  +- compile test debug native success 2s MaxRSS:151M
    +- run test 5 pass (5 total) 8ms MaxRSS:8M
    |  +- compile test debug native success 2s MaxRSS:161M
    +- run test success 14ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 7ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:149M
    +- run test success 7ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 7ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 7ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 12ms MaxRSS:7M
    |  +- compile test debug native success 3s MaxRSS:523M
    +- run test success 6ms MaxRSS:8M
       +- compile test debug native success 1s MaxRSS:523M
    
    ✓ • 6.10s

## Activity

    Searched the web for site:store.traders.com "Whiter Is Brighter" January 2015 traders' tips 33

## Activity

    Searched the web for site:store.traders.com "The Quotient Transform" "32:8" Ehlers

## Assistant

I’ll build the 12 studies with reproducible inputs and settings.

## Activity

    $ assets=notes/indicators/john-ehlers/universal-oscillator/assets; { echo '*** Begin Patch'; echo "*** Add File: $assets/run.sh"; sed 's/^/+/' notes/indicators/shared/skills/indicator-description/templates/run.sh; echo '*** End Patch'; } | apply_patch; cd "$assets"; apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: inputs.py
        +"""Regenerate the scalar series and istudy settings with the standard library."""
        +
        +import json
        +import math
        +from datetime import datetime, timedelta
        +from pathlib import Path
        +
        +ROOT = Path(__file__).resolve().parent
        +EDGES = (10, 20, 50)
        +STYLES = {
        +    10: ('#ffb74d', '5,2'), 20: ('#81e6c0', ''), 50: ('#b3a5ff', '10,3'),
        +    150: ('#68d8ff', ''), 200: ('#ff9caa', '3,3'),
        +}
        +ANT = '../../../shared/data/ant-settings.json'
        +START = datetime(2000, 1, 1)
        +
        +
        +def stamp(index):
        +    return (START + timedelta(minutes=index)).strftime('%Y-%m-%d %H:%M')
        +
        +
        +def tone(index, period):
        +    return math.cos(math.tau * (index % period) / period)
        +
        +
        +def oscillator(edge):
        +    color, dash = STYLES[edge]
        +    line = dict(group='unosc', mnemonic=f'B = {edge}', color=color, width=1.9)
        +    if dash:
        +        line['dash'] = dash
        +    if edge in (20, 150):
        +        line['horizontals'] = [dict(value=0, color='#9ba8b7')]
        +    return dict(identifier='universalOscillator', key=f'unosc-{edge}',
        +                params=dict(bandEdge=edge), outputs={'0': line})
        +
        +
        +def study(number, title, **settings):
        +    settings['description'] = f'{title} · Universal Oscillator · dimensionless'
        +    path = ROOT / f's{number:02}.json'
        +    path.write_text(json.dumps(settings, indent=4, ensure_ascii=False) + '\n')
        +
        +
        +def scalar(number, name, title, values, last=None, selection=None):
        +    filename = name + '.csv'
        +    with (ROOT / filename).open('w') as stream:
        +        for index, price in enumerate(values):
        +            stream.write(f'{stamp(index)};{price}\n')
        +    data = dict(file=filename, mnemonic=title)
        +    if last:
        +        data.update(last=last, warmup=True)
        +    if number == 2:
        +        data.update(type='scalar', key='input', delimiter=';', hasHeader=False)
        +        layout = dict(nav=False, interpolation='linear', timeTicksFormat='%H:%M',
        +                      pricePaneHeight=155, indicatorPaneHeight=230, margin=dict(right=48))
        +        study(number, title, data=data, layout=layout, indicators=[oscillator(edge) for edge in EDGES])
        +    else:
        +        layout = {}
        +        if selection:
        +            layout['selection'] = {'from': stamp(selection[0]), 'to': stamp(selection[1])}
        +        study(number, title, include='s02.json', data=data, layout=layout)
        +
        +
        +def main():
        +    layout = dict(linearView='line', interpolation='linear', timeTicksFormat='%H:%M',
        +                  pricePaneHeight=255, indicatorPaneHeight=260, volumeInPricePane=False)
        +    study(1, 'ANT one-minute closes', include=ANT, layout=layout,
        +          indicators=[oscillator(edge) for edge in EDGES])
        +    scalar(2, 'step-up', 'Step 100 to 110 at 02:08', [100] * 128 + [110] * 256)
        +    for number, period, amplitude, visible in [(3, 8, 2, 64), (4, 20, 2, 100),
        +                                                (5, 64, 2, 256), (6, 20, 4, 100)]:
        +        scalar(number, f'tone-{period}-a{amplitude}', f'Period {period}, A = {amplitude}',
        +               [100 + amplitude * tone(index, period) for index in range(2048)], last=visible)
        +    scalar(7, 'amplitude-step', 'Period 20, A = 4 to 1 at 17:04',
        +           [100 + (4 if index < 1024 else 1) * tone(index, 20) for index in range(2048)],
        +           selection=(960, 1280))
        +    scalar(8, 'ramp', 'Ramp 100 to 116, slope 0.125',
        +           [100 + min(max(index - 127, 0), 128) / 8 for index in range(384)])
        +    scalar(9, 'alternating', 'Alternating 98 and 102', [98, 102] * 64, last=32)
        +    study(10, 'ANT one-minute closes · longer periods', include='s01.json',
        +          indicators=[oscillator(edge) for edge in (50, 150, 200)])
        +    line = oscillator(50)
        +    line['outputs']['0']['horizontals'] = [dict(value=0, color='#9ba8b7')]
        +    average = dict(identifier='simpleMovingAverage', key='sma-50', params=dict(length=50),
        +                   pane='price', outputs={'0': dict(mnemonic='SMA 50', color='#ffb74d', width=2)})
        +    study(11, 'ANT one-minute closes · SMA comparison', include='s01.json', indicators=[average, line])
        +    scalar(12, 'mixture', 'Periods 8 and 64, A = 2 each',
        +           [100 + 2 * tone(index, 8) + 2 * tone(index, 64) for index in range(2048)], last=256)
        +
        +
        +if __name__ == '__main__':
        +    main()
        *** End Patch
        PATCH
        python3 inputs.py && ISTUDY=/tmp/unosc-istudy NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules bash run.sh --svg
    Success. Updated the following files:
    A notes/indicators/john-ehlers/universal-oscillator/assets/run.sh
    Success. Updated the following files:
    A inputs.py
    wrote /tmp/tmp.GzIrXqCAeO/chart-data.json and /tmp/tmp.GzIrXqCAeO/chart-layout.json
    wrote /tmp/tmp.GnpWEoz0Z0/chart-data.json and /tmp/tmp.GnpWEoz0Z0/chart-layout.json
    wrote /tmp/tmp.oMQVze9XI7/chart-data.json and /tmp/tmp.oMQVze9XI7/chart-layout.json
    wrote /tmp/tmp.QKkeroxQSk/chart-data.json and /tmp/tmp.QKkeroxQSk/chart-layout.json
    wrote /tmp/tmp.KncuO0G9ie/chart-data.json and /tmp/tmp.KncuO0G9ie/chart-layout.json
    wrote /tmp/tmp.qOijUmToJq/chart-data.json and /tmp/tmp.qOijUmToJq/chart-layout.json
    wrote /tmp/tmp.l8uD12HJUy/chart-data.json and /tmp/tmp.l8uD12HJUy/chart-layout.json
    wrote /tmp/tmp.vX9UlXPiYr/chart-data.json and /tmp/tmp.vX9UlXPiYr/chart-layout.json
    wrote /tmp/tmp.9n7iNKfKxz/chart-data.json and /tmp/tmp.9n7iNKfKxz/chart-layout.json
    wrote /tmp/tmp.TrvJeei7Va/chart-data.json and /tmp/tmp.TrvJeei7Va/chart-layout.json
    wrote /tmp/tmp.DU6rnzsVje/chart-data.json and /tmp/tmp.DU6rnzsVje/chart-layout.json
    wrote /tmp/tmp.AIIbIIF7rB/chart-data.json and /tmp/tmp.AIIbIIF7rB/chart-layout.json
    browserType.launch: Target page, context or browser has been closed
    Browser logs:
    
    <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-4MSZSA --remote-debugging-pipe --no-startup-window
    <launched> pid=327
    [pid=327][err] [1231/173629.096650:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
    Call log:
      - <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-4MSZSA --remote-debugging-pipe --no-startup-window
      - <launched> pid=327
      - [pid=327][err] [1231/173629.096650:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
      - [pid=327] <gracefully close start>
      - [pid=327] <kill>
      - [pid=327] <will force kill>
      - [pid=327] <process did exit: exitCode=null, signal=SIGTRAP>
      - [pid=327] starting temporary directories cleanup
      - [pid=327] finished temporary directories cleanup
      - [pid=327] <gracefully close end>
    
    Check Playwright and Chromium, or use Save SVG in the viewer.
    ✗ (1) • 1.63s

## Activity

    $ python3 -m unittest py.indicators.john_ehlers.universal_oscillator.test_universal_oscillator; cd ts && npm run build && node --loader ./loader.js node_modules/.bin/jasmine dist/indicators/john-ehlers/universal-oscillator/universal-oscillator.spec.js
    .....
    ----------------------------------------------------------------------
    Ran 5 tests in 0.021s
    
    OK
    npm notice run @zpano/ts@1.0.0 build
    npm notice run tsc
    (node:63) ExperimentalWarning: `--experimental-loader` may be removed in the future; instead use `register()`:
    --import 'data:text/javascript,import { register } from "node:module"; import { pathToFileURL } from "node:url"; register("./loader.js", pathToFileURL("./"));'
    (Use `node --trace-warnings ...` to show where the warning was created)
    Started
    ....
    
    
    4 specs, 0 failures
    Finished in 0.286 seconds
    ✓ • 1m 07s

## Activity

    $ ISTUDY=/tmp/unosc-istudy NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules bash assets/run.sh --svg
    wrote /tmp/tmp.DptsetsM0S/chart-data.json and /tmp/tmp.DptsetsM0S/chart-layout.json
    wrote /tmp/tmp.0ei6e93c16/chart-data.json and /tmp/tmp.0ei6e93c16/chart-layout.json
    wrote /tmp/tmp.nnG2hndCLa/chart-data.json and /tmp/tmp.nnG2hndCLa/chart-layout.json
    wrote /tmp/tmp.9CbtBRpXb2/chart-data.json and /tmp/tmp.9CbtBRpXb2/chart-layout.json
    wrote /tmp/tmp.8cspRQRDBc/chart-data.json and /tmp/tmp.8cspRQRDBc/chart-layout.json
    wrote /tmp/tmp.YVfSQB9XMJ/chart-data.json and /tmp/tmp.YVfSQB9XMJ/chart-layout.json
    wrote /tmp/tmp.Ac182uVXKq/chart-data.json and /tmp/tmp.Ac182uVXKq/chart-layout.json
    wrote /tmp/tmp.ULZdIA3Utp/chart-data.json and /tmp/tmp.ULZdIA3Utp/chart-layout.json
    wrote /tmp/tmp.iN19fIL86c/chart-data.json and /tmp/tmp.iN19fIL86c/chart-layout.json
    wrote /tmp/tmp.Qgvvli41ee/chart-data.json and /tmp/tmp.Qgvvli41ee/chart-layout.json
    wrote /tmp/tmp.m3CxxiRmSF/chart-data.json and /tmp/tmp.m3CxxiRmSF/chart-layout.json
    wrote /tmp/tmp.Ck6UnhqEWT/chart-data.json and /tmp/tmp.Ck6UnhqEWT/chart-layout.json
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/universal-oscillator/assets/s01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/universal-oscillator/assets/s02.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/universal-oscillator/assets/s03.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/universal-oscillator/assets/s04.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/universal-oscillator/assets/s05.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/universal-oscillator/assets/s06.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/universal-oscillator/assets/s07.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/universal-oscillator/assets/s08.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/universal-oscillator/assets/s09.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/universal-oscillator/assets/s10.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/universal-oscillator/assets/s11.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/universal-oscillator/assets/s12.svg
    ✓ • 4.59s

## Activity

    $ cd notes/indicators/john-ehlers/universal-oscillator/assets; python3 - <<'PY'
        import json,pathlib
        for num in [1,2,3,7,10,11]:
         series=json.JSONDecoder().raw_decode(pathlib.Path(f's{num:02}.html').read_text().rsplit('loadFile(',1)[1])[0]['series']
         for key,row in series.items(): print(num,key,len(row['data']),row['data'][0])
        PY
        cd ../../../../..; git status --short | head -20; head -15 py/indicators/john_ehlers/universal_oscillator/test_testdata.py; rg -n 'identity|name|key|output' go/cmd/istudy/main.go | head; which rsvg-convert; find /usr /home/dev/.npm /opt -iname 'katex*.js' -o -iname 'tex-mml-chtml.js' 2>/dev/null | head; ls -l notes/indicators/john-ehlers/universal-oscillator/assets/*.svg | head
    1 ant 2048 {'time': '2026-12-10T08:50:00', 'price': 120, 'volume': 36093.270192}
    1 unosc-10 2048 {'time': '2026-12-10T08:50:00', 'value': -1}
    1 unosc-20 2048 {'time': '2026-12-10T08:50:00', 'value': -0.9768783615571073}
    1 unosc-50 2048 {'time': '2026-12-10T08:50:00', 'value': -0.9397223948965533}
    2 input 384 {'time': '2000-01-01T00:00:00', 'value': 100}
    2 unosc-10 384 {'time': '2000-01-01T00:00:00', 'value': None}
    2 unosc-20 384 {'time': '2000-01-01T00:00:00', 'value': None}
    2 unosc-50 384 {'time': '2000-01-01T00:00:00', 'value': None}
    3 input 64 {'time': '2000-01-02T09:04:00', 'value': 102}
    3 unosc-10 64 {'time': '2000-01-02T09:04:00', 'value': 0.7450563983301738}
    3 unosc-20 64 {'time': '2000-01-02T09:04:00', 'value': 0.1753576409272979}
    3 unosc-50 64 {'time': '2000-01-02T09:04:00', 'value': -0.1813793233038906}
    7 input 2048 {'time': '2000-01-01T00:00:00', 'value': 104}
    7 unosc-10 2048 {'time': '2000-01-01T00:00:00', 'value': None}
    7 unosc-20 2048 {'time': '2000-01-01T00:00:00', 'value': None}
    7 unosc-50 2048 {'time': '2000-01-01T00:00:00', 'value': None}
    10 ant 2048 {'time': '2026-12-10T08:50:00', 'price': 120, 'volume': 36093.270192}
    10 unosc-50 2048 {'time': '2026-12-10T08:50:00', 'value': -0.9397223948965533}
    10 unosc-150 2048 {'time': '2026-12-10T08:50:00', 'value': 0.3717069868913935}
    10 unosc-200 2048 {'time': '2026-12-10T08:50:00', 'value': 0.6783606164426169}
    11 ant 2048 {'time': '2026-12-10T08:50:00', 'price': 120, 'volume': 36093.270192}
    11 sma-50 2048 {'time': '2026-12-10T08:50:00', 'value': 121.03075799999941}
    11 unosc-50 2048 {'time': '2026-12-10T08:50:00', 'value': -0.9397223948965533}
    ?? notes/indicators/john-ehlers/universal-oscillator/
    import math
    
    import math
    
    INPUT_CLOSE = [
        91.500000, 94.815000, 94.375000, 95.095000, 93.780000, 94.625000, 92.530000, 92.750000, 90.315000, 92.470000,
        96.125000, 97.250000, 98.500000, 89.875000, 91.000000, 92.815000, 89.155000, 89.345000, 91.625000, 89.875000,
        88.375000, 87.625000, 84.780000, 83.000000, 83.500000, 81.375000, 84.440000, 89.250000, 86.375000, 86.250000,
        85.250000, 87.125000, 85.815000, 88.970000, 88.470000, 86.875000, 86.815000, 84.875000, 84.190000, 83.875000,
        83.375000, 85.500000, 89.190000, 89.440000, 91.095000, 90.750000, 91.440000, 89.000000, 91.000000, 90.500000,
        89.030000, 88.815000, 84.280000, 83.500000, 82.690000, 84.750000, 85.655000, 86.190000, 88.940000, 89.280000,
        88.625000, 88.500000, 91.970000, 91.500000, 93.250000, 93.500000, 93.155000, 91.720000, 90.000000, 89.690000,
        88.875000, 85.190000, 83.375000, 84.875000, 85.940000, 97.250000, 99.875000, 104.940000, 106.000000, 102.500000,
        102.405000, 104.595000, 106.125000, 106.000000, 106.065000, 104.625000, 108.625000, 109.315000, 110.500000, 112.750000,
        123.000000, 119.625000, 118.750000, 119.250000, 117.940000, 116.440000, 115.190000, 111.875000, 110.595000, 118.125000,
    7://    istudy <settings.json> [output-prefix-or-dir]
    27:        return fmt.Errorf("usage: istudy <settings.json> [output-prefix-or-dir]")
    64:            return fmt.Errorf("create output directory %q: %w", parentDir, mkErr)
    102:func resolveOutputPaths(outputArg string) (string, string) {
    103:    return chart.OutputPaths(outputArg, "study")
    -rw-r--r-- 1 dev dev 377509 Dec 31 17:37 notes/indicators/john-ehlers/universal-oscillator/assets/s01.svg
    -rw-r--r-- 1 dev dev  46306 Dec 31 17:37 notes/indicators/john-ehlers/universal-oscillator/assets/s02.svg
    -rw-r--r-- 1 dev dev  16639 Dec 31 17:37 notes/indicators/john-ehlers/universal-oscillator/assets/s03.svg
    -rw-r--r-- 1 dev dev  21164 Dec 31 17:37 notes/indicators/john-ehlers/universal-oscillator/assets/s04.svg
    -rw-r--r-- 1 dev dev  35131 Dec 31 17:37 notes/indicators/john-ehlers/universal-oscillator/assets/s05.svg
    -rw-r--r-- 1 dev dev  21172 Dec 31 17:37 notes/indicators/john-ehlers/universal-oscillator/assets/s06.svg
    -rw-r--r-- 1 dev dev 209432 Dec 31 17:37 notes/indicators/john-ehlers/universal-oscillator/assets/s07.svg
    -rw-r--r-- 1 dev dev  45219 Dec 31 17:37 notes/indicators/john-ehlers/universal-oscillator/assets/s08.svg
    -rw-r--r-- 1 dev dev  12120 Dec 31 17:37 notes/indicators/john-ehlers/universal-oscillator/assets/s09.svg
    -rw-r--r-- 1 dev dev 377180 Dec 31 17:37 notes/indicators/john-ehlers/universal-oscillator/assets/s10.svg
    ✓ • 11.66s

## Activity

    Opened https://store.traders.com/stcov331whis.html

## Activity

    Searched the web for "Whiter Is Brighter" site:store.traders.com 33 Ehlers

## Activity

    Searched the web for "The Quotient Transform" 2014 site:store.traders.com Ehlers

## Assistant

All five test suites passed. I’ll compare the actual output vectors and measure each chart.

## Activity

    $ ls ts/dist/cmd/istudy; ls py/cmd/istudy; ls -l /tmp/unosc-istudy; cat notes/indicators/shared/skills/indicator-description/scripts/export-svg.cjs | head -55; head -18 ../znote/inputs/john-ehlers/tasc/2014-08-the-quotient-transform/content.md; rg -n 'traderstips2015|2015/01/TradersTips|2014quotient' notes/indicators -g '*.bib'; ls /usr/share/javascript; python3 -c 'import PIL;print(PIL.__version__)'; npm cache ls katex | head; head -c 400 notes/indicators/john-ehlers/universal-oscillator/assets/s01.svg
    csv.d.ts
    csv.d.ts.map
    csv.js
    csv.js.map
    istudy.spec.d.ts
    istudy.spec.d.ts.map
    istudy.spec.js
    istudy.spec.js.map
    layout.d.ts
    layout.d.ts.map
    layout.js
    layout.js.map
    main.d.ts
    main.d.ts.map
    main.js
    main.js.map
    settings.d.ts
    settings.d.ts.map
    settings.js
    settings.js.map
    study.d.ts
    study.d.ts.map
    study.js
    study.js.map
    timezone.d.ts
    timezone.d.ts.map
    timezone.js
    timezone.js.map
    __init__.py
    __main__.py
    __pycache__
    csv_parser.py
    layout.py
    main.py
    run-me.sh
    settings.json
    settings.py
    study.py
    test_istudy.py
    timezone.py
    -rwxr-xr-x 1 dev dev 9593043 Dec 31 17:35 /tmp/unosc-istudy
    'use strict';
    
    const { resolve } = require('node:path');
    const { pathToFileURL } = require('node:url');
    const { readFile, rename, rm } = require('node:fs/promises');
    
    async function exportChart(browser, file) {
        if (!file.endsWith('.html')) throw new Error('Expected a local .html file');
        const output = resolve(file.slice(0, -5) + '.svg');
        const temporary = `${output}.${process.pid}.tmp`;
        const page = await browser.newPage({
            viewport: { width: 1440, height: 1100 }, deviceScaleFactor: 1,
            colorScheme: 'dark', timezoneId: 'UTC', locale: 'en-US', acceptDownloads: true,
        });
        const errors = [];
        page.setDefaultTimeout(15000);
        page.on('pageerror', error => errors.push(error.message));
        page.on('console', message => {
            if (message.type() === 'error') errors.push(message.text());
        });
        try {
            await page.route(/^https?:/, route => route.abort());
            await page.goto(pathToFileURL(resolve(file)).href);
            await page.selectOption('#theme-select', 'dark');
            await page.locator('#chart-svg svg').first().waitFor({ state: 'visible' });
            await page.evaluate(async () => {
                await document.fonts.ready;
                await new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done)));
                if (document.documentElement.dataset.theme !== 'dark') throw new Error('Theme is not dark');
            });
            const [download] = await Promise.all([
                page.waitForEvent('download'), page.click('#btn-save-svg'),
            ]);
            await download.saveAs(temporary);
            const svg = await readFile(temporary, 'utf8');
            const valid = await page.evaluate(source => {
                const parsed = new DOMParser().parseFromString(source, 'image/svg+xml');
                return parsed.documentElement.localName === 'svg' && !parsed.querySelector('parsererror') &&
                    !!parsed.querySelector('path,polyline,line,image') && !!parsed.querySelector('text');
            }, svg);
            if (!valid || errors.length) throw new Error('Invalid or incomplete chart export');
            await rename(temporary, output);
            console.log(output);
        } catch (error) {
            throw new Error([error.message, ...errors].join('; '));
        } finally {
            await rm(temporary, { force: true });
            await page.close();
        }
    }
    
    async function main(files) {
        if (!files.length) throw new Error('Usage: node export-svg.cjs chart.html [other.html ...]');
        const { chromium } = require('playwright');
        const browser = await chromium.launch();
    # The Quotient Transform
    
    - **Author:** John F. Ehlers
    - **Publication:** Technical Analysis of STOCKS & COMMODITIES, Volume 32, August 2014, pp. 26--29
    - **Article URL:** [Article PDF](https://technical.traders.com/archive/article.asp?file=\V32\C08\825EHLE.pdf)
    - **Traders' Tips URL:** [Traders' Tips, August 2014](https://www.traders.com/Documentation/FEEDbk_docs/2014/08/TradersTips.html)
    
    ---
    
    ## Early Trend Detection
    
    Here's one way to detect a trend early and know how long to stick with it.
    
    Trading the trend is a favorite technique of technical analysts. Trends are usually detected by some variation of following a moving average. The problem with this approach is that the moving averages invariably introduce lag because they require a relatively large amount of historical data to form a reliable indicator. This article introduces the quotient transform, which nonlinearly manipulates indicators to not only produce an early trend detection but also provides the ability to know how long to stick with the trend.
    
    ## Quotient Transform Mathematics
    
    Transforms are handy devices that change indicator waveforms to better interpret the meaning of various indicators. They introduce zero lag into the indicators, which is a good thing. For example, a Fisher transform changes any indicator probability distribution to have a nearly normal probability distribution, with the result that visibility peak turning points are highly amplified. Conversely, the inverse Fisher transform acts as a soft limiter to remove irrelevant squiggles and thereby reduce the tendency for whipsaw trades. Another way to accentuate peak turning points and reduce irrelevant squiggles of a normalized indicator that swings between -1 and +1 is to simply cube the indicator. This collapses the small values of the indicator while leaving the values near +1 and -1 nearly unchanged.
    async
    esprima
    events
    inherits
    is-typedarray
    jquery
    prettify
    punycode
    regenerate
    source-map
    sphinxdoc
    sprintf-js
    typedarray-to-buffer
    underscore
    util
    12.2.0
    make-fetch-happen:request-cache:https://registry.npmjs.org/katex
    make-fetch-happen:request-cache:https://registry.npmjs.org/katex/-/katex-0.16.45.tgz
    make-fetch-happen:request-cache:https://registry.npmjs.org/katex/-/katex-0.16.47.tgz
    make-fetch-happen:request-cache:https://registry.npmjs.org/katex/-/katex-0.17.0.tgz
    make-fetch-happen:request-cache:https://registry.npmjs.org/katex/-/katex-0.18.10.tgz
    make-fetch-happen:request-cache:https://registry.npmjs.org/katex/-/katex-0.19.1.tgz
    <svg preserveAspectRatio="xMinYMin meet" width="1416" height="629" viewBox="0 0 1416 629" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"><style>
          text { fill: #e0e0e0; font-family: Arial, Helvetica, sans-serif; }
          .axis path, .axis line { stroke: #aaa; }
          .axis text { fill: #aaa; }
          path.candle.up { fill: #1e1e1e; stroke: #26a69a; }
          path.can
    ✓ • 893ms

## Activity

    $ apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: /tmp/unosc-ports.py
        +import json, math, subprocess, tempfile, sys
        +from pathlib import Path
        +sys.path.insert(0, str(Path.cwd()))
        +from py.indicators.john_ehlers.universal_oscillator.test_universal_oscillator import data, REFERENCE_CASES
        +from datetime import date, timedelta
        +with tempfile.TemporaryDirectory() as temp:
        +    folder = Path(temp)
        +    rows = [f'{date(2000,1,1)+timedelta(days=index)};{price}\n' for index,price in enumerate(data.INPUT_CLOSE)]
        +    (folder / 'input.csv').write_text(''.join(rows))
        +    settings = dict(data=dict(file=str(folder / 'input.csv'), type='scalar', key='input', delimiter=';', hasHeader=False), indicators=[dict(identifier='universalOscillator', key=key.lower(), params=dict(bandEdge=edge)) for key,edge,expected in REFERENCE_CASES])
        +    path = folder / 'settings.json'
        +    path.write_text(json.dumps(settings))
        +    outputs = []
        +    for command in ['/tmp/unosc-istudy','python3 -m py.cmd.istudy','node --loader ./ts/loader.js ts/dist/cmd/istudy/main.js','rs/target/release/istudy','zig/zig-out/bin/istudy']:
        +        process = subprocess.run(command.split()+[str(path),str(folder/'check')],capture_output=True,text=True)
        +        if process.returncode:
        +            print(command,process.stderr[:500]);continue
        +        series = json.loads((folder/'check-data.json').read_text())['series']
        +        values = []
        +        for key,edge,expected in REFERENCE_CASES:
        +            points = series[key.lower()]['data']
        +            assert len(points)==len(expected)==252 and all((point['value'] is None)==math.isnan(value) for point,value in zip(points,expected))
        +            values.extend((point['value'],value) for point,value in zip(points[3:],expected[3:]))
        +        outputs.append([point for point,value in values])
        +        print(command, 'fixture error',max(abs(point-value) for point,value in values),'vs Go',max(abs(left-right) for left,right in zip(outputs[0],outputs[-1])))
        +    print('max spread',max(max(row)-min(row) for row in zip(*outputs)))
        *** End Patch
        PATCH
        python3 /tmp/unosc-ports.py; npm install --prefix /tmp/unosc-review --offline --ignore-scripts --no-audit --no-fund katex@0.16.47
    Success. Updated the following files:
    A /tmp/unosc-ports.py
    /tmp/unosc-istudy fixture error 7.216449660063518e-16 vs Go 0
    python3 -m py.cmd.istudy fixture error 5.551115123125783e-16 vs Go 4.440892098500626e-16
    node --loader ./ts/loader.js ts/dist/cmd/istudy/main.js fixture error 5.551115123125783e-16 vs Go 4.440892098500626e-16
    rs/target/release/istudy fixture error 5.551115123125783e-16 vs Go 4.440892098500626e-16
    zig/zig-out/bin/istudy fixture error 5.551115123125783e-16 vs Go 4.440892098500626e-16
    max spread 4.440892098500626e-16
    npm error code ENOTCACHED
    npm error request to https://registry.npmjs.org/katex failed: cache mode is 'only-if-cached' but no cached response is available.
    npm error Log files were not written due to an error writing to the directory: /home/dev/.npm/_logs
    npm error You can rerun the command with `--loglevel=verbose` to see the logs in your terminal
    ✗ (1) • 1.62s

## Activity

    $ npm install --prefix /tmp/unosc-review --offline --ignore-scripts --no-audit --no-fund katex@0.16.47
    
    added 2 packages in 507ms
    ✓ • 432ms

## Assistant

The five ports agree within 4.45 × 10⁻¹⁶. I’ll now check the plotted values independently.

## Activity

    $ cd notes/indicators/john-ehlers/universal-oscillator/assets; apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: analysis.py
        +"""Reconstruct internal stages, validate the embedded studies and report measurements."""
        +
        +import cmath
        +import json
        +import math
        +from itertools import groupby
        +
        +from inputs import EDGES, ROOT, tone
        +
        +
        +def coefficients(edge, printed=False):
        +    angle = (1.414 if printed else math.sqrt(2)) * math.pi / edge
        +    radius = math.exp(-1.414 * 3.14159 / edge if printed else -angle)
        +    second = 2 * radius * math.cos(angle)
        +    third = -radius * radius
        +    return 1 - second - third, second, third
        +
        +
        +def stages(prices, edge, printed=False):
        +    first, second, third = coefficients(edge, printed)
        +    changes = [0, 0] + [(now - prior) / 2 for now, prior in zip(prices[2:], prices)]
        +    filtered = [0.0] * len(prices)
        +    peaks = [1e-7]
        +    values = [None] * 3
        +    for index in range(1, len(prices)):
        +        if index >= 3:
        +            filtered[index] = (first * (changes[index] + changes[index - 1]) / 2
        +                               + second * filtered[index - 1] + third * filtered[index - 2])
        +        peaks.append(max(abs(filtered[index]), 0.991 * peaks[-1]))
        +        if index >= 3:
        +            values.append(filtered[index] / peaks[-1] if peaks[-1] else values[-1])
        +    return changes, filtered, peaks, values
        +
        +
        +def response(edge, frequency):
        +    first, second, third = coefficients(edge)
        +    delay = cmath.exp(-1j * math.tau * frequency)
        +    return first * (1 - delay) * (1 + delay)**2 / (4 * (1 - second * delay - third * delay**2))
        +
        +
        +def project(values, period):
        +    assert len(values) % period == 0
        +    return 2 * sum(value * cmath.exp(-1j * math.tau * (index % period) / period)
        +                   for index, value in enumerate(values)) / len(values)
        +
        +
        +def metrics(values, period):
        +    harmonic = project(values, period)
        +    residual = [value - (harmonic * cmath.exp(1j * math.tau * (index % period) / period)).real
        +                for index, value in enumerate(values)]
        +    rms = math.sqrt(sum(value**2 for value in residual) / len(values))
        +    return (abs(harmonic), math.degrees(cmath.phase(harmonic)), max(values) - min(values),
        +            100 * rms * math.sqrt(2) / abs(harmonic),
        +            100 * sum(abs(value) >= 0.95 for value in values) / len(values))
        +
        +
        +def sweep():
        +    for period in range(4, 129):
        +        start = math.ceil(1024 / period) * period
        +        prices = [100 + 2 * tone(index, period) for index in range(2 * start)]
        +        results = {}
        +        for edge in EDGES:
        +            _, filtered, _, values = stages(prices, edge)
        +            assert abs(project(filtered[start:], period) - 2 * response(edge, 1 / period)) < 1e-13
        +            assert max(abs(value - values[index - period]) for index, value in enumerate(values[start:], start)) < 1e-12
        +            results[edge] = metrics(values[start:], period)
        +        yield period, results
        +
        +
        +def check_series(points, rows, expected):
        +    assert len(points) == len(rows)
        +    assert all(point['time'] == row['time'] for point, row in zip(points, rows))
        +    pairs = list(zip([point['value'] for point in points], expected[-len(rows):]))
        +    assert all((actual is None) == (wanted is None) for actual, wanted in pairs)
        +    return max(abs(actual - wanted) for actual, wanted in pairs if actual is not None)
        +
        +
        +def crossings(values):
        +    return [index for index in range(1, len(values)) if values[index] * values[index - 1] < 0]
        +
        +
        +def market(rows, series, prices, values, number):
        +    selected = [index for index, row in enumerate(rows) if '2026-12-11T09:15' <= row['time'] < '2026-12-11T16:16']
        +    clocks = [rows[index]['time'][11:16] for index in selected]
        +    visible = [values[index] for index in selected]
        +    closes = [rows[index]['price'] for index in selected]
        +    longest = max((list(group) for _, group in groupby(range(len(visible)), lambda index: visible[index] > 0)), key=len)
        +    print('crossings, longest run, price, near bound:', len(crossings(visible)), clocks[longest[0]], clocks[longest[-1]],
        +          closes[longest[0]], closes[longest[-1]], sum(abs(value) >= 0.95 for value in visible))
        +    if number == 11:
        +        averages = [math.fsum(prices[index - 49:index + 1]) / 50 for index in range(len(prices) - len(rows), len(prices))]
        +        assert check_series(series['sma-50']['data'], rows, averages) < 1e-10
        +        spread = [rows[index]['price'] - averages[index] for index in selected]
        +        print('SMA crosses, disagreements, total:', len(crossings(spread)),
        +              sum(left * right < 0 for left, right in zip(spread, visible)), len(visible))
        +        print('UNOSC crossings (time, price, SMA, U):', [(clocks[index], closes[index], round(averages[selected[index]], 3),
        +                                                        round(visible[index], 4)) for index in crossings(visible)])
        +
        +
        +def study(number):
        +    stem = f's{number:02}'
        +    html = (ROOT / f'{stem}.html').read_text()
        +    series = json.JSONDecoder().raw_decode(html.rsplit('loadFile(', 1)[1])[0]['series']
        +    is_market = 'ant' in series
        +    rows = series['ant' if is_market else 'input']['data']
        +    source = ROOT / ('../../../shared/data/ant.csv' if is_market else json.loads((ROOT / f'{stem}.json').read_text())['data']['file'])
        +    records = [line.split(';') for line in source.read_text().splitlines()]
        +    prices = [float(record[1]) for record in records]
        +    assert prices[-len(rows):] == [row.get('price', row.get('value')) for row in rows]
        +    assert all(row['time'] == record[0].replace(' ', 'T') + ':00' for row, record in zip(rows, records[-len(rows):]))
        +    for edge in {10: (50, 150, 200), 11: (50,)}.get(number, EDGES):
        +        changes, filtered, peaks, values = stages(prices, edge)
        +        error = check_series(series[f'unosc-{edge}']['data'], rows, values)
        +        assert error < 1e-13, (stem, edge, error)
        +        print(f'{stem} B={edge} error={error:.2g}', end='  ')
        +        if is_market:
        +            market(rows, series, prices, values[-len(rows):], number)
        +        elif number == 2:
        +            tail = values[128:]
        +            assert not any(values[3:128]) and changes[128:] == [5, 5] + [0] * 254
        +            print('first, first below +1, negative, minimum, offset, within 0.02:', tail[0],
        +                  next(index for index, value in enumerate(tail) if value < 1), crossings(tail)[0], min(tail),
        +                  tail.index(min(tail)), 1 + max(index for index, value in enumerate(tail) if abs(value) > 0.02))
        +        elif number in (3, 4, 5, 6):
        +            period = {3: 8, 4: 20, 5: 64, 6: 20}[number]
        +            start = period * math.ceil(1024 / period)
        +            stop = len(values) // period * period
        +            print('F amplitude, U amplitude, phase, range, residual %, occupancy %:',
        +                  abs(project(filtered[start:stop], period)), *metrics(values[start:stop], period))
        +            if number == 6:
        +                control = stages([100 + 2 * tone(index, 20) for index in range(2048)], edge)[-1]
        +                print('scale difference:', max(abs(left - right) for left, right in zip(values[start:], control[start:])))
        +        elif number == 7:
        +            print('peak before, first reset offset, max |U| at +40…59:', peaks[1023],
        +                  next(index for index, value in enumerate(values[1024:]) if abs(value) == 1),
        +                  max(map(abs, values[1064:1084])))
        +        elif number == 8:
        +            print('F at 255, U at 255, minimum after stop:', filtered[255], values[255], min(values[256:]))
        +        elif number == 9:
        +            assert not any(values[3:])
        +            print('zero')
        +        else:
        +            print('mixture components:', *(abs(project(values[1024:], period)) for period in (8, 64)))
        +
        +
        +if __name__ == '__main__':
        +    for number in range(1, 13):
        +        study(number)
        +    print('Verified periods:', len(list(sweep())))
        *** End Patch
        PATCH
        python3 -B analysis.py
    Success. Updated the following files:
    A analysis.py
    s01 B=10 error=0  crossings, longest run, price, near bound: 61 13:31 13:55 118.64 119.58 32
    s01 B=20 error=0  crossings, longest run, price, near bound: 33 13:07 13:57 117.6899 119.2087 46
    s01 B=50 error=0  crossings, longest run, price, near bound: 18 14:14 15:13 119.47 120.64 65
    s02 B=10 error=0  first, first below +1, negative, minimum, offset, within 0.02: 1.0 3 8 -0.04600375458111476 9 12
    s02 B=20 error=0  first, first below +1, negative, minimum, offset, within 0.02: 1.0 5 15 -0.04922789237554256 18 24
    s02 B=50 error=0  first, first below +1, negative, minimum, offset, within 0.02: 1.0 10 36 -0.05958192943972011 45 60
    s03 B=10 error=0  F amplitude, U amplitude, phase, range, residual %, occupancy %: 0.7416440781390394 1.009723102721033 -43.26658284986188 2.0 1.0242488931364186 25.0
    s03 B=20 error=0  F amplitude, U amplitude, phase, range, residual %, occupancy %: 0.21737085564554073 1.0258453939372636 -79.89631303445373 2.0 1.0676385233404533 25.0
    s03 B=50 error=0  F amplitude, U amplitude, phase, range, residual %, occupancy %: 0.035210199407292524 1.0237031954529998 -99.94407712875179 2.0 0.9289770519411789 25.0
    s04 B=10 error=0  F amplitude, U amplitude, phase, range, residual %, occupancy %: 0.5970924432699725 1.0312172578399807 37.04060187488705 2.0 2.285853826288704 30.0
    s04 B=20 error=0  F amplitude, U amplitude, phase, range, residual %, occupancy %: 0.4352032106972312 1.036994712913736 -8.967574847148494 2.0 2.5575285418314446 30.0
    s04 B=50 error=0  F amplitude, U amplitude, phase, range, residual %, occupancy %: 0.09723847361252537 1.0341466306210554 -64.6154327903359 2.0 2.394717357376833 20.0
    s05 B=10 error=0  F amplitude, U amplitude, phase, range, residual %, occupancy %: 0.19589706592382944 1.0771710906497964 75.79654828399688 2.0 6.518081079504201 34.375
    s05 B=20 error=0  F amplitude, U amplitude, phase, range, residual %, occupancy %: 0.19502772678892014 1.076934061957809 62.671407240384745 2.0 6.49149992565834 34.375
    s05 B=50 error=0  F amplitude, U amplitude, phase, range, residual %, occupancy %: 0.16726175948844732 1.076885455387289 18.31719803014281 2.0 6.488744604791694 37.5
    s06 B=10 error=0  F amplitude, U amplitude, phase, range, residual %, occupancy %: 1.1941848865399443 1.0312172578399807 37.04060187488704 2.0 2.285853826288712 30.0
    scale difference: 9.992007221626409e-16
    s06 B=20 error=0  F amplitude, U amplitude, phase, range, residual %, occupancy %: 0.8704064213944622 1.0369947129137358 -8.967574847148523 2.0 2.5575285418314304 30.0
    scale difference: 8.881784197001252e-16
    s06 B=50 error=0  F amplitude, U amplitude, phase, range, residual %, occupancy %: 0.1944769472250505 1.0341466306210554 -64.6154327903359 2.0 2.3947173573768414 20.0
    scale difference: 4.218847493575595e-15
    s07 B=10 error=0  peak before, first reset offset, max |U| at +40…59: 1.141384817392259 153 0.43005177019683044
    s07 B=20 error=0  peak before, first reset offset, max |U| at +40…59: 0.8457884722737526 156 0.4300532125348578
    s07 B=50 error=0  peak before, first reset offset, max |U| at +40…59: 0.1907007056033534 0 0.4382513992642758
    s08 B=10 error=0  F at 255, U at 255, minimum after stop: 0.1250000000000001 1.0 -0.043820458063130556
    s08 B=20 error=0  F at 255, U at 255, minimum after stop: 0.12500000000006467 1.0 -0.04872592561583291
    s08 B=50 error=0  F at 255, U at 255, minimum after stop: 0.12500093447022248 1.0 -0.05939249748260195
    s09 B=10 error=0  zero
    s09 B=20 error=0  zero
    s09 B=50 error=0  zero
    s10 B=50 error=0  crossings, longest run, price, near bound: 18 14:14 15:13 119.47 120.64 65
    s10 B=150 error=0  crossings, longest run, price, near bound: 6 13:23 15:33 118.48 120.065 159
    s10 B=200 error=0  crossings, longest run, price, near bound: 4 13:32 16:15 118.7365 121.2554 213
    s11 B=50 error=0  crossings, longest run, price, near bound: 18 14:14 15:13 119.47 120.64 65
    SMA crosses, disagreements, total: 34 64 421
    UNOSC crossings (time, price, SMA, U): [('09:35', 116.52, 117.921, -0.0964), ('09:53', 118, 117.355, 0.0898), ('10:46', 119.76, 118.963, -0.0026), ('10:48', 119.72, 119.065, 0.0007), ('10:49', 119.455, 119.109, -0.0123), ('10:54', 119.875, 119.318, 0.0116), ('11:03', 119.221, 119.587, -0.0433), ('11:35', 119.28, 119.431, 0.0059), ('11:41', 118.46, 119.349, -0.1243), ('12:09', 118.6278, 118.499, 0.1202), ('12:23', 117.767, 118.225, -0.0675), ('12:45', 117.88, 117.965, 0.0115), ('12:51', 117.71, 117.971, -0.0079), ('13:12', 118.12, 117.703, 0.0587), ('14:06', 118.9, 118.949, -0.1291), ('14:14', 119.47, 119.129, 0.0077), ('15:14', 120.445, 120.687, -0.1515), ('15:41', 120.907, 120.706, 0.0294)]
    s12 B=10 error=0  mixture components: 0.8665068784325437 0.22010898188279304
    s12 B=20 error=0  mixture components: 0.593340207270598 0.5227784973571928
    s12 B=50 error=0  mixture components: 0.1870491160451767 0.9377457770607902
    Verified periods: 125
    ✓ • 1.35s

## Activity

    $ cd notes/indicators/john-ehlers/universal-oscillator/assets; python3 -B - <<'PY'
        from analysis import *
        for edge in EDGES:
         prices=[100+(4 if index<1024 else 1)*tone(index,20) for index in range(2048)]
         diff,filtered,peak,values=stages(prices,edge)
         print(edge, [(index,round(value,3)) for index,value in enumerate(values[1024:1290]) if abs(value)==1][:16])
        print(coefficients(20),stages([91.5,94.815,94.375,95.095,93.78,94.625],20))
        print('half',math.log(.5)/math.log(.991))
        for period,results in sweep():
         if period in (4,5,8,10,20,64,128):print(period,[tuple(round(val,3) for val in item) for item in results.values()])
        PY
        head -c 200 s09.svg; du -sh .; ls /tmp/unosc-review/node_modules/katex/dist | head; ls -a ../../../shared/data | head
    10 [(153, 1.0), (154, 1.0), (163, -1.0), (164, -1.0), (173, 1.0), (174, 1.0), (183, -1.0), (184, -1.0), (193, 1.0), (194, 1.0), (203, -1.0), (204, -1.0), (213, 1.0), (214, 1.0), (223, -1.0), (224, -1.0)]
    20 [(156, 1.0), (157, 1.0), (166, -1.0), (167, -1.0), (176, 1.0), (177, 1.0), (186, -1.0), (187, -1.0), (196, 1.0), (197, 1.0), (206, -1.0), (207, -1.0), (216, 1.0), (217, 1.0), (226, -1.0), (227, -1.0)]
    50 [(0, 1.0), (159, 1.0), (160, 1.0), (169, -1.0), (170, -1.0), (179, 1.0), (180, 1.0), (189, -1.0), (190, -1.0), (199, 1.0), (200, 1.0), (209, -1.0), (210, -1.0), (219, 1.0), (220, 1.0), (229, -1.0)]
    (0.07903631910169373, 1.5622441978663288, -0.6412805169680226) ([0, 0, 1.4375, 0.14000000000000057, -0.29749999999999943, -0.23499999999999943], [0.0, 0.0, 0.0, 0.06233989669146095, 0.09116603177256288, 0.08140282304032465], [1e-07, 9.91e-08, 9.82081e-08, 0.06233989669146095, 0.09116603177256288, 0.09034553748660981], [None, None, None, 1.0, 1.0, 0.9010165339089319])
    half 76.669257592092
    4 [(1.053, -108.204, 2.0, 0.0, 50.0), (1.183, -122.302, 2.0, 0.0, 50.0), (1.308, -130.151, 2.0, 0.0, 50.0)]
    5 [(1.053, -88.226, 2.0, 0.915, 40.0), (1.014, -107.997, 1.832, 1.205, 20.0), (1.032, -118.984, 1.948, 1.183, 20.0)]
    8 [(1.01, -43.267, 2.0, 1.024, 25.0), (1.026, -79.896, 2.0, 1.068, 25.0), (1.024, -99.944, 2.0, 0.929, 25.0)]
    10 [(1.053, -20.304, 2.0, 1.202, 40.0), (1.021, -65.625, 2.0, 1.388, 20.0), (1.054, -91.77, 2.0, 0.976, 40.0)]
    20 [(1.031, 37.041, 2.0, 2.286, 30.0), (1.037, -8.968, 2.0, 2.558, 30.0), (1.034, -64.615, 2.0, 2.395, 20.0)]
    64 [(1.077, 75.797, 2.0, 6.518, 34.375), (1.077, 62.671, 2.0, 6.491, 34.375), (1.077, 18.317, 2.0, 6.489, 37.5)]
    128 [(1.121, 84.714, 2.0, 11.035, 43.75), (1.121, 78.408, 2.0, 11.053, 43.75), (1.121, 58.131, 2.0, 11.047, 43.75)]
    <svg preserveAspectRatio="xMinYMin meet" width="1416" height="447" viewBox="0 0 1416 447" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"><style>
          text { fill: #e0e09.9M    .
    README.md
    contrib
    fonts
    katex-swap.css
    katex-swap.min.css
    katex.css
    katex.js
    katex.min.css
    katex.min.js
    katex.mjs
    .
    ..
    ant-settings.json
    ant.csv
    ✓ • 1.13s

## Activity

    Opened https://store.traders.com/stcov331whis.html

## Activity

    Searched the web for site:store.traders.com "Whiter Is Brighter" Ehlers 33:1

## Activity

    Searched for 'Quotient Transform' in https://store.traders.com/ind.html

## Assistant

The amplitude drop exposed an unexpected reset at B = 50. I’ll show it alongside the slower recovery.

## Activity

    $ cd notes/indicators/john-ehlers/universal-oscillator/assets; apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: analysis.py
        @@
        -            print('peak before, first reset offset, max |U| at +40…59:', peaks[1023],
        -                  next(index for index, value in enumerate(values[1024:]) if abs(value) == 1),
        +            print('peak before, reset offsets through +159, max |U| at +40…59:', peaks[1023],
        +                  [index for index, value in enumerate(values[1024:1184]) if abs(value) == 1],
        *** Add File: figures.py
        +"""Make the seven explanatory SVGs from equations and the scalar studies."""
        +
        +import math
        +from html import escape
        +
        +from analysis import response, stages, sweep
        +from inputs import EDGES, ROOT, STYLES
        +
        +INK = '#eff5ff'
        +MUTED = '#b5c9dd'
        +GREEN, GOLD, VIOLET = '#81e6c0', '#ffb74d', '#b3a5ff'
        +
        +
        +class Diagram:
        +    def __init__(self, title, subtitle, height):
        +        self.parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="{height}" '
        +                      f'viewBox="0 0 1000 {height}" font-family="Arial, sans-serif">',
        +                      f'<title>{escape(title)}</title><desc>{escape(subtitle)}</desc>',
        +                      '<rect width="100%" height="100%" fill="#101c2b"/>']
        +        self.text(34, 42, title, INK, 27)
        +        self.text(34, 75, subtitle, MUTED, 19)
        +
        +    def text(self, left, top, label, color=INK, size=18, anchor='start'):
        +        self.parts.append(f'<text x="{left}" y="{top}" font-size="{size}" text-anchor="{anchor}" '
        +                          f'fill="{color}">{escape(str(label))}</text>')
        +
        +    def path(self, points, color, dash='', width=2.6):
        +        coords = ' '.join(f'{left:.2f},{top:.2f}' for left, top in points)
        +        self.parts.append(f'<polyline points="{coords}" fill="none" stroke="{color}" '
        +                          f'stroke-width="{width}" stroke-dasharray="{dash or "none"}"/>')
        +
        +    def panel(self, top, label, ticks, levels, lines, height=135, marker=None):
        +        def horizontal(value):
        +            return 100 + 845 * (value - ticks[0]) / (ticks[-1] - ticks[0])
        +
        +        def vertical(value):
        +            return top + height * (levels[-1] - value) / (levels[-1] - levels[0])
        +
        +        self.text(100, top - 15, label, MUTED, 19)
        +        for level in levels:
        +            position = vertical(level)
        +            self.text(85, position + 6, f'{level:g}', MUTED, 17, 'end')
        +            self.path([(100, position), (945, position)], '#637990' if not level else '#32465a', width=1)
        +        for tick in ticks:
        +            position = horizontal(tick)
        +            self.path([(position, top), (position, top + height)], '#32465a', width=1)
        +            self.text(position, top + height + 24, f'{tick:g}', MUTED, 17, 'middle')
        +        if marker is not None:
        +            self.path([(horizontal(marker), top), (horizontal(marker), top + height)], INK, '4,4', 1.5)
        +        for points, color, dash in lines:
        +            self.path([(horizontal(index), vertical(value)) for index, value in points], color, dash)
        +
        +    def legend(self, labels):
        +        for index, (label, color, dash) in enumerate(labels):
        +            left = 100 + 286 * index
        +            self.path([(left, 110), (left + 52, 110)], color, dash)
        +            self.text(left + 65, 116, label)
        +
        +    def save(self, name):
        +        (ROOT / f'{name}.svg').write_text('\n'.join(self.parts + ['</svg>', '']), encoding='utf-8')
        +
        +
        +def schematics():
        +    chart = Diagram('From price to relative momentum', 'Each stage includes the current observation. Only the last stage removes the units.', 292)
        +    stages_text = [('Price', 'current and prior', 'price units'), ('Difference', 'two changes / 2', 'points per bar'),
        +                   ('SuperSmoother', 'band edge B', 'points per bar'), ('Peak control', 'filtered / peak', '−1 to +1')]
        +    for index, labels in enumerate(stages_text):
        +        center = 137 + 242 * index
        +        chart.parts.append(f'<rect x="{center - 102}" y="110" width="204" height="144" rx="10" fill="#20354b"/>')
        +        for offset, text in enumerate(labels):
        +            chart.text(center, 149 + offset * 37, text, (GREEN, INK, MUTED)[offset], (22, 19, 17)[offset], 'middle')
        +        if index < 3:
        +            chart.text(center + 121, 192, '→', GOLD, 30, 'middle')
        +    chart.save('signal-chain')
        +
        +    chart = Diagram('Which changes survive the average?', 'Three consecutive prices give two adjacent changes and one signed rate per observation.', 343)
        +    for column, heading in enumerate(('Prices', 'One-bar changes', 'Average')):
        +        chart.text(100 + 325 * column, 126, heading, MUTED)
        +    for index, row in enumerate([('100 → 102 → 104', '+2 and +2', '+2   steady rise'),
        +                                 ('100 → 110 → 110', '+10 and 0', '+5   single jump'),
        +                                 ('98  → 102 → 98', '+4 and −4', '  0   cancellation')]):
        +        for column, cell in enumerate(row):
        +            chart.text(100 + 325 * column, 178 + 57 * index, cell, [INK, GOLD, GREEN][column], 22)
        +    chart.save('two-bar-difference')
        +
        +    chart = Diagram('A factor of two in period', 'Low-frequency approximation: the differencer halves amplitude and quarters power per octave.', 350)
        +    for column, header in enumerate(('Input model', 'Power ratio', 'Amplitude ratio', 'Output power ratio')):
        +        chart.text([45, 287, 493, 710][column], 135, header, MUTED, 19)
        +    for index, (name, exponent) in enumerate([('White', 0), ('Pink', 1), ('Brownian', 2)]):
        +        power = 2**exponent
        +        row = (name, f'× {power}', f'× {math.sqrt(power):.3g}', f'× {power / 4:g}')
        +        for column, cell in enumerate(row):
        +            chart.text([45, 287, 493, 710][column], 189 + 56 * index, cell, [INK, VIOLET, GOLD, GREEN][column], 23)
        +    chart.save('spectral-whitening')
        +
        +
        +def transients():
        +    for step in (True, False):
        +        name = 'step-up' if step else 'amplitude-step'
        +        prices = [float(row.split(';')[1]) for row in (ROOT / f'{name}.csv').read_text().splitlines()]
        +        changes, filtered, peaks, values = stages(prices, 20)
        +        origin = 128 if step else 1024
        +        ticks = [-5, 0, 5, 10, 15, 20, 25, 30, 35, 40] if step else [-20, 0, 40, 80, 120, 160, 200]
        +
        +        def trace(series, color, dash=''):
        +            return [(offset, series[origin + offset]) for offset in range(ticks[0], ticks[-1] + 1)], color, dash
        +
        +        title = 'Two pulses, then a damped reversal' if step else 'A smaller cycle inherits a larger peak'
        +        subtitle = 'B = 20   /   Horizontal axes: observations from the change at the dotted line.'
        +        chart = Diagram(title, subtitle, 768 if step else 555)
        +        chart.legend([('Filtered change F', GREEN, ''), ('Peak P', GOLD, '8,4'), ('Ratio U', VIOLET, '')])
        +        top = 175
        +        if step:
        +            chart.panel(top, 'Two-bar difference / 2  ·  points per bar', ticks, [0, 2.5, 5], [trace(changes, INK)], marker=0)
        +            top += 210
        +        levels = [-0.2, 0, 0.5, 1, 1.5] if step else [-1, -0.5, 0, 0.5, 1]
        +        chart.panel(top, 'Filtered change and envelope  ·  points per bar', ticks, levels,
        +                    [trace(filtered, GREEN), trace(peaks, GOLD, '8,4')], marker=0)
        +        chart.panel(top + 210, 'Normalized output  ·  dimensionless', ticks, [-0.1, 0.5, 1] if step else [-1, 0, 1],
        +                    [trace(values, VIOLET)], marker=0)
        +        chart.save('step-decomposition' if step else 'agc-envelope')
        +
        +
        +def responses():
        +    legend = [(f'B = {edge}', *STYLES[edge]) for edge in EDGES]
        +    chart = Diagram('Transmission before peak normalization', 'Absolute amplitude gain per unit input. Horizontal axes: cycles per observation.', 558)
        +    chart.legend(legend)
        +    grid = [index / 1000 for index in range(501)]
        +    ticks = [0, 0.1, 0.2, 0.25, 0.3, 0.4, 0.5]
        +    chart.panel(175, 'Two-bar difference / 2', ticks, [0, 0.5, 1],
        +                [([(freq, math.sin(math.tau * freq)) for freq in grid], INK, '')])
        +    chart.panel(385, 'Difference followed by SuperSmoother', ticks, [0, 0.1, 0.2, 0.3, 0.4, 0.5],
        +                [([(freq, abs(response(edge, freq))) for freq in grid], *STYLES[edge]) for edge in EDGES])
        +    chart.save('linear-response')
        +
        +    chart = Diagram('What survives peak normalization?', 'Separate cosine runs, amplitude 2. Horizontal axes: cycle length in observations.', 772)
        +    chart.legend(legend)
        +    measures = list(sweep())
        +    for index, (metric, title, levels) in enumerate([(0, 'Fundamental amplitude  ·  oscillator units', [0.95, 1.1, 1.25, 1.4]),
        +                                                   (1, 'Phase relative to price  ·  degrees', [-150, -90, 0, 90]),
        +                                                   (3, 'Residual RMS / fundamental RMS  ·  percent', [0, 4, 8, 12])]):
        +        chart.panel(175 + 210 * index, title, [4, 20, 40, 60, 80, 100, 128], levels,
        +                    [([(period, row[edge][metric]) for period, row in measures], *STYLES[edge]) for edge in EDGES])
        +    chart.save('periodic-response')
        +
        +
        +if __name__ == '__main__':
        +    schematics()
        +    transients()
        +    responses()
        *** End Patch
        PATCH
        python3 -B figures.py; python3 -B - <<'PY'
        from analysis import *
        print(max(stages([100]*128+[110]*256,20)[1]))
        print(max(abs(response(10,index/1000)) for index in range(501)))
        PY
    Success. Updated the following files:
    A figures.py
    M analysis.py
    1.400936395113837
    0.4111175463582952
    ✓ • 1.29s

## Activity

    $ apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: /tmp/unosc-review/render.cjs
        +const {chromium} = require('playwright');
        +const fs = require('node:fs');
        +const path = require('node:path');
        +const {pathToFileURL} = require('node:url');
        +(async () => {
        +    const browser = await chromium.launch();
        +    const page = await browser.newPage();
        +    await page.route(/^https?:/,route=>route.abort());
        +    for (const file of fs.readdirSync('assets').filter(name=>name.endsWith('.svg'))) {
        +        const url = pathToFileURL(path.resolve('assets',file)).href;
        +        for (const width of [null,760]) {
        +            await page.goto(url);
        +            const natural = await page.evaluate(()=>[document.documentElement.width.baseVal.value,document.documentElement.height.baseVal.value]);
        +            const wide = width || natural[0];
        +            const high = Math.ceil(wide*natural[1]/natural[0]);
        +            await page.setViewportSize({width:wide,height:high});
        +            if(width) await page.evaluate(([wide,high])=>{document.documentElement.setAttribute('width',wide);document.documentElement.setAttribute('height',high)},[wide,high]);
        +            const outside = await page.evaluate(()=>Array.from(document.querySelectorAll('text')).filter(element=>{const rect=element.getBoundingClientRect();return rect.left< -1||rect.top< -1||rect.right>innerWidth+1||rect.bottom>innerHeight+1}).map(element=>element.textContent));
        +            if (outside.length) console.log(file,width,outside.slice(0,5));
        +            await page.screenshot({path:`/tmp/unosc-review/${width?'small':'large'}-${file}.png`});
        +        }
        +    }
        +    await browser.close();
        +})();
        *** End Patch
        PATCH
        NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules node /tmp/unosc-review/render.cjs
    Success. Updated the following files:
    A /tmp/unosc-review/render.cjs
    ✓ • 3.19s

## Activity

    Opened https://store.traders.com/stcov331whis.html

## Activity

    Searched the web for site:store.traders.com "Whiter Is Brighter" Ehlers 2015

## Activity

    Searched for 'Quotient Transform' in https://store.traders.com/ind.html

## Activity

    Searched the web for site:store.traders.com "elegant oscillator" 2022 Ehlers

## Activity

    $ cd /tmp/unosc-review; montage small-s[01][0-9].svg.png -tile 2x6 -geometry 595x280+2+2 -background '#ccc' studies.png; montage small-[a-z]*-*.svg.png -tile 2x4 -geometry 550x410+2+2 -background '#ccc' diagrams.png; ls -1 small*; cd - >/dev/null; ls ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders | head; rg -n 'Figure 5.9|0.991|0\.75' ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch5.md | head; rg -n 'WhiteNoise|Math.cos' ../znote/inputs/john-ehlers/tasc/2015-01-whiter-is-brighter/tips/UO.efs | head; rg -n 'Peak|PREV' ../znote/inputs/john-ehlers/tasc/2015-01-whiter-is-brighter/tips/UO.txt | head
    small-agc-envelope.svg.png
    small-linear-response.svg.png
    small-periodic-response.svg.png
    small-s01.svg.png
    small-s02.svg.png
    small-s03.svg.png
    small-s04.svg.png
    small-s05.svg.png
    small-s06.svg.png
    small-s07.svg.png
    small-s08.svg.png
    small-s09.svg.png
    small-s10.svg.png
    small-s11.svg.png
    small-s12.svg.png
    small-signal-chain.svg.png
    small-spectral-whitening.svg.png
    small-step-decomposition.svg.png
    small-two-bar-difference.svg.png
    assets
    ch1.md
    ch10.md
    ch11.md
    ch12.md
    ch13.md
    ch14.md
    ch15.md
    ch16.md
    ch17.md
    96:Figure 5.9 depicts the AGC action, where the absolute value of the sine wave signal is shown by the solid line. The normalizing factor, shown by the dashed line, decays exponentially with each sample. When the signal exceeds the normalizing factor, the normalizing factor is assigned the new value of the signal so that when the input signal is divided by the normalizing factor the AGC algorithm output normalized the input value to be 1. The process is repeated for each new sample of data. When changes are made in the time domain, there are always implications made in the frequency domain. Considering theoretical sine wave signals, the effective gain of the AGC is the decay factor to the exponent of the half period of the sine wave as
    100:![Figure 5.9: The AGC Normalizing Factor Decays Exponentially and Is](assets/ch5_fig_5_9.png)
    102:**Figure 5.9** *The AGC Normalizing Factor Decays Exponentially and Is Rapidly Reset to the Absolute Value of the Cyclic Swing*
    112:10^{(-1.5/20)} &= 10^{-0.75} = \text{Ratio} \\
    121:K &= 0.991
    58:var WhiteNoise = 0;
    60:var WhiteNoise_1 = 0;
    111:        WhiteNoise_1 = WhiteNoise;
    123:    WhiteNoise = (xClose.getValue(0)-xClose.getValue(-1))/2;
    127:    b1 = 2*a1*Math.cos(1.414*180/BandEdge);
    135:    Filt = c1*(WhiteNoise+WhiteNoise_1)/2+c2*Filt_1+c3*Filt_2;
    12:filt:= c1 * (whitenoise + Ref(whitenoise, -1))/2 + c2*PREV + c3*Ref(PREV,-1);
    13:filt1:= If(Cum(1) = 0, 0, If(Cum(1) = 2, c2*PREV,
    14:If(Cum(1) = 3, c2*PREV + c3*Ref(PREV,-1), filt)));
    17:If(Abs(filt1) > PREV, Abs(filt1), 0.991 * PREV));
    19:If(denom = -1, PREV, filt1/pk)
    ✓ • 466ms

## Activity

    Viewed image /tmp/unosc-review/studies.png

## Activity

    Viewed image /tmp/unosc-review/diagrams.png

## Reasoning

I'm focusing on enhancing the step panel baseline and addressing text overlap in the chart. I'll check if using ticks and adjusting the spacing makes it more readable.

## Activity

    Viewed image /tmp/unosc-review/large-step-decomposition.svg.png

## Reasoning

I'm thinking of creating a robust reproduction of the 5-port test for the article by adapting the temporary script into my analysis. I don’t think I need any permanent scripts, just an optional compare script using an apply patch replace method, assuming the necessary binaries are already installed. I’ll also look for verified links for the Tips book.

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2015/01/TradersTips.html

## Activity

    Searched the web for site:store.traders.com Whiter Is Brighter John Ehlers 2015 33:1 January 2015 traders tips

## Activity

    Searched for 'Quotient Transform' in https://store.traders.com/ind.html

## Activity

    Searched the web for site:store.traders.com "Inverse Fisher Transform Redux" 2022 ehlers

## Assistant

I’ve checked the charts and sources. I’ll write the entry around the measured results.

## Activity

    $ cd notes/indicators/john-ehlers/universal-oscillator; apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: references.bib
        +@book{ehlers2013cycle,
        +  author = {Ehlers, John F.},
        +  title = {Cycle Analytics for Traders: Advanced Technical Trading Concepts},
        +  year = {2013},
        +  publisher = {John Wiley \& Sons},
        +  isbn = {9781118728611},
        +  url = {https://www.wiley.com/en-us/shop/general-finance-investments/cycle-analytics-for-traders-advanced-technical-trading-concepts-downloadable-software-p-9781118728611},
        +  urldate = {2026-12-31},
        +  note = {Chapters 2, 3, 5, 6, 7 and 12; especially Equation 3-3 and Figure 5.9}
        +}
        +
        +@article{ehlers2014quotient,
        +  author = {Ehlers, John F.},
        +  title = {The Quotient Transform},
        +  journal = {Technical Analysis of Stocks \& Commodities},
        +  year = {2014},
        +  month = aug,
        +  volume = {32},
        +  number = {8},
        +  pages = {26--29}
        +}
        +
        +@article{ehlers2015whiter,
        +  author = {Ehlers, John F.},
        +  title = {Whiter Is Brighter},
        +  journal = {Technical Analysis of Stocks \& Commodities},
        +  year = {2015},
        +  month = jan,
        +  volume = {33},
        +  number = {1},
        +  pages = {16--22},
        +  url = {https://store.traders.com/stcov331whis.html},
        +  urldate = {2026-12-31},
        +  note = {Pagination follows the publisher's catalog; the supplied transcription starts at page 17}
        +}
        +
        +@article{ehlers2022inversefisher,
        +  author = {Ehlers, John F.},
        +  title = {Inverse {Fisher} Transform Redux: An Elegant Oscillator},
        +  journal = {Technical Analysis of Stocks \& Commodities},
        +  year = {2022},
        +  month = feb,
        +  volume = {40},
        +  number = {2},
        +  pages = {20--23},
        +  url = {https://store.traders.com/stcov402infi.html},
        +  urldate = {2026-12-31}
        +}
        +
        +@article{traderstips2015january,
        +  author = {{Technical Analysis, Inc.}},
        +  title = {Traders' Tips},
        +  journal = {Technical Analysis of Stocks \& Commodities},
        +  year = {2015},
        +  month = jan,
        +  volume = {33},
        +  number = {1},
        +  pages = {54--60},
        +  note = {January code collection: {TradeStation}, {eSignal} and {MetaStock} listings for {Whiter Is Brighter}}
        +}
        *** Add File: readme.md
        +# Universal Oscillator (UNOSC)
        +
        +John F. Ehlers’ Universal Oscillator measures the direction of smoothed price changes and their size relative to a recent peak. It averages the last two one-bar changes, smooths that average and divides it by a peak that can rise immediately but falls slowly. The result is one dimensionless line between −1 and +1. Each reading includes the current observation. Later observations do not revise it.
        +
        +A reading of +1 means that positive filtered momentum has reached the current peak reference. A small move after a quiet interval can qualify; a larger move after a shock may not. The reading tells neither how many points price has gained nor when it will turn.
        +
        +## History and development
        +
        +Ehlers (2013, Equation 3-3 and Figure 5.9) described the [SuperSmoother](../super-smoother/readme.md) and a way to normalize swings of varying size. His Quotient Transform subsequently used both techniques, with a recursive high-pass filter before smoothing and a nonlinear transformation after normalization (Ehlers, 2014).
        +
        +In *Whiter Is Brighter*, Ehlers (2015) started from a model in which slow price fluctuations have greater amplitude than fast ones. He proposed compensating for that imbalance before selecting the movements of interest. The Universal Oscillator uses a two-bar price difference instead of the earlier recursive high-pass filter and reports the normalized result directly. The January TradeStation listing reproduces this sequence; its alerts are separate from the measurement (Technical Analysis, Inc., 2015, TradeStation section).
        +
        +The later [Elegant Oscillator](../elegant-oscillator/readme.md) also starts with a two-bar change. It scales changes by their root mean square, applies the inverse Fisher transform and **then** smooths them (Ehlers, 2022). In the Universal Oscillator, the peak detector acts **after** smoothing. It remembers the size of the movement that passed through the filter.
        +
        +## Purpose and trading applications
        +
        +### How persistent is the direction?
        +
        +Read the sign first. A positive value means that the smoothed two-bar change is positive. To see whether the sign persists through brief pullbacks, compare the same observations at several band-edge periods, denoted by $B$.
        +
        +![Three oscillator lines follow the same ANT closes; short reversals interrupt the faster line more often.](assets/s01.svg)
        +
        +*Figure 1. ANT one-minute closing trades, December 11, 2026, 09:15–16:15 in the supplied local clock. Price above; dimensionless readings for B = 10, 20 and 50 below. Earlier records warm up all three calculations.* [Interactive chart](assets/s01.html)
        +
        +Across these 421 observations, the lines changed sign 61, 33 and 18 times, respectively. A crossing here requires opposite signs on adjacent observations. From 13:07 through 13:57, the 20-bar line stayed positive while price rose from 117.6899 to 119.2087. That describes the balance of movement over the interval, not a sequence of uninterrupted price increases.
        +
        +### Is a zero crossing the same as a moving-average crossing?
        +
        +Ehlers (2015, Figure 4) compared the 50-bar oscillator with price relative to a 50-bar simple moving average (SMA). Both can identify a sustained rise, but the SMA compares **levels** and the oscillator filters **changes**.
        +
        +![Price remains above its moving average through several crossings of the oscillator’s zero line.](assets/s11.svg)
        +
        +*Figure 2. Same ANT interval. The upper pane adds a trailing 50-observation SMA in price units; the lower pane shows the oscillator at B = 50.* [Interactive chart](assets/s11.html)
        +
        +At 10:46 the oscillator turned slightly negative (−0.0026) while price was 119.76, still above the SMA of 118.963. It turned positive at 10:48 and negative again at 10:49. Across the selection the price-minus-SMA series changed sign 34 times, and its sign disagreed with the oscillator on 64 observations. Neither series can stand in for the other in a crossing rule.
        +
        +## Intuition
        +
        +![Price feeds an average change, a smoother and a peak detector. Units cancel only in the final division.](assets/signal-chain.svg)
        +
        +*Figure 3. Signal path for a price series sampled once per bar. The peak detector and the numerator use the same filtered change.*
        +
        +**Price as position.** Imagine reading a distance marker at equal time intervals. The difference between the first and third readings divided by two gives average velocity over two intervals. A return to the starting point gives zero even if the intermediate excursion was large. The same cancellation occurs in prices; no physical law makes a market continue moving at that velocity.
        +
        +![A steady rise survives averaging, a single jump contributes half its size and two opposite changes cancel.](assets/two-bar-difference.svg)
        +
        +*Figure 4. Three price sequences and their signed rates in points per observation. The intermediate price cancels in each average.*
        +
        +**Noise with memory.** A smoothing circuit retains part of each previous input. Feeding unrelated fluctuations into it produces a series in which neighboring readings resemble one another. Ehlers’ model uses an exponential moving average in place of the circuit. Differencing partly reverses the smoothing. Calling the result “white” describes a spectral aim, not a demonstration that market observations are independent.
        +
        +**Automatic volume control.** A loud sound can raise a recorder’s peak reference in an instant. If the reference falls slowly, the next quiet sound initially registers as a small fraction of that peak. Here the filtered price change plays the role of the audio signal. As the reference falls, the same repeating movement can produce larger readings even when its amplitude has not increased. The [amplitude experiment](#what-happens-when-amplitude-falls) isolates this effect.
        +
        +## Parameters
        +
        +The single mathematical control, `bandEdge` ($B$), is the SuperSmoother’s critical period in accepted observations. The library accepts finite real values of at least 2, including fractional settings such as 20.5. The default is 20. A smaller value admits more rapid variation; a larger one suppresses more of it and changes the timing of turns. The transition is gradual. $B$ is neither the length of a moving window nor a count of observations required before publication.
        +
        +The fixed peak decay is 0.991 per accepted observation. The one-time initial peak is $10^{-7}$ in the units of the filtered change. Neither is rescaled when $B$ changes. A bar defaults to its close, a trade to its price and a quote to its midpoint. The calculation requires no volume. On irregularly spaced data an observation is not a fixed amount of elapsed time.
        +
        +![The 150- and 200-bar settings hold their signs through swings that reverse the 50-bar line.](assets/s10.svg)
        +
        +*Figure 5. ANT selection from Figure 1, B = 50, 150 and 200. Each line has its own peak history.* [Interactive chart](assets/s10.html)
        +
        +Ehlers (2015) used 20 for shorter movements and 50 for a trend illustration, and discussed 150–200 for longer trends. In Figure 5 the crossing counts fell from 18 to 6 to 4. Yet the counts of readings within 0.05 of either bound **rose** from 65 to 159 to 213. A smoother line need not occupy a narrower range. The 0.95 magnitude threshold is a descriptive choice, not a trading parameter.
        +
        +## Mathematical formulation
        +
        +Let $p_t$ be the current price, numbering accepted observations from 1. All delays below count observations, not calendar intervals.
        +
        +### From a market model to two differences
        +
        +Ehlers (2015, “The Market Model”) generated a synthetic series from random inputs $r_t$ between 0 and 100:
        +
        +$$
        +s_1=50,\qquad s_t=0.004r_t+0.996s_{t-1}.
        +$$
        +
        +Solving for the input gives $r_t=(s_t-0.996s_{t-1})/0.004$. Replacing 0.996 by 1 and dropping the scale factor suggests taking a one-bar difference of observed prices. This is an approximation, not the exact inverse. Neither model coefficient enters the oscillator.
        +
        +A one-bar difference doubles the amplitude of a strictly alternating sequence. Averaging adjacent differences removes that effect:
        +
        +$$
        +w_t=\frac{(p_t-p_{t-1})+(p_{t-1}-p_{t-2})}{2}
        +    =\frac{p_t-p_{t-2}}{2}.
        +$$
        +
        +The gain on slow cycles is approximately proportional to frequency. Whether that flattens the spectrum depends on the spectrum of the input. [Appendix A](#appendix-a-what-whitening-requires) distinguishes amplitude from power.
        +
        +### SuperSmoother
        +
        +Compute the angle $\beta$ in radians and the decay radius $a$ once for a given $B$. The two-pole recurrence uses the current and previous differences, followed by feedback from two prior outputs (Ehlers, 2013, Equation 3-3):
        +
        +$$
        +\begin{aligned}
        +\beta &= \sqrt{2}\pi/B, & a &= e^{-\beta},\\
        +c_2 &= 2a\cos\beta, & c_3 &= -a^2,\\
        +c_1 &= 1-c_2-c_3,\\
        +F_t &= c_1\frac{w_t+w_{t-1}}{2}+c_2 F_{t-1}+c_3 F_{t-2}.
        +\end{aligned}
        +$$
        +
        +The second average is intentional. It suppresses alternating changes at the smoother input. The coefficient $c_3$ is already negative. For a constant input $w$, substitution of $F_t=F_{t-1}=F_{t-2}=w$ satisfies the recurrence because the three coefficients sum to one. A steady price slope therefore survives smoothing.
        +
        +### Automatic gain control
        +
        +Let $P_t$ denote the peak reference, $d=0.991$ its decay factor and $U_t$ the Universal Oscillator. Set $U_0=0$. Decay yesterday’s reference **before** comparing it with the current magnitude:
        +
        +$$
        +P_1=10^{-7},\qquad P_t=\max(dP_{t-1},|F_t|)\quad(t\ge2).
        +$$
        +
        +$$
        +U_t=\begin{cases}
        +F_t/P_t,&P_t\ne0,\\
        +U_{t-1},&P_t=0.
        +\end{cases}
        +$$
        +
        +Since $P_t\ge |F_t|$, division bounds the result without clipping. If the previous peak is 1 and the next filtered change is 0.995, it beats the decayed reference of 0.991. The new ratio is +1 even though the change is smaller than the old peak. A zero reference retains the previous result; with the positive seed this branch is unnecessary in exact arithmetic.
        +
        +Between resets the reference falls geometrically. Its half-life is $\ln(0.5)/\ln(0.991)\approx76.67$ observations, independent of $B$. [Appendix C](#appendix-c-envelope-memory-and-scaling) derives the decay choice and the limits of scale invariance.
        +
        +### Startup and worked example
        +
        +Store the first two prices with $w_1=w_2=0$. Compute and retain $w_3$, but force $F_1=F_2=F_3=0$. Seed the peak on the first observation and decay it on the second and third. The library hides all three results. The first visible value uses $F_4=c_1(w_4+w_3)/2$, regardless of $B$.
        +
        +At $B=20$, the coefficients are approximately 0.07903632, 1.56224420 and −0.64128052. The first six closes in the library’s reference series give the following values; rounding is for display only.
        +
        +| Observation | Price | Average change | Filtered change | Peak | Published result |
        +|---:|---:|---:|---:|---:|---:|
        +| 1 | 91.500 | 0 | 0 | 0.0000001 | — |
        +| 2 | 94.815 | 0 | 0 | 0.0000000991 | — |
        +| 3 | 94.375 | 1.4375 | 0 | 0.0000000982081 | — |
        +| 4 | 95.095 | 0.1400 | 0.062340 | 0.062340 | 1 |
        +| 5 | 93.780 | −0.2975 | 0.091166 | 0.091166 | 1 |
        +| 6 | 94.625 | −0.2350 | 0.081403 | 0.090346 | 0.901017 |
        +
        +On observation 5 the average change is already negative, but the filter still sets a positive peak. On observation 6 the reference declines to $0.991\times0.091166\approx0.090346$. The positive quotient measures the residual filtered movement, not the sign of the newest difference.
        +
        +A missing sample (`NaN`) returns a missing result without advancing the count, shifting history or decaying the peak. The next accepted sample follows the last accepted one. Infinite input and nonfinite intermediate arithmetic are invalid; the update does not commit partial state. Reset clears history and restarts the three-observation startup. A constant series from reset publishes zeros from observation 4 onward.
        *** End Patch
        PATCH
    Success. Updated the following files:
    A references.bib
    A readme.md
    ✓ • 0ms

## Activity

    Opened https://store.traders.com/stcov331whis.html

## Activity

    Searched the web for site:store.traders.com "Whiter Is Brighter" Ehlers 2015

## Activity

    Searched for 'Quotient Transform' in https://store.traders.com/ind.html

## Activity

    Searched the web for site:store.traders.com "Elegant Oscillator" Ehlers 2022

## Assistant

The calculation and market examples are in place. I’ll add the response experiments and reproduction instructions.

## Activity

    $ cd notes/indicators/john-ehlers/universal-oscillator; apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: readme.md
        @@
         A missing sample (`NaN`) returns a missing result without advancing the count, shifting history or decaying the peak. The next accepted sample follows the last accepted one. Infinite input and nonfinite intermediate arithmetic are invalid; the update does not commit partial state. Reset clears history and restarts the three-observation startup. A constant series from reset publishes zeros from observation 4 onward.
        +
        +## Step response
        +
        +### A single jump
        +
        +Hold price at 100 for 128 samples, then at 110 for 256 samples without resetting the indicator. In this and subsequent experiments, sample indices start at zero. The first changed sample, index 128, defines offset 0. The synthetic clock advances one minute per sample and serves only as a label.
        +
        +![All settings immediately reach the upper bound, then decline and briefly turn negative while price stays at 110.](assets/s02.svg)
        +
        +*Figure 6. Scalar step at 02:08. Price above and oscillator units below, B = 10, 20 and 50. Segments connect discrete observations.* [Interactive chart](assets/s02.html)
        +
        +The first two differences after the jump are both 5. Every subsequent difference is zero. The smoother averages consecutive differences, so its forcing term before multiplication by $c_1$ is 2.5, 5, 2.5, then zero. The remaining motion comes from the filter’s own feedback.
        +
        +![The two difference pulses create a rounded filtered peak. The envelope follows the rise but not the fall, flattening the top of the ratio.](assets/step-decomposition.svg)
        +
        +*Figure 7. First 41 post-step observations and five preceding observations at B = 20. The peak and filtered change share the same units. The lower trace is their ratio.*
        +
        +At $B=20$ the first filtered value is only $2.5c_1\approx0.19759$, but it already exceeds the decayed seed. The ratio reaches +1 at offset 0 and stays there while the filtered signal rises to about 1.401. The normalized peak conceals that increase.
        +
        +| B | Consecutive +1 readings from offset 0 | First negative offset | Minimum (offset) | Within ±0.02 thereafter |
        +|---:|---:|---:|---:|---:|
        +| 10 | 3 | 8 | −0.0460 (9) | 12 |
        +| 20 | 5 | 15 | −0.0492 (18) | 24 |
        +| 50 | 10 | 36 | −0.0596 (45) | 60 |
        +
        +The last column is the earliest offset that meets the band through offset 255. For these settings the filter’s oscillations decay faster than the peak reference, so the limiting ratio is zero, as it was before the step. Percentage overshoot relative to a change in the final reading would divide by zero. The brief negative excursion is especially revealing: price never fell. The gap example in Ehlers (2015, Figure 5) does not imply that the oscillator removes gaps.
        +
        +### Continued movement and alternating movement
        +
        +![A constant upward slope holds the oscillator near +1; the return to a flat price produces a short negative excursion.](assets/s08.svg)
        +
        +*Figure 8. Scalar input at 100 for 128 observations, then 128 increments of 0.125 and 128 unchanged observations at 116. B = 10, 20 and 50.* [Interactive chart](assets/s08.html)
        +
        +On a ramp $p_t=q+mt$, subtraction gives $w_t=m$. At the last rising observation, all three filtered changes are within 0.000001 of 0.125 and all three ratios equal +1. A constant rate of ascent can therefore give the same reading as the first observation after a jump. Only their subsequent paths distinguish them.
        +
        +![Alternating prices leave all three oscillator lines coincident at zero.](assets/s09.svg)
        +
        +*Figure 9. Final 32 of 128 observations alternating between 98 and 102, B = 10, 20 and 50. The three output traces coincide.* [Interactive chart](assets/s09.html)
        +
        +Each price in Figure 9 matches the price two observations earlier. Every published value is exactly zero, as it would be for an unchanged price. Zero measures the absence of a net filtered change here, not an absence of volatility.
        +
        +## Frequency response
        +
        +### What reaches the peak detector?
        +
        +The first two stages are linear once the startup overrides end. Write $f$ for cycles per observation, $\omega=2\pi f$ for radians per observation and $z^{-1}$ for one sample of delay. The difference has response
        +
        +$$
        +H_W(e^{i\omega})=\frac{1-e^{-2i\omega}}{2}=i e^{-i\omega}\sin\omega.
        +$$
        +
        +Its gain $|\sin\omega|$ is zero at a constant level and at the fastest representable oscillation (the Nyquist frequency, 0.5 cycles per sample). The maximum is one at a four-sample cycle. The SuperSmoother then attenuates shorter cycles, moving the strongest response of the combined filter toward longer periods.
        +
        +![The differencer peaks at a four-sample period. Larger band edges shift and reduce the combined peak.](assets/linear-response.svg)
        +
        +*Figure 10. Absolute amplitude gain for the difference alone and for the cascade before normalization, B = 10, 20 and 50. The two panels use different vertical scales. [Appendix B](#appendix-b-linear-response-and-delay) derives the curves.*
        +
        +### What appears on the chart?
        +
        +The peak reference depends on the input, so no single transfer function describes the complete oscillator. Instead, supply one cosine at a time:
        +
        +$$
        +p_n=100+A\cos(2\pi n/T),\qquad n=0,\ldots,2047.
        +$$
        +
        +Use amplitude $A=2$ and period $T$ in observations. Discard the first 1,024 samples for measurement and keep complete cycles aligned to the starting phase. Figures 11–13 show shorter excerpts for legibility.
        +
        +![Despite different timing, each setting reaches both bounds on the short cycle.](assets/s03.svg)
        +
        +*Figure 11. Period 8, final 64 observations. The oscillator at B = 50 trails the price cycle more than at B = 10.* [Interactive chart](assets/s03.html)
        +
        +![The short setting leads the 20-sample price cycle while the long setting lags.](assets/s04.svg)
        +
        +*Figure 12. Period 20, final 100 observations. The default band edge equals the input period.* [Interactive chart](assets/s04.html)
        +
        +![All three oscillator lines turn before the corresponding price extremes of the slow cosine.](assets/s05.svg)
        +
        +*Figure 13. Period 64, final 256 observations. A phase lead on this repeating signal does not imply knowledge of future observations.* [Interactive chart](assets/s05.html)
        +
        +The fundamental is the sinusoidal component at the input frequency. The table compares its amplitude in $F$ (points per observation) with its amplitude in $U$ (dimensionless). Positive phase indicates a lead relative to the price cosine. Residual is the root mean square of everything left after subtracting the fitted fundamental, as a percentage of its own root mean square. Occupancy counts observations at or beyond ±0.95 as a percentage of the measured interval.
        +
        +| T | B | Filtered amplitude | Output amplitude | Phase | Residual | Occupancy |
        +|---:|---:|---:|---:|---:|---:|---:|
        +| 8 | 10 | 0.7416 | 1.0097 | −43.3° | 1.02% | 25% |
        +| 8 | 20 | 0.2174 | 1.0258 | −79.9° | 1.07% | 25% |
        +| 8 | 50 | 0.0352 | 1.0237 | −99.9° | 0.93% | 25% |
        +| 20 | 10 | 0.5971 | 1.0312 | +37.0° | 2.29% | 30% |
        +| 20 | 20 | 0.4352 | 1.0370 | −9.0° | 2.56% | 30% |
        +| 20 | 50 | 0.0972 | 1.0341 | −64.6° | 2.39% | 20% |
        +| 64 | 10 | 0.1959 | 1.0772 | +75.8° | 6.52% | 34.38% |
        +| 64 | 20 | 0.1950 | 1.0769 | +62.7° | 6.49% | 34.38% |
        +| 64 | 50 | 0.1673 | 1.0769 | +18.3° | 6.49% | 37.5% |
        +
        +At period 8, changing $B$ from 10 to 50 reduces the filtered amplitude by a factor of about 21. Yet the published peak-to-peak range is 2 in **all nine** runs. Each isolated cycle sets its own reference. A fitted fundamental can exceed one in amplitude because the remaining components reshape its peaks; the actual samples never exceed the bounds.
        +
        +![Fundamental amplitudes nearly coincide at long periods, while phase depends strongly on band edge and residual distortion increases.](assets/periodic-response.svg)
        +
        +*Figure 14. Separate runs for every integer period from 4 through 128, A = 2. Each run warms up for at least 1,024 samples and measures an equal number of samples in whole cycles. These are measured responses, not linear gains.*
        +
        +Longer half-cycles allow more decay between peaks. The changing denominator reshapes the oscillation even when the numerator is sinusoidal. At short periods, the sampling grid may miss one extremum: at $T=5$, $B=20$ the observed range is only 1.832. The two-unit range in the table is not universal.
        +
        +### What happens when amplitude falls?
        +
        +First double the amplitude of the entire 20-sample cosine, keeping its center at 100. Positive scaling should cancel once the signal determines both numerator and denominator.
        +
        +![The larger price oscillation produces the same normalized traces as the smaller one.](assets/s06.svg)
        +
        +*Figure 15. Period 20, amplitude 4 throughout, final 100 observations. Compare Figure 12, amplitude 2.* [Interactive chart](assets/s06.html)
        +
        +At $B=20$ the filtered amplitude doubles from 0.4352 to 0.8704. After warmup, the largest pointwise change in the ratio across all three settings is below $5\times10^{-15}$. Now reduce the amplitude **within** a run, preserving the old peak.
        +
        +![After the price amplitude falls, the oscillator initially shrinks and then expands again despite the unchanged smaller price cycle.](assets/s07.svg)
        +
        +*Figure 16. Period 20, amplitude 4 through index 1023 and 1 from index 1024 (17:04), with no reset. Indices 960–1280 of 2,048 are shown.* [Interactive chart](assets/s07.html)
        +
        +![The envelope falls while the filtered signal settles to a smaller amplitude. The ratio regains its full range as the envelope approaches the new peaks.](assets/agc-envelope.svg)
        +
        +*Figure 17. Internal stages of Figure 16 at B = 20. Offset 0 marks the change in amplitude, not a restart of the cosine.*
        +
        +At offsets 40–59 the largest absolute reading at $B=20$ is only 0.4301. The next contact with either bound occurs at offset 156. The corresponding offsets for $B=10$ and 50 are 153 and 159 **after the initial transition**. At $B=50$ there is also a +1 reading at offset 0 itself: the slower filter still carries the earlier movement. The old peak takes roughly $\ln(1/4)/\ln(0.991)\approx153.3$ samples to fall to one quarter without resets. Filter memory and the timing of sampled crests explain why the observed contacts need not fall exactly there.
        +
        +### Two simultaneous cycles
        +
        +![The fast oscillation dominates the short setting and the slow oscillation dominates the long setting.](assets/s12.svg)
        +
        +*Figure 18. Two zero-phase cosines of periods 8 and 64, each of amplitude 2, added to 100. Final 256 of 2,048 observations; measurements use the final 1,024.* [Interactive chart](assets/s12.html)
        +
        +At $B=10$, the measured amplitudes in the output at periods 8 and 64 are 0.867 and 0.220. At $B=20$ they are 0.593 and 0.523. At $B=50$ they are 0.187 and 0.938. Unlike the separate experiments, both movements now compete for **one** peak reference. Adding two independently normalized outputs would miss this change in relative prominence.
        +
        +## Interpretation and limitations
        +
        +The sign answers a directional question; distance from zero answers a question about scale **relative to the current envelope**. A near-zero reading after a shock can reflect a large denominator. A sustained +1 can represent a steady rise rather than an impending reversal. Inspect the price path and its recent range before comparing two equal readings.
        +
        +The choice of differencer matters. The two-pole high-pass stage of a Roofing filter has two zeros at zero frequency and eventually removes a ramp. The Universal Oscillator retains its slope. The Even Better Sinewave uses a recursive one-pole high-pass stage and three-sample power normalization instead of the decaying peak (Ehlers, 2013, Chapters 7 and 12). Similar-looking bounded lines can retain very different histories.
        +
        +The oscillator neither detects sessions nor distinguishes a gap from a continuous move of the same sampled size. Its timing varies with cycle length. The ANT example describes one selected interval, not the results of an executable strategy. Assessing a crossing rule would require fixed execution assumptions, costs and independent observations. The oscillator alone measures neither reversal probability nor expected return.
        +
        +## References
        +
        +[BibTeX](references.bib)
        +
        +Ehlers, J. F. (2013). *[Cycle analytics for traders: Advanced technical trading concepts](https://www.wiley.com/en-us/shop/general-finance-investments/cycle-analytics-for-traders-advanced-technical-trading-concepts-downloadable-software-p-9781118728611)*. John Wiley & Sons.
        +
        +Ehlers, J. F. (2014, August). The quotient transform. *Technical Analysis of Stocks & Commodities, 32*(8), 26–29.
        +
        +Ehlers, J. F. (2015, January). [Whiter is brighter](https://store.traders.com/stcov331whis.html). *Technical Analysis of Stocks & Commodities, 33*(1), 16–22.
        +
        +Ehlers, J. F. (2022, February). [Inverse Fisher transform redux: An elegant oscillator](https://store.traders.com/stcov402infi.html). *Technical Analysis of Stocks & Commodities, 40*(2), 20–23.
        +
        +Technical Analysis, Inc. (2015, January). Traders’ tips. *Technical Analysis of Stocks & Commodities, 33*(1), 54–60.
        +
        +## Appendix A: What whitening requires
        +
        +For the [two-bar difference](#from-a-market-model-to-two-differences), the gain near zero frequency is $|\sin(2\pi f)|\approx2\pi f$. Power scales as the square of amplitude gain. If the price power spectral density is $S_p(f)=C f^{-\alpha}$ over some low-frequency band, then
        +
        +$$
        +S_w(f)=\sin^2(2\pi f)S_p(f)\approx4\pi^2 C f^{2-\alpha}.
        +$$
        +
        +![On doubling the period, only the input with four times the power gives equal output power in the low-frequency approximation.](assets/spectral-whitening.svg)
        +
        +*Figure 19. Ratios at half the frequency relative to the original frequency. Input amplitude density is the square root of power density. The last column refers only to the differencer.*
        +
        +Pink noise in the power-density convention has $\alpha=1$, so doubling the period multiplies amplitude density by $\sqrt{2}$, not 2. The amplitude doubling described by Ehlers (2015) corresponds to $\alpha=2$, the Brownian slope, for which the approximation gives flat output power. This distinction is also apparent from the change of two in the spectral exponent under differentiation (Ehlers, 2013, Chapter 6).
        +
        +The synthetic moving average itself has gain $0.004/|1-0.996e^{-i\omega}|$. Its denominator squared is $0.004^2+2(0.996)(1-\cos\omega)$. Where the second term dominates and $\omega$ is small, amplitude varies roughly as $1/\omega$; at zero frequency the gain is one. The model does not produce an exact power law at all frequencies. Neither smoothing nor the subsequent normalization preserves a flat spectrum in general.
        +
        +## Appendix B: Linear response and delay
        +
        +For the settled recurrence, replacing each lag by a power of $z^{-1}$ and collecting output terms gives
        +
        +$$
        +H_{SS}(z)=\frac{c_1(1+z^{-1})}{2(1-c_2z^{-1}-c_3z^{-2})}.
        +$$
        +
        +Multiply by $(1-z^{-2})/2$ and factor the difference of squares to obtain the response in [Figure 10](#what-reaches-the-peak-detector):
        +
        +$$
        +H_{\mathrm{linear}}(z)=\frac{c_1(1-z^{-1})(1+z^{-1})^2}{4(1-c_2z^{-1}-c_3z^{-2})}.
        +$$
        +
        +There is one zero at $z=1$ and a double zero at $z=-1$. The poles $ae^{\pm i\beta}$ lie inside the unit circle since $0<a<1$. After the step forcing ends, the filtered response is a damped sinusoid with magnitude bounded by a constant times $a^k$ at offset $k$. The peak can fall no faster than $d^k$. Thus $a<d$ suffices for the ratio to approach zero, as it does for all three step settings. This argument does not establish the same result for arbitrarily long band edges.
        +
        +The [periodic measurements](#what-appears-on-the-chart) use the complex coefficient of a series $y_n$ over $N$ samples spanning whole cycles:
        +
        +$$
        +C_T=\frac{2}{N}\sum_{n=0}^{N-1}y_n e^{-2\pi i n/T}.
        +$$
        +
        +The fitted component is $\operatorname{Re}(C_T e^{2\pi i n/T})$. Its amplitude is $|C_T|$ and its phase relative to the zero-phase input is $\arg C_T$. A phase of −9° at period 20 corresponds to half a sample of delay at that frequency. It is not the group delay, which depends on the derivative of continuous phase with respect to angular frequency. Neither quantity describes all price turns. No phase is assigned at a null.
        +
        +## Appendix C: Envelope memory and scaling
        +
        +Repeated substitution into the [peak recurrence](#automatic-gain-control) gives, for $t\ge2$,
        +
        +$$
        +P_t=\max\left(d^{t-1}P_1,\ \max_{2\le j\le t}d^{t-j}|F_j|\right).
        +$$
        +
        +Every previous peak competes with a geometrically reduced weight. There is no fixed expiry date. Adding a constant to all prices cancels in the difference. Multiplying all deviations by a positive factor multiplies every filtered magnitude by that factor, but leaves the initial seed unchanged. The factor cancels in the ratio once a signal term dominates in both runs. A tiny first movement may still be divided by the decaying seed: it is not a permanent lower bound.
        +
        +Ehlers (2013, Figure 5.9 and accompanying derivation) compared decay over half-cycles of 10 and 48 observations. Allowing a 1.5 dB decline gives
        +
        +$$
        +20\log_{10}(d^{24}/d^5)=-1.5,\qquad d^{19}=10^{-0.075},\qquad d\approx0.990952.
        +$$
        +
        +The supplied chapter transcription prints −0.75 in the intermediate exponent; dividing −1.5 by 20 gives −0.075, consistent with the stated ratio of about 0.841. The algorithm uses the chosen constant **0.991**, not the unrounded design value.
        +
        +## Appendix D: Implementation and reproduction
        +
        +The charts use the library’s `universalOscillator` factory and its single output, `unosc(20)` at the default. The [Go implementation](../../../../go/indicators/johnehlers/universaloscillator/universaloscillator.go) and [TypeScript implementation](../../../../ts/indicators/john-ehlers/universal-oscillator/universal-oscillator.ts) use full-precision $\sqrt{2}$ and $\pi$ rather than the printed 1.414 and 3.14159. The original listing plots the three startup zeros; the library marks them unavailable. The difference at observation 3 must still be retained for observation 4.
        +
        +The TradeStation listing checks for a positive period, whereas the library requires at least 2. The January eSignal listing uses a one-sample lag and passes a degree-valued argument to a radian cosine. The MetaStock listing compares against the previous peak before decay. Those choices change the calculation (Technical Analysis, Inc., 2015, respective vendor sections). For example, comparing 0.995 to an undecayed peak of 1 and then dividing by 0.991 would exceed the intended bound.
        +
        +The market charts read [ANT trades](../../shared/data/ant.csv) with the [shared settings](../../shared/data/ant-settings.json). They calculate through earlier rows, retain the last 2,048 and initially display the stated local interval. No session reset or extra price adjustment is applied. All synthetic series are deterministic scalars. [Input generation](assets/inputs.py) writes the nine CSVs and twelve study definitions. The [runner](assets/run.sh) uses the shared study viewer; the HTML files contain their data and can be opened offline.
        +
        +From the repository root, with Go, Node.js, Python 3 and a Node-resolvable Playwright installation with Chromium:
        +
        +```sh
        +export ISTUDY="$(mktemp -d)/istudy"
        +(cd go && go build -o "$ISTUDY" ./cmd/istudy)
        +cd notes/indicators/john-ehlers/universal-oscillator
        +python3 -B assets/inputs.py
        +bash assets/run.sh --svg
        +python3 -B assets/analysis.py
        +python3 -B assets/figures.py
        +```
        +
        +Omit `--svg` to rebuild only the interactive charts without Chromium. [Analysis](assets/analysis.py) compares the embedded input values, timestamps, missing positions and oscillator values with a separate reconstruction. It checks the moving average against direct window sums, projects the settled tones and tests convergence against the preceding cycle. [Figure generation](assets/figures.py) draws the seven explanatory diagrams from the same equations and stimuli.
        *** End Patch
        PATCH
    Success. Updated the following files:
    M readme.md
    ✓ • 0ms

## Activity

    Opened https://store.traders.com/stcov331whis.html

## Activity

    Searched the web for site:store.traders.com "Whiter Is Brighter" 2015 John Ehlers traders tips

## Activity

    Searched for '33:1 (' in https://store.traders.com/ind.html

## Assistant

I’ll check equation rendering, links, citations, and the final file inventory.

## Activity

    $ git status --short; git diff --check; cd notes/indicators/john-ehlers/universal-oscillator; git ls-files --others --exclude-standard . | wc -l; find . -type f | wc -l; rg -l '/home/dev|/tmp/unosc' . | head; bash -n assets/run.sh; node - <<'JS'
        const katex = require('/tmp/unosc-review/node_modules/katex');
        const text = require('fs').readFileSync('readme.md', 'utf8').split('```sh')[0];
        const matches = [...text.matchAll(/(\${1,2})([^$]*?)\1/g)];
        for (const [,mode,equation] of matches) katex.renderToString(equation, {displayMode: mode === '$$',strict:'error',throwOnError:true});
        console.log('Rendered expressions',matches.length);
        JS
        python3 -B - <<'PY'
        from pathlib import Path
        import re, json, xml.etree.ElementTree as xml
        text=Path('readme.md').read_text()
        heads=[re.sub('[^a-z0-9 -]','',part.lower()).replace(' ','-') for part in re.findall(r'^##+ (.*)$',text,re.M)]
        links=re.findall(r'\]\(([^)]+)\)',text)
        for link in links:
         if link.startswith('#'): assert link[1:] in heads,link
         elif not link.startswith('https:'): assert Path(link).is_file(),link
        assert [int(number) for number in re.findall(r'\*Figure (\d+)\.',text)]==list(range(1,20))
        assets=Path('assets')
        for number in range(1,13):
         settings=assets/f's{number:02}.json'
         spec=json.loads(settings.read_text()); assert 'include' not in spec or (assets/spec['include']).is_file()
         for extension in ('.svg','.html'): assert str(settings.with_suffix(extension)) in links
        for svg in assets.glob('*.svg'):
         assert str(svg) in links
         root=xml.parse(svg).getroot();assert root.get('viewBox')
         if not svg.stem[1:].isdigit(): assert root.find('{*}desc') is not None and root.find('{*}title') is not None
        bib=Path('references.bib').read_text(); keys=re.findall(r'@\w+\{(.*),',bib); assert len(set(keys))==5 and bib.count('{')==bib.count('}')
        print(len(links),'links; 19 figures; BibTeX keys:',keys)
        PY
        python3 -B assets/analysis.py | tail -4; rg -n '^## Appendix D|^From the repository root' readme.md; git status --short --ignored . | head
    ?? notes/indicators/john-ehlers/universal-oscillator/
    58
    58
    Rendered expressions 93
    53 links; 19 figures; BibTeX keys: ['ehlers2013cycle', 'ehlers2014quotient', 'ehlers2015whiter', 'ehlers2022inversefisher', 'traderstips2015january']
    s12 B=10 error=0  mixture components: 0.8665068784325437 0.22010898188279304
    s12 B=20 error=0  mixture components: 0.593340207270598 0.5227784973571928
    s12 B=50 error=0  mixture components: 0.1870491160451767 0.9377457770607902
    Verified periods: 125
    349:## Appendix D: Implementation and reproduction
    357:From the repository root, with Go, Node.js, Python 3 and a Node-resolvable Playwright installation with Chromium:
    ?? ./
    ✓ • 1.60s

## Reasoning

I'm realizing I need to address potentially incorrect citations related to specific pages. I'll look into the web tool to see if it produced any errors and check the direct input as well.

## Activity

    Opened https://www.wiley.com/en-us/shop/general-finance-investments/cycle-analytics-for-traders-advanced-technical-trading-concepts-downloadable-software-p-9781118728611

## Activity

    Searched the web for site:store.traders.com "Whiter Is Brighter" 2015 John Ehlers

## Activity

    Searched for '33:1 (' in https://store.traders.com/ind.html

## Activity

    Searched the web for site:store.traders.com "An Elegant Oscillator" Ehlers 2022 40:2

## Reasoning

I’m checking the publisher index for verification of Elegant, ensuring non-linked references are preferred. I also need to address some issues raised in yesterday's discussion about RMS ambiguity and dead code.

## Activity

    Searched for 'An Elegant Oscillator' in https://store.traders.com/ind.html

## Activity

    Searched for 'Fisher Transform Redux' in https://store.traders.com/ind.html

## Assistant

I’ll add a reproducible check for the printed versus full-precision coefficients.

## Activity

    $ cd notes/indicators/john-ehlers/universal-oscillator; apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: assets/analysis.py
        @@
         import json
         import math
        +import runpy
        @@
         def crossings(values):
             return [index for index in range(1, len(values)) if values[index] * values[index - 1] < 0]
        
        
        +def fixtures():
        +    reference = runpy.run_path(str(ROOT / '../../../../../py/indicators/john_ehlers/universal_oscillator/test_testdata.py'))
        +    prices = reference['INPUT_CLOSE']
        +    for edge in (2, 4, 5, 10, 20, 20.5, 30, 50, 100, 150, 200, 252):
        +        expected = reference['EXPECTED_BE' + str(edge).replace('.', '_')]
        +        actual = stages(prices, edge)[-1]
        +        assert len(expected) == len(actual) == 252
        +        assert all(math.isnan(wanted) == (value is None) for wanted, value in zip(expected, actual))
        +        assert max(abs(left - right) for left, right in zip(expected[3:], actual[3:])) < 1e-13
        +    precise = stages(prices, 20)[-1]
        +    printed = stages(prices, 20, printed=True)[-1]
        +    print('B=20 maximum change with printed coefficients:',
        +          max(abs(left - right) for left, right in zip(precise[3:], printed[3:])))
        +
        +
         def market(rows, series, prices, values, number):
        @@
         if __name__ == '__main__':
        +    fixtures()
             for number in range(1, 13):
        *** End Patch
        PATCH
        python3 -B assets/analysis.py | sed -n '1p;$p'; rg 'EXPECTED_BE' ../../../../py/indicators/john_ehlers/universal_oscillator/test_testdata.py | head -13
    Success. Updated the following files:
    M assets/analysis.py
    B=20 maximum change with printed coefficients: 0.00023804104599756126
    Verified periods: 125
    EXPECTED_BE2 = [
    EXPECTED_BE4 = [
    EXPECTED_BE5 = [
    EXPECTED_BE10 = [
    EXPECTED_BE20 = [
    EXPECTED_BE20_5 = [
    EXPECTED_BE30 = [
    EXPECTED_BE50 = [
    EXPECTED_BE100 = [
    EXPECTED_BE150 = [
    EXPECTED_BE200 = [
    EXPECTED_BE252 = [
    ✓ • 1.36s

## Activity

    Searched the web for site:store.traders.com "The Quotient Transform" "Ehlers"

## Activity

    Opened https://store.traders.com/stcov331whis.html

## Activity

    Searched the web for "Whiter Is Brighter" January 2015 "Ehlers" traders.com 33:1

## Activity

    Opened https://technical.traders.com/traderstips/articles/whiter-is-brighter-0000006598/

## Activity

    Searched the web for "An Elegant Oscillator" "Inverse Fisher Transform Redux" traders.com 2022 20-23

## Assistant

The printed constants changed the default output by up to 0.000238. I’ll document that and finish the bibliography.

## Activity

    $ cd notes/indicators/john-ehlers/universal-oscillator; apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: references.bib
        @@
        -  isbn = {9781118728611},
        -  url = {https://www.wiley.com/en-us/shop/general-finance-investments/cycle-analytics-for-traders-advanced-technical-trading-concepts-downloadable-software-p-9781118728611},
        +  isbn = {9781118728604},
        +  url = {https://www.wiley.com/en-us/cycle-analytics-for-traders-advanced-technical-trading-concepts-downloadable-software-p-9781118728604},
        @@
           pages = {54--60},
        -  note = {January code collection: {TradeStation}, {eSignal} and {MetaStock} listings for {Whiter Is Brighter}}
        +  url = {https://technical.traders.com/traderstips/articles/whiter-is-brighter-0000006598/},
        +  urldate = {2026-12-31},
        +  note = {The supplied January code collection includes a {MetaStock} listing in addition to the {TradeStation} and {eSignal} examples indexed online}
        *** Update File: readme.md
        @@
        -Let $P_t$ denote the peak reference, $d=0.991$ its decay factor and $U_t$ the Universal Oscillator. Set $U_0=0$. Decay yesterday’s reference **before** comparing it with the current magnitude:
        +Let $P_t$ denote the peak reference, $d=0.991$ its decay factor and $U_t$ the Universal Oscillator. Set $U_0=0$. Decay the previous reference **before** comparing it with the current magnitude:
        @@
        -The fundamental is the sinusoidal component at the input frequency. The table compares its amplitude in $F$ (points per observation) with its amplitude in $U$ (dimensionless). Positive phase indicates a lead relative to the price cosine. Residual is the root mean square of everything left after subtracting the fitted fundamental, as a percentage of its own root mean square. Occupancy counts observations at or beyond ±0.95 as a percentage of the measured interval.
        +The fundamental is the sinusoidal component at the input frequency. The table compares its amplitude in $F$ (points per observation) with its amplitude in $U$ (dimensionless). Positive phase indicates a lead relative to the price cosine. The residual percentage is the root mean square of the fitting error divided by the root mean square of the fitted fundamental, multiplied by 100. Occupancy counts observations at or beyond ±0.95 as a percentage of the measured interval.
        @@
        -Ehlers, J. F. (2013). *[Cycle analytics for traders: Advanced technical trading concepts](https://www.wiley.com/en-us/shop/general-finance-investments/cycle-analytics-for-traders-advanced-technical-trading-concepts-downloadable-software-p-9781118728611)*. John Wiley & Sons.
        +Ehlers, J. F. (2013). *[Cycle analytics for traders: Advanced technical trading concepts](https://www.wiley.com/en-us/cycle-analytics-for-traders-advanced-technical-trading-concepts-downloadable-software-p-9781118728604)*. John Wiley & Sons.
        @@
        -Technical Analysis, Inc. (2015, January). Traders’ tips. *Technical Analysis of Stocks & Commodities, 33*(1), 54–60.
        +Technical Analysis, Inc. (2015, January). [Traders’ tips](https://technical.traders.com/traderstips/articles/whiter-is-brighter-0000006598/). *Technical Analysis of Stocks & Commodities, 33*(1), 54–60.
        @@
        -The TradeStation listing checks for a positive period, whereas the library requires at least 2. The January eSignal listing uses a one-sample lag and passes a degree-valued argument to a radian cosine. The MetaStock listing compares against the previous peak before decay. Those choices change the calculation (Technical Analysis, Inc., 2015, respective vendor sections). For example, comparing 0.995 to an undecayed peak of 1 and then dividing by 0.991 would exceed the intended bound.
        +On the [252 reference closes](../../../../py/indicators/john_ehlers/universal_oscillator/test_testdata.py), using the printed constants instead changes the default output by as much as 0.00023804. The reconstruction checks all twelve reference settings from 2 through 252, including 20.5, with an absolute tolerance of $10^{-13}$ and identical missing positions.
        +
        +The TradeStation listing checks for a positive period, whereas the library requires at least 2. The January eSignal listing uses a one-sample lag and passes a degree-valued argument to a radian cosine (Technical Analysis, Inc., 2015, TradeStation and eSignal sections). The MetaStock listing in the supplied January code collection compares against the previous peak before decay. Comparing 0.995 to an undecayed peak of 1 and then dividing by 0.991 would exceed the intended bound.
        *** End Patch
        PATCH
        node - <<'JS'
        const katex = require('/tmp/unosc-review/node_modules/katex');
        const fs = require('fs');
        const text = fs.readFileSync('readme.md','utf8');
        const matches = [...text.split('```sh')[0].matchAll(/(\${1,2})([^$]*?)\1/g)];
        for (const [,mode,equation] of matches) katex.renderToString(equation, {displayMode: mode === '$$',strict:'error',throwOnError:true});
        const bib = fs.readFileSync('references.bib','utf8');
        for (const [,link] of text.matchAll(/\]\(([^)]+)\)/g)) {if(link.startsWith('https:')?!bib.includes(link):!link.startsWith('#')&&!fs.existsSync(link))throw Error(link)}
        console.log('Links and math passed',matches.length);
        JS
        python3 -B assets/analysis.py | tail -1; git status --short; git diff --check; rg -n 'From the repository root' readme.md
    Success. Updated the following files:
    M references.bib
    M readme.md
    Links and math passed 94
    Verified periods: 125
    ?? ./
    359:From the repository root, with Go, Node.js, Python 3 and a Node-resolvable Playwright installation with Chromium:
    ✓ • 1.48s

## Reasoning

I'm verifying the consistency of the web references returned. I want to avoid creating invalid URLs and ensure I use established DOIs and verified titles from trusted sources.

## Activity

    Opened https://store.traders.com/stcov331whis.html

## Activity

    Searched the web for site:store.traders.com "Whiter Is Brighter" 2015 Ehlers

## Activity

    Searched for '33:1 (' in https://store.traders.com/ind.html

## Activity

    Searched the web for site:store.traders.com "Inverse Fisher Transform Redux" 2022 Ehlers

## Assistant

Implemented the **Universal Oscillator (UNOSC)** entry as approved.

- **Article:** `notes/indicators/john-ehlers/universal-oscillator/readme.md`
- **Bibliography:** `notes/indicators/john-ehlers/universal-oscillator/references.bib`
- **Illustrations:** 12 interactive HTML studies with matching SVGs and 7 original explanatory diagrams.
- **Reproducibility:** Input generators, chart settings, analysis scripts and regeneration instructions.

**Validation passed:** All five language implementations passed their targeted tests. All 12 reference cases agreed across languages within `4.45e-16`. The 125-period frequency experiment, chart data, mathematical rendering and local links were also checked.

Publication covers were omitted because reuse permissions could not be established. The existing Elegant Oscillator entry and library implementations remain unchanged.
