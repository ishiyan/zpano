# Codex conversation

## User

Read `notes/indicators/shared/skills/indicator-description/SKILL.md` and plan entriy on the following Ehlers' indicator:
Ultimate Oscillator using `readme/indicators/john-ehlers/ultimate-oscillator/description.md`, write output to `notes/indicators/john-ehlers/ultimate-oscillator/`.

## Assistant

I’ll read the skill and source description, then check nearby entries for the expected format.

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/SKILL.md; cat readme/indicators/john-ehlers/ultimate-oscillator/description.md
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
    # Ultimate Oscillator: research prototype master reference
    
    John F. Ehlers' April 2025 Ultimate Oscillator uses two parallel second-order highpass filters with different critical periods. Subtracting the short-period highpass from the long-period highpass cancels their shared high-frequency response and leaves a bandpass signal. Dividing that signal by its 100-bar root mean square (RMS) produces a dimensionless oscillator in approximate standard-deviation units.
    
    The standalone, standard-library-only Python master consumes one close at a time and returns one scalar normalized oscillator. It follows the article and matching TradeStation expressions with the user's established **full-precision pi and square root of two** preference. Its first three internal highpass outputs are zero. Its first **99 final outputs are NaN**, because no prior signal history is supplied and normalization requires a complete 100-sample RMS window. Both source conditional assignments, for RMS and for the normalized oscillator, are preserved.
    
    This is Ehlers' two-highpass oscillator, published in 2025. The similarly named classic Ultimate Oscillator based on buying pressure and multiple true-range windows uses a different formula and is not implemented here.
    
    ## 1. Sources, authority and scope
    
    - [April 2025 TASC article](../../tasc/2025-04-the-ultimate-oscillator/content.md), *The Ultimate Oscillator*, John F. Ehlers, Technical Analysis of Stocks & Commodities, 43(4), pages 8–13.
    - [Mesa paper](../../tasc/2025-04-the-ultimate-oscillator/mesa/content.md), *The Ultimate Oscillator*, with the same indicator, highpass and RMS listings. The supplied transcription's bibliography lists 2026; the paper text itself does not establish that publication date. April 2025 is the magazine date, and the Mesa record's metadata discrepancy is retained in its BibTeX note.
    - [April 2025 Traders' Tips](../../tasc/2025-04-the-ultimate-oscillator/tips/tips.md) and [TradeStation functions and indicator](../../tasc/2025-04-the-ultimate-oscillator/tips/TradeStation_UltimateOscillator.els), which match the three source formulas and serve as the composite numeric authority.
    - Comparison implementations: [TradingView](../../tasc/2025-04-the-ultimate-oscillator/tips/TradingView_UltimateOscillator.pine), [NinjaTrader oscillator](../../tasc/2025-04-the-ultimate-oscillator/tips/ninja-trader/EhlersUltimateOscillator.cs), [NinjaTrader highpass](../../tasc/2025-04-the-ultimate-oscillator/tips/ninja-trader/HighPassFilter.cs), [NinjaTrader RMS](../../tasc/2025-04-the-ultimate-oscillator/tips/ninja-trader/RMS.cs), [MetaStock](../../tasc/2025-04-the-ultimate-oscillator/tips/MetaStock_UltimateOscillator.txt), [RealTest](../../tasc/2025-04-the-ultimate-oscillator/tips/RealTest_UltimateOscillator.rts), [Zorro](../../tasc/2025-04-the-ultimate-oscillator/tips/Zorro_UltimateOscillator.c), [Python tip](../../tasc/2025-04-the-ultimate-oscillator/tips/Python_UltimateOscillator.py), its [notebook](../../tasc/2025-04-the-ultimate-oscillator/tips/apr_2025_ultimate_oscillator_final.ipynb), and the [Excel workbook](../../tasc/2025-04-the-ultimate-oscillator/tips/UltimateOscillator.xlsm). Their differences are documented below. No workbook macros or network data downloads are run as a numeric oracle.
    - [April 2024 Ultimate Smoother article](../../tasc/2024-04-the-ultimate-smoother/content.md) and [Mesa paper](../../tasc/2024-04-the-ultimate-smoother/mesa/content.md), cited by the oscillator article for its cancellation-filter foundation.
    
    No book chapter is supplied. The books and earlier articles cited in the further-reading list are included in the bibliography, without attributing unprovided chapter formulas to them. The complete mathematics present in the three supplied oscillator code listings is expanded into equations here. Transfer-function, pole, delay and scaling identities beyond those listings are explicitly mathematical derivations; the related UltimateSmoother transfer functions come from the April 2024 source.
    
    ## 2. Basic principles and physical analogies
    
    ### 2.1 Frequency and critical wavelength
    
    A bar is one sample. For frequency $f$ in cycles per bar, critical wavelength or period $P$ in bars and angular frequency $\omega$,
    
    $$P=\frac1f,\qquad \omega=2\pi f=\frac{2\pi}{P}.$$
    
    The Nyquist frequency is one-half cycle per bar, corresponding to a two-bar wavelength. A lowpass preserves slow components; a highpass rejects slow components and preserves fast ones. A bandpass suppresses both very slow and very fast components while retaining an intermediate frequency range. Critical periods describe gradual transition regions, not exact brick-wall edges or required counts of historical prices.
    
    The master uses `band_edge = E` and `bandwidth = W`. The two highpass periods are
    
    $$P_1=WE,\qquad P_2=E.$$
    
    The first period is longer and its critical frequency is lower. The second period is shorter and its critical frequency is higher. The rough retained frequency interval is between $1/(WE)$ and $1/E$, or wavelengths between $E$ and $WE$. Width is a **dimensionless ratio**, not an additive number of bars. In octave units the edge separation is $\log_2 W$: $W=2$ gives one octave, $W=4$ two, and $W=8$ three.
    
    ### 2.2 Inductors, capacitors and damped memory
    
    Ehlers explains the design through analog filters that separate bass and treble using inductors and capacitors. Physical electric and magnetic fields take time to build up and decay. The standard stored-energy formulas, included for this analogy, are
    
    $$E_C=\frac12CV^2,\qquad E_L=\frac12LI^2.$$
    
    Larger low-frequency reactive components resemble a woofer handling slow sound cycles, while smaller high-frequency components resemble a tweeter. In the digital filter, previous outputs supply damped state rather than physical stored energy. No capacitor, inductor or energy simulation is part of the price calculation. The analogy motivates reducing delay by cancelling unwanted signal components rather than making the whole input pass through a long averaging process.
    
    ### 2.3 Parallel cancellation
    
    Both highpasses read the same close. At very low frequency both outputs vanish. At very high frequency they both approach the input, so their difference vanishes. Between their critical frequencies the longer-period highpass passes components that the shorter-period highpass still suppresses, producing the intermediate-band response.
    
    ```mermaid
    flowchart LR
        C[Current close and price history] --> HP1[Highpass with period Bandwidth times BandEdge]
        C --> HP2[Highpass with period BandEdge]
        HP1 --> SUB[HP1 minus HP2]
        HP2 --> SUB
        SUB --> S[Raw bandpass signal]
        S --> RMS[100-bar signal RMS]
        S --> DIV[Signal divided by RMS]
        RMS --> DIV
        DIV --> O[Normalized Ultimate Oscillator]
    ```
    
    The paths are parallel, not a cascade. Running a second highpass on HP1's output, or substituting a lowpass/EMA, changes the filter. Subtraction order also matters: `HP1 - HP2` determines the sign of every oscillator value.
    
    ## 3. Complete highpass calculation from the sources
    
    ### 3.1 Literal coefficients in TASC, Mesa and TradeStation
    
    For each critical period $P$, the source calculates
    
    $$a_1=\exp\!\left(-\frac{1.414\times3.14159}{P}\right),$$
    
    $$b_1=2a_1\cos\!\left(\frac{1.414\times180}{P}\text{ degrees}\right),$$
    
    $$c_2=b_1,\qquad c_3=-a_1^2,\qquad c_1=\frac{1+c_2-c_3}{4}.$$
    
    EasyLanguage cosine uses degrees. Its conversion to radians implicitly uses full pi, whereas the source exponential uses the printed pi approximation. Using one truncated-pi radian angle for both operations is not identical to evaluating that literal degree-based listing.
    
    ### 3.2 Full-precision reference coefficients
    
    The established user preference replaces the truncated constants with the mathematical constants. The master calculates a single radian angle:
    
    $$\boxed{\theta=\frac{\sqrt2\,\pi}{P},\qquad a_1=e^{-\theta},\qquad
    c_2=2a_1\cos\theta,\qquad c_3=-a_1^2,\qquad c_1=\frac{1+c_2-c_3}{4}.}$$
    
    `PI = math.pi` and `SQRT_TWO = math.sqrt(2.0)` are computed in binary64. Other languages should use their standard pi constant and square-root function. These substitutions preserve filter design and source recurrence but slightly change results relative to the literal constants. All fixtures and independent oracle calculations use this same explicit policy.
    
    ### 3.3 Recurrence, signs and startup
    
    For raw close $C_t$ and the highpass output $h_t(P)$, the complete source recurrence is
    
    $$\boxed{h_t(P)=c_1(C_t-2C_{t-1}+C_{t-2})
    +c_2h_{t-1}(P)+c_3h_{t-2}(P).}$$
    
    The source enables it at one-based `CurrentBar >= 4`. In a standalone zero-based stream,
    
    $$\boxed{h_t(P)=0\quad\text{for }t=0,1,2,}$$
    
    then recurse for $t\geq3$. Raw close histories are still filled on those first three observations. Their output histories contain zero, not the initial prices. The negative coefficient $c_3$ remains multiplied in a written `+ c3 * previous_previous_output` term. Preserve the parenthesized second difference and its arithmetic order.
    
    Each highpass needs only two prior raw inputs, two prior outputs and a count. It consumes every observed close once, independently of final oscillator priming. A zero or negative close is valid. Invalid nonfinite input is rejected before state changes. No synthetic pre-stream price is needed because no recursive formula is evaluated until actual raw histories exist.
    
    ### 3.4 Complete parallel difference
    
    The indicator's source formulas are
    
    $$HP1_t=h_t(WE),\qquad HP2_t=h_t(E),$$
    
    $$\boxed{S_t=HP1_t-HP2_t.}$$
    
    `Signal` in the source means $S_t$. It is in price units and has no fixed amplitude limit before normalization. The article's first three internal signals are exactly zero under the defined standalone initialization.
    
    ## 4. RMS and normalized output: both source conditionals
    
    ### 4.1 Exact 100-term RMS sum
    
    The indicator calls `$RMS(Signal,100)`. Its helper resets `SumSq` and loops **inclusively** from 0 to Length minus 1. With $N=100$,
    
    $$\boxed{Q_t=\sum_{k=0}^{99}S_{t-k}S_{t-k}.}$$
    
    Terms are added newest first, starting from zero. This is a finite rectangular-window sum; it is not an EMA of squares, centered variance, sample variance with denominator 99, or RMS of closes. Store squared signal samples and recompute the sum in this order to match the research reference. A rolling sum or compensated summation can change rounding and is not used here.
    
    The source RMS function only assigns its result when SumSq is nonzero. Its persistent result starts at zero. Thus, for a complete window,
    
    $$\boxed{R_t=\begin{cases}
    \sqrt{Q_t/100},&Q_t\ne0,\\
    R_{t-1},&Q_t=0.
    \end{cases}}$$
    
    On the first computed full window, previous RMS state is zero because earlier unavailable windows were not computed. A later all-zero window retains any prior positive RMS. Setting RMS unconditionally to zero would change that source helper's behavior.
    
    ### 4.2 Conditional final oscillator
    
    The indicator initializes `UltimateOsc(0)` and only assigns it when RMS is nonzero:
    
    $$\boxed{O_t=\begin{cases}
    S_t/R_t,&R_t\ne0,\\
    O_{t-1},&R_t=0,
    \end{cases}\qquad O_{\mathrm{initial}}=0.}$$
    
    The two conditions are distinct. When a full initial window has only zeros, RMS remains zero and the oscillator remains zero. When an all-zero window follows a prior positive RMS, the helper retains that positive RMS and the current signal is zero, so the oscillator becomes **zero by division**, rather than holding a previous nonzero oscillator. A port must preserve both assignments, not just a generalized division guard.
    
    No epsilon, clipping, percentile rank or rescaling to 0–100 is applied. The article's zero plot is a visual reference, not another calculated output. A nonzero divisor is all the final source guard requires.
    
    ### 4.3 RMS versus standard deviation
    
    The article says RMS is synonymous with standard deviation because the raw oscillator has nominal zero mean. For the actual finite window, define $\bar S_t=100^{-1}\sum_{k=0}^{99}S_{t-k}$. The exact identity is
    
    $$\frac1{100}\sum_{k=0}^{99}S_{t-k}^2
    =\frac1{100}\sum_{k=0}^{99}(S_{t-k}-\bar S_t)^2+\bar S_t^2.$$
    
    RMS equals population standard deviation only when the finite-window mean is zero. A bandpass removes the DC component in steady state, but its current finite window can still have a nonzero mean. The source **does not subtract that mean**. Its standard-deviation interpretation is approximate, and no Gaussian probability or confidence-interval guarantee follows from the scaling.
    
    ### 4.4 Range and scale identities, derived
    
    The oscillator is dimensionless and can exceed $\pm1$. For any nonzero current full-window sum, the current squared signal is included, so
    
    $$|O_t|=\frac{|S_t|}{\sqrt{Q_t/100}}\leq\sqrt{100}=10.$$
    
    This is an algebraic window bound, not a typical trading range or an instruction to clamp. All-zero windows give zero or the initialized zero under the preserved source logic. The reference does not assume RSI-like $[-1,1]$ bounds.
    
    In exact arithmetic, translating all prices by a constant leaves the second differences unchanged. Multiplying price changes by a positive factor multiplies signal and RMS equally, leaving the normalized ratio unchanged. There is no fixed price-unit threshold as in USI. Binary64 roundoff, underflow or different initial histories can affect these identities numerically.
    
    ## 5. Transfer functions and limits of the lag claim
    
    ### 5.1 Highpass response and poles, derived
    
    With $q=z^{-1}$, define $D_P(q)=1-c_{2,P}q-c_{3,P}q^2$. The highpass recurrence gives
    
    $$H_P(z)=\frac{c_{1,P}(1-z^{-1})^2}{1-c_{2,P}z^{-1}-c_{3,P}z^{-2}}.$$
    
    The two zeros at $z=1$ remove constant and linear-ramp components with aligned zero highpass initialization. The denominator factors into poles
    
    $$z_{1,2}=a_1 e^{\pm j\theta}.$$
    
    For finite positive period in exact arithmetic their radius $a_1$ is below one. The derived e-folding transient scale is $P/(\sqrt2\pi)$ bars. Long periods create longer memory even though only two previous outputs are stored. Extremely large finite periods can lose coefficient resolution in binary64; the fixture periods are moderate and reach 504 for the long highpass.
    
    At zero frequency, $H_P(1)=0$. At Nyquist, $z=-1$, the chosen coefficient gives
    
    $$H_P(-1)=\frac{4c_{1,P}}{1+c_{2,P}-c_{3,P}}=1.$$
    
    ### 5.2 Bandpass difference, derived
    
    The raw signal transfer function is
    
    $$\boxed{B(z)=H_{WE}(z)-H_E(z).}$$
    
    Putting the difference over a common denominator gives
    
    $$\boxed{B(z)=\frac{(1-q)^2\left[c_{1,WE}D_E(q)-c_{1,E}D_{WE}(q)\right]}
    {D_{WE}(q)D_E(q)},\qquad q=z^{-1}.}$$
    
    This combines two second-order responses and generally has a fourth-order denominator. It is not the same transfer as a two-filter cascade. It has $B(1)=0$ because both paths have a double zero at DC, and $B(-1)=0$ because their unit Nyquist gains cancel. Between those extremes its gain and phase depend on both edge periods and width.
    
    The prerequisite April 2024 article describes UltimateSmoother as
    
    $$H_{\mathrm{US},P}(z)=1-\frac{c_{1,P}(1-2z^{-1}+z^{-2})}
    {1-c_{2,P}z^{-1}-c_{3,P}z^{-2}},$$
    
    with closed form
    
    $$H_{\mathrm{US},P}(z)=\frac{(1-c_{1,P})+(2c_{1,P}-c_{2,P})z^{-1}
    -(c_{1,P}+c_{3,P})z^{-2}}{1-c_{2,P}z^{-1}-c_{3,P}z^{-2}}.$$
    
    Consequently, the derived identity $B(z)=H_{\mathrm{US},E}(z)-H_{\mathrm{US},WE}(z)$ is another way to understand the cancellation. The master directly computes the article's two highpasses, preserving its arithmetic and zero highpass startup; it does not depend on another module's smoother implementation.
    
    ### 5.3 Phase, group delay and normalization
    
    For a raw bandpass sinusoidal component $e^{j\omega t}$, response amplitude is $|B(e^{j\omega})|$ and phase shift is $\arg B(e^{j\omega})$. Group delay is
    
    $$\tau_g(\omega)=-\frac{d}{d\omega}\arg B(e^{j\omega}).$$
    
    The source's "no lag" phrasing describes close alignment seen in its example charts. Phase is not exactly zero at all retained frequencies, and a causal filter does not reveal arbitrary future turning points. The nonlinear changing RMS denominator can further alter amplitudes and the timing of peaks. The fully normalized oscillator has no single linear time-invariant transfer function. A decaying raw signal can remain visibly nonzero after normalization because its RMS is also decaying; raw high-frequency rejection and final normalized amplitude are distinct properties.
    
    The article recommends Bandwidth at least 1.4 and says there is no desired upper limit. Wider spacing changes the frequency interval rather than imposing a longer rolling normalization window. The default 2 gives a useful octave separation. Minimum-width cases test the algebra; they are not evidence of better trading performance.
    
    ## 6. Parameters, output contract and standalone priming
    
    | Parameter | Shortcut | Default | Accepted values | Meaning |
    |---|---|---:|---|---|
    | `band_edge` | `BE` | 20.0 | Finite real number at least 1 | Critical period of HP2, in bars. |
    | `bandwidth` | `BW` | 2.0 | Finite real ratio at least 1.4 | Multiplier setting HP1 period to band_edge times bandwidth. |
    
    The product must remain finite. Fractional periods and widths are supported because both only set coefficients. BandEdge 1 is an algebraic boundary below the two-bar Nyquist wavelength, not a recommended interpretation of market cycles. The source gives no BandEdge minimum; this API adopts the minimum of one shown in supplied platform controls and enforces the article's minimum recommended width. There is no artificial upper cap, subject to finite-precision resolution.
    
    RMS length is fixed at **100**, not an extra indicator parameter. The `RootMeanSquare` helper accepts an integer window for direct unit verification, but `UltimateOscillator` always constructs it with 100. Changing that normalization window would define a separate variant.
    
    `update(close)` consumes one finite close and returns one float. `band_edge` and `bandwidth` are read-only. `reset()` clears both highpass histories, their counts, the RMS ring and persistent results. Invalid NaN/infinite input is rejected before the composite advances. Zero and negative price values are valid. Ordinary price-scale inputs are the tested domain; extreme finite magnitudes can overflow intermediate arithmetic and are rejected by the helpers or generator.
    
    ### 6.1 Full-window priming
    
    The source chart code can reference historical signal values that are unavailable before the first fixture sample. This master does not invent missing prehistory or pad a partial RMS with additional zeros. It consumes every bar into both highpasses and stores each actual signal square. Its real first three signal zeros count as valid observations.
    
    For indices $0\leq t<99$, normalized output is NaN, while internal highpasses and squared-signal history keep advancing. At index 99 the first complete 100-sample RMS is calculated; there are 153 primed outputs in each 252-value fixture. **`warmup_bars=99`**, and **`is_primed` first becomes true after update 100**. Even a completely zero record is unprimed before that complete window; its first primed oscillator is zero.
    
    Returning NaN before priming does not store NaN in the persistent RMS or oscillator. Both remain internally initialized to zero until complete-window calculations begin. This avoids contaminating valid future state. Priming depends on the fixed normalization window, not BandEdge or the long highpass period; BandEdge 252 still primes on sample 100.
    
    Additional chart history, truncated constants, a fourth highpass startup zero, a partial-window denominator or immediate normalization will change early values. Numeric parity means the article's expressions with the explicit full-precision constants and standalone full-window policy. No equality to every platform's mutually different history initialization is assumed.
    
    ### 6.2 Ring-buffer and streaming flow
    
    After inserting a square, let `next` be the next write index in a full ring of length $N=100$. The newest-to-oldest index is
    
    $$i_k=(\mathrm{next}-1-k)\bmod100,\qquad k=0,\ldots,99.$$
    
    Python modulo yields nonnegative indices. For languages with negative remainders or unsigned indices, use `(next+100-1-k)%100` or decrement with explicit wrap at zero. The ring fills incrementally and begins overwriting the oldest square once full.
    
    ```mermaid
    flowchart TD
        A[Observe a finite close] --> L[Update long highpass once]
        A --> S[Update short highpass once]
        L --> D[Signal equals long highpass minus short highpass]
        S --> D
        D --> I[Square signal and insert into RMS ring]
        I --> P{100 actual signal samples available?}
        P -- No --> NA[Return NaN while retaining internal zero-initialized results]
        P -- Yes --> Q[Sum exactly 100 squares newest first]
        Q --> Z{Sum is nonzero?}
        Z -- Yes --> R[RMS equals square root of sum divided by 100]
        Z -- No --> KEEP[Retain previous RMS]
        R --> G{RMS is nonzero?}
        KEEP --> G
        G -- Yes --> O[Oscillator equals signal divided by RMS]
        G -- No --> HOLD[Retain previous oscillator]
        O --> RET[Return scalar oscillator]
        HOLD --> RET
    ```
    
    The highpasses use $O(1)$ time and memory. The RMS helper uses $O(N)$ memory and $O(N)$ time per update to preserve the source's summation order. For the fixed $N=100$ indicator these costs are bounded constants; they do not grow with BandEdge, Bandwidth, or total record length. File-generation arrays are separate tooling and are not part of persistent indicator state.
    
    ## 7. Example usage and interpretation
    
    ```python
    indicator = UltimateOscillator(band_edge=20, bandwidth=2)
    for close in INPUT_CLOSE:
        value = indicator.update(close)
        if indicator.is_primed:
            # Use this scalar now, with no access to later prices.
            pass
    ```
    
    The first five primed default outputs, at indices 99–103, are
    
    ```text
    -2.34550990627494, -2.05180527159966, -1.86873923562469,
    -1.84592000546858, -1.84633187313689
    ```
    
    The article interprets positive oscillator readings as bullish and negative readings as bearish. It proposes detecting turning points when the oscillator's rate of change crosses zero. A one-bar difference would be $\Delta O_t=O_t-O_{t-1}$, and a transition from positive to negative slope marks a discrete local peak once the new bar is observed. No universal instantaneous peak-detection guarantee follows from the example. This master returns only the oscillator; slope, crossings, markers, trades and the plotted zero reference are not extra outputs or configurations.
    
    The code default is (20,2). Several Traders' Tips charts reproduce an example at (30,2), using 30- and 60-bar highpasses. Both cases are included in the confirmed fixture grid. The strategy demonstrations in the tips are contextual examples, not validations of profitability or alternative numeric definitions.
    
    ## 8. Material differences in supplied platform code
    
    | Source | Relevant behavior | Master choice |
    |---|---|---|
    | TASC, Mesa, TradeStation | Two highpasses; first three standalone outputs zero; 100-term signal RMS; conditional RMS and final results; printed coefficients. | Numeric algorithm authority with full-precision constants and explicit full-window priming. |
    | TradingView | Full pi and sqrt(2), but zero-based recursion begins at bar_index 4, giving four startup zeros. Uses library RMS and returns zero when RMS is zero. Its supplied version directive is written `//version=6`. | First three zeros; preserves source conditionals; does not rely on the library or platform directive. |
    | Python tip | Highpass returns the initial price for the first four samples rather than zero. Uses approximate sqrt(2), numpy/pandas, oldest-first rolling RMS, and unconditional division. The extracted script also references plotting/EMA helpers not defined in that file. | Standard library only; article's zero highpass initialization and guarded normalization; independent source-expression oracle. |
    | NinjaTrader RMS | Loops to `Math.Min(CurrentBar,Length)` rather than requiring a full window; uses fixed Length denominator and different early plot-state conventions. | Exactly 100 actual samples before output, then all 100 terms. |
    | RealTest | Same zero highpass recursion from one-based bar 4; default BandEdge 30; unconditional signal/RMS division. | Code default 20 and both source conditionals; (30,2) separately tested. |
    | MetaStock | Its supplied RMS uses `Sum(C*C,100)` of CLOSES, not signal squares. | RMS of the raw highpass difference, as in the article. |
    | Zorro | Cosine uses `1.414*PI/2/Period`, half the article's corresponding radian rotation; uses platform series seeding and `fix0(RMS)` unguarded normalization. | Matched full-precision exponent/cosine angle, zero highpass startup, explicit RMS/output guards. |
    | Wealth-Lab, NeuroShell, Excel | Built-ins, external DLL integration or workbook plots. | Contextual implementations; no assumption of identical implicit state or initialization. |
    
    The supplied tips are not mutually numerically equivalent. Using their names without checking coefficients, startup, window inputs and denominator policies is insufficient to reproduce this reference.
    
    ## 9. Confirmed reference cases
    
    The user confirmed all **16 cases** before output generation, below the limit of 64 combinations. Every case starts a fresh filter, consumes the 252 shared INPUT_CLOSE values, and produces one array with exactly 99 leading NaNs followed by 153 finite normalized values.
    
    | Python array | BandEdge | Bandwidth | What it tests |
    |---|---:|---:|---|
    | `EXPECTED_BE20_BW2` | 20 | 2 | Article default: twenty-bar short edge and forty-bar long edge, one octave apart. |
    | `EXPECTED_BE1_BW2` | 1 | 2 | Minimum band edge: algebraic boundary below the two-bar Nyquist wavelength. |
    | `EXPECTED_BE2_BW2` | 2 | 2 | Two-bar band edge: shortest Nyquist-scale short highpass. |
    | `EXPECTED_BE3_BW2` | 3 | 2 | Three-bar band edge: very short parallel highpass periods. |
    | `EXPECTED_BE5_BW2` | 5 | 2 | Short band edge: rapid signal response after the zero-output startup. |
    | `EXPECTED_BE10_BW2` | 10 | 2 | Intermediate short band edge: ten- and twenty-bar highpasses. |
    | `EXPECTED_BE20_5_BW2` | 20.5 | 2 | Fractional band edge: preserve coefficient periods without integer truncation. |
    | `EXPECTED_BE30_BW2` | 30 | 2 | Article chart and Traders Tips example: thirty- and sixty-bar highpasses. |
    | `EXPECTED_BE60_BW2` | 60 | 2 | Longer band edge: sixty- and one-hundred-twenty-bar highpasses. |
    | `EXPECTED_BE100_BW2` | 100 | 2 | Band edge equals the fixed RMS window while filter and RMS state remain separate. |
    | `EXPECTED_BE252_BW2` | 252 | 2 | Full-record band edge: long pole memory but priming still takes exactly one hundred bars. |
    | `EXPECTED_BE20_BW1_4` | 20 | 1.4 | Minimum recommended bandwidth: closely spaced twenty- and twenty-eight-bar edges. |
    | `EXPECTED_BE20_BW1_5` | 20 | 1.5 | Fractional bandwidth: twenty- and thirty-bar edges without ratio truncation. |
    | `EXPECTED_BE20_BW3` | 20 | 3 | Moderately wide band: twenty- and sixty-bar edges. |
    | `EXPECTED_BE20_BW4` | 20 | 4 | Two-octave band: twenty- and eighty-bar edges. |
    | `EXPECTED_BE20_BW8` | 20 | 8 | Three-octave band: twenty- and one-hundred-sixty-bar edges. |
    
    Before each array, the first comment is the exact table's "What it tests" text and the second states `band_edge=<value>, bandwidth=<value>`. The parameter shortcuts are `BE` and `BW`; floating-point decimal separators become underscores.
    
    | Language | Fractional-bandwidth example | NaN spelling |
    |---|---|---|
    | Python | `EXPECTED_BE20_BW1_4 = [...]` | `math.nan` |
    | Go | `var expectedBE20_BW1_4 = []float64{...}` | `math.NaN()` |
    | TypeScript | `export const expectedBE20_BW1_4: number[] = [...];` | `NaN` |
    | Rust | `pub fn expected_be20_bw1_4() -> Vec<f64>` | `f64::NAN` |
    | Zig | `pub fn expectedBE20_BW1_4() [252]f64` | `nan` |
    
    Go package name is `ultimateoscillator`, with `import "math"`. Zig retains `const math = @import("std").math;` and `const nan = math.nan(f64);` at the top. Rust preserves the copied input functions inside their existing `#[cfg(test)] pub mod testdata`, while expected functions are appended at file scope. All copied OHLC input values and input declaration names are retained; this indicator uses only INPUT_CLOSE.
    
    ## 10. Reproduction, precision and validation
    
    From this folder:
    
    ```bash
    python3 ultimate-oscillator.py
    python3 ultimate-oscillator.py --generate-reference-data
    python3 -m unittest discover -p 'test_ultimate_oscillator.py' -v
    ```
    
    The `__main__` embeds the exact 252 shared closes and demonstrates one update per bar. Without a generation flag it prints the first five primed default values and the confirmed cases. Generation writes Python expected arrays first, reloads the written values, verifies all names and 252-element lengths, checks the exact NaN prefix and finite suffix, and verifies the 15-digit serialization. The other four files are rendered from those written Python values with identical comments, not recalculated by another implementation.
    
    Repeated generation replaces only marked expected-data sections, preserving all copied inputs and preventing duplicate arrays. The class and helpers are self-contained; Python AST parsing, file generation and CLI helpers are tooling that need not be ported.
    
    Compute in IEEE-754 binary64: Go float64, Rust/Zig f64, TypeScript number. Use full-precision standard pi and sqrt(2), preserve multiplication/addition order, and do not round persistent state. Serialization uses `.15g`, giving **15 significant digits**, not 15 digits after the decimal point. A suitable fixture comparison tolerance is `rel_tol=5e-13, abs_tol=5e-13` for these data. Compare NaNs by classification rather than equality. Forced fused operations, reassociation or different library implementations can change last bits.
    
    The tests independently evaluate extracted article highpass and RMS expressions under the documented precision and initialization policies. They also test analytic zero and ramp behavior, frequency-domain response, exact warmup, source conditional persistence, fractional parameters, reset, causal prefixes, nonfinite input rejection, all written reference values and every translated comment and literal. Source-expression checks need the original article path in this repository; the master, mathematical document and fixtures are self-contained for conversion elsewhere.
    
    Verification completed on 2026-10-16: all **17 Python tests** passed, including independent source-expression comparisons for all 16 confirmed cases, analytic frequency response, exact 99-bar warmup, both conditional assignments, and every translated value and comment. Native Go, Rust and Zig fixture validators passed; TypeScript execution through Node checked all 16 arrays against the written Python values. Every expected array contains 252 values with 99 leading NaNs and 153 finite outputs. All five fixture files regenerated byte-for-byte identically.
    
    ## 11. References and BibTeX
    
    1. Ehlers, John F. (2025). *The Ultimate Oscillator*. Technical Analysis of Stocks & Commodities, 43(4), 8–13, April. [Article](https://technical.traders.com/archive/article.asp?file=\V43\C04\945EHLE.pdf).
    2. Ehlers, John F. *The Ultimate Oscillator*. Mesa Software. [Paper](https://www.mesasoftware.com/papers/The%20Ultimate%20Oscillator.pdf). Publication date is not established in the supplied text; transcription bibliography says 2026.
    3. Technical Analysis, Inc. (2025). *Traders' Tips — April 2025: The Ultimate Oscillator*. [Tips](https://www.traders.com/Documentation/FEEDbk_docs/2025/04/TradersTips.html), including the platform code, Python notebook and comparisons linked in Section 1.
    4. Ehlers, John F. (2024). *The Ultimate Smoother*. Technical Analysis of Stocks & Commodities, 42(4), 8–15, April. [Article](https://technical.traders.com/archive/article.asp?file=\V42\C04\778EHLE.pdf).
    5. Ehlers, John F. (2024). *The Ultimate Smoother*. Mesa Software. [Paper](https://www.mesasoftware.com/papers/UltimateSmoother.pdf). Year follows the supplied transcription.
    6. Ehlers, John F. (2014). *Predictive And Successful Indicators*. Technical Analysis of Stocks & Commodities, volume 32, January. Further reading cited by April 2025.
    7. Ehlers, John F. (2004). *Cybernetic Analysis for Stocks and Futures*. John Wiley & Sons. Further-reading book; no chapter supplied.
    8. Ehlers, John F. (2013). *Cycle Analytics for Traders*. John Wiley & Sons. Further-reading book; no chapter supplied.
    9. Ehlers, John F. (2021). *A Technical Description of Market Data for Traders*. Technical Analysis of Stocks & Commodities, volume 39, May. Further reading cited by April 2025.
    10. McAllister, Ron (2025). *UltimateOscillator.xlsm*. Workbook accompanying the Excel Traders' Tip. [Workbook](https://www.traders.com/Documentation/FEEDbk_docs/2025/04/images/code/UltimateOscillator.xlsm).
    
    ```bibtex
    @article{ehlers2025ultimateOscillator,
      author = {Ehlers, John F.}, title = {The Ultimate Oscillator},
      journal = {Technical Analysis of Stocks \& Commodities},
      volume = {43}, number = {4}, pages = {8--13}, year = {2025}, month = apr,
      url = {https://technical.traders.com/archive/article.asp?file=\V43\C04\945EHLE.pdf}
    }
    @misc{ehlersMesaUltimateOscillator,
      author = {Ehlers, John F.}, title = {The Ultimate Oscillator},
      howpublished = {Mesa Software},
      url = {https://www.mesasoftware.com/papers/The%20Ultimate%20Oscillator.pdf},
      note = {Publication date not established; supplied transcription bibliography lists 2026}
    }
    @misc{tradersTips2025apr,
      author = {{Technical Analysis, Inc.}},
      title = {Traders' Tips --- April 2025: The Ultimate Oscillator},
      year = {2025}, month = apr,
      url = {https://www.traders.com/Documentation/FEEDbk_docs/2025/04/TradersTips.html}
    }
    @article{ehlers2024ultimateSmoother,
      author = {Ehlers, John F.}, title = {The Ultimate Smoother},
      journal = {Technical Analysis of Stocks \& Commodities},
      volume = {42}, number = {4}, pages = {8--15}, year = {2024}, month = apr,
      url = {https://technical.traders.com/archive/article.asp?file=\V42\C04\778EHLE.pdf}
    }
    @misc{ehlers2024mesaUltimateSmoother,
      author = {Ehlers, John F.}, title = {The Ultimate Smoother},
      year = {2024}, howpublished = {Mesa Software},
      url = {https://www.mesasoftware.com/papers/UltimateSmoother.pdf},
      note = {Year follows supplied transcription}
    }
    @article{ehlers2014predictiveIndicators,
      author = {Ehlers, John F.}, title = {Predictive And Successful Indicators},
      journal = {Technical Analysis of Stocks \& Commodities},
      volume = {32}, year = {2014}, month = jan
    }
    @book{ehlers2004cyberneticAnalysis,
      author = {Ehlers, John F.}, title = {Cybernetic Analysis for Stocks and Futures},
      publisher = {John Wiley \& Sons}, year = {2004}
    }
    @book{ehlers2013cycleAnalytics,
      author = {Ehlers, John F.}, title = {Cycle Analytics for Traders},
      publisher = {John Wiley \& Sons}, year = {2013}
    }
    @article{ehlers2021marketData,
      author = {Ehlers, John F.}, title = {A Technical Description of Market Data for Traders},
      journal = {Technical Analysis of Stocks \& Commodities},
      volume = {39}, year = {2021}, month = may
    }
    @misc{mcallister2025ultimateOscillatorWorkbook,
      author = {McAllister, Ron}, title = {UltimateOscillator.xlsm},
      year = {2025}, month = apr,
      howpublished = {Workbook accompanying the Excel Traders' Tip},
      url = {https://www.traders.com/Documentation/FEEDbk_docs/2025/04/images/code/UltimateOscillator.xlsm}
    }
    ```
    ✓ • 0ms

## Activity

    $ git status --short; rg --files --hidden notes readme -g AGENTS.md; ls -la notes/indicators/john-ehlers/ultimate-oscillator/; ls readme/indicators/john-ehlers/ultimate-oscillator; cd notes/indicators/shared/skills/indicator-description; wc -l references/*.md; cat templates/description-plan.md references/{research,bibliography}.md
    ls: cannot access 'notes/indicators/john-ehlers/ultimate-oscillator/': No such file or directory
    description.md
       51 references/bibliography.md
       29 references/description-structure.md
       57 references/frequency-response.md
       43 references/illustration-planning.md
       84 references/indicator-study.md
       33 references/mathematics.md
       24 references/quality-review.md
       40 references/research.md
       30 references/step-response.md
       55 references/synthetic-data.md
       29 references/writing-style.md
      475 total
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
    ✓ • 0ms

## Activity

    $ cd notes/indicators/shared/skills/indicator-description; tail -16 references/research.md; head -21 references/bibliography.md; cat references/{description-structure,writing-style}.md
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
    ✓ • 0ms

## Activity

    $ cd notes/indicators/shared/skills/indicator-description; cat references/description-structure.md references/mathematics.md; sed -n '15,22p' references/bibliography.md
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
    3. Verify DOI metadata through Crossref, DataCite or the publisher and follow the resolver to check title and authors. Prefer a verified DOI to a database search link. A missing DOI is preferable to a plausible invention. Use an optional book preview only when it is for the correct edition.
    4. For public implementations identify the creator or handle, original posting date, platform, version, source file, stable URL and modification or fork status. Cite a post rather than the forum home, a script rather than a search page, and a commit or tagged release rather than a moving branch. MQL5, TradingView Pine scripts and forum discussions are useful evidence of practice, not automatic evidence of historical priority or correctness.
    5. Open each link and inspect its destination. A redirect, login screen, soft 404 or unrelated PDF is not verification. Distinguish metadata checked from full text read. Record actual access dates in `urldate` for online records; do not fabricate dates. A paywalled abstract may verify a title, not an unseen derivation. If offline, use verifiable local evidence, flag unresolved items and remove claims that depend on them.
    6. Deduplicate by DOI, then by work, edition, year and author. Keep materially different versions separate. Match every in-text citation to a reference and BibTeX key, and every listed entry to a real use. Avoid padding with unused sources. Cite technical claims where made. Cite brief direct quotations with a page or section/paragraph locator; otherwise paraphrase and identify the source.
    
    ## BibTeX conventions
    
    Use [the commented field patterns](../templates/references.bib) as guidance. Replace all instructional text and omit unknown optional fields. Prefer broadly compatible `@book`, `@article`, `@incollection`, `@inproceedings`, `@techreport` and `@misc` entries. Use `@misc` with `howpublished`, `note` and `url` for posts, software or scripts when classic BibTeX compatibility matters.
    ✓ • 0ms

## Activity

    $ cd notes/indicators/shared/skills/indicator-description; cat references/illustration-planning.md examples/oscillator-plan.md; head -9 references/mathematics.md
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
    # Mathematics of a reproducible specification
    
    Introduce the operation in words. Define symbols before using them. Use `$...$` inline and `$$` on separate lines around display equations, with blank lines outside. Keep TeX portable; avoid custom macros and raw HTML around mathematics. Label only equations the reader must find again. Render-check subscripts, minus signs, vertical bars in tables, aligned equations and units.
    
    ## A derivation, not a transcription
    
    Set $t$ to a sample index, $x_t$ to the chosen input and $y_t$ to an output. State whether the latest sample is included. Give the batch definition when useful, derive the streaming recurrence, then identify its initial conditions. Explain what each algebraic step buys. Match the actual code's seed, finite window, rounding, clipping and exceptional branches. Separate a steady-state approximation from an exact finite-history result.
    
    For example, an equally weighted trailing mean of length $N$ has
    ✓ • 0ms

## Activity

    $ sed -n '1,80p' readme/indicators/john-ehlers/ultimate-oscillator/description.md; rg --files ts/indicators go/indicators py/indicators rs/src/indicators zig/src/indicators | rg -i 'ultimate.?oscillator'; ls notes/indicators/john-ehlers/ | tail -30; ls -d ../znote*/inputs/john-ehlers/prepared-for-conversion/ultimate-oscillator/
    # Ultimate Oscillator: research prototype master reference
    
    John F. Ehlers' April 2025 Ultimate Oscillator uses two parallel second-order highpass filters with different critical periods. Subtracting the short-period highpass from the long-period highpass cancels their shared high-frequency response and leaves a bandpass signal. Dividing that signal by its 100-bar root mean square (RMS) produces a dimensionless oscillator in approximate standard-deviation units.
    
    The standalone, standard-library-only Python master consumes one close at a time and returns one scalar normalized oscillator. It follows the article and matching TradeStation expressions with the user's established **full-precision pi and square root of two** preference. Its first three internal highpass outputs are zero. Its first **99 final outputs are NaN**, because no prior signal history is supplied and normalization requires a complete 100-sample RMS window. Both source conditional assignments, for RMS and for the normalized oscillator, are preserved.
    
    This is Ehlers' two-highpass oscillator, published in 2025. The similarly named classic Ultimate Oscillator based on buying pressure and multiple true-range windows uses a different formula and is not implemented here.
    
    ## 1. Sources, authority and scope
    
    - [April 2025 TASC article](../../tasc/2025-04-the-ultimate-oscillator/content.md), *The Ultimate Oscillator*, John F. Ehlers, Technical Analysis of Stocks & Commodities, 43(4), pages 8–13.
    - [Mesa paper](../../tasc/2025-04-the-ultimate-oscillator/mesa/content.md), *The Ultimate Oscillator*, with the same indicator, highpass and RMS listings. The supplied transcription's bibliography lists 2026; the paper text itself does not establish that publication date. April 2025 is the magazine date, and the Mesa record's metadata discrepancy is retained in its BibTeX note.
    - [April 2025 Traders' Tips](../../tasc/2025-04-the-ultimate-oscillator/tips/tips.md) and [TradeStation functions and indicator](../../tasc/2025-04-the-ultimate-oscillator/tips/TradeStation_UltimateOscillator.els), which match the three source formulas and serve as the composite numeric authority.
    - Comparison implementations: [TradingView](../../tasc/2025-04-the-ultimate-oscillator/tips/TradingView_UltimateOscillator.pine), [NinjaTrader oscillator](../../tasc/2025-04-the-ultimate-oscillator/tips/ninja-trader/EhlersUltimateOscillator.cs), [NinjaTrader highpass](../../tasc/2025-04-the-ultimate-oscillator/tips/ninja-trader/HighPassFilter.cs), [NinjaTrader RMS](../../tasc/2025-04-the-ultimate-oscillator/tips/ninja-trader/RMS.cs), [MetaStock](../../tasc/2025-04-the-ultimate-oscillator/tips/MetaStock_UltimateOscillator.txt), [RealTest](../../tasc/2025-04-the-ultimate-oscillator/tips/RealTest_UltimateOscillator.rts), [Zorro](../../tasc/2025-04-the-ultimate-oscillator/tips/Zorro_UltimateOscillator.c), [Python tip](../../tasc/2025-04-the-ultimate-oscillator/tips/Python_UltimateOscillator.py), its [notebook](../../tasc/2025-04-the-ultimate-oscillator/tips/apr_2025_ultimate_oscillator_final.ipynb), and the [Excel workbook](../../tasc/2025-04-the-ultimate-oscillator/tips/UltimateOscillator.xlsm). Their differences are documented below. No workbook macros or network data downloads are run as a numeric oracle.
    - [April 2024 Ultimate Smoother article](../../tasc/2024-04-the-ultimate-smoother/content.md) and [Mesa paper](../../tasc/2024-04-the-ultimate-smoother/mesa/content.md), cited by the oscillator article for its cancellation-filter foundation.
    
    No book chapter is supplied. The books and earlier articles cited in the further-reading list are included in the bibliography, without attributing unprovided chapter formulas to them. The complete mathematics present in the three supplied oscillator code listings is expanded into equations here. Transfer-function, pole, delay and scaling identities beyond those listings are explicitly mathematical derivations; the related UltimateSmoother transfer functions come from the April 2024 source.
    
    ## 2. Basic principles and physical analogies
    
    ### 2.1 Frequency and critical wavelength
    
    A bar is one sample. For frequency $f$ in cycles per bar, critical wavelength or period $P$ in bars and angular frequency $\omega$,
    
    $$P=\frac1f,\qquad \omega=2\pi f=\frac{2\pi}{P}.$$
    
    The Nyquist frequency is one-half cycle per bar, corresponding to a two-bar wavelength. A lowpass preserves slow components; a highpass rejects slow components and preserves fast ones. A bandpass suppresses both very slow and very fast components while retaining an intermediate frequency range. Critical periods describe gradual transition regions, not exact brick-wall edges or required counts of historical prices.
    
    The master uses `band_edge = E` and `bandwidth = W`. The two highpass periods are
    
    $$P_1=WE,\qquad P_2=E.$$
    
    The first period is longer and its critical frequency is lower. The second period is shorter and its critical frequency is higher. The rough retained frequency interval is between $1/(WE)$ and $1/E$, or wavelengths between $E$ and $WE$. Width is a **dimensionless ratio**, not an additive number of bars. In octave units the edge separation is $\log_2 W$: $W=2$ gives one octave, $W=4$ two, and $W=8$ three.
    
    ### 2.2 Inductors, capacitors and damped memory
    
    Ehlers explains the design through analog filters that separate bass and treble using inductors and capacitors. Physical electric and magnetic fields take time to build up and decay. The standard stored-energy formulas, included for this analogy, are
    
    $$E_C=\frac12CV^2,\qquad E_L=\frac12LI^2.$$
    
    Larger low-frequency reactive components resemble a woofer handling slow sound cycles, while smaller high-frequency components resemble a tweeter. In the digital filter, previous outputs supply damped state rather than physical stored energy. No capacitor, inductor or energy simulation is part of the price calculation. The analogy motivates reducing delay by cancelling unwanted signal components rather than making the whole input pass through a long averaging process.
    
    ### 2.3 Parallel cancellation
    
    Both highpasses read the same close. At very low frequency both outputs vanish. At very high frequency they both approach the input, so their difference vanishes. Between their critical frequencies the longer-period highpass passes components that the shorter-period highpass still suppresses, producing the intermediate-band response.
    
    ```mermaid
    flowchart LR
        C[Current close and price history] --> HP1[Highpass with period Bandwidth times BandEdge]
        C --> HP2[Highpass with period BandEdge]
        HP1 --> SUB[HP1 minus HP2]
        HP2 --> SUB
        SUB --> S[Raw bandpass signal]
        S --> RMS[100-bar signal RMS]
        S --> DIV[Signal divided by RMS]
        RMS --> DIV
        DIV --> O[Normalized Ultimate Oscillator]
    ```
    
    The paths are parallel, not a cascade. Running a second highpass on HP1's output, or substituting a lowpass/EMA, changes the filter. Subtraction order also matters: `HP1 - HP2` determines the sign of every oscillator value.
    
    ## 3. Complete highpass calculation from the sources
    
    ### 3.1 Literal coefficients in TASC, Mesa and TradeStation
    
    For each critical period $P$, the source calculates
    
    $$a_1=\exp\!\left(-\frac{1.414\times3.14159}{P}\right),$$
    
    $$b_1=2a_1\cos\!\left(\frac{1.414\times180}{P}\text{ degrees}\right),$$
    
    $$c_2=b_1,\qquad c_3=-a_1^2,\qquad c_1=\frac{1+c_2-c_3}{4}.$$
    
    EasyLanguage cosine uses degrees. Its conversion to radians implicitly uses full pi, whereas the source exponential uses the printed pi approximation. Using one truncated-pi radian angle for both operations is not identical to evaluating that literal degree-based listing.
    
    ### 3.2 Full-precision reference coefficients
    
    The established user preference replaces the truncated constants with the mathematical constants. The master calculates a single radian angle:
    
    $$\boxed{\theta=\frac{\sqrt2\,\pi}{P},\qquad a_1=e^{-\theta},\qquad
    zig/src/indicators/larry_williams/ultimate_oscillator/testdata.zig
    ts/indicators/larry-williams/ultimate-oscillator/output.ts
    zig/src/indicators/larry_williams/ultimate_oscillator/ultimate_oscillator.zig
    ts/indicators/larry-williams/ultimate-oscillator/ultimate-oscillator.spec.ts
    ts/indicators/larry-williams/ultimate-oscillator/testdata.ts
    ts/indicators/larry-williams/ultimate-oscillator/params.ts
    ts/indicators/larry-williams/ultimate-oscillator/ultimate-oscillator.ts
    rs/src/indicators/larry_williams/ultimate_oscillator/ultimate_oscillator.rs
    rs/src/indicators/larry_williams/ultimate_oscillator/testdata.rs
    rs/src/indicators/larry_williams/ultimate_oscillator/mod.rs
    rs/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.rs
    rs/src/indicators/john_ehlers/ultimate_oscillator/testdata.rs
    rs/src/indicators/john_ehlers/ultimate_oscillator/mod.rs
    py/indicators/larry_williams/ultimate_oscillator/test_testdata.py
    py/indicators/larry_williams/ultimate_oscillator/test_ultimate_oscillator.py
    py/indicators/larry_williams/ultimate_oscillator/ultimate_oscillator.py
    py/indicators/larry_williams/ultimate_oscillator/output.py
    py/indicators/larry_williams/ultimate_oscillator/__init__.py
    py/indicators/larry_williams/ultimate_oscillator/params.py
    zig/src/indicators/john_ehlers/ultimate_oscillator/testdata.zig
    zig/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.zig
    py/indicators/john_ehlers/ultimate_oscillator/test_testdata.py
    py/indicators/john_ehlers/ultimate_oscillator/test_ultimate_oscillator.py
    py/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.py
    py/indicators/john_ehlers/ultimate_oscillator/output.py
    py/indicators/john_ehlers/ultimate_oscillator/__init__.py
    py/indicators/john_ehlers/ultimate_oscillator/params.py
    go/indicators/larrywilliams/ultimateoscillator/output.go
    go/indicators/larrywilliams/ultimateoscillator/ultimateoscillator.go
    go/indicators/larrywilliams/ultimateoscillator/ultimateoscillator_test.go
    go/indicators/larrywilliams/ultimateoscillator/testdata_test.go
    go/indicators/larrywilliams/ultimateoscillator/output_test.go
    go/indicators/larrywilliams/ultimateoscillator/params.go
    go/indicators/johnehlers/ultimateoscillator/output.go
    go/indicators/johnehlers/ultimateoscillator/ultimateoscillator.go
    go/indicators/johnehlers/ultimateoscillator/ultimateoscillator_test.go
    go/indicators/johnehlers/ultimateoscillator/testdata_test.go
    go/indicators/johnehlers/ultimateoscillator/output_test.go
    go/indicators/johnehlers/ultimateoscillator/params.go
    ts/indicators/john-ehlers/ultimate-oscillator/output.ts
    ts/indicators/john-ehlers/ultimate-oscillator/ultimate-oscillator.spec.ts
    ts/indicators/john-ehlers/ultimate-oscillator/testdata.ts
    ts/indicators/john-ehlers/ultimate-oscillator/params.ts
    ts/indicators/john-ehlers/ultimate-oscillator/ultimate-oscillator.ts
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
    ultimate-smoother
    ../znote/inputs/john-ehlers/prepared-for-conversion/ultimate-oscillator/
    ✓ • 0ms

## Activity

    $ sed -n '30,37p;80,199p' readme/indicators/john-ehlers/ultimate-oscillator/description.md
    
    $$P_1=WE,\qquad P_2=E.$$
    
    The first period is longer and its critical frequency is lower. The second period is shorter and its critical frequency is higher. The rough retained frequency interval is between $1/(WE)$ and $1/E$, or wavelengths between $E$ and $WE$. Width is a **dimensionless ratio**, not an additive number of bars. In octave units the edge separation is $\log_2 W$: $W=2$ gives one octave, $W=4$ two, and $W=8$ three.
    
    ### 2.2 Inductors, capacitors and damped memory
    
    Ehlers explains the design through analog filters that separate bass and treble using inductors and capacitors. Physical electric and magnetic fields take time to build up and decay. The standard stored-energy formulas, included for this analogy, are
    $$\boxed{\theta=\frac{\sqrt2\,\pi}{P},\qquad a_1=e^{-\theta},\qquad
    c_2=2a_1\cos\theta,\qquad c_3=-a_1^2,\qquad c_1=\frac{1+c_2-c_3}{4}.}$$
    
    `PI = math.pi` and `SQRT_TWO = math.sqrt(2.0)` are computed in binary64. Other languages should use their standard pi constant and square-root function. These substitutions preserve filter design and source recurrence but slightly change results relative to the literal constants. All fixtures and independent oracle calculations use this same explicit policy.
    
    ### 3.3 Recurrence, signs and startup
    
    For raw close $C_t$ and the highpass output $h_t(P)$, the complete source recurrence is
    
    $$\boxed{h_t(P)=c_1(C_t-2C_{t-1}+C_{t-2})
    +c_2h_{t-1}(P)+c_3h_{t-2}(P).}$$
    
    The source enables it at one-based `CurrentBar >= 4`. In a standalone zero-based stream,
    
    $$\boxed{h_t(P)=0\quad\text{for }t=0,1,2,}$$
    
    then recurse for $t\geq3$. Raw close histories are still filled on those first three observations. Their output histories contain zero, not the initial prices. The negative coefficient $c_3$ remains multiplied in a written `+ c3 * previous_previous_output` term. Preserve the parenthesized second difference and its arithmetic order.
    
    Each highpass needs only two prior raw inputs, two prior outputs and a count. It consumes every observed close once, independently of final oscillator priming. A zero or negative close is valid. Invalid nonfinite input is rejected before state changes. No synthetic pre-stream price is needed because no recursive formula is evaluated until actual raw histories exist.
    
    ### 3.4 Complete parallel difference
    
    The indicator's source formulas are
    
    $$HP1_t=h_t(WE),\qquad HP2_t=h_t(E),$$
    
    $$\boxed{S_t=HP1_t-HP2_t.}$$
    
    `Signal` in the source means $S_t$. It is in price units and has no fixed amplitude limit before normalization. The article's first three internal signals are exactly zero under the defined standalone initialization.
    
    ## 4. RMS and normalized output: both source conditionals
    
    ### 4.1 Exact 100-term RMS sum
    
    The indicator calls `$RMS(Signal,100)`. Its helper resets `SumSq` and loops **inclusively** from 0 to Length minus 1. With $N=100$,
    
    $$\boxed{Q_t=\sum_{k=0}^{99}S_{t-k}S_{t-k}.}$$
    
    Terms are added newest first, starting from zero. This is a finite rectangular-window sum; it is not an EMA of squares, centered variance, sample variance with denominator 99, or RMS of closes. Store squared signal samples and recompute the sum in this order to match the research reference. A rolling sum or compensated summation can change rounding and is not used here.
    
    The source RMS function only assigns its result when SumSq is nonzero. Its persistent result starts at zero. Thus, for a complete window,
    
    $$\boxed{R_t=\begin{cases}
    \sqrt{Q_t/100},&Q_t\ne0,\\
    R_{t-1},&Q_t=0.
    \end{cases}}$$
    
    On the first computed full window, previous RMS state is zero because earlier unavailable windows were not computed. A later all-zero window retains any prior positive RMS. Setting RMS unconditionally to zero would change that source helper's behavior.
    
    ### 4.2 Conditional final oscillator
    
    The indicator initializes `UltimateOsc(0)` and only assigns it when RMS is nonzero:
    
    $$\boxed{O_t=\begin{cases}
    S_t/R_t,&R_t\ne0,\\
    O_{t-1},&R_t=0,
    \end{cases}\qquad O_{\mathrm{initial}}=0.}$$
    
    The two conditions are distinct. When a full initial window has only zeros, RMS remains zero and the oscillator remains zero. When an all-zero window follows a prior positive RMS, the helper retains that positive RMS and the current signal is zero, so the oscillator becomes **zero by division**, rather than holding a previous nonzero oscillator. A port must preserve both assignments, not just a generalized division guard.
    
    No epsilon, clipping, percentile rank or rescaling to 0–100 is applied. The article's zero plot is a visual reference, not another calculated output. A nonzero divisor is all the final source guard requires.
    
    ### 4.3 RMS versus standard deviation
    
    The article says RMS is synonymous with standard deviation because the raw oscillator has nominal zero mean. For the actual finite window, define $\bar S_t=100^{-1}\sum_{k=0}^{99}S_{t-k}$. The exact identity is
    
    $$\frac1{100}\sum_{k=0}^{99}S_{t-k}^2
    =\frac1{100}\sum_{k=0}^{99}(S_{t-k}-\bar S_t)^2+\bar S_t^2.$$
    
    RMS equals population standard deviation only when the finite-window mean is zero. A bandpass removes the DC component in steady state, but its current finite window can still have a nonzero mean. The source **does not subtract that mean**. Its standard-deviation interpretation is approximate, and no Gaussian probability or confidence-interval guarantee follows from the scaling.
    
    ### 4.4 Range and scale identities, derived
    
    The oscillator is dimensionless and can exceed $\pm1$. For any nonzero current full-window sum, the current squared signal is included, so
    
    $$|O_t|=\frac{|S_t|}{\sqrt{Q_t/100}}\leq\sqrt{100}=10.$$
    
    This is an algebraic window bound, not a typical trading range or an instruction to clamp. All-zero windows give zero or the initialized zero under the preserved source logic. The reference does not assume RSI-like $[-1,1]$ bounds.
    
    In exact arithmetic, translating all prices by a constant leaves the second differences unchanged. Multiplying price changes by a positive factor multiplies signal and RMS equally, leaving the normalized ratio unchanged. There is no fixed price-unit threshold as in USI. Binary64 roundoff, underflow or different initial histories can affect these identities numerically.
    
    ## 5. Transfer functions and limits of the lag claim
    
    ### 5.1 Highpass response and poles, derived
    
    With $q=z^{-1}$, define $D_P(q)=1-c_{2,P}q-c_{3,P}q^2$. The highpass recurrence gives
    
    $$H_P(z)=\frac{c_{1,P}(1-z^{-1})^2}{1-c_{2,P}z^{-1}-c_{3,P}z^{-2}}.$$
    
    The two zeros at $z=1$ remove constant and linear-ramp components with aligned zero highpass initialization. The denominator factors into poles
    
    $$z_{1,2}=a_1 e^{\pm j\theta}.$$
    
    For finite positive period in exact arithmetic their radius $a_1$ is below one. The derived e-folding transient scale is $P/(\sqrt2\pi)$ bars. Long periods create longer memory even though only two previous outputs are stored. Extremely large finite periods can lose coefficient resolution in binary64; the fixture periods are moderate and reach 504 for the long highpass.
    
    At zero frequency, $H_P(1)=0$. At Nyquist, $z=-1$, the chosen coefficient gives
    
    $$H_P(-1)=\frac{4c_{1,P}}{1+c_{2,P}-c_{3,P}}=1.$$
    
    ### 5.2 Bandpass difference, derived
    
    The raw signal transfer function is
    
    $$\boxed{B(z)=H_{WE}(z)-H_E(z).}$$
    
    Putting the difference over a common denominator gives
    
    $$\boxed{B(z)=\frac{(1-q)^2\left[c_{1,WE}D_E(q)-c_{1,E}D_{WE}(q)\right]}
    {D_{WE}(q)D_E(q)},\qquad q=z^{-1}.}$$
    
    This combines two second-order responses and generally has a fourth-order denominator. It is not the same transfer as a two-filter cascade. It has $B(1)=0$ because both paths have a double zero at DC, and $B(-1)=0$ because their unit Nyquist gains cancel. Between those extremes its gain and phase depend on both edge periods and width.
    
    The prerequisite April 2024 article describes UltimateSmoother as
    
    $$H_{\mathrm{US},P}(z)=1-\frac{c_{1,P}(1-2z^{-1}+z^{-2})}
    {1-c_{2,P}z^{-1}-c_{3,P}z^{-2}},$$
    
    with closed form
    
    $$H_{\mathrm{US},P}(z)=\frac{(1-c_{1,P})+(2c_{1,P}-c_{2,P})z^{-1}
    ✓ • 0ms

## Activity

    $ sed -n '38,46p;200,290p' readme/indicators/john-ehlers/ultimate-oscillator/description.md
    
    $$E_C=\frac12CV^2,\qquad E_L=\frac12LI^2.$$
    
    Larger low-frequency reactive components resemble a woofer handling slow sound cycles, while smaller high-frequency components resemble a tweeter. In the digital filter, previous outputs supply damped state rather than physical stored energy. No capacitor, inductor or energy simulation is part of the price calculation. The analogy motivates reducing delay by cancelling unwanted signal components rather than making the whole input pass through a long averaging process.
    
    ### 2.3 Parallel cancellation
    
    Both highpasses read the same close. At very low frequency both outputs vanish. At very high frequency they both approach the input, so their difference vanishes. Between their critical frequencies the longer-period highpass passes components that the shorter-period highpass still suppresses, producing the intermediate-band response.
    
    -(c_{1,P}+c_{3,P})z^{-2}}{1-c_{2,P}z^{-1}-c_{3,P}z^{-2}}.$$
    
    Consequently, the derived identity $B(z)=H_{\mathrm{US},E}(z)-H_{\mathrm{US},WE}(z)$ is another way to understand the cancellation. The master directly computes the article's two highpasses, preserving its arithmetic and zero highpass startup; it does not depend on another module's smoother implementation.
    
    ### 5.3 Phase, group delay and normalization
    
    For a raw bandpass sinusoidal component $e^{j\omega t}$, response amplitude is $|B(e^{j\omega})|$ and phase shift is $\arg B(e^{j\omega})$. Group delay is
    
    $$\tau_g(\omega)=-\frac{d}{d\omega}\arg B(e^{j\omega}).$$
    
    The source's "no lag" phrasing describes close alignment seen in its example charts. Phase is not exactly zero at all retained frequencies, and a causal filter does not reveal arbitrary future turning points. The nonlinear changing RMS denominator can further alter amplitudes and the timing of peaks. The fully normalized oscillator has no single linear time-invariant transfer function. A decaying raw signal can remain visibly nonzero after normalization because its RMS is also decaying; raw high-frequency rejection and final normalized amplitude are distinct properties.
    
    The article recommends Bandwidth at least 1.4 and says there is no desired upper limit. Wider spacing changes the frequency interval rather than imposing a longer rolling normalization window. The default 2 gives a useful octave separation. Minimum-width cases test the algebra; they are not evidence of better trading performance.
    
    ## 6. Parameters, output contract and standalone priming
    
    | Parameter | Shortcut | Default | Accepted values | Meaning |
    |---|---|---:|---|---|
    | `band_edge` | `BE` | 20.0 | Finite real number at least 1 | Critical period of HP2, in bars. |
    | `bandwidth` | `BW` | 2.0 | Finite real ratio at least 1.4 | Multiplier setting HP1 period to band_edge times bandwidth. |
    
    The product must remain finite. Fractional periods and widths are supported because both only set coefficients. BandEdge 1 is an algebraic boundary below the two-bar Nyquist wavelength, not a recommended interpretation of market cycles. The source gives no BandEdge minimum; this API adopts the minimum of one shown in supplied platform controls and enforces the article's minimum recommended width. There is no artificial upper cap, subject to finite-precision resolution.
    
    RMS length is fixed at **100**, not an extra indicator parameter. The `RootMeanSquare` helper accepts an integer window for direct unit verification, but `UltimateOscillator` always constructs it with 100. Changing that normalization window would define a separate variant.
    
    `update(close)` consumes one finite close and returns one float. `band_edge` and `bandwidth` are read-only. `reset()` clears both highpass histories, their counts, the RMS ring and persistent results. Invalid NaN/infinite input is rejected before the composite advances. Zero and negative price values are valid. Ordinary price-scale inputs are the tested domain; extreme finite magnitudes can overflow intermediate arithmetic and are rejected by the helpers or generator.
    
    ### 6.1 Full-window priming
    
    The source chart code can reference historical signal values that are unavailable before the first fixture sample. This master does not invent missing prehistory or pad a partial RMS with additional zeros. It consumes every bar into both highpasses and stores each actual signal square. Its real first three signal zeros count as valid observations.
    
    For indices $0\leq t<99$, normalized output is NaN, while internal highpasses and squared-signal history keep advancing. At index 99 the first complete 100-sample RMS is calculated; there are 153 primed outputs in each 252-value fixture. **`warmup_bars=99`**, and **`is_primed` first becomes true after update 100**. Even a completely zero record is unprimed before that complete window; its first primed oscillator is zero.
    
    Returning NaN before priming does not store NaN in the persistent RMS or oscillator. Both remain internally initialized to zero until complete-window calculations begin. This avoids contaminating valid future state. Priming depends on the fixed normalization window, not BandEdge or the long highpass period; BandEdge 252 still primes on sample 100.
    
    Additional chart history, truncated constants, a fourth highpass startup zero, a partial-window denominator or immediate normalization will change early values. Numeric parity means the article's expressions with the explicit full-precision constants and standalone full-window policy. No equality to every platform's mutually different history initialization is assumed.
    
    ### 6.2 Ring-buffer and streaming flow
    
    After inserting a square, let `next` be the next write index in a full ring of length $N=100$. The newest-to-oldest index is
    
    $$i_k=(\mathrm{next}-1-k)\bmod100,\qquad k=0,\ldots,99.$$
    
    Python modulo yields nonnegative indices. For languages with negative remainders or unsigned indices, use `(next+100-1-k)%100` or decrement with explicit wrap at zero. The ring fills incrementally and begins overwriting the oldest square once full.
    
    ```mermaid
    flowchart TD
        A[Observe a finite close] --> L[Update long highpass once]
        A --> S[Update short highpass once]
        L --> D[Signal equals long highpass minus short highpass]
        S --> D
        D --> I[Square signal and insert into RMS ring]
        I --> P{100 actual signal samples available?}
        P -- No --> NA[Return NaN while retaining internal zero-initialized results]
        P -- Yes --> Q[Sum exactly 100 squares newest first]
        Q --> Z{Sum is nonzero?}
        Z -- Yes --> R[RMS equals square root of sum divided by 100]
        Z -- No --> KEEP[Retain previous RMS]
        R --> G{RMS is nonzero?}
        KEEP --> G
        G -- Yes --> O[Oscillator equals signal divided by RMS]
        G -- No --> HOLD[Retain previous oscillator]
        O --> RET[Return scalar oscillator]
        HOLD --> RET
    ```
    
    The highpasses use $O(1)$ time and memory. The RMS helper uses $O(N)$ memory and $O(N)$ time per update to preserve the source's summation order. For the fixed $N=100$ indicator these costs are bounded constants; they do not grow with BandEdge, Bandwidth, or total record length. File-generation arrays are separate tooling and are not part of persistent indicator state.
    
    ## 7. Example usage and interpretation
    
    ```python
    indicator = UltimateOscillator(band_edge=20, bandwidth=2)
    for close in INPUT_CLOSE:
        value = indicator.update(close)
        if indicator.is_primed:
            # Use this scalar now, with no access to later prices.
            pass
    ```
    
    The first five primed default outputs, at indices 99–103, are
    
    ```text
    -2.34550990627494, -2.05180527159966, -1.86873923562469,
    -1.84592000546858, -1.84633187313689
    ```
    
    The article interprets positive oscillator readings as bullish and negative readings as bearish. It proposes detecting turning points when the oscillator's rate of change crosses zero. A one-bar difference would be $\Delta O_t=O_t-O_{t-1}$, and a transition from positive to negative slope marks a discrete local peak once the new bar is observed. No universal instantaneous peak-detection guarantee follows from the example. This master returns only the oscillator; slope, crossings, markers, trades and the plotted zero reference are not extra outputs or configurations.
    
    The code default is (20,2). Several Traders' Tips charts reproduce an example at (30,2), using 30- and 60-bar highpasses. Both cases are included in the confirmed fixture grid. The strategy demonstrations in the tips are contextual examples, not validations of profitability or alternative numeric definitions.
    
    ## 8. Material differences in supplied platform code
    ✓ • 0ms

## Activity

    $ sed -n '291,337p' readme/indicators/john-ehlers/ultimate-oscillator/description.md; cat ts/indicators/john-ehlers/ultimate-oscillator/{params,ultimate-oscillator}.ts; ls ../znote/inputs/john-ehlers/prepared-for-conversion/ultimate-oscillator/; ls readme/indicators/tasc/2025-04-the-ultimate-oscillator/
    
    | Source | Relevant behavior | Master choice |
    |---|---|---|
    | TASC, Mesa, TradeStation | Two highpasses; first three standalone outputs zero; 100-term signal RMS; conditional RMS and final results; printed coefficients. | Numeric algorithm authority with full-precision constants and explicit full-window priming. |
    | TradingView | Full pi and sqrt(2), but zero-based recursion begins at bar_index 4, giving four startup zeros. Uses library RMS and returns zero when RMS is zero. Its supplied version directive is written `//version=6`. | First three zeros; preserves source conditionals; does not rely on the library or platform directive. |
    | Python tip | Highpass returns the initial price for the first four samples rather than zero. Uses approximate sqrt(2), numpy/pandas, oldest-first rolling RMS, and unconditional division. The extracted script also references plotting/EMA helpers not defined in that file. | Standard library only; article's zero highpass initialization and guarded normalization; independent source-expression oracle. |
    | NinjaTrader RMS | Loops to `Math.Min(CurrentBar,Length)` rather than requiring a full window; uses fixed Length denominator and different early plot-state conventions. | Exactly 100 actual samples before output, then all 100 terms. |
    | RealTest | Same zero highpass recursion from one-based bar 4; default BandEdge 30; unconditional signal/RMS division. | Code default 20 and both source conditionals; (30,2) separately tested. |
    | MetaStock | Its supplied RMS uses `Sum(C*C,100)` of CLOSES, not signal squares. | RMS of the raw highpass difference, as in the article. |
    | Zorro | Cosine uses `1.414*PI/2/Period`, half the article's corresponding radian rotation; uses platform series seeding and `fix0(RMS)` unguarded normalization. | Matched full-precision exponent/cosine angle, zero highpass startup, explicit RMS/output guards. |
    | Wealth-Lab, NeuroShell, Excel | Built-ins, external DLL integration or workbook plots. | Contextual implementations; no assumption of identical implicit state or initialization. |
    
    The supplied tips are not mutually numerically equivalent. Using their names without checking coefficients, startup, window inputs and denominator policies is insufficient to reproduce this reference.
    
    ## 9. Confirmed reference cases
    
    The user confirmed all **16 cases** before output generation, below the limit of 64 combinations. Every case starts a fresh filter, consumes the 252 shared INPUT_CLOSE values, and produces one array with exactly 99 leading NaNs followed by 153 finite normalized values.
    
    | Python array | BandEdge | Bandwidth | What it tests |
    |---|---:|---:|---|
    | `EXPECTED_BE20_BW2` | 20 | 2 | Article default: twenty-bar short edge and forty-bar long edge, one octave apart. |
    | `EXPECTED_BE1_BW2` | 1 | 2 | Minimum band edge: algebraic boundary below the two-bar Nyquist wavelength. |
    | `EXPECTED_BE2_BW2` | 2 | 2 | Two-bar band edge: shortest Nyquist-scale short highpass. |
    | `EXPECTED_BE3_BW2` | 3 | 2 | Three-bar band edge: very short parallel highpass periods. |
    | `EXPECTED_BE5_BW2` | 5 | 2 | Short band edge: rapid signal response after the zero-output startup. |
    | `EXPECTED_BE10_BW2` | 10 | 2 | Intermediate short band edge: ten- and twenty-bar highpasses. |
    | `EXPECTED_BE20_5_BW2` | 20.5 | 2 | Fractional band edge: preserve coefficient periods without integer truncation. |
    | `EXPECTED_BE30_BW2` | 30 | 2 | Article chart and Traders Tips example: thirty- and sixty-bar highpasses. |
    | `EXPECTED_BE60_BW2` | 60 | 2 | Longer band edge: sixty- and one-hundred-twenty-bar highpasses. |
    | `EXPECTED_BE100_BW2` | 100 | 2 | Band edge equals the fixed RMS window while filter and RMS state remain separate. |
    | `EXPECTED_BE252_BW2` | 252 | 2 | Full-record band edge: long pole memory but priming still takes exactly one hundred bars. |
    | `EXPECTED_BE20_BW1_4` | 20 | 1.4 | Minimum recommended bandwidth: closely spaced twenty- and twenty-eight-bar edges. |
    | `EXPECTED_BE20_BW1_5` | 20 | 1.5 | Fractional bandwidth: twenty- and thirty-bar edges without ratio truncation. |
    | `EXPECTED_BE20_BW3` | 20 | 3 | Moderately wide band: twenty- and sixty-bar edges. |
    | `EXPECTED_BE20_BW4` | 20 | 4 | Two-octave band: twenty- and eighty-bar edges. |
    | `EXPECTED_BE20_BW8` | 20 | 8 | Three-octave band: twenty- and one-hundred-sixty-bar edges. |
    
    Before each array, the first comment is the exact table's "What it tests" text and the second states `band_edge=<value>, bandwidth=<value>`. The parameter shortcuts are `BE` and `BW`; floating-point decimal separators become underscores.
    
    | Language | Fractional-bandwidth example | NaN spelling |
    |---|---|---|
    | Python | `EXPECTED_BE20_BW1_4 = [...]` | `math.nan` |
    | Go | `var expectedBE20_BW1_4 = []float64{...}` | `math.NaN()` |
    | TypeScript | `export const expectedBE20_BW1_4: number[] = [...];` | `NaN` |
    | Rust | `pub fn expected_be20_bw1_4() -> Vec<f64>` | `f64::NAN` |
    | Zig | `pub fn expectedBE20_BW1_4() [252]f64` | `nan` |
    
    import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
    import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
    import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
    import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';
    
    /** Parameters for Ehlers' Ultimate Oscillator indicator (TASC April 2025). */
    export interface UltimateOscillatorParams {
        /** Short high-pass critical period in bars (>= 1). Fractional values are supported. Default: 20. */
        bandEdge?: number;
    
        /** Period multiplier for the long high-pass filter (>= 1.4). Fractional values are supported. Default: 2. */
        bandwidth?: number;
    
        /** Bar component used by updateBar(); undefined defaults to Close. */
        barComponent?: BarComponent;
    
        /** Quote component used by updateQuote(); undefined defaults to Mid. */
        quoteComponent?: QuoteComponent;
    
        /** Trade component used by updateTrade(); undefined defaults to Price. */
        tradeComponent?: TradeComponent;
    }
    
    export type Params = UltimateOscillatorParams;
    
    /** Returns Ehlers' April 2025 default parameters. */
    export function defaultParams(): UltimateOscillatorParams {
        return {
            bandEdge: 20,
            bandwidth: 2,
        };
    }
    
    /** Formats a numeric parameter cleanly without '-0'. */
    export function formatNumber(value: number): string {
        const normalized = Object.is(value, -0) ? 0 : value;
        return String(normalized);
    }
    
    /** Builds the mnemonic string for Ehlers' Ultimate Oscillator. */
    export function ultimateOscillatorMnemonic(params?: UltimateOscillatorParams): string {
        const bandEdge = params?.bandEdge ?? 20;
        const bandwidth = params?.bandwidth ?? 2;
        const barComp = params?.barComponent ?? DefaultBarComponent;
        const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
        const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
        const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
        return `ulosc(${formatNumber(bandEdge)}, ${formatNumber(bandwidth)}${compSuffix})`;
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
    import { UltimateOscillatorOutput } from './output';
    import {
        UltimateOscillatorParams,
        defaultParams,
        formatNumber,
        ultimateOscillatorMnemonic,
    } from './params';
    
    export {
        UltimateOscillatorOutput,
        UltimateOscillatorParams,
        defaultParams,
        formatNumber,
        ultimateOscillatorMnemonic,
    };
    
    const SQRT_TWO = Math.sqrt(2.0);
    const MIN_BAND_EDGE = 1.0;
    const MIN_BANDWIDTH = 1.4;
    const STARTUP_ZERO_COUNT = 3;
    const RMS_LENGTH = 100;
    const WARMUP_BARS = RMS_LENGTH - 1;
    
    const ALLOWED_KEYS = new Set<string>([
        'bandEdge',
        'bandwidth',
        'barComponent',
        'quoteComponent',
        'tradeComponent',
    ]);
    
    export interface UltimateOscillatorState {
        readonly samplesSeen: number;
        readonly price1: number;
        readonly price2: number;
        readonly longOutput1: number;
        readonly longOutput2: number;
        readonly shortOutput1: number;
        readonly shortOutput2: number;
        readonly rmsCount: number;
        readonly rmsNext: number;
        readonly lastRms: number;
        readonly lastOutput: number;
    }
    
    export interface ResolvedUltimateOscillatorParams {
        readonly bandEdge: number;
        readonly bandwidth: number;
        readonly longPeriod: number;
    }
    
    interface HighPassCoefficients {
        readonly c1: number;
        readonly c2: number;
        readonly c3: number;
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
    
    function computeHighPassCoefficients(period: number): HighPassCoefficients {
        const angle = (SQRT_TWO * Math.PI) / period;
        const a1 = Math.exp(-angle);
        const c2 = 2.0 * a1 * Math.cos(angle);
        const c3 = -a1 * a1;
        const c1 = (1.0 + c2 - c3) / 4.0;
        if (!Number.isFinite(c1) || !Number.isFinite(c2) || !Number.isFinite(c3)) {
            throw new Error('high-pass coefficients must be finite');
        }
        return { c1, c2, c3 };
    }
    
    /** Ehlers' April 2025 Ultimate Oscillator (ULOSC). */
    export class UltimateOscillator extends LineIndicator {
        public readonly parameters: ResolvedUltimateOscillatorParams;
        private readonly longC1: number;
        private readonly longC2: number;
        private readonly longC3: number;
        private readonly shortC1: number;
        private readonly shortC2: number;
        private readonly shortC3: number;
    
        private readonly rmsSquares = new Float64Array(RMS_LENGTH);
        private count = 0;
        private price1 = 0.0;
        private price2 = 0.0;
        private longOutput1 = 0.0;
        private longOutput2 = 0.0;
        private shortOutput1 = 0.0;
        private shortOutput2 = 0.0;
        private rmsNext = 0;
        private rmsCount = 0;
        private lastRms = 0.0;
        private lastOutput = 0.0;
        private currentValue = Number.NaN;
    
        public static default(): UltimateOscillator {
            return new UltimateOscillator(defaultParams());
        }
    
        public static fromParams(params?: UltimateOscillatorParams): UltimateOscillator {
            return new UltimateOscillator(params);
        }
    
        public constructor(params?: UltimateOscillatorParams) {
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
            const bandwidth = validateReal(params?.bandwidth ?? 2.0, 'bandwidth', MIN_BANDWIDTH);
            const longPeriod = bandwidth * bandEdge;
            if (!Number.isFinite(longPeriod)) {
                throw new Error('bandwidth * bandEdge must be finite');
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
    
            const longCoeffs = computeHighPassCoefficients(longPeriod);
            const shortCoeffs = computeHighPassCoefficients(bandEdge);
    
            this.parameters = { bandEdge, bandwidth, longPeriod };
            this.longC1 = longCoeffs.c1;
            this.longC2 = longCoeffs.c2;
            this.longC3 = longCoeffs.c3;
            this.shortC1 = shortCoeffs.c1;
            this.shortC2 = shortCoeffs.c2;
            this.shortC3 = shortCoeffs.c3;
    
            this.mnemonic = ultimateOscillatorMnemonic({
                bandEdge,
                bandwidth,
                barComponent: params?.barComponent,
                quoteComponent: params?.quoteComponent,
                tradeComponent: params?.tradeComponent,
            });
            this.description = `Ultimate Oscillator ${this.mnemonic}`;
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
            this.longOutput1 = 0.0;
            this.longOutput2 = 0.0;
            this.shortOutput1 = 0.0;
            this.shortOutput2 = 0.0;
            this.rmsSquares.fill(0.0);
            this.rmsNext = 0;
            this.rmsCount = 0;
            this.lastRms = 0.0;
            this.lastOutput = 0.0;
            this.currentValue = Number.NaN;
            this.primed = false;
        }
    
        public get bandEdge(): number {
            return this.parameters.bandEdge;
        }
    
        public get bandwidth(): number {
            return this.parameters.bandwidth;
        }
    
        public get longPeriod(): number {
            return this.parameters.longPeriod;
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
    
        public get state(): UltimateOscillatorState {
            return {
                samplesSeen: this.count,
                price1: this.price1,
                price2: this.price2,
                longOutput1: this.longOutput1,
                longOutput2: this.longOutput2,
                shortOutput1: this.shortOutput1,
                shortOutput2: this.shortOutput2,
                rmsCount: this.rmsCount,
                rmsNext: this.rmsNext,
                lastRms: this.lastRms,
                lastOutput: this.lastOutput,
            };
        }
    
        /** Describes the output data of the indicator. */
        public metadata(): IndicatorMetadata {
            return buildMetadata(
                IndicatorIdentifier.UltimateOscillatorEhlers,
                this.mnemonic,
                this.description,
                [{ mnemonic: this.mnemonic, description: this.description }],
            );
        }
    
        /** Updates Ehlers' Ultimate Oscillator with one scalar observation. */
        public update(sample: number): number {
            const price = validateSample(sample);
            if (Number.isNaN(price)) {
                return Number.NaN;
            }
    
            let hp1 = 0.0;
            let hp2 = 0.0;
            if (this.count >= STARTUP_ZERO_COUNT) {
                const secondDifference = price - 2.0 * this.price1 + this.price2;
                hp1 =
                    this.longC1 * secondDifference +
                    this.longC2 * this.longOutput1 +
                    this.longC3 * this.longOutput2;
                hp2 =
                    this.shortC1 * secondDifference +
                    this.shortC2 * this.shortOutput1 +
                    this.shortC3 * this.shortOutput2;
            }
    
            if (!Number.isFinite(hp1) || !Number.isFinite(hp2)) {
                throw new Error('indicator high-pass arithmetic overflowed');
            }
    
            const signal = hp1 - hp2;
            if (!Number.isFinite(signal)) {
                throw new Error('indicator signal arithmetic overflowed');
            }
    
            const square = signal * signal;
            if (!Number.isFinite(square)) {
                throw new Error('indicator RMS square overflowed');
            }
    
            const writeIndex = this.rmsNext;
            const nextRmsNext = (writeIndex + 1) % RMS_LENGTH;
            const nextRmsCount = this.rmsCount < RMS_LENGTH ? this.rmsCount + 1 : RMS_LENGTH;
    
            let nextRms = this.lastRms;
            let nextOutput = this.lastOutput;
            let published = Number.NaN;
    
            if (nextRmsCount === RMS_LENGTH) {
                let total = 0.0 + square;
                for (let lag = 1; lag < RMS_LENGTH; lag++) {
                    const ringIndex = (writeIndex + RMS_LENGTH - lag) % RMS_LENGTH;
                    total = total + this.rmsSquares[ringIndex];
                }
                if (!Number.isFinite(total)) {
                    throw new Error('indicator RMS window sum overflowed');
                }
                if (total !== 0.0) {
                    nextRms = Math.sqrt(total / RMS_LENGTH);
                }
                if (nextRms !== 0.0) {
                    nextOutput = signal / nextRms;
                }
                if (!Number.isFinite(nextOutput)) {
                    throw new Error('indicator normalized output overflowed');
                }
                published = nextOutput;
            }
    
            this.rmsSquares[writeIndex] = square;
            this.rmsNext = nextRmsNext;
            this.rmsCount = nextRmsCount;
            this.lastRms = nextRms;
            this.lastOutput = nextOutput;
            this.price2 = this.price1;
            this.price1 = price;
            this.longOutput2 = this.longOutput1;
            this.longOutput1 = hp1;
            this.shortOutput2 = this.shortOutput1;
            this.shortOutput1 = hp2;
            this.count += 1;
            this.primed = nextRmsCount === RMS_LENGTH;
            this.currentValue = published;
            return published;
        }
    }
    __pycache__
    description.md
    test_testdata.py
    test_ultimate_oscillator.py
    testdata.rs
    testdata.ts
    testdata.zig
    testdata_test.go
    ultimate-oscillator.py
    ls: cannot access 'readme/indicators/tasc/2025-04-the-ultimate-oscillator/': No such file or directory
    ✗ (2) • 0ms

## Assistant

I’ll check the five implementations and verify the publication details.

## Activity

    Searched the web for site:traders.com "The Ultimate Oscillator" April 2025 Ehlers 43 issue contents 8

## Activity

    Opened https://www.mesasoftware.com/papers/The%20Ultimate%20Oscillator.pdf

## Activity

    $ sed -n '338,348p' readme/indicators/john-ehlers/ultimate-oscillator/description.md; cat ts/indicators/john-ehlers/ultimate-oscillator/params.ts; head -75 ts/indicators/john-ehlers/ultimate-oscillator/ultimate-oscillator.ts; rg -in 'ultimate.?oscillator.?ehlers|ehlers.?ultimate.?oscillator' {ts,go,py,rs/src,zig/src}/indicators/{core,factory} -g '!*test*' -g '!*spec*' | head -45; ls ../znote/inputs/john-ehlers/tasc/2025-04-the-ultimate-oscillator/; ls ../znote/inputs/tasc/2025-04-the-ultimate-oscillator/
    Go package name is `ultimateoscillator`, with `import "math"`. Zig retains `const math = @import("std").math;` and `const nan = math.nan(f64);` at the top. Rust preserves the copied input functions inside their existing `#[cfg(test)] pub mod testdata`, while expected functions are appended at file scope. All copied OHLC input values and input declaration names are retained; this indicator uses only INPUT_CLOSE.
    
    ## 10. Reproduction, precision and validation
    
    From this folder:
    
    ```bash
    python3 ultimate-oscillator.py
    python3 ultimate-oscillator.py --generate-reference-data
    python3 -m unittest discover -p 'test_ultimate_oscillator.py' -v
    ```
    import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
    import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
    import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
    import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';
    
    /** Parameters for Ehlers' Ultimate Oscillator indicator (TASC April 2025). */
    export interface UltimateOscillatorParams {
        /** Short high-pass critical period in bars (>= 1). Fractional values are supported. Default: 20. */
        bandEdge?: number;
    
        /** Period multiplier for the long high-pass filter (>= 1.4). Fractional values are supported. Default: 2. */
        bandwidth?: number;
    
        /** Bar component used by updateBar(); undefined defaults to Close. */
        barComponent?: BarComponent;
    
        /** Quote component used by updateQuote(); undefined defaults to Mid. */
        quoteComponent?: QuoteComponent;
    
        /** Trade component used by updateTrade(); undefined defaults to Price. */
        tradeComponent?: TradeComponent;
    }
    
    export type Params = UltimateOscillatorParams;
    
    /** Returns Ehlers' April 2025 default parameters. */
    export function defaultParams(): UltimateOscillatorParams {
        return {
            bandEdge: 20,
            bandwidth: 2,
        };
    }
    
    /** Formats a numeric parameter cleanly without '-0'. */
    export function formatNumber(value: number): string {
        const normalized = Object.is(value, -0) ? 0 : value;
        return String(normalized);
    }
    
    /** Builds the mnemonic string for Ehlers' Ultimate Oscillator. */
    export function ultimateOscillatorMnemonic(params?: UltimateOscillatorParams): string {
        const bandEdge = params?.bandEdge ?? 20;
        const bandwidth = params?.bandwidth ?? 2;
        const barComp = params?.barComponent ?? DefaultBarComponent;
        const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
        const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
        const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
        return `ulosc(${formatNumber(bandEdge)}, ${formatNumber(bandwidth)}${compSuffix})`;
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
    import { UltimateOscillatorOutput } from './output';
    import {
        UltimateOscillatorParams,
        defaultParams,
        formatNumber,
        ultimateOscillatorMnemonic,
    } from './params';
    
    export {
        UltimateOscillatorOutput,
        UltimateOscillatorParams,
        defaultParams,
        formatNumber,
        ultimateOscillatorMnemonic,
    };
    
    const SQRT_TWO = Math.sqrt(2.0);
    const MIN_BAND_EDGE = 1.0;
    const MIN_BANDWIDTH = 1.4;
    const STARTUP_ZERO_COUNT = 3;
    const RMS_LENGTH = 100;
    const WARMUP_BARS = RMS_LENGTH - 1;
    
    const ALLOWED_KEYS = new Set<string>([
        'bandEdge',
        'bandwidth',
        'barComponent',
        'quoteComponent',
        'tradeComponent',
    ]);
    
    export interface UltimateOscillatorState {
        readonly samplesSeen: number;
        readonly price1: number;
        readonly price2: number;
        readonly longOutput1: number;
        readonly longOutput2: number;
        readonly shortOutput1: number;
        readonly shortOutput2: number;
        readonly rmsCount: number;
        readonly rmsNext: number;
        readonly lastRms: number;
        readonly lastOutput: number;
    }
    
    export interface ResolvedUltimateOscillatorParams {
        readonly bandEdge: number;
        readonly bandwidth: number;
        readonly longPeriod: number;
    }
    
    interface HighPassCoefficients {
        readonly c1: number;
        readonly c2: number;
        readonly c3: number;
    }
    
    function validateReal(candidate: unknown, name: string, minimum: number): number {
        if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate < minimum) {
    rs/src/indicators/core/descriptors.rs:1164:        identifier: UltimateOscillatorEhlers,
    rs/src/indicators/core/identifier.rs:175:    UltimateOscillatorEhlers = 153,
    rs/src/indicators/core/identifier.rs:613:            Self::UltimateOscillatorEhlers => "ultimateOscillatorEhlers",
    rs/src/indicators/core/identifier.rs:843:            "ultimateOscillatorEhlers" => Some(Self::UltimateOscillatorEhlers),
    zig/src/indicators/factory/factory.zig:132:const ehlers_ulosc_mod = @import("../john_ehlers/ultimate_oscillator/ultimate_oscillator.zig");
    zig/src/indicators/factory/factory.zig:1985:        .ultimate_oscillator_ehlers => blk: {
    zig/src/indicators/factory/factory.zig:7072:    const ulosc_default = try create(allocator, .ultimate_oscillator_ehlers, "");
    zig/src/indicators/factory/factory.zig:7081:        .ultimate_oscillator_ehlers,
    zig/src/indicators/factory/factory.zig:7091:        create(allocator, .ultimate_oscillator_ehlers,
    zig/src/indicators/factory/factory.zig:7097:        create(allocator, .ultimate_oscillator_ehlers,
    zig/src/indicators/factory/factory.zig:7103:        create(allocator, .ultimate_oscillator_ehlers,
    zig/src/indicators/factory/factory.zig:7109:        create(allocator, .ultimate_oscillator_ehlers,
    zig/src/indicators/factory/factory.zig:7115:        create(allocator, .ultimate_oscillator_ehlers,
    go/indicators/core/descriptors.go:464:    UltimateOscillatorEhlers: {
    go/indicators/core/descriptors.go:465:        Identifier: UltimateOscillatorEhlers, Family: "John Ehlers",
    go/indicators/core/identifier.go:224:    // UltimateOscillatorEhlers identifies Ehlers' Ultimate Oscillator (ULOSC) indicator.
    go/indicators/core/identifier.go:225:    UltimateOscillatorEhlers Identifier = 154
    go/indicators/core/identifier.go:793:    ultimateOscillatorEhlers                       = "ultimateOscillatorEhlers"
    go/indicators/core/identifier.go:1113:    case UltimateOscillatorEhlers:
    go/indicators/core/identifier.go:1114:        return ultimateOscillatorEhlers
    go/indicators/core/identifier.go:1606:    case ultimateOscillatorEhlers:
    go/indicators/core/identifier.go:1607:        *i = UltimateOscillatorEhlers
    ts/indicators/factory/factory.ts:174:import { UltimateOscillator as EhlersUltimateOscillator } from '../john-ehlers/ultimate-oscillator/ultimate-oscillator.js';
    ts/indicators/factory/factory.ts:693:        case IndicatorIdentifier.UltimateOscillatorEhlers:
    ts/indicators/factory/factory.ts:694:            if (isEmpty(p)) return EhlersUltimateOscillator.default();
    ts/indicators/factory/factory.ts:695:            return EhlersUltimateOscillator.fromParams(p as any);
    py/indicators/factory/factory.py:1235:    if identifier == Identifier.ULTIMATE_OSCILLATOR_EHLERS:
    py/indicators/factory/factory.py:1239:        from ..john_ehlers.ultimate_oscillator.params import default_params
    py/indicators/factory/factory.py:1240:        from ..john_ehlers.ultimate_oscillator.ultimate_oscillator import UltimateOscillator
    go/indicators/factory/factory.go:146:    ehlersultimateoscillator "zpano/indicators/johnehlers/ultimateoscillator"
    go/indicators/factory/factory.go:1100:    case core.UltimateOscillatorEhlers:
    go/indicators/factory/factory.go:1102:            return ehlersultimateoscillator.NewUltimateOscillatorDefault()
    go/indicators/factory/factory.go:1112:        params := ehlersultimateoscillator.DefaultParams()
    go/indicators/factory/factory.go:1117:        return ehlersultimateoscillator.NewUltimateOscillatorParams(params)
    ts/indicators/core/indicator-identifier.ts:214:    UltimateOscillatorEhlers = 153,
    ts/indicators/core/descriptors.ts:248:  [IndicatorIdentifier.UltimateOscillatorEhlers, desc(IndicatorIdentifier.UltimateOscillatorEhlers, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    rs/src/indicators/factory/factory.rs:243:    UltimateOscillator as EhlersUltimateOscillator,
    rs/src/indicators/factory/factory.rs:244:    UltimateOscillatorParams as EhlersUltimateOscillatorParams,
    rs/src/indicators/factory/factory.rs:2673:        Identifier::UltimateOscillatorEhlers => {
    rs/src/indicators/factory/factory.rs:2675:                return Ok(Box::new(EhlersUltimateOscillator::new_default()?));
    rs/src/indicators/factory/factory.rs:2680:            let mut options = EhlersUltimateOscillatorParams::default();
    rs/src/indicators/factory/factory.rs:2721:            Ok(Box::new(EhlersUltimateOscillator::new(&options)?))
    rs/src/indicators/factory/factory.rs:6924:            create_indicator(Identifier::UltimateOscillatorEhlers, "{}").unwrap();
    rs/src/indicators/factory/factory.rs:6933:            Identifier::UltimateOscillatorEhlers,
    rs/src/indicators/factory/factory.rs:6951:                create_indicator(Identifier::UltimateOscillatorEhlers, bad_ulosc_json).is_err(),
    assets
    content.md
    mesa
    tips
    ls: cannot access '../znote/inputs/tasc/2025-04-the-ultimate-oscillator/': No such file or directory
    ✗ (2) • 0ms

## Activity

    $ sed -n '349,355p' readme/indicators/john-ehlers/ultimate-oscillator/description.md; base=../znote/inputs/john-ehlers/tasc/2025-04-the-ultimate-oscillator; head -26 "$base/content.md"; rg -n '^(#|\*\*FIGURE)|Bandwidth|BandEdge|lag|2025|page' "$base/content.md" | tail -45; head -12 "$base/mesa/content.md"; ls "$base/assets"; cat "$base/tips/TradeStation_UltimateOscillator.els" | head -95; head -10 ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/content.md
    
    The `__main__` embeds the exact 252 shared closes and demonstrates one update per bar. Without a generation flag it prints the first five primed default values and the confirmed cases. Generation writes Python expected arrays first, reloads the written values, verifies all names and 252-element lengths, checks the exact NaN prefix and finite suffix, and verifies the 15-digit serialization. The other four files are rendered from those written Python values with identical comments, not recalculated by another implementation.
    
    Repeated generation replaces only marked expected-data sections, preserving all copied inputs and preventing duplicate arrays. The class and helpers are self-contained; Python AST parsing, file generation and CLI helpers are tooling that need not be ported.
    
    Compute in IEEE-754 binary64: Go float64, Rust/Zig f64, TypeScript number. Use full-precision standard pi and sqrt(2), preserve multiplication/addition order, and do not round persistent state. Serialization uses `.15g`, giving **15 significant digits**, not 15 digits after the decimal point. A suitable fixture comparison tolerance is `rel_tol=5e-13, abs_tol=5e-13` for these data. Compare NaNs by classification rather than equality. Forced fused operations, reassociation or different library implementations can change last bits.
    
    # The Ultimate Oscillator
    
    **John F. Ehlers**
    *Technical Analysis of Stocks & Commodities*, Volume 43, April 2025, pp. 8–13
    
    - **Article**: <https://technical.traders.com/archive/article.asp?file=\V43\C04\945EHLE.pdf>
    - **Traders' Tips**: <https://www.traders.com/Documentation/FEEDbk_docs/2025/04/TradersTips.html>
    
    ---
    
    > In a recent article, we introduced a new method to eliminate lag in smoothing indicators. Here, we apply that method to achieve, at last, a no-lag oscillator that you can use.
    
    One of the biggest challenges in technical trading is the delay, or lag, that indicators introduce. Even if an indicator gives the right signal, it's useless if it doesn't arrive in time to act on it. In this article, I'll show you how to use a method that removes lag from oscillators, which are indicators that show momentum or trends in the market.
    
    In the past, I introduced the UltimateSmoother technique (see my April 2024 S&C article, "The Ultimate Smoother") which reduced lag with a little DSP jiu jitsu and was used to create lag-free versions of Keltner channels and Bollinger Bands. Now, I'll explain a similar technique to improve oscillators by eliminating that troublesome delay.
    
    ## What Are Filters?
    
    Indicators are essentially filters. They help remove unwanted noise (unnecessary information) from market data. In simple terms, they process the data to focus on the most important information and ignore the rest. Filters can be thought of as a way of controlling what type of signals (or frequencies) pass through.
    
    - **Analog filters** use physical components like inductors and capacitors to filter signals, usually used in audio equipment, where low frequencies (bass sounds) and high frequencies (treble sounds) are separated.
    - **Digital filters**, on the other hand, use computer code to achieve the same thing. The main idea is that filters work by allowing certain frequencies to pass while blocking others. Low-frequency signals, which take more energy to process, tend to cause more lag in digital filters, while high-frequency signals cause less lag.
    
    There are three basic types of filters:
    
    1. **Lowpass filters**: These allow low-frequency signals (slow-moving data) to pass through while blocking higher frequencies.
    1:# The Ultimate Oscillator
    4:*Technical Analysis of Stocks & Commodities*, Volume 43, April 2025, pp. 8–13
    7:- **Traders' Tips**: <https://www.traders.com/Documentation/FEEDbk_docs/2025/04/TradersTips.html>
    11:> In a recent article, we introduced a new method to eliminate lag in smoothing indicators. Here, we apply that method to achieve, at last, a no-lag oscillator that you can use.
    13:One of the biggest challenges in technical trading is the delay, or lag, that indicators introduce. Even if an indicator gives the right signal, it's useless if it doesn't arrive in time to act on it. In this article, I'll show you how to use a method that removes lag from oscillators, which are indicators that show momentum or trends in the market.
    15:In the past, I introduced the UltimateSmoother technique (see my April 2024 S&C article, "The Ultimate Smoother") which reduced lag with a little DSP jiu jitsu and was used to create lag-free versions of Keltner channels and Bollinger Bands. Now, I'll explain a similar technique to improve oscillators by eliminating that troublesome delay.
    17:## What Are Filters?
    22:- **Digital filters**, on the other hand, use computer code to achieve the same thing. The main idea is that filters work by allowing certain frequencies to pass while blocking others. Low-frequency signals, which take more energy to process, tend to cause more lag in digital filters, while high-frequency signals cause less lag.
    30:## How the UltimateSmoother Minimizes Lag
    32:The key to minimizing lag is to combine different types of filters in a way that keeps the useful signals while reducing unnecessary delays.
    34:One way to do this is by subtracting the output of a highpass filter from the original data. The highpass filter removes the low-frequency signals by cancellation (brute force filtering is the cause of lag), so the remaining data stays close to the original signal without much delay.
    39:- By subtracting the highpass-filtered data from the original, you get a lowpass filter without much of the lag.
    43:## The UltimateOscillator
    47:This combination works like a bandpass filter because it focuses on a specific range of frequencies, but with the advantage of having little to no lag.
    49:## How to Interpret the UltimateOscillator
    51:When you look at the UltimateOscillator, you'll see how it reacts to price movements in the market. For example, let's look at the daily chart of the emini S&P futures for most of calendar 2024 (see Figure 1). The indicator's peaks and valleys closely match the original price data, meaning it reacts to price changes almost immediately, without lag.
    60:![Figure 1: Ultimate Oscillator. Peaks and valleys of the UltimateOscillator reflect the price data variations without lag.](assets/figure-1-ultimate-oscillator.png)
    61:**Figure 1:** Ultimate Oscillator. Peaks and valleys of the UltimateOscillator reflect the price data variations without lag.
    63:## Creating a Trading Strategy
    67:## Code for the UltimateOscillator
    71:- **BandEdge**: This determines the critical wavelength of the second highpass filter.
    72:- **Bandwidth**: This controls the width of the range of frequencies the oscillator focuses on. The product of these two settings gives the critical wavelength of the first highpass filter. Bandwidth can be as large as desired, but should not be less than 1.4. The default setting of 2 works well for most applications.
    76:### Ultimate Oscillator Indicator, in EasyLanguage
    84:    BandEdge(20),
    85:    Bandwidth(2);
    93:HP1 = $HighPass(Close, Bandwidth*BandEdge);
    94:HP2 = $HighPass(Close, BandEdge);
    104:### Highpass Filter Function, in EasyLanguage
    132:### Root Mean Square (RMS) Function, in EasyLanguage
    154:## Key Takeaways
    156:1. The UltimateOscillator has almost no lag, making it a fast and accurate tool.
    161:In conclusion, the UltimateOscillator is a powerful tool for traders who want to reduce lag and make more precise trades. By eliminating delays and focusing on the key signals in the market, it helps traders make better decisions in real time.
    163:## Further Reading
    173:## BibTeX
    176:@article{ehlers2025ultimateoscillator,
    182:  pages   = {8--13},
    184:  year    = {2025},
    188:@misc{traderstips202504,
    192:  year         = {2025},
    193:  url          = {https://www.traders.com/Documentation/FEEDbk_docs/2025/04/TradersTips.html},
    # The Ultimate Oscillator
    
    **By John Ehlers**
    
    - **Downloaded from:** [Mesa Software — The Ultimate Oscillator](https://www.mesasoftware.com/papers/The%20Ultimate%20Oscillator.pdf)
    
    ---
    
    One of the biggest challenges in technical trading is the delay, or lag, that indicators introduce. Even if an indicator gives the right signal, it's useless if it doesn't arrive in time to act on it. In this article, I'll show you how to use a method that removes lag from oscillators, which are indicators that show momentum or trends in the market.
    
    In the past, I introduced the Ultimate Smoother[^1] technique, which reduced lag with a little DSO Jiu Jitsu and was used to create lag-free versions of Keltner Channels and Bollinger Bands. Now, I'll explain a similar technique to improve oscillators by eliminating that troublesome delay.
    
    figure-1-ultimate-oscillator.png
    Function: $RMS
    {
        RMS Function
        (C) 2015-2022 John F. Ehlers
    }
    
    inputs:
        Price( numericseries ),
        Length( numericsimple );
    
    variables:
        SumSq( 0 ),
        count( 0 );
    
    SumSq = 0;
    
    for count = 0 to Length - 1
    begin
        SumSq = SumSq + Price[count] * Price[count];
    end;
    
    If SumSq <> 0 then
        $RMS = SquareRoot(SumSq / Length);
    
    Function: $HighPass
    {
        $HighPass Function
         (C) 2004-2024 John F. Ehlers
    }
    
    inputs:
        Price(numericseries),
        Period(numericsimple);
    
    variables:
        a1( 0 ),
        b1( 0 ),
        c1( 0 ),
        c2( 0 ),
        c3( 0 );
    
    a1 = ExpValue(-1.414 * 3.14159 / Period);
    b1 = 2 * a1 * Cosine(1.414 * 180 / Period);
    c2 = b1;
    c3 = -a1 * a1;
    c1 = (1 + c2 - c3) / 4;
    
    if CurrentBar >= 4 then
         $HighPass = c1*(Price - 2 * Price[1] + Price[2]) +
         c2 * $HighPass[1] + c3 * $HighPass[2];
    if Currentbar < 4 then
        $HighPass = 0;
    
    Indicator: Ultimate Oscillator
    {
        TASC APR 2025
        Ultimate Oscillator Indicator
        (C) 2024 John F. Ehlers
    }
    
    inputs:
        BandEdge( 20 ),
        Bandwidth( 2 );
    
    variables:
        HP1( 0 ),
        HP2( 0 ),
        Signal( 0 ),
        RMS( 0 ),
        UltimateOsc( 0 );
    
    HP1 = $HighPass(Close, Bandwidth*BandEdge);
    HP2 = $HighPass(Close, BandEdge);
    
    Signal = HP1 - HP2;
    RMS = $RMS(Signal, 100);
    
    if RMS <> 0 then
        UltimateOsc = Signal / RMS;
    
    Plot1( UltimateOsc, "Ultimate OSC" );
    Plot2( 0, "Zero Line" );
    # The Ultimate Smoother
    
    - **Author:** John F. Ehlers
    - **Publication:** Technical Analysis of STOCKS & COMMODITIES, Volume 42, April 2024, pp. 8--15
    - **Article URL:** [Article PDF](https://technical.traders.com/archive/article.asp?file=\V42\C04\778EHLE.pdf)
    - **Traders' Tips URL:** [Traders' Tips, April 2024](https://www.traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html)
    
    ---
    
    ## Digital Signal Processing: Smoothing Data With Less Lag
    ✓ • 0ms

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2025/04/TradersTips.html

## Activity

    Searched the web for "The Ultimate Oscillator" Ehlers April 2025 traders tips BandEdge

## Activity

    Opened https://www.mesasoftware.com/papers/The%20Ultimate%20Oscillator.pdf

## Activity

    $ rg -n -i '(is_?nan|is_?inf|finite\(sample|start_?up_?zero|next_?rms !=|total !=|next_?output =|MIN_?BAND|rms_?length\s*[:=]|theta\s*=|second_?difference =)' go/indicators/johnehlers/ultimateoscillator/ultimateoscillator.go {py,rs/src,zig/src}/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.* | cut -d/ -f1,5- | head -100; sed -n '245,252p' ts/indicators/core/descriptors.ts; rg -n 'it\(|describe\(' ts/indicators/john-ehlers/ultimate-oscillator/ultimate-oscillator.spec.ts; sed -n '1,32p' notes/indicators/shared/skills/indicator-description/references/indicator-study.md; cat notes/indicators/john-ehlers/ultimate-channel/assets/s01.json | head -45; sed -n '356,360p' readme/indicators/john-ehlers/ultimate-oscillator/description.md
    zig/ultimate_oscillator/ultimate_oscillator.zig:31:const min_band_edge: f64 = 1.0;
    zig/ultimate_oscillator/ultimate_oscillator.zig:32:const min_bandwidth: f64 = 1.4;
    zig/ultimate_oscillator/ultimate_oscillator.zig:33:const startup_zero_count: usize = 3;
    zig/ultimate_oscillator/ultimate_oscillator.zig:34:const rms_length: usize = 100;
    zig/ultimate_oscillator/ultimate_oscillator.zig:155:        if (!math.isFinite(params.band_edge) or params.band_edge < min_band_edge) {
    zig/ultimate_oscillator/ultimate_oscillator.zig:158:        if (!math.isFinite(params.bandwidth) or params.bandwidth < min_bandwidth) {
    zig/ultimate_oscillator/ultimate_oscillator.zig:321:        if (math.isInf(sample)) {
    zig/ultimate_oscillator/ultimate_oscillator.zig:324:        if (math.isNan(sample)) {
    zig/ultimate_oscillator/ultimate_oscillator.zig:330:        if (self.samples_seen >= startup_zero_count) {
    zig/ultimate_oscillator/ultimate_oscillator.zig:331:            const second_difference = sample - 2.0 * self.price_1 + self.price_2;
    zig/ultimate_oscillator/ultimate_oscillator.zig:359:        var next_output = self.last_output;
    zig/ultimate_oscillator/ultimate_oscillator.zig:371:            if (total != 0.0) {
    zig/ultimate_oscillator/ultimate_oscillator.zig:374:            if (next_rms != 0.0) {
    zig/ultimate_oscillator/ultimate_oscillator.zig:375:                next_output = signal / next_rms;
    zig/ultimate_oscillator/ultimate_oscillator.zig:467:    if (math.isNan(expected)) {
    zig/ultimate_oscillator/ultimate_oscillator.zig:468:        try testing.expect(math.isNan(actual));
    zig/ultimate_oscillator/ultimate_oscillator.zig:471:    try testing.expect(!math.isNan(actual));
    zig/ultimate_oscillator/ultimate_oscillator.zig:489:        try testing.expect(math.isNan(instance.value()));
    zig/ultimate_oscillator/ultimate_oscillator.zig:496:                try testing.expect(math.isNan(actual));
    zig/ultimate_oscillator/ultimate_oscillator.zig:641:                try testing.expect(math.isNan(const_out));
    zig/ultimate_oscillator/ultimate_oscillator.zig:642:                try testing.expect(math.isNan(ramp_out));
    zig/ultimate_oscillator/ultimate_oscillator.zig:671:            try testing.expect(math.isNan(nan_out));
    zig/ultimate_oscillator/ultimate_oscillator.zig:701:    try testing.expect(math.isNan(subject.value()));
    go/ultimateoscillator.go:16:    minBandEdge      = 1.0
    go/ultimateoscillator.go:17:    minBandwidth     = 1.4
    go/ultimateoscillator.go:18:    startupZeroCount = 3
    go/ultimateoscillator.go:19:    rmsLength        = 100
    go/ultimateoscillator.go:24:    return !math.IsNaN(number) && !math.IsInf(number, 0)
    go/ultimateoscillator.go:100:    if !isFiniteFloat(source.BandEdge) || source.BandEdge < minBandEdge {
    go/ultimateoscillator.go:103:    if !isFiniteFloat(source.Bandwidth) || source.Bandwidth < minBandwidth {
    go/ultimateoscillator.go:279:    if math.IsInf(sample, 0) {
    go/ultimateoscillator.go:282:    if math.IsNaN(sample) {
    go/ultimateoscillator.go:287:    if s.samplesSeen < startupZeroCount {
    go/ultimateoscillator.go:330:        if total != 0.0 {
    go/ultimateoscillator.go:333:        if nextRMS != 0.0 {
    go/ultimateoscillator.go:334:            nextOutput = signal / nextRMS
    py/ultimate_oscillator.py:41:MIN_BAND_EDGE: float = 1.0
    py/ultimate_oscillator.py:42:MIN_BANDWIDTH: float = 1.4
    py/ultimate_oscillator.py:43:STARTUP_ZERO_COUNT: int = 3
    py/ultimate_oscillator.py:44:RMS_LENGTH: int = 100
    py/ultimate_oscillator.py:83:    if math.isinf(numeric):
    py/ultimate_oscillator.py:106:        band_edge = _validate_real(source.band_edge, "band_edge", MIN_BAND_EDGE)
    py/ultimate_oscillator.py:107:        bandwidth = _validate_real(source.bandwidth, "bandwidth", MIN_BANDWIDTH)
    py/ultimate_oscillator.py:287:        if math.isnan(price):
    py/ultimate_oscillator.py:290:        if self._samples_seen < STARTUP_ZERO_COUNT:
    py/ultimate_oscillator.py:294:            second_difference = price - 2.0 * self._price1 + self._price2
    py/ultimate_oscillator.py:324:        next_output = self._last_output
    py/ultimate_oscillator.py:325:        if next_rms_count < RMS_LENGTH:
    py/ultimate_oscillator.py:334:            if total != 0.0:
    py/ultimate_oscillator.py:336:            if next_rms != 0.0:
    py/ultimate_oscillator.py:337:                next_output = signal / next_rms
    rs/ultimate_oscillator/ultimate_oscillator.rs:23:const MIN_BAND_EDGE: f64 = 1.0;
    rs/ultimate_oscillator/ultimate_oscillator.rs:24:const MIN_BANDWIDTH: f64 = 1.4;
    rs/ultimate_oscillator/ultimate_oscillator.rs:25:const STARTUP_ZERO_COUNT: usize = 3;
    rs/ultimate_oscillator/ultimate_oscillator.rs:26:const RMS_LENGTH: usize = 100;
    rs/ultimate_oscillator/ultimate_oscillator.rs:161:        if !params.band_edge.is_finite() || params.band_edge < MIN_BAND_EDGE {
    rs/ultimate_oscillator/ultimate_oscillator.rs:167:        if !params.bandwidth.is_finite() || params.bandwidth < MIN_BANDWIDTH {
    rs/ultimate_oscillator/ultimate_oscillator.rs:314:        if sample.is_infinite() {
    rs/ultimate_oscillator/ultimate_oscillator.rs:317:        if sample.is_nan() {
    rs/ultimate_oscillator/ultimate_oscillator.rs:321:        let (hp1, hp2) = if self.samples_seen < STARTUP_ZERO_COUNT {
    rs/ultimate_oscillator/ultimate_oscillator.rs:324:            let second_difference = sample - 2.0 * self.price_1 + self.price_2;
    rs/ultimate_oscillator/ultimate_oscillator.rs:357:        let mut next_output = self.last_output;
    rs/ultimate_oscillator/ultimate_oscillator.rs:369:            if total != 0.0 {
    rs/ultimate_oscillator/ultimate_oscillator.rs:372:            if next_rms != 0.0 {
    rs/ultimate_oscillator/ultimate_oscillator.rs:373:                next_output = signal / next_rms;
    rs/ultimate_oscillator/ultimate_oscillator.rs:454:        if expected.is_nan() {
    rs/ultimate_oscillator/ultimate_oscillator.rs:455:            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
    rs/ultimate_oscillator/ultimate_oscillator.rs:503:            assert!(indicator.value().is_nan());
    rs/ultimate_oscillator/ultimate_oscillator.rs:510:                    assert!(actual.is_nan(), "{label}[{bar_index}] nan");
    rs/ultimate_oscillator/ultimate_oscillator.rs:726:                    assert!(const_out.is_nan());
    rs/ultimate_oscillator/ultimate_oscillator.rs:727:                    assert!(ramp_out.is_nan());
    rs/ultimate_oscillator/ultimate_oscillator.rs:757:                assert!(nan_out.is_nan());
    rs/ultimate_oscillator/ultimate_oscillator.rs:786:        assert!(subject.value().is_nan());
      [IndicatorIdentifier.UltimateSmoother, desc(IndicatorIdentifier.UltimateSmoother, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
        out(0, S.Scalar, R.Smoother, P.Price),
      ])],
      [IndicatorIdentifier.UltimateOscillatorEhlers, desc(IndicatorIdentifier.UltimateOscillatorEhlers, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
        out(0, S.Scalar, R.Oscillator, P.Own),
      ])],
      [IndicatorIdentifier.UltimateBands, desc(IndicatorIdentifier.UltimateBands, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
        out(0, S.Scalar, R.Smoother, P.Price),
    71:describe('EhlersUltimateOscillator', () => {
    72:    it('matches all 16 reference fixtures across 252 bars', () => {
    104:    it('builds mnemonics, metadata, and descriptor properly', () => {
    198:    it('routes Bar, Scalar, Quote, and Trade entities consistently', () => {
    242:    it('annihilates constants and ramps, handles NaN/Inf/overflow/reset, and validates factory', () => {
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
    {
        "description": "SPY daily: center and one smoothed true range on either side",
        "data": {"file": "./spy-daily.csv", "type": "ohlcv", "key": "input", "mnemonic": "SPY daily", "delimiter": ";", "hasHeader": false, "dataTimeZone": "UTC", "last": 93, "warmup": true},
        "layout": {
            "nav": false,
            "linearView": "candlesticks",
            "volumeInPricePane": false,
            "interpolation": "linear",
            "pricePaneHeight": 340,
            "indicatorPaneHeight": 178,
            "margin": {"right": 45},
            "timeTicksFormat": "%b %d"
        },
        "indicators": [
            {
                "identifier": "ultimateChannel", "params": {"length": 20, "strLength": 20, "numStrs": 1},
                "outputs": {
                    "0": {"mnemonic": "Center 20", "color": "#81c784", "width": 2.1},
                    "1": {"mnemonic": "STR 20", "color": "#81c784", "width": 2.1, "group": "str"},
                    "2": {"mnemonic": "Upper", "color": "#ffb74d", "width": 2.1, "dash": "6,2"},
                    "3": {"mnemonic": "Lower", "color": "#90caf9", "width": 2.1, "dash": "10,3"},
                    "4": {"enabled": false}
                }
            }
        ]
    }
    The tests independently evaluate extracted article highpass and RMS expressions under the documented precision and initialization policies. They also test analytic zero and ramp behavior, frequency-domain response, exact warmup, source conditional persistence, fractional parameters, reset, causal prefixes, nonfinite input rejection, all written reference values and every translated comment and literal. Source-expression checks need the original article path in this repository; the master, mathematical document and fixtures are self-contained for conversion elsewhere.
    
    Verification completed on 2026-10-16: all **17 Python tests** passed, including independent source-expression comparisons for all 16 confirmed cases, analytic frequency response, exact 99-bar warmup, both conditional assignments, and every translated value and comment. Native Go, Rust and Zig fixture validators passed; TypeScript execution through Node checked all 16 arrays against the written Python values. Every expected array contains 252 values with 99 leading NaNs and 153 finite outputs. All five fixture files regenerated byte-for-byte identically.
    
    ## 11. References and BibTeX
    ✓ • 0ms

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2025/04/TradersTips.html

## Activity

    Searched the web for John Ehlers ultimate oscillator 2025 BandEdge site:traders.com

## Activity

    Searched for 'BandEdge' in https://traders.com/Documentation/FEEDbk_docs/2025/04/TradersTips.html

## Activity

    $ sed -n '248,251p' ts/indicators/core/descriptors.ts; rg -n 'it\(' ts/indicators/john-ehlers/ultimate-oscillator/ultimate-oscillator.spec.ts; sed -n '314,375p' rs/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.rs; sed -n '279,336p' go/indicators/johnehlers/ultimateoscillator/ultimateoscillator.go; cat notes/indicators/shared/data/ant-settings.json | head -48; cat notes/indicators/shared/skills/indicator-description/references/step-response.md | head -23; ls notes/indicators/shared/data | head; git status --short
      [IndicatorIdentifier.UltimateOscillatorEhlers, desc(IndicatorIdentifier.UltimateOscillatorEhlers, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
        out(0, S.Scalar, R.Oscillator, P.Own),
      ])],
      [IndicatorIdentifier.UltimateBands, desc(IndicatorIdentifier.UltimateBands, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    72:    it('matches all 16 reference fixtures across 252 bars', () => {
    104:    it('builds mnemonics, metadata, and descriptor properly', () => {
    198:    it('routes Bar, Scalar, Quote, and Trade entities consistently', () => {
    242:    it('annihilates constants and ramps, handles NaN/Inf/overflow/reset, and validates factory', () => {
            if sample.is_infinite() {
                return Err("sample must be finite or NaN".to_string());
            }
            if sample.is_nan() {
                return Ok(f64::NAN);
            }
    
            let (hp1, hp2) = if self.samples_seen < STARTUP_ZERO_COUNT {
                (0.0, 0.0)
            } else {
                let second_difference = sample - 2.0 * self.price_1 + self.price_2;
                let long_hp = self.long_c1 * second_difference
                    + self.long_c2 * self.long_output_1
                    + self.long_c3 * self.long_output_2;
                let short_hp = self.short_c1 * second_difference
                    + self.short_c2 * self.short_output_1
                    + self.short_c3 * self.short_output_2;
                (long_hp, short_hp)
            };
    
            if !hp1.is_finite() || !hp2.is_finite() {
                return Err("indicator high-pass arithmetic overflowed".to_string());
            }
    
            let signal = hp1 - hp2;
            if !signal.is_finite() {
                return Err("indicator signal arithmetic overflowed".to_string());
            }
    
            let square = signal * signal;
            if !square.is_finite() {
                return Err("indicator RMS square overflowed".to_string());
            }
    
            let write_index = self.rms_next;
            let next_rms_next = (write_index + 1) % RMS_LENGTH;
            let next_rms_count = if self.rms_count < RMS_LENGTH {
                self.rms_count + 1
            } else {
                RMS_LENGTH
            };
    
            let mut next_rms = self.last_rms;
            let mut next_output = self.last_output;
            let published = if next_rms_count < RMS_LENGTH {
                f64::NAN
            } else {
                let mut total = 0.0 + square;
                for lag in 1..RMS_LENGTH {
                    let ring_index = (write_index + RMS_LENGTH - lag) % RMS_LENGTH;
                    total = total + self.rms_squares[ring_index];
                }
                if !total.is_finite() {
                    return Err("indicator RMS window sum overflowed".to_string());
                }
                if total != 0.0 {
                    next_rms = (total / (RMS_LENGTH as f64)).sqrt();
                }
                if next_rms != 0.0 {
                    next_output = signal / next_rms;
                }
                if !next_output.is_finite() {
        if math.IsInf(sample, 0) {
            return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
        }
        if math.IsNaN(sample) {
            return math.NaN(), nil
        }
    
        var hp1, hp2 float64
        if s.samplesSeen < startupZeroCount {
            hp1 = 0.0
            hp2 = 0.0
        } else {
            secondDifference := sample - 2.0*s.price1 + s.price2
            hp1 = s.longC1*secondDifference + s.longC2*s.longOutput1 + s.longC3*s.longOutput2
            hp2 = s.shortC1*secondDifference + s.shortC2*s.shortOutput1 + s.shortC3*s.shortOutput2
        }
    
        if !isFiniteFloat(hp1) || !isFiniteFloat(hp2) {
            return math.NaN(), errors.New("indicator high-pass arithmetic overflowed")
        }
    
        signal := hp1 - hp2
        if !isFiniteFloat(signal) {
            return math.NaN(), errors.New("indicator signal arithmetic overflowed")
        }
    
        square := signal * signal
        if !isFiniteFloat(square) {
            return math.NaN(), errors.New("indicator RMS square overflowed")
        }
    
        writeIndex := s.rmsNext
        nextRMSNext := (writeIndex + 1) % rmsLength
        nextRMSCount := s.rmsCount
        if nextRMSCount < rmsLength {
            nextRMSCount++
        }
    
        nextRMS := s.lastRMS
        nextOutput := s.lastOutput
        published := math.NaN()
    
        if nextRMSCount == rmsLength {
            total := 0.0 + square
            for lag := 1; lag < rmsLength; lag++ {
                ringIndex := (writeIndex + rmsLength - lag) % rmsLength
                total = total + s.rmsSquares[ringIndex]
            }
            if !isFiniteFloat(total) {
                return math.NaN(), errors.New("indicator RMS window sum overflowed")
            }
            if total != 0.0 {
                nextRMS = math.Sqrt(total / rmsLength)
            }
            if nextRMS != 0.0 {
                nextOutput = signal / nextRMS
            }
            if !isFiniteFloat(nextOutput) {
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
    
    ant-settings.json
    ant.csv
    ✓ • 0ms

## Activity

    Searched the web for "The Ultimate Oscillator" "Ehlers" Traders.com April 2025

## Activity

    Searched the web for site:traders.com "The Ultimate Smoother" April 2024 Ehlers

## Activity

    Opened https://traders.com/Documentation/FEEDbk_docs/2025/04/TradersTips.html

## Assistant

# Proposed entry: Ultimate Oscillator (ULOSC)

**Author:** John F. Ehlers  
**Destination:** `notes/indicators/john-ehlers/ultimate-oscillator/`  
**Source:** `readme/indicators/john-ehlers/ultimate-oscillator/description.md`  
**Factory identifier:** `ultimateOscillatorEhlers`

I have read the description skill, its planning references, the supplied research document, the original article transcription and the implementations across all five languages. The destination does not yet exist, so there is no existing material to preserve.

The entry will describe **Ehlers’ 2025 Ultimate Oscillator**, not Larry Williams’ similarly named indicator.

## 1. Definition

The Ultimate Oscillator is a normalized bandpass oscillator that measures the signed contribution of price movements within a selected range of wavelengths, relative to their recent root mean square (RMS) amplitude.

Two parallel highpass filters extract different frequency ranges from the same price series. Subtracting their outputs produces a bandpass signal, which is divided by its trailing 100-sample RMS.

The result is a dimensionless, zero-centered oscillator. Its magnitude describes relative movement within the selected band, not absolute price momentum, a probability or a forecast of the next price movement.

**Central theme:** The distinction between frequency selection and amplitude normalization. Understanding these two operations separately explains several otherwise surprising properties of the oscillator.

## 2. History and development

Establish the progression from cancellation-based smoothing to cancellation-based oscillation.

- **April 2024 — The Ultimate Smoother.** Introduce Ehlers’ technique of constructing a lowpass filter by subtracting a highpass component from the original input. ([technical.traders.com](https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/))
- **April 2025 — The Ultimate Oscillator.** Explain how Ehlers extended the cancellation principle to two highpass filters with different critical periods. The magazine archive confirms the publication and authorship. ([technical.traders.com](https://technical.traders.com/archive/display2.asp?mo=APR&yr=2025))
- **April 2025 — Traders’ Tips.** Distinguish the published EasyLanguage implementation from subsequent platform adaptations, including their differences in initialization, coefficients and normalization. ([traders.com](https://traders.com/Documentation/FEEDbk_docs/2025/04/TradersTips.html))
- **Mesa Software paper.** Treat it as a parallel presentation of the method without assigning an unverified publication year. The local transcription is available, but the public PDF could not be independently retrieved.

Discuss Ehlers’ motivation to reduce lag while distinguishing the historical claim from the mathematical properties of the filter.

Include publication covers only if matching, permitted images can be established; otherwise use verified publication links.

## 3. Purpose and trading applications

Address four practical questions:

- **Direction:** Is the selected cyclical component currently positive or negative?
- **Turning points:** When does an oscillator slope reversal become observable?
- **Relative amplitude:** How large is the current movement compared with recent movements in the same frequency band?
- **Time-scale selection:** How does the interpretation change when the selected wavelengths change?

Use a market chart to contrast a movement where oscillator extrema closely follow price extrema with another where the correspondence breaks down.

Explain the difference between:

- A zero crossing of the oscillator.
- A zero crossing of its first difference.
- A local price extremum.
- Confirmation of an extremum using a subsequent observation.

These events need not coincide. The entry will not present their coincidence as evidence of profitability.

## 4. Intuition

### 4.1 Separating bass, midrange and treble

Develop the audio-filter analogy from Ehlers’ article.

Imagine two audio channels receiving the same recording. One removes only the bass, while the other removes both the bass and much of the midrange. Subtracting the second channel from the first isolates the frequencies on which they disagree.

Map this directly to the oscillator:

| Audio system | Ultimate Oscillator |
|---|---|
| Original recording | Input price |
| Bass | Slowly varying price components |
| Midrange | Selected cyclical movements |
| Treble | Rapid fluctuations |
| Two crossover frequencies | Two critical periods |
| Difference between channels | Raw bandpass signal |
| Automatic level adjustment | RMS normalization |

Explain why subtraction requires **parallel paths**, not a cascade, and why reversing the subtraction reverses the oscillator’s sign.

### 4.2 Measurement memory

Use the stored-energy analogy of inductors and capacitors to introduce recursive state, damping and transient behavior.

Relate the filter’s memory to its pole radius rather than the number of stored observations.

### 4.3 Relative size versus absolute size

Explain how normalization discards information about absolute amplitude.

A small, persistent oscillation and a much larger oscillation can produce nearly identical normalized readings. This is useful for comparing relative excursions but limits conclusions about the underlying economic magnitude.

### Proposed conceptual diagrams

- `parallel-cancellation.svg` — two parallel highpass paths, subtraction and the intermediate frequency band.
- `rms-normalization.svg` — separation of the instantaneous signal from its trailing 100-sample amplitude reference.

Both will be original, standalone SVG diagrams using the established visual conventions.

## 5. Parameters

| Public parameter | Symbol | Default | Accepted domain | Meaning |
|---|---:|---:|---|---|
| `bandEdge` | \(E\) | 20 | Finite, ≥ 1 | Short critical period, in samples |
| `bandwidth` | \(W\) | 2 | Finite, ≥ 1.4 | Ratio of long to short critical periods |
| RMS length | \(N\) | 100 | Fixed | Normalization window |
| `barComponent` | — | Close | Supported component | Bar input |
| `quoteComponent` | — | Mid | Supported component | Quote input |
| `tradeComponent` | — | Price | Supported component | Trade input |

Explain the coupled relationship

\[
P_{\mathrm{long}}=WE,\qquad P_{\mathrm{short}}=E.
\]

The approximate selected frequency interval is

\[
\frac{1}{WE}\lesssim f\lesssim\frac{1}{E}.
\]

Introduce octave separation:

\[
\text{Width in octaves}=\log_2 W.
\]

Clarify that critical periods describe gradual transitions rather than sharp boundaries, and that fractional periods are supported.

### Selected experimental settings

| Setting | Band edge | Bandwidth | Critical periods | Purpose |
|---|---:|---:|---|---|
| A | 10 | 2 | 10–20 | Shorter wavelengths |
| B | 20 | 2 | 20–40 | Library and published code default |
| C | 30 | 2 | 30–60 | Published chart comparison |
| D | 20 | 1.4 | 20–28 | Minimum permitted bandwidth |
| E | 20 | 4 | 20–80 | Wider frequency interval |

The published code uses `(20, 2)`, while the RealTest reproduction identifies `(30, 2)` as the setting used in Ehlers’ example chart. Both deserve explicit treatment. ([traders.com](https://traders.com/Documentation/FEEDbk_docs/2025/04/TradersTips.html))

## 6. Mathematical formulation

### 6.1 Critical periods and coefficients

Derive the coefficients for each critical period \(P\):

\[
\theta_P=\frac{\sqrt{2}\pi}{P},
\qquad
a_P=e^{-\theta_P},
\]

\[
c_{2,P}=2a_P\cos\theta_P,\qquad
c_{3,P}=-a_P^2,
\]

\[
c_{1,P}=\frac{1+c_{2,P}-c_{3,P}}{4}.
\]

Explain the full-precision constants used by zpano versus the printed EasyLanguage approximations.

### 6.2 Highpass recurrence

Introduce the second difference of price and derive the recursive update:

\[
h_t(P)=
c_{1,P}(x_t-2x_{t-1}+x_{t-2})
+c_{2,P}h_{t-1}(P)
+c_{3,P}h_{t-2}(P).
\]

Specify the first three zero highpass outputs and the beginning of recursion at zero-based index 3.

### 6.3 Parallel cancellation

\[
S_t=h_t(WE)-h_t(E).
\]

Explain the subtraction order, preservation of price units and rejection of constant and linear components.

### 6.4 RMS normalization

\[
Q_t=\sum_{k=0}^{99}S_{t-k}^{2},
\qquad
R_t=\sqrt{\frac{Q_t}{100}}.
\]

\[
O_t=\frac{S_t}{R_t}.
\]

Present the complete piecewise definitions preserving both conditional assignments when the sum of squares or RMS is zero.

Explain the distinction between RMS and population standard deviation:

\[
R_t^2=\sigma_{S,t}^2+\overline S_t^2.
\]

The standard-deviation interpretation is therefore conditional on the finite-window mean being sufficiently close to zero.

### 6.5 Range and invariance

Derive the exact mathematical bound:

\[
|O_t|
=
\frac{10|S_t|}{\sqrt{\sum_{k=0}^{99}S_{t-k}^{2}}}
\leq 10.
\]

Explain why:

- Values larger than one are entirely legitimate.
- The oscillator is not restricted to \([-1,1]\).
- Adding a constant to the input leaves the ideal output unchanged.
- Multiplying the input by a positive constant leaves the normalized output unchanged.
- The algebraic bound is not a recommended trading threshold.

### 6.6 Initialization and exceptional cases

Document the actual library behavior rather than simply reproducing the research prototype.

| Condition | Expected library behavior |
|---|---|
| First three valid inputs | Zero internal highpass outputs |
| First 99 valid inputs | Unavailable normalized output |
| 100th valid input | First published oscillator value |
| Constant input | Zero after priming |
| Aligned linear ramp | Zero after priming |
| Missing `NaN` input | Return `NaN` without advancing state |
| Infinite input | Rejected |
| Reset | Clear filter and normalization histories |

The missing-input policy is a material difference from the standalone research prototype, which rejects nonfinite observations. The production implementations explicitly handle `NaN` as a missing observation.

### 6.7 Worked numerical example

Use the shared 252-observation reference dataset to show the first valid calculation at index 99, including intermediate highpass values, their difference, RMS and final output.

The supplied reference gives the first default normalized value as approximately \(-2.34550990627494\). Reproduce it independently before including it in the article.

## 7. Step response

Use the standard scalar step from 100 to 110, with a fully primed initial plateau.

The most interesting result is an analytical prediction: **the first nonzero normalized response after an otherwise flat history should reach +10**, provided the raw response is positive.

At the transition, only the current signal contributes a nonzero square:

\[
R_{t_0}=\frac{|S_{t_0}|}{10},
\]

and consequently

\[
O_{t_0}=10\,\operatorname{sgn}(S_{t_0}).
\]

This provides a concrete demonstration of the theoretical range bound.

Investigate separately:

- The initial excursion.
- Subsequent sign reversals and ringing.
- Decay of the raw bandpass signal.
- Evolution of the normalization denominator.
- Behavior when the original excursion leaves the RMS window.
- Differences between the raw and normalized tails.

Do not assume that the normalized oscillator settles monotonically to zero simply because the raw signal decays.

## 8. Frequency response

This section will distinguish two fundamentally different systems.

### 8.1 Linear frequency response of the raw bandpass

Derive the highpass transfer function:

\[
H_P(z)=
\frac{c_{1,P}(1-z^{-1})^2}
{1-c_{2,P}z^{-1}-c_{3,P}z^{-2}}.
\]

Then derive

\[
B(z)=H_{WE}(z)-H_E(z).
\]

Establish:

- Double zeros at zero frequency for each highpass.
- Unit highpass gain at the Nyquist frequency.
- Cancellation at both frequency extremes in the difference.
- The generally fourth-order denominator.
- Frequency-dependent amplitude, phase and group delay.
- The relationship to the Ultimate Smoother.

Produce original analytical frequency-response plots for the **raw** signal, with independently checked numerical coordinates.

### 8.2 Empirical frequency behavior of the normalized oscillator

The rolling RMS makes the complete oscillator nonlinear. A conventional universal transfer function would therefore be misleading.

Use controlled sinusoidal experiments instead.

For a steady sinusoidal raw signal whose squared waveform completes an integer number of cycles inside the RMS window, derive the expected normalized amplitude:

\[
S_t=A\sin(\omega t+\phi)
\quad\Longrightarrow\quad
R=\frac{|A|}{\sqrt2}.
\]

Thus the normalized amplitude approaches \(\sqrt2\), even when the raw filter gains differ considerably.

This distinction will demonstrate why the final oscillator's plotted amplitude cannot be interpreted directly as a conventional bandpass gain curve.

### 8.3 Examining the no-lag claim

Compare phase delay, group delay, oscillator extrema and confirmed turning points.

Explain how close visual alignment at particular wavelengths can coexist with frequency-dependent phase shift and causal detection latency.

## 9. Figure inventory

All settings refer to the parameter cases defined in Section 5.

| Stem | Experiment and input | Settings | Prediction and numerical checks |
|---|---|---|---|
| `s01` | Shared ANT one-minute trade fixture; last 2,048 observations with prior warmup; visible 11 December 2026, 09:15–16:15 local fixture time | A, B, C | Compare directional intervals, zero crossings and extrema against price; identify a counterexample to apparent alignment. |
| `s02` | Same market data and visible interval | D, B, E | Isolate bandwidth effects; compare crossing counts, extrema and time beyond ±1 without assuming a monotonic amplitude ordering. |
| `s03` | Step from 100 to 110 at index 128; 128 initial and 512 subsequent observations | A, B, C | Verify initial +10 response, first sign reversal, extremum offsets and late-window behavior. |
| `s04` | Identical step and history | D, B, E | Compare bandwidth effects on ringing and normalization; inspect the departure of the jump from the RMS window. |
| `s05` | Noiseless sinusoid, center 100, amplitude 2, period 8 | B | Short-wavelength control; compare weak raw response with normalized amplitude. |
| `s06` | Same sinusoid, period 25 | B | Selected-band response; measure phase displacement and normalized range. |
| `s07` | Same sinusoid, period 100 | B | Long-wavelength control; distinguish raw attenuation from normalized persistence. |
| `s08` | Repeat period 25 with amplitude 4 | B | Verify positive-scale invariance against `s06`. |
| `s09` | Combined periods 8, 25 and 100, each amplitude 2, center 100 | A, B, C | Demonstrate frequency selection when components compete under a common RMS denominator. |
| `s10` | Period 25, amplitude 2, followed by a sustained increase to amplitude 6 | B | Measure the immediate normalized excursion and subsequent adaptation of the trailing RMS. |
| `raw-frequency-edge.svg` | Analytical raw bandpass response, 4,096 frequency intervals | A, B, C | Compare gain, peak frequency and endpoint cancellation. |
| `raw-frequency-width.svg` | Same frequency grid | D, B, E | Measure the change in frequency coverage and peak gain. |
| `raw-phase-delay.svg` | Analytical phase and group delay over meaningful-gain regions | A, B, C | Test the limits of the no-lag characterization and exclude phase at spectral zeros. |
| `step-decomposition.svg` | Raw signal, rolling RMS and normalized response from `s03` | B | Explain how numerator and denominator decay differently. |

For periodic experiments, use 2,000 observations with zero initial phase, discard the first 1,000 for steady-state measurements, and compare complete cycles. Check convergence against longer histories. For the amplitude transition, change amplitude at index 1,000 and retain both regimes.

The analytical frequency plots will describe the internal linear stage only. They will not be presented as `ifres` measurements of the complete normalized oscillator.

## 10. Interpretation and limitations

Conclude by reconciling the market observations with the controlled experiments.

- **Sign is not the prevailing trend.** The oscillator measures a selected component of price movement.
- **Magnitude is relative.** A large normalized excursion does not necessarily represent a large price change.
- **RMS is not automatically standard deviation.** The denominator does not subtract the finite-window mean.
- **Zero crossings are not forecasts.** The oscillator remains causal.
- **Band edges are not exact cutoffs.** Components outside the nominal interval can remain visible.
- **Normalization can conceal attenuation.** A weak isolated component can produce a substantial normalized oscillation.
- **Priming is not convergence.** The first valid reading need not represent settled recursive state.

Briefly contrast the method with the Ultimate Smoother, conventional bandpass filters, the Ultimate Strength Index and Larry Williams’ Ultimate Oscillator.

## 11. References and appendices

### References

Use APA 7 author–date citations and a matching `references.bib`. Prioritize:

1. Ehlers, J. F. (2024, April). *The Ultimate Smoother*.
2. Ehlers, J. F. (2025, April). *The Ultimate Oscillator*.
3. Ehlers’ corresponding Mesa Software papers, where independently supportable.
4. April 2025 *Traders’ Tips*, including named platform contributors where their implementations are discussed.

Retain additional books and articles from the supplied bibliography only when they substantiate a claim actually made in the entry.

### Appendices

- **Appendix A — Transfer functions and pole locations.** Complete algebra, stability, transient memory, endpoint cancellation and the Ultimate Smoother identity.
- **Appendix B — RMS normalization identities.** Range bound, translation and scaling invariance, sinusoidal normalization and finite-window effects.
- **Appendix C — Reproduction and implementation differences.** Experimental settings, initialization, numerical precision, platform variants and selected reference values.

## 12. Deliverables and verification

After approval, create:

```text
notes/indicators/john-ehlers/ultimate-oscillator/
├── readme.md
├── references.bib
└── assets/
    ├── run.sh
    ├── s01.json … s10.json
    ├── s01.html … s10.html
    ├── s01.svg … s10.svg
    ├── synthetic input recipes and CSV files
    ├── analytical figure generation scripts
    ├── parallel-cancellation.svg
    ├── rms-normalization.svg
    ├── step-decomposition.svg
    ├── raw-frequency-edge.svg
    ├── raw-frequency-width.svg
    └── raw-phase-delay.svg
```

Verification will cover:

- All 16 existing reference cases across the five language implementations, including missing-value positions and the project’s numerical precision target.
- Independent calculations of the raw filter response and normalized output.
- Constant, ramp, step, sinusoidal, mixed-frequency and amplitude-transition behavior.
- Reproducible generation of standalone HTML and matching SVG charts.
- Visual inspection at full size and article width.
- Mathematical notation, internal links, APA references and BibTeX consistency.

No library changes are planned.

---

**Approval requested:** I recommend proceeding with this outline and the ten chart studies, particularly the separate treatment of raw frequency selection and normalized amplitude. That distinction should make this entry substantially more informative than a straightforward transcription of the original article.

Following the skill’s mandatory approval checkpoint, I have not created files or generated figures yet.

## Activity

    $ git status --short; rg --files --hidden notes readme -g AGENTS.md; cat notes/indicators/shared/skills/indicator-description/SKILL.md; ls -la notes/indicators/john-ehlers/ultimate-oscillator/; wc -l readme/indicators/john-ehlers/ultimate-oscillator/description.md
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.15-29-07.account_get-access-token.81.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.15-29-07.account_get-access-token.81.log'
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.15-29-08.version.202.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.15-29-08.version.202.log'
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
    ✗ (-1) • 36m 37s

## User

please implement

## Assistant

I’ll check the chart tools and neighboring entries, then build the approved studies and article.

## Activity

    $ git status --short; ls -l notes/indicators/shared; ls notes/indicators/john-ehlers/ultimate-smoother/assets; ls -l go/{istudy,ifres}; which node go rustc zig chromium; ls ~/.npm/_npx/*/node_modules/playwright*/package.json; ls notes/indicators/john-ehlers/ultimate-oscillator; cat notes/indicators/shared/skills/indicator-description/templates/run.sh; cat notes/indicators/shared/skills/indicator-description/templates/step-response.json; cat notes/indicators/shared/skills/indicator-description/templates/study.json
    total 452
    -rwxr-xr-x 1 dev dev    240 Dec 29 21:21 build-ifres.sh
    -rwxr-xr-x 1 dev dev    243 Dec 29 21:21 build-istudy.sh
    drwxr-xr-x 2 dev dev   4096 Dec 25 21:42 d3
    drwxr-xr-x 2 dev dev   4096 Dec 26 21:01 data
    -rw-r--r-- 1 dev dev  52353 Nov 30 21:46 generators.js
    -rw-r--r-- 1 dev dev  13596 Dec 14 14:40 heatmap-editor.html
    -rw-r--r-- 1 dev dev 119438 Dec 25 21:52 indicator-fres.html
    -rw-r--r-- 1 dev dev 148084 Dec 25 22:32 indicator-study.html
    -rw-r--r-- 1 dev dev   1390 Dec 25 22:37 make-fres.cjs
    -rwxr-xr-x 1 dev dev    438 Dec 29 21:21 make-fres.sh
    -rw-r--r-- 1 dev dev   1244 Dec 25 22:32 make-study.cjs
    -rwxr-xr-x 1 dev dev    441 Dec 29 21:21 make-study.sh
    drwxr-xr-x 4 dev dev   4096 Dec 30 20:23 skills
    -rw-r--r-- 1 dev dev  81452 Dec 25 21:50 synthetic-data.html
    fr01.html
    fr01.json
    fr01.svg
    fr02.html
    fr02.json
    fr02.svg
    highpass-cancellation.svg
    pole-zero-diagram.svg
    ramp-reversal.csv
    ramp-reversal.json
    response.go
    run.sh
    s01.html
    s01.json
    s01.svg
    s02.html
    s02.json
    s02.svg
    s03.html
    s03.json
    s03.svg
    s04.html
    s04.json
    s04.svg
    s05.html
    s05.json
    s05.svg
    step-up.csv
    step-up.json
    -rwxr-xr-x 1 dev dev 8583204 Dec 29 21:48 go/ifres
    -rwxr-xr-x 1 dev dev 9593043 Dec 29 21:11 go/istudy
    /home/dev/.nvm/versions/node/v26.13.0/bin/node
    /usr/local/bin/go
    /home/dev/.cargo/bin/rustc
    /usr/local/bin/zig
    /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright-core/package.json
    /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright/package.json
    ls: cannot access 'notes/indicators/john-ehlers/ultimate-oscillator': No such file or directory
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
    ✓ • 0ms

## Activity

    $ cd notes/indicators/shared/skills/indicator-description; cat references/quality-review.md templates/description.md; cat recipes/{step-up,sine}.json; ls recipes; cat scripts/export-svg.cjs | head -110; cat ../../make-study.sh; cat references/indicator-study.md | tail -50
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
        "entityKind": "scalar",
        "generatorKind": "step",
        "sampleCount": 384,
        "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        "step": { "value1": 100, "length1": 128, "value2": 110, "length2": 256 }
    }
    cat: recipes/sine.json: No such file or directory
    linear-period-sweep.json
    step-up.json
    three-sinusoids.json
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
    ✓ • 0ms

## Activity

    $ cd notes/indicators/shared/skills/indicator-description; ls recipes; cat recipes/step-up.json; cat references/synthetic-data.md | head -38; tail -12 references/frequency-response.md; cat scripts/export-svg.cjs | head -78; cd ../../../../../; ls ~/.cache/ms-playwright; python3 -c 'import numpy,matplotlib;print(matplotlib.__version__)'; ls ts/node_modules/.bin/{tsc,jasmine}; ls -l ts/dist/indicators/john-ehlers/ultimate-oscillator; rg -n 'test "|fn test_|func Test|def test_' zig/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.zig rs/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.rs go/indicators/johnehlers/ultimateoscillator/*test.go py/indicators/john_ehlers/ultimate_oscillator/test_ultimate_oscillator.py | head -23
    linear-period-sweep.json
    step-up.json
    three-sinusoids.json
    {
        "entityKind": "scalar",
        "generatorKind": "step",
        "sampleCount": 384,
        "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        "step": { "value1": 100, "length1": 128, "value2": 110, "length2": 256 }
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
    ## Layout decisions
    
    | Question | Starting view | Check |
    |---|---|---|
    | How much of a swing survives? | `xMode: period`, `xScale: log`, `yMode: amplitudePct` | 100% is the reference, not a guarantee of unity gain. Include peaks above it. |
    | Where does rejection start? | `amplitudeDb`, log period or linear `frequency` | A conventional half-power point is about −3.01 amplitude dB **relative to the intended passband**. Verify the reference first. |
    | What fraction of power remains? | `powerPct`, linear y | 50% power corresponds to about 70.71% amplitude. Don't read it as a halving of amplitude. |
    | Does delay vary? | `phaseDeg` for wrapping, `phaseDegUnwrapped` for continuous regions | Pair with amplitude, zoom the useful passband, check a known phase analytically. |
    
    `layout.charts` is an array of subplots; the root also supplies defaults. Start with one column, aligned x ranges and the same series colors. Set `columns`, `height`, `gap`, `legend` (`shared` or `perChart`), `margin` and `grid` as needed. Select `series` by key, or use `lines` with `series`, `color`, `width`, `dash`, `mnemonic`. Use `interpolation: linear` around sharp notches. Prefer `minPeriod/maxPeriod`, `minFrequency/maxFrequency`, `minDb/maxDb`, `minPct/maxPct`, `minDeg/maxDeg`; generic `xMin/xMax/yMin/yMax` override them. Log x requires strictly positive bounds. `horizontals` and `verticals` can extend the domain. Keep labels and units visible.
    
    Check the union of all plotted ranges, then choose explicit limits with headroom. Separate curves if one compresses the others. If a useful close-up omits deep notches, disclose the clipping or add an overview. For an SMA sanity check, the first theoretical null is at period $N_{\rm window}$ and the main-lobe delay is $(N_{\rm window}-1)/2$ samples; a discrete grid need not hit that exact zero.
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
    chromium-1228
    chromium_headless_shell-1228
    ffmpeg-1011
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
        import numpy,matplotlib;print(matplotlib.__version__)
        ^^^^^^^^^^^^^^^^^^^^^^^
    ModuleNotFoundError: No module named 'matplotlib'
    ts/node_modules/.bin/jasmine
    ts/node_modules/.bin/tsc
    total 248
    -rw-r--r-- 1 dev dev   232 Dec 31 15:13 output.d.ts
    -rw-r--r-- 1 dev dev   218 Dec 31 15:13 output.d.ts.map
    -rw-r--r-- 1 dev dev   387 Dec 31 15:13 output.js
    -rw-r--r-- 1 dev dev   278 Dec 31 15:13 output.js.map
    -rw-r--r-- 1 dev dev  1413 Dec 31 15:13 params.d.ts
    -rw-r--r-- 1 dev dev   773 Dec 31 15:13 params.d.ts.map
    -rw-r--r-- 1 dev dev  1261 Dec 31 15:13 params.js
    -rw-r--r-- 1 dev dev  1107 Dec 31 15:13 params.js.map
    -rw-r--r-- 1 dev dev   990 Dec 31 15:14 testdata.d.ts
    -rw-r--r-- 1 dev dev  1021 Dec 31 15:14 testdata.d.ts.map
    -rw-r--r-- 1 dev dev 71881 Dec 31 15:14 testdata.js
    -rw-r--r-- 1 dev dev 63397 Dec 31 15:14 testdata.js.map
    -rw-r--r-- 1 dev dev  2390 Dec 31 15:13 ultimate-oscillator.d.ts
    -rw-r--r-- 1 dev dev  2153 Dec 31 15:13 ultimate-oscillator.d.ts.map
    -rw-r--r-- 1 dev dev  9965 Dec 31 15:13 ultimate-oscillator.js
    -rw-r--r-- 1 dev dev  9410 Dec 31 15:13 ultimate-oscillator.js.map
    -rw-r--r-- 1 dev dev    65 Dec 31 15:14 ultimate-oscillator.spec.d.ts
    -rw-r--r-- 1 dev dev   190 Dec 31 15:14 ultimate-oscillator.spec.d.ts.map
    -rw-r--r-- 1 dev dev 14736 Dec 31 15:14 ultimate-oscillator.spec.js
    -rw-r--r-- 1 dev dev 15445 Dec 31 15:14 ultimate-oscillator.spec.js.map
    rs/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.rs:487:    fn test_reference_fixtures() {
    rs/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.rs:532:    fn test_mnemonic_metadata_and_descriptor() {
    rs/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.rs:644:    fn test_entity_adapters_match_scalar_stream() {
    rs/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.rs:706:    fn test_constants_ramps_nan_inf_overflow_reset_and_validation() {
    zig/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.zig:475:test "Ehlers UltimateOscillator: matches all 16 reference cases across 252 bars" {
    zig/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.zig:507:test "Ehlers UltimateOscillator: mnemonic, metadata, and descriptor" {
    zig/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.zig:561:test "Ehlers UltimateOscillator: entity adapters and vtable match scalar stream" {
    zig/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.zig:620:test "Ehlers UltimateOscillator: constants, ramps, NaN, Inf, overflow, reset, and validation" {
    py/indicators/john_ehlers/ultimate_oscillator/test_ultimate_oscillator.py:74:    def test_reference_fixtures_all_16_cases(self) -> None:
    py/indicators/john_ehlers/ultimate_oscillator/test_ultimate_oscillator.py:111:    def test_mnemonics_metadata_and_descriptor(self) -> None:
    py/indicators/john_ehlers/ultimate_oscillator/test_ultimate_oscillator.py:221:    def test_entity_routing(self) -> None:
    py/indicators/john_ehlers/ultimate_oscillator/test_ultimate_oscillator.py:271:    def test_dc_ramp_conditionals_nan_inf_overflow_reset_and_validation(self) -> None:
    go/indicators/johnehlers/ultimateoscillator/ultimateoscillator_test.go:64:func TestUltimateOscillatorReferenceFixtures(t *testing.T) {
    go/indicators/johnehlers/ultimateoscillator/ultimateoscillator_test.go:118:func TestUltimateOscillatorMnemonicsMetadataAndDescriptor(t *testing.T) {
    go/indicators/johnehlers/ultimateoscillator/ultimateoscillator_test.go:226:func TestUltimateOscillatorEntityRouting(t *testing.T) {
    go/indicators/johnehlers/ultimateoscillator/ultimateoscillator_test.go:270:func TestUltimateOscillatorPropertiesAndEdgeCases(t *testing.T) {
    go/indicators/johnehlers/ultimateoscillator/output_test.go:9:func TestOutputString(t *testing.T) {
    go/indicators/johnehlers/ultimateoscillator/output_test.go:29:func TestOutputIsKnown(t *testing.T) {
    go/indicators/johnehlers/ultimateoscillator/output_test.go:49:func TestOutputMarshalJSON(t *testing.T) {
    go/indicators/johnehlers/ultimateoscillator/output_test.go:65:func TestOutputUnmarshalJSON(t *testing.T) {
    ✓ • 170ms

## Activity

    Opened https://traders.com/Documentation/FEEDbk_docs/2025/04/TradersTips.html

## Activity

    Searched the web for site:traders.com Traders' tips April 2025 Ehlers Ultimate Oscillator Bandedge 30

## Activity

    $ head -20 notes/indicators/shared/data/ant.csv | head -2; cat notes/indicators/shared/skills/indicator-description/recipes/three-sinusoids.json; cat ts/package.json | head -42; which apply_patch; head -28 py/indicators/john_ehlers/ultimate_oscillator/test_ultimate_oscillator.py; cat notes/indicators/shared/make-study.sh; rg '30|RealTest|MetaStock|TradingView|—' ../znote/inputs/john-ehlers/tasc/2025-04-the-ultimate-oscillator/tips/tips.md | head -35; ls -d /tmp/*katex* /tmp/*mathjax*; rg -n 'tolerance|epsilon|1e-' {go/indicators/johnehlers/ultimateoscillator/ultimateoscillator_test.go,ts/indicators/john-ehlers/ultimate-oscillator/ultimate-oscillator.spec.ts} | head -15
    2026-11-24 04:00;85.11;81518.42554499999
    2026-11-24 04:01;84.93;156138.434709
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
    /home/dev/.codex/tmp/arg0-linux/codex-arg0KtgsAo/apply_patch
    """Tests for Ehlers' Ultimate Oscillator indicator."""
    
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
    from py.indicators.john_ehlers.ultimate_oscillator import test_testdata as data
    from py.indicators.john_ehlers.ultimate_oscillator.output import (
        UltimateOscillatorOutput,
    )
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
    # Traders' Tips — April 2025
    *—John Robinson, TradeStation Securities, Inc., [www.TradeStation.com](http://www.tradestation.com/)*
    ## MetaStock
    John Ehlers' article in this issue, "The Ultimate Oscillator," introduces his indicator of the same name. Here is the formula to add that indicator to MetaStock:
    **Code file:** [MetaStock_UltimateOscillator.txt](MetaStock_UltimateOscillator.txt)
    *—William Golson, MetaStock Technical Support, [MetaStock.com](http://metastock.com/)*
    **FIGURE 2: WEALTH-LAB.** A simple trading strategy based on John Ehlers' UltimateOscillator (30, 2) is demonstrated on a chart of the emini S&P 500 continuous futures contract. The oscillator is plotted in the bottom pane.
    *—Robert Sucher, Wealth-Lab team, [www.wealth-lab.com](http://www.wealth-lab.com/)*
    *—NinjaTrader, LLC, [www.ninjatrader.com](http://www.ninjatrader.com/)*
    ## RealTest
    Provided here is coding for use in the RealTest platform to implement John Ehlers' indicator described in his article in this issue, "The Ultimate Oscillator."
        BandEdge:    30 // note author's code says 20 but chart in article shows 30
    **Code file:** [RealTest_UltimateOscillator.rts](RealTest_UltimateOscillator.rts)
    Figure 4 plots an example of the UltimateOscillator in RealTest. The chart replicates Ehlers' chart in his article using the parameters (30, 2), meaning that one highpass filter has a critical period of 30 and the other has a critical period of 60.
    ![Figure 4: RealTest](assets/TT-Realtest.gif)
    **FIGURE 4: REALTEST.** Here you see an example of John Ehlers' UltimateOscillator (30, 2) plotted on a daily chart of the emini S&P 500 continuous futures contract.
    *—Marsten Parker, MHP Trading, mhp@mhptrading.com*
    ## TradingView
    The TradingView Pine Script code here implements the oscillator introduced in John Ehlers' article in this issue, "The Ultimate Oscillator." Ehlers' oscillator uses Ehlers' method of reducing lag.
    //    Language: TradingView's Pine Script® v6
    // Provided By: PineCoders, for TradingView.com
    import TradingView/ta/9 as ta
    **Code file:** [TradingView_UltimateOscillator.pine](TradingView_UltimateOscillator.pine)
    The script is available on TradingView from the PineCodersTASC account: [https://www.tradingview.com/u/PineCodersTASC/#published-scripts](https://www.tradingview.com/u/PineCodersTASC/#published-scripts).
    ![Figure 5: TradingView](assets/TT-Tradingview.gif)
    *—PineCoders, for TradingView, [www.TradingView.com](http://www.tradingview.com/)*
    *—Ward Systems Group, Inc., sales@wardsystems.com, [www.neuroshell.com](http://www.neuroshell.com/)*
    *—Petra Volkova, The Zorro Project by oP group Germany, [https://zorro-project.com](https://zorro-project.com)*
    band_edge=30
    **FIGURE 8: PYTHON.** The UltimateOscillator is shown plotted on a daily chart of the S&P 500 index. The chart replicates John Ehlers's chart in his article, using (30, 2) as the input parameters, meaning that one highpass has a critical period of 30 and the other has a critical period of 60.
    *—Rajeev Jain, jainraje@yahoo.com*
    *—Ron McAllister, Excel and VBA programmer, rpmac_xltt@sprynet.com*
    ls: cannot access '/tmp/*katex*': No such file or directory
    ls: cannot access '/tmp/*mathjax*': No such file or directory
    ts/indicators/john-ehlers/ultimate-oscillator/ultimate-oscillator.spec.ts:30:const EXACT_TOLERANCE = 1e-13;
    ts/indicators/john-ehlers/ultimate-oscillator/ultimate-oscillator.spec.ts:60:    tolerance: number,
    ts/indicators/john-ehlers/ultimate-oscillator/ultimate-oscillator.spec.ts:68:    expect(Math.abs(actual - expected)).withContext(context).toBeLessThanOrEqual(tolerance);
    ts/indicators/john-ehlers/ultimate-oscillator/ultimate-oscillator.spec.ts:253:                    expectCloseOrNaN(constOut, 0.0, 1e-12, 'constant');
    ts/indicators/john-ehlers/ultimate-oscillator/ultimate-oscillator.spec.ts:254:                    expectCloseOrNaN(rampOut, 0.0, 1e-10, 'ramp');
    go/indicators/johnehlers/ultimateoscillator/ultimateoscillator_test.go:17:    exactTolerance   = 1e-13
    go/indicators/johnehlers/ultimateoscillator/ultimateoscillator_test.go:47:func assertCloseOrNaN(t *testing.T, actual, expected, tolerance float64, label string) {
    go/indicators/johnehlers/ultimateoscillator/ultimateoscillator_test.go:59:    if diff > tolerance {
    go/indicators/johnehlers/ultimateoscillator/ultimateoscillator_test.go:60:        t.Fatalf("%s: got %.17g, want %.17g (diff %.3e > %.3e)", label, actual, expected, diff, tolerance)
    go/indicators/johnehlers/ultimateoscillator/ultimateoscillator_test.go:284:                assertCloseOrNaN(t, constOut, 0.0, 1e-12, "constant")
    go/indicators/johnehlers/ultimateoscillator/ultimateoscillator_test.go:285:                assertCloseOrNaN(t, rampOut, 0.0, 1e-10, "ramp")
    ✓ • 0ms

## Assistant

I’ll run the five fixture suites and check their tolerances.

## Activity

    $ cd zig && zig build test -Dtest-filter='Ehlers UltimateOscillator' --summary all >/tmp/ulosc-zig.log 2>&1; result=$?; head -6 /tmp/ulosc-zig.log; exit $result
    error: checking cache failed: manifest_create ReadOnlyFileSystem
    ✗ (2) • 0ms

## Activity

    $ cd rs && cargo test --lib john_ehlers::ultimate_oscillator >/tmp/ulosc-rust.log 2>&1; result=$?; tail -12 /tmp/ulosc-rust.log; exit $result
    warning: `zpano` (lib test) generated 107 warnings (run `cargo fix --lib -p zpano --tests` to apply 10 suggestions)
        Finished `test` profile [unoptimized + debuginfo] target(s) in 0.02s
         Running unittests src/lib.rs (target/debug/build/zpano/c8f1cd57caebed68/out/zpano-c8f1cd57caebed68)
    
    running 4 tests
    test indicators::john_ehlers::ultimate_oscillator::ultimate_oscillator::tests::test_mnemonic_metadata_and_descriptor ... ok
    test indicators::john_ehlers::ultimate_oscillator::ultimate_oscillator::tests::test_entity_adapters_match_scalar_stream ... ok
    test indicators::john_ehlers::ultimate_oscillator::ultimate_oscillator::tests::test_reference_fixtures ... ok
    test indicators::john_ehlers::ultimate_oscillator::ultimate_oscillator::tests::test_constants_ramps_nan_inf_overflow_reset_and_validation ... ok
    
    test result: ok. 4 passed; 0 failed; 0 ignored; 0 measured; 2424 filtered out; finished in 0.01s
    
    ✓ • 0ms

## Activity

    $ cd go && go test ./indicators/johnehlers/ultimateoscillator -count=1
    ok      zpano/indicators/johnehlers/ultimateoscillator    0.006s
    ✓ • 259ms

## Activity

    $ python3 -m unittest py.indicators.john_ehlers.ultimate_oscillator.test_ultimate_oscillator; cd ts && node --loader ./loader.js node_modules/.bin/jasmine dist/indicators/john-ehlers/ultimate-oscillator/ultimate-oscillator.spec.js
    ....
    ----------------------------------------------------------------------
    Ran 4 tests in 0.100s
    
    OK
    (node:44) ExperimentalWarning: `--experimental-loader` may be removed in the future; instead use `register()`:
    --import 'data:text/javascript,import { register } from "node:module"; import { pathToFileURL } from "node:url"; register("./loader.js", pathToFileURL("./"));'
    (Use `node --trace-warnings ...` to show where the warning was created)
    Started
    ....
    
    
    4 specs, 0 failures
    Finished in 0.367 seconds
    ✓ • 1.48s

## Activity

    $ zig build test -Dtest-filter='Ehlers UltimateOscillator' --summary all
    Build Summary: 73/73 steps succeeded; 9/9 tests passed
    test success
    +- run test success 14ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 6ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 9ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 9ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 8ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:149M
    +- run test success 6ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:149M
    +- run test success 10ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:148M
    +- run test success 16ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 12ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:152M
    +- run test success 6ms MaxRSS:8M
    |  +- compile test debug native success 911ms MaxRSS:150M
    +- run test success 8ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:154M
    +- run test success 5ms MaxRSS:8M
    |  +- compile test debug native success 918ms MaxRSS:151M
    +- run test success 5ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 16ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 7ms MaxRSS:8M
    |  +- compile test debug native success 835ms MaxRSS:150M
    +- run test success 19ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 8ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 10ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:152M
    +- run test success 9ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test 4 pass (4 total) 90ms MaxRSS:7M
    |  +- compile test debug native success 2s MaxRSS:533M
    +- run test success 9ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 7ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 16ms MaxRSS:5M
    |  +- compile test debug native success 1s MaxRSS:149M
    +- run test success 7ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 7ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 8ms MaxRSS:5M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 18ms MaxRSS:5M
    |  +- compile test debug native success 1s MaxRSS:199M
    +- run test success 5ms MaxRSS:8M
    |  +- compile test debug native success 600ms MaxRSS:151M
    +- run test 5 pass (5 total) 8ms MaxRSS:8M
    |  +- compile test debug native success 939ms MaxRSS:160M
    +- run test success 6ms MaxRSS:8M
    |  +- compile test debug native success 863ms MaxRSS:150M
    +- run test success 13ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 5ms MaxRSS:8M
    |  +- compile test debug native success 606ms MaxRSS:149M
    +- run test success 6ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 8ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 5ms MaxRSS:8M
    |  +- compile test debug native success 793ms MaxRSS:522M
    +- run test success 6ms MaxRSS:8M
       +- compile test debug native success 1s MaxRSS:523M
    
    ✓ • 4.70s

## Reasoning

I'm focusing on producing a strategy for analyzing embedded JSON using Python. I want to create a custom score and export to HTML, making sure to use shared scripts for precision. I'll also check the date labels for accuracy!

## Activity

    $ cat notes/indicators/shared/make-study.cjs; cat notes/indicators/shared/skills/indicator-description/scripts/generate-synthetic.cjs | head -80; head -4 notes/indicators/john-ehlers/ultimate-smoother/assets/step-up.csv; rg -n 'multiSinusoid|formatCsv|toFixed\(' notes/indicators/shared/generators.js | head -34; head -55 notes/indicators/john-ehlers/ultimate-smoother/assets/s03.json; sed -n '62,93p' go/indicators/johnehlers/ultimateoscillator/ultimateoscillator_test.go; rg -n 'const .*TOLERANCE|const .*tolerance' ts/indicators/john-ehlers/ultimate-oscillator/ultimate-oscillator.spec.ts; rg -l 'katex.min.js|mathjax.js' --files-with-matches notes -g '*.html' | head -3; find /home/dev -name 'katex.js' -o -name 'katex.min.js' 2>/dev/null | head
    const { mkdirSync, readFileSync, writeFileSync } = require('node:fs');
    const { dirname, join } = require('node:path');
    
    const [dataPath, layoutPath, outputPath = 'study.html'] = process.argv.slice(2);
    if (!dataPath || !layoutPath) {
      throw new Error('Usage: node make-study.cjs data.json layout.json [output.html]');
    }
    
    const inlineJson = filePath => JSON.stringify(JSON.parse(readFileSync(filePath, 'utf8')))
      .replaceAll('<', '\\u003c');
    
    const d3v7min = readFileSync(join(__dirname, './d3/d3.v7.min.js'), 'utf8')
      .replaceAll('</script', '<\\/script');
    
    const primitives = readFileSync(join(__dirname, './d3/d3-primitives.js'), 'utf8')
      .replaceAll('</script', '<\\/script');
    
    const script = `<script>
    loadFile(${inlineJson(layoutPath)}, 'embedded layout');
    loadFile(${inlineJson(dataPath)}, 'embedded data');
    </script>`;
    
    const html = readFileSync(join(__dirname, 'indicator-study.html'), 'utf8')
      .replace('<script src="./d3/d3.v7.min.js"></script>', () => `<script>\n${d3v7min}\n</script>`)
      .replace('<script src="./d3/d3-primitives.js"></script>', () => `<script>\n${primitives}\n</script>`)
      .replace('</body>', () => `${script}\n</body>`);
    
    mkdirSync(dirname(outputPath), { recursive: true });
    writeFileSync(outputPath, html);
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
    # Step (scalar, 384 samples, day1)
    # step(100[128] ➜ 110[256])
    # time;value
    2025-01-02;100
    23:    'multiSinusoid',
    226:      const cChirpSweepSamples = this.sweepSamples.toFixed(0);
    231:        moniker = `${moniker}, ${this.phaseInPi.toFixed(2)}\u2219\u03c0`;
    239:        moniker = `${moniker} + noise(${this.noiseRatio.toFixed(2)})`;
    648:      const h = (Number(p.hurstExponent) || 0.63).toFixed(2);
    653:      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
    676:      const mu = (numOr(p.drift, 0.05)).toFixed(2);
    677:      const sigma = (numOr(p.volatility, 0.2)).toFixed(2);
    683:      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
    710:      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
    738:      const dutyText = Math.abs(dutyCycle - 0.5) > 0.005 ? `, duty=${dutyCycle.toFixed(2)}` : '';
    740:      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
    778:      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
    807:      const phasePart = Math.abs(phaseInPi) > 0.00005 ? `, ${phaseInPi.toFixed(2)}\u2219\u03c0` : '';
    809:      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
    813:    if (kind === 'multiSinusoid') {
    814:      const p = cfg.multiSinusoid || {};
    851:        const ph = Math.abs(c.phaseInPi) > 0.00005 ? `,${c.phaseInPi.toFixed(2)}\u03c0` : '';
    855:      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
    1284:      multiSinusoid: {
    1313:      case 'multiSinusoid': return 'Multiple sinusoids';
    1320:      case 'multiSinusoid': return 'multi-sinusoid';
    1346:      multiSinusoid: { ...def.multiSinusoid, ...((userCfg && userCfg.multiSinusoid) || {}) },
    1407:  function formatCsvNumber(value, decimals) {
    1414:    const fixed = value.toFixed(digits);
    1449:  function formatCsv(dataset, csvOverrides) {
    1479:        cells[c] = formatCsvNumber(row[columns[c]], opts.decimals);
    1513:    formatCsvNumber,
    1514:    formatCsv,
    {
        "description": "Three smoothers on ANT: ULSM(20), Super Smoother(20) and EMA with alpha 0.15",
        "include": "s01.json",
        "indicators": [
            {
                "identifier": "ultimateSmoother",
                "params": {
                    "period": 20
                },
                "outputs": {
                    "0": {
                        "color": "#81c784",
                        "width": 2.2
                    }
                }
            },
            {
                "identifier": "superSmoother",
                "params": {
                    "shortestCyclePeriod": 20
                },
                "outputs": {
                    "0": {
                        "color": "#64b5f6",
                        "width": 2,
                        "dash": "5,2"
                    }
                }
            },
            {
                "identifier": "exponentialMovingAverage",
                "params": {
                    "smoothingFactor": 0.15
                },
                "outputs": {
                    "0": {
                        "color": "#ff8a80",
                        "width": 2,
                        "dash": "10,3"
                    }
                }
            }
        ]
    }
    }
    
    func TestUltimateOscillatorReferenceFixtures(t *testing.T) {
        t.Parallel()
    
        if len(testInput) != 252 {
            t.Fatalf("len(testInput) = %d, want 252", len(testInput))
        }
    
        for _, rc := range allReferenceCases() {
            rc := rc
            t.Run(rc.name, func(t *testing.T) {
                t.Parallel()
    
                if len(rc.expected) != 252 {
                    t.Fatalf("len(expected) = %d, want 252", len(rc.expected))
                }
    
                ind, err := NewUltimateOscillator(&rc.params)
                if err != nil {
                    t.Fatalf("NewUltimateOscillator failed: %v", err)
                }
                if ind.WarmupBars() != 99 {
                    t.Fatalf("WarmupBars() = %d, want 99", ind.WarmupBars())
                }
                if ind.IsPrimed() {
                    t.Fatal("expected IsPrimed() == false before updates")
                }
                if !math.IsNaN(ind.Value()) {
                    t.Fatalf("Value() before updates = %v, want NaN", ind.Value())
                }
    
    29:const FIXTURE_TOLERANCE = 5e-13;
    30:const EXACT_TOLERANCE = 1e-13;
    /home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/katex/dist/katex.min.js
    /home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/katex/dist/katex.js
    /home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/mermaid/node_modules/katex/dist/katex.min.js
    /home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/mermaid/node_modules/katex/dist/katex.js
    /home/dev/repos/chi/Mbng/node_modules/katex/dist/katex.min.js
    /home/dev/repos/chi/Mbng/node_modules/katex/dist/katex.js
    /home/dev/.vscode-server/bin/5333c1dd678257d8b3d71cbd683e0923ad2d3d0d/node_modules/katex/dist/katex.min.js
    /home/dev/.vscode-server/bin/5333c1dd678257d8b3d71cbd683e0923ad2d3d0d/node_modules/katex/dist/katex.js
    /home/dev/.vscode-server/bin/5333c1dd678257d8b3d71cbd683e0923ad2d3d0d/extensions/markdown-math/notebook-out/katex.js
    ✓ • 6.29s

## Assistant

All five suites passed. I’ll build the ten studies and their reproducible inputs.

## Activity

    $ mkdir -p notes/indicators/john-ehlers/ultimate-oscillator/assets; cd notes/indicators/john-ehlers/ultimate-oscillator/assets && apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: run.sh
        +#!/usr/bin/env bash
        +set -euo pipefail
        +assets=$(cd "$(dirname "$0")" && pwd)
        +shared=$(cd "${INDICATOR_SHARED:-$assets/../../../shared}" && pwd)
        +cd "$assets"
        +python3 inputs.py
        +charts=()
        +for settings in s[0-9][0-9].json; do
        +    name=${settings%.json}
        +    "$shared/make-study.sh" "$assets" "$name"
        +    charts+=("$assets/$name.html")
        +done
        +python3 analysis.py
        +if [[ ${1:-} == --svg ]]; then
        +    node "$shared/skills/indicator-description/scripts/export-svg.cjs" "${charts[@]}"
        +fi
        *** Add File: inputs.py
        +from datetime import datetime, timedelta
        +from math import cos, tau
        +from pathlib import Path
        +
        +
        +def save(name, values):
        +    start = datetime(2025, 1, 1)
        +    with Path(f'{name}.csv').open('w', encoding='utf-8') as output:
        +        for index, value in enumerate(values):
        +            stamp = start + timedelta(minutes=index)
        +            output.write(f'{stamp:%Y-%m-%d %H:%M};{value}\n')
        +
        +
        +def tone(index, period):
        +    return cos(tau * (index % period) / period)
        +
        +
        +save('step-up', [100] * 128 + [110] * 512)
        +for periods, amplitude in [((8,), 2), ((25,), 2), ((100,), 2), ((25,), 4), ((8, 25, 100), 2)]:
        +    name = 'tone-' + '-'.join(map(str, periods)) + f'-a{amplitude}'
        +    save(name, (100 + amplitude * sum(tone(index, period) for period in periods)
        +                for index in range(2000)))
        +save('amplitude-step', (100 + (2 if index < 1000 else 6) * tone(index, 25)
        +                        for index in range(2000)))
        *** Add File: edges.json
        +{
        +    "indicators": [
        +        {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":10,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"10 / 2","color":"#ffb74d","width":1.8,"dash":"5,2"}}},
        +        {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":20,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"20 / 2","color":"#81e6c0","width":2.2,"horizontals":[{"value":0,"color":"#9ba8b7"}]}}},
        +        {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":30,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"30 / 2","color":"#b3a5ff","width":1.9,"dash":"10,3"}}}
        +    ]
        +}
        *** Add File: widths.json
        +{
        +    "indicators": [
        +        {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":20,"bandwidth":1.4}, "outputs":{"0":{"group":"ulosc","mnemonic":"20 / 1.4","color":"#ff96a8","width":1.9,"dash":"5,2"}}},
        +        {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":20,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"20 / 2","color":"#81e6c0","width":2.2,"horizontals":[{"value":0,"color":"#9ba8b7"}]}}},
        +        {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":20,"bandwidth":4}, "outputs":{"0":{"group":"ulosc","mnemonic":"20 / 4","color":"#74c3ff","width":1.9,"dash":"10,3"}}}
        +    ]
        +}
        *** Add File: s01.json
        +{
        +    "description":"ANT one-minute closes · critical period / bandwidth · ULOSC in RMS units",
        +    "include":"../../../shared/data/ant-settings.json",
        +    "layout":{"linearView":"line","interpolation":"linear","timeTicksFormat":"%H:%M","pricePaneHeight":255,"indicatorPaneHeight":260,"volumeInPricePane":false},
        +    "indicators": [
        +        {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":10,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"10 / 2","color":"#ffb74d","width":1.8,"dash":"5,2"}}},
        +        {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":20,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"20 / 2","color":"#81e6c0","width":2.2,"horizontals":[{"value":0,"color":"#9ba8b7"}]}}},
        +        {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":30,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"30 / 2","color":"#b3a5ff","width":1.9,"dash":"10,3"}}}
        +    ]
        +}
        *** Add File: s02.json
        +{
        +    "description":"ANT one-minute closes · varying bandwidth · ULOSC in RMS units",
        +    "include":"s01.json",
        +    "indicators": [
        +        {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":20,"bandwidth":1.4}, "outputs":{"0":{"group":"ulosc","mnemonic":"20 / 1.4","color":"#ff96a8","width":1.9,"dash":"5,2"}}},
        +        {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":20,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"20 / 2","color":"#81e6c0","width":2.2,"horizontals":[{"value":0,"color":"#9ba8b7"}]}}},
        +        {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":20,"bandwidth":4}, "outputs":{"0":{"group":"ulosc","mnemonic":"20 / 4","color":"#74c3ff","width":1.9,"dash":"10,3"}}}
        +    ]
        +}
        *** Add File: s03.json
        +{
        +    "include":"edges.json",
        +    "description":"Step at 02:08 (index 128) · varying edge · ULOSC in RMS units",
        +    "data":{"file":"step-up.csv","type":"scalar","key":"input","mnemonic":"Step 100 to 110","delimiter":";","hasHeader":false},
        +    "layout":{"nav":false,"interpolation":"linear","timeTicksFormat":"%H:%M","pricePaneHeight":155,"indicatorPaneHeight":270,"margin":{"right":45}}
        +}
        *** Add File: s04.json
        +{
        +    "include":"widths.json",
        +    "description":"Step at 02:08 (index 128) · varying bandwidth · ULOSC in RMS units",
        +    "data":{"file":"step-up.csv","type":"scalar","key":"input","mnemonic":"Step 100 to 110","delimiter":";","hasHeader":false},
        +    "layout":{"nav":false,"interpolation":"linear","timeTicksFormat":"%H:%M","pricePaneHeight":155,"indicatorPaneHeight":270,"margin":{"right":45}}
        +}
        *** Add File: s05.json
        +{
        +    "description":"Period 8 · amplitude 2 · final 200 samples · ULOSC in RMS units",
        +    "data":{"file":"tone-8-a2.csv","type":"scalar","key":"input","mnemonic":"Period 8, A = 2","delimiter":";","hasHeader":false,"last":200,"warmup":true},
        +    "layout":{"nav":false,"interpolation":"linear","timeTicksFormat":"%H:%M","pricePaneHeight":160,"indicatorPaneHeight":185,"margin":{"right":45}},
        +    "indicators":[{"identifier":"ultimateOscillatorEhlers","params":{"bandEdge":20,"bandwidth":2},"outputs":{"0":{"group":"ulosc","mnemonic":"20 / 2","color":"#81e6c0","width":2.2,"horizontals":[{"value":0,"color":"#9ba8b7"}]}}}]
        +}
        *** Add File: s06.json
        +{
        +    "include":"s05.json",
        +    "description":"Period 25 · amplitude 2 · final 200 samples · ULOSC in RMS units",
        +    "data":{"file":"tone-25-a2.csv","mnemonic":"Period 25, A = 2"}
        +}
        *** Add File: s07.json
        +{
        +    "include":"s05.json",
        +    "description":"Period 100 · amplitude 2 · final 200 samples · ULOSC in RMS units",
        +    "data":{"file":"tone-100-a2.csv","mnemonic":"Period 100, A = 2"}
        +}
        *** Add File: s08.json
        +{
        +    "include":"s05.json",
        +    "description":"Period 25 · amplitude 4 · final 200 samples · ULOSC in RMS units",
        +    "data":{"file":"tone-25-a4.csv","mnemonic":"Period 25, A = 4"}
        +}
        *** Add File: s09.json
        +{
        +    "include":"edges.json",
        +    "description":"Equal amplitudes at periods 8, 25 and 100 · final 200 samples · ULOSC in RMS units",
        +    "data":{"file":"tone-8-25-100-a2.csv","type":"scalar","key":"input","mnemonic":"Three tones","delimiter":";","hasHeader":false,"last":200,"warmup":true},
        +    "layout":{"nav":false,"interpolation":"linear","timeTicksFormat":"%H:%M","pricePaneHeight":180,"indicatorPaneHeight":245,"margin":{"right":45}}
        +}
        *** Add File: s10.json
        +{
        +    "include":"s05.json",
        +    "description":"Period 25 · amplitude triples at 16:40 (index 1000) · ULOSC in RMS units",
        +    "data":{"file":"amplitude-step.csv","mnemonic":"Amplitude 2 to 6","last":2000},
        +    "layout":{"nav":true,"selection":{"from":"2025-01-01 15:00","to":"2025-01-01 20:00"}}
        +}
        *** End Patch
        PATCH
        chmod +x run.sh; python3 inputs.py; for chart in s??.json; do ../../../shared/make-study.sh "$PWD" "${chart%.json}" || break; done; tail -5 s01.html | cut -c1-420; tail -5 s03.html | cut -c1-450
    Success. Updated the following files:
    A run.sh
    A inputs.py
    A edges.json
    A widths.json
    A s01.json
    A s02.json
    A s03.json
    A s04.json
    A s05.json
    A s06.json
    A s07.json
    A s08.json
    A s09.json
    A s10.json
    wrote /tmp/tmp.aSseq2dDmE/chart-data.json and /tmp/tmp.aSseq2dDmE/chart-layout.json
    wrote /tmp/tmp.nf2vnkNQTp/chart-data.json and /tmp/tmp.nf2vnkNQTp/chart-layout.json
    wrote /tmp/tmp.XgrKZPSaxI/chart-data.json and /tmp/tmp.XgrKZPSaxI/chart-layout.json
    wrote /tmp/tmp.sCLwxo2VzI/chart-data.json and /tmp/tmp.sCLwxo2VzI/chart-layout.json
    wrote /tmp/tmp.jTicRnHksL/chart-data.json and /tmp/tmp.jTicRnHksL/chart-layout.json
    wrote /tmp/tmp.IaDo03uUdR/chart-data.json and /tmp/tmp.IaDo03uUdR/chart-layout.json
    wrote /tmp/tmp.5kBycPaN8K/chart-data.json and /tmp/tmp.5kBycPaN8K/chart-layout.json
    wrote /tmp/tmp.PRT1siSRLG/chart-data.json and /tmp/tmp.PRT1siSRLG/chart-layout.json
    wrote /tmp/tmp.VLND0Aomul/chart-data.json and /tmp/tmp.VLND0Aomul/chart-layout.json
    wrote /tmp/tmp.n93a8NlAwS/chart-data.json and /tmp/tmp.n93a8NlAwS/chart-layout.json
    loadFile({"axisLeft":true,"axisRight":false,"crosshair":true,"description":"ANT one-minute closes · critical period / bandwidth · ULOSC in RMS units","indicatorPanes":[{"height":260,"horizontals":[{"color":"#9ba8b7","value":0}],"lines":[{"color":"#ffb74d","dash":"5,2","interpolation":"linear","series":"ulosc-10-2","width":1.8},{"color":"#81e6c0","interpolation":"linear","series":"ulosc-20-2","width":2.2},{"color":"
    loadFile({"description":"ANT one-minute closes · critical period / bandwidth · ULOSC in RMS units","series":{"ant":{"type":"trade","mnemonic":"ANT@NASDAQ-GS, US03703U1079, 1min","description":"Anthropic, PBC Class A Common Stock, 1 minute closing price, including global session","data":[{"time":"2026-12-10T08:50:00","price":120,"volume":36093.270192},{"time":"2026-12-10T08:51:00","price":120.1,"volume":16958.081829
    </script>
    </body>
    </html>
    loadFile({"axisLeft":true,"axisRight":false,"crosshair":true,"description":"Step at 02:08 (index 128) · varying edge · ULOSC in RMS units","indicatorPanes":[{"height":270,"horizontals":[{"color":"#9ba8b7","value":0}],"lines":[{"color":"#ffb74d","dash":"5,2","interpolation":"linear","series":"ulosc-10-2","width":1.8},{"color":"#81e6c0","interpolation":"linear","series":"ulosc-20-2","width":2.2},{"color":"#b3a5ff","dash":"10,3","interpolation":"l
    loadFile({"description":"Step at 02:08 (index 128) · varying edge · ULOSC in RMS units","series":{"input":{"type":"scalar","mnemonic":"Step 100 to 110","data":[{"time":"2025-01-01T00:00:00","value":100},{"time":"2025-01-01T00:01:00","value":100},{"time":"2025-01-01T00:02:00","value":100},{"time":"2025-01-01T00:03:00","value":100},{"time":"2025-01-01T00:04:00","value":100},{"time":"2025-01-01T00:05:00","value":100},{"time":"2025-01-01T00:06:00",
    </script>
    </body>
    </html>
    ✓ • 734ms

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-oscillator/assets; NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules node ../../../shared/skills/indicator-description/scripts/export-svg.cjs s??.html
    browserType.launch: Target page, context or browser has been closed
    Browser logs:
    
    <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-kqpVEX --remote-debugging-pipe --no-startup-window
    <launched> pid=14
    [pid=14][err] [1231/153510.265244:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
    Call log:
      - <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-kqpVEX --remote-debugging-pipe --no-startup-window
      - <launched> pid=14
      - [pid=14][err] [1231/153510.265244:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
      - [pid=14] <gracefully close start>
      - [pid=14] <kill>
      - [pid=14] <will force kill>
      - [pid=14] <process did exit: exitCode=null, signal=SIGTRAP>
      - [pid=14] starting temporary directories cleanup
      - [pid=14] finished temporary directories cleanup
      - [pid=14] <gracefully close end>
    
    Check Playwright and Chromium, or use Save SVG in the viewer.
    ✗ (1) • 321ms

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-oscillator/assets; NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules node ../../../shared/skills/indicator-description/scripts/export-svg.cjs s??.html
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s02.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s03.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s04.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s05.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s06.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s07.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s08.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s09.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s10.svg
    ✓ • 3.12s

## Activity

    Opened https://technical.traders.com/archive/display2.asp?mo=APR&yr=2025

## Activity

    Searched the web for site:traders.com The Ultimate Oscillator April 2025 Ehlers Bandedge

## Activity

    $ head -15 py/indicators/john_ehlers/ultimate_oscillator/test_testdata.py; cat notes/indicators/john-ehlers/ultimate-smoother/references.bib | head -32; which convert rsvg-convert; python3 -c 'import cairosvg,PIL'; cd notes/indicators/john-ehlers/ultimate-oscillator/assets; python3 - <<'PY'
        import json,glob
        for path in sorted(glob.glob('s??.html')):
         data=json.loads(open(path).read().split('loadFile(')[-1].split(", 'embedded data'")[0])['series']; print(path,[(key,len(series['data']),series['data'][0]) for key,series in data.items()][:2])
        PY
        head -c 270 s03.svg; du -sh .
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
        116.000000, 116.000000, 112.000000, 113.750000, 112.940000, 116.000000, 120.500000, 116.620000, 117.000000, 115.250000,
        114.310000, 115.500000, 115.870000, 120.690000, 120.190000, 120.750000, 124.750000, 123.370000, 122.940000, 122.560000,
    @misc{ehlersMesaUltimateSmoother,
      author       = {Ehlers, John},
      title        = {The Ultimate Smoother},
      howpublished = {MESA Software},
      url          = {https://www.mesasoftware.com/papers/UltimateSmoother.pdf},
      urldate      = {2026-12-31},
      note         = {Undated author manuscript, Figures 3--4 and Code Listings 1--6}
    }
    
    @book{ehlers2004cyberneticAnalysis,
      author    = {Ehlers, John F.},
      title     = {Cybernetic Analysis for Stocks and Futures: Cutting-Edge {DSP} Technology to Improve Your Trading},
      publisher = {John Wiley \& Sons},
      year      = {2004},
      isbn      = {9780471463078},
      url       = {https://www.wiley-vch.de/en/areas-interest/finance-economics-law/finance-investments-13fi/trading-13fi4/cybernetic-analysis-for-stocks-and-futures-978-0-471-46307-8},
      urldate   = {2026-12-31}
    }
    
    @article{ehlers2014predictiveIndicators,
      author  = {Ehlers, John F.},
      title   = {Predictive and Successful Indicators},
      journal = {Technical Analysis of Stocks \& Commodities},
      year    = {2014},
      month   = jan,
      volume  = {32},
      number  = {1},
      pages   = {16--25},
      url     = {https://store.traders.com/stcov321pran.html},
      urldate = {2026-12-31}
    }
    
    /usr/bin/convert
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
        import cairosvg,PIL
    ModuleNotFoundError: No module named 'cairosvg'
    s01.html [('ant', 2048, {'time': '2026-12-10T08:50:00', 'price': 120, 'volume': 36093.270192}), ('ulosc-10-2', 2048, {'time': '2026-12-10T08:50:00', 'value': -2.372662355363076})]
    s02.html [('ant', 2048, {'time': '2026-12-10T08:50:00', 'price': 120, 'volume': 36093.270192}), ('ulosc-20-1-4', 2048, {'time': '2026-12-10T08:50:00', 'value': -2.515984526983635})]
    s03.html [('input', 640, {'time': '2025-01-01T00:00:00', 'value': 100}), ('ulosc-10-2', 640, {'time': '2025-01-01T00:00:00', 'value': None})]
    s04.html [('input', 640, {'time': '2025-01-01T00:00:00', 'value': 100}), ('ulosc-20-1-4', 640, {'time': '2025-01-01T00:00:00', 'value': None})]
    s05.html [('input', 200, {'time': '2025-01-02T06:00:00', 'value': 102}), ('ulosc-20-2', 200, {'time': '2025-01-02T06:00:00', 'value': 0.6247322815245062})]
    s06.html [('input', 200, {'time': '2025-01-02T06:00:00', 'value': 102}), ('ulosc-20-2', 200, {'time': '2025-01-02T06:00:00', 'value': 1.330347636703423})]
    s07.html [('input', 200, {'time': '2025-01-02T06:00:00', 'value': 102}), ('ulosc-20-2', 200, {'time': '2025-01-02T06:00:00', 'value': -1.0874218309094128})]
    s08.html [('input', 200, {'time': '2025-01-02T06:00:00', 'value': 104}), ('ulosc-20-2', 200, {'time': '2025-01-02T06:00:00', 'value': 1.3303476367034248})]
    s09.html [('input', 200, {'time': '2025-01-02T06:00:00', 'value': 106}), ('ulosc-10-2', 200, {'time': '2025-01-02T06:00:00', 'value': 0.9269708834941587})]
    s10.html [('input', 2000, {'time': '2025-01-01T00:00:00', 'value': 102}), ('ulosc-20-2', 2000, {'time': '2025-01-01T00:00:00', 'value': None})]
    <svg preserveAspectRatio="xMinYMin meet" width="1416" height="487" viewBox="0 0 1416 487" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"><style>
          text { fill: #e0e0e0; font-family: Arial, Helvetica, sans-serif; }
          .axis path, .ax8.2M    .
    ✓ • 152ms

## Assistant

The charts are exported. I’ll check their values against an independent calculation, including the step tail.

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-oscillator/assets && apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: analysis.py
        +import cmath
        +import json
        +import math
        +import runpy
        +from pathlib import Path
        +
        +from figures import draw
        +
        +
        +def coefficients(period):
        +    angle = math.sqrt(2) * math.pi / period
        +    radius = math.exp(-angle)
        +    feedback = 2 * radius * math.cos(angle)
        +    return (1 + feedback + radius**2) / 4, feedback, -radius**2
        +
        +
        +def response(edge, width, frequency):
        +    delay = cmath.exp(-math.tau * 1j * frequency)
        +
        +    def path(period):
        +        scale, first, second = coefficients(period)
        +        return scale * (1 - delay)**2 / (1 - first * delay - second * delay**2)
        +
        +    return path(edge * width) - path(edge)
        +
        +
        +def calculate(prices, edge, width):
        +    def highpass(period):
        +        scale, first, second = coefficients(period)
        +        values = [0.0] * 3
        +        for index in range(3, len(prices)):
        +            change = prices[index] - 2 * prices[index - 1] + prices[index - 2]
        +            values.append(scale * change + first * values[-1] + second * values[-2])
        +        return values
        +
        +    long = highpass(edge * width)
        +    short = highpass(edge)
        +    raw = [slow - fast for slow, fast in zip(long, short)]
        +    rms = [None] * 99
        +    output = [None] * 99
        +    divisor = oscillator = 0.0
        +    for index in range(99, len(prices)):
        +        total = math.fsum(value**2 for value in raw[index - 99:index + 1])
        +        if total:
        +            divisor = math.sqrt(total / 100)
        +        if divisor:
        +            oscillator = raw[index] / divisor
        +        rms.append(divisor)
        +        output.append(oscillator)
        +    return long, short, raw, rms, output
        +
        +
        +def projection(values, period):
        +    return 2 * sum(value * cmath.exp(-math.tau * 1j * (index % period) / period)
        +                   for index, value in enumerate(values)) / len(values)
        +
        +
        +def study(number, cases, filename):
        +    html = Path(f's{number:02}.html').read_text(encoding='utf-8')
        +    data = json.JSONDecoder().raw_decode(html.rsplit('loadFile(', 1)[1])[0]['series']
        +    records = data['ant' if number <= 2 else 'input']['data']
        +    prices = [float(row.split(';')[1]) for row in Path(filename).read_text().splitlines()]
        +    assert prices[-len(records):] == [row.get('price', row.get('value')) for row in records]
        +    for edge, width in cases:
        +        key = f'ulosc-{edge}-{width}'.replace('.', '-')
        +        points = data[key]['data']
        +        long, short, raw, rms, result = calculate(prices, edge, width)
        +        expected = result[-len(records):]
        +        assert len(points) == len(records)
        +        assert all(point['time'] == record['time'] for point, record in zip(points, records))
        +        actual = [point['value'] for point in points]
        +        assert all((left is None) == (right is None) for left, right in zip(expected, actual))
        +        error = max(abs(left - right) for left, right in zip(expected, actual) if left is not None)
        +        assert error < 1e-10, (number, key, error)
        +        print(f's{number:02} {edge}/{width} max chart difference {error:.2g}', end=': ')
        +        if number <= 2:
        +            visible = [value for record, value in zip(records, actual)
        +                       if '2026-12-11T09:15' <= record['time'][:16] <= '2026-12-11T16:15']
        +            print(len(visible), 'samples, crossings', sum(left * right < 0 for left, right in zip(visible, visible[1:])),
        +                  'outside ±1', sum(abs(value) > 1 for value in visible), 'range', min(visible), max(visible))
        +        elif number <= 4:
        +            tail = actual[128:]
        +            assert actual[99:128] == [0] * 29 and abs(tail[0] - 10) < 1e-13
        +            print('negative at', next(offset for offset, value in enumerate(tail) if value < 0),
        +                  'min', min(tail), 'at', tail.index(min(tail)), 'last 100 peak', max(map(abs, tail[-100:])))
        +        elif number <= 8:
        +            period = [8, 25, 100, 25][number - 5]
        +            gain = response(edge, width, 1 / period)
        +            amplitude = 4 if number == 8 else 2
        +            assert abs(projection(raw[-1000:], period) - amplitude * gain) < 1e-12
        +            assert max(abs(first - second) for first, second in zip(result[1000:1400], result[1600:])) < 1e-12
        +            print('gain, phase°, RMS, fitted amplitude, range', abs(gain), math.degrees(cmath.phase(gain)),
        +                  rms[-1], abs(projection(result[-1000:], period)), min(actual), max(actual))
        +        elif number == 9:
        +            print('fitted amplitudes at 8, 25, 100', [abs(projection(result[-1000:], period)) for period in (8, 25, 100)])
        +        else:
        +            print('peak', max(actual[1000:]), 'at', actual.index(max(actual[1000:])),
        +                  'RMS at 999, 1000, 1099, 1999', [rms[index] for index in (999, 1000, 1099, 1999)])
        +
        +
        +if __name__ == '__main__':
        +    fixture = runpy.run_path('../../../../../py/indicators/john_ehlers/ultimate_oscillator/test_testdata.py')
        +    example = calculate(fixture['INPUT_CLOSE'], 20, 2)
        +    print('Fixture index 99:', [series[99] for series in example])
        +    assert abs(example[-1][99] - fixture['EXPECTED_BE20_BW2'][99]) < 1e-13
        +    edges = [(10, 2), (20, 2), (30, 2)]
        +    widths = [(20, 1.4), (20, 2), (20, 4)]
        +    for number, settings in enumerate([edges, widths], 1):
        +        study(number, settings, '../../../shared/data/ant.csv')
        +        study(number + 2, settings, 'step-up.csv')
        +    for number, name in enumerate(['tone-8-a2', 'tone-25-a2', 'tone-100-a2', 'tone-25-a4',
        +                                   'tone-8-25-100-a2', 'amplitude-step'], 5):
        +        study(number, edges if number == 9 else [(20, 2)], name + '.csv')
        +    step = calculate([100] * 128 + [110] * 512, 20, 2)
        +    for offset in (0, 5, 99, 100, 150, 200, 300, 511):
        +        print('Step', offset, [series[128 + offset] for series in step[2:]])
        +    draw(response, edges, widths, [series[128:] for series in step[2:]])
        *** End Patch
        PATCH
        python3 - <<'PY'
        import sys,types
        sys.modules['figures']=types.SimpleNamespace(draw=lambda *args:None)
        exec(open('analysis.py').read())
        PY
    Success. Updated the following files:
    A analysis.py
    Fixture index 99: [-1.0726518987140095, 3.6636179216547675, -4.736269820368777, 2.0192921836304523, -2.345509906274938]
    s01 10/2 max chart difference 2.7e-15: 421 samples, crossings 69 outside ±1 140 range -5.493083317942519 5.171251057048458
    s01 20/2 max chart difference 1.3e-15: 421 samples, crossings 41 outside ±1 134 range -5.6745631807988675 3.501753198637555
    s01 30/2 max chart difference 3.6e-15: 421 samples, crossings 23 outside ±1 116 range -5.508329682872163 3.092614785087776
    s03 10/2 max chart difference 4.4e-16: negative at 5 min -2.949861023475963 at 8 last 100 peak 2.1546394842507477e-09
    s03 20/2 max chart difference 8.9e-16: negative at 10 min -2.1131858295072568 at 15 last 100 peak 0.0001868283776380235
    s03 30/2 max chart difference 1.8e-15: negative at 15 min -1.7337511351960015 at 23 last 100 peak 0.00453002187337624
    s02 20/1.4 max chart difference 2.9e-14: 421 samples, crossings 47 outside ±1 144 range -5.592824800765853 3.4812782490650913
    s02 20/2 max chart difference 1.3e-15: 421 samples, crossings 41 outside ±1 134 range -5.6745631807988675 3.501753198637555
    s02 20/4 max chart difference 2.7e-15: 421 samples, crossings 25 outside ±1 129 range -5.712554223791286 2.866076312280356
    s04 20/1.4 max chart difference 2.5e-14: negative at 8 min -2.577068903820437 at 13 last 100 peak 1.0313892432581138e-06
    s04 20/2 max chart difference 8.9e-16: negative at 10 min -2.1131858295072568 at 15 last 100 peak 0.0001868283776380235
    s04 20/4 max chart difference 8.9e-16: negative at 15 min -1.1557033440127125 at 26 last 100 peak 0.03222916247569016
    s05 20/2 max chart difference 6.7e-16: gain, phase°, RMS, fitted amplitude, range 0.2886937359125562 -63.78425320551808 0.40827459669969324 1.4142135623730951 -1.3388894279222834 1.3388894279222834
    s06 20/2 max chart difference 2.2e-16: gain, phase°, RMS, fitted amplitude, range 0.7344950730993111 19.830919125830068 1.0387328938732647 1.4142135623730951 -1.413539499186808 1.4078652071665376
    s07 20/2 max chart difference 4.4e-16: gain, phase°, RMS, fitted amplitude, range 0.12046372466609201 140.2573048847493 0.17036143319676555 1.414213562373095 -1.4142091764831868 1.4142091764831868
    s08 20/2 max chart difference 4.4e-16: gain, phase°, RMS, fitted amplitude, range 0.7344950730993111 19.830919125830068 2.07746578774653 1.4142135623730951 -1.4135394991868082 1.4078652071665394
    s09 10/2 max chart difference 6.7e-16: fitted amplitudes at 8, 25, 100 [1.1440336740425874, 0.8192504422357417, 0.057973653866232835]
    s09 20/2 max chart difference 4.4e-16: fitted amplitudes at 8, 25, 100 [0.5071573626616932, 1.299714978738057, 0.2132040028922872]
    s09 30/2 max chart difference 6.7e-16: fitted amplitudes at 8, 25, 100 [0.3660700634915775, 1.2602887218609016, 0.5227238156295111]
    s10 20/2 max chart difference 8.9e-16: peak 2.7593444376325236 at 1023 RMS at 999, 1000, 1099, 1999 [1.0387328938732647, 1.0443999784083333, 3.0074178738850796, 3.1161986816197937]
    Step 0 [0.9399874627636624, 0.09399874627636624, 10.0]
    Step 5 [3.1041126987292174, 0.7305997979060048, 4.248718255364993]
    Step 99 [0.00016744303565801937, 0.9855488698565521, 0.00016989825748812528]
    Step 100 [0.00016378962099876927, 0.9810559672323842, 0.00016695237220851864]
    Step 150 [1.7151105188574125e-07, 0.008396656586116776, 2.0426112480212844e-05]
    Step 200 [-1.4669731589181894e-09, 3.6834583798827084e-05, -3.982597351798779e-05]
    Step 300 [-4.1774957363493075e-14, 2.3281524759378778e-10, -0.00017943394084042697]
    Step 511 [1.4970630200104983e-24, 3.658840632705994e-20, 4.0916322143916536e-05]
    ✓ • 1.30s

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-oscillator/assets; python3 - <<'PY'
        import json,math,cmath
        data=json.JSONDecoder().raw_decode(open('s01.html').read().rsplit('loadFile(',1)[1])[0]['series']; records=[(row['time'][11:16], row['price'],val['value']) for row,val in zip(data['ant']['data'],data['ulosc-20-2']['data']) if '2026-12-11T09:15'<=row['time'][:16]<='2026-12-11T16:15'];
        for pos,(stamp,price,osc) in enumerate(records):
         if pos and pos<len(records)-1 and (abs(osc)>2 or (osc>1 and price>records[pos-1][1] and price>records[pos+1][1] and osc>max(records[pos-1][2],records[pos+1][2]))): print(stamp,price,round(osc,3))
        for pos in range(0,len(records)-20):
         if records[pos+14][1]-records[pos][1]>.45 and records[pos][2]>1.3 and records[pos+14][2]<-.5: print(records[pos],records[pos+14]);break
        exec(open('analysis.py').read().split('from figures')[0]+open('analysis.py').read().split('import draw')[1].split('if __name__')[0]);
        for setting in [(10,2),(20,2),(30,2),(20,1.4),(20,4)]:
         grid=[response(*setting,index/8192) for index in range(4097)];peak=max(range(len(grid)),key=lambda index:abs(grid[index])); print(setting,abs(grid[peak]),8192/peak,cmath.phase(grid[peak])*180/math.pi, max(-cmath.phase(grid[index+1]/grid[index-1])*4096/math.tau for index in range(2,4096)))
        PY
        rg -n 'ehlers2024ultimateSmoother|778EHLE|ultimatesmoother' ../../ultimate-smoother/references.bib -i -A10 | tail -20; git status --short -uall | head -15
    09:28 117.7603 -2.505
    09:29 117.6 -2.811
    09:35 116.52 -2.941
    09:36 115.4599 -4.777
    09:37 115.08 -5.675
    09:38 114.89 -5.578
    09:39 115.075 -4.945
    09:40 114.905 -4.137
    09:41 115.3614 -3.193
    09:42 115.1546 -2.199
    09:47 116.53 2.491
    09:48 116.12 2.845
    09:49 117.255 3.097
    09:50 117.5866 3.417
    09:51 117.875 3.502
    09:52 118.195 3.422
    09:53 118 3.14
    09:54 117.57 2.598
    09:55 117.8597 2.018
    11:43 117.895 -2.344
    11:44 117.95 -2.564
    11:45 117.48 -2.658
    11:46 117.51 -2.668
    11:47 117.625 -2.35
    11:55 118.23 2.09
    13:13 118.14 1.117
    14:18 119.72 1.222
    14:58 121.5481 1.033
    15:07 121 -2.177
    15:08 121.0665 -2.52
    15:09 121.15 -2.482
    15:10 121.08 -2.3
    15:11 121.01 -2.143
    15:12 120.86 -2.061
    15:13 120.64 -2.128
    15:14 120.445 -2.299
    15:15 120.3716 -2.401
    15:16 120.425 -2.271
    15:38 120.506 2.007
    15:39 120.8241 2.412
    15:40 120.7085 2.634
    15:41 120.907 2.636
    15:42 120.955 2.572
    15:43 121.0754 2.409
    15:44 120.8063 2.015
    15:54 119.91 -2.147
    ('09:16', 118.43, 1.614741715919491) ('09:30', 119.42, -1.56047303095229)
    (10, 2) 0.7268807037680534 12.430955993930198 18.390300855770295 6.579814869741538
    (20, 2) 0.7347440053990061 24.526946107784433 17.74655715515111 13.106240840423458
    (30, 2) 0.736208963133826 36.73542600896861 17.73437807561259 19.64499721879417
    (20, 1.4) 0.40024269015420133 21.389033942558747 21.62450056874788 10.662330463127715
    (20, 4) 1.0631074103715008 27.86394557823129 3.703200933477808 22.876783491040314
    8-}
    9-
    10-@book{ehlers2004cyberneticAnalysis,
    11-  author    = {Ehlers, John F.},
    12-  title     = {Cybernetic Analysis for Stocks and Futures: Cutting-Edge {DSP} Technology to Improve Your Trading},
    13-  publisher = {John Wiley \& Sons},
    14-  year      = {2004},
    15-  isbn      = {9780471463078},
    --
    33:@article{ehlers2024ultimateSmoother,
    34-  author  = {Ehlers, John F.},
    35-  title   = {The Ultimate Smoother},
    36-  journal = {Technical Analysis of Stocks \& Commodities},
    37-  year    = {2024},
    38-  month   = apr,
    39-  volume  = {42},
    40-  number  = {4},
    41-  pages   = {8--15},
    42-  url     = {https://store.traders.com/stcov428ulsm.html},
    43-  urldate = {2026-12-31}
    ?? amplitude-step.csv
    ?? analysis.py
    ?? edges.json
    ?? inputs.py
    ?? run.sh
    ?? s01.html
    ?? s01.json
    ?? s01.svg
    ?? s02.html
    ?? s02.json
    ?? s02.svg
    ?? s03.html
    ?? s03.json
    ?? s03.svg
    ?? s04.html
    ✓ • 95ms

## Assistant

The step reached +10 in all five settings. I’ll plot how the raw signal and RMS decay afterward.

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-oscillator/assets; apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: run.sh
        @@
        -python3 analysis.py
        +python3 -B analysis.py
        *** Update File: analysis.py
        @@
        -        assert error < 1e-10, (number, key, error)
        +        assert error < 1e-13, (number, key, error)
        *** Add File: figures.py
        +import cmath
        +import math
        +from pathlib import Path
        +
        +
        +STYLES = {
        +    (10, 2): ('#ffb74d', '5 3'), (20, 2): ('#81e6c0', 'none'), (30, 2): ('#b3a5ff', '11 4'),
        +    (20, 1.4): ('#ff96a8', '5 3'), (20, 4): ('#74c3ff', '11 4'),
        +}
        +
        +
        +def label(left, top, text, anchor='start', size=17, color='#dce8f4'):
        +    return (f'<text x="{left}" y="{top}" text-anchor="{anchor}" '
        +            f'font-size="{size}" fill="{color}">{text}</text>')
        +
        +
        +def save(name, title, description, panels, cases=()):
        +    height = 118 + len(panels) * 254
        +    parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="{height}" viewBox="0 0 1000 {height}">',
        +             f'<title>{title}</title><desc>{description}</desc>',
        +             '<rect width="100%" height="100%" fill="#101923"/><g font-family="Arial, sans-serif">',
        +             label(30, 36, title, size=23), label(30, 66, description, size=16, color='#b1c4d5')]
        +    for index, case in enumerate(cases):
        +        color, dash = STYLES[case]
        +        left = 560 + index * 140
        +        parts.append(f'<path d="M{left} 30h42" stroke="{color}" stroke-width="3" stroke-dasharray="{dash}"/>')
        +        parts.append(label(left + 50, 36, f'{case[0]} / {case[1]}'))
        +    for index, (quantity, ticks, curves) in enumerate(panels):
        +        top = 113 + index * 254
        +        parts.append(label(30, top - 14, quantity))
        +        horizontal = [2**power for power in range(1, 9)] if cases else range(0, 201, 25)
        +
        +        def position(value):
        +            fraction = (math.log2(value) - 1) / 7 if cases else value / 200
        +            return 78 + 872 * fraction
        +
        +        def ordinate(value):
        +            return top + 178 * (ticks[-1] - value) / (ticks[-1] - ticks[0])
        +
        +        for tick in horizontal:
        +            left = position(tick)
        +            parts.append(f'<path d="M{left} {top}v178" stroke="#314354"/>')
        +            parts.append(label(left, top + 201, tick, 'middle'))
        +        for tick in ticks:
        +            level = ordinate(tick)
        +            color = '#758799' if tick == 0 else '#314354'
        +            parts.append(f'<path d="M78 {level}h872" stroke="{color}"/>')
        +            parts.append(label(65, level + 6, f'{tick:g}', 'end'))
        +        for (color, dash), points in curves:
        +            coordinates = []
        +            for moment, value in points:
        +                assert ticks[0] <= value <= ticks[-1], (quantity, value)
        +                coordinates.append(f'{position(moment):.2f},{ordinate(value):.2f}')
        +            parts.append(f'<polyline fill="none" stroke="{color}" stroke-width="2.6" '
        +                         f'stroke-dasharray="{dash}" points="{" ".join(coordinates)}"/>')
        +    axis = 'Period (samples per cycle, logarithmic scale)' if cases else 'Samples since the step'
        +    parts.extend([label(514, height - 19, axis, 'middle'), '</g></svg>'])
        +    Path(name + '.svg').write_text('\n'.join(parts) + '\n', encoding='utf-8')
        +
        +
        +def draw(response, edges, widths, step):
        +    gains = {}
        +    phases = []
        +    delays = []
        +    for case in dict.fromkeys(edges + widths):
        +        grid = [response(*case, index / 8192) for index in range(4097)]
        +        assert abs(grid[0]) == 0 and abs(grid[-1]) < 1e-14
        +        peak = max(range(len(grid)), key=lambda index: abs(grid[index]))
        +        print(case, 'peak gain, period', abs(grid[peak]), 8192 / peak)
        +        gains[case] = [(8192 / index, abs(grid[index])) for index in range(4096, 31, -1)]
        +        if case in edges:
        +            valid = [index for index in range(4095, 31, -1) if abs(grid[index]) >= 0.05]
        +            phases.append((STYLES[case], [(8192 / index, math.degrees(cmath.phase(grid[index])))
        +                                          for index in valid]))
        +            delays.append((STYLES[case], [(8192 / index, -cmath.phase(grid[index + 1] / grid[index - 1])
        +                                           * 4096 / math.tau) for index in valid]))
        +    for name, settings, title in [('edge', edges, 'Changing the short period'),
        +                                  ('width', widths, 'Changing the period ratio')]:
        +        save('raw-frequency-' + name, title, 'Raw difference before RMS division. Key: band edge / bandwidth.',
        +             [('Amplitude gain (output / input)', [0, .2, .4, .6, .8, 1, 1.2],
        +               [(STYLES[case], gains[case]) for case in settings])], settings)
        +    save('raw-phase-delay', 'Timing of the raw difference',
        +         'Only frequencies with raw gain of at least 0.05 are shown. Key: band edge / bandwidth.',
        +         [('Phase relative to input (degrees)', [-90, -45, 0, 45, 90, 135, 180], phases),
        +          ('Group delay (samples)', [0, 5, 10, 15, 20], delays)], edges)
        +    panels = []
        +    for values, title, ticks, color in zip(step, ['Raw difference (price)', 'Trailing RMS (price)', 'ULOSC (RMS units)'],
        +                                           [[-3, -2, -1, 0, 1, 2, 3, 4], [0, .25, .5, .75, 1], [-3, 0, 3, 6, 9, 12]],
        +                                           ['#ffb74d', '#74c3ff', '#81e6c0']):
        +        panels.append((title, ticks, [((color, 'none'), enumerate(values[:201]))]))
        +    save('step-decomposition', 'One price change, three time scales',
        +         '20 / 2 · Price rises from 100 to 110 at offset 0. The first changed sample leaves the RMS window at 100.', panels)
        *** End Patch
        PATCH
        python3 -B analysis.py | tail -6; git status --short -uall | tail -20
    Success. Updated the following files:
    A figures.py
    M run.sh
    M analysis.py
    Step 511 [1.4970630200104983e-24, 3.658840632705994e-20, 4.0916322143916536e-05]
    (10, 2) peak gain, period 0.7268807037680534 12.430955993930198
    (20, 2) peak gain, period 0.7347440053990061 24.526946107784433
    (30, 2) peak gain, period 0.736208963133826 36.73542600896861
    (20, 1.4) peak gain, period 0.40024269015420133 21.389033942558747
    (20, 4) peak gain, period 1.0631074103715008 27.86394557823129
    ?? s07.html
    ?? s07.json
    ?? s07.svg
    ?? s08.html
    ?? s08.json
    ?? s08.svg
    ?? s09.html
    ?? s09.json
    ?? s09.svg
    ?? s10.html
    ?? s10.json
    ?? s10.svg
    ?? step-decomposition.svg
    ?? step-up.csv
    ?? tone-100-a2.csv
    ?? tone-25-a2.csv
    ?? tone-25-a4.csv
    ?? tone-8-25-100-a2.csv
    ?? tone-8-a2.csv
    ?? widths.json
    ✓ • 1.49s

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-oscillator/assets && apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: parallel-cancellation.svg
        +<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="340" viewBox="0 0 1000 340">
        +  <title>Two highpasses hear the same input</title>
        +  <desc>The upper path has the longer critical period. Subtracting the shorter-period path cancels the common response at Nyquist. Both reject a constant.</desc>
        +  <defs>
        +    <marker id="arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M0 0L10 5 0 10Z" fill="#dce8f4"/></marker>
        +  </defs>
        +  <rect width="1000" height="340" fill="#101923"/>
        +  <g font-family="Arial,sans-serif" text-anchor="middle" fill="#dce8f4" font-size="20">
        +    <text x="30" y="37" text-anchor="start" font-size="24">Parallel cancellation · default critical periods</text>
        +    <g fill="#192b3a" stroke-width="2">
        +      <rect x="213" y="62" width="325" height="82" rx="11" stroke="#ffb74d"/>
        +      <rect x="213" y="194" width="325" height="82" rx="11" stroke="#74c3ff"/>
        +      <circle cx="657" cy="169" r="36" stroke="#dce8f4"/>
        +      <rect x="760" y="128" width="210" height="82" rx="11" stroke="#81e6c0"/>
        +    </g>
        +    <g stroke="#dce8f4" stroke-width="2.5" fill="none" marker-end="url(#arrow)">
        +      <path d="M125 169H155V103H207"/><path d="M155 169V235H207"/>
        +      <path d="M539 103H657V127"/><path d="M539 235H657V211"/><path d="M694 169H754"/>
        +    </g>
        +    <circle cx="155" cy="169" r="5"/><text x="74" y="176">Price xₜ</text>
        +    <text x="375" y="95" fill="#ffb74d">Long period · 40 samples</text>
        +    <text x="375" y="126" font-size="17">Passes more of the slower motion</text>
        +    <text x="375" y="227" fill="#74c3ff">Short period · 20 samples</text>
        +    <text x="375" y="258" font-size="17">Rejects more of the slower motion</text>
        +    <text x="684" y="119" font-size="26" fill="#ffb74d">+</text><text x="684" y="239" font-size="28" fill="#74c3ff">−</text>
        +    <text x="657" y="177" font-size="26">Σ</text>
        +    <text x="865" y="161" fill="#81e6c0">Raw difference Sₜ</text><text x="865" y="190" font-size="17">Still in price units</text>
        +    <text x="500" y="315" font-size="18">Constant input: both reject it. Alternating input: both pass it in steady state. Either way, the difference vanishes.</text>
        +  </g>
        +</svg>
        *** Add File: rms-normalization.svg
        +<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="310" viewBox="0 0 1000 310">
        +  <title>The current signal contributes to its own divisor</title>
        +  <desc>Two schematic 100-sample signal histories end at plus two. With 99 preceding zeros the reading is ten; with 99 preceding magnitudes of two the reading is one.</desc>
        +  <defs>
        +    <pattern id="cells" width="5" height="36" patternUnits="userSpaceOnUse"><rect width="4" height="36" fill="#74c3ff"/></pattern>
        +    <pattern id="empty" width="5" height="36" patternUnits="userSpaceOnUse"><rect width="4" height="36" fill="#435263"/></pattern>
        +  </defs>
        +  <rect width="1000" height="310" fill="#101923"/>
        +  <g font-family="Arial,sans-serif" fill="#dce8f4" font-size="19">
        +    <text x="30" y="37" font-size="24">Same signal today, different histories</text>
        +    <text x="30" y="78">99 earlier squares</text><text x="530" y="78" text-anchor="end" fill="#ffb74d">Today: 2²</text>
        +    <text x="584" y="78">Sum</text><text x="735" y="78">RMS</text><text x="880" y="78">ULOSC</text>
        +    <rect x="30" y="97" width="495" height="36" fill="url(#empty)"/><rect x="525" y="97" width="5" height="36" fill="#ffb74d"/>
        +    <rect x="30" y="181" width="495" height="36" fill="url(#cells)"/><rect x="525" y="181" width="5" height="36" fill="#ffb74d"/>
        +    <text x="30" y="157" font-size="17">All previous signals zero</text><text x="30" y="241" font-size="17">All previous signals of magnitude 2</text>
        +    <text x="584" y="122">0 + 4</text><text x="584" y="206">396 + 4</text>
        +    <text x="735" y="122">0.2</text><text x="735" y="206">2</text>
        +    <g fill="#81e6c0" font-size="24"><text x="880" y="123">+10</text><text x="880" y="207">+1</text></g>
        +    <text x="30" y="285" font-size="17" fill="#b1c4d5">Schematic signal windows, not price inputs. Each cell is one sample. The current square enters before division.</text>
        +  </g>
        +</svg>
        *** End Patch
        PATCH
        python3 -B - <<'PY'
        from analysis import *
        for period in (8,25,100):
         freq=1/period; gradient=-cmath.phase(response(20,2,freq+1/8192)/response(20,2,freq-1/8192))*4096/math.tau; print(period,gradient)
        for number in (1,3,5,10):
         text=Path(f's{number:02}.svg').read_text(); import re; print(number, re.findall(r'<text[^>]*>([^<]+)</text>',text)[:28])
        PY
    Success. Updated the following files:
    A parallel-cancellation.svg
    A rms-normalization.svg
    8 0.7613569079515782
    25 7.5931394218082024
    100 11.973216764552035
    1 [' ANT@NASDAQ-GS, US03703U1079, 1min ', '10 / 2', '20 / 2', '30 / 2', '09:30', '10:00', '10:30', '11:00', '11:30', '12:00', '12:30', '13:00', '13:30', '14:00', '14:30', '15:00', '15:30', '16:00', '114.00', '114.50', '115.00', '115.50', '116.00', '116.50', '117.00', '117.50', '118.00', '118.50']
    3 [' Step 100 to 110 ', '10 / 2', '20 / 2', '30 / 2', '00:00', '01:00', '02:00', '03:00', '04:00', '05:00', '06:00', '07:00', '08:00', '09:00', '10:00', '100.00', '102.00', '104.00', '106.00', '108.00', '110.00', '−4.00', '−3.00', '−2.00', '−1.00', '0.00', '1.00', '2.00']
    5 [' Period 8, A = 2 ', '20 / 2', '06:00', '06:15', '06:30', '06:45', '07:00', '07:15', '07:30', '07:45', '08:00', '08:15', '08:30', '08:45', '09:00', '09:15', '97.50', '98.00', '98.50', '99.00', '99.50', '100.00', '100.50', '101.00', '101.50', '102.00', '102.50', '−2.00']
    10 [' Amplitude 2 to 6 ', '20 / 2', '15:00', '15:30', '16:00', '16:30', '17:00', '17:30', '18:00', '18:30', '19:00', '19:30', '20:00', '94.00', '96.00', '98.00', '100.00', '102.00', '104.00', '106.00', '−3.00', '−2.00', '−1.00', '0.00', '1.00', '2.00', '3.00', 'Jan  1']
    ✓ • 10ms

## Activity

    Opened https://traders.com/Documentation/FEEDbk_docs/2025/04/TradersTips.html

## Activity

    Searched the web for site:traders.com 2025 Ultimate Oscillator John Ehlers 43 bandedge April 2025

## Activity

    Opened https://technical.traders.com/traderstips/articles/the-ultimate-oscillator-0000008632/

## Assistant

The checks confirmed equal fitted amplitudes for three isolated tones despite different raw gains. I’ll explain why in the entry.

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-oscillator; apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: references.bib
        +@article{ehlers2024ultimateSmoother,
        +  author  = {Ehlers, John F.},
        +  title   = {The Ultimate Smoother},
        +  journal = {Technical Analysis of Stocks \& Commodities},
        +  volume  = {42},
        +  number  = {4},
        +  pages   = {8--15},
        +  year    = {2024},
        +  month   = apr,
        +  url     = {https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/},
        +  urldate = {2026-12-31}
        +}
        +
        +@article{ehlers2025ultimateOscillator,
        +  author  = {Ehlers, John F.},
        +  title   = {The Ultimate Oscillator},
        +  journal = {Technical Analysis of Stocks \& Commodities},
        +  volume  = {43},
        +  number  = {4},
        +  pages   = {8--13},
        +  year    = {2025},
        +  month   = apr,
        +  url     = {https://technical.traders.com/traderstips/articles/the-ultimate-oscillator-0000008632/},
        +  urldate = {2026-12-31}
        +}
        +
        +@misc{tradersTips2025apr,
        +  author       = {{Technical Analysis, Inc.}},
        +  title        = {Traders' Tips: April 2025},
        +  howpublished = {Traders.com},
        +  year         = {2025},
        +  month        = apr,
        +  note         = {TradeStation by John Robinson, RealTest by Marsten Parker, TradingView by PineCoders, and MetaStock by William Golson},
        +  url          = {https://traders.com/Documentation/FEEDbk_docs/2025/04/TradersTips.html},
        +  urldate      = {2026-12-31}
        +}
        *** Add File: readme.md
        +# Ultimate Oscillator (ULOSC)
        +
        +John F. Ehlers’ Ultimate Oscillator measures a selected range of price fluctuations relative to their own recent size. It subtracts the outputs of two highpass filters applied to the same price and divides the difference by its trailing 100-sample root mean square (RMS). A reading of $-2$ means that the difference is negative and twice its current RMS in magnitude. It says nothing by itself about the number of price points lost.
        +
        +The result is one dimensionless line. Each reading includes the current observation and uses no later data. Appending observations does not revise earlier readings. This is Ehlers’ two-filter oscillator, not Larry Williams’ Ultimate Oscillator, which compares buying pressure with true range over several windows.
        +
        +## History and development
        +
        +In *The Ultimate Smoother*, Ehlers (2024) sought to reduce smoothing delay by estimating the fast component of price and subtracting it from price itself. The remainder follows slower movements. In *The Ultimate Oscillator*, Ehlers (2025) changed the subtraction: both terms now come from highpass filters. The difference emphasizes movements of intermediate duration. The [Ultimate Smoother](../ultimate-smoother/readme.md) and the raw oscillator are related algebraically, as shown in [Appendix A](#appendix-a-filter-response-and-memory).
        +
        +Ehlers illustrated the close alignment of oscillator and price extrema on daily E-mini S&P 500 futures in 2024 (2025, Figure 1). His description of a lag-free oscillator raises two separate questions: can the line turn near a price extremum, and can that turn be identified at the instant it occurs? The market example below separates those questions. The frequency experiments examine whether the alignment holds across wavelengths.
        +
        +The April 2025 *Traders’ Tips* implementations also explain two frequently encountered settings. John Robinson’s TradeStation listing uses 20 and 2, as does the article’s indicator listing. Marsten Parker’s RealTest reproduction of the chart uses 30 and 2 (Technical Analysis, Inc., 2025, TradeStation and RealTest sections). Neither setting changes the 100-sample RMS window.
        +
        +## Purpose and trading applications
        +
        +The sign identifies which highpass output is larger. Ehlers (2025, “How to Interpret the UltimateOscillator”) associated positive readings with bullish conditions and negative readings with bearish ones. The qualification is the time scale: even during a sustained rise, the selected component can turn negative several times.
        +
        +![Three oscillator lines turn near the opening decline and recovery but differ in their later crossings.](assets/s01.svg)
        +
        +*Figure 1. ANT one-minute closes from the [shared trade fixture](../../shared/data/ant-settings.json), 11 December 2026, 09:15–16:15 on the fixture’s local clock. Price above, oscillator in RMS units below. The key gives short period / bandwidth: 10 / 2 (short dashes), 20 / 2 (solid) and 30 / 2 (long dashes). All use the same prior history.* [Interactive chart](assets/s01.html)
        +
        +The solid line reached $-5.675$ at 09:37. Price made a local low of 114.89 one observation later. During the recovery the oscillator peaked at $+3.502$ at 09:51; price reached 118.195 at 09:52. In both instances the oscillator extremum appears one minute early on the completed chart. In both instances the next close was needed to confirm the turn.
        +
        +The afternoon decline illustrates the risk of treating that sequence as a rule. At 15:08 the oscillator made a local low of $-2.520$ and then rose. Price was 121.0665. Seven observations later price was down to 120.3716, yet the second oscillator low was less negative, at $-2.401$. A smaller relative excursion did not prevent a lower price.
        +
        +Three comparisons serve different purposes:
        +
        +- **Direction:** A crossing of zero changes the sign of the filtered difference. It need not coincide with a change in the direction of the last price move.
        +- **Turning:** Write $\Delta O_t=O_t-O_{t-1}$. A change from $\Delta O_{t-1}>0$ to $\Delta O_t<0$ identifies a strict local peak at $t-1$, even if both readings are positive. A plateau needs a separate tie rule.
        +- **Size:** Comparing $|O_t|$ with one compares today’s difference with its own RMS. An excursion can persist. In Figure 1 the default reading stayed below $-2$ from 15:07 through 15:16 inclusive.
        +
        +These comparisons describe completed observations. Evaluating a trading rule would require specifying execution after confirmation, transaction costs and a test on observations not used to choose the rule.
        +
        +## Intuition
        +
        +### What the two filters disagree about
        +
        +Imagine two audio channels playing the same recording. One suppresses the bass. The other suppresses the bass and much of the midrange. Subtracting the second channel from the first removes the treble they reproduce alike and leaves much of the midrange. Here a longer period means a lower cutoff frequency, so the **longer-period** highpass admits more of the slower motion.
        +
        +![A single input splits into 40- and 20-sample highpasses. The shorter-period output is subtracted from the longer-period output.](assets/parallel-cancellation.svg)
        +
        +*Figure 2. Parallel paths at the default settings. The two paths see the same price history. Passing the output of one into the other would multiply their responses rather than subtract them.*
        +
        +In an audio crossover, energy stored in capacitors and inductors affects what happens after the drive changes. In the digital filter, two previous outputs carry that memory. A single jump can therefore produce a sequence of alternating excursions even if the next hundred prices are identical. The memory belongs to the measurement; the price need not be oscillating. Nor does the audio analogy imply a sharp division into bands: two paths of equal amplitude may still disagree in phase.
        +
        +### What the scale removes
        +
        +The RMS acts like an automatic level control. It measures the size of the difference, including the very sample being scaled. Consider two histories that both end with a raw difference of $+2$.
        +
        +![A final value of two gives a reading of ten after zeros and one after signals of magnitude two.](assets/rms-normalization.svg)
        +
        +*Figure 3. Two hypothetical windows of raw signals. The present square contributes four in both cases. The previous 99 squares determine how unusual that contribution is.*
        +
        +The reverse ambiguity matters just as much. Doubling every fluctuation doubles the raw signal and its RMS together. The final line loses the price scale. A reading alone cannot distinguish a quiet, regular swing from a much larger copy of the same swing.
        +
        +## Parameters
        +
        +The factory identifier is `ultimateOscillatorEhlers`. The chart key uses **edge / bandwidth** as a pair of settings, not as a division. One sample means one accepted observation, not necessarily one minute or one trading day.
        +
        +| Control | Domain and units | Default | Effect |
        +|---|---|---|---|
        +| `bandEdge`, $E$ | Finite real, at least 1 sample | 20 | Short critical period. Increasing it shifts both transitions toward longer movements. |
        +| `bandwidth`, $W$ | Finite real ratio, at least 1.4 | 2 | Multiplies the short period to set the long one. Increasing it leaves the short period fixed. |
        +| RMS length, $N$ | Fixed at 100 samples | 100 | Sets the history for relative size, not a filter edge. Not a factory parameter. |
        +| `barComponent` | One bar component | Close | Source for bars. |
        +| `quoteComponent` | One quote component | Mid | Source for quotes. |
        +| `tradeComponent` | One trade component | Price | Source for trades, including Figure 1. |
        +
        +A scalar needs no component selection. The calculation requires neither volume nor a high–low range. Both periods may be fractional; their product $WE$ must remain finite. The lower bound of 1 on $E$ is a library constraint, not evidence that a one-sample cycle can be resolved. The shortest distinguishable wavelength of uniformly sampled real data is two samples. Ehlers (2025, “Code for the UltimateOscillator”) recommended a minimum ratio of 1.4; the library enforces it.
        +
        +The two critical periods are $WE$ and $E$. Since frequency in cycles per sample is the reciprocal of period, the nominal band runs from $1/(WE)$ to $1/E$. Doubling the ratio adds one octave of separation: the width is $\log_2 W$ octaves. These are design frequencies, not measured half-power points.
        +
        +![At the same short period the wider setting changes the shape and number of excursions.](assets/s02.svg)
        +
        +*Figure 4. The same 421 observations as Figure 1. At edge 20, ratios 1.4 (short dashes), 2 (solid) and 4 (long dashes) give long periods of 28, 40 and 80 samples. All three denominators still use 100 signal samples.* [Interactive chart](assets/s02.html)
        +
        +The table counts strictly opposite signs on adjacent visible observations and samples strictly outside $[-1,1]$. Each setting has its own denominator. The default row belongs to both figures.
        +
        +| Edge / bandwidth | Critical periods | Sign changes | Samples outside ±1 |
        +|---|---:|---:|---:|
        +| 10 / 2 | 10–20 | 69 | 140 |
        +| 20 / 2 | 20–40 | 41 | 134 |
        +| 30 / 2 | 30–60 | 23 | 116 |
        +| 20 / 1.4 | 20–28 | 47 | 144 |
        +| 20 / 4 | 20–80 | 25 | 129 |
        +
        +Moving both periods out reduced the crossing count in this interval. Moving just the long period out also reduced it, although that change **widens** the nominal band. Neither count measures how much raw movement passed through. Figure 9 shows why the distinction matters.
        +
        +## Mathematical formulation
        +
        +### Two recurrences on one input
        +
        +Let $t$ start at zero and count valid inputs $x_t$. For each critical period $P$ in $\{WE,E\}$ calculate the following constants once. Angles are in radians.
        +
        +$$
        +\begin{aligned}
        +\theta_P &= \frac{\sqrt{2}\,\pi}{P}, & a_P &= e^{-\theta_P},\\
        +c_{2,P} &= 2a_P\cos\theta_P, & c_{3,P} &= -a_P^2,\\
        +c_{1,P} &= \frac{1+c_{2,P}-c_{3,P}}{4}.
        +\end{aligned}
        +$$
        +
        +The latest price change minus the preceding change is $d_t=(x_t-x_{t-1})-(x_{t-1}-x_{t-2})$. The filter uses the expanded second difference and feeds back the last two outputs of **that path**:
        +
        +$$
        +\begin{aligned}
        +h_0(P)&=h_1(P)=h_2(P)=0,\\
        +h_t(P)&=c_{1,P}(x_t-2x_{t-1}+x_{t-2})
        ++c_{2,P}h_{t-1}(P)+c_{3,P}h_{t-2}(P),\quad t\ge3,\\
        +S_t&=h_t(WE)-h_t(E).
        +\end{aligned}
        +$$
        +
        +Store the input prices even during the three zero outputs. The coefficient $c_{3,P}$ already carries its minus sign. The second difference vanishes for a constant or an unbroken linear ramp, so with these seeds both give zero throughout in exact arithmetic. A ramp that starts after a flat stretch has a change of slope and does excite the filters.
        +
        +### Window, guards and first output
        +
        +The raw difference $S_t$ still has price units. Insert its square, including each of the first three zeros. Before $t=99$ publish no value (`NaN`). At $t=99$ and thereafter, sum exactly 100 squares from newest to oldest, including the one just inserted:
        +
        +$$
        +Q_t=\sum_{k=0}^{99}S_{t-k}^2.
        +$$
        +
        +Start the retained RMS and oscillator at zero. First update the RMS, then use the **updated** divisor to publish the oscillator:
        +
        +$$
        +R_t=\begin{cases}
        +\sqrt{Q_t/100},&Q_t\ne0,\\
        +R_{t-1},&Q_t=0,
        +\end{cases}
        +\qquad
        +O_t=\begin{cases}
        +S_t/R_t,&R_t\ne0,\\
        +O_{t-1},&R_t=0.
        +\end{cases}
        +$$
        +
        +The two conditions in the original listings serve different purposes (Ehlers, 2025, indicator and RMS listings). An initially flat window leaves both states at zero. A later all-zero window retains any positive previous RMS; the oscillator then becomes zero **by division**. No clipping, minimum positive divisor or subtraction of a rolling mean occurs.
        +
        +The first result is available on valid observation 100, regardless of $WE$. This is a complete denominator, not proof that a long filter has settled. A missing `NaN` returns `NaN` without advancing either path or the window. Infinities are rejected. A reset clears both histories, the window, the retained results and the observation count. A missing observation therefore differs from an observed zero price.
        +
        +### Worked first reading
        +
        +In the [252-close fixture](../../../../py/indicators/john_ehlers/ultimate_oscillator/test_testdata.py), the three closes ending at index 99 are 110.595, 118.125 and 116.000. The current second difference is $116-2(118.125)+110.595=-9.655$. Starting at index zero and applying both recurrences with the default settings gives:
        +
        +| Quantity at index 99 | Value |
        +|---|---:|
        +| Long highpass, $h_{99}(40)$ | −1.072651898714 |
        +| Short highpass, $h_{99}(20)$ | 3.663617921655 |
        +| Difference, $S_{99}$ | −4.736269820369 |
        +| RMS of $S_0,\ldots,S_{99}$ | 2.019292183630 |
        +| Ratio, $O_{99}$ | −2.345509906275 |
        +
        +The ratio uses unrounded intermediate values. After 99 missing outputs this series has 153 published readings. The zero reference on the charts is not a second output.
        +
        +### Scale and range
        +
        +For a window with $Q_t>0$, the denominator contains the current square. Consequently
        +
        +$$
        +|O_t|=\frac{10|S_t|}{\sqrt{Q_t}}\le10.
        +$$
        +
        +Equality requires the other 99 signals to be zero. This bound follows from including the present sample, not from a rule limiting what the line may display. The denominator also differs from standard deviation: the mean square equals the population variance **plus the square of the window mean**. Rejecting a constant input does not require every finite window to average to zero. [Appendix B](#appendix-b-what-normalization-preserves) derives the identity and the scale invariances.
        *** End Patch
        PATCH
        python3 -B -c 'import runpy;print(runpy.run_path("../../../../py/indicators/john_ehlers/ultimate_oscillator/test_testdata.py")["INPUT_CLOSE"][97:100])'
    Success. Updated the following files:
    A references.bib
    A readme.md
    [111.875, 110.595, 118.125]
    ✓ • 14ms

## Reasoning

I'm working on verifying the arithmetic for 118.125 - 221.19 + 111.875, which should equal 8.81. Additionally, I'm looking into the web call responses, as they appear blank.

## Activity

    Opened https://technical.traders.com/traderstips/articles/the-ultimate-oscillator-0000008632/

## Activity

    Searched the web for site:traders.com "The Ultimate Oscillator" Ehlers 2025 April store.traders.com article 43

## Activity

    Opened https://technical.traders.com/traderstips/articles/the-ultimate-oscillator-0000008632/

## Assistant

I caught an indexing error in the worked example. I’ll correct the three closes and finish the response sections.

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-oscillator; apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: readme.md
        @@
        -In the [252-close fixture](../../../../py/indicators/john_ehlers/ultimate_oscillator/test_testdata.py), the three closes ending at index 99 are 110.595, 118.125 and 116.000. The current second difference is $116-2(118.125)+110.595=-9.655$. Starting at index zero and applying both recurrences with the default settings gives:
        +In the [252-close fixture](../../../../py/indicators/john_ehlers/ultimate_oscillator/test_testdata.py), the three closes ending at index 99 are 111.875, 110.595 and 118.125. The current second difference is $118.125-2(110.595)+111.875=8.810$. Starting at index zero and applying both recurrences with the default settings gives:
        @@
         Equality requires the other 99 signals to be zero. This bound follows from including the present sample, not from a rule limiting what the line may display. The denominator also differs from standard deviation: the mean square equals the population variance **plus the square of the window mean**. Rejecting a constant input does not require every finite window to average to zero. [Appendix B](#appendix-b-what-normalization-preserves) derives the identity and the scale invariances.
        +
        +## Step response
        +
        +Consider a price of 100 for 128 samples followed by 110 for 512 samples. The first plateau primes every setting and leaves both paths at zero. The step occurs at zero-based index 128, denoted by offset $k=0$. The second difference is $+10$ there, $-10$ at $k=1$ and zero thereafter. Anything later comes from the two feedback paths and the moving divisor.
        +
        +At the jump, $S_{128}=10(c_{1,WE}-c_{1,E})$. The preceding 99 squares vanish, so $R_{128}=|S_{128}|/10$. For all five settings the difference is positive: each oscillator immediately reaches **+10**, even though the raw responses differ. The same calculation would hold for a smaller upward step with a nonzero representable response. The apparent extreme comes from the quiet history.
        +
        +![All three settings jump to ten, then reverse sign at different offsets while price stays at 110.](assets/s03.svg)
        +
        +*Figure 5. Step at 02:08, synthetic clock. Short periods 10, 20 and 30 with ratio 2. The initial gap covers the 99 unpublished values. The price stays at 110 through offset 511.* [Interactive chart](assets/s03.html)
        +
        +![A broader band postpones the first negative excursion and reduces its magnitude on this step.](assets/s04.svg)
        +
        +*Figure 6. Same step, short period 20 and ratios 1.4, 2 and 4. The three lines coincide at the jump. Subsequent values are in RMS units, not percentages of the price change.* [Interactive chart](assets/s04.html)
        +
        +| Edge / bandwidth | First negative offset | Most negative value | Offset of minimum | Largest absolute value, offsets 412–511 |
        +|---|---:|---:|---:|---:|
        +| 10 / 2 | 5 | −2.950 | 8 | 0.0000000022 |
        +| 20 / 2 | 10 | −2.113 | 15 | 0.000187 |
        +| 30 / 2 | 15 | −1.734 | 23 | 0.00453 |
        +| 20 / 1.4 | 8 | −2.577 | 13 | 0.00000103 |
        +| 20 / 4 | 15 | −1.156 | 26 | 0.03223 |
        +
        +The default reading first becomes negative ten samples after a **permanent increase** in price. There was no price decline. A negative excursion need not even require a negative latest price change. A tracking filter’s percentage overshoot and 10–90% rise time are inappropriate here because the oscillator is not trying to reach 110.
        +
        +![The raw difference turns negative while the RMS still rises. The RMS falls sharply only when the strongest samples roll out.](assets/step-decomposition.svg)
        +
        +*Figure 7. First 201 offsets of the default step. The upper two scales are in price units, the bottom one in RMS units. The initial square leaves the window at offset 100.*
        +
        +The raw difference rises from 0.940 at the jump to 3.104 at offset 5. Over the same interval the RMS rises from 0.094 to 0.731, so the ratio **falls** from 10 to 4.249. The first square leaving the window changes the RMS from 0.98555 at offset 99 to 0.98106 at 100. The removal of the larger subsequent squares has a greater effect.
        +
        +At offset 300 the default raw signal is about $-4.18\times10^{-14}$, but the RMS is also small, about $2.33\times10^{-10}$. Their ratio is still about $-0.000179$. The raw signal decays toward zero. Dividing two decaying quantities does not establish a zero limit for their ratio. The last column reports a finite observation interval, not a settling guarantee.
        +
        +## Frequency response
        +
        +### What survives before normalization
        +
        +For a sinusoid of frequency $f$ cycles per sample, put $\omega=2\pi f$ and $z=e^{i\omega}$. Delaying a sinusoid by one sample multiplies its complex representation by $z^{-1}$. Applying this to the recurrence gives the steady-state responses
        +
        +$$
        +H_P(z)=\frac{c_{1,P}(1-z^{-1})^2}{1-c_{2,P}z^{-1}-c_{3,P}z^{-2}},
        +\qquad B(z)=H_{WE}(z)-H_E(z).
        +$$
        +
        +The raw amplitude gain is $|B(z)|$, the magnitude **after** complex subtraction, not the difference between the two magnitudes. Both paths reject a constant and both reproduce a perfectly alternating input in steady state. Subtraction therefore cancels both extremes. Between them, unequal gains and unequal phases both contribute.
        +
        +![Increasing the edge moves the raw gain peak from about 12 to 37 samples per cycle.](assets/raw-frequency-edge.svg)
        +
        +*Figure 8. Raw amplitude gain at ratio 2. Period increases to the right, so frequency decreases. The sampled peaks for edges 10, 20 and 30 occur at periods 12.43, 24.53 and 36.74, respectively.*
        +
        +![The widest ratio produces a raw peak above unity, whereas the narrowest peaks near 0.4.](assets/raw-frequency-width.svg)
        +
        +*Figure 9. Raw amplitude gain at edge 20. For ratios 1.4, 2 and 4, the sampled maxima are 0.400, 0.735 and 1.063. A gain of one means the output and input sinusoidal amplitudes match.*
        +
        +At ratio 4, a narrow range of inputs is amplified even though the construction subtracts one path from another. Two sinusoidal outputs that reach their peaks at different times can have a larger difference than either amplitude alone would suggest. The curves describe $S_t$, not the published $O_t$.
        +
        +### Phase and delay
        +
        +Phase compares corresponding positions within a cycle. For the convention $\cos(\omega t+\phi)$, positive $\phi$ advances the crest relative to the input. The phase delay is $-\phi/\omega$ samples on a chosen phase branch. Group delay, $-d\phi/d\omega$, instead describes the displacement of the envelope of a sufficiently narrow group of nearby frequencies.
        +
        +![Raw phase changes sign with period, and group delay varies considerably even within a single setting.](assets/raw-phase-delay.svg)
        +
        +*Figure 10. Phase and group delay of the three raw differences in Figure 8. The curves omit gains below 0.05; phase at an exact null is undefined. The cutoff is a display choice, not an indicator parameter.*
        +
        +For the default pair a 25-sample cosine has phase $+19.83^\circ$, a crest advance of about 1.38 samples modulo a cycle. At period 8 the phase is $-63.78^\circ$, a delay of about 1.42 samples. Near period 25 the group delay is about 7.59 samples. A phase advance of one repeating component neither predicts an unexpected jump nor eliminates the need for a later observation to confirm an extremum.
        +
        +### What survives after normalization
        +
        +The published line does not have a single linear frequency response. Doubling the input fluctuations generally leaves the line unchanged rather than doubling it. To measure this effect, the next four studies use 2,000 noiseless observations of $100+A\cos(2\pi t/T)$, with period $T$ and zero initial phase. Measurements use the last 1,000 samples. The charts show the last 200. Synthetic timestamps advance one minute per observation and carry no market meaning.
        +
        +![The short-period input is attenuated in the raw signal but still produces large regular normalized fluctuations.](assets/s05.svg)
        +
        +*Figure 11. Period 8, amplitude 2, ULOSC 20 / 2. The raw gain is only 0.289. The largest sampled oscillator magnitude is 1.339.* [Interactive chart](assets/s05.html)
        +
        +![At period 25 the oscillator crests shortly before the corresponding price crests.](assets/s06.svg)
        +
        +*Figure 12. Period 25, amplitude 2, same settings. The raw gain is 0.734, near its maximum. The normalized line reaches about −1.414 at its troughs.* [Interactive chart](assets/s06.html)
        +
        +![Two cycles of a slow input produce a large normalized line despite little raw transmission.](assets/s07.svg)
        +
        +*Figure 13. Period 100, amplitude 2. The default raw gain falls to 0.120, but the RMS falls with it. The phase shift is about +140°.* [Interactive chart](assets/s07.html)
        +
        +![Doubling the input amplitude at period 25 reproduces the normalized line from Figure 12.](assets/s08.svg)
        +
        +*Figure 14. Period 25, amplitude 4. The input scale changes. The oscillator’s range and timing match Figure 12 to the displayed precision.* [Interactive chart](assets/s08.html)
        +
        +| Period | Input amplitude | Raw gain | Signal RMS | Fitted oscillator amplitude |
        +|---:|---:|---:|---:|---:|
        +| 8 | 2 | 0.28869 | 0.40827 | 1.41421 |
        +| 25 | 2 | 0.73450 | 1.03873 | 1.41421 |
        +| 100 | 2 | 0.12046 | 0.17036 | 1.41421 |
        +| 25 | 4 | 0.73450 | 2.07747 | 1.41421 |
        +
        +For these periods the window contains a whole number of cycles of the **squared** sinusoid. A steady raw tone of nonzero amplitude $D$ then has RMS $D/\sqrt{2}$. Division removes $D$, leaving amplitude $\sqrt{2}$ even outside the nominal band. The fitted amplitude measures the entire waveform; discrete observations may miss its exact crest, as at period 8. [Appendix B](#appendix-b-what-normalization-preserves) explains when this cancellation fails.
        +
        +### Competing movements
        +
        +The isolated-tone result does not mean the filter has lost its selectivity. When several components occur together, they share a **single** divisor. The next input adds all three cosines, each of amplitude 2, to the same center of 100.
        +
        +![The short setting follows the eight-sample ripples more strongly, whereas the long setting retains more of the slow swing.](assets/s09.svg)
        +
        +*Figure 15. Periods 8, 25 and 100 together. The last 200 samples contain one repeat of the complete input. The lines use the three edge settings from Figure 1.* [Interactive chart](assets/s09.html)
        +
        +| Edge / bandwidth | Fitted amplitude at 8 | At 25 | At 100 |
        +|---|---:|---:|---:|
        +| 10 / 2 | 1.144 | 0.819 | 0.058 |
        +| 20 / 2 | 0.507 | 1.300 | 0.213 |
        +| 30 / 2 | 0.366 | 1.260 | 0.523 |
        +
        +The largest fitted component moves from period 8 to period 25 as the short edge moves from 10 to 20. The 100-sample component remains present at every setting. Squaring a mixture introduces cross-products, so its rolling RMS can change even when all three source amplitudes are constant. The table measures components of the final line, not three independent gains.
        +
        +### A sudden change of amplitude
        +
        +![The oscillator temporarily grows after the input amplitude triples, then returns to its earlier scale.](assets/s10.svg)
        +
        +*Figure 16. Period 25, amplitude 2 until index 999 and 6 from index 1000 (16:40). The visible interval is indices 900–1200. Phase continues unchanged. The transition occurs at a cosine crest, so it also introduces a level discontinuity.* [Interactive chart](assets/s10.html)
        +
        +The RMS changes only from 1.039 to 1.044 on the first larger observation. The largest subsequent positive reading is 2.759 at index 1023. At 1099 the window contains only post-change signals, but the filters still reflect the transition: the RMS is 3.007, short of its eventual 3.116. Once settled, the output amplitude is again $\sqrt{2}$. Changing the scale of the whole history and changing it partway through are different experiments.
        +
        +## Interpretation and limitations
        +
        +For a short-lived move, the recent history of the denominator matters as much as the selected wavelengths. The step reached the algebraic bound after complete quiet. The larger swings in Figure 16 did not, because they followed an already active signal. A reading of two is neither a two-standard-deviation probability statement nor a universal reversal threshold.
        +
        +Use the distinction between measurements to choose a comparison. The Ultimate Smoother estimates a price level. A raw bandpass retains the magnitude of fluctuations in price units. The Ultimate Strength Index compares smoothed advances and declines. ULOSC measures the signed difference of two filtered prices relative to its own RMS. It cannot recover absolute volatility or identify a unique dominant period from a single reading.
        +
        +Short histories, irregular sampling and changes of session can all change the interpretation of a period in samples. Very long periods can leave substantial startup transients after the first valid reading. Even with a long, regular history, an oscillator extremum records a turn in the **scaled difference**. The price can continue in its previous direction.
        +
        +## References
        +
        +[BibTeX](references.bib)
        +
        +Ehlers, J. F. (2024, April). The ultimate smoother. *Technical Analysis of Stocks & Commodities, 42*(4), 8–15. [Publisher’s article and code index](https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/)
        +
        +Ehlers, J. F. (2025, April). The ultimate oscillator. *Technical Analysis of Stocks & Commodities, 43*(4), 8–13. [Publisher’s article and code index](https://technical.traders.com/traderstips/articles/the-ultimate-oscillator-0000008632/)
        +
        +Technical Analysis, Inc. (2025, April). *Traders’ tips: April 2025*. Traders.com. [Platform implementations](https://traders.com/Documentation/FEEDbk_docs/2025/04/TradersTips.html)
        +
        +## Appendix A. Filter response and memory
        +
        +For the [raw frequency response](#frequency-response), let $q=z^{-1}$ and $D_P(q)=1-c_{2,P}q-c_{3,P}q^2$. Moving the two delayed output terms to the left of the recurrence leaves $D_P(q)$ multiplying the output and $c_{1,P}(1-q)^2$ multiplying the input. Thus
        +
        +$$
        +\begin{aligned}
        +H_P(z)&=\frac{c_{1,P}(1-q)^2}{D_P(q)},\\
        +B(z)&=\frac{(1-q)^2\left[c_{1,WE}D_E(q)-c_{1,E}D_{WE}(q)\right]}
        +{D_{WE}(q)D_E(q)}.
        +\end{aligned}
        +$$
        +
        +The denominator is generally fourth order. At $z=1$ the double zero in each numerator rejects a constant. At $z=-1$ each gain is $4c_{1,P}/(1+c_{2,P}-c_{3,P})=1$, so the difference is zero. For the complementary Ultimate Smoother response $U_P=1-H_P$ (Ehlers, 2024), subtraction gives $B=U_E-U_{WE}$. This identity concerns filter responses, not the startup policies of two separately initialized library instances.
        +
        +Substitution of the coefficients factors the denominator as
        +
        +$$
        +D_P(q)=(1-a_P e^{i\theta_P}q)(1-a_P e^{-i\theta_P}q).
        +$$
        +
        +The poles, the two roots in $z$, have radius $a_P<1$ for finite positive $P$ in exact arithmetic. A free oscillation has an envelope proportional to $a_P^k=e^{-k\sqrt{2}\pi/P}$. Its amplitude falls by a factor of $e$ every $P/(\sqrt{2}\pi)$ samples, about 9.00 samples for $P=40$. Two stored outputs can therefore encode memory lasting much longer than two observations. Extremely large periods can lose coefficient resolution in floating-point arithmetic.
        +
        +Figures 8–10 evaluate the complex difference on $f_j=j/8192$, $0\le j\le4096$. The logarithmic plots show periods 2–256. The peak search uses the full grid; quoted periods are grid estimates. For adjacent angular spacing $\delta=2\pi/8192$, the displayed group delay uses $-\arg(B_{j+1}/B_{j-1})/(2\delta)$, a centered approximation avoiding a phase-wrap subtraction. No delay is assigned at the two nulls.
        +
        +## Appendix B. What normalization preserves
        +
        +Let $\bar S_t$ be the average of the 100 signals in the window and $\sigma_t^2$ their population variance. Expanding the squared deviations and using $\sum_{k=0}^{99}S_{t-k}=100\bar S_t$ gives
        +
        +$$
        +\sigma_t^2=\frac{1}{100}\sum_{k=0}^{99}(S_{t-k}-\bar S_t)^2
        +=\frac{Q_t}{100}-\bar S_t^2.
        +$$
        +
        +Where the RMS is freshly calculated, $R_t^2=\sigma_t^2+\bar S_t^2$. A retained divisor after an all-zero window is a state variable, not a fresh RMS. Under $x'_t=b+cx_t$ with identical initialization, the second difference removes $b$ and multiplies both paths by $c$. For $c\ne0$, $S'_t=cS_t$ and $R'_t=|c|R_t$, so positive scaling preserves the ratio and negative scaling reverses its sign. At $c=0$ the flat-input rule applies.
        +
        +For a settled raw signal $S_t=D\cos(\omega t+\phi)$ with $D>0$, the double-angle identity gives
        +
        +$$
        +\frac{Q_t}{100}=\frac{D^2}{2}\left[1+\frac{1}{100}
        +\sum_{k=0}^{99}\cos(2\omega(t-k)+2\phi)\right].
        +$$
        +
        +For $0<\omega<\pi$, the cosine sum vanishes if $200/T$ is an integer, where $T=2\pi/\omega$. This includes periods 8, 25 and 100 in [Figures 11–14](#what-survives-after-normalization). For other periods a moving divisor can distort the waveform. At a true filter null there is no surviving steady tone to normalize.
        +
        +The fitted amplitude of $M=1000$ output samples covering complete cycles is the magnitude of the complex projection
        +
        +$$
        +\frac{2}{M}\sum_{k=0}^{M-1} O_{1000+k}\,e^{-2\pi i k/T}.
        +$$
        +
        +It measures only the component at $T$, not the entire peak-to-peak range. Figure 15 applies the same projection separately at each input period.
        +
        +## Appendix C. Reproduction and variants
        +
        +The [TypeScript implementation](../../../../ts/indicators/john-ehlers/ultimate-oscillator/ultimate-oscillator.ts) and [Go implementation](../../../../go/indicators/johnehlers/ultimateoscillator/ultimateoscillator.go) use binary64 values of $\pi$ and $\sqrt{2}$ and one radian angle for both exponential and cosine. The EasyLanguage highpass listing uses 1.414 and 3.14159 in the exponential and a degree-based cosine (Ehlers, 2025). Its one-based fourth bar corresponds to index 3. The charts use the library constants, three startup zeros and a full window without invented prehistory.
        +
        +The platform listings are not interchangeable (Technical Analysis, Inc., 2025). PineCoders’ TradingView version starts recursion at zero-based index 4, leaving four startup zeros. William Golson’s MetaStock listing takes the RMS of closes rather than of the difference. Adding a constant to prices changes that divisor. A platform with prior history can also show a value on the first visible bar even though a newly initialized stream cannot.
        +
        +From the repository root, with Go, Python 3.10+ and Node.js installed:
        +
        +```sh
        +(cd go && go build -o istudy ./cmd/istudy)
        +cd notes/indicators/john-ehlers/ultimate-oscillator
        +bash assets/run.sh --svg
        +```
        +
        +The SVG export uses Node-resolvable Playwright and its Chromium browser. Without them, omit `--svg` and use **Save SVG** in each standalone HTML viewer. The [runner](assets/run.sh) uses the shared `istudy` wrapper, not a linear frequency-response estimator for the normalized oscillator.
        +
        +- [Input recipes](assets/inputs.py) generate the seven scalar CSVs. Market settings read the shared ANT fixture, retaining its last 2,048 records after warming up on earlier records. Figures 1 and 4 select a smaller interval without resetting the oscillator.
        +- [Measurement script](assets/analysis.py) checks timestamps, missing positions and exported values against a separate batch calculation using a high-accuracy sum of each window. It prints the worked example, sign counts, step offsets, projections and peak gains. The production paths instead accumulate the 100 squares newest first.
        +- [Analytical plots](assets/figures.py) use the raw transfer function and the step calculation. Figures 2 and 3 are standalone explanatory drawings. The numbered settings, HTML and SVG files share a stem; the figure numbers follow reading order.
        *** End Patch
        PATCH
        bash assets/run.sh >/tmp/ulosc-regen.log && tail -5 /tmp/ulosc-regen.log; git status --short -uall | wc -l
    Success. Updated the following files:
    M readme.md
    (10, 2) peak gain, period 0.7268807037680534 12.430955993930198
    (20, 2) peak gain, period 0.7347440053990061 24.526946107784433
    (30, 2) peak gain, period 0.736208963133826 36.73542600896861
    (20, 1.4) peak gain, period 0.40024269015420133 21.389033942558747
    (20, 4) peak gain, period 1.0631074103715008 27.86394557823129
    51
    ✓ • 2.27s

## Activity

    Opened https://technical.traders.com/traderstips/articles/the-ultimate-oscillator-0000008632/

## Activity

    Searched the web for "The Ultimate Oscillator" "2025" site:traders.com john Ehlers Bandwidth April oscillator

## Assistant

I’ll check the rendered figures, equations, links, and bibliography now.

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-oscillator && NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules bash assets/run.sh --svg > /tmp/ulosc-final.log && tail -10 /tmp/ulosc-final.log
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s02.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s03.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s04.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s05.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s06.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s07.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s08.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s09.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-oscillator/assets/s10.svg
    ✓ • 5.49s

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-oscillator && NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules node <<'JS'
        const {chromium}=require('playwright'), fs=require('fs');
        (async()=>{const browser=await chromium.launch();const page=await browser.newPage({viewport:{width:1450,height:1100},offline:true});for(const name of fs.readdirSync('assets').filter(name=>name.endsWith('.svg'))){await page.goto('file://'+process.cwd()+'/assets/'+name); const bad=await page.evaluate(()=>{const box=document.documentElement.getBoundingClientRect();return [...document.querySelectorAll('text')].filter(node=>{const rect=node.getBoundingClientRect();return rect.x<0||rect.right>box.right+1||rect.y<0||rect.bottom>box.bottom+1}).map(node=>node.textContent)});if(bad.length)console.log(name,bad);await page.locator('svg').first().screenshot({path:'/tmp/ulosc-'+name+'.png'});}await browser.close()})();
        JS
        montage /tmp/ulosc-*.svg.png -geometry '560x360+3+3' -tile 2x -background '#dadfe5' /tmp/ulosc-review.jpg
    ✓ • 2.82s

## Activity

    Viewed image /tmp/ulosc-review.jpg

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-oscillator; node <<'JS'
        const katex = require('/home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/katex'),fs=require('fs');const text=fs.readFileSync('readme.md','utf8');let count=0;for(const match of text.matchAll(/(\${1,2})([^$]+?)\1/g)){katex.renderToString(match[2],{throwOnError:true,displayMode:match[1].length===2});count++}console.log(count,'math expressions rendered');
        JS
        python3 - <<'PY'
        from pathlib import Path
        import re, xml.etree.ElementTree as tree
        text=Path('readme.md').read_text(); bib=Path('references.bib').read_text(); links=re.findall(r'\]\((.*?)\)',text);anchors=[re.sub(r'[^a-z0-9 -]','',heading.lower()).replace(' ','-') for heading in re.findall('^#+ (.+)$',text,re.M)];
        for link in links:
         if link.startswith('#'): assert link[1:] in anchors,link
         elif link.startswith('https:'): assert link in bib
         else: assert Path(link).is_file(),link
        assert re.findall(r'\*Figure (\d+)\.',text)==list(map(str,range(1,17)))
        for path in Path('assets').glob('*.svg'): tree.parse(path); assert str(path) in links
        assert bib.count('{')==bib.count('}') and len(set(re.findall(r'@\w+\{(\w+),',bib)))==3
        print('checked',len(links),'links, 16 figures, 3 BibTeX records')
        PY
        rg -n 'ULTIMATE|Average|Sum\(|bar_index' ../../../../../znote/inputs/john-ehlers/tasc/2025-04-the-ultimate-oscillator/tips/{MetaStock_UltimateOscillator.txt,TradingView_UltimateOscillator.pine} | head -15; git diff --check; git status --short -uall | tail -10; rg -n '/home/dev|file://|/tmp/' assets -g '*.html' -l | head
    120 math expressions rendered
    checked 44 links, 16 figures, 3 BibTeX records
    ../../../../../znote/inputs/john-ehlers/tasc/2025-04-the-ultimate-oscillator/tips/TradingView_UltimateOscillator.pine:25:    if bar_index >= 4
    ../../../../../znote/inputs/john-ehlers/tasc/2025-04-the-ultimate-oscillator/tips/MetaStock_UltimateOscillator.txt:17:RMS:= sqrt( Sum( C * C, 100)/ 100 );
    ?? assets/step-decomposition.svg
    ?? assets/step-up.csv
    ?? assets/tone-100-a2.csv
    ?? assets/tone-25-a2.csv
    ?? assets/tone-25-a4.csv
    ?? assets/tone-8-25-100-a2.csv
    ?? assets/tone-8-a2.csv
    ?? assets/widths.json
    ?? readme.md
    ?? references.bib
    ✓ • 134ms

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-oscillator; for url in $(rg 'url +' references.bib | cut -d'{' -f2 | cut -d'}' -f1); do curl -sSL --max-time 10 -w '%{http_code} %{url_effective}\n' "$url" | rg -i '<title>|^\d{3} https' | head -c 350; done
    curl: (7) Failed to connect to localhost port 3128 after 0 ms: Couldn't connect to server
    000 https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/
    curl: (7) Failed to connect to localhost port 3128 after 0 ms: Couldn't connect to server
    000 https://technical.traders.com/traderstips/articles/the-ultimate-oscillator-0000008632/
    curl: (7) Failed to connect to localhost port 3128 after 0 ms: Couldn't connect to server
    000 https://traders.com/Documentation/FEEDbk_docs/2025/04/TradersTips.html
    ✓ • 0ms

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-oscillator; for url in $(rg 'url +' references.bib | cut -d'{' -f2 | cut -d'}' -f1); do curl -sSL --max-time 12 -w '\n%{http_code} %{url_effective}\n' "$url" | rg -i '<title>|^\d{3} https' | head -c 350; done
    <title>Attention Required! | Cloudflare</title>
    403 https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/
    <title>Attention Required! | Cloudflare</title>
    403 https://technical.traders.com/traderstips/articles/the-ultimate-oscillator-0000008632/
    <title>Attention Required! | Cloudflare</title>
    403 https://traders.com/Documentation/FEEDbk_docs/2025/04/TradersTips.html
    ✓ • 499ms

## Activity

    Searched the web for site:technical.traders.com/traderstips/articles/ "The Ultimate Oscillator" by John F Ehlers April 2025

## Activity

    Opened https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/

## Activity

    Searched the web for site:technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/ Ultimate Smoother

## Reasoning

I'm checking if I have enough time to verify the precision of these 13 fixture issues and polish the article references. I need to ensure the inline digits in the equation are correct. I also have a concern about an automated issue with assets when performing a fresh checkout.

## Activity

    Viewed image /tmp/ulosc-s01.svg.png

## Activity

    $ ls -lh rs/target/release/istudy zig/zig-out/bin/istudy ts/dist/cmd/istudy/main.js; rg -n -i 'fixture.?tolerance|5e-13|1e-13' {rs/src,zig/src,py}/indicators/john_ehlers/ultimate_oscillator/{ultimate_oscillator.rs,ultimate_oscillator.zig,test_ultimate_oscillator.py} 2>/dev/null | head -14; git status --short; rg -n '8632|945EHLE' ../znote/inputs/john-ehlers/tasc/2025-04-the-ultimate-oscillator/content.md; rg -n '2025|20\)|bandedge' ../znote/inputs/john-ehlers/tasc/2025-04-the-ultimate-oscillator/mesa/content.md -i | head -12; cat notes/indicators/shared/skills/indicator-description/references/frequency-response.md | head -16
    -rwxr-xr-x 2 dev dev 3.4M Dec 25 19:27 rs/target/release/istudy
    -rw-r--r-- 1 dev dev 3.4K Dec 31 15:14 ts/dist/cmd/istudy/main.js
    -rwxr-xr-x 1 dev dev  63M Dec 29 22:01 zig/zig-out/bin/istudy
    py/indicators/john_ehlers/ultimate_oscillator/test_ultimate_oscillator.py:39:FIXTURE_TOLERANCE = 5e-13
    py/indicators/john_ehlers/ultimate_oscillator/test_ultimate_oscillator.py:40:EXACT_TOLERANCE = 1e-13
    py/indicators/john_ehlers/ultimate_oscillator/test_ultimate_oscillator.py:100:                        FIXTURE_TOLERANCE,
    py/indicators/john_ehlers/ultimate_oscillator/test_ultimate_oscillator.py:106:                        FIXTURE_TOLERANCE,
    zig/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.zig:436:const fixture_tolerance: f64 = 5e-13;
    zig/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.zig:437:const exact_tolerance: f64 = 1e-13;
    zig/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.zig:501:            try expectCloseOrNan(actual, case_item.expected[bar_index], fixture_tolerance);
    zig/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.zig:502:            try expectCloseOrNan(instance.value(), case_item.expected[bar_index], fixture_tolerance);
    rs/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.rs:450:    const FIXTURE_TOLERANCE: f64 = 5e-13;
    rs/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.rs:451:    const EXACT_TOLERANCE: f64 = 1e-13;
    rs/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.rs:518:                    FIXTURE_TOLERANCE,
    rs/src/indicators/john_ehlers/ultimate_oscillator/ultimate_oscillator.rs:524:                    FIXTURE_TOLERANCE,
    ?? notes/indicators/john-ehlers/ultimate-oscillator/
    6:- **Article**: <https://technical.traders.com/archive/article.asp?file=\V43\C04\945EHLE.pdf>
    185:  url     = {https://technical.traders.com/archive/article.asp?file=\V43\C04\945EHLE.pdf}
    69:- **BandEdge:** This determines critical wavelength of the second highpass filter.
    95:BandEdge(20),
    105:HP1 = $HighPass(Close, Bandwidth*BandEdge);
    106:HP2 = $HighPass(Close, BandEdge);
    # Frequency response: choose a question before an axis
    
    Use this for a fixed, causal, linear time-invariant scalar filter. A spectrum **of the input** is a different thing from the response **of the instrument**. Do not run a periodogram through `ifres` to explain its heatmap. For a nonlinear, adaptive or bounded transformation use matched sinusoids at several amplitudes, offsets and states in `istudy`. If showing an impulse experiment at all, identify its exact stimulus and initial conditions; do not present it as a general transfer function.
    
    ## Decide which response can be defined
    
    Always include a chart comparing parameter settings, or stimuli for a parameter-free method. For a fixed LTI channel derive the transfer function from its difference equation with zero initial state, identify the relevant passband, zeros and delay, and compare the predicted features with the computed bins. If only a substage is linear, label it separately; its gain does not describe the whole indicator. For a linear multi-input system specify which channel is driven and which are held fixed. Use matched periodic studies when the tool cannot isolate that channel.
    
    Explain at least one feature in terms of the operation. In a trailing mean, equally spaced phases spanning a full cycle sum to zero. Two samples half a cycle apart cancel by opposition; the more general explanation is closure of the vector polygon. A zero in the filter response does not imply that the input lacks that cycle. Connect the same window's slower step response to the longer averaging interval.
    
    ## Empirical alternative for nonlinear or time-varying methods
    
    Use [synthetic data](synthetic-data.md) and `sNN` studies, not `frNN`. Label the result **response to specified periodic inputs**, not an invariant gain or phase curve.
    
    1. Drive the same input component with $x_t=b+A\cos(2\pi t/P+\phi)$, declaring baseline, amplitude, phase and period in samples. Start with periods inside and near the meaningful range. Use identical prehistory across settings, discard documented transients and measure complete cycles. Repeat at another amplitude, offset or prior state to test dependence on the operating point. Hold other inputs fixed or specify their path.
    2. For a scalar output compare range, mean, saturation time, or the fundamental component over $L$ samples spanning whole cycles. For example $C_y=(2/L)\sum_t (y_t-\bar y)e^{-2\pi i t/P}$ for $P>2$. Use the same indices for $C_x$. If meaningful, report $|C_y/C_x|$ with units and $\arg(C_y/C_x)$ as **fundamental** response for that trial only. Check harmonics and drift; omit phase near a vanishing component. Do not fill gaps with zeros or confuse peak-to-peak excursion with fundamental amplitude.
    ✓ • 0ms

## Assistant

The fixture suites use `5e-13`. I’ll compare the five ports directly at `1e-13`.

## Activity

    $ python3 - <<'PY'
        import json,runpy,datetime,pathlib,subprocess,tempfile
        fixture=runpy.run_path('py/indicators/john_ehlers/ultimate_oscillator/test_testdata.py'); folder=pathlib.Path(tempfile.mkdtemp(prefix='ulosc-compare-'));print(folder)
        prices=fixture['INPUT_CLOSE']; (folder/'input.csv').write_text(''.join(f'{datetime.date(2025,1,1)+datetime.timedelta(days=index)};{price}\n' for index,price in enumerate(prices)))
        settings={'description':'reference samples','data':{'file':'input.csv','type':'scalar','key':'input','delimiter':';','hasHeader':False},'indicators':[]}; cases={}
        for key,expected in fixture.items():
         if key.startswith('EXPECTED_BE'):
          edge,width=map(lambda item:float(item.replace('_','.')),key[11:].split('_BW')); name='ulosc-'+f'{edge:g}-{width:g}'.replace('.','-');cases[name]=expected;settings['indicators'].append({'identifier':'ultimateOscillatorEhlers','params':{'bandEdge':edge,'bandwidth':width}})
        print(len(cases));(folder/'settings.json').write_text(json.dumps(settings));streams={}
        for lang,cmd in [('go',['go/istudy']),('rs',['rs/target/release/istudy']),('zig',['zig/zig-out/bin/istudy']),('py',['python3','-m','py.cmd.istudy']),('ts',['node','--loader','./ts/loader.js','ts/dist/cmd/istudy/main.js'])]:
         result=subprocess.run(cmd+[str(folder/'settings.json'),str(folder/lang)],capture_output=True,text=True)
         if result.returncode:print(lang,result.stderr[-450:]);continue
         series=json.loads((folder/f'{lang}-data.json').read_text())['series']; print(lang,list(series)[:3]); arrays=[]
         for name,expected in cases.items():
          points=series[name]['data']; assert len(points)==252 and all((point['value'] is None)==(index<99) for index,point in enumerate(points));arrays.extend(point['value'] for point in points[99:]);
         streams[lang]=arrays;print('maximum vs fixture',max(abs(left-right) for left,right in zip(arrays,[value for reference in cases.values() for value in reference[99:]])))
        print('max pairwise',max(max(column)-min(column) for column in zip(*streams.values())))
        PY
    /tmp/ulosc-compare-hyt8aika
    16
    go ['input', 'ulosc-20-2', 'ulosc-1-2']
    maximum vs fixture 5.889733145636455e-14
    rs ['input', 'ulosc-20-2', 'ulosc-1-2']
    maximum vs fixture 5.10702591327572e-15
    zig ['input', 'ulosc-20-2', 'ulosc-1-2']
    maximum vs fixture 5.4567461660326444e-14
    py ['input', 'ulosc-20-2', 'ulosc-1-2']
    maximum vs fixture 5.10702591327572e-15
    ts ['input', 'ulosc-20-2', 'ulosc-1-2']
    maximum vs fixture 5.4567461660326444e-14
    max pairwise 5.850875339774575e-14
    ✓ • 1.15s

## Activity

    Opened https://www.mesasoftware.com/papers/The%20Ultimate%20Oscillator.pdf

## Activity

    Searched the web for site:traders.com April 2025 John Ehlers The ultimate oscillator Bandedge Parker

## Activity

    Opened https://technical.traders.com/traderstips/articles/the-ultimate-oscillator-0000008632/

## Assistant

Implemented the complete **Ultimate Oscillator (ULOSC)** entry in `notes/indicators/john-ehlers/ultimate-oscillator/`.

- `readme.md` — mathematical derivations, practical interpretation, worked example, experiments and three appendices.
- `references.bib` — APA 7-compatible bibliography.
- `assets/` — 16 SVG figures, 10 standalone interactive HTML charts, synthetic datasets and reproducible generation scripts.

**Validation passed:** all 16 reference cases across five languages, with a maximum cross-language difference of `5.86e-14`. All 120 mathematical expressions rendered successfully, and all figures were exported and visually inspected.

Regenerate the figures from the entry directory with `bash assets/run.sh --svg`.

No indicator implementations or existing source documents were modified.
