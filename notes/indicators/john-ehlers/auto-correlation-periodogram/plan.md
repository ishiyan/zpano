# Codex conversation

## User

Read `notes/indicators/shared/skills/indicator-description/SKILL.md` and plan an entry on Ehlers' AutoCorrelation Periodogram using readme/indicators/john-ehlers/auto-correlation-periodogram/description.md.”
Write output to `notes/indicators/john-ehlers/auto-correlation-periodogram/`.

## Assistant

I’ll check the skill, source description, and nearby entry plans.

## Activity

    $ cat readme/indicators/john-ehlers/auto-correlation-periodogram/description.md; ls notes/indicators/john-ehlers/; ls notes/indicators/shared/skills/indicator-description/
    # Autocorrelation periodogram with dominant cycle
    
    This folder is a working, standard-library-only Python research master for John
    F. Ehlers' **Autocorrelation Periodogram**. Its default implements the
    EasyLanguage sidebar of *Measuring Market Cycles*, TASC September 2016. An
    explicit `source="book"` variant implements the intended calculation in
    *Cycle Analytics for Traders* (2013), Chapter 8, Listing 8-3, with a corrected
    complete-turn Fourier angle. Each update returns **both a structured spectral
    heatmap column and a real-valued dominant-cycle period in bars**.
    
    The master is [auto-correlation-periodogram.py](auto-correlation-periodogram.py).
    The prior [investigation](investigation.md) records comparisons with the article,
    book, Trader's Tips, and the copied zpano implementations. This document is
    self-contained: a conversion agent does not need those original files to
    understand the equations, source choices, startup, outputs, or fixtures.
    
    ## Physical ideas and theoretical background
    
    ### Cycles in noisy observations
    
    Prices can be considered a sampled signal composed of changing cyclic
    components, trends, and noise. A useful conceptual model is
    
    $$
    x_t = T_t + \sum_k A_k(t)\cos\!\left(\phi_k(t)\right)+\epsilon_t,
    \qquad
    \phi_k(t)-\phi_k(t-1)\approx\frac{2\pi}{p_k(t)}.
    $$
    
    This decomposition explains the method; the master does not fit these separate
    terms. The periods, phases, amplitudes, and noise can all change with time.
    Ehlers describes market cycles as ephemeral. A measurement window must be long
    enough to average noise and short enough to follow a changing signal.
    
    One cycle contains 360 degrees, or $2\pi$ radians. If the observed phase change
    between successive bars were reliably $\Delta\phi$ degrees, a period estimate
    would be
    
    $$
    p = \frac{360}{\Delta\phi}.
    $$
    
    The article gives $360/20=18$ bars as an example. Its objection to direct
    bar-to-bar phase estimators is their sensitivity to noise. This indicator instead
    examines similarity over many delay lags, then analyzes periodicity across those
    lags. It does not use a phase accumulator, homodyne discriminator, maximum
    entropy spectral analysis (MESA), or a raw-price Fourier transform.
    
    Chapter 8 draws an analogy to noisy radar echoes. A fluctuating radar target
    can have random variations with memory, so its successive observations remain
    partially related. A simple illustrative synthetic-price model is
    
    $$
    z_t=\alpha\bigl(45+U_t\bigr)+(1-\alpha)z_{t-1},
    $$
    
    where $U_t$ is a uniform random number over a width of 10 and the book example
    uses $\alpha=0.05$. This is an EMA of random inputs, not an input generator used
    by this master. The historical analogy motivates correlating a current market
    sequence with delayed observations of itself.
    
    The book also describes long-memory autocorrelation through the power law
    
    $$
    \operatorname{Autocorrelation}(\ell)=C\ell^{-\alpha},
    $$
    
    where $C$ is a constant and $\alpha$ has nominal value one. This is a background
    model for nonzero lags, not a universal theorem about market prices, not a
    formula evaluated at zero lag, and not the estimator implemented here.
    
    ### Spectral dilation and normalized correlation
    
    The article calls the growth of market swing amplitude with cycle period
    **spectral dilation**. Similar-looking daily and weekly charts suggest a fractal
    scaling model: a longer period tends to have a larger swing. An approximate
    doubling of amplitude per octave corresponds to
    
    $$
    20\log_{10}(2)=6.020599913279624\ldots\ \mathrm{dB}.
    $$
    
    Chapter 7 uses a $1/F^\alpha$ spectral model to discuss this effect. Here $F$
    means frequency; it is unrelated to the filtered series $f_t$ defined below.
    An unnormalized raw-price transform can overemphasize large slow components.
    
    Pearson correlation divides covariance by both sample standard deviations.
    Consequently its result lies mathematically between $-1$ and $+1$ when the
    variance denominator is positive, regardless of a common amplitude scale.
    For a stationary sine wave averaged over a complete period,
    
    $$
    x_t=A\cos(\omega t+\phi),\qquad
    \rho(\ell)=\cos(\omega\ell),\qquad \omega=\frac{2\pi}{p}.
    $$
    
    At lag zero or one full period the correlation is $+1$; at half a period it is
    $-1$. The book loosely describes this as a sine-like variation across lag.
    Its zero-lag/full-period maxima correspond specifically to cosine in this
    idealized complete-period average. Changing $A$ changes covariance and variance
    together, leaving normalized correlation unchanged. This is the mechanism
    Ehlers uses to reduce amplitude scaling bias while retaining periodicity.
    
    The default estimator uses only **three samples per Pearson window**, not a
    complete sine period. Thus the exact cosine formula is an explanatory limit,
    not an identity for every default output. Mixed cycles, finite windows, phase,
    and changing amplitudes can still influence the estimate. Pearson normalization
    does not prove that all forms of fractal bias are removed.
    
    ### Roofing filters and noise
    
    A roofing filter combines a high-pass filter and a low-pass SuperSmoother. It
    reduces slow trend contamination and rapid fluctuations before correlation.
    Period and frequency are reciprocals: the high-pass filter passes relatively
    shorter periods, while the low-pass filter passes relatively longer periods.
    Their cutoffs are approximate transitions rather than a rectangular pass band.
    
    The book uses a two-pole high-pass filter and a 10-bar SuperSmoother. Chapter 7
    explains that a one-pole high-pass attenuates slow components at about 6 dB per
    octave, which can merely equalize their amplitude growth; adding a second pole
    increases slow-component rejection. The 2016 article deliberately uses the
    specified one-pole recurrence and an 8-bar SuperSmoother. The default master
    preserves the article rather than substituting the book's filter.
    
    Chapter 3 derives the two-pole SuperSmoother from a modified digital Butterworth
    filter, retaining recursive poles and adding a two-sample average in the input
    path. The average contributes half a bar of phase delay and introduces a zero
    at the Nyquist frequency. Two samples per cycle is the Nyquist limit; no
    distinct cycle shorter than this is measurable without aliasing. The master
    requires integer candidate periods strictly greater than two.
    
    The book discusses practical cutoffs near 8–10 bars because two- and four-bar
    cycles leave very little time to observe a turn and execute a trade. The
    SuperSmoother has about 12 dB per octave stop-band attenuation, helping suppress
    high-frequency sampled noise. Its recursive phase delay varies with frequency;
    this indicator does not produce a zero-delay or predictive estimate.
    
    ### Fourier analysis of the lag sequence
    
    The next stage correlates the raw autocorrelation coefficients with sinusoidal
    basis functions across **lag**, for every candidate period. The cosine and sine
    projections form two quadrature components. Their squared sum captures both
    phases, using the elementary identity from Chapter 8:
    
    $$
    A^2=A^2\sin^2(u)+A^2\cos^2(u).
    $$
    
    A Fourier transform of autocovariance is related to a power spectrum under the
    Wiener–Khinchin framework. This implementation is Ehlers' finite-lag,
    short-window Pearson construction, with additional spectral squaring and
    smoothing; it is not a textbook unbiased autocovariance spectral estimator.
    There is no Hann window, detrending regression, FFT normalization, or extra
    period-dependent compensation factor in either implemented profile.
    
    Ehlers emphasizes fast response, reduced spectral dilation bias, and dense
    period sampling without a long raw-price Fourier window. Candidate periods
    are evaluated individually; this is a direct Fourier projection rather than an
    FFT requiring uniform frequency bins. Dense integer period bins provide a fine
    display grid, but finite observations still limit the ability to separate
    nearby cycles. In period units the frequency spacing is nonuniform:
    
    $$
    \frac{1}{p}-\frac{1}{p+1}=\frac{1}{p(p+1)}.
    $$
    
    ### Normalization and the center of gravity
    
    The article compares each smoothed bin with the largest smoothed bin on the
    current bar. The book uses fast-attack, slow-decay automatic gain control (AGC):
    a new high power is accepted immediately, but an older normalization maximum
    decays only slowly. This is analogous to a radio receiver adjusting gain after
    a strong transmission. It allows the current spectrum to become dim when its
    power falls relative to a recent maximum.
    
    The dominant cycle uses a center of gravity, analogous to balancing masses
    along a beam. The period is position and power is mass. Only bins above the
    source-specific threshold contribute. Dividing total weighted position by
    total mass gives a fractional period. It does **not** select the single largest
    bin, fit phase, or round to an integer.
    
    ## Profiles and configuration
    
    | Parameter | Type and valid range | Default | Meaning |
    | --- | --- | --- | --- |
    | `source` | `"article"` or `"book"` | `"article"` | Chooses all source-specific filter, normalization, threshold, enhancement-order rules |
    | `min_period` | Integer at least 3; less than `max_period`; `None` selects profile default | Article 8; book 10 | Shortest spectrum bin and SuperSmoother cutoff, in bars |
    | `max_period` | Integer at least 5; greater than `min_period` | 48 | Longest spectrum bin, high-pass cutoff, and largest Pearson/DFT lag |
    | `averaging_length` | Integer 0 or at least 2 | 3 | 0 means $M=\ell$; positive means the same $M$ for every lag |
    | `enhance_resolution` | Boolean | `False` | Article cubes power before centroid; book squares display after centroid |
    
    Booleans and integral floats are rejected for integer parameters. Length one
    is rejected because one observation cannot have positive sample variance.
    The profile defaults produce exactly 41 article bins or 39 book bins. Changing
    the period bounds generalizes the cutoff and lag ranges as in the copied zpano
    implementation; those custom ranges are research configurations, not a claim
    that the article printed those settings.
    
    Coefficient calculations must remain finite and strictly stable in binary64;
    extreme periods that round poles to one or gains to zero are rejected. There
    is no arbitrary 48- or 70-element cap. Large periods require correspondingly
    large buffers and quadratic work.
    
    The following are fixed source settings, not additional parameter axes:
    
    | Setting | Article | Corrected book |
    | --- | --- | --- |
    | High-pass order | 1 | 2 |
    | First Fourier lag | 3 | 3 |
    | Power EMA new/old weights | 0.2 / 0.8 | 0.2 / 0.8 |
    | Squaring before EMA | Fourier magnitude to the fourth power | Same |
    | AGC denominator decay | Current maximum only | 0.995 |
    | Centroid inclusion threshold | 0.25 | 0.5 |
    | Enhancement exponent/order | 3, before centroid | 2, after centroid |
    | Minimum subtraction | None | None |
    
    Use `math.pi`, `math.sqrt(2.0)`, and `1.0/math.sqrt(2.0)` at full precision.
    The EMA weights, thresholds, and `0.995` are algorithm settings and remain as
    written. In particular, `0.995` is not replaced with `sqrt(0.991)`: the master
    follows Listing 8-3's chosen coefficient. Output text is rounded to **15
    significant decimal digits** only after the entire stream has been calculated.
    
    ## Complete calculation equations
    
    Let $t$ denote the zero-based index of an **accepted finite sample**, $x_t$ its
    price, $L$ the minimum/cutoff period, $H$ the maximum/cutoff period, and $f_t$
    the filtered series. All sine and cosine arguments below are **radians**.
    
    ### 1. Profile-specific high-pass filtering
    
    The article's full-precision recurrence is
    
    $$
    \theta_A=\frac{2\pi}{H},\qquad
    b_A=\frac{1-\sin\theta_A}{\cos\theta_A},\qquad
    h_t=\frac{1+b_A}{2}(x_t-x_{t-1})+b_Ah_{t-1}.
    $$
    
    The book's full-precision recurrence is
    
    $$
    \theta_B=\frac{2\pi}{\sqrt{2}H},\qquad
    \alpha_B=\frac{\cos\theta_B+\sin\theta_B-1}{\cos\theta_B},
    $$
    
    $$
    h_t=(1-\alpha_B/2)^2(x_t-2x_{t-1}+x_{t-2})
        +2(1-\alpha_B)h_{t-1}-(1-\alpha_B)^2h_{t-2}.
    $$
    
    The article coefficient $b_A$ is a recursive pole, whereas the book's
    $\alpha_B$ is used through $1-\alpha_B$. They are not interchangeable.
    
    ### 2. SuperSmoother, book Equation 3-3
    
    $$
    a=\exp\!\left(-\frac{\sqrt{2}\pi}{L}\right),\qquad
    c_2=2a\cos\!\left(\frac{\sqrt{2}\pi}{L}\right),\qquad
    c_3=-a^2,\qquad c_1=1-c_2-c_3,
    $$
    
    $$
    f_t=c_1\frac{h_t+h_{t-1}}{2}+c_2f_{t-1}+c_3f_{t-2}.
    $$
    
    The transfer functions, useful when assessing a port, are
    
    $$
    G_A(z)=\frac{(1+b_A)(1-z^{-1})/2}{1-b_Az^{-1}},
    $$
    
    $$
    G_B(z)=\frac{(1-\alpha_B/2)^2(1-2z^{-1}+z^{-2})}
    {1-2(1-\alpha_B)z^{-1}+(1-\alpha_B)^2z^{-2}},
    $$
    
    $$
    G_{SS}(z)=\frac{c_1(1+z^{-1})/2}{1-c_2z^{-1}-c_3z^{-2}}.
    $$
    
    The roofing response is the applicable $G_A$ or $G_B$ multiplied by $G_{SS}$.
    At $z=-1$, the SuperSmoother numerator is zero. At $z=1$, the high-pass
    numerator is zero. Recursive startup is specified separately below.
    
    ### 3. Pearson correlation for each lag
    
    For $\ell=0,1,\ldots,H$, choose
    
    $$
    M_\ell=\begin{cases}
    \texttt{averaging\_length},&\texttt{averaging\_length}>0,\\
    \ell,&\texttt{averaging\_length}=0.
    \end{cases}
    $$
    
    The paired windows run backward from their endpoints:
    
    $$
    X_j=f_{t-j},\qquad Y_j=f_{t-\ell-j},\qquad j=0,\ldots,M_\ell-1.
    $$
    
    Compute all five sums afresh, in increasing $j$ order:
    
    $$
    S_x=\sum_jX_j,\quad S_y=\sum_jY_j,\quad
    S_{xx}=\sum_jX_j^2,\quad S_{yy}=\sum_jY_j^2,\quad S_{xy}=\sum_jX_jY_j.
    $$
    
    $$
    V=(M_\ell S_{xx}-S_x^2)(M_\ell S_{yy}-S_y^2),\qquad
    \rho_t(\ell)=\frac{M_\ell S_{xy}-S_xS_y}{\sqrt V}\quad\text{if }V>0.
    $$
    
    If $V\leq0$, retain $\rho_{t-1}(\ell)$, initialized to zero. This is the
    literal conditional assignment of **both periodogram source listings**. It
    differs from resetting undefined correlation to zero in the copied estimator.
    There is no epsilon or clamp. Floating arithmetic can produce small deviations
    from mathematical $[-1,1]$ bounds, particularly for near-constant windows.
    
    With lag-dependent averaging, $M_0=0$ and $M_1=1$ leave correlations zero at
    those lags; neither lag enters the Fourier transform. Compute raw correlation,
    not $(\rho+1)/2$. That rescaling belongs only to the separate autocorrelation
    indicator in Listing 8-2.
    
    ### 4. Fourier projection and fourth-power smoothing
    
    For integer $p=L,\ldots,H$, independently compute
    
    $$
    C_t(p)=\sum_{n=3}^H\rho_t(n)\cos\!\left(\frac{2\pi n}{p}\right),\qquad
    S_t(p)=\sum_{n=3}^H\rho_t(n)\sin\!\left(\frac{2\pi n}{p}\right),
    $$
    
    $$
    Q_t(p)=C_t(p)^2+S_t(p)^2,
    $$
    
    $$
    R_t(p)=0.2\,Q_t(p)^2+0.8\,R_{t-1}(p).
    $$
    
    `SqSum` in the EasyLanguage listings corresponds to $Q$, already squared
    magnitude. The **second squaring** $Q^2$ is intentional source behavior and
    must not be removed as an apparent redundancy. EMA smooths over time for each
    period independently, never across adjacent period bins. All $R_{-1}(p)=0$.
    
    ### 5. Power normalization
    
    Let $R_t^{\max}=\max_{p=L}^H R_t(p)$. Then
    
    $$
    A_t=\begin{cases}
    R_t^{\max},&\text{article},\\
    \max(0.995 A_{t-1},R_t^{\max}),&\text{book}.
    \end{cases}
    \qquad A_{-1}=0,
    $$
    
    $$
    P_t(p)=\begin{cases}R_t(p)/A_t,&A_t>0,\\0,&A_t=0.\end{cases}
    $$
    
    The zero-denominator branch is an explicit master convention preventing the
    sources' unconditional division by zero. No minimum is subtracted. In the
    article, any positive finite spectrum has maximum normalized power one. In the
    book, the maximum can be less than one after a prior stronger signal.
    
    ### 6. Enhancement and dominant-cycle centroid
    
    For the article, use centroid and display weights
    
    $$
    W_t(p)=\begin{cases}P_t(p)^3,&\text{enhancement enabled},\\P_t(p),&\text{otherwise},\end{cases}
    \qquad \operatorname{Peak}_t=\max_p W_t(p).
    $$
    
    The contributing set is
    
    $$
    \mathcal S_A(t)=\{p:\operatorname{Peak}_t\geq0.25\ \text{and}\ W_t(p)\geq0.25\}.
    $$
    
    For the book, centroid weights remain $W_t(p)=P_t(p)$ and
    
    $$
    \mathcal S_B(t)=\{p:P_t(p)\geq0.5\}.
    $$
    
    For the appropriate contributing set, calculate
    
    $$
    \operatorname{Sp}_t=\sum_{p\in\mathcal S(t)}W_t(p),\qquad
    \operatorname{Spx}_t=\sum_{p\in\mathcal S(t)}p W_t(p).
    $$
    
    The persistent internal cycle, initialized $D_{-1}=0$, is
    
    $$
    D_t=\begin{cases}
    \operatorname{Spx}_t/\operatorname{Sp}_t,&\text{article and }\operatorname{Sp}_t\geq0.25,\\
    D_{t-1},&\text{article and }\operatorname{Sp}_t<0.25,\\
    \operatorname{Spx}_t/\operatorname{Sp}_t,&\text{book and }\operatorname{Sp}_t>0,\\
    D_{t-1},&\text{book and }\operatorname{Sp}_t=0.
    \end{cases}
    $$
    
    The article separately tests nonzero `Sp` before division; selecting any bin
    with weight at least 0.25 makes the valid-division condition above equivalent.
    Once a valid centroid has existed, its held value stays valid even if present
    spectral power is weak. The master tracks this with a `has_dominant` flag and
    exposes NaN rather than the internal initialization zero before the first
    centroid. A held value is a source rule, not proof that a current cycle exists.
    
    Article heatmap values are $W_t(p)$. Book heatmap values are
    
    $$
    Z_t(p)=\begin{cases}P_t(p)^2,&\text{enhancement enabled},\\P_t(p),&\text{otherwise}.\end{cases}
    $$
    
    Book display enhancement cannot affect its dominant cycle. Article enhancement
    changes threshold membership and weighting, so it can change its dominant
    cycle. Do not merge these stages into a common display-only exponent.
    
    ### 7. Heatmap and optional colors
    
    The numeric heatmap stores values shortest to longest, with
    
    $$
    \texttt{values}[i]=Z_t(L+i),\quad i=0,\ldots,H-L,
    \qquad z_{\min}=\min_i\texttt{values}[i],\quad z_{\max}=\max_i\texttt{values}[i].
    $$
    
    For article mode $Z_t=W_t$. The period axis has first $L$, last $H$, resolution
    one; it is inclusive at both ends. Time follows the caller's chronology.
    
    Both sources use the following continuous black–red–yellow color mapping:
    
    $$
    (\operatorname{Red},\operatorname{Green},\operatorname{Blue})=
    \begin{cases}
    (510z,0,0),&0\leq z\leq0.5,\\
    (255,255(2z-1),0),&0.5<z\leq1.
    \end{cases}
    $$
    
    Thus zero is black, 0.5 red, and one yellow. The article describes a display
    over about a 20-decibel range, but its code does not calculate logarithmic
    decibels; the master retains its normalized numeric values. RGB rounding and
    rendering belong to a chart layer, not the numerical reference.
    
    ## Startup, missing inputs, and numerical contract
    
    The supplied sources are fragments from chart environments with implicit
    historical-series initialization. The master defines the following standalone
    rules, consistent with the investigation's direct comparisons:
    
    1. Initialize absent raw prices, high-pass outputs, filtered history,
       correlations, per-bin EMA powers, AGC maximum, and internal dominant cycle
       to zero. Run filters and the remaining source calculations from the first
       accepted finite input. No forced first-bar filter guard is added.
    2. Continue all internal calculations during public warm-up. Public NaNs never
       enter the finite recursive histories. Correlation and gain-control startup
       effects remain part of the reference.
    3. Allocate $B=H+M$ filtered slots for fixed averaging length $M$, or $B=2H$
       for lag-dependent averaging. The oldest requested index is $B-1$. The first
       accepted sample occupies newest slot zero; the first public column appears
       after **$B$ accepted samples**, at zero-based input index **$B-1$** when
       there are no missing inputs. All prior columns are empty with NaN extrema
       and NaN dominant cycle. `warmup_bars` equals $B-1$.
    4. A `NaN` input returns an empty column with NaN extrema/cycle and does not
       increment `samples_seen`, shift history, decay AGC, or change the last
       accepted `output`/`state`. The next finite value is adjacent in the accepted
       sample stream. Infinity or overflowing intermediate arithmetic raises
       `ValueError` without changing state.
    5. `is_primed` means the history has filled. It does not guarantee a nonzero
       spectrum or a current cycle. After priming, an all-zero finite input stream
       produces a zero-filled heatmap and a NaN dominant cycle until a centroid has
       existed. A held earlier centroid can be returned on a later weak spectrum.
    6. A positive constant price has a startup transient because absent raw prices
       were seeded with zero. Do not replace absent prices with the first observed
       value or assert that a constant nonzero stream must immediately have zero
       spectral power. The book AGC may remember the transient for a long time.
    7. `reset()` restores all initial state and permits an identical replay.
       Returned heatmap lists are independent snapshots. Modifying them cannot
       affect later recursive calculations.
    
    For default $H=48,M=3$, $B=51$: the first 50 rows are NaN-masked and row 50 is
    the first heatmap. With default maximum and $M=\ell$, $B=96$: the first 95
    rows are masked. The article's informal "48-bar block" description omits the
    extra samples needed by its delayed Pearson windows. This master's full-history
    priming is explicit and reproducible; it is not a filter-settling guarantee.
    
    All arithmetic uses ordinary IEEE binary64, sequential newest-to-oldest Pearson
    sums, increasing Fourier lags, and increasing candidate periods. The implementation
    does not use NumPy, pandas, complex-number helpers, compensated sums, mean-centered
    Pearson reformulations, a rolling covariance formula, or a fused recurrence.
    Such substitutions may change low bits or near-threshold membership. Library
    trigonometric implementations can differ slightly across languages; comparison
    should allow a small binary64 tolerance rather than exact decimal identity.
    Python-generated decimal fixture literals match exactly across all five files.
    The independent degree-based source test uses relative/absolute tolerance
    $2\times10^{-10}$; a port may begin with that tolerance while validating
    threshold decisions separately.
    
    ## Algorithmic flow
    
    ```mermaid
    flowchart TD
        A[One scalar sample and optional time] --> B{NaN input?}
        B -->|Yes| C[Return empty heatmap and NaN cycle; retain state]
        B -->|No| D[Validate finite sample]
        D --> E{Source profile}
        E -->|Article| F[One-pole high-pass at H]
        E -->|Book| G[Two-pole high-pass at H]
        F --> H[SuperSmoother at L; shift finite filtered history]
        G --> H
        H --> I[Pearson correlations for lags 0 through H]
        I --> J[DFT over lags 3 through H for each period L through H]
        J --> K[Square magnitude again; EMA independently per period]
        K --> N{Source profile}
        N -->|Article| O[Normalize by current maximum]
        N -->|Book| P[Normalize by fast attack and 0.995 decay maximum]
        O --> Q[Optional cube; centroid at threshold 0.25]
        P --> R[Centroid at threshold 0.5; optional display square afterward]
        Q --> S[Hold previous cycle if no qualifying power]
        R --> S
        S --> T[Commit finite internal state]
        T --> U{Full history primed?}
        U -->|No| V[Return empty heatmap and NaN cycle]
        U -->|Yes| W[Return heatmap values and extrema; cycle or NaN if never estimated]
    ```
    
    The per-sample work is approximately $O(HM_{\max}+(H-L+1)(H-2))$. The bounded
    filtered history is $H+M_{\max}$ elements; correlations need $H+1$ elements and
    smoothed power needs $H-L+1$. The master precomputes the Fourier sine/cosine
    tables, using $2(H-L+1)(H-2)$ additional numbers. A port can compute these angles
    on demand if memory is more important than speed, while retaining summation
    order and full-precision angles.
    
    ## Usage and outputs
    
    The following assumes the hyphenated master is loaded through Python `runpy`:
    
    ```python
    from pathlib import Path
    import runpy
    
    master = runpy.run_path(str(Path("auto-correlation-periodogram.py")))
    Indicator = master["AutoCorrelationPeriodogram"]
    prices = runpy.run_path("test_testdata.py")["INPUT_CLOSE"]
    
    indicator = Indicator()  # Article: 8..48, M=3, enhancement off.
    for close in prices:
        result = indicator.update(close)
        if not result.heatmap.is_empty():
            print(result.dominant_cycle, result.heatmap.values)
    
    book = Indicator(source="book")  # Corrected book: 10..48, M=3.
    ```
    
    `PeriodogramOutput` is a named tuple with fields `heatmap` and `dominant_cycle`.
    The heatmap preserves the copied output structure's field names: `time`,
    `parameter_first`, `parameter_last`, `parameter_resolution`, `value_min`,
    `value_max`, and `values`. `time` may be `None`. No bar/quote/trade framework is
    needed, and every scalar is used directly; there is no hidden median-price
    conversion. The data generation uses the required **252 INPUT_CLOSE** values,
    not the copied implementations' median-price fixtures.
    
    Read-only `parameters`, `state`, `samples_seen`, `is_primed`, `warmup_bars`, and
    `output` expose resolved configuration and diagnostic information. `state`
    contains high-pass and filtered values, raw correlations, smoothed power,
    normalization maximum, and the finite internal cycle, including startup.
    
    The dominant cycle can tune other indicators. Ehlers recommends approximately
    half the measured period for RSI and stochastic lookbacks, and a full period
    for CCI. The strategy's integer rounding belongs to that consuming indicator;
    the periodogram output remains fractional. A multi-peak spectrum can place
    its centroid between peaks. A current-normalized article heatmap always has
    a bright peak when its power is positive and does not independently establish
    cycle reliability. Trends and abrupt price moves can distort cycle estimates
    until those observations leave the effective history.
    
    ## Source differences and corrections
    
    | Issue | Master decision and evidence |
    | --- | --- |
    | Book Listing 8-3 has `370*N/Period` | Use $2\pi n/p$: Chapter 11 repeatedly uses 360 degrees and the article agrees; original PDF unavailable, so publication versus transcription error is uncertain |
    | Chapter 8 AGC prose says 0.991, Listing 8-3 code says 0.995 | Use the Listing 8-3 code's 0.995; Chapter 11 contains both conventions |
    | Article and book use different filters, bounds, normalization, thresholds | Preserve distinct explicit profiles rather than mix defaults |
    | Article sidebar calculates dominant cycle but plots only spectrum | Expose its existing internal dominant cycle as the requested second output |
    | Book optional square is commented out | Default off; boolean enables the described display-only operation |
    | Source normalization divides by zero when no power exists | Emit zero numeric heatmap after priming; cycle remains unavailable or held |
    | Printed 1.414, 0.707, 3.14159 | Replace with full-precision $\sqrt2$, $1/\sqrt2$, $\pi$ as requested |
    | Chart environment history and public availability are implicit | Use documented zero prehistory, calculate throughout startup, and mask until a full Pearson history exists |
    | Copied periodogram uses minimum subtraction and lacks cycle output | Do not subtract the minimum; compute/expose the source centroid |
    | Copied periodogram treats averaging zero as default three | Implement zero as lag-dependent mode, following both sources |
    
    Both copied indicators were audited against book Chapter 8. The separate
    autocorrelation indicator substantially follows Listing 8-2. The copied
    periodogram follows a modified Listing 8-3, uses corrected Fourier angles,
    and lacks its dominant-cycle calculation. Its fixtures use `(high+low)/2`.
    The copied framework files remain unchanged; this folder is a standalone master.
    
    The vendor Trader's Tips implementations are not a mutually consistent
    numerical oracle. The TradeStation EasyLanguage strategy repeats the article
    calculation and then rounds for CCI. AmiBroker changes spectral squaring;
    NinjaTrader rounds filters and intermediate calculations; Wealth-Lab and
    eSignal contain indexing/recurrence/angle differences; Updata mixes book
    conventions and integer angle expressions. The independent tests translate
    the chosen source equations directly with documented full-precision corrections.
    No TradeStation runtime comparison is claimed.
    
    ## Confirmed reference data and port conventions
    
    All combinations were confirmed by the user. The reference matrix contains
    **64 cases**: source `{article, book}` × period range `{8..24, 8..48, 10..48,
    16..64}` × averaging length `{0, 3, 5, 10}` × enhancement `{False, True}`.
    This includes both native source defaults, shorter and longer histories,
    fixed and lag-dependent correlations, and both enhancement-order rules.
    
    The five shared input files were copied into this folder. Each case appends four
    expected arrays with 252 time rows:
    
    - `DC`: dominant-cycle period, one scalar per input.
    - `HEATMAP`: time-major matrix `[252][H-L+1]`, every period bin per input.
    - `MIN` and `MAX`: returned heatmap extrema, one scalar per input.
    
    This yields **256 expected arrays per language**. Matrix rows are stored in
    increasing time order, columns in increasing period order. Runtime empty columns
    become fixed-width rows filled with NaNs. After history priming, matrix rows
    and extrema are finite for the confirmed close dataset. A cycle that has never
    been estimated remains NaN; other source hold states preserve the previous
    finite cycle. Every array has the case's "What it tests" comment followed by
    the complete parameter comment, with matching text in all languages.
    
    Parameter suffixes are `V0_L8_H48_A3_E0`, for example. `V` identifies source
    (`0=article`, `1=corrected book`), `L/H` are inclusive period bounds, `A` is
    averaging length, and `E` is enhancement (`0/1`). An output suffix follows,
    such as `EXPECTED_V0_L8_H48_A3_E0_DC`. There are no floating parameter axes;
    if added later, decimal points in parameter names should become underscores.
    
    | Language | Declaration example | NaN spelling |
    | --- | --- | --- |
    | Python | `EXPECTED_V0_L8_H48_A3_E0_DC = [...]` | `NaN`, defined as `math.nan` |
    | Go | `var expectedV0_L8_H48_A3_E0_DC = []float64{...}` | `math.NaN()` |
    | TypeScript | `export const expectedV0_L8_H48_A3_E0_DC: number[] = [...]` | `NaN` |
    | Rust | `pub fn expected_v0_l8_h48_a3_e0_dc() -> Vec<f64>` | `f64::NAN` |
    | Zig | `pub fn expectedV0_L8_H48_A3_E0_DC() [252]f64` | `nan = math.nan(f64)` |
    
    Heatmap containers use Python/TS nested arrays, Go `[][]float64`, Rust
    `Vec<Vec<f64>>`, and Zig `[252][H-L+1]f64`. Go's package is
    `autocorrelationperiodogram`, obtained by removing folder punctuation. The
    copied Rust input functions retain their existing `#[cfg(test)]` module;
    expected functions are appended at file scope. Rust fixture validation uses
    `rustc --test` so both input and expected data are available.
    
    From this folder, run
    
    ```sh
    python3 auto-correlation-periodogram.py
    python3 auto-correlation-periodogram.py --generate-reference-data
    python3 -m unittest test_auto_correlation_periodogram.py
    ```
    
    The generator embeds the original 252 closes in `__main__`, verifies them
    against the copied Python fixture, computes all cases with unrounded state,
    serializes at 15 significant digits, then **reopens and checks Python data**.
    Only those reopened literals are translated to the other languages. A marked
    generated section makes regeneration deterministic without duplicating arrays
    or changing the original OHLC input arrays.
    
    Independent tests check every case against a complete-record, degree-based
    source transcription. They also check enhancement placement, book hold behavior,
    zero power, retained undefined correlations, a deterministic sine signal,
    NaN skips, rejection without state changes, reset replay, buffer bounds,
    fixture rounding/masks/dimensions, and exact cross-language literal/comment
    parity. Additional compile/run checks instantiate generated arrays in Go,
    TypeScript, Rust, and Zig, so unused function bodies cannot hide syntax errors.
    
    ### The 64-case matrix
    
    The table below is generated from the exact `REFERENCE_CASES` used by the master.
    All cases use fixed source EMA, threshold, and normalization settings.
    
    | Case | V | L | H | A | E | What it tests |
    | --- | --- | --- | --- | --- | --- | --- |
    | 1 | 0 | 8 | 24 | 0 | 0 | Article: one-pole HP/current maximum/0.25 centroid; 8-24 period range; lag-dependent Pearson windows; unenhanced spectrum. |
    | 2 | 0 | 8 | 24 | 0 | 1 | Article: one-pole HP/current maximum/0.25 centroid; 8-24 period range; lag-dependent Pearson windows; article cube before centroid. |
    | 3 | 0 | 8 | 24 | 3 | 0 | Article: one-pole HP/current maximum/0.25 centroid; 8-24 period range; 3-sample Pearson windows; unenhanced spectrum. |
    | 4 | 0 | 8 | 24 | 3 | 1 | Article: one-pole HP/current maximum/0.25 centroid; 8-24 period range; 3-sample Pearson windows; article cube before centroid. |
    | 5 | 0 | 8 | 24 | 5 | 0 | Article: one-pole HP/current maximum/0.25 centroid; 8-24 period range; 5-sample Pearson windows; unenhanced spectrum. |
    | 6 | 0 | 8 | 24 | 5 | 1 | Article: one-pole HP/current maximum/0.25 centroid; 8-24 period range; 5-sample Pearson windows; article cube before centroid. |
    | 7 | 0 | 8 | 24 | 10 | 0 | Article: one-pole HP/current maximum/0.25 centroid; 8-24 period range; 10-sample Pearson windows; unenhanced spectrum. |
    | 8 | 0 | 8 | 24 | 10 | 1 | Article: one-pole HP/current maximum/0.25 centroid; 8-24 period range; 10-sample Pearson windows; article cube before centroid. |
    | 9 | 0 | 8 | 48 | 0 | 0 | Article: one-pole HP/current maximum/0.25 centroid; 8-48 period range; lag-dependent Pearson windows; unenhanced spectrum. |
    | 10 | 0 | 8 | 48 | 0 | 1 | Article: one-pole HP/current maximum/0.25 centroid; 8-48 period range; lag-dependent Pearson windows; article cube before centroid. |
    | 11 | 0 | 8 | 48 | 3 | 0 | Article: one-pole HP/current maximum/0.25 centroid; 8-48 period range; 3-sample Pearson windows; unenhanced spectrum. |
    | 12 | 0 | 8 | 48 | 3 | 1 | Article: one-pole HP/current maximum/0.25 centroid; 8-48 period range; 3-sample Pearson windows; article cube before centroid. |
    | 13 | 0 | 8 | 48 | 5 | 0 | Article: one-pole HP/current maximum/0.25 centroid; 8-48 period range; 5-sample Pearson windows; unenhanced spectrum. |
    | 14 | 0 | 8 | 48 | 5 | 1 | Article: one-pole HP/current maximum/0.25 centroid; 8-48 period range; 5-sample Pearson windows; article cube before centroid. |
    | 15 | 0 | 8 | 48 | 10 | 0 | Article: one-pole HP/current maximum/0.25 centroid; 8-48 period range; 10-sample Pearson windows; unenhanced spectrum. |
    | 16 | 0 | 8 | 48 | 10 | 1 | Article: one-pole HP/current maximum/0.25 centroid; 8-48 period range; 10-sample Pearson windows; article cube before centroid. |
    | 17 | 0 | 10 | 48 | 0 | 0 | Article: one-pole HP/current maximum/0.25 centroid; 10-48 period range; lag-dependent Pearson windows; unenhanced spectrum. |
    | 18 | 0 | 10 | 48 | 0 | 1 | Article: one-pole HP/current maximum/0.25 centroid; 10-48 period range; lag-dependent Pearson windows; article cube before centroid. |
    | 19 | 0 | 10 | 48 | 3 | 0 | Article: one-pole HP/current maximum/0.25 centroid; 10-48 period range; 3-sample Pearson windows; unenhanced spectrum. |
    | 20 | 0 | 10 | 48 | 3 | 1 | Article: one-pole HP/current maximum/0.25 centroid; 10-48 period range; 3-sample Pearson windows; article cube before centroid. |
    | 21 | 0 | 10 | 48 | 5 | 0 | Article: one-pole HP/current maximum/0.25 centroid; 10-48 period range; 5-sample Pearson windows; unenhanced spectrum. |
    | 22 | 0 | 10 | 48 | 5 | 1 | Article: one-pole HP/current maximum/0.25 centroid; 10-48 period range; 5-sample Pearson windows; article cube before centroid. |
    | 23 | 0 | 10 | 48 | 10 | 0 | Article: one-pole HP/current maximum/0.25 centroid; 10-48 period range; 10-sample Pearson windows; unenhanced spectrum. |
    | 24 | 0 | 10 | 48 | 10 | 1 | Article: one-pole HP/current maximum/0.25 centroid; 10-48 period range; 10-sample Pearson windows; article cube before centroid. |
    | 25 | 0 | 16 | 64 | 0 | 0 | Article: one-pole HP/current maximum/0.25 centroid; 16-64 period range; lag-dependent Pearson windows; unenhanced spectrum. |
    | 26 | 0 | 16 | 64 | 0 | 1 | Article: one-pole HP/current maximum/0.25 centroid; 16-64 period range; lag-dependent Pearson windows; article cube before centroid. |
    | 27 | 0 | 16 | 64 | 3 | 0 | Article: one-pole HP/current maximum/0.25 centroid; 16-64 period range; 3-sample Pearson windows; unenhanced spectrum. |
    | 28 | 0 | 16 | 64 | 3 | 1 | Article: one-pole HP/current maximum/0.25 centroid; 16-64 period range; 3-sample Pearson windows; article cube before centroid. |
    | 29 | 0 | 16 | 64 | 5 | 0 | Article: one-pole HP/current maximum/0.25 centroid; 16-64 period range; 5-sample Pearson windows; unenhanced spectrum. |
    | 30 | 0 | 16 | 64 | 5 | 1 | Article: one-pole HP/current maximum/0.25 centroid; 16-64 period range; 5-sample Pearson windows; article cube before centroid. |
    | 31 | 0 | 16 | 64 | 10 | 0 | Article: one-pole HP/current maximum/0.25 centroid; 16-64 period range; 10-sample Pearson windows; unenhanced spectrum. |
    | 32 | 0 | 16 | 64 | 10 | 1 | Article: one-pole HP/current maximum/0.25 centroid; 16-64 period range; 10-sample Pearson windows; article cube before centroid. |
    | 33 | 1 | 8 | 24 | 0 | 0 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 8-24 period range; lag-dependent Pearson windows; unenhanced spectrum. |
    | 34 | 1 | 8 | 24 | 0 | 1 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 8-24 period range; lag-dependent Pearson windows; book display square after centroid. |
    | 35 | 1 | 8 | 24 | 3 | 0 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 8-24 period range; 3-sample Pearson windows; unenhanced spectrum. |
    | 36 | 1 | 8 | 24 | 3 | 1 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 8-24 period range; 3-sample Pearson windows; book display square after centroid. |
    | 37 | 1 | 8 | 24 | 5 | 0 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 8-24 period range; 5-sample Pearson windows; unenhanced spectrum. |
    | 38 | 1 | 8 | 24 | 5 | 1 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 8-24 period range; 5-sample Pearson windows; book display square after centroid. |
    | 39 | 1 | 8 | 24 | 10 | 0 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 8-24 period range; 10-sample Pearson windows; unenhanced spectrum. |
    | 40 | 1 | 8 | 24 | 10 | 1 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 8-24 period range; 10-sample Pearson windows; book display square after centroid. |
    | 41 | 1 | 8 | 48 | 0 | 0 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 8-48 period range; lag-dependent Pearson windows; unenhanced spectrum. |
    | 42 | 1 | 8 | 48 | 0 | 1 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 8-48 period range; lag-dependent Pearson windows; book display square after centroid. |
    | 43 | 1 | 8 | 48 | 3 | 0 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 8-48 period range; 3-sample Pearson windows; unenhanced spectrum. |
    | 44 | 1 | 8 | 48 | 3 | 1 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 8-48 period range; 3-sample Pearson windows; book display square after centroid. |
    | 45 | 1 | 8 | 48 | 5 | 0 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 8-48 period range; 5-sample Pearson windows; unenhanced spectrum. |
    | 46 | 1 | 8 | 48 | 5 | 1 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 8-48 period range; 5-sample Pearson windows; book display square after centroid. |
    | 47 | 1 | 8 | 48 | 10 | 0 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 8-48 period range; 10-sample Pearson windows; unenhanced spectrum. |
    | 48 | 1 | 8 | 48 | 10 | 1 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 8-48 period range; 10-sample Pearson windows; book display square after centroid. |
    | 49 | 1 | 10 | 48 | 0 | 0 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 10-48 period range; lag-dependent Pearson windows; unenhanced spectrum. |
    | 50 | 1 | 10 | 48 | 0 | 1 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 10-48 period range; lag-dependent Pearson windows; book display square after centroid. |
    | 51 | 1 | 10 | 48 | 3 | 0 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 10-48 period range; 3-sample Pearson windows; unenhanced spectrum. |
    | 52 | 1 | 10 | 48 | 3 | 1 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 10-48 period range; 3-sample Pearson windows; book display square after centroid. |
    | 53 | 1 | 10 | 48 | 5 | 0 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 10-48 period range; 5-sample Pearson windows; unenhanced spectrum. |
    | 54 | 1 | 10 | 48 | 5 | 1 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 10-48 period range; 5-sample Pearson windows; book display square after centroid. |
    | 55 | 1 | 10 | 48 | 10 | 0 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 10-48 period range; 10-sample Pearson windows; unenhanced spectrum. |
    | 56 | 1 | 10 | 48 | 10 | 1 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 10-48 period range; 10-sample Pearson windows; book display square after centroid. |
    | 57 | 1 | 16 | 64 | 0 | 0 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 16-64 period range; lag-dependent Pearson windows; unenhanced spectrum. |
    | 58 | 1 | 16 | 64 | 0 | 1 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 16-64 period range; lag-dependent Pearson windows; book display square after centroid. |
    | 59 | 1 | 16 | 64 | 3 | 0 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 16-64 period range; 3-sample Pearson windows; unenhanced spectrum. |
    | 60 | 1 | 16 | 64 | 3 | 1 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 16-64 period range; 3-sample Pearson windows; book display square after centroid. |
    | 61 | 1 | 16 | 64 | 5 | 0 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 16-64 period range; 5-sample Pearson windows; unenhanced spectrum. |
    | 62 | 1 | 16 | 64 | 5 | 1 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 16-64 period range; 5-sample Pearson windows; book display square after centroid. |
    | 63 | 1 | 16 | 64 | 10 | 0 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 16-64 period range; 10-sample Pearson windows; unenhanced spectrum. |
    | 64 | 1 | 16 | 64 | 10 | 1 | Corrected book: two-pole HP/0.995 AGC/0.5 centroid; 16-64 period range; 10-sample Pearson windows; book display square after centroid. |
    
    ## Sources and BibTeX
    
    - John F. Ehlers, *Measuring Market Cycles*, Technical Analysis of Stocks &
      Commodities, volume 34, September 2016, pp. 11–16.
      [Local article](../../tasc/2016-09-measuring-market-cycles/content.md),
      [published article](https://technical.traders.com/archive/article.asp?file=\V34\C09\280EHLE.pdf).
    - John F. Ehlers, *Cycle Analytics for Traders: Advanced Technical Trading
      Concepts*, Wiley, 2013. [Local contents](../../2013-cycle-analytics-for-traders/toc.md).
      Chapter 3, Equation 3-3: SuperSmoother; Chapter 7: spectral dilation and
      roofing filters; Chapter 8, Listings 8-2 and 8-3: autocorrelation and
      periodogram; Chapter 9: related Fourier/AGC discussion; Chapter 11: repeated
      dominant-cycle estimators supporting the 360-degree correction.
    - *Traders' Tips: September 2016*, Technical Analysis of Stocks & Commodities.
      [Local collected tips](../../tasc/2016-09-measuring-market-cycles/tips/tips.md),
      [published tips](https://www.traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html).
    - Supplied zpano excerpts:
      [periodogram](../../../../external/zpano/py/indicators/john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.py),
      [autocorrelation indicator](../../../../external/zpano/py/indicators/john_ehlers/auto_correlation_indicator/auto_correlation_indicator.py),
      [heatmap](../../../../external/zpano/py/indicators/core/outputs/heatmap.py).
      These provide implementation comparisons and output-structure guidance,
      not the numerical oracle for this master.
    
    ```bibtex
    @article{ehlers_measuring_cycles_2016,
      author  = {Ehlers, John F.},
      title   = {Measuring Market Cycles},
      journal = {Technical Analysis of Stocks \& Commodities},
      volume  = {34},
      number  = {9},
      pages   = {11--16},
      year    = {2016},
      month   = sep,
      url     = {https://technical.traders.com/archive/article.asp?file=\V34\C09\280EHLE.pdf}
    }
    
    @book{ehlers2013cycle,
      author    = {Ehlers, John F.},
      title     = {Cycle Analytics for Traders: Advanced Technical Trading Concepts},
      publisher = {Wiley},
      year      = {2013},
      series    = {Wiley Trading},
      isbn      = {9781118728604},
      note      = {Chapters 3, 7, 8, 9, and 11; Equation 3-3; Listings 8-2 and 8-3}
    }
    
    @misc{traders_tips_2016_09,
      author = {{Technical Analysis of Stocks \& Commodities}},
      title  = {Traders' Tips: Measuring Market Cycles},
      year   = {2016},
      month  = sep,
      url    = {https://www.traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html}
    }
    
    @misc{zpano_supplied_autocorrelation_excerpts,
      author       = {{zpano project}},
      title        = {Python Autocorrelation Indicator, Autocorrelation Periodogram, and Heatmap Output Excerpts},
      howpublished = {User-supplied source excerpts in external/zpano/py/indicators},
      note         = {Inspected as implementation and output-contract references; no external publication metadata supplied}
    }
    ```
    auto-correlation-heatmap
    auto-correlation-periodogram
    comb-band-pass-spectrum
    corona
    discrete-fourier-transform-spectrum
    filter-bank-spectrum
    griffiths-spectrum
    roofed-auto-correlation-heatmap
    super-smoother
    transformed-discrete-fourier-transform-spectrum
    SKILL.md
    examples
    recipes
    references
    scripts
    templates
    ✓ • 0ms

## Activity

    $ rg --files --hidden notes readme -g AGENTS.md; cat notes/indicators/shared/skills/indicator-description/SKILL.md; ls -la notes/indicators/john-ehlers/auto-correlation-periodogram/; ls -la notes/indicators/john-ehlers/{auto-correlation-heatmap,roofed-auto-correlation-heatmap,discrete-fourier-transform-spectrum}; git status --short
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
    total 12
    drwxr-xr-x  3 dev dev 4096 Dec 30 19:50 .
    drwxr-xr-x 12 dev dev 4096 Dec 30 21:25 ..
    drwxr-xr-x  2 dev dev 4096 Dec 30 19:50 assets
    notes/indicators/john-ehlers/auto-correlation-heatmap:
    total 12
    drwxr-xr-x  3 dev dev 4096 Dec 26 20:58 .
    drwxr-xr-x 12 dev dev 4096 Dec 30 21:25 ..
    drwxr-xr-x  2 dev dev 4096 Dec 26 21:03 assets
    
    notes/indicators/john-ehlers/discrete-fourier-transform-spectrum:
    total 12
    drwxr-xr-x  3 dev dev 4096 Dec 26 20:47 .
    drwxr-xr-x 12 dev dev 4096 Dec 30 21:25 ..
    drwxr-xr-x  2 dev dev 4096 Dec 26 21:05 assets
    
    notes/indicators/john-ehlers/roofed-auto-correlation-heatmap:
    total 12
    drwxr-xr-x  3 dev dev 4096 Dec 26 20:30 .
    drwxr-xr-x 12 dev dev 4096 Dec 30 21:25 ..
    drwxr-xr-x  2 dev dev 4096 Dec 26 21:08 assets
    ✓ • 0ms

## Activity

    $ cd notes/indicators/shared/skills/indicator-description && cat templates/description-plan.md examples/periodogram-plan.md references/{research,bibliography,description-structure,writing-style,mathematics,illustration-planning}.md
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
    # Example outline: Autocorrelation periodogram
    
    **Destination:** `notes/indicators/john-ehlers/auto-correlation-periodogram/` · `autoCorrelationPeriodogram`. Inspect existing `s01` and runner before assigning stems. The labels below are roles, not instructions to overwrite the existing comparison.
    
    **Provenance.** Use the local research description and investigation as leads. Verify Ehlers' *Cycle Analytics for Traders*, Chapter 8, Listing 8-3, and the September 2016 *Measuring Market Cycles* article and code sidebar against their actual editions. Check the angle convention, source-specific defaults and later corrections. Seek the exact book and magazine covers.
    
    **Definition and trading use.** Distinguish the heatmap column from the scalar period estimate in samples. Which periods are prominent in the recent window? When does the apparent dominant period move between competing peaks? A reported period is neither a forecast of the next turning point nor proof of a persistent oscillator.
    
    **Intuition and formulation.** Illustrate the comparison of a signal with delayed copies, then how contributions at different lags reinforce or cancel for a candidate period. Multiple signals can have similar lag structure. Explain filtering, lag correlation, projection, temporal smoothing, normalization and dominant-cycle selection. Put the full source-variant derivation in an appendix. Verify zero-variance guards, warmup, weak-signal behavior and whether enhancement affects the estimator or only the display.
    
    **Baseline:** `source: article`, `minPeriod: 8`, `maxPeriod: 48`, `averagingLength: 3`, `enhanceResolution: false`. Contrast `averagingLength: 6` with all other parameters fixed. Use matching period axes, color scales and initialization. For a separate book/article comparison use 10–48 for both, not two different default ranges.
    
    | Figure | Proposed input | Measurement |
    |---|---|---|
    | Market pair | Shared ANT window, baseline and contrast in aligned heatmaps with the dominant period overlaid. | At two dates compare visible ridges, estimated period and changes with averaging. Check for existing settings that differ from baseline. |
    | Step pair | Scalar step from 100 to 110, 512 samples on each plateau, `sampleCount: 1024`. | Determine when a transient ridge appears, how long it persists, and what the algorithm reports during quiet intervals. Do not interpret a fallback period as a cycle or a period value as price overshoot. |
    | Tone pair | 1024 samples of a [period-24 sinusoid](../references/synthetic-data.md), center 100, amplitude 2, no noise, zero starting phase. Discard 544 samples and compare the last 20 whole cycles. | Check the modal ridge, median error in the period output and gaps. Do not force the point estimate to equal the brightest bin. |
    | Sweep pair | [Linear period sweep](../recipes/linear-period-sweep.json), periods 8 to 40 over 1024 sweep samples after 96 warmup samples. | Compare known instantaneous period with unshifted estimates for both settings. Identify boundary effects and unavailable readings. |
    
    **Limits and approval.** These are empirical studies, not `ifres` charts. A spectrum of the input is not the frequency response of the estimator. Propose [multiple tones](../recipes/three-sinusoids.json) only if needed to clarify resolution after studying individual tones. Ask which existing assets to retain if a conflict remains.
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

    $ cat notes/indicators/shared/skills/indicator-description/references/{research,bibliography,description-structure}.md; ls -la notes/indicators/john-ehlers/auto-correlation-periodogram/assets; ls -la readme/indicators/john-ehlers/auto-correlation-periodogram/; rg --files | rg '(auto[_-]?correlation[_-]?periodogram|2016-09-measuring-market-cycles|2013-cycle-analytics-for-traders)' | head -100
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
    total 3028
    drwxr-xr-x 2 dev dev    4096 Dec 30 19:50 .
    drwxr-xr-x 3 dev dev    4096 Dec 30 19:50 ..
    -rwxr-xr-x 1 dev dev     137 Dec 30 19:50 run.sh
    -rw-r--r-- 1 dev dev 3081921 Dec 30 19:50 s01.html
    -rw-r--r-- 1 dev dev     634 Dec 30 19:50 s01.json
    total 76
    drwxr-xr-x   2 dev dev  4096 Dec 23 15:10 .
    drwxr-xr-x 100 dev dev  4096 Dec 23 19:33 ..
    -rw-r--r--   1 dev dev 44639 Oct 21 13:34 description.md
    -rw-r--r--   1 dev dev 19191 Oct 21 13:38 investigation.md
    -rw-r--r--   1 dev dev  2867 Oct 21 13:38 validation.md
    readme/indicators/john-ehlers/auto-correlation-periodogram/investigation.md
    readme/indicators/john-ehlers/auto-correlation-periodogram/validation.md
    readme/indicators/john-ehlers/auto-correlation-periodogram/description.md
    go/indicators/johnehlers/autocorrelationperiodogram/output.go
    go/indicators/johnehlers/autocorrelationperiodogram/autocorrelationperiodogram.go
    go/indicators/johnehlers/autocorrelationperiodogram/testdata_test.go
    go/indicators/johnehlers/autocorrelationperiodogram/autocorrelationperiodogram_test.go
    go/indicators/johnehlers/autocorrelationperiodogram/output_test.go
    go/indicators/johnehlers/autocorrelationperiodogram/params.go
    zig/src/indicators/john_ehlers/auto_correlation_periodogram/testdata.zig
    zig/src/indicators/john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.zig
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.json
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/run.sh
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html
    py/indicators/john_ehlers/auto_correlation_periodogram/test_auto_correlation_periodogram.py
    py/indicators/john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.py
    py/indicators/john_ehlers/auto_correlation_periodogram/test_testdata.py
    py/indicators/john_ehlers/auto_correlation_periodogram/output.py
    py/indicators/john_ehlers/auto_correlation_periodogram/__init__.py
    py/indicators/john_ehlers/auto_correlation_periodogram/params.py
    ts/indicators/john-ehlers/auto-correlation-periodogram/auto-correlation-periodogram.spec.ts
    ts/indicators/john-ehlers/auto-correlation-periodogram/output.ts
    ts/indicators/john-ehlers/auto-correlation-periodogram/auto-correlation-periodogram.ts
    ts/indicators/john-ehlers/auto-correlation-periodogram/testdata.ts
    ts/indicators/john-ehlers/auto-correlation-periodogram/params.ts
    rs/src/indicators/john_ehlers/auto_correlation_periodogram/testdata.rs
    rs/src/indicators/john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.rs
    rs/src/indicators/john_ehlers/auto_correlation_periodogram/mod.rs
    ✓ • 0ms

## Activity

    $ cat notes/indicators/john-ehlers/auto-correlation-periodogram/assets/{s01.json,run.sh}; cat notes/indicators/shared/skills/indicator-description/references/bibliography.md; head -26 notes/indicators/shared/skills/indicator-description/references/description-structure.md; cat notes/indicators/shared/skills/indicator-description/references/writing-style.md; ls ..; rg -n '^#' readme/indicators/john-ehlers/auto-correlation-periodogram/description.md
    {
      "description": "Auto Correlation Periodogram",
      "include": "../../../shared/data/ant-settings.json",
      "indicators": [
        {
          "identifier": "autoCorrelationPeriodogram",
          "params": { "source": "article", "minPeriod": 3, "maxPeriod": 48, "averagingLength": 3, "enhanceResolution": true },
          "outputs": {
            "0": { "enabled": true, "group": "spectrum", "gradient": ["#120006","#3d0012","#72001d","#a9002b","#d4003d","#f0004f","#ff5270","#fbe4cf"], "invertGradient": false },
            "1": { "enabled": true, "group": "spectrum", "color": "#FFFFFF", "width": 0.5, "interpolation": "cardinal" }
          }
        }
      ]
    }
    #!/usr/bin/env bash
    
    DOWN=../../../shared
    UP=../john-ehlers/auto-correlation-periodogram/assets
    
    cd $DOWN
    ./make-study.sh $UP s01
    cd $UP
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
    1:# Autocorrelation periodogram with dominant cycle
    17:## Physical ideas and theoretical background
    19:### Cycles in noisy observations
    72:### Spectral dilation and normalized correlation
    110:### Roofing filters and noise
    138:### Fourier analysis of the lag sequence
    167:### Normalization and the center of gravity
    182:## Profiles and configuration
    223:## Complete calculation equations
    229:### 1. Profile-specific high-pass filtering
    254:### 2. SuperSmoother, book Equation 3-3
    285:### 3. Pearson correlation for each lag
    325:### 4. Fourier projection and fourth-power smoothing
    347:### 5. Power normalization
    368:### 6. Enhancement and dominant-cycle centroid
    424:### 7. Heatmap and optional colors
    451:## Startup, missing inputs, and numerical contract
    505:## Algorithmic flow
    540:## Usage and outputs
    583:## Source differences and corrections
    613:## Confirmed reference data and port conventions
    680:### The 64-case matrix
    752:## Sources and BibTeX
    ✓ • 0ms

## Activity

    $ sed -n '110,450p' readme/indicators/john-ehlers/auto-correlation-periodogram/description.md
    ### Roofing filters and noise
    
    A roofing filter combines a high-pass filter and a low-pass SuperSmoother. It
    reduces slow trend contamination and rapid fluctuations before correlation.
    Period and frequency are reciprocals: the high-pass filter passes relatively
    shorter periods, while the low-pass filter passes relatively longer periods.
    Their cutoffs are approximate transitions rather than a rectangular pass band.
    
    The book uses a two-pole high-pass filter and a 10-bar SuperSmoother. Chapter 7
    explains that a one-pole high-pass attenuates slow components at about 6 dB per
    octave, which can merely equalize their amplitude growth; adding a second pole
    increases slow-component rejection. The 2016 article deliberately uses the
    specified one-pole recurrence and an 8-bar SuperSmoother. The default master
    preserves the article rather than substituting the book's filter.
    
    Chapter 3 derives the two-pole SuperSmoother from a modified digital Butterworth
    filter, retaining recursive poles and adding a two-sample average in the input
    path. The average contributes half a bar of phase delay and introduces a zero
    at the Nyquist frequency. Two samples per cycle is the Nyquist limit; no
    distinct cycle shorter than this is measurable without aliasing. The master
    requires integer candidate periods strictly greater than two.
    
    The book discusses practical cutoffs near 8–10 bars because two- and four-bar
    cycles leave very little time to observe a turn and execute a trade. The
    SuperSmoother has about 12 dB per octave stop-band attenuation, helping suppress
    high-frequency sampled noise. Its recursive phase delay varies with frequency;
    this indicator does not produce a zero-delay or predictive estimate.
    
    ### Fourier analysis of the lag sequence
    
    The next stage correlates the raw autocorrelation coefficients with sinusoidal
    basis functions across **lag**, for every candidate period. The cosine and sine
    projections form two quadrature components. Their squared sum captures both
    phases, using the elementary identity from Chapter 8:
    
    $$
    A^2=A^2\sin^2(u)+A^2\cos^2(u).
    $$
    
    A Fourier transform of autocovariance is related to a power spectrum under the
    Wiener–Khinchin framework. This implementation is Ehlers' finite-lag,
    short-window Pearson construction, with additional spectral squaring and
    smoothing; it is not a textbook unbiased autocovariance spectral estimator.
    There is no Hann window, detrending regression, FFT normalization, or extra
    period-dependent compensation factor in either implemented profile.
    
    Ehlers emphasizes fast response, reduced spectral dilation bias, and dense
    period sampling without a long raw-price Fourier window. Candidate periods
    are evaluated individually; this is a direct Fourier projection rather than an
    FFT requiring uniform frequency bins. Dense integer period bins provide a fine
    display grid, but finite observations still limit the ability to separate
    nearby cycles. In period units the frequency spacing is nonuniform:
    
    $$
    \frac{1}{p}-\frac{1}{p+1}=\frac{1}{p(p+1)}.
    $$
    
    ### Normalization and the center of gravity
    
    The article compares each smoothed bin with the largest smoothed bin on the
    current bar. The book uses fast-attack, slow-decay automatic gain control (AGC):
    a new high power is accepted immediately, but an older normalization maximum
    decays only slowly. This is analogous to a radio receiver adjusting gain after
    a strong transmission. It allows the current spectrum to become dim when its
    power falls relative to a recent maximum.
    
    The dominant cycle uses a center of gravity, analogous to balancing masses
    along a beam. The period is position and power is mass. Only bins above the
    source-specific threshold contribute. Dividing total weighted position by
    total mass gives a fractional period. It does **not** select the single largest
    bin, fit phase, or round to an integer.
    
    ## Profiles and configuration
    
    | Parameter | Type and valid range | Default | Meaning |
    | --- | --- | --- | --- |
    | `source` | `"article"` or `"book"` | `"article"` | Chooses all source-specific filter, normalization, threshold, enhancement-order rules |
    | `min_period` | Integer at least 3; less than `max_period`; `None` selects profile default | Article 8; book 10 | Shortest spectrum bin and SuperSmoother cutoff, in bars |
    | `max_period` | Integer at least 5; greater than `min_period` | 48 | Longest spectrum bin, high-pass cutoff, and largest Pearson/DFT lag |
    | `averaging_length` | Integer 0 or at least 2 | 3 | 0 means $M=\ell$; positive means the same $M$ for every lag |
    | `enhance_resolution` | Boolean | `False` | Article cubes power before centroid; book squares display after centroid |
    
    Booleans and integral floats are rejected for integer parameters. Length one
    is rejected because one observation cannot have positive sample variance.
    The profile defaults produce exactly 41 article bins or 39 book bins. Changing
    the period bounds generalizes the cutoff and lag ranges as in the copied zpano
    implementation; those custom ranges are research configurations, not a claim
    that the article printed those settings.
    
    Coefficient calculations must remain finite and strictly stable in binary64;
    extreme periods that round poles to one or gains to zero are rejected. There
    is no arbitrary 48- or 70-element cap. Large periods require correspondingly
    large buffers and quadratic work.
    
    The following are fixed source settings, not additional parameter axes:
    
    | Setting | Article | Corrected book |
    | --- | --- | --- |
    | High-pass order | 1 | 2 |
    | First Fourier lag | 3 | 3 |
    | Power EMA new/old weights | 0.2 / 0.8 | 0.2 / 0.8 |
    | Squaring before EMA | Fourier magnitude to the fourth power | Same |
    | AGC denominator decay | Current maximum only | 0.995 |
    | Centroid inclusion threshold | 0.25 | 0.5 |
    | Enhancement exponent/order | 3, before centroid | 2, after centroid |
    | Minimum subtraction | None | None |
    
    Use `math.pi`, `math.sqrt(2.0)`, and `1.0/math.sqrt(2.0)` at full precision.
    The EMA weights, thresholds, and `0.995` are algorithm settings and remain as
    written. In particular, `0.995` is not replaced with `sqrt(0.991)`: the master
    follows Listing 8-3's chosen coefficient. Output text is rounded to **15
    significant decimal digits** only after the entire stream has been calculated.
    
    ## Complete calculation equations
    
    Let $t$ denote the zero-based index of an **accepted finite sample**, $x_t$ its
    price, $L$ the minimum/cutoff period, $H$ the maximum/cutoff period, and $f_t$
    the filtered series. All sine and cosine arguments below are **radians**.
    
    ### 1. Profile-specific high-pass filtering
    
    The article's full-precision recurrence is
    
    $$
    \theta_A=\frac{2\pi}{H},\qquad
    b_A=\frac{1-\sin\theta_A}{\cos\theta_A},\qquad
    h_t=\frac{1+b_A}{2}(x_t-x_{t-1})+b_Ah_{t-1}.
    $$
    
    The book's full-precision recurrence is
    
    $$
    \theta_B=\frac{2\pi}{\sqrt{2}H},\qquad
    \alpha_B=\frac{\cos\theta_B+\sin\theta_B-1}{\cos\theta_B},
    $$
    
    $$
    h_t=(1-\alpha_B/2)^2(x_t-2x_{t-1}+x_{t-2})
        +2(1-\alpha_B)h_{t-1}-(1-\alpha_B)^2h_{t-2}.
    $$
    
    The article coefficient $b_A$ is a recursive pole, whereas the book's
    $\alpha_B$ is used through $1-\alpha_B$. They are not interchangeable.
    
    ### 2. SuperSmoother, book Equation 3-3
    
    $$
    a=\exp\!\left(-\frac{\sqrt{2}\pi}{L}\right),\qquad
    c_2=2a\cos\!\left(\frac{\sqrt{2}\pi}{L}\right),\qquad
    c_3=-a^2,\qquad c_1=1-c_2-c_3,
    $$
    
    $$
    f_t=c_1\frac{h_t+h_{t-1}}{2}+c_2f_{t-1}+c_3f_{t-2}.
    $$
    
    The transfer functions, useful when assessing a port, are
    
    $$
    G_A(z)=\frac{(1+b_A)(1-z^{-1})/2}{1-b_Az^{-1}},
    $$
    
    $$
    G_B(z)=\frac{(1-\alpha_B/2)^2(1-2z^{-1}+z^{-2})}
    {1-2(1-\alpha_B)z^{-1}+(1-\alpha_B)^2z^{-2}},
    $$
    
    $$
    G_{SS}(z)=\frac{c_1(1+z^{-1})/2}{1-c_2z^{-1}-c_3z^{-2}}.
    $$
    
    The roofing response is the applicable $G_A$ or $G_B$ multiplied by $G_{SS}$.
    At $z=-1$, the SuperSmoother numerator is zero. At $z=1$, the high-pass
    numerator is zero. Recursive startup is specified separately below.
    
    ### 3. Pearson correlation for each lag
    
    For $\ell=0,1,\ldots,H$, choose
    
    $$
    M_\ell=\begin{cases}
    \texttt{averaging\_length},&\texttt{averaging\_length}>0,\\
    \ell,&\texttt{averaging\_length}=0.
    \end{cases}
    $$
    
    The paired windows run backward from their endpoints:
    
    $$
    X_j=f_{t-j},\qquad Y_j=f_{t-\ell-j},\qquad j=0,\ldots,M_\ell-1.
    $$
    
    Compute all five sums afresh, in increasing $j$ order:
    
    $$
    S_x=\sum_jX_j,\quad S_y=\sum_jY_j,\quad
    S_{xx}=\sum_jX_j^2,\quad S_{yy}=\sum_jY_j^2,\quad S_{xy}=\sum_jX_jY_j.
    $$
    
    $$
    V=(M_\ell S_{xx}-S_x^2)(M_\ell S_{yy}-S_y^2),\qquad
    \rho_t(\ell)=\frac{M_\ell S_{xy}-S_xS_y}{\sqrt V}\quad\text{if }V>0.
    $$
    
    If $V\leq0$, retain $\rho_{t-1}(\ell)$, initialized to zero. This is the
    literal conditional assignment of **both periodogram source listings**. It
    differs from resetting undefined correlation to zero in the copied estimator.
    There is no epsilon or clamp. Floating arithmetic can produce small deviations
    from mathematical $[-1,1]$ bounds, particularly for near-constant windows.
    
    With lag-dependent averaging, $M_0=0$ and $M_1=1$ leave correlations zero at
    those lags; neither lag enters the Fourier transform. Compute raw correlation,
    not $(\rho+1)/2$. That rescaling belongs only to the separate autocorrelation
    indicator in Listing 8-2.
    
    ### 4. Fourier projection and fourth-power smoothing
    
    For integer $p=L,\ldots,H$, independently compute
    
    $$
    C_t(p)=\sum_{n=3}^H\rho_t(n)\cos\!\left(\frac{2\pi n}{p}\right),\qquad
    S_t(p)=\sum_{n=3}^H\rho_t(n)\sin\!\left(\frac{2\pi n}{p}\right),
    $$
    
    $$
    Q_t(p)=C_t(p)^2+S_t(p)^2,
    $$
    
    $$
    R_t(p)=0.2\,Q_t(p)^2+0.8\,R_{t-1}(p).
    $$
    
    `SqSum` in the EasyLanguage listings corresponds to $Q$, already squared
    magnitude. The **second squaring** $Q^2$ is intentional source behavior and
    must not be removed as an apparent redundancy. EMA smooths over time for each
    period independently, never across adjacent period bins. All $R_{-1}(p)=0$.
    
    ### 5. Power normalization
    
    Let $R_t^{\max}=\max_{p=L}^H R_t(p)$. Then
    
    $$
    A_t=\begin{cases}
    R_t^{\max},&\text{article},\\
    \max(0.995 A_{t-1},R_t^{\max}),&\text{book}.
    \end{cases}
    \qquad A_{-1}=0,
    $$
    
    $$
    P_t(p)=\begin{cases}R_t(p)/A_t,&A_t>0,\\0,&A_t=0.\end{cases}
    $$
    
    The zero-denominator branch is an explicit master convention preventing the
    sources' unconditional division by zero. No minimum is subtracted. In the
    article, any positive finite spectrum has maximum normalized power one. In the
    book, the maximum can be less than one after a prior stronger signal.
    
    ### 6. Enhancement and dominant-cycle centroid
    
    For the article, use centroid and display weights
    
    $$
    W_t(p)=\begin{cases}P_t(p)^3,&\text{enhancement enabled},\\P_t(p),&\text{otherwise},\end{cases}
    \qquad \operatorname{Peak}_t=\max_p W_t(p).
    $$
    
    The contributing set is
    
    $$
    \mathcal S_A(t)=\{p:\operatorname{Peak}_t\geq0.25\ \text{and}\ W_t(p)\geq0.25\}.
    $$
    
    For the book, centroid weights remain $W_t(p)=P_t(p)$ and
    
    $$
    \mathcal S_B(t)=\{p:P_t(p)\geq0.5\}.
    $$
    
    For the appropriate contributing set, calculate
    
    $$
    \operatorname{Sp}_t=\sum_{p\in\mathcal S(t)}W_t(p),\qquad
    \operatorname{Spx}_t=\sum_{p\in\mathcal S(t)}p W_t(p).
    $$
    
    The persistent internal cycle, initialized $D_{-1}=0$, is
    
    $$
    D_t=\begin{cases}
    \operatorname{Spx}_t/\operatorname{Sp}_t,&\text{article and }\operatorname{Sp}_t\geq0.25,\\
    D_{t-1},&\text{article and }\operatorname{Sp}_t<0.25,\\
    \operatorname{Spx}_t/\operatorname{Sp}_t,&\text{book and }\operatorname{Sp}_t>0,\\
    D_{t-1},&\text{book and }\operatorname{Sp}_t=0.
    \end{cases}
    $$
    
    The article separately tests nonzero `Sp` before division; selecting any bin
    with weight at least 0.25 makes the valid-division condition above equivalent.
    Once a valid centroid has existed, its held value stays valid even if present
    spectral power is weak. The master tracks this with a `has_dominant` flag and
    exposes NaN rather than the internal initialization zero before the first
    centroid. A held value is a source rule, not proof that a current cycle exists.
    
    Article heatmap values are $W_t(p)$. Book heatmap values are
    
    $$
    Z_t(p)=\begin{cases}P_t(p)^2,&\text{enhancement enabled},\\P_t(p),&\text{otherwise}.\end{cases}
    $$
    
    Book display enhancement cannot affect its dominant cycle. Article enhancement
    changes threshold membership and weighting, so it can change its dominant
    cycle. Do not merge these stages into a common display-only exponent.
    
    ### 7. Heatmap and optional colors
    
    The numeric heatmap stores values shortest to longest, with
    
    $$
    \texttt{values}[i]=Z_t(L+i),\quad i=0,\ldots,H-L,
    \qquad z_{\min}=\min_i\texttt{values}[i],\quad z_{\max}=\max_i\texttt{values}[i].
    $$
    
    For article mode $Z_t=W_t$. The period axis has first $L$, last $H$, resolution
    one; it is inclusive at both ends. Time follows the caller's chronology.
    
    Both sources use the following continuous black–red–yellow color mapping:
    
    $$
    (\operatorname{Red},\operatorname{Green},\operatorname{Blue})=
    \begin{cases}
    (510z,0,0),&0\leq z\leq0.5,\\
    (255,255(2z-1),0),&0.5<z\leq1.
    \end{cases}
    $$
    
    Thus zero is black, 0.5 red, and one yellow. The article describes a display
    over about a 20-decibel range, but its code does not calculate logarithmic
    decibels; the master retains its normalized numeric values. RGB rounding and
    rendering belong to a chart layer, not the numerical reference.
    
    ✓ • 0ms

## Activity

    $ sed -n '198,298p;451,684p' readme/indicators/john-ehlers/auto-correlation-periodogram/description.md
    
    Coefficient calculations must remain finite and strictly stable in binary64;
    extreme periods that round poles to one or gains to zero are rejected. There
    is no arbitrary 48- or 70-element cap. Large periods require correspondingly
    large buffers and quadratic work.
    
    The following are fixed source settings, not additional parameter axes:
    
    | Setting | Article | Corrected book |
    | --- | --- | --- |
    | High-pass order | 1 | 2 |
    | First Fourier lag | 3 | 3 |
    | Power EMA new/old weights | 0.2 / 0.8 | 0.2 / 0.8 |
    | Squaring before EMA | Fourier magnitude to the fourth power | Same |
    | AGC denominator decay | Current maximum only | 0.995 |
    | Centroid inclusion threshold | 0.25 | 0.5 |
    | Enhancement exponent/order | 3, before centroid | 2, after centroid |
    | Minimum subtraction | None | None |
    
    Use `math.pi`, `math.sqrt(2.0)`, and `1.0/math.sqrt(2.0)` at full precision.
    The EMA weights, thresholds, and `0.995` are algorithm settings and remain as
    written. In particular, `0.995` is not replaced with `sqrt(0.991)`: the master
    follows Listing 8-3's chosen coefficient. Output text is rounded to **15
    significant decimal digits** only after the entire stream has been calculated.
    
    ## Complete calculation equations
    
    Let $t$ denote the zero-based index of an **accepted finite sample**, $x_t$ its
    price, $L$ the minimum/cutoff period, $H$ the maximum/cutoff period, and $f_t$
    the filtered series. All sine and cosine arguments below are **radians**.
    
    ### 1. Profile-specific high-pass filtering
    
    The article's full-precision recurrence is
    
    $$
    \theta_A=\frac{2\pi}{H},\qquad
    b_A=\frac{1-\sin\theta_A}{\cos\theta_A},\qquad
    h_t=\frac{1+b_A}{2}(x_t-x_{t-1})+b_Ah_{t-1}.
    $$
    
    The book's full-precision recurrence is
    
    $$
    \theta_B=\frac{2\pi}{\sqrt{2}H},\qquad
    \alpha_B=\frac{\cos\theta_B+\sin\theta_B-1}{\cos\theta_B},
    $$
    
    $$
    h_t=(1-\alpha_B/2)^2(x_t-2x_{t-1}+x_{t-2})
        +2(1-\alpha_B)h_{t-1}-(1-\alpha_B)^2h_{t-2}.
    $$
    
    The article coefficient $b_A$ is a recursive pole, whereas the book's
    $\alpha_B$ is used through $1-\alpha_B$. They are not interchangeable.
    
    ### 2. SuperSmoother, book Equation 3-3
    
    $$
    a=\exp\!\left(-\frac{\sqrt{2}\pi}{L}\right),\qquad
    c_2=2a\cos\!\left(\frac{\sqrt{2}\pi}{L}\right),\qquad
    c_3=-a^2,\qquad c_1=1-c_2-c_3,
    $$
    
    $$
    f_t=c_1\frac{h_t+h_{t-1}}{2}+c_2f_{t-1}+c_3f_{t-2}.
    $$
    
    The transfer functions, useful when assessing a port, are
    
    $$
    G_A(z)=\frac{(1+b_A)(1-z^{-1})/2}{1-b_Az^{-1}},
    $$
    
    $$
    G_B(z)=\frac{(1-\alpha_B/2)^2(1-2z^{-1}+z^{-2})}
    {1-2(1-\alpha_B)z^{-1}+(1-\alpha_B)^2z^{-2}},
    $$
    
    $$
    G_{SS}(z)=\frac{c_1(1+z^{-1})/2}{1-c_2z^{-1}-c_3z^{-2}}.
    $$
    
    The roofing response is the applicable $G_A$ or $G_B$ multiplied by $G_{SS}$.
    At $z=-1$, the SuperSmoother numerator is zero. At $z=1$, the high-pass
    numerator is zero. Recursive startup is specified separately below.
    
    ### 3. Pearson correlation for each lag
    
    For $\ell=0,1,\ldots,H$, choose
    
    $$
    M_\ell=\begin{cases}
    \texttt{averaging\_length},&\texttt{averaging\_length}>0,\\
    \ell,&\texttt{averaging\_length}=0.
    \end{cases}
    $$
    
    The paired windows run backward from their endpoints:
    
    $$
    ## Startup, missing inputs, and numerical contract
    
    The supplied sources are fragments from chart environments with implicit
    historical-series initialization. The master defines the following standalone
    rules, consistent with the investigation's direct comparisons:
    
    1. Initialize absent raw prices, high-pass outputs, filtered history,
       correlations, per-bin EMA powers, AGC maximum, and internal dominant cycle
       to zero. Run filters and the remaining source calculations from the first
       accepted finite input. No forced first-bar filter guard is added.
    2. Continue all internal calculations during public warm-up. Public NaNs never
       enter the finite recursive histories. Correlation and gain-control startup
       effects remain part of the reference.
    3. Allocate $B=H+M$ filtered slots for fixed averaging length $M$, or $B=2H$
       for lag-dependent averaging. The oldest requested index is $B-1$. The first
       accepted sample occupies newest slot zero; the first public column appears
       after **$B$ accepted samples**, at zero-based input index **$B-1$** when
       there are no missing inputs. All prior columns are empty with NaN extrema
       and NaN dominant cycle. `warmup_bars` equals $B-1$.
    4. A `NaN` input returns an empty column with NaN extrema/cycle and does not
       increment `samples_seen`, shift history, decay AGC, or change the last
       accepted `output`/`state`. The next finite value is adjacent in the accepted
       sample stream. Infinity or overflowing intermediate arithmetic raises
       `ValueError` without changing state.
    5. `is_primed` means the history has filled. It does not guarantee a nonzero
       spectrum or a current cycle. After priming, an all-zero finite input stream
       produces a zero-filled heatmap and a NaN dominant cycle until a centroid has
       existed. A held earlier centroid can be returned on a later weak spectrum.
    6. A positive constant price has a startup transient because absent raw prices
       were seeded with zero. Do not replace absent prices with the first observed
       value or assert that a constant nonzero stream must immediately have zero
       spectral power. The book AGC may remember the transient for a long time.
    7. `reset()` restores all initial state and permits an identical replay.
       Returned heatmap lists are independent snapshots. Modifying them cannot
       affect later recursive calculations.
    
    For default $H=48,M=3$, $B=51$: the first 50 rows are NaN-masked and row 50 is
    the first heatmap. With default maximum and $M=\ell$, $B=96$: the first 95
    rows are masked. The article's informal "48-bar block" description omits the
    extra samples needed by its delayed Pearson windows. This master's full-history
    priming is explicit and reproducible; it is not a filter-settling guarantee.
    
    All arithmetic uses ordinary IEEE binary64, sequential newest-to-oldest Pearson
    sums, increasing Fourier lags, and increasing candidate periods. The implementation
    does not use NumPy, pandas, complex-number helpers, compensated sums, mean-centered
    Pearson reformulations, a rolling covariance formula, or a fused recurrence.
    Such substitutions may change low bits or near-threshold membership. Library
    trigonometric implementations can differ slightly across languages; comparison
    should allow a small binary64 tolerance rather than exact decimal identity.
    Python-generated decimal fixture literals match exactly across all five files.
    The independent degree-based source test uses relative/absolute tolerance
    $2\times10^{-10}$; a port may begin with that tolerance while validating
    threshold decisions separately.
    
    ## Algorithmic flow
    
    ```mermaid
    flowchart TD
        A[One scalar sample and optional time] --> B{NaN input?}
        B -->|Yes| C[Return empty heatmap and NaN cycle; retain state]
        B -->|No| D[Validate finite sample]
        D --> E{Source profile}
        E -->|Article| F[One-pole high-pass at H]
        E -->|Book| G[Two-pole high-pass at H]
        F --> H[SuperSmoother at L; shift finite filtered history]
        G --> H
        H --> I[Pearson correlations for lags 0 through H]
        I --> J[DFT over lags 3 through H for each period L through H]
        J --> K[Square magnitude again; EMA independently per period]
        K --> N{Source profile}
        N -->|Article| O[Normalize by current maximum]
        N -->|Book| P[Normalize by fast attack and 0.995 decay maximum]
        O --> Q[Optional cube; centroid at threshold 0.25]
        P --> R[Centroid at threshold 0.5; optional display square afterward]
        Q --> S[Hold previous cycle if no qualifying power]
        R --> S
        S --> T[Commit finite internal state]
        T --> U{Full history primed?}
        U -->|No| V[Return empty heatmap and NaN cycle]
        U -->|Yes| W[Return heatmap values and extrema; cycle or NaN if never estimated]
    ```
    
    The per-sample work is approximately $O(HM_{\max}+(H-L+1)(H-2))$. The bounded
    filtered history is $H+M_{\max}$ elements; correlations need $H+1$ elements and
    smoothed power needs $H-L+1$. The master precomputes the Fourier sine/cosine
    tables, using $2(H-L+1)(H-2)$ additional numbers. A port can compute these angles
    on demand if memory is more important than speed, while retaining summation
    order and full-precision angles.
    
    ## Usage and outputs
    
    The following assumes the hyphenated master is loaded through Python `runpy`:
    
    ```python
    from pathlib import Path
    import runpy
    
    master = runpy.run_path(str(Path("auto-correlation-periodogram.py")))
    Indicator = master["AutoCorrelationPeriodogram"]
    prices = runpy.run_path("test_testdata.py")["INPUT_CLOSE"]
    
    indicator = Indicator()  # Article: 8..48, M=3, enhancement off.
    for close in prices:
        result = indicator.update(close)
        if not result.heatmap.is_empty():
            print(result.dominant_cycle, result.heatmap.values)
    
    book = Indicator(source="book")  # Corrected book: 10..48, M=3.
    ```
    
    `PeriodogramOutput` is a named tuple with fields `heatmap` and `dominant_cycle`.
    The heatmap preserves the copied output structure's field names: `time`,
    `parameter_first`, `parameter_last`, `parameter_resolution`, `value_min`,
    `value_max`, and `values`. `time` may be `None`. No bar/quote/trade framework is
    needed, and every scalar is used directly; there is no hidden median-price
    conversion. The data generation uses the required **252 INPUT_CLOSE** values,
    not the copied implementations' median-price fixtures.
    
    Read-only `parameters`, `state`, `samples_seen`, `is_primed`, `warmup_bars`, and
    `output` expose resolved configuration and diagnostic information. `state`
    contains high-pass and filtered values, raw correlations, smoothed power,
    normalization maximum, and the finite internal cycle, including startup.
    
    The dominant cycle can tune other indicators. Ehlers recommends approximately
    half the measured period for RSI and stochastic lookbacks, and a full period
    for CCI. The strategy's integer rounding belongs to that consuming indicator;
    the periodogram output remains fractional. A multi-peak spectrum can place
    its centroid between peaks. A current-normalized article heatmap always has
    a bright peak when its power is positive and does not independently establish
    cycle reliability. Trends and abrupt price moves can distort cycle estimates
    until those observations leave the effective history.
    
    ## Source differences and corrections
    
    | Issue | Master decision and evidence |
    | --- | --- |
    | Book Listing 8-3 has `370*N/Period` | Use $2\pi n/p$: Chapter 11 repeatedly uses 360 degrees and the article agrees; original PDF unavailable, so publication versus transcription error is uncertain |
    | Chapter 8 AGC prose says 0.991, Listing 8-3 code says 0.995 | Use the Listing 8-3 code's 0.995; Chapter 11 contains both conventions |
    | Article and book use different filters, bounds, normalization, thresholds | Preserve distinct explicit profiles rather than mix defaults |
    | Article sidebar calculates dominant cycle but plots only spectrum | Expose its existing internal dominant cycle as the requested second output |
    | Book optional square is commented out | Default off; boolean enables the described display-only operation |
    | Source normalization divides by zero when no power exists | Emit zero numeric heatmap after priming; cycle remains unavailable or held |
    | Printed 1.414, 0.707, 3.14159 | Replace with full-precision $\sqrt2$, $1/\sqrt2$, $\pi$ as requested |
    | Chart environment history and public availability are implicit | Use documented zero prehistory, calculate throughout startup, and mask until a full Pearson history exists |
    | Copied periodogram uses minimum subtraction and lacks cycle output | Do not subtract the minimum; compute/expose the source centroid |
    | Copied periodogram treats averaging zero as default three | Implement zero as lag-dependent mode, following both sources |
    
    Both copied indicators were audited against book Chapter 8. The separate
    autocorrelation indicator substantially follows Listing 8-2. The copied
    periodogram follows a modified Listing 8-3, uses corrected Fourier angles,
    and lacks its dominant-cycle calculation. Its fixtures use `(high+low)/2`.
    The copied framework files remain unchanged; this folder is a standalone master.
    
    The vendor Trader's Tips implementations are not a mutually consistent
    numerical oracle. The TradeStation EasyLanguage strategy repeats the article
    calculation and then rounds for CCI. AmiBroker changes spectral squaring;
    NinjaTrader rounds filters and intermediate calculations; Wealth-Lab and
    eSignal contain indexing/recurrence/angle differences; Updata mixes book
    conventions and integer angle expressions. The independent tests translate
    the chosen source equations directly with documented full-precision corrections.
    No TradeStation runtime comparison is claimed.
    
    ## Confirmed reference data and port conventions
    
    All combinations were confirmed by the user. The reference matrix contains
    **64 cases**: source `{article, book}` × period range `{8..24, 8..48, 10..48,
    16..64}` × averaging length `{0, 3, 5, 10}` × enhancement `{False, True}`.
    This includes both native source defaults, shorter and longer histories,
    fixed and lag-dependent correlations, and both enhancement-order rules.
    
    The five shared input files were copied into this folder. Each case appends four
    expected arrays with 252 time rows:
    
    - `DC`: dominant-cycle period, one scalar per input.
    - `HEATMAP`: time-major matrix `[252][H-L+1]`, every period bin per input.
    - `MIN` and `MAX`: returned heatmap extrema, one scalar per input.
    
    This yields **256 expected arrays per language**. Matrix rows are stored in
    increasing time order, columns in increasing period order. Runtime empty columns
    become fixed-width rows filled with NaNs. After history priming, matrix rows
    and extrema are finite for the confirmed close dataset. A cycle that has never
    been estimated remains NaN; other source hold states preserve the previous
    finite cycle. Every array has the case's "What it tests" comment followed by
    the complete parameter comment, with matching text in all languages.
    
    Parameter suffixes are `V0_L8_H48_A3_E0`, for example. `V` identifies source
    (`0=article`, `1=corrected book`), `L/H` are inclusive period bounds, `A` is
    averaging length, and `E` is enhancement (`0/1`). An output suffix follows,
    such as `EXPECTED_V0_L8_H48_A3_E0_DC`. There are no floating parameter axes;
    if added later, decimal points in parameter names should become underscores.
    
    | Language | Declaration example | NaN spelling |
    | --- | --- | --- |
    | Python | `EXPECTED_V0_L8_H48_A3_E0_DC = [...]` | `NaN`, defined as `math.nan` |
    | Go | `var expectedV0_L8_H48_A3_E0_DC = []float64{...}` | `math.NaN()` |
    | TypeScript | `export const expectedV0_L8_H48_A3_E0_DC: number[] = [...]` | `NaN` |
    | Rust | `pub fn expected_v0_l8_h48_a3_e0_dc() -> Vec<f64>` | `f64::NAN` |
    | Zig | `pub fn expectedV0_L8_H48_A3_E0_DC() [252]f64` | `nan = math.nan(f64)` |
    
    Heatmap containers use Python/TS nested arrays, Go `[][]float64`, Rust
    `Vec<Vec<f64>>`, and Zig `[252][H-L+1]f64`. Go's package is
    `autocorrelationperiodogram`, obtained by removing folder punctuation. The
    copied Rust input functions retain their existing `#[cfg(test)]` module;
    expected functions are appended at file scope. Rust fixture validation uses
    `rustc --test` so both input and expected data are available.
    
    From this folder, run
    
    ```sh
    python3 auto-correlation-periodogram.py
    python3 auto-correlation-periodogram.py --generate-reference-data
    python3 -m unittest test_auto_correlation_periodogram.py
    ```
    
    The generator embeds the original 252 closes in `__main__`, verifies them
    against the copied Python fixture, computes all cases with unrounded state,
    serializes at 15 significant digits, then **reopens and checks Python data**.
    Only those reopened literals are translated to the other languages. A marked
    generated section makes regeneration deterministic without duplicating arrays
    or changing the original OHLC input arrays.
    
    Independent tests check every case against a complete-record, degree-based
    source transcription. They also check enhancement placement, book hold behavior,
    zero power, retained undefined correlations, a deterministic sine signal,
    NaN skips, rejection without state changes, reset replay, buffer bounds,
    fixture rounding/masks/dimensions, and exact cross-language literal/comment
    parity. Additional compile/run checks instantiate generated arrays in Go,
    TypeScript, Rust, and Zig, so unused function bodies cannot hide syntax errors.
    
    ### The 64-case matrix
    
    The table below is generated from the exact `REFERENCE_CASES` used by the master.
    All cases use fixed source EMA, threshold, and normalization settings.
    
    ✓ • 0ms

## Activity

    $ sed -n '475,601p' readme/indicators/john-ehlers/auto-correlation-periodogram/description.md; sed -n '685,751p' readme/indicators/john-ehlers/auto-correlation-periodogram/description.md | cut -c1-32; cat readme/indicators/john-ehlers/auto-correlation-periodogram/validation.md; cat notes/indicators/shared/data/ant-settings.json | head -70; ls ../znote/inputs/john-ehlers; cat notes/indicators/shared/skills/indicator-description/references/mathematics.md
    5. `is_primed` means the history has filled. It does not guarantee a nonzero
       spectrum or a current cycle. After priming, an all-zero finite input stream
       produces a zero-filled heatmap and a NaN dominant cycle until a centroid has
       existed. A held earlier centroid can be returned on a later weak spectrum.
    6. A positive constant price has a startup transient because absent raw prices
       were seeded with zero. Do not replace absent prices with the first observed
       value or assert that a constant nonzero stream must immediately have zero
       spectral power. The book AGC may remember the transient for a long time.
    7. `reset()` restores all initial state and permits an identical replay.
       Returned heatmap lists are independent snapshots. Modifying them cannot
       affect later recursive calculations.
    
    For default $H=48,M=3$, $B=51$: the first 50 rows are NaN-masked and row 50 is
    the first heatmap. With default maximum and $M=\ell$, $B=96$: the first 95
    rows are masked. The article's informal "48-bar block" description omits the
    extra samples needed by its delayed Pearson windows. This master's full-history
    priming is explicit and reproducible; it is not a filter-settling guarantee.
    
    All arithmetic uses ordinary IEEE binary64, sequential newest-to-oldest Pearson
    sums, increasing Fourier lags, and increasing candidate periods. The implementation
    does not use NumPy, pandas, complex-number helpers, compensated sums, mean-centered
    Pearson reformulations, a rolling covariance formula, or a fused recurrence.
    Such substitutions may change low bits or near-threshold membership. Library
    trigonometric implementations can differ slightly across languages; comparison
    should allow a small binary64 tolerance rather than exact decimal identity.
    Python-generated decimal fixture literals match exactly across all five files.
    The independent degree-based source test uses relative/absolute tolerance
    $2\times10^{-10}$; a port may begin with that tolerance while validating
    threshold decisions separately.
    
    ## Algorithmic flow
    
    ```mermaid
    flowchart TD
        A[One scalar sample and optional time] --> B{NaN input?}
        B -->|Yes| C[Return empty heatmap and NaN cycle; retain state]
        B -->|No| D[Validate finite sample]
        D --> E{Source profile}
        E -->|Article| F[One-pole high-pass at H]
        E -->|Book| G[Two-pole high-pass at H]
        F --> H[SuperSmoother at L; shift finite filtered history]
        G --> H
        H --> I[Pearson correlations for lags 0 through H]
        I --> J[DFT over lags 3 through H for each period L through H]
        J --> K[Square magnitude again; EMA independently per period]
        K --> N{Source profile}
        N -->|Article| O[Normalize by current maximum]
        N -->|Book| P[Normalize by fast attack and 0.995 decay maximum]
        O --> Q[Optional cube; centroid at threshold 0.25]
        P --> R[Centroid at threshold 0.5; optional display square afterward]
        Q --> S[Hold previous cycle if no qualifying power]
        R --> S
        S --> T[Commit finite internal state]
        T --> U{Full history primed?}
        U -->|No| V[Return empty heatmap and NaN cycle]
        U -->|Yes| W[Return heatmap values and extrema; cycle or NaN if never estimated]
    ```
    
    The per-sample work is approximately $O(HM_{\max}+(H-L+1)(H-2))$. The bounded
    filtered history is $H+M_{\max}$ elements; correlations need $H+1$ elements and
    smoothed power needs $H-L+1$. The master precomputes the Fourier sine/cosine
    tables, using $2(H-L+1)(H-2)$ additional numbers. A port can compute these angles
    on demand if memory is more important than speed, while retaining summation
    order and full-precision angles.
    
    ## Usage and outputs
    
    The following assumes the hyphenated master is loaded through Python `runpy`:
    
    ```python
    from pathlib import Path
    import runpy
    
    master = runpy.run_path(str(Path("auto-correlation-periodogram.py")))
    Indicator = master["AutoCorrelationPeriodogram"]
    prices = runpy.run_path("test_testdata.py")["INPUT_CLOSE"]
    
    indicator = Indicator()  # Article: 8..48, M=3, enhancement off.
    for close in prices:
        result = indicator.update(close)
        if not result.heatmap.is_empty():
            print(result.dominant_cycle, result.heatmap.values)
    
    book = Indicator(source="book")  # Corrected book: 10..48, M=3.
    ```
    
    `PeriodogramOutput` is a named tuple with fields `heatmap` and `dominant_cycle`.
    The heatmap preserves the copied output structure's field names: `time`,
    `parameter_first`, `parameter_last`, `parameter_resolution`, `value_min`,
    `value_max`, and `values`. `time` may be `None`. No bar/quote/trade framework is
    needed, and every scalar is used directly; there is no hidden median-price
    conversion. The data generation uses the required **252 INPUT_CLOSE** values,
    not the copied implementations' median-price fixtures.
    
    Read-only `parameters`, `state`, `samples_seen`, `is_primed`, `warmup_bars`, and
    `output` expose resolved configuration and diagnostic information. `state`
    contains high-pass and filtered values, raw correlations, smoothed power,
    normalization maximum, and the finite internal cycle, including startup.
    
    The dominant cycle can tune other indicators. Ehlers recommends approximately
    half the measured period for RSI and stochastic lookbacks, and a full period
    for CCI. The strategy's integer rounding belongs to that consuming indicator;
    the periodogram output remains fractional. A multi-peak spectrum can place
    its centroid between peaks. A current-normalized article heatmap always has
    a bright peak when its power is positive and does not independently establish
    cycle reliability. Trends and abrupt price moves can distort cycle estimates
    until those observations leave the effective history.
    
    ## Source differences and corrections
    
    | Issue | Master decision and evidence |
    | --- | --- |
    | Book Listing 8-3 has `370*N/Period` | Use $2\pi n/p$: Chapter 11 repeatedly uses 360 degrees and the article agrees; original PDF unavailable, so publication versus transcription error is uncertain |
    | Chapter 8 AGC prose says 0.991, Listing 8-3 code says 0.995 | Use the Listing 8-3 code's 0.995; Chapter 11 contains both conventions |
    | Article and book use different filters, bounds, normalization, thresholds | Preserve distinct explicit profiles rather than mix defaults |
    | Article sidebar calculates dominant cycle but plots only spectrum | Expose its existing internal dominant cycle as the requested second output |
    | Book optional square is commented out | Default off; boolean enables the described display-only operation |
    | Source normalization divides by zero when no power exists | Emit zero numeric heatmap after priming; cycle remains unavailable or held |
    | Printed 1.414, 0.707, 3.14159 | Replace with full-precision $\sqrt2$, $1/\sqrt2$, $\pi$ as requested |
    | Chart environment history and public availability are implicit | Use documented zero prehistory, calculate throughout startup, and mask until a full Pearson history exists |
    | Copied periodogram uses minimum subtraction and lacks cycle output | Do not subtract the minimum; compute/expose the source centroid |
    | Copied periodogram treats averaging zero as default three | Implement zero as lag-dependent mode, following both sources |
    
    Both copied indicators were audited against book Chapter 8. The separate
    autocorrelation indicator substantially follows Listing 8-2. The copied
    periodogram follows a modified Listing 8-3, uses corrected Fourier angles,
    and lacks its dominant-cycle calculation. Its fixtures use `(high+low)/2`.
    | Case | V | L | H | A | E | Wha
    | --- | --- | --- | --- | --- |
    | 1 | 0 | 8 | 24 | 0 | 0 | Artic
    | 2 | 0 | 8 | 24 | 0 | 1 | Artic
    | 3 | 0 | 8 | 24 | 3 | 0 | Artic
    | 4 | 0 | 8 | 24 | 3 | 1 | Artic
    | 5 | 0 | 8 | 24 | 5 | 0 | Artic
    | 6 | 0 | 8 | 24 | 5 | 1 | Artic
    | 7 | 0 | 8 | 24 | 10 | 0 | Arti
    | 8 | 0 | 8 | 24 | 10 | 1 | Arti
    | 9 | 0 | 8 | 48 | 0 | 0 | Artic
    | 10 | 0 | 8 | 48 | 0 | 1 | Arti
    | 11 | 0 | 8 | 48 | 3 | 0 | Arti
    | 12 | 0 | 8 | 48 | 3 | 1 | Arti
    | 13 | 0 | 8 | 48 | 5 | 0 | Arti
    | 14 | 0 | 8 | 48 | 5 | 1 | Arti
    | 15 | 0 | 8 | 48 | 10 | 0 | Art
    | 16 | 0 | 8 | 48 | 10 | 1 | Art
    | 17 | 0 | 10 | 48 | 0 | 0 | Art
    | 18 | 0 | 10 | 48 | 0 | 1 | Art
    | 19 | 0 | 10 | 48 | 3 | 0 | Art
    | 20 | 0 | 10 | 48 | 3 | 1 | Art
    | 21 | 0 | 10 | 48 | 5 | 0 | Art
    | 22 | 0 | 10 | 48 | 5 | 1 | Art
    | 23 | 0 | 10 | 48 | 10 | 0 | Ar
    | 24 | 0 | 10 | 48 | 10 | 1 | Ar
    | 25 | 0 | 16 | 64 | 0 | 0 | Art
    | 26 | 0 | 16 | 64 | 0 | 1 | Art
    | 27 | 0 | 16 | 64 | 3 | 0 | Art
    | 28 | 0 | 16 | 64 | 3 | 1 | Art
    | 29 | 0 | 16 | 64 | 5 | 0 | Art
    | 30 | 0 | 16 | 64 | 5 | 1 | Art
    | 31 | 0 | 16 | 64 | 10 | 0 | Ar
    | 32 | 0 | 16 | 64 | 10 | 1 | Ar
    | 33 | 1 | 8 | 24 | 0 | 0 | Corr
    | 34 | 1 | 8 | 24 | 0 | 1 | Corr
    | 35 | 1 | 8 | 24 | 3 | 0 | Corr
    | 36 | 1 | 8 | 24 | 3 | 1 | Corr
    | 37 | 1 | 8 | 24 | 5 | 0 | Corr
    | 38 | 1 | 8 | 24 | 5 | 1 | Corr
    | 39 | 1 | 8 | 24 | 10 | 0 | Cor
    | 40 | 1 | 8 | 24 | 10 | 1 | Cor
    | 41 | 1 | 8 | 48 | 0 | 0 | Corr
    | 42 | 1 | 8 | 48 | 0 | 1 | Corr
    | 43 | 1 | 8 | 48 | 3 | 0 | Corr
    | 44 | 1 | 8 | 48 | 3 | 1 | Corr
    | 45 | 1 | 8 | 48 | 5 | 0 | Corr
    | 46 | 1 | 8 | 48 | 5 | 1 | Corr
    | 47 | 1 | 8 | 48 | 10 | 0 | Cor
    | 48 | 1 | 8 | 48 | 10 | 1 | Cor
    | 49 | 1 | 10 | 48 | 0 | 0 | Cor
    | 50 | 1 | 10 | 48 | 0 | 1 | Cor
    | 51 | 1 | 10 | 48 | 3 | 0 | Cor
    | 52 | 1 | 10 | 48 | 3 | 1 | Cor
    | 53 | 1 | 10 | 48 | 5 | 0 | Cor
    | 54 | 1 | 10 | 48 | 5 | 1 | Cor
    | 55 | 1 | 10 | 48 | 10 | 0 | Co
    | 56 | 1 | 10 | 48 | 10 | 1 | Co
    | 57 | 1 | 16 | 64 | 0 | 0 | Cor
    | 58 | 1 | 16 | 64 | 0 | 1 | Cor
    | 59 | 1 | 16 | 64 | 3 | 0 | Cor
    | 60 | 1 | 16 | 64 | 3 | 1 | Cor
    | 61 | 1 | 16 | 64 | 5 | 0 | Cor
    | 62 | 1 | 16 | 64 | 5 | 1 | Cor
    | 63 | 1 | 16 | 64 | 10 | 0 | Co
    | 64 | 1 | 16 | 64 | 10 | 1 | Co
    
    # Master preparation validation
    
    Validated on 2026-10-21 using Python 3.14, Go 1.27.1, Node 24.15.0,
    Rust 1.98.1, and Zig 0.16.0.
    
    The master uses the 2016 article by default and exposes a corrected-book profile.
    Every accepted input returns a heatmap and dominant-cycle value. Mathematical
    constants use full precision, and fixture text uses 15 significant digits.
    
    ## Reference dataset
    
    - 64 confirmed parameter combinations.
    - 252 original `INPUT_CLOSE` values, embedded in the executable example.
    - Four expected arrays per combination: dominant cycle, complete heatmap,
      heatmap minimum, heatmap maximum.
    - 256 expected arrays in each of the five language fixture files.
    - Heatmap width is `max_period - min_period + 1`; all 252 time rows are stored.
    - Matching NaN masks, numeric literals, and two-line parameter comments across
      Python, Go, TypeScript, Rust, and Zig.
    - Original shared Python OHLC inputs preserved and checked for equality.
    - All five files regenerate byte for byte without duplicate generated sections.
    
    ## Checks performed
    
    | Check | Result |
    | --- | --- |
    | Eight Python unit tests | Passed |
    | Every combination versus independent complete-record source transcription | Passed, including finite internal startup state and all public outputs |
    | Source-specific enhancement order and book hold behavior | Passed |
    | Zero power, retained zero-variance correlation, NaN skips, overflow rejection, reset replay | Passed |
    | Deterministic 20-bar sine signal | Peak at 20 bars; dominant cycle within 18–22 bars |
    | Reopened Python expected data: dimensions, masks, 15-digit rounding | Passed |
    | Exact four-language numeric and comment parity with Python arrays | Passed |
    | Go compile and test instantiating all 256 expected declarations | Passed |
    | TypeScript load under Node, every exported array and matrix row checked | Passed |
    | Rust `rustc --test`, every expected function called | Passed |
    | Zig test, every expected function instantiated and called | Passed |
    | Second generation: SHA-256 comparison of all five fixture files | Byte-identical |
    | Documentation local source links and master/test Python syntax | Passed |
    
    Run the reusable Python checks from this directory:
    
    ```sh
    python3 -m unittest test_auto_correlation_periodogram.py
    python3 auto-correlation-periodogram.py --generate-reference-data
    ```
    
    The language compile harnesses were created in `/tmp/acp-master-validation`.
    They check the supplied data declarations; indicator implementations in those
    languages belong to the later conversion project. TypeScript was executed with
    Node's native type stripping, not a separate `tsc` type-check. There is no
    TradeStation runtime comparison: source-equation fidelity is verified against
    an independent standard-library transcription with the documented precision,
    Fourier correction, startup, and degeneracy conventions.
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
    1992-mesa-and-trading-market-cycles
    2001-rocket-science-for-traders
    2004-cybernetic-analysis-for-stocks-and-futures
    2013-cycle-analytics-for-traders
    indicators.md
    prepared-for-conversion
    rocket-science-made-easy
    tasc
    validation-guide.md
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
    ✓ • 0ms

## Assistant

The existing chart uses nondefault settings. I’ll check the source listings and ports before proposing comparisons.

## Activity

    Searched the web for site:traders.com Ehlers September 2016 Measuring Market Cycles autocorrelation periodogram TradeStation

## Activity

    Opened https://traders.com/files/Ehlers1609.html

## Activity

    $ head -22 notes/indicators/shared/data/ant-settings.json; cat notes/indicators/shared/skills/indicator-description/recipes/linear-period-sweep.json; ls ../znote/inputs/john-ehlers/{2013-cycle-analytics-for-traders,tasc/2016-09-measuring-market-cycles}; cat ts/indicators/john-ehlers/auto-correlation-periodogram/{params,output,auto-correlation-periodogram}.ts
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
    {
        "entityKind": "scalar",
        "generatorKind": "chirp",
        "sampleCount": 1120,
        "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        "chirp": {
            "minimalValue": 95, "amplitude": 5, "initialPeriod": 8, "finalPeriod": 40,
            "chirpSweepSamples": 1024, "chirpSweep": "linearPeriod", "isBiDirectional": false,
            "warmUpPeriods": 12, "phaseInPi": 0
        }
    }
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders:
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
    ch2.md
    ch3.md
    ch4.md
    ch5.md
    ch6.md
    ch7.md
    ch8.md
    ch9.md
    toc.md
    
    ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles:
    assets
    content.md
    tips
    import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
    import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
    import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
    import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';
    
    /** Selects the Ehlers source profile for AutoCorrelationPeriodogram. */
    export enum AutoCorrelationPeriodogramSource {
        /** TASC September 2016 "Measuring Market Cycles" sidebar profile (default). */
        Article = 'article',
        /** Corrected Cycle Analytics for Traders (2013), Listing 8-3 profile. */
        Book = 'book',
    }
    
    /** Parameters for Ehlers' AutoCorrelationPeriodogram. */
    export interface AutoCorrelationPeriodogramParams {
        /** Source profile: 'article' (default) or 'book'. */
        source?: AutoCorrelationPeriodogramSource | 'article' | 'book';
    
        /** Shortest spectrum bin and SuperSmoother cutoff in bars (>= 3). Undefined selects 8 (article) or 10 (book). */
        minPeriod?: number;
    
        /** Longest spectrum bin, high-pass cutoff, and largest lag (>= 5, > minPeriod). Default: 48. */
        maxPeriod?: number;
    
        /** Pearson window length: 0 for lag-dependent (M = lag) or >= 2. Default: 3. */
        averagingLength?: number;
    
        /** Cube normalized power before centroid (article) or square display power after centroid (book). Default: false. */
        enhanceResolution?: boolean;
    
        /** Bar component used by updateBar(); undefined defaults to Close. */
        barComponent?: BarComponent;
    
        /** Quote component used by updateQuote(); undefined defaults to Mid. */
        quoteComponent?: QuoteComponent;
    
        /** Trade component used by updateTrade(); undefined defaults to Price. */
        tradeComponent?: TradeComponent;
    }
    
    /** Returns Ehlers' 2016 article default parameters (minPeriod omitted so source override resolves 8 vs 10). */
    export function defaultParams(): AutoCorrelationPeriodogramParams {
        return {
            source: AutoCorrelationPeriodogramSource.Article,
            maxPeriod: 48,
            averagingLength: 3,
            enhanceResolution: false,
        };
    }
    
    /** Resolves undefined minPeriod to 8 for article mode or 10 for book mode. */
    export function resolveMinPeriod(
        source: AutoCorrelationPeriodogramSource | 'article' | 'book' | undefined,
        minPeriod: number | undefined,
    ): number {
        if (minPeriod !== undefined) {
            return minPeriod;
        }
        return source === AutoCorrelationPeriodogramSource.Book ? 10 : 8;
    }
    
    function buildMnemonic(
        prefix: string,
        includeBookEnhance: boolean,
        params?: AutoCorrelationPeriodogramParams,
    ): string {
        const source = params?.source ?? AutoCorrelationPeriodogramSource.Article;
        const isBook = source === AutoCorrelationPeriodogramSource.Book;
        const minPeriod = resolveMinPeriod(source, params?.minPeriod);
        const maxPeriod = params?.maxPeriod ?? 48;
        const averagingLength = params?.averagingLength ?? 3;
        const enhance = params?.enhanceResolution ?? false;
        const barComp = params?.barComponent ?? DefaultBarComponent;
        const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
        const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
        const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
        const sourceTag = isBook ? ', book' : '';
        const enhTag = enhance && (!isBook || includeBookEnhance) ? ', enh' : '';
        return `${prefix}(${minPeriod}, ${maxPeriod}, ${averagingLength}${sourceTag}${enhTag}${compSuffix})`;
    }
    
    /** Builds the primary heatmap mnemonic for AutoCorrelationPeriodogram. */
    export function autoCorrelationPeriodogramMnemonic(
        params?: AutoCorrelationPeriodogramParams,
    ): string {
        return buildMnemonic('acp', true, params);
    }
    
    /** Builds the dominant-cycle mnemonic for AutoCorrelationPeriodogram. */
    export function autoCorrelationPeriodogramDominantCycleMnemonic(
        params?: AutoCorrelationPeriodogramParams,
    ): string {
        return buildMnemonic('acp-dc', false, params);
    }
    /** Enumerates outputs of the AutoCorrelationPeriodogram indicator. */
    export enum AutoCorrelationPeriodogramOutput {
        /** The autocorrelation periodogram heatmap column. */
        Value = 0,
        /** The thresholded center-of-gravity dominant cycle period estimate. */
        DominantCycle = 1,
    }
    import { Bar } from '../../../entities/bar';
    import {
        BarComponent,
        DefaultBarComponent,
        barComponentMnemonic,
        barComponentValue,
    } from '../../../entities/bar-component';
    import { Quote } from '../../../entities/quote';
    import {
        DefaultQuoteComponent,
        QuoteComponent,
        quoteComponentMnemonic,
        quoteComponentValue,
    } from '../../../entities/quote-component';
    import { Scalar } from '../../../entities/scalar';
    import { Trade } from '../../../entities/trade';
    import {
        DefaultTradeComponent,
        TradeComponent,
        tradeComponentMnemonic,
        tradeComponentValue,
    } from '../../../entities/trade-component';
    import { buildMetadata } from '../../core/build-metadata';
    import { Indicator } from '../../core/indicator';
    import { IndicatorIdentifier } from '../../core/indicator-identifier';
    import { IndicatorMetadata } from '../../core/indicator-metadata';
    import { IndicatorOutput } from '../../core/indicator-output';
    import { Heatmap } from '../../core/outputs/heatmap';
    import {
        AutoCorrelationPeriodogramParams,
        AutoCorrelationPeriodogramSource,
        autoCorrelationPeriodogramDominantCycleMnemonic,
        autoCorrelationPeriodogramMnemonic,
        defaultParams,
        resolveMinPeriod,
    } from './params';
    
    export {
        AutoCorrelationPeriodogramParams,
        AutoCorrelationPeriodogramSource,
        autoCorrelationPeriodogramDominantCycleMnemonic,
        autoCorrelationPeriodogramMnemonic,
        defaultParams,
    };
    
    const TWO_PI = 2.0 * Math.PI;
    const SQRT_TWO = Math.SQRT2;
    const INVERSE_SQRT_TWO = 1.0 / SQRT_TWO;
    const DFT_LAG_START = 3;
    const POWER_SMOOTHING = 0.2;
    const POWER_RETENTION = 0.8;
    const BOOK_AGC_DECAY = 0.995;
    const ARTICLE_THRESHOLD = 0.25;
    const BOOK_THRESHOLD = 0.5;
    
    const ALLOWED_KEYS = new Set<string>([
        'source',
        'minPeriod',
        'maxPeriod',
        'averagingLength',
        'enhanceResolution',
        'barComponent',
        'quoteComponent',
        'tradeComponent',
    ]);
    
    export interface PeriodogramOutput {
        readonly heatmap: Heatmap;
        readonly dominantCycle: number;
    }
    
    export interface PeriodogramState {
        readonly highPass: number;
        readonly filtered: number;
        readonly correlations: readonly number[];
        readonly smoothedPower: readonly number[];
        readonly normalizationMaximum: number;
        readonly internalDominantCycle: number;
    }
    
    export interface ResolvedAutoCorrelationPeriodogramParams {
        readonly source: AutoCorrelationPeriodogramSource;
        readonly minPeriod: number;
        readonly maxPeriod: number;
        readonly averagingLength: number;
        readonly enhanceResolution: boolean;
    }
    
    function validateSource(value: unknown): AutoCorrelationPeriodogramSource {
        if (value === AutoCorrelationPeriodogramSource.Article) {
            return AutoCorrelationPeriodogramSource.Article;
        }
        if (value === AutoCorrelationPeriodogramSource.Book) {
            return AutoCorrelationPeriodogramSource.Book;
        }
        throw new Error('source must be "article" or "book"');
    }
    
    function validateInteger(value: unknown, name: string): number {
        if (typeof value !== 'number' || !Number.isInteger(value)) {
            throw new Error(`${name} must be an integer`);
        }
        return value;
    }
    
    function validateBoolean(value: unknown, name: string): boolean {
        if (typeof value !== 'boolean') {
            throw new Error(`${name} must be a boolean`);
        }
        return value;
    }
    
    function validateSample(value: unknown): number {
        if (typeof value !== 'number') {
            throw new Error('sample must be a real number');
        }
        if (!Number.isFinite(value) && !Number.isNaN(value)) {
            throw new Error('sample must be finite or NaN (skipped)');
        }
        return value;
    }
    
    /** Ehlers' Autocorrelation Periodogram indicator with dominant cycle estimation. */
    export class AutoCorrelationPeriodogram implements Indicator {
        public readonly parameters: ResolvedAutoCorrelationPeriodogramParams;
        private readonly hp0: number;
        private readonly hp1: number;
        private readonly hp2: number;
        private readonly ss1: number;
        private readonly ss2: number;
        private readonly ss3: number;
        private readonly historyLength: number;
        private readonly binCount: number;
        private readonly cosines: number[][];
        private readonly sines: number[][];
        private readonly mnemonicValue: string;
        private readonly descriptionValue: string;
        private readonly mnemonicDC: string;
        private readonly descriptionDC: string;
        private readonly barComponentFunc: (bar: Bar) => number;
        private readonly quoteComponentFunc: (quote: Quote) => number;
        private readonly tradeComponentFunc: (trade: Trade) => number;
    
        private count = 0;
        private close1 = 0.0;
        private close2 = 0.0;
        private high1 = 0.0;
        private high2 = 0.0;
        private filtered: number[] = [];
        private correlations: number[] = [];
        private power: number[] = [];
        private maximum = 0.0;
        private dominant = 0.0;
        private hasDominant = false;
        private lastOutput!: PeriodogramOutput;
    
        public static default(): AutoCorrelationPeriodogram {
            return new AutoCorrelationPeriodogram(defaultParams());
        }
    
        public static fromParams(
            params?: AutoCorrelationPeriodogramParams,
        ): AutoCorrelationPeriodogram {
            return new AutoCorrelationPeriodogram(params);
        }
    
        public constructor(params?: AutoCorrelationPeriodogramParams) {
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
            }
    
            const source = validateSource(
                params?.source ?? AutoCorrelationPeriodogramSource.Article,
            );
            if (params?.minPeriod !== undefined) {
                validateInteger(params.minPeriod, 'minPeriod');
            }
            const minPeriod = validateInteger(
                resolveMinPeriod(source, params?.minPeriod),
                'minPeriod',
            );
            const maxPeriod = validateInteger(params?.maxPeriod ?? 48, 'maxPeriod');
            const averagingLength = validateInteger(
                params?.averagingLength ?? 3,
                'averagingLength',
            );
            const enhanceResolution = validateBoolean(
                params?.enhanceResolution ?? false,
                'enhanceResolution',
            );
    
            if (minPeriod < 3) {
                throw new Error('minPeriod must be at least 3');
            }
            if (maxPeriod < 5 || maxPeriod <= minPeriod) {
                throw new Error('maxPeriod must be at least 5 and greater than minPeriod');
            }
            if (averagingLength !== 0 && averagingLength < 2) {
                throw new Error('averagingLength must be 0 or at least 2');
            }
    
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
    
            let pole: number;
            let hp0: number;
            let hp1: number;
            let hp2: number;
            if (source === AutoCorrelationPeriodogramSource.Article) {
                const theta = TWO_PI / maxPeriod;
                pole = (1.0 - Math.sin(theta)) / Math.cos(theta);
                hp0 = 0.5 * (1.0 + pole);
                hp1 = pole;
                hp2 = 0.0;
            } else {
                const theta = (INVERSE_SQRT_TWO * TWO_PI) / maxPeriod;
                const cosine = Math.cos(theta);
                const alpha = (cosine + Math.sin(theta) - 1.0) / cosine;
                pole = 1.0 - alpha;
                hp0 = (1.0 - alpha / 2.0) * (1.0 - alpha / 2.0);
                hp1 = 2.0 * pole;
                hp2 = pole * pole;
            }
            const decay = Math.exp((-SQRT_TWO * Math.PI) / minPeriod);
            const ss2 = 2.0 * decay * Math.cos((SQRT_TWO * Math.PI) / minPeriod);
            const ss3 = -decay * decay;
            const ss1 = 1.0 - ss2 - ss3;
            if (
                !(pole > 0.0 && pole < 1.0 && decay > 0.0 && decay < 1.0 && ss1 > 0.0) ||
                !Number.isFinite(hp0) ||
                !Number.isFinite(hp1) ||
                !Number.isFinite(hp2) ||
                !Number.isFinite(ss1) ||
                !Number.isFinite(ss2) ||
                !Number.isFinite(ss3)
            ) {
                throw new Error('periods must yield finite stable coefficients');
            }
    
            this.hp0 = hp0;
            this.hp1 = hp1;
            this.hp2 = hp2;
            this.ss1 = ss1;
            this.ss2 = ss2;
            this.ss3 = ss3;
            this.parameters = {
                source,
                minPeriod,
                maxPeriod,
                averagingLength,
                enhanceResolution,
            };
    
            const effectiveMaxWindow = averagingLength === 0 ? maxPeriod : averagingLength;
            this.historyLength = Math.max(3, maxPeriod + effectiveMaxWindow);
            this.binCount = maxPeriod - minPeriod + 1;
            this.cosines = [];
            this.sines = [];
            for (let binIndex = 0; binIndex < this.binCount; binIndex++) {
                const period = minPeriod + binIndex;
                const cosRow: number[] = [];
                const sinRow: number[] = [];
                for (let lag = DFT_LAG_START; lag <= maxPeriod; lag++) {
                    const angle = (TWO_PI * lag) / period;
                    cosRow.push(Math.cos(angle));
                    sinRow.push(Math.sin(angle));
                }
                this.cosines.push(cosRow);
                this.sines.push(sinRow);
            }
    
            this.barComponentFunc = barComponentValue(barComp);
            this.quoteComponentFunc = quoteComponentValue(quoteComp);
            this.tradeComponentFunc = tradeComponentValue(tradeComp);
    
            const resolvedParams: AutoCorrelationPeriodogramParams = {
                source,
                minPeriod,
                maxPeriod,
                averagingLength,
                enhanceResolution,
                barComponent: barComp,
                quoteComponent: quoteComp,
                tradeComponent: tradeComp,
            };
            this.mnemonicValue = autoCorrelationPeriodogramMnemonic(resolvedParams);
            this.descriptionValue = `Autocorrelation periodogram ${this.mnemonicValue}`;
            this.mnemonicDC = autoCorrelationPeriodogramDominantCycleMnemonic(resolvedParams);
            this.descriptionDC = `Autocorrelation periodogram dominant cycle ${this.mnemonicDC}`;
    
            this.reset();
        }
    
        public get minPeriod(): number {
            return this.parameters.minPeriod;
        }
    
        public get maxPeriod(): number {
            return this.parameters.maxPeriod;
        }
    
        public get warmupBars(): number {
            return this.historyLength - 1;
        }
    
        public get samplesSeen(): number {
            return this.count;
        }
    
        public get state(): PeriodogramState {
            return {
                highPass: this.high1,
                filtered: this.filtered[0],
                correlations: this.correlations.slice(),
                smoothedPower: this.power.slice(),
                normalizationMaximum: this.maximum,
                internalDominantCycle: this.dominant,
            };
        }
    
        public get output(): PeriodogramOutput {
            return this.lastOutput;
        }
    
        public reset(): void {
            this.count = 0;
            this.close1 = 0.0;
            this.close2 = 0.0;
            this.high1 = 0.0;
            this.high2 = 0.0;
            this.filtered = new Array<number>(this.historyLength).fill(0.0);
            this.correlations = new Array<number>(this.parameters.maxPeriod + 1).fill(0.0);
            this.power = new Array<number>(this.binCount).fill(0.0);
            this.maximum = 0.0;
            this.dominant = 0.0;
            this.hasDominant = false;
            this.lastOutput = {
                heatmap: Heatmap.newEmptyHeatmap(new Date(0), this.minPeriod, this.maxPeriod, 1.0),
                dominantCycle: Number.NaN,
            };
        }
    
        public isPrimed(): boolean {
            return this.count >= this.historyLength;
        }
    
        public metadata(): IndicatorMetadata {
            return buildMetadata(
                IndicatorIdentifier.AutoCorrelationPeriodogram,
                this.mnemonicValue,
                this.descriptionValue,
                [
                    { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                    { mnemonic: this.mnemonicDC, description: this.descriptionDC },
                ],
            );
        }
    
        public update(sample: number, time: Date = new Date(0)): PeriodogramOutput {
            const price = validateSample(sample);
            const configuration = this.parameters;
            const isBook = configuration.source === AutoCorrelationPeriodogramSource.Book;
    
            if (Number.isNaN(price)) {
                return {
                    heatmap: Heatmap.newEmptyHeatmap(
                        time,
                        configuration.minPeriod,
                        configuration.maxPeriod,
                        1.0,
                    ),
                    dominantCycle: Number.NaN,
                };
            }
    
            const high = !isBook
                ? this.hp0 * (price - this.close1) + this.hp1 * this.high1
                : this.hp0 * (price - 2.0 * this.close1 + this.close2) +
                  this.hp1 * this.high1 -
                  this.hp2 * this.high2;
            const filteredValue =
                (this.ss1 * (high + this.high1)) / 2.0 +
                this.ss2 * this.filtered[0] +
                this.ss3 * this.filtered[1];
            if (!Number.isFinite(high) || !Number.isFinite(filteredValue)) {
                throw new Error('filter arithmetic overflowed');
            }
    
            const nextFiltered = new Array<number>(this.historyLength);
            nextFiltered[0] = filteredValue;
            for (let index = 1; index < this.historyLength; index++) {
                nextFiltered[index] = this.filtered[index - 1];
            }
    
            const nextCorrelations = this.correlations.slice();
            for (let lag = 0; lag <= configuration.maxPeriod; lag++) {
                const windowSize =
                    configuration.averagingLength !== 0 ? configuration.averagingLength : lag;
                let sx = 0.0;
                let sy = 0.0;
                let sxx = 0.0;
                let syy = 0.0;
                let sxy = 0.0;
                for (let offset = 0; offset < windowSize; offset++) {
                    const xSample = nextFiltered[offset];
                    const ySample = nextFiltered[lag + offset];
                    sx += xSample;
                    sy += ySample;
                    sxx += xSample * xSample;
                    sxy += xSample * ySample;
                    syy += ySample * ySample;
                }
                const denominator =
                    (windowSize * sxx - sx * sx) * (windowSize * syy - sy * sy);
                if (
                    !Number.isFinite(sx) ||
                    !Number.isFinite(sy) ||
                    !Number.isFinite(sxx) ||
                    !Number.isFinite(syy) ||
                    !Number.isFinite(sxy) ||
                    !Number.isFinite(denominator)
                ) {
                    throw new Error('Pearson arithmetic overflowed');
                }
                if (denominator > 0.0) {
                    nextCorrelations[lag] =
                        (windowSize * sxy - sx * sy) / Math.sqrt(denominator);
                }
                if (!Number.isFinite(nextCorrelations[lag])) {
                    throw new Error('Pearson correlation overflowed');
                }
            }
    
            const nextPower = new Array<number>(this.binCount);
            const lagSpan = configuration.maxPeriod - DFT_LAG_START + 1;
            for (let binIndex = 0; binIndex < this.binCount; binIndex++) {
                let cosinePart = 0.0;
                let sinePart = 0.0;
                const cosRow = this.cosines[binIndex];
                const sinRow = this.sines[binIndex];
                for (let offset = 0; offset < lagSpan; offset++) {
                    const corrValue = nextCorrelations[DFT_LAG_START + offset];
                    cosinePart += corrValue * cosRow[offset];
                    sinePart += corrValue * sinRow[offset];
                }
                const squaredSum = cosinePart * cosinePart + sinePart * sinePart;
                const smoothed =
                    POWER_SMOOTHING * squaredSum * squaredSum +
                    POWER_RETENTION * this.power[binIndex];
                if (!Number.isFinite(smoothed)) {
                    throw new Error('spectral arithmetic overflowed');
                }
                nextPower[binIndex] = smoothed;
            }
    
            let maximum = isBook ? BOOK_AGC_DECAY * this.maximum : 0.0;
            for (const powerValue of nextPower) {
                if (powerValue > maximum) {
                    maximum = powerValue;
                }
            }
            const normalized = nextPower.map((powerValue) =>
                maximum > 0.0 ? powerValue / maximum : 0.0,
            );
    
            const weights =
                !isBook && configuration.enhanceResolution
                    ? normalized.map((normValue) => normValue * normValue * normValue)
                    : normalized;
            const threshold = isBook ? BOOK_THRESHOLD : ARTICLE_THRESHOLD;
            let peak = weights[0];
            for (let binIndex = 1; binIndex < weights.length; binIndex++) {
                if (weights[binIndex] > peak) {
                    peak = weights[binIndex];
                }
            }
            let sp = 0.0;
            let spx = 0.0;
            for (let binIndex = 0; binIndex < weights.length; binIndex++) {
                const weight = weights[binIndex];
                if (weight >= threshold && (isBook || peak >= ARTICLE_THRESHOLD)) {
                    spx += (configuration.minPeriod + binIndex) * weight;
                    sp += weight;
                }
            }
    
            let dominant = this.dominant;
            let hasDominant = this.hasDominant;
            if (sp !== 0.0 && (isBook || sp >= ARTICLE_THRESHOLD)) {
                dominant = spx / sp;
                hasDominant = true;
            }
            if (!Number.isFinite(dominant)) {
                throw new Error('dominant-cycle arithmetic overflowed');
            }
    
            const values =
                isBook && configuration.enhanceResolution
                    ? normalized.map((normValue) => normValue * normValue)
                    : weights.slice();
    
            this.close2 = this.close1;
            this.close1 = price;
            this.high2 = this.high1;
            this.high1 = high;
            this.filtered = nextFiltered;
            this.correlations = nextCorrelations;
            this.power = nextPower;
            this.maximum = maximum;
            this.dominant = dominant;
            this.hasDominant = hasDominant;
            this.count += 1;
    
            if (this.isPrimed()) {
                let valueMin = values[0];
                let valueMax = values[0];
                for (let binIndex = 1; binIndex < values.length; binIndex++) {
                    const cell = values[binIndex];
                    if (cell < valueMin) valueMin = cell;
                    if (cell > valueMax) valueMax = cell;
                }
                const publicDominant = hasDominant ? dominant : Number.NaN;
                this.lastOutput = {
                    heatmap: Heatmap.newHeatmap(
                        time,
                        configuration.minPeriod,
                        configuration.maxPeriod,
                        1.0,
                        valueMin,
                        valueMax,
                        values.slice(),
                    ),
                    dominantCycle: publicDominant,
                };
                return {
                    heatmap: Heatmap.newHeatmap(
                        time,
                        configuration.minPeriod,
                        configuration.maxPeriod,
                        1.0,
                        valueMin,
                        valueMax,
                        values,
                    ),
                    dominantCycle: publicDominant,
                };
            }
    
            const emptyOutput: PeriodogramOutput = {
                heatmap: Heatmap.newEmptyHeatmap(
                    time,
                    configuration.minPeriod,
                    configuration.maxPeriod,
                    1.0,
                ),
                dominantCycle: Number.NaN,
            };
            this.lastOutput = emptyOutput;
            return emptyOutput;
        }
    
        private wrapEntity(time: Date, result: PeriodogramOutput): IndicatorOutput {
            const dcScalar = new Scalar();
            dcScalar.time = time;
            dcScalar.value = result.dominantCycle;
            return [result.heatmap, dcScalar];
        }
    
        public updateScalar(sample: Scalar): IndicatorOutput {
            return this.wrapEntity(sample.time, this.update(sample.value, sample.time));
        }
    
        public updateBar(sample: Bar): IndicatorOutput {
            return this.wrapEntity(
                sample.time,
                this.update(this.barComponentFunc(sample), sample.time),
            );
        }
    
        public updateQuote(sample: Quote): IndicatorOutput {
            return this.wrapEntity(
                sample.time,
                this.update(this.quoteComponentFunc(sample), sample.time),
            );
        }
    
        public updateTrade(sample: Trade): IndicatorOutput {
            return this.wrapEntity(
                sample.time,
                this.update(this.tradeComponentFunc(sample), sample.time),
            );
        }
    }
    ✓ • 0ms

## Activity

    $ dir=../znote/inputs/john-ehlers; rg -in '370|360\s*\*|sqsum|\.995|\.5 then|enhance|listing 8-3|listing 8–3' $dir/2013-cycle-analytics-for-traders/{ch8,ch11}.md | head -45; rg -in '^(#|.*(SqSum|\.25|\.995|Enhance|360\s*\*|September 2016|MaxPwr|AveLength))' $dir/tasc/2016-09-measuring-market-cycles/content.md | head -60; head -22 $dir/2013-cycle-analytics-for-traders/toc.md; cat readme/indicators/john-ehlers/auto-correlation-periodogram/validation.md; head -23 notes/indicators/shared/skills/indicator-description/references/description-structure.md; tail -14 notes/indicators/shared/skills/indicator-description/references/bibliography.md; head -13 notes/indicators/shared/skills/indicator-description/references/illustration-planning.md; tail -1 notes/indicators/shared/data/ant.csv; tail -2048 notes/indicators/shared/data/ant.csv | head -1
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:72:  SqSum[48](0),
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:118:    CosinePart[Period] = CosinePart[Period] + Corr[N]*Cosine(360*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:119:    SinePart[Period] = SinePart[Period] + Corr[N]*Sine(360*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:122:  SqSum[Period] = CosinePart[Period]*CosinePart[Period] + SinePart[Period]*SinePart[Period];
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:127:  R[Period, 1] = .2*SqSum[Period]*SqSum[Period] + .8*R[Period, 2];
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:144:  If Pwr[Period] >= .5 Then Begin
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:229:  SqSum[48](0),
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:275:    CosinePart[Period] = CosinePart[Period] + Corr[N]*Cosine(360*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:276:    SinePart[Period] = SinePart[Period] + Corr[N]*Sine(360*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:279:  SqSum[Period] = CosinePart[Period]*CosinePart[Period] + SinePart[Period]*SinePart[Period];
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:284:  R[Period, 1] = .2*SqSum[Period]*SqSum[Period] + .8*R[Period, 2];
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:288:MaxPwr = .995*MaxPwr;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:301:  If Pwr[Period] >= .5 Then Begin
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:388:  SqSum[48](0),
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:434:    CosinePart[Period] = CosinePart[Period] + Corr[N]*Cosine(360*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:435:    SinePart[Period] = SinePart[Period] + Corr[N]*Sine(360*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:438:  SqSum[Period] = CosinePart[Period]*CosinePart[Period] + SinePart[Period]*SinePart[Period];
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:443:  R[Period, 1] = .2*SqSum[Period]*SqSum[Period] + .8*R[Period, 2];
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:460:  If Pwr[Period] >= .5 Then Begin
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:561:  SqSum[48](0),
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:606:    CosinePart[Period] = CosinePart[Period] + Corr[N]*Cosine(360*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:607:    SinePart[Period] = SinePart[Period] + Corr[N]*Sine(360*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:610:  SqSum[Period] = CosinePart[Period]*CosinePart[Period] + SinePart[Period]*SinePart[Period];
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:615:  R[Period, 1] = .2*SqSum[Period]*SqSum[Period] + .8*R[Period, 2];
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:619:MaxPwr = .995*MaxPwr;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:633:  If Pwr[Period] >= .5 Then Begin
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:655:gamma1 = 1 / Cosine(360*Bandwidth / (.9*DominantCycle));
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:687:It is instructive to view the adaptive indicators on a single chart so they can be compared on a head-to-head basis. This comparison is available in Figure 11.5. The most striking difference is that the band-pass filter has more high-frequency components. It is also apparent to me that the RSI, Stochastic, and CCI all pretty much indicate the same thing in the broad general sense. Without indicator transforms to enhance interpretation, which we cover in Chapter 15, there is no overwhelming reason to select one indicator over another.
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:147:  If Corr[Lag] > .5 Then Begin //Varies color from green at
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:242:The autocorrelation periodogram is described with reference to the EasyLanguage code in Code Listing 8-3. The autocorrelation periodogram starts with the same code as in Code Listing 8-2. After declaring variables, prefiltering is accomplished by a 48-bar high-pass filter followed by a $10$-bar SuperSmoother described in Equation 3-3. The autocorrelation is accomplished for each value of lag using a textbook Pearson correlation approach.
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:256:**Code Listing 8-3. Autocorrelation Periodogram EasyLanguage Code**
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:297:  SqSum[48](0),
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:341:    CosinePart[Period] = CosinePart[Period] + Corr[N]*Cosine(370*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:342:    SinePart[Period] = SinePart[Period] + Corr[N]*Sine(370*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:345:  SqSum[Period] = CosinePart[Period]*CosinePart[Period] +
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:351:  R[Period, 1] = .2*SqSum[Period]*SqSum[Period] + .8*R[Period, 2];
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:355:MaxPwr = .995*MaxPwr;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:367:  If Pwr[Period] >= .5 Then Begin
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:386:  If Pwr[Period] > .5 Then Begin
    1:# Measuring Market Cycles
    4:- **Publication:** Technical Analysis of STOCKS & COMMODITIES, Volume 34, September 2016, pp. 11--16
    6:- **Traders' Tips URL:** [Traders' Tips, September 2016](https://www.traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html)
    14:## It's No Easy Feat
    24:## Autocorrelation Periodogram
    28:## And Now MESA
    34:## The Past Can Be Useful
    43:The picture of spectral activity can be enhanced by using MESA with the same conditions---using 48 bars of data to make the measurements. The result is shown in Figure 2, where each spectral line is shown with higher resolution because the width of the yellow area is much thinner. Without going into details, there is an approximate 20-bar (monthly) cycle period present most of the time, with longer cycles also present in the April and September timeframes. I glean from this, as well as from many other measurements, that there is a relatively consistent monthly cycle present in the equity index futures and exchange traded funds (ETFs). I do not ascribe causality to market cycles, but this certainly makes sense from a fundamental perspective. That is, from the middle managers on up, everyone has to make their numbers by the month in corporate America. Other contracts, such as bonds, gold, and oil futures have different spectral signatures, and, since they are more complex, traders can explore these using the autocorrelation periodogram code in the sidebar.
    48:## Indicator Tuning
    62:## Tips On Using Indicators
    78:## Cycles Can Be Measured
    90:## EasyLanguage Code For The Autocorrelation Periodogram
    94:  EnhanceResolution(False);
    120:  MaxPwr(0),
    131:  SqSum[70](0),
    177:    CosinePart[Period] = CosinePart[Period] + Corr[N]*Cosine(360*N / Period);
    178:    SinePart[Period] = SinePart[Period] + Corr[N]*Sine(360*N / Period);
    180:  SqSum[Period] = CosinePart[Period]*CosinePart[Period] + SinePart[Period]*SinePart[Period];
    185:  R[Period, 1] = .2*SqSum[Period]*SqSum[Period] + .8*R[Period, 2];
    189:MaxPwr = 0;
    191:  If R[Period, 1] > MaxPwr Then MaxPwr = R[Period, 1];
    195:  Pwr[Period] = R[Period, 1] / MaxPwr;
    201:If EnhanceResolution = True Then Begin
    217:  If PeakPwr >= .25 and Pwr[Period] >= .25 Then Begin
    223:If Sp < .25 Then DominantCycle = DominantCycle[1];
    282:## Further Reading
    290:## BibTeX
    # Cycle Analytics for Traders: Advanced Technical Trading Concepts
    
    ![Cover](assets/cover.png)
    
    **Author:** John F. Ehlers
    
    **Year:** 2013
    
    ## BibTeX
    
    ```bibtex
    @Book{ehlers2013cycle,
      author    = {Ehlers, John F.},
      title     = {Cycle Analytics for Traders: Advanced Technical Trading Concepts},
      publisher = {Wiley},
      year      = {2013},
      series    = {Wiley Trading},
      isbn      = {9781118728604},
    }
    ```
    
    ## Chapters
    # Master preparation validation
    
    Validated on 2026-10-21 using Python 3.14, Go 1.27.1, Node 24.15.0,
    Rust 1.98.1, and Zig 0.16.0.
    
    The master uses the 2016 article by default and exposes a corrected-book profile.
    Every accepted input returns a heatmap and dominant-cycle value. Mathematical
    constants use full precision, and fixture text uses 15 significant digits.
    
    ## Reference dataset
    
    - 64 confirmed parameter combinations.
    - 252 original `INPUT_CLOSE` values, embedded in the executable example.
    - Four expected arrays per combination: dominant cycle, complete heatmap,
      heatmap minimum, heatmap maximum.
    - 256 expected arrays in each of the five language fixture files.
    - Heatmap width is `max_period - min_period + 1`; all 252 time rows are stored.
    - Matching NaN masks, numeric literals, and two-line parameter comments across
      Python, Go, TypeScript, Rust, and Zig.
    - Original shared Python OHLC inputs preserved and checked for equality.
    - All five files regenerate byte for byte without duplicate generated sections.
    
    ## Checks performed
    
    | Check | Result |
    | --- | --- |
    | Eight Python unit tests | Passed |
    | Every combination versus independent complete-record source transcription | Passed, including finite internal startup state and all public outputs |
    | Source-specific enhancement order and book hold behavior | Passed |
    | Zero power, retained zero-variance correlation, NaN skips, overflow rejection, reset replay | Passed |
    | Deterministic 20-bar sine signal | Peak at 20 bars; dominant cycle within 18–22 bars |
    | Reopened Python expected data: dimensions, masks, 15-digit rounding | Passed |
    | Exact four-language numeric and comment parity with Python arrays | Passed |
    | Go compile and test instantiating all 256 expected declarations | Passed |
    | TypeScript load under Node, every exported array and matrix row checked | Passed |
    | Rust `rustc --test`, every expected function called | Passed |
    | Zig test, every expected function instantiated and called | Passed |
    | Second generation: SHA-256 comparison of all five fixture files | Byte-identical |
    | Documentation local source links and master/test Python syntax | Passed |
    
    Run the reusable Python checks from this directory:
    
    ```sh
    python3 -m unittest test_auto_correlation_periodogram.py
    python3 auto-correlation-periodogram.py --generate-reference-data
    ```
    
    The language compile harnesses were created in `/tmp/acp-master-validation`.
    They check the supplied data declarations; indicator implementations in those
    languages belong to the later conversion project. TypeScript was executed with
    Node's native type stripping, not a separate `tsc` type-check. There is no
    TradeStation runtime comparison: source-equation fidelity is verified against
    an independent standard-library transcription with the documented precision,
    Fourier correction, startup, and degeneracy conventions.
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
    # Figure design for comparable entries
    
    Plan a small set of experiments that lets readers compare indicators without confusing different inputs, time scales or normalization. For each figure specify the question, input and visible interval, exact settings, what stays fixed, output units and one quantity to verify. Name a result that would contradict the proposed explanation. Predictions belong in the plan, measurements in the article.
    
    ## Required evidence
    
    | Reader's question | Experiment | Typical record |
    |---|---|---|
    | How is the reading used, and when can it mislead? | [Market study](indicator-study.md) with input and relevant outputs aligned in time; identify two contrasting intervals. | `s01` |
    | What changes with a parameter? | Compare settings on identical data. Reuse another figure if the comparison is legible; otherwise dedicate a panel or chart. | `s01` or another study |
    | What survives a permanent change? | [Step-up experiment](step-response.md) after priming. Include the input, initial response and tail. | `s02` |
    | Which periodic movements affect the result? | [Linear response](frequency-response.md) or measured responses to [controlled periodic inputs](synthetic-data.md). | `fr01` or `s03` onward |
    
    2026-12-11 19:59;121.3093;2900.893002
    2026-12-10 08:50;120.0;36093.270192
    tail: error writing 'standard output': Broken pipe
    ✓ • 0ms

## Activity

    $ dir=../znote/inputs/john-ehlers; sed -n '339,404p' $dir/2013-cycle-analytics-for-traders/ch8.md; rg -in '^(#|.*(SqSum|\.25|\.995|Enhance|360\s*\*|September 2016|MaxPwr|AveLength))' $dir/tasc/2016-09-measuring-market-cycles/content.md | cut -c1-150 | head -45; head -15 $dir/2013-cycle-analytics-for-traders/toc.md; cat readme/indicators/john-ehlers/auto-correlation-periodogram/validation.md; head -12 notes/indicators/shared/skills/indicator-description/references/description-structure.md; cat notes/indicators/shared/skills/indicator-description/examples/periodogram-plan.md | tail -3; sed -n '569,598p' readme/indicators/john-ehlers/auto-correlation-periodogram/description.md
      SinePart[Period] = 0;
      For N = 3 to 48 Begin
        CosinePart[Period] = CosinePart[Period] + Corr[N]*Cosine(370*N / Period);
        SinePart[Period] = SinePart[Period] + Corr[N]*Sine(370*N / Period);
      End;
    
      SqSum[Period] = CosinePart[Period]*CosinePart[Period] +
      SinePart[Period]*SinePart[Period];
    End;
    
    For Period = 10 to 48 Begin
      R[Period, 2] = R[Period, 1];
      R[Period, 1] = .2*SqSum[Period]*SqSum[Period] + .8*R[Period, 2];
    End;
    
    //Find Maximum Power Level for Normalization
    MaxPwr = .995*MaxPwr;
    For Period = 10 to 48 Begin
      If R[Period, 1] > MaxPwr Then MaxPwr = R[Period, 1];
    End;
    For Period = 3 to 48 Begin
      Pwr[Period] = R[Period, 1] / MaxPwr;
    End;
    
    //Compute the dominant cycle using the CG of the spectrum
    Spx = 0;
    Sp = 0;
    For Period = 10 to 48 Begin
      If Pwr[Period] >= .5 Then Begin
        Spx = Spx + Period*Pwr[Period];
        Sp = Sp + Pwr[Period];
      End;
    End;
    
    If Sp <> 0 Then DominantCycle = Spx / Sp;
    Plot2(DominantCycle, “DC”, RGB(0, 0, 255), 0, 2);
    
    {
    //Increase Display Resolution by raising the NormPwr to a higher mathematical power (optional)
    For Period = 10 to 48 Begin
      Pwr[Period] = Power(Pwr[Period], 2);
    End;
    }
    
    //Plot as a Heatmap
    Color3 = 0;
    For Period = 10 to 48 Begin
      If Pwr[Period] > .5 Then Begin
        Color1 = 255;
        Color2 = 255*(2*Pwr[Period] - 1);
      End
      Else Begin
        Color1 = 2*255*Pwr[Period];
        Color2 = 0;
      End;
    
      If Period = 3 Then Plot3[0](3, “S5”, RGB(Color1, Color2, Color3),0,4);
      If Period = 4 Then Plot4[0](4, “S4”, RGB(Color1, Color2, Color3),0,4);
      If Period = 5 Then Plot5[0](5, “S5”, RGB(Color1, Color2, Color3),0,4);
      If Period = 6 Then Plot6[0](6, “S6”, RGB(Color1, Color2, Color3),0,4);
      If Period = 7 Then Plot7[0](7, “S7”, RGB(Color1, Color2, Color3),0,4);
      If Period = 8 Then Plot8[0](8, “S8”, RGB(Color1, Color2, Color3),0,4);
      If Period = 9 Then Plot9[0](9, “S9”, RGB(Color1, Color2, Color3),0,4);
      If Period = 10 Then Plot10[0](10, “S10”, RGB(Color1, Color2, Color3),0,4);
      If Period = 11 Then Plot11[0](11, “S11”, RGB(Color1, Color2, Color3),0,4);
      If Period = 12 Then Plot12[0](12, “S12”, RGB(Color1, Color2, Color3),0,4);
    1:# Measuring Market Cycles
    4:- **Publication:** Technical Analysis of STOCKS & COMMODITIES, Volume 34, September 2016, pp. 11--16
    6:- **Traders' Tips URL:** [Traders' Tips, September 2016](https://www.traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html)
    14:## It's No Easy Feat
    24:## Autocorrelation Periodogram
    28:## And Now MESA
    34:## The Past Can Be Useful
    43:The picture of spectral activity can be enhanced by using MESA with the same conditions---using 48 bars of data to make the measurements. The resul
    48:## Indicator Tuning
    62:## Tips On Using Indicators
    78:## Cycles Can Be Measured
    90:## EasyLanguage Code For The Autocorrelation Periodogram
    94:  EnhanceResolution(False);
    120:  MaxPwr(0),
    131:  SqSum[70](0),
    177:    CosinePart[Period] = CosinePart[Period] + Corr[N]*Cosine(360*N / Period);
    178:    SinePart[Period] = SinePart[Period] + Corr[N]*Sine(360*N / Period);
    180:  SqSum[Period] = CosinePart[Period]*CosinePart[Period] + SinePart[Period]*SinePart[Period];
    185:  R[Period, 1] = .2*SqSum[Period]*SqSum[Period] + .8*R[Period, 2];
    189:MaxPwr = 0;
    191:  If R[Period, 1] > MaxPwr Then MaxPwr = R[Period, 1];
    195:  Pwr[Period] = R[Period, 1] / MaxPwr;
    201:If EnhanceResolution = True Then Begin
    217:  If PeakPwr >= .25 and Pwr[Period] >= .25 Then Begin
    223:If Sp < .25 Then DominantCycle = DominantCycle[1];
    282:## Further Reading
    290:## BibTeX
    # Cycle Analytics for Traders: Advanced Technical Trading Concepts
    
    ![Cover](assets/cover.png)
    
    **Author:** John F. Ehlers
    
    **Year:** 2013
    
    ## BibTeX
    
    ```bibtex
    @Book{ehlers2013cycle,
      author    = {Ehlers, John F.},
      title     = {Cycle Analytics for Traders: Advanced Technical Trading Concepts},
      publisher = {Wiley},
    # Master preparation validation
    
    Validated on 2026-10-21 using Python 3.14, Go 1.27.1, Node 24.15.0,
    Rust 1.98.1, and Zig 0.16.0.
    
    The master uses the 2016 article by default and exposes a corrected-book profile.
    Every accepted input returns a heatmap and dominant-cycle value. Mathematical
    constants use full precision, and fixture text uses 15 significant digits.
    
    ## Reference dataset
    
    - 64 confirmed parameter combinations.
    - 252 original `INPUT_CLOSE` values, embedded in the executable example.
    - Four expected arrays per combination: dominant cycle, complete heatmap,
      heatmap minimum, heatmap maximum.
    - 256 expected arrays in each of the five language fixture files.
    - Heatmap width is `max_period - min_period + 1`; all 252 time rows are stored.
    - Matching NaN masks, numeric literals, and two-line parameter comments across
      Python, Go, TypeScript, Rust, and Zig.
    - Original shared Python OHLC inputs preserved and checked for equality.
    - All five files regenerate byte for byte without duplicate generated sections.
    
    ## Checks performed
    
    | Check | Result |
    | --- | --- |
    | Eight Python unit tests | Passed |
    | Every combination versus independent complete-record source transcription | Passed, including finite internal startup state and all public outputs |
    | Source-specific enhancement order and book hold behavior | Passed |
    | Zero power, retained zero-variance correlation, NaN skips, overflow rejection, reset replay | Passed |
    | Deterministic 20-bar sine signal | Peak at 20 bars; dominant cycle within 18–22 bars |
    | Reopened Python expected data: dimensions, masks, 15-digit rounding | Passed |
    | Exact four-language numeric and comment parity with Python arrays | Passed |
    | Go compile and test instantiating all 256 expected declarations | Passed |
    | TypeScript load under Node, every exported array and matrix row checked | Passed |
    | Rust `rustc --test`, every expected function called | Passed |
    | Zig test, every expected function instantiated and called | Passed |
    | Second generation: SHA-256 comparison of all five fixture files | Byte-identical |
    | Documentation local source links and master/test Python syntax | Passed |
    
    Run the reusable Python checks from this directory:
    
    ```sh
    python3 -m unittest test_auto_correlation_periodogram.py
    python3 auto-correlation-periodogram.py --generate-reference-data
    ```
    
    The language compile harnesses were created in `/tmp/acp-master-validation`.
    They check the supplied data declarations; indicator implementations in those
    languages belong to the later conversion project. TypeScript was executed with
    Node's native type stripping, not a separate `tsc` type-check. There is no
    TradeStation runtime comparison: source-equation fidelity is verified against
    an independent standard-library transcription with the documented precision,
    Fourier correction, startup, and degeneracy conventions.
    # Editorial structure of an entry
    
    Use the [article skeleton](../templates/description.md) for the shared headings and order. Keep the subject, not the writer's investigation, at the center. For each section identify what a reader arriving directly there needs to know. Cross-reference earlier definitions rather than repeating a derivation. Add descriptive subsections for genuine variants or multiple outputs. Do not make up a historical origin, parameter or measurement to fill a heading.
    
    ## Definition and provenance
    
    Start with the accepted full name, abbreviation, class, input, operation and output with units or range. Say what a value at time $t$ represents, including whether it can change retrospectively. Name the variant when it affects interpretation. For a family, explain what is common before distinguishing members.
    
    In **History and development**, distinguish the underlying mathematical technique, its adaptation to trading, first documented publication, and subsequent revisions or ports. Give dates, titles and locators with citations. Distinguish a motivation stated by the author from a later interpretation. If priority is unknown, report the earliest source actually verified and the limits of that evidence. Omit biography unrelated to the method.
    
    ## Practical meaning and intuition
    
    | Sweep pair | [Linear period sweep](../recipes/linear-period-sweep.json), periods 8 to 40 over 1024 sweep samples after 96 warmup samples. | Compare known instantaneous period with unshifted estimates for both settings. Identify boundary effects and unavailable readings. |
    
    **Limits and approval.** These are empirical studies, not `ifres` charts. A spectrum of the input is not the frequency response of the estimator. Propose [multiple tones](../recipes/three-sinusoids.json) only if needed to clarify resolution after studying individual tones. Ask which existing assets to retain if a conflict remains.
    Read-only `parameters`, `state`, `samples_seen`, `is_primed`, `warmup_bars`, and
    `output` expose resolved configuration and diagnostic information. `state`
    contains high-pass and filtered values, raw correlations, smoothed power,
    normalization maximum, and the finite internal cycle, including startup.
    
    The dominant cycle can tune other indicators. Ehlers recommends approximately
    half the measured period for RSI and stochastic lookbacks, and a full period
    for CCI. The strategy's integer rounding belongs to that consuming indicator;
    the periodogram output remains fractional. A multi-peak spectrum can place
    its centroid between peaks. A current-normalized article heatmap always has
    a bright peak when its power is positive and does not independently establish
    cycle reliability. Trends and abrupt price moves can distort cycle estimates
    until those observations leave the effective history.
    
    ## Source differences and corrections
    
    | Issue | Master decision and evidence |
    | --- | --- |
    | Book Listing 8-3 has `370*N/Period` | Use $2\pi n/p$: Chapter 11 repeatedly uses 360 degrees and the article agrees; original PDF unavailable, so publication versus transcription error is uncertain |
    | Chapter 8 AGC prose says 0.991, Listing 8-3 code says 0.995 | Use the Listing 8-3 code's 0.995; Chapter 11 contains both conventions |
    | Article and book use different filters, bounds, normalization, thresholds | Preserve distinct explicit profiles rather than mix defaults |
    | Article sidebar calculates dominant cycle but plots only spectrum | Expose its existing internal dominant cycle as the requested second output |
    | Book optional square is commented out | Default off; boolean enables the described display-only operation |
    | Source normalization divides by zero when no power exists | Emit zero numeric heatmap after priming; cycle remains unavailable or held |
    | Printed 1.414, 0.707, 3.14159 | Replace with full-precision $\sqrt2$, $1/\sqrt2$, $\pi$ as requested |
    | Chart environment history and public availability are implicit | Use documented zero prehistory, calculate throughout startup, and mask until a full Pearson history exists |
    | Copied periodogram uses minimum subtraction and lacks cycle output | Do not subtract the minimum; compute/expose the source centroid |
    | Copied periodogram treats averaging zero as default three | Implement zero as lag-dependent mode, following both sources |
    
    Both copied indicators were audited against book Chapter 8. The separate
    ✓ • 0ms

## Activity

    $ for src in go/indicators/johnehlers/autocorrelationperiodogram/autocorrelationperiodogram.go ts/indicators/john-ehlers/auto-correlation-periodogram/auto-correlation-periodogram.ts {py,rs/src,zig/src}/indicators/john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.*; do echo $src; rg -in 'is_?nan\(|is_?inf\(|is_?finite\(price|[Bb]uffer[_Ss]|history[_Ll]|0\.995|0\.25|[dD]enom.*> |[vV]ariance.*> |[Ee]nhance[_R]|[Hh]as_?[Dd]ominant|[Ww]arm_?[Uu]p' "$src" | head -24; done; rg -n -i 'autocorrelationperiodogram' ts/indicators/{core,factory} -g '!*.spec.ts' | head -14; head -c 590 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html; cat notes/indicators/shared/skills/indicator-description/templates/description.md | head -64; rg '0\.991|\.991' ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md | cut -c1-550; ls ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/assets
    go/indicators/johnehlers/autocorrelationperiodogram/autocorrelationperiodogram.go
    29:    bookAgcDecay     = 0.995
    30:    articleThreshold = 0.25
    64:    historyLength int
    78:    hasDominant   bool
    145:        math.IsNaN(hp0) || math.IsInf(hp0, 0) || math.IsNaN(hp1) || math.IsInf(hp1, 0) ||
    146:        math.IsNaN(hp2) || math.IsInf(hp2, 0) || math.IsNaN(ss1) || math.IsInf(ss1, 0) ||
    147:        math.IsNaN(ss2) || math.IsInf(ss2, 0) || math.IsNaN(ss3) || math.IsInf(ss3, 0) {
    180:    historyLength := max(3, cfg.MaxPeriod+effectiveMaxWindow)
    215:        historyLength: historyLength,
    233:    s.filtered = make([]float64, s.historyLength)
    238:    s.hasDominant = false
    259:// WarmupBars returns the number of leading unavailable samples (historyLength - 1).
    260:func (s *AutoCorrelationPeriodogram) WarmupBars() int {
    261:    return s.historyLength - 1
    275:    return s.samplesSeen >= s.historyLength
    327:    return !math.IsNaN(value) && !math.IsInf(value, 0)
    335:    if math.IsNaN(sample) {
    341:    if math.IsInf(sample, 0) {
    356:    nextFiltered := make([]float64, s.historyLength)
    358:    copy(nextFiltered[1:], s.filtered[:s.historyLength-1])
    382:        if denominator > 0.0 {
    427:    if s.params.Source == Article && s.params.EnhanceResolution {
    448:    hasDominant := s.hasDominant
    451:        hasDominant = true
    ts/indicators/john-ehlers/auto-correlation-periodogram/auto-correlation-periodogram.ts
    52:const BOOK_AGC_DECAY = 0.995;
    53:const ARTICLE_THRESHOLD = 0.25;
    61:    'enhanceResolution',
    86:    readonly enhanceResolution: boolean;
    117:    if (!Number.isFinite(value) && !Number.isNaN(value)) {
    132:    private readonly historyLength: number;
    154:    private hasDominant = false;
    197:        const enhanceResolution = validateBoolean(
    198:            params?.enhanceResolution ?? false,
    199:            'enhanceResolution',
    271:            enhanceResolution,
    275:        this.historyLength = Math.max(3, maxPeriod + effectiveMaxWindow);
    301:            enhanceResolution,
    322:    public get warmupBars(): number {
    323:        return this.historyLength - 1;
    351:        this.filtered = new Array<number>(this.historyLength).fill(0.0);
    356:        this.hasDominant = false;
    364:        return this.count >= this.historyLength;
    384:        if (Number.isNaN(price)) {
    409:        const nextFiltered = new Array<number>(this.historyLength);
    411:        for (let index = 1; index < this.historyLength; index++) {
    445:            if (denominator > 0.0) {
    487:            !isBook && configuration.enhanceResolution
    508:        let hasDominant = this.hasDominant;
    py/indicators/john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.py
    49:BOOK_AGC_DECAY = 0.995
    50:ARTICLE_THRESHOLD = 0.25
    94:    if math.isinf(numeric):
    121:        if not isinstance(configuration.enhance_resolution, bool):
    122:            raise ValueError("enhance_resolution must be a boolean")
    192:            enhance_resolution=configuration.enhance_resolution,
    198:        self._history_length: int = max(3, last_period + (averaging or last_period))
    237:        self._has_dominant: bool = False
    273:    def warmup_bars(self) -> int:
    274:        return self._history_length - 1
    297:        self._filtered = [0.0] * self._history_length
    302:        self._has_dominant = False
    318:        return self._samples_seen >= self._history_length
    343:        enhance = self._parameters.enhance_resolution
    345:        if math.isnan(price):
    388:            if denominator > 0.0:
    438:        has_dominant = self._has_dominant
    441:            has_dominant = True
    456:        self._has_dominant = has_dominant
    470:            public_dominant = dominant if has_dominant else math.nan
    rs/src/indicators/john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.rs
    30:const BOOK_AGC_DECAY: f64 = 0.995;
    31:const ARTICLE_THRESHOLD: f64 = 0.25;
    123:    pub enhance_resolution: bool,
    141:            enhance_resolution: false,
    180:    let enh_tag = if params.enhance_resolution && (!is_book || include_book_enhance) {
    239:    pub enhance_resolution: bool,
    246:    history_length: usize,
    267:    has_dominant: bool,
    342:        let history_length = 3usize.max(
    403:                enhance_resolution: params.enhance_resolution,
    406:            history_length,
    422:            filtered: vec![0.0; history_length],
    427:            has_dominant: false,
    455:    /// Returns the number of warmup observations (`history_length - 1`).
    456:    pub fn warmup_bars(&self) -> usize {
    457:        self.history_length - 1
    494:        self.has_dominant = false;
    516:        if sample.is_nan() {
    538:        let mut next_filtered = Vec::with_capacity(self.history_length);
    540:        next_filtered.extend_from_slice(&self.filtered[..self.history_length - 1]);
    574:            if denominator > 0.0 {
    623:        let weights: Vec<f64> = if !is_book && self.resolved.enhance_resolution {
    655:        let mut has_dominant = self.has_dominant;
    658:            has_dominant = true;
    zig/src/indicators/john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.zig
    32:const book_agc_decay: f64 = 0.995;
    33:const article_threshold: f64 = 0.25;
    72:    enhance_resolution: bool = false,
    126:    const enh_tag: []const u8 = if (params.enhance_resolution and (!is_book or include_book_enhance))
    179:    enhance_resolution: bool,
    186:    history_length: usize,
    209:    has_dominant: bool = false,
    289:        const history_length: usize = @max(@as(usize, 3), sum_history);
    297:        const filtered = allocator.alloc(f64, history_length) catch return error.OutOfMemory;
    299:        const next_filtered = allocator.alloc(f64, history_length) catch return error.OutOfMemory;
    350:                .enhance_resolution = params.enhance_resolution,
    352:            .history_length = history_length,
    411:        self.has_dominant = false;
    455:    pub fn warmupBars(self: *const AutoCorrelationPeriodogram) usize {
    456:        return self.history_length - 1;
    481:        if (math.isInf(sample)) {
    486:        if (math.isNan(sample)) {
    509:            self.next_filtered[1..self.history_length],
    510:            self.filtered[0 .. self.history_length - 1],
    544:            if (denominator > 0.0) {
    584:        if (!is_book and self.resolved.enhance_resolution) {
    611:        var has_dominant = self.has_dominant;
    614:            has_dominant = true;
    621:        if (is_book and self.resolved.enhance_resolution) {
    ts/indicators/factory/factory.ts:153:import { AutoCorrelationPeriodogram } from '../john-ehlers/auto-correlation-periodogram/auto-correlation-periodogram.js';
    ts/indicators/factory/factory.ts:621:        case IndicatorIdentifier.AutoCorrelationPeriodogram:
    ts/indicators/factory/factory.ts:622:            if (isEmpty(p)) return AutoCorrelationPeriodogram.default();
    ts/indicators/factory/factory.ts:623:            return AutoCorrelationPeriodogram.fromParams(p as any);
    ts/indicators/core/indicator-identifier.ts:101:    AutoCorrelationPeriodogram,
    ts/indicators/core/descriptors.ts:112:  [IndicatorIdentifier.AutoCorrelationPeriodogram, desc(IndicatorIdentifier.AutoCorrelationPeriodogram, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    <!DOCTYPE html>
    <html lang="en" data-theme="dark">
    <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Indicator Study</title>
    <!--script src="https://d3js.org/d3.v7.min.js"></script-->
    <script>
    // https://d3js.org v7.9.2 Copyright 2010-2026 Mike Bostock
    !function(t,n){"object"==typeof exports&&"undefined"!=typeof module?n(exports):"function"==typeof define&&define.amd?define(["exports"],n):n((t="undefined"!=typeof globalThis?globalThis:t||self).d3=t.d3||{})}(this,function(t){"use strict";function n(t,n){return null==t||null==n?NaUse the Markdown inside the fence as the article skeleton. Links in it resolve from the completed article directory, not from this template.
    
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
    In the next block of code a fast attack−slow decay automatic gain control (AGC) is used to normalize the spectral components and to develop the variance of the spectral power over time. The AGC concept was introduced in Chapter 5. If the current power is greater than the variable MaxPwr, then the variable MaxPwr is immediately set to the value of the current power. However, if the current power is less than MaxPwr, then the MaxPwr is allowed to decay to 0.991 of its previous value.
    figure-01.png
    figure-02.png
    ✓ • 0ms

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html

## Activity

    Searched the web for "Measuring Market Cycles" site:traders.com Ehlers September 2016

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/references/indicator-study.md | head -55; cat notes/indicators/shared/skills/indicator-description/references/synthetic-data.md | head -36; sed -n '685,751p' readme/indicators/john-ehlers/auto-correlation-periodogram/description.md | cut -c1-28; rg -n 'it\(|describe\(' ts/indicators/john-ehlers/auto-correlation-periodogram/auto-correlation-periodogram.spec.ts | head -23; rg -n '^(##|# )' readme/indicators/john-ehlers/auto-correlation-periodogram/investigation.md; rg -m 3 -o 'acp\(.{1,40}\)|dc\(.{1,40}\)|ANT@NASDAQ.{1,40}' notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html | head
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
    
    | Case | V | L | H | A | E |
    | --- | --- | --- | --- | --
    | 1 | 0 | 8 | 24 | 0 | 0 | A
    | 2 | 0 | 8 | 24 | 0 | 1 | A
    | 3 | 0 | 8 | 24 | 3 | 0 | A
    | 4 | 0 | 8 | 24 | 3 | 1 | A
    | 5 | 0 | 8 | 24 | 5 | 0 | A
    | 6 | 0 | 8 | 24 | 5 | 1 | A
    | 7 | 0 | 8 | 24 | 10 | 0 |
    | 8 | 0 | 8 | 24 | 10 | 1 |
    | 9 | 0 | 8 | 48 | 0 | 0 | A
    | 10 | 0 | 8 | 48 | 0 | 1 |
    | 11 | 0 | 8 | 48 | 3 | 0 |
    | 12 | 0 | 8 | 48 | 3 | 1 |
    | 13 | 0 | 8 | 48 | 5 | 0 |
    | 14 | 0 | 8 | 48 | 5 | 1 |
    | 15 | 0 | 8 | 48 | 10 | 0 |
    | 16 | 0 | 8 | 48 | 10 | 1 |
    | 17 | 0 | 10 | 48 | 0 | 0 |
    | 18 | 0 | 10 | 48 | 0 | 1 |
    | 19 | 0 | 10 | 48 | 3 | 0 |
    | 20 | 0 | 10 | 48 | 3 | 1 |
    | 21 | 0 | 10 | 48 | 5 | 0 |
    | 22 | 0 | 10 | 48 | 5 | 1 |
    | 23 | 0 | 10 | 48 | 10 | 0
    | 24 | 0 | 10 | 48 | 10 | 1
    | 25 | 0 | 16 | 64 | 0 | 0 |
    | 26 | 0 | 16 | 64 | 0 | 1 |
    | 27 | 0 | 16 | 64 | 3 | 0 |
    | 28 | 0 | 16 | 64 | 3 | 1 |
    | 29 | 0 | 16 | 64 | 5 | 0 |
    | 30 | 0 | 16 | 64 | 5 | 1 |
    | 31 | 0 | 16 | 64 | 10 | 0
    | 32 | 0 | 16 | 64 | 10 | 1
    | 33 | 1 | 8 | 24 | 0 | 0 |
    | 34 | 1 | 8 | 24 | 0 | 1 |
    | 35 | 1 | 8 | 24 | 3 | 0 |
    | 36 | 1 | 8 | 24 | 3 | 1 |
    | 37 | 1 | 8 | 24 | 5 | 0 |
    | 38 | 1 | 8 | 24 | 5 | 1 |
    | 39 | 1 | 8 | 24 | 10 | 0 |
    | 40 | 1 | 8 | 24 | 10 | 1 |
    | 41 | 1 | 8 | 48 | 0 | 0 |
    | 42 | 1 | 8 | 48 | 0 | 1 |
    | 43 | 1 | 8 | 48 | 3 | 0 |
    | 44 | 1 | 8 | 48 | 3 | 1 |
    | 45 | 1 | 8 | 48 | 5 | 0 |
    | 46 | 1 | 8 | 48 | 5 | 1 |
    | 47 | 1 | 8 | 48 | 10 | 0 |
    | 48 | 1 | 8 | 48 | 10 | 1 |
    | 49 | 1 | 10 | 48 | 0 | 0 |
    | 50 | 1 | 10 | 48 | 0 | 1 |
    | 51 | 1 | 10 | 48 | 3 | 0 |
    | 52 | 1 | 10 | 48 | 3 | 1 |
    | 53 | 1 | 10 | 48 | 5 | 0 |
    | 54 | 1 | 10 | 48 | 5 | 1 |
    | 55 | 1 | 10 | 48 | 10 | 0
    | 56 | 1 | 10 | 48 | 10 | 1
    | 57 | 1 | 16 | 64 | 0 | 0 |
    | 58 | 1 | 16 | 64 | 0 | 1 |
    | 59 | 1 | 16 | 64 | 3 | 0 |
    | 60 | 1 | 16 | 64 | 3 | 1 |
    | 61 | 1 | 16 | 64 | 5 | 0 |
    | 62 | 1 | 16 | 64 | 5 | 1 |
    | 63 | 1 | 16 | 64 | 10 | 0
    | 64 | 1 | 16 | 64 | 10 | 1
    
    739:describe('AutoCorrelationPeriodogram', () => {
    740:    it('matches all 64 reference fixtures', () => {
    793:    it('matches independent degree-based source transcription across all 64 cases', () => {
    856:    it('preserves enhancement placement and book centroid hold', () => {
    900:    it('handles zero power, sine peak at 20, skipped NaN, overflow atomicity, and reset', () => {
    971:    it('validates metadata, mnemonics, entity updates, factory, and invalid params', () => {
    1:# Autocorrelation periodogram: source and implementation investigation
    17:## Sources examined
    46:## Article versus book Listing 8-3
    82:## Mathematical differences
    159:## Book anomalies and precision policy
    180:## Audit of the copied indicators
    182:### AutoCorrelationIndicator versus Listing 8-2
    209:### AutoCorrelationPeriodogram versus Listing 8-3
    244:## Numerical investigation
    296:## Traders' Tips are not interchangeable numeric references
    325:## Recommendation for the next phase
    358:## Bibliography
    dc(t){for(var n={data:t.data},e=n;t=t.next;)
    dc(r)
    dc(n));return e},pc.add=function(t)
    ANT@NASDAQ-GS, US03703U1079, 1min","description":"
    acp(3, 48, 3, enh)
    acp(3, 48, 3, enh)
    dc(3, 48, 3, enh)
    dc(3, 48, 3, enh)
    ✓ • 0ms

## Activity

    $ rg -A5 'selection' notes/indicators/shared/data/ant-settings.json; sed -n '159,179p' readme/indicators/john-ehlers/auto-correlation-periodogram/investigation.md; sed -n '39,57p' notes/indicators/shared/skills/indicator-description/references/synthetic-data.md; git status --short
        "selection": {
          "from": "2026-12-11 09:15",
          "to": "2026-12-11 16:15"
        },
        "pricePane": {
          "annotations": [
    ## Book anomalies and precision policy
    
    - **`370` in the Fourier basis:** Chapter 11 repeatedly uses `360`, as does the
      2016 article. A complete turn is $2\pi$, and literal `370` shifts the frequency
      represented by a period label by a factor of $370/360$. This is strong evidence
      for correcting it to `360`, while documenting the correction rather than
      silently claiming literal Listing 8-3 equivalence.
    - **AGC prose versus code:** Chapter 8's explanation says decay `0.991`, but
      Listing 8-3 says `0.995`. Chapter 11 contains examples using each value.
      A Listing 8-3 profile should use `0.995`. This is an algorithm setting, not a
      truncated representation of $\pi$ or $\sqrt{2}$.
    - **Listing 8-2 transcription:** Its variable block contains a stray executable
      `Filt2` statement; its plotting block contains malformed comment text and a
      duplicate lag-7 plot where lag 6 would be expected. These are not additional
      filtering stages to copy into a master implementation.
    - **Full precision:** Use `math.pi`, `math.sqrt(2.0)`, and
      `1.0 / math.sqrt(2.0)` instead of `3.14159`, `1.414`, and `0.707`.
      A full-precision reference reproduces the chosen equations with this requested
      substitution; it will not be bit-for-bit equal to a run using truncated source
      constants.
    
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
    ?? external/essays/
    ✓ • 0ms

## Assistant

# Proposed entry: Ehlers’ AutoCorrelation Periodogram (ACP)

**Destination:** `notes/indicators/john-ehlers/auto-correlation-periodogram/`

**Primary input:** `readme/indicators/john-ehlers/auto-correlation-periodogram/description.md`

**Implementation identifier:** `autoCorrelationPeriodogram`

I’ve reviewed the requested skill, research description, investigation, validation notes, local publication transcriptions, and implementation paths across all five languages.

The entry will use the **September 2016 article as the primary formulation**, with the corrected 2013 book formulation explained and compared separately.

## 1. Entry outline

### Definition

Introduce the ACP as a nonlinear, adaptive spectral estimator that measures periodic structure in a filtered price series by analyzing correlations with delayed copies of itself.

Distinguish its two outputs immediately:

- **Spectral heatmap:** normalized spectral intensity for each candidate period.
- **Dominant cycle:** a fractional period estimate, in samples, calculated from a thresholded spectral centroid.

Emphasize that the dominant cycle is neither necessarily the brightest spectral bin nor a forecast of the next turning point.

### History and development

- Establish the relationship between autocorrelation and spectral analysis, distinguishing Ehlers’ construction from a classical autocovariance periodogram.
- Introduce *Cycle Analytics for Traders* (2013), Chapter 8, particularly Listings 8-2 and 8-3.
- Explain the revised formulation in *Measuring Market Cycles* (September 2016).
- Discuss relevant implementation differences in the accompanying Traders’ Tips.
- Document the book’s `370°` versus `360°` Fourier-angle discrepancy and `0.991` versus `0.995` gain-control decay discrepancy.

The local transcriptions support the implemented corrections. The original printed edition still needs verification before attributing the angle discrepancy to a publication error.

### Purpose and trading applications

Use the shared ANT market fixture to demonstrate:

- Identifying persistent and migrating spectral ridges.
- Distinguishing concentrated spectral activity from competing periods.
- Using the estimated period to adapt oscillator lookbacks.
- Recognizing when a plausible dominant-cycle reading lacks convincing supporting spectral structure.

Include a counterexample in which a price displacement or competing spectral components produce a potentially misleading period estimate.

### Intuition

Develop the explanation through three physical analogies:

1. **Delayed echoes:** comparison with progressively delayed copies reveals recurring structure.
2. **Constructive and destructive interference:** sinusoidal projections reinforce matching periodicities and cancel mismatched contributions.
3. **Center of gravity:** spectral weights balance along the period axis, potentially placing the estimate between two peaks.

Explain spectral dilation, the role of Pearson normalization, and why normalization cannot guarantee removal of every amplitude-related bias.

### Parameters

| Parameter | Valid values | Article default | Book default |
|---|---|---:|---:|
| `source` | `article`, `book` | `article` | `book` |
| `minPeriod` | Integer ≥ 3, below maximum | 8 | 10 |
| `maxPeriod` | Integer ≥ 5, above minimum | 48 | 48 |
| `averagingLength` | 0 or integer ≥ 2 | 3 | 3 |
| `enhanceResolution` | Boolean | `false` | `false` |

Explain that the period bounds also control the roofing filter and correlation history, rather than merely cropping the displayed spectrum. Cover lag-dependent averaging (`averagingLength: 0`) and input-component selection separately.

### Mathematical formulation

Derive the complete calculation in processing order:

1. Source-specific high-pass filtering.
2. Two-pole SuperSmoother.
3. Pearson autocorrelation across delayed windows.
4. Fourier projection across lags 3 through the maximum period.
5. Fourth-power spectral smoothing.
6. Power normalization.
7. Optional resolution enhancement.
8. Thresholded spectral centroid and heatmap construction.

The central spectral recurrence will be explained explicitly:

$$
Q_t(p)=C_t(p)^2+S_t(p)^2,
$$

$$
R_t(p)=0.2\,Q_t(p)^2+0.8\,R_{t-1}(p).
$$

The second squaring is intentional. The entry will explain its effect rather than silently treating it as redundant.

Include a dedicated comparison of the two profiles:

| Property | Article | Corrected book |
|---|---|---|
| High-pass filter | One pole | Two poles |
| Default period range | 8–48 | 10–48 |
| Normalization | Current maximum | Decaying maximum, 0.995 |
| Centroid threshold | 0.25 | 0.5 |
| Enhancement | Cube before centroid | Square after centroid |
| Enhancement affects estimated period | Yes, potentially | No |

Document initialization, retained undefined correlations, zero-power behavior, skipped NaNs, reset, and held dominant-cycle values.

The default configuration requires **51 accepted samples**, leaving 50 initial unavailable outputs. Lag-dependent averaging requires 96 accepted samples with the default maximum period.

### Step response

Explain why a permanent price displacement can generate apparent spectral activity without an underlying repeating cycle. Examine startup, the transient, the subsequent plateau, and any persistent period readings.

### Frequency response

Use controlled periodic inputs instead of assigning a universal linear transfer function to the nonlinear estimator.

Separate the frequency response of the roofing filter from the empirical behavior of the complete periodogram. Examine period estimation accuracy, tracking delay, spectral concentration, and resolution.

### Interpretation and limitations

Reconcile the market and synthetic studies, covering:

- Spectral brightness versus absolute signal strength.
- Centroid versus spectral maximum.
- Resolution versus integer-bin spacing.
- Responsiveness versus estimation stability.
- Boundary effects, competing cycles, and transient contamination.
- Held estimates versus evidence of a currently observable cycle.

### References and appendices

- APA 7 references and matching `references.bib`.
- **Appendix A:** Roofing-filter derivation and transfer functions.
- **Appendix B:** Source variants, corrections, and numerical conventions.
- **Appendix C:** Experimental methodology and quantitative comparisons.

## 2. Figure inventory

The destination already contains `assets/s01.json`, `assets/s01.html`, and `assets/run.sh`. The existing study uses the article profile with periods **3–48**, averaging length 3, and enhancement enabled. I propose preserving it rather than replacing it with the default configuration.

For new studies, use these consistent comparison settings:

- **A — Baseline:** article, 8–48, averaging 3, enhancement off.
- **B — Longer averaging:** article, 8–48, averaging 6, enhancement off.
- **C — Enhanced:** article, 8–48, averaging 3, enhancement on.

| Stem | Experiment | Input and settings | Prediction and numerical check |
|---|---|---|---|
| `s01` | Existing market study | Preserve existing ANT configuration and layout | Inspect existing spectral ridges and dominant-cycle behavior; export matching SVG. |
| `s02` | Market parameter comparison | ANT, A/B, last 2,048 records with prior warmup; visible December 11, 2026, 09:15–16:15 local time | Compare ridge continuity and estimate variability at two contrasting intervals. |
| `s03` | Step response | 512 samples at 100, followed by 512 at 110; A/B | Measure transient onset, peak locations, persistence, and late-plateau readings. |
| `s04` | Stationary sinusoid | 1,024 samples, period 24, center 100, amplitude 2, zero phase, no noise; A/B | Compare modal ridge, median absolute period error, and estimate dispersion over the final 20 cycles. |
| `s05` | Increasing-period sweep | 96 warmup samples followed by 1,024 samples sweeping from 8 to 40; A/B | Measure unshifted tracking error, delay, and boundary effects. |
| `s06` | Resolution enhancement | Same stationary and changing-period controls; A/C | Determine whether increased visual concentration also improves period accuracy. |
| `s07` | Article versus book | Identical ANT input, both profiles fixed at 10–48, averaging 3, enhancement off | Compare normalization, centroid movement, and intervals where the book profile retains an earlier estimate. |
| `s08` | Competing cycles | Two equal-amplitude sinusoids, periods 16 and 29, center 100, amplitude 2 each, 2,048 samples; A/C | Test whether both components remain distinguishable and whether the centroid falls between spectral peaks. |

These are proposed experiments, not measured results.

### Original explanatory diagrams

| Asset | Purpose |
|---|---|
| `lag-correlation.svg` | Show a sinusoid and delayed copies at zero, quarter-, half-, and full-period offsets. |
| `lag-projection.svg` | Illustrate reinforcement and cancellation when projecting the correlation sequence onto candidate periods. |
| `spectral-centroid.svg` | Demonstrate how two separated spectral peaks can produce a dominant period between them. |

Use consistent dark backgrounds, legible labels, and mathematically derived coordinates.

## 3. Sources and verification

The primary bibliography will include:

- Ehlers, J. F. (2013). *Cycle analytics for traders: Advanced technical trading concepts*. Wiley.
- Ehlers, J. F. (2016, September). Measuring market cycles. *Technical Analysis of Stocks & Commodities, 34*(9), 11–16.
- September 2016 Traders’ Tips, where implementation comparisons warrant citation.

I will verify publication metadata, seek permitted cover images, and reconcile citations with the bibliography. External publication verification remains outstanding; the local source transcriptions are available.

For numerical and visual verification:

- Check the existing 64-case reference matrix and relevant implementation tests.
- Verify warmup masks, heatmap dimensions, extrema, centroid calculations, and enhancement placement.
- Generate reproducible synthetic inputs using the shared generators.
- Produce standalone HTML and matching SVG charts through the shared study tooling.
- Inspect numerical observations independently of chart interpolation and inspect SVGs at article width.

## 4. Planned deliverables

```text
notes/indicators/john-ehlers/auto-correlation-periodogram/
├── readme.md
├── references.bib
└── assets/
    ├── run.sh
    ├── s01.json … s08.json
    ├── s01.html … s08.html
    ├── s01.svg … s08.svg
    ├── lag-correlation.svg
    ├── lag-projection.svg
    ├── spectral-centroid.svg
    ├── synthetic input recipes and CSV files
    └── verified publication covers, if permitted
```

**Approval requested:** Shall I proceed with this outline and experiment set, preserving the existing `s01` study and using the 2016 article as the principal formulation?

In accordance with the skill’s planning and approval requirement, I have not written files or generated figures yet.

## Activity

    $ git status --short; rg --files --hidden notes readme -g AGENTS.md; cat notes/indicators/shared/skills/indicator-description/SKILL.md; ls -la notes/indicators/john-ehlers/auto-correlation-periodogram/; wc -l readme/indicators/john-ehlers/auto-correlation-periodogram/description.md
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-30.21-49-34.account_get-access-token.82.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-30.21-49-34.account_get-access-token.82.log'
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-30.21-49-34.version.199.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-30.21-49-34.version.199.log'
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
    ✗ (-1) • 964m 13s

## User

yes, please

## Assistant

I’ll preserve `s01`, check the chart tools, and build the approved studies.

## Activity

    $ git status --short; ls -la notes/indicators/john-ehlers/auto-correlation-periodogram/assets; ls notes/indicators/shared; cat notes/indicators/shared/skills/indicator-description/{templates/run.sh,references/quality-review.md}; cat notes/indicators/shared/skills/indicator-description/references/indicator-study.md | tail -52; ls -l go/istudy; which node chromium google-chrome; ls /tmp | head -60; rg --files --hidden notes -g AGENTS.md
     D codex-session-01a2c85f-6fe7-7143-b40a-2eebcd822eb6.md
     D codex-session-01a2c897-3005-7b62-8a3c-69f6dd893e23.md
    ?? external/essays/
    total 3028
    drwxr-xr-x 2 dev dev    4096 Dec 30 19:50 .
    drwxr-xr-x 3 dev dev    4096 Dec 30 19:50 ..
    -rwxr-xr-x 1 dev dev     137 Dec 30 19:50 run.sh
    -rw-r--r-- 1 dev dev 3081921 Dec 30 19:50 s01.html
    -rw-r--r-- 1 dev dev     634 Dec 30 19:50 s01.json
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
    -rwxr-xr-x 1 dev dev 9593043 Dec 29 21:11 go/istudy
    /home/dev/.nvm/versions/node/v26.13.0/bin/node
    0011faaec00344c6a0e0c8961c36737e
    001a0113b6d346c09492fee9857222e7
    00849e526e1d41b197baa2f4206d7ab4
    00abe65b45c84fd09b54d83484902db2
    00b9db3e08334007af52391d7b203ce9
    00e5d08a685e41e08eed87824ea874d6
    00f713c1780c46cab01ef1395cda738b
    0127dc745b0841eb8b7ddda5c1e6854c
    0174925615be4d35b8148669dd53d279
    01ca0228195249fab235a6e44d2dbd76
    01da94a3e8964e9b9f1a8e0fe5237b02
    020d1f04-2e71-410b-a153-cd1b07146e51
    0235b4fdac3047429210f50ce0913eb2
    024e05f16afb47bcbe87768eab23d2bd
    02efced5804140b3bdacdb6f93585323
    033b28f5c7be4df4bafdb877fc0a4e05
    038bb9ef23424f85b61f09483e35b2c7
    03f6635b78d84852b2dd41c92450e64e
    04a18370420541ad9a4f2021760c2fc7
    04cf0c8ff55e46aa99bba5ed0f933dde
    04dbef2edf424e719ff0efe6d1753365
    055cab63924945f39dd17f880ce4fb5d
    05a2d09e2c5c4bbfbe0d8365a1b7b140
    05a9318a-9d39-45f9-963e-91d5ed3c7cb9
    05b15202569245219e9d2ccf18d9e10b
    062580cd43694385a57f71cb56179d5a
    0686e8ba7ba947bb93799b92f3394eac
    06d8761a-66c7-4e9a-83d5-55ea0524e2ba
    0717bf9ea77343d0b85fd85ac8ca97b6
    078c8a9b40db42bf8a5a5ee2d1618834
    0824c28046284c629a1e88f251e3c18e
    084ffad395764b51905cabbebf085099
    085a05d428fb45319bf16d3ce5f7c45a
    085b8b3d1f9540c8bea54bf94580c85d
    093702ca27ee463faeb7b5ddec2f770b
    093a717a-4249-45c1-91d8-2eff203ea225
    09c328867c404380ac80579c202c2466
    09dbGC
    0E6i2o
    0GTxQk
    0TU1At
    0a1e0adde7de46888d499795a342807f
    0a592dce-220d-42b0-beba-6539583ecc08
    0a6f33a0-8277-4399-bb81-9cd5e532214c
    0aa451f3-fe30-450e-ab1a-f9754fdea834
    0avftC
    0b1617ea4cee4c649a28e071372e089c
    0c17518e04a0486d93236dbfb27ee96c
    0c4da1fc673747058dd7f5faf32c54f0
    0c80a8fcfc624718917c93e33f3470f5
    0ccf9753f2df4380b63a90c1c3070f1b
    0cdaa825-b616-41a6-96c7-b1448dda2461
    0d05c29d748241758938d7428b33a616
    0d0b99a33fa142cd9d7581991e8e8860
    0d422e92-3d31-495c-9a52-f0d267b46ed0
    0d7f56080ec04c6d89c55cdababbb7e3
    0d95a19746b2420fa1f8d56e3b8b3a2e
    0dd635dafdb240d79d68e26ea83a9444
    0dfcc6d7b27f44c0adc97169b685291d
    0f64b76c174d4baba0bd2ee41ebadf59
    ls: write error: Broken pipe
    ✗ (1) • 7ms

## Activity

    $ ls -d ~/.cache/ms-playwright/* /tmp/*/node_modules/{playwright,katex} 2>/dev/null; node -p 'require.resolve("playwright")'; cd notes/indicators/shared; cat skills/indicator-description/{recipes/{step-up,three-sinusoids}.json,scripts/export-svg.cjs}; cat make-study.sh; rg -n 'linearPeriod|chirpSweepSamples|function chirp' generators.js; cat skills/indicator-description/references/{step-response,frequency-response}.md | head -54; which apply_patch; ls -d /tmp/*play*
    /home/dev/.cache/ms-playwright/chromium-1228
    /home/dev/.cache/ms-playwright/chromium_headless_shell-1228
    /home/dev/.cache/ms-playwright/ffmpeg-1011
    /tmp/opencode/node_modules/katex
    node:internal/modules/cjs/loader:1607
      throw err;
      ^
    
    Error: Cannot find module 'playwright'
    Require stack:
    - /home/dev/repos/chi/zpano/[eval]
        at Module._resolveFilename (node:internal/modules/cjs/loader:1603:15)
        at wrapResolveFilename (node:internal/modules/cjs/loader:1145:27)
        at resolveForCJSWithHooks (node:internal/modules/cjs/loader:1196:12)
        at require.resolve (node:internal/modules/helpers:336:31)
        at [eval]:1:9
        at runScriptInThisContext (node:internal/vm:219:10)
        at node:internal/process/execution:485:12
        at [eval]-wrapper:6:24
        at runScriptInContext (node:internal/process/execution:483:60)
        at evalFunction (node:internal/process/execution:317:30) {
      code: 'MODULE_NOT_FOUND',
      requireStack: [ '/home/dev/repos/chi/zpano/[eval]' ]
    }
    
    Node.js v26.13.0
    {
        "entityKind": "scalar",
        "generatorKind": "step",
        "sampleCount": 384,
        "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        "step": { "value1": 100, "length1": 128, "value2": 110, "length2": 256 }
    }
    {
        "entityKind": "scalar",
        "generatorKind": "multiSinusoid",
        "sampleCount": 768,
        "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        "multiSinusoid": {
            "minimalValue": 94,
            "components": [
                { "amplitude": 2, "period": 8, "phaseInPi": 0 },
                { "amplitude": 2, "period": 16, "phaseInPi": 0 },
                { "amplitude": 2, "period": 32, "phaseInPi": 0 }
            ]
        }
    }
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
        try {
            for (const file of files) {
                try {
                    await exportChart(browser, file);
                } catch (error) {
                    console.error(`${file}: ${error.message}`);
                    process.exitCode = 1;
                }
            }
        } finally {
            await browser.close();
        }
    }
    
    main(process.argv.slice(2)).catch(error => {
        console.error(`${error.message}\nCheck Playwright and Chromium, or use Save SVG in the viewer.`);
        process.exitCode = 1;
    });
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
    27:    'linearPeriod',
    170:      case 'linearPeriod': return 'linPer';
    182:      sweep = 'linearPeriod',
    280:        case 'linearPeriod':
    306:        case 'linearPeriod':
    336:        case 'linearPeriod':
    585:      const sweep = CHIRP_SWEEPS.includes(p.chirpSweep) ? p.chirpSweep : 'linearPeriod';
    586:      const sweepSamples = Math.max(2, Math.floor(Number(p.chirpSweepSamples) || 128));
    1239:        chirpSweepSamples: 128,
    1240:        chirpSweep: 'linearPeriod',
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
    /home/dev/.codex/tmp/arg0-linux/codex-arg0KtgsAo/apply_patch
    ls: cannot access '/tmp/*play*': No such file or directory
    ✗ (2) • 1.89s

## Activity

    $ find /tmp /home/dev -path '*/playwright/package.json' 2>/dev/null | head -20; rg -n 'linearPeriod|chirpSweepSamples' notes/indicators/shared/generators.js; cat notes/indicators/shared/skills/indicator-description/templates/step-response.json; head -40 notes/indicators/shared/skills/indicator-description/examples/writing-examples.md; ls ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/tips; head -25 ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/tips/tips.md; go/istudy notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.json /tmp/acp-s01; head -c 480 /tmp/acp-s01-data.json
    /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright/package.json
    27:    'linearPeriod',
    170:      case 'linearPeriod': return 'linPer';
    182:      sweep = 'linearPeriod',
    280:        case 'linearPeriod':
    306:        case 'linearPeriod':
    336:        case 'linearPeriod':
    585:      const sweep = CHIRP_SWEEPS.includes(p.chirpSweep) ? p.chirpSweep : 'linearPeriod';
    586:      const sweepSamples = Math.max(2, Math.floor(Number(p.chirpSweepSamples) || 128));
    1239:        chirpSweepSamples: 128,
    1240:        chirpSweep: 'linearPeriod',
    {
        "description": "SMA: settled step from 100 to 110, first changed sample at index 128",
        "data": { "file": "./step-up.csv", "type": "scalar", "key": "step", "mnemonic": "100 to 110", "delimiter": ";", "hasHeader": false },
        "layout": { "nav": false, "volumeInPricePane": false, "interpolation": "linear", "margin": { "right": 36 } },
        "indicators": [
            { "identifier": "simpleMovingAverage", "params": { "length": 10 }, "outputs": { "0": { "color": "#ffb74d" } } },
            { "identifier": "simpleMovingAverage", "params": { "length": 20 }, "outputs": { "0": { "color": "#81c784" } } },
            { "identifier": "simpleMovingAverage", "params": { "length": 40 }, "outputs": { "0": { "color": "#ce93d8" } } }
        ]
    }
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
    
    ACP.afl
    ACP.cs
    ACP.els
    ACP.upt
    assets
    code
    ninja-trader
    tips.md
    # Traders' Tips: September 2016
    
    - **Article:** Measuring Market Cycles by John Ehlers
    - **Traders' Tips URL:** [Traders' Tips, September 2016](https://www.traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html)
    
    ---
    
    ## TradeStation: September 2016
    
    In 'Measuring Market Cycles' in this issue, author John Ehlers describes a method that he has developed to measure cycles in market data. Ehlers presents an indicator using this technique, which he refers to as an autocorrelation periodogram . He also describes how this technique for determining the dominant market cycle can be used to help select the period used in other more traditional indicators such as the stochastic, the RSI, and the commodity channel index (CCI). Here, we are providing an example strategy using the concepts presented in the article.
    
    To download the EasyLanguage code for the strategy as well as for the autocorrelation periodogram indicator, please visit our TradeStation and EasyLanguage support forum. The code from this article can be found here: https://community.tradestation.com/Discussions/Topic.aspx?Topic_ID=142776 . The ELD filename is 'TASC_SEP2016.ELD.'
    
    For more information about EasyLanguage in general, please see https://www.tradestation.com/EL-FAQ .
    
    A sample chart is shown in Figure 1.
    
    This article is for informational purposes. No type of trading or investment recommendation, advice, or strategy is being made, given, or in any manner provided by TradeStation Securities or its affiliates.
    
    'Doug McCrary TradeStation Securities, Inc. www.TradeStation.com
    
    
    ```easylanguage
    Strategy: AutoLength CCI
    
    wrote /tmp/acp-s01-data.json and /tmp/acp-s01-layout.json
    {
      "description": "Auto Correlation Periodogram",
      "series": {
        "ant": {
          "type": "trade",
          "mnemonic": "ANT@NASDAQ-GS, US03703U1079, 1min",
          "description": "Anthropic, PBC Class A Common Stock, 1 minute closing price, including global session",
          "data": [
            {
              "time": "2026-12-10T08:50:00",
              "price": 120,
              "volume": 36093.270192
            },
            {
              "time": "2026-12-10T08:51:00",
              "price": 120.1,
    
    ✓ • 7.43s

## Activity

    Searched the web for John Ehlers Cycle Analytics for Traders Wiley 2013 chapter 8 autocorrelation periodogram Wiley book ISBN

## Activity

    Opened https://traders.com/files/Ehlers1609.html

## Reasoning

I'm planning my time budget and I need to focus on getting the gradient mapping charts. Should I use the S06 sweep plus S09, or possibly S04 with C for stationary? I'll double-check the exporter too.

## Activity

    $ sed -n '264,350p;582,626p' notes/indicators/shared/generators.js; rg -n 'valueMin|valueMax|zMin|zMax|heatmapPaneHeight|domain\(\[0, 1\]' notes/indicators/shared/indicator-study.html | head -30; node -e 'for(const [key,v] of Object.entries(require("/tmp/acp-s01-data.json").series))console.log(key,Object.keys(v),JSON.stringify(v.data[0]).slice(0,210))'; NODE_PATH=/home/dev/.npm/_npx/e41f203b7505f1fb/node_modules node notes/indicators/shared/skills/indicator-description/scripts/export-svg.cjs notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html; which convert; cat notes/indicators/shared/skills/indicator-description/scripts/generate-synthetic.cjs | head -78
          } else {
            this.instantFrequency = this.nextFrequencyForward();
          }
    
          this.angle += this.instantFrequency;
          if (this.angle > TWO_PI) {
            this.angle -= TWO_PI;
          } else if (this.angle < -TWO_PI) {
            this.angle += TWO_PI;
          }
    
          return this.summand + this.sampleAmplitude * Math.cos(this.angle);
        }
    
        calculateRatio(chirpSweep) {
          switch (chirpSweep) {
            case 'linearPeriod':
              return (this.finalPeriod - this.initialPeriod) / this.sweepSamplesMinusOne;
            case 'linearFrequency':
              return (this.finalFrequency - this.initialFrequency) / this.sweepSamplesMinusOne;
            case 'quadraticPeriod':
              return (this.finalPeriod - this.initialPeriod) / (this.sweepSamplesMinusOne * this.sweepSamplesMinusOne);
            case 'quadraticFrequency':
              return (this.finalFrequency - this.initialFrequency) / (this.sweepSamplesMinusOne * this.sweepSamplesMinusOne);
            case 'logarithmicPeriod':
              return this.finalPeriod / this.initialPeriod;
            case 'logarithmicFrequency':
              return this.finalFrequency / this.initialFrequency;
            default:
              throw new Error(`Unknown chirp sweep ${chirpSweep}`);
          }
        }
    
        nextFrequencyForward() {
          if (this.currentSample === 1) {
            this.instantPeriod = this.initialPeriod;
            this.instantFrequency = this.initialFrequency;
            return this.initialFrequency;
          }
    
          let n;
          switch (this.chirpSweep) {
            case 'linearPeriod':
              this.instantPeriod += this.ratio;
              return TWO_PI / this.instantPeriod;
            case 'linearFrequency':
              return this.instantFrequency + this.ratio;
            case 'quadraticPeriod':
              n = this.currentSample - 1;
              this.instantPeriod = this.initialPeriod + this.ratio * n * n;
              return TWO_PI / this.instantPeriod;
            case 'quadraticFrequency':
              n = this.currentSample - 1;
              return this.initialFrequency + this.ratio * n * n;
            case 'logarithmicPeriod':
              this.instantPeriod = this.initialPeriod * Math.pow(this.ratio, (this.currentSample - 1) / this.sweepSamplesMinusOne);
              return TWO_PI / this.instantPeriod;
            case 'logarithmicFrequency':
              return this.initialFrequency * Math.pow(this.ratio, (this.currentSample - 1) / this.sweepSamplesMinusOne);
          }
          return this.initialFrequency;
        }
    
        nextFrequencyBackward() {
          if (this.currentSample === 1) {
            this.instantPeriod = this.finalPeriod;
            this.instantFrequency = this.finalFrequency;
            return this.finalFrequency;
          }
    
          let n;
          switch (this.chirpSweep) {
            case 'linearPeriod':
              this.instantPeriod -= this.ratio;
              return TWO_PI / this.instantPeriod;
            case 'linearFrequency':
              return this.instantFrequency - this.ratio;
            case 'quadraticPeriod':
              n = this.sweepSamples - this.currentSample + 1;
              this.instantPeriod = this.initialPeriod + this.ratio * n * n;
              return TWO_PI / this.instantPeriod;
            case 'quadraticFrequency':
              n = this.sweepSamples - this.currentSample + 1;
              return this.initialFrequency + this.ratio * n * n;
            case 'logarithmicPeriod':
              this.instantPeriod = this.initialPeriod * Math.pow(this.ratio, (this.sweepSamples - this.currentSample + 1) / this.sweepSamplesMinusOne);
              return TWO_PI / this.instantPeriod;
    
        if (kind === 'chirp') {
          const p = cfg.chirp || {};
          const sweep = CHIRP_SWEEPS.includes(p.chirpSweep) ? p.chirpSweep : 'linearPeriod';
          const sweepSamples = Math.max(2, Math.floor(Number(p.chirpSweepSamples) || 128));
          const initialPeriod = Math.max(2, Number(p.initialPeriod) || 128);
          const finalPeriod = Math.max(2, Number(p.finalPeriod) || 16);
          const phaseInPi = clamp(Number(p.phaseInPi) || 0, -1, 1);
          const amplitude = Math.max(1e-9, Number(p.amplitude) || 100);
          const minimalValue = numOr(p.minimalValue, 10);
          const isBiDirectional = Boolean(p.isBiDirectional);
          const warmUpPeriods = Math.max(0, Number(p.warmUpPeriods) || 0);
          const warmUpCount = warmUpPeriods > 0 ? Math.round(initialPeriod * warmUpPeriods) : 0;
    
          const gen = new ChirpGenerator(
            sweep, sweepSamples, initialPeriod, finalPeriod,
            phaseInPi, amplitude, minimalValue, isBiDirectional, noiseRatio
          );
          moniker = gen.moniker;
          if (warmUpPeriods > 0) {
            moniker = `warmup(${formatCompactNumber(warmUpPeriods)}\u2219${formatCompactNumber(initialPeriod)}) + ${moniker}`;
          }
    
          const warmGen = warmUpCount > 0
            ? new ChirpGenerator(sweep, sweepSamples, initialPeriod, initialPeriod, phaseInPi, amplitude, minimalValue, true, 0)
            : null;
    
          const activeTotal = Math.max(1, sampleCount - offsetSamples);
          const maxActive = repetitionsCount > 0 ? warmUpCount + repetitionsCount * sweepSamples : Infinity;
          const seq = new Float64Array(activeTotal);
          let lastVal = minimalValue + amplitude;
          for (let k = 0; k < activeTotal; k++) {
            if (k < warmUpCount) {
              lastVal = warmGen.nextSample();
            } else if (k < maxActive) {
              lastVal = gen.nextSample();
            }
            seq[k] = lastVal;
          }
    
          const firstVal = seq[0];
          for (let i = 0; i < sampleCount; i++) {
            mids[i] = i < offsetSamples ? firstVal : seq[i - offsetSamples];
          }
          return { mids, moniker };
    2060:            if (minIntensity > d.valueMin) minIntensity = d.valueMin;
    2061:            if (maxIntensity < d.valueMax) maxIntensity = d.valueMax;
    2142:            const img = heatColumn(this.yValue, d, periodMin, periodRes, periodInverted, d.valueMin, d.valueMax,
    ant [ 'type', 'mnemonic', 'description', 'data' ] {"time":"2026-12-10T08:50:00","price":120,"volume":36093.270192}
    acp-3-48-3-enh [ 'type', 'mnemonic', 'description', 'data' ] {"time":"2026-12-10T08:50:00","parameterFirst":3,"parameterLast":48,"parameterResolution":1,"valueMin":5.325880893961992e-9,"valueMax":1,"values":[0.0005077178510838011,0.01360333171581675,0.0001228473773054025
    acp-dc-3-48-3-enh [ 'type', 'mnemonic', 'description', 'data' ] {"time":"2026-12-10T08:50:00","value":12.63903990588746}
    browserType.launch: Target page, context or browser has been closed
    Browser logs:
    
    <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-sXvZre --remote-debugging-pipe --no-startup-window
    <launched> pid=25
    [pid=25][err] [1230/215438.143757:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
    Call log:
      - <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-sXvZre --remote-debugging-pipe --no-startup-window
      - <launched> pid=25
      - [pid=25][err] [1230/215438.143757:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
      - [pid=25] <gracefully close start>
      - [pid=25] <kill>
      - [pid=25] <will force kill>
      - [pid=25] <process did exit: exitCode=null, signal=SIGTRAP>
      - [pid=25] starting temporary directories cleanup
      - [pid=25] finished temporary directories cleanup
      - [pid=25] <gracefully close end>
    
    Check Playwright and Chromium, or use Save SVG in the viewer.
    /usr/bin/convert
    'use strict';
    
    const { readFileSync, writeFileSync, mkdirSync } = require('node:fs');
    const { dirname } = require('node:path');
    const generators = require('../../../generators.js');
    
    function generate(recipe, output) {
        const config = JSON.parse(readFileSync(recipe, 'utf8'));
        if (!generators.GENERATOR_KINDS.includes(config.generatorKind) ||
            !generators.ENTITY_KINDS.includes(config.entityKind) ||
            !Number.isInteger(config.sampleCount) || config.sampleCount < 4) {
            throw new Error('Expected a supported generatorKind, entityKind and integer sampleCount >= 4');
        }
        const dataset = generators.generateDataset(config);
        if (dataset.samples.length !== config.sampleCount || !dataset.samples.every(Number.isFinite)) {
            throw new Error('Unexpected sample count or non-finite synthetic values');
        }
        mkdirSync(dirname(output), { recursive: true });
        writeFileSync(output, generators.formatCsv(dataset));
        console.log(`${output}: ${dataset.name}, ${dataset.moniker}`);
    }
    
    try {
        const args = process.argv.slice(2);
        if (args.length !== 2 || !args[1].endsWith('.csv')) {
            throw new Error('Usage: node generate-synthetic.cjs recipe.json output.csv');
        }
        generate(...args);
    } catch (error) {
        console.error(error.message);
        process.exitCode = 1;
    }
    ✓ • 358ms

## Activity

    $ NODE_PATH=/home/dev/.npm/_npx/e41f203b7505f1fb/node_modules node notes/indicators/shared/skills/indicator-description/scripts/export-svg.cjs notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.svg
    ✓ • 1.03s

## Activity

    $ rg -n 'valueMin|valueMax|zMin|zMax|heatmapPaneHeight|domain\(\[0, 1\]' notes/indicators/shared/indicator-study.html | head -30; node -e 'for(const [key,v] of Object.entries(require("/tmp/acp-s01-data.json").series))console.log(key,Object.keys(v),JSON.stringify(v.data[0]).slice(0,210))'; sed -n '224,268p' notes/indicators/shared/generators.js; cat /tmp/acp-s01-layout.json | tail -75; head -c 240 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.svg; cat notes/indicators/shared/skills/indicator-description/references/indicator-study.md | sed -n '30,36p'; cat ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/toc.md | head -26; rg -n 'Round\(|SqSum|Sqr\(' ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/tips/tips.md | head -16
    2060:            if (minIntensity > d.valueMin) minIntensity = d.valueMin;
    2061:            if (maxIntensity < d.valueMax) maxIntensity = d.valueMax;
    2142:            const img = heatColumn(this.yValue, d, periodMin, periodRes, periodInverted, d.valueMin, d.valueMax,
    ant [ 'type', 'mnemonic', 'description', 'data' ] {"time":"2026-12-10T08:50:00","price":120,"volume":36093.270192}
    acp-3-48-3-enh [ 'type', 'mnemonic', 'description', 'data' ] {"time":"2026-12-10T08:50:00","parameterFirst":3,"parameterLast":48,"parameterResolution":1,"valueMin":5.325880893961992e-9,"valueMax":1,"values":[0.0005077178510838011,0.01360333171581675,0.0001228473773054025
    acp-dc-3-48-3-enh [ 'type', 'mnemonic', 'description', 'data' ] {"time":"2026-12-10T08:50:00","value":12.63903990588746}
          const cFinalPeriod = formatCompactNumber(this.finalPeriod);
          const cChirpSweep = sweepShortName(this.chirpSweep);
          const cChirpSweepSamples = this.sweepSamples.toFixed(0);
          let moniker = `${cAmplitude}\u2219chirp(${cChirpSweep}, ${cChirpSweepSamples}, ${cInitialPeriod} \u279c ${cFinalPeriod}`;
    
          const delta = 0.00005;
          if (Math.abs(this.phaseInPi) > delta) {
            moniker = `${moniker}, ${this.phaseInPi.toFixed(2)}\u2219\u03c0`;
          }
          moniker += this.isBiDirectional ? ', bidir)' : ')';
    
          if (Math.abs(this.sampleMinimum) > delta) {
            moniker = `${formatCompactNumber(this.sampleMinimum)} + ${moniker}`;
          }
          if (this.noiseRatio > delta) {
            moniker = `${moniker} + noise(${this.noiseRatio.toFixed(2)})`;
          }
          this.moniker = moniker;
        }
    
        reset() {
          this.angle = this.phase;
          this.instantFrequency = this.initialFrequency;
          this.instantPeriod = this.initialPeriod;
          this.directionForward = true;
          this.currentSample = 0;
        }
    
        nextSample() {
          this.currentSample++;
          if (this.currentSample > this.sweepSamples) {
            this.currentSample = 1;
            if (this.isBiDirectional) {
              this.directionForward = !this.directionForward;
            }
          }
          if (this.isBiDirectional) {
            this.instantFrequency = this.directionForward
              ? this.nextFrequencyForward()
              : this.nextFrequencyBackward();
          } else {
            this.instantFrequency = this.nextFrequencyForward();
          }
    
          this.angle += this.instantFrequency;
              "#ff5270",
              "#fbe4cf"
            ],
            "invertGradient": false,
            "series": "acp-3-48-3-enh"
          },
          "height": 120,
          "lines": [
            {
              "color": "#FFFFFF",
              "interpolation": "cardinal",
              "series": "acp-dc-3-48-3-enh",
              "width": 0.5
            }
          ],
          "valueFormat": ",.0f",
          "valueMarginPercentageFactor": 0.05
        }
      ],
      "margin": {
        "bottom": 5,
        "left": 0,
        "right": 35,
        "top": 5
      },
      "nav": true,
      "navigationPane": {
        "hasArea": true,
        "hasLine": false,
        "hasTimeAxis": true,
        "height": 30
      },
      "pricePane": {
        "annotations": [
          {
            "timeZone": "local",
            "type": "zone-daily",
            "zones": [
              {
                "color": "rgba(33, 150, 243, 0.07)",
                "from": "09:30",
                "to": "16:00"
              }
            ]
          },
          {
            "timeZone": "local",
            "times": [
              {
                "color": "rgba(33, 150, 243, 0.07)",
                "time": "20:00"
              }
            ],
            "type": "vline-daily",
            "width": 3
          }
        ],
        "height": 300,
        "series": [
          "ant"
        ],
        "valueFormat": ",.2f",
        "valueMarginPercentageFactor": 0.05
      },
      "selection": {
        "from": "2026-12-11 09:15",
        "to": "2026-12-11 16:15"
      },
      "timeAnnotationFormat": "%Y-%m-%d %H:%M",
      "timeTicksFormat": "%Y-%m-%d",
      "volumeInPricePane": true,
      "volumeLogScale": true,
      "width": "100%",
      "widthMin": 600
    }
    <svg preserveAspectRatio="xMinYMin meet" width="1416" height="534" viewBox="0 0 1416 534" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"><style>
          text { fill: #e0e0e0; font-family: Arial, Helvetica, sans-The [working study template](../templates/study.json) compares three SMAs. A study object has `description`, optional `include`, `data`, optional `layout` and `indicators`. `data` and `indicators` are required after inheritance. Each file may include one parent, relative to itself. Nested objects merge, arrays are replaced by the nearer layer. No cycles. A relative CSV path is resolved first from the file supplying `data.file`, then the process working directory. Keep the former unambiguous.
    
    - Default include: `../../../shared/data/ant-settings.json` from an entry's `assets/`. This fixture describes ANT one-minute closing prices and volumes as `trade` records, including global and US sessions. The shared settings emit the last 2048 records with prior warmup, select 09:15–16:15 on 2026-12-11 in local clock time and mark session boundaries. Distinguish the visible selection from the full data window. Don't assume uninterrupted minutes or quote provenance beyond the fixture. Use `%H:%M` ticks for one day, a date plus time across days.
    - `data` accepts `file`, `type`, `delimiter` (usually `;`), `hasHeader`, `key`, `mnemonic`, `description`, `dataTimeZone`, `from`, `to`, `last`, `warmup`. `last` follows the date filters. `warmup: true` feeds earlier rows without emitting them. `layout.selection` only chooses the visible interval. `local` preserves clock labels; specify `UTC`, an offset or an IANA zone deliberately when needed. Never silently reinterpret exchange-local times as UTC instants.
    - CSV rows: `trade` = `time;price[;volume]`; `ohlcv`/`bar` = `time;open;high;low;close[;volume]`; `scalar` = `time;value`; `quote` = `time;askPrice;bidPrice[;askSize;bidSize]` (ask first). Use ordered timestamps, dot decimals, `YYYY-MM-DD` or `YYYY-MM-DD HH:MM:SS` as appropriate. Blank and `#`/`//` comment lines are ignored. For candles use actual OHLCV and an appropriate bar view. Do not inherit ANT selections or session annotations for unrelated data.
    - Each entry needs the factory `identifier`, optional `params` object, optional stable `key`, `pane` (`price`, `own`, `none`), `horizontals` and `outputs`. Use settings names from the factory, not constructor internals. Choose a compatible entity and component. Omit explicit component settings when the default is intended.
    - `outputs` maps zero-based **string** indexes to overrides. Check the metadata order before selecting. `enabled`, `key`, `mnemonic`, `pane`, `group`, `color`, `width`, `dash`, `interpolation`, `renderAs` (`line`/`lineArea` for scalars), `baseline`, `gradient`, `invertGradient` and `horizontals` control presentation. Put like units in the same `group` and different units in separate panes. For heatmap plus period, check the period axis really matches the scalar. Example:
    # Cycle Analytics for Traders: Advanced Technical Trading Concepts
    
    ![Cover](assets/cover.png)
    
    **Author:** John F. Ehlers
    
    **Year:** 2013
    
    ## BibTeX
    
    ```bibtex
    @Book{ehlers2013cycle,
      author    = {Ehlers, John F.},
      title     = {Cycle Analytics for Traders: Advanced Technical Trading Concepts},
      publisher = {Wiley},
      year      = {2013},
      series    = {Wiley Trading},
      isbn      = {9781118728604},
    }
    ```
    
    ## Chapters
    
    1. [Unified Filter Theory](ch1.md)
    2. [SMAs, EMAs, or Other?](ch2.md)
    3. [Smoothing Filters on Steroids](ch3.md)
    45:    SinePart[70]( 0 ),SqSum[70]( 0 ),
    105:    SqSum[Period] = CosinePart[Period]*CosinePart[Period]
    112:    R[Period, 1] = .2*SqSum[Period]*SqSum[Period]
    369:    var SqSum = new Array(70);
    386:        SqSum[i] = 0;
    432:        SqSum[Period] = Math.pow((CosinePart * CosinePart) +
    436:    AMA(SqSum);
    440:function AMA(SqSum){
    442:        R[Period] = R[Period-1] + 0.2 * (SqSum[Period] - R[Period-1]);
    589:                double[] SqSum = new double[70];
    632:                    SqSum[Period] = CosinePart[Period]*CosinePart[Period] + SinePart[Period]*SinePart[Period];
    638:                    R[Period, 0] = 0.2*SqSum[Period]*SqSum[Period] + 0.8*R[Period,1];
    885:    double[] SqSum = new double[49];
    981:            SqSum[Period] = CosinePart[Period]*CosinePart[Period] + SinePart[Period]*SinePart[Period];
    986:         R[Period,0]=(0.2*SqSum[Period]*SqSum[Period])+(0.8*R[Period,1]);
    ✓ • 0ms

## Activity

    $ sed -n '2025,2155p' notes/indicators/shared/indicator-study.html; sed -n '594,620p' notes/indicators/shared/generators.js; sed -n '155,180p' ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/tips/tips.md; rg -n 'timeGranularity|startDate:' notes/indicators/shared/generators.js | tail -10; cat notes/indicators/shared/make-study.sh; which go; cd go && go test ./indicators/johnehlers/autocorrelationperiodogram
        } else if (cfg.axisRight) {
          crosshair = crosshair.yAnnotation(
            primitives.plot.axisannotation().axis(pane.yAxisRight).orient('right')
              .format(d3.format(cf.valueFormat || ',.2f')).translate([timeScale(1), 0]));
        }
        pane.group.append('g').attr('class', 'crosshair').call(crosshair);
      }
    
      // draw method
      pane.draw = function(timePane, pricePane) {
        const datum = pricePane.groupPrice.datum();
        if (!datum || datum.length === 0) return;
        const datumLastIndex = datum.length - 1;
        const timeDomain = timePane.timeScale.zoomable().domain();
        let mn = Math.round(timeDomain[0]);
        let mx = Math.round(timeDomain[1]);
        if (mn < 0) mn = 0;
        if (mx > datumLastIndex) mx = datumLastIndex;
        let mnTime = datum[mn] !== undefined ? +datum[mn].time : 0;
        let mxTime = datum[mx] !== undefined ? +datum[mx].time : 0;
        let minValue = Number.MAX_VALUE;
        let maxValue = -Number.MAX_VALUE;
        let minIntensity = Number.MAX_VALUE;
        let maxIntensity = -Number.MAX_VALUE;
    
        if (this.indicatorHeatmap) {
          const data = this.indicatorHeatmap.data;
          if (data.length > 0) {
            const pF = data[0].parameterFirst;
            const pL = data[0].parameterLast;
            minValue = Math.min(pF, pL);
            maxValue = Math.max(pF, pL);
            for (const d of data) {
              const t = +d.time;
              if (mnTime <= t && t <= mxTime && d.values.length > 0) {
                if (minIntensity > d.valueMin) minIntensity = d.valueMin;
                if (maxIntensity < d.valueMax) maxIntensity = d.valueMax;
              }
            }
            if (maxIntensity === -Number.MAX_VALUE || minIntensity === Number.MAX_VALUE) {
              minIntensity = 0; maxIntensity = 0;
            }
          }
        }
    
        for (const item of this.indicatorBands) {
          for (const d of item.data) {
            const t = +d.time;
            if (mnTime <= t && t <= mxTime) {
              if (minValue > d.lower) minValue = d.lower;
              if (maxValue < d.upper) maxValue = d.upper;
            }
          }
        }
        for (const item of this.indicatorLineAreas) {
          const value = item.value;
          for (const d of item.data) {
            const t = +d.time;
            if (mnTime <= t && t <= mxTime) {
              if (minValue > d.value) minValue = d.value;
              if (maxValue < d.value) maxValue = d.value;
              if (minValue > value) minValue = value;
              if (maxValue < value) maxValue = value;
            }
          }
        }
        for (const item of this.indicatorHorizontals) {
          if (minValue > item.value) minValue = item.value;
          if (maxValue < item.value) maxValue = item.value;
        }
        for (const item of this.indicatorLines) {
          for (const d of item.data) {
            const t = +d.time;
            if (mnTime <= t && t <= mxTime) {
              if (minValue > d.value) minValue = d.value;
              if (maxValue < d.value) maxValue = d.value;
            }
          }
        }
    
        if (minValue === maxValue) {
          const pad = minValue === 0 ? 1 : Math.abs(minValue) * 0.01;
          minValue -= pad; maxValue += pad;
        }
        if (this.indicatorHeatmap) {
          this.yValue.domain([minValue, maxValue]).nice();
        } else {
          const margin = (maxValue - minValue) * (this.yMarginFactorTop - 1);
          minValue -= margin; maxValue += margin;
          this.yValue.domain([minValue, maxValue]).nice();
        }
    
        // Heatmap rendering
        if (this.indicatorHeatmap) {
          this.indicatorHeatmap.path.selectAll('image').remove();
          const data = this.indicatorHeatmap.data;
          if (data.length > 0) {
            const slotWidth = 1 + (data.length > 1 ?
              timePane.timeScale(data[1].time) - timePane.timeScale(data[0].time) :
              pricePane.priceShape.width()(timePane.timeScale));
            const h = this.indicatorHeatmap.height;
            const gradient = this.indicatorHeatmap.gradient;
            const invertGradient = this.indicatorHeatmap.invertGradient;
            const periodFirst = data[0].parameterFirst;
            const periodLast = data[0].parameterLast;
            const periodInverted = periodFirst > periodLast;
            const periodMin = Math.min(periodFirst, periodLast);
            const periodMax = Math.max(periodFirst, periodLast);
            const ref = data.find(d => d.values.length > 0) || data[0];
            const periodRes = ref.parameterResolution !== undefined
              ? ref.parameterResolution
              : (ref.values.length - 1) / (periodMax - periodMin || 1);
            for (const d of data) {
              const t = +d.time;
              if (mnTime <= t && t <= mxTime && d.values.length > 0) {
                const xMid = timePane.timeScale(t);
                const xMin = xMid - slotWidth / 2;
                const img = heatColumn(this.yValue, d, periodMin, periodRes, periodInverted, d.valueMin, d.valueMax,
                  gradient, invertGradient, slotWidth, h);
                this.indicatorHeatmap.path.append('image').attr('x', xMin).attr('width', slotWidth)
                  .attr('y', 0).attr('height', h).attr('preserveAspectRatio', 'none')
                  .attr('xlink:href', img.toDataURL());
              }
            }
          }
        }
    
        this.indicatorBands.forEach(item => item.path.attr('d', item.area));
        this.indicatorLineAreas.forEach(item => item.path.attr('d', item.area));
        this.indicatorHorizontals.forEach(item => {
          const y = item.yScale(item.value);
          const warmUpCount = warmUpPeriods > 0 ? Math.round(initialPeriod * warmUpPeriods) : 0;
    
          const gen = new ChirpGenerator(
            sweep, sweepSamples, initialPeriod, finalPeriod,
            phaseInPi, amplitude, minimalValue, isBiDirectional, noiseRatio
          );
          moniker = gen.moniker;
          if (warmUpPeriods > 0) {
            moniker = `warmup(${formatCompactNumber(warmUpPeriods)}\u2219${formatCompactNumber(initialPeriod)}) + ${moniker}`;
          }
    
          const warmGen = warmUpCount > 0
            ? new ChirpGenerator(sweep, sweepSamples, initialPeriod, initialPeriod, phaseInPi, amplitude, minimalValue, true, 0)
            : null;
    
          const activeTotal = Math.max(1, sampleCount - offsetSamples);
          const maxActive = repetitionsCount > 0 ? warmUpCount + repetitionsCount * sweepSamples : Infinity;
          const seq = new Float64Array(activeTotal);
          let lastVal = minimalValue + amplitude;
          for (let k = 0; k < activeTotal; k++) {
            if (k < warmUpCount) {
              lastVal = warmGen.nextSample();
            } else if (k < maxActive) {
              lastVal = gen.nextSample();
            }
            seq[k] = lastVal;
          }
            Begin
            Spx = Spx + Period*Pwr[Period];
            Sp = Sp + Pwr[Period];
            End;
        End;
    If Sp <> 0 then
        DominantCycle = Spx / Sp;
    If Sp < .25 then
        DominantCycle = DominantCycle[1];
    
    if DominantCycle < 1 then DominantCycle = 1 ;
    
    CCIValue = CCI( Ceiling( DominantCycle ) );
    
    if CCIValue crosses under OverBoughtLevel then
        Buy next bar at Market
    else if CCIValue crosses over OverSoldLevel then
        SellShort next bar at Market ;
    
    Print( Bardatetime.ToString(), " | ", Ceiling( DominantCycle ) ) ;
    
    ```
    
    ![FIGURE 1: TRADESTATION. The autocorrelation periodogram indicator and AutoLength CCI strategy are applied to a daily chart of the S&P 500 index.](assets/TT-Tradestation.gif)
    **FIGURE 1: TRADESTATION. The autocorrelation periodogram indicator and AutoLength CCI strategy are applied to a daily chart of the S&P 500 index.**
    
    1034:    const granularity = TIME_GRANULARITIES.includes(tp.timeGranularity) ? tp.timeGranularity : 'day1';
    1213:        startDate: '2025-01-02',
    1214:        timeGranularity: 'day1',
    1359:    const name = `${generatorDisplayLabel(generatorKind)} (${entityKind}, ${samples.length} samples, ${cfg.time.timeGranularity})`;
    1371:      isIntraday: isIntradayGranularity(cfg.time.timeGranularity),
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
    /usr/local/bin/go
    ok      zpano/indicators/johnehlers/autocorrelationperiodogram    0.229s
    ✓ • 3.33s

## Activity

    $ rg -A51 'function heatColumn' notes/indicators/shared/indicator-study.html; ls -lh notes/indicators/john-ehlers/auto-correlation-periodogram/assets; cat notes/indicators/shared/skills/indicator-description/references/indicator-study.md | sed -n '37,49p'; sed -n '46,64p' ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/content.md; rg -n 'TIME_GRANULARITIES' notes/indicators/shared/generators.js | head; git ls-files notes/indicators/john-ehlers/auto-correlation-periodogram/
    function heatColumn(yValue, heatmap, periodMin, periodRes, periodInverted, min, max, color, invertColor, width, height) {
      const canvas = document.createElement('canvas');
      canvas.width = width; canvas.height = height;
      canvas.style.width = width + 'px'; canvas.style.height = height + 'px';
      canvas.style.imageRendering = 'pixelated';
      const context = canvas.getContext('2d');
      if (!context) return canvas;
      const heat = heatmap.values;
      if (min !== 0 || max !== 1) {
        const delta = max - min || 1;
        for (let i = 0; i < height; ++i) {
          const index = Math.round((yValue.invert(i) - periodMin) * periodRes);
          if (index < 0 || index >= heat.length) continue;
          if (isNaN(heat[index])) continue;
          const value = (heat[index] - min) / delta;
          context.fillStyle = color(invertColor ? 1 - value : value);
          context.fillRect(0, periodInverted ? height - i : i, width, 1);
        }
      } else {
        for (let i = 0; i < height; ++i) {
          const index = Math.round((yValue.invert(i) - periodMin) * periodRes);
          if (index < 0 || index >= heat.length) continue;
          if (isNaN(heat[index])) continue;
          const value = heat[index];
          context.fillStyle = color(invertColor ? 1 - value : value);
          context.fillRect(0, periodInverted ? height - i : i, width, 1);
        }
      }
      return canvas;
    }
    
    function createNavPane(cfg, lh, lv, svg) {
      const width = lh.content.width;
      const height = lv.navigationPane.height;
      const kind = cfg._primaryKind || LINEAR_BAR;
      const pane = {
        group: null, priceScale: null, timeScale: null, brush: null,
        area: null, line: null, timeAxis: null,
        lineSelection: null, timeAxisSelection: null, areaSelection: null, paneSelection: null
      };
      if (cfg.navigationPane !== undefined) {
        const nav = cfg.navigationPane;
        const heightWithoutTimeAxis = nav.hasTimeAxis ? height - timeAxisHeight : height;
        pane.timeScale = primitives.scale.financetime().range([0, width]);
        pane.priceScale = d3.scaleLinear().range([heightWithoutTimeAxis, 0]);
        pane.brush = d3.brushX().extent([[0, 0], [width, heightWithoutTimeAxis]]);
        if (nav.hasArea) pane.area = getLinearNavArea(kind).xScale(pane.timeScale).yScale(pane.priceScale);
        if (nav.hasLine) pane.line = getLinearNavLine(kind).xScale(pane.timeScale).yScale(pane.priceScale);
        if (nav.hasTimeAxis) {
          pane.timeAxis = d3.axisBottom(pane.timeScale).tickSizeOuter(0);
          if (nav.timeTicksFormat !== undefined) pane.timeAxis.tickFormat(d3.timeFormat(nav.timeTicksFormat));
          if (nav.timeTicks !== undefined) pane.timeAxis.ticks(nav.timeTicks);
    total 3.7M
    -rwxr-xr-x 1 dev dev  137 Dec 30 19:50 run.sh
    -rw-r--r-- 1 dev dev 3.0M Dec 30 19:50 s01.html
    -rw-r--r-- 1 dev dev  634 Dec 30 19:50 s01.json
    -rw-r--r-- 1 dev dev 764K Dec 30 21:55 s01.svg
    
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
    **Figure 2: Enhancing the spectral chart.** Using MESA with the same conditions (48 bars of data), each spectral line is shown with higher resolution than in Figure 1 because the width of the yellow area is much thinner. There is an approximate 20-bar (monthly) cycle period present most of the time.
    
    ## Indicator Tuning
    
    Just knowing the cycle period in market data is not very helpful by itself. On the other hand, most indicators are sensitive to the length of data used in their calculation. Therefore, the value of knowing the dominant cycle period is the ability to adapt the data length of an indicator to the measurement of the cycle.
    
    A stochastic indicator basically plots the current price relative to the lowest price over the computation period. In the case of a pure sine wave, the maximum response extends from the cycle valley to the cycle peak, a period of a half cycle. If too short a time is used, the indicator saturates and is stuck at the top extreme or the bottom extreme over an extended time. If too long a time is used, the stochastic is sluggish and does not respond well to shorter-term movements. Therefore, if the dominant cycle period is known, the best data length to use in calculating a stochastic is half the dominant cycle period.
    
    An RSI is computed by basically taking the difference of the sum of increasing price deltas less the sum of decreasing price deltas over the length of the data sample. In the case of a pure sinewave, all of the price deltas from the valley of the waveform to its peak are increasing and there are no decreasing price deltas. Similarly, in the next half alternation, there are no increasing price deltas and all the price deltas are decreasing. Therefore, the best data length to use in the computation of the RSI is half the measured dominant cycle.
    
    If you use a data length that is too long, the RSI just averages the price deltas up and price deltas down, and is basically nonresponsive near the middle of the chart.
    
    The commodity channel index (CCI) measures the variation of the prices from the mean over the period of the cycle. Clearly, the full length of the measured dominant cycle period is the correct length to be used in this indicator.
    
    While synthesizing output waveforms from the multiple major measured cycles is theoretically possible, I do not find the process to be practical. There are a triple infinity of parameters describing cycles (period, phase, and amplitude). Of them, only the period is known with reasonable accuracy through spectral analysis, and adjusting the other two parameters for several different cycle periods is, at best, impractical. However, it is relatively simple to recover the phase of the dominant cycle by correlation after its period has been measured. Just knowing the period of the dominant cycle is often "good enough" for trading purposes.
    
    ## Tips On Using Indicators
    
    Traders don't necessarily have to know or measure the dominant cycle period to improve the usefulness of their indicators. As Yogi Berra famously said, "You can see a lot just by looking." Here are a few useful rules of thumb to know when your indicators are working properly.
    39:  const TIME_GRANULARITIES = [
    1034:    const granularity = TIME_GRANULARITIES.includes(tp.timeGranularity) ? tp.timeGranularity : 'day1';
    1495:    TIME_GRANULARITIES,
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/run.sh
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.json
    ✓ • 0ms

## Assistant

The viewer rescales each column. I’ll measure power from the raw output, not chart brightness.

## Activity

    $ sed -n '39,48p' notes/indicators/shared/generators.js; node notes/indicators/shared/make-study.cjs /tmp/acp-s01-data.json /tmp/acp-s01-layout.json /tmp/acp-s01.html; cmp /tmp/acp-s01.html notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html; sed -n '113,150p' ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/content.md; ls -l /tmp/AGENTS.md; git check-ignore -v notes/indicators/john-ehlers/auto-correlation-periodogram/assets/{s02.svg,tone-24.csv}
      const TIME_GRANULARITIES = [
        'day1',
        'week1',
        'month1',
        'hour4',
        'hour1',
        'minute30',
        'minute15',
        'minute5',
        'minute1',
      Sy(0),
      Sxx(0),
      Syy(0),
      Sxy(0),
      Period(0),
      Sp(0),
      Spx(0),
      MaxPwr(0),
      PeakPwr(0),
      DominantCycle(0),
      Color1(0),
      Color2(0),
      Color3(0);
    
    Arrays:
      Corr[70](0),
      CosinePart[70](0),
      SinePart[70](0),
      SqSum[70](0),
      R[70, 2](0),
      Pwr[70](0);
    
    // Highpass Filter and SuperSmoother Filter together form a Roofing Filter
    
    // Highpass Filter
    alpha1 = (1 - Sine(360 / 48)) / Cosine(360 / 48);
    HP = .5*(1 + alpha1)*(Close - Close[1]) + alpha1*HP[1];
    
    // Smooth with a SuperSmoother Filter
    a1 = expvalue(-1.414*3.14159 / 8);
    b1 = 2*a1*Cosine(1.414*180 / 8);
    c2 = b1;
    c3 = -a1*a1;
    c1 = 1 - c2 - c3;
    Filt = c1*(HP + HP[1]) / 2 + c2*Filt[1] + c3*Filt[2];
    
    // Pearson correlation for each value of lag
    For Lag = 0 to 48 Begin
    ls: cannot access '/tmp/AGENTS.md': No such file or directory
    ✗ (1) • 0ms

## Activity

    $ cd notes/indicators/john-ehlers/auto-correlation-periodogram/assets && apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: run.sh
        @@
        -DOWN=../../../shared
        -UP=../john-ehlers/auto-correlation-periodogram/assets
        +set -euo pipefail
        +assets=$(cd "$(dirname "$0")" && pwd)
        +shared=$(cd "${INDICATOR_SHARED:-$assets/../../../shared}" && pwd)
        +scripts="$shared/skills/indicator-description/scripts"
        
        -cd $DOWN
        -./make-study.sh $UP s01
        -cd $UP
        +for recipe in step-up tone-24 linear-period-sweep two-tones; do
        +    node "$scripts/generate-synthetic.cjs" "$assets/$recipe.json" "$assets/$recipe.csv"
        +done
        +
        +charts=()
        +for settings in "$assets"/s[0-9][0-9].json; do
        +    name=$(basename "$settings" .json)
        +    "$shared/make-study.sh" "$assets" "$name"
        +    charts+=("$assets/$name.html")
        +done
        +
        +if [[ ${1:-} == --svg ]]; then
        +    node "$scripts/export-svg.cjs" "${charts[@]}"
        +fi
        *** Add File: step-up.json
        +{
        +    "entityKind": "scalar", "generatorKind": "step", "sampleCount": 1024,
        +    "time": { "startDate": "2025-01-02", "timeGranularity": "minute1" },
        +    "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        +    "step": { "value1": 100, "length1": 512, "value2": 110, "length2": 512 }
        +}
        *** Add File: tone-24.json
        +{
        +    "entityKind": "scalar", "generatorKind": "sinusoid", "sampleCount": 1024,
        +    "time": { "startDate": "2025-01-02", "timeGranularity": "minute1" },
        +    "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        +    "sinusoid": { "minimalValue": 98, "amplitude": 2, "period": 24, "phaseInPi": 0 }
        +}
        *** Add File: linear-period-sweep.json
        +{
        +    "entityKind": "scalar", "generatorKind": "chirp", "sampleCount": 1120,
        +    "time": { "startDate": "2025-01-02", "timeGranularity": "minute1" },
        +    "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        +    "chirp": {
        +        "minimalValue": 95, "amplitude": 5, "initialPeriod": 8, "finalPeriod": 40,
        +        "chirpSweepSamples": 1024, "chirpSweep": "linearPeriod", "isBiDirectional": false,
        +        "warmUpPeriods": 12, "phaseInPi": 0
        +    }
        +}
        *** Add File: two-tones.json
        +{
        +    "entityKind": "scalar", "generatorKind": "multiSinusoid", "sampleCount": 2048,
        +    "time": { "startDate": "2025-01-02", "timeGranularity": "minute1" },
        +    "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        +    "multiSinusoid": {
        +        "minimalValue": 96,
        +        "components": [
        +            { "amplitude": 2, "period": 16, "phaseInPi": 0 },
        +            { "amplitude": 2, "period": 29, "phaseInPi": 0 }
        +        ]
        +    }
        +}
        *** End Patch
        PATCH
        node <<'JS' | apply_patch
        const cases = [
            ['s02','ANT: short and long Pearson windows',null,['A','B']],
            ['s03','Single step at index 512','step-up',['A','B']],
            ['s04','Period 24: averaging and enhancement','tone-24',['A','B','C']],
            ['s05','Period 8 to 40: averaging','linear-period-sweep',['A','B']],
            ['s06','Period 8 to 40: enhancement','linear-period-sweep',['A','C']],
            ['s07','ANT: article and corrected book, matched bounds',null,['Article','Book']],
            ['s08','Equal amplitudes at periods 16 and 29','two-tones',['A','C']]
        ];
        console.log('*** Begin Patch');
        for(const [name,description,recipe,casesToPlot] of cases){
            const data = recipe ? {data:{file:`./${recipe}.csv`,type:'scalar',key:'signal',mnemonic:description,delimiter:';',hasHeader:false}}:{include:'../../../shared/data/ant-settings.json'};
            const layout = {pricePaneHeight:recipe?145:220,heatmapPaneHeight:185,timeTicksFormat:name==='s08'?'%d %H:%M':'%H:%M',interpolation:'linear',...(recipe?{nav:false,volumeInPricePane:false,margin:{right:38}}:{})};
            const indicators=casesToPlot.map(label=>{
                const params={source:label==='Book'?'book':'article',minPeriod:name==='s07'?10:8,maxPeriod:48,averagingLength:label==='B'?6:3,enhanceResolution:label==='C'};
                const outputs={'0':{group:label,gradient:['#100b21','#543387','#db4771','#ffc857'],invertGradient:false},'1':{group:label,color:'#ffffff',width:1.5,interpolation:'linear'}};
                return {identifier:'autoCorrelationPeriodogram',params,outputs};
            });
            const text=JSON.stringify({description,...data,layout,indicators},null,4).replace(/"gradient": \[[^\]]+\]/g,match=>match.replace(/\s+/g,' ').replace('[ ','[').replace(' ]',']'));
            console.log(`*** Add File: ${name}.json\n+${text.replaceAll('\n','\n+')}`);
        }
        console.log('*** End Patch');
        JS
        bash run.sh && for settings in s0?.json; do ../../../../../go/istudy "$settings" "/tmp/acp-${settings%.json}"; done; head -2 tone-24.csv; head -2 two-tones.csv; ls -lh s0*.html
    Success. Updated the following files:
    A step-up.json
    A tone-24.json
    A linear-period-sweep.json
    A two-tones.json
    M run.sh
    Success. Updated the following files:
    A s02.json
    A s03.json
    A s04.json
    A s05.json
    A s06.json
    A s07.json
    A s08.json
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/step-up.csv: Step (scalar, 1024 samples, minute1), step(100[512] ➜ 110[512])
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/tone-24.csv: Single sinusoid (scalar, 1024 samples, minute1), 98 + 2∙cos(2πt/24)
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/linear-period-sweep.csv: Chirp (scalar, 1120 samples, minute1), warmup(12∙8) + 95 + 5∙chirp(linPer, 1024, 8 ➜ 40)
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/two-tones.csv: Multiple sinusoids (scalar, 2048 samples, minute1), 96 + 2∙cos(2πt/16) + 2∙cos(2πt/29)
    wrote /tmp/tmp.XJA7hgmKto/chart-data.json and /tmp/tmp.XJA7hgmKto/chart-layout.json
    wrote /tmp/tmp.gc9Wza64xE/chart-data.json and /tmp/tmp.gc9Wza64xE/chart-layout.json
    wrote /tmp/tmp.4KxUAbVN4i/chart-data.json and /tmp/tmp.4KxUAbVN4i/chart-layout.json
    wrote /tmp/tmp.R0mG2SbxR6/chart-data.json and /tmp/tmp.R0mG2SbxR6/chart-layout.json
    wrote /tmp/tmp.aC53bAssEo/chart-data.json and /tmp/tmp.aC53bAssEo/chart-layout.json
    wrote /tmp/tmp.otvlE2Ratg/chart-data.json and /tmp/tmp.otvlE2Ratg/chart-layout.json
    wrote /tmp/tmp.FYKMyIZWHb/chart-data.json and /tmp/tmp.FYKMyIZWHb/chart-layout.json
    wrote /tmp/tmp.oDIaAtIRQ4/chart-data.json and /tmp/tmp.oDIaAtIRQ4/chart-layout.json
    wrote /tmp/acp-s01-data.json and /tmp/acp-s01-layout.json
    wrote /tmp/acp-s02-data.json and /tmp/acp-s02-layout.json
    wrote /tmp/acp-s03-data.json and /tmp/acp-s03-layout.json
    wrote /tmp/acp-s04-data.json and /tmp/acp-s04-layout.json
    wrote /tmp/acp-s05-data.json and /tmp/acp-s05-layout.json
    wrote /tmp/acp-s06-data.json and /tmp/acp-s06-layout.json
    wrote /tmp/acp-s07-data.json and /tmp/acp-s07-layout.json
    wrote /tmp/acp-s08-data.json and /tmp/acp-s08-layout.json
    # Single sinusoid (scalar, 1024 samples, minute1)
    # 98 + 2∙cos(2πt/24)
    # Multiple sinusoids (scalar, 2048 samples, minute1)
    # 96 + 2∙cos(2πt/16) + 2∙cos(2πt/29)
    -rw-r--r-- 1 dev dev 3.0M Dec 30 21:56 s01.html
    -rw-r--r-- 1 dev dev 4.6M Dec 30 21:56 s02.html
    -rw-r--r-- 1 dev dev 2.5M Dec 30 21:56 s03.html
    -rw-r--r-- 1 dev dev 3.5M Dec 30 21:56 s04.html
    -rw-r--r-- 1 dev dev 2.8M Dec 30 21:56 s05.html
    -rw-r--r-- 1 dev dev 2.8M Dec 30 21:56 s06.html
    -rw-r--r-- 1 dev dev 4.5M Dec 30 21:56 s07.html
    -rw-r--r-- 1 dev dev 4.7M Dec 30 21:56 s08.html
    ✓ • 2.65s

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html

## Activity

    Searched the web for site:traders.com "Measuring Market Cycles" Ehlers September 2016 TradeStation

## Activity

    Opened https://store.traders.com/ch9s2012.html

## Activity

    $ node -e 'for(let index=1;index<9;index++){const series=require(`/tmp/acp-s0${index}-data.json`).series;console.log(index,Object.keys(series));if(index===3)console.log(Object.values(series).map(record=>record.data[0]))}'; head -7 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/tone-24.csv; head -7 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/linear-period-sweep.csv; tail -1 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/two-tones.csv; cat /tmp/acp-s04-layout.json | head -85; git status --short | head -26; ls /tmp/opencode/node_modules | rg 'katex|marked|markdown'
    1 [ 'ant', 'acp-3-48-3-enh', 'acp-dc-3-48-3-enh' ]
    2 [ 'ant', 'acp-8-48-3', 'acp-dc-8-48-3', 'acp-8-48-6', 'acp-dc-8-48-6' ]
    3 [
      'signal',
      'acp-8-48-3',
      'acp-dc-8-48-3',
      'acp-8-48-6',
      'acp-dc-8-48-6'
    ]
    [
      { time: '2025-01-02T09:00:00', value: 100 },
      {
        time: '2025-01-02T09:00:00',
        parameterFirst: 8,
        parameterLast: 48,
        parameterResolution: 1,
        valueMin: null,
        valueMax: null,
        values: []
      },
      { time: '2025-01-02T09:00:00', value: null },
      {
        time: '2025-01-02T09:00:00',
        parameterFirst: 8,
        parameterLast: 48,
        parameterResolution: 1,
        valueMin: null,
        valueMax: null,
        values: []
      },
      { time: '2025-01-02T09:00:00', value: null }
    ]
    4 [
      'signal',
      'acp-8-48-3',
      'acp-dc-8-48-3',
      'acp-8-48-6',
      'acp-dc-8-48-6',
      'acp-8-48-3-enh',
      'acp-dc-8-48-3-enh'
    ]
    5 [
      'signal',
      'acp-8-48-3',
      'acp-dc-8-48-3',
      'acp-8-48-6',
      'acp-dc-8-48-6'
    ]
    6 [
      'signal',
      'acp-8-48-3',
      'acp-dc-8-48-3',
      'acp-8-48-3-enh',
      'acp-dc-8-48-3-enh'
    ]
    7 [
      'ant',
      'acp-10-48-3',
      'acp-dc-10-48-3',
      'acp-10-48-3-book',
      'acp-dc-10-48-3-book'
    ]
    8 [
      'signal',
      'acp-8-48-3',
      'acp-dc-8-48-3',
      'acp-8-48-3-enh',
      'acp-dc-8-48-3-enh'
    ]
    # Single sinusoid (scalar, 1024 samples, minute1)
    # 98 + 2∙cos(2πt/24)
    # time;value
    2025-01-02 09:00:00;102
    2025-01-02 09:01:00;101.93185165257813
    2025-01-02 09:02:00;101.73205080756888
    2025-01-02 09:03:00;101.41421356237309
    # Chirp (scalar, 1120 samples, minute1)
    # warmup(12∙8) + 95 + 5∙chirp(linPer, 1024, 8 ➜ 40)
    # time;value
    2025-01-02 09:00:00;103.53553390593274
    2025-01-02 09:01:00;100
    2025-01-02 09:02:00;96.46446609406726
    2025-01-02 09:03:00;95
    2025-01-07 16:07:00;100.1340447126873
    {
      "axisLeft": true,
      "axisRight": false,
      "crosshair": true,
      "description": "Period 24: averaging and enhancement",
      "indicatorPanes": [
        {
          "heatmap": {
            "gradient": [
              "#100b21",
              "#543387",
              "#db4771",
              "#ffc857"
            ],
            "invertGradient": false,
            "series": "acp-8-48-3"
          },
          "height": 185,
          "lines": [
            {
              "color": "#ffffff",
              "interpolation": "linear",
              "series": "acp-dc-8-48-3",
              "width": 1.5
            }
          ],
          "valueFormat": ",.0f",
          "valueMarginPercentageFactor": 0.05
        },
        {
          "heatmap": {
            "gradient": [
              "#100b21",
              "#543387",
              "#db4771",
              "#ffc857"
            ],
            "invertGradient": false,
            "series": "acp-8-48-6"
          },
          "height": 185,
          "lines": [
            {
              "color": "#ffffff",
              "interpolation": "linear",
              "series": "acp-dc-8-48-6",
              "width": 1.5
            }
          ],
          "valueFormat": ",.0f",
          "valueMarginPercentageFactor": 0.05
        },
        {
          "heatmap": {
            "gradient": [
              "#100b21",
              "#543387",
              "#db4771",
              "#ffc857"
            ],
            "invertGradient": false,
            "series": "acp-8-48-3-enh"
          },
          "height": 185,
          "lines": [
            {
              "color": "#ffffff",
              "interpolation": "linear",
              "series": "acp-dc-8-48-3-enh",
              "width": 1.5
            }
          ],
          "valueFormat": ",.0f",
          "valueMarginPercentageFactor": 0.05
        }
      ],
      "margin": {
        "bottom": 5,
        "left": 0,
        "right": 38,
        "top": 5
      },
      "nav": false,
      "pricePane": {
        "height": 145,
     D codex-session-01a2c85f-6fe7-7143-b40a-2eebcd822eb6.md
     D codex-session-01a2c897-3005-7b62-8a3c-69f6dd893e23.md
     M notes/indicators/john-ehlers/auto-correlation-periodogram/assets/run.sh
    ?? external/essays/
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/linear-period-sweep.csv
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/linear-period-sweep.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.svg
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s02.html
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s02.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s03.html
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s03.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s04.html
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s04.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s05.html
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s05.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s06.html
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s06.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s07.html
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s07.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s08.html
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s08.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/step-up.csv
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/step-up.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/tone-24.csv
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/tone-24.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/two-tones.csv
    katex
    ✓ • 111ms

## Activity

    $ sed -n '1030,1082p;1208,1225p' notes/indicators/shared/generators.js; rg 'timeTicksFormat' notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s0*.json; sed -n '1,42p' notes/indicators/shared/skills/indicator-description/references/step-response.md; ls -l /tmp/*acp*layout*
      }
    
      function generateTimestamps(sampleCount, timeParams) {
        const tp = timeParams || {};
        const granularity = TIME_GRANULARITIES.includes(tp.timeGranularity) ? tp.timeGranularity : 'day1';
        const calendar = BUSINESS_DAY_CALENDARS.includes(tp.businessDayCalendar) ? tp.businessDayCalendar : 'weekendsOnly';
        const baseDate = snapToBusinessDayUtc(parseStartDateUtc(tp.startDate), calendar);
    
        const times = new Array(sampleCount);
    
        if (!isIntradayGranularity(granularity)) {
          let cur = baseDate;
          for (let i = 0; i < sampleCount; i++) {
            times[i] = new Date(cur.getTime());
            if (granularity === 'day1') {
              cur = nextBusinessDayUtc(cur, calendar);
            } else if (granularity === 'week1') {
              const nextWeek = new Date(Date.UTC(cur.getUTCFullYear(), cur.getUTCMonth(), cur.getUTCDate() + 7));
              cur = snapToBusinessDayUtc(nextWeek, calendar);
            } else if (granularity === 'month1') {
              const nextMonth = new Date(Date.UTC(cur.getUTCFullYear(), cur.getUTCMonth() + 1, cur.getUTCDate()));
              cur = snapToBusinessDayUtc(nextMonth, calendar);
            }
          }
          return times;
        }
    
        const stepSec = intradayStepSeconds(granularity);
        let sessionStart = parseSessionTimeSeconds(tp.sessionStartTime, 9 * 3600);
        let sessionEnd = parseSessionTimeSeconds(tp.sessionEndTime, 18 * 3600);
        if (sessionEnd <= sessionStart) {
          sessionStart = 0;
          sessionEnd = 86400;
        }
        // Ensure at least one step fits inside a session.
        if (sessionEnd - sessionStart <= 0) {
          sessionEnd = sessionStart + stepSec;
        }
    
        let day = baseDate;
        let secOfDay = sessionStart;
        for (let i = 0; i < sampleCount; i++) {
          times[i] = new Date(day.getTime() + secOfDay * 1000);
          secOfDay += stepSec;
          if (secOfDay >= sessionEnd || secOfDay >= 86400) {
            day = nextBusinessDayUtc(day, calendar);
            secOfDay = sessionStart;
          }
        }
        return times;
      }
    
      /* -------------------------------------------------------------------------
            repetitionsCount: 0,
            noiseAmplitudeFraction: 0,
            noiseSeed: 12345678,
          },
          time: {
            startDate: '2025-01-02',
            timeGranularity: 'day1',
            businessDayCalendar: 'weekendsOnly',
            sessionStartTime: '09:00:00',
            sessionEndTime: '18:00:00',
          },
          ohlcv: {
            mode: 'midFraction',
            candlestickShadowFraction: 0.03,
            candlestickBodyFraction: 0.01,
            volume: 100,
          },
          quote: {
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s08.json:        "timeTicksFormat": "%d %H:%M",
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s06.json:        "timeTicksFormat": "%H:%M",
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s05.json:        "timeTicksFormat": "%H:%M",
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s07.json:        "timeTicksFormat": "%H:%M",
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s04.json:        "timeTicksFormat": "%H:%M",
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s03.json:        "timeTicksFormat": "%H:%M",
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s02.json:        "timeTicksFormat": "%H:%M",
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
    -rw-r--r-- 1 dev dev 1812 Dec 30 21:56 /tmp/acp-s01-layout.json
    -rw-r--r-- 1 dev dev 2208 Dec 30 21:56 /tmp/acp-s02-layout.json
    -rw-r--r-- 1 dev dev 1488 Dec 30 21:56 /tmp/acp-s03-layout.json
    -rw-r--r-- 1 dev dev 1994 Dec 30 21:56 /tmp/acp-s04-layout.json
    -rw-r--r-- 1 dev dev 1489 Dec 30 21:56 /tmp/acp-s05-layout.json
    -rw-r--r-- 1 dev dev 1499 Dec 30 21:56 /tmp/acp-s06-layout.json
    -rw-r--r-- 1 dev dev 2234 Dec 30 21:56 /tmp/acp-s07-layout.json
    -rw-r--r-- 1 dev dev 1512 Dec 30 21:56 /tmp/acp-s08-layout.json
    ✓ • 0ms

## Activity

    $ cd notes/indicators/john-ehlers/auto-correlation-periodogram/assets && for recipe in step-up tone-24 linear-period-sweep two-tones; do apply_patch <<PATCH
        *** Begin Patch
        *** Update File: $recipe.json
        @@
        -    "time": { "startDate": "2025-01-02", "timeGranularity": "minute1" },
        +    "time": { "startDate": "2025-01-02", "timeGranularity": "minute1", "sessionStartTime": "00:00:00", "sessionEndTime": "00:00:00" },
        *** End Patch
        PATCH
        done
        apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: s08.json
        @@
        -        "timeTicksFormat": "%d %H:%M",
        +        "timeTicksFormat": "%H:%M",
        +        "selection": { "from": "2025-01-03 02:24", "to": "2025-01-03 10:07" },
        @@
        -        "nav": false,
        +        "nav": true,
        *** End Patch
        PATCH
        bash run.sh && for settings in s0?.json; do ../../../../../go/istudy "$settings" "/tmp/acp-${settings%.json}"; done; tail -1 two-tones.csv; sed -n '516p' step-up.csv
    Success. Updated the following files:
    M step-up.json
    Success. Updated the following files:
    M tone-24.json
    Success. Updated the following files:
    M linear-period-sweep.json
    Success. Updated the following files:
    M two-tones.json
    Success. Updated the following files:
    M s08.json
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/step-up.csv: Step (scalar, 1024 samples, minute1), step(100[512] ➜ 110[512])
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/tone-24.csv: Single sinusoid (scalar, 1024 samples, minute1), 98 + 2∙cos(2πt/24)
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/linear-period-sweep.csv: Chirp (scalar, 1120 samples, minute1), warmup(12∙8) + 95 + 5∙chirp(linPer, 1024, 8 ➜ 40)
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/two-tones.csv: Multiple sinusoids (scalar, 2048 samples, minute1), 96 + 2∙cos(2πt/16) + 2∙cos(2πt/29)
    wrote /tmp/tmp.iVRxxgYMJE/chart-data.json and /tmp/tmp.iVRxxgYMJE/chart-layout.json
    wrote /tmp/tmp.781TEmKOnt/chart-data.json and /tmp/tmp.781TEmKOnt/chart-layout.json
    wrote /tmp/tmp.XH0Oc6LEWB/chart-data.json and /tmp/tmp.XH0Oc6LEWB/chart-layout.json
    wrote /tmp/tmp.4WHOdo9cPd/chart-data.json and /tmp/tmp.4WHOdo9cPd/chart-layout.json
    wrote /tmp/tmp.NMXZLk3E8z/chart-data.json and /tmp/tmp.NMXZLk3E8z/chart-layout.json
    wrote /tmp/tmp.9dQk8vMZb4/chart-data.json and /tmp/tmp.9dQk8vMZb4/chart-layout.json
    wrote /tmp/tmp.PY4RApobLf/chart-data.json and /tmp/tmp.PY4RApobLf/chart-layout.json
    wrote /tmp/tmp.Ap749b7NaM/chart-data.json and /tmp/tmp.Ap749b7NaM/chart-layout.json
    wrote /tmp/acp-s01-data.json and /tmp/acp-s01-layout.json
    wrote /tmp/acp-s02-data.json and /tmp/acp-s02-layout.json
    wrote /tmp/acp-s03-data.json and /tmp/acp-s03-layout.json
    wrote /tmp/acp-s04-data.json and /tmp/acp-s04-layout.json
    wrote /tmp/acp-s05-data.json and /tmp/acp-s05-layout.json
    wrote /tmp/acp-s06-data.json and /tmp/acp-s06-layout.json
    wrote /tmp/acp-s07-data.json and /tmp/acp-s07-layout.json
    wrote /tmp/acp-s08-data.json and /tmp/acp-s08-layout.json
    2025-01-03 10:07:00;100.1340447126873
    2025-01-02 08:32:00;110
    ✓ • 2.61s

## Activity

    $ cd notes/indicators/john-ehlers/auto-correlation-periodogram && NODE_PATH=/home/dev/.npm/_npx/e41f203b7505f1fb/node_modules bash assets/run.sh --svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/step-up.csv: Step (scalar, 1024 samples, minute1), step(100[512] ➜ 110[512])
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/tone-24.csv: Single sinusoid (scalar, 1024 samples, minute1), 98 + 2∙cos(2πt/24)
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/linear-period-sweep.csv: Chirp (scalar, 1120 samples, minute1), warmup(12∙8) + 95 + 5∙chirp(linPer, 1024, 8 ➜ 40)
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/two-tones.csv: Multiple sinusoids (scalar, 2048 samples, minute1), 96 + 2∙cos(2πt/16) + 2∙cos(2πt/29)
    wrote /tmp/tmp.EK57UcwmlJ/chart-data.json and /tmp/tmp.EK57UcwmlJ/chart-layout.json
    wrote /tmp/tmp.AmB9bGhyl9/chart-data.json and /tmp/tmp.AmB9bGhyl9/chart-layout.json
    wrote /tmp/tmp.DjHbwVHsLV/chart-data.json and /tmp/tmp.DjHbwVHsLV/chart-layout.json
    wrote /tmp/tmp.BDoeIgFqkB/chart-data.json and /tmp/tmp.BDoeIgFqkB/chart-layout.json
    wrote /tmp/tmp.ND9IIU0gi2/chart-data.json and /tmp/tmp.ND9IIU0gi2/chart-layout.json
    wrote /tmp/tmp.QxhXlyt4Ow/chart-data.json and /tmp/tmp.QxhXlyt4Ow/chart-layout.json
    wrote /tmp/tmp.dvSCNzS6Db/chart-data.json and /tmp/tmp.dvSCNzS6Db/chart-layout.json
    wrote /tmp/tmp.aKAk5DG3Oh/chart-data.json and /tmp/tmp.aKAk5DG3Oh/chart-layout.json
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s02.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s03.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s04.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s05.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s06.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s07.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s08.svg
    ✓ • 14.91s

## Activity

    $ apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: /tmp/acp_measure.py
        +import json, statistics as stats, math, collections, itertools
        +
        +for number in range(1,9):
        +    series=json.load(open(f'/tmp/acp-s0{number}-data.json'))['series']
        +    names=list(series)
        +    price=series[names[0]]['data']
        +    visible=[index for index,row in enumerate(price) if '2026-12-11T09:15'<=row['time']<'2026-12-11T16:16']
        +    for name,line in zip(names[1::2],names[2::2]):
        +        columns=series[name]['data']
        +        periods=[row['value'] for row in series[line]['data']]
        +        start=next(index for index,row in enumerate(columns) if row['values'])
        +        peaks=[row['values'].index(row['valueMax'])+row['parameterFirst'] if row['values'] else None for row in columns]
        +        print(number,name,start,len(periods))
        +        assert len(periods)==len(price)==len(columns)
        +        for index,row in enumerate(columns):
        +            assert row['time']==price[index]['time']==series[line]['data'][index]['time']
        +            if index<start:
        +                assert not row['values'] and periods[index] is None
        +                continue
        +            assert len(row['values'])==row['parameterLast']-row['parameterFirst']+1
        +            assert 0<=min(row['values'])==row['valueMin']<=row['valueMax']==max(row['values'])<=1
        +            weights=[(period,weight) for period,weight in enumerate(row['values'],row['parameterFirst']) if weight >= (.5 if 'book' in name else .25)]
        +            if weights:
        +                assert abs(sum(period*weight for period,weight in weights)/sum(weight for period,weight in weights)-periods[index])<1e-12
        +            elif index>start:
        +                assert periods[index]==periods[index-1]
        +        if visible:
        +            print('visible',len(visible),'weak',sum(columns[index]['valueMax']<.5 for index in visible))
        +            for begin,end in [('09:15','16:15'),('09:30','10:00'),('11:00','11:30'),('14:00','14:30'),('15:30','16:00')]:
        +                indices=[index for index in visible if begin<=price[index]['time'][11:16]<=end]
        +                print(begin,end,'peaks',collections.Counter(peaks[index] for index in indices).most_common(2),'median',round(stats.median(periods[index] for index in indices),3),'mean change',round(stats.mean(abs(periods[index]-periods[index-1]) for index in indices[1:]),3))
        +            for index in visible:
        +                if price[index]['time'][11:16] in ['09:30','10:00','11:15','14:15','15:45','16:00']:
        +                    print(price[index]['time'][11:16],peaks[index],round(periods[index],4),round(columns[index]['valueMax'],4))
        +            if 'book' in name:
        +                groups=[list(group) for weak,group in itertools.groupby(visible,key=lambda index:columns[index]['valueMax']<.5) if weak]
        +                for group in sorted(groups,key=len,reverse=True)[:3]:
        +                    print('held',len(group),[(price[index]['time'],periods[index],peaks[index],columns[index]['valueMax']) for index in [group[0]-1,group[0],group[-1],group[-1]+1]])
        +        if number==3:
        +            print([(index,peaks[index],round(periods[index],5)) for index in [start,255,510,511,512,513,514,516,520,530,550,570,600,1023]])
        +            print('min,max',[(index-512,periods[index]) for index in [min(range(512,1024),key=periods.__getitem__),max(range(512,1024),key=periods.__getitem__)]], 'last outside 0.01',max(index-512 for index in range(512,1024) if abs(periods[index]-periods[511])>.01),'tail',min(periods[-100:]),max(periods[-100:]))
        +        if number in [4,5,6]:
        +            begin=544 if number==4 else 96
        +            truth=[24 if number==4 else 8+32*index/1023 for index in range(len(price)-begin)]
        +            error=[value-target for value,target in zip(periods[begin:],truth)]
        +            print('range',min(periods[begin:]),max(periods[begin:]),'median signed, median absolute, std, median qualifying count',stats.median(error),stats.median(map(abs,error)),stats.pstdev(error),stats.median(sum(weight>=.25 for weight in row['values']) for row in columns[begin:]),'peak mode',collections.Counter(peaks[begin:]).most_common(3),'first,last',periods[begin],periods[-1])
        +            if number!=4:
        +                print('crossings',[(threshold,next(index for index,value in enumerate(truth) if value>=threshold),next(index for index,value in enumerate(periods[begin:]) if value>=threshold)) for threshold in [16,24,32]])
        +        if number==8:
        +            final=range(1584,2048)
        +            print('ridge',collections.Counter(peaks[1584:]),'mid',sum(19<=periods[index]<=26 for index in final),'range',min(periods[1584:]),max(periods[1584:]))
        +            for index in final:
        +                values=columns[index]['values']
        +                local=[(offset+8,round(value,4)) for offset,value in enumerate(values) if 0<offset<len(values)-1 and values[offset-1]<value>values[offset+1] and value>=.25]
        +                if len(local)==2 and 20<periods[index]<24:
        +                    print(index,price[index],local,periods[index],values[14]);break
        *** End Patch
        PATCH
        python3 /tmp/acp_measure.py
    Success. Updated the following files:
    A /tmp/acp_measure.py
    1 acp-3-48-3-enh 0 2048
    visible 421 weak 0
    09:15 16:15 peaks [(9, 81), (10, 64)] median 12.367 mean change 0.401
    09:30 10:00 peaks [(19, 6), (20, 6)] median 23.683 mean change 0.744
    11:00 11:30 peaks [(13, 19), (10, 5)] median 12.557 mean change 0.108
    14:00 14:30 peaks [(10, 18), (6, 8)] median 9.038 mean change 0.544
    15:30 16:00 peaks [(13, 13), (10, 13)] median 10.866 mean change 0.22
    09:30 19 18.5753 1
    10:00 33 34.4293 1
    11:15 13 12.6213 1
    14:15 10 10 1
    15:45 13 11.9825 1
    16:00 10 10 1
    2 acp-8-48-3 0 2048
    visible 421 weak 0
    09:15 16:15 peaks [(9, 68), (10, 63)] median 15.405 mean change 0.64
    09:30 10:00 peaks [(20, 9), (19, 7)] median 20.778 mean change 0.733
    11:00 11:30 peaks [(12, 19), (11, 7)] median 12.135 mean change 0.419
    14:00 14:30 peaks [(10, 21), (9, 9)] median 10.341 mean change 1.027
    15:30 16:00 peaks [(13, 10), (19, 7)] median 26.004 mean change 1.016
    09:30 18 17.3792 1
    10:00 35 35.4573 1
    11:15 12 12.1355 1
    14:15 10 9.7032 1
    15:45 13 27.2755 1
    16:00 19 27.988 1
    2 acp-8-48-6 0 2048
    visible 421 weak 0
    09:15 16:15 peaks [(10, 69), (9, 58)] median 16.702 mean change 0.668
    09:30 10:00 peaks [(19, 10), (18, 8)] median 20.068 mean change 0.64
    11:00 11:30 peaks [(12, 19), (11, 6)] median 12.458 mean change 0.492
    14:00 14:30 peaks [(10, 19), (9, 12)] median 17.946 mean change 0.916
    15:30 16:00 peaks [(12, 10), (13, 8)] median 30.383 mean change 1.185
    09:30 18 18.1424 1
    10:00 36 34.7448 1
    11:15 12 12.2012 1
    14:15 10 17.9462 1
    15:45 13 30.0422 1
    16:00 19 30.7461 1
    3 acp-8-48-3 50 1024
    [(50, 48, 38.49836), (255, 32, 32.67901), (510, 32, 32.67901), (511, 32, 32.67901), (512, 32, 32.67901), (513, 32, 32.67901), (514, 32, 32.67901), (516, 32, 32.34464), (520, 28, 31.18184), (530, 19, 29.49437), (550, 33, 31.97749), (570, 32, 32.00103), (600, 32, 32.67875), (1023, 32, 32.67901)]
    min,max [(16, 26.215647566063918), (35, 33.74435152779672)] last outside 0.01 71 tail 32.6790123570603 32.67901235706033
    3 acp-8-48-6 53 1024
    [(53, 48, 38.46321), (255, 32, 32.67901), (510, 32, 32.67901), (511, 32, 32.67901), (512, 32, 32.67901), (513, 32, 32.67901), (514, 32, 32.67901), (516, 32, 31.90747), (520, 27, 32.00189), (530, 20, 31.67772), (550, 34, 33.64673), (570, 31, 33.09515), (600, 32, 32.6786), (1023, 32, 32.67901)]
    min,max [(17, 31.370444229724715), (12, 36.54553874711387)] last outside 0.01 73 tail 32.67901235706031 32.67901235706032
    4 acp-8-48-3 50 1024
    range 24.50861790693727 25.273767398668713 median signed, median absolute, std, median qualifying count 0.923470294555198 0.923470294555198 0.2812500407083677 12.0 peak mode [(24, 480)] first,last 25.273767398668685 25.25657388663072
    4 acp-8-48-6 53 1024
    range 24.457833848362817 25.17290935591907 median signed, median absolute, std, median qualifying count 0.724480902050999 0.724480902050999 0.28506548388985836 11.5 peak mode [(24, 320), (23, 160)] first,last 25.050949136289884 24.616890715286086
    4 acp-8-48-3-enh 50 1024
    range 23.845658392706476 24.813010747274976 median signed, median absolute, std, median qualifying count 0.1784331881083947 0.22661302920396054 0.381723669756713 7.0 peak mode [(24, 480)] first,last 24.813010747274944 24.796360943668095
    5 acp-8-48-3 50 1120
    range 8 39.42369270414207 median signed, median absolute, std, median qualifying count -0.3308393290610461 0.6580547407684882 0.9026620710474875 11.0 peak mode [(8, 47), (37, 44), (22, 38)] first,last 8 39.303924816751426
    crossings [(16, 256, 280), (24, 512, 510), (32, 768, 712)]
    5 acp-8-48-6 53 1120
    range 8 39.30806818701709 median signed, median absolute, std, median qualifying count -0.4210999881667039 0.6705258344756118 0.8333031289548369 11.0 peak mode [(8, 48), (28, 38), (37, 38)] first,last 8 38.975389362355024
    crossings [(16, 256, 282), (24, 512, 511), (32, 768, 713)]
    6 acp-8-48-3 50 1120
    range 8 39.42369270414207 median signed, median absolute, std, median qualifying count -0.3308393290610461 0.6580547407684882 0.9026620710474875 11.0 peak mode [(8, 47), (37, 44), (22, 38)] first,last 8 39.303924816751426
    crossings [(16, 256, 280), (24, 512, 510), (32, 768, 712)]
    6 acp-8-48-3-enh 50 1120
    range 8 40.4858538746735 median signed, median absolute, std, median qualifying count -0.8133629562140836 0.8471318038513509 0.6173081378480432 6.0 peak mode [(8, 47), (37, 44), (22, 38)] first,last 8 40.20654113445222
    crossings [(16, 256, 288), (24, 512, 522), (32, 768, 728)]
    7 acp-10-48-3 0 2048
    visible 421 weak 0
    09:15 16:15 peaks [(10, 94), (12, 51)] median 17.281 mean change 0.621
    09:30 10:00 peaks [(19, 11), (18, 7)] median 20.04 mean change 0.626
    11:00 11:30 peaks [(12, 19), (11, 8)] median 12.444 mean change 0.385
    14:00 14:30 peaks [(10, 21), (29, 4)] median 21.869 mean change 1.032
    15:30 16:00 peaks [(12, 9), (13, 7)] median 28.565 mean change 0.992
    09:30 18 18.1828 1
    10:00 35 34.9139 1
    11:15 12 12.147 1
    14:15 10 21.8693 1
    15:45 13 29.2855 1
    16:00 19 29.9056 1
    7 acp-10-48-3-book 0 2048
    visible 421 weak 212
    09:15 16:15 peaks [(10, 90), (12, 51)] median 14.147 mean change 0.227
    09:30 10:00 peaks [(18, 8), (19, 8)] median 18.49 mean change 0.922
    11:00 11:30 peaks [(12, 21), (11, 7)] median 12.404 mean change 0.085
    14:00 14:30 peaks [(10, 25), (27, 3)] median 13.527 mean change 0.0
    15:30 16:00 peaks [(12, 9), (20, 8)] median 13 mean change 0.366
    09:30 17 17.5142 0.8068
    10:00 36 35.5066 0.8153
    11:15 12 12.4041 1
    14:15 10 13.5265 0.1431
    15:45 13 13 0.3339
    16:00 20 20 0.4407
    held 84 [('2026-12-11T13:36:00', 13.52650450218124, 14, 0.5679837657106334), ('2026-12-11T13:37:00', 13.52650450218124, 14, 0.45920087087416295), ('2026-12-11T15:00:00', 13.52650450218124, 10, 0.46517018758728146), ('2026-12-11T15:01:00', 10, 10, 0.5926659765013899)]
    held 47 [('2026-12-11T12:41:00', 19, 19, 0.5104535356913776), ('2026-12-11T12:42:00', 19, 19, 0.42987887862982016), ('2026-12-11T13:28:00', 19, 14, 0.480542123149474), ('2026-12-11T13:29:00', 14, 14, 0.5164980583128541)]
    held 24 [('2026-12-11T15:15:00', 10, 10, 0.5002513889155324), ('2026-12-11T15:16:00', 10, 10, 0.4517188029677785), ('2026-12-11T15:39:00', 10, 13, 0.49375054524317447), ('2026-12-11T15:40:00', 13, 13, 0.517725616912085)]
    8 acp-8-48-3 50 2048
    ridge Counter({16: 464}) mid 0 range 15.889353041401428 16.80323556690023
    8 acp-8-48-3-enh 50 2048
    ridge Counter({16: 464}) mid 0 range 15.812697981440673 16.551931450865098
    ✓ • 757ms

## Reasoning

I'm planning to utilize local render tools for visual inspection and create polished static diagrams. I'll gather more data to enhance the overall quality and accuracy of my visuals.

## Assistant

Both two-tone studies favored 16 samples. I’ll check the weaker peak and illustrate why the centroid can differ from the brightest bin.

## Activity

    $ python3 - <<'PY'
        import json,math
        for number in [2,3,4,5,6,8]:
            rows=[record['data'] for record in json.load(open(f'/tmp/acp-s0{number}-data.json'))['series'].values()]
            if number==2:
                for index,point in enumerate(rows[0]):
                    if point['time'] in ('2026-12-11T14:15:00','2026-12-11T15:45:00'):
                        for heatmap in rows[1::2]:
                            print(point['time'],[(period,round(value,3)) for period,value in enumerate(heatmap[index]['values'],8) if value>=.25])
            if number==3:
                for line in rows[2::2]:print('first change',next(index-512 for index in range(512,1024) if abs(line[index]['value']-line[511]['value'])>.01))
            if number==4:
                print('validation',max(abs(row['value']-100-2*math.cos(2*math.pi*index/24)) for index,row in enumerate(rows[0])))
                print('tone',[(index+8,round(weight,4)) for index,weight in enumerate(rows[1][-1]['values']) if weight>=.25])
            if number==5:
                angle=0; error=0
                for index,point in enumerate(rows[0]):
                    angle+=2*math.pi/(8+32*max(0,index-96)/1023)
                    error=max(error,abs(point['value']-100-5*math.cos(angle)))
                print('sweep input max difference',error)
            if number in [4,6,8]:print('cube check',max(abs(value**3-enhanced) for plain,cubed in zip(rows[1],rows[-2]) for value,enhanced in zip(plain['values'],cubed['values'])))
            if number==8:
                print('mix',max(abs(row['value']-100-2*math.cos(2*math.pi*index/16)-2*math.cos(2*math.pi*index/29)) for index,row in enumerate(rows[0])))
                for heatmap in rows[1::2]:print('29',max(row['values'][21] for row in heatmap[-464:]),'26-32',max(max(row['values'][18:25]) for row in heatmap[-464:]))
        PY
        which rsvg-convert; python3 -c 'import cairosvg,PIL' ; git diff --stat -- notes; cat notes/indicators/shared/skills/indicator-description/references/bibliography.md | sed -n '21,31p'; rg -n -i 'periodogram|Autocorrelation' ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/toc.md
    2026-12-11T14:15:00 [(9, 0.422), (10, 1)]
    2026-12-11T14:15:00 [(9, 0.356), (10, 1), (27, 0.257), (28, 0.267), (29, 0.268), (30, 0.261)]
    2026-12-11T15:45:00 [(12, 0.58), (13, 1), (14, 0.64), (19, 0.289), (20, 0.487), (21, 0.635), (22, 0.679), (23, 0.627), (24, 0.516), (25, 0.388), (26, 0.273), (42, 0.256), (43, 0.3), (44, 0.347), (45, 0.396), (46, 0.446), (47, 0.496), (48, 0.545)]
    2026-12-11T15:45:00 [(12, 0.626), (13, 1), (14, 0.533), (19, 0.326), (20, 0.489), (21, 0.552), (22, 0.511), (23, 0.41), (24, 0.299), (39, 0.284), (40, 0.321), (41, 0.356), (42, 0.39), (43, 0.421), (44, 0.449), (45, 0.474), (46, 0.495), (47, 0.513), (48, 0.528)]
    first change 3
    first change 3
    validation 1.1810423192745874e-13
    tone [(20, 0.3183), (21, 0.5442), (22, 0.7612), (23, 0.9212), (24, 1), (25, 0.9974), (26, 0.9296), (27, 0.8196), (28, 0.6898), (29, 0.5578), (30, 0.4356), (31, 0.3295)]
    cube check 1.1102230246251565e-16
    sweep input max difference 1.9397816686250735e-12
    cube check 1.1102230246251565e-16
    cube check 1.1102230246251565e-16
    mix 1.3766765505351941e-14
    29 0.04888517427941537 26-32 0.05274509241102829
    29 0.0001168238470077358 26-32 0.00014673920866712848
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
        import cairosvg,PIL
    ModuleNotFoundError: No module named 'cairosvg'
     .../auto-correlation-periodogram/assets/run.sh     | 23 +++++++++++++++++-----
     1 file changed, 18 insertions(+), 5 deletions(-)
    
    Use [the commented field patterns](../templates/references.bib) as guidance. Replace all instructional text and omit unknown optional fields. Prefer broadly compatible `@book`, `@article`, `@incollection`, `@inproceedings`, `@techreport` and `@misc` entries. Use `@misc` with `howpublished`, `note` and `url` for posts, software or scripts when classic BibTeX compatibility matters.
    
    - Stable keys such as `SurnameYearShortTitle`; add a meaningful suffix for editions or same-year works. Keys are unique inside the article. Use `Family, Given and Family, Given`; protect a corporate author or handle with another brace pair. Preserve spelling and diacritics.
    - Keep titles in their original language and protect case-sensitive tokens (`{RSI}`, `{MQL5}`, `{FFT}`) with braces. Use `pages = {23--29}`, a numeric `year`, `month = sep` when known, and a bare DOI in `doi`. Store full permanent URLs in `url`. Put access dates in ISO `YYYY-MM-DD`. Never use an access year as the publication year.
    - Escape TeX special characters in text fields (`\&`, `\%`, `\_`); don't corrupt URL or DOI strings. Use balanced braces, commas between fields and no duplicate fields. Validate with an available BibTeX parser or check the structure explicitly. Preserve unknown dates as unknown rather than inserting dummy years.
    
    ## Render APA 7 in Markdown
    
    Validate records before rendering. Parse brace-delimited names and nested title protection, not just lines split on commas. For an authored or edited book check author or editor, title, publisher and year; for a periodical check author, article title, journal and year, then volume, issue and page range or article number where assigned. For a chapter or conference paper add the containing title and applicable editors and publisher. For online records retain the creator, title or identifying text, date when available, medium, host and stable locator. Preserve full post dates for the rendered reference, using `day` alongside `month` and `year` where needed. For a repository include release or commit in `note` and link to that version. Missing information is not permission to fill a field with a guess.
    
    31:8. [Autocorrelation](ch8.md)
    ✓ • 517ms

## Activity

    Searched the web for site:traders.com "Measuring Market Cycles" John F Ehlers September 2016 article

## Activity

    Opened https://store.traders.com/ch9s2012.html

## Activity

    Searched the web for site:store.traders.com 10–16 "Measuring Market Cycles" article 2016 Ehlers 34:09

## Activity

    $ python3 - <<'PY'
        import json
        for series in json.load(open('/tmp/acp-s02-data.json'))['series'].values():
            row=next(row for row in series['data'] if row['time']=='2026-12-11T14:15:00')
            print(row)
        PY
        ls -lh notes/indicators/john-ehlers/auto-correlation-periodogram/assets/*.svg; rg 'source|averaging|bool' go/indicators/johnehlers/autocorrelationperiodogram/params.go | head -25; rg '64|^func Test' go/indicators/johnehlers/autocorrelationperiodogram/autocorrelationperiodogram_test.go | head -25; which bibtex; python3 -c 'import bibtexparser'
    {'time': '2026-12-11T14:15:00', 'price': 119.48, 'volume': 59340.100809999996}
    {'time': '2026-12-11T14:15:00', 'parameterFirst': 8, 'parameterLast': 48, 'parameterResolution': 1, 'valueMin': 0.0017075254055732287, 'valueMax': 1, 'values': [0.0017075254055732287, 0.4221562159877108, 1, 0.1301799300909697, 0.026572563968505762, 0.06951939343318951, 0.1246111863328058, 0.08386091971868995, 0.03225297051381833, 0.012297058391484691, 0.005808960395630236, 0.006667296417045002, 0.02034513512284442, 0.048019449559191046, 0.08477857773272778, 0.12379184831668644, 0.15927739594116053, 0.18748208634590935, 0.2066469130857426, 0.21660830070360104, 0.21829718389293146, 0.2132533486625539, 0.20322540188293295, 0.18989016819256072, 0.1746909399106994, 0.158771496463589, 0.1429748751532256, 0.12787836975025577, 0.11384347085791974, 0.10106728645570551, 0.0896283292398998, 0.07952388399171628, 0.07069871004820454, 0.06306608714249803, 0.05652265911978918, 0.05095853543814866, 0.04626391505789301, 0.042333240774032777, 0.03906764514064246, 0.03637624118612358, 0.034176648887814284]}
    {'time': '2026-12-11T14:15:00', 'value': 9.703157633991342}
    {'time': '2026-12-11T14:15:00', 'parameterFirst': 8, 'parameterLast': 48, 'parameterResolution': 1, 'valueMin': 0.002055650051142078, 'valueMax': 1, 'values': [0.002055650051142078, 0.35576100649540243, 1, 0.12453245541376977, 0.015068750223668036, 0.040668528054589675, 0.08304046334161795, 0.05790937715958664, 0.02390415944386652, 0.009795233707204348, 0.004149319601382907, 0.00413457542539977, 0.01473520265345557, 0.0388092036089183, 0.07482778899120555, 0.11816073998615842, 0.16286281690685273, 0.20330576156965963, 0.23534949902976562, 0.25683746629071685, 0.2674711047173334, 0.26831587660765815, 0.2612093913234564, 0.24825173247182475, 0.23145199966692032, 0.2125310730287046, 0.19284546917369022, 0.1733895641514939, 0.15483984135464227, 0.1376155760902551, 0.12194045378901205, 0.10789719146958533, 0.0954721529136742, 0.08458975748538229, 0.07513784927308684, 0.06698568249987054, 0.05999619365602154, 0.05403402643731131, 0.048970499509576625, 0.044686435077660125, 0.041073531082839364]}
    {'time': '2026-12-11T14:15:00', 'value': 17.946209431702304}
    -rw-r--r-- 1 dev dev 764K Dec 30 21:57 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.svg
    -rw-r--r-- 1 dev dev 1.1M Dec 30 21:57 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s02.svg
    -rw-r--r-- 1 dev dev 1.3M Dec 30 21:57 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s03.svg
    -rw-r--r-- 1 dev dev 1.8M Dec 30 21:57 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s04.svg
    -rw-r--r-- 1 dev dev 1.3M Dec 30 21:57 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s05.svg
    -rw-r--r-- 1 dev dev 1.2M Dec 30 21:57 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s06.svg
    -rw-r--r-- 1 dev dev 1.1M Dec 30 21:57 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s07.svg
    -rw-r--r-- 1 dev dev 841K Dec 30 21:57 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s08.svg
    // Source selects the Ehlers source profile for AutoCorrelationPeriodogram.
        sourceLast
    func (s Source) IsKnown() bool {
        return s >= Article && s < sourceLast
            return nil, fmt.Errorf("cannot marshal %q: unknown autocorrelation periodogram source", text)
            return fmt.Errorf("cannot unmarshal %s: source must be a JSON string", string(data))
            return fmt.Errorf("cannot unmarshal %q: unknown autocorrelation periodogram source", text)
        Source Source `json:"source"`
        AveragingLength int `json:"averagingLength"`
        EnhanceResolution bool `json:"enhanceResolution"`
    func resolveMinPeriod(source Source, minPeriod int) int {
        if source == Book {
    func formatMnemonic(prefix string, includeBookEnhance bool, params Params) string {
        sourceTag := ""
            sourceTag = ", book"
            sourceTag,
        expectedHeatmap [][]float64
        expectedMin     []float64
        expectedMax     []float64
        expectedDC      []float64
                name:            "V0_L16_H64_A0_E0",
                params:          Params{Source: Article, MinPeriod: 16, MaxPeriod: 64, AveragingLength: 0, EnhanceResolution: false},
                expectedHeatmap: expectedV0_L16_H64_A0_E0_HEATMAP,
                expectedMin:     expectedV0_L16_H64_A0_E0_MIN,
                expectedMax:     expectedV0_L16_H64_A0_E0_MAX,
                expectedDC:      expectedV0_L16_H64_A0_E0_DC,
                name:            "V0_L16_H64_A0_E1",
                params:          Params{Source: Article, MinPeriod: 16, MaxPeriod: 64, AveragingLength: 0, EnhanceResolution: true},
                expectedHeatmap: expectedV0_L16_H64_A0_E1_HEATMAP,
                expectedMin:     expectedV0_L16_H64_A0_E1_MIN,
                expectedMax:     expectedV0_L16_H64_A0_E1_MAX,
                expectedDC:      expectedV0_L16_H64_A0_E1_DC,
                name:            "V0_L16_H64_A3_E0",
                params:          Params{Source: Article, MinPeriod: 16, MaxPeriod: 64, AveragingLength: 3, EnhanceResolution: false},
                expectedHeatmap: expectedV0_L16_H64_A3_E0_HEATMAP,
                expectedMin:     expectedV0_L16_H64_A3_E0_MIN,
                expectedMax:     expectedV0_L16_H64_A3_E0_MAX,
                expectedDC:      expectedV0_L16_H64_A3_E0_DC,
                name:            "V0_L16_H64_A3_E1",
                params:          Params{Source: Article, MinPeriod: 16, MaxPeriod: 64, AveragingLength: 3, EnhanceResolution: true},
                expectedHeatmap: expectedV0_L16_H64_A3_E1_HEATMAP,
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
        import bibtexparser
    ModuleNotFoundError: No module named 'bibtexparser'
    ✗ (1) • 213ms

## Activity

    $ apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: /tmp/acp_review.cjs
        +const {chromium}=require('playwright');
        +const {pathToFileURL}=require('node:url');
        +const fs=require('node:fs');
        +(async()=>{
        +    const browser=await chromium.launch();
        +    try {
        +        const page=await browser.newPage({viewport:{width:1450,height:1100},timezoneId:'UTC'});
        +        await page.route(/^https?:/,route=>route.abort());
        +        for(const file of fs.readdirSync('.').filter(name=>name.endsWith('.svg'))){
        +            await page.goto(pathToFileURL(file).href);
        +            const svg=page.locator('svg').first();
        +            const info=await svg.evaluate(root=>[root.getAttribute('width'),root.getAttribute('height'),root.querySelectorAll('image').length,[...root.querySelectorAll('text')].map(label=>label.textContent).slice(0,7)]);
        +            console.log(file,...info);
        +            await svg.screenshot({path:`/tmp/acp-${file}.png`});
        +            await svg.evaluate(root=>{root.setAttribute('width','780');root.setAttribute('height',780*root.viewBox.baseVal.height/root.viewBox.baseVal.width)});
        +            await svg.screenshot({path:`/tmp/acp-${file}-small.png`});
        +        }
        +    }finally{await browser.close()}
        +})();
        *** End Patch
        PATCH
        rg -n 'func Test' go/indicators/johnehlers/autocorrelationperiodogram/autocorrelationperiodogram_test.go; cat notes/indicators/shared/skills/indicator-description/references/quality-review.md | tail -2; head -12 ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/content.md; rg -n 'ch8|\.991|360' ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md | head -8
    Success. Updated the following files:
    A /tmp/acp_review.cjs
    730:func TestReferenceFixturesAll64Cases(t *testing.T) {
    803:func TestIndependentDegreeBasedSourceTranscription(t *testing.T) {
    852:func TestEnhancementOrderAndBookHold(t *testing.T) {
    905:func TestZeroPowerAndRetainedUndefinedCorrelation(t *testing.T) {
    957:func TestSinePeakAt20(t *testing.T) {
    985:func TestSkippedNaNOverflowAtomicityResetAndImmutability(t *testing.T) {
    1063:func TestSourceEnumJSONAndMethods(t *testing.T) {
    1102:func TestMetadataMnemonicsEntitiesAndValidation(t *testing.T) {
    
    Report the destination, variant, generated figures, reproduction commands, evidence checked and any unresolved source, computational or visual issues. If required evidence or artwork is missing, identify the entry as a draft and state the next concrete step. An unavailable optional cover does not by itself block publication.
    # Measuring Market Cycles
    
    - **Author:** John Ehlers
    - **Publication:** Technical Analysis of STOCKS & COMMODITIES, Volume 34, September 2016, pp. 11--16
    - **Article URL:** [Article PDF](https://technical.traders.com/archive/article.asp?file=\V34\C09\280EHLE.pdf)
    - **Traders' Tips URL:** [Traders' Tips, September 2016](https://www.traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html)
    
    ---
    
    If you haven't given much thought to why certain parameters are used in indicators, you may be interested to know that it has a lot to do with measured cycle periods. Here's how you can use these measured periods and apply them to your indicators.
    
    Why does the relative strength index (RSI) use 14 bars in its calculation? That was the question I asked when I first used technical analysis. The best answer my broker could give me was "because Welles Wilder says so." You have no idea how dissatisfying that answer is to an engineer! So I began my quest for a better explanation. I discovered that the correct answer to this question is about measuring the cycle periods that are obvious in the data, and then tuning indicators to the measured cycle periods. In this article, I will show you measured cycles in the equity indexes that occurred in 2015 and give some tips on how to use these measurements in your indicators. I'll also give some advice on how to measure the cycle periods yourself.
    77:alpha1 = (Cosine(.707*360 / 48) + Sine (.707*360 / 48) - 1) / Cosine(.707*360 / 48);
    118:    CosinePart[Period] = CosinePart[Period] + Corr[N]*Cosine(360*N / Period);
    119:    SinePart[Period] = SinePart[Period] + Corr[N]*Sine(360*N / Period);
    131:MaxPwr = .991*MaxPwr;
    234:alpha1 = (Cosine(.707*360 / 48) + Sine (.707*360 / 48) - 1) / Cosine(.707*360 / 48);
    275:    CosinePart[Period] = CosinePart[Period] + Corr[N]*Cosine(360*N / Period);
    276:    SinePart[Period] = SinePart[Period] + Corr[N]*Sine(360*N / Period);
    393:alpha1 = (Cosine(.707*360 / 48) + Sine (.707*360 / 48) - 1) / Cosine(.707*360 / 48);
    ✓ • 0ms

## Assistant

I’ll use the 14:15 market reading for the centroid diagram: both settings peak at 10, but one estimate is nearly 18.

## Activity

    $ cd notes/indicators/john-ehlers/auto-correlation-periodogram/assets && node <<'JS' | apply_patch
        const cyan='#66e1de',gold='#ffbf65',gray='#a7bbd3',white='#f3f7ff',muted='#344964';
        const round=value=>Number(value.toFixed(2));
        const text=(left,top,content,size=19,color=gray,anchor='start',weight=400)=>`<text x="${round(left)}" y="${round(top)}" font-size="${size}" fill="${color}" text-anchor="${anchor}" font-weight="${weight}">${content}</text>`;
        const rule=(left,top,right,bottom,color=muted,width=1,dash='')=>`<path d="M${round(left)} ${round(top)} L${round(right)} ${round(bottom)}" stroke="${color}" stroke-width="${width}"${dash?' stroke-dasharray="'+dash+'"':''}/>`;
        const rect=(left,top,width,height,color)=>`<rect x="${round(left)}" y="${round(top)}" width="${round(width)}" height="${round(height)}" rx="2" fill="${color}"/>`;
        function figure(name,title,description,height,elements){
            const parts=[`<svg xmlns="http://www.w3.org/2000/svg" width="960" height="${height}" viewBox="0 0 960 ${height}">`,`<title>${title}</title>`,`<desc>${description}</desc>`,`<rect width="960" height="${height}" fill="#0e1727"/>`,'<g font-family="Arial, Helvetica, sans-serif">',text(34,43,title,27,white,'start',700),...elements,'</g>','</svg>'];
            console.log(`*** Add File: ${name}.svg\n+${parts.join('\n+    ').replace('\n+    </svg>','\n+</svg>')}`);
        }
        console.log('*** Begin Patch');
        const lag=[rule(35,77,78,77,cyan,3),text(90,83,'Reference: period 12'),rule(370,77,413,77,gold,3,'7 5'),text(426,83,'Delayed copy'),text(920,83,'Correlation','',gray,'end').replace('font-size=""','font-size="19"')];
        for(const [row,delay] of [0,3,6,12].entries()){
            const center=149+row*96;
            lag.push(text(34,center+7,`Lag ${delay}`,20,white),rule(148,center,748,center),text(875,center+8,['+1','0','−1','+1'][row],24,gold,'middle',700));
            for(const offset of [0,3,6,9,12])lag.push(rule(148+50*offset,center-35,148+50*offset,center+35));
            for(const [index,shift] of [0,delay].entries()){
                const coords=Array.from({length:97},(_,step)=>`${round(148+step*6.25)} ${round(center-32*Math.cos(2*Math.PI*(step/8-shift)/12))}`);
                lag.push(`<path d="M${coords.join(' L')}" stroke="${index?gold:cyan}" stroke-width="3.2" fill="none"${index?' stroke-dasharray="7 5"':''}/>`);
            }
        }
        for(const offset of [0,3,6,9,12])lag.push(text(148+50*offset,504,offset,18,gray,'middle'));
        lag.push(text(448,536,'Sample position within one cycle',19,gray,'middle'));
        figure('lag-correlation','A full-period delay restores alignment','One period of a cosine and four delayed copies. The dashed line overlaps the solid line at delays zero and twelve. The correlation uses a complete period.',560,lag);
        const projection=[text(34,79,'Each bar is one signed term of the cosine sum. The input repeats every 12 lags.')];
        for(const [row,candidate] of [12,6].entries()){
            const center=189+row*184;
            projection.push(text(34,center-8,`Period ${candidate}`,21,white,'start',700),rule(174,center,794,center,gray,1.4));
            let sum=0;
            for(let delay=3;delay<=14;delay++){
                const value=Math.cos(Math.PI*delay/6)*Math.cos(2*Math.PI*delay/candidate);
                sum+=value;
                const left=200+(delay-3)*51.5;
                projection.push(rect(left-15,center-Math.max(value*70,0),30,Math.max(1.5,Math.abs(value*70)),value< -1e-10?gold:cyan));
                if(row===1)projection.push(text(left,464,delay,17,gray,'middle'));
            }
            projection.push(text(34,center+21,row?'Cancellation':'Reinforcement',17,gray),text(874,center+7,`Sum ${Math.round(sum)}`,21,white,'middle',700));
        }
        projection.push(text(480,500,'Lag (samples)',19,gray,'middle'));
        figure('lag-projection','Matching the rhythm across lags','For ideal cosine correlations over lags 3 through 14 the period-12 products sum to six, but positive and negative products cancel at period six.',520,projection);
        const market=Object.values(require('/tmp/acp-s02-data.json').series);
        const atTime=series=>series.data.find(row=>row.time==='2026-12-11T14:15:00');
        const position=period=>114+(period-8)*19.9;
        const centroid=[text(34,79,'ANT  /  11 December 2026  /  14:15 local',18,gray),rect(470,63,16,16,cyan),text(496,78,'Included',18,white),rect(600,63,16,16,'#62738d'),text(626,78,'Excluded',18,white),rule(752,61,752,82,gold,3),text(764,78,'Centroid',18,white)];
        for(const [row,label] of ['A  ·  3 samples','B  ·  6 samples'].entries()){
            const base=284+row*222,values=atTime(market[1+2*row]).values,cycle=atTime(market[2+2*row]).value;
            centroid.push(text(34,base-159,label,20,white,'start',700),text(96,base-124,'1',16,gray,'end'),text(96,base-28,'0.25',16,gray,'end'),text(96,base+5,'0',16,gray,'end'));
            for(const [index,value] of values.entries())centroid.push(rect(position(index+8)-7,base-130*value,14,130*value,value>=.25?cyan:'#62738d'));
            centroid.push(rule(104,base,920,base),rule(104,base-32.5,920,base-32.5,white,1.3,'5 5'),rule(position(cycle),base-141,position(cycle),base+2,gold,3),text(position(cycle)+12,base-116,`D = ${cycle.toFixed(3)}`,20,gold,'start',700));
            for(const period of [8,10,14,18,22,26,30,34,38,42,46,48])centroid.push(text(position(period),base+24,period,16,gray,'middle'));
        }
        centroid.push(text(510,566,'Candidate period (samples)',19,gray,'middle'));
        figure('spectral-centroid','The same peak can give two different period estimates','Raw normalized weights at 14:15. Only periods nine and ten qualify in A. In B, periods 27 to 30 also clear the dashed threshold and pull the centroid toward 18.',588,centroid);
        console.log('*** End Patch');
        JS
    Success. Updated the following files:
    A lag-correlation.svg
    A lag-projection.svg
    A spectral-centroid.svg
    ✓ • 0ms

## Activity

    $ cd notes/indicators/john-ehlers/auto-correlation-periodogram/assets && NODE_PATH=/home/dev/.npm/_npx/e41f203b7505f1fb/node_modules node /tmp/acp_review.cjs
    lag-correlation.svg 960 560 0 [
      'A full-period delay restores alignment',
      'Reference: period 12',
      'Delayed copy',
      'Correlation',
      'Lag 0',
      '+1',
      'Lag 3'
    ]
    lag-projection.svg 960 520 0 [
      'Matching the rhythm across lags',
      'Each bar is one signed term of the cosine sum. The input repeats every 12 lags.',
      'Period 12',
      'Reinforcement',
      'Sum 6',
      'Period 6',
      '3'
    ]
    s01.svg 1416 534 422 [
      ' ANT@NASDAQ-GS, US03703U1079, 1min ',
      'acp(3, 48, 3, enh)',
      'acp-dc(3, 48, 3, enh)',
      '2026-12-11',
      '2026-12-11',
      '2026-12-11',
      '2026-12-11'
    ]
    s02.svg 1416 719 844 [
      ' ANT@NASDAQ-GS, US03703U1079, 1min ',
      'acp(8, 48, 3)',
      'acp-dc(8, 48, 3)',
      'acp(8, 48, 6)',
      'acp-dc(8, 48, 6)',
      '09:30',
      '10:00'
    ]
    s03.svg 1416 592 1947 [
      ' Single step at index 512 ',
      'acp(8, 48, 3)',
      'acp-dc(8, 48, 3)',
      'acp(8, 48, 6)',
      'acp-dc(8, 48, 6)',
      '00:00',
      '01:00'
    ]
    s04.svg 1416 792 2922 [
      ' Period 24: averaging and enhancement ',
      'acp(8, 48, 3)',
      'acp-dc(8, 48, 3)',
      'acp(8, 48, 6)',
      'acp-dc(8, 48, 6)',
      'acp(8, 48, 3, enh)',
      'acp-dc(8, 48, 3, enh)'
    ]
    s05.svg 1416 592 2139 [
      ' Period 8 to 40: averaging ',
      'acp(8, 48, 3)',
      'acp-dc(8, 48, 3)',
      'acp(8, 48, 6)',
      'acp-dc(8, 48, 6)',
      '00:00',
      '01:00'
    ]
    s06.svg 1416 592 2142 [
      ' Period 8 to 40: enhancement ',
      'acp(8, 48, 3)',
      'acp-dc(8, 48, 3)',
      'acp(8, 48, 3, enh)',
      'acp-dc(8, 48, 3, enh)',
      '00:00',
      '01:00'
    ]
    s07.svg 1416 719 844 [
      ' ANT@NASDAQ-GS, US03703U1079, 1min ',
      'acp(10, 48, 3)',
      'acp-dc(10, 48, 3)',
      'acp(10, 48, 3, book)',
      'acp-dc(10, 48, 3, book)',
      '09:30',
      '10:00'
    ]
    s08.svg 1416 644 930 [
      ' Equal amplitudes at periods 16 and 29 ',
      'acp(8, 48, 3)',
      'acp-dc(8, 48, 3)',
      'acp(8, 48, 3, enh)',
      'acp-dc(8, 48, 3, enh)',
      '02:30',
      '03:00'
    ]
    spectral-centroid.svg 960 588 0 [
      'The same peak can give two different period estimates',
      'ANT  /  11 December 2026  /  14:15 local',
      'Included',
      'Excluded',
      'Centroid',
      'A  ·  3 samples',
      '1'
    ]
    ✓ • 4.60s

## Activity

    $ montage /tmp/acp-s0*.svg-small.png -tile 2x4 -geometry '640x380+3+3' -background '#121822' /tmp/acp-all.png; montage /tmp/acp-lag*.svg-small.png /tmp/acp-spectral*.svg-small.png -tile 1x3 -geometry '+0+2' /tmp/acp-diags.png; rg -n -i 'corr\[lag\]|For Lag|AvgLength|M =' ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/content.md | head -16; ls -lh notes/indicators/john-ehlers/auto-correlation-periodogram/assets/*.svg
    97:  AvgLength(3),
    150:For Lag = 0 to 48 Begin
    152:  M = AvgLength;
    153:  If AvgLength = 0 Then M = Lag;
    169:    Corr[Lag] = (M*Sxy - Sx*Sy) / SquareRoot((M*Sxx - Sx*Sx)*(M*Syy - Sy*Sy));
    -rw-r--r-- 1 dev dev  15K Dec 30 22:00 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/lag-correlation.svg
    -rw-r--r-- 1 dev dev 4.7K Dec 30 22:00 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/lag-projection.svg
    -rw-r--r-- 1 dev dev 764K Dec 30 21:57 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.svg
    -rw-r--r-- 1 dev dev 1.1M Dec 30 21:57 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s02.svg
    -rw-r--r-- 1 dev dev 1.3M Dec 30 21:57 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s03.svg
    -rw-r--r-- 1 dev dev 1.8M Dec 30 21:57 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s04.svg
    -rw-r--r-- 1 dev dev 1.3M Dec 30 21:57 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s05.svg
    -rw-r--r-- 1 dev dev 1.2M Dec 30 21:57 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s06.svg
    -rw-r--r-- 1 dev dev 1.1M Dec 30 21:57 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s07.svg
    -rw-r--r-- 1 dev dev 841K Dec 30 21:57 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s08.svg
    -rw-r--r-- 1 dev dev  12K Dec 30 22:00 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/spectral-centroid.svg
    ✓ • 506ms

## Activity

    Viewed image /tmp/acp-all.png

## Activity

    Viewed image /tmp/acp-diags.png

## Activity

    Viewed image /tmp/acp-s07.svg.png

## Reasoning

I'm checking the time budget and trying to verify sources using a web tool. However, it appears there are no results, and the tool logs are empty. I'll consider trying an alternative method.

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html

## Activity

    Searched the web for site:traders.com Traders' tips September 2016 Ehlers autocorrelation periodogram Measuring Market cycles

## Activity

    Opened https://store.traders.com/ch9s2012.html

## Activity

    Searched the web for site:store.traders.com "Measuring Market Cycles by John" Ehlers 10 16 article 2016 "If you"

## Assistant

The publisher lists pages 10–16, not 11–16. I’ll document that discrepancy and write the entry around the measured results.

## Activity

    file changes: Completed · 2 changes
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/readme.md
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
    \theta_B&=\frac{2\pi}{\sqrt{2}H}, &
    \alpha&=\frac{\cos\theta_B+\sin\theta_B-1}{\cos\theta_B},\\
    h_t&=(1-\alpha/2)^2(x_t-2x_{t-1}+x_{t-2})\\
    &\quad +2(1-\alpha)h_{t-1}-(1-\alpha)^2h_{t-2}.
    \end{aligned}
    $$
    
    Both profiles then compute the filtered sample $f_t$ using the current and previous high-pass outputs (Ehlers, 2013, equation 3-3):
    
    $$
    \begin{aligned}
    u&=\sqrt{2}\pi/L, &a&=e^{-u},\\
    c_2&=2a\cos u, &c_3&=-a^2,\qquad c_1=1-c_2-c_3,\\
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
    B=\begin{cases}H+M,&M>0,\\2H,&M=0.\end{cases}
    $$
    
    Before sample count $B$, the public column is empty and its extrema and the period are unavailable (`NaN`). The first column appears at zero-based index 50 for A and C, 53 for B's six-point window, or 95 for lag-dependent averaging with $H=48$. Filling the history does not guarantee that the filters have settled or a centroid exists.
    
    A `NaN` input produces a gap without advancing any state, including gain decay. The next finite sample immediately follows the previous accepted one in this calculation. Reset restores the initial conditions. An all-zero stream produces a zero column after priming and no period. A constant **nonzero** stream makes a step from the assumed zero prehistory, with quite different consequences.
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/references.bib
    @book{ehlers2013cycle,
      author    = {Ehlers, John F.},
      title     = {Cycle Analytics for Traders: Advanced Technical Trading Concepts},
      publisher = {John Wiley \& Sons},
      year      = {2013},
      series    = {Wiley Trading},
      isbn      = {9781118728604},
      url       = {https://www.wiley.com/en-us/cycle-analytics-for-traders-advanced-technical-trading-concepts-downloadable-software-p-9781118728604},
      urldate   = {2026-12-30},
      note      = {Chapters 3, 7, 8 and 11; especially Equation 3-3 and Listings 8-2 and 8-3}
    }
    
    @article{ehlers_measuring_cycles_2016,
      author  = {Ehlers, John F.},
      title   = {Measuring Market Cycles},
      journal = {Technical Analysis of Stocks \& Commodities},
      volume  = {34},
      number  = {9},
      pages   = {10--16},
      year    = {2016},
      month   = sep,
      url     = {https://store.traders.com/ch9s2012.html},
      urldate = {2026-12-30},
      note    = {Issue catalog. Accompanying EasyLanguage sidebar: https://traders.com/files/Ehlers1609.html}
    }
    
    @misc{traders_tips_2016_09,
      author       = {McCrary, Doug},
      title        = {{TradeStation}: September 2016},
      howpublished = {Traders' Tips, Technical Analysis of Stocks \& Commodities},
      year         = {2016},
      month        = sep,
      url          = {https://traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html},
      urldate      = {2026-12-30},
      note         = {{AutoLength CCI} strategy, {EasyLanguage} source code}
    }

## Activity

    Opened https://store.traders.com/ch9s2012.html

## Activity

    Searched the web for site:traders.com "Measuring Market Cycles" Ehlers September 2016 pages volume 34

## Activity

    Searched for 'Autocorrelation' in https://www.wiley.com/en-us/cycle-analytics-for-traders-advanced-technical-trading-concepts-downloadable-software-p-9781118728604

## Activity

    $ pwd; git status --short | head -10; ls /tmp/acp_measure.py /tmp/acp-s03-data.json /tmp/opencode/node_modules/katex/package.json; wc -l notes/indicators/john-ehlers/auto-correlation-periodogram/readme.md; rg 'name:|func Test' go/indicators/johnehlers/autocorrelationperiodogram/autocorrelationperiodogram_test.go | tail -10; which apply_patch
    /home/dev/repos/chi/zpano
     D codex-session-01a2c85f-6fe7-7143-b40a-2eebcd822eb6.md
     D codex-session-01a2c897-3005-7b62-8a3c-69f6dd893e23.md
     M notes/indicators/john-ehlers/auto-correlation-periodogram/assets/run.sh
    ?? external/essays/
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/lag-correlation.svg
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/lag-projection.svg
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/linear-period-sweep.csv
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/linear-period-sweep.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.svg
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s02.html
    /tmp/acp-s03-data.json
    /tmp/acp_measure.py
    /tmp/opencode/node_modules/katex/package.json
    212 notes/indicators/john-ehlers/auto-correlation-periodogram/readme.md
                name:            "V1_L16_H64_A10_E0",
                name:            "V1_L16_H64_A10_E1",
    func TestReferenceFixturesAll64Cases(t *testing.T) {
    func TestIndependentDegreeBasedSourceTranscription(t *testing.T) {
    func TestEnhancementOrderAndBookHold(t *testing.T) {
    func TestZeroPowerAndRetainedUndefinedCorrelation(t *testing.T) {
    func TestSinePeakAt20(t *testing.T) {
    func TestSkippedNaNOverflowAtomicityResetAndImmutability(t *testing.T) {
    func TestSourceEnumJSONAndMethods(t *testing.T) {
    func TestMetadataMnemonicsEntitiesAndValidation(t *testing.T) {
    /home/dev/.codex/tmp/arg0-linux/codex-arg0KtgsAo/apply_patch
    ✓ • 0ms

## Activity

    Opened https://traders.com/files/Ehlers1609.html

## Activity

    Searched the web for site:traders.com "Measuring Market Cycles" Ehlers September 2016 pages volume 34

## Activity

    Searched for 'Autocorrelation' in https://www.wiley.com/en-us/cycle-analytics-for-traders-advanced-technical-trading-concepts-downloadable-software-p-9781118728604

## Assistant

The charts are exported. I’ll add the measured comparisons, including the false cycle on a flat input and the book profile’s 84-sample hold.

## Activity

    file changes: Completed · 1 changes
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/readme.md
    @@ -212 +212,169 @@
     A `NaN` input produces a gap without advancing any state, including gain decay. The next finite sample immediately follows the previous accepted one in this calculation. Reset restores the initial conditions. An all-zero stream produces a zero column after priming and no period. A constant **nonzero** stream makes a step from the assumed zero prehistory, with quite different consequences.
    +
    +## Step response
    +
    +A single price change has no repetition interval. Nevertheless, the ACP reports a period on both sides of the change. The input here is 100 for samples 0–511 and 110 for samples 512–1023. Neither calculation resets at the jump.
    +
    +![Both spectra retain a bright band around period 32 on constant plateaus. The three-point estimate dips farther after the jump.](assets/s03.svg)
    +
    +*Figure 6. Scalar step at index 512 (08:32 on the synthetic clock). Upper spectrum A, lower B. The blank left edges mark warmup. The band near 32 on either plateau is not a cycle in the input.* [Interactive chart](assets/s03.html)
    +
    +The filtered response to a step decays. Once the faster filter components have subsided, the remaining tail is approximately a geometric sequence. Delaying such a sequence multiplies it by a positive constant. Pearson correlation can therefore stay close to **one at every lag** even as the absolute signal becomes tiny. If variance vanishes altogether, the previous correlations survive. The projection starts at lag 3 and ends at 48, so a nearly constant lag sequence does not cancel at every candidate period.
    +
    +Both estimates were 32.679 samples immediately before the jump. The table measures offsets from index 512, with the changed input at offset zero. The return criterion is a distance of at most 0.01 sample from the pre-step estimate for the remainder of the 512-sample observation window.
    +
    +| Measurement | A: three points | B: six points |
    +|---|---:|---:|
    +| First departure greater than 0.01 | +3 | +3 |
    +| Minimum period (offset) | 26.216 (+16) | 31.370 (+17) |
    +| Maximum period (offset) | 33.744 (+35) | 36.546 (+12) |
    +| First sustained return within 0.01 | +72 | +74 |
    +| Final period | 32.679 | 32.679 |
    +
    +The line returns to the same apparent period, not to an unavailable reading. The price has changed by 10 units; the line has units of samples. A percentage price overshoot would have no meaning here. [Appendix C](#appendix-c-reproducing-the-studies) gives a direct check of the unexpected plateau value.
    +
    +## Frequency response
    +
    +Pearson division, power normalization and threshold selection make the complete ACP nonlinear. Doubling a sinusoid's amplitude need not double either output. The following experiments measure period error for specified inputs rather than assigning the estimator a gain or phase curve. Only the roofing stage has the linear response derived in Appendix A.
    +
    +### A fixed period
    +
    +The first input is $x_t=100+2\cos(2\pi t/24)$ for 1,024 samples. After discarding 544 samples, the remaining 480 contain 20 complete cycles. A correct ridge and a correct point estimate are separate tests.
    +
    +![The strongest ridge stays close to 24. Cubing narrows it but leaves a small oscillation in the period estimate.](assets/s04.svg)
    +
    +*Figure 7. Noise-free 24-sample cosine, zero starting phase. Spectra from top to bottom: A, B and C. All three panels include startup; the table uses indices 544–1023 only.* [Interactive chart](assets/s04.html)
    +
    +| Setting | Columns peaking at 24 | Range of $D_t$ | Median absolute error | Standard deviation of $D_t$ |
    +|---|---:|---:|---:|---:|
    +| A · default | 480/480 | 24.509–25.274 | 0.923 | 0.281 |
    +| B · six points | 320/480 | 24.458–25.173 | 0.724 | 0.285 |
    +| C · enhanced | 480/480 | 23.846–24.813 | 0.227 | 0.382 |
    +
    +All periods and errors are in samples. In A the peak was correct in every column, but the line was always above 24. In the final column, bins 20–31 qualified and period 25 had weight 0.9974, almost the weight of period 24. The longer side of the ridge pulled the estimate to 25.257. C reduced the median number of qualifying bins from 12 to 7 and reduced the median error, but its line varied more. B's other 160 maxima were at 23.
    +
    +### A changing period
    +
    +The second input begins with 12 cycles at period 8. The next 1,024 samples use a period increasing linearly from 8 to 40, a center of 100 and amplitude 5. For sweep index $k=0,\ldots,1023$, the generator advances phase **before** evaluating each sample:
    +
    +$$
    +p_k=8+32k/1023,\qquad \phi_k=\phi_{k-1}+2\pi/p_k,\qquad
    +x_{96+k}=100+5\cos\phi_k,\qquad \phi_{-1}=0.
    +$$
    +
    +![Both ridges climb from 8 toward 40 samples and broaden as the input period increases.](assets/s05.svg)
    +
    +*Figure 8. Linear sweep of period, not frequency. A above B. The first 96 samples prime both estimators before the sweep begins at 01:36 on the synthetic clock.* [Interactive chart](assets/s05.html)
    +
    +At the lower boundary there are no bins below 8. Near the upper end, the 46 lags used for projection cover only slightly more than one 40-sample cycle. The broadening ridge is consistent with having fewer repetitions available to discriminate nearby periods.
    +
    +![Enhancement leaves the ridge location intact and narrows its bright region, but the estimated period differs from the default.](assets/s06.svg)
    +
    +*Figure 9. Same sweep, A above C. The lower pane cubes the weights before taking the centroid. The brightest bin is unchanged by cubing.* [Interactive chart](assets/s06.html)
    +
    +The error is $D_{96+k}-p_k$, with no time shift or fitted delay. The crossing columns give the offset, in samples, between the estimate's first reading at or above each level and the corresponding first crossing by the input. Negative offsets indicate an earlier crossing.
    +
    +| Setting | Median error | Median absolute error | At 16 | At 24 | At 32 | Final estimate |
    +|---|---:|---:|---:|---:|---:|---:|
    +| A | −0.331 | 0.658 | +24 | −2 | −56 | 39.304 |
    +| B | −0.421 | 0.671 | +26 | −1 | −55 | 38.975 |
    +| C | −0.813 | 0.847 | +32 | +10 | −40 | 40.207 |
    +
    +All 1,024 estimates were available for each setting. Enhancement reduced the median qualifying count from 11 to 6, yet **increased** the median absolute error, reversing the result for the fixed tone. The changing signs of the crossing offsets also rule out using a single delay to explain all three crossings. An early crossing can arise from the weights extending toward longer periods; it is not evidence of anticipation.
    +
    +### Two simultaneous periods
    +
    +The final synthetic input adds two equal-amplitude components with zero initial phases:
    +
    +$$
    +x_t=100+2\cos(2\pi t/16)+2\cos(2\pi t/29).
    +$$
    +
    +![A modulated input produces one prominent ridge near 16 in both panes, without a comparable ridge near 29.](assets/s08.svg)
    +
    +*Figure 10. Periods 16 and 29, A above C. The chart selects the last 464 of 2,048 samples, one joint repeat of the input. The navigator retains the full record.* [Interactive chart](assets/s08.html)
    +
    +Both settings peaked at 16 in **all 464 columns**. A's estimate ranged from 15.889 to 16.803; C's from 15.813 to 16.552. In A the largest normalized weight at 29 was only 0.0489. No bin from 26 through 32 reached even 0.053, far below the 0.25 cutoff. The second component was present at exactly the same input amplitude as the first, yet the line never moved to the midpoint. The weighted average can fall between competing peaks only if both contribute enough weight.
    +
    +## Interpretation and limitations
    +
    +### When a level line is an old estimate
    +
    +Holding the range fixed at 10–48 separates the two source profiles from their different default lower bounds. It does not isolate a single cause: filter order, normalization and inclusion threshold still change together.
    +
    +![The book line stays horizontal across changing ridges between 13:37 and 15:00; the article line moves.](assets/s07.svg)
    +
    +*Figure 11. Same ANT input and selection as Figure 2. Article above, corrected book below; both use three-point correlations and no enhancement. The viewer rescales each column independently.* [Interactive chart](assets/s07.html)
    +
    +At 13:36 the book profile estimated 13.5265 samples. From 13:37 through 15:00, **84 consecutive columns** had no weight reaching 0.5. The period remained 13.5265 throughout. At 14:15 the brightest bin was at 10, but its numerical weight was only 0.1431. At 15:01 the maximum rose to 0.5927 and the estimate changed to 10. In total, 212 of the 421 displayed book columns fell below the inclusion threshold.
    +
    +The article profile has the opposite interpretive problem. Whenever the smoothed spectrum has a positive maximum, at least one bin gets weight 1. A bright band can persist on an unchanging price, as in Figure 6. In the book profile the strongest current bin may instead fail to qualify. A line that hardly moves can mean strongly repeated structure, a decaying filter tail, or no new qualifying observation.
    +
    +### Resolution, sampling and use
    +
    +Adjacent integer periods are not equally spaced in frequency. The difference $1/p-1/(p+1)=1/[p(p+1)]$ shrinks as $p$ increases. More labels at the slow end do not provide more observed cycles. A sharper color boundary cannot separate periods that the underlying comparison did not resolve.
    +
    +One sample means one accepted observation. On irregular records, or across missing observations and session breaks, a period of 20 need not mean 20 elapsed minutes. The market example is one selected interval, not a test of trading returns. A decision using its closing price can use the measurement only once that price is available.
    +
    +For an adaptive lookback, the practical distinction is between a **new, well-supported estimate** and a number that is merely available. The column shows which periods contributed; the line discards their separation. Neither output gives the direction, phase or remaining lifetime of a price swing.
    +
    +## References
    +
    +[BibTeX](references.bib)
    +
    +Ehlers, J. F. (2013). *Cycle analytics for traders: Advanced technical trading concepts*. John Wiley & Sons. [Publisher's catalog and contents](https://www.wiley.com/en-us/cycle-analytics-for-traders-advanced-technical-trading-concepts-downloadable-software-p-9781118728604)
    +
    +Ehlers, J. F. (2016, September). Measuring market cycles. *Technical Analysis of Stocks & Commodities, 34*(9), 10–16. [Issue catalog](https://store.traders.com/ch9s2012.html) · [EasyLanguage sidebar](https://traders.com/files/Ehlers1609.html)
    +
    +McCrary, D. (2016, September). TradeStation: September 2016 [AutoLength CCI strategy source code]. In *Traders’ Tips*. Technical Analysis of Stocks & Commodities. [TradeStation contribution](https://traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html)
    +
    +## Appendix A. Roofing filter response
    +
    +In the [filter equations](#1-restrict-the-range-of-movements), represent a one-sample delay by $q=z^{-1}$. With zero initial values the article recurrence gives $(1-bq)H(z)=(1+b)(1-q)X(z)/2$, where $H(z)$ here denotes the transform of the high-pass output. Collecting the delayed terms in the other two recurrences in the same way gives
    +
    +$$
    +\begin{aligned}
    +G_A(z)&=\frac{(1+b)(1-q)}{2(1-bq)},\\
    +G_B(z)&=\frac{(1-\alpha/2)^2(1-q)^2}{[1-(1-\alpha)q]^2},\\
    +G_{SS}(z)&=\frac{c_1(1+q)}{2(1-c_2q-c_3q^2)}.
    +\end{aligned}
    +$$
    +
    +The cascade multiplies $G_A$ or $G_B$ by $G_{SS}$. At zero frequency, $q=1$ and the high-pass numerator vanishes. The book has a double zero there. At the alternating-sample frequency, $q=-1$ and the SuperSmoother input average vanishes. For an intermediate period $p$, substitute $q=e^{-2\pi i/p}$ to obtain the steady-state complex response of the roofing filter. The Pearson windows operate on that filtered sequence, not its gain alone.
    +
    +## Appendix B. Source choices
    +
    +The [two formulations](#mathematical-formulation) follow the article sidebar and a corrected interpretation of the book code. The details below affect reproducibility.
    +
    +- **Fourier angle.** The available transcription of Listing 8-3 has $370\ell/p$ degrees. A candidate period $p$ must complete one turn in $p$ lags. Chapter 11's repeated estimators and the 2016 sidebar use $360\ell/p$. The book profile uses that complete turn, $2\pi\ell/p$. The transcription alone cannot establish whether the discrepancy originated in print.
    +- **Reference decay.** The chapter 8 prose describes 0.991, while Listing 8-3 uses 0.995. Chapter 11 contains both. The book profile follows Listing 8-3. The optional display square there is disabled by default.
    +- **Precision and startup.** The library uses full-precision $\pi$, $\sqrt{2}$ and its reciprocal rather than the listings' rounded constants. Zero prehistory, the public warmup mask and the explicit zero-power branch specify behavior that the chart listings leave implicit. A zero normalization reference returns a zero column, not a division by zero.
    +- **Output versus strategy.** The article computes the period but plots the spectrum. The library returns both. McCrary's (2016) TradeStation example sets a lower bound of one and rounds the period upward for CCI. Those are choices made by the consuming strategy, not part of the ACP.
    +- **Publication labels.** The publisher's September issue catalog gives *Measuring Market Cycles*, pp. 10–16; the research transcription starts at p. 11. The separate online sidebar is headed *Past Market Cycles*. The reference uses the issue catalog's title and pagination and links the code separately.
    +
    +## Appendix C. Reproducing the studies
    +
    +The [runner](assets/run.sh) regenerates the [step](assets/step-up.json), [tone](assets/tone-24.json), [sweep](assets/linear-period-sweep.json) and [mixture](assets/two-tones.json) CSVs from the saved recipes. Synthetic clock labels start at midnight on 2 January 2025 and advance one minute per sample. They label array positions, not market observations. The formulas in this entry include the center offsets: the generator's `minimalValue` is the center **minus** the sum of component amplitudes.
    +
    +The market studies inherit the [shared ANT settings](../../shared/data/ant-settings.json). Earlier rows prime the calculation before the last 2,048 records are emitted. The selection in Figures 1, 2 and 11 only changes the visible interval. Figure 1 retains its original date-only ticks and curved line joins. Figure 2 supplies intraday ticks for the same interval. Measurements use actual samples, never interpolated points.
    +
    +From the repository root, with Go and Node.js available:
    +
    +```sh
    +(cd go && go build ./cmd/istudy)
    +entry=notes/indicators/john-ehlers/auto-correlation-periodogram
    +bash "$entry/assets/run.sh" --svg
    +```
    +
    +SVG export requires Node-resolvable Playwright and its Chromium build. Without `--svg`, the runner rebuilds the standalone HTML studies only. To inspect the unscaled columns and period estimates for Figure 5, run `go/istudy "$entry/assets/s02.json" /tmp/acp-check` and open `/tmp/acp-check-data.json`. Select the rows timestamped `2026-12-11T14:15:00`. For each heatmap, add `parameterFirst` to the zero-based array position to recover the period.
    +
    +The error tables use unrounded values, population standard deviations and the ordinary median (average of the middle pair for an even count). For the sweep, the first scheduled crossings of 16, 24 and 32 occur at $k=256,512,768$. For A the corresponding estimate crossings are $280,510,712$. No observations are shifted to improve agreement.
    +
    +**Plateau check.** Substitute $\rho(\ell)=1$ in the [projection](#3-project-the-lag-sequence-and-smooth-through-time). Summing the 46 consecutive unit phasors as a geometric series gives
    +
    +$$
    +\left|\sum_{\ell=3}^{48}e^{2\pi i\ell/p}\right|
    +=\left|\frac{\sin(46\pi/p)}{\sin(\pi/p)}\right|.
    +$$
    +
    +Raise this magnitude to the fourth power, normalize by its maximum over 8–48 and take the centroid of weights at least 0.25. The peak is at 32 and the centroid is 32.679 samples, matching the observed [step plateaus](#step-response) to three decimals. Here the number comes from the finite set of delays and the weighting rule, not a periodic price movement.

## Activity

    $ python3 - <<'PY'
        import math
        score={period:(math.sin(46*math.pi/period)/math.sin(math.pi/period))**4 for period in range(8,49)}
        qualified={period:weight/max(score.values()) for period,weight in score.items() if weight>=.25*max(score.values())}
        print(max(score,key=score.get),sum(period*weight for period,weight in qualified.items())/sum(qualified.values()),min(qualified),max(qualified))
        PY
        ls -lh notes/indicators/john-ehlers/auto-correlation-periodogram; git diff --check; git diff --name-only -- notes; node - <<'JS'
        const fs=require('fs');const katex=require('/tmp/opencode/node_modules/katex');const file=fs.readFileSync('notes/indicators/john-ehlers/auto-correlation-periodogram/readme.md','utf8').replace(/```[\s\S]*?```/g,'').replace(/`[^`]*`/g,'');let count=0;for(const [,delimiter,body] of file.matchAll(/(\$\$|\$)([\s\S]*?)\1/g)){katex.renderToString(body,{throwOnError:true,displayMode:delimiter==='$$'});count++}console.log(count,'KaTeX expressions rendered')
        JS
        cd go && go test -count=1 ./indicators/johnehlers/autocorrelationperiodogram ./cmd/istudy
    32 32.679012357060316 28 38
    total 40K
    drwxr-xr-x 2 dev dev 4.0K Dec 30 22:00 assets
    -rw-r--r-- 1 dev dev  31K Dec 30 22:06 readme.md
    -rw-r--r-- 1 dev dev 1.4K Dec 30 22:04 references.bib
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/run.sh
    103 KaTeX expressions rendered
    ok      zpano/indicators/johnehlers/autocorrelationperiodogram    0.231s
    ok      zpano/cmd/istudy    0.074s
    ✓ • 3.54s

## Activity

    Opened https://store.traders.com/ch9s2012.html

## Activity

    Searched the web for site:traders.com "Measuring Market Cycles" Ehlers September 2016 pages volume 34

## Activity

    Searched for 'Autocorrelation Periodogram' in https://www.wiley.com/en-us/cycle-analytics-for-traders-advanced-technical-trading-concepts-downloadable-software-p-9781118728604

## Assistant

The plateau calculation matches the chart. I’ll finish checking links, references, and tests.

## Activity

    $ python3 - <<'PY'
        from pathlib import Path
        import re, json, xml.etree.ElementTree as tree
        entry=Path('notes/indicators/john-ehlers/auto-correlation-periodogram')
        text=(entry/'readme.md').read_text(); bibliography=(entry/'references.bib').read_text()
        anchors={re.sub(r'[^\w -]','',heading.lower()).replace(' ','-') for heading in re.findall(r'^#+ (.*)$',text,re.M)}
        links=re.findall(r'\]\(([^)]+)\)',text)
        for target in links:
            if target.startswith('#'): assert target[1:] in anchors, target
            elif not target.startswith('https:'): assert (entry/target).is_file(),target
            else: assert target in bibliography,target
        assert re.findall(r'\*Figure (\d+)\.',text)==list(map(str,range(1,12)))
        for file in (entry/'assets').glob('*.svg'):
            root=tree.parse(file).getroot(); assert 'viewBox' in root.attrib
            assert 'assets/'+file.name in links
            for element in root.iter():
                for key,value in element.attrib.items():
                    if key.endswith('href'):assert value.startswith(('data:', '#'))
        for file in (entry/'assets').glob('*.json'):
            settings=json.loads(file.read_text());
            if 'include' in settings:assert (file.parent/settings['include']).exists()
            if 'data' in settings:assert (file.parent/settings['data']['file']).exists()
            if 'indicators' in settings:
                assert 'assets/'+file.stem+'.html' in links
                assert file.with_suffix('.svg').exists()
                assert '/home/dev/' not in file.with_suffix('.html').read_text()
        keys=set()
        for record in bibliography.strip().split('\n\n'):
            key=record.split('{',1)[1].split(',')[0];assert key not in keys;keys.add(key)
            depth=0
            for char in record:
                depth+=(char=='{')-(char=='}');assert depth>=0
            assert depth==0
            fields=re.findall(r'^  (\w+)\s*=',record,re.M);assert len(fields)==len(set(fields));assert {'title','author','year'}<=set(fields)
        assert len(keys)==3
        print('Checked',len(links),'links and anchors, 11 numbered illustrations, three BibTeX records and all settings')
        PY
        bash -n notes/indicators/john-ehlers/auto-correlation-periodogram/assets/run.sh; git status --short -- notes/indicators/john-ehlers/auto-correlation-periodogram/; git diff --exit-code -- notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.{html,json}; ls -l /tmp/acp-s0*.svg.png | wc -l; rg -n '^(## |### )' notes/indicators/john-ehlers/auto-correlation-periodogram/readme.md
    Checked 38 links and anchors, 11 numbered illustrations, three BibTeX records and all settings
     M notes/indicators/john-ehlers/auto-correlation-periodogram/assets/run.sh
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/lag-correlation.svg
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/lag-projection.svg
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/linear-period-sweep.csv
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/linear-period-sweep.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.svg
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s02.html
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s02.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s02.svg
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s03.html
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s03.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s03.svg
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s04.html
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s04.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s04.svg
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s05.html
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s05.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s05.svg
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s06.html
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s06.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s06.svg
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s07.html
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s07.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s07.svg
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s08.html
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s08.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s08.svg
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/spectral-centroid.svg
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/step-up.csv
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/step-up.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/tone-24.csv
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/tone-24.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/two-tones.csv
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/two-tones.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/readme.md
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/references.bib
    8
    9:## History and development
    15:## Purpose and trading applications
    25:### What changes when the correlation window grows?
    35:## Intuition
    37:### Delayed copies
    53:### Reinforcement across delays
    61:### Balancing the qualifying periods
    71:## Parameters
    87:## Mathematical formulation
    91:### 1. Restrict the range of movements
    123:### 2. Correlate overlapping histories
    145:### 3. Project the lag sequence and smooth through time
    160:### 4. Normalize and select
    187:### 5. Return the column and the period
    202:### Initialization and missing data
    214:## Step response
    236:## Frequency response
    240:### A fixed period
    256:### A changing period
    285:### Two simultaneous periods
    299:## Interpretation and limitations
    301:### When a level line is an old estimate
    313:### Resolution, sampling and use
    321:## References
    331:## Appendix A. Roofing filter response
    345:## Appendix B. Source choices
    355:## Appendix C. Reproducing the studies
    ✓ • 178ms

## Activity

    Opened https://store.traders.com/ch9s2012.html

## Activity

    Searched the web for site:traders.com "Measuring Market Cycles" Ehlers September 2016 pages volume 34

## Activity

    Searched for 'Autocorrelation' in https://www.wiley.com/en-us/cycle-analytics-for-traders-advanced-technical-trading-concepts-downloadable-software-p-9781118728604

## Activity

    $ cd notes/indicators/john-ehlers/auto-correlation-periodogram && apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: readme.md
        @@
        -\theta_B&=\frac{2\pi}{\sqrt{2}H}, &
        -\alpha&=\frac{\cos\theta_B+\sin\theta_B-1}{\cos\theta_B},\\
        +\theta_B&=\frac{2\pi}{\sqrt{2}H},\qquad
        +\alpha=\frac{\cos\theta_B+\sin\theta_B-1}{\cos\theta_B},\\
        @@
        -u&=\sqrt{2}\pi/L, &a&=e^{-u},\\
        -c_2&=2a\cos u, &c_3&=-a^2,\qquad c_1=1-c_2-c_3,\\
        +u&=\sqrt{2}\pi/L,\qquad a=e^{-u},\\
        +c_2&=2a\cos u,\qquad c_3=-a^2,\qquad c_1=1-c_2-c_3,\\
        @@
        -B=\begin{cases}H+M,&M>0,\\2H,&M=0.\end{cases}
        +N=\begin{cases}H+M,&M>0,\\2H,&M=0.\end{cases}
        @@
        -Before sample count $B$, the public column is empty and its extrema and the period are unavailable (`NaN`). The first column appears at zero-based index 50 for A and C, 53 for B's six-point window, or 95 for lag-dependent averaging with $H=48$. Filling the history does not guarantee that the filters have settled or a centroid exists.
        +Before sample count $N$, the public column is empty and its extrema and the period are unavailable (`NaN`). With $H=48$ the default needs 51 samples. The first column appears at zero-based index 50 for A and C, 53 for B's six-point window, or 95 for lag-dependent averaging. Filling the history does not guarantee that the filters have settled or a centroid exists.
        *** End Patch
        PATCH
        node - <<'JS'
        const katex=require('/tmp/opencode/node_modules/katex');const text=require('fs').readFileSync('readme.md','utf8').replace(/```[\s\S]*?```/g,'').replace(/`[^`]*`/g,'');let count=0;for(const [,delimiter,body] of text.matchAll(/(\$\$|\$)([\s\S]*?)\1/g)){katex.renderToString(body,{throwOnError:true,displayMode:delimiter==='$$'});count++}console.log(count,'KaTeX expressions rendered')
        JS
        git diff --check -- .
    Success. Updated the following files:
    M readme.md
    103 KaTeX expressions rendered
    ✓ • 37ms

## Assistant

Completed the **Autocorrelation Periodogram** entry in `notes/indicators/john-ehlers/auto-correlation-periodogram/readme.md`.

- Full mathematical derivation, historical background, and article-versus-book comparison.
- Eight reproducible interactive HTML studies with matching SVG charts.
- Three original explanatory diagrams and four synthetic datasets.
- APA 7 references and `references.bib`.
- Updated `assets/run.sh`, preserving the original `s01` study.

**Key findings:** The step experiment produced an apparent 32.679-sample cycle on constant prices, and resolution enhancement improved stationary-tone accuracy but worsened sweep accuracy.

**Validation:** Go indicator and study tests passed, including all 64 reference cases. All 11 illustrations were rendered and reviewed, and all 103 mathematical expressions passed KaTeX rendering.

Publication covers were omitted because reuse permission was not established. No library code was changed.
