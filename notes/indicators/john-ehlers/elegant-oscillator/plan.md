# Codex conversation

## User

Read `notes/indicators/shared/skills/indicator-description/SKILL.md` and plan entriy on the following Ehlers' indicator:
Elegant Oscillator using `readme/indicators/john-ehlers/elegant-oscillator/description.md`, write output to `notes/indicators/john-ehlers/elegant-oscillator/`.

## Assistant

I’ll read the skill and check the existing indicator notes.

## Activity

    $ cat readme/indicators/john-ehlers/elegant-oscillator/description.md; ls notes/indicators; ls notes/indicators/john-ehlers; rg -in 'elegant oscillator|elegant-oscillator' notes/indicators -g '*plan*'
    # Elegant Oscillator — research prototype master reference
    
    This is a standalone mathematical specification and standard-library Python
    streaming master of John F. Ehlers' **“Inverse Fisher Transform Redux: An
    Elegant Oscillator,” February 2022**. The article and matching TradeStation
    Traders' Tips code are the algorithmic authorities. Five copied test-data
    files support conversion into Python, Go, TypeScript, Rust and Zig.
    
    `ElegantOscillator(band_edge=20).update(close)` returns the SuperSmoother
    output as one float. The two-bar difference and 50-bar RMS window are fixed.
    The first **51 scalar outputs are NaN** under the fresh-stream contract below.
    `state` exposes the derivative, RMS, normalized derivative, inverse Fisher
    value and internal smoother output. The constant zero reference plot is not
    another calculated output.
    
    The source equations use rounded coefficient constants. Following the user's
    established preference, this master defaults to full-precision `math.pi` and
    `math.sqrt(2.0)`; `coefficient_mode="article"` retains the printed constants.
    The fixtures use full precision. All 12 BandEdge values listed below were
    confirmed by the user on **2026-10-16**, and their expected arrays are populated
    in all five language files.
    
    ## Source scope
    
    The supplied input contains the full article `content.md`, `tips/tips.md`, and
    several separate platform implementations. No Mesa subfolder or book chapter
    is supplied. All mathematical steps from the article's three code listings
    are included here: Fisher transform, the Elegant Oscillator, and the auxiliary
    hard/soft limiter comparison. Derived DSP explanations are identified as such.
    The article's five further-reading sources are listed and given BibTeX, but
    their unavailable chapters are not claimed as consulted mathematical sources.
    
    The Python class implements the article's **Elegant Oscillator**, rather than
    the separate comparison study or any trading strategy. Article and
    TradeStation calculations agree. Platform differences are described below so
    that a converter does not accidentally combine incompatible variants.
    
    ## Basic construction and physical interpretation
    
    Ehlers describes three steps:
    
    1. Differentiate price to whiten its spectrum and remove its constant level.
    2. Limit the derivative's amplitude to reduce volatility's influence on timing.
    3. Smooth the limited derivative with a SuperSmoother, described as integration.
    
    The two-bar difference is a discrete derivative. A useful physical analogy is
    velocity obtained from position: changes in position matter, while the
    absolute coordinate origin disappears. Here the price difference emphasizes
    changes rather than the price level. Its RMS measures recent signal energy.
    Dividing by RMS makes the signal dimensionless, analogous to expressing a
    measurement relative to its usual fluctuation size.
    
    The inverse Fisher transform acts like a smoothly saturating amplifier. Small
    inputs pass approximately unchanged; larger inputs approach a finite limit
    without the sharp corners of a hard clipper. Sharp corners introduce stronger
    high-frequency harmonics. Soft limiting is still nonlinear and generates
    harmonics; it does not eliminate them entirely.
    
    The SuperSmoother is a second-order lowpass that attenuates fast components of
    the limited waveform. The article's “integration” is an engineering analogy
    for smoothing. This is a stable lowpass with finite DC gain, not a cumulative
    sum or an exact $1/(j\omega)$ integrator. Differentiating and then smoothing
    does not exactly recover the original price; amplitude normalization and soft
    limiting have deliberately changed it.
    
    The intended use is swing timing and reversion to the mean. The article's
    example finds peaks and valleys close to those of price, but this is not a
    guarantee of zero lag for all frequencies or future bars. A peak detector that
    requires a subsequent decline confirms the peak only after that decline.
    No buy/sell thresholds or trading rules belong to this scalar implementation.
    
    ## Fisher transform: complete article mathematics
    
    For an oscillator value $w$ strictly within $(-1,1)$, the Fisher transform is
    
    $$
    F(w)=\frac12\ln\left(\frac{1+w}{1-w}\right)=\operatorname{atanh}(w).
    $$
    
    The article's code clips its input before transforming it:
    
    $$
    \widetilde{w}=\min(0.999,\max(-0.999,w)),\qquad
    F=\frac12\ln\left(\frac{1+\widetilde{w}}{1-\widetilde{w}}\right).
    $$
    
    At $w=1$, the denominator vanishes; at $w=-1$, the logarithm tends to negative
    infinity. Clipping prevents these singularities. The article describes
    $\pm0.999$ and $\pm0.9999$ as yielding approximately three and four standard
    deviations. The exact formula instead gives
    
    $$
    \operatorname{atanh}(0.999)=3.800201167\ldots,\qquad
    \operatorname{atanh}(0.9999)=4.951718776\ldots.
    $$
    
    The phrase “standard deviations” is a modeling interpretation, not a
    distributional identity of this transform. A deterministic monotone transform
    does not make every input distribution Gaussian. The interpretation depends
    on the original signal and its calibration. This Fisher stage is background
    from the article; the Elegant Oscillator applies its **inverse** directly to
    the normalized derivative and does not apply a preceding Fisher transform.
    
    ### Inverse Fisher transform and soft limiting
    
    Solving the Fisher equation for $w$ gives
    
    $$
    e^{2F}=\frac{1+w}{1-w},\qquad
    w=\frac{e^{2F}-1}{e^{2F}+1}=\tanh F.
    $$
    
    For normalized derivative $n_t$, the oscillator therefore computes
    
    $$
    f_t=\frac{\exp(2n_t)-1}{\exp(2n_t)+1}=\tanh(n_t).
    $$
    
    Useful derived properties are
    
    $$
    \begin{aligned}
    \tanh(-n)&=-\tanh(n),\\
    \frac{d}{dn}\tanh n&=1-\tanh^2n,\\
    \tanh n&=n-\frac{n^3}{3}+O(n^5),\\
    \lim_{n\to\pm\infty}\tanh n&=\pm1.
    \end{aligned}
    $$
    
    Thus it preserves the sign of nonzero finite inputs, is approximately linear
    near zero, and compresses large swings smoothly. The source uses the displayed
    exponential ratio, so the master also uses that expression rather than
    substituting `math.tanh`, which can differ in the last floating-point bits.
    
    ## Elegant Oscillator: full source calculation
    
    Let $x_t$ be the close at zero-based raw-bar index $t$. Histories use preceding
    raw bars; `Close[2]` means two closes ago. $P=BandEdge$ is the only configurable
    source input.
    
    ### Two-bar derivative
    
    $$
    d_t=x_t-x_{t-2}.
    $$
    
    There is no division by two. The first two actual closes cannot provide an
    actual two-bar difference in a fresh stream; they are not substituted with a
    zero price or a one-bar difference.
    
    As a derived transfer response, with $q=z^{-1}$,
    
    $$
    D(z)=1-q^2,\qquad
    D(e^{j\omega})=2j\sin\omega\,e^{-j\omega}.
    $$
    
    It has zeros at $\omega=0$ (DC) and $\omega=\pi$ (Nyquist). A one-bar difference
    has only the DC zero; the two-bar difference also rejects the fastest
    alternating-bar component. For small positive $\omega$, it behaves like
    $2j\omega$ with a one-bar phase-delay factor.
    
    If price's low-frequency spectral power approximately scales as
    $1/\omega^2$, the derivative's squared magnitude approximately cancels that
    scaling there. This is the article's whitening motivation. It is approximate
    and frequency dependent; $\sin\omega$ is not $\omega$ across the whole sampled
    band, and actual market spectra vary.
    
    ### Fixed 50-bar RMS and normalization
    
    The source resets the squared sum to zero and adds exactly 50 terms, newest
    first:
    
    $$
    S_t=\sum_{k=0}^{49}d_{t-k}d_{t-k},\qquad
    R_t=\begin{cases}\sqrt{S_t/50},&S_t\ne0,\\0,&S_t=0.\end{cases}
    $$
    
    Its next assignment is
    
    $$
    n_t=\frac{d_t}{R_t}.
    $$
    
    RMS uses a fixed divisor 50 and does not subtract a window mean. It equals
    population standard deviation only when that window's mean is zero. If
    $\overline{d}_t$ is the 50-bar mean, then
    
    $$
    R_t^2=\sigma_{d,t}^2+\overline{d}_t^2.
    $$
    
    The article assumes an oscillator has nominal zero mean. A persistent linear
    price trend has a constant nonzero difference, however; differentiation
    removes the price level, not every trending contribution. The normalized
    derivative can retain a directional bias.
    
    The article and TradeStation leave the all-zero window's division $0/0$
    undefined. For a usable reference, this master specifies
    
    $$
    n_t=0\quad\text{when }R_t=0,
    $$
    
    which yields $f_t=0$. eSignal's supplied `Calc_NDeriv` uses this neutral-zero
    branch. It is an explicit extension for a case where the primary listing has
    no finite numeric result. No epsilon, RMS floor or retained previous RMS is
    used. After a previous nonzero window becomes completely zero, RMS becomes
    zero again and the existing SuperSmoother state decays with zero inputs.
    
    For nonzero $R_t$, the current derivative is included in the same window, so
    in exact arithmetic
    
    $$
    |n_t|=\frac{|d_t|}{\sqrt{S_t/50}}\le\sqrt{50}\approx7.0711.
    $$
    
    Consequently $|2n_t|\le14.1422$, and the displayed exponential ratio does not
    overflow on ordinary finite, representable squared sums. This avoids the
    need for an unrelated arbitrary limiter on $n_t$.
    
    ### SuperSmoother coefficients
    
    The complete printed coefficients are
    
    $$
    \begin{aligned}
    a_1&=\exp\left(-\frac{1.414\cdot3.14159}{P}\right),\\
    b_1&=2a_1\cos_{\mathrm{degrees}}\left(\frac{1.414\cdot180}{P}\right),\\
    c_2&=b_1,\\
    c_3&=-a_1a_1,\\
    c_1&=1-c_2-c_3.
    \end{aligned}
    $$
    
    The article uses degree-based `Cosine`. The full-precision master substitutes
    
    $$
    \theta=\frac{\sqrt2\pi}{P},\qquad
    a_1=e^{-\theta},\qquad b_1=2a_1\cos\theta,
    $$
    
    and retains the remaining equations. In `"article"` mode the exponential uses
    both rounded constants, while the degree angle is converted to radians with
    full pi. Using rounded pi for that conversion would implement a different
    cosine. Coefficients remain fixed for an instance.
    
    ### SuperSmoother recurrence and output
    
    The complete source recurrence is
    
    $$
    y_t=\frac{c_1(f_t+f_{t-1})}{2}+c_2y_{t-1}+c_3y_{t-2},
    $$
    
    followed by the source override
    
    $$
    y_t=0\qquad\text{if }CurrentBar<3.
    $$
    
    With one-based `CurrentBar=t+1`, the override applies to raw indices 0 and 1.
    The master maintains zero limiter and smoother histories while full-window
    normalization is unavailable. When normalization first becomes available at
    index 51, the recurrence runs immediately with previous limiter and smoother
    states zero. It does not discard two further normalized observations or seed
    the smoother with the first limiter value.
    
    Preserve the source's operation order: first multiply $c_1$ by the sum of the
    two limiter values, then divide by two, then add the two recursive terms.
    $c_3$ is negative and is **added** as written. The 2022 formula has a different
    coefficient convention from listings that fold the divide by two into $A_0$.
    
    The derived transfer function is
    
    $$
    H_{SS}(z)=\frac{(c_1/2)(1+q)}{1-c_2q-c_3q^2}.
    $$
    
    It has DC gain one and a Nyquist zero. In full precision its poles are
    $a_1e^{\pm j\theta}$ with radius $a_1<1$ for finite positive $P$ in exact
    arithmetic. Increasing $P$ generally smooths more and slows transient decay.
    The impulse response need not be nonnegative, so the output $y_t$ can
    overshoot $[-1,1]$ even though the limiter input cannot. **Do not clamp the
    final oscillator.**
    
    For local small-signal analysis with RMS treated as approximately constant,
    the combined linear response is proportional to
    
    $$
    (1-q^2)H_{SS}(z).
    $$
    
    This helps explain timing behavior, but the complete RMS/limiter oscillator
    is nonlinear and time varying. A single transfer function does not describe
    every input sequence.
    
    ## Auxiliary hard and soft limiter comparison
    
    The article also defines a comparison study using the same derivative, RMS,
    normalized derivative and inverse Fisher calculation, followed by a six-tap
    FIR rather than SuperSmoother:
    
    $$
    Integ_t=\frac{f_t+2f_{t-1}+3f_{t-2}+3f_{t-3}+2f_{t-4}+f_{t-5}}{12}.
    $$
    
    Its separate hard-limiter path is
    
    $$
    \begin{aligned}
    Clip_t&=\min(1,\max(-1,d_t)),\\
    IntegClip_t&=\frac{Clip_t+2Clip_{t-1}+3Clip_{t-2}+3Clip_{t-3}
                         +2Clip_{t-4}+Clip_{t-5}}{12}.
    \end{aligned}
    $$
    
    The source clips **raw Deriv**, not normalized `NDeriv`. The two paths
    therefore have different input scaling as well as different limiter shapes;
    the illustrated comparison is not a controlled experiment holding their
    normalization identical. The raw clipping threshold of one is in price units.
    These equations are reproduced as theoretical background and do not add
    outputs or parameters to the requested Elegant Oscillator class.
    
    The comparison FIR's derived transfer function is
    
    $$
    H_{FIR}(z)=\frac{1+2q+3q^2+3q^3+2q^4+q^5}{12}
    =\frac{(1+q+q^2)(1+q+q^2+q^3)}{12}.
    $$
    
    It is a cascade of three- and four-bar SMAs, has symmetric weights, unit DC
    gain and a 2.5-bar group delay. The factors give zeros at the two-, three- and
    four-bar cycle frequencies discussed in the article. Its nonnegative weights
    keep its output bounded when its input is bounded, unlike a general recursive
    SuperSmoother response.
    
    ## Parameters and streaming API
    
    | Setting | Default | Valid range | Meaning |
    | --- | --- | --- | --- |
    | `band_edge` / BE | 20 | Finite real $\ge1$; booleans rejected | Critical period for the SuperSmoother in bars. |
    | `coefficient_mode` | `"full_precision"` | `"full_precision"` or `"article"` | Full mathematical constants or the printed coefficient constants. |
    | Derivative lag | 2 | Fixed | Two-bar close difference. |
    | RMS length | 50 | Fixed | Number of actual derivative observations in normalization. |
    
    The article gives only BandEdge and default 20; it does not prescribe a lower
    bound. This API uses the minimum 1 supported by the eSignal and NinjaTrader
    parameter declarations. TradingView uses a minimum 2 and separately exposes
    an RMS length. The master keeps RMS fixed at 50 to reproduce the article's
    parameterization. Fractional BandEdge is supported, corroborated by the Pine
    float input. BandEdge is not a history-window size or the warmup count.
    
    Periods near one or two are numerical boundary cases, rather than evidence
    of measurable market cycles below Nyquist. Extremely large periods can lose
    coefficient resolution in binary64 or have settling times far beyond the
    record. Inputs and intermediate arithmetic must remain finite and usable in
    binary64; squared differences must not overflow, and underflow can erase tiny
    signal energy. The master rejects NaN and infinity closes before state changes
    and detects nonfinite squared sums/smoother results. After an intermediate
    arithmetic failure, reset the instance before using it again.
    
    `update(close)` consumes one finite chronological close and returns one float.
    It does not skip missing bars, resample time or revise previous outputs.
    `reset()` clears all price, RMS and recursive history. Parameters are readable
    properties and fixed for each instance. `is_primed` reflects a complete RMS
    window even if that window is all zero; it does not promise a settled filter.
    `warmup_bars` is 51.
    
    `state` is an `ElegantState` named tuple with fields `derivative`, `rms`,
    `normalized_derivative`, `inverse_fisher`, `super_smoother`. During warmup,
    unavailable derivative/RMS values appear as NaN there; the internal normalized
    signal, limiter and smoother are zero.
    
    For an affine price change $x'_t=ax_t+b$ with nonzero constant $a$, derivatives
    scale by $a$ and RMS by $|a|$. In exact arithmetic the oscillator is unchanged
    for positive $a$, and changes sign for negative $a$. Constant price offsets
    cancel in the two-bar difference. Finite-precision subtraction and nonlinear
    rounding can cause small deviations. The auxiliary raw hard limiter does not
    share that scale invariance.
    
    ### Fresh-stream startup and priming
    
    | Raw index | Available history and calculation | Returned scalar |
    | --- | --- | --- |
    | 0–1 | Fewer than three actual closes; no actual two-bar derivative is inserted. Internal limiter and smoother remain zero. | NaN |
    | 2–50 | Actual derivatives accumulate, but fewer than 50 exist. No partial normalization is used. | NaN |
    | 51 | Derivatives at indices 2–51 provide the first full 50-observation window. Compute RMS, inverse Fisher and the recurrence immediately. | First finite output |
    | 52 onward | Replace the oldest squared derivative, re-sum newest first, and continue the recurrence. | Finite output |
    
    The first full-window index is $2+(50-1)=51$: 51 leading NaNs and 201 finite
    values per 252-element reference array. On that first available bar,
    
    $$
    y_{51}=c_1f_{51}/2.
    $$
    
    Missing closes are not zero-padded, and first-bar one-bar differences are not
    substituted. Warmup NaNs are an output mask, never recursive history values.
    This supplies a reproducible fresh-stream convention where the article
    assumes chart history. Exact preloaded TradeStation chart startup depends on
    its prior closes and MaxBarsBack settings. With equivalent histories and
    coefficients, the listed recurrence is the reference; first visible chart
    bars need not match a fresh run with no history.
    
    ## Algorithmic calculation flow
    
    ```mermaid
    flowchart TD
        A[Receive one finite close] --> B{Two earlier actual closes exist?}
        B -- No --> C[Internal normalized derivative and IFish = 0]
        B -- Yes --> D[Derivative = close - close two bars ago]
        D --> E[Insert squared derivative in 50-observation ring]
        E --> F{Full 50-derivative window?}
        F -- No --> C
        F -- Yes --> G[Sum squared derivatives newest to oldest and divide by 50]
        G --> H[RMS = square root of mean square]
        H --> I{RMS nonzero?}
        I -- Yes --> J[NDeriv = Derivative / RMS]
        I -- No --> K[NDeriv = 0: explicit neutral flat-data extension]
        J --> L[IFish = exponential inverse Fisher ratio]
        K --> L
        L --> M[SuperSmoother recurrence with prior IFish and two prior SS values]
        C --> M
        M --> N[Force SS = 0 on first two raw bars]
        N --> O[Commit close histories, IFish, SS and diagnostic state]
        O --> P{RMS ring full?}
        P -- Yes --> Q[Return SS without final clipping]
        P -- No --> R[Return NaN availability mask]
    ```
    
    Storage is bounded: two previous closes, 50 derivative squares, one previous
    inverse Fisher value and two previous smoother values. Each fully active
    update performs an ordinary 50-term sum plus constant filter work. Keep that
    summation order when porting. An incremental rolling sum, compensated sum or
    vectorized reduction can change the reference's floating-point values.
    
    ## Confirmed reference cases
    
    All cases use fixed RMS length 50, derivative lag 2, full-precision coefficients
    and the supplied 252 closes. Only the source parameter BandEdge varies. The
    “What it tests” wording is the exact comment before every language array.
    
    | BandEdge | Array suffix | What it tests |
    | ---: | --- | --- |
    | 1 | BE1 | Minimum supported BandEdge. |
    | 2 | BE2 | TradingView minimum BandEdge. |
    | 3 | BE3 | Very short smoothing period. |
    | 5 | BE5 | Short-cycle response. |
    | 8 | BE8 | Fast swing response. |
    | 10 | BE10 | Half-default smoothing period. |
    | 15 | BE15 | Intermediate smoothing period. |
    | 20 | BE20 | Article and TradeStation default. |
    | 20.5 | BE20_5 | Fractional BandEdge without truncation. |
    | 30 | BE30 | Slower swing response. |
    | 50 | BE50 | BandEdge equals the fixed RMS length. |
    | 252 | BE252 | BandEdge equals the input record length. |
    
    These yield 12 expected arrays, each of length 252, or 3,024 outputs per
    language. The four copied input arrays (Close, High, Low, Open) remain intact;
    the class uses only Close. Including inputs, each file has 16 arrays and 4,032
    values. The generator adds or replaces only its marked output section, along
    with required Go/Zig package and import declarations.
    
    | Language/file | Default expected identifier | NaN literal |
    | --- | --- | --- |
    | Python `test_testdata.py` | `EXPECTED_BE20` | `math.nan` |
    | Go `testdata_test.go` | `expectedBE20` | `math.NaN()` |
    | TypeScript `testdata.ts` | `expectedBE20` | `NaN` |
    | Rust `testdata.rs` | `expected_be20()` | `f64::NAN` |
    | Zig `testdata.zig` | `expectedBE20()` | `nan` |
    
    Fractional tokens replace a decimal point with an underscore: `EXPECTED_BE20_5`.
    The generated Go package will be `elegantoscillator`, with `math` imported.
    TypeScript uses exported `number[]` constants; Rust functions return `Vec<f64>`;
    Zig functions return `[252]f64`, with `math` and `nan` declarations at the top.
    
    The generator calculates in binary64 without rounding recursive state, emits
    15 **significant digits** using `.15g`, reopens and verifies the Python expected
    arrays, and translates those verified values to all four other languages.
    This is not a request to round to 15 places after the decimal point. A useful
    port comparison tolerance is $5\times10^{-13}$ absolute and relative; handle
    NaNs separately. Text literal translation can be checked bitwise, whereas
    math-library calls need not produce identical last bits across platforms.
    
    The default first available outputs from the master, indices 51–55,
    are
    
    ```text
    -0.0200440670989905
    -0.0874787193077296
    -0.196826335179938
    -0.306653208751874
    -0.356360330069096
    ```
    
    ## Usage and generation
    
    From this folder, run the demonstration and tests:
    
    ```sh
    python3 elegant-oscillator.py
    python3 -m unittest -v test_elegant_oscillator.py
    ```
    
    The `__main__` block embeds the exact 252 `INPUT_CLOSE` values from the copied
    Python input fixture and streams them through a default instance. Regenerate
    all 12 confirmed cases in the five fixture files with
    
    ```sh
    python3 elegant-oscillator.py --generate-reference-data
    ```
    
    The generator checks that the embedded closes equal the copied Python inputs.
    Expected arrays are appended within a marked section; reruns replace only
    that section and preserve inputs, avoiding duplicate arrays.
    
    The requested filename contains a hyphen, so load it by path when embedding:
    
    ```python
    import importlib.util
    import math
    from pathlib import Path
    
    spec = importlib.util.spec_from_file_location(
        "elegant_master", Path("elegant-oscillator.py"))
    master = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(master)
    
    oscillator = master.ElegantOscillator(band_edge=20)
    for close in closes:  # Finite closes, oldest to newest.
        output = oscillator.update(close)
        if not math.isnan(output):
            print(output)
    ```
    
    ## Supplied platform differences
    
    | Source | Observed difference or scope |
    | --- | --- |
    | Article / TradeStation | Identical core formulas and fixed RMS=50. Rounded coefficient constants; all-zero RMS division undefined. Fresh-stream full-window masking and neutral-zero normalization are documented master conventions. |
    | TradingView Pine v5 | Full pi and sqrt(2) coefficients support the master precision choice. Exposes RMS length and fractional BandEdge with minimum 2. Missing close delays use current/previous closes; unavailable RMS and recursive values use `nz` fallbacks, producing different startup. |
    | eSignal EFS | Full pi/sqrt(2) coefficients and an explicit zero-normalization branch corroborate those choices. Returns SS plus auxiliary FIR soft/hard comparison outputs, uses platform series/null history, and gates execution by its bar count. |
    | NinjaTrader | Partially sums derivative history during startup but divides by 50. Crucially, its cosine is `1.414*(Math.PI/2)/BandEdge`, half the angle in the article. It is not an interchangeable oracle for the article filter. |
    | MetaStock | Sets normalized derivative to **1** when RMS is zero, giving a positive inverse Fisher signal instead of the master's neutral zero. Recursion uses `PREV` semantics. |
    | TradersStudio | Implements the same nominal formulas with platform BarArray/TStation helpers and first-bar state initialization. Its listing omits the article's explicit `CurrentBar<3` output override. |
    | Zorro | Delegates smoothing and inverse Fisher to `Smooth` and `FisherInv`. Its EO function exposes the RMS length but hardcodes smoothing 20 and takes platform closes even though a Data argument is passed. Includes separate hard-clip FIR and strategy demonstrations. |
    | Wealth-Lab | Calls the built-in ElegantOscillator; supplied C# is a strategy using Bollinger bands and a loss rule, not an exposed core implementation. |
    | Excel, thinkorswim, NeuroShell | Tips discuss demonstrations/platform use. They do not override the matching article/TradeStation equations chosen here. The spreadsheet is supplied but is not used as the numeric oracle. |
    
    Changing startup padding, zero-RMS behavior or the cosine angle changes state
    and can affect later values. This master preserves the primary recurrence and
    documents its two required boundary conventions instead of silently combining
    platform variants.
    
    ## Verification record — 2026-10-16
    
    All **11 Python tests pass, with no skips**. They independently extract the actual
    EasyLanguage assignments and compare all 12 confirmed periods in both precision
    modes against a batch oracle using the documented startup. Additional checks
    cover exact warmup and first recurrence, normalization bounds and tanh
    equivalence, full flat windows and decay after nonzero history, price-offset
    and scale/sign behavior, causal prefixes, reset reproducibility, rejection of
    nonfinite inputs, fractional periods, impulse/transfer response, copied input
    preservation and exact embedded closes.
    
    All 12 expected arrays in Python and the four translations are checked for
    names, 252-element length, exact 51-NaN prefixes, two comment lines and
    agreement with the independent source-expression oracle. Regenerating twice
    in a temporary directory produces byte-for-byte identical fixture files;
    copied input values and the original Python/TypeScript/Rust input text are
    preserved.
    
    Temporary native validators compile or load the Go, Rust, Zig and TypeScript
    fixtures and verify **all 16 arrays / 4,032 values per language**, including all
    four input arrays, against the Python fixture. Finite literals match binary64
    bit patterns exactly and NaNs pass each language's NaN predicate. These checks
    validate the cross-language data, rather than implementations of the indicator
    in those four languages.
    
    ## References
    
    1. John F. Ehlers, “Inverse Fisher Transform Redux: An Elegant Oscillator,”
       *Technical Analysis of Stocks & Commodities*, 40(2), February 2022,
       pp. 19–23. [Publisher article](https://technical.traders.com/archive/article.asp?file=%5CV40%5CC02%5C372EHLE.pdf).
       Supplied full text: `../../tasc/2022-02-inverse-fisher-transform-redux/content.md`.
    2. *Traders' Tips, February 2022*, [publisher page](https://www.traders.com/Documentation/FEEDbk_docs/2022/02/TradersTips.html).
       Supplied `tips/tips.md` and platform listings; TradeStation contribution
       credited to John Robinson. Primary code: `tips/code/ElegantOscillator.els`.
    3. PineCoders, Pine v5 contribution: `tips/code/ElegantOscillator.pine`.
    4. Intercontinental Exchange/eSignal, EFS contribution:
       `tips/code/ElegantOscillator.efs`.
    5. Chris Lauber/NinjaTrader, contribution:
       `tips/ninja-trader/EllegantOscillator.cs` (spelling as supplied).
    6. William Golson/MetaStock; Richard Denning/TradersStudio; Petra
       Volkova/Zorro; Gene Geren/Wealth-Lab; Ron McAllister/Excel, other platform
       contributors in the same Tips page and supplied code files.
    
    Paths beginning `tips/` are relative to
    `../../tasc/2022-02-inverse-fisher-transform-redux/`.
    
    The article's further reading, included for provenance rather than as supplied
    chapter content, is:
    
    7. Ehlers, “Using the Fisher Transform,” *S&C*, volume 20, October 2002.
    8. Ehlers, “The Inverse Fisher Transform,” *S&C*, volume 22, May 2004.
    9. Ehlers, *Cybernetic Analysis for Stocks and Futures*, Wiley, 2004.
    10. Ehlers, *Cycle Analytics for Traders*, Wiley, 2013.
    11. Ehlers, “A Technical Description of Market Data for Traders,” *S&C*,
        volume 39, May 2021.
    
    ```bibtex
    @article{ehlers2022inversefisher,
      author = {Ehlers, John F.},
      title = {Inverse Fisher Transform Redux: An Elegant Oscillator},
      journal = {Technical Analysis of Stocks \& Commodities},
      volume = {40},
      number = {2},
      pages = {19--23},
      year = {2022},
      month = feb,
      url = {https://technical.traders.com/archive/article.asp?file=%5CV40%5CC02%5C372EHLE.pdf}
    }
    
    @misc{tasc2022traderstips02,
      author = {{Technical Analysis of Stocks \& Commodities}},
      title = {Traders' Tips, February 2022},
      year = {2022},
      month = feb,
      url = {https://www.traders.com/Documentation/FEEDbk_docs/2022/02/TradersTips.html},
      note = {Supplied tips.md and platform code; consulted 2026-10-16}
    }
    
    @misc{robinson2022elegant,
      author = {Ehlers, John F. and Robinson, John},
      title = {Elegant Oscillator: TradeStation EasyLanguage Listing},
      year = {2022},
      month = feb,
      howpublished = {Traders' Tips, TradeStation contribution},
      url = {https://www.traders.com/Documentation/FEEDbk_docs/2022/02/TradersTips.html},
      note = {Local tips/code/ElegantOscillator.els; agrees with article}
    }
    
    @misc{pinecoders2022elegant,
      author = {{PineCoders}},
      title = {Elegant Oscillator: TradingView Pine Script v5},
      year = {2022},
      month = feb,
      howpublished = {Traders' Tips, TradingView contribution},
      url = {https://www.traders.com/Documentation/FEEDbk_docs/2022/02/TradersTips.html},
      note = {Local tips/code/ElegantOscillator.pine}
    }
    
    @misc{esignal2022elegant,
      author = {{Intercontinental Exchange, Inc.}},
      title = {Elegant Oscillator: eSignal Formula Script},
      year = {2022},
      howpublished = {Supplied EFS contribution accompanying Traders' Tips},
      url = {https://www.traders.com/Documentation/FEEDbk_docs/2022/02/TradersTips.html},
      note = {Local tips/code/ElegantOscillator.efs}
    }
    
    @misc{lauber2022elegant,
      author = {Lauber, Chris},
      title = {EllegantOscillator for NinjaTrader 8},
      year = {2022},
      month = feb,
      howpublished = {Traders' Tips, NinjaTrader contribution},
      url = {https://www.traders.com/Documentation/FEEDbk_docs/2022/02/TradersTips.html},
      note = {Local tips/ninja-trader/EllegantOscillator.cs; cosine-angle difference}
    }
    
    @misc{platforms2022elegant,
      author = {Golson, William and Denning, Richard and Volkova, Petra and
                Geren, Gene and McAllister, Ron},
      title = {Elegant Oscillator: Additional Platform Contributions},
      year = {2022},
      month = feb,
      howpublished = {Traders' Tips: MetaStock, TradersStudio, Zorro, Wealth-Lab, Excel},
      url = {https://www.traders.com/Documentation/FEEDbk_docs/2022/02/TradersTips.html},
      note = {Supplied code and discussion; implementation differences summarized}
    }
    
    @article{ehlers2002fisher,
      author = {Ehlers, John F.},
      title = {Using the Fisher Transform},
      journal = {Technical Analysis of Stocks \& Commodities},
      volume = {20},
      year = {2002},
      month = oct,
      note = {Further reading cited by the supplied 2022 article}
    }
    
    @article{ehlers2004inversefisher,
      author = {Ehlers, John F.},
      title = {The Inverse Fisher Transform},
      journal = {Technical Analysis of Stocks \& Commodities},
      volume = {22},
      year = {2004},
      month = may,
      note = {Further reading cited by the supplied 2022 article}
    }
    
    @book{ehlers2004cybernetic,
      author = {Ehlers, John F.},
      title = {Cybernetic Analysis for Stocks and Futures},
      publisher = {John Wiley \& Sons},
      year = {2004},
      note = {Further reading cited by the supplied 2022 article; chapters not supplied}
    }
    
    @book{ehlers2013cycle,
      author = {Ehlers, John F.},
      title = {Cycle Analytics for Traders},
      publisher = {John Wiley \& Sons},
      year = {2013},
      note = {Further reading cited by the supplied 2022 article; chapters not supplied}
    }
    
    @article{ehlers2021marketdata,
      author = {Ehlers, John F.},
      title = {A Technical Description of Market Data for Traders},
      journal = {Technical Analysis of Stocks \& Commodities},
      volume = {39},
      year = {2021},
      month = may,
      note = {Further reading cited by the supplied 2022 article}
    }
    ```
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
    ✗ (1) • 0ms

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/SKILL.md; ls -la notes/indicators/shared/skills/indicator-description; rg --files notes/indicators/john-ehlers/ultimate-oscillator | head -60; ls -la readme/indicators/john-ehlers/elegant-oscillator; rg --files --hidden notes readme -g AGENTS.md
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
    total 36
    drwxr-xr-x 7 dev dev 4096 Dec 30 20:53 .
    drwxr-xr-x 4 dev dev 4096 Dec 30 20:23 ..
    -rw-r--r-- 1 dev dev 4895 Dec 30 20:57 SKILL.md
    drwxr-xr-x 2 dev dev 4096 Dec 30 20:56 examples
    drwxr-xr-x 2 dev dev 4096 Dec 30 20:23 recipes
    drwxr-xr-x 2 dev dev 4096 Dec 30 20:56 references
    drwxr-xr-x 2 dev dev 4096 Dec 30 20:23 scripts
    drwxr-xr-x 2 dev dev 4096 Dec 30 20:26 templates
    notes/indicators/john-ehlers/ultimate-oscillator/references.bib
    notes/indicators/john-ehlers/ultimate-oscillator/readme.md
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s06.html
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s05.html
    notes/indicators/john-ehlers/ultimate-oscillator/assets/run.sh
    notes/indicators/john-ehlers/ultimate-oscillator/assets/step-up.csv
    notes/indicators/john-ehlers/ultimate-oscillator/assets/tone-25-a2.csv
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s01.html
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s10.svg
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s06.json
    notes/indicators/john-ehlers/ultimate-oscillator/assets/figures.py
    notes/indicators/john-ehlers/ultimate-oscillator/assets/analysis.py
    notes/indicators/john-ehlers/ultimate-oscillator/assets/amplitude-step.csv
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s02.json
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s09.html
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s01.svg
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s08.json
    notes/indicators/john-ehlers/ultimate-oscillator/assets/edges.json
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s03.html
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s10.html
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s04.json
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s06.svg
    notes/indicators/john-ehlers/ultimate-oscillator/assets/raw-frequency-width.svg
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s05.svg
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s02.svg
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s07.json
    notes/indicators/john-ehlers/ultimate-oscillator/assets/tone-8-25-100-a2.csv
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s04.html
    notes/indicators/john-ehlers/ultimate-oscillator/assets/raw-phase-delay.svg
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s05.json
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s08.html
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s02.html
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s04.svg
    notes/indicators/john-ehlers/ultimate-oscillator/assets/tone-100-a2.csv
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s10.json
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s09.svg
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s09.json
    notes/indicators/john-ehlers/ultimate-oscillator/assets/widths.json
    notes/indicators/john-ehlers/ultimate-oscillator/assets/parallel-cancellation.svg
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s07.html
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s07.svg
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s08.svg
    notes/indicators/john-ehlers/ultimate-oscillator/assets/tone-25-a4.csv
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s03.json
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s01.json
    notes/indicators/john-ehlers/ultimate-oscillator/assets/inputs.py
    notes/indicators/john-ehlers/ultimate-oscillator/assets/step-decomposition.svg
    notes/indicators/john-ehlers/ultimate-oscillator/assets/s03.svg
    notes/indicators/john-ehlers/ultimate-oscillator/assets/raw-frequency-edge.svg
    notes/indicators/john-ehlers/ultimate-oscillator/assets/rms-normalization.svg
    notes/indicators/john-ehlers/ultimate-oscillator/assets/tone-8-a2.csv
    total 40
    drwxr-xr-x   2 dev dev  4096 Dec 23 15:15 .
    drwxr-xr-x 100 dev dev  4096 Dec 23 19:33 ..
    -rw-r--r--   1 dev dev 31634 Oct 16 17:16 description.md
    ✗ (1) • 0ms

## Activity

    $ cd notes/indicators/shared/skills/indicator-description && cat templates/description-plan.md examples/oscillator-plan.md references/{research,bibliography,description-structure,writing-style,mathematics,illustration-planning}.md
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

    $ cat notes/indicators/shared/skills/indicator-description/references/{research,bibliography,description-structure}.md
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
    ✓ • 0ms

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/references/{bibliography,writing-style,mathematics}.md; head -12 notes/indicators/shared/skills/indicator-description/references/illustration-planning.md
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
    ✓ • 0ms

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/references/writing-style.md; tail -10 notes/indicators/shared/skills/indicator-description/references/bibliography.md; head -12 notes/indicators/shared/skills/indicator-description/references/mathematics.md; sed -n '101,352p' readme/indicators/john-ehlers/elegant-oscillator/description.md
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
    # Mathematics of a reproducible specification
    
    Introduce the operation in words. Define symbols before using them. Use `$...$` inline and `$$` on separate lines around display equations, with blank lines outside. Keep TeX portable; avoid custom macros and raw HTML around mathematics. Label only equations the reader must find again. Render-check subscripts, minus signs, vertical bars in tables, aligned equations and units.
    
    ## A derivation, not a transcription
    
    Set $t$ to a sample index, $x_t$ to the chosen input and $y_t$ to an output. State whether the latest sample is included. Give the batch definition when useful, derive the streaming recurrence, then identify its initial conditions. Explain what each algebraic step buys. Match the actual code's seed, finite window, rounding, clipping and exceptional branches. Separate a steady-state approximation from an exact finite-history result.
    
    For example, an equally weighted trailing mean of length $N$ has
    
    $$
    y_t=\frac{1}{N}\sum_{k=0}^{N-1}x_{t-k},\qquad
    from the article; the Elegant Oscillator applies its **inverse** directly to
    the normalized derivative and does not apply a preceding Fisher transform.
    
    ### Inverse Fisher transform and soft limiting
    
    Solving the Fisher equation for $w$ gives
    
    $$
    e^{2F}=\frac{1+w}{1-w},\qquad
    w=\frac{e^{2F}-1}{e^{2F}+1}=\tanh F.
    $$
    
    For normalized derivative $n_t$, the oscillator therefore computes
    
    $$
    f_t=\frac{\exp(2n_t)-1}{\exp(2n_t)+1}=\tanh(n_t).
    $$
    
    Useful derived properties are
    
    $$
    \begin{aligned}
    \tanh(-n)&=-\tanh(n),\\
    \frac{d}{dn}\tanh n&=1-\tanh^2n,\\
    \tanh n&=n-\frac{n^3}{3}+O(n^5),\\
    \lim_{n\to\pm\infty}\tanh n&=\pm1.
    \end{aligned}
    $$
    
    Thus it preserves the sign of nonzero finite inputs, is approximately linear
    near zero, and compresses large swings smoothly. The source uses the displayed
    exponential ratio, so the master also uses that expression rather than
    substituting `math.tanh`, which can differ in the last floating-point bits.
    
    ## Elegant Oscillator: full source calculation
    
    Let $x_t$ be the close at zero-based raw-bar index $t$. Histories use preceding
    raw bars; `Close[2]` means two closes ago. $P=BandEdge$ is the only configurable
    source input.
    
    ### Two-bar derivative
    
    $$
    d_t=x_t-x_{t-2}.
    $$
    
    There is no division by two. The first two actual closes cannot provide an
    actual two-bar difference in a fresh stream; they are not substituted with a
    zero price or a one-bar difference.
    
    As a derived transfer response, with $q=z^{-1}$,
    
    $$
    D(z)=1-q^2,\qquad
    D(e^{j\omega})=2j\sin\omega\,e^{-j\omega}.
    $$
    
    It has zeros at $\omega=0$ (DC) and $\omega=\pi$ (Nyquist). A one-bar difference
    has only the DC zero; the two-bar difference also rejects the fastest
    alternating-bar component. For small positive $\omega$, it behaves like
    $2j\omega$ with a one-bar phase-delay factor.
    
    If price's low-frequency spectral power approximately scales as
    $1/\omega^2$, the derivative's squared magnitude approximately cancels that
    scaling there. This is the article's whitening motivation. It is approximate
    and frequency dependent; $\sin\omega$ is not $\omega$ across the whole sampled
    band, and actual market spectra vary.
    
    ### Fixed 50-bar RMS and normalization
    
    The source resets the squared sum to zero and adds exactly 50 terms, newest
    first:
    
    $$
    S_t=\sum_{k=0}^{49}d_{t-k}d_{t-k},\qquad
    R_t=\begin{cases}\sqrt{S_t/50},&S_t\ne0,\\0,&S_t=0.\end{cases}
    $$
    
    Its next assignment is
    
    $$
    n_t=\frac{d_t}{R_t}.
    $$
    
    RMS uses a fixed divisor 50 and does not subtract a window mean. It equals
    population standard deviation only when that window's mean is zero. If
    $\overline{d}_t$ is the 50-bar mean, then
    
    $$
    R_t^2=\sigma_{d,t}^2+\overline{d}_t^2.
    $$
    
    The article assumes an oscillator has nominal zero mean. A persistent linear
    price trend has a constant nonzero difference, however; differentiation
    removes the price level, not every trending contribution. The normalized
    derivative can retain a directional bias.
    
    The article and TradeStation leave the all-zero window's division $0/0$
    undefined. For a usable reference, this master specifies
    
    $$
    n_t=0\quad\text{when }R_t=0,
    $$
    
    which yields $f_t=0$. eSignal's supplied `Calc_NDeriv` uses this neutral-zero
    branch. It is an explicit extension for a case where the primary listing has
    no finite numeric result. No epsilon, RMS floor or retained previous RMS is
    used. After a previous nonzero window becomes completely zero, RMS becomes
    zero again and the existing SuperSmoother state decays with zero inputs.
    
    For nonzero $R_t$, the current derivative is included in the same window, so
    in exact arithmetic
    
    $$
    |n_t|=\frac{|d_t|}{\sqrt{S_t/50}}\le\sqrt{50}\approx7.0711.
    $$
    
    Consequently $|2n_t|\le14.1422$, and the displayed exponential ratio does not
    overflow on ordinary finite, representable squared sums. This avoids the
    need for an unrelated arbitrary limiter on $n_t$.
    
    ### SuperSmoother coefficients
    
    The complete printed coefficients are
    
    $$
    \begin{aligned}
    a_1&=\exp\left(-\frac{1.414\cdot3.14159}{P}\right),\\
    b_1&=2a_1\cos_{\mathrm{degrees}}\left(\frac{1.414\cdot180}{P}\right),\\
    c_2&=b_1,\\
    c_3&=-a_1a_1,\\
    c_1&=1-c_2-c_3.
    \end{aligned}
    $$
    
    The article uses degree-based `Cosine`. The full-precision master substitutes
    
    $$
    \theta=\frac{\sqrt2\pi}{P},\qquad
    a_1=e^{-\theta},\qquad b_1=2a_1\cos\theta,
    $$
    
    and retains the remaining equations. In `"article"` mode the exponential uses
    both rounded constants, while the degree angle is converted to radians with
    full pi. Using rounded pi for that conversion would implement a different
    cosine. Coefficients remain fixed for an instance.
    
    ### SuperSmoother recurrence and output
    
    The complete source recurrence is
    
    $$
    y_t=\frac{c_1(f_t+f_{t-1})}{2}+c_2y_{t-1}+c_3y_{t-2},
    $$
    
    followed by the source override
    
    $$
    y_t=0\qquad\text{if }CurrentBar<3.
    $$
    
    With one-based `CurrentBar=t+1`, the override applies to raw indices 0 and 1.
    The master maintains zero limiter and smoother histories while full-window
    normalization is unavailable. When normalization first becomes available at
    index 51, the recurrence runs immediately with previous limiter and smoother
    states zero. It does not discard two further normalized observations or seed
    the smoother with the first limiter value.
    
    Preserve the source's operation order: first multiply $c_1$ by the sum of the
    two limiter values, then divide by two, then add the two recursive terms.
    $c_3$ is negative and is **added** as written. The 2022 formula has a different
    coefficient convention from listings that fold the divide by two into $A_0$.
    
    The derived transfer function is
    
    $$
    H_{SS}(z)=\frac{(c_1/2)(1+q)}{1-c_2q-c_3q^2}.
    $$
    
    It has DC gain one and a Nyquist zero. In full precision its poles are
    $a_1e^{\pm j\theta}$ with radius $a_1<1$ for finite positive $P$ in exact
    arithmetic. Increasing $P$ generally smooths more and slows transient decay.
    The impulse response need not be nonnegative, so the output $y_t$ can
    overshoot $[-1,1]$ even though the limiter input cannot. **Do not clamp the
    final oscillator.**
    
    For local small-signal analysis with RMS treated as approximately constant,
    the combined linear response is proportional to
    
    $$
    (1-q^2)H_{SS}(z).
    $$
    
    This helps explain timing behavior, but the complete RMS/limiter oscillator
    is nonlinear and time varying. A single transfer function does not describe
    every input sequence.
    
    ## Auxiliary hard and soft limiter comparison
    
    The article also defines a comparison study using the same derivative, RMS,
    normalized derivative and inverse Fisher calculation, followed by a six-tap
    FIR rather than SuperSmoother:
    
    $$
    Integ_t=\frac{f_t+2f_{t-1}+3f_{t-2}+3f_{t-3}+2f_{t-4}+f_{t-5}}{12}.
    $$
    
    Its separate hard-limiter path is
    
    $$
    \begin{aligned}
    Clip_t&=\min(1,\max(-1,d_t)),\\
    IntegClip_t&=\frac{Clip_t+2Clip_{t-1}+3Clip_{t-2}+3Clip_{t-3}
                         +2Clip_{t-4}+Clip_{t-5}}{12}.
    \end{aligned}
    $$
    
    The source clips **raw Deriv**, not normalized `NDeriv`. The two paths
    therefore have different input scaling as well as different limiter shapes;
    the illustrated comparison is not a controlled experiment holding their
    normalization identical. The raw clipping threshold of one is in price units.
    These equations are reproduced as theoretical background and do not add
    outputs or parameters to the requested Elegant Oscillator class.
    
    The comparison FIR's derived transfer function is
    
    $$
    H_{FIR}(z)=\frac{1+2q+3q^2+3q^3+2q^4+q^5}{12}
    =\frac{(1+q+q^2)(1+q+q^2+q^3)}{12}.
    $$
    
    It is a cascade of three- and four-bar SMAs, has symmetric weights, unit DC
    gain and a 2.5-bar group delay. The factors give zeros at the two-, three- and
    four-bar cycle frequencies discussed in the article. Its nonnegative weights
    keep its output bounded when its input is bounded, unlike a general recursive
    SuperSmoother response.
    
    ## Parameters and streaming API
    
    | Setting | Default | Valid range | Meaning |
    | --- | --- | --- | --- |
    | `band_edge` / BE | 20 | Finite real $\ge1$; booleans rejected | Critical period for the SuperSmoother in bars. |
    | `coefficient_mode` | `"full_precision"` | `"full_precision"` or `"article"` | Full mathematical constants or the printed coefficient constants. |
    | Derivative lag | 2 | Fixed | Two-bar close difference. |
    | RMS length | 50 | Fixed | Number of actual derivative observations in normalization. |
    
    The article gives only BandEdge and default 20; it does not prescribe a lower
    bound. This API uses the minimum 1 supported by the eSignal and NinjaTrader
    parameter declarations. TradingView uses a minimum 2 and separately exposes
    an RMS length. The master keeps RMS fixed at 50 to reproduce the article's
    parameterization. Fractional BandEdge is supported, corroborated by the Pine
    float input. BandEdge is not a history-window size or the warmup count.
    ✓ • 0ms

## Activity

    $ sed -n '101,199p;353,586p' readme/indicators/john-ehlers/elegant-oscillator/description.md; rg --files ts/indicators go/indicators py/indicators rs/src/indicators zig/src/indicators | rg -i 'elegant'; ls ../; git status --short
    from the article; the Elegant Oscillator applies its **inverse** directly to
    the normalized derivative and does not apply a preceding Fisher transform.
    
    ### Inverse Fisher transform and soft limiting
    
    Solving the Fisher equation for $w$ gives
    
    $$
    e^{2F}=\frac{1+w}{1-w},\qquad
    w=\frac{e^{2F}-1}{e^{2F}+1}=\tanh F.
    $$
    
    For normalized derivative $n_t$, the oscillator therefore computes
    
    $$
    f_t=\frac{\exp(2n_t)-1}{\exp(2n_t)+1}=\tanh(n_t).
    $$
    
    Useful derived properties are
    
    $$
    \begin{aligned}
    \tanh(-n)&=-\tanh(n),\\
    \frac{d}{dn}\tanh n&=1-\tanh^2n,\\
    \tanh n&=n-\frac{n^3}{3}+O(n^5),\\
    \lim_{n\to\pm\infty}\tanh n&=\pm1.
    \end{aligned}
    $$
    
    Thus it preserves the sign of nonzero finite inputs, is approximately linear
    near zero, and compresses large swings smoothly. The source uses the displayed
    exponential ratio, so the master also uses that expression rather than
    substituting `math.tanh`, which can differ in the last floating-point bits.
    
    ## Elegant Oscillator: full source calculation
    
    Let $x_t$ be the close at zero-based raw-bar index $t$. Histories use preceding
    raw bars; `Close[2]` means two closes ago. $P=BandEdge$ is the only configurable
    source input.
    
    ### Two-bar derivative
    
    $$
    d_t=x_t-x_{t-2}.
    $$
    
    There is no division by two. The first two actual closes cannot provide an
    actual two-bar difference in a fresh stream; they are not substituted with a
    zero price or a one-bar difference.
    
    As a derived transfer response, with $q=z^{-1}$,
    
    $$
    D(z)=1-q^2,\qquad
    D(e^{j\omega})=2j\sin\omega\,e^{-j\omega}.
    $$
    
    It has zeros at $\omega=0$ (DC) and $\omega=\pi$ (Nyquist). A one-bar difference
    has only the DC zero; the two-bar difference also rejects the fastest
    alternating-bar component. For small positive $\omega$, it behaves like
    $2j\omega$ with a one-bar phase-delay factor.
    
    If price's low-frequency spectral power approximately scales as
    $1/\omega^2$, the derivative's squared magnitude approximately cancels that
    scaling there. This is the article's whitening motivation. It is approximate
    and frequency dependent; $\sin\omega$ is not $\omega$ across the whole sampled
    band, and actual market spectra vary.
    
    ### Fixed 50-bar RMS and normalization
    
    The source resets the squared sum to zero and adds exactly 50 terms, newest
    first:
    
    $$
    S_t=\sum_{k=0}^{49}d_{t-k}d_{t-k},\qquad
    R_t=\begin{cases}\sqrt{S_t/50},&S_t\ne0,\\0,&S_t=0.\end{cases}
    $$
    
    Its next assignment is
    
    $$
    n_t=\frac{d_t}{R_t}.
    $$
    
    RMS uses a fixed divisor 50 and does not subtract a window mean. It equals
    population standard deviation only when that window's mean is zero. If
    $\overline{d}_t$ is the 50-bar mean, then
    
    $$
    R_t^2=\sigma_{d,t}^2+\overline{d}_t^2.
    $$
    
    The article assumes an oscillator has nominal zero mean. A persistent linear
    price trend has a constant nonzero difference, however; differentiation
    removes the price level, not every trending contribution. The normalized
    derivative can retain a directional bias.
    
    The article and TradeStation leave the all-zero window's division $0/0$
    undefined. For a usable reference, this master specifies
    
    Periods near one or two are numerical boundary cases, rather than evidence
    of measurable market cycles below Nyquist. Extremely large periods can lose
    coefficient resolution in binary64 or have settling times far beyond the
    record. Inputs and intermediate arithmetic must remain finite and usable in
    binary64; squared differences must not overflow, and underflow can erase tiny
    signal energy. The master rejects NaN and infinity closes before state changes
    and detects nonfinite squared sums/smoother results. After an intermediate
    arithmetic failure, reset the instance before using it again.
    
    `update(close)` consumes one finite chronological close and returns one float.
    It does not skip missing bars, resample time or revise previous outputs.
    `reset()` clears all price, RMS and recursive history. Parameters are readable
    properties and fixed for each instance. `is_primed` reflects a complete RMS
    window even if that window is all zero; it does not promise a settled filter.
    `warmup_bars` is 51.
    
    `state` is an `ElegantState` named tuple with fields `derivative`, `rms`,
    `normalized_derivative`, `inverse_fisher`, `super_smoother`. During warmup,
    unavailable derivative/RMS values appear as NaN there; the internal normalized
    signal, limiter and smoother are zero.
    
    For an affine price change $x'_t=ax_t+b$ with nonzero constant $a$, derivatives
    scale by $a$ and RMS by $|a|$. In exact arithmetic the oscillator is unchanged
    for positive $a$, and changes sign for negative $a$. Constant price offsets
    cancel in the two-bar difference. Finite-precision subtraction and nonlinear
    rounding can cause small deviations. The auxiliary raw hard limiter does not
    share that scale invariance.
    
    ### Fresh-stream startup and priming
    
    | Raw index | Available history and calculation | Returned scalar |
    | --- | --- | --- |
    | 0–1 | Fewer than three actual closes; no actual two-bar derivative is inserted. Internal limiter and smoother remain zero. | NaN |
    | 2–50 | Actual derivatives accumulate, but fewer than 50 exist. No partial normalization is used. | NaN |
    | 51 | Derivatives at indices 2–51 provide the first full 50-observation window. Compute RMS, inverse Fisher and the recurrence immediately. | First finite output |
    | 52 onward | Replace the oldest squared derivative, re-sum newest first, and continue the recurrence. | Finite output |
    
    The first full-window index is $2+(50-1)=51$: 51 leading NaNs and 201 finite
    values per 252-element reference array. On that first available bar,
    
    $$
    y_{51}=c_1f_{51}/2.
    $$
    
    Missing closes are not zero-padded, and first-bar one-bar differences are not
    substituted. Warmup NaNs are an output mask, never recursive history values.
    This supplies a reproducible fresh-stream convention where the article
    assumes chart history. Exact preloaded TradeStation chart startup depends on
    its prior closes and MaxBarsBack settings. With equivalent histories and
    coefficients, the listed recurrence is the reference; first visible chart
    bars need not match a fresh run with no history.
    
    ## Algorithmic calculation flow
    
    ```mermaid
    flowchart TD
        A[Receive one finite close] --> B{Two earlier actual closes exist?}
        B -- No --> C[Internal normalized derivative and IFish = 0]
        B -- Yes --> D[Derivative = close - close two bars ago]
        D --> E[Insert squared derivative in 50-observation ring]
        E --> F{Full 50-derivative window?}
        F -- No --> C
        F -- Yes --> G[Sum squared derivatives newest to oldest and divide by 50]
        G --> H[RMS = square root of mean square]
        H --> I{RMS nonzero?}
        I -- Yes --> J[NDeriv = Derivative / RMS]
        I -- No --> K[NDeriv = 0: explicit neutral flat-data extension]
        J --> L[IFish = exponential inverse Fisher ratio]
        K --> L
        L --> M[SuperSmoother recurrence with prior IFish and two prior SS values]
        C --> M
        M --> N[Force SS = 0 on first two raw bars]
        N --> O[Commit close histories, IFish, SS and diagnostic state]
        O --> P{RMS ring full?}
        P -- Yes --> Q[Return SS without final clipping]
        P -- No --> R[Return NaN availability mask]
    ```
    
    Storage is bounded: two previous closes, 50 derivative squares, one previous
    inverse Fisher value and two previous smoother values. Each fully active
    update performs an ordinary 50-term sum plus constant filter work. Keep that
    summation order when porting. An incremental rolling sum, compensated sum or
    vectorized reduction can change the reference's floating-point values.
    
    ## Confirmed reference cases
    
    All cases use fixed RMS length 50, derivative lag 2, full-precision coefficients
    and the supplied 252 closes. Only the source parameter BandEdge varies. The
    “What it tests” wording is the exact comment before every language array.
    
    | BandEdge | Array suffix | What it tests |
    | ---: | --- | --- |
    | 1 | BE1 | Minimum supported BandEdge. |
    | 2 | BE2 | TradingView minimum BandEdge. |
    | 3 | BE3 | Very short smoothing period. |
    | 5 | BE5 | Short-cycle response. |
    | 8 | BE8 | Fast swing response. |
    | 10 | BE10 | Half-default smoothing period. |
    | 15 | BE15 | Intermediate smoothing period. |
    | 20 | BE20 | Article and TradeStation default. |
    | 20.5 | BE20_5 | Fractional BandEdge without truncation. |
    | 30 | BE30 | Slower swing response. |
    | 50 | BE50 | BandEdge equals the fixed RMS length. |
    | 252 | BE252 | BandEdge equals the input record length. |
    
    These yield 12 expected arrays, each of length 252, or 3,024 outputs per
    language. The four copied input arrays (Close, High, Low, Open) remain intact;
    the class uses only Close. Including inputs, each file has 16 arrays and 4,032
    values. The generator adds or replaces only its marked output section, along
    with required Go/Zig package and import declarations.
    
    | Language/file | Default expected identifier | NaN literal |
    | --- | --- | --- |
    | Python `test_testdata.py` | `EXPECTED_BE20` | `math.nan` |
    | Go `testdata_test.go` | `expectedBE20` | `math.NaN()` |
    | TypeScript `testdata.ts` | `expectedBE20` | `NaN` |
    | Rust `testdata.rs` | `expected_be20()` | `f64::NAN` |
    | Zig `testdata.zig` | `expectedBE20()` | `nan` |
    
    Fractional tokens replace a decimal point with an underscore: `EXPECTED_BE20_5`.
    The generated Go package will be `elegantoscillator`, with `math` imported.
    TypeScript uses exported `number[]` constants; Rust functions return `Vec<f64>`;
    Zig functions return `[252]f64`, with `math` and `nan` declarations at the top.
    
    The generator calculates in binary64 without rounding recursive state, emits
    15 **significant digits** using `.15g`, reopens and verifies the Python expected
    arrays, and translates those verified values to all four other languages.
    This is not a request to round to 15 places after the decimal point. A useful
    port comparison tolerance is $5\times10^{-13}$ absolute and relative; handle
    NaNs separately. Text literal translation can be checked bitwise, whereas
    math-library calls need not produce identical last bits across platforms.
    
    The default first available outputs from the master, indices 51–55,
    are
    
    ```text
    -0.0200440670989905
    -0.0874787193077296
    -0.196826335179938
    -0.306653208751874
    -0.356360330069096
    ```
    
    ## Usage and generation
    
    From this folder, run the demonstration and tests:
    
    ```sh
    python3 elegant-oscillator.py
    python3 -m unittest -v test_elegant_oscillator.py
    ```
    
    The `__main__` block embeds the exact 252 `INPUT_CLOSE` values from the copied
    Python input fixture and streams them through a default instance. Regenerate
    all 12 confirmed cases in the five fixture files with
    
    ```sh
    python3 elegant-oscillator.py --generate-reference-data
    ```
    
    The generator checks that the embedded closes equal the copied Python inputs.
    Expected arrays are appended within a marked section; reruns replace only
    that section and preserve inputs, avoiding duplicate arrays.
    
    The requested filename contains a hyphen, so load it by path when embedding:
    
    ```python
    import importlib.util
    import math
    from pathlib import Path
    
    spec = importlib.util.spec_from_file_location(
        "elegant_master", Path("elegant-oscillator.py"))
    master = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(master)
    
    oscillator = master.ElegantOscillator(band_edge=20)
    for close in closes:  # Finite closes, oldest to newest.
        output = oscillator.update(close)
        if not math.isnan(output):
            print(output)
    ```
    
    ## Supplied platform differences
    
    | Source | Observed difference or scope |
    | --- | --- |
    | Article / TradeStation | Identical core formulas and fixed RMS=50. Rounded coefficient constants; all-zero RMS division undefined. Fresh-stream full-window masking and neutral-zero normalization are documented master conventions. |
    | TradingView Pine v5 | Full pi and sqrt(2) coefficients support the master precision choice. Exposes RMS length and fractional BandEdge with minimum 2. Missing close delays use current/previous closes; unavailable RMS and recursive values use `nz` fallbacks, producing different startup. |
    | eSignal EFS | Full pi/sqrt(2) coefficients and an explicit zero-normalization branch corroborate those choices. Returns SS plus auxiliary FIR soft/hard comparison outputs, uses platform series/null history, and gates execution by its bar count. |
    | NinjaTrader | Partially sums derivative history during startup but divides by 50. Crucially, its cosine is `1.414*(Math.PI/2)/BandEdge`, half the angle in the article. It is not an interchangeable oracle for the article filter. |
    | MetaStock | Sets normalized derivative to **1** when RMS is zero, giving a positive inverse Fisher signal instead of the master's neutral zero. Recursion uses `PREV` semantics. |
    | TradersStudio | Implements the same nominal formulas with platform BarArray/TStation helpers and first-bar state initialization. Its listing omits the article's explicit `CurrentBar<3` output override. |
    | Zorro | Delegates smoothing and inverse Fisher to `Smooth` and `FisherInv`. Its EO function exposes the RMS length but hardcodes smoothing 20 and takes platform closes even though a Data argument is passed. Includes separate hard-clip FIR and strategy demonstrations. |
    | Wealth-Lab | Calls the built-in ElegantOscillator; supplied C# is a strategy using Bollinger bands and a loss rule, not an exposed core implementation. |
    | Excel, thinkorswim, NeuroShell | Tips discuss demonstrations/platform use. They do not override the matching article/TradeStation equations chosen here. The spreadsheet is supplied but is not used as the numeric oracle. |
    
    Changing startup padding, zero-RMS behavior or the cosine angle changes state
    and can affect later values. This master preserves the primary recurrence and
    documents its two required boundary conventions instead of silently combining
    platform variants.
    
    ## Verification record — 2026-10-16
    
    All **11 Python tests pass, with no skips**. They independently extract the actual
    EasyLanguage assignments and compare all 12 confirmed periods in both precision
    modes against a batch oracle using the documented startup. Additional checks
    cover exact warmup and first recurrence, normalization bounds and tanh
    equivalence, full flat windows and decay after nonzero history, price-offset
    and scale/sign behavior, causal prefixes, reset reproducibility, rejection of
    nonfinite inputs, fractional periods, impulse/transfer response, copied input
    preservation and exact embedded closes.
    
    All 12 expected arrays in Python and the four translations are checked for
    names, 252-element length, exact 51-NaN prefixes, two comment lines and
    agreement with the independent source-expression oracle. Regenerating twice
    in a temporary directory produces byte-for-byte identical fixture files;
    copied input values and the original Python/TypeScript/Rust input text are
    preserved.
    
    Temporary native validators compile or load the Go, Rust, Zig and TypeScript
    fixtures and verify **all 16 arrays / 4,032 values per language**, including all
    four input arrays, against the Python fixture. Finite literals match binary64
    bit patterns exactly and NaNs pass each language's NaN predicate. These checks
    validate the cross-language data, rather than implementations of the indicator
    in those four languages.
    
    ## References
    
    1. John F. Ehlers, “Inverse Fisher Transform Redux: An Elegant Oscillator,”
       *Technical Analysis of Stocks & Commodities*, 40(2), February 2022,
       pp. 19–23. [Publisher article](https://technical.traders.com/archive/article.asp?file=%5CV40%5CC02%5C372EHLE.pdf).
       Supplied full text: `../../tasc/2022-02-inverse-fisher-transform-redux/content.md`.
    go/indicators/johnehlers/elegantoscillator/elegantoscillator_test.go
    go/indicators/johnehlers/elegantoscillator/output.go
    go/indicators/johnehlers/elegantoscillator/elegantoscillator.go
    go/indicators/johnehlers/elegantoscillator/testdata_test.go
    go/indicators/johnehlers/elegantoscillator/output_test.go
    go/indicators/johnehlers/elegantoscillator/params.go
    rs/src/indicators/john_ehlers/elegant_oscillator/testdata.rs
    rs/src/indicators/john_ehlers/elegant_oscillator/mod.rs
    rs/src/indicators/john_ehlers/elegant_oscillator/elegant_oscillator.rs
    py/indicators/john_ehlers/elegant_oscillator/elegant_oscillator.py
    py/indicators/john_ehlers/elegant_oscillator/test_testdata.py
    py/indicators/john_ehlers/elegant_oscillator/output.py
    py/indicators/john_ehlers/elegant_oscillator/test_elegant_oscillator.py
    py/indicators/john_ehlers/elegant_oscillator/__init__.py
    py/indicators/john_ehlers/elegant_oscillator/params.py
    zig/src/indicators/john_ehlers/elegant_oscillator/testdata.zig
    zig/src/indicators/john_ehlers/elegant_oscillator/elegant_oscillator.zig
    ts/indicators/john-ehlers/elegant-oscillator/elegant-oscillator.spec.ts
    ts/indicators/john-ehlers/elegant-oscillator/output.ts
    ts/indicators/john-ehlers/elegant-oscillator/testdata.ts
    ts/indicators/john-ehlers/elegant-oscillator/elegant-oscillator.ts
    ts/indicators/john-ehlers/elegant-oscillator/params.ts
    Mbng
    Proeftuin
    notes
    x01
    z01
    znixtla
    znote
    zpano
    zsb3
    zudem
    ✓ • 29ms

## Assistant

The skill calls for an in-chat plan and approval before writing files. I’ll check the published formula against the five ports.

## Activity

    Searched the web for site:traders.com February 2022 Elegant Oscillator Ehlers TradeStation BandEdge inverse Fisher transform redux

## Activity

    Opened https://traders.com/Documentation/FEEDbk_docs/2022/02/TradersTips.html

## Activity

    $ sed -n '199,216p;384,535p;587,604p' readme/indicators/john-ehlers/elegant-oscillator/description.md; cat ts/indicators/john-ehlers/elegant-oscillator/{params,elegant-oscillator,output}.ts; ls ../znote/inputs/john-ehlers/{prepared-for-conversion/elegant-oscillator,tasc/2022-02-inverse-fisher-transform-redux}
    undefined. For a usable reference, this master specifies
    
    $$
    n_t=0\quad\text{when }R_t=0,
    $$
    
    which yields $f_t=0$. eSignal's supplied `Calc_NDeriv` uses this neutral-zero
    branch. It is an explicit extension for a case where the primary listing has
    no finite numeric result. No epsilon, RMS floor or retained previous RMS is
    used. After a previous nonzero window becomes completely zero, RMS becomes
    zero again and the existing SuperSmoother state decays with zero inputs.
    
    For nonzero $R_t$, the current derivative is included in the same window, so
    in exact arithmetic
    
    $$
    |n_t|=\frac{|d_t|}{\sqrt{S_t/50}}\le\sqrt{50}\approx7.0711.
    $$
    | Raw index | Available history and calculation | Returned scalar |
    | --- | --- | --- |
    | 0–1 | Fewer than three actual closes; no actual two-bar derivative is inserted. Internal limiter and smoother remain zero. | NaN |
    | 2–50 | Actual derivatives accumulate, but fewer than 50 exist. No partial normalization is used. | NaN |
    | 51 | Derivatives at indices 2–51 provide the first full 50-observation window. Compute RMS, inverse Fisher and the recurrence immediately. | First finite output |
    | 52 onward | Replace the oldest squared derivative, re-sum newest first, and continue the recurrence. | Finite output |
    
    The first full-window index is $2+(50-1)=51$: 51 leading NaNs and 201 finite
    values per 252-element reference array. On that first available bar,
    
    $$
    y_{51}=c_1f_{51}/2.
    $$
    
    Missing closes are not zero-padded, and first-bar one-bar differences are not
    substituted. Warmup NaNs are an output mask, never recursive history values.
    This supplies a reproducible fresh-stream convention where the article
    assumes chart history. Exact preloaded TradeStation chart startup depends on
    its prior closes and MaxBarsBack settings. With equivalent histories and
    coefficients, the listed recurrence is the reference; first visible chart
    bars need not match a fresh run with no history.
    
    ## Algorithmic calculation flow
    
    ```mermaid
    flowchart TD
        A[Receive one finite close] --> B{Two earlier actual closes exist?}
        B -- No --> C[Internal normalized derivative and IFish = 0]
        B -- Yes --> D[Derivative = close - close two bars ago]
        D --> E[Insert squared derivative in 50-observation ring]
        E --> F{Full 50-derivative window?}
        F -- No --> C
        F -- Yes --> G[Sum squared derivatives newest to oldest and divide by 50]
        G --> H[RMS = square root of mean square]
        H --> I{RMS nonzero?}
        I -- Yes --> J[NDeriv = Derivative / RMS]
        I -- No --> K[NDeriv = 0: explicit neutral flat-data extension]
        J --> L[IFish = exponential inverse Fisher ratio]
        K --> L
        L --> M[SuperSmoother recurrence with prior IFish and two prior SS values]
        C --> M
        M --> N[Force SS = 0 on first two raw bars]
        N --> O[Commit close histories, IFish, SS and diagnostic state]
        O --> P{RMS ring full?}
        P -- Yes --> Q[Return SS without final clipping]
        P -- No --> R[Return NaN availability mask]
    ```
    
    Storage is bounded: two previous closes, 50 derivative squares, one previous
    inverse Fisher value and two previous smoother values. Each fully active
    update performs an ordinary 50-term sum plus constant filter work. Keep that
    summation order when porting. An incremental rolling sum, compensated sum or
    vectorized reduction can change the reference's floating-point values.
    
    ## Confirmed reference cases
    
    All cases use fixed RMS length 50, derivative lag 2, full-precision coefficients
    and the supplied 252 closes. Only the source parameter BandEdge varies. The
    “What it tests” wording is the exact comment before every language array.
    
    | BandEdge | Array suffix | What it tests |
    | ---: | --- | --- |
    | 1 | BE1 | Minimum supported BandEdge. |
    | 2 | BE2 | TradingView minimum BandEdge. |
    | 3 | BE3 | Very short smoothing period. |
    | 5 | BE5 | Short-cycle response. |
    | 8 | BE8 | Fast swing response. |
    | 10 | BE10 | Half-default smoothing period. |
    | 15 | BE15 | Intermediate smoothing period. |
    | 20 | BE20 | Article and TradeStation default. |
    | 20.5 | BE20_5 | Fractional BandEdge without truncation. |
    | 30 | BE30 | Slower swing response. |
    | 50 | BE50 | BandEdge equals the fixed RMS length. |
    | 252 | BE252 | BandEdge equals the input record length. |
    
    These yield 12 expected arrays, each of length 252, or 3,024 outputs per
    language. The four copied input arrays (Close, High, Low, Open) remain intact;
    the class uses only Close. Including inputs, each file has 16 arrays and 4,032
    values. The generator adds or replaces only its marked output section, along
    with required Go/Zig package and import declarations.
    
    | Language/file | Default expected identifier | NaN literal |
    | --- | --- | --- |
    | Python `test_testdata.py` | `EXPECTED_BE20` | `math.nan` |
    | Go `testdata_test.go` | `expectedBE20` | `math.NaN()` |
    | TypeScript `testdata.ts` | `expectedBE20` | `NaN` |
    | Rust `testdata.rs` | `expected_be20()` | `f64::NAN` |
    | Zig `testdata.zig` | `expectedBE20()` | `nan` |
    
    Fractional tokens replace a decimal point with an underscore: `EXPECTED_BE20_5`.
    The generated Go package will be `elegantoscillator`, with `math` imported.
    TypeScript uses exported `number[]` constants; Rust functions return `Vec<f64>`;
    Zig functions return `[252]f64`, with `math` and `nan` declarations at the top.
    
    The generator calculates in binary64 without rounding recursive state, emits
    15 **significant digits** using `.15g`, reopens and verifies the Python expected
    arrays, and translates those verified values to all four other languages.
    This is not a request to round to 15 places after the decimal point. A useful
    port comparison tolerance is $5\times10^{-13}$ absolute and relative; handle
    NaNs separately. Text literal translation can be checked bitwise, whereas
    math-library calls need not produce identical last bits across platforms.
    
    The default first available outputs from the master, indices 51–55,
    are
    
    ```text
    -0.0200440670989905
    -0.0874787193077296
    -0.196826335179938
    -0.306653208751874
    -0.356360330069096
    ```
    
    ## Usage and generation
    
    From this folder, run the demonstration and tests:
    
    ```sh
    python3 elegant-oscillator.py
    python3 -m unittest -v test_elegant_oscillator.py
    ```
    
    The `__main__` block embeds the exact 252 `INPUT_CLOSE` values from the copied
    Python input fixture and streams them through a default instance. Regenerate
    all 12 confirmed cases in the five fixture files with
    
    ```sh
    python3 elegant-oscillator.py --generate-reference-data
    ```
    
    The generator checks that the embedded closes equal the copied Python inputs.
    Expected arrays are appended within a marked section; reruns replace only
    that section and preserve inputs, avoiding duplicate arrays.
    
    The requested filename contains a hyphen, so load it by path when embedding:
    
    ```python
    import importlib.util
    import math
    from pathlib import Path
    
    spec = importlib.util.spec_from_file_location(
        "elegant_master", Path("elegant-oscillator.py"))
    master = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(master)
    
    oscillator = master.ElegantOscillator(band_edge=20)
    for close in closes:  # Finite closes, oldest to newest.
        output = oscillator.update(close)
        if not math.isnan(output):
            print(output)
    ```
    2. *Traders' Tips, February 2022*, [publisher page](https://www.traders.com/Documentation/FEEDbk_docs/2022/02/TradersTips.html).
       Supplied `tips/tips.md` and platform listings; TradeStation contribution
       credited to John Robinson. Primary code: `tips/code/ElegantOscillator.els`.
    3. PineCoders, Pine v5 contribution: `tips/code/ElegantOscillator.pine`.
    4. Intercontinental Exchange/eSignal, EFS contribution:
       `tips/code/ElegantOscillator.efs`.
    5. Chris Lauber/NinjaTrader, contribution:
       `tips/ninja-trader/EllegantOscillator.cs` (spelling as supplied).
    6. William Golson/MetaStock; Richard Denning/TradersStudio; Petra
       Volkova/Zorro; Gene Geren/Wealth-Lab; Ron McAllister/Excel, other platform
       contributors in the same Tips page and supplied code files.
    
    Paths beginning `tips/` are relative to
    `../../tasc/2022-02-inverse-fisher-transform-redux/`.
    
    The article's further reading, included for provenance rather than as supplied
    chapter content, is:
    
    import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
    import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
    import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
    import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';
    
    /** Parameters for Ehlers' Elegant Oscillator indicator (TASC February 2022). */
    export interface ElegantOscillatorParams {
        /** SuperSmoother critical period in bars (>= 1). Fractional values are supported. Default: 20. */
        bandEdge?: number;
    
        /** Bar component used by updateBar(); undefined defaults to Close. */
        barComponent?: BarComponent;
    
        /** Quote component used by updateQuote(); undefined defaults to Mid. */
        quoteComponent?: QuoteComponent;
    
        /** Trade component used by updateTrade(); undefined defaults to Price. */
        tradeComponent?: TradeComponent;
    }
    
    export type Params = ElegantOscillatorParams;
    
    /** Returns Ehlers' February 2022 default parameters. */
    export function defaultParams(): ElegantOscillatorParams {
        return {
            bandEdge: 20,
        };
    }
    
    /** Formats a numeric parameter cleanly without '-0'. */
    export function formatNumber(number: number): string {
        const normalized = Object.is(number, -0) ? 0 : number;
        return String(normalized);
    }
    
    /** Builds the mnemonic string for Elegant Oscillator. */
    export function elegantOscillatorMnemonic(params?: ElegantOscillatorParams): string {
        const bandEdge = params?.bandEdge ?? 20;
        const barComp = params?.barComponent ?? DefaultBarComponent;
        const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
        const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
        const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
        return `elosc(${formatNumber(bandEdge)}${compSuffix})`;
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
    import { ElegantOscillatorOutput } from './output';
    import {
        ElegantOscillatorParams,
        defaultParams,
        elegantOscillatorMnemonic,
        formatNumber,
    } from './params';
    
    export {
        ElegantOscillatorOutput,
        ElegantOscillatorParams,
        defaultParams,
        elegantOscillatorMnemonic,
        formatNumber,
    };
    
    const SQRT_TWO = Math.sqrt(2.0);
    const MIN_BAND_EDGE = 1.0;
    const DERIVATIVE_LAG = 2;
    const RMS_LENGTH = 50;
    const WARMUP_BARS = 51;
    
    const ALLOWED_KEYS = new Set<string>([
        'bandEdge',
        'barComponent',
        'quoteComponent',
        'tradeComponent',
    ]);
    
    /** Immutable diagnostic snapshot of committed internal ELOSC state. */
    export interface ElegantOscillatorState {
        readonly acceptedSamples: number;
        readonly price1: number;
        readonly price2: number;
        readonly rmsCount: number;
        readonly rmsNext: number;
        readonly squares: readonly number[];
        readonly ifish1: number;
        readonly ss1: number;
        readonly ss2: number;
        readonly derivative: number;
        readonly rms: number;
        readonly normalizedDerivative: number;
        readonly inverseFisher: number;
        readonly superSmoother: number;
    }
    
    /** Resolved numeric parameters for ElegantOscillator. */
    export interface ResolvedElegantOscillatorParams {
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
    
    /** Ehlers' Elegant Oscillator (ELOSC). */
    export class ElegantOscillator extends LineIndicator {
        public readonly parameters: ResolvedElegantOscillatorParams;
        private readonly c1: number;
        private readonly c2: number;
        private readonly c3: number;
    
        private count = 0;
        private price1 = 0.0;
        private price2 = 0.0;
        private squares: number[] = new Array<number>(RMS_LENGTH).fill(0.0);
        private rmsCount = 0;
        private rmsNext = 0;
        private ifish1 = 0.0;
        private ss1 = 0.0;
        private ss2 = 0.0;
        private derivative = Number.NaN;
        private rms = Number.NaN;
        private normalizedDerivative = 0.0;
        private inverseFisher = 0.0;
        private superSmoother = 0.0;
        private currentValue = Number.NaN;
    
        public static default(): ElegantOscillator {
            return new ElegantOscillator(defaultParams());
        }
    
        public static fromParams(params?: ElegantOscillatorParams): ElegantOscillator {
            return new ElegantOscillator(params);
        }
    
        public constructor(params?: ElegantOscillatorParams) {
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
    
            this.mnemonic = elegantOscillatorMnemonic({
                bandEdge,
                barComponent: params?.barComponent,
                quoteComponent: params?.quoteComponent,
                tradeComponent: params?.tradeComponent,
            });
            this.description = `Elegant Oscillator ${this.mnemonic}`;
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
            this.squares = new Array<number>(RMS_LENGTH).fill(0.0);
            this.rmsCount = 0;
            this.rmsNext = 0;
            this.ifish1 = 0.0;
            this.ss1 = 0.0;
            this.ss2 = 0.0;
            this.derivative = Number.NaN;
            this.rms = Number.NaN;
            this.normalizedDerivative = 0.0;
            this.inverseFisher = 0.0;
            this.superSmoother = 0.0;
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
    
        public get state(): ElegantOscillatorState {
            return {
                acceptedSamples: this.count,
                price1: this.price1,
                price2: this.price2,
                rmsCount: this.rmsCount,
                rmsNext: this.rmsNext,
                squares: this.squares.slice(),
                ifish1: this.ifish1,
                ss1: this.ss1,
                ss2: this.ss2,
                derivative: this.derivative,
                rms: this.rms,
                normalizedDerivative: this.normalizedDerivative,
                inverseFisher: this.inverseFisher,
                superSmoother: this.superSmoother,
            };
        }
    
        /** Describes the output data of the indicator. */
        public metadata(): IndicatorMetadata {
            return buildMetadata(
                IndicatorIdentifier.ElegantOscillator,
                this.mnemonic,
                this.description,
                [{ mnemonic: this.mnemonic, description: this.description }],
            );
        }
    
        /** Updates the Elegant Oscillator with one scalar observation. */
        public update(sample: number): number {
            const price = validateSample(sample);
            if (Number.isNaN(price)) {
                return Number.NaN;
            }
    
            let derivative = Number.NaN;
            let rms = Number.NaN;
            let normalizedDerivative = 0.0;
            let inverseFisher = 0.0;
            const hasDerivative = this.count >= DERIVATIVE_LAG;
            let square = 0.0;
            const writeIndex = this.rmsNext;
            let updatedRmsCount = this.rmsCount;
            let updatedRmsNext = this.rmsNext;
    
            if (hasDerivative) {
                derivative = price - this.price2;
                if (!Number.isFinite(derivative)) {
                    throw new Error('two-bar price difference must be finite');
                }
                square = derivative * derivative;
                if (!Number.isFinite(square)) {
                    throw new Error('squared price difference must be finite');
                }
    
                updatedRmsCount = this.rmsCount >= RMS_LENGTH ? RMS_LENGTH : this.rmsCount + 1;
                updatedRmsNext = (writeIndex + 1) % RMS_LENGTH;
    
                if (updatedRmsCount === RMS_LENGTH) {
                    let sumSquares = 0.0 + square;
                    for (let lag = 1; lag < RMS_LENGTH; lag++) {
                        const ringIndex = (writeIndex + RMS_LENGTH - lag) % RMS_LENGTH;
                        sumSquares = sumSquares + this.squares[ringIndex];
                    }
                    if (!Number.isFinite(sumSquares)) {
                        throw new Error('RMS squared sum must be finite');
                    }
    
                    rms = sumSquares !== 0.0 ? Math.sqrt(sumSquares / RMS_LENGTH) : 0.0;
                    if (rms !== 0.0) {
                        normalizedDerivative = derivative / rms;
                        if (!Number.isFinite(normalizedDerivative)) {
                            throw new Error('normalized derivative must be finite');
                        }
                    }
    
                    const exponential = Math.exp(2.0 * normalizedDerivative);
                    if (!Number.isFinite(exponential)) {
                        throw new Error('inverse Fisher exponential must be finite');
                    }
                    inverseFisher = (exponential - 1.0) / (exponential + 1.0);
                    if (!Number.isFinite(inverseFisher)) {
                        throw new Error('inverse Fisher value must be finite');
                    }
                }
            }
    
            let superSmoother = 0.0;
            if (this.count >= DERIVATIVE_LAG) {
                const ifishSum = inverseFisher + this.ifish1;
                if (!Number.isFinite(ifishSum)) {
                    throw new Error('inverse Fisher sum must be finite');
                }
                superSmoother =
                    (this.c1 * ifishSum) / 2.0 + this.c2 * this.ss1 + this.c3 * this.ss2;
                if (!Number.isFinite(superSmoother)) {
                    throw new Error('SuperSmoother output must be finite');
                }
            }
    
            if (hasDerivative) {
                this.squares[writeIndex] = square;
                this.rmsCount = updatedRmsCount;
                this.rmsNext = updatedRmsNext;
            }
            this.price2 = this.price1;
            this.price1 = price;
            this.ifish1 = inverseFisher;
            this.ss2 = this.ss1;
            this.ss1 = superSmoother;
            this.count += 1;
            this.derivative = derivative;
            this.rms = rms;
            this.normalizedDerivative = normalizedDerivative;
            this.inverseFisher = inverseFisher;
            this.superSmoother = superSmoother;
    
            const isPrimedNow = this.count > WARMUP_BARS;
            this.primed = isPrimedNow;
            const published = isPrimedNow ? superSmoother : Number.NaN;
            this.currentValue = published;
            return published;
        }
    }
    /** Enumerates outputs of Ehlers' Elegant Oscillator indicator. */
    export enum ElegantOscillatorOutput {
        /** SuperSmoother-filtered inverse Fisher oscillator value. */
        Value = 0,
    }
    ../znote/inputs/john-ehlers/prepared-for-conversion/elegant-oscillator:
    __pycache__
    description.md
    elegant-oscillator.py
    test_elegant_oscillator.py
    test_testdata.py
    testdata.rs
    testdata.ts
    testdata.zig
    testdata_test.go
    
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux:
    assets
    content.md
    tips
    ✓ • 0ms

## Activity

    $ cat ts/indicators/john-ehlers/elegant-oscillator/params.ts; head -125 ts/indicators/john-ehlers/elegant-oscillator/elegant-oscillator.ts; cat go/indicators/johnehlers/elegantoscillator/params.go; rg -in 'elegant.?oscillator' {go,ts,py}/indicators/{core,factory} {rs,zig}/src/indicators/{core,factory} -g '!*.spec.ts' -g '!*test*' | head -75; sed -n '486,530p;587,604p' readme/indicators/john-ehlers/elegant-oscillator/description.md
    import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
    import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
    import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
    import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';
    
    /** Parameters for Ehlers' Elegant Oscillator indicator (TASC February 2022). */
    export interface ElegantOscillatorParams {
        /** SuperSmoother critical period in bars (>= 1). Fractional values are supported. Default: 20. */
        bandEdge?: number;
    
        /** Bar component used by updateBar(); undefined defaults to Close. */
        barComponent?: BarComponent;
    
        /** Quote component used by updateQuote(); undefined defaults to Mid. */
        quoteComponent?: QuoteComponent;
    
        /** Trade component used by updateTrade(); undefined defaults to Price. */
        tradeComponent?: TradeComponent;
    }
    
    export type Params = ElegantOscillatorParams;
    
    /** Returns Ehlers' February 2022 default parameters. */
    export function defaultParams(): ElegantOscillatorParams {
        return {
            bandEdge: 20,
        };
    }
    
    /** Formats a numeric parameter cleanly without '-0'. */
    export function formatNumber(number: number): string {
        const normalized = Object.is(number, -0) ? 0 : number;
        return String(normalized);
    }
    
    /** Builds the mnemonic string for Elegant Oscillator. */
    export function elegantOscillatorMnemonic(params?: ElegantOscillatorParams): string {
        const bandEdge = params?.bandEdge ?? 20;
        const barComp = params?.barComponent ?? DefaultBarComponent;
        const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
        const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
        const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
        return `elosc(${formatNumber(bandEdge)}${compSuffix})`;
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
    import { ElegantOscillatorOutput } from './output';
    import {
        ElegantOscillatorParams,
        defaultParams,
        elegantOscillatorMnemonic,
        formatNumber,
    } from './params';
    
    export {
        ElegantOscillatorOutput,
        ElegantOscillatorParams,
        defaultParams,
        elegantOscillatorMnemonic,
        formatNumber,
    };
    
    const SQRT_TWO = Math.sqrt(2.0);
    const MIN_BAND_EDGE = 1.0;
    const DERIVATIVE_LAG = 2;
    const RMS_LENGTH = 50;
    const WARMUP_BARS = 51;
    
    const ALLOWED_KEYS = new Set<string>([
        'bandEdge',
        'barComponent',
        'quoteComponent',
        'tradeComponent',
    ]);
    
    /** Immutable diagnostic snapshot of committed internal ELOSC state. */
    export interface ElegantOscillatorState {
        readonly acceptedSamples: number;
        readonly price1: number;
        readonly price2: number;
        readonly rmsCount: number;
        readonly rmsNext: number;
        readonly squares: readonly number[];
        readonly ifish1: number;
        readonly ss1: number;
        readonly ss2: number;
        readonly derivative: number;
        readonly rms: number;
        readonly normalizedDerivative: number;
        readonly inverseFisher: number;
        readonly superSmoother: number;
    }
    
    /** Resolved numeric parameters for ElegantOscillator. */
    export interface ResolvedElegantOscillatorParams {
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
    
    /** Ehlers' Elegant Oscillator (ELOSC). */
    export class ElegantOscillator extends LineIndicator {
        public readonly parameters: ResolvedElegantOscillatorParams;
        private readonly c1: number;
        private readonly c2: number;
        private readonly c3: number;
    
        private count = 0;
        private price1 = 0.0;
        private price2 = 0.0;
        private squares: number[] = new Array<number>(RMS_LENGTH).fill(0.0);
        private rmsCount = 0;
        private rmsNext = 0;
        private ifish1 = 0.0;
        private ss1 = 0.0;
        private ss2 = 0.0;
        private derivative = Number.NaN;
        private rms = Number.NaN;
        private normalizedDerivative = 0.0;
        private inverseFisher = 0.0;
        private superSmoother = 0.0;
        private currentValue = Number.NaN;
    
        public static default(): ElegantOscillator {
            return new ElegantOscillator(defaultParams());
        }
    
        public static fromParams(params?: ElegantOscillatorParams): ElegantOscillator {
            return new ElegantOscillator(params);
        }
    
        public constructor(params?: ElegantOscillatorParams) {
            super();
    
            if (params !== undefined && params !== null) {
                if (typeof params !== 'object' || Array.isArray(params)) {
                    throw new Error('params must be an object');
                }
                for (const key of Object.keys(params)) {
                    if (!ALLOWED_KEYS.has(key)) {
    package elegantoscillator
    
    import (
        "fmt"
    
        "zpano/entities"
        "zpano/indicators/core"
    )
    
    // Params describes parameters to create an instance of Ehlers' Elegant Oscillator indicator.
    //
    // Explicit zero values are NOT substituted with defaults; use [DefaultParams]
    // to obtain Ehlers' February 2022 TASC article settings.
    type Params struct {
        // BandEdge is the SuperSmoother critical period in bars (>= 1). Fractional values are supported. Default: 20.
        BandEdge float64
    
        // BarComponent indicates the component of a bar to use when updating with a bar sample.
        //
        // If zero, DefaultBarComponent (Close) is used and omitted from the mnemonic.
        BarComponent entities.BarComponent
    
        // QuoteComponent indicates the component of a quote to use when updating with a quote sample.
        //
        // If zero, DefaultQuoteComponent (Mid) is used and omitted from the mnemonic.
        QuoteComponent entities.QuoteComponent
    
        // TradeComponent indicates the component of a trade to use when updating with a trade sample.
        //
        // If zero, DefaultTradeComponent (Price) is used and omitted from the mnemonic.
        TradeComponent entities.TradeComponent
    }
    
    // DefaultParams returns a [Params] value populated with Ehlers' February 2022 defaults.
    func DefaultParams() *Params {
        return &Params{
            BandEdge: 20.0,
        }
    }
    
    func formatNumber(number float64) string {
        if number == 0 {
            number = 0
        }
        return fmt.Sprintf("%g", number)
    }
    
    // Mnemonic returns the indicator mnemonic for p.
    func (p Params) Mnemonic() string {
        barComp := p.BarComponent
        if barComp == 0 {
            barComp = entities.DefaultBarComponent
        }
        quoteComp := p.QuoteComponent
        if quoteComp == 0 {
            quoteComp = entities.DefaultQuoteComponent
        }
        tradeComp := p.TradeComponent
        if tradeComp == 0 {
            tradeComp = entities.DefaultTradeComponent
        }
        compSuffix := core.ComponentTripleMnemonic(barComp, quoteComp, tradeComp)
        return fmt.Sprintf("elosc(%s%s)", formatNumber(p.BandEdge), compSuffix)
    }
    rs/src/indicators/core/descriptors.rs:1294:        identifier: ElegantOscillator,
    zig/src/indicators/factory/factory.zig:138:const elosc_mod = @import("../john_ehlers/elegant_oscillator/elegant_oscillator.zig");
    zig/src/indicators/factory/factory.zig:2275:        .elegant_oscillator => blk: {
    zig/src/indicators/factory/factory.zig:2312:            const instance = elosc_mod.ElegantOscillator.init(options) catch return FactoryError.IndicatorInitFailed;
    zig/src/indicators/factory/factory.zig:2313:            const ptr = heapAlloc(elosc_mod.ElegantOscillator, allocator, instance) catch return FactoryError.OutOfMemory;
    zig/src/indicators/factory/factory.zig:2314:            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(elosc_mod.ElegantOscillator) };
    zig/src/indicators/factory/factory.zig:7329:    const elosc_default = try create(allocator, .elegant_oscillator, "");
    zig/src/indicators/factory/factory.zig:7334:    try std.testing.expectEqualStrings("Elegant Oscillator elosc(20)", elosc_meta.description);
    zig/src/indicators/factory/factory.zig:7339:        .elegant_oscillator,
    zig/src/indicators/factory/factory.zig:7349:        create(allocator, .elegant_oscillator,
    zig/src/indicators/factory/factory.zig:7355:        create(allocator, .elegant_oscillator,
    zig/src/indicators/factory/factory.zig:7361:        create(allocator, .elegant_oscillator,
    zig/src/indicators/core/identifier.zig:169:    /// Identifies Ehlers' Elegant Oscillator (ELOSC) indicator.
    zig/src/indicators/core/identifier.zig:170:    elegant_oscillator = 159,
    zig/src/indicators/core/identifier.zig:605:            .elegant_oscillator => "elegantOscillator",
    zig/src/indicators/core/identifier.zig:871:            .{ "elegantOscillator", Identifier.elegant_oscillator },
    rs/src/indicators/core/identifier.rs:191:    /// Identifies Ehlers' Elegant Oscillator (ELOSC) indicator, combining two-bar
    rs/src/indicators/core/identifier.rs:193:    ElegantOscillator = 159,
    rs/src/indicators/core/identifier.rs:619:            Self::ElegantOscillator => "elegantOscillator",
    rs/src/indicators/core/identifier.rs:849:            "elegantOscillator" => Some(Self::ElegantOscillator),
    zig/src/indicators/core/descriptors.zig:224:    .{ .identifier = .elegant_oscillator, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    py/indicators/factory/factory.py:1512:    if identifier == Identifier.ELEGANT_OSCILLATOR:
    py/indicators/factory/factory.py:1516:        from ..john_ehlers.elegant_oscillator.params import default_params
    py/indicators/factory/factory.py:1517:        from ..john_ehlers.elegant_oscillator.elegant_oscillator import ElegantOscillator
    py/indicators/factory/factory.py:1519:            return ElegantOscillator.create_default()
    py/indicators/factory/factory.py:1538:                    f"invalid elegant oscillator parameters: unsupported key {key!r}"
    py/indicators/factory/factory.py:1542:                    f"invalid elegant oscillator parameters: duplicate key {key!r}"
    py/indicators/factory/factory.py:1546:                    f"invalid elegant oscillator parameters: {key!r} cannot be None"
    py/indicators/factory/factory.py:1555:        return ElegantOscillator.create(_apply(default_params(), normalized))
    ts/indicators/core/indicator-identifier.ts:231:    /** Identifies Ehlers' __Elegant Oscillator__ (ELOSC) indicator. */
    ts/indicators/core/indicator-identifier.ts:232:    ElegantOscillator = 159,
    rs/src/indicators/factory/factory.rs:257:use crate::indicators::john_ehlers::elegant_oscillator::{
    rs/src/indicators/factory/factory.rs:258:    ElegantOscillator, ElegantOscillatorParams,
    rs/src/indicators/factory/factory.rs:2982:        Identifier::ElegantOscillator => {
    rs/src/indicators/factory/factory.rs:2984:                return Ok(Box::new(ElegantOscillator::new_default()?));
    rs/src/indicators/factory/factory.rs:2989:            let mut options = ElegantOscillatorParams::default();
    rs/src/indicators/factory/factory.rs:3024:            Ok(Box::new(ElegantOscillator::new(&options)?))
    rs/src/indicators/factory/factory.rs:7120:        let elosc_default = create_indicator(Identifier::ElegantOscillator, "{}").unwrap();
    rs/src/indicators/factory/factory.rs:7124:            "Elegant Oscillator elosc(20)"
    rs/src/indicators/factory/factory.rs:7129:            Identifier::ElegantOscillator,
    rs/src/indicators/factory/factory.rs:7144:                create_indicator(Identifier::ElegantOscillator, bad_elosc_json).is_err(),
    ts/indicators/core/descriptors.ts:274:  [IndicatorIdentifier.ElegantOscillator, desc(IndicatorIdentifier.ElegantOscillator, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    py/indicators/core/identifier.py:260:    # Identifies Ehlers' Elegant Oscillator (ELOSC) indicator, combining two-bar
    py/indicators/core/identifier.py:262:    ELEGANT_OSCILLATOR = 159
    py/indicators/core/descriptors.py:316:    Id.ELEGANT_OSCILLATOR: _d(
    py/indicators/core/descriptors.py:317:        Id.ELEGANT_OSCILLATOR, "John Ehlers", A.STATIC, I.SCALAR_INPUT, V.NO_VOLUME,
    go/indicators/factory/factory.go:94:    "zpano/indicators/johnehlers/elegantoscillator"
    go/indicators/factory/factory.go:1214:    case core.ElegantOscillator:
    go/indicators/factory/factory.go:1216:            return elegantoscillator.NewElegantOscillatorDefault()
    go/indicators/factory/factory.go:1225:        params := elegantoscillator.DefaultParams()
    go/indicators/factory/factory.go:1230:        return elegantoscillator.NewElegantOscillatorParams(params)
    ts/indicators/factory/factory.ts:180:import { ElegantOscillator } from '../john-ehlers/elegant-oscillator/elegant-oscillator.js';
    ts/indicators/factory/factory.ts:717:        case IndicatorIdentifier.ElegantOscillator:
    ts/indicators/factory/factory.ts:718:            if (isEmpty(p)) return ElegantOscillator.default();
    ts/indicators/factory/factory.ts:719:            return ElegantOscillator.fromParams(p as any);
    go/indicators/core/descriptors.go:514:    ElegantOscillator: {
    go/indicators/core/descriptors.go:515:        Identifier: ElegantOscillator, Family: "John Ehlers",
    go/indicators/core/identifier.go:242:    // ElegantOscillator identifies Ehlers' Elegant Oscillator (ELOSC) indicator.
    go/indicators/core/identifier.go:243:    ElegantOscillator Identifier = 160
    go/indicators/core/identifier.go:799:    elegantOscillator                              = "elegantOscillator"
    go/indicators/core/identifier.go:1125:    case ElegantOscillator:
    go/indicators/core/identifier.go:1126:        return elegantOscillator
    go/indicators/core/identifier.go:1618:    case elegantOscillator:
    go/indicators/core/identifier.go:1619:        *i = ElegantOscillator
    The default first available outputs from the master, indices 51–55,
    are
    
    ```text
    -0.0200440670989905
    -0.0874787193077296
    -0.196826335179938
    -0.306653208751874
    -0.356360330069096
    ```
    
    ## Usage and generation
    
    From this folder, run the demonstration and tests:
    
    ```sh
    python3 elegant-oscillator.py
    python3 -m unittest -v test_elegant_oscillator.py
    ```
    
    The `__main__` block embeds the exact 252 `INPUT_CLOSE` values from the copied
    Python input fixture and streams them through a default instance. Regenerate
    all 12 confirmed cases in the five fixture files with
    
    ```sh
    python3 elegant-oscillator.py --generate-reference-data
    ```
    
    The generator checks that the embedded closes equal the copied Python inputs.
    Expected arrays are appended within a marked section; reruns replace only
    that section and preserve inputs, avoiding duplicate arrays.
    
    The requested filename contains a hyphen, so load it by path when embedding:
    
    ```python
    import importlib.util
    import math
    from pathlib import Path
    
    spec = importlib.util.spec_from_file_location(
        "elegant_master", Path("elegant-oscillator.py"))
    master = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(master)
    
    oscillator = master.ElegantOscillator(band_edge=20)
    2. *Traders' Tips, February 2022*, [publisher page](https://www.traders.com/Documentation/FEEDbk_docs/2022/02/TradersTips.html).
       Supplied `tips/tips.md` and platform listings; TradeStation contribution
       credited to John Robinson. Primary code: `tips/code/ElegantOscillator.els`.
    3. PineCoders, Pine v5 contribution: `tips/code/ElegantOscillator.pine`.
    4. Intercontinental Exchange/eSignal, EFS contribution:
       `tips/code/ElegantOscillator.efs`.
    5. Chris Lauber/NinjaTrader, contribution:
       `tips/ninja-trader/EllegantOscillator.cs` (spelling as supplied).
    6. William Golson/MetaStock; Richard Denning/TradersStudio; Petra
       Volkova/Zorro; Gene Geren/Wealth-Lab; Ron McAllister/Excel, other platform
       contributors in the same Tips page and supplied code files.
    
    Paths beginning `tips/` are relative to
    `../../tasc/2022-02-inverse-fisher-transform-redux/`.
    
    The article's further reading, included for provenance rather than as supplied
    chapter content, is:
    
    ✓ • 0ms

## Activity

    $ head -100 ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/content.md; cat ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/code/ElegantOscillator.els; sed -n '530,544p' readme/indicators/john-ehlers/elegant-oscillator/description.md; cat notes/indicators/john-ehlers/ultimate-oscillator/assets/s01.json | head -90; cat notes/indicators/shared/skills/indicator-description/references/step-response.md | head -45
    # Inverse Fisher Transform Redux: An Elegant Oscillator
    
    **John F. Ehlers**
    *Technical Analysis of Stocks & Commodities*, Volume 40, February 2022, pp. 19–23
    
    - **Article URL:** <https://technical.traders.com/archive/article.asp?file=\V40\C02\372EHLE.pdf>
    - **Traders' Tips URL:** <https://www.traders.com/Documentation/FEEDbk_docs/2022/02/TradersTips.html>
    
    ---
    
    Swing traders will welcome the improved timing capability of the indicator presented here, named the "elegant oscillator." It uses the inverse Fisher transform to help you spot reversion-to-the-mean opportunities.
    
    ## First, the Fisher transform
    
    Starting with a conventional amplitude-limited oscillator, like a stochastic or RSI, and scaled to swing between −1 and +1, the purpose of the Fisher transform is to convert the waveshape to one that has a nearly Gaussian probability distribution. The Fisher transform converts the original amplitudes to be scaled in terms of standard deviations. The original waveform actually needs to be limited to swing between −0.999 and +0.999 so the largest outputs are ±3 standard deviations. The swing can be increased to be as large as four standard deviations by limiting the original waveform to swing between −0.9999 and +0.9999. Not limiting the Fisher transform input can easily blow up because of a divide-by-zero error.
    
    I provide a code fragment in EasyLanguage for the Fisher transform in the sidebar below. The interpretation of the transformed waveform is that the further the swing from zero, the higher the probability of reversion to the mean. That is, it enhances the decision capability for swing trading.
    
    ### Fisher Transform Code Fragment (EasyLanguage)
    
    ```easylanguage
    If Wave > .999 Then Wave = .999;
    If Wave < -.999 Then Wave = -.999;
    Fisher = Log( ( 1 + Wave ) / ( 1 - Wave ) ) * .5;
    ```
    
    ## And now, the inverse Fisher transform
    
    As the name implies, the inverse Fisher transform does exactly the opposite. Starting with an oscillator waveform that is widely swinging, the inverse Fisher transform compresses the waveform to one that is limited to swing between −1 and +1. The feature missing in most literature is that the original waveform is assumed to have a nominal Gaussian probability distribution. Therefore, it is good practice to scale the original waveform in terms of standard deviations before applying the inverse Fisher transform.
    
    Scaling the waveform in units of standard deviations is easy. Since an oscillator waveform has a nominal zero mean, the standard deviation is just its root mean square (RMS). The RMS is computed by summing the square of the waveform over a sufficiently large number of samples, and then taking the square root of that sum divided by the number of samples. The normalization is done by dividing the RMS value into the waveform.
    
    Since the inverse Fisher transform compresses the RMS-scaled waveform to swing between −1 and +1 by squishing down the larger swings, it acts as a soft limiter. A soft limiter is preferable to a hard limiter because the severe nonlinearity of a hard limiter introduces significant high-frequency noise components to the waveform that are ultimately difficult to remove by filtering. My new application of the inverse Fisher transform is to act as a soft limiter.
    
    ## Introducing an elegant oscillator
    
    In my May 2021 S&C article, "A Technical Description Of Market Data For Traders," I shared some of my recent research on the nature of market data with a close look at cycle and noise components of market data. Based on that research, I described steps I came up with to model market data more accurately and improve how we capture market timing information in oscillator-type indicators.
    
    An elegant and robust oscillator for trading can be created in three steps:
    
    1. Take the derivative of the data to whiten the spectrum.
    2. Limit the amplitude swings of the derivative to strip the volatility from the timing components.
    3. Integrate the limited waveform. A smoothing filter acts as an integrator. The process of taking the derivative and then the integral recreates the data waveform as a smoothed indicator with a nominal zero mean.
    
    ### The Elegant Oscillator (EasyLanguage Code)
    
    ```easylanguage
    {
      The Elegant Oscillator
      (c) 2021 John F. Ehlers
    }
    
    Inputs:
      BandEdge(20);
    
    Vars:
      Deriv(0), RMS(0), count(0), NDeriv(0), IFish(0),
      a1(0), b1(0), c1(0), c2(0), c3(0), SS(0);
    
    //Take the derivative of prices
    Deriv = Close - Close[2];
    
    //Normalize to standard deviation
    RMS = 0;
    For count = 0 to 49 Begin
      RMS = RMS + Deriv[count]*Deriv[count];
    End;
    
    If RMS <> 0 Then RMS = SquareRoot(RMS / 50);
    NDeriv = Deriv / RMS;
    
    //Compute the Inverse Fisher Transform
    IFish = (ExpValue(2*NDeriv) - 1) / (ExpValue(2*NDeriv) + 1);
    
    //Integrate with SuperSmoother
    a1 = expvalue(-1.414*3.14159 / BandEdge);
    b1 = 2*a1*Cosine(1.414*180 / BandEdge);
    c2 = b1;
    c3 = -a1*a1;
    c1 = 1 - c2 - c3;
    SS = c1*(IFish + IFish[1]) / 2 + c2*SS[1] + c3*SS[2];
    If Currentbar < 3 Then SS = 0;
    
    //Plot the indicator
    Plot1(SS,"SS", red, 4, 4);
    Plot2(0,"ref", black, 1, 1);
    ```
    
    The only input is the BandEdge of the SuperSmoother filter. The default setting of 20 is used to retain cycle components whose wavelengths are longer than the nominal monthly cycle period. After declaring variables, the derivative is taken as the two-bar difference of closing prices. A one-bar difference of sampled data is roughly the equivalent of a derivative in calculus. This whitens the spectrum and removes the zero-frequency component from the prices. A two-bar difference is used because this also provides a zero in the transfer response at the Nyquist frequency, reducing high-frequency noise.
    
    The next step computes the RMS value of *Deriv* using the last 50 values. The number of samples is not critical and 50 is a convenient number because it will not exceed the default "max bars back" limit if the oscillator is used in a strategy. The computation sums the square of the *Deriv* over the last 50 bars, and the RMS value is the SquareRoot of the averaged sum. The RMS value is then divided into the *Deriv* to form *NDeriv*, scaling it in terms of standard deviations. The scaled deviation is then soft-limited in the inverse Fisher transform and then smoothed in my SuperSmoother filter. It is displayed as an oscillator. The BandEdge input of the SuperSmoother can be changed to make the oscillator be either smoother or more reactive.
    
    An example of the elegant oscillator is shown in Figure 1. A comparison of the peaks and valleys of the prices to the peaks and valleys of the elegant oscillator show that it is virtually in sync with the price waveform with little or no lag. The peaks and valleys of the elegant oscillator provide excellent selling and buying opportunities, following the principles of reversion to the mean.
    
    ![Figure 1: An Elegant Oscillator. A comparison of the peaks and valleys of the prices to the peaks and valleys of the elegant oscillator show that it is virtually in sync with the price waveform with little or no lag.](assets/figure-01.png)
    
    ## Hard and soft limiter comparison
    
    Since the inverse Fisher transform is a key part of the elegant oscillator, it is worth examining the difference between its response and the response of a hard limiter. This comparison is made with reference to the code listing given in the sidebar below. The *Deriv* is first soft-limited in the inverse Fisher transform. For simplicity, the integrator in this case is a finite impulse response (FIR) filter with zeros in its transfer response at two-, three-, and four-bar cycle periods. In the second code group, *Deriv* is hard-limited by an amplitude clipper. The hard-limited waveform is also smoothed in an identical FIR filter.
    
    Indicator:  TASC FEB 2022 Elegant Oscillator
    {
        TASC FEB 2022
        The Elegant Oscillator
        (c) 2021 John F. Ehlers
    }
    
    inputs:
        BandEdge(20);
    
    variables:
        Deriv(0), RMS(0), count(0), NDeriv(0), IFish(0),
        a1(0), b1(0), c1(0), c2(0), c3(0), SS(0);
    
    //Take the derivative of prices
    Deriv = Close - Close[2];
    //Normalize to standard deviation
    RMS = 0;
    
    for count = 0 to 49
    begin
        RMS = RMS + Deriv[count]*Deriv[count];
    end;
    
    if RMS <> 0 then
        RMS = SquareRoot(RMS / 50);
    
    NDeriv = Deriv / RMS;
    
    //Compute the Inverse Fisher Transform
    IFish = (ExpValue(2*NDeriv) - 1) / (ExpValue(2*NDeriv) + 1);
    
    //Integrate with SuperSmoother
    a1 = expvalue(-1.414*3.14159 / BandEdge);
    b1 = 2*a1*Cosine(1.414*180 / BandEdge);
    c2 = b1;
    c3 = -a1*a1;
    c1 = 1 - c2 - c3;
    SS = c1*(IFish + IFish[1]) / 2 + c2*SS[1] + c3*SS[2];
    if Currentbar < 3
        then SS = 0;
    
    //Plot the indicator
    Plot1(SS,"SS", red);
    Plot2(0,"ref", black)
    
    
    Indicator:  TASC FEB 2022 Elegant Oscillator
    
    {
        TASC FEB 2022
        Soft And Hard Limiter Comparison
        2021 John F. Ehlers
    }
    
    variables:
        Deriv(0),
        RMS(0),
        count(0),
        NDeriv(0),
        IFish(0),
        Integ(0),
        Clip(0),
        IntegClip(0);
        Deriv = Close - Close[2];
        RMS = 0;
    
    for count = 0 to 49
    begin
        RMS = RMS + Deriv[count]*Deriv[count];
    end;
    
    if RMS <> 0
        then RMS = SquareRoot(RMS / 50);
    
    NDeriv = Deriv / RMS;
    IFish = (ExpValue(2*NDeriv) - 1) / (ExpValue(2*NDeriv) + 1);
    Integ = (IFish + 2*IFish[1] + 3*IFish[2] + 3*IFish[3]
     + 2*IFish[4] + IFish[5]) / 12;
    Clip = Deriv;
    
    if Clip > 1
        then Clip = 1;
    if Clip < -1
        then Clip = -1;
    
    IntegClip = (Clip + 2*Clip[1] + 3*Clip[2] + 3*Clip[3]
     + 2*Clip[4] + Clip[5]) / 12;
    
    Plot1(Integ,"IFish", red);
    Plot2(0,"ref", black, 1, 1);
    Plot3(IntegClip,"Clip", blue);
    oscillator = master.ElegantOscillator(band_edge=20)
    for close in closes:  # Finite closes, oldest to newest.
        output = oscillator.update(close)
        if not math.isnan(output):
            print(output)
    ```
    
    ## Supplied platform differences
    
    | Source | Observed difference or scope |
    | --- | --- |
    | Article / TradeStation | Identical core formulas and fixed RMS=50. Rounded coefficient constants; all-zero RMS division undefined. Fresh-stream full-window masking and neutral-zero normalization are documented master conventions. |
    | TradingView Pine v5 | Full pi and sqrt(2) coefficients support the master precision choice. Exposes RMS length and fractional BandEdge with minimum 2. Missing close delays use current/previous closes; unavailable RMS and recursive values use `nz` fallbacks, producing different startup. |
    | eSignal EFS | Full pi/sqrt(2) coefficients and an explicit zero-normalization branch corroborate those choices. Returns SS plus auxiliary FIR soft/hard comparison outputs, uses platform series/null history, and gates execution by its bar count. |
    | NinjaTrader | Partially sums derivative history during startup but divides by 50. Crucially, its cosine is `1.414*(Math.PI/2)/BandEdge`, half the angle in the article. It is not an interchangeable oracle for the article filter. |
    {
        "description":"ANT one-minute closes · critical period / bandwidth · ULOSC in RMS units",
        "include":"../../../shared/data/ant-settings.json",
        "layout":{"linearView":"line","interpolation":"linear","timeTicksFormat":"%H:%M","pricePaneHeight":255,"indicatorPaneHeight":260,"volumeInPricePane":false},
        "indicators": [
            {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":10,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"10 / 2","color":"#ffb74d","width":1.8,"dash":"5,2"}}},
            {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":20,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"20 / 2","color":"#81e6c0","width":2.2,"horizontals":[{"value":0,"color":"#9ba8b7"}]}}},
            {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":30,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"30 / 2","color":"#b3a5ff","width":1.9,"dash":"10,3"}}}
        ]
    }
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
    ✓ • 0ms

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2022/02/TradersTips.html

## Activity

    $ cat notes/indicators/john-ehlers/ultimate-oscillator/assets/s01.json; cat ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/code/ElegantOscillator.els; sed -n '530,544p' readme/indicators/john-ehlers/elegant-oscillator/description.md; head -12 notes/indicators/shared/skills/indicator-description/references/mathematics.md; sed -n '30,45p' notes/indicators/shared/skills/indicator-description/references/bibliography.md; rg -n 'it\(' ts/indicators/john-ehlers/elegant-oscillator/elegant-oscillator.spec.ts; rg -n 'ANT|sampleCount|warmup' notes/indicators/shared/skills/indicator-description/references/indicator-study.md | head -14
    {
        "description":"ANT one-minute closes · critical period / bandwidth · ULOSC in RMS units",
        "include":"../../../shared/data/ant-settings.json",
        "layout":{"linearView":"line","interpolation":"linear","timeTicksFormat":"%H:%M","pricePaneHeight":255,"indicatorPaneHeight":260,"volumeInPricePane":false},
        "indicators": [
            {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":10,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"10 / 2","color":"#ffb74d","width":1.8,"dash":"5,2"}}},
            {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":20,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"20 / 2","color":"#81e6c0","width":2.2,"horizontals":[{"value":0,"color":"#9ba8b7"}]}}},
            {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":30,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"30 / 2","color":"#b3a5ff","width":1.9,"dash":"10,3"}}}
        ]
    }
    Indicator:  TASC FEB 2022 Elegant Oscillator
    {
        TASC FEB 2022
        The Elegant Oscillator
        (c) 2021 John F. Ehlers
    }
    
    inputs:
        BandEdge(20);
    
    variables:
        Deriv(0), RMS(0), count(0), NDeriv(0), IFish(0),
        a1(0), b1(0), c1(0), c2(0), c3(0), SS(0);
    
    //Take the derivative of prices
    Deriv = Close - Close[2];
    //Normalize to standard deviation
    RMS = 0;
    
    for count = 0 to 49
    begin
        RMS = RMS + Deriv[count]*Deriv[count];
    end;
    
    if RMS <> 0 then
        RMS = SquareRoot(RMS / 50);
    
    NDeriv = Deriv / RMS;
    
    //Compute the Inverse Fisher Transform
    IFish = (ExpValue(2*NDeriv) - 1) / (ExpValue(2*NDeriv) + 1);
    
    //Integrate with SuperSmoother
    a1 = expvalue(-1.414*3.14159 / BandEdge);
    b1 = 2*a1*Cosine(1.414*180 / BandEdge);
    c2 = b1;
    c3 = -a1*a1;
    c1 = 1 - c2 - c3;
    SS = c1*(IFish + IFish[1]) / 2 + c2*SS[1] + c3*SS[2];
    if Currentbar < 3
        then SS = 0;
    
    //Plot the indicator
    Plot1(SS,"SS", red);
    Plot2(0,"ref", black)
    
    
    Indicator:  TASC FEB 2022 Elegant Oscillator
    
    {
        TASC FEB 2022
        Soft And Hard Limiter Comparison
        2021 John F. Ehlers
    }
    
    variables:
        Deriv(0),
        RMS(0),
        count(0),
        NDeriv(0),
        IFish(0),
        Integ(0),
        Clip(0),
        IntegClip(0);
        Deriv = Close - Close[2];
        RMS = 0;
    
    for count = 0 to 49
    begin
        RMS = RMS + Deriv[count]*Deriv[count];
    end;
    
    if RMS <> 0
        then RMS = SquareRoot(RMS / 50);
    
    NDeriv = Deriv / RMS;
    IFish = (ExpValue(2*NDeriv) - 1) / (ExpValue(2*NDeriv) + 1);
    Integ = (IFish + 2*IFish[1] + 3*IFish[2] + 3*IFish[3]
     + 2*IFish[4] + IFish[5]) / 12;
    Clip = Deriv;
    
    if Clip > 1
        then Clip = 1;
    if Clip < -1
        then Clip = -1;
    
    IntegClip = (Clip + 2*Clip[1] + 3*Clip[2] + 3*Clip[3]
     + 2*Clip[4] + Clip[5]) / 12;
    
    Plot1(Integ,"IFish", red);
    Plot2(0,"ref", black, 1, 1);
    Plot3(IntegClip,"Clip", blue);
    oscillator = master.ElegantOscillator(band_edge=20)
    for close in closes:  # Finite closes, oldest to newest.
        output = oscillator.update(close)
        if not math.isnan(output):
            print(output)
    ```
    
    ## Supplied platform differences
    
    | Source | Observed difference or scope |
    | --- | --- |
    | Article / TradeStation | Identical core formulas and fixed RMS=50. Rounded coefficient constants; all-zero RMS division undefined. Fresh-stream full-window masking and neutral-zero normalization are documented master conventions. |
    | TradingView Pine v5 | Full pi and sqrt(2) coefficients support the master precision choice. Exposes RMS length and fractional BandEdge with minimum 2. Missing close delays use current/previous closes; unavailable RMS and recursive values use `nz` fallbacks, producing different startup. |
    | eSignal EFS | Full pi/sqrt(2) coefficients and an explicit zero-normalization branch corroborate those choices. Returns SS plus auxiliary FIR soft/hard comparison outputs, uses platform series/null history, and gates execution by its bar count. |
    | NinjaTrader | Partially sums derivative history during startup but divides by 50. Crucially, its cosine is `1.414*(Math.PI/2)/BandEdge`, half the angle in the article. It is not an interchangeable oracle for the article filter. |
    # Mathematics of a reproducible specification
    
    Introduce the operation in words. Define symbols before using them. Use `$...$` inline and `$$` on separate lines around display equations, with blank lines outside. Keep TeX portable; avoid custom macros and raw HTML around mathematics. Label only equations the reader must find again. Render-check subscripts, minus signs, vertical bars in tables, aligned equations and units.
    
    ## A derivation, not a transcription
    
    Set $t$ to a sample index, $x_t$ to the chosen input and $y_t$ to an output. State whether the latest sample is included. Give the batch definition when useful, derive the streaming recurrence, then identify its initial conditions. Explain what each algebraic step buys. Match the actual code's seed, finite window, rounding, clipping and exceptional branches. Separate a steady-state approximation from an exact finite-history result.
    
    For example, an equally weighted trailing mean of length $N$ has
    
    $$
    y_t=\frac{1}{N}\sum_{k=0}^{N-1}x_{t-k},\qquad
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
    68:    it('matches all 12 reference fixtures across 252 bars', () => {
    110:    it('builds mnemonics, metadata, and descriptor properly', () => {
    186:    it('routes Bar, Scalar, Quote, and Trade entities identically', () => {
    231:    it('enforces warmup invariants, symmetries, NaN/Inf/overflow/reset, and factory', () => {
    32:- Default include: `../../../shared/data/ant-settings.json` from an entry's `assets/`. This fixture describes ANT one-minute closing prices and volumes as `trade` records, including global and US sessions. The shared settings emit the last 2048 records with prior warmup, select 09:15–16:15 on 2026-12-11 in local clock time and mark session boundaries. Distinguish the visible selection from the full data window. Don't assume uninterrupted minutes or quote provenance beyond the fixture. Use `%H:%M` ticks for one day, a date plus time across days.
    33:- `data` accepts `file`, `type`, `delimiter` (usually `;`), `hasHeader`, `key`, `mnemonic`, `description`, `dataTimeZone`, `from`, `to`, `last`, `warmup`. `last` follows the date filters. `warmup: true` feeds earlier rows without emitting them. `layout.selection` only chooses the visible interval. `local` preserves clock labels; specify `UTC`, an offset or an IANA zone deliberately when needed. Never silently reinterpret exchange-local times as UTC instants.
    34:- CSV rows: `trade` = `time;price[;volume]`; `ohlcv`/`bar` = `time;open;high;low;close[;volume]`; `scalar` = `time;value`; `quote` = `time;askPrice;bidPrice[;askSize;bidSize]` (ask first). Use ordered timestamps, dot decimals, `YYYY-MM-DD` or `YYYY-MM-DD HH:MM:SS` as appropriate. Blank and `#`/`//` comment lines are ignored. For candles use actual OHLCV and an appropriate bar view. Do not inherit ANT selections or session annotations for unrelated data.
    66:Default filenames are `study-data.json` and `study-layout.json`. An existing directory or trailing slash puts those names there. A prefix yields `PREFIX-data.json` and `PREFIX-layout.json`. Compare primary timestamps with output arrays, including `null` warmup samples; inspect series keys, pane membership and values before assuming a rendering problem. Change the source settings, not the embedded HTML, and regenerate.
    ✓ • 0ms

## Activity

    $ for file in go/indicators/johnehlers/elegantoscillator/elegantoscillator.go py/indicators/john_ehlers/elegant_oscillator/elegant_oscillator.py rs/src/indicators/john_ehlers/elegant_oscillator/elegant_oscillator.rs zig/src/indicators/john_ehlers/elegant_oscillator/elegant_oscillator.zig; do echo $file; rg -in 'nan\(|inf\(|theta|warmup|rms (>|!=|==)|ifish_sum|ifishSum|\.exp\(|@exp|price - |reset\(|band_?edge.*(20|1\.0)|[Ss]um_?[Ss]quares.*\+' "$file" | head -32; done; cat notes/indicators/shared/data/ant-settings.json | head -42; ls notes/indicators/shared/data; sed -n '274,278p' ts/indicators/core/descriptors.ts; rg -n '^(#|\*\*Figure)|zero lag|timing' ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/content.md | tail -20; ls -d notes/indicators/john-ehlers/elegant-oscillator
    go/indicators/johnehlers/elegantoscillator/elegantoscillator.go
    16:    minBandEdge   = 1.0
    19:    warmupBars    = 51
    23:    return !math.IsNaN(number) && !math.IsInf(number, 0)
    121:    a1 := math.Exp(-angle)
    137:        derivative:   math.NaN(),
    138:        rms:          math.NaN(),
    139:        currentValue: math.NaN(),
    154:func (s *ElegantOscillator) Reset() {
    167:    s.derivative = math.NaN()
    168:    s.rms = math.NaN()
    172:    s.currentValue = math.NaN()
    183:// WarmupBars returns the number of initial unprimed NaN observations (51).
    184:func (s *ElegantOscillator) WarmupBars() int {
    188:    return warmupBars
    212:    return s.samplesSeen > warmupBars
    255:    if math.IsInf(sample, 0) {
    256:        return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
    258:    if math.IsNaN(sample) {
    259:        return math.NaN(), nil
    262:    derivative := math.NaN()
    263:    rms := math.NaN()
    275:            return math.NaN(), errors.New("two-bar price difference must be finite")
    279:            return math.NaN(), errors.New("squared price difference must be finite")
    290:            sumSquares := 0.0 + square
    293:                sumSquares = sumSquares + s.squares[ringIndex]
    296:                return math.NaN(), errors.New("RMS squared sum must be finite")
    305:            if rms != 0.0 {
    308:                    return math.NaN(), errors.New("normalized derivative must be finite")
    312:            exponential := math.Exp(2.0 * normalizedDerivative)
    314:                return math.NaN(), errors.New("inverse Fisher exponential must be finite")
    318:                return math.NaN(), errors.New("inverse Fisher value must be finite")
    325:        ifishSum := inverseFisher + s.ifish1
    py/indicators/john_ehlers/elegant_oscillator/elegant_oscillator.py
    41:DEFAULT_BAND_EDGE: float = 20.0
    42:MIN_BAND_EDGE: float = 1.0
    45:WARMUP_BARS: int = 51
    86:    if math.isinf(numeric):
    134:        a1 = math.exp(-angle)
    181:        self.reset()
    195:    def reset(self) -> None:
    222:    def warmup_bars(self) -> int:
    223:        return WARMUP_BARS
    257:        return self._samples_seen > WARMUP_BARS
    275:        if math.isnan(price):
    289:            derivative = price - self._price2
    304:                sum_squares = 0.0 + square
    307:                    sum_squares = sum_squares + self._squares[ring_index]
    316:                if rms != 0.0:
    321:                exponential = math.exp(2.0 * normalized_derivative)
    331:            ifish_sum = inverse_fisher + self._ifish1
    332:            if not math.isfinite(ifish_sum):
    335:                self._c1 * ifish_sum / 2.0
    358:        published = super_smoother if self._samples_seen > WARMUP_BARS else math.nan
    rs/src/indicators/john_ehlers/elegant_oscillator/elegant_oscillator.rs
    23:const MIN_BAND_EDGE: f64 = 1.0;
    26:const WARMUP_BARS: usize = 51;
    63:            band_edge: 20.0,
    146:        let a1 = (-angle).exp();
    219:    pub fn reset(&mut self) {
    245:    pub fn warmup_bars(&self) -> usize {
    246:        WARMUP_BARS
    284:        if sample.is_nan() {
    316:                let mut sum_squares = 0.0 + square;
    319:                    sum_squares = sum_squares + self.squares[ring_index];
    331:                if rms != 0.0 {
    338:                let exponential = (2.0 * normalized_derivative).exp();
    351:            let ifish_sum = inverse_fisher + self.ifish_1;
    352:            if !ifish_sum.is_finite() {
    355:            super_smoother = self.c1 * ifish_sum / 2.0 + self.c2 * self.ss_1 + self.c3 * self.ss_2;
    378:        let published = if self.samples_seen > WARMUP_BARS {
    396:        self.samples_seen > WARMUP_BARS
    443:    fn assert_close_or_nan(actual: f64, expected: f64, tolerance: f64, context: &str) {
    444:        if expected.is_nan() {
    445:            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
    455:    fn same_float_or_nan(left: f64, right: f64) -> bool {
    456:        (left.is_nan() && right.is_nan()) || left == right
    465:        assert!(same_float_or_nan(actual.price_1, expected.price_1), "{context}");
    466:        assert!(same_float_or_nan(actual.price_2, expected.price_2), "{context}");
    471:                same_float_or_nan(actual.squares[slot], expected.squares[slot]),
    475:        assert!(same_float_or_nan(actual.ifish_1, expected.ifish_1), "{context}");
    476:        assert!(same_float_or_nan(actual.ss_1, expected.ss_1), "{context}");
    477:        assert!(same_float_or_nan(actual.ss_2, expected.ss_2), "{context}");
    478:        assert!(same_float_or_nan(actual.derivative, expected.derivative), "{context}");
    479:        assert!(same_float_or_nan(actual.rms, expected.rms), "{context}");
    481:            same_float_or_nan(actual.normalized_derivative, expected.normalized_derivative),
    485:            same_float_or_nan(actual.inverse_fisher, expected.inverse_fisher),
    zig/src/indicators/john_ehlers/elegant_oscillator/elegant_oscillator.zig
    31:const min_band_edge: f64 = 1.0;
    34:const warmup_bars: usize = 51;
    43:    band_edge: f64 = 20.0,
    119:    derivative: f64 = math.nan(f64),
    120:    rms: f64 = math.nan(f64),
    124:    current_value: f64 = math.nan(f64),
    137:        const a1 = @exp(-angle);
    178:            .derivative = math.nan(f64),
    179:            .rms = math.nan(f64),
    183:            .current_value = math.nan(f64),
    204:    pub fn reset(self: *ElegantOscillator) void {
    214:        self.derivative = math.nan(f64);
    215:        self.rms = math.nan(f64);
    219:        self.current_value = math.nan(f64);
    238:    pub fn warmupBars(self: *const ElegantOscillator) usize {
    240:        return warmup_bars;
    252:        return self.samples_seen > warmup_bars;
    289:        if (math.isInf(sample)) {
    292:        if (math.isNan(sample)) {
    293:            return math.nan(f64);
    296:        var derivative: f64 = math.nan(f64);
    297:        var rms: f64 = math.nan(f64);
    320:                var sum_squares: f64 = 0.0 + square;
    323:                    sum_squares = sum_squares + self.squares[ring_index];
    334:                if (rms != 0.0) {
    341:                const exponential = @exp(2.0 * normalized_derivative);
    354:            const ifish_sum = inverse_fisher + self.ifish_1;
    355:            if (!math.isFinite(ifish_sum)) {
    358:            super_smoother = self.c1 * ifish_sum / 2.0 + self.c2 * self.ss_1 + self.c3 * self.ss_2;
    381:        const published: f64 = if (self.samples_seen > warmup_bars) super_smoother else math.nan(f64);
    433:        .{ .band_edge_value = 1.0, .expected = testdata.expectedBE1() },
    440:        .{ .band_edge_value = 20.0, .expected = testdata.expectedBE20() },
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
    ant-settings.json
    ant.csv
      [IndicatorIdentifier.ElegantOscillator, desc(IndicatorIdentifier.ElegantOscillator, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
        out(0, S.Scalar, R.Oscillator, P.Own),
      ])],
      [IndicatorIdentifier.CyberneticOscillator, desc(IndicatorIdentifier.CyberneticOscillator, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
        out(0, S.Scalar, R.Oscillator, P.Own),
    1:# Inverse Fisher Transform Redux: An Elegant Oscillator
    11:Swing traders will welcome the improved timing capability of the indicator presented here, named the "elegant oscillator." It uses the inverse Fisher transform to help you spot reversion-to-the-mean opportunities.
    13:## First, the Fisher transform
    19:### Fisher Transform Code Fragment (EasyLanguage)
    27:## And now, the inverse Fisher transform
    35:## Introducing an elegant oscillator
    37:In my May 2021 S&C article, "A Technical Description Of Market Data For Traders," I shared some of my recent research on the nature of market data with a close look at cycle and noise components of market data. Based on that research, I described steps I came up with to model market data more accurately and improve how we capture market timing information in oscillator-type indicators.
    42:2. Limit the amplitude swings of the derivative to strip the volatility from the timing components.
    45:### The Elegant Oscillator (EasyLanguage Code)
    97:## Hard and soft limiter comparison
    103:### Soft and Hard Limiter Comparison (EasyLanguage Code)
    150:## Further reading
    160:## BibTeX
    ls: cannot access 'notes/indicators/john-ehlers/elegant-oscillator': No such file or directory
    ✗ (2) • 0ms

## Reasoning

I'm considering adding a controlled ramp for the overshoot at specific intervals, along with a null test to check the results. I'll read more about the naive ramp slope outcomes to understand the peak issues better.

## Activity

    $ sed -n '89,103p;144,151p' ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/content.md; head -25 ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md; head -22 notes/indicators/shared/skills/indicator-description/references/frequency-response.md; rg -n 'angle |angle: |angle =' go/indicators/johnehlers/elegantoscillator/elegantoscillator.go ts/indicators/john-ehlers/elegant-oscillator/elegant-oscillator.ts py/indicators/john_ehlers/elegant_oscillator/elegant_oscillator.py rs/src/indicators/john_ehlers/elegant_oscillator/elegant_oscillator.rs zig/src/indicators/john_ehlers/elegant_oscillator/elegant_oscillator.zig; ls ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/assets; ps -o pid,ppid,stat,comm -u dev | tail -18
    The only input is the BandEdge of the SuperSmoother filter. The default setting of 20 is used to retain cycle components whose wavelengths are longer than the nominal monthly cycle period. After declaring variables, the derivative is taken as the two-bar difference of closing prices. A one-bar difference of sampled data is roughly the equivalent of a derivative in calculus. This whitens the spectrum and removes the zero-frequency component from the prices. A two-bar difference is used because this also provides a zero in the transfer response at the Nyquist frequency, reducing high-frequency noise.
    
    The next step computes the RMS value of *Deriv* using the last 50 values. The number of samples is not critical and 50 is a convenient number because it will not exceed the default "max bars back" limit if the oscillator is used in a strategy. The computation sums the square of the *Deriv* over the last 50 bars, and the RMS value is the SquareRoot of the averaged sum. The RMS value is then divided into the *Deriv* to form *NDeriv*, scaling it in terms of standard deviations. The scaled deviation is then soft-limited in the inverse Fisher transform and then smoothed in my SuperSmoother filter. It is displayed as an oscillator. The BandEdge input of the SuperSmoother can be changed to make the oscillator be either smoother or more reactive.
    
    An example of the elegant oscillator is shown in Figure 1. A comparison of the peaks and valleys of the prices to the peaks and valleys of the elegant oscillator show that it is virtually in sync with the price waveform with little or no lag. The peaks and valleys of the elegant oscillator provide excellent selling and buying opportunities, following the principles of reversion to the mean.
    
    ![Figure 1: An Elegant Oscillator. A comparison of the peaks and valleys of the prices to the peaks and valleys of the elegant oscillator show that it is virtually in sync with the price waveform with little or no lag.](assets/figure-01.png)
    
    ## Hard and soft limiter comparison
    
    Since the inverse Fisher transform is a key part of the elegant oscillator, it is worth examining the difference between its response and the response of a hard limiter. This comparison is made with reference to the code listing given in the sidebar below. The *Deriv* is first soft-limited in the inverse Fisher transform. For simplicity, the integrator in this case is a finite impulse response (FIR) filter with zeros in its transfer response at two-, three-, and four-bar cycle periods. In the second code group, *Deriv* is hard-limited by an amplitude clipper. The hard-limited waveform is also smoothed in an identical FIR filter.
    
    In Figure 2, the resultant waveform using the inverse Fisher transform is plotted in red and the hard-limited waveform is plotted in blue. Clearly, the short-term swings of the blue waveform are much larger than the short-term swings of the red waveform. Therefore, the conclusion is that it is much better to use the inverse Fisher transform as a soft limiter.
    
    ### Soft and Hard Limiter Comparison (EasyLanguage Code)
    *John Ehlers, a Contributing Editor to Stocks & Commodities, is a pioneer in the use of cycles and DSP (digital signal processing) technical analysis. He is president of MESA Software. He can be reached through his website at MESAsoftware.com.*
    
    *The code given in this article is available in the Article Code section of our website, Traders.com.*
    
    *See our Traders' Tips section beginning on page 50 for implementation of John Ehlers' technique in various technical analysis programs and trading platforms. Accompanying program code can be found in the Traders' Tips area at Traders.com.*
    
    ## Further reading
    
    # Traders' Tips: February 2022
    
    **An Elegant Oscillator** by John F. Ehlers
    
    - **Traders' Tips URL:** <https://www.traders.com/Documentation/FEEDbk_docs/2022/02/TradersTips.html>
    
    ---
    
    ## TradeStation
    
    In his article in this issue, "An Elegant Oscillator: Inverse Fisher Transform Redux," author John Ehlers explains how he uses the inverse Fisher transform to create an indicator he calls the *elegant oscillator*. First, he describes the Fisher transform before explaining the inverse Fisher transform, which provides normalization by dividing the root mean square (RMS) value into the derivative data series. Then, with the data scaled in units of standard deviations, the inverse Fisher transform is applied to compress, or "soft limit" the data to values between −1 and +1. This soft-limited data is then applied to a SuperSmoother filter to produce the final elegant oscillator values.
    
    A sample chart is shown in Figure 1.
    
    ![Figure 1: TradeStation. This example TradeStation daily chart shows the S&P 500 index with the indicators applied.](assets/TT-Tradestation.gif)
    
    **Code file:** [ElegantOscillator.els](code/ElegantOscillator.els)
    
    ```easylanguage
    Indicator:  TASC FEB 2022 Elegant Oscillator
    {
        TASC FEB 2022
        The Elegant Oscillator
        (c) 2021 John F. Ehlers
    }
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
    zig/src/indicators/john_ehlers/elegant_oscillator/elegant_oscillator.zig:136:        const angle = @sqrt(@as(f64, 2.0)) * math.pi / params.band_edge;
    zig/src/indicators/john_ehlers/elegant_oscillator/elegant_oscillator.zig:626:    const angle = @sqrt(@as(f64, 2.0)) * math.pi / 20.0;
    py/indicators/john_ehlers/elegant_oscillator/elegant_oscillator.py:133:        angle = SQRT_TWO * PI / band_edge
    rs/src/indicators/john_ehlers/elegant_oscillator/elegant_oscillator.rs:145:        let angle = 2.0_f64.sqrt() * PI / params.band_edge;
    rs/src/indicators/john_ehlers/elegant_oscillator/elegant_oscillator.rs:709:        let angle = 2.0_f64.sqrt() * PI / 20.0;
    ts/indicators/john-ehlers/elegant-oscillator/elegant-oscillator.ts:151:        const angle = (SQRT_TWO * Math.PI) / bandEdge;
    go/indicators/johnehlers/elegantoscillator/elegantoscillator.go:120:    angle := math.Sqrt(2.0) * math.Pi / source.BandEdge
    figure-01.png
    figure-02.png
        PID    PPID STAT COMMAND
          1       0 Ss   codex
          2       1 S    bash
         20       2 R    ps
         21       2 S    tail
    ✓ • 0ms

## Assistant

# Proposed entry: Elegant Oscillator (ELOSC)

**Destination:** `notes/indicators/john-ehlers/elegant-oscillator/`  
**Source:** `readme/indicators/john-ehlers/elegant-oscillator/description.md`  
**Factory identifier:** `elegantOscillator`  
**Default mnemonic:** `elosc(20)`

I've reviewed the research prototype, the locally available original article and TradeStation listing, and the implementations across all five languages. The destination is new, with no existing material to preserve.

## 1. Definition

Introduce the Elegant Oscillator as a dimensionless, nonlinear momentum oscillator that measures the smoothed direction and relative magnitude of recent price changes.

Emphasize three distinguishing properties:

- It differentiates price before smoothing.
- It normalizes movement relative to recent signal energy.
- It compresses extreme observations through the inverse Fisher transform.

The central theme will be **the separation of timing information from amplitude information**, including what that separation preserves and what it discards.

## 2. History and development

Trace the development through Ehlers' publications:

| Publication | Relevance |
|---|---|
| *Using the Fisher Transform* (2002) | Forward transformation |
| *The Inverse Fisher Transform* (2004) | Nonlinear amplitude compression |
| *A Technical Description of Market Data for Traders* (2021) | Spectral whitening and oscillator construction |
| *Inverse Fisher Transform Redux: An Elegant Oscillator* (February 2022) | Original indicator specification |
| *Traders' Tips* (February 2022) | TradeStation reference and platform variants |

Distinguish the mathematical transformation from Ehlers' application of it. Verify predecessor publications before attributing specific developments to them.

Include publication covers only where provenance and reuse permissions can be established.

## 3. Purpose and trading applications

Explain the indicator through observable market behavior:

- Identification of swing peaks and troughs.
- Interpretation of zero crossings.
- Persistence of directional movement.
- Comparison of oscillations across different volatility regimes.
- Distinction between a weakening movement and an actual reversal.

Use the ANT market study to examine both a closely aligned turning point and a misleading or premature indication.

Treat Ehlers' observation of little or no lag as a hypothesis to investigate, not a universal property.

## 4. Intuition

Develop three complementary physical analogies.

**Velocity rather than position.** A two-sample price difference resembles a velocity measurement. Changing the coordinate origin does not change velocity.

**Automatic gain control.** RMS normalization resembles an amplifier that adjusts its sensitivity to recent signal strength. The same absolute movement can produce different readings after quiet and volatile histories.

**Soft saturation and mechanical damping.** The inverse Fisher transform resembles a saturating amplifier, followed by a damped second-order system that suppresses rapid fluctuations.

The conceptual distinction is that a smoother waveform is not necessarily a more accurate representation of price. The oscillator deliberately destroys amplitude information to emphasize timing.

## 5. Parameters

| Parameter | Default | Domain | Interpretation |
|---|---:|---|---|
| `bandEdge` | 20 | Finite real ≥ 1 | SuperSmoother critical period, in samples |
| Derivative lag | 2 | Fixed | Separation between price observations |
| RMS length | 50 | Fixed | Normalization history |

Use **10, 20 and 30** as the principal comparison settings throughout the entry. Include 20.5 in numerical validation to demonstrate fractional-period support.

Explain why BandEdge is neither the RMS window nor the warmup duration.

## 6. Mathematical formulation

### 6.1. Two-sample derivative

$$
d_t=x_t-x_{t-2}
$$

Derive its frequency response, DC and Nyquist zeros, approximate spectral whitening, and the distinction between removing a price level and removing a trend.

### 6.2. RMS normalization

$$
R_t=\sqrt{\frac{1}{50}\sum_{k=0}^{49}d_{t-k}^{2}}
$$

$$
n_t=
\begin{cases}
d_t/R_t,&R_t\ne0,\\
0,&R_t=0.
\end{cases}
$$

Explain RMS versus standard deviation, the inclusion of the current observation, and the resulting bound:

$$
|n_t|\leq\sqrt{50}.
$$

### 6.3. Inverse Fisher transformation

Derive the inverse from the forward Fisher transform:

$$
f_t=\frac{e^{2n_t}-1}{e^{2n_t}+1}=\tanh(n_t).
$$

Explain local linearity, saturation, odd symmetry, decreasing sensitivity and harmonic generation.

Clarify that ELOSC does not first apply the forward Fisher transform.

### 6.4. SuperSmoother

Derive the full-precision coefficients and recurrence:

$$
\begin{aligned}
\theta&=\frac{\sqrt{2}\pi}{P},\\
a_1&=e^{-\theta},\\
c_2&=2a_1\cos\theta,\\
c_3&=-a_1^2,\\
c_1&=1-c_2-c_3,
\end{aligned}
$$

$$
y_t=\frac{c_1(f_t+f_{t-1})}{2}
+c_2y_{t-1}+c_3y_{t-2}.
$$

Explain stability, unity DC gain, smoothing and possible overshoot.

**An important distinction:** the inverse Fisher output is bounded by ±1, but the final oscillator is not explicitly bounded by those limits.

### 6.5. Initialization and exceptional cases

Document the actual library behavior:

- First 51 accepted observations produce `NaN`.
- The first finite output occurs at zero-based index 51.
- The first recurrence uses zero previous limiter and smoother states.
- Zero RMS produces a neutral normalized derivative.
- Missing `NaN` observations do not advance state.
- Reset clears all accumulated history.

Distinguish full-precision library coefficients from the rounded published constants and the prototype's optional article mode.

### 6.6. Invariance and information loss

Prove that, in exact arithmetic, for a constant nonzero scale factor:

$$
\operatorname{ELOSC}(ax+b)
=\operatorname{sgn}(a)\operatorname{ELOSC}(x).
$$

Also derive the steady-state response to a linear ramp:

$$
x_t=a+bt
\quad\Longrightarrow\quad
y_\infty=\operatorname{sgn}(b)\tanh(1).
$$

This provides a useful counterexample to the assumption that persistent directional movement must eventually produce a zero oscillator reading.

## 7. Figure inventory

All studies will use consistent colors and line patterns for BandEdge 10, 20 and 30, with the default emphasized. Price and oscillator values will occupy separate panes.

### Market and controlled experiments

| Stem | Experiment | Input and measurement | Prediction and numerical check |
|---|---|---|---|
| `s01` | Market behavior | ANT one-minute closes, December 11, 2026, 09:15–16:15 local time; shared 2,048-record selection with prior warmup | Compare extrema, zero crossings and false turns across settings. |
| `s02` | Step response | 128 samples at 100, followed by 256 at 110 | Verify two nonzero derivatives, peak excursion, peak delay, ringing and return to zero. |
| `s03` | Sustained trend | 128 samples at 100, followed by 384 rising by 0.1 per sample | Verify convergence to approximately 0.761594, rather than zero. |
| `s04` | Alternating prices | 512 samples alternating between 98 and 102 | Verify exact cancellation by the two-sample derivative after priming. |
| `s05` | Short periodic movement | Sinusoid about 100, amplitude 2, period 8 | Measure suppression of fast oscillations as BandEdge increases. |
| `s06` | Default-period movement | Same input, period 20 | Measure fundamental amplitude and timing relative to price. |
| `s07` | Slow periodic movement | Same input, period 64 | Examine the interaction between differentiation, normalization and smoothing. |
| `s08` | Amplitude invariance | Repeat `s06` with amplitude 4 | Verify that doubling the input amplitude does not double the oscillator. |
| `s09` | Volatility transition | Period 20, amplitude changing from 2 to 8 at sample 512, 1,024 samples total | Measure the temporary normalization imbalance and recovery as the RMS window adapts. |
| `s10` | Mixed periodic movement | Center 100, superimposed periods 8 and 64, amplitude 2 each | Examine nonlinear interaction and whether the shorter component changes the apparent timing of the longer one. |

For stationary periodic studies, use 1,280 observations, zero initial phase, discard the first 640 observations and measure complete cycles over the remaining 640.

### Original explanatory diagrams

| Asset | Purpose |
|---|---|
| `signal-chain.svg` | Price → derivative → RMS normalization → inverse Fisher → SuperSmoother |
| `inverse-fisher.svg` | Identity, hard clipping and hyperbolic tangent on a common normalized input |
| `rms-normalization.svg` | Effect of identical movements following different volatility histories |
| `step-decomposition.svg` | Intermediate stages of the step response, including the recursive tail |
| `linear-components.svg` | Frequency characteristics of the derivative and SuperSmoother separately |
| `periodic-response.svg` | Measured fundamental amplitude and phase across a controlled period sweep |

## 8. Step response

Develop the analytical response before presenting the numerical experiment.

For a positive step following a flat history, the first two normalized derivatives are:

$$
n_{128}=\sqrt{50},\qquad n_{129}=5.
$$

Subsequent derivatives are zero. The smoother receives two nearly saturated positive observations and then relaxes toward equilibrium.

Measure:

- First nonzero output.
- Maximum excursion and its sample offset.
- Negative excursion, if present.
- Return to within 2% of the maximum absolute excursion.
- Residual response after the RMS window becomes flat again.

Since the initial and final oscillator levels coincide, conventional percentage rise-time and step-overshoot measures are inappropriate.

## 9. Frequency response

Separate the analysis into two parts.

**Linear components.** Derive and illustrate the derivative and SuperSmoother transfer functions:

$$
D(z)=1-z^{-2},
$$

$$
H_{SS}(z)=
\frac{(c_1/2)(1+z^{-1})}
{1-c_2z^{-1}-c_3z^{-2}}.
$$

**Complete nonlinear oscillator.** Use empirical periodic responses rather than assigning ELOSC a universal linear transfer function.

Measure fundamental amplitude, phase relative to the input, harmonic content and extrema offsets. Supplement the individual studies with a period sweep from 4 to 128 samples, retaining whole cycles after adequate settling.

Investigate whether Ehlers' observed synchronization occurs over a restricted region of periods rather than uniformly.

## 10. Interpretation and limitations

Reconcile the mathematical and experimental results:

- Normalization reduces sensitivity to absolute amplitude but introduces dependence on recent volatility history.
- Soft limiting reduces extreme movements without eliminating nonlinear distortion.
- A persistent trend can maintain a nonzero reading.
- Alternating prices can disappear completely from the oscillator.
- A turning point requires subsequent observations for confirmation.
- The final output is not a probability, standardized return or guaranteed reversal signal.

Briefly distinguish ELOSC from Ehlers' Ultimate Oscillator, Fisher Transform and standalone SuperSmoother.

## 11. References and appendices

Use APA 7 citations with matching `references.bib` records. The original article and TradeStation listing are available locally; external publisher-link and cover verification remain outstanding.

Proposed appendices:

- **Appendix A — Spectral whitening and the two-sample derivative.**
- **Appendix B — SuperSmoother poles, stability and transient behavior.**
- **Appendix C — Hard and soft limiters.** Explain the original six-tap FIR comparison and its unequal input normalization.
- **Appendix D — Implementation variants and numerical reproducibility.** Cover published constants, initialization, platform differences and the twelve existing reference cases.

## 12. Deliverables and verification

```text
notes/indicators/john-ehlers/elegant-oscillator/
├── readme.md
├── references.bib
└── assets/
    ├── run.sh
    ├── inputs.py
    ├── analysis.py
    ├── figures.py
    ├── s01.json … s10.json
    ├── s01.html … s10.html
    ├── s01.svg … s10.svg
    ├── synthetic input CSV files
    └── explanatory SVG diagrams
```

Generate studies through `istudy`, retain standalone interactive HTML and SVG exports, verify numerical predictions against calculated arrays, inspect rendered figures, and check the existing five-language reference cases to the project's precision target.

**Approval requested:** I recommend proceeding with this outline, ten controlled and market studies, and six explanatory diagrams. Following the skill's approval requirement, no files or figures have been created yet.

## Activity

    $ git status --short; rg --files --hidden notes readme -g AGENTS.md; cat notes/indicators/shared/skills/indicator-description/SKILL.md; ls -la notes/indicators/john-ehlers/elegant-oscillator/ readme/indicators/john-ehlers/elegant-oscillator/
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.16-36-58.account_get-access-token.76.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.16-36-58.account_get-access-token.76.log'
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.16-36-59.version.199.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.16-36-59.version.199.log'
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
    ✗ (-1) • 25m 19s

## User

plwase implement

## Assistant

I’ll check the chart tools and fixtures, then build the approved entry and verify its figures.

## Activity

    $ git status --short; ls -la notes/indicators/john-ehlers/elegant-oscillator; cat notes/indicators/shared/skills/indicator-description/references/{indicator-study,quality-review}.md; cat notes/indicators/shared/skills/indicator-description/templates/run.sh; command -v go zig cargo node chromium; ls go/istudy; ls ~/.npm/_npx/*/node_modules/playwright/package.json; ls ts/node_modules/.bin/{jasmine,tsc}; python3 -c 'import numpy,matplotlib;print(numpy.__version__)'
    ls: cannot access 'notes/indicators/john-ehlers/elegant-oscillator': No such file or directory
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
    /usr/local/bin/go
    /usr/local/bin/zig
    /home/dev/.cargo/bin/cargo
    /home/dev/.nvm/versions/node/v26.13.0/bin/node
    go/istudy
    /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright/package.json
    ts/node_modules/.bin/jasmine
    ts/node_modules/.bin/tsc
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
        import numpy,matplotlib;print(numpy.__version__)
        ^^^^^^^^^^^^^^^^^^^^^^^
    ModuleNotFoundError: No module named 'matplotlib'
    ✗ (1) • 176ms

## Activity

    $ cat notes/indicators/john-ehlers/ultimate-oscillator/assets/{s02.json,s03.json,inputs.py}; head -125 notes/indicators/john-ehlers/ultimate-oscillator/assets/analysis.py; cat notes/indicators/shared/make-study.sh; cat notes/indicators/shared/skills/indicator-description/templates/description.md; cat ts/package.json | head -60; ls ~/.cache/ms-playwright; which convert; rg --files --hidden -g AGENTS.md notes; ls -l go/istudy; ls -la ../znote/inputs/john-ehlers/tasc | rg -i 'fisher|description-of-market'
    {
        "description":"ANT one-minute closes · varying bandwidth · ULOSC in RMS units",
        "include":"s01.json",
        "indicators": [
            {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":20,"bandwidth":1.4}, "outputs":{"0":{"group":"ulosc","mnemonic":"20 / 1.4","color":"#ff96a8","width":1.9,"dash":"5,2"}}},
            {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":20,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"20 / 2","color":"#81e6c0","width":2.2,"horizontals":[{"value":0,"color":"#9ba8b7"}]}}},
            {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":20,"bandwidth":4}, "outputs":{"0":{"group":"ulosc","mnemonic":"20 / 4","color":"#74c3ff","width":1.9,"dash":"10,3"}}}
        ]
    }
    {
        "include":"edges.json",
        "description":"Step at 02:08 (index 128) · varying edge · ULOSC in RMS units",
        "data":{"file":"step-up.csv","type":"scalar","key":"input","mnemonic":"Step 100 to 110","delimiter":";","hasHeader":false},
        "layout":{"nav":false,"interpolation":"linear","timeTicksFormat":"%H:%M","pricePaneHeight":155,"indicatorPaneHeight":270,"margin":{"right":45}}
    }
    from datetime import datetime, timedelta
    from math import cos, tau
    from pathlib import Path
    
    
    def save(name, values):
        start = datetime(2025, 1, 1)
        with Path(f'{name}.csv').open('w', encoding='utf-8') as output:
            for index, value in enumerate(values):
                stamp = start + timedelta(minutes=index)
                output.write(f'{stamp:%Y-%m-%d %H:%M};{value}\n')
    
    
    def tone(index, period):
        return cos(tau * (index % period) / period)
    
    
    save('step-up', [100] * 128 + [110] * 512)
    for periods, amplitude in [((8,), 2), ((25,), 2), ((100,), 2), ((25,), 4), ((8, 25, 100), 2)]:
        name = 'tone-' + '-'.join(map(str, periods)) + f'-a{amplitude}'
        save(name, (100 + amplitude * sum(tone(index, period) for period in periods)
                    for index in range(2000)))
    save('amplitude-step', (100 + (2 if index < 1000 else 6) * tone(index, 25)
                            for index in range(2000)))
    import cmath
    import json
    import math
    import runpy
    from pathlib import Path
    
    from figures import draw
    
    
    def coefficients(period):
        angle = math.sqrt(2) * math.pi / period
        radius = math.exp(-angle)
        feedback = 2 * radius * math.cos(angle)
        return (1 + feedback + radius**2) / 4, feedback, -radius**2
    
    
    def response(edge, width, frequency):
        delay = cmath.exp(-math.tau * 1j * frequency)
    
        def path(period):
            scale, first, second = coefficients(period)
            return scale * (1 - delay)**2 / (1 - first * delay - second * delay**2)
    
        return path(edge * width) - path(edge)
    
    
    def calculate(prices, edge, width):
        def highpass(period):
            scale, first, second = coefficients(period)
            values = [0.0] * 3
            for index in range(3, len(prices)):
                change = prices[index] - 2 * prices[index - 1] + prices[index - 2]
                values.append(scale * change + first * values[-1] + second * values[-2])
            return values
    
        long = highpass(edge * width)
        short = highpass(edge)
        raw = [slow - fast for slow, fast in zip(long, short)]
        rms = [None] * 99
        output = [None] * 99
        divisor = oscillator = 0.0
        for index in range(99, len(prices)):
            total = math.fsum(value**2 for value in raw[index - 99:index + 1])
            if total:
                divisor = math.sqrt(total / 100)
            if divisor:
                oscillator = raw[index] / divisor
            rms.append(divisor)
            output.append(oscillator)
        return long, short, raw, rms, output
    
    
    def projection(values, period):
        return 2 * sum(value * cmath.exp(-math.tau * 1j * (index % period) / period)
                       for index, value in enumerate(values)) / len(values)
    
    
    def study(number, cases, filename):
        html = Path(f's{number:02}.html').read_text(encoding='utf-8')
        data = json.JSONDecoder().raw_decode(html.rsplit('loadFile(', 1)[1])[0]['series']
        records = data['ant' if number <= 2 else 'input']['data']
        prices = [float(row.split(';')[1]) for row in Path(filename).read_text().splitlines()]
        assert prices[-len(records):] == [row.get('price', row.get('value')) for row in records]
        for edge, width in cases:
            key = f'ulosc-{edge}-{width}'.replace('.', '-')
            points = data[key]['data']
            long, short, raw, rms, result = calculate(prices, edge, width)
            expected = result[-len(records):]
            assert len(points) == len(records)
            assert all(point['time'] == record['time'] for point, record in zip(points, records))
            actual = [point['value'] for point in points]
            assert all((left is None) == (right is None) for left, right in zip(expected, actual))
            error = max(abs(left - right) for left, right in zip(expected, actual) if left is not None)
            assert error < 1e-13, (number, key, error)
            print(f's{number:02} {edge}/{width} max chart difference {error:.2g}', end=': ')
            if number <= 2:
                visible = [value for record, value in zip(records, actual)
                           if '2026-12-11T09:15' <= record['time'][:16] <= '2026-12-11T16:15']
                print(len(visible), 'samples, crossings', sum(left * right < 0 for left, right in zip(visible, visible[1:])),
                      'outside ±1', sum(abs(value) > 1 for value in visible), 'range', min(visible), max(visible))
            elif number <= 4:
                tail = actual[128:]
                assert actual[99:128] == [0] * 29 and abs(tail[0] - 10) < 1e-13
                print('negative at', next(offset for offset, value in enumerate(tail) if value < 0),
                      'min', min(tail), 'at', tail.index(min(tail)), 'last 100 peak', max(map(abs, tail[-100:])))
            elif number <= 8:
                period = [8, 25, 100, 25][number - 5]
                gain = response(edge, width, 1 / period)
                amplitude = 4 if number == 8 else 2
                assert abs(projection(raw[-1000:], period) - amplitude * gain) < 1e-12
                assert max(abs(first - second) for first, second in zip(result[1000:1400], result[1600:])) < 1e-12
                print('gain, phase°, RMS, fitted amplitude, range', abs(gain), math.degrees(cmath.phase(gain)),
                      rms[-1], abs(projection(result[-1000:], period)), min(actual), max(actual))
            elif number == 9:
                print('fitted amplitudes at 8, 25, 100', [abs(projection(result[-1000:], period)) for period in (8, 25, 100)])
            else:
                print('peak', max(actual[1000:]), 'at', actual.index(max(actual[1000:])),
                      'RMS at 999, 1000, 1099, 1999', [rms[index] for index in (999, 1000, 1099, 1999)])
    
    
    if __name__ == '__main__':
        fixture = runpy.run_path('../../../../../py/indicators/john_ehlers/ultimate_oscillator/test_testdata.py')
        example = calculate(fixture['INPUT_CLOSE'], 20, 2)
        print('Fixture index 99:', [series[99] for series in example])
        assert abs(example[-1][99] - fixture['EXPECTED_BE20_BW2'][99]) < 1e-13
        edges = [(10, 2), (20, 2), (30, 2)]
        widths = [(20, 1.4), (20, 2), (20, 4)]
        for number, settings in enumerate([edges, widths], 1):
            study(number, settings, '../../../shared/data/ant.csv')
            study(number + 2, settings, 'step-up.csv')
        for number, name in enumerate(['tone-8-a2', 'tone-25-a2', 'tone-100-a2', 'tone-25-a4',
                                       'tone-8-25-100-a2', 'amplitude-step'], 5):
            study(number, edges if number == 9 else [(20, 2)], name + '.csv')
        step = calculate([100] * 128 + [110] * 512, 20, 2)
        for offset in (0, 5, 99, 100, 150, 200, 300, 511):
            print('Step', offset, [series[128 + offset] for series in step[2:]])
        draw(response, edges, widths, [series[128:] for series in step[2:]])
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
    chromium-1228
    chromium_headless_shell-1228
    ffmpeg-1011
    /usr/bin/convert
    -rwxr-xr-x 1 dev dev 9593043 Dec 29 21:11 go/istudy
    drwxr-xr-x   5 dev dev  4096 Jun 18  2026 2004-05-the-inverse-fisher-transform
    drwxr-xr-x   5 dev dev  4096 Jun 17  2026 2021-05-a-technical-description-of-market-data-for-traders
    drwxr-xr-x   4 dev dev  4096 May 24  2026 2022-02-inverse-fisher-transform-redux
    drwxr-xr-x   3 dev dev  4096 Jun 18  2026 20xx-using-the-fisher-transform
    ✓ • 0ms

## Activity

    Searched the web for "Using The Fisher Transform" Ehlers 2002 November site:traders.com

## Activity

    Searched the web for site:store.traders.com "Inverse Fisher Transform Redux" Ehlers 2022 19

## Activity

    Searched the web for site:traders.com "A Technical Description Of Market Data For Traders" 2021 39:05 Ehlers

## Activity

    $ head -10 ../znote/inputs/john-ehlers/tasc/2021-05-a-technical-description-of-market-data-for-traders/content.md; rg -n 'test "' zig/src/indicators/john_ehlers/elegant_oscillator/elegant_oscillator.zig; head -20 py/indicators/john_ehlers/elegant_oscillator/test_elegant_oscillator.py; cat ts/jasmine.json; cat notes/indicators/john-ehlers/ultimate-oscillator/assets/{edges,s06}.json; cat notes/indicators/shared/skills/indicator-description/references/synthetic-data.md | head -24; head -40 notes/indicators/shared/skills/indicator-description/scripts/export-svg.cjs; ls -d /tmp/*katex* ~/.npm/_npx/*/node_modules/katex || :; which apply_patch; wc -l notes/indicators/shared/data/ant.csv
    # A Technical Description Of Market Data For Traders
    
    - **Author:** John F. Ehlers
    - **Publication:** Technical Analysis of Stocks & Commodities, Volume 39, May 2021, pp. 8–14
    - **Article URL:** https://technical.traders.com/archive/article.asp?file=\V39\C05\238EHLE.pdf
    - **Traders' Tips URL:** https://www.traders.com/Documentation/FEEDbk_docs/2021/05/TradersTips.html
    
    ## Summary
    
    *What is the nature of market data? What wisdoms can be gained from studying it? Here is a brief summary of research into the nature of market data, from someone who has spent decades researching it, testing it, and trading it. Included is a technique to detect and demodulate the AM and FM components of cycles, so you can better ensure your timing signals are accurately accounting for the market data.*
    483:test "ElegantOscillator: matches all 12 reference cases across 252 bars" {
    512:test "ElegantOscillator: mnemonic, metadata, and descriptor" {
    563:test "ElegantOscillator: entity adapters and vtable match scalar stream" {
    623:test "ElegantOscillator: warmup invariants, symmetries, NaN/Inf/overflow, and reset" {
    """Tests for Ehlers' Elegant Oscillator indicator."""
    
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
    {
      "spec_dir": "dist",
      "spec_files": ["**/*.spec.js"],
      "helpers": [],
      "stopSpecOnExpectationFailure": false,
      "random": false
    }
    {
        "indicators": [
            {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":10,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"10 / 2","color":"#ffb74d","width":1.8,"dash":"5,2"}}},
            {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":20,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"20 / 2","color":"#81e6c0","width":2.2,"horizontals":[{"value":0,"color":"#9ba8b7"}]}}},
            {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":30,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"30 / 2","color":"#b3a5ff","width":1.9,"dash":"10,3"}}}
        ]
    }
    {
        "include":"s05.json",
        "description":"Period 25 · amplitude 2 · final 200 samples · ULOSC in RMS units",
        "data":{"file":"tone-25-a2.csv","mnemonic":"Period 25, A = 2"}
    }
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
    ls: cannot access '/tmp/*katex*': No such file or directory
    ls: cannot access '/home/dev/.npm/_npx/*/node_modules/katex': No such file or directory
    /home/dev/.codex/tmp/arg0-linux/codex-arg0KtgsAo/apply_patch
    14249 notes/indicators/shared/data/ant.csv
    ✓ • 0ms

## Activity

    $ cd zig && zig build test -Dtest-filter=ElegantOscillator --summary all >/tmp/elosc-zig.log 2>&1; result=$?; head -10 /tmp/elosc-zig.log; exit $result
    error: checking cache failed: manifest_create ReadOnlyFileSystem
    ✗ (2) • 0ms

## Activity

    $ cd rs && cargo test --lib elegant_oscillator 2>&1 | tail -14
        |                   ^^^^^^^^^^
    
    warning: `zpano` (lib test) generated 107 warnings (run `cargo fix --lib -p zpano --tests` to apply 10 suggestions)
        Finished `test` profile [unoptimized + debuginfo] target(s) in 0.02s
         Running unittests src/lib.rs (target/debug/build/zpano/c8f1cd57caebed68/out/zpano-c8f1cd57caebed68)
    
    running 4 tests
    test indicators::john_ehlers::elegant_oscillator::elegant_oscillator::tests::test_mnemonic_metadata_and_descriptor ... ok
    test indicators::john_ehlers::elegant_oscillator::elegant_oscillator::tests::test_entity_routing ... ok
    test indicators::john_ehlers::elegant_oscillator::elegant_oscillator::tests::test_warmup_invariants_symmetries_nan_overflow_reset_and_validation ... ok
    test indicators::john_ehlers::elegant_oscillator::elegant_oscillator::tests::test_reference_fixtures ... ok
    
    test result: ok. 4 passed; 0 failed; 0 ignored; 0 measured; 2424 filtered out; finished in 0.01s
    
    ✓ • 0ms

## Activity

    $ cd go && go test ./indicators/johnehlers/elegantoscillator && go build -o /tmp/elosc-istudy ./cmd/istudy
    ok      zpano/indicators/johnehlers/elegantoscillator    0.004s
    ✓ • 878ms

## Activity

    $ cd zig && zig build test -Dtest-filter=ElegantOscillator --summary all >/tmp/elosc-zig.log 2>&1; result=$?; head -10 /tmp/elosc-zig.log; exit $result
    Build Summary: 73/73 steps succeeded; 9/9 tests passed
    test success
    +- run test success 7ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:152M
    +- run test success 4ms MaxRSS:8M
    |  +- compile test debug native success 572ms MaxRSS:150M
    +- run test success 7ms MaxRSS:6M
    |  +- compile test debug native success 2s MaxRSS:152M
    +- run test success 7ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:150M
    ✓ • 5.51s

## Activity

    $ cat notes/indicators/john-ehlers/ultimate-oscillator/assets/s05.json; head -4 notes/indicators/shared/data/ant.csv; rg -n '^EXPECTED|^INPUT' py/indicators/john_ehlers/elegant_oscillator/test_testdata.py | head -20; head -18 ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md; rg -n 'clipp|spectrum|whiten|derivative' ../znote/inputs/john-ehlers/tasc/2021-05-a-technical-description-of-market-data-for-traders/content.md | head -5; ls /usr/share/nodejs/ | rg 'math|katex'; find /home/dev -name katex.min.js -print -quit 2>/dev/null
    {
        "description":"Period 8 · amplitude 2 · final 200 samples · ULOSC in RMS units",
        "data":{"file":"tone-8-a2.csv","type":"scalar","key":"input","mnemonic":"Period 8, A = 2","delimiter":";","hasHeader":false,"last":200,"warmup":true},
        "layout":{"nav":false,"interpolation":"linear","timeTicksFormat":"%H:%M","pricePaneHeight":160,"indicatorPaneHeight":185,"margin":{"right":45}},
        "indicators":[{"identifier":"ultimateOscillatorEhlers","params":{"bandEdge":20,"bandwidth":2},"outputs":{"0":{"group":"ulosc","mnemonic":"20 / 2","color":"#81e6c0","width":2.2,"horizontals":[{"value":0,"color":"#9ba8b7"}]}}}]
    }
    2026-11-24 04:00;85.11;81518.42554499999
    2026-11-24 04:01;84.93;156138.434709
    2026-11-24 04:02;84.75;5672.846378
    2026-11-24 04:03;84.8086;13476.205041000001
    3:INPUT_CLOSE = [
    32:INPUT_HIGH = [
    61:INPUT_LOW = [
    90:INPUT_OPEN = [
    123:EXPECTED_BE1 = [
    170:EXPECTED_BE2 = [
    217:EXPECTED_BE3 = [
    264:EXPECTED_BE5 = [
    311:EXPECTED_BE8 = [
    358:EXPECTED_BE10 = [
    405:EXPECTED_BE15 = [
    452:EXPECTED_BE20 = [
    499:EXPECTED_BE20_5 = [
    546:EXPECTED_BE30 = [
    593:EXPECTED_BE50 = [
    640:EXPECTED_BE252 = [
    # Traders' Tips: February 2022
    
    **An Elegant Oscillator** by John F. Ehlers
    
    - **Traders' Tips URL:** <https://www.traders.com/Documentation/FEEDbk_docs/2022/02/TradersTips.html>
    
    ---
    
    ## TradeStation
    
    In his article in this issue, "An Elegant Oscillator: Inverse Fisher Transform Redux," author John Ehlers explains how he uses the inverse Fisher transform to create an indicator he calls the *elegant oscillator*. First, he describes the Fisher transform before explaining the inverse Fisher transform, which provides normalization by dividing the root mean square (RMS) value into the derivative data series. Then, with the data scaled in units of standard deviations, the inverse Fisher transform is applied to compress, or "soft limit" the data to values between −1 and +1. This soft-limited data is then applied to a SuperSmoother filter to produce the final elegant oscillator values.
    
    A sample chart is shown in Figure 1.
    
    ![Figure 1: TradeStation. This example TradeStation daily chart shows the S&P 500 index with the indicators applied.](assets/TT-Tradestation.gif)
    
    **Code file:** [ElegantOscillator.els](code/ElegantOscillator.els)
    
    18:Secondly, market data has a pink noise spectrum. Just like light waves, the term *spectrum* means that the data are comprised of cycle components having a wide range of frequencies, or periods. The colors of the spectrum comprise white light. The pink noise spectrum of market data means that the longer cycle periods have a greater amplitude. Without arguing about details, we can use the assumption that market data cycle amplitudes are in direct proportion to their cycle periods as a workable hypothesis. For example, if you look at a chart of daily data, it is not easily discernable from a chart of weekly data if you remove the labels. This being the case, since the horizontal time scale varies 5:1, then it necessarily follows that the vertical amplitude scale must also vary in the ratio 5:1. Therefore, cycle amplitudes statistically increase at the rate of 6 dB per octave.
    26:A high-resolution estimate of the spectrum of market data can be made using the MESA (Maximum Entropy Spectral Analysis) program. The MESA display of the spectrum of the SPY (SPDR S&P 500 ETF) over a period of a year and a half (May 2019–November 2020) is shown in Figure 1. The spectrum display is a heatmap that is synchronous with the candlestick chart above it. The period of the spectrum is scaled from a 12-bar cycle period to a 54-cycle period in the vertical dimension. The intensity of the spectral components range from white hot, through red hot, to ice cold in black. A single fixed-period cycle would be depicted as a horizontal yellow line.
    28:![Figure 1: MESA Spectrum, SPY. A high-resolution estimate of the spectrum of market data is shown for May 2019–November 2020 for SPY. The spectrum display is a heatmap that is synchronous with the candlestick chart above it.](assets/figure-1-mesa-spectrum-spy.png)
    29:**Figure 1: MESA Spectrum, SPY.** A high-resolution estimate of the spectrum of market data is shown for May 2019–November 2020 for SPY. The spectrum display is a heatmap that is synchronous with the candlestick chart above it.
    43:We start our analysis by taking the one-bar difference of the market data. This is analogous to taking the derivative of a continuous function in the calculus. This action has two major results: It places a zero in the transfer response, and it whitens the pink noise spectrum. The zero is easy to understand because the value of the data is the same for the current bar and the previous bar at zero frequency. Now, consider moving away from zero frequency by a very small amount, *e*. Then the output of the difference can be expressed as:
    /home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/katex/dist/katex.min.js
    ✓ • 389ms

## Assistant

I’ll create the ten studies and their reproducible inputs now.

## Activity

    file changes: Completed · 12 changes
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/inputs.py
    from datetime import datetime, timedelta
    from math import cos, tau
    from pathlib import Path
    
    
    def tone(index, period):
        return cos(tau * (index % period) / period)
    
    
    def save(name, values):
        start = datetime(2025, 1, 1)
        with Path(f'{name}.csv').open('w', encoding='utf-8') as output:
            for index, value in enumerate(values):
                stamp = start + timedelta(minutes=index)
                output.write(f'{stamp:%Y-%m-%d %H:%M};{value}\n')
    
    
    if __name__ == '__main__':
        save('step-up', [100] * 128 + [110] * 256)
        save('ramp', [100] * 128 + [100 + index / 10 for index in range(1, 385)])
        save('alternating', [98, 102] * 256)
        for period, amplitude in [(8, 2), (20, 2), (64, 2), (20, 4)]:
            save(f'tone-{period}-a{amplitude}', (100 + amplitude * tone(index, period) for index in range(1280)))
        save('amplitude-step', (100 + (2 if index < 512 else 8) * tone(index, 20) for index in range(1024)))
        save('mixture', (100 + 2 * tone(index, 8) + 2 * tone(index, 64) for index in range(1280)))
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/run.sh
    #!/usr/bin/env bash
    set -euo pipefail
    cd "$(dirname "$0")"
    assets=$PWD
    shared=$(cd "${INDICATOR_SHARED:-../../../shared}" && pwd)
    python3 inputs.py
    charts=()
    for settings in s[0-9][0-9].json; do
        name=${settings%.json}
        "$shared/make-study.sh" "$assets" "$name"
        charts+=("$assets/$name.html")
    done
    python3 -B analysis.py
    if [[ ${1:-} == --svg ]]; then
        node "$shared/skills/indicator-description/scripts/export-svg.cjs" "${charts[@]}"
    fi
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s01.json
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
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s02.json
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
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s03.json
    {
        "include":"s02.json",
        "description":"Ramp from 02:08 · Elegant Oscillator · dimensionless",
        "data":{"file":"ramp.csv","mnemonic":"Ramp +0.1 per sample"}
    }
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s04.json
    {
        "include":"s02.json",
        "description":"Alternating input · final 32 samples · all outputs coincide at zero",
        "data":{"file":"alternating.csv","mnemonic":"Alternating 98 and 102","last":32,"warmup":true}
    }
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s05.json
    {
        "include":"s02.json",
        "description":"Period 8 · final 64 samples · Elegant Oscillator · dimensionless",
        "data":{"file":"tone-8-a2.csv","mnemonic":"Period 8, A = 2","last":64,"warmup":true}
    }
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s06.json
    {
        "include":"s05.json",
        "description":"Period 20 · final 120 samples · Elegant Oscillator · dimensionless",
        "data":{"file":"tone-20-a2.csv","mnemonic":"Period 20, A = 2","last":120}
    }
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s07.json
    {
        "include":"s05.json",
        "description":"Period 64 · final 256 samples · Elegant Oscillator · dimensionless",
        "data":{"file":"tone-64-a2.csv","mnemonic":"Period 64, A = 2","last":256}
    }
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s08.json
    {
        "include":"s06.json",
        "description":"Doubled amplitude · final 120 samples · Elegant Oscillator · dimensionless",
        "data":{"file":"tone-20-a4.csv","mnemonic":"Period 20, A = 4"}
    }
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s09.json
    {
        "include":"s05.json",
        "description":"Amplitude 2 to 8 at 08:32 · Elegant Oscillator · dimensionless",
        "data":{"file":"amplitude-step.csv","mnemonic":"Period 20, A = 2 then 8","last":240},
        "layout":{"selection":{"from":"2025-01-01 07:32","to":"2025-01-01 10:52"}}
    }
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s10.json
    {
        "include":"s07.json",
        "description":"Two tones · final 256 samples · Elegant Oscillator · dimensionless",
        "data":{"file":"mixture.csv","mnemonic":"Periods 8 and 64, A = 2 each"}
    }

## Activity

    $ cd notes/indicators/john-ehlers/elegant-oscillator/assets && apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: s09.json
        @@
        -    "data":{"file":"amplitude-step.csv","mnemonic":"Period 20, A = 2 then 8","last":240},
        +    "data":{"file":"amplitude-step.csv","mnemonic":"Period 20, A = 2 then 8","last":572},
        *** End Patch
        PATCH
        python3 inputs.py && export ISTUDY=/tmp/elosc-istudy && for settings in s??.json; do ../../../shared/make-study.sh "$PWD" "${settings%.json}" || exit; done; python3 -c 'import json,pathlib; data=json.JSONDecoder().raw_decode(pathlib.Path("s01.html").read_text().rsplit("loadFile(",1)[1])[0]["series"]; print([(key,series["data"][0]) for key,series in data.items()])'
    Success. Updated the following files:
    M s09.json
    wrote /tmp/tmp.MG5EkBark4/chart-data.json and /tmp/tmp.MG5EkBark4/chart-layout.json
    wrote /tmp/tmp.WCLZidOs4l/chart-data.json and /tmp/tmp.WCLZidOs4l/chart-layout.json
    wrote /tmp/tmp.vLROnlDu94/chart-data.json and /tmp/tmp.vLROnlDu94/chart-layout.json
    wrote /tmp/tmp.1mD5mfPZ3T/chart-data.json and /tmp/tmp.1mD5mfPZ3T/chart-layout.json
    wrote /tmp/tmp.xlgqstPoEy/chart-data.json and /tmp/tmp.xlgqstPoEy/chart-layout.json
    wrote /tmp/tmp.xEVeY0JFEj/chart-data.json and /tmp/tmp.xEVeY0JFEj/chart-layout.json
    wrote /tmp/tmp.6NbrszatjS/chart-data.json and /tmp/tmp.6NbrszatjS/chart-layout.json
    wrote /tmp/tmp.g0phxvhZyj/chart-data.json and /tmp/tmp.g0phxvhZyj/chart-layout.json
    wrote /tmp/tmp.y5vQYxOjrA/chart-data.json and /tmp/tmp.y5vQYxOjrA/chart-layout.json
    wrote /tmp/tmp.NGUpguDj1L/chart-data.json and /tmp/tmp.NGUpguDj1L/chart-layout.json
    [('ant', {'time': '2026-12-10T08:50:00', 'price': 120, 'volume': 36093.270192}), ('elosc-10', {'time': '2026-12-10T08:50:00', 'value': -0.7474170829237625}), ('elosc-20', {'time': '2026-12-10T08:50:00', 'value': -0.3917145806335891}), ('elosc-30', {'time': '2026-12-10T08:50:00', 'value': -0.19798641156805835})]
    ✓ • 727ms

## Activity

    $ cd notes/indicators/john-ehlers/elegant-oscillator/assets && NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules node ../../../shared/skills/indicator-description/scripts/export-svg.cjs s??.html
    browserType.launch: Target page, context or browser has been closed
    Browser logs:
    
    <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-B21x95 --remote-debugging-pipe --no-startup-window
    <launched> pid=14
    [pid=14][err] [1231/164209.579373:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
    Call log:
      - <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-B21x95 --remote-debugging-pipe --no-startup-window
      - <launched> pid=14
      - [pid=14][err] [1231/164209.579373:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
      - [pid=14] <gracefully close start>
      - [pid=14] <kill>
      - [pid=14] <will force kill>
      - [pid=14] <process did exit: exitCode=null, signal=SIGTRAP>
      - [pid=14] starting temporary directories cleanup
      - [pid=14] finished temporary directories cleanup
      - [pid=14] <gracefully close end>
    
    Check Playwright and Chromium, or use Save SVG in the viewer.
    ✗ (1) • 328ms

## Activity

    $ python3 -m unittest py.indicators.john_ehlers.elegant_oscillator.test_elegant_oscillator; cd ts && npm run build && node --loader ./loader.js node_modules/.bin/jasmine --config=jasmine.json dist/indicators/john-ehlers/elegant-oscillator/elegant-oscillator.spec.js
    .....
    ----------------------------------------------------------------------
    Ran 5 tests in 0.038s
    
    OK
    npm notice run @zpano/ts@1.0.0 build
    npm notice run tsc
    (node:63) ExperimentalWarning: `--experimental-loader` may be removed in the future; instead use `register()`:
    --import 'data:text/javascript,import { register } from "node:module"; import { pathToFileURL } from "node:url"; register("./loader.js", pathToFileURL("./"));'
    (Use `node --trace-warnings ...` to show where the warning was created)
    Started
    ....
    
    
    4 specs, 0 failures
    Finished in 0.239 seconds
    ✓ • 1m 06s

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2022/02/TradersTips.html

## Activity

    Searched the web for site:store.traders.com "Using The Fisher Transform" Ehlers November 2002

## Activity

    Searched the web for site:store.traders.com "Inverse Fisher Transform Redux" 40 Ehlers

## Activity

    $ cd notes/indicators/john-ehlers/elegant-oscillator/assets && NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules node ../../../shared/skills/indicator-description/scripts/export-svg.cjs s??.html
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s02.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s03.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s04.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s05.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s06.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s07.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s08.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s09.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s10.svg
    ✓ • 2.93s

## Activity

    $ head -20 ../znote/inputs/john-ehlers/tasc/{20xx-using-the-fisher-transform,2004-05-the-inverse-fisher-transform}/content.md; rg -in 'fisher transform' notes/indicators/john-ehlers -g '*.bib' | head -15; rg -n 'John Robinson|PineCoders|MetaStock|NinjaTrader' ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md | head -16; python3 - <<'PY'
        import json,pathlib
        for file in sorted(pathlib.Path('notes/indicators/john-ehlers/elegant-oscillator/assets').glob('s??.html')):
         data=json.JSONDecoder().raw_decode(file.read_text().rsplit('loadFile(',1)[1])[0]['series'];print(file.stem,len(data['elosc-20']['data']),data['elosc-20']['data'][0]);
         if file.stem=='s01':
          rows=[(row['time'][11:16],row['price'],*[data['elosc-'+str(edge)]['data'][idx]['value'] for edge in (10,20,30)]) for idx,row in enumerate(data['ant']['data']) if '2026-12-11T09:15'<=row['time']<'2026-12-11T16:16'];
          for idx,row in enumerate(rows[1:-1],1):
           if (row[3]-rows[idx-1][3])*(row[3]-rows[idx+1][3])>0 and abs(row[3])>.38 or idx%20==0: print(row[0],*(round(value,4) for value in row[1:]))
        PY
    head: cannot open '../znote/inputs/john-ehlers/tasc/20xx-using-the-fisher-transform/content.md' for reading: No such file or directory
    ==> ../znote/inputs/john-ehlers/tasc/2004-05-the-inverse-fisher-transform/content.md <==
    # The Inverse Fisher Transform
    
    - **Author:** John F. Ehlers
    - **Publication:** Technical Analysis of STOCKS & COMMODITIES, Volume 22, May 2004, pp. 38–42
    - **Article URL:** [Article PDF](https://technical.traders.com/archive/article.asp?file=\V22\C05\095EHLR.pdf)
    - **Traders' Tips URL:** [Traders' Tips, May 2004](http://traders.com/Documentation/FEEDbk_docs/2004/05/TradersTips/TradersTips.html)
    
    ---
    
    ## The Inverse Fisher Helps Clear The Way
    
    How often have you been indecisive about entering or exiting a trade? Here's one way to get a clear indication.
    
    The purpose of technical indicators is to help time your decisions to buy or sell. Ideally, their signals should be clear and unequivocal, but more often than not you will find yourself crossing your fingers before pulling the trigger. Even if you have placed only a few trades, you will have experienced this.
    
    ## Inverse Fisher Transform
    
    In this article I will show you a way to program your oscillator-type indicators to give clear, black-and-white indications of when to buy or sell. I will do this by using the inverse Fisher transform to alter the probability distribution function (PDF) of your indicators.
    
    In the past, I have noted that the PDF of price and indicators do not have a Gaussian, or normal, probability distribution. A Gaussian PDF is the familiar bell-shaped curve in which the long "tails" mean that wide deviations from the mean do not occur frequently. The Fisher transform can be applied to almost any normalized dataset to make the resulting PDF nearly Gaussian, with the result that the turning points are sharply peaked and easy to identify. The Fisher transform is defined by the equation:
    114:—John Robinson, TradeStation Securities, Inc. www.TradeStation.com
    128:## MetaStock
    130:Here is the MetaStock formula implementing the elegant oscillator indicator.
    151:—William Golson, MetaStock Technical Support, www.MetaStock.com
    159:The indicator is available on TradingView from the PineCodersTASC account: https://tradingview.com/u/PineCodersTASC/#published-scripts
    171:// Provided By: PineCoders, for tradingview.com
    206:—PineCoders, for TradingView, https://tradingview.com
    273:## NinjaTrader
    275:The EllegantOscillator and HardAndSoftLimiter indicators as presented in John Ehlers' article in this issue can be imported into NinjaTrader 8.
    279:![Figure 5: NinjaTrader. The EllegantOscillator and HardAndSoftLimiter are displayed on a daily SPY chart from May 2020 to May 2021.](assets/TT-Ninja.gif)
    283:—Chris Lauber, NinjaTrader, LLC, www.ninjatrader.com
    s01 2048 {'time': '2026-12-10T08:50:00', 'value': -0.3917145806335891}
    09:19 118.48 0.4886 0.5663 0.4014
    09:35 116.52 -0.6413 -0.3422 -0.2601
    09:39 115.075 -0.8414 -0.7074 -0.546
    09:53 118 0.654 0.635 0.4338
    09:55 117.8597 0.0851 0.4622 0.436
    10:15 118.66 0.2602 0.2452 0.1811
    10:33 120.06 0.4985 0.436 0.3603
    10:35 119.48 -0.3144 0.1734 0.254
    10:55 119.9814 0.2107 0.1301 0.0946
    11:15 118.825 -0.7379 -0.3431 -0.2071
    11:35 119.28 0.0852 -0.0667 -0.009
    11:47 117.625 -0.6772 -0.6409 -0.4558
    11:55 118.23 0.3962 0.2584 0.0007
    12:12 118.765 0.4845 0.5563 0.3872
    12:15 118.465 -0.4104 0.1535 0.2607
    12:23 117.767 -0.4456 -0.5062 -0.3207
    12:35 117.585 0.1912 0.222 0.0253
    12:55 117.805 0.0957 -0.0794 -0.0673
    13:14 118.07 0.566 0.4701 0.3082
    13:15 117.88 0.2676 0.411 0.3124
    13:25 118.56 0.6277 0.5168 0.4101
    13:35 118.6336 0.21 0.1619 0.1894
    13:45 119.27 0.7168 0.5263 0.3958
    13:52 119.69 0.5817 0.4702 0.4434
    13:55 119.58 -0.0362 0.2651 0.3531
    14:15 119.48 0.1929 0.1 -0.01
    14:35 120.6307 0.2798 0.1096 0.1407
    14:55 121.305 0.6779 0.3004 0.1804
    14:59 121.38 0.3806 0.4402 0.329
    15:15 120.3716 -0.7306 -0.5002 -0.347
    15:16 120.425 -0.707 -0.546 -0.4019
    15:30 119.64 -0.6561 -0.4933 -0.3366
    15:35 119.9763 0.126 -0.0817 -0.1814
    15:43 121.0754 0.6393 0.599 0.3853
    15:55 121.295 -0.0224 0.0112 0.1493
    s02 384 {'time': '2025-01-01T00:00:00', 'value': None}
    s03 512 {'time': '2025-01-01T00:00:00', 'value': None}
    s04 32 {'time': '2025-01-01T08:00:00', 'value': 0}
    s05 64 {'time': '2025-01-01T20:16:00', 'value': 0.025094290726327365}
    s06 120 {'time': '2025-01-01T19:20:00', 'value': 0.6830088398890712}
    s07 256 {'time': '2025-01-01T17:04:00', 'value': 0.5314188048281083}
    s08 120 {'time': '2025-01-01T19:20:00', 'value': 0.6830088398890709}
    s09 572 {'time': '2025-01-01T07:32:00', 'value': -0.6329104846050084}
    s10 256 {'time': '2025-01-01T17:04:00', 'value': 0.07530052578464708}
    ✓ • 39ms

## Activity

    Opened https://store.traders.com/v2011usingfis.html

## Activity

    Searched the web for site:store.traders.com "Using The Fisher Transform" 2002 Ehlers

## Activity

    Searched the web for site:store.traders.com "Inverse Fisher Transform Redux" Ehlers 40:02 2022

## Activity

    Searched the web for site:store.traders.com "Technical Description" 39:05 Ehlers 2021 238EHLE

## Assistant

All five ports passed targeted tests. I’ll now check the chart values independently and measure the oscillator’s timing.

## Activity

    $ cd notes/indicators/john-ehlers/elegant-oscillator/assets && apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: analysis.py
        +import cmath
        +import json
        +import math
        +import runpy
        +from pathlib import Path
        +
        +from inputs import tone
        +
        +
        +EDGES = (10, 20, 30)
        +
        +
        +def coefficients(edge, printed=False):
        +    angle = (1.414 if printed else math.sqrt(2)) * math.pi / edge
        +    radius = math.exp(-1.414 * 3.14159 / edge if printed else -angle)
        +    first = 2 * radius * math.cos(angle)
        +    second = -radius * radius
        +    return 1 - first - second, first, second
        +
        +
        +def calculate(prices, edge, printed=False):
        +    feed, first, second = coefficients(edge, printed)
        +    change = [None, None] + [new - old for old, new in zip(prices, prices[2:])]
        +    rms = [None] * 51
        +    limited = [0.0] * 51
        +    result = [0.0] * 51
        +    for index in range(51, len(prices)):
        +        energy = math.fsum(value * value for value in change[index - 49:index + 1])
        +        rms.append(math.sqrt(energy / 50))
        +        limited.append(math.tanh(change[index] / rms[-1]) if rms[-1] else 0.0)
        +        result.append(feed * (limited[-1] + limited[-2]) / 2 + first * result[-1] + second * result[-2])
        +    result[:51] = [None] * 51
        +    return change, rms, limited, result
        +
        +
        +def projection(values, period, harmonic=1):
        +    assert len(values) % period == 0
        +    weights = [cmath.exp(-1j * math.tau * harmonic * index / period) for index in range(period)]
        +    return 2 * sum(value * weights[index % period] for index, value in enumerate(values)) / len(values)
        +
        +
        +def fixtures():
        +    data = runpy.run_path('../../../../../py/indicators/john_ehlers/elegant_oscillator/test_testdata.py')
        +    prices = data['INPUT_CLOSE']
        +    for edge in (1, 2, 3, 5, 8, 10, 15, 20, 20.5, 30, 50, 252):
        +        expected = data['EXPECTED_BE' + str(edge).replace('.', '_')]
        +        values = calculate(prices, edge)[-1]
        +        assert len(expected) == len(values) == 252 and all(map(math.isnan, expected[:51]))
        +        error = max(abs(left - right) for left, right in zip(expected[51:], values[51:]))
        +        assert error < 1e-13, (edge, error)
        +    stages = calculate(prices, 20)
        +    rounded = calculate(prices, 20, True)[-1]
        +    print('Fixture at 51:', [stage[51] for stage in stages])
        +    print('Printed constants, maximum change:', max(abs(left - right) for left, right in zip(stages[-1][51:], rounded[51:])))
        +
        +
        +def check_study(number, filename):
        +    html = Path(f's{number:02}.html').read_text(encoding='utf-8')
        +    series = json.JSONDecoder().raw_decode(html.rsplit('loadFile(', 1)[1])[0]['series']
        +    rows = series['ant' if number == 1 else 'input']['data']
        +    source = [line.split(';') for line in Path(filename).read_text().splitlines()]
        +    prices = [float(row[1]) for row in source]
        +    assert prices[-len(rows):] == [row.get('price', row.get('value')) for row in rows]
        +    assert all(row['time'] == raw[0].replace(' ', 'T') + ':00' for row, raw in zip(rows, source[-len(rows):]))
        +    results = {}
        +    for edge in EDGES:
        +        points = series[f'elosc-{edge}']['data']
        +        assert len(rows) == len(points) and all(row['time'] == point['time'] for row, point in zip(rows, points))
        +        change, rms, limited, values = calculate(prices, edge)
        +        actual = [point['value'] for point in points]
        +        pairs = list(zip(actual, values[-len(rows):]))
        +        assert all((left is None) == (right is None) for left, right in pairs)
        +        error = max(abs(left - right) for left, right in pairs if left is not None)
        +        assert error < 1e-13, (number, edge, error)
        +        results[edge] = values
        +        print(f's{number:02} P={edge} max error {error:.2g}', end=': ')
        +        if number == 1:
        +            visible = [point for point in points if '2026-12-11T09:15' <= point['time'] < '2026-12-11T16:16']
        +            print('zero crossings', sum(left['value'] * right['value'] < 0 for left, right in zip(visible, visible[1:])))
        +        elif number == 2:
        +            tail = values[128:]
        +            assert change[128:130] == [10, 10] and rms[179] == 0 and not any(values[51:128])
        +            settle = 1 + max(index for index, value in enumerate(tail) if abs(value) > 0.02 * max(tail))
        +            print('first, peak, offset, trough, offset, settle, at +51:', tail[0], max(tail), tail.index(max(tail)),
        +                  min(tail), tail.index(min(tail)), settle, tail[51])
        +        elif number == 3:
        +            assert abs(values[-1] - math.tanh(1)) < 1e-13
        +            print('peak, offset, last:', max(values[128:]), values.index(max(values[128:])) - 128, values[-1])
        +        elif number == 4:
        +            assert not any(values[51:])
        +            print('zero throughout')
        +        elif number == 9:
        +            reference = calculate([100 + 2 * tone(index, 20) for index in range(1024)], edge)[-1]
        +            differences = [abs(left - right) for left, right in zip(values[512:], reference[512:])]
        +            print('RMS at 511, 512, 563:', *(rms[index] for index in (511, 512, 563)),
        +                  'max deviation, offset, last offset > 0.001:', max(differences), differences.index(max(differences)),
        +                  max(index for index, value in enumerate(differences) if value > 0.001))
        +        else:
        +            periods = {5: (8,), 6: (20,), 7: (64,), 8: (20,), 10: (8, 64)}[number]
        +            for period in periods:
        +                component = projection(values[640:], period)
        +                peak = max(range(period), key=lambda index: values[640 + index])
        +                print('period, amplitude, phase°, 3rd, peak offset:', period, abs(component),
        +                      math.degrees(cmath.phase(component)), abs(projection(values[640:], period, 3)),
        +                      (peak + period // 2) % period - period // 2)
        +    return results
        +
        +
        +def sweep():
        +    curves = {edge: [] for edge in EDGES}
        +    for period in range(4, 129):
        +        count = period * math.ceil(640 / period)
        +        prices = [100 + 2 * tone(index, period) for index in range(2 * count)]
        +        for edge in EDGES:
        +            output = calculate(prices, edge)[-1][count:]
        +            assert max(abs(left - right) for left, right in zip(output, output[period:])) < 1e-13
        +            component = projection(output, period)
        +            curves[edge].append((period, abs(component), math.degrees(cmath.phase(component))))
        +    for edge, points in curves.items():
        +        print('Closest to zero phase:', edge, min(points, key=lambda point: abs(point[2])))
        +    return curves
        +
        +
        +if __name__ == '__main__':
        +    fixtures()
        +    files = ['../../../shared/data/ant', 'step-up', 'ramp', 'alternating', 'tone-8-a2', 'tone-20-a2',
        +             'tone-64-a2', 'tone-20-a4', 'amplitude-step', 'mixture']
        +    studies = {number: check_study(number, name + '.csv') for number, name in enumerate(files, 1)}
        +    for edge in EDGES:
        +        assert max(abs(left - right) for left, right in zip(studies[6][edge][51:], studies[8][edge][51:])) < 1e-13
        +    curves = sweep()
        +    from figures import draw
        +    draw(coefficients, calculate, curves)
        *** End Patch
        PATCH
        python3 -B analysis.py
    Success. Updated the following files:
    A analysis.py
    Fixture at 51: [-1.6850000000000023, 3.0144822109277736, -0.5072115535441463, -0.02004406709899048]
    Printed constants, maximum change: 0.00013560900470693804
    s01 P=10 max error 4.4e-16: zero crossings 61
    s01 P=20 max error 1e-15: zero crossings 37
    s01 P=30 max error 1e-15: zero crossings 21
    s02 P=10 max error 0: first, peak, offset, trough, offset, settle, at +51: 0.12659721816291514 0.537497426811072 2 -0.023210554605823552 9 12 -1.4310140333270824e-10
    s02 P=20 max error 0: first, peak, offset, trough, offset, settle, at +51: 0.03951810253771099 0.28017413301973826 4 -0.01215263801453805 18 23 -1.0254997030274783e-05
    s02 P=30 max error 0: first, peak, offset, trough, offset, settle, at +51: 0.018913411308586956 0.1889732139931333 5 -0.00816389444728207 27 34 0.00029682514529241137
    s03 P=10 max error 4.4e-16: peak, offset, last: 1.0403301512288856 6 0.7615941559557683
    s03 P=20 max error 5.6e-16: peak, offset, last: 1.0249895955097625 12 0.7615941559557647
    s03 P=30 max error 0: peak, offset, last: 1.0047321376064033 18 0.7615941559557663
    s04 P=10 max error 0: zero throughout
    s04 P=20 max error 0: zero throughout
    s04 P=30 max error 0: zero throughout
    s05 P=10 max error 5.6e-17: period, amplitude, phase°, 3rd, peak offset: 8 0.5145943697142222 -43.367294218147045 0.0042313766461264625 1
    s05 P=20 max error 1.2e-16: period, amplitude, phase°, 3rd, peak offset: 8 0.1508241240674853 -80.05522486638648 0.0010605907745480044 2
    s05 P=30 max error 1.3e-16: period, amplitude, phase°, 3rd, peak offset: 8 0.06771460733207335 -91.35288210647869 0.0004714392238078582 2
    s06 P=10 max error 2.2e-16: period, amplitude, phase°, 3rd, peak offset: 20 0.9513382132678355 36.34232656897474 0.04293329859642354 -2
    s06 P=20 max error 0: period, amplitude, phase°, 3rd, peak offset: 20 0.6934025870528892 -9.668633502051431 0.011674096778525203 1
    s06 P=30 max error 0: period, amplitude, phase°, 3rd, peak offset: 20 0.398267286908816 -39.95430672963807 0.005214069616265037 2
    s07 P=10 max error 6.7e-16: period, amplitude, phase°, 3rd, peak offset: 64 0.9876422279308146 75.89300565110601 0.10858878803193402 -15
    s07 P=20 max error 4.4e-16: period, amplitude, phase°, 3rd, peak offset: 64 0.9832593341085913 62.771600530760196 0.08350919512278268 -13
    s07 P=30 max error 6.7e-16: period, amplitude, phase°, 3rd, peak offset: 64 0.9649183101867206 48.58464166601668 0.05017121134661499 -9
    s08 P=10 max error 2.2e-16: period, amplitude, phase°, 3rd, peak offset: 20 0.9513382132678355 36.34232656897475 0.04293329859642395 -2
    s08 P=20 max error 9.4e-16: period, amplitude, phase°, 3rd, peak offset: 20 0.6934025870528893 -9.668633502051453 0.011674096778525316 1
    s08 P=30 max error 3.9e-16: period, amplitude, phase°, 3rd, peak offset: 20 0.398267286908816 -39.95430672963806 0.005214069616265009 2
    s09 P=10 max error 5e-16: RMS at 511, 512, 563: 0.8740320488976426 1.077503624970796 3.4961281955905683 max deviation, offset, last offset > 0.001: 0.8052565993530186 2 52
    s09 P=20 max error 7.8e-16: RMS at 511, 512, 563: 0.8740320488976426 1.077503624970796 3.4961281955905683 max deviation, offset, last offset > 0.001: 0.3993216003019127 3 54
    s09 P=30 max error 6.9e-16: RMS at 511, 512, 563: 0.8740320488976426 1.077503624970796 3.4961281955905683 max deviation, offset, last offset > 0.001: 0.2579767510224424 5 50
    s10 P=10 max error 1.7e-16: period, amplitude, phase°, 3rd, peak offset: 8 0.5092190187416356 -43.3543340619897 0.004058132689092316 1
    period, amplitude, phase°, 3rd, peak offset: 64 0.10002795736970768 73.0534720580211 2.1167989291483347e-05 -15
    s10 P=20 max error 1.7e-16: period, amplitude, phase°, 3rd, peak offset: 8 0.1492486451083083 -80.0422647102291 0.0010171673315546221 2
    period, amplitude, phase°, 3rd, peak offset: 64 0.09958405986916859 59.932066937675316 1.62790448272093e-05 -14
    s10 P=30 max error 2.6e-16: period, amplitude, phase°, 3rd, peak offset: 8 0.06700727394134286 -91.33992195032134 0.0004521372321715527 2
    period, amplitude, phase°, 3rd, peak offset: 64 0.09772648927620471 45.74510807293179 9.780233150933846e-06 -6
    Closest to zero phase: 10 (12, 0.7977671180205257, -2.5452504462612766)
    Closest to zero phase: 20 (22, 0.7561727354019597, -0.4365887844163426)
    Closest to zero phase: 30 (32, 0.7366259821605673, -0.6104895776864661)
    Traceback (most recent call last):
      File "/home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/analysis.py", line 132, in <module>
        from figures import draw
    ModuleNotFoundError: No module named 'figures'
    ✗ (1) • 2.42s

## Activity

    $ ls ../znote/inputs/john-ehlers/tasc/20xx-using-the-fisher-transform; rg -n 'Using [tT]he Fisher Transform' ../znote/inputs/john-ehlers/tasc/{2004-05-the-inverse-fisher-transform,2022-02-inverse-fisher-transform-redux}/content.md; rg -n 'NDeriv|1.414|Math.PI' ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/{tips.md,ninja-trader/EllegantOscillator.cs} | head -22; which rsvg-convert; python3 -c 'import cairosvg,PIL'; head -c 440 notes/indicators/john-ehlers/elegant-oscillator/assets/s09.svg; cd notes/indicators/john-ehlers/elegant-oscillator/assets && python3 -B - <<'PY'
        import json,pathlib
        series=json.JSONDecoder().raw_decode(pathlib.Path('s01.html').read_text().rsplit('loadFile(',1)[1])[0]['series'];
        for index,row in enumerate(series['ant']['data']):
         stamp=row['time'][11:16]
         if row['time'][:10]=='2026-12-11' and ('09:36'<=stamp<='09:45' or '13:22'<=stamp<='13:31' or '13:44'<=stamp<='13:53' or '15:26'<=stamp<='15:35'):
          print(stamp,row['price'],*[round(series['elosc-'+str(edge)]['data'][index]['value'],4) for edge in (10,20,30)])
        PY
    mesa
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/content.md:152:- Ehlers, John F. [2002]. "Using the Fisher Transform," *Technical Analysis of Stocks & Commodities*, Volume 20: October.
    ../znote/inputs/john-ehlers/tasc/2004-05-the-inverse-fisher-transform/content.md:107:- Ehlers, John F. [2002]. "Using The Fisher Transform," *Technical Analysis of STOCKS & COMMODITIES*, Volume 20, November.
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md:31:    Deriv(0), RMS(0), count(0), NDeriv(0), IFish(0),
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md:47:NDeriv = Deriv / RMS;
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md:50:IFish = (ExpValue(2*NDeriv) - 1) / (ExpValue(2*NDeriv) + 1);
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md:53:a1 = expvalue(-1.414*3.14159 / BandEdge);
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md:54:b1 = 2*a1*Cosine(1.414*180 / BandEdge);
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md:79:    NDeriv(0),
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md:95:NDeriv = Deriv / RMS;
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md:96:IFish = (ExpValue(2*NDeriv) - 1) / (ExpValue(2*NDeriv) + 1);
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md:142:a1:= Exp(-1.414*3.14159 / pds);
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md:143:b1:= 2*a1*Cos(1.414*180 / pds);
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md:316:  var NDeriv = Derivs[0]/RMS;
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md:317:  vars IFishs = series(FisherInv(&NDeriv));
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md:389:    Dim NDeriv As BarArray
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md:402:        NDeriv = 0
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md:421:    NDeriv = Deriv / RMS
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md:423:    IFish = (TStation_ExpValue(2*NDeriv) - 1) / (TStation_ExpValue(2*NDeriv) + 1)
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md:425:    a1 = TStation_ExpValue(-1.414*3.14159 / BandEdge)
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md:426:    b1 = 2*a1*TStation_Cosine(1.414*180 / BandEdge)
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/ninja-trader/EllegantOscillator.cs:31:        private double RMS, NDeriv, a1, b1, c1, c2, c3 = 0;
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/ninja-trader/EllegantOscillator.cs:90:            NDeriv = Deriv[0]/RMS;
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/ninja-trader/EllegantOscillator.cs:93:            IFish[0] = (Math.Exp(2*NDeriv)-1)/(Math.Exp(2*NDeriv)+1);
    ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/ninja-trader/EllegantOscillator.cs:96:            a1 = Math.Exp(-1.414*Math.PI/BandEdge);
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
        import cairosvg,PIL
    ModuleNotFoundError: No module named 'cairosvg'
    <svg preserveAspectRatio="xMinYMin meet" width="1416" height="442" viewBox="0 0 1416 442" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"><style>
          text { fill: #e0e0e0; font-family: Arial, Helvetica, sans-serif; }
          .axis path, .axis line { stroke: #aaa; }
          .axis text { fill: #aaa; }
          path.candle.up { fill: #1e1e1e; stroke: #26a69a; }
          path.candle.down { fill: #ef5350; stroke: #ef53509:36 115.4599 -0.8506 -0.4573 -0.3359
    09:37 115.08 -0.9714 -0.5731 -0.4169
    09:38 114.89 -0.9913 -0.6695 -0.4937
    09:39 115.075 -0.8414 -0.7074 -0.546
    09:40 114.905 -0.5647 -0.6752 -0.5639
    09:41 115.3614 -0.2502 -0.5831 -0.5473
    09:42 115.1546 0.0455 -0.4459 -0.4988
    09:43 115.345 0.2005 -0.3086 -0.4372
    09:44 115.47 0.2694 -0.1787 -0.3665
    09:45 115.735 0.3589 -0.0409 -0.2807
    13:22 118.5396 0.7256 0.325 0.2859
    13:23 118.48 0.7826 0.4179 0.3357
    13:24 118.66 0.7171 0.4786 0.3763
    13:25 118.56 0.6277 0.5168 0.4101
    13:26 118.575 0.4282 0.4993 0.4191
    13:27 118.53 0.1637 0.4255 0.3989
    13:28 118.311 -0.119 0.3032 0.349
    13:29 118.435 -0.3775 0.147 0.2729
    13:30 118.595 -0.3334 0.0523 0.2142
    13:31 118.64 -0.0153 0.0547 0.1947
    13:44 119.3 0.7123 0.4698 0.3506
    13:45 119.27 0.7168 0.5263 0.3958
    13:46 119.235 0.5341 0.52 0.4139
    13:47 119.19 0.2289 0.4452 0.3976
    13:48 119.39 0.0832 0.3739 0.3761
    13:49 119.598 0.2156 0.3652 0.3777
    13:50 119.73 0.4591 0.4068 0.401
    13:51 119.71 0.6304 0.4599 0.4312
    13:52 119.69 0.5817 0.4702 0.4434
    13:53 119.71 0.3875 0.4312 0.4317
    15:26 119.95 -0.4961 -0.1053 -0.1421
    15:27 119.8001 -0.67 -0.2275 -0.1878
    15:28 119.8 -0.7518 -0.344 -0.2415
    15:29 119.6593 -0.7215 -0.431 -0.2912
    15:30 119.64 -0.6561 -0.4933 -0.3366
    15:31 119.915 -0.4375 -0.4862 -0.3537
    15:32 120.325 -0.0183 -0.375 -0.3204
    15:33 120.065 0.3468 -0.2154 -0.2555
    15:34 119.9927 0.3631 -0.1103 -0.2044
    15:35 119.9763 0.126 -0.0817 -0.1814
    ✓ • 142ms

## Reasoning

I'm thinking about how my budget is more than enough, but I want to keep things concise. I'm also checking if the web results are accessible and functional through normal calls.

## Activity

    Searched the web for site:store.traders.com 2002 Using The Fisher Transform Ehlers 20:11 20:10

## Activity

    Searched the web for site:store.traders.com "Inverse Fisher Transform Redux" 2022 Ehlers 19

## Activity

    Opened https://store.traders.com/stcov402infi.html

## Activity

    $ cd notes/indicators/john-ehlers/elegant-oscillator/assets && python3 -B - <<'PY'
        from analysis import sweep
        for edge, rows in sweep().items(): print(edge, *[(min(col),max(col)) for col in zip(*rows)])
        import xml.etree.ElementTree as xml, glob
        for name in sorted(glob.glob('s??.svg')):
         root=xml.parse(name);print(name, ' '.join(elem.text or '' for elem in root.findall('.//{*}text'))[:210])
        PY
        ls /home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/katex; git status --short | head
    Closest to zero phase: 10 (12, 0.7977671180205257, -2.5452504462612766)
    Closest to zero phase: 20 (22, 0.7561727354019597, -0.4365887844163426)
    Closest to zero phase: 30 (32, 0.7366259821605673, -0.6104895776864661)
    10 (4, 128) (0.1224313526097232, 0.9992655595978027) (-108.0508717667596, 83.58753351621547)
    20 (4, 128) (0.0309746868004033, 0.9989865535258251) (-122.06802125517936, 77.27383911621597)
    30 (4, 128) (0.01377541463838635, 0.9977799742727211) (-126.45337310642235, 70.7439738256507)
    s01.svg  ANT@NASDAQ-GS, US03703U1079, 1min  P = 10 P = 20 P = 30 09:30 10:00 10:30 11:00 11:30 12:00 12:30 13:00 13:30 14:00 14:30 15:00 15:30 16:00 114.00 114.50 115.00 115.50 116.00 116.50 117.00 117.50 118.00 118.50
    s02.svg  Step 100 to 110  P = 10 P = 20 P = 30 00:00 00:30 01:00 01:30 02:00 02:30 03:00 03:30 04:00 04:30 05:00 05:30 06:00 100.00 102.00 104.00 106.00 108.00 110.00 −0.10 −0.05 0.00 0.05 0.10 0.15 0.20 0.25 0.30 0.35
    s03.svg  Ramp +0.1 per sample  P = 10 P = 20 P = 30 00:00 00:30 01:00 01:30 02:00 02:30 03:00 03:30 04:00 04:30 05:00 05:30 06:00 06:30 07:00 07:30 08:00 08:30 95.00 100.00 105.00 110.00 115.00 120.00 125.00 130.00 135
    s04.svg  Alternating 98 and 102  P = 10 P = 20 P = 30 08:00 08:05 08:10 08:15 08:20 08:25 08:30 97.50 98.00 98.50 99.00 99.50 100.00 100.50 101.00 101.50 102.00 102.50 −1.20 −1.00 −0.80 −0.60 −0.40 −0.20 0.00 0.20 0.40
    s05.svg  Period 8, A = 2  P = 10 P = 20 P = 30 20:20 20:25 20:30 20:35 20:40 20:45 20:50 20:55 21:00 21:05 21:10 21:15 97.50 98.00 98.50 99.00 99.50 100.00 100.50 101.00 101.50 102.00 102.50 −0.60 −0.50 −0.40 −0.30 −0.
    s06.svg  Period 20, A = 2  P = 10 P = 20 P = 30 19:30 19:45 20:00 20:15 20:30 20:45 21:00 21:15 97.50 98.00 98.50 99.00 99.50 100.00 100.50 101.00 101.50 102.00 102.50 −1.20 −1.00 −0.80 −0.60 −0.40 −0.20 0.00 0.20 0.40
    s07.svg  Period 64, A = 2  P = 10 P = 20 P = 30 17:15 17:30 17:45 18:00 18:15 18:30 18:45 19:00 19:15 19:30 19:45 20:00 20:15 20:30 20:45 21:00 21:15 97.50 98.00 98.50 99.00 99.50 100.00 100.50 101.00 101.50 102.00 102
    s08.svg  Period 20, A = 4  P = 10 P = 20 P = 30 19:30 19:45 20:00 20:15 20:30 20:45 21:00 21:15 95.00 96.00 97.00 98.00 99.00 100.00 101.00 102.00 103.00 104.00 105.00 −1.20 −1.00 −0.80 −0.60 −0.40 −0.20 0.00 0.20 0.40
    s09.svg  Period 20, A = 2 then 8  P = 10 P = 20 P = 30 07:45 08:00 08:15 08:30 08:45 09:00 09:15 09:30 09:45 10:00 10:15 10:30 10:45 90.00 92.00 94.00 96.00 98.00 100.00 102.00 104.00 106.00 108.00 110.00 −1.20 −1.00 −
    s10.svg  Periods 8 and 64, A = 2 each  P = 10 P = 20 P = 30 17:15 17:30 17:45 18:00 18:15 18:30 18:45 19:00 19:15 19:30 19:45 20:00 20:15 20:30 20:45 21:00 21:15 95.00 96.00 97.00 98.00 99.00 100.00 101.00 102.00 103.0
    LICENSE
    README.md
    cli.js
    contrib
    dist
    katex.ts
    node_modules
    package.json
    src
    types
    ?? ../
    ✓ • 1.87s

## Assistant

The ramp confirms that ELOSC can exceed 1. I’ll illustrate why, alongside the measured phase shifts and normalization effects.

## Activity

    $ cd notes/indicators/john-ehlers/elegant-oscillator/assets && apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: figures.py
        +import cmath
        +import math
        +from pathlib import Path
        +from xml.sax.saxutils import escape
        +
        +
        +INK = '#edf4fc'
        +MUTED = '#b0c2d6'
        +MINT = '#81e6c0'
        +AMBER = '#ffb74d'
        +LILAC = '#b3a5ff'
        +BLUE = '#77cfff'
        +STYLES = {10: (AMBER, '6 4'), 20: (MINT, ''), 30: (LILAC, '13 5')}
        +
        +
        +class Figure:
        +    def __init__(self, title, description, height):
        +        self.parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="1080" height="{height}" viewBox="0 0 1080 {height}">',
        +                      f'<title>{escape(title)}</title><desc>{escape(description)}</desc>',
        +                      '<rect width="100%" height="100%" fill="#101925"/>']
        +        self.text(36, 43, title, 26, INK, 'start')
        +
        +    def text(self, left, top, label, size=18, color=MUTED, anchor='middle'):
        +        self.parts.append(f'<text x="{left}" y="{top}" font-family="Arial, sans-serif" font-size="{size}" '
        +                          f'text-anchor="{anchor}" fill="{color}">{escape(str(label))}</text>')
        +
        +    def line(self, points, color, dash='', width=3):
        +        coords = ' '.join(f'{left:.2f},{top:.2f}' for left, top in points)
        +        pattern = f' stroke-dasharray="{dash}"' if dash else ''
        +        self.parts.append(f'<polyline points="{coords}" fill="none" stroke="{color}" stroke-width="{width}"{pattern}/>')
        +
        +    def legend(self, items):
        +        for index, (label, color, dash) in enumerate(items):
        +            left = 45 + 990 * index / len(items)
        +            self.line([(left, 80), (left + 48, 80)], color, dash)
        +            self.text(left + 60, 86, label, 18, INK, 'start')
        +
        +    def axes(self, top, height, horizontal, vertical, title, units):
        +        self.text(88, top - 18, title, 19, INK, 'start')
        +        self.text(1030, top - 18, units, 17, MUTED, 'end')
        +
        +        def position(sample, value):
        +            left = 88 + 942 * (sample - horizontal[0]) / (horizontal[-1] - horizontal[0])
        +            above = height * (vertical[-1] - value) / (vertical[-1] - vertical[0])
        +            return left, top + above
        +
        +        for sample in horizontal:
        +            left, bottom = position(sample, vertical[0])
        +            self.line([(left, top), (left, bottom)], '#304254', width=1)
        +            self.text(left, bottom + 25, sample, 16)
        +        for value in vertical:
        +            left, above = position(horizontal[0], value)
        +            self.line([(left, above), (1030, above)], '#718498' if value == 0 else '#304254', width=1)
        +            self.text(left - 12, above + 6, value, 16, MUTED, 'end')
        +        return position
        +
        +    def save(self, name):
        +        Path(name + '.svg').write_text('\n'.join(self.parts + ['</svg>', '']), encoding='utf-8')
        +
        +
        +def signal_chain():
        +    figure = Figure('From price to a dimensionless swing', 'Schematic: the current difference also enters its own RMS divisor.', 308)
        +    stages = [('Price', 'current sample', 'price units'), ('Difference', 'now − two ago', 'price units'),
        +              ('Normalize', 'divide by RMS', 'dimensionless'), ('Soft limit', 'inverse Fisher', 'inside ±1'),
        +              ('Smooth', 'two-pole filter', 'unclipped')]
        +    for index, (name, action, units) in enumerate(stages):
        +        left = 32 + 209 * index
        +        figure.parts.append(f'<rect x="{left}" y="83" width="180" height="112" rx="9" fill="#1b2c40"/>')
        +        figure.text(left + 90, 113, name, 21, MINT)
        +        figure.text(left + 90, 145, action, 17, INK)
        +        figure.text(left + 90, 174, units, 16)
        +        if index:
        +            figure.text(left - 14, 146, '→', 25, BLUE)
        +    figure.line([(331, 195), (331, 246), (540, 246), (540, 199)], BLUE, width=2)
        +    figure.line([(533, 208), (540, 199), (547, 208)], BLUE, width=2)
        +    figure.text(436, 278, 'RMS of the latest 50 differences, including the current one', 18, BLUE)
        +    figure.save('signal-chain')
        +
        +
        +def limiters():
        +    figure = Figure('Three ways to pass a normalized difference', 'The soft limiter bends before one and approaches its limits gradually.', 515)
        +    figure.legend([('Identity', BLUE, '3 5'), ('Hard clip at ±1', AMBER, '10 5'), ('Inverse Fisher', MINT, '')])
        +    position = figure.axes(145, 319, range(-3, 4), [-1.5, -1, -0.5, 0, 0.5, 1, 1.5], 'Output', 'Normalized difference →')
        +    figure.line([position(-1.5, -1.5), position(1.5, 1.5)], BLUE, '3 5')
        +    figure.line([position(value, max(-1, min(1, value))) for value in (-3, -1, 1, 3)], AMBER, '10 5')
        +    figure.line([position(index / 50, math.tanh(index / 50)) for index in range(-150, 151)], MINT)
        +    figure.save('inverse-fisher')
        +
        +
        +def normalization():
        +    figure = Figure('The same +2 move after two different histories', 'Each row has 49 equal-magnitude prior differences followed by +2.', 343)
        +    for left, label in [(40, 'Previous 49 differences'), (428, 'Now'), (575, 'RMS'), (733, 'Ratio'), (928, 'Soft limit')]:
        +        figure.text(left, 96, label, 18, MUTED, 'start')
        +    for baseline, magnitude, color in [(164, 0.5, MINT), (261, 4, AMBER)]:
        +        rms = math.sqrt((49 * magnitude**2 + 4) / 50)
        +        for index in range(49):
        +            left = 42 + index * 7
        +            figure.line([(left, baseline), (left, baseline - magnitude * 10)], color, width=4)
        +        figure.line([(443, baseline), (443, baseline - 20)], BLUE, width=10)
        +        figure.text(40, baseline + 24, f'Magnitude {magnitude}', 16, color, 'start')
        +        figure.text(443, baseline + 24, '+2', 16, BLUE)
        +        for left, value in [(595, rms), (755, 2 / rms), (960, math.tanh(2 / rms))]:
        +            figure.text(left, baseline - 4, f'{value:.3f}', 25, color)
        +    figure.text(40, 322, 'Bar height represents magnitude in price units. The ratio and soft limit have no units.', 16, MUTED, 'start')
        +    figure.save('rms-normalization')
        +
        +
        +def step_response(calculate):
        +    figure = Figure('A permanent price step produces a temporary pulse', 'The difference lasts two samples, RMS lasts 51, and the filter decays independently.', 705)
        +    change, rms, limited, output = calculate([100] * 128 + [110] * 256, 20)
        +    figure.legend([('Difference', BLUE, ''), ('RMS', AMBER, '8 4'), ('Soft limit', LILAC, '12 4'), ('ELOSC, P = 20', MINT, '')])
        +    for top, height, ticks, label, series in [
        +        (140, 112, [0, 2, 5, 10], 'Price units', [(change, BLUE, ''), (rms, AMBER, '8 4')]),
        +        (335, 108, [0, 0.5, 1], 'Soft limit', [(limited, LILAC, '12 4')]),
        +        (525, 130, [-0.05, 0, 0.1, 0.2, 0.3], 'Oscillator', [(output, MINT, '')]),
        +    ]:
        +        position = figure.axes(top, height, [-4, 0, 4, 10, 20, 30, 40, 51, 60], ticks, label, 'Samples since step →')
        +        for values, color, dash in series:
        +            figure.line([position(offset, values[128 + offset]) for offset in range(-4, 61)], color, dash)
        +    figure.save('step-decomposition')
        +
        +
        +def frequency(coefficients, curves):
        +    figure = Figure('Two linear stages, measured separately', 'The difference cancels both ends of the band. The smoother attenuates fast oscillations.', 640)
        +    figure.legend([(f'P = {edge}', *style) for edge, style in STYLES.items()])
        +    ticks = [0, 0.05, 0.1, 0.15, 0.2, 0.25, 0.3, 0.35, 0.4, 0.45, 0.5]
        +    frequencies = [index / 800 for index in range(401)]
        +    position = figure.axes(145, 165, ticks, [0, 0.5, 1, 1.5, 2], 'Two-sample difference · magnitude', 'Cycles per sample →')
        +    figure.line([position(freq, 2 * math.sin(math.tau * freq)) for freq in frequencies], BLUE)
        +    position = figure.axes(402, 183, ticks, [0, 0.25, 0.5, 0.75, 1], 'SuperSmoother · magnitude', 'Cycles per sample →')
        +    for edge, style in STYLES.items():
        +        feed, first, second = coefficients(edge)
        +        points = []
        +        for freq in frequencies:
        +            delay = cmath.exp(-1j * math.tau * freq)
        +            response = feed * (1 + delay) / (2 * (1 - first * delay - second * delay**2))
        +            points.append(position(freq, abs(response)))
        +        figure.line(points, *style)
        +    figure.save('linear-components')
        +
        +    figure = Figure('Periodic trials of the complete oscillator', 'Each point uses a separate cosine with amplitude two. Positive phase means a lead.', 680)
        +    figure.legend([(f'P = {edge}', *style) for edge, style in STYLES.items()])
        +    for column, top, ticks, label in [(1, 145, [0, 0.25, 0.5, 0.75, 1], 'Fundamental amplitude · dimensionless'),
        +                                      (2, 425, [-135, -90, -45, 0, 45, 90], 'Phase relative to price · degrees')]:
        +        position = figure.axes(top, 196, [4, 8, 16, 24, 32, 48, 64, 80, 96, 112, 128], ticks, label, 'Period in samples →')
        +        for edge, points in curves.items():
        +            figure.line([position(point[0], point[column]) for point in points], *STYLES[edge])
        +    figure.save('periodic-response')
        +
        +
        +def draw(coefficients, calculate, curves):
        +    signal_chain()
        +    limiters()
        +    normalization()
        +    step_response(calculate)
        +    frequency(coefficients, curves)
        *** End Patch
        PATCH
        python3 -B analysis.py > /tmp/elosc-analysis.log && tail -3 /tmp/elosc-analysis.log; ls -lh *.svg; python3 -c 'import PIL'
    Success. Updated the following files:
    A figures.py
    Closest to zero phase: 10 (12, 0.7977671180205257, -2.5452504462612766)
    Closest to zero phase: 20 (22, 0.7561727354019597, -0.4365887844163426)
    Closest to zero phase: 30 (32, 0.7366259821605673, -0.6104895776864661)
    -rw-r--r-- 1 dev dev 8.8K Dec 31 16:45 inverse-fisher.svg
    -rw-r--r-- 1 dev dev  31K Dec 31 16:45 linear-components.svg
    -rw-r--r-- 1 dev dev  20K Dec 31 16:45 periodic-response.svg
    -rw-r--r-- 1 dev dev  12K Dec 31 16:45 rms-normalization.svg
    -rw-r--r-- 1 dev dev 369K Dec 31 16:42 s01.svg
    -rw-r--r-- 1 dev dev  44K Dec 31 16:42 s02.svg
    -rw-r--r-- 1 dev dev  54K Dec 31 16:42 s03.svg
    -rw-r--r-- 1 dev dev  13K Dec 31 16:42 s04.svg
    -rw-r--r-- 1 dev dev  17K Dec 31 16:42 s05.svg
    -rw-r--r-- 1 dev dev  21K Dec 31 16:42 s06.svg
    -rw-r--r-- 1 dev dev  35K Dec 31 16:42 s07.svg
    -rw-r--r-- 1 dev dev  21K Dec 31 16:42 s08.svg
    -rw-r--r-- 1 dev dev  64K Dec 31 16:42 s09.svg
    -rw-r--r-- 1 dev dev  35K Dec 31 16:42 s10.svg
    -rw-r--r-- 1 dev dev 3.5K Dec 31 16:45 signal-chain.svg
    -rw-r--r-- 1 dev dev  15K Dec 31 16:45 step-decomposition.svg
    ✓ • 2.41s

## Activity

    Searched the web for "Using The Fisher Transform" Ehlers site:store.traders.com 2002 11

## Activity

    Searched the web for site:store.traders.com "Inverse Fisher Transform Redux" 40: Ehlers

## Activity

    Searched the web for site:store.traders.com "238EHLE" 39 05 May 2021

## Activity

    Searched the web for site:store.traders.com "Chapter 5 (May 2021)" 39:05 (8 Ehlers market data May 2021

## Assistant

The publisher’s catalog differs from the prototype on two publication details. I’ll document those differences and inspect the rendered figures.

## Activity

    $ cd notes/indicators/john-ehlers/elegant-oscillator/assets && NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules node <<'JS'
        const {chromium}=require('playwright'), fs=require('fs');
        (async()=>{const browser=await chromium.launch();const page=await browser.newPage({viewport:{width:1440,height:1000}});for(const name of fs.readdirSync('.').filter(file=>file.endsWith('.svg'))){await page.goto(`file://${process.cwd()}/${name}`);await page.evaluate(()=>document.fonts.ready);const err=await page.evaluate(()=>{const view=document.documentElement.getBoundingClientRect();const cells=[...document.querySelectorAll('text')].filter(el=>el.getBoundingClientRect().width>0).map(el=>[el.textContent,el.getBoundingClientRect()]);return cells.flatMap(([label,box],index)=>[...(box.left<0||box.right>view.right||box.top<0||box.bottom>view.bottom?[label]:[]),...cells.slice(index+1).filter(([other,rect])=>rect.left<box.right-1&&box.left<rect.right-1&&rect.top<box.bottom-2&&box.top<rect.bottom-2).map(([other,rect])=>label+' + '+other)])});console.log(name,err.slice(0,6));await page.locator('svg').first().screenshot({path:'/tmp/elosc-'+name+'.png'});}await browser.close()})()
        JS
    inverse-fisher.svg []
    linear-components.svg []
    periodic-response.svg []
    rms-normalization.svg []
    s01.svg []
    s02.svg []
    s03.svg []
    s04.svg []
    s05.svg []
    s06.svg []
    s07.svg []
    s08.svg []
    s09.svg []
    s10.svg []
    signal-chain.svg []
    step-decomposition.svg []
    ✓ • 2.31s

## Activity

    Opened https://store.traders.com/v2011usingfis.html

## Activity

    Searched the web for site:store.traders.com Using The Fisher Transform 2002 John Ehlers 20:11 pages

## Activity

    Searched the web for site:store.traders.com "A Technical Description Of Market Data" 39:05 (8 Ehlers

## Activity

    Opened https://store.traders.com/v2040usfistr.html

## Activity

    $ montage /tmp/elosc-s??.svg.png -geometry '660x345+2+3' -tile 2x5 -background '#2f4153' /tmp/elosc-sheet.png; montage /tmp/elosc-*-*.svg.png -geometry '650x430+2+3' -tile 2x3 -background '#2f4153' /tmp/elosc-art.png; git status --short -uall | tail -60; sed -n '130,145p;175,196p' ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/tips.md; ls ../znote/inputs/john-ehlers/tasc/20xx-using-the-fisher-transform/mesa; rg -n 'BandEdge|Cos\(' ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/ninja-trader/EllegantOscillator.cs | head
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/alternating.csv
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/amplitude-step.csv
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/analysis.py
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/figures.py
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/inputs.py
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/inverse-fisher.svg
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/linear-components.svg
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/mixture.csv
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/periodic-response.svg
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/ramp.csv
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/rms-normalization.svg
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/run.sh
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s01.html
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s01.json
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s01.svg
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s02.html
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s02.json
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s02.svg
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s03.html
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s03.json
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s03.svg
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s04.html
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s04.json
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s04.svg
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s05.html
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s05.json
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s05.svg
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s06.html
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s06.json
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s06.svg
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s07.html
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s07.json
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s07.svg
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s08.html
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s08.json
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s08.svg
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s09.html
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s09.json
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s09.svg
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s10.html
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s10.json
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/s10.svg
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/signal-chain.svg
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/step-decomposition.svg
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/step-up.csv
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/tone-20-a2.csv
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/tone-20-a4.csv
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/tone-64-a2.csv
    ?? notes/indicators/john-ehlers/elegant-oscillator/assets/tone-8-a2.csv
    Here is the MetaStock formula implementing the elegant oscillator indicator.
    
    **Code file:** [ElegantOscillator.mst](code/ElegantOscillator.mst)
    
    ```metastock
    pds:= 20;  {BandEdge}
    deriv:= C-Ref(C, -2);
    RMS:= Sum(deriv * deriv, 50);
    rms2:= Sqrt(rms/50);
    denom:= If(rms2=0, -1, rms2);
    nderiv:= If(denom= -1, 1, deriv/denom);
    ifish:= (Exp(2*nderiv)-1) / (Exp(2*nderiv)+1);
    a1:= Exp(-1.414*3.14159 / pds);
    b1:= 2*a1*Cos(1.414*180 / pds);
    c3:= -a1*a1;
    c1:= 1 - b1 - c3;
    
    sourceInput = input.source(close, "Source:")
    bandEdgeInput = input.float(20.0, "Post Smooth:", minval = 2)
    lengthRMSInput = input.int(50, "Length RMS:", minval = 2)
    
    eeo(float src, float band_edge, int lengthRMS = 50) =>
        var float ANG_FREQ = math.pi * math.sqrt(2) / band_edge
        float deriv  = src - nz(src[2], nz(src[1], src))
        float rms    = math.sum(math.pow(deriv, 2), lengthRMS)
        rms         := math.sqrt(nz(rms / lengthRMS))
        float ift    = math.exp(2.0 * deriv / rms)
        ift         := (ift - 1.0) / (ift + 1.0)
        float alpha  =  math.exp(-ANG_FREQ)
        float coef2  = -math.pow(alpha, 2)
        float coef1  =  math.cos(ANG_FREQ) * 2.0 * alpha
        float coef0  = 1.0 - coef1 - coef2
        float sma2   = 0.5 * (ift + nz(ift[1], ift))
        float result = na
        result := nz(coef0 *     sma2      +
                     coef1 * nz(result[1]) +
                     coef2 * nz(result[2]))
    
    assets
    content.md
    50:                BandEdge                    = 20;
    96:            a1 = Math.Exp(-1.414*Math.PI/BandEdge);
    97:            b1 = 2*a1*Math.Cos(1.414*(Math.PI/2)/BandEdge);
    109:        public int BandEdge
    139:                    if (cacheEllegantOscillator[idx] != null && cacheEllegantOscillator[idx].BandEdge == bandEdge && cacheEllegantOscillator[idx].EqualsInput(input))
    141:            return CacheIndicator<EllegantOscillator>(new EllegantOscillator(){ BandEdge = bandEdge }, input, ref cacheEllegantOscillator);
    ✓ • 567ms

## Activity

    Viewed image /tmp/elosc-sheet.png

## Activity

    Viewed image /tmp/elosc-art.png

## Activity

    Searched the web for "Using The Fisher Transform" Ehlers 2002 November pages 40 store.traders.com

## Activity

    Searched the web for site:store.traders.com "The Inverse Fisher Transform" Ehlers 2004 22:5

## Activity

    Opened https://store.traders.com/v223infitrby.html

## Reasoning

I'm checking the current time and figuring out how to modify my plans. The smooth curve in section four seems unrealistic, so I need to ensure a linear layout. I'll also inspect the interpolation approach.

## Activity

    $ rg -n 'interpolation|linearView|curveMonotoneX' notes/indicators/shared/{study*.html,*.js} | cut -c1-200 | head -38; head -10 ../znote/inputs/john-ehlers/tasc/20xx-using-the-fisher-transform/mesa/content.md; cat notes/indicators/shared/skills/indicator-description/examples/writing-examples.md | head -29; rg -n 'step|sine' notes/indicators/shared/skills/indicator-description/references/synthetic-data.md | tail -5; which bibtex; python3 -c 'import bibtexparser'; head -25 notes/indicators/john-ehlers/ultimate-oscillator/readme.md
    rg: notes/indicators/shared/study*.html: No such file or directory (os error 2)
    # Using the Fisher Transform
    
    **By John Ehlers**
    
    - **Downloaded from:** [Mesa Software — Using the Fisher Transform](https://www.mesasoftware.com/papers/UsingTheFisherTransform.pdf)
    
    ---
    
    It is commonly assumed that prices have a Gaussian, or Normal, Probability Density Function (PDF). A Gaussian PDF is the familiar bell-shaped curve where 68% of all samples fall within one standard deviation about the mean. This is a really bad assumption, and is the reason many trading indicators fail to produce as expected.
    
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
    13:node "$skill/scripts/generate-synthetic.cjs" "$assets/step-up.json" "$assets/step-up.csv"
    20:  "data": { "file": "./step-up.csv", "type": "scalar", "key": "step", "mnemonic": "100 to 110", "delimiter": ";", "hasHeader": false },
    25:Use the [complete step template](../templates/step-response.json) or replace the whole market `include` and market-only layout (including intraday ticks) with the fragment. Keep the `indicators` array. Check first and last rows, count, transition index and extrema. Set `data.type` to the actual entity and match CSV options. A synthetic bar's extra fields are generated, not independent evidence.
    31:| [Step up](../recipes/step-up.json) | 128 samples at 100, then 256 at 110. Index 128 is the first change, not the last old sample. Extend both plateaus for slow filters. Reverse levels for a downward test. Zoom around the transition without discarding warmup. |
    33:| [Three sinusoids](../recipes/three-sinusoids.json) | 768 samples, equal amplitudes 2, periods 8, 16 and 32, zero starting phases. Constant offset plus cosines; mean 100 over whole cycles. The waveform repeats every 32 samples. These are harmonically related; use a second, non-harmonic set to distinguish fundamental detection from spectral resolution. |
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
        import bibtexparser
    ModuleNotFoundError: No module named 'bibtexparser'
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
    ✓ • 43ms

## Activity

    Searched the web for site:store.traders.com 'Using The Fisher Transform' Vol 20:11 Ehlers 2002

## Activity

    Searched the web for site:store.traders.com Ehlers 2022 "An Elegant Oscillator"

## Activity

    Opened https://store.traders.com/stcov405trti1.html

## Activity

    Opened https://store.traders.com/v2040usfistr.html

## Activity

    $ ls notes/indicators/shared; rg -n 'interpolation|linearView|curveMonotoneX' notes/indicators/shared -g '*.html' | cut -c1-165 | head -25; which bibtex; python3 -c 'import bibtexparser'; head -5 notes/indicators/john-ehlers/ultimate-oscillator/readme.md; rg -n 'RMS|Calc_NDeriv' ../znote/inputs/john-ehlers/tasc/2022-02-inverse-fisher-transform-redux/tips/code/ElegantOscillator.efs | head -15
    build-ifres.sh
    build-istudy.sh
    d3
    data
    generators.js
    heatmap-editor.html
    indicator-fres.html
    indicator-study.html
    make-fres.cjs
    make-fres.sh
    make-study.cjs
    make-study.sh
    skills
    synthetic-data.html
    notes/indicators/shared/indicator-study.html:251:    <div class="layout-ref">interpolation: linear, step, stepBefore, stepAfter, natural, basis, catmullRom, cardinal
    notes/indicators/shared/indicator-study.html:342:let linearViewMode = 'candlesticks';
    notes/indicators/shared/indicator-study.html:1641:      .curve(convertInterpolation(band.interpolation))
    notes/indicators/shared/indicator-study.html:1656:      .curve(convertInterpolation(la.interpolation))
    notes/indicators/shared/indicator-study.html:1682:      .curve(convertInterpolation(line.interpolation))
    notes/indicators/shared/indicator-study.html:1936:      .curve(convertInterpolation(band.interpolation))
    notes/indicators/shared/indicator-study.html:1952:      .curve(convertInterpolation(la.interpolation))
    notes/indicators/shared/indicator-study.html:1978:      .curve(convertInterpolation(line.interpolation))
    notes/indicators/shared/indicator-study.html:2268:    if (val === linearViewMode) opt.selected = true;
    notes/indicators/shared/indicator-study.html:2439:    svg, linearViewMode, isVolume, isCrosshair, id, onDragEnd);
    notes/indicators/shared/indicator-study.html:2827:  if (cfg && cfg.linearView) return cfg.linearView;
    notes/indicators/shared/indicator-study.html:2836:  linearViewMode = defaultLinearViewForKind(kind, cfg);
    notes/indicators/shared/indicator-study.html:2837:  isCandlestick = linearViewMode === 'candlesticks';
    notes/indicators/shared/indicator-study.html:3090:  linearViewMode = this.checked ? 'candlesticks' : 'bars';
    notes/indicators/shared/indicator-study.html:3095:  linearViewMode = this.value;
    notes/indicators/shared/indicator-fres.html:282:    <div class="layout-ref">interpolation: catmullRomOpen, catmullRom, linear, natural, monotoneX, basis, cardinal, s
    notes/indicators/shared/indicator-fres.html:367:  'charts', 'panes', 'subfig', 'title', 'xMode', 'yMode', 'xScale', 'interpolation',
    notes/indicators/shared/indicator-fres.html:474:    case 'monotone':       return d3.curveMonotoneX;
    notes/indicators/shared/indicator-fres.html:808:    const defaultInterp = pick(cs, 'interpolation', 'catmullRomOpen');
    notes/indicators/shared/indicator-fres.html:863:        interpolation: ov.interpolation || defaultInterp
    notes/indicators/shared/indicator-fres.html:1985:      .curve(resolveCurveFactory(c.interpolation));
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
        import bibtexparser
    ModuleNotFoundError: No module named 'bibtexparser'
    # Ultimate Oscillator (ULOSC)
    
    John F. Ehlers’ Ultimate Oscillator measures a selected range of price fluctuations relative to their own recent size. It subtracts the outputs of two highpass filters applied to the same price and divides the difference by its trailing 100-sample root mean square (RMS). A reading of $-2$ means that the difference is negative and twice its current RMS in magnitude. It says nothing by itself about the number of price points lost.
    
    The result is one dimensionless line. Each reading includes the current observation and uses no later data. Appending observations does not revise earlier readings. This is Ehlers’ two-filter oscillator, not Larry Williams’ Ultimate Oscillator, which compares buying pressure with true range over several windows.
    51:var xRMS = null;
    74:        xNDeriv = efsInternal('Calc_NDeriv', xDeriv);
    124:function Calc_NDeriv(xDeriv){
    126:    RMS  = 0;
    128:        RMS = RMS + xDeriv.getValue(-i) * xDeriv.getValue(-i);
    130:    if (RMS != 0) {
    131:        RMS = Math.sqrt(RMS / 50);
    132:        ret = xDeriv.getValue(0) / RMS;
    ✓ • 47ms

## Activity

    Searched the web for site:store.traders.com "Using The Fisher Transform" Ehlers 2002

## Activity

    Searched the web for site:store.traders.com "Inverse Fisher Transform Redux" Elegant oscillator 40:02

## Activity

    Opened https://store.traders.com/stcov392cyan.html

## Activity

    Searched for 'Description Of Market Data' in https://store.traders.com/ind.html

## Assistant

The charts and diagrams passed layout checks. I’ll write the entry around the measured results, including where swing timing breaks down.

## Activity

    file changes: Completed · 2 changes
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/readme.md
    # Elegant Oscillator (ELOSC)
    
    John F. Ehlers’ Elegant Oscillator measures the direction and relative size of recent price changes. It divides the latest two-sample change by the root mean square (RMS) of the last 50 such changes, compresses large ratios with the inverse Fisher transform and smooths the result. The output is one dimensionless line centered on a zero reference.
    
    A positive reading means that the filtered changes favor the upside. It does not specify how many points price has gained. Multiplying **every** price by ten produces the same reading, whereas multiplying only the latest move by ten can change it substantially. Each value includes the current observation. Later observations do not revise it.
    
    ## History and development
    
    Ehlers (2002) used the Fisher transform to sharpen turning points in a scaled oscillator. He subsequently applied its inverse to compress the range of an indicator (Ehlers, 2004). The two operations serve different purposes: the forward transform expands the ends of a bounded scale; the inverse reduces sensitivity to large inputs.
    
    Ehlers (2021) examined how differencing redistributes the energy of market fluctuations across frequencies. In the February 2022 Elegant Oscillator he combined a two-sample difference with the inverse transform and a SuperSmoother. His comparison of price and oscillator peaks suggested that suppressing differences in amplitude could preserve useful timing information (Ehlers, 2022, Figure 1). The degree of alignment depends on the period of the movement, as the [frequency experiments](#frequency-response) show.
    
    John Robinson’s TradeStation contribution reproduced the core equations in the same issue (Technical Analysis, Inc., 2022, TradeStation section). The figures here use the library’s full-precision coefficients and an explicit startup convention. [Appendix D](#appendix-d-implementation-and-reproduction) identifies the differences that affect comparisons with published charts.
    
    ## Purpose and trading applications
    
    For swing timing, three events matter separately: the oscillator turns, it crosses zero, and price changes direction. An oscillator trough marks a change from falling to rising **relative movement**. The line can still be negative, and price can still make a lower low.
    
    ![The three lines turn together near the opening decline but cross zero at different times.](assets/s01.svg)
    
    *Figure 1. ANT one-minute closing prices from the [shared trade fixture](../../shared/data/ant-settings.json), 11 December 2026, 09:15–16:15 local clock. The chart retains the last 2,048 records after processing earlier history. Price is above and ELOSC below. Throughout the studies, short dashes denote BandEdge 10, a solid line 20 and long dashes 30.* [Interactive chart](assets/s01.html)
    
    At 09:38 price reached a local low of 114.89. The three oscillator troughs came at 09:38, 09:39 and 09:40 respectively. The default line reached −0.7074 at 09:39, but only the 09:40 observation established that it had turned up. At 09:45 the line was still negative at −0.0409, although price had recovered to 115.735. A zero crossing and a trough describe different stages of that recovery.
    
    At 13:25 the default line peaked at +0.5168 with price at 118.56. It fell to +0.0523 by 13:30, when price was **higher**, at 118.595. Price reached 119.73 by 13:50. The fading oscillator marked a pause in upward movement, not a sustained reversal.
    
    Counting strictly opposite signs on successive records within the visible interval gives 61, 37 and 21 crossings for periods 10, 20 and 30. A longer period suppressed many brief sign changes. That count says nothing about which omitted crossings would have been profitable.
    
    ## Intuition
    
    The difference between two positions tells more about motion than either position alone. Moving the origin changes neither the difference nor its sign. The same holds for a price series shifted by a constant. Unlike a physical velocity, the difference here is not divided by elapsed time. Two accepted observations can span a session break.
    
    ![The current two-sample change feeds both the numerator and the 50-change RMS divisor before limiting and smoothing.](assets/signal-chain.svg)
    
    *Figure 2. Signal path for one accepted observation. The branch returns a measure of recent size, not a second public output.*
    
    The RMS stage acts like automatic gain control. After a quiet interval the same change drives the limiter harder. The current change also raises its own divisor, so the amplifier cannot assign an arbitrarily large ratio to a single jump.
    
    ![A two-point increase produces a soft-limited value near one after quiet movement and below one half after larger fluctuations.](assets/rms-normalization.svg)
    
    *Figure 3. Two constructed windows, each ending with a two-point increase. The preceding 49 differences have magnitude 0.5 or 4. Their signs do not affect the divisor. The final column is the input to the smoother, not its output.*
    
    The smoother behaves like a damped instrument: it can keep moving after the drive weakens. A peak in the displayed line can therefore reflect the instrument’s memory. The price need not have any corresponding physical inertia.
    
    ## Parameters
    
    The factory identifier is `elegantOscillator`; the default mnemonic is `elosc(20)`. The published input is the close. The library accepts any scalar series; its bar, quote and trade defaults are close, midpoint and price respectively. No volume is required.
    
    | Quantity | Domain and units | Default or fixed value | Effect |
    |---|---|---|---|
    | `bandEdge`, $P$ | Finite real, at least 1 sample | 20 | Increasing the smoothing period generally weakens fast swings and prolongs transients. |
    | Difference lag | Samples | 2, fixed | Cancels constant levels and exact sample-to-sample alternation. |
    | RMS window | Actual differences | 50, fixed | Sets how long a large change participates in the scale estimate. |
    
    Ehlers (2022) chose 20 with a nominal monthly cycle in mind. On minute observations it is still 20 samples, not a month. The comparison settings 10 and 30 are experimental choices. Fractions such as 20.5 change the coefficients without rounding. The minimum accepted value does not imply that a cycle shorter than two samples can be resolved. Very large settings need long settling histories and can lose coefficient precision.
    
    ## Mathematical formulation
    
    Let $x_t$ denote the chosen input at accepted observation $t$, starting at zero. All histories below include the current observation when their index is $t$.
    
    ### Change and scale
    
    The difference spans two intervals and retains price units. There is no division by two:
    
    $$
    d_t=x_t-x_{t-2},\qquad
    R_t=\sqrt{\frac{1}{50}\sum_{k=0}^{49}d_{t-k}^2}.
    $$
    
    The divisor measures distance from zero, not dispersion about the window mean. Expanding the population variance gives $R_t^2=\sigma_{d,t}^2+\bar d_t^2$. A sequence of identical positive differences has zero variance but positive RMS. Calling the ratio a number of standard deviations would miss precisely this case.
    
    $$
    n_t=\begin{cases}
    d_t/R_t,&R_t>0,\\
    0,&R_t=0.
    \end{cases}
    $$
    
    With nonzero energy the sum contains $d_t^2$ itself, so $|n_t|\leq\sqrt{50}$. Equality requires the other 49 differences to vanish. With zero energy the library supplies a neutral input, without a floor or a remembered previous divisor. The smoother retains its own history.
    
    ### Soft limiting
    
    For $-1<w<1$ the Fisher transform is $F=\tfrac12\ln((1+w)/(1-w))$. Exponentiating gives $e^{2F}(1-w)=1+w$. Solving for $w$ and inserting the normalized difference directly in place of $F$ gives
    
    $$
    f_t=\frac{e^{2n_t}-1}{e^{2n_t}+1}=\tanh(n_t).
    $$
    
    There is no preceding forward transform. The derivative of $\tanh n$ is $1-\tanh^2 n$: the slope is one at zero and approaches zero at both extremes. Doubling the ratio from 1 to 2 moves the limiter from 0.762 to 0.964; doubling it again to 4 adds only about 0.035.
    
    ![The inverse Fisher curve bends gradually, while hard clipping creates corners at minus and plus one.](assets/inverse-fisher.svg)
    
    *Figure 4. Three mappings of the same dimensionless input. The identity continues outside the displayed range. The [published limiter comparison](#appendix-c-the-limiter-comparison) used different input scales.*
    
    ### Recursive smoothing
    
    For the full-precision version, take the angle in radians and compute the coefficients once:
    
    $$
    \begin{aligned}
    \theta&=\sqrt{2}\pi/P, & a_1&=e^{-\theta},\\
    c_2&=2a_1\cos\theta, & c_3&=-a_1^2,\\
    c_1&=1-c_2-c_3.
    \end{aligned}
    $$
    
    The average of two successive limited values drives the SuperSmoother. Its two previous outputs supply the feedback:
    
    $$
    y_t=\frac{c_1(f_t+f_{t-1})}{2}+c_2y_{t-1}+c_3y_{t-2}.
    $$
    
    The last term is added with its **negative** coefficient. If all the inputs and outputs have settled to constants, substitution gives $(1-c_2-c_3)y=c_1 f$, hence $y=f$. That finite gain distinguishes smoothing from cumulative integration. The zero reference is a drawing aid; $y_t$ is the sole output. It is not clipped.
    
    ### Initialization and missing observations
    
    The first difference needs three actual prices. At index 51, differences 2 through 51 fill the first window. Until then the internal limiter and filter histories are zero, while the first 51 published values are `NaN`. The **52nd accepted sample** produces $y_{51}=c_1 f_{51}/2$ immediately, even on a flat series. This is availability, not evidence of settling.
    
    A missing `NaN` returns `NaN` without shifting any history. Infinity is invalid. Reset clears the accepted count, price history, squared differences and recursive state. A stream with missing records therefore measures lags in accepted samples, not calendar intervals.
    
    ### Price scale and a sustained trend
    
    Under $x'_t=ax_t+b$ with constant $a\ne0$, the differences become $ad_t$ and RMS becomes $|a|R_t$. The normalized input changes only by the sign of $a$. Odd symmetry of the limiter and linearity of the zero-initialized smoother give $y'_t=\operatorname{sgn}(a)y_t$ in exact arithmetic.
    
    For a ramp $x_t=u+vt$ with nonzero slope, every full-window difference eventually equals $2v$. The divisor is then $2|v|$, so $y_t$ approaches $\operatorname{sgn}(v)\tanh(1)$ regardless of slope magnitude. Differencing removes a constant level, not a sustained trend.
    
    ![The lines rise past one at the onset of the ramp and settle below one as price continues to climb.](assets/s03.svg)
    
    *Figure 5. After 128 samples at 100, price increases by 0.1 at each of 384 updates. Synthetic clocks throughout advance one minute per sample from midnight on 1 January 2025. Only the sampled values enter the calculation.* [Interactive chart](assets/s03.html)
    
    The first changes enter a mostly quiet RMS window and drive the limiter close to one. The three outputs peak at 1.0403, 1.0250 and 1.0047, respectively 6, 12 and 18 samples after the first increase. All finish at 0.761594 to six decimals. The **limiter** stays inside ±1; the **oscillator** need not. [Appendix B](#appendix-b-filter-memory) explains the overshoot.
    
    ## Step response
    
    Suppose price rises once and never changes again. Unlike a ramp, this produces just two positive differences. Let offset zero be index 128, the first sample at 110 after 128 at 100. The filter is already primed and at rest. The experiment continues through offset 255 without resetting.
    
    ![A step to a permanently higher price generates a brief positive excursion followed by a small negative lobe.](assets/s02.svg)
    
    *Figure 6. Step from 100 to 110 at 02:08. The gap at the beginning of the oscillator pane is the unavailable startup interval.* [Interactive chart](assets/s02.html)
    
    At offsets 0 and 1 the differences are both 10. Their squared sums are 100 and 200, giving normalized values $\sqrt{50}$ and 5. The limiter is nearly saturated twice. At offset 2 it returns to zero, although the two-input average still includes the preceding pulse. The last nonzero square leaves the RMS window at offset 51.
    
    ![The derivative and limiter stop after two samples, while the RMS and recursive output follow different decay paths.](assets/step-decomposition.svg)
    
    *Figure 7. Step detail for $P=20$. The RMS remains at 2 through offset 49, falls to $\sqrt{2}$ at 50 and vanishes at 51. The smoother is already near zero by then.*
    
    | $P$ | First output | Peak (offset) | Minimum (offset) | Within 2% from offset | Output at offset 51 |
    |---:|---:|---:|---:|---:|---:|
    | 10 | 0.12660 | 0.53750 (2) | −0.02321 (9) | 12 | −1.43 × 10⁻¹⁰ |
    | 20 | 0.03952 | 0.28017 (4) | −0.01215 (18) | 23 | −0.00001025 |
    | 30 | 0.01891 | 0.18897 (5) | −0.00816 (27) | 34 | +0.00029683 |
    
    Every line responds on the changed sample. Since both the baseline and the limit are zero, the settling band is ±2% of each line’s own peak. The table gives the first offset after which **all** remaining samples through 255 stay inside that band. The negative lobe is filter motion: price never falls. Dividing by a final change of zero to calculate percentage overshoot would be meaningless.
    
    ## Frequency response
    
    ### Two linear stages
    
    The difference removes a constant and also removes a sequence alternating every sample. The SuperSmoother passes a constant and weakens rapid changes. [Appendix A](#appendix-a-differencing-and-whitening) and [Appendix B](#appendix-b-filter-memory) derive these two responses.
    
    ![The difference peaks at a quarter cycle per sample; the smoother passes slow movements and rejects rapid ones.](assets/linear-components.svg)
    
    *Figure 8. Magnitude of each linear stage in isolation, from zero to half a cycle per sample. The intervening RMS division and nonlinear limiter prevent their product from describing the complete oscillator.*
    
    ![Prices alternate by four points but every two-sample difference and every primed oscillator value is zero.](assets/s04.svg)
    
    *Figure 9. Final 32 of 512 alternating prices, 98 and 102. The three output lines coincide at zero.* [Interactive chart](assets/s04.html)
    
    This period-two input has the fastest possible alternation on a regular sample grid. Every price equals the one two observations earlier. The entire sequence looks like a constant to the difference stage. A flat oscillator alone cannot establish that price was quiet.
    
    ### Response to specified periodic inputs
    
    In each trial the input is $x_t=100+A\cos(2\pi t/T)$, with initial phase zero. Here $T$ is the **input period**, distinct from the filter setting $P$. The first three trials use $A=2$. Each contains 1,280 samples; measurements use indices 640–1279, an integer number of cycles in each case. The charts show shorter excerpts for legibility. Compare the printed scales, not the apparent heights of separately scaled panes.
    
    ![The eight-sample wave is much weaker after smoothing with period 30 than with period 10.](assets/s05.svg)
    
    *Figure 10. Period 8, final 64 samples. The default oscillator peaks two samples after price.* [Interactive chart](assets/s05.html)
    
    ![The three settings put the crest before or after the corresponding price maximum.](assets/s06.svg)
    
    *Figure 11. Period 20, final 120 samples. The default crest follows the price maximum by one sample.* [Interactive chart](assets/s06.html)
    
    ![For the long swing the oscillator peaks before the crest of the input at every setting.](assets/s07.svg)
    
    *Figure 12. Period 64, final 256 samples. The default maximum occurs 13 samples before the next price maximum.* [Interactive chart](assets/s07.html)
    
    The fundamental is the part of the output oscillating at the input frequency. For a measured interval of $L$ samples, define
    
    $$
    C_y=\frac{2}{L}\sum_{t=t_0}^{t_0+L-1}(y_t-\bar y)e^{-2\pi i t/T}.
    $$
    
    The constant term cancels over whole cycles. The table gives **output amplitude** $|C_y|$, not gain, and phase $\arg(C_y/C_x)$ in degrees using the same projection on price. Positive phase means a lead. Peak offsets are measured separately from the sampled waveform, positive for a later peak.
    
    | $T$ | $P=10$: amplitude / phase | $P=20$: amplitude / phase | $P=30$: amplitude / phase | Peak offsets for 10, 20, 30 |
    |---:|---:|---:|---:|---:|
    | 8 | 0.515 / −43.4° | 0.151 / −80.1° | 0.068 / −91.4° | +1, +2, +2 |
    | 20 | 0.951 / +36.3° | 0.693 / −9.7° | 0.398 / −40.0° | −2, +1, +2 |
    | 64 | 0.988 / +75.9° | 0.983 / +62.8° | 0.965 / +48.6° | −15, −13, −9 |
    
    For $T=64$ and $P=20$, the phase lead corresponds to 11.16 samples, not the 13-sample crest lead. The output is no longer a pure cosine: the component at three times the input frequency has amplitude 0.0835. Harmonics reshape the crest, and the chart samples it only at integer times.
    
    ![The fundamental phase crosses zero at a different input period for each smoother setting.](assets/periodic-response.svg)
    
    *Figure 13. Independent cosine trials of amplitude 2 at every integer period from 4 through 128. Each trial discards the smallest whole number of cycles covering at least 640 samples, then measures an equally long interval. Successive cycles agree within $10^{-13}$ in the measured interval.*
    
    The closest sampled approaches to zero phase occur at periods **12, 22 and 32** for settings 10, 20 and 30 respectively. At the default, the measured phase at period 22 is −0.44°. At shorter periods the smoother’s delay can dominate; at longer periods the difference’s lead can dominate. Near alignment is possible without a universal zero-lag property.
    
    ### Changing amplitude and history
    
    ![Doubling the price amplitude from the outset reproduces the output waveforms in Figure 11.](assets/s08.svg)
    
    *Figure 14. Period 20, amplitude 4, final 120 of 1,280 samples. Compare Figure 11, where amplitude is 2.* [Interactive chart](assets/s08.html)
    
    The second price series equals twice the first minus 100. All corresponding finite outputs agree to within $10^{-13}$ for each setting. A change of amplitude partway through the series is different: the old history remains in the divisor.
    
    ![At the amplitude change the oscillator departs briefly from its repeating pattern before recovering.](assets/s09.svg)
    
    *Figure 15. Period 20, amplitude 2 up to index 511 and 8 from index 512 (08:32). The chart shows indices 452–652 of 1,024.* [Interactive chart](assets/s09.html)
    
    RMS rises from 0.8740 at index 511 to 1.0775 at 512. The first two differences across the change mix old and new amplitudes. At 563 the entire window consists of differences at the new scale and RMS is 3.4961. Against an unchanged amplitude-2 control, the default output differs most by 0.3993 at offset 3. The last difference exceeding 0.001 occurs at offset 54. The filter remembers the transition beyond the replacement of the RMS window.
    
    ### Two movements sharing a divisor
    
    ![The faster wave dominates the oscillator even though both input components have equal price amplitude.](assets/s10.svg)
    
    *Figure 16. Two cosines of periods 8 and 64, each with amplitude 2 and zero phase, added about 100. Final 256 of 1,280 samples; projections use the final 640.* [Interactive chart](assets/s10.html)
    
    For $P=20$, the eight-sample component changes little, from 0.1508 alone to 0.1492 in the mixture. The 64-sample component falls from 0.9833 to 0.0996. Its phase changes from +62.8° to +59.9°. The fast wave produces much larger two-sample changes and therefore supplies most of the energy in the common divisor. Smoothing it away later cannot restore the sensitivity lost earlier. Adding the two separate oscillator outputs would give a very different result.
    
    ## Interpretation and limitations
    
    The sign summarizes recent filtered direction. A move toward zero indicates weakening in that measurement, whether caused by a smaller numerator, a larger divisor or the smoother’s own motion. The step experiment shows that even a change of sign need not imply a price reversal. The ramp shows why a sustained high reading need not imply exhaustion.
    
    The choice of measurement matters. The forward Fisher transform emphasizes extremes of an already scaled input. The [SuperSmoother](../super-smoother/readme.md) alone can retain price units. Ehlers’ [Ultimate Oscillator](../ultimate-oscillator/readme.md) normalizes the difference between two filter outputs. ELOSC instead scales and limits a two-sample change **before** smoothing it.
    
    An apparent lead on a regular wave is compatible with using only present and past observations. Confirmation of a local maximum requires a later decline. A strategy would need a precise confirmation rule, an execution time, costs and independent evaluation. The oscillator supplies none of these, nor a probability of reversion.
    
    ## References
    
    [BibTeX](references.bib)
    
    Ehlers, J. F. (2002, November). Using the Fisher transform. *Technical Analysis of Stocks & Commodities, 20*(11), 40–42. [Publisher record](https://store.traders.com/v2040usfistr.html)
    
    Ehlers, J. F. (2004, May). The inverse Fisher transform. *Technical Analysis of Stocks & Commodities, 22*(5), 38–40, 42. [Publisher record](https://store.traders.com/v223infitrby.html)
    
    Ehlers, J. F. (2021, May). A technical description of market data for traders. *Technical Analysis of Stocks & Commodities, 39*(5), 8–14.
    
    Ehlers, J. F. (2022, February). Inverse Fisher transform redux: An elegant oscillator. *Technical Analysis of Stocks & Commodities, 40*(2), 20–23. [Publisher record](https://store.traders.com/stcov402infi.html)
    
    Technical Analysis, Inc. (2022, February). Traders’ tips. *Technical Analysis of Stocks & Commodities, 40*(2), 50–56.
    
    ## Appendix A. Differencing and whitening
    
    Write $q=z^{-1}$ for a one-sample delay and $\omega$ for angular frequency in radians per sample. On a complex sinusoid a delay multiplies the input by $e^{-i\omega}$. The response of the [two-sample difference](#change-and-scale) is therefore
    
    $$
    D(z)=1-q^2,\qquad D(e^{i\omega})=2i\sin(\omega)e^{-i\omega}.
    $$
    
    The magnitude vanishes at zero and at $\pi$ and peaks at $\pi/2$. For small positive frequencies, the magnitude is approximately $2\omega$. If input power is proportional to $1/\omega^2$ over that region, multiplication by $4\sin^2\omega$ makes the result approximately flat. This conditional flattening is the whitening argument, not a claim of independent observations or a flat spectrum at all frequencies.
    
    ## Appendix B. Filter memory
    
    Collecting the delayed outputs on the left of the [smoothing recurrence](#recursive-smoothing) gives
    
    $$
    H_{SS}(z)=\frac{(c_1/2)(1+q)}{1-c_2q-c_3q^2}.
    $$
    
    The numerator cancels exact alternation. The denominator factors as $(1-a_1e^{i\theta}q)(1-a_1e^{-i\theta}q)$. Both poles have radius $a_1<1$ in exact arithmetic. After the drive stops, a damped oscillation remains. Increasing $P$ brings the radius closer to one and slows the decay. A negative lobe means the impulse weights are not all positive, so the recurrence is not a convex average of bounded values. Figure 5 demonstrates the consequence.
    
    ## Appendix C. The limiter comparison
    
    Ehlers (2022, Figure 2 and accompanying listing) used a separate six-term smoother for the hard and soft paths. For a sequence $u$ its output is
    
    $$
    \frac{u_t+2u_{t-1}+3u_{t-2}+3u_{t-3}+2u_{t-4}+u_{t-5}}{12}.
    $$
    
    The weights come from cascading three- and four-sample means: $(1+q+q^2)(1+q+q^2+q^3)/12$. Their symmetry places the center 2.5 samples back. Unlike the recursive smoother these weights are nonnegative and sum to one.
    
    The soft path uses $u_t=\tanh(d_t/R_t)$ for positive RMS. The hard path clips **raw** $d_t$ to ±1 price unit. Changing the price unit changes that threshold’s meaning. The example varies normalization as well as limiter shape; [Figure 4](#soft-limiting) holds the input scale fixed. Neither comparison line is a second ELOSC output.
    
    ## Appendix D. Implementation and reproduction
    
    ### Which variant is plotted?
    
    The [Go](../../../../go/indicators/johnehlers/elegantoscillator/elegantoscillator.go) and [TypeScript](../../../../ts/indicators/john-ehlers/elegant-oscillator/elegant-oscillator.ts) implementations use full-precision constants. The article and TradeStation use $1.414\times3.14159/P$ in the negative exponent and $1.414\times180/P$ **degrees** in the cosine. With identical startup, substituting these printed constants changes the default output by at most 0.00013561 on the [252-close fixture](../../../../py/indicators/john_ehlers/elegant_oscillator/test_testdata.py). This is a comparison calculation, not a public coefficient switch.
    
    The original listing forces its first two chart outputs to zero and assumes access to chart history. It leaves division by an all-zero RMS unspecified. The library instead requires 50 actual differences and uses the neutral branch described above. The research prototype rejects missing prices, whereas the library skips `NaN` without advancing time. The MetaStock listing substitutes a normalized value of one at zero RMS, and the TradingView listing exposes the RMS length and supplies fallback history (Technical Analysis, Inc., 2022, MetaStock and TradingView sections). Matching the name and period alone does not reconcile these variants.
    
    For numerical reproduction, sum the 50 squares newest first, use the exponential ratio and multiply the limiter sum by $c_1$ before dividing by two. At fixture index 51, $d=-1.685$, $R\approx3.014482210927774$ and $f\approx-0.507211553544146$. With $P=20$ the first output is $-0.0200440670989905$. Every 252-observation case has 51 missing and 201 finite values, including the fractional setting 20.5.
    
    ### Regenerating the evidence
    
    From the repository root, with Go, Node.js, Python 3 and Playwright with Chromium available:
    
    ```sh
    (cd go && go build ./cmd/istudy)
    cd notes/indicators/john-ehlers/elegant-oscillator
    bash assets/run.sh --svg
    ```
    
    Omit `--svg` to rebuild the inputs, HTML, measurements and explanatory diagrams without launching Chromium. The [runner](assets/run.sh) uses [deterministic inputs](assets/inputs.py) and the ten numbered settings. The [independent calculation](assets/analysis.py) uses accurate batch sums and the hyperbolic tangent, checks the published chart samples and timestamps, and compares the twelve fixture settings 1, 2, 3, 5, 8, 10, 15, 20, 20.5, 30, 50 and 252 with absolute tolerance $10^{-13}$. It supplies the measurements for the [six explanatory diagrams](assets/figures.py).
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/references.bib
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
      pages = {8--14}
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
      note = {Consulted the accompanying TradeStation, MetaStock and TradingView listings in the supplied February code collection}
    }

## Activity

    Opened https://store.traders.com/v2040usfistr.html

## Activity

    Searched the web for site:store.traders.com Ehlers "Using The Fisher Transform" 2002 20:11

## Assistant

I’ll rerun the complete workflow and check the equations, links, and bibliography.

## Activity

    $ cd notes/indicators/john-ehlers/elegant-oscillator && ISTUDY=/tmp/elosc-istudy NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules bash assets/run.sh --svg > /tmp/elosc-run.log && tail -13 /tmp/elosc-run.log
    Closest to zero phase: 10 (12, 0.7977671180205257, -2.5452504462612766)
    Closest to zero phase: 20 (22, 0.7561727354019597, -0.4365887844163426)
    Closest to zero phase: 30 (32, 0.7366259821605673, -0.6104895776864661)
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s02.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s03.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s04.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s05.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s06.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s07.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s08.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s09.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/elegant-oscillator/assets/s10.svg
    ✓ • 6.15s

## Activity

    Opened https://store.traders.com/stcov402infi.html

## Activity

    Searched the web for site:store.traders.com "Inverse Fisher Transform Redux" 40: Ehlers

## Activity

    Opened https://store.traders.com/stcov402infi.html

## Activity

    $ git diff --check; git status --short; cd notes/indicators/john-ehlers/elegant-oscillator && python3 - <<'PY'
        import re,pathlib,xml.etree.ElementTree as xml,json
        text=pathlib.Path('readme.md').read_text(); paths=re.findall(r'\]\(([^)]+)\)',text); anchors=[re.sub('[^a-z0-9 -]','',name.lower()).replace(' ','-') for name in re.findall(r'^#+ (.+)',text,re.M)];print('links',len(paths),'bad', [path for path in paths if not (path.startswith('http') or path[1:] in anchors or pathlib.Path(path).exists())]);print('figures',re.findall(r'\*Figure (\d+)\.',text));print('words',len(text.split()));
        for file in pathlib.Path('assets').glob('*.svg'):
         root=xml.parse(file).getroot();assert 'viewBox' in root.attrib
        for file in pathlib.Path('assets').glob('*.json'):
         assert file.with_suffix('.svg').is_file() and file.with_suffix('.html').is_file();json.loads(file.read_text())
        bib=pathlib.Path('references.bib').read_text(); print('bib', re.findall(r'@article\{([^,]+),',bib));assert bib.count('{')==bib.count('}');assert all(url in text for url in re.findall(r'url = \{([^}]+)\}',bib));
        PY
        node <<'JS'
        const katex = require('/home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/katex'); const source=require('fs').readFileSync('readme.md','utf8');let count=0;for(const [whole,display,inline] of source.matchAll(/\$\$([\s\S]*?)\$\$|\$([^$\n]+)\$/g)){katex.renderToString(display||inline,{displayMode:!!display,throwOnError:true,strict:'error'});count++}console.log(count,'math fragments rendered');
        JS
        rg -n 'store.traders.com' ../*/*.bib | head -20; du -sh .; ls -l ../super-smoother/readme.md
    ?? notes/indicators/john-ehlers/elegant-oscillator/
    links 49 bad []
    figures ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '11', '12', '13', '14', '15', '16']
    words 3797
    bib ['ehlers2002fisher', 'ehlers2004inversefisher', 'ehlers2021marketdata', 'ehlers2022inversefisher', 'tasc2022traderstips02']
    82 math fragments rendered
    ../ultimate-strength-index/references.bib:10:  url     = {https://store.traders.com/stcov402yani.html},
    ../ultimate-strength-index/references.bib:23:  url     = {https://store.traders.com/stcov428ulsm.html},
    ../ultimate-strength-index/references.bib:36:  url     = {https://store.traders.com/stcov428ulst.html},
    ../ultimate-strength-index/references.bib:49:  url     = {https://store.traders.com/stcov424trti8.html},
    ../ultimate-channel/references.bib:28:  url     = {https://store.traders.com/stcov428ulch.html},
    ../ultimate-channel/references.bib:42:  url     = {https://store.traders.com/stcov428ulsm.html},
    ../ultimate-channel/references.bib:65:  url     = {https://store.traders.com/stcov424trti4.html},
    ../ultimate-bands/references.bib:28:  url     = {https://store.traders.com/stcov428ulch.html},
    ../ultimate-bands/references.bib:42:  url     = {https://store.traders.com/stcov428ulsm.html},
    ../ultimate-bands/references.bib:55:  url     = {https://store.traders.com/stcov424trti4.html},
    ../super-smoother/references.bib:34:  url     = {https://store.traders.com/stcov321pran.html},
    ../super-smoother/references.bib:47:  url     = {https://store.traders.com/stcov325trti.html},
    ../ultimate-smoother/references.bib:29:  url     = {https://store.traders.com/stcov321pran.html},
    ../ultimate-smoother/references.bib:42:  url     = {https://store.traders.com/stcov428ulsm.html},
    ../ultimate-smoother/references.bib:55:  url     = {https://store.traders.com/stcov424trti3.html},
    ../auto-correlation-periodogram/references.bib:22:  url     = {https://store.traders.com/ch9s2012.html},
    ../elegant-oscillator/references.bib:10:  url = {https://store.traders.com/v2040usfistr.html},
    ../elegant-oscillator/references.bib:24:  url = {https://store.traders.com/v223infitrby.html},
    ../elegant-oscillator/references.bib:48:  url = {https://store.traders.com/stcov402infi.html},
    7.0M    .
    -rw-r--r-- 1 dev dev 24752 Dec 30 21:37 ../super-smoother/readme.md
    ✓ • 116ms

## Activity

    Searched the web for site:store.traders.com "Inverse Fisher Transform Redux" Ehlers 2022

## Activity

    Opened https://store.traders.com/v223infitrby.html

## Activity

    Searched the web for site:store.traders.com "Using The Fisher Transform" 20:11 Ehlers 40 2002

## Reasoning

I'm looking at a mix-up in the projections from my `analysis.py`. I see I need to fix the mixed peak reporting and check for any NaNs or errors. I'll automate the market counts and rerun the analysis.

## Assistant

The rebuild passed. I’ll tighten the checks for missing values and mixed-frequency measurements.

## Activity

    $ cd notes/indicators/john-ehlers/elegant-oscillator && apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: assets/analysis.py
        @@
        -from inputs import tone
        +from figures import draw
        +from inputs import tone
        @@
                 values = calculate(prices, edge)[-1]
                 assert len(expected) == len(values) == 252 and all(map(math.isnan, expected[:51]))
        +        assert all(map(math.isfinite, expected[51:])) and all(value is None for value in values[:51])
        @@
        -        change, rms, limited, values = calculate(prices, edge)
        +        change, rms, _, values = calculate(prices, edge)
        @@
        -            print('zero crossings', sum(left['value'] * right['value'] < 0 for left, right in zip(visible, visible[1:])))
        +            crossings = sum(left['value'] * right['value'] < 0 for left, right in zip(visible, visible[1:]))
        +            assert crossings == {10: 61, 20: 37, 30: 21}[edge]
        +            print('zero crossings', crossings)
        @@
        -            settle = 1 + max(index for index, value in enumerate(tail) if abs(value) > 0.02 * max(tail))
        +            threshold = 0.02 * max(tail)
        +            settle = 1 + max(index for index, value in enumerate(tail) if abs(value) > threshold)
        @@
        -                peak = max(range(period), key=lambda index: values[640 + index])
        -                print('period, amplitude, phase°, 3rd, peak offset:', period, abs(component),
        -                      math.degrees(cmath.phase(component)), abs(projection(values[640:], period, 3)),
        -                      (peak + period // 2) % period - period // 2)
        +                print('period, amplitude, phase°:', period, abs(component), math.degrees(cmath.phase(component)))
        +                if len(periods) == 1:
        +                    peak = max(range(period), key=lambda index: values[640 + index])
        +                    print('3rd, peak offset:', abs(projection(values[640:], period, 3)),
        +                          (peak + period // 2) % period - period // 2)
        @@
        -    curves = sweep()
        -    from figures import draw
        -    draw(coefficients, calculate, curves)
        +    draw(coefficients, calculate, sweep())
        *** End Patch
        PATCH
        sha256sum assets/*.svg > /tmp/elosc-final-svg.sha256 && ISTUDY=/tmp/elosc-istudy bash assets/run.sh >/tmp/elosc-final.log && sha256sum --check --quiet /tmp/elosc-final-svg.sha256 && tail -3 /tmp/elosc-final.log; git status --short; git diff --check; rg -l '/home/dev|/tmp/' assets -g '*.html' -g '*.svg' | head
    Success. Updated the following files:
    M assets/analysis.py
    Closest to zero phase: 10 (12, 0.7977671180205257, -2.5452504462612766)
    Closest to zero phase: 20 (22, 0.7561727354019597, -0.4365887844163426)
    Closest to zero phase: 30 (32, 0.7366259821605673, -0.6104895776864661)
    ?? ./
    ✓ • 3.09s

## Activity

    $ for page in v2040usfistr v223infitrby stcov402infi; do curl -fsSL --max-time 10 "https://store.traders.com/$page.html" | rg -oi '<title>[^<]+|[0-9]+:[0-9]+ \([^)]+\)' | head -3; done
    curl: (7) Failed to connect to localhost port 3128 after 0 ms: Couldn't connect to server
    curl: (7) Failed to connect to localhost port 3128 after 0 ms: Couldn't connect to server
    curl: (7) Failed to connect to localhost port 3128 after 0 ms: Couldn't connect to server
    ✓ • 0ms

## Activity

    $ for page in v2040usfistr v223infitrby stcov402infi; do curl -fsSL --max-time 10 "https://store.traders.com/$page.html" | rg -oi '<title>[^<]+|[0-9]+:[0-9]+ \([^)]+\)' | head -3; done
    <title>V. 20:11 (40-42): Using The Fisher Transform by John F. Ehlers
    20:11 (40-42)
    20:11 (40-42)
    <title>V. 22:5 (38-40,42): The Inverse Fisher Transform by John F. Ehlers
    22:5 (38-40,42)
    22:5 (38-40,42)
    <title>Stocks & Commodities V. 40:02 (20
    40:02 (2023)
    ✓ • 1.81s

## Activity

    $ curl -fsSL --max-time 10 https://store.traders.com/stcov402infi.html | rg -i 'Elegant Oscillator|40:02|stcov40.*trti' | cut -c1-235 | head -10; curl -fsSL --max-time 12 https://www.traders.com/Documentation/FEEDbk_docs/2022/02/TradersTips.html | rg -i 'Robinson|Elegant Oscillator|<title>' | cut -c1-180 | head -6
    <title>Stocks & Commodities V. 40:02 (20�23): Inverse Fisher Transform Redux by John F. Ehlers</title><link rel="stylesheet" type="text/css" href="css-base.css" /><link rel="stylesheet" type="text/css" href="css-element.css" /><link re
            <div id="bodyshell"><div id="bodycontent"><div class="breadcrumbs"><a href="index.html">Home</a> &gt; <a href="articles.html">Articles</a> &gt; <a href="volume402022.html">Volume 40 (2022)</a> &gt; <a href="ch2f2017.html">Chapt
    </div><div id="caption"><h2 id="itempage-captiontitle">Product Description</h2><div>Inverse Fisher Transform Redux by John F. Ehlers<br /><br /><i>Swing traders will welcome the improved timing capabil-ity of the indicator presented he
    <script type="text/javascript">var PAGE_ATTRS = {'storeId': 'traderscom', 'itemId': 'stcov402infi', 'isOrderable': '1', 'name': 'Stocks & Commodities V. 40:02 (2023): Inverse Fisher Transform Redux by John F. Ehlers', 'salePrice': '2.9
    curl: (22) The requested URL returned error: 403
    ✓ • 937ms

## Activity

    $ for page in ch2f2017 volume392021; do curl -fsSL --max-time 10 "https://store.traders.com/$page.html" | iconv -f WINDOWS-1252 -t UTF-8 | rg -oi 'href="[^"]+">[^<]*(Traders.? Tips|May 2021)[^<]*|<title>[^<]*' | head -10; done
    <title>Chapter 2 (February 2022)
    <title>Volume 39 (2021)
    ✓ • 1.09s

## Activity

    $ for page in ch2f2017 volume392021; do curl -fsSL --max-time 10 "https://store.traders.com/$page.html" | iconv -f WINDOWS-1252 -t UTF-8 | rg -oi '.{0,80}(Traders.{1,12}Tips|May 2021|stcov40[0-9]+trti).{0,85}' | head -9; done
    tr><tr><td width="33%" class="horizontal-seperator vertical-seperator"><a href="stcov405trti1.html"><img src="https://s.turbifycdn.com/aah/traderscom/thumbnail-17230.gif" width=
    order="0" hspace="0" vspace="0" alt="Stocks &amp; Commodities V. 40:02 (50–56): Traders’ Tips by Technical Analysis, Inc." title="Stocks &amp; Commodities V. 40:02 (50–56): Trade
    rs’ Tips by Technical Analysis, Inc." /></a><div class="name"><a href="stcov405trti1.html" title="Stocks &amp; Commodities V. 40:02 (50–56): Traders’ Tips by Technical
    Analysis, Inc.">Stocks & Commodities V. 40:02 (50–56): Traders’ Tips by Technical Analysis, Inc.</a></div><div class="price-bold">$3.95</div><div id="ys_
    promoitem" itemid="stcov405trti1" itemcode="V40C02_380TIPS"></div></td><td width="33%" class="horizontal-seperator">
    9.gif" width="76" height="100" border="0" hspace="0" vspace="0" alt="Chapter 5 (May 2021)" title="Chapter 5 (May 2021)" /></a><div class="name"><a href="ch5m2017.html" title
    ="Chapter 5 (May 2021)">Chapter 5 (May 2021)</a></div></td></tr><tr><td width="33%" class="horizontal-seperator vertical-seperat
    ✓ • 1.14s

## Activity

    $ for page in ch5m2017 stcov405trti1; do curl -fsSL --max-time 10 "https://store.traders.com/$page.html" | iconv -f WINDOWS-1252 -t UTF-8 | rg -oi '<title>[^<]*|.{0,85}Technical Description.{0,100}' | head -6; done
    <title>Chapter 5 (May 2021)
    0" border="0" hspace="0" vspace="0" alt="Stocks &amp; Commodities V. 39:05 (8–14): A Technical Description Of Market Data For Traders by John F. Ehlers" title="Stocks &amp; Commodities V. 39:05 (8–14): A Te
    name"><a href="stcov398tede.html" title="Stocks &amp; Commodities V. 39:05 (8–14): A Technical Description Of Market Data For Traders by John F. Ehlers">Stocks & Commodities V. 39:05 (8–14): A Technical Des
    <title>Stocks & Commodities V. 40:02 (50–56): Traders’ Tips by Technical Analysis, Inc.
    ✓ • 1.16s

## Activity

    $ curl -fsSL --max-time 10 https://store.traders.com/stcov398tede.html | iconv -f WINDOWS-1252 -t UTF-8 | rg -oi '<title>[^<]*'
    <title>Stocks & Commodities V. 39:05 (8–14): A Technical Description Of Market Data For Traders by John F. Ehlers
    ✓ • 506ms

## Assistant

All five publisher records are verified. I’ll add the final two links and check the file inventory.

## Activity

    $ cd notes/indicators/john-ehlers/elegant-oscillator && apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: references.bib
        @@
        -  pages = {8--14}
        +  pages = {8--14},
        +  url = {https://store.traders.com/stcov398tede.html},
        +  urldate = {2026-12-31}
        @@
           pages = {50--56},
        +  url = {https://store.traders.com/stcov405trti1.html},
        +  urldate = {2026-12-31},
        *** Update File: readme.md
        @@
        -Ehlers, J. F. (2021, May). A technical description of market data for traders. *Technical Analysis of Stocks & Commodities, 39*(5), 8–14.
        +Ehlers, J. F. (2021, May). A technical description of market data for traders. *Technical Analysis of Stocks & Commodities, 39*(5), 8–14. [Publisher record](https://store.traders.com/stcov398tede.html)
        @@
        -Technical Analysis, Inc. (2022, February). Traders’ tips. *Technical Analysis of Stocks & Commodities, 40*(2), 50–56.
        +Technical Analysis, Inc. (2022, February). Traders’ tips. *Technical Analysis of Stocks & Commodities, 40*(2), 50–56. [Publisher record](https://store.traders.com/stcov405trti1.html)
        *** End Patch
        PATCH
        python3 - <<'PY'
        import re,pathlib,collections
        text=pathlib.Path('readme.md').read_text(); bib=pathlib.Path('references.bib').read_text(); assert set(re.findall(r'url = \{([^}]+)\}',bib))==set(re.findall(r'\]\((https:[^)]+)\)',text)); assert len(set(re.findall(r'@article\{(\w+),',bib)))==5; assert bib.count('{')==bib.count('}'); print(collections.Counter(file.suffix for file in pathlib.Path('.').rglob('*') if file.is_file()))
        PY
        git diff --check; git status --short --show-stash
    Success. Updated the following files:
    M references.bib
    M readme.md
    Counter({'.svg': 16, '.json': 10, '.html': 10, '.csv': 9, '.py': 3, '.md': 1, '.bib': 1, '.sh': 1})
    ?? ./
    ✓ • 31ms

## Assistant

Implemented the **Elegant Oscillator (ELOSC)** encyclopedia entry in `notes/indicators/john-ehlers/elegant-oscillator/`.

- `readme.md` — complete article with mathematical derivations, market analysis, controlled experiments and four appendices.
- `references.bib` — five verified publication records.
- `assets/` — 10 interactive HTML studies, 16 SVG figures, synthetic datasets and reproducible generation scripts.

**Validation:** All five language implementations passed their targeted tests. All 12 reference cases and chart calculations passed the independent numerical checks at `1e-13` tolerance. All 82 mathematical expressions rendered successfully.

The experiments also confirm that ELOSC can exceed ±1 and that near-zero phase alignment depends on the input period.

No library code was changed.
