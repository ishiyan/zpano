# Codex conversation

## User

Read `notes/indicators/shared/skills/indicator-description/SKILL.md` and plan entriy on the following Ehlers' indicator:
Ultimate Channel using `readme/indicators/john-ehlers/ultimate-channel/description.md`, write output to `notes/indicators/john-ehlers/ultimate-channel/`.

## Assistant

I’ll read the skill and source, then check neighboring entries for the expected format.

## Activity

    $ ls notes/indicators/john-ehlers; ls -la notes/indicators/john-ehlers/ultimate-channel; ls -la notes/indicators/shared/skills/indicator-description; rg --files notes/indicators -g '*plan*' | head -60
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
    ultimate-smoother
    ls: cannot access 'notes/indicators/john-ehlers/ultimate-channel': No such file or directory
    total 36
    drwxr-xr-x 7 dev dev 4096 Dec 30 20:53 .
    drwxr-xr-x 4 dev dev 4096 Dec 30 20:23 ..
    -rw-r--r-- 1 dev dev 4895 Dec 30 20:57 SKILL.md
    drwxr-xr-x 2 dev dev 4096 Dec 30 20:56 examples
    drwxr-xr-x 2 dev dev 4096 Dec 30 20:23 recipes
    drwxr-xr-x 2 dev dev 4096 Dec 30 20:56 references
    drwxr-xr-x 2 dev dev 4096 Dec 30 20:23 scripts
    drwxr-xr-x 2 dev dev 4096 Dec 30 20:26 templates
    notes/indicators/shared/skills/indicator-essay/examples/moving-average-plan.md
    notes/indicators/shared/skills/indicator-essay/examples/oscillator-plan.md
    notes/indicators/shared/skills/indicator-essay/examples/periodogram-plan.md
    notes/indicators/shared/skills/indicator-essay/references/illustration-planning.md
    notes/indicators/shared/skills/indicator-essay/templates/essay-plan.md
    notes/indicators/john-ehlers/descr-plan-super-smoother.md
    notes/indicators/shared/skills/indicator-description/examples/moving-average-plan.md
    notes/indicators/shared/skills/indicator-description/examples/oscillator-plan.md
    notes/indicators/shared/skills/indicator-description/examples/periodogram-plan.md
    notes/indicators/john-ehlers/essay-plan-auto-correlation-periodogram.md
    notes/indicators/shared/skills/indicator-description/templates/description-plan.md
    notes/indicators/shared/skills/indicator-description/references/illustration-planning.md
    ✓ • 0ms

## Activity

    $ git status --short; rg --files --hidden notes readme -g AGENTS.md; cat notes/indicators/shared/skills/indicator-description/SKILL.md; cat readme/indicators/john-ehlers/ultimate-channel/description.md; ls -la notes/indicators/john-ehlers/ultimate-{bands,smoother}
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
    # Ultimate Channel: research prototype master reference
    
    This standalone, standard-library-only Python master processes one complete high-low-close bar at a time. It returns the UltimateSmoother center, independently smoothed true range, and both channel boundaries.
    
    ## 1. Source authority and scope
    
    The requested April 2024 folder defines the prerequisite **Ultimate Smoother**, not the two channel and band indicators. Their actual definitions are present locally in **May 2024**. Both months are used here, with the May EasyLanguage article and matching TradeStation listing determining the composite calculation and the April function determining smoother coefficients and startup.
    
    - [May TASC article](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/content.md), John F. Ehlers, *Ultimate Channels And Ultimate Bands — Getting The Lag Out Of Two Classic Indicators*, volume 42, issue 5, May 2024, pages 9–11.
    - [May Mesa paper](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/mesa/content.md), *Ultimate Channel and Ultimate Bands*, containing the same two indicator listings.
    - [May Traders' Tips](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/tips.md), including [TradeStation Channel](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/tradestation-ultimate-channel.els), [TradeStation Bands](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/tradestation-ultimate-bands.els), and [TradeStation smoother](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/tradestation-ultimate-smoother.els).
    - [April TASC article](../../tasc/2024-04-the-ultimate-smoother/content.md), *The Ultimate Smoother*, volume 42, issue 4, April 2024, pages 8–15; [April Mesa paper](../../tasc/2024-04-the-ultimate-smoother/mesa/content.md); and [April Traders' Tips](../../tasc/2024-04-the-ultimate-smoother/tips/tips.md).
    - May comparison implementations: [TradingView](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/tradingview-ultimate-channels-bands.pine), [NinjaTrader Channel](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/ninja-trader/UltimateChannel.cs), [NinjaTrader Bands](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/ninja-trader/UltimateBand.cs), [NinjaTrader smoother](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/ninja-trader/UltimateSmoother.cs), [RealTest](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/realtest-ultimate-channels-bands.rtest), [Zorro Channel](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/zorro-ultimate-channel.c), [Zorro Bands](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/zorro-ultimate-bands.c), and [Excel workbook](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/EhlersUltimateChannelsAndBands.xlsm). These illustrate platform choices; macros are not executed as a numeric oracle.
    
    The May article contains no additional z-transform derivation. Its complete mathematical definition is the smoother plus the two short indicator listings, expanded below into equations. All prerequisite April mathematical expressions are also included, including its EMA, SuperSmoother, highpass and bandpass comparisons. The comparisons provide context; they are not extra implemented outputs. No book chapter is supplied. The cited 2004 book and January 2014 article are bibliographic background; no unprovided chapter formula is attributed to them.
    
    This master carries forward the user's preference for **full-precision pi and square root of two**. Those substitutions change results slightly from the printed constants. Numerical parity means the article's recurrence and arithmetic order with those explicit substitutions and the defined standalone history policy. Running a chart with additional prior bars, truncated constants, or a different startup branch yields different early values.
    
    ## 2. Basic principles and physical analogies
    
    ### 2.1 Frequency, period, smoothing, and filter order
    
    A lowpass filter passes slowly changing components and attenuates faster fluctuations. With one observation per bar, frequency $f$ in cycles per bar, wavelength or period $P$ in bars, and angular frequency $\omega$ satisfy
    
    $$P=\frac{1}{f},\qquad \omega=2\pi f=\frac{2\pi}{P}.$$
    
    The Nyquist limit is $f=1/2$ cycles per bar, corresponding to a two-bar period. The article's **critical period** labels the division between passband and stopband; the division is gradual rather than an ideal brick wall. Longer wavelengths are the slow components. A coefficient-setting period is not a moving-average window or a number of observations that must be collected first.
    
    A first-order IIR uses one previous output. A second-order IIR uses two previous outputs, and its effect can persist indefinitely after a change even though it stores only two output histories. Higher filter order can sharpen transitions but introduces more state and often greater delay. The article points out that directly calculating high-order filters can also suffer numerical issues on trading platforms.
    
    ### 2.2 Inductors, capacitors, and stored energy
    
    Ehlers connects the filter design to his experience with physical inductors and capacitors. Their stored energies are
    
    $$E_C=\frac12CV^2,\qquad E_L=\frac12LI^2.$$
    
    These energy expressions are standard physical background, not extra price calculations. An analog filter responds while electric and magnetic fields build up and decay. A low-frequency design often needs larger reactive components, much as a large woofer handles slower sound cycles while a small tweeter handles faster ones. The analogy explains why conventional smoothing accumulates history and often delays a changing input.
    
    In the digital filter, past output values play the role of stored state. The two poles describe damped memory, with complex rotation and exponential decay. No physical energy, circuit simulation, or speaker model is calculated by this implementation.
    
    ### 2.3 Cancellation rather than slowing the whole input path
    
    The UltimateSmoother sends the input along an unchanged path and subtracts a highpass-filtered version of that input. At sufficiently low frequency, the highpass output approaches zero, so subtraction leaves the original low-frequency signal with little phase shift. At high frequency, the highpass output approaches the input, and subtraction cancels it.
    
    This is analogous to estimating the rapidly fluctuating part of a measurement and subtracting that estimate from the measurement itself. It uses current and past data only. It does not extrapolate from a future observation or make arbitrary future prices available.
    
    ```mermaid
    flowchart LR
        X[Current input and its history] --> A[Unchanged input path]
        X --> HP[Two-pole highpass]
        A --> SUB[Subtract highpass output]
        HP --> SUB
        SUB --> Y[UltimateSmoother lowpass output]
    ```
    
    The production recurrence below combines both paths algebraically, so it does not need to store or compute a separate highpass stream.
    
    ## 3. Original source equations and full-precision coefficients
    
    ### 3.1 Literal coefficients printed in the article and Mesa paper
    
    For critical period $P$, the supplied EasyLanguage listings use
    
    $$a_1=\exp\!\left(-\frac{1.414\times3.14159}{P}\right),$$
    
    $$b_1=2a_1\cos\!\left(\frac{1.414\times180}{P}\text{ degrees}\right),$$
    
    $$c_2=b_1,\qquad c_3=-a_1^2,\qquad c_1=\frac{1+c_2-c_3}{4}.$$
    
    EasyLanguage `Cosine` accepts degrees. Full pi appears implicitly in the degrees-to-radians conversion; substituting a truncated-pi radian angle is not an exact evaluation of that degree-based literal listing.
    
    ### 3.2 Coefficients used by this master
    
    The master carries forward the user's preference for full-precision mathematical constants. It computes one radian angle, then reuses it for exponential damping and cosine rotation:
    
    $$\boxed{\theta=\frac{\sqrt{2}\,\pi}{P},\qquad a_1=e^{-\theta},\qquad b_1=2a_1\cos\theta.}$$
    
    $$\boxed{c_2=b_1,\qquad c_3=-a_1^2,\qquad c_1=\frac{1+c_2-c_3}{4}.}$$
    
    Use `PI = math.pi` and `SQRT_TWO = math.sqrt(2.0)`, whose binary64 values are approximately 3.141592653589793 and 1.4142135623730951. A port should use the corresponding standard pi constant and square-root operation. Do not use the article's shorter decimal constants when comparing against this folder's expected outputs.
    
    These constants change the coefficient values while preserving the filter design, recurrence, parameter meaning, and startup. This master is a full-precision interpretation of the supplied algorithm, rather than a claim of bitwise equality to every platform's literal code. The reference verification independently evaluates the supplied expressions with these explicit substitutions.
    
    ### 3.3 Complete transfer functions copied from the articles
    
    Both the TASC and Mesa documents express subtraction of the highpass from the allpass path as
    
    $$\boxed{H_{\mathrm{US}}(z)=1-
    \frac{c_1(1-2z^{-1}+z^{-2})}
    {1-c_2z^{-1}-c_3z^{-2}}.}$$
    
    Putting both terms over a common denominator gives the supplied closed form
    
    $$\boxed{H_{\mathrm{US}}(z)=
    \frac{(1-c_1)+(2c_1-c_2)z^{-1}-(c_1+c_3)z^{-2}}
    {1-c_2z^{-1}-c_3z^{-2}}.}$$
    
    Here $z^{-1}$ denotes one bar of delay and $z^{-2}$ denotes two. Multiplying both sides by the denominator and translating delays into historical samples yields the article's full recursive calculation:
    
    $$\boxed{\begin{aligned}
    y_t={}&(1-c_1)x_t+(2c_1-c_2)x_{t-1}-(c_1+c_3)x_{t-2}\\
    &+c_2y_{t-1}+c_3y_{t-2}.
    \end{aligned}}$$
    
    $x_t$ is the current raw price and $y_t$ is the current filtered output. The middle terms read previous **raw inputs**, while the last two read previous **outputs**. The sign of $c_3$ is negative. The last term remains written as $+c_3y_{t-2}$ to match the article's April 2024 notation.
    
    The numerator is not an EMA coefficient. Replacing the formula with $\alpha x_t+(1-\alpha)y_{t-1}$, or substituting an EMA span rule, gives a different filter.
    
    ### 3.4 Source startup and the exact standalone sequence
    
    The source specifies `If CurrentBar < 4 Then US = Price` and applies the recurrence on `CurrentBar >= 4`. For a standalone stream with zero-based index $t$ and `CurrentBar=t+1`, this means
    
    $$\boxed{y_t=x_t\quad\text{for }t=0,1,2,}$$
    
    followed by the recurrence for $t\geq3$. Each pass-through sample also populates both raw-input and output histories. No synthetic prior price is used once recursion begins.
    
    The underlying smoother returns a valid center from the first observation. Its three pass-through outputs are initialization values, not missing outputs. A smoother period of 252 does not require 252 observations. Composite Channel and Bands priming is specified separately below; Bands needs a complete residual window even though its center is already valid.
    
    The chart platform's implicit earlier bars are not provided with the 252-close input array. This explicit startup makes the standalone reference reproducible. Applying the filter to a longer preceding history and then selecting the last 252 bars can give different initial transient values.
    
    ## 4. Derived response properties and the scope of "zero lag"
    
    ### 4.1 Stable damped poles
    
    The denominator factors as
    
    $$1-c_2z^{-1}-c_3z^{-2}
    =1-2a_1\cos\theta\,z^{-1}+a_1^2z^{-2}.$$
    
    Its poles are
    
    $$z_{1,2}=a_1e^{\pm j\theta}.$$
    
    For finite positive $P$ in exact arithmetic, $0<a_1<1$, so both poles are inside the unit circle. A transient envelope decays with powers of $a_1$. The derived e-folding scale is
    
    $$\tau_{\mathrm{bars}}=-\frac{1}{\ln a_1}=\frac{P}{\sqrt{2}\,\pi}.$$
    
    This is an exponential transient scale, not a warm-up rule or exact settling-time guarantee. Long periods place poles closer to the unit circle. The usual finite-precision interpretation of these equations assumes coefficient values remain numerically resolved; the fixture grid tests periods through 252.
    
    ### 4.2 Unity DC gain and cancellation at Nyquist
    
    The complementary highpass is
    
    $$H_{\mathrm{HP}}(z)=
    \frac{c_1(1-z^{-1})^2}{1-c_2z^{-1}-c_3z^{-2}}.$$
    
    Its double zero at $z=1$ gives $H_{\mathrm{HP}}(1)=0$, and hence
    
    $$H_{\mathrm{US}}(1)=1.$$
    
    A constant input is therefore preserved in steady state. With a constant sequence and the source's pass-through startup, the exact-arithmetic filtered value stays at that constant. Binary64 roundoff can create tiny residual differences.
    
    At Nyquist, $z=-1$. The selected $c_1$ satisfies
    
    $$H_{\mathrm{HP}}(-1)=\frac{4c_1}{1+c_2-c_3}=1,$$
    
    so
    
    $$H_{\mathrm{US}}(-1)=0.$$
    
    An alternating input at the sample-by-sample Nyquist frequency is attenuated after startup transients decay.
    
    ### 4.3 What low lag means mathematically
    
    The article says that the UltimateSmoother has "zero lag in the passband" and describes this conceptually. The precise low-frequency consequence of its transfer function is that the highpass starts at second order in frequency:
    
    $$H_{\mathrm{HP}}(e^{j\omega})=O(\omega^2),\qquad
    H_{\mathrm{US}}(e^{j\omega})=1+O(\omega^2),\quad\omega\to0.$$
    
    For phase $\phi(\omega)$, group delay is
    
    $$\tau_g(\omega)=-\frac{d\phi(\omega)}{d\omega}.$$
    
    The limiting group delay at zero frequency is zero. At other frequencies, including portions of the practical passband and transition band, phase and amplitude are not exactly those of the raw input. A causal smoother does not provide perfect undelayed knowledge of arbitrary price changes. The numerator cancellation explains low-frequency tracking; it is not a forecasting guarantee.
    
    In exact arithmetic a linear ramp is also preserved after the appropriately initialized history, since the second difference driving the complementary highpass vanishes:
    
    $$x_t-2x_{t-1}+x_{t-2}=0.$$
    
    This ramp identity is a useful verification oracle distinct from replaying the recurrence.
    
    ### 4.4 Overshoot and smoother tradeoffs
    
    The update is not a convex combination of the current price and a prior output. Coefficients can have signs that permit overshoot and damped ringing after a step or abrupt reversal. An output outside the latest input range is therefore possible and should not be clamped when reproducing the algorithm.
    
    The article notes that cancellation-based UltimateSmoother output is not quite as smooth as the SuperSmoother because the highpass amplitude and phase do not exactly match the input over the entire high-frequency band. Less delay, stronger attenuation, and less ringing are competing design goals. The mathematical lowpass label does not imply gain is at most one at every frequency.
    
    ## 5. Complete mathematics of related filters in the sources
    
    These equations preserve the supplied article's comparison material. They explain the design but are not additional outputs of `UltimateSmoother.update()`.
    
    ### 5.1 EMA comparison
    
    The article gives
    
    $$\mathrm{EMA}_t=\alpha x_t+(1-\alpha)\mathrm{EMA}_{t-1}.$$
    
    Its comparison code selects
    
    $$\alpha=\frac{3}{P}.$$
    
    This is the article's particular comparison setting, not the conventional span formula $2/(P+1)$ and not a coefficient used in UltimateSmoother. For periods shorter than 3, the comparison alpha would exceed one; that observation does not invalidate the separately defined UltimateSmoother period.
    
    ### 5.2 SuperSmoother
    
    The source computes the same $a_1,b_1,c_2,c_3$ values from its printed constants but uses a different first coefficient,
    
    $$k_1=1-c_2-c_3.$$
    
    The recurrence is
    
    $$\mathrm{SS}_t=k_1\frac{x_t+x_{t-1}}{2}
    +c_2\mathrm{SS}_{t-1}+c_3\mathrm{SS}_{t-2},$$
    
    for source `CurrentBar >= 4`, with $\mathrm{SS}_t=x_t$ on the first three standalone samples. Its transfer function, derived from that recurrence, is
    
    $$H_{\mathrm{SS}}(z)=
    \frac{k_1(1+z^{-1})/2}{1-c_2z^{-1}-c_3z^{-2}}.$$
    
    The article describes SuperSmoother as adapted from an analog maximally flat Butterworth lowpass design with reduced lag. It recommends this smoother over an EMA for its comparisons.
    
    To approximate a higher-order smoothing response, the article suggests applying a SuperSmoother to the output of another SuperSmoother. The cascade transfer function is $H_{\mathrm{SS}}(z)^2$, with a fourth-order denominator. This is a cascade of two two-pole sections, not necessarily the exact fourth-order Butterworth design.
    
    ### 5.3 Highpass and its initial conditions
    
    With $c_1=(1+c_2-c_3)/4$, the source highpass recurrence is
    
    $$h_t=c_1(x_t-2x_{t-1}+x_{t-2})+c_2h_{t-1}+c_3h_{t-2},$$
    
    for `CurrentBar >= 4`, and $h_t=0$ on the first three standalone samples. Subtracting it from the input produces the UltimateSmoother in exact arithmetic when startup histories are aligned. Evaluating the combined formula avoids separately storing that highpass.
    
    ### 5.4 Cascaded bandpass
    
    The source bandpass example uses
    
    $$h_t=\mathrm{HighPass}_{30}(x)_t,\qquad
    \mathrm{BP}_t=\mathrm{SuperSmoother}_{15}(h)_t.$$
    
    The intended passband covers wavelengths approximately between 15 and 30 bars. The variable name `LowerPeriod(30)` corresponds to the lower **frequency** edge, while `UpperPeriod(15)` corresponds to the upper frequency edge; period and frequency are reciprocal.
    
    The article favors a passband at least one octave wide, a ratio of two in frequency or period edges, over a very narrow second-order bandpass. It explains that narrow filters, especially around 25% bandwidth or less, can make output look sinusoidal while phase changes across their passband and transition bands can approach 180 degrees. That can change the apparent direction of a signal when the input spectrum changes. Cascading separate lowpass and highpass sections gives two poles for each edge.
    
    The example is exactly one octave. The conclusions also say that bandwidth should exceed an octave; this is a design recommendation in the source, not a parameter validation rule for UltimateSmoother.
    
    ## 6. Complete May indicator equations
    
    The article applies the same smoother operator, written here as $\mathcal U_P$, to construct two envelopes. A single filter instance owns its own history. The mathematical symbol describes a whole stream, not a second update on the current bar.
    
    ### 6.1 Ultimate Channel
    
    For closing price $C_t$, high $H_t$, low $L_t$, center period $P$, range period $R$, and multiplier $m_{\mathrm{TR}}$, the article's true high and low are
    
    $$\mathrm{TH}_t=\max(H_t,C_{t-1}),\qquad
    \mathrm{TL}_t=\min(L_t,C_{t-1}).$$
    
    $$\mathrm{TR}_t=\mathrm{TH}_t-\mathrm{TL}_t
    =\max(H_t,C_{t-1})-\min(L_t,C_{t-1}).$$
    
    When $L_t\leq H_t$, this is equivalently
    
    $$\mathrm{TR}_t=\max(H_t-L_t,\lvert H_t-C_{t-1}\rvert,\lvert L_t-C_{t-1}\rvert).$$
    
    The first form preserves the article's actual subtraction order and is used in the code. It includes a gap from the preceding close even if that close lies outside the current high-low interval. For example, previous close 100 with current high 112 and low 110 gives true range 12, not intrabar range 2.
    
    The two independent smoothed streams are
    
    $$M_t=\mathcal U_P(C)_t,\qquad
    S_t=\mathcal U_R(\mathrm{TR})_t.$$
    
    The article's complete boundary formulas are
    
    $$\boxed{U_t=M_t+m_{\mathrm{TR}}S_t,\qquad
    D_t=M_t-m_{\mathrm{TR}}S_t.}$$
    
    $S_t$ is **smooth true range (STR)**, not Wilder ATR, an SMA of range, or an EMA of range. `Length` selects $P$, `STRLength` selects $R$, and `NumSTRs` selects $m_{\mathrm{TR}}$. Defaults are 20, 20, and 1. The unused article variable `ROC` has no role in either formula and is omitted from the master state.
    
    ### 6.2 Ultimate Bands
    
    Let $N$ be the integer `Length`, $m_{\mathrm{SD}}$ the `NumSDs` multiplier, and $M_t=\mathcal U_N(C)_t$. Each residual is paired with its own contemporaneous smoother value:
    
    $$e_t=C_t-M_t,\qquad q_t=e_t e_t.$$
    
    The inclusive loop `For count = 0 to Length - 1` gives **exactly $N$ terms**, starting at the newest bar:
    
    $$\boxed{Q_t=\sum_{k=0}^{N-1}(C_{t-k}-M_{t-k})
    (C_{t-k}-M_{t-k})=\sum_{k=0}^{N-1}q_{t-k}.}$$
    
    The complete source assignment is conditional, because `SD` is a persistent variable initialized to zero:
    
    $$\boxed{\sigma_t=
    \begin{cases}
    \sqrt{Q_t/N},&Q_t\ne0,\\
    \sigma_{t-1},&Q_t=0.
    \end{cases}}$$
    
    For the first calculated full window, the prior persistent value is initialized as zero if no earlier full window was computed. The formula retains the previous SD when an entire later residual window becomes zero. This detail comes directly from `If Sum <> 0 Then SD = SquareRoot(Sum / Length)`; a port must not silently replace that branch with unconditional assignment.
    
    Finally,
    
    $$\boxed{U_t=M_t+m_{\mathrm{SD}}\sigma_t,\qquad
    D_t=M_t-m_{\mathrm{SD}}\sigma_t.}$$
    
    Defaults are $N=20$ and $m_{\mathrm{SD}}=1$. The price center uses UltimateSmoother, but the residual-square sum uses the finite rectangular window shown above. The prose statement that both averages are replaced by UltimateSmoothers should be read in conjunction with this executable listing: **there is no second UltimateSmoother of residual squares in the Bands code**.
    
    ### 6.3 RMS, standard deviation, and probability interpretation
    
    Ehlers calls $\sigma$ a standard deviation, but his formula is the **root mean square of historical residuals about zero**. For residual mean $\bar e_t=N^{-1}\sum_{k=0}^{N-1}e_{t-k}$, the population variance identity is
    
    $$\frac1N\sum_{k=0}^{N-1}e_{t-k}^2
    =\frac1N\sum_{k=0}^{N-1}(e_{t-k}-\bar e_t)^2+\bar e_t^2.$$
    
    Thus centered standard deviation differs whenever the residual mean is nonzero. The source does not subtract that mean and uses denominator $N$, not $N-1$. It also does not use $C_{t-k}-M_t$, which would compare all past prices to today's center. The paired historical residuals are part of its definition.
    
    The width is not a confidence interval or a guaranteed Gaussian coverage level. The changing filter center and serial dependence of prices make that interpretation unwarranted without an additional statistical model. Both indicators operate in price units. Channel width describes gap-aware trading range; Bands width describes the magnitude of recent tracking errors.
    
    ## 7. Ultimate Channel configuration and streaming contract
    
    | Parameter | Source name / shortcut | Default | Accepted values | Meaning |
    |---|---|---:|---|---|
    | `length` | `Length` / `L` | 20.0 | Finite real number at least 1 | Critical period of close smoother, in bars. |
    | `str_length` | `STRLength` / `S` | 20.0 | Finite real number at least 1 | Independent critical period of true-range smoother. |
    | `num_strs` | `NumSTRs` / `M` | 1.0 | Finite real number at least 0 | Multiplier of the smoothed true range. |
    
    These are coefficient periods, not counts of a rolling price window. Fractional periods such as 10.5 are supported. Period 1 is an algebraic boundary case below the two-bar Nyquist wavelength, not a suggested market-analysis choice. The source defaults are retained. Nonnegative multipliers support zero and fractional widths; no clipping or upper cap is imposed. Configure once when constructing the instance; create a new instance to change configuration.
    
    ```python
    indicator = UltimateChannel(length=20, str_length=20, num_strs=1)
    result = indicator.update(close=91.5, high=93.25, low=90.75)
    # ChannelResult(center=91.5, smoothed_true_range=2.5, upper=94.0, lower=89.0)
    ```
    
    `update(close, high, low)` returns a named tuple with fields `center`, `smoothed_true_range`, `upper`, and `lower`. The bar must contain finite binary64-compatible values and satisfy `low <= close <= high`; zero and negative price levels are valid. Invalid bar values are rejected before either smoother changes state. The previous close is tracked internally. `reset()` resets both filters and removes that previous close.
    
    ### 7.1 Standalone first bar and priming
    
    The article reads `Close[1]`, a value available from earlier chart history but not provided before the first fixture bar. This master uses
    
    $$\mathrm{TR}_0=H_0-L_0$$
    
    on that first bar. It creates no fictitious preceding close. For $t\geq1$, the exact source max/min formula is used. Both smoothers use the April pass-through outputs at $t=0,1,2$ and recurse from $t=3$. Consequently, **all four Channel fields are valid immediately**, `warmup_bars=0`, and `is_primed` becomes true after the first update. No reference array has a NaN prefix.
    
    The first three outputs are initialization values. A full-record period of 252 still returns immediately. A chart initialized with prior closes and filter states will not share these early fixture transients; standalone first-bar policy is explicit so other ports can reproduce the reference.
    
    ### 7.2 Physical interpretation and possible boundary reversal
    
    The Channel uses two cancellation filters: one removes fast fluctuations from closing prices, and the other removes fast fluctuations from measured trading range. Like two separate physical damped systems, each has its own memory and pole damping. Different periods let the center and width respond on different time scales. The underlying circuit and woofer/tweeter analogies are described in Section 2.
    
    A cancellation IIR is not a convex average. After a sudden range contraction, $S_t$ can overshoot below zero even though every raw true range is nonnegative. The article does not apply `max(STR,0)` or reorder the boundaries. This master preserves the formulas; in that situation the field called `upper` can be less than the field called `lower`. Clamping or sorting would produce a different indicator and different fixtures. When $S_t\geq0$, the two bounds are symmetric about the center with half-width $m_{\mathrm{TR}}S_t$.
    
    ```mermaid
    flowchart TD
        A[Observe one complete close-high-low bar] --> B{Finite and low <= close <= high?}
        B -- No --> E[Reject bar before updating either filter]
        B -- Yes --> C{Previous close exists?}
        C -- No --> D[True range equals high minus low]
        C -- Yes --> F[True high is max of high and previous close\nTrue low is min of low and previous close]
        F --> G[True range equals true high minus true low]
        D --> R[Update range UltimateSmoother once]
        G --> R
        R --> M[Update close UltimateSmoother once]
        M --> W[Displacement equals NumSTRs times smoothed true range]
        W --> U[Upper equals center plus displacement\nLower equals center minus displacement]
        U --> H[Store current close for the next bar]
        H --> O[Return center, STR, upper, lower]
    ```
    
    Persistent state is two four-scalar smoother histories, their counts and coefficients, and one preceding close. Time and persistent memory are both $O(1)$ per update. The two textual EasyLanguage close-smoother calls yield identical independent series; this master computes the shared center once. Calling the same streaming center twice would incorrectly advance two bars.
    
    ## 8. Source differences that affect conversion
    
    | Supplied implementation | Important behavior | Master policy |
    |---|---|---|
    | May TASC, Mesa and TradeStation | Channel uses max/min true range. Bands sums all $N$ paired squared residuals and retains SD on a zero sum. | Composite numeric authority. Explicit standalone first-bar and full-window rules resolve unavailable platform prehistory. |
    | April / May EasyLanguage smoother | Printed 1.414 and 3.14159; degree cosine; recurse from one-based CurrentBar 4. | Full-precision sqrt(2) and pi; radians; first three samples pass through. |
    | May TradingView smoother | Uses 1.414 and full pi; starts recursion at zero-based bar_index 4. | Does not use its extra fourth pass-through bar or approximate square root. |
    | May TradingView Bands | `ta.stdev(src-mid,length)` centers the residuals around their window mean. | Uses article RMS about zero; these quantities are different when mean residual is nonzero. |
    | May TradingView Channel | Uses `ta.tr`, with platform handling of missing first previous-close history. | First range is high-low; subsequent bars use the preceding observed close. |
    | May NinjaTrader Bands | Loop uses `count < Length - 1`, omitting one term, yet divides by Length. Also gates plotting at BarsRequiredToPlot. | Includes all $N$ terms as in the article; priming depends on residual availability, not a fixed plotting threshold. |
    | May RealTest Bands | Uses `StdDev(ult_sm_close, Len)`, dispersion of smoothed closes. | Uses paired price-minus-smoother residual squares instead. |
    | May Zorro Bands | Uses `sqrt(SumSq(Diffs,Length)/Length)` and platform series seeding. | Same nonzero-sum RMS intention; preserves article's conditional zero-sum assignment and explicit standalone initialization. |
    | Wealth-Lab, NeuroShell, Optuma, Excel | Supply trading examples, platform-specific indicator calls, or workbook plots. | Usage context; no assumption that defaults or implicit history match these fixtures. |
    
    The May article suggests following the direction of the UltimateSmoother and exiting when price crosses outside the envelope in the opposite direction. This is a suggested trend-following stop application, not a backtested strategy or an extra output implemented here. Neither envelope supplies an entry/exit boolean, Gaussian confidence guarantee, or future price data.
    
    ## 9. Confirmed reference cases
    
    The user confirmed all **16 cases** before generation. This is below the limit of 64 parameter combinations. Each case starts a fresh instance and consumes 252 chronological closes together with their 252 supplied highs and lows.
    
    | Array stem | Length | STRLength | NumSTRs | What it tests |
    |---|---:|---:|---:|---|
    | `EXPECTED_L20_S20_M1` | 20 | 20 | 1 | Article default: twenty-bar center and true-range smoothing with unit width. |
    | `EXPECTED_L1_S1_M1` | 1 | 1 | 1 | Minimum periods: independent smoother startup and gap-aware true range. |
    | `EXPECTED_L2_S2_M1` | 2 | 2 | 1 | Two-bar periods: very short center and range filters. |
    | `EXPECTED_L3_S3_M1` | 3 | 3 | 1 | Three-bar periods: transition from pass-through startup to recursion. |
    | `EXPECTED_L5_S5_M1` | 5 | 5 | 1 | Short equal periods: fast channel response. |
    | `EXPECTED_L10_5_S10_5_M1` | 10.5 | 10.5 | 1 | Fractional equal periods: coefficients must not truncate the periods. |
    | `EXPECTED_L40_S40_M1` | 40 | 40 | 1 | Long equal periods: slower pole damping and possible range overshoot. |
    | `EXPECTED_L252_S252_M1` | 252 | 252 | 1 | Full-record periods: outputs remain valid without a rolling-window warmup. |
    | `EXPECTED_L20_S5_M1` | 20 | 5 | 1 | Independent periods: moderate center with fast true-range smoothing. |
    | `EXPECTED_L5_S20_M1` | 5 | 20 | 1 | Independent periods: fast center with moderate true-range smoothing. |
    | `EXPECTED_L20_S60_M1` | 20 | 60 | 1 | Independent periods: moderate center with long range memory. |
    | `EXPECTED_L60_S20_M1` | 60 | 20 | 1 | Independent periods: long center memory with moderate range smoothing. |
    | `EXPECTED_L20_S10_5_M1` | 20 | 10.5 | 1 | Fractional range period independent of the integer center period. |
    | `EXPECTED_L20_S20_M0` | 20 | 20 | 0 | Zero multiplier: upper and lower collapse onto the center. |
    | `EXPECTED_L20_S20_M0_5` | 20 | 20 | 0.5 | Fractional multiplier: half-width without altering either smoother. |
    | `EXPECTED_L20_S20_M2` | 20 | 20 | 2 | Double multiplier: doubled channel displacement without changing filter state. |
    
    Every stem has four scalar arrays: `CENTER`, `STR`, `UPPER`, `LOWER`. The suffix distinguishes the result field without introducing another parameter combination. For example, `EXPECTED_L20_S20_M1_UPPER` is the upper boundary for the default case. Decimal points in parameter tokens become underscores.
    
    There are **64 arrays of 252 values per language**. All reference values are finite; the first three centers and STR values pass through the observed close and true range.
    
    Before every array, the first comment is the exact table text from "What it tests". The next comment contains all parameter names and values. All five files carry identical comments and serialized numeric data.
    
    | Language | Example declaration | NaN spelling |
    |---|---|---|
    | Python | `EXPECTED_L20_S20_M1_UPPER = [...]` | `math.nan` |
    | Go | `var expectedL20_S20_M1_UPPER = []float64{...}` | `math.NaN()` |
    | TypeScript | `export const expectedL20_S20_M1_UPPER: number[] = [...];` | `NaN` |
    | Rust | `pub fn expected_l20_s20_m1_upper() -> Vec<f64>` | `f64::NAN` |
    | Zig | `pub fn expectedL20_S20_M1_UPPER() [252]f64` | `nan` |
    
    The Go package is `ultimatechannel`. Its required math import is retained with a blank reference to `math.NaN` even if no fixture needs NaNs. Zig keeps `const math = @import("std").math;` and `const nan = math.nan(f64);` at the top. Rust retains the copied input functions inside their original `#[cfg(test)] pub mod testdata` and appends expected functions at file scope. Existing input declarations and all OHLC values are preserved.
    
    ## 10. Reproduction, precision and verification
    
    From this folder:
    
    ```bash
    python3 ultimate-channel.py
    python3 ultimate-channel.py --generate-reference-data
    python3 -m unittest discover -p 'test_ultimate_channel.py' -v
    ```
    
    The `__main__` embeds the exact 252 shared INPUT_CLOSE values and corresponding INPUT_HIGH and INPUT_LOW arrays.
    
    The no-flag example constructs a default instance, streams all observations, and prints sample named results and the approved parameter cases. The generation flag regenerates the five expected-data sections. There is no runtime dependency on a sibling indicator folder; both the underlying smoother and fixture helpers are included in the master file. Conversion agents should port the classes and result types, not the Python AST parsing and file-generation tooling.
    
    Compute in IEEE-754 binary64 using full-precision standard pi and `sqrt(2.0)`. Preserve the source expression order and signs, including negative $c_3$. Do not feed rounded display values back into recursion. Floats are serialized with `.15g`, giving **15 significant digits** rather than 15 digits after the decimal point. A fixture comparison tolerance of `rel_tol=5e-13, abs_tol=5e-13` accommodates serialization and ordinary last-bit math-library differences at these price scales. Compare NaNs by classification, never by equality.
    
    The generator verifies each embedded input array against the copied Python fixture. It computes Python outputs, writes the Python arrays, reloads the actual written values, and checks all expected names, lengths, NaN locations and serialization precision. Only then does it translate those written values into Go, TypeScript, Rust and Zig. Re-running replaces marked generated sections rather than duplicating arrays; all copied input data is retained. The generated array names include a field suffix because a multiple-output indicator cannot be verified with a single boundary array.
    
    The tests independently evaluate expressions extracted from the source articles with the explicit full-precision coefficient substitutions. They also verify analytic and synthetic boundary cases, causal prefixes, reset, invalid input handling, correct NaN warmup, input integrity, every expected value, and the comments and numeric literals in all translated files. A missing array is a failure. Arithmetic on extraordinarily large finite magnitudes can overflow binary64; use price-scale data as in these fixtures. No infinite output is permitted by the fixture generator.
    
    Verification completed on 2026-10-16: all **12 Python tests** passed, including independent source-expression comparisons for all 16 confirmed cases and every translated fixture value and comment. Native Go, Rust and Zig validators passed; TypeScript execution through Node verified all 64 arrays against the written Python values. All five fixture files regenerated byte-for-byte identically, with 252 values in every expected array.
    
    ## 11. References and BibTeX
    
    1. Ehlers, John F. (2024). *Ultimate Channels And Ultimate Bands*. Technical Analysis of Stocks & Commodities, 42(5), 9–11, May. [Article](https://technical.traders.com/archive/article.asp?file=\V42\C05\791EHLE.pdf).
    2. Ehlers, John F. (2024). *Ultimate Channel and Ultimate Bands*. Mesa Software. [Paper](https://www.mesasoftware.com/papers/UltimateChannel.pdf). Year follows the supplied transcription.
    3. Ehlers, John F. (2024). *The Ultimate Smoother*. Technical Analysis of Stocks & Commodities, 42(4), 8–15, April. [Article](https://technical.traders.com/archive/article.asp?file=\V42\C04\778EHLE.pdf).
    4. Ehlers, John F. (2024). *The Ultimate Smoother*. Mesa Software. [Paper](https://www.mesasoftware.com/papers/UltimateSmoother.pdf). Year follows the supplied transcription.
    5. Technical Analysis, Inc. (2024). *Traders' Tips — May 2024: Ultimate Channels And Ultimate Bands*. [Tips](https://www.traders.com/Documentation/FEEDbk_docs/2024/05/TradersTips.html). Covers the platform sources linked in Section 1.
    6. Technical Analysis, Inc. (2024). *Traders' Tips — April 2024: The Ultimate Smoother*. [Tips](https://www.traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html).
    7. Ehlers, John F. (2014). *Predictive And Successful Indicators*. Technical Analysis of Stocks & Commodities, volume 32, January. Cited by the supplied articles for the earlier smoothing work.
    8. Ehlers, John F. (2004). *Cybernetic Analysis for Stocks and Futures*. John Wiley & Sons. Background book cited by the source articles; no chapter was supplied.
    9. McAllister, Ron (2024). *EhlersUltimateChannelsAndBands.xlsm*. Workbook accompanying the May Excel Traders' Tip. [Workbook](https://www.traders.com/Documentation/FEEDbk_docs/2024/05/images/code/EhlersUltimateChannelsAndBands.xlsm).
    
    ```bibtex
    @article{ehlers2024ultimateChannelsBands,
      author = {Ehlers, John F.}, title = {Ultimate Channels And Ultimate Bands},
      journal = {Technical Analysis of Stocks \& Commodities},
      year = {2024}, volume = {42}, number = {5}, pages = {9--11}, month = may,
      url = {https://technical.traders.com/archive/article.asp?file=\V42\C05\791EHLE.pdf}
    }
    @misc{ehlers2024mesaUltimateChannelBands,
      author = {Ehlers, John F.}, title = {Ultimate Channel and Ultimate Bands},
      year = {2024}, howpublished = {Mesa Software},
      url = {https://www.mesasoftware.com/papers/UltimateChannel.pdf},
      note = {Year follows supplied transcription}
    }
    @article{ehlers2024ultimateSmoother,
      author = {Ehlers, John F.}, title = {The Ultimate Smoother},
      journal = {Technical Analysis of Stocks \& Commodities},
      year = {2024}, volume = {42}, number = {4}, pages = {8--15}, month = apr,
      url = {https://technical.traders.com/archive/article.asp?file=\V42\C04\778EHLE.pdf}
    }
    @misc{ehlers2024mesaUltimateSmoother,
      author = {Ehlers, John F.}, title = {The Ultimate Smoother},
      year = {2024}, howpublished = {Mesa Software},
      url = {https://www.mesasoftware.com/papers/UltimateSmoother.pdf},
      note = {Year follows supplied transcription}
    }
    @misc{tradersTips2024may,
      author = {{Technical Analysis, Inc.}},
      title = {Traders' Tips --- May 2024: Ultimate Channels And Ultimate Bands},
      year = {2024}, month = may,
      url = {https://www.traders.com/Documentation/FEEDbk_docs/2024/05/TradersTips.html}
    }
    @misc{tradersTips2024apr,
      author = {{Technical Analysis, Inc.}},
      title = {Traders' Tips --- April 2024: The Ultimate Smoother},
      year = {2024}, month = apr,
      url = {https://www.traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html}
    }
    @article{ehlers2014predictiveIndicators,
      author = {Ehlers, John F.}, title = {Predictive And Successful Indicators},
      journal = {Technical Analysis of Stocks \& Commodities},
      year = {2014}, volume = {32}, month = jan
    }
    @book{ehlers2004cyberneticAnalysis,
      author = {Ehlers, John F.}, title = {Cybernetic Analysis for Stocks and Futures},
      publisher = {John Wiley \& Sons}, year = {2004}
    }
    @misc{mcallister2024ultimateChannelsBandsExcel,
      author = {McAllister, Ron}, title = {EhlersUltimateChannelsAndBands.xlsm},
      year = {2024}, month = may,
      howpublished = {Workbook accompanying the Excel Traders' Tip},
      url = {https://www.traders.com/Documentation/FEEDbk_docs/2024/05/images/code/EhlersUltimateChannelsAndBands.xlsm}
    }
    ```
    notes/indicators/john-ehlers/ultimate-bands:
    total 44
    drwxr-xr-x  3 dev dev  4096 Dec 31 14:50 .
    drwxr-xr-x 15 dev dev  4096 Dec 31 14:38 ..
    drwxr-xr-x  2 dev dev  4096 Dec 31 14:45 assets
    -rw-r--r--  1 dev dev 24770 Dec 31 14:50 readme.md
    -rw-r--r--  1 dev dev  1991 Dec 31 14:50 references.bib
    
    notes/indicators/john-ehlers/ultimate-smoother:
    total 40
    drwxr-xr-x  3 dev dev  4096 Dec 31 14:13 .
    drwxr-xr-x 15 dev dev  4096 Dec 31 14:38 ..
    drwxr-xr-x  2 dev dev  4096 Dec 31 14:09 assets
    -rw-r--r--  1 dev dev 23613 Dec 31 14:17 readme.md
    -rw-r--r--  1 dev dev  1956 Dec 31 14:17 references.bib
    ✓ • 0ms

## Activity

    $ cd notes/indicators/shared/skills/indicator-description && cat templates/description-plan.md references/{research,bibliography,description-structure,writing-style,mathematics,illustration-planning}.md examples/moving-average-plan.md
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
    # Example outline: Simple moving average (SMA)
    
    **Destination:** `notes/indicators/common/simple-moving-average/` · `simpleMovingAverage`. This is a proposed investigation, not a report of measured results.
    
    **Definition and history.** An equally weighted trailing mean of $N$ observations estimates recent level in the input's units. Separate the history of averaging from evidence of its use as a trading rule. Verify original editions and early technical-analysis publications. Do not assign a single inventor on the strength of a later textbook.
    
    **Use and intuition.** Which recent prices determine whether the average rises? Compare a trend with a reversal and look for a rising average during a falling price interval. Draw two overlapping windows, labeling the entering and departing samples. A balance of equal masses explains the mean; it cannot recover the order of prices within the window. A trailing window is not a centered estimate available in real time.
    
    **Parameters and mathematics.** Check the integer length restriction, component defaults, priming and missing samples. Treat 10, 20 and 40 as experimental lengths. Derive the recurrence by subtraction and the delay on a ramp by summing index ages. Derive the finite geometric sum for the frequency response in Appendix A; retain zeros and passband delay in the body.
    
    | Figure | Settings and comparison | Prediction and check |
    |---|---|---|
    | `s01` | [Market settings](../templates/study.json), ANT one-minute trade series, shared selection and warmup. Overlay all lengths on price. | Compare the change in the 20-sample mean at a selected timestamp with the incoming minus departing price divided by 20. Do not assume a counterexample occurs in this window. |
    | `s02` | [Step settings](../templates/step-response.json), [standard step](../recipes/step-up.json), same lengths and colors. | First changes should be 1, 0.5 and 0.25. Expect no overshoot and completion at offsets 9, 19 and 39. Verify the plateau and counts. |
    | `fr01` | [Response settings](../templates/frequency-response.json), 1024 samples, amplitude dB and wrapped phase versus period. | Expect first nulls at periods 10, 20 and 40, not necessarily sampled exactly. Compare an actual FFT bin with the finite sum relative to bin 1; check passband delays of 4.5, 9.5 and 19.5 samples. |
    
    **Limitations and approval.** Explain why a longer averaging interval rejects some oscillations yet reacts more slowly to a new level. Verify sources and permitted covers. Confirm the three studies and optional window diagram before generation.
    ✓ • 0ms

## Activity

    $ cd notes/indicators/shared/skills/indicator-description && tail -n +29 references/research.md && cat references/bibliography.md references/description-structure.md
    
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

    $ cd notes/indicators/shared/skills/indicator-description; tail -n +18 references/bibliography.md; cat references/writing-style.md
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
    ✓ • 0ms

## Activity

    $ cd notes/indicators/shared/skills/indicator-description; cat references/{mathematics,illustration-planning}.md; sed -n '16,18p' references/bibliography.md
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
    4. For public implementations identify the creator or handle, original posting date, platform, version, source file, stable URL and modification or fork status. Cite a post rather than the forum home, a script rather than a search page, and a commit or tagged release rather than a moving branch. MQL5, TradingView Pine scripts and forum discussions are useful evidence of practice, not automatic evidence of historical priority or correctness.
    5. Open each link and inspect its destination. A redirect, login screen, soft 404 or unrelated PDF is not verification. Distinguish metadata checked from full text read. Record actual access dates in `urldate` for online records; do not fabricate dates. A paywalled abstract may verify a title, not an unseen derivation. If offline, use verifiable local evidence, flag unresolved items and remove claims that depend on them.
    6. Deduplicate by DOI, then by work, edition, year and author. Keep materially different versions separate. Match every in-text citation to a reference and BibTeX key, and every listed entry to a real use. Avoid padding with unused sources. Cite technical claims where made. Cite brief direct quotations with a page or section/paragraph locator; otherwise paraphrase and identify the source.
    ✓ • 0ms

## Activity

    $ src=readme/indicators/john-ehlers/ultimate-channel/description.md; rg -n '^#' "$src"; head -75 "$src"; ls -l "$(dirname "$src")"; rg --files ts go py rs zig | rg 'ultimate.?channel' | head -65
    1:# Ultimate Channel: research prototype master reference
    5:## 1. Source authority and scope
    19:## 2. Basic principles and physical analogies
    21:### 2.1 Frequency, period, smoothing, and filter order
    31:### 2.2 Inductors, capacitors, and stored energy
    41:### 2.3 Cancellation rather than slowing the whole input path
    58:## 3. Original source equations and full-precision coefficients
    60:### 3.1 Literal coefficients printed in the article and Mesa paper
    72:### 3.2 Coefficients used by this master
    84:### 3.3 Complete transfer functions copied from the articles
    109:### 3.4 Source startup and the exact standalone sequence
    121:## 4. Derived response properties and the scope of "zero lag"
    123:### 4.1 Stable damped poles
    140:### 4.2 Unity DC gain and cancellation at Nyquist
    163:### 4.3 What low lag means mathematically
    182:### 4.4 Overshoot and smoother tradeoffs
    188:## 5. Complete mathematics of related filters in the sources
    192:### 5.1 EMA comparison
    204:### 5.2 SuperSmoother
    224:### 5.3 Highpass and its initial conditions
    232:### 5.4 Cascaded bandpass
    245:## 6. Complete May indicator equations
    249:### 6.1 Ultimate Channel
    277:### 6.2 Ultimate Bands
    305:### 6.3 RMS, standard deviation, and probability interpretation
    316:## 7. Ultimate Channel configuration and streaming contract
    329:# ChannelResult(center=91.5, smoothed_true_range=2.5, upper=94.0, lower=89.0)
    334:### 7.1 Standalone first bar and priming
    344:### 7.2 Physical interpretation and possible boundary reversal
    369:## 8. Source differences that affect conversion
    385:## 9. Confirmed reference cases
    424:## 10. Reproduction, precision and verification
    446:## 11. References and BibTeX
    # Ultimate Channel: research prototype master reference
    
    This standalone, standard-library-only Python master processes one complete high-low-close bar at a time. It returns the UltimateSmoother center, independently smoothed true range, and both channel boundaries.
    
    ## 1. Source authority and scope
    
    The requested April 2024 folder defines the prerequisite **Ultimate Smoother**, not the two channel and band indicators. Their actual definitions are present locally in **May 2024**. Both months are used here, with the May EasyLanguage article and matching TradeStation listing determining the composite calculation and the April function determining smoother coefficients and startup.
    
    - [May TASC article](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/content.md), John F. Ehlers, *Ultimate Channels And Ultimate Bands — Getting The Lag Out Of Two Classic Indicators*, volume 42, issue 5, May 2024, pages 9–11.
    - [May Mesa paper](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/mesa/content.md), *Ultimate Channel and Ultimate Bands*, containing the same two indicator listings.
    - [May Traders' Tips](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/tips.md), including [TradeStation Channel](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/tradestation-ultimate-channel.els), [TradeStation Bands](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/tradestation-ultimate-bands.els), and [TradeStation smoother](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/tradestation-ultimate-smoother.els).
    - [April TASC article](../../tasc/2024-04-the-ultimate-smoother/content.md), *The Ultimate Smoother*, volume 42, issue 4, April 2024, pages 8–15; [April Mesa paper](../../tasc/2024-04-the-ultimate-smoother/mesa/content.md); and [April Traders' Tips](../../tasc/2024-04-the-ultimate-smoother/tips/tips.md).
    - May comparison implementations: [TradingView](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/tradingview-ultimate-channels-bands.pine), [NinjaTrader Channel](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/ninja-trader/UltimateChannel.cs), [NinjaTrader Bands](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/ninja-trader/UltimateBand.cs), [NinjaTrader smoother](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/ninja-trader/UltimateSmoother.cs), [RealTest](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/realtest-ultimate-channels-bands.rtest), [Zorro Channel](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/zorro-ultimate-channel.c), [Zorro Bands](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/zorro-ultimate-bands.c), and [Excel workbook](../../tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/EhlersUltimateChannelsAndBands.xlsm). These illustrate platform choices; macros are not executed as a numeric oracle.
    
    The May article contains no additional z-transform derivation. Its complete mathematical definition is the smoother plus the two short indicator listings, expanded below into equations. All prerequisite April mathematical expressions are also included, including its EMA, SuperSmoother, highpass and bandpass comparisons. The comparisons provide context; they are not extra implemented outputs. No book chapter is supplied. The cited 2004 book and January 2014 article are bibliographic background; no unprovided chapter formula is attributed to them.
    
    This master carries forward the user's preference for **full-precision pi and square root of two**. Those substitutions change results slightly from the printed constants. Numerical parity means the article's recurrence and arithmetic order with those explicit substitutions and the defined standalone history policy. Running a chart with additional prior bars, truncated constants, or a different startup branch yields different early values.
    
    ## 2. Basic principles and physical analogies
    
    ### 2.1 Frequency, period, smoothing, and filter order
    
    A lowpass filter passes slowly changing components and attenuates faster fluctuations. With one observation per bar, frequency $f$ in cycles per bar, wavelength or period $P$ in bars, and angular frequency $\omega$ satisfy
    
    $$P=\frac{1}{f},\qquad \omega=2\pi f=\frac{2\pi}{P}.$$
    
    The Nyquist limit is $f=1/2$ cycles per bar, corresponding to a two-bar period. The article's **critical period** labels the division between passband and stopband; the division is gradual rather than an ideal brick wall. Longer wavelengths are the slow components. A coefficient-setting period is not a moving-average window or a number of observations that must be collected first.
    
    A first-order IIR uses one previous output. A second-order IIR uses two previous outputs, and its effect can persist indefinitely after a change even though it stores only two output histories. Higher filter order can sharpen transitions but introduces more state and often greater delay. The article points out that directly calculating high-order filters can also suffer numerical issues on trading platforms.
    
    ### 2.2 Inductors, capacitors, and stored energy
    
    Ehlers connects the filter design to his experience with physical inductors and capacitors. Their stored energies are
    
    $$E_C=\frac12CV^2,\qquad E_L=\frac12LI^2.$$
    
    These energy expressions are standard physical background, not extra price calculations. An analog filter responds while electric and magnetic fields build up and decay. A low-frequency design often needs larger reactive components, much as a large woofer handles slower sound cycles while a small tweeter handles faster ones. The analogy explains why conventional smoothing accumulates history and often delays a changing input.
    
    In the digital filter, past output values play the role of stored state. The two poles describe damped memory, with complex rotation and exponential decay. No physical energy, circuit simulation, or speaker model is calculated by this implementation.
    
    ### 2.3 Cancellation rather than slowing the whole input path
    
    The UltimateSmoother sends the input along an unchanged path and subtracts a highpass-filtered version of that input. At sufficiently low frequency, the highpass output approaches zero, so subtraction leaves the original low-frequency signal with little phase shift. At high frequency, the highpass output approaches the input, and subtraction cancels it.
    
    This is analogous to estimating the rapidly fluctuating part of a measurement and subtracting that estimate from the measurement itself. It uses current and past data only. It does not extrapolate from a future observation or make arbitrary future prices available.
    
    ```mermaid
    flowchart LR
        X[Current input and its history] --> A[Unchanged input path]
        X --> HP[Two-pole highpass]
        A --> SUB[Subtract highpass output]
        HP --> SUB
        SUB --> Y[UltimateSmoother lowpass output]
    ```
    
    The production recurrence below combines both paths algebraically, so it does not need to store or compute a separate highpass stream.
    
    ## 3. Original source equations and full-precision coefficients
    
    ### 3.1 Literal coefficients printed in the article and Mesa paper
    
    For critical period $P$, the supplied EasyLanguage listings use
    
    $$a_1=\exp\!\left(-\frac{1.414\times3.14159}{P}\right),$$
    
    $$b_1=2a_1\cos\!\left(\frac{1.414\times180}{P}\text{ degrees}\right),$$
    
    $$c_2=b_1,\qquad c_3=-a_1^2,\qquad c_1=\frac{1+c_2-c_3}{4}.$$
    
    EasyLanguage `Cosine` accepts degrees. Full pi appears implicitly in the degrees-to-radians conversion; substituting a truncated-pi radian angle is not an exact evaluation of that degree-based literal listing.
    
    ### 3.2 Coefficients used by this master
    
    The master carries forward the user's preference for full-precision mathematical constants. It computes one radian angle, then reuses it for exponential damping and cosine rotation:
    
    total 40
    -rw-r--r-- 1 dev dev 39762 Oct 16 12:29 description.md
    ts/indicators/john-ehlers/ultimate-channel/output.ts
    ts/indicators/john-ehlers/ultimate-channel/testdata.ts
    ts/indicators/john-ehlers/ultimate-channel/ultimate-channel.spec.ts
    ts/indicators/john-ehlers/ultimate-channel/params.ts
    ts/indicators/john-ehlers/ultimate-channel/ultimate-channel.ts
    go/indicators/johnehlers/ultimatechannel/ultimatechannel.go
    go/indicators/johnehlers/ultimatechannel/output.go
    go/indicators/johnehlers/ultimatechannel/testdata_test.go
    go/indicators/johnehlers/ultimatechannel/output_test.go
    go/indicators/johnehlers/ultimatechannel/params.go
    go/indicators/johnehlers/ultimatechannel/ultimatechannel_test.go
    rs/src/indicators/john_ehlers/ultimate_channel/testdata.rs
    rs/src/indicators/john_ehlers/ultimate_channel/ultimate_channel.rs
    rs/src/indicators/john_ehlers/ultimate_channel/mod.rs
    py/indicators/john_ehlers/ultimate_channel/test_ultimate_channel.py
    py/indicators/john_ehlers/ultimate_channel/ultimate_channel.py
    py/indicators/john_ehlers/ultimate_channel/test_testdata.py
    py/indicators/john_ehlers/ultimate_channel/output.py
    py/indicators/john_ehlers/ultimate_channel/__init__.py
    py/indicators/john_ehlers/ultimate_channel/params.py
    zig/src/indicators/john_ehlers/ultimate_channel/testdata.zig
    zig/src/indicators/john_ehlers/ultimate_channel/ultimate_channel.zig
    ✓ • 0ms

## Activity

    $ sed -n '15,23p;76,187p' readme/indicators/john-ehlers/ultimate-channel/description.md
    The May article contains no additional z-transform derivation. Its complete mathematical definition is the smoother plus the two short indicator listings, expanded below into equations. All prerequisite April mathematical expressions are also included, including its EMA, SuperSmoother, highpass and bandpass comparisons. The comparisons provide context; they are not extra implemented outputs. No book chapter is supplied. The cited 2004 book and January 2014 article are bibliographic background; no unprovided chapter formula is attributed to them.
    
    This master carries forward the user's preference for **full-precision pi and square root of two**. Those substitutions change results slightly from the printed constants. Numerical parity means the article's recurrence and arithmetic order with those explicit substitutions and the defined standalone history policy. Running a chart with additional prior bars, truncated constants, or a different startup branch yields different early values.
    
    ## 2. Basic principles and physical analogies
    
    ### 2.1 Frequency, period, smoothing, and filter order
    
    A lowpass filter passes slowly changing components and attenuates faster fluctuations. With one observation per bar, frequency $f$ in cycles per bar, wavelength or period $P$ in bars, and angular frequency $\omega$ satisfy
    $$\boxed{\theta=\frac{\sqrt{2}\,\pi}{P},\qquad a_1=e^{-\theta},\qquad b_1=2a_1\cos\theta.}$$
    
    $$\boxed{c_2=b_1,\qquad c_3=-a_1^2,\qquad c_1=\frac{1+c_2-c_3}{4}.}$$
    
    Use `PI = math.pi` and `SQRT_TWO = math.sqrt(2.0)`, whose binary64 values are approximately 3.141592653589793 and 1.4142135623730951. A port should use the corresponding standard pi constant and square-root operation. Do not use the article's shorter decimal constants when comparing against this folder's expected outputs.
    
    These constants change the coefficient values while preserving the filter design, recurrence, parameter meaning, and startup. This master is a full-precision interpretation of the supplied algorithm, rather than a claim of bitwise equality to every platform's literal code. The reference verification independently evaluates the supplied expressions with these explicit substitutions.
    
    ### 3.3 Complete transfer functions copied from the articles
    
    Both the TASC and Mesa documents express subtraction of the highpass from the allpass path as
    
    $$\boxed{H_{\mathrm{US}}(z)=1-
    \frac{c_1(1-2z^{-1}+z^{-2})}
    {1-c_2z^{-1}-c_3z^{-2}}.}$$
    
    Putting both terms over a common denominator gives the supplied closed form
    
    $$\boxed{H_{\mathrm{US}}(z)=
    \frac{(1-c_1)+(2c_1-c_2)z^{-1}-(c_1+c_3)z^{-2}}
    {1-c_2z^{-1}-c_3z^{-2}}.}$$
    
    Here $z^{-1}$ denotes one bar of delay and $z^{-2}$ denotes two. Multiplying both sides by the denominator and translating delays into historical samples yields the article's full recursive calculation:
    
    $$\boxed{\begin{aligned}
    y_t={}&(1-c_1)x_t+(2c_1-c_2)x_{t-1}-(c_1+c_3)x_{t-2}\\
    &+c_2y_{t-1}+c_3y_{t-2}.
    \end{aligned}}$$
    
    $x_t$ is the current raw price and $y_t$ is the current filtered output. The middle terms read previous **raw inputs**, while the last two read previous **outputs**. The sign of $c_3$ is negative. The last term remains written as $+c_3y_{t-2}$ to match the article's April 2024 notation.
    
    The numerator is not an EMA coefficient. Replacing the formula with $\alpha x_t+(1-\alpha)y_{t-1}$, or substituting an EMA span rule, gives a different filter.
    
    ### 3.4 Source startup and the exact standalone sequence
    
    The source specifies `If CurrentBar < 4 Then US = Price` and applies the recurrence on `CurrentBar >= 4`. For a standalone stream with zero-based index $t$ and `CurrentBar=t+1`, this means
    
    $$\boxed{y_t=x_t\quad\text{for }t=0,1,2,}$$
    
    followed by the recurrence for $t\geq3$. Each pass-through sample also populates both raw-input and output histories. No synthetic prior price is used once recursion begins.
    
    The underlying smoother returns a valid center from the first observation. Its three pass-through outputs are initialization values, not missing outputs. A smoother period of 252 does not require 252 observations. Composite Channel and Bands priming is specified separately below; Bands needs a complete residual window even though its center is already valid.
    
    The chart platform's implicit earlier bars are not provided with the 252-close input array. This explicit startup makes the standalone reference reproducible. Applying the filter to a longer preceding history and then selecting the last 252 bars can give different initial transient values.
    
    ## 4. Derived response properties and the scope of "zero lag"
    
    ### 4.1 Stable damped poles
    
    The denominator factors as
    
    $$1-c_2z^{-1}-c_3z^{-2}
    =1-2a_1\cos\theta\,z^{-1}+a_1^2z^{-2}.$$
    
    Its poles are
    
    $$z_{1,2}=a_1e^{\pm j\theta}.$$
    
    For finite positive $P$ in exact arithmetic, $0<a_1<1$, so both poles are inside the unit circle. A transient envelope decays with powers of $a_1$. The derived e-folding scale is
    
    $$\tau_{\mathrm{bars}}=-\frac{1}{\ln a_1}=\frac{P}{\sqrt{2}\,\pi}.$$
    
    This is an exponential transient scale, not a warm-up rule or exact settling-time guarantee. Long periods place poles closer to the unit circle. The usual finite-precision interpretation of these equations assumes coefficient values remain numerically resolved; the fixture grid tests periods through 252.
    
    ### 4.2 Unity DC gain and cancellation at Nyquist
    
    The complementary highpass is
    
    $$H_{\mathrm{HP}}(z)=
    \frac{c_1(1-z^{-1})^2}{1-c_2z^{-1}-c_3z^{-2}}.$$
    
    Its double zero at $z=1$ gives $H_{\mathrm{HP}}(1)=0$, and hence
    
    $$H_{\mathrm{US}}(1)=1.$$
    
    A constant input is therefore preserved in steady state. With a constant sequence and the source's pass-through startup, the exact-arithmetic filtered value stays at that constant. Binary64 roundoff can create tiny residual differences.
    
    At Nyquist, $z=-1$. The selected $c_1$ satisfies
    
    $$H_{\mathrm{HP}}(-1)=\frac{4c_1}{1+c_2-c_3}=1,$$
    
    so
    
    $$H_{\mathrm{US}}(-1)=0.$$
    
    An alternating input at the sample-by-sample Nyquist frequency is attenuated after startup transients decay.
    
    ### 4.3 What low lag means mathematically
    
    The article says that the UltimateSmoother has "zero lag in the passband" and describes this conceptually. The precise low-frequency consequence of its transfer function is that the highpass starts at second order in frequency:
    
    $$H_{\mathrm{HP}}(e^{j\omega})=O(\omega^2),\qquad
    H_{\mathrm{US}}(e^{j\omega})=1+O(\omega^2),\quad\omega\to0.$$
    
    For phase $\phi(\omega)$, group delay is
    
    $$\tau_g(\omega)=-\frac{d\phi(\omega)}{d\omega}.$$
    
    The limiting group delay at zero frequency is zero. At other frequencies, including portions of the practical passband and transition band, phase and amplitude are not exactly those of the raw input. A causal smoother does not provide perfect undelayed knowledge of arbitrary price changes. The numerator cancellation explains low-frequency tracking; it is not a forecasting guarantee.
    
    In exact arithmetic a linear ramp is also preserved after the appropriately initialized history, since the second difference driving the complementary highpass vanishes:
    
    $$x_t-2x_{t-1}+x_{t-2}=0.$$
    
    This ramp identity is a useful verification oracle distinct from replaying the recurrence.
    
    ### 4.4 Overshoot and smoother tradeoffs
    
    The update is not a convex combination of the current price and a prior output. Coefficients can have signs that permit overshoot and damped ringing after a step or abrupt reversal. An output outside the latest input range is therefore possible and should not be clamped when reproducing the algorithm.
    
    The article notes that cancellation-based UltimateSmoother output is not quite as smooth as the SuperSmoother because the highpass amplitude and phase do not exactly match the input over the entire high-frequency band. Less delay, stronger attenuation, and less ringing are competing design goals. The mathematical lowpass label does not imply gain is at most one at every frequency.
    
    ✓ • 0ms

## Activity

    $ sed -n '188,320p' readme/indicators/john-ehlers/ultimate-channel/description.md
    ## 5. Complete mathematics of related filters in the sources
    
    These equations preserve the supplied article's comparison material. They explain the design but are not additional outputs of `UltimateSmoother.update()`.
    
    ### 5.1 EMA comparison
    
    The article gives
    
    $$\mathrm{EMA}_t=\alpha x_t+(1-\alpha)\mathrm{EMA}_{t-1}.$$
    
    Its comparison code selects
    
    $$\alpha=\frac{3}{P}.$$
    
    This is the article's particular comparison setting, not the conventional span formula $2/(P+1)$ and not a coefficient used in UltimateSmoother. For periods shorter than 3, the comparison alpha would exceed one; that observation does not invalidate the separately defined UltimateSmoother period.
    
    ### 5.2 SuperSmoother
    
    The source computes the same $a_1,b_1,c_2,c_3$ values from its printed constants but uses a different first coefficient,
    
    $$k_1=1-c_2-c_3.$$
    
    The recurrence is
    
    $$\mathrm{SS}_t=k_1\frac{x_t+x_{t-1}}{2}
    +c_2\mathrm{SS}_{t-1}+c_3\mathrm{SS}_{t-2},$$
    
    for source `CurrentBar >= 4`, with $\mathrm{SS}_t=x_t$ on the first three standalone samples. Its transfer function, derived from that recurrence, is
    
    $$H_{\mathrm{SS}}(z)=
    \frac{k_1(1+z^{-1})/2}{1-c_2z^{-1}-c_3z^{-2}}.$$
    
    The article describes SuperSmoother as adapted from an analog maximally flat Butterworth lowpass design with reduced lag. It recommends this smoother over an EMA for its comparisons.
    
    To approximate a higher-order smoothing response, the article suggests applying a SuperSmoother to the output of another SuperSmoother. The cascade transfer function is $H_{\mathrm{SS}}(z)^2$, with a fourth-order denominator. This is a cascade of two two-pole sections, not necessarily the exact fourth-order Butterworth design.
    
    ### 5.3 Highpass and its initial conditions
    
    With $c_1=(1+c_2-c_3)/4$, the source highpass recurrence is
    
    $$h_t=c_1(x_t-2x_{t-1}+x_{t-2})+c_2h_{t-1}+c_3h_{t-2},$$
    
    for `CurrentBar >= 4`, and $h_t=0$ on the first three standalone samples. Subtracting it from the input produces the UltimateSmoother in exact arithmetic when startup histories are aligned. Evaluating the combined formula avoids separately storing that highpass.
    
    ### 5.4 Cascaded bandpass
    
    The source bandpass example uses
    
    $$h_t=\mathrm{HighPass}_{30}(x)_t,\qquad
    \mathrm{BP}_t=\mathrm{SuperSmoother}_{15}(h)_t.$$
    
    The intended passband covers wavelengths approximately between 15 and 30 bars. The variable name `LowerPeriod(30)` corresponds to the lower **frequency** edge, while `UpperPeriod(15)` corresponds to the upper frequency edge; period and frequency are reciprocal.
    
    The article favors a passband at least one octave wide, a ratio of two in frequency or period edges, over a very narrow second-order bandpass. It explains that narrow filters, especially around 25% bandwidth or less, can make output look sinusoidal while phase changes across their passband and transition bands can approach 180 degrees. That can change the apparent direction of a signal when the input spectrum changes. Cascading separate lowpass and highpass sections gives two poles for each edge.
    
    The example is exactly one octave. The conclusions also say that bandwidth should exceed an octave; this is a design recommendation in the source, not a parameter validation rule for UltimateSmoother.
    
    ## 6. Complete May indicator equations
    
    The article applies the same smoother operator, written here as $\mathcal U_P$, to construct two envelopes. A single filter instance owns its own history. The mathematical symbol describes a whole stream, not a second update on the current bar.
    
    ### 6.1 Ultimate Channel
    
    For closing price $C_t$, high $H_t$, low $L_t$, center period $P$, range period $R$, and multiplier $m_{\mathrm{TR}}$, the article's true high and low are
    
    $$\mathrm{TH}_t=\max(H_t,C_{t-1}),\qquad
    \mathrm{TL}_t=\min(L_t,C_{t-1}).$$
    
    $$\mathrm{TR}_t=\mathrm{TH}_t-\mathrm{TL}_t
    =\max(H_t,C_{t-1})-\min(L_t,C_{t-1}).$$
    
    When $L_t\leq H_t$, this is equivalently
    
    $$\mathrm{TR}_t=\max(H_t-L_t,\lvert H_t-C_{t-1}\rvert,\lvert L_t-C_{t-1}\rvert).$$
    
    The first form preserves the article's actual subtraction order and is used in the code. It includes a gap from the preceding close even if that close lies outside the current high-low interval. For example, previous close 100 with current high 112 and low 110 gives true range 12, not intrabar range 2.
    
    The two independent smoothed streams are
    
    $$M_t=\mathcal U_P(C)_t,\qquad
    S_t=\mathcal U_R(\mathrm{TR})_t.$$
    
    The article's complete boundary formulas are
    
    $$\boxed{U_t=M_t+m_{\mathrm{TR}}S_t,\qquad
    D_t=M_t-m_{\mathrm{TR}}S_t.}$$
    
    $S_t$ is **smooth true range (STR)**, not Wilder ATR, an SMA of range, or an EMA of range. `Length` selects $P$, `STRLength` selects $R$, and `NumSTRs` selects $m_{\mathrm{TR}}$. Defaults are 20, 20, and 1. The unused article variable `ROC` has no role in either formula and is omitted from the master state.
    
    ### 6.2 Ultimate Bands
    
    Let $N$ be the integer `Length`, $m_{\mathrm{SD}}$ the `NumSDs` multiplier, and $M_t=\mathcal U_N(C)_t$. Each residual is paired with its own contemporaneous smoother value:
    
    $$e_t=C_t-M_t,\qquad q_t=e_t e_t.$$
    
    The inclusive loop `For count = 0 to Length - 1` gives **exactly $N$ terms**, starting at the newest bar:
    
    $$\boxed{Q_t=\sum_{k=0}^{N-1}(C_{t-k}-M_{t-k})
    (C_{t-k}-M_{t-k})=\sum_{k=0}^{N-1}q_{t-k}.}$$
    
    The complete source assignment is conditional, because `SD` is a persistent variable initialized to zero:
    
    $$\boxed{\sigma_t=
    \begin{cases}
    \sqrt{Q_t/N},&Q_t\ne0,\\
    \sigma_{t-1},&Q_t=0.
    \end{cases}}$$
    
    For the first calculated full window, the prior persistent value is initialized as zero if no earlier full window was computed. The formula retains the previous SD when an entire later residual window becomes zero. This detail comes directly from `If Sum <> 0 Then SD = SquareRoot(Sum / Length)`; a port must not silently replace that branch with unconditional assignment.
    
    Finally,
    
    $$\boxed{U_t=M_t+m_{\mathrm{SD}}\sigma_t,\qquad
    D_t=M_t-m_{\mathrm{SD}}\sigma_t.}$$
    
    Defaults are $N=20$ and $m_{\mathrm{SD}}=1$. The price center uses UltimateSmoother, but the residual-square sum uses the finite rectangular window shown above. The prose statement that both averages are replaced by UltimateSmoothers should be read in conjunction with this executable listing: **there is no second UltimateSmoother of residual squares in the Bands code**.
    
    ### 6.3 RMS, standard deviation, and probability interpretation
    
    Ehlers calls $\sigma$ a standard deviation, but his formula is the **root mean square of historical residuals about zero**. For residual mean $\bar e_t=N^{-1}\sum_{k=0}^{N-1}e_{t-k}$, the population variance identity is
    
    $$\frac1N\sum_{k=0}^{N-1}e_{t-k}^2
    =\frac1N\sum_{k=0}^{N-1}(e_{t-k}-\bar e_t)^2+\bar e_t^2.$$
    
    Thus centered standard deviation differs whenever the residual mean is nonzero. The source does not subtract that mean and uses denominator $N$, not $N-1$. It also does not use $C_{t-k}-M_t$, which would compare all past prices to today's center. The paired historical residuals are part of its definition.
    
    The width is not a confidence interval or a guaranteed Gaussian coverage level. The changing filter center and serial dependence of prices make that interpretation unwarranted without an additional statistical model. Both indicators operate in price units. Channel width describes gap-aware trading range; Bands width describes the magnitude of recent tracking errors.
    
    ## 7. Ultimate Channel configuration and streaming contract
    
    | Parameter | Source name / shortcut | Default | Accepted values | Meaning |
    |---|---|---:|---|---|
    | `length` | `Length` / `L` | 20.0 | Finite real number at least 1 | Critical period of close smoother, in bars. |
    ✓ • 0ms

## Activity

    $ sed -n '321,389p' readme/indicators/john-ehlers/ultimate-channel/description.md; sed -n '390,445p' readme/indicators/john-ehlers/ultimate-channel/description.md | cut -c1-250
    | `str_length` | `STRLength` / `S` | 20.0 | Finite real number at least 1 | Independent critical period of true-range smoother. |
    | `num_strs` | `NumSTRs` / `M` | 1.0 | Finite real number at least 0 | Multiplier of the smoothed true range. |
    
    These are coefficient periods, not counts of a rolling price window. Fractional periods such as 10.5 are supported. Period 1 is an algebraic boundary case below the two-bar Nyquist wavelength, not a suggested market-analysis choice. The source defaults are retained. Nonnegative multipliers support zero and fractional widths; no clipping or upper cap is imposed. Configure once when constructing the instance; create a new instance to change configuration.
    
    ```python
    indicator = UltimateChannel(length=20, str_length=20, num_strs=1)
    result = indicator.update(close=91.5, high=93.25, low=90.75)
    # ChannelResult(center=91.5, smoothed_true_range=2.5, upper=94.0, lower=89.0)
    ```
    
    `update(close, high, low)` returns a named tuple with fields `center`, `smoothed_true_range`, `upper`, and `lower`. The bar must contain finite binary64-compatible values and satisfy `low <= close <= high`; zero and negative price levels are valid. Invalid bar values are rejected before either smoother changes state. The previous close is tracked internally. `reset()` resets both filters and removes that previous close.
    
    ### 7.1 Standalone first bar and priming
    
    The article reads `Close[1]`, a value available from earlier chart history but not provided before the first fixture bar. This master uses
    
    $$\mathrm{TR}_0=H_0-L_0$$
    
    on that first bar. It creates no fictitious preceding close. For $t\geq1$, the exact source max/min formula is used. Both smoothers use the April pass-through outputs at $t=0,1,2$ and recurse from $t=3$. Consequently, **all four Channel fields are valid immediately**, `warmup_bars=0`, and `is_primed` becomes true after the first update. No reference array has a NaN prefix.
    
    The first three outputs are initialization values. A full-record period of 252 still returns immediately. A chart initialized with prior closes and filter states will not share these early fixture transients; standalone first-bar policy is explicit so other ports can reproduce the reference.
    
    ### 7.2 Physical interpretation and possible boundary reversal
    
    The Channel uses two cancellation filters: one removes fast fluctuations from closing prices, and the other removes fast fluctuations from measured trading range. Like two separate physical damped systems, each has its own memory and pole damping. Different periods let the center and width respond on different time scales. The underlying circuit and woofer/tweeter analogies are described in Section 2.
    
    A cancellation IIR is not a convex average. After a sudden range contraction, $S_t$ can overshoot below zero even though every raw true range is nonnegative. The article does not apply `max(STR,0)` or reorder the boundaries. This master preserves the formulas; in that situation the field called `upper` can be less than the field called `lower`. Clamping or sorting would produce a different indicator and different fixtures. When $S_t\geq0$, the two bounds are symmetric about the center with half-width $m_{\mathrm{TR}}S_t$.
    
    ```mermaid
    flowchart TD
        A[Observe one complete close-high-low bar] --> B{Finite and low <= close <= high?}
        B -- No --> E[Reject bar before updating either filter]
        B -- Yes --> C{Previous close exists?}
        C -- No --> D[True range equals high minus low]
        C -- Yes --> F[True high is max of high and previous close\nTrue low is min of low and previous close]
        F --> G[True range equals true high minus true low]
        D --> R[Update range UltimateSmoother once]
        G --> R
        R --> M[Update close UltimateSmoother once]
        M --> W[Displacement equals NumSTRs times smoothed true range]
        W --> U[Upper equals center plus displacement\nLower equals center minus displacement]
        U --> H[Store current close for the next bar]
        H --> O[Return center, STR, upper, lower]
    ```
    
    Persistent state is two four-scalar smoother histories, their counts and coefficients, and one preceding close. Time and persistent memory are both $O(1)$ per update. The two textual EasyLanguage close-smoother calls yield identical independent series; this master computes the shared center once. Calling the same streaming center twice would incorrectly advance two bars.
    
    ## 8. Source differences that affect conversion
    
    | Supplied implementation | Important behavior | Master policy |
    |---|---|---|
    | May TASC, Mesa and TradeStation | Channel uses max/min true range. Bands sums all $N$ paired squared residuals and retains SD on a zero sum. | Composite numeric authority. Explicit standalone first-bar and full-window rules resolve unavailable platform prehistory. |
    | April / May EasyLanguage smoother | Printed 1.414 and 3.14159; degree cosine; recurse from one-based CurrentBar 4. | Full-precision sqrt(2) and pi; radians; first three samples pass through. |
    | May TradingView smoother | Uses 1.414 and full pi; starts recursion at zero-based bar_index 4. | Does not use its extra fourth pass-through bar or approximate square root. |
    | May TradingView Bands | `ta.stdev(src-mid,length)` centers the residuals around their window mean. | Uses article RMS about zero; these quantities are different when mean residual is nonzero. |
    | May TradingView Channel | Uses `ta.tr`, with platform handling of missing first previous-close history. | First range is high-low; subsequent bars use the preceding observed close. |
    | May NinjaTrader Bands | Loop uses `count < Length - 1`, omitting one term, yet divides by Length. Also gates plotting at BarsRequiredToPlot. | Includes all $N$ terms as in the article; priming depends on residual availability, not a fixed plotting threshold. |
    | May RealTest Bands | Uses `StdDev(ult_sm_close, Len)`, dispersion of smoothed closes. | Uses paired price-minus-smoother residual squares instead. |
    | May Zorro Bands | Uses `sqrt(SumSq(Diffs,Length)/Length)` and platform series seeding. | Same nonzero-sum RMS intention; preserves article's conditional zero-sum assignment and explicit standalone initialization. |
    | Wealth-Lab, NeuroShell, Optuma, Excel | Supply trading examples, platform-specific indicator calls, or workbook plots. | Usage context; no assumption that defaults or implicit history match these fixtures. |
    
    The May article suggests following the direction of the UltimateSmoother and exiting when price crosses outside the envelope in the opposite direction. This is a suggested trend-following stop application, not a backtested strategy or an extra output implemented here. Neither envelope supplies an entry/exit boolean, Gaussian confidence guarantee, or future price data.
    
    ## 9. Confirmed reference cases
    
    The user confirmed all **16 cases** before generation. This is below the limit of 64 parameter combinations. Each case starts a fresh instance and consumes 252 chronological closes together with their 252 supplied highs and lows.
    
    | Array stem | Length | STRLength | NumSTRs | What it tests |
    |---|---:|---:|---:|---|
    | `EXPECTED_L20_S20_M1` | 20 | 20 | 1 | Article default: twenty-bar center and true-range smoothing with unit width. |
    | `EXPECTED_L1_S1_M1` | 1 | 1 | 1 | Minimum periods: independent smoother startup and gap-aware true range. |
    | `EXPECTED_L2_S2_M1` | 2 | 2 | 1 | Two-bar periods: very short center and range filters. |
    | `EXPECTED_L3_S3_M1` | 3 | 3 | 1 | Three-bar periods: transition from pass-through startup to recursion. |
    | `EXPECTED_L5_S5_M1` | 5 | 5 | 1 | Short equal periods: fast channel response. |
    | `EXPECTED_L10_5_S10_5_M1` | 10.5 | 10.5 | 1 | Fractional equal periods: coefficients must not truncate the periods. |
    | `EXPECTED_L40_S40_M1` | 40 | 40 | 1 | Long equal periods: slower pole damping and possible range overshoot. |
    | `EXPECTED_L252_S252_M1` | 252 | 252 | 1 | Full-record periods: outputs remain valid without a rolling-window warmup. |
    | `EXPECTED_L20_S5_M1` | 20 | 5 | 1 | Independent periods: moderate center with fast true-range smoothing. |
    | `EXPECTED_L5_S20_M1` | 5 | 20 | 1 | Independent periods: fast center with moderate true-range smoothing. |
    | `EXPECTED_L20_S60_M1` | 20 | 60 | 1 | Independent periods: moderate center with long range memory. |
    | `EXPECTED_L60_S20_M1` | 60 | 20 | 1 | Independent periods: long center memory with moderate range smoothing. |
    | `EXPECTED_L20_S10_5_M1` | 20 | 10.5 | 1 | Fractional range period independent of the integer center period. |
    | `EXPECTED_L20_S20_M0` | 20 | 20 | 0 | Zero multiplier: upper and lower collapse onto the center. |
    | `EXPECTED_L20_S20_M0_5` | 20 | 20 | 0.5 | Fractional multiplier: half-width without altering either smoother. |
    | `EXPECTED_L20_S20_M2` | 20 | 20 | 2 | Double multiplier: doubled channel displacement without changing filter state. |
    
    Every stem has four scalar arrays: `CENTER`, `STR`, `UPPER`, `LOWER`. The suffix distinguishes the result field without introducing another parameter combination. For example, `EXPECTED_L20_S20_M1_UPPER` is the upper boundary for the default case. De
    
    There are **64 arrays of 252 values per language**. All reference values are finite; the first three centers and STR values pass through the observed close and true range.
    
    Before every array, the first comment is the exact table text from "What it tests". The next comment contains all parameter names and values. All five files carry identical comments and serialized numeric data.
    
    | Language | Example declaration | NaN spelling |
    |---|---|---|
    | Python | `EXPECTED_L20_S20_M1_UPPER = [...]` | `math.nan` |
    | Go | `var expectedL20_S20_M1_UPPER = []float64{...}` | `math.NaN()` |
    | TypeScript | `export const expectedL20_S20_M1_UPPER: number[] = [...];` | `NaN` |
    | Rust | `pub fn expected_l20_s20_m1_upper() -> Vec<f64>` | `f64::NAN` |
    | Zig | `pub fn expectedL20_S20_M1_UPPER() [252]f64` | `nan` |
    
    The Go package is `ultimatechannel`. Its required math import is retained with a blank reference to `math.NaN` even if no fixture needs NaNs. Zig keeps `const math = @import("std").math;` and `const nan = math.nan(f64);` at the top. Rust retains the
    
    ## 10. Reproduction, precision and verification
    
    From this folder:
    
    ```bash
    python3 ultimate-channel.py
    python3 ultimate-channel.py --generate-reference-data
    python3 -m unittest discover -p 'test_ultimate_channel.py' -v
    ```
    
    The `__main__` embeds the exact 252 shared INPUT_CLOSE values and corresponding INPUT_HIGH and INPUT_LOW arrays.
    
    The no-flag example constructs a default instance, streams all observations, and prints sample named results and the approved parameter cases. The generation flag regenerates the five expected-data sections. There is no runtime dependency on a siblin
    
    Compute in IEEE-754 binary64 using full-precision standard pi and `sqrt(2.0)`. Preserve the source expression order and signs, including negative $c_3$. Do not feed rounded display values back into recursion. Floats are serialized with `.15g`, giving
    
    The generator verifies each embedded input array against the copied Python fixture. It computes Python outputs, writes the Python arrays, reloads the actual written values, and checks all expected names, lengths, NaN locations and serialization preci
    
    The tests independently evaluate expressions extracted from the source articles with the explicit full-precision coefficient substitutions. They also verify analytic and synthetic boundary cases, causal prefixes, reset, invalid input handling, correc
    
    Verification completed on 2026-10-16: all **12 Python tests** passed, including independent source-expression comparisons for all 16 confirmed cases and every translated fixture value and comment. Native Go, Rust and Zig validators passed; TypeScript
    
    ✓ • 0ms

## Activity

    $ sed -n '375,384p;407p;422p;434,445p' readme/indicators/john-ehlers/ultimate-channel/description.md; cat ts/indicators/john-ehlers/ultimate-channel/{params,output,ultimate-channel}.ts
    | May TradingView smoother | Uses 1.414 and full pi; starts recursion at zero-based bar_index 4. | Does not use its extra fourth pass-through bar or approximate square root. |
    | May TradingView Bands | `ta.stdev(src-mid,length)` centers the residuals around their window mean. | Uses article RMS about zero; these quantities are different when mean residual is nonzero. |
    | May TradingView Channel | Uses `ta.tr`, with platform handling of missing first previous-close history. | First range is high-low; subsequent bars use the preceding observed close. |
    | May NinjaTrader Bands | Loop uses `count < Length - 1`, omitting one term, yet divides by Length. Also gates plotting at BarsRequiredToPlot. | Includes all $N$ terms as in the article; priming depends on residual availability, not a fixed plotting threshold. |
    | May RealTest Bands | Uses `StdDev(ult_sm_close, Len)`, dispersion of smoothed closes. | Uses paired price-minus-smoother residual squares instead. |
    | May Zorro Bands | Uses `sqrt(SumSq(Diffs,Length)/Length)` and platform series seeding. | Same nonzero-sum RMS intention; preserves article's conditional zero-sum assignment and explicit standalone initialization. |
    | Wealth-Lab, NeuroShell, Optuma, Excel | Supply trading examples, platform-specific indicator calls, or workbook plots. | Usage context; no assumption that defaults or implicit history match these fixtures. |
    
    The May article suggests following the direction of the UltimateSmoother and exiting when price crosses outside the envelope in the opposite direction. This is a suggested trend-following stop application, not a backtested strategy or an extra output implemented here. Neither envelope supplies an entry/exit boolean, Gaussian confidence guarantee, or future price data.
    
    
    The Go package is `ultimatechannel`. Its required math import is retained with a blank reference to `math.NaN` even if no fixture needs NaNs. Zig keeps `const math = @import("std").math;` and `const nan = math.nan(f64);` at the top. Rust retains the copied input functions inside their original `#[cfg(test)] pub mod testdata` and appends expected functions at file scope. Existing input declarations and all OHLC values are preserved.
    The `__main__` embeds the exact 252 shared INPUT_CLOSE values and corresponding INPUT_HIGH and INPUT_LOW arrays.
    
    The no-flag example constructs a default instance, streams all observations, and prints sample named results and the approved parameter cases. The generation flag regenerates the five expected-data sections. There is no runtime dependency on a sibling indicator folder; both the underlying smoother and fixture helpers are included in the master file. Conversion agents should port the classes and result types, not the Python AST parsing and file-generation tooling.
    
    Compute in IEEE-754 binary64 using full-precision standard pi and `sqrt(2.0)`. Preserve the source expression order and signs, including negative $c_3$. Do not feed rounded display values back into recursion. Floats are serialized with `.15g`, giving **15 significant digits** rather than 15 digits after the decimal point. A fixture comparison tolerance of `rel_tol=5e-13, abs_tol=5e-13` accommodates serialization and ordinary last-bit math-library differences at these price scales. Compare NaNs by classification, never by equality.
    
    The generator verifies each embedded input array against the copied Python fixture. It computes Python outputs, writes the Python arrays, reloads the actual written values, and checks all expected names, lengths, NaN locations and serialization precision. Only then does it translate those written values into Go, TypeScript, Rust and Zig. Re-running replaces marked generated sections rather than duplicating arrays; all copied input data is retained. The generated array names include a field suffix because a multiple-output indicator cannot be verified with a single boundary array.
    
    The tests independently evaluate expressions extracted from the source articles with the explicit full-precision coefficient substitutions. They also verify analytic and synthetic boundary cases, causal prefixes, reset, invalid input handling, correct NaN warmup, input integrity, every expected value, and the comments and numeric literals in all translated files. A missing array is a failure. Arithmetic on extraordinarily large finite magnitudes can overflow binary64; use price-scale data as in these fixtures. No infinite output is permitted by the fixture generator.
    
    Verification completed on 2026-10-16: all **12 Python tests** passed, including independent source-expression comparisons for all 16 confirmed cases and every translated fixture value and comment. Native Go, Rust and Zig validators passed; TypeScript execution through Node verified all 64 arrays against the written Python values. All five fixture files regenerated byte-for-byte identically, with 252 values in every expected array.
    
    import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
    import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
    import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
    import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';
    
    /** Parameters for John F. Ehlers' UltimateChannel (TASC May 2024). */
    export interface UltimateChannelParams {
        /** Critical period of the center Ultimate Smoother in bars (finite real >= 1). Default: 20. */
        length?: number;
    
        /** Critical period of the true-range Ultimate Smoother in bars (finite real >= 1). Default: 20. */
        strLength?: number;
    
        /** Nonnegative channel width scale factor applied to smoothed true range (>= 0). Default: 1. */
        numStrs?: number;
    
        /** Bar component used by the center smoother in updateBar(); undefined defaults to Close. */
        barComponent?: BarComponent;
    
        /** Quote component used by updateQuote(); undefined defaults to Mid. */
        quoteComponent?: QuoteComponent;
    
        /** Trade component used by updateTrade(); undefined defaults to Price. */
        tradeComponent?: TradeComponent;
    }
    
    export type Params = UltimateChannelParams;
    
    /** Returns Ehlers' May 2024 Ultimate Channel default parameters. */
    export function defaultParams(): UltimateChannelParams {
        return {
            length: 20,
            strLength: 20,
            numStrs: 1,
        };
    }
    
    /** Formats a numeric parameter cleanly without '-0'. */
    export function formatNumber(value: number): string {
        const normalized = Object.is(value, -0) ? 0 : value;
        return String(normalized);
    }
    
    function buildMnemonic(prefix: string, params?: UltimateChannelParams): string {
        const length = params?.length ?? 20;
        const strLength = params?.strLength ?? 20;
        const numStrs = params?.numStrs ?? 1;
        const barComp = params?.barComponent ?? DefaultBarComponent;
        const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
        const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
        const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
        return `${prefix}(${formatNumber(length)}, ${formatNumber(strLength)}, ${formatNumber(numStrs)}${compSuffix})`;
    }
    
    /** Builds the primary center mnemonic for UltimateChannel. */
    export function ultimateChannelMnemonic(params?: UltimateChannelParams): string {
        return buildMnemonic('ulch', params);
    }
    
    /** Builds the smoothed true range mnemonic for UltimateChannel. */
    export function ultimateChannelSmoothedTrueRangeMnemonic(params?: UltimateChannelParams): string {
        return buildMnemonic('ulch-str', params);
    }
    
    /** Builds the upper-channel scalar mnemonic for UltimateChannel. */
    export function ultimateChannelUpperMnemonic(params?: UltimateChannelParams): string {
        return buildMnemonic('ulch-upper', params);
    }
    
    /** Builds the lower-channel scalar mnemonic for UltimateChannel. */
    export function ultimateChannelLowerMnemonic(params?: UltimateChannelParams): string {
        return buildMnemonic('ulch-lower', params);
    }
    
    /** Builds the composite band mnemonic for UltimateChannel. */
    export function ultimateChannelBandMnemonic(params?: UltimateChannelParams): string {
        return buildMnemonic('ulch-band', params);
    }
    /** Enumerates outputs of Ehlers' UltimateChannel. */
    export enum UltimateChannelOutput {
        /** The Ultimate Smoother center line. */
        Center = 0,
        /** The Ultimate Smoother smoothed true range (STR). */
        SmoothedTrueRange = 1,
        /** The upper channel line (center + numStrs * smoothedTrueRange). */
        Upper = 2,
        /** The lower channel line (center - numStrs * smoothedTrueRange). */
        Lower = 3,
        /** The composite (lower, upper) price envelope band. */
        Band = 4,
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
    import { Band } from '../../core/outputs/band';
    import {
        UltimateChannelParams,
        defaultParams,
        ultimateChannelBandMnemonic,
        ultimateChannelLowerMnemonic,
        ultimateChannelMnemonic,
        ultimateChannelSmoothedTrueRangeMnemonic,
        ultimateChannelUpperMnemonic,
    } from './params';
    
    export { UltimateChannelOutput } from './output';
    export {
        Params,
        UltimateChannelParams,
        defaultParams,
        formatNumber,
        ultimateChannelBandMnemonic,
        ultimateChannelLowerMnemonic,
        ultimateChannelMnemonic,
        ultimateChannelSmoothedTrueRangeMnemonic,
        ultimateChannelUpperMnemonic,
    } from './params';
    
    const SQRT_TWO = Math.sqrt(2.0);
    const PASSTHROUGH_COUNT = 3;
    const MIN_PERIOD = 1.0;
    
    const ALLOWED_KEYS = new Set<string>([
        'length',
        'strLength',
        'numStrs',
        'barComponent',
        'quoteComponent',
        'tradeComponent',
    ]);
    
    /** Four scalar values emitted per sample by UltimateChannel. */
    export interface ChannelOutput {
        readonly center: number;
        readonly smoothedTrueRange: number;
        readonly upper: number;
        readonly lower: number;
    }
    
    /** Diagnostic snapshot of one inner UltimateSmoother filter. */
    export interface SmootherState {
        readonly acceptedSamples: number;
        readonly price1: number;
        readonly price2: number;
        readonly output1: number;
        readonly output2: number;
    }
    
    /** Diagnostic snapshot of committed internal UltimateChannel state. */
    export interface UltimateChannelState {
        readonly acceptedSamples: number;
        readonly previousClose: number | null;
        readonly center: SmootherState;
        readonly smoothedTrueRange: SmootherState;
    }
    
    export interface ResolvedUltimateChannelParams {
        readonly length: number;
        readonly strLength: number;
        readonly numStrs: number;
    }
    
    function unavailableOutput(): ChannelOutput {
        return {
            center: Number.NaN,
            smoothedTrueRange: Number.NaN,
            upper: Number.NaN,
            lower: Number.NaN,
        };
    }
    
    function validatePeriod(value: unknown, label: string): number {
        if (typeof value !== 'number' || !Number.isFinite(value) || value < MIN_PERIOD) {
            throw new Error(`${label} must be a finite number >= 1`);
        }
        return value;
    }
    
    function validateNumStrs(value: unknown): number {
        if (typeof value !== 'number' || !Number.isFinite(value) || value < 0.0) {
            throw new Error('numStrs must be a finite number >= 0');
        }
        return value;
    }
    
    function validateSample(value: unknown): number {
        if (typeof value !== 'number' || value === Number.POSITIVE_INFINITY || value === Number.NEGATIVE_INFINITY) {
            throw new Error('sample must be a finite number or NaN');
        }
        return value;
    }
    
    class SmootherCore {
        private readonly c1: number;
        private readonly c2: number;
        private readonly c3: number;
        private count = 0;
        private price1 = 0.0;
        private price2 = 0.0;
        private output1 = 0.0;
        private output2 = 0.0;
    
        public constructor(period: number) {
            const angle = (SQRT_TWO * Math.PI) / period;
            const a1 = Math.exp(-angle);
            const b1 = 2.0 * a1 * Math.cos(angle);
            const c2 = b1;
            const c3 = -a1 * a1;
            const c1 = (1.0 + c2 - c3) / 4.0;
            this.c1 = c1;
            this.c2 = c2;
            this.c3 = c3;
        }
    
        public reset(): void {
            this.count = 0;
            this.price1 = 0.0;
            this.price2 = 0.0;
            this.output1 = 0.0;
            this.output2 = 0.0;
        }
    
        public preview(sample: number): number {
            let candidate: number;
            if (this.count < PASSTHROUGH_COUNT) {
                candidate = sample;
            } else {
                candidate =
                    (1.0 - this.c1) * sample +
                    (2.0 * this.c1 - this.c2) * this.price1 -
                    (this.c1 + this.c3) * this.price2 +
                    this.c2 * this.output1 +
                    this.c3 * this.output2;
            }
            if (!Number.isFinite(candidate)) {
                throw new Error('indicator arithmetic overflowed');
            }
            return candidate;
        }
    
        public commit(sample: number, candidate: number): void {
            this.price2 = this.price1;
            this.price1 = sample;
            this.output2 = this.output1;
            this.output1 = candidate;
            this.count += 1;
        }
    
        public snapshot(): SmootherState {
            return {
                acceptedSamples: this.count,
                price1: this.price1,
                price2: this.price2,
                output1: this.output1,
                output2: this.output2,
            };
        }
    }
    
    /** John F. Ehlers' Ultimate Channel indicator (ULCH). */
    export class UltimateChannel implements Indicator {
        public readonly parameters: ResolvedUltimateChannelParams;
        private readonly centerFilter: SmootherCore;
        private readonly rangeFilter: SmootherCore;
    
        private readonly mnemonicValue: string;
        private readonly descriptionValue: string;
        private readonly mnemonicStr: string;
        private readonly descriptionStr: string;
        private readonly mnemonicUpper: string;
        private readonly descriptionUpper: string;
        private readonly mnemonicLower: string;
        private readonly descriptionLower: string;
        private readonly mnemonicBand: string;
        private readonly descriptionBand: string;
    
        private readonly barComponentFunc: (bar: Bar) => number;
        private readonly quoteComponentFunc: (quote: Quote) => number;
        private readonly tradeComponentFunc: (trade: Trade) => number;
    
        private count = 0;
        private previousClose: number | null = null;
        private lastOutput: ChannelOutput = unavailableOutput();
    
        public static default(): UltimateChannel {
            return new UltimateChannel(defaultParams());
        }
    
        public static fromParams(params?: UltimateChannelParams): UltimateChannel {
            return new UltimateChannel(params);
        }
    
        public constructor(params?: UltimateChannelParams) {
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
    
            const length = validatePeriod(params?.length ?? 20.0, 'length');
            const strLength = validatePeriod(params?.strLength ?? 20.0, 'strLength');
            const numStrs = validateNumStrs(params?.numStrs ?? 1.0);
    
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
    
            this.parameters = { length, strLength, numStrs };
            this.centerFilter = new SmootherCore(length);
            this.rangeFilter = new SmootherCore(strLength);
    
            this.barComponentFunc = barComponentValue(barComp);
            this.quoteComponentFunc = quoteComponentValue(quoteComp);
            this.tradeComponentFunc = tradeComponentValue(tradeComp);
    
            const resolvedParams: UltimateChannelParams = {
                length,
                strLength,
                numStrs,
                barComponent: barComp,
                quoteComponent: quoteComp,
                tradeComponent: tradeComp,
            };
            this.mnemonicValue = ultimateChannelMnemonic(resolvedParams);
            this.descriptionValue = `Ultimate Channel ${this.mnemonicValue}`;
            this.mnemonicStr = ultimateChannelSmoothedTrueRangeMnemonic(resolvedParams);
            this.descriptionStr = `Ultimate Channel smoothed true range ${this.mnemonicStr}`;
            this.mnemonicUpper = ultimateChannelUpperMnemonic(resolvedParams);
            this.descriptionUpper = `Ultimate Channel upper ${this.mnemonicUpper}`;
            this.mnemonicLower = ultimateChannelLowerMnemonic(resolvedParams);
            this.descriptionLower = `Ultimate Channel lower ${this.mnemonicLower}`;
            this.mnemonicBand = ultimateChannelBandMnemonic(resolvedParams);
            this.descriptionBand = `Ultimate Channel band ${this.mnemonicBand}`;
    
            this.reset();
        }
    
        public get length(): number {
            return this.parameters.length;
        }
    
        public get strLength(): number {
            return this.parameters.strLength;
        }
    
        public get numStrs(): number {
            return this.parameters.numStrs;
        }
    
        public get warmupBars(): number {
            return 0;
        }
    
        public get samplesSeen(): number {
            return this.count;
        }
    
        public get center(): number {
            return this.lastOutput.center;
        }
    
        public get smoothedTrueRange(): number {
            return this.lastOutput.smoothedTrueRange;
        }
    
        public get upper(): number {
            return this.lastOutput.upper;
        }
    
        public get lower(): number {
            return this.lastOutput.lower;
        }
    
        public get output(): ChannelOutput {
            return {
                center: this.lastOutput.center,
                smoothedTrueRange: this.lastOutput.smoothedTrueRange,
                upper: this.lastOutput.upper,
                lower: this.lastOutput.lower,
            };
        }
    
        public get state(): UltimateChannelState {
            return {
                acceptedSamples: this.count,
                previousClose: this.previousClose,
                center: this.centerFilter.snapshot(),
                smoothedTrueRange: this.rangeFilter.snapshot(),
            };
        }
    
        public reset(): void {
            this.centerFilter.reset();
            this.rangeFilter.reset();
            this.count = 0;
            this.previousClose = null;
            this.lastOutput = unavailableOutput();
        }
    
        public isPrimed(): boolean {
            return this.count >= 1;
        }
    
        public metadata(): IndicatorMetadata {
            return buildMetadata(
                IndicatorIdentifier.UltimateChannel,
                this.mnemonicValue,
                this.descriptionValue,
                [
                    { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                    { mnemonic: this.mnemonicStr, description: this.descriptionStr },
                    { mnemonic: this.mnemonicUpper, description: this.descriptionUpper },
                    { mnemonic: this.mnemonicLower, description: this.descriptionLower },
                    { mnemonic: this.mnemonicBand, description: this.descriptionBand },
                ],
            );
        }
    
        private updateComponents(
            centerInput: unknown,
            closeInput: unknown,
            highInput: unknown,
            lowInput: unknown,
        ): ChannelOutput {
            const centerSample = validateSample(centerInput);
            const closePrice = validateSample(closeInput);
            const highPrice = validateSample(highInput);
            const lowPrice = validateSample(lowInput);
    
            if (
                Number.isNaN(centerSample) ||
                Number.isNaN(closePrice) ||
                Number.isNaN(highPrice) ||
                Number.isNaN(lowPrice)
            ) {
                return unavailableOutput();
            }
    
            if (lowPrice > closePrice || closePrice > highPrice) {
                throw new Error('bar must satisfy low <= close <= high');
            }
    
            let trueRange: number;
            if (this.previousClose === null) {
                trueRange = highPrice - lowPrice;
            } else {
                const trueHigh = Math.max(highPrice, this.previousClose);
                const trueLow = Math.min(lowPrice, this.previousClose);
                trueRange = trueHigh - trueLow;
            }
    
            if (!Number.isFinite(trueRange)) {
                throw new Error('true range arithmetic overflowed');
            }
    
            const centerValue = this.centerFilter.preview(centerSample);
            const strValue = this.rangeFilter.preview(trueRange);
            const displacement = this.parameters.numStrs * strValue;
            const upperValue = centerValue + displacement;
            const lowerValue = centerValue - displacement;
            if (!Number.isFinite(upperValue) || !Number.isFinite(lowerValue)) {
                throw new Error('channel displacement overflowed');
            }
    
            const computed: ChannelOutput = {
                center: centerValue,
                smoothedTrueRange: strValue,
                upper: upperValue,
                lower: lowerValue,
            };
    
            this.centerFilter.commit(centerSample, centerValue);
            this.rangeFilter.commit(trueRange, strValue);
            this.previousClose = closePrice;
            this.count += 1;
            this.lastOutput = computed;
    
            return computed;
        }
    
        public update(close: number, high: number, low: number): ChannelOutput {
            return this.updateComponents(close, close, high, low);
        }
    
        private wrapEntity(timestamp: Date, computed: ChannelOutput): IndicatorOutput {
            const s0 = new Scalar();
            s0.time = timestamp;
            s0.value = computed.center;
    
            const s1 = new Scalar();
            s1.time = timestamp;
            s1.value = computed.smoothedTrueRange;
    
            const s2 = new Scalar();
            s2.time = timestamp;
            s2.value = computed.upper;
    
            const s3 = new Scalar();
            s3.time = timestamp;
            s3.value = computed.lower;
    
            const band = new Band();
            band.time = timestamp;
            if (Number.isNaN(computed.lower) || Number.isNaN(computed.upper)) {
                band.lower = Number.NaN;
                band.upper = Number.NaN;
            } else {
                band.lower = Math.min(computed.lower, computed.upper);
                band.upper = Math.max(computed.lower, computed.upper);
            }
    
            return [s0, s1, s2, s3, band];
        }
    
        public updateScalar(sample: Scalar): IndicatorOutput {
            const price = validateSample(sample.value);
            return this.wrapEntity(sample.time, this.updateComponents(price, price, price, price));
        }
    
        public updateBar(sample: Bar): IndicatorOutput {
            const centerSample = this.barComponentFunc(sample);
            return this.wrapEntity(
                sample.time,
                this.updateComponents(centerSample, sample.close, sample.high, sample.low),
            );
        }
    
        public updateQuote(sample: Quote): IndicatorOutput {
            const price = validateSample(this.quoteComponentFunc(sample));
            return this.wrapEntity(sample.time, this.updateComponents(price, price, price, price));
        }
    
        public updateTrade(sample: Trade): IndicatorOutput {
            const price = validateSample(this.tradeComponentFunc(sample));
            return this.wrapEntity(sample.time, this.updateComponents(price, price, price, price));
        }
    }
    ✓ • 0ms

## Assistant

The code distinguishes named boundaries from the sorted chart band. I’ll check that distinction across ports and against the published listings.

## Activity

    Searched the web for site:traders.com John Ehlers Ultimate Channels And Ultimate Bands May 2024 issue 42 Ultimate Smoother April

## Activity

    Opened https://www.mesasoftware.com/papers/UltimateChannel.pdf

## Activity

    $ rg -n -i 'default|length|numstrs|count <|sqrt|theta|Math.PI|isfinite|coefficient|preview' ts/indicators/john-ehlers/ultimate-channel/{params,ultimate-channel}.ts --no-filename | head -83; rg -n 'Length|STRs|Strs|trueRange|[Mm]in\(|[Mm]ax\(|[Nn]a[Nn]|previousClose|Preview|preview|count <|Pi|Sqrt' go/indicators/johnehlers/ultimatechannel/{ultimatechannel,params}.go --no-filename | head -84; rg -n 'it\(|describe\(' ts/indicators/john-ehlers/ultimate-channel/ultimate-channel.spec.ts | tail -32; rg -n 'ultimateChannel|UltimateChannel' ts/indicators/{core,factory} -g '!*.spec.ts' | head -15
    4:    DefaultBarComponent,
    10:    DefaultQuoteComponent,
    18:    DefaultTradeComponent,
    31:    defaultParams,
    43:    defaultParams,
    52:const SQRT_TWO = Math.sqrt(2.0);
    57:    'length',
    58:    'strLength',
    59:    'numStrs',
    91:    readonly length: number;
    92:    readonly strLength: number;
    93:    readonly numStrs: number;
    106:    if (typeof value !== 'number' || !Number.isFinite(value) || value < MIN_PERIOD) {
    112:function validateNumStrs(value: unknown): number {
    113:    if (typeof value !== 'number' || !Number.isFinite(value) || value < 0.0) {
    114:        throw new Error('numStrs must be a finite number >= 0');
    137:        const angle = (SQRT_TWO * Math.PI) / period;
    156:    public preview(sample: number): number {
    158:        if (this.count < PASSTHROUGH_COUNT) {
    168:        if (!Number.isFinite(candidate)) {
    218:    public static default(): UltimateChannel {
    219:        return new UltimateChannel(defaultParams());
    241:        const length = validatePeriod(params?.length ?? 20.0, 'length');
    242:        const strLength = validatePeriod(params?.strLength ?? 20.0, 'strLength');
    243:        const numStrs = validateNumStrs(params?.numStrs ?? 1.0);
    245:        const barComp = params?.barComponent ?? DefaultBarComponent;
    246:        const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    247:        const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    258:        this.parameters = { length, strLength, numStrs };
    259:        this.centerFilter = new SmootherCore(length);
    260:        this.rangeFilter = new SmootherCore(strLength);
    267:            length,
    268:            strLength,
    269:            numStrs,
    288:    public get length(): number {
    289:        return this.parameters.length;
    292:    public get strLength(): number {
    293:        return this.parameters.strLength;
    296:    public get numStrs(): number {
    297:        return this.parameters.numStrs;
    402:        if (!Number.isFinite(trueRange)) {
    406:        const centerValue = this.centerFilter.preview(centerSample);
    407:        const strValue = this.rangeFilter.preview(trueRange);
    408:        const displacement = this.parameters.numStrs * strValue;
    411:        if (!Number.isFinite(upperValue) || !Number.isFinite(lowerValue)) {
    1:import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
    2:import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
    3:import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
    8:    /** Critical period of the center Ultimate Smoother in bars (finite real >= 1). Default: 20. */
    9:    length?: number;
    11:    /** Critical period of the true-range Ultimate Smoother in bars (finite real >= 1). Default: 20. */
    12:    strLength?: number;
    14:    /** Nonnegative channel width scale factor applied to smoothed true range (>= 0). Default: 1. */
    15:    numStrs?: number;
    17:    /** Bar component used by the center smoother in updateBar(); undefined defaults to Close. */
    20:    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    23:    /** Trade component used by updateTrade(); undefined defaults to Price. */
    29:/** Returns Ehlers' May 2024 Ultimate Channel default parameters. */
    30:export function defaultParams(): UltimateChannelParams {
    32:        length: 20,
    33:        strLength: 20,
    34:        numStrs: 1,
    45:    const length = params?.length ?? 20;
    46:    const strLength = params?.strLength ?? 20;
    47:    const numStrs = params?.numStrs ?? 1;
    48:    const barComp = params?.barComponent ?? DefaultBarComponent;
    49:    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    50:    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    52:    return `${prefix}(${formatNumber(length)}, ${formatNumber(strLength)}, ${formatNumber(numStrs)}${compSuffix})`;
    12:// Explicit zero values are NOT substituted with defaults (`NumStrs: 0`
    16:    // Length is the critical period of the center Ultimate Smoother in bars (>= 1, fractional supported). Default: 20.
    17:    Length float64
    19:    // StrLength is the critical period of the true-range Ultimate Smoother in bars (>= 1, fractional supported). Default: 20.
    20:    StrLength float64
    22:    // NumStrs scales smoothed true range to form upper and lower channel lines (>= 0). Default: 1.
    23:    NumStrs float64
    44:        Length:    20.0,
    45:        StrLength: 20.0,
    46:        NumStrs:   1.0,
    72:        formatNumber(params.Length),
    73:        formatNumber(params.StrLength),
    74:        formatNumber(params.NumStrs),
    23:    return !math.IsNaN(number) && !math.IsInf(number, 0)
    53:    nan := math.NaN()
    55:        Center:            nan,
    56:        SmoothedTrueRange: nan,
    57:        Upper:             nan,
    58:        Lower:             nan,
    74:    angle := math.Sqrt(2.0) * math.Pi / period
    95:func (f *smootherCore) preview(sample float64) (float64, error) {
    97:    if f.count < passthroughCount {
    156:    previousClose    float64
    179:    if !isFiniteFloat(source.Length) || source.Length < minPeriod {
    182:    if !isFiniteFloat(source.StrLength) || source.StrLength < minPeriod {
    183:        return nil, fmt.Errorf("%s: strLength must be finite and >= 1", invalid)
    185:    if !isFiniteFloat(source.NumStrs) || source.NumStrs < 0.0 {
    186:        return nil, fmt.Errorf("%s: numStrs must be finite and >= 0", invalid)
    222:        centerFilter:     newSmootherCore(resolved.Length),
    223:        rangeFilter:      newSmootherCore(resolved.StrLength),
    250:    s.previousClose = 0.0
    259:// Length returns the configured center Ultimate Smoother critical period.
    260:func (s *UltimateChannel) Length() float64 {
    261:    return s.params.Length
    264:// StrLength returns the configured true-range Ultimate Smoother critical period.
    265:func (s *UltimateChannel) StrLength() float64 {
    266:    return s.params.StrLength
    269:// NumStrs returns the configured channel width multiplier.
    270:func (s *UltimateChannel) NumStrs() float64 {
    271:    return s.params.NumStrs
    343:        PreviousClose:     s.previousClose,
    375:        return ChannelOutput{}, errors.New("sample values must be finite or NaN (missing sample)")
    377:    if math.IsNaN(centerSample) || math.IsNaN(closePrice) || math.IsNaN(highPrice) || math.IsNaN(lowPrice) {
    384:    var trueRange float64
    386:        trueRange = highPrice - lowPrice
    388:        trueHigh := math.Max(highPrice, s.previousClose)
    389:        trueLow := math.Min(lowPrice, s.previousClose)
    390:        trueRange = trueHigh - trueLow
    392:    if !isFiniteFloat(trueRange) {
    396:    centerValue, err := s.centerFilter.preview(centerSample)
    400:    strValue, err := s.rangeFilter.preview(trueRange)
    405:    displacement := float64(s.params.NumStrs * strValue)
    420:    s.rangeFilter.commit(trueRange, strValue)
    421:    s.previousClose = closePrice
    434:// Update feeds the next HLC observation and returns ChannelOutput, panicking on non-NaN invalid/overflowing input.
    450:    if math.IsNaN(computed.Lower) || math.IsNaN(computed.Upper) {
    182:describe('UltimateChannel', () => {
    184:        it(`matches reference fixture ${referenceCase.name}`, () => {
    204:    it('formats mnemonics, metadata, and descriptor properties accurately', () => {
    262:    it('handles gaps, negative STR overshoot, NaN passthrough, validation, reset, entities, and factory', () => {
    ts/indicators/factory/factory.ts:176:import { UltimateChannel } from '../john-ehlers/ultimate-channel/ultimate-channel.js';
    ts/indicators/factory/factory.ts:701:        case IndicatorIdentifier.UltimateChannel:
    ts/indicators/factory/factory.ts:702:            if (isEmpty(p)) return UltimateChannel.default();
    ts/indicators/factory/factory.ts:703:            return UltimateChannel.fromParams(p as any);
    ts/indicators/core/descriptors.ts:258:  [IndicatorIdentifier.UltimateChannel, desc(IndicatorIdentifier.UltimateChannel, 'John Ehlers', A.Static, I.BarInput, V.NoVolume, [
    ts/indicators/core/indicator-identifier.ts:220:    UltimateChannel = 155,
    ✓ • 0ms

## Activity

    $ sed -n '204,318p' ts/indicators/john-ehlers/ultimate-channel/ultimate-channel.spec.ts; sed -n '443,494p' go/indicators/johnehlers/ultimatechannel/ultimatechannel.go; cat notes/indicators/john-ehlers/ultimate-bands/references.bib; ls notes/indicators/john-ehlers/ultimate-bands/assets; rg -n 'ANT|input|assets/s0|bars|CSV|ohlc' notes/indicators/john-ehlers/ultimate-bands/readme.md | head -20; ls ../znote/inputs/john-ehlers/ 2>/dev/null | head -25; ls readme/indicators/tasc/2024-05*
        it('formats mnemonics, metadata, and descriptor properties accurately', () => {
            expect(ultimateChannelMnemonic()).toBe('ulch(20, 20, 1)');
            expect(ultimateChannelSmoothedTrueRangeMnemonic()).toBe('ulch-str(20, 20, 1)');
            expect(ultimateChannelUpperMnemonic()).toBe('ulch-upper(20, 20, 1)');
            expect(ultimateChannelLowerMnemonic()).toBe('ulch-lower(20, 20, 1)');
            expect(ultimateChannelBandMnemonic()).toBe('ulch-band(20, 20, 1)');
            expect(
                ultimateChannelMnemonic({
                    length: 10.5,
                    strLength: 20,
                    numStrs: -0,
                    barComponent: BarComponent.Median,
                }),
            ).toBe('ulch(10.5, 20, 0, hl/2)');
            expect(ultimateChannelMnemonic({ barComponent: BarComponent.Median })).toBe('ulch(20, 20, 1, hl/2)');
            expect(ultimateChannelMnemonic({ quoteComponent: QuoteComponent.Bid })).toBe('ulch(20, 20, 1, b)');
            expect(ultimateChannelMnemonic({ tradeComponent: TradeComponent.Volume })).toBe('ulch(20, 20, 1, v)');
            expect(
                ultimateChannelMnemonic({
                    barComponent: BarComponent.High,
                    quoteComponent: QuoteComponent.Ask,
                }),
            ).toBe('ulch(20, 20, 1, h, a)');
            expect(
                ultimateChannelMnemonic({
                    barComponent: BarComponent.Low,
                    tradeComponent: TradeComponent.Volume,
                }),
            ).toBe('ulch(20, 20, 1, l, v)');
            expect(
                ultimateChannelMnemonic({
                    quoteComponent: QuoteComponent.WeightedMid,
                    tradeComponent: TradeComponent.Volume,
                }),
            ).toBe('ulch(20, 20, 1, (bas+abs)/(bs+as), v)');
    
            const indicator = UltimateChannel.default();
            const meta = indicator.metadata();
            expect(meta.identifier).toBe(IndicatorIdentifier.UltimateChannel);
            expect(meta.mnemonic).toBe('ulch(20, 20, 1)');
            expect(meta.description).toBe('Ultimate Channel ulch(20, 20, 1)');
            expect(meta.outputs.length).toBe(5);
            expect(meta.outputs[UltimateChannelOutput.Center].shape).toBe(Shape.Scalar);
            expect(meta.outputs[UltimateChannelOutput.SmoothedTrueRange].mnemonic).toBe('ulch-str(20, 20, 1)');
            expect(meta.outputs[UltimateChannelOutput.Band].shape).toBe(Shape.Band);
    
            const descriptor = descriptorOf(IndicatorIdentifier.UltimateChannel);
            expect(descriptor).toBeDefined();
            expect(descriptor?.family).toBe('John Ehlers');
            expect(descriptor?.adaptivity).toBe(Adaptivity.Static);
            expect(descriptor?.inputRequirement).toBe(InputRequirement.BarInput);
            expect(descriptor?.volumeUsage).toBe(VolumeUsage.NoVolume);
            expect(descriptor?.outputs[0].role).toBe(Role.Smoother);
            expect(descriptor?.outputs[0].pane).toBe(Pane.Price);
            expect(descriptor?.outputs[1].role).toBe(Role.Volatility);
            expect(descriptor?.outputs[1].pane).toBe(Pane.Own);
        });
    
        it('handles gaps, negative STR overshoot, NaN passthrough, validation, reset, entities, and factory', () => {
            const gaps = UltimateChannel.default();
            expect(gaps.update(100, 101, 99)).toEqual({ center: 100, smoothedTrueRange: 2, upper: 102, lower: 98 });
            expect(gaps.update(111, 112, 110)).toEqual({ center: 111, smoothedTrueRange: 12, upper: 123, lower: 99 });
            expect(gaps.update(90, 91, 89)).toEqual({ center: 90, smoothedTrueRange: 22, upper: 112, lower: 68 });
    
            const overshoot = UltimateChannel.default();
            const timestamp = new Date('2024-05-01T00:00:00Z');
            for (let step = 0; step < 50; step += 1) {
                const bar = new Bar();
                bar.time = timestamp;
                bar.open = 100;
                bar.high = 150;
                bar.low = 50;
                bar.close = 100;
                bar.volume = 100;
                overshoot.updateBar(bar);
            }
            let sawNegativeStr = false;
            for (let step = 0; step < 80; step += 1) {
                const bar = new Bar();
                bar.time = timestamp;
                bar.open = 100;
                bar.high = 100;
                bar.low = 100;
                bar.close = 100;
                bar.volume = 100;
                const out = overshoot.updateBar(bar);
                const strVal = (out[1] as Scalar).value;
                const upperVal = (out[2] as Scalar).value;
                const lowerVal = (out[3] as Scalar).value;
                const bandOut = out[4] as Band;
                if (strVal < 0) {
                    sawNegativeStr = true;
                    expect(upperVal).toBeLessThan(lowerVal);
                    expect(bandOut.lower).toBeLessThanOrEqual(bandOut.upper);
                }
            }
            expect(sawNegativeStr).toBeTrue();
    
            expect(() => new UltimateChannel({ length: 0.5 })).toThrow();
            expect(() => new UltimateChannel({ strLength: 0 })).toThrow();
            expect(() => new UltimateChannel({ numStrs: -0.1 })).toThrow();
    
            const first = new UltimateChannel(defaultParams());
            const second = new UltimateChannel(defaultParams());
            for (let barIndex = 0; barIndex < 25; barIndex += 1) {
                first.update(data.testInput[barIndex], data.testHigh[barIndex], data.testLow[barIndex]);
                second.update(data.testInput[barIndex], data.testHigh[barIndex], data.testLow[barIndex]);
            }
    
            const missing = first.update(Number.NaN, data.testHigh[25], data.testLow[25]);
            expect(Number.isNaN(missing.center)).toBeTrue();
            expect(Number.isNaN(missing.smoothedTrueRange)).toBeTrue();
            expect(() => first.update(Number.POSITIVE_INFINITY, 105, 95)).toThrow();
            expect(() => first.update(100, 99, 98)).toThrow();
            expect(() => first.update(1e308, 1e308, -1e308)).toThrow();
    func wrapEntity(timestamp time.Time, computed ChannelOutput) core.Output {
        const outputCount = 5
        output := make([]any, outputCount)
        output[0] = entities.Scalar{Time: timestamp, Value: computed.Center}
        output[1] = entities.Scalar{Time: timestamp, Value: computed.SmoothedTrueRange}
        output[2] = entities.Scalar{Time: timestamp, Value: computed.Upper}
        output[3] = entities.Scalar{Time: timestamp, Value: computed.Lower}
        if math.IsNaN(computed.Lower) || math.IsNaN(computed.Upper) {
            output[4] = outputs.NewEmptyBand(timestamp)
        } else {
            output[4] = outputs.NewBand(timestamp, computed.Lower, computed.Upper)
        }
        return output
    }
    
    func (s *UltimateChannel) mustUpdateComponents(
        centerSample float64,
        closePrice float64,
        highPrice float64,
        lowPrice float64,
    ) ChannelOutput {
        computed, err := s.tryUpdateComponents(centerSample, closePrice, highPrice, lowPrice)
        if err != nil {
            panic(err)
        }
        return computed
    }
    
    // UpdateScalar updates the indicator given the next scalar sample.
    func (s *UltimateChannel) UpdateScalar(sample *entities.Scalar) core.Output {
        price := sample.Value
        return wrapEntity(sample.Time, s.mustUpdateComponents(price, price, price, price))
    }
    
    // UpdateBar updates the indicator given the next bar sample.
    func (s *UltimateChannel) UpdateBar(sample *entities.Bar) core.Output {
        centerSample := s.barFunc(sample)
        return wrapEntity(sample.Time, s.mustUpdateComponents(centerSample, sample.Close, sample.High, sample.Low))
    }
    
    // UpdateQuote updates the indicator given the next quote sample.
    func (s *UltimateChannel) UpdateQuote(sample *entities.Quote) core.Output {
        price := s.quoteFunc(sample)
        return wrapEntity(sample.Time, s.mustUpdateComponents(price, price, price, price))
    }
    
    // UpdateTrade updates the indicator given the next trade sample.
    func (s *UltimateChannel) UpdateTrade(sample *entities.Trade) core.Output {
        price := s.tradeFunc(sample)
        return wrapEntity(sample.Time, s.mustUpdateComponents(price, price, price, price))
    }
    @misc{ehlers2024mesaUltimateChannelBands,
      author       = {Ehlers, John},
      title        = {Ultimate Channel and Ultimate Bands},
      howpublished = {MESA Software},
      url          = {https://www.mesasoftware.com/papers/UltimateChannel.pdf},
      urldate      = {2026-12-31},
      note         = {Undated author manuscript. Code Listings 1--2, Figure 2 and Use and Application}
    }
    
    @misc{ehlers2024mesaUltimateSmoother,
      author       = {Ehlers, John},
      title        = {The Ultimate Smoother},
      howpublished = {MESA Software},
      url          = {https://www.mesasoftware.com/papers/UltimateSmoother.pdf},
      urldate      = {2026-12-31},
      note         = {Undated author manuscript. Code Listings 3 and 5}
    }
    
    @article{ehlers2024ultimateChannelsBands,
      author  = {Ehlers, John F.},
      title   = {Ultimate Channels and Ultimate Bands},
      journal = {Technical Analysis of Stocks \& Commodities},
      year    = {2024},
      month   = may,
      volume  = {42},
      number  = {5},
      pages   = {8--11},
      url     = {https://store.traders.com/stcov428ulch.html},
      urldate = {2026-12-31},
      note    = {Publisher pagination for item V42C05\_791EHLE; the supplied transcription starts at page 9}
    }
    
    @article{ehlers2024ultimateSmoother,
      author  = {Ehlers, John F.},
      title   = {The Ultimate Smoother},
      journal = {Technical Analysis of Stocks \& Commodities},
      year    = {2024},
      month   = apr,
      volume  = {42},
      number  = {4},
      pages   = {8--15},
      url     = {https://store.traders.com/stcov428ulsm.html},
      urldate = {2026-12-31}
    }
    
    @article{tradersTips2024may,
      author  = {{Technical Analysis, Inc.}},
      title   = {Traders' Tips},
      journal = {Technical Analysis of Stocks \& Commodities},
      year    = {2024},
      month   = may,
      volume  = {42},
      number  = {5},
      pages   = {42--48},
      url     = {https://store.traders.com/stcov424trti4.html},
      urldate = {2026-12-31},
      note    = {Accompanying code: {TradeStation} Ultimate Bands and {TradingView} Pine Script v5, consulted in the archived May listings}
    }
    amplitude-change.csv
    bands-construction.svg
    impulse.csv
    measure.py
    ramp-reversal.csv
    ramp-reversal.json
    residual-window.svg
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
    s06.html
    s06.json
    s06.svg
    s07.html
    s07.json
    s07.svg
    s08.html
    s08.json
    s08.svg
    s09.html
    s09.json
    s09.svg
    signals.cjs
    step-up.csv
    step-up.json
    tone-64.csv
    tone-8.csv
    3:Ultimate Bands measure how far a price series has been straying from its [Ultimate Smoother](../ultimate-smoother/readme.md). The center follows the smoother. The upper and lower boundaries sit an equal distance above and below it, normally a multiple of the root mean square (RMS) of recent tracking errors. All four quantities have the units of the input.
    9:Ehlers (2024b) introduced the Ultimate Smoother in April 2024 as a way to reduce the delay introduced by smoothing. Instead of averaging the input directly, the filter subtracts an estimate of its rapidly changing component. In May, Ehlers (2024a) applied this construction to two price envelopes. The distinction between them lies in what sets their width.
    20:![ANT price falls sharply after 09:30. The center turns upward while the tracking-error scale is still increasing.](assets/s01.svg)
    22:*Figure 1. ANT one-minute trade prices, December 11, 2026, 09:15–16:15 on the supplied local clock. The green center and dashed boundaries use length 20 and multiplier 1. The lower pane shows residual RMS in price units. Gray bars show volume, which the calculation ignores.* [Interactive chart](assets/s01.html)
    57:![The three centers track the morning turn differently, while the 40-sample RMS peaks later than the shorter two.](assets/s03.svg)
    59:*Figure 3. Same 421 ANT observations as Figure 1. Centers above and RMS below for 10 (short dashes), 20 (solid) and 40 (long dashes) samples. The multiplier is 1. The synthetic comparisons use the same line styles.* [Interactive chart](assets/s03.html)
    71:![At 13:47 and 13:54 price passes the one-RMS lower boundary but remains above the two-RMS boundary.](assets/s04.svg)
    73:*Figure 4. ANT, 13:40–14:05, from the same calculation window. The three pairs lie 0.5 (short dashes), 1 (solid) and 2 (long dashes) RMS units from one 20-sample center. The lower pane is common to all three.* [Interactive chart](assets/s04.html)
    97:For $t=0,1,2$, set $M_t=x_t$. Store the input and output histories even on these pass-through samples. From $t=3$ onward use
    106:The last two terms feed past **centers** back into the calculation. The preceding three terms use raw prices. This is the combined form of the subtraction described in [Appendix A](#appendix-a-the-residual-and-a-periodic-input). The implementation uses full-precision constants in place of the printed 1.414 and 3.14159 and converts the degree-based cosine to radians (Ehlers, n.d.-b, Code Listing 5).
    110:Record the error $e_t=x_t-M_t$ before advancing to the next input. At $t\ge N-1$, sum the newest square and the preceding $N-1$ squares:
    130:### Availability and exceptional inputs
    134:A missing value (`NaN`) returns unavailable outputs without advancing either history. Infinite inputs and arithmetic overflow are errors. Reset clears the histories and stored scale. Appending samples does not revise earlier results, but starting the calculation with different prehistory can change them.
    142:![The three centers overshoot 110 by similar amounts at different times. The RMS falls abruptly when the initial error leaves each window.](assets/s02.svg)
    144:*Figure 6. Permanent step, with centers above and RMS below. The display enlarges the transition; measurements include all 256 post-step samples. Dates on all synthetic charts label observations, not market sessions.* [Interactive chart](assets/s02.html)
    152:The center responds at offset zero in all cases. Overshoot is the excess above 110 divided by the ten-unit step, not by the final price. Settling begins at the first offset after which the center stays within 110 ± 0.2 through offset 255. All three centers subsequently dip to about 109.91 after their peaks. This damped movement comes from the recursive filter; the input never falls below 110 after the jump.
    158:![The isolated spike is gone after one sample. Elevated RMS persists for about one window, with the shortest window producing the highest peak.](assets/s05.svg)
    160:*Figure 7. One sample at 110 at index 128, with 128 samples at 100 before it and 255 at 100 after it. Same lengths, multiplier and units as Figure 6.* [Interactive chart](assets/s05.html)
    166:![A larger oscillation about an unchanged mean raises the residual scale to a lasting new level instead of producing a single pulse.](assets/s06.svg)
    168:*Figure 8. An eight-sample sine wave about 100 changes amplitude from 1 to 4 at index 512. The change is at a zero crossing; the first different price occurs at 513. All 1,024 samples form one continuous run.* [Interactive chart](assets/s06.html)
    1992-mesa-and-trading-market-cycles
    2001-rocket-science-for-traders
    2004-cybernetic-analysis-for-stocks-and-futures
    2013-cycle-analytics-for-traders
    indicators.md
    prepared-for-conversion
    rocket-science-made-easy
    tasc
    validation-guide.md
    ls: cannot access 'readme/indicators/tasc/2024-05*': No such file or directory
    ✗ (2) • 0ms

## Activity

    $ cat notes/indicators/john-ehlers/ultimate-bands/references.bib; cat notes/indicators/shared/skills/indicator-description/references/indicator-study.md | head -55; ls ../znote/inputs/john-ehlers/tasc/2024-05*; ls ../znote/inputs/john-ehlers/prepared-for-conversion/ultimate-channel; rg -n 'UltimateChannel|ultimateChannel' go/indicators/core/identifier.go; rg --files | rg -i '(ohlcv?|\.csv(\.gz)?$)' | rg -v '(performance|daycount|laptop|assets/)' | head -60
    @misc{ehlers2024mesaUltimateChannelBands,
      author       = {Ehlers, John},
      title        = {Ultimate Channel and Ultimate Bands},
      howpublished = {MESA Software},
      url          = {https://www.mesasoftware.com/papers/UltimateChannel.pdf},
      urldate      = {2026-12-31},
      note         = {Undated author manuscript. Code Listings 1--2, Figure 2 and Use and Application}
    }
    
    @misc{ehlers2024mesaUltimateSmoother,
      author       = {Ehlers, John},
      title        = {The Ultimate Smoother},
      howpublished = {MESA Software},
      url          = {https://www.mesasoftware.com/papers/UltimateSmoother.pdf},
      urldate      = {2026-12-31},
      note         = {Undated author manuscript. Code Listings 3 and 5}
    }
    
    @article{ehlers2024ultimateChannelsBands,
      author  = {Ehlers, John F.},
      title   = {Ultimate Channels and Ultimate Bands},
      journal = {Technical Analysis of Stocks \& Commodities},
      year    = {2024},
      month   = may,
      volume  = {42},
      number  = {5},
      pages   = {8--11},
      url     = {https://store.traders.com/stcov428ulch.html},
      urldate = {2026-12-31},
      note    = {Publisher pagination for item V42C05\_791EHLE; the supplied transcription starts at page 9}
    }
    
    @article{ehlers2024ultimateSmoother,
      author  = {Ehlers, John F.},
      title   = {The Ultimate Smoother},
      journal = {Technical Analysis of Stocks \& Commodities},
      year    = {2024},
      month   = apr,
      volume  = {42},
      number  = {4},
      pages   = {8--15},
      url     = {https://store.traders.com/stcov428ulsm.html},
      urldate = {2026-12-31}
    }
    
    @article{tradersTips2024may,
      author  = {{Technical Analysis, Inc.}},
      title   = {Traders' Tips},
      journal = {Technical Analysis of Stocks \& Commodities},
      year    = {2024},
      month   = may,
      volume  = {42},
      number  = {5},
      pages   = {42--48},
      url     = {https://store.traders.com/stcov424trti4.html},
      urldate = {2026-12-31},
      note    = {Accompanying code: {TradeStation} Ultimate Bands and {TradingView} Pine Script v5, consulted in the archived May listings}
    }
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
    assets
    content.md
    mesa
    tips
    __pycache__
    description.md
    test_testdata.py
    test_ultimate_channel.py
    testdata.rs
    testdata.ts
    testdata.zig
    testdata_test.go
    ultimate-channel.py
    230:    // UltimateChannel identifies Ehlers' Ultimate Channel (ULCH) indicator.
    231:    UltimateChannel Identifier = 156
    795:    ultimateChannel                                = "ultimateChannel"
    1117:    case UltimateChannel:
    1118:        return ultimateChannel
    1610:    case ultimateChannel:
    1611:        *i = UltimateChannel
    go/candlestickpatterns/core/ohlc.go
    rs/src/candlestick_patterns/core/ohlc.rs
    external/r-tests/test_results.initial.csv
    external/braverock/data/managers.csv
    external/braverock/data/edhec.csv
    external/braverock/data/portfolio_bacon.csv
    notes/indicators/shared/data/ant.csv
    zig/src/candlestick_patterns/core/ohlc.zig
    ✓ • 12ms

## Activity

    Opened https://store.traders.com/stcov428ulch.html

## Activity

    Searched the web for "Ultimate Channels And Ultimate Bands" Ehlers 2024 Traders.com

## Activity

    Opened https://technical.traders.com/traderstips/articles/ultimate-channels-and-ultimate-bands-0000008478/

## Reasoning

I'm thinking I need to allocate some time effectively while making sure to stick to a solid plan. A decisive source for market study is essential, so I'll check my workbook.

## Activity

    $ for file in py/indicators/john_ehlers/ultimate_channel/ultimate_channel.py rs/src/indicators/john_ehlers/ultimate_channel/ultimate_channel.rs zig/src/indicators/john_ehlers/ultimate_channel/ultimate_channel.zig; do echo $file; rg -n 'previous_close|true_range =|\.min\(|min\(|@min|\.max\(|max\(|@max|[Pp]ass[Tt]|PASSTHROUGH|passthrough|angle =|self.count <|self.count >=|\.commit\(|is_nan\(|isnan\(|isNan\(' "$file" | head -32; done; sed -n '448,487p' go/indicators/johnehlers/ultimatechannel/ultimatechannel.go; ls -l ../znote/inputs/john-ehlers/tasc/2024-05*/tips/*.xlsm; head -56 ../znote/inputs/john-ehlers/tasc/2024-05*/content.md; head -14 notes/indicators/shared/skills/indicator-description/references/illustration-planning.md; head -14 ts/indicators/john-ehlers/ultimate-channel/testdata.ts
    py/indicators/john_ehlers/ultimate_channel/ultimate_channel.py
    46:PASSTHROUGH_COUNT: int = 3
    73:    previous_close: Optional[float]
    133:        angle = SQRT_TWO * PI / period
    157:        if self.count < PASSTHROUGH_COUNT:
    270:        self._previous_close: Optional[float] = None
    289:        self._previous_close = None
    340:            self._previous_close,
    387:            math.isnan(center_price)
    388:            or math.isnan(close_price)
    389:            or math.isnan(high_price)
    390:            or math.isnan(low_price)
    397:        if self._previous_close is None:
    398:            true_range = high_price - low_price
    400:            true_high = max(high_price, self._previous_close)
    401:            true_low = min(low_price, self._previous_close)
    402:            true_range = true_high - true_low
    416:        self._center_filter.commit(center_price, center_value)
    417:        self._range_filter.commit(true_range, str_value)
    418:        self._previous_close = close_price
    428:        if math.isnan(computed.lower) or math.isnan(computed.upper):
    rs/src/indicators/john_ehlers/ultimate_channel/ultimate_channel.rs
    22:const PASSTHROUGH_COUNT: usize = 3;
    162:    pub previous_close: Option<f64>,
    198:        let angle = (2.0_f64.sqrt() * std::f64::consts::PI) / period;
    225:        let candidate = if self.count < PASSTHROUGH_COUNT {
    267:    previous_close: Option<f64>,
    350:            previous_close: None,
    370:        self.previous_close = None;
    421:            previous_close: self.previous_close,
    445:        if center_sample.is_nan()
    446:            || close_price.is_nan()
    447:            || high_price.is_nan()
    448:            || low_price.is_nan()
    456:        let true_range = match self.previous_close {
    458:            Some(prior_close) => high_price.max(prior_close) - low_price.min(prior_close),
    480:        self.center_filter.commit(center_sample, center_value);
    481:        self.range_filter.commit(true_range, str_valueue);
    482:        self.previous_close = Some(close_price);
    518:    let band_item = if computed.lower.is_nan() || computed.upper.is_nan() {
    590:            if want.is_nan() {
    592:                    got.is_nan(),
    597:                    !got.is_nan(),
    874:        assert!(missing.center.is_nan() && missing.smoothed_true_range.is_nan());
    zig/src/indicators/john_ehlers/ultimate_channel/ultimate_channel.zig
    31:pub const passthrough_count: usize = 3;
    39:    smoothed_true_range = 2,
    146:    previous_close: ?f64,
    161:        .smoothed_true_range = nan,
    178:        const angle = (@sqrt(2.0) * math.pi) / period;
    196:        const candidate: f64 = if (self.count < passthrough_count)
    237:    previous_close: ?f64 = null,
    240:        .smoothed_true_range = math.nan(f64),
    381:        self.previous_close = null;
    441:            .previous_close = self.previous_close,
    443:            .smoothed_true_range = self.range_filter.snapshot(),
    492:        if (math.isNan(center_sample) or math.isNan(close_price) or math.isNan(high_price) or math.isNan(low_price)) {
    499:        const true_range: f64 = if (self.previous_close) |prior_close|
    500:            @max(high_price, prior_close) - @min(low_price, prior_close)
    519:            .smoothed_true_range = str_value,
    524:        self.center_filter.commit(center_sample, center_value);
    525:        self.range_filter.commit(true_range, str_value);
    526:        self.previous_close = close_price;
    556:        if (math.isNan(computed.lower) or math.isNan(computed.upper)) {
    603:    if (math.isNan(expected)) {
    604:        try testing.expect(math.isNan(actual));
    708:    try testing.expectEqual(ChannelOutput{ .center = 100, .smoothed_true_range = 2, .upper = 102, .lower = 98 }, gaps.update(100, 101, 99));
    709:    try testing.expectEqual(ChannelOutput{ .center = 111, .smoothed_true_range = 12, .upper = 123, .lower = 99 }, gaps.update(111, 112, 110));
    710:    try testing.expectEqual(ChannelOutput{ .center = 90, .smoothed_true_range = 22, .upper = 112, .lower = 68 }, gaps.update(90, 91, 89));
    744:    try testing.expect(math.isNan(missing.center));
    745:    try testing.expect(math.isNan(missing.smoothed_true_range));
        output[2] = entities.Scalar{Time: timestamp, Value: computed.Upper}
        output[3] = entities.Scalar{Time: timestamp, Value: computed.Lower}
        if math.IsNaN(computed.Lower) || math.IsNaN(computed.Upper) {
            output[4] = outputs.NewEmptyBand(timestamp)
        } else {
            output[4] = outputs.NewBand(timestamp, computed.Lower, computed.Upper)
        }
        return output
    }
    
    func (s *UltimateChannel) mustUpdateComponents(
        centerSample float64,
        closePrice float64,
        highPrice float64,
        lowPrice float64,
    ) ChannelOutput {
        computed, err := s.tryUpdateComponents(centerSample, closePrice, highPrice, lowPrice)
        if err != nil {
            panic(err)
        }
        return computed
    }
    
    // UpdateScalar updates the indicator given the next scalar sample.
    func (s *UltimateChannel) UpdateScalar(sample *entities.Scalar) core.Output {
        price := sample.Value
        return wrapEntity(sample.Time, s.mustUpdateComponents(price, price, price, price))
    }
    
    // UpdateBar updates the indicator given the next bar sample.
    func (s *UltimateChannel) UpdateBar(sample *entities.Bar) core.Output {
        centerSample := s.barFunc(sample)
        return wrapEntity(sample.Time, s.mustUpdateComponents(centerSample, sample.Close, sample.High, sample.Low))
    }
    
    // UpdateQuote updates the indicator given the next quote sample.
    func (s *UltimateChannel) UpdateQuote(sample *entities.Quote) core.Output {
        price := s.quoteFunc(sample)
        return wrapEntity(sample.Time, s.mustUpdateComponents(price, price, price, price))
    }
    -rw-r--r-- 1 dev dev 2900730 Jun 15  2026 ../znote/inputs/john-ehlers/tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/EhlersUltimateChannelsAndBands.xlsm
    # Ultimate Channels And Ultimate Bands
    
    - **Author:** John F. Ehlers
    - **Publication:** Technical Analysis of STOCKS & COMMODITIES, Volume 42, May 2024, pp. 9--11
    - **Article URL:** [Article PDF](https://technical.traders.com/archive/article.asp?file=\V42\C05\791EHLE.pdf)
    - **Traders' Tips URL:** [Traders' Tips, May 2024](https://www.traders.com/Documentation/FEEDbk_docs/2024/05/TradersTips.html)
    
    ---
    
    ## Digital Signal Processing: Getting The Lag Out Of Two Classic Indicators
    
    Last time, we introduced an advancement in quantitative analysis for smoothing data with less lag: a new filter called the UltimateSmoother. Here, we show you how you can put it to use in your indicators.
    
    A key element in the construction of Keltner channels and Bollinger Bands is the use of moving averages to determine the nominal center of their ranges. Use of moving averages in the indicators introduces lag, and lag leads to delayed entry and exit signals.
    
    In my April 2024 article in this magazine I presented the UltimateSmoother technique I developed. In that article, I described its advantages for smoothing data with less lag and I detailed its construction.
    
    In this article, I explore the use of the UltimateSmoother, instead of using moving averages, to mitigate indicator lag.
    
    ## Ultimate Channel
    
    The Keltner channel uses an exponential moving average (EMA) to determine the center of the channel and average true range (ATR) to establish the width of the channel. The ATR has lag due to averaging as well as the lag due to the EMA. With reference to the code listing in the sidebar "The Ultimate Channel Indicator, In EasyLanguage," both averages are replaced with UltimateSmoothers.
    
    The true high (TH) is the close of the previous bar if it is higher than the high of the current bar, otherwise it is the high of the current bar. Similarly, the true low (TL) is the close of the previous bar if it is lower than the low of the current bar, otherwise it is the low of the current bar. The true range is the difference between the true high and the true low.
    
    Rather than compute the ATR, the code mitigates lag by computing the smooth true range (STR) using the UltimateSmoother function. For flexibility, the length of the data used to compute the STR is an input variable. The upper channel value is computed as the UltimateSmoother of closes plus the STR times the input multiplier. Similarly, the lower channel value is computed as the UltimateSmoother of closes minus the STR times the input multiplier.
    
    An example of the ultimate channel indicator is shown in Figure 1, where both length and STRLength are set to 20 and the NumSTRs is set to 1. Clearly, the channel has nearly zero lag. The channel limits can be smoothed by increasing the input length parameter. Doing this will modestly increase the indicator lag.
    
    ![Figure 1: Ultimate Channel](assets/figure-01.png)
    **FIGURE 1: ULTIMATE CHANNEL.** The ultimate channel indicator has minimum lag (less lag than the Keltner channel, not shown here).
    
    ## Ultimate Bands
    
    Bollinger Bands use a simple moving average to determine the center of the band and the standard deviations from it to establish the indicator band. Both increase the lag of the indicator. With reference to the code listing in the sidebar "The Ultimate Band Indicator, In EasyLanguage," both averages are replaced with UltimateSmoothers.
    
    Smooth is the center of the indicator band. It is computed using the UltimateSmoother function. The deviation at each data sample is the difference between smooth and the close at that data point. The standard deviation (SD) is computed as the square root of the average of the squares of the individual deviations. The bands are computed as smooth plus or minus the input variable NumSDs times the SDs.
    
    An example of the ultimate band indicator is shown in Figure 2, where the length is set to 20 and the NumSDs is set to 1. Clearly, the indicator band has nearly zero lag. The band limits can be smoothed by increasing the input length parameter. Doing this will modestly increase the indicator lag. Interestingly, the ultimate band indicator does not differ from the ultimate channel indicator in any major fashion.
    
    ![Figure 2: Ultimate Band](assets/figure-02.png)
    **FIGURE 2: ULTIMATE BAND.** The ultimate band also has minimum lag (less lag than Bollinger Bands, not shown here).
    
    ## Use And Application
    
    The ultimate channel and ultimate band indicators can be used about the same way Keltner channels and Bollinger Bands are used to interpret price action. There is sufficient variation in the indicator displays over a wide range of instruments through the use of the input variables to make the indicators be a useful addition to your technical trading library. The main difference is that indicator lag is greatly reduced compared to the standard indicators.
    
    A simple trading strategy is to hold a position in the direction of the UltimateSmoother and exit that position when the price pops outside the channel or band in the opposite direction. This is basically a trend-following strategy with an automatic following stop.
    
    ## The Ultimate Channel Indicator, In EasyLanguage
    
    ```easylanguage
    {
    Ultimate Channel
    (c) 2024 John F. Ehlers
    }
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
    export const testInput: number[] = [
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
        123.120000, 122.560000, 124.620000, 129.250000, 131.000000, 132.250000, 131.000000, 132.810000, 134.000000, 137.380000,
    ✓ • 0ms

## Activity

    $ base=../znote/inputs/john-ehlers/tasc; head -27 $base/2024-05*/content.md; sed -n '57,86p' $base/2024-05*/content.md; head -42 $base/2024-05*/mesa/content.md; ls -l $base/2024-05*/tips/*.xlsm; rg -n -i 'excel|SPY|daily|MSFT|symbol' $base/2024-05*/tips/tips.md | tail -16; cat $base/2024-05*/tips/tradestation-ultimate-channel.els; rg -n 'Code Listing 5|CurrentBar|1\.414|3\.14159' $base/2024-04*/mesa/content.md | tail -12; head -7 notes/indicators/shared/data/ant.csv; rg -n '91\.5.*94\.815' go/cmd/icalc | head; ls -al notes/indicators/shared/data
    # Ultimate Channels And Ultimate Bands
    
    - **Author:** John F. Ehlers
    - **Publication:** Technical Analysis of STOCKS & COMMODITIES, Volume 42, May 2024, pp. 9--11
    - **Article URL:** [Article PDF](https://technical.traders.com/archive/article.asp?file=\V42\C05\791EHLE.pdf)
    - **Traders' Tips URL:** [Traders' Tips, May 2024](https://www.traders.com/Documentation/FEEDbk_docs/2024/05/TradersTips.html)
    
    ---
    
    ## Digital Signal Processing: Getting The Lag Out Of Two Classic Indicators
    
    Last time, we introduced an advancement in quantitative analysis for smoothing data with less lag: a new filter called the UltimateSmoother. Here, we show you how you can put it to use in your indicators.
    
    A key element in the construction of Keltner channels and Bollinger Bands is the use of moving averages to determine the nominal center of their ranges. Use of moving averages in the indicators introduces lag, and lag leads to delayed entry and exit signals.
    
    In my April 2024 article in this magazine I presented the UltimateSmoother technique I developed. In that article, I described its advantages for smoothing data with less lag and I detailed its construction.
    
    In this article, I explore the use of the UltimateSmoother, instead of using moving averages, to mitigate indicator lag.
    
    ## Ultimate Channel
    
    The Keltner channel uses an exponential moving average (EMA) to determine the center of the channel and average true range (ATR) to establish the width of the channel. The ATR has lag due to averaging as well as the lag due to the EMA. With reference to the code listing in the sidebar "The Ultimate Channel Indicator, In EasyLanguage," both averages are replaced with UltimateSmoothers.
    
    The true high (TH) is the close of the previous bar if it is higher than the high of the current bar, otherwise it is the high of the current bar. Similarly, the true low (TL) is the close of the previous bar if it is lower than the low of the current bar, otherwise it is the low of the current bar. The true range is the difference between the true high and the true low.
    
    Rather than compute the ATR, the code mitigates lag by computing the smooth true range (STR) using the UltimateSmoother function. For flexibility, the length of the data used to compute the STR is an input variable. The upper channel value is computed as the UltimateSmoother of closes plus the STR times the input multiplier. Similarly, the lower channel value is computed as the UltimateSmoother of closes minus the STR times the input multiplier.
    
    
    Inputs:
        STRLength(20),
        Length(20),
        NumSTRs(1);
    
    Vars:
        TH(0),
        TL(0),
        ROC(0),
        STR(0),
        UpperChnl(0),
        LowerChnl(0);
    
    If Close[1] > High Then TH = Close[1] Else TH = High;
    If Close[1] < Low Then TL = Close[1] Else TL = Low;
    STR = $UltimateSmoother(TH - TL, STRLength);
    UpperChnl = $UltimateSmoother(Close, Length) + NumSTRs*STR;
    LowerChnl = $UltimateSmoother(Close, Length) - NumSTRs*STR;
    Plot1(UpperChnl, "", Blue, 4, 4);
    Plot2(LowerChnl, "", Blue, 4, 4);
    ```
    
    ## The Ultimate Band Indicator, In EasyLanguage
    
    ```easylanguage
    {
    Ultimate Bands
    (c) 2024 John F. Ehlers
    }
    # Ultimate Channel and Ultimate Bands
    
    **By John Ehlers**
    
    - **Downloaded from:** [Mesa Software — Ultimate Channel](https://www.mesasoftware.com/papers/UltimateChannel.pdf)
    
    ---
    
    A key element in the construction of Keltner Channels and Bollinger Bands is the use of moving averages to determine the nominal center of their ranges. Use of moving averages in the indicators introduces lag, and lag leads to delayed entry and exit signals. In this article I explore the use of the Ultimate Smoother[^1] instead of moving averages to mitigate indicator lag.
    
    ## Ultimate Channel
    
    The Keltner Channel uses an Exponential Moving Average (EMA) to determine the center of the channel and Average True Range (ATR) to establish the width of the channel. The ATR has lag due to averaging as well as the lag due to the EMA. With reference to Code Listing 1, both averages are replaced with Ultimate Smoothers.
    
    The True High (TH) is the Close of the previous bar if it is higher than the High of the current bar, otherwise it is the High of the current bar. Similarly, the True Low (TL) is the close of the previous bar if it is lower than the Low of the current bar, otherwise it is the Low of the current bar. The True Range is the difference between the True High and the True Low. Rather than compute the ATR, the code mitigates lag by computing the Smooth True Range (STR) using the UltimateSmoother Function. For flexibility the length of the data used to compute the STR is an input variable. The Upper Channel value is computed as the UltimateSmoother of Closes plus the STR times the input multiplier. Similarly, the Lower Channel value is computed as the UltimateSmoother of Closes minus the STR times the input multiplier.
    
    An example Ultimate Channel indicator is shown in Figure 1, where both Length and STRLength is set to 20 and the NumSTRs is set to 1. Clearly, the channel has nearly zero lag. The channel limits can be smoothed by increasing the input Length parameter. Doing this will moderately increase the indicator lag.
    
    ![Figure 1: Ultimate Channel](assets/fig-01.png)
    **Figure 1. The Ultimate Channel Indicator Has Minimal Lag Compared to a Keltner Channel**
    
    ## Ultimate Bands
    
    Bollinger Bands use a Simple Moving Average to determine the center of the Band and the Standard Deviations from it to establish the indicator band. Both increase the lag of the indicator. With reference to Code Listing 2, both averages are replaced with Ultimate Smoothers.
    
    Smooth is the center of the indicator band, and is computed using the Ultimate Smoother Function. The deviation at each data sample is the difference between Smooth and the Close at that data point. The Standard Deviation (SD) is computed as the square root of the average of the squares of the individual deviations. The bands are computed as Smooth plus or minus the input variable NumSDs times the SDs.
    
    An example Ultimate Band indicator is shown in Figure 2, where the Length is set to 20 and the NumSDs is set to 1. Clearly, the indicator band has nearly zero lag. The band limits can be smoothed by increasing the input Length parameter. Doing this will moderately increase the indicator lag. Interestingly, the Ultimate Band indicator does not differ from the Ultimate Channel indicator in any major fashion.
    
    ![Figure 2: Ultimate Bands](assets/fig-02.png)
    **Figure 2. The Ultimate Band Also Has Minimum Lag Compared to Bollinger Bands**
    
    ## Use and Application
    
    The Ultimate Channel and Ultimate Band indicators can be used about the same way Keltner Channels and Bollinger Bands are used to interpret price action. There is sufficient variation in the indicator displays over a wide range of instruments through the use of the input variables to make the indicators be a useful addition to your technical trading library. The main difference is that indicator lag is greatly reduced compared to the standard indicators.
    
    A simple trading strategy is to hold a position in the direction of the Ultimate Smoother and exit that position when the price pops outside the channel or band in the opposite direction. This is basically a trend following strategy with an automatic following stop.
    
    ---
    
    ## Code Listing 1. EasyLanguage Code for the Ultimate Channel Indicator
    
    -rw-r--r-- 1 dev dev 2900730 Jun 15  2026 ../znote/inputs/john-ehlers/tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/EhlersUltimateChannelsAndBands.xlsm
    147:**FIGURE 1: TRADESTATION.** This TradeStation daily chart of the continuous emini S&P (@ES) demonstrates the ultimate channel indicator applied.
    150:**FIGURE 2: TRADESTATION.** This TradeStation daily chart of the continuous emini S&P (@ES) demonstrates the ultimate bands indicator applied.
    179:**FIGURE 4: WEALTH-LAB.** Here you can see some sample trades taken by the system applied to a daily chart of ES=F (emini S&P 500 continuous futures contract). Data provided by Yahoo! Finance.
    300:**FIGURE 7: TRADINGVIEW.** The ultimate channel indicator (top) and band indicator (bottom) is applied here to a daily chart of the emini S&P 500 futures contract.
    351:    BarSize:    Daily
    490:## Microsoft Excel: May 2024
    496:![Figure 13: Excel Ultimate Channel](assets/TT-Excel1.gif)
    497:**FIGURE 13: EXCEL.** This chart demonstrates John Ehlers' ultimate channel indicator.
    501:![Figure 14: Excel Ultimate Bands](assets/TT-Excel2.gif)
    502:**FIGURE 14: EXCEL.** This chart demonstrates John Ehlers' ultimate bands indicator.
    510:- Right-click on the [Excel file link](https://www.traders.com/Documentation/FEEDbk_docs/2024/05/images/code/EhlersUltimateChannelsAndBands.xlsm), then
    513:--Ron McAllister, Excel and VBA programmer, [rpmac_xltt@sprynet.com](mailto:rpmac_xltt@sprynet.com)
    {
        TASC MAY 2024
        Ultimate Channel
        (c) 2024 John F. Ehlers
    }
    
    inputs:
        STRLength( 20 ),
        Length( 20 ),
        NumSTRs( 1 );
    
    variables:
        TH( 0 ),
        TL( 0 ),
        ROC( 0 ),
        STR( 0 ),
        UpperChnl( 0 ),
        LowerChnl( 0 );
    
    if Close[1] > High then
        TH = Close[1]
    else
        TH = High;
    
    if Close[1] < Low then
        TL = Close[1]
    else
        TL = Low;
    
    STR = $UltimateSmoother(TH - TL, STRLength);
    
    UpperChnl = $UltimateSmoother(Close, Length)
     + NumSTRs * STR;
    
    LowerChnl = $UltimateSmoother(Close, Length)
     - NumSTRs * STR;
    
    Plot1(UpperChnl, "Upper Channel");
    Plot2(LowerChnl, "Lower Channel");
    70:This transfer function is translated to EasyLanguage code in Code Listing 5. Code Listing 5 is the Ultimate Smoother written as a function.
    108:a1 = expvalue(-1.414*3.14159 / Period);
    109:b1 = 2*a1*Cosine(1.414*180 / Period);
    114:If CurrentBar >= 4 Then
    157:a1 = expvalue(-1.414*3.14159 / Period);
    158:b1 = 2*a1*Cosine(1.414*180 / Period);
    163:If CurrentBar >= 4 Then
    190:## Code Listing 5. EasyLanguage Function for the UltimateSmoother
    209:a1 = expvalue(-1.414*3.14159 / Period);
    210:b1 = 2*a1*Cosine(1.414*180 / Period);
    215:If CurrentBar >= 4 Then
    218:If CurrentBar < 4 Then US = Price;
    2026-11-24 04:00;85.11;81518.42554499999
    2026-11-24 04:01;84.93;156138.434709
    2026-11-24 04:02;84.75;5672.846378
    2026-11-24 04:03;84.8086;13476.205041000001
    2026-11-24 04:04;85.07;7860.395739
    2026-11-24 04:05;84.996;5984.0614909999995
    2026-11-24 04:06;85.02;8537.483647000001
    go/cmd/icalc/main.go:240:        91.5, 94.815, 94.375, 95.095, 93.78, 94.625, 92.53, 92.75, 90.315, 92.47,
    go/cmd/icalc/output.txt:5419:Bar[  1] 2020-01-03  O=91.5000 H=94.9400 L=91.4050 C=94.8150 V=4955900
    total 544
    drwxr-xr-x 2 dev dev   4096 Dec 26 21:01 .
    drwxr-xr-x 5 dev dev   4096 Dec 29 21:23 ..
    -rw-r--r-- 1 dev dev   1541 Dec 25 21:14 ant-settings.json
    -rw-r--r-- 1 dev dev 544238 Dec 12 13:29 ant.csv
    ✓ • 0ms

## Reasoning

I’m looking to focus on aggregating the ANT data into 15-minute bars based on the 1-minute close observations. It seems essential to inspect the workbook's metadata for accuracy.

## Activity

    $ python3 - <<'PY'
        from zipfile import ZipFile
        from glob import glob
        from xml.etree import ElementTree as ET
        with ZipFile(glob('../znote/inputs/john-ehlers/tasc/2024-05*/tips/*.xlsm')[0]) as archive:
            print([sheet.get('name') for sheet in ET.fromstring(archive.read('xl/workbook.xml')).findall('.//{*}sheet')]);strings = [''.join(node.itertext()) for node in ET.fromstring(archive.read('xl/sharedStrings.xml'))];print([string[:70] for string in strings[:32]])
            for path in sorted(archive.namelist()):
                if not path.startswith('xl/worksheets/sheet') or not path.endswith('xml'):continue
                rows=ET.fromstring(archive.read(path)).findall('.//{*}row'); print(path,len(rows));
                for row in rows[:6]:
                    values=[cell.findtext('{*}v') if cell.get('t')!='s' else strings[int(cell.findtext('{*}v'))] for cell in row.findall('{*}c')[:9]];print(str(values)[:128])
        PY
        sed -n '409,410p' readme/indicators/john-ehlers/ultimate-channel/description.md; cat notes/indicators/shared/skills/indicator-description/recipes/step-up.json; rg -n -i 'ultimate.?channel' {go,py,rs/src,zig/src}/indicators/{factory,core} | cut -c1-130 | head -38
    ['Notes', 'InputPriceData', 'CalculationsAndCharts', 'Follow']
    ['RelRow', 'Date', 'Volume', 'Open', 'High', 'Low', 'Close', 'This Workbook demonstrates an EXCEL version of the ideas presented', ' Available Input Data Rows', 'Data Control', ' Logically Available for Calc / Plot', 'Input Data Offset (Pan)', 'Data Points to Plot (Zoom)', 'Rel Row', 'First: ', 'User Charting Controls', 'Latest: ', 'Earliest: ', 'Help! I would like to plot data', 'From', 'To', 'Adjusted', 'Factor', 'Adjusted Values', 'Raw Data Values', 'Available Data', 'Bar Count: ', 'From: ', 'To: ', 'Request Online Yahoo History for:', 'Symbol', 'Data Type']
    xl/worksheets/sheet1.xml 26
    ['EhlersUltimateChannelsAndBands.xlsm; Traders Tip spreadsheet created for the May 2024 Issue']
    ['Coded beginning 2024-March-11 by Ronald McAllister (rpmac_xltt@sprynet.com)', None]
    [None, None]
    ['This Workbook demonstrates an EXCEL version of the ideas presented', None]
    ['by John F. Ehlers in an article titled "Ultimate Channels And Ultimate Bands",  ']
    ['which originally appeared in the May 2024 issue of']
    xl/worksheets/sheet2.xml 18175
    ['SPDR S&P 500 ETF Trust (SPY) -NYSEArca  (Daily)', None]
    [None, None, None, None, None, None, None, None, None]
    ['Request Online Yahoo History for:', None, 'Market State == >', 'At close: ', '0.66666666666666663', 'EDT', None, 'you will nee
    ['Symbol', 'SPY', 'Valid', '0', None, 'The following links provide a description of how to use the exchange suffix ', None, None
    ['From', '34410', None, 'Data', None, 'along with a list of suffixes for the major world exchanges.', None, 'Trailing 12 Div ret
    ['To', '45368.67722395833', 'Types', 'd', None, None, 'https://help.yahoo.com/kb/finance/SLN2310.html', None, None]
    xl/worksheets/sheet3.xml 1344
    ['EhlersUltimateChannelsAndBands.xlsm', None, None, None, None, None, None]
    ['SPDR S&P 500 ETF Trust (SPY) -NYSEArca  (Daily)', None, None, None, None, None, None, None, None]
    [None, None, None, None, None, None, None, None, None]
    ['User Charting Controls', None, None, None, 'Click to Shift Chart One Bar:', None, None, None, None]
    ['Data Control', None, '0', None, None, None, None, None, None]
    ['7554', ' Available Input Data Rows', None, None, 'Earliest: ', '34408', None, None, None]
    xl/worksheets/sheet4.xml 132
    ['Stocks and Indexes I wish to follow', None, None, None, None, None, None, None, None]
    [None, None, None]
    ['To ease following a stock, enter a Yahoo Finance acceptable symbol in column "A" anywhere below cell "A9".', None]
    ['Thereafter you may doubleclick the cell containing a symbol of interest to initiate data retrieval and charting for that symbo
    [None, None]
    ['97', None, None, None, None, None, None, None, None]
    
    There are **64 arrays of 252 values per language**. All reference values are finite; the first three centers and STR values pass through the observed close and true range.
    {
        "entityKind": "scalar",
        "generatorKind": "step",
        "sampleCount": 384,
        "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        "step": { "value1": 100, "length1": 128, "value2": 110, "length2": 256 }
    }
    zig/src/indicators/core/identifier.zig:161:    /// Identifies Ehlers' Ultimate Channel (ULCH) indicator.
    zig/src/indicators/core/identifier.zig:162:    ultimate_channel = 155,
    zig/src/indicators/core/identifier.zig:601:            .ultimate_channel => "ultimateChannel",
    zig/src/indicators/core/identifier.zig:867:            .{ "ultimateChannel", Identifier.ultimate_channel },
    zig/src/indicators/core/descriptors.zig:214:    .{ .identifier = .ultimate_channel, .family = "John Ehlers", .adaptivity = .static
    zig/src/indicators/factory/factory.zig:134:const ulch_mod = @import("../john_ehlers/ultimate_channel/ultimate_channel.zig");
    zig/src/indicators/factory/factory.zig:2084:        .ultimate_channel => blk: {
    zig/src/indicators/factory/factory.zig:2133:            const instance = ulch_mod.UltimateChannel.init(options) catch return Facto
    zig/src/indicators/factory/factory.zig:2134:            const ptr = heapAlloc(ulch_mod.UltimateChannel, allocator, instance) catch
    zig/src/indicators/factory/factory.zig:2135:            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = Deini
    zig/src/indicators/factory/factory.zig:7163:    const ulch_default = try create(allocator, .ultimate_channel, "");
    zig/src/indicators/factory/factory.zig:7168:    try std.testing.expectEqualStrings("Ultimate Channel ulch(20, 20, 1)", ulch_meta.d
    zig/src/indicators/factory/factory.zig:7173:        .ultimate_channel,
    zig/src/indicators/factory/factory.zig:7183:        create(allocator, .ultimate_channel,
    zig/src/indicators/factory/factory.zig:7189:        create(allocator, .ultimate_channel,
    zig/src/indicators/factory/factory.zig:7195:        create(allocator, .ultimate_channel,
    zig/src/indicators/factory/factory.zig:7201:        create(allocator, .ultimate_channel,
    rs/src/indicators/core/descriptors.rs:1216:        identifier: UltimateChannel,
    rs/src/indicators/core/identifier.rs:179:    /// Identifies Ehlers' Ultimate Channel (ULCH) indicator, pairing an Ultimate Smoothe
    rs/src/indicators/core/identifier.rs:181:    UltimateChannel = 155,
    rs/src/indicators/core/identifier.rs:615:            Self::UltimateChannel => "ultimateChannel",
    rs/src/indicators/core/identifier.rs:845:            "ultimateChannel" => Some(Self::UltimateChannel),
    rs/src/indicators/factory/factory.rs:247:use crate::indicators::john_ehlers::ultimate_channel::{UltimateChannel, UltimateChannelPa
    rs/src/indicators/factory/factory.rs:2782:        Identifier::UltimateChannel => {
    rs/src/indicators/factory/factory.rs:2784:                return Ok(Box::new(UltimateChannel::new_default()?));
    rs/src/indicators/factory/factory.rs:2789:            let mut options = UltimateChannelParams::default();
    rs/src/indicators/factory/factory.rs:2836:            Ok(Box::new(UltimateChannel::new(&options)?))
    rs/src/indicators/factory/factory.rs:6997:        let ulch_default = create_indicator(Identifier::UltimateChannel, "{}").unwrap();
    rs/src/indicators/factory/factory.rs:7001:            "Ultimate Channel ulch(20, 20, 1)"
    rs/src/indicators/factory/factory.rs:7006:            Identifier::UltimateChannel,
    rs/src/indicators/factory/factory.rs:7026:                create_indicator(Identifier::UltimateChannel, bad_ulch_json).is_err(),
    py/indicators/factory/factory.py:1327:    if identifier == Identifier.ULTIMATE_CHANNEL:
    py/indicators/factory/factory.py:1331:        from ..john_ehlers.ultimate_channel.params import default_params
    py/indicators/factory/factory.py:1332:        from ..john_ehlers.ultimate_channel.ultimate_channel import UltimateChannel
    py/indicators/factory/factory.py:1334:            return UltimateChannel.create_default()
    py/indicators/factory/factory.py:1356:                    f"invalid ultimate channel parameters: unsupported key {key!r}"
    py/indicators/factory/factory.py:1360:                    f"invalid ultimate channel parameters: duplicate key {key!r}"
    py/indicators/factory/factory.py:1364:                    f"invalid ultimate channel parameters: {key!r} cannot be None"
    cut: write error: Broken pipe
    ✓ • 726ms

## Activity

    $ python3 - <<'PY'
        from zipfile import ZipFile
        from glob import glob
        from xml.etree import ElementTree as ET
        from datetime import date,timedelta
        with ZipFile(glob('../znote/inputs/john-ehlers/tasc/2024-05*/tips/*.xlsm')[0]) as archive:
            strings = [''.join(node.itertext()) for node in ET.fromstring(archive.read('xl/sharedStrings.xml'))];rows=ET.fromstring(archive.read('xl/worksheets/sheet2.xml')).findall('.//{*}row');
            for row in rows[7:17]+rows[7561:7568]:
                print(' '.join(cell.get('r')+':'+str(cell.findtext('{*}v') if cell.get('t')!='s' else strings[int(cell.findtext('{*}v'))])[:20] for cell in row.findall('{*}c')[:15] if cell.findtext('{*}v')))
        PY
        sed -n '408p' readme/indicators/john-ehlers/ultimate-channel/description.md; cat go/indicators/core/outputs/band.go | head -55; head -38 notes/indicators/shared/skills/indicator-description/references/step-response.md; head -30 notes/indicators/shared/skills/indicator-description/references/frequency-response.md
    A8:Crumb D8:Weekly E8:w M8:https://www.stockmar
    A9:Available Data D9:Monthly E9:m
    A10:Bar Count:  B10:7554 M10:You may search on “e AD10:1.3010219092638723E-
    A11:From:  B11:34408 W11:Trailing 12 Month Di
    A12:To:  B12:45366 W12:Raw Close price on D X12:Div Year and Month Y12:Looking for year ago
    Q13:Split History S13:0 T13:Running U13:Dividend History
    B14:Raw Data Values H14:Adjusted I14:Price Adjust J14:Vol Adjust K14:Adjusted Values P14:Last
    A15:RelRow B15:Date C15:Open D15:High E15:Low F15:Close G15:Volume H15:Close I15:Factor J15:Factor K15:Open L15:High M15:Low N15:Close O15:Volume
    A16:1 B16:45366 C16:510.209991 D16:511.69000199999999 E16:508.12200899999999 F16:509.82998700000002 G16:107019507 H16:509.82998700000002 I16:1 J16:1 K16:510.21 L16:511.69 M16:508.12 N16:509.83 O16:107019507
    A17:2 B17:45365 C17:516.96997099999999 D17:517.13000499999998 E17:511.82000699999998 F17:514.95001200000002 G17:110171800 H17:514.95001200000002 I17:1 J17:1 K17:516.97 L17:517.13 M17:511.82 N17:514.95000000000005 O17:110171800
    A7562:7547 B7562:34417 C7562:46.75 D7562:46.84375 E7562:46.15625 F7562:46.375 G7562:1200500 H7562:27.032357999999999 I7562:0.58290798921832876 J7562:1 K7562:27.25 L7562:27.31 M7562:26.9 N7562:27.03 O7562:1200500
    A7563:7548 B7563:34416 C7563:46.9375 D7563:47.0625 E7563:46.90625 F7563:46.9375 G7563:698500 H7563:27.360233000000001 I7563:0.58290776031957392 J7563:1 K7563:27.36 L7563:27.43 M7563:27.34 N7563:27.36 O7563:698500
    A7564:7549 B7564:34415 C7564:46.84375 D7564:47.0625 E7564:46.75 F7564:46.96875 G7564:435700 H7564:27.378454000000001 I7564:0.58290786959414509 J7564:1 K7564:27.31 L7564:27.43 M7564:27.25 N7564:27.38 O7564:435700
    A7565:7550 B7565:34414 C7565:46.8125 D7565:46.9375 E7565:46.71875 F7565:46.84375 G7565:324800 H7565:27.305600999999999 I7565:0.58290809339559702 J7565:1 K7565:27.29 L7565:27.36 M7565:27.23 N7565:27.31 O7565:324800
    A7566:7551 B7566:34411 C7566:46.75 D7566:47.03125 E7566:46.71875 F7566:46.96875 G7566:365500 H7566:27.378454000000001 I7566:0.58290786959414509 J7566:1 K7566:27.25 L7566:27.41 M7566:27.23 N7566:27.38 O7566:365500
    A7567:7552 B7567:34410 C7567:47.09375 D7567:47.3125 E7567:47.09375 F7567:47.25 G7567:133000 H7567:27.384443000000001 I7567:0.5795649312169312 J7567:1 K7567:27.29 L7567:27.42 M7567:27.29 N7567:27.38 O7567:133000
    A7568:7553 B7568:34409 C7568:46.9375 D7568:47.25 E7568:46.78125 F7568:47.25 G7568:455500 H7568:27.384443000000001 I7568:0.5795649312169312 J7568:1 K7568:27.2 L7568:27.38 M7568:27.11 N7568:27.38 O7568:455500
    Every stem has four scalar arrays: `CENTER`, `STR`, `UPPER`, `LOWER`. The suffix distinguishes the result field without introducing another parameter combination. For example, `EXPECTED_L20_S20_M1_UPPER` is the upper boundary for the default case. Decimal points in parameter tokens become underscores.
    package outputs
    
    import (
        "fmt"
        "math"
        "time"
    )
    
    // Band represents two band values and a time stamp.
    type Band struct {
        // Time is the date and time of this band.
        Time time.Time `json:"time"`
    
        // Lower is the lower value of the band.
        Lower float64 `json:"lower"`
    
        // Upper is the upper value of the band.
        Upper float64 `json:"upper"`
    }
    
    // newBand creates a new band.
    // Both lower and upper values should not be NaN.
    func NewBand(time time.Time, lower, upper float64) *Band {
        if lower < upper {
            return &Band{
                Time:  time,
                Lower: lower,
                Upper: upper,
            }
        }
    
        return &Band{
            Time:  time,
            Lower: upper,
            Upper: lower,
        }
    }
    
    // newEmptyBand creates a new empty band.
    // Both lower and upper values will be equal to NaN.
    func NewEmptyBand(time time.Time) *Band {
        nan := math.NaN()
    
        return &Band{
            Time:  time,
            Lower: nan,
            Upper: nan,
        }
    }
    
    // IsEmpty indicates whether this band is not initialized.
    func (b *Band) IsEmpty() bool {
        return math.IsNaN(b.Lower) || math.IsNaN(b.Upper)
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
    
    ✓ • 667ms

## Activity

    Opened https://store.traders.com/stcov428ulch.html

## Activity

    Searched the web for site:store.traders.com "Ultimate Channels" 42 Ehlers

## Activity

    Searched the web for site:traders.com "The Ultimate Smoother" April 2024 CurrentBar Ehlers TradeStation code

## Assistant

I found daily SPY bars in the accompanying workbook. I’ll check the dates and pick a gap example.

## Activity

    $ python3 - <<'PY'
        from zipfile import ZipFile
        from glob import glob
        from xml.etree import ElementTree as ET
        from datetime import date,timedelta
        with ZipFile(glob('../znote/inputs/john-ehlers/tasc/2024-05*/tips/*.xlsm')[0]) as archive:
            rows=ET.fromstring(archive.read('xl/worksheets/sheet2.xml')).findall('.//{*}row'); data=[]
            for row in reversed(rows[15:230]):
                serial, opening,high,low,close=[float(cell.findtext('{*}v')) for cell in row.findall('{*}c')[1:6]];data.append((date(1899,12,30)+timedelta(days=serial),high,low,close))
            shown=[record for record in data if record[0]>=date(2023,11,1)]; print('start incl. 128 prior sessions', data[-len(shown)-128][0], 'visible',len(shown),shown[0],shown[-1]);
            gaps=[(max(high,previous[3])-min(low,previous[3])-(high-low),day,previous[3],high,low,close) for previous,(day,high,low,close) in zip(data,data[1:]) if day>=date(2023,11,1)];print('range excess, day, prevClose, high, low, close',sorted(gaps,reverse=True)[:3]);
        PY
        git status --short
    Traceback (most recent call last):
      File "<stdin>", line 9, in <module>
    IndexError: list index out of range
    ✓ • 748ms

## Activity

    $ python3 - <<'PY'
        from zipfile import ZipFile
        from glob import glob
        from xml.etree import ElementTree as ET
        from datetime import date,timedelta
        with ZipFile(glob('../znote/inputs/john-ehlers/tasc/2024-05*/tips/*.xlsm')[0]) as archive:
            rows=ET.fromstring(archive.read('xl/worksheets/sheet2.xml')).findall('.//{*}row'); data=[]
            for row in reversed(rows[15:285]):
                serial, opening,high,low,close=[float(cell.findtext('{*}v')) for cell in row.findall('{*}c')[1:6]];data.append((date(1899,12,30)+timedelta(days=serial),high,low,close))
            shown=[record for record in data if record[0]>=date(2023,11,1)]; print('start incl. 128 prior sessions', data[-len(shown)-128][0], 'visible',len(shown),shown[0],shown[-1]);
            gaps=[(max(high,previous[3])-min(low,previous[3])-(high-low),day,previous[3],high,low,close) for previous,(day,high,low,close) in zip(data,data[1:]) if day>=date(2023,11,1)];print('range excess, day, prevClose, high, low, close',sorted(gaps,reverse=True)[:3]);
        PY
    start incl. 128 prior sessions 2023-05-01 visible 93 (datetime.date(2023, 11, 1), 423.5, 418.649994, 422.660004) (datetime.date(2024, 3, 15), 511.690002, 508.122009, 509.829987)
    range excess, day, prevClose, high, low, close [(5.899993999999992, datetime.date(2023, 11, 14), 440.190002, 450.059998, 446.089996, 448.730011), (5.809998000000007, datetime.date(2024, 2, 22), 497.209991, 508.48999, 503.019989, 507.5), (3.8999939999999924, datetime.date(2023, 11, 2), 422.660004, 430.920013, 426.559998, 430.76001)]
    ✓ • 683ms

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2024/05/TradersTips.html

## Activity

    Searched the web for site:store.traders.com "Ultimate Channels And Ultimate Bands" Ehlers

## Activity

    Opened https://store.traders.com/stcov428ulch.html

## Activity

    Searched for 'Ultimate Channels' in https://store.traders.com/ind.html

## Assistant

# Proposed entry: Ultimate Channel (ULCH)

**Destination:** `notes/indicators/john-ehlers/ultimate-channel/`  
**Source:** `readme/indicators/john-ehlers/ultimate-channel/description.md`  
**Factory identifier:** `ultimateChannel`

I’ve reviewed the description skill, supplied research reference, original article transcriptions, TradeStation listings, implementations across all five languages, and the neighboring Ultimate Smoother and Ultimate Bands entries.

The new entry will follow the same encyclopedia style, with an emphasis on **the independent behavior of the channel’s center and width**.

## 1. Coverage and evidence

### Definition

The Ultimate Channel is a price envelope constructed from two independent Ultimate Smoothers: one estimates the price level and the other smooths the true range. Their combination produces two boundaries expressed in price units.

Establish immediately that the channel measures gap-aware trading range rather than statistical dispersion, probability of containment, or expected future movement.

### History and development

- Introduce the modern Keltner Channel as the construction Ehlers sought to modify.
- Explain the prerequisite April 2024 article, *The Ultimate Smoother*.
- Present the May 2024 article, *Ultimate Channels And Ultimate Bands*, and its motivation for replacing both conventional smoothing operations.
- Reconcile the magazine article, MESA manuscript and TradeStation implementation.
- Distinguish Ultimate Channel from Ultimate Bands without duplicating the neighboring entry.

The May article’s pagination discrepancy—pages 9–11 in the supplied transcription versus 8–11 in the neighboring bibliography—will be reconciled during bibliography verification.

### Purpose and trading applications

Address three practical questions:

- Is the estimated price level rising or falling?
- Is the recent trading range expanding or contracting?
- How far has the closing price moved relative to the current channel?

Explain Ehlers’ proposed trend-following exit application, accompanied by a market example and a counterexample. Distinguish an interpretation convention from a validated trading strategy.

### Intuition

Develop two complementary explanations:

- **Independent measurement systems.** Two damped filters observe different properties of the same market. Their respective periods determine how rapidly each measurement changes.
- **Location versus movement.** A market can move substantially without changing its closing price, or establish a new price level through a single gap followed by quiet trading.

Explain why the filter’s memory can produce apparent movement after its input has become stationary, including the possibility of negative smoothed true range.

### Parameters

| Parameter | Symbol | Default | Domain | Interpretation |
|---|---|---:|---|---|
| `length` | \(P\) | 20 | Finite real ≥ 1 | Center smoothing period |
| `strLength` | \(R\) | 20 | Finite real ≥ 1 | True-range smoothing period |
| `numStrs` | \(m\) | 1 | Finite real ≥ 0 | Boundary displacement multiplier |
| `barComponent` | \(x_t\) | Close | Supported bar component | Input to the center smoother |

Explain fractional periods, independent parameter effects, the zero-multiplier control, and the distinction between coefficient-setting periods and rolling-window lengths.

Document the library’s alternative input forms separately from the original high-low-close construction.

### Mathematical formulation

Derive the complete calculation in the following order.

**1. Gap-aware true range**

\[
\mathrm{TR}_t=
\max(H_t,C_{t-1})-\min(L_t,C_{t-1}).
\]

Derive its equivalent three-way maximum expression and illustrate why an overnight gap matters.

**2. Ultimate Smoother**

Introduce the complementary highpass subtraction, derive the recursive equation and specify the full-precision coefficients. Cross-reference the existing Ultimate Smoother entry for additional background.

**3. Independent filtering**

\[
M_t=\mathcal U_P(C)_t,\qquad
S_t=\mathcal U_R(\mathrm{TR})_t.
\]

**4. Channel construction**

\[
U_t=M_t+mS_t,\qquad
D_t=M_t-mS_t.
\]

Derive the identities

\[
\frac{U_t+D_t}{2}=M_t,\qquad
U_t-D_t=2mS_t.
\]

These establish the separation between location and signed width.

**5. Initialization and exceptional cases**

- First true range equals high minus low.
- Both filters pass through their first three valid observations.
- Recursion begins on the fourth valid observation.
- Outputs are available immediately.
- Missing observations do not advance state.
- Invalid bars, arithmetic overflow and reset behavior.
- Full-precision constants versus printed approximations.

A particularly important implementation detail is that **the named upper and lower scalar outputs can reverse, whereas the library’s graphical band output sorts its endpoints**. The entry will explain and demonstrate both representations.

## 2. Figure inventory

### Market data selection

I propose using **daily SPY bars from Ron McAllister’s May 2024 accompanying Excel workbook**, rather than the shared ANT trade-price dataset used by the neighboring entries.

The workbook is available locally and contains genuine open, high, low, close and volume observations. I verified its data structure without executing macros.

- Calculation starts: May 1, 2023.
- Visible interval: November 1, 2023–March 15, 2024.
- Prehistory: 128 trading observations.
- Visible observations: 93.
- Prices: raw, unadjusted OHLC values from the workbook.

This provides a historically relevant dataset without fabricating intrabar highs and lows from closing prices.

One confirmed example is November 14, 2023: the previous close was approximately 440.19, the high 450.06 and the low 446.09. The intraday range was therefore 3.97, while the true range was 9.87.

### Proposed charts

Settings below use the tuple \((P,R,m)\). Experimental results are predictions to be checked, not completed measurements.

| Stem | Experiment and settings | Prediction and numerical check |
|---|---|---|
| `s01` | SPY daily candles, default `(20,20,1)`. Center and boundaries above, smoothed true range below. | Examine a gap, a sustained trend and an ambiguous crossing. Verify selected readings against the recurrence. |
| `s02` | Standard step: 128 samples at 100 followed by 256 at 110. Synthetic zero-range bars. `(5,20,1)`, `(20,20,1)`, `(60,20,1)`. | Center approaches 110 with possible overshoot. The range receives a single impulse of 10. Measure peak, settling and identical range responses. |
| `s03` | SPY, center periods 5, 20 and 60; range period 20 and multiplier 1. | Compare turning points and tracking errors. Verify that all three smoothed true ranges coincide. |
| `s04` | SPY, range periods 5, 20 and 60; center period 20 and multiplier 1. | Compare expansion and contraction after gaps. Verify that the centers coincide. |
| `s05` | SPY, multipliers 0.5, 1 and 2; both periods 20. Include a numerical zero-multiplier control. | Boundary displacement scales exactly with the multiplier. Neither smoother changes. |
| `s06` | Constant close 100; symmetric high-low range changes from 2 to 10 at index 128 and remains there for 256 samples. Range periods 5, 20 and 60. | Center remains 100 while the channel expands. Measure range overshoot and settling. |
| `s07` | Constant close 100; 50 bars with high 150 and low 50, followed by 80 bars with high and low 100. Default parameters. | Reproduce negative smoothed true range, boundary reversal and the difference between signed lines and sorted band. |
| `s08` | Sinusoidal zero-range bars about 100, amplitude 4, period 8; 1,024 samples, discard first 512. Compare range periods 5, 20 and 60. | Examine rectification of close-to-close changes, the resulting positive mean range and frequency doubling. |
| `s09` | Repeat `s08` with period 64. Repeat both experiments numerically at amplitude 1. | Compare slow and fast oscillations, center tracking, mean range, harmonic amplitudes and amplitude scaling. |

### Original explanatory diagrams

| Filename | Purpose |
|---|---|
| `true-range.svg` | Three aligned examples: previous close inside the bar, gap upward and gap downward. Distinguish intrabar range from true range. |
| `channel-construction.svg` | Show the two independent signal paths, their stored histories, multiplier, and addition/subtraction producing the boundaries. |

Both diagrams will be original, standalone SVGs with dark backgrounds and consistent mathematical notation.

## 3. Step response

The step-response section will distinguish two effects that an ordinary price-envelope chart can obscure:

- A **permanent change in price level** produces a step in the center input but only an impulse in true range when subsequent bars have zero range.
- A **permanent change in trading range** produces a step in the width input without requiring any change in the center.

For each experiment, measure the initial response, peak, overshoot, settling and final value. Explain why center overshoot and negative range undershoot arise from the same underlying filter design.

## 4. Frequency response

The complete Ultimate Channel is nonlinear because true range involves maximum and minimum operations. It should not be assigned a universal scalar transfer function.

Instead, distinguish the linear filtering stages from the nonlinear construction.

For synthetic bars satisfying \(H_t=L_t=C_t\),

\[
\mathrm{TR}_t=|C_t-C_{t-1}|.
\]

For a sinusoidal close,

\[
C_t=b+A\cos(\omega t),
\]

derive

\[
\mathrm{TR}_t=
2|A\sin(\omega/2)|
\left|\sin\left(\omega t-\frac{\omega}{2}\right)\right|.
\]

This provides a precise explanation for the positive mean and doubled-frequency components expected in `s08` and `s09`.

The section will connect these observations to the individual Ultimate Smoother responses, without claiming that their linear transfer functions describe the entire channel.

## 5. Interpretation and limitations

Conclude by explaining:

- Why a widening channel need not indicate a change in direction.
- Why gaps can dominate width despite narrow individual bars.
- Why identical closing-price histories need not produce identical channels.
- Why negative smoothed true range is possible.
- Why the boundaries are neither confidence intervals nor guaranteed containment levels.
- How the construction differs from Keltner Channels, Wilder ATR and Ultimate Bands.
- Why reduced low-frequency delay does not eliminate transient delay or provide forecasting ability.

## 6. Appendices and references

**Appendix A — The complementary smoother**

Derive the transfer function, pole damping, constant-input gain, Nyquist cancellation and limiting low-frequency delay.

**Appendix B — True range under periodic excitation**

Provide the detailed derivation of rectification, frequency doubling and the relationship between oscillation amplitude, period and average true range.

**References**

Prepare an alphabetized APA 7 bibliography and matching BibTeX records covering the April and May articles, MESA manuscripts, relevant Traders’ Tips listings, and McAllister’s workbook. Verify publication metadata and include covers only where provenance and permission are established.

## 7. Deliverables and verification

```text
notes/indicators/john-ehlers/ultimate-channel/
├── readme.md
├── references.bib
└── assets/
    ├── run.sh
    ├── spy-daily.csv
    ├── true-range.svg
    ├── channel-construction.svg
    ├── synthetic input recipes and CSVs
    ├── s01.json … s09.json
    ├── s01.html … s09.html
    └── s01.svg … s09.svg
```

Use the shared `istudy` toolchain and HTML/SVG export workflow. Preserve the original research document and existing neighboring entries.

Verification will include independent numerical checks, fixture comparisons across the five implementations, startup and missing-value behavior, chart-data inspection, SVG rendering, mathematical consistency, bibliography reconciliation and local-link validation.

**Approval requested:** Shall I proceed with this outline, including the nine chart studies, two explanatory diagrams, and the SPY workbook as the market-data source?

Following the requested skill’s approval checkpoint, no files or figures have been created yet.

## Activity

    $ git status --short; rg --files --hidden notes readme -g AGENTS.md; cat notes/indicators/shared/skills/indicator-description/SKILL.md; cat readme/indicators/john-ehlers/ultimate-channel/description.md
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.14-57-14.account_get-access-token.79.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.14-57-14.account_get-access-token.79.log'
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.14-57-15.version.198.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.14-57-15.version.198.log'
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
    ✗ (-1) • 32m 04s

## User

please implement

## Assistant

I’ll build the approved studies, verify the numbers, then write the entry and inspect the charts.

## Activity

    $ git status --short; ls notes/indicators/john-ehlers/ultimate-channel; ls -l go/istudy; ls -d ~/.npm/_npx/*/node_modules/playwright*; which chromium zig cargo go node; ls ../znote/inputs/john-ehlers/tasc/2024-05*/tips/*.xlsm; cd notes/indicators/shared/skills/indicator-description; cat templates/description.md references/quality-review.md; tail -35 references/indicator-study.md; head -45 references/synthetic-data.md
    ls: cannot access 'notes/indicators/john-ehlers/ultimate-channel': No such file or directory
    -rwxr-xr-x 1 dev dev 9593043 Dec 29 21:11 go/istudy
    /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright
    /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright-core
    /usr/local/bin/zig
    /home/dev/.cargo/bin/cargo
    /usr/local/bin/go
    /home/dev/.nvm/versions/node/v26.13.0/bin/node
    ../znote/inputs/john-ehlers/tasc/2024-05-ultimate-channels-and-ultimate-bands/tips/EhlersUltimateChannelsAndBands.xlsm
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
    ✓ • 0ms

## Activity

    $ cat notes/indicators/john-ehlers/ultimate-bands/assets/{s01.json,s02.json,run.sh}; cat notes/indicators/shared/skills/indicator-description/templates/run.sh; cat notes/indicators/shared/make-study.sh | head -110; tail -14 notes/indicators/shared/skills/indicator-description/references/quality-review.md; rg --files --hidden notes -g AGENTS.md; ls ~/.cache/ms-playwright; which convert; cat ts/package.json | head -55; cat notes/indicators/shared/skills/indicator-description/examples/writing-examples.md | head -40
    {
        "description": "Ultimate Bands on ANT: price, center and one residual RMS on either side",
        "include": "../../../shared/data/ant-settings.json",
        "layout": { "linearView": "line", "timeTicksFormat": "%H:%M", "pricePaneHeight": 360, "indicatorPaneHeight": 155 },
        "indicators": [
            {
                "identifier": "ultimateBands", "params": { "length": 20, "numStandardDeviations": 1 },
                "outputs": {
                    "0": { "mnemonic": "Center 20", "color": "#81c784", "width": 2 },
                    "1": { "mnemonic": "Residual RMS 20", "color": "#81c784", "width": 2 },
                    "2": { "mnemonic": "Upper", "color": "#ffcc80", "width": 1.6, "dash": "6,2" },
                    "3": { "mnemonic": "Lower", "color": "#ffcc80", "width": 1.6, "dash": "6,2" },
                    "4": { "enabled": false }
                }
            }
        ]
    }
    {
        "description": "Permanent step at sample 128: center above, residual RMS below",
        "data": { "file": "./step-up.csv", "type": "scalar", "key": "input", "mnemonic": "Step", "delimiter": ";", "hasHeader": false },
        "layout": {
            "nav": true, "linearView": "line", "volumeInPricePane": false, "interpolation": "linear",
            "pricePaneHeight": 315, "indicatorPaneHeight": 185, "margin": { "right": 36 }, "timeTicksFormat": "%b %d",
            "selection": { "from": "2025-06-13", "to": "2025-10-10" }
        },
        "indicators": [
            {
                "identifier": "ultimateBands", "params": { "length": 10, "numStandardDeviations": 1 },
                "outputs": {
                    "0": { "mnemonic": "Center 10", "color": "#ffb74d", "width": 2, "dash": "5,2" },
                    "1": { "mnemonic": "RMS 10", "group": "rms", "color": "#ffb74d", "width": 2, "dash": "5,2" },
                    "2": { "enabled": false }, "3": { "enabled": false }, "4": { "enabled": false }
                }
            },
            {
                "identifier": "ultimateBands", "params": { "length": 20, "numStandardDeviations": 1 },
                "outputs": {
                    "0": { "mnemonic": "Center 20", "color": "#81c784", "width": 2.2 },
                    "1": { "mnemonic": "RMS 20", "group": "rms", "color": "#81c784", "width": 2.2 },
                    "2": { "enabled": false }, "3": { "enabled": false }, "4": { "enabled": false }
                }
            },
            {
                "identifier": "ultimateBands", "params": { "length": 40, "numStandardDeviations": 1 },
                "outputs": {
                    "0": { "mnemonic": "Center 40", "color": "#ce93d8", "width": 2, "dash": "10,3" },
                    "1": { "mnemonic": "RMS 40", "group": "rms", "color": "#ce93d8", "width": 2, "dash": "10,3" },
                    "2": { "enabled": false }, "3": { "enabled": false }, "4": { "enabled": false }
                }
            }
        ]
    }
    #!/usr/bin/env bash
    set -euo pipefail
    assets=$(cd "$(dirname "$0")" && pwd)
    shared=$(cd "${INDICATOR_SHARED:-$assets/../../../shared}" && pwd)
    scripts="$shared/skills/indicator-description/scripts"
    for recipe in step-up ramp-reversal; do
        node "$scripts/generate-synthetic.cjs" "$assets/$recipe.json" "$assets/$recipe.csv"
    done
    node "$assets/signals.cjs"
    charts=()
    for settings in "$assets"/s[0-9][0-9].json; do
        name=$(basename "$settings" .json)
        "$shared/make-study.sh" "$assets" "$name"
        charts+=("$assets/$name.html")
    done
    if [[ ${1:-} == --svg ]]; then
        node "$scripts/export-svg.cjs" "${charts[@]}"
    fi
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
    chromium-1228
    chromium_headless_shell-1228
    ffmpeg-1011
    /usr/bin/convert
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
    
    ✓ • 0ms

## Activity

    Opened https://store.traders.com/stcov428ulch.html

## Activity

    Searched the web for site:store.traders.com Ehlers ultimate channels and ultimate bands 42:5 2024

## Activity

    Searched the web for site:mesasoftware.com/papers/UltimateSmoother.pdf Ultimate Smoother Listing 5

## Activity

    $ for page in stcov428ulch stcov428ulsm; do curl -sSL --max-time 12 "https://store.traders.com/$page.html" | rg -i -o '<title>[^<]*|V42C0[45]_[A-Z0-9]+' | head; done; rg -n 'linearView|candlestick|priceView|barView' go/cmd/istudy | head -26; rg -n 'test "' zig/src/indicators/john_ehlers/ultimate_channel/ultimate_channel.zig; cat ts/jasmine.json; ls -l ts/node_modules/.bin/jasmine; which apply_patch; ls /tmp/*katex*; ls -d /tmp/*indicator*
    curl: (7) Failed to connect to localhost port 3128 after 0 ms: Couldn't connect to server
    curl: (7) Failed to connect to localhost port 3128 after 0 ms: Couldn't connect to server
    go/cmd/istudy/study.go:82:    LinearView           string         `json:"linearView"`
    go/cmd/istudy/study.go:237:    LinearView           string          `json:"linearView,omitempty"`
    go/cmd/istudy/study_test.go:406:      "layout": { "nav": false, "linearView": "bars" },
    go/cmd/istudy/README.md:153:| `linearView` | `string` | omitted | Default view mode for non-bar or linear series: `"candlesticks"`, `"bars"`, `"line"`, `"area"`, or `"dots"`. |
    637:test "ultimate channel all sixteen reference fixtures" {
    660:test "ultimate channel mnemonics metadata and descriptor" {
    700:test "ultimate channel gaps overshoot validation reset and entities" {
    {
      "spec_dir": "dist",
      "spec_files": ["**/*.spec.js"],
      "helpers": [],
      "stopSpecOnExpectationFailure": false,
      "random": false
    }
    lrwxrwxrwx 1 dev dev 25 Apr 13  2026 ts/node_modules/.bin/jasmine -> ../jasmine/bin/jasmine.js
    /home/dev/.codex/tmp/arg0-linux/codex-arg0KtgsAo/apply_patch
    ls: cannot access '/tmp/*katex*': No such file or directory
    /tmp/indicator-description.siyLTGdA
    /tmp/indicator-study-collapsed-layout.html
    /tmp/indicator-study-dark-default.html
    /tmp/indicator-study-doc-check-1YZ4Q0
    /tmp/indicator-study-doc-check-BXo4S5
    /tmp/indicator-study-npm-cache
    /tmp/zpano-adacci-rust-indicators.log
    /tmp/zpano-swacci-rust-indicators.log
    ✓ • 0ms

## Activity

    $ for page in stcov428ulch stcov428ulsm stcov424trti4; do curl -sSL --max-time 12 "https://store.traders.com/$page.html" | rg -i -o '<title>[^<]*|V42C0[45]_[A-Z0-9]+|Stocks .{0,35}42.{0,80}Ultimate.{0,35}' | head -3; done; for url in https://www.mesasoftware.com/papers/UltimateChannel.pdf https://www.mesasoftware.com/papers/UltimateSmoother.pdf https://www.traders.com/Documentation/FEEDbk_docs/2024/05/TradersTips.html https://www.traders.com/Documentation/FEEDbk_docs/2024/05/images/code/EhlersUltimateChannelsAndBands.xlsm; do curl -sSL --max-time 12 -o /dev/null -w '%{url_effective} %{http_code} %{content_type} %{size_download}\n' "$url"; done
    <title>Stocks & Commodities V. 42:05 (8
    V42C05_791EHLE
    V42C05_791EHLE
    <title>Stocks & Commodities V. 42:04 (8
    V42C04_778EHLE
    V42C04_778EHLE
    <title>Stocks & Commodities V. 42:05 (42
    V42C05_799TIPS
    V42C05_799TIPS
    https://www.mesasoftware.com/papers/UltimateChannel.pdf 200 application/pdf 346636
    https://www.mesasoftware.com/papers/UltimateSmoother.pdf 200 application/pdf 592944
    https://traders.com/Documentation/FEEDbk_docs/2024/05/TradersTips.html 403 text/html; charset=UTF-8 5792
    https://traders.com/Documentation/FEEDbk_docs/2024/05/images/code/EhlersUltimateChannelsAndBands.xlsm 403 text/html; charset=UTF-8 5792
    ✓ • 4.96s

## Assistant

I’ll run the five ports’ Ultimate Channel tests while preparing the chart inputs.

## Activity

    $ cd zig && zig build test -Dtest-filter='ultimate channel' --summary all >/tmp/ulch-zig.log 2>&1; head -10 /tmp/ulch-zig.log
    error: checking cache failed: manifest_create ReadOnlyFileSystem
    ✓ • 0ms

## Activity

    $ cd rs && cargo test --lib ultimate_channel >/tmp/ulch-rs.log 2>&1; tail -14 /tmp/ulch-rs.log
    301 |     pub(crate) fn mu_bearish(&self, o: f64, c: f64, shift: usize) -> f64 {
        |                   ^^^^^^^^^^
    
    warning: `zpano` (lib test) generated 107 warnings (run `cargo fix --lib -p zpano --tests` to apply 10 suggestions)
        Finished `test` profile [unoptimized + debuginfo] target(s) in 0.02s
         Running unittests src/lib.rs (target/debug/build/zpano/c8f1cd57caebed68/out/zpano-c8f1cd57caebed68)
    
    running 3 tests
    test indicators::john_ehlers::ultimate_channel::ultimate_channel::tests::test_mnemonics_metadata_and_descriptor ... ok
    test indicators::john_ehlers::ultimate_channel::ultimate_channel::tests::test_gaps_overshoot_validation_reset_and_entities ... ok
    test indicators::john_ehlers::ultimate_channel::ultimate_channel::tests::test_all_sixteen_reference_fixtures ... ok
    
    test result: ok. 3 passed; 0 failed; 0 ignored; 0 measured; 2425 filtered out; finished in 0.00s
    
    ✓ • 0ms

## Activity

    $ python3 -m unittest py.indicators.john_ehlers.ultimate_channel.test_ultimate_channel; rg 'filter|warmup|csv|layout' go/cmd/istudy/README.md | head -25; ls -d /tmp/*/node_modules/katex ~/.npm/_npx/*/node_modules/katex; cat notes/indicators/shared/skills/indicator-description/scripts/export-svg.cjs | head -72
    ....
    ----------------------------------------------------------------------
    Ran 4 tests in 0.073s
    
    OK
    `istudy` reads a JSON study configuration file, loads historical market data from a CSV file, evaluates the configured technical indicators, and writes two JSON files (`study-data.json` and `study-layout.json`) compatible with `indicator-study/index.html`.
    - **1 argument (`istudy settings.json`)**: writes `./study-data.json` and `./study-layout.json` in the current working directory.
    - **Directory 2nd argument (`istudy settings.json ./out/` or existing directory `./out`)**: writes `./out/study-data.json` and `./out/study-layout.json` (creating parent directories if needed).
    - **Prefix 2nd argument (`istudy settings.json ./out/rdsa`)**: writes `./out/rdsa-data.json` and `./out/rdsa-layout.json` (any trailing `-data.json`, `-layout.json`, `.data.json`, `.layout.json`, or `.json` suffix is stripped automatically).
    All five implementations parse each settings file as a JSON object and validate the resolved settings against the tool schema, including checks for unknown tool properties. `layout` accepts additional viewer settings, including new annotation types, and copies them into the generated layout.
      "layout": { ... },
    | `description` | `string` | No | `""` | Study description copied to `study-data.json` and `study-layout.json`. |
    | `layout` | `object` | No | `{}` | Chart-level presentation defaults and pane heights. |
    Keep common data and layout in `common.json`.
      "data": { "file": "./data/ant.csv", "type": "trade", "last": 2048 },
      "layout": { "margin": { "left": 0, "right": 35 }, "axisRight": false }
      "layout": { "margin": { "right": 45 } },
    The resolved study keeps `data.file`, `data.type`, `layout.margin.left`, and `layout.axisRight` from `common.json`. Its own `data.last` and `layout.margin.right` take precedence. Nested objects merge field by field. Arrays, scalars, and explicit `null` replace inherited values in full. For example, `"annotations": []` clears inherited annotations. The resolved layout then applies to the generated chart using the overlay rules below.
    | `from` | `string \| null` | No | `null` | Inclusive start timestamp filter using the CSV timestamp syntax below. Timezone-free bounds use `dataTimeZone`; explicit offsets retain their own instant. |
    | `to` | `string \| null` | No | `null` | Inclusive end timestamp filter. Timezone-free bounds use `dataTimeZone`; explicit offsets retain their own instant. Date-only bounds include the entire day through local `23:59:59.999999999`, including DST changes. |
    | `warmup` | `boolean \| null` | No | `true` | When `true`, CSV rows before the emitted `[from, to]` / `last` window still feed indicators so outputs are primed at the left edge of the chart. When `false`, indicators are fed only the emitted window. |
      "file": "prices.csv",
    ## `layout` Object
    Chart settings and viewer options merged into `study-layout.json` after generating the automatic layout.
    "layout": {
    Each item in `indicators` instantiates one indicator from `zpano/indicators/factory` and maps its outputs into `study-data.json` and `study-layout.json`.
    | `pane` | `string` | No | descriptor | Overrides target pane for all outputs of this indicator: `"price"`, `"own"`, or `"none"` (`"none"` suppresses both data and layout output). |
    | `enabled` | `boolean \| null` | `true` | Set `false` to exclude this output from `study-data.json` and `study-layout.json`. |
    | `interpolation` | `string` | `layout.interpolation` | Curve interpolation override for this output. |
       - `Scalar` → `"type": "scalar"` (`{ time, value }`, warmup `NaN` → `null`; rendered in `lines` or `lineAreas` when `Role == Histogram`).
    /tmp/opencode/node_modules/katex
    /tmp/ulb.9HQ8xL/node_modules/katex
    ls: cannot access '/home/dev/.npm/_npx/*/node_modules/katex': No such file or directory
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
    ✓ • 213ms

## Activity

    $ cd go && go test ./indicators/johnehlers/ultimatechannel && go build -o /tmp/ulch-istudy ./cmd/istudy
    ok      zpano/indicators/johnehlers/ultimatechannel    0.004s
    ✓ • 828ms

## Activity

    $ cd zig && zig build test -Dtest-filter='ultimate channel' --summary all > /tmp/ulch-zig.log 2>&1; head -8 /tmp/ulch-zig.log; rg 'passed' /tmp/ulch-zig.log | head
    Build Summary: 73/73 steps succeeded; 8/8 tests passed
    test success
    +- run test success 8ms MaxRSS:7M
    |  +- compile test debug native success 2s MaxRSS:150M
    +- run test success 16ms MaxRSS:7M
    |  +- compile test debug native success 2s MaxRSS:148M
    +- run test success 13ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:151M
    Build Summary: 73/73 steps succeeded; 8/8 tests passed
    ✓ • 5.82s

## Activity

    $ cd ts && npm test -- --filter=UltimateChannel > /tmp/ulch-ts.log 2>&1; tail -15 /tmp/ulch-ts.log
    npm notice run @zpano/ts@1.0.0 test
    npm notice run npm run build && node --loader ./loader.js node_modules/.bin/jasmine --config=jasmine.json --filter=UltimateChannel
    npm notice run @zpano/ts@1.0.0 build
    npm notice run tsc
    (node:34) ExperimentalWarning: `--experimental-loader` may be removed in the future; instead use `register()`:
    --import 'data:text/javascript,import { register } from "node:module"; import { pathToFileURL } from "node:url"; register("./loader.js", pathToFileURL("./"));'
    (Use `node --trace-warnings ...` to show where the warning was created)
    Started
    ..................
    
    
    Ran 18 of 24131 specs
    18 specs, 0 failures
    Finished in 0.589 seconds
    ✓ • 1m 12s

## Activity

    $ for page in stcov428ulch stcov428ulsm stcov424trti4; do curl -sSL --max-time 15 "https://store.traders.com/$page.html" | iconv -f WINDOWS-1252 -t UTF-8 | rg -o '<title>[^<]+|<h1[^>]*>[^<]+' | head -2; done; for paper in UltimateChannel UltimateSmoother; do curl -sSL --max-time 15 "https://www.mesasoftware.com/papers/$paper.pdf" | pdftotext -layout - - | rg -i 'by john|code listing [15]|NumSTRs|US =|CurrentBar|low then|high then|exit that' | head -25; done
    <title>Stocks & Commodities V. 42:05 (8–11): Ultimate Channels And Ultimate Bands by John F. Ehlers
    <h1 id="item-contenttitle">Stocks & Commodities V. 42:05 (8–11): Ultimate Channels And Ultimate Bands by John F. Ehlers
    <title>Stocks & Commodities V. 42:04 (8–15): The Ultimate Smoother by John F. Ehlers
    <h1 id="item-contenttitle">Stocks & Commodities V. 42:04 (8–15): The Ultimate Smoother by John F. Ehlers
    <title>Stocks & Commodities V. 42:05 (42–48): Traders’ Tips by Technical Analysis, Inc.
    <h1 id="item-contenttitle">Stocks & Commodities V. 42:05 (42–48): Traders’ Tips by Technical Analysis, Inc.
                                                 By John Ehlers
        Code Listing 1. EasyLanguage Code for the Ultimate Channel Indicator
               NumSTRs(1);
        If Close[1] > High Then TH = Close[1] Else TH = High;
        If Close[1] < Low Then TL = Close[1] Else TL = Low;
        UpperChnl = $UltimateSmoother(Close, Length) + NumSTRs*STR;
        LowerChnl = $UltimateSmoother(Close, Length) - NumSTRs*STR;
    STRLength is set to 20 and the NumSTRs is set to 1. Clearly, the channel has nearly zero
    and exit that position when the price pops outside the channel or band in the opposite
                                    By John Ehlers
    SuperSmoother is repeated in Code Listing 1. Here, it is written as a function so that it
        Code Listing 1. SUPERSMOOTHER FUNCTION
     If CurrentBar >= 4 Then $SuperSmoother = c1*(Price + Price[1]) / 2 +
     If Currentbar < 4 Then $SuperSmoother = Price;
    filter. For brevity, critical period is the input “Period’ in Code Listing 1.
     If CurrentBar >= 4 Then $HighPass = c1*(Price - 2*Price[1] + Price[2]) +
     If Currentbar < 4 Then $HighPass = 0;
    This transfer function is translated to EasyLanguage code in Code Listing 5. Code Listing
     Code Listing 5. EasyLanguage Function for the UltimateSmoother
     If CurrentBar >= 4 Then US = (1 - c1)*Price + (2*c1 - c2)*Price[1] - (c1 + c3)*Price[2]
     If CurrentBar < 4 Then US = Price;
     US = $UltimateSmoother(Close, Period);
    ✓ • 4.27s

## Reasoning

I'm considering if I have enough time left for my tasks to use my tools effectively. I think I need a clearer plan to allocate my time better.

## Assistant

The publisher confirms pages 8–11. I’ll use that range and preserve the workbook’s raw SPY prices.

## Activity

    $ apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: notes/indicators/john-ehlers/ultimate-channel/assets/inputs.py
        +"""Build the synthetic OHLC bars and optionally extract the archived SPY sample."""
        +
        +import csv
        +import math
        +import sys
        +from datetime import date, timedelta
        +from pathlib import Path
        +from xml.etree import ElementTree
        +from zipfile import ZipFile
        +
        +
        +ASSETS = Path(__file__).resolve().parent
        +
        +
        +def save(name, rows):
        +    with (ASSETS / f'{name}.csv').open('w', newline='') as destination:
        +        csv.writer(destination, delimiter=';', lineterminator='\n').writerows(rows)
        +
        +
        +def synthetic(name, samples):
        +    start = date(2025, 1, 1)
        +    save(name, ((start + timedelta(days=index), close, close + span / 2,
        +                 close - span / 2, close) for index, (close, span) in enumerate(samples)))
        +
        +
        +def extract_spy(workbook):
        +    with ZipFile(workbook) as archive:
        +        sheet = ElementTree.fromstring(archive.read('xl/worksheets/sheet2.xml'))
        +    bars = []
        +    for row in sheet.findall('.//{*}row'):
        +        if not 16 <= int(row.get('r')) <= 236:
        +            continue
        +        cells = {cell.get('r')[0]: cell.findtext('{*}v') for cell in row.findall('{*}c')
        +                 if cell.get('r')[1:].isdigit()}
        +        day = date(1899, 12, 30) + timedelta(days=int(cells['B']))
        +        bars.append((day, *(float(cells[column]) for column in 'CDEF'), int(cells['G'])))
        +    bars.reverse()
        +    if len(bars) != 221 or bars[0][0] != date(2023, 5, 1) or bars[-1][0] != date(2024, 3, 15):
        +        raise ValueError('Expected the March 15, 2024 snapshot of InputPriceData')
        +    save('spy-daily', bars)
        +
        +
        +if __name__ == '__main__':
        +    if len(sys.argv) > 1:
        +        extract_spy(sys.argv[1])
        +    synthetic('step-up', [(100, 0)] * 128 + [(110, 0)] * 256)
        +    synthetic('expansion', [(100, 2)] * 128 + [(100, 10)] * 256)
        +    synthetic('contraction', [(100, 100)] * 50 + [(100, 0)] * 80)
        +    for period in (8, 64):
        +        synthetic(f'tone-{period}', ((100 + 4 * math.cos(math.tau * index / period), 0)
        +                                     for index in range(1024)))
        *** Add File: notes/indicators/john-ehlers/ultimate-channel/assets/run.sh
        +#!/usr/bin/env bash
        +set -euo pipefail
        +assets=$(cd "$(dirname "$0")" && pwd)
        +shared=$(cd "${INDICATOR_SHARED:-$assets/../../../shared}" && pwd)
        +python3 "$assets/inputs.py"
        +charts=()
        +for settings in "$assets"/s[0-9][0-9].json; do
        +    name=$(basename "$settings" .json)
        +    "$shared/make-study.sh" "$assets" "$name"
        +    charts+=("$assets/$name.html")
        +done
        +if [[ ${1:-} == --svg ]]; then
        +    node "$shared/skills/indicator-description/scripts/export-svg.cjs" "${charts[@]}"
        +fi
        *** End Patch
        PATCH
        assets=notes/indicators/john-ehlers/ultimate-channel/assets; python3 "$assets/inputs.py" ../znote/inputs/john-ehlers/tasc/2024-05*/tips/*.xlsm; wc -l "$assets"/*.csv; head -2 "$assets/spy-daily.csv"; cat /tmp/ulch-zig.log | head -3; cat notes/indicators/shared/data/ant-settings.json | head -31; rg -n 'bars|candlestick|linearView' notes/indicators/shared/make-study.cjs | head
    Success. Updated the following files:
    A notes/indicators/john-ehlers/ultimate-channel/assets/inputs.py
    A notes/indicators/john-ehlers/ultimate-channel/assets/run.sh
    Traceback (most recent call last):
      File "/home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/inputs.py", line 45, in <module>
        extract_spy(sys.argv[1])
        ~~~~~~~~~~~^^^^^^^^^^^^^
      File "/home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/inputs.py", line 31, in extract_spy
        if not 16 <= int(row.get('r')) <= 236:
                     ~~~^^^^^^^^^^^^^^
    TypeError: int() argument must be a string, a bytes-like object or a real number, not 'NoneType'
    wc: 'notes/indicators/john-ehlers/ultimate-channel/assets/*.csv': No such file or directory
    head: cannot open 'notes/indicators/john-ehlers/ultimate-channel/assets/spy-daily.csv' for reading: No such file or directory
    Build Summary: 73/73 steps succeeded; 8/8 tests passed
    test success
    +- run test success 8ms MaxRSS:7M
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
    ✓ • 767ms

## Activity

    $ apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: notes/indicators/john-ehlers/ultimate-channel/assets/inputs.py
        @@
        -    for row in sheet.findall('.//{*}row'):
        +    for row in sheet.findall('{*}sheetData/{*}row'):
        *** Add File: /tmp/ulch-settings.py
        +import json
        +from datetime import date,timedelta
        +from pathlib import Path
        +from subprocess import run
        +
        +assets=Path('notes/indicators/john-ehlers/ultimate-channel/assets')
        +def compact(item):
        +    return json.dumps(item,ensure_ascii=False)
        +def study(number,title,file,variant,window=None):
        +    market=file=='spy-daily'
        +    data=dict(file='./'+file+'.csv',type='ohlcv',key='input',mnemonic='SPY daily' if market else 'Synthetic bars',delimiter=';',hasHeader=False,dataTimeZone='UTC')
        +    if market:data.update(last=93,warmup=True)
        +    layout=dict(nav=bool(window),linearView='candlesticks' if market else 'line',volumeInPricePane=False,interpolation='linear',pricePaneHeight=340,indicatorPaneHeight=178,margin={'right':45},timeTicksFormat='%b %d')
        +    if window:layout['selection']=dict(zip(['from','to'],[(date(2025,1,1)+timedelta(days=index)).isoformat() for index in window]))
        +    if file.startswith('tone'):data.update(last=512,warmup=True)
        +    lines=['{',f'    "description": {compact(title)},',f'    "data": {compact(data)},','    "layout": {',',\n'.join(f'        "{key}": {compact(value)}' for key,value in layout.items()),'    },','    "indicators": [']
        +    blocks=[]
        +    for slot,period,multiple,color,dash in [(0,5,0.5,'#ffb74d','4,2'),(1,20,1,'#81c784',''),(2,60,2,'#ce93d8','11,3')]:
        +        common=slot==1
        +        if variant in ('base','reverse') and not common: continue
        +        center=period if variant=='center' else 20
        +        span=period if variant=='span' else 20
        +        scale=multiple if variant=='scale' else 1
        +        params=dict(length=center,strLength=span,numStrs=scale)
        +        def line(label,ink=color,pattern=dash,group=None):
        +            item=dict(mnemonic=label,color=ink,width=2.1 if common else 1.8)
        +            if pattern:item['dash']=pattern
        +            if group:item['group']=group
        +            return item
        +        off={'enabled':False}
        +        outputs=[line(f'Center {center}') if common or variant=='center' else off,line(f'STR {span}',group='str') if common or variant=='span' else off,off,off,off]
        +        if variant=='scale':
        +            outputs[2:4]=[line(f'{side} {scale} STR') for side in ('Upper','Lower')]
        +        if variant in ('base','reverse'):
        +            outputs[2]=line('Upper','#ffb74d','6,2')
        +            outputs[3]=line('Lower','#90caf9','10,3')
        +        if variant=='reverse':outputs[4]=dict(mnemonic='Sorted band',color='#ce93d8')
        +        blocks.append('\n'.join(['        {',f'            "identifier": "ultimateChannel", "params": {compact(params)},','            "outputs": {',',\n'.join(f'                "{index}": {compact(item)}' for index,item in enumerate(outputs)),'            }','        }']))
        +    lines.extend([',\n'.join(blocks),'    ]','}'])
        +    text='\n'.join(lines)
        +    run(['apply_patch'],input=f'*** Begin Patch\n*** Add File: {assets}/s{number:02}.json\n+'+text.replace('\n','\n+')+'\n*** End Patch\n',text=True,check=True)
        +study(1,'SPY daily: center and one smoothed true range on either side','spy-daily','base')
        +study(2,'A price step produces a single true-range impulse','step-up','center',(110,220))
        +study(3,'SPY: varying the center period, with range period 20','spy-daily','center')
        +study(4,'SPY: varying the range period, with center period 20','spy-daily','span')
        +study(5,'SPY: one center and three displacement multipliers','spy-daily','scale')
        +study(6,'A sustained range expansion with an unchanged close','expansion','span',(110,220))
        +study(7,'Range contraction: signed boundaries and sorted band','contraction','reverse',(40,100))
        +study(8,'Eight-bar cosine: price and smoothed absolute changes','tone-8','span',(944,1023))
        +study(9,'64-bar cosine: price and smoothed absolute changes','tone-64','span',(768,1023))
        *** End Patch
        PATCH
        assets=notes/indicators/john-ehlers/ultimate-channel/assets; python3 "$assets/inputs.py" ../znote/inputs/john-ehlers/tasc/2024-05*/tips/*.xlsm && python3 /tmp/ulch-settings.py && for num in {1..9}; do /tmp/ulch-istudy "$assets/s0$num.json" /tmp/ulch-s0$num || break; done; head -c 720 /tmp/ulch-s01-data.json; head -c 1150 /tmp/ulch-s07-layout.json
    Success. Updated the following files:
    A /tmp/ulch-settings.py
    M notes/indicators/john-ehlers/ultimate-channel/assets/inputs.py
    Success. Updated the following files:
    A notes/indicators/john-ehlers/ultimate-channel/assets/s01.json
    Success. Updated the following files:
    A notes/indicators/john-ehlers/ultimate-channel/assets/s02.json
    Success. Updated the following files:
    A notes/indicators/john-ehlers/ultimate-channel/assets/s03.json
    Success. Updated the following files:
    A notes/indicators/john-ehlers/ultimate-channel/assets/s04.json
    Success. Updated the following files:
    A notes/indicators/john-ehlers/ultimate-channel/assets/s05.json
    Success. Updated the following files:
    A notes/indicators/john-ehlers/ultimate-channel/assets/s06.json
    Success. Updated the following files:
    A notes/indicators/john-ehlers/ultimate-channel/assets/s07.json
    Success. Updated the following files:
    A notes/indicators/john-ehlers/ultimate-channel/assets/s08.json
    Success. Updated the following files:
    A notes/indicators/john-ehlers/ultimate-channel/assets/s09.json
    wrote /tmp/ulch-s01-data.json and /tmp/ulch-s01-layout.json
    wrote /tmp/ulch-s02-data.json and /tmp/ulch-s02-layout.json
    wrote /tmp/ulch-s03-data.json and /tmp/ulch-s03-layout.json
    wrote /tmp/ulch-s04-data.json and /tmp/ulch-s04-layout.json
    wrote /tmp/ulch-s05-data.json and /tmp/ulch-s05-layout.json
    wrote /tmp/ulch-s06-data.json and /tmp/ulch-s06-layout.json
    wrote /tmp/ulch-s07-data.json and /tmp/ulch-s07-layout.json
    wrote /tmp/ulch-s08-data.json and /tmp/ulch-s08-layout.json
    wrote /tmp/ulch-s09-data.json and /tmp/ulch-s09-layout.json
    {
      "description": "SPY daily: center and one smoothed true range on either side",
      "series": {
        "input": {
          "type": "bar",
          "mnemonic": "SPY daily",
          "data": [
            {
              "time": "2023-11-01T00:00:00Z",
              "open": 419.200012,
              "high": 423.5,
              "low": 418.649994,
              "close": 422.660004,
              "volume": 98068100
            },
            {
              "time": "2023-11-02T00:00:00Z",
              "open": 426.579987,
              "high": 430.920013,
              "low": 426.559998,
              "close": 430.76001,
              "volume": 94938900
            },
            {
              "time": "2023-11-03T00:00:00Z",
              "open": 433.140015,
              "high": 436.290009,
              {
      "axisLeft": true,
      "axisRight": false,
      "crosshair": true,
      "description": "Range contraction: signed boundaries and sorted band",
      "indicatorPanes": [
        {
          "height": 178,
          "lines": [
            {
              "color": "#81c784",
              "interpolation": "linear",
              "series": "ulch-str-20-20-1",
              "width": 2.1
            }
          ],
          "valueFormat": ",.2f",
          "valueMarginPercentageFactor": 0.05
        }
      ],
      "linearView": "line",
      "margin": {
        "bottom": 5,
        "left": 0,
        "right": 45,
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
        "bands": [
          {
            "color": "#ce93d8",
            "interpolation": "linear",
            "series": "ulch-band-20-20-1"
          }
        ],
        "height": 340,
        "lines": [
          {
            "color": "#81c784",
            "interpolation": "linear",
            "series": "ulch-20-20-1",
            "width": 2.1
          },
          {
            "color": "#ffb74d",
            "dash": "6,2",
            "interpolation": "linear",
            "series": "ulch-upper-20-20-1",
            "width
    ✓ • 730ms

## Reasoning

I'm focusing on checking the flat series view when analyzing a line chart. It seems like the default might show bars or candlesticks, so I’ll inspect that closely.

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-channel && ISTUDY=/tmp/ulch-istudy NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules bash assets/run.sh --svg >/tmp/ulch-render.log 2>&1; tail -18 /tmp/ulch-render.log
    Browser logs:
    
    <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-7YPH80 --remote-debugging-pipe --no-startup-window
    <launched> pid=241
    [pid=241][err] [1231/151634.455565:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
    Call log:
      - <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-7YPH80 --remote-debugging-pipe --no-startup-window
      - <launched> pid=241
      - [pid=241][err] [1231/151634.455565:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
      - [pid=241] <gracefully close start>
      - [pid=241] <kill>
      - [pid=241] <will force kill>
      - [pid=241] <process did exit: exitCode=null, signal=SIGTRAP>
      - [pid=241] starting temporary directories cleanup
      - [pid=241] finished temporary directories cleanup
      - [pid=241] <gracefully close end>
    
    Check Playwright and Chromium, or use Save SVG in the viewer.
    ✓ • 886ms

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-channel && ISTUDY=/tmp/ulch-istudy NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules bash assets/run.sh --svg
    wrote /tmp/tmp.HFm2Vzm3tj/chart-data.json and /tmp/tmp.HFm2Vzm3tj/chart-layout.json
    wrote /tmp/tmp.dX8SS1Q7XQ/chart-data.json and /tmp/tmp.dX8SS1Q7XQ/chart-layout.json
    wrote /tmp/tmp.zx4oJIF0LM/chart-data.json and /tmp/tmp.zx4oJIF0LM/chart-layout.json
    wrote /tmp/tmp.SPweKoFEDt/chart-data.json and /tmp/tmp.SPweKoFEDt/chart-layout.json
    wrote /tmp/tmp.cgDJeAOtkx/chart-data.json and /tmp/tmp.cgDJeAOtkx/chart-layout.json
    wrote /tmp/tmp.iOWSmNBokU/chart-data.json and /tmp/tmp.iOWSmNBokU/chart-layout.json
    wrote /tmp/tmp.AhoTinrFau/chart-data.json and /tmp/tmp.AhoTinrFau/chart-layout.json
    wrote /tmp/tmp.vvIup2BMfF/chart-data.json and /tmp/tmp.vvIup2BMfF/chart-layout.json
    wrote /tmp/tmp.unuKiwYvL9/chart-data.json and /tmp/tmp.unuKiwYvL9/chart-layout.json
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s02.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s03.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s04.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s05.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s06.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s07.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s08.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s09.svg
    ✓ • 3.27s

## Activity

    $ python3 - <<'PY'
        import json
        for number in range(1,10):
            records=json.load(open(f'/tmp/ulch-s0{number}-data.json'))['series'];print(number,[(key,record['mnemonic']) for key,record in records.items()]);
            if number==7: print(records['ulch-band-20-20-1']['data'][60])
        PY
        which rsvg-convert; python3 -c 'import PIL, cairosvg'; git status --short; head -30 notes/indicators/john-ehlers/ultimate-bands/assets/signals.cjs; cat notes/indicators/shared/skills/indicator-description/references/step-response.md | sed -n '9,28p'
    1 [('input', 'SPY daily'), ('ulch-20-20-1', 'Center 20'), ('ulch-str-20-20-1', 'STR 20'), ('ulch-upper-20-20-1', 'Upper'), ('ulch-lower-20-20-1', 'Lower')]
    2 [('input', 'Synthetic bars'), ('ulch-5-20-1', 'Center 5'), ('ulch-20-20-1', 'Center 20'), ('ulch-str-20-20-1', 'STR 20'), ('ulch-60-20-1', 'Center 60')]
    3 [('input', 'SPY daily'), ('ulch-5-20-1', 'Center 5'), ('ulch-20-20-1', 'Center 20'), ('ulch-str-20-20-1', 'STR 20'), ('ulch-60-20-1', 'Center 60')]
    4 [('input', 'SPY daily'), ('ulch-str-20-5-1', 'STR 5'), ('ulch-20-20-1', 'Center 20'), ('ulch-str-20-20-1', 'STR 20'), ('ulch-str-20-60-1', 'STR 60')]
    5 [('input', 'SPY daily'), ('ulch-upper-20-20-0-5', 'Upper 0.5 STR'), ('ulch-lower-20-20-0-5', 'Lower 0.5 STR'), ('ulch-20-20-1', 'Center 20'), ('ulch-str-20-20-1', 'STR 20'), ('ulch-upper-20-20-1', 'Upper 1 STR'), ('ulch-lower-20-20-1', 'Lower 1 STR'), ('ulch-upper-20-20-2', 'Upper 2 STR'), ('ulch-lower-20-20-2', 'Lower 2 STR')]
    6 [('input', 'Synthetic bars'), ('ulch-str-20-5-1', 'STR 5'), ('ulch-20-20-1', 'Center 20'), ('ulch-str-20-20-1', 'STR 20'), ('ulch-str-20-60-1', 'STR 60')]
    7 [('input', 'Synthetic bars'), ('ulch-20-20-1', 'Center 20'), ('ulch-str-20-20-1', 'STR 20'), ('ulch-upper-20-20-1', 'Upper'), ('ulch-lower-20-20-1', 'Lower'), ('ulch-band-20-20-1', 'Sorted band')]
    {'time': '2025-03-02T00:00:00Z', 'upper': 113.83479835076999, 'lower': 86.16520164923001}
    8 [('input', 'Synthetic bars'), ('ulch-str-20-5-1', 'STR 5'), ('ulch-20-20-1', 'Center 20'), ('ulch-str-20-20-1', 'STR 20'), ('ulch-str-20-60-1', 'STR 60')]
    9 [('input', 'Synthetic bars'), ('ulch-str-20-5-1', 'STR 5'), ('ulch-20-20-1', 'Center 20'), ('ulch-str-20-20-1', 'STR 20'), ('ulch-str-20-60-1', 'STR 60')]
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
        import PIL, cairosvg
    ModuleNotFoundError: No module named 'cairosvg'
    ?? notes/indicators/john-ehlers/ultimate-channel/
    'use strict';
    
    const { writeFileSync } = require('node:fs');
    const { join } = require('node:path');
    
    function signal(name, count, value) {
        const rows = Array.from({ length: count }, (_, index) => {
            const date = new Date(Date.UTC(2021, 0, index + 1)).toISOString().slice(0, 10);
            return `${date};${value(index)}`;
        });
        writeFileSync(join(__dirname, `${name}.csv`), rows.join('\n') + '\n');
    }
    
    function tone(index, period, amplitude) {
        return 100 + amplitude * Math.sin(2 * Math.PI * (index % period) / period);
    }
    
    signal('impulse', 384, index => index === 128 ? 110 : 100);
    signal('amplitude-change', 1024, index => tone(index, 8, index < 512 ? 1 : 4));
    for (const period of [8, 64]) {
        signal(`tone-${period}`, 1024, index => tone(index, period, 2));
    }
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
    ✓ • 158ms

## Assistant

All five ports passed their targeted tests. I’ll now check each chart against an independent calculation.

## Activity

    $ apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: /tmp/ulch-check.py
        +import math, json, csv, cmath, statistics
        +from pathlib import Path
        +from itertools import pairwise
        +from py.indicators.john_ehlers.ultimate_channel.ultimate_channel import UltimateChannel
        +from py.indicators.john_ehlers.ultimate_channel.params import UltimateChannelParams
        +
        +assets=Path('notes/indicators/john-ehlers/ultimate-channel/assets')
        +def smooth(data,period):
        +    theta=math.sqrt(2)*math.pi/period
        +    decay=math.exp(-theta)
        +    second=2*decay*math.cos(theta)
        +    third=-decay**2
        +    first=(1+second-third)/4
        +    highpass=[0.0]*3
        +    for index in range(3,len(data)):
        +        highpass.append(first*(data[index]-2*data[index-1]+data[index-2])+second*highpass[-1]+third*highpass[-2])
        +    return [price-rapid for price,rapid in zip(data,highpass)]
        +def harmonic(values,period):
        +    return abs(2*sum(value*cmath.exp(-math.tau*1j*index/period) for index,value in enumerate(values))/len(values))
        +def settle(values,target,band):
        +    return max([index for index,value in enumerate(values) if abs(value-target)>band]+[-1])+1
        +def position(values,side):
        +    return round(side(values),7),values.index(side(values))
        +allstudies={}
        +for number in range(1,10):
        +    config=json.loads((assets/f's0{number}.json').read_text())
        +    series=json.load(open(f'/tmp/ulch-s0{number}-data.json'))['series']
        +    rows=list(csv.reader((assets/config['data']['file']).open(),delimiter=';'))
        +    count=len(series['input']['data'])
        +    assert count==config['data'].get('last',len(rows))
        +    prices=[float(row[4]) for row in rows]
        +    spans=[]
        +    for index,row in enumerate(rows):
        +        high,low=map(float,row[2:4]);prior=prices[index-1] if index else prices[0]
        +        assert low<=prices[index]<=high
        +        spans.append(max(high-low,abs(high-prior),abs(low-prior)))
        +    measured={item['mnemonic']:[point['value'] for point in item['data']] for item in series.values() if item['type']=='scalar'}
        +    allstudies[number]=measured
        +    worst=0
        +    for case in config['indicators']:
        +        params=case['params'];scale=params['numStrs']
        +        center=smooth(prices,params['length'])[-count:];span=smooth(spans,params['strLength'])[-count:]
        +        upper=[value+scale*width for value,width in zip(center,span)];lower=[value-scale*width for value,width in zip(center,span)]
        +        for field,expected in enumerate([center,span,upper,lower]):
        +            opts=case['outputs'][str(field)]
        +            if opts.get('enabled',True):
        +                actual=measured[opts['mnemonic']]; assert len(actual)==len(expected)
        +                worst=max(worst,max(abs(left-right) for left,right in zip(actual,expected)))
        +        if number==7:
        +            for band,top,bottom in zip(series['ulch-band-20-20-1']['data'],measured['Upper'],measured['Lower']):
        +                assert sorted([top,bottom])==[band['lower'],band['upper']]
        +    print(number,'independent max abs',worst); assert worst<3e-11
        +    if number in (2,6):
        +        for label,values in measured.items():
        +            track=values[128:]; target=110 if number==2 else 10
        +            print(label,'first',track[0],'max',position(track,max),'min',position(track,min),'settle',settle(track,target if label!='STR 20' or number==6 else 0,0.2 if number==2 else 0.16),'end',track[-1])
        +    if number==7:
        +        track=measured['STR 20'][50:];print('collapse',track[0],position(track,min),[index for index,value in enumerate(track) if value<0][:17],settle(track,0,2),track[-1]);
        +    if number in (8,9):
        +        period=8 if number==8 else 64
        +        for label,values in measured.items():
        +            print(label,'mean',statistics.mean(values),'fundamental',harmonic(values,period),'2nd',harmonic(values,period/2),'min/max',min(values),max(values))
        +        for length in (5,20,60):
        +            trial=UltimateChannel(UltimateChannelParams(length=20,str_length=length,num_strs=1))
        +            small=[100+math.cos(math.tau*index/period) for index in range(1024)]
        +            output=[trial.update(value,value,value) for value in small][-512:]
        +            assert max(abs(item.smoothed_true_range*4-expected) for item,expected in zip(output,measured[f'STR {length}']))<1e-11
        +            assert max(abs((item.center-100)*4-(expected-100)) for item,expected in zip(output,measured['Center 20']))<1e-10
        +    if number==1:
        +        market=rows[-count:];marketspans=spans[-count:];zero=UltimateChannel(UltimateChannelParams(length=20,str_length=20,num_strs=0))
        +        for row in rows:
        +            result=zero.update(float(row[4]),float(row[2]),float(row[3]));assert result.upper==result.center==result.lower
        +center=allstudies[1]['Center 20'];span=allstudies[1]['STR 20']
        +for index,row in enumerate(market):
        +    price=float(row[4]);ratio=(price-center[index])/span[index]
        +    if abs(ratio)>=1 or row[0] in ['2023-11-13','2023-11-14','2023-11-15','2024-02-22','2024-02-23','2024-02-13','2024-02-14','2024-02-15','2024-02-16','2023-12-21','2023-12-22','2024-01-04','2024-01-05','2024-01-08']:
        +        print(row[0],'C TR centers5/20/60 STRs5/20/60 D U scaled',*(round(value,4) for value in [price,marketspans[index],*[allstudies[3][f'Center {period}'][index] for period in (5,20,60)],*[allstudies[4][f'STR {period}'][index] for period in (5,20,60)],center[index]-span[index],center[index]+span[index],ratio]))
        *** Add File: /tmp/ulch-view.cjs
        +const { chromium } = require('playwright');
        +const { resolve } = require('path');
        +const { pathToFileURL } = require('url');
        +(async()=>{
        +    const browser=await chromium.launch();
        +    const page=await browser.newPage({viewport:{width:1440,height:1100}});
        +    for (const file of process.argv.slice(2)) {
        +        await page.goto(pathToFileURL(resolve(file)).href);
        +        const svg=page.locator('svg').first();
        +        console.log(file,await svg.evaluate(root=>{const box=root.getBoundingClientRect();return [box.width,box.height,[...root.querySelectorAll('text')].filter(item=>{const pos=item.getBoundingClientRect();return pos.x<box.x-1||pos.y<box.y-1||pos.right>box.right+1||pos.bottom>box.bottom+1}).map(item=>item.textContent).slice(0,10)]}));
        +        await svg.screenshot({path:`/tmp/ulch-${file.split('/').pop()}.png`});
        +    }
        +    await browser.close();
        +})();
        *** End Patch
        PATCH
        PYTHONPATH=. python3 /tmp/ulch-check.py; ls notes/indicators/john-ehlers/ultimate-channel/assets/*.svg | wc -l; head -35 py/indicators/john_ehlers/ultimate_channel/params.py
    Success. Updated the following files:
    A /tmp/ulch-check.py
    A /tmp/ulch-view.cjs
    1 independent max abs 5.115907697472721e-13
    2 independent max abs 9.805489753489383e-13
    Center 5 first 105.78073045561774 max (112.0312032, 1) min (105.7807305, 0) settle 4 end 110
    Center 20 first 101.99118821291412 max (112.0712869, 7) min (101.9911882, 0) settle 16 end 110.00000000000013
    STR 20 first 1.9911882129141212 max (3.5059038, 1) min (-0.2960273, 11) settle 14 end 1.1172735718749884e-24
    Center 60 first 100.71371763523555 max (112.0788632, 21) min (100.7137176, 0) settle 47 end 109.99999994355991
    3 independent max abs 1.3642420526593924e-12
    4 independent max abs 5.115907697472721e-13
    5 independent max abs 5.115907697472721e-13
    6 independent max abs 1.7053025658242404e-13
    STR 5 first 6.624584364494192 max (11.6249625, 1) min (6.6245844, 0) settle 4 end 9.999999999999998
    Center 20 first 100 max (100, 0) min (100, 0) settle 256 end 100
    STR 20 first 3.592950570331297 max (11.6570295, 7) min (3.5929506, 0) settle 16 end 10.000000000000005
    STR 60 first 2.5709741081884445 max (11.6630906, 21) min (2.5709741, 0) settle 47 end 9.999999954847311
    7 independent max abs 4.263256414560601e-14
    collapse 80.08811787085878 (-20.7128692, 7) [4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 32, 33, 34] 16 2.79986304051681e-06
    8 independent max abs 1.8474111129762605e-13
    STR 5 mean 1.9999999999999998 fundamental 1.8301910551867684e-15 2nd 1.067315818483341 min/max 0.9439954247809453 3.0560045752190326
    Center 20 mean 100.00000000000001 fundamental 2.2099642071273635 2nd 1.7236265084045284e-13 min/max 97.89090622965216 102.10909377034781
    STR 20 mean 1.9999999999999998 fundamental 9.381507045257713e-16 2nd 0.26377733780450013 min/max 1.7931497586490857 2.206850241350923
    STR 60 mean 2.0000000000000004 fundamental 7.157173678798564e-16 2nd 0.0868905004975069 min/max 1.9363160013202685 2.0636839986797435
    9 independent max abs 1.4210854715202004e-13
    STR 5 mean 0.25 fundamental 1.1421823384124772e-16 2nd 0.17042899614948 min/max 0.003195157176816822 0.39451517172289674
    Center 20 mean 99.99999999999999 fundamental 4.351967991944942 2nd 4.370849265288754e-14 min/max 95.65144370843932 104.3485562915606
    STR 20 mean 0.25 fundamental 1.0762815427924038e-16 2nd 0.2065701080418846 min/max -0.00962622058304658 0.4306572322426133
    STR 60 mean 0.25 fundamental 2.7768929321751643e-16 2nd 0.12865273206465017 min/max 0.11358501142956048 0.3709080666174117
    2023-11-01 C TR centers5/20/60 STRs5/20/60 D U scaled 422.66 5.3 422.11 413.6654 417.2255 4.6091 5.1386 5.9334 408.5268 418.804 1.7504
    2023-11-02 C TR centers5/20/60 STRs5/20/60 D U scaled 430.76 8.26 429.065 418.0096 417.8693 6.9455 5.679 6.0652 412.3306 423.6887 2.2452
    2023-11-03 C TR centers5/20/60 STRs5/20/60 D U scaled 434.69 5.53 435.6634 423.8786 419.3731 7.366 6.1584 6.2025 417.7201 430.037 1.7556
    2023-11-06 C TR centers5/20/60 STRs5/20/60 D U scaled 435.69 2.47 437.7177 429.323 421.1578 3.7836 5.3712 5.9148 423.9519 434.6942 1.1854
    2023-11-09 C TR centers5/20/60 STRs5/20/60 D U scaled 433.84 5.07 435.5157 438.5887 426.3214 4.2186 3.5234 4.9322 435.0653 442.1122 -1.3478
    2023-11-13 C TR centers5/20/60 STRs5/20/60 D U scaled 440.19 2.91 441.1238 441.9447 429.8785 5.4657 4.5076 4.993 437.4371 446.4523 -0.3893
    2023-11-14 C TR centers5/20/60 STRs5/20/60 D U scaled 448.73 9.87 446.0262 444.6888 432.2392 6.5602 5.2322 5.1486 439.4566 449.921 0.7724
    2023-11-15 C TR centers5/20/60 STRs5/20/60 D U scaled 449.68 2.65 451.3223 448.32 435.0767 6.4843 5.7366 5.2769 442.5835 454.0566 0.2371
    2023-11-24 C TR centers5/20/60 STRs5/20/60 D U scaled 455.3 0.77 455.5444 457.8487 449.8482 1.687 2.2424 3.4035 455.6063 460.091 -1.1366
    2023-11-27 C TR centers5/20/60 STRs5/20/60 D U scaled 454.48 1.41 455.1292 458.0136 451.749 0.6873 1.5243 2.9579 456.4894 459.5379 -2.3182
    2023-11-28 C TR centers5/20/60 STRs5/20/60 D U scaled 454.93 2.77 454.6895 457.7988 453.3937 1.9363 1.4277 2.6974 456.3712 459.2265 -2.0094
    2023-11-29 C TR centers5/20/60 STRs5/20/60 D U scaled 454.61 4.12 454.7004 457.4425 454.8347 3.8141 1.9577 2.66 455.4848 459.4002 -1.4468
    2023-12-13 C TR centers5/20/60 STRs5/20/60 D U scaled 470.5 6.66 468.6791 464.2968 465.6327 5.3617 4.2365 3.2564 460.0603 468.5333 1.4642
    2023-12-20 C TR centers5/20/60 STRs5/20/60 D U scaled 468.26 8.08 471.8587 474.4689 473.3028 5.5813 4.7435 3.934 469.7254 479.2124 -1.3089
    2023-12-21 C TR centers5/20/60 STRs5/20/60 D U scaled 472.7 4.72 470.1016 474.1276 474.1071 7.0072 5.4768 4.2997 468.6508 479.6045 -0.2607
    2023-12-22 C TR centers5/20/60 STRs5/20/60 D U scaled 473.65 3.68 473.1664 474.6937 475.1484 4.3098 5.1439 4.3225 469.5498 479.8377 -0.2029
    2023-12-29 C TR centers5/20/60 STRs5/20/60 D U scaled 475.31 3.73 476.1823 477.6209 479.1826 2.3624 2.2816 3.4577 475.3393 479.9025 -1.0129
    2024-01-02 C TR centers5/20/60 STRs5/20/60 D U scaled 472.65 4.82 473.5488 476.8372 479.5401 4.7262 2.7883 3.5489 474.0489 479.6255 -1.5017
    2024-01-03 C TR centers5/20/60 STRs5/20/60 D U scaled 468.79 4.48 469.6149 474.8106 479.3265 5.266 3.3801 3.6886 471.4305 478.1906 -1.7812
    2024-01-04 C TR centers5/20/60 STRs5/20/60 D U scaled 467.28 3.91 466.5643 472.1183 478.6713 4.4305 3.6788 3.7538 468.4396 475.7971 -1.3152
    2024-01-05 C TR centers5/20/60 STRs5/20/60 D U scaled 467.92 4.01 466.5022 469.8959 477.9359 3.8643 3.8175 3.7811 466.0784 473.7134 -0.5176
    2024-01-08 C TR centers5/20/60 STRs5/20/60 D U scaled 474.6 6.83 471.4373 469.7468 477.719 5.5188 4.4992 4.0148 465.2476 474.246 1.0787
    2024-01-19 C TR centers5/20/60 STRs5/20/60 D U scaled 482.43 6.23 480.2018 477.1376 479.1373 5.806 4.9789 4.5708 472.1586 482.1165 1.063
    2024-01-31 C TR centers5/20/60 STRs5/20/60 D U scaled 482.88 8.03 486.8185 491.1171 487.9721 4.9886 3.4291 3.7842 487.688 494.5463 -2.4021
    2024-02-13 C TR centers5/20/60 STRs5/20/60 D U scaled 494.08 10.26 497.4569 500.9477 498.754 7.4794 4.3253 4.2844 496.6224 505.273 -1.5878
    2024-02-14 C TR centers5/20/60 STRs5/20/60 D U scaled 498.57 4.99 495.3573 500.0241 499.3218 8.7214 5.6894 4.7701 494.3347 505.7135 -0.2556
    2024-02-15 C TR centers5/20/60 STRs5/20/60 D U scaled 502.01 3.63 500.2159 500.7184 500.3469 4.3856 5.3969 4.7449 495.3215 506.1154 0.2393
    2024-02-16 C TR centers5/20/60 STRs5/20/60 D U scaled 499.51 4.12 501.6292 501.317 501.2974 3.1002 4.9503 4.6566 496.3667 506.2673 -0.365
    2024-02-22 C TR centers5/20/60 STRs5/20/60 D U scaled 507.5 11.28 502.6127 500.7353 502.7851 8.0849 5.8512 5.1021 494.8841 506.5865 1.1561
    2024-02-23 C TR centers5/20/60 STRs5/20/60 D U scaled 507.85 3.03 509.6662 503.7707 504.2903 7.8946 6.5521 5.4465 497.2186 510.3228 0.6226
    2024-03-05 C TR centers5/20/60 STRs5/20/60 D U scaled 507.18 7.39 510.1789 512.0195 511.5152 4.8881 3.8161 4.3161 508.2034 515.8355 -1.2682
    2024-03-15 C TR centers5/20/60 STRs5/20/60 D U scaled 509.83 6.828 511.9559 515.277 517.033 6.2083 5.3557 5.1229 509.9213 520.6328 -1.017
    9
    """Parameters for Ehlers' Ultimate Channel."""
    
    from __future__ import annotations
    
    from dataclasses import dataclass
    from typing import Optional
    
    from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
    from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
    from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
    from ...core.component_triple_mnemonic import component_triple_mnemonic
    
    
    @dataclass
    class UltimateChannelParams:
        """Parameters to create an instance of UltimateChannel."""
    
        length: float = 20.0
        """Critical period of the center Ultimate Smoother in bars.
    
        Must be a finite real >= 1.0 (fractional periods supported). Default is 20.0.
        """
    
        str_length: float = 20.0
        """Critical period of the true-range Ultimate Smoother in bars.
    
        Must be a finite real >= 1.0 (fractional periods supported). Default is 20.0.
        """
    
        num_strs: float = 1.0
        """Nonnegative channel width multiplier applied to smoothed true range.
    
        Must be a finite real >= 0.0. Default is 1.0.
        """
    
    ✓ • 117ms

## Activity

    $ NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules node /tmp/ulch-view.cjs notes/indicators/john-ehlers/ultimate-channel/assets/s*.svg && montage /tmp/ulch-s*.svg.png -tile 2x5 -geometry '590x300+2+3' -background '#15171c' /tmp/ulch-montage.png
    notes/indicators/john-ehlers/ultimate-channel/assets/s01.svg [ 1416, 580, [] ]
    notes/indicators/john-ehlers/ultimate-channel/assets/s02.svg [ 1416, 632, [] ]
    notes/indicators/john-ehlers/ultimate-channel/assets/s03.svg [ 1416, 580, [] ]
    notes/indicators/john-ehlers/ultimate-channel/assets/s04.svg [ 1416, 580, [] ]
    notes/indicators/john-ehlers/ultimate-channel/assets/s05.svg [ 1416, 580, [] ]
    notes/indicators/john-ehlers/ultimate-channel/assets/s06.svg [ 1416, 632, [] ]
    notes/indicators/john-ehlers/ultimate-channel/assets/s07.svg [ 1416, 632, [] ]
    notes/indicators/john-ehlers/ultimate-channel/assets/s08.svg [ 1416, 632, [] ]
    notes/indicators/john-ehlers/ultimate-channel/assets/s09.svg [ 1416, 632, [] ]
    ✓ • 1.95s

## Activity

    Viewed image /tmp/ulch-montage.png

## Reasoning

I'm focusing on enhancing the chart visuals by ensuring the high-low bars in s06 are visible, adjusting band alpha in s07, and exploring the zoom features in s05. I'll also look at s01.

## Activity

    Viewed image /tmp/ulch-s07.svg.png

## Activity

    $ rg -n 'nav|linearView|Sorted band|"selection"' notes/indicators/john-ehlers/ultimate-channel/assets/s0{5,6,7}.json; python3 - <<'PY'
        import json
        entries=json.load(open('/tmp/ulch-s01-data.json'))['series'];
        for index,row in enumerate(entries['input']['data']):
            if row['time'][:10] in ('2023-12-19','2023-12-28','2023-11-22','2023-11-24','2023-11-30','2023-12-01','2024-02-12','2024-02-13','2024-02-14','2023-12-20','2023-12-29','2024-02-21','2024-02-22','2024-02-23'):print(row['time'][:10],row['close'],*[round(item['data'][index]['value'],3) for item in entries.values() if item['type']=='scalar'])
        PY
        ls -l /tmp/ulch-istudy; which bibtex; python3 -c 'import bibtexparser'; git ls-files --others --exclude-standard notes/indicators/john-ehlers/ultimate-channel | wc -l; cat notes/indicators/john-ehlers/ultimate-bands/readme.md | tail -39
    notes/indicators/john-ehlers/ultimate-channel/assets/s07.json:5:        "nav": true,
    notes/indicators/john-ehlers/ultimate-channel/assets/s07.json:6:        "linearView": "line",
    notes/indicators/john-ehlers/ultimate-channel/assets/s07.json:13:        "selection": {"from": "2025-02-10", "to": "2025-04-11"}
    notes/indicators/john-ehlers/ultimate-channel/assets/s07.json:23:                "4": {"mnemonic": "Sorted band", "color": "#ce93d8"}
    notes/indicators/john-ehlers/ultimate-channel/assets/s06.json:5:        "nav": true,
    notes/indicators/john-ehlers/ultimate-channel/assets/s06.json:6:        "linearView": "line",
    notes/indicators/john-ehlers/ultimate-channel/assets/s06.json:13:        "selection": {"from": "2025-04-21", "to": "2025-08-09"}
    notes/indicators/john-ehlers/ultimate-channel/assets/s05.json:5:        "nav": false,
    notes/indicators/john-ehlers/ultimate-channel/assets/s05.json:6:        "linearView": "candlesticks",
    2023-11-22 455.019989 457.092 2.797 459.889 454.295
    2023-11-24 455.299988 457.849 2.242 460.091 455.606
    2023-11-30 456.399994 457.295 2.545 459.84 454.751
    2023-12-01 459.100006 457.954 3.091 461.045 454.862
    2023-12-19 474.839996 473.977 4.245 478.221 469.732
    2023-12-20 468.26001 474.469 4.744 479.212 469.725
    2023-12-28 476.690002 477.389 2.616 480.004 474.773
    2023-12-29 475.309998 477.621 2.282 479.903 475.339
    2024-02-12 500.980011 501.218 3.035 504.254 498.183
    2024-02-13 494.079987 500.948 4.325 505.273 496.622
    2024-02-14 498.570007 500.024 5.689 505.713 494.335
    2024-02-21 497.209991 499.505 4.725 504.23 494.781
    2024-02-22 507.5 500.735 5.851 506.586 494.884
    2024-02-23 507.850006 503.771 6.552 510.323 497.219
    -rwxr-xr-x 1 dev dev 9593043 Dec 31 15:13 /tmp/ulch-istudy
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
        import bibtexparser
    ModuleNotFoundError: No module named 'bibtexparser'
    35
    
    When $2N/P$ is an integer, the sine in the numerator vanishes. Otherwise the partial window generally leaves some phase dependence. This is a prediction for one settled input, not a transfer function for the bands. The zero-sum condition still applies when converting $Q_t$ into a scale.
    
    ## Appendix B. Dispersion and the crossing bound
    
    Let $\bar e_t$ be the mean of the $N$ errors in the current window. Expanding the centered squares and using $\sum_{k=0}^{N-1}e_{t-k}=N\bar e_t$ gives
    
    $$
    \frac{Q_t}{N}=\frac{1}{N}\sum_{k=0}^{N-1}(e_{t-k}-\bar e_t)^2+\bar e_t^2.
    $$
    
    Thus RMS includes any persistent offset. For errors 1, 1, 1 and 1, centered standard deviation is zero while RMS is one. The identity describes the raw mean square, not a previously stored scale retained at zero.
    
    Every square is nonnegative and the window includes the current error. For $Q_t>0$,
    
    $$
    e_t^2\le Q_t=N\sigma_t^2,\qquad \lvert e_t\rvert\le\sqrt N\,\sigma_t.
    $$
    
    If $Q_t=0$, the current error is zero and the inequality still holds. Consequently **a strict same-sample breach is impossible for $m\ge\sqrt N$** in exact arithmetic. The first step observation in Figure 6 attains the bound because the preceding errors vanish. At $N=1,m=1$ a nonzero error places the price exactly on a boundary. Neither result applies to a comparison with yesterday's bands.
    
    ## Appendix C. Versions and reproduction
    
    The May TradeStation listing uses all $N$ paired errors and retains the scale on a zero sum. The accompanying TradingView Pine v5 listing calls `ta.stdev` on the residuals, subtracting their window mean, and begins recursion at zero-based index 4 rather than 3 (Technical Analysis, Inc., 2024, TradeStation and TradingView sections). These variants need not agree even with identical visible settings. The magazine references use publisher pagination; the MESA manuscripts are undated.
    
    The `ultimateBands` factory exposes center, residual scale, upper, lower and a band containing the same two boundaries, in that order. The [Go calculation](../../../../go/indicators/johnehlers/ultimatebands/ultimatebands.go) and [TypeScript calculation](../../../../ts/indicators/john-ehlers/ultimate-bands/ultimate-bands.ts) sum squares newest first on each update. The study settings suppress duplicate representations of the boundaries. At multiplier 1 the RMS pane also gives the half-width.
    
    The [market settings](../../shared/data/ant-settings.json) read [ANT trade records](../../shared/data/ant.csv) in supplied order, warm up on preceding rows and emit the last 2,048. Zooming changes the display, not the history. Counts use both endpoints of the 421-observation interval. Synthetic time labels are placeholders; index zero always denotes the first value. The [step](assets/step-up.json) and [reversal](assets/ramp-reversal.json) use the shared generator. The [remaining signal definitions](assets/signals.cjs) specify the impulse and phase-aligned sine waves.
    
    From the repository root, with Go, Node.js and Python 3.10+ available:
    
    ```bash
    (cd go && go build -o istudy ./cmd/istudy)
    cd notes/indicators/john-ehlers/ultimate-bands
    bash assets/run.sh --svg
    python3 assets/measure.py
    ```
    
    The [runner](assets/run.sh) regenerates the CSV inputs and standalone HTML charts. The `--svg` option requires Node-resolvable Playwright and Chromium; omit it for HTML alone. The [measurement script](assets/measure.py) recomputes the studies, checks the centers and widths against the complementary high-pass recurrence, and reports the statistics used in the figures. Its absolute tolerance of $10^{-11}$ price units allows for different arithmetic order in the two recurrences. It checks the periodic RMS against the analytical gain separately. All measurements use sample values, not interpolated chart positions.
    ✓ • 135ms

## Assistant

The checks found a useful counterexample: SPY closed higher on November 24 but crossed below the channel. I’ll zoom the multiplier chart to show why.

## Activity

    $ apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: notes/indicators/john-ehlers/ultimate-channel/assets/s05.json
        @@
        -        "nav": false,
        +        "nav": true,
        +        "selection": {"from": "2023-11-08", "to": "2023-12-01"},
        *** Update File: notes/indicators/john-ehlers/ultimate-channel/assets/s06.json
        @@
        -        "linearView": "line",
        +        "linearView": "bars",
        *** Update File: notes/indicators/john-ehlers/ultimate-channel/assets/s07.json
        @@
        -        "linearView": "line",
        +        "linearView": "bars",
        @@
        -                "4": {"mnemonic": "Sorted band", "color": "#ce93d8"}
        +                "4": {"mnemonic": "Sorted band", "color": "rgba(206,147,216,0.25)"}
        *** End Patch
        PATCH
        head -75 notes/indicators/john-ehlers/ultimate-bands/assets/measure.py; ls -l notes/indicators/john-ehlers/ultimate-channel/assets | tail -12; ls -l /tmp/ulb.9HQ8xL/node_modules | head; rg -n 'bar_index|ta.tr|math.pi|1.414' ../znote/inputs/john-ehlers/tasc/2024-05*/tips/tradingview-ultimate-channels-bands.pine; rg -n 'passthroughCount|minPeriod|SmoothedTrueRange|Center' go/indicators/johnehlers/ultimatechannel/ultimatechannel.go | head -18
    Success. Updated the following files:
    M notes/indicators/john-ehlers/ultimate-channel/assets/s05.json
    M notes/indicators/john-ehlers/ultimate-channel/assets/s06.json
    M notes/indicators/john-ehlers/ultimate-channel/assets/s07.json
    """Check the plotted series against a complementary high-pass and summarize the studies."""
    
    import cmath
    import json
    import math
    import os
    from pathlib import Path
    import statistics
    import subprocess
    import tempfile
    
    
    ASSETS = Path(__file__).resolve().parent
    ISTUDY = os.environ.get('ISTUDY', ASSETS.parents[4] / 'go/istudy')
    
    
    def coefficients(length):
        angle = math.sqrt(2) * math.pi / length
        decay = math.exp(-angle)
        second = 2 * decay * math.cos(angle)
        third = -decay ** 2
        return (1 + second - third) / 4, second, third
    
    
    def check_series(prices, centers, widths, length):
        first, second, third = coefficients(length)
        errors = [0.0] * 3
        for index in range(3, len(prices)):
            change = prices[index] - 2 * prices[index - 1] + prices[index - 2]
            errors.append(first * change + second * errors[-1] + third * errors[-2])
        scale = 0.0
        start = len(prices) - len(centers)
        for index, (price, center, width) in enumerate(zip(prices[start:], centers, widths, strict=True), start):
            assert abs(price - center - errors[index]) < 1e-11
            if index < length - 1:
                assert width is None
                continue
            total = math.fsum(error ** 2 for error in errors[index + 1 - length:index + 1])
            if total:
                scale = math.sqrt(total / length)
            assert abs(width - scale) < 1e-11
    
    
    def summarize(stem, series):
        market = 'ant' in series
        rows = series['ant' if market else 'input']['data']
        prices = [row['price' if market else 'value'] for row in rows]
        times = [row['time'] for row in rows]
    
        def values(key):
            data = series[key]['data']
            assert [row['time'] for row in data] == times
            return [row['value'] for row in data]
    
        full_prices = prices
        if market:
            view = [index for index, time in enumerate(times)
                    if '2026-12-11T09:15:00' <= time <= '2026-12-11T16:15:00']
            assert len(view) == 421
            history = (ASSETS / '../../../shared/data/ant.csv').read_text().splitlines()
            full_prices = [float(row.split(';')[1]) for row in history]
            assert full_prices[-len(prices):] == prices
        for length in ([20] if stem in ('s01', 's04') else [10, 20, 40]):
            centers = values(f'ulb-{length}-1')
            widths = values(f'ulb-sd-{length}-1')
            check_series(full_prices, centers, widths, length)
            print(stem, length, end=': ')
            if market:
                peak = max(view, key=widths.__getitem__)
                print('mean, peak, time', statistics.mean(widths[index] for index in view), widths[peak], times[peak])
                if stem in ('s01', 's04'):
                    for multiplier in ([1] if stem == 's01' else [0.5, 1, 2]):
                        suffix = str(multiplier).replace('.', '-')
                        upper = values(f'ulb-upper-20-{suffix}')
                        lower = values(f'ulb-lower-20-{suffix}')
    -rw-r--r-- 1 dev dev   1227 Dec 31 15:19 s07.json
    -rw-r--r-- 1 dev dev  41153 Dec 31 15:16 s07.svg
    -rw-r--r-- 1 dev dev 689913 Dec 31 15:16 s08.html
    -rw-r--r-- 1 dev dev   1972 Dec 31 15:16 s08.json
    -rw-r--r-- 1 dev dev 112459 Dec 31 15:16 s08.svg
    -rw-r--r-- 1 dev dev 698182 Dec 31 15:16 s09.html
    -rw-r--r-- 1 dev dev   1970 Dec 31 15:16 s09.json
    -rw-r--r-- 1 dev dev 111576 Dec 31 15:17 s09.svg
    -rw-r--r-- 1 dev dev  13952 Dec 31 15:16 spy-daily.csv
    -rw-r--r-- 1 dev dev  11904 Dec 31 15:16 step-up.csv
    -rw-r--r-- 1 dev dev  84236 Dec 31 15:16 tone-64.csv
    -rw-r--r-- 1 dev dev  71736 Dec 31 15:16 tone-8.csv
    total 8
    drwxr-xr-x 4 dev dev 4096 Dec 31 14:41 commander
    drwxr-xr-x 6 dev dev 4096 Dec 31 14:41 katex
    30:    float a1 = math.exp(-1.414 * math.pi / period)
    31:    float c2 = 2.0 * a1 * math.cos(1.414 * math.pi / period)
    35:    if bar_index >= 4
    52:    float str = UltimateSmoother(ta.tr,lengthSTR) * mult
    18:    minPeriod        = 1.0
    19:    passthroughCount = 3
    28:    Center            float64
    29:    SmoothedTrueRange float64
    48:    Center            SmootherState
    49:    SmoothedTrueRange SmootherState
    55:        Center:            nan,
    56:        SmoothedTrueRange: nan,
    97:    if f.count < passthroughCount {
    179:    if !isFiniteFloat(source.Length) || source.Length < minPeriod {
    182:    if !isFiniteFloat(source.StrLength) || source.StrLength < minPeriod {
    215:    mStr := resolved.SmoothedTrueRangeMnemonic()
    287:// Center returns the latest published Ultimate Smoother center value.
    288:func (s *UltimateChannel) Center() float64 {
    292:    return s.lastOutput.Center
    295:// SmoothedTrueRange returns the latest published smoothed true range value.
    296:func (s *UltimateChannel) SmoothedTrueRange() float64 {
    300:    return s.lastOutput.SmoothedTrueRange
    ✓ • 0ms

## Assistant

I’ll draw the gap and filter diagrams, then recheck the revised charts.

## Activity

    file changes: Completed · 2 changes
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/channel-construction.svg
    <svg xmlns="http://www.w3.org/2000/svg" width="1120" height="368" viewBox="0 0 1120 368">
      <title>Two independent filters and one signed displacement</title>
      <desc>The center filter processes closes with period P. A separate filter processes true ranges with period R. Multiplying the latter output by m gives the displacement to add to and subtract from the center.</desc>
      <defs>
        <marker id="tip" viewBox="0 0 10 10" markerWidth="8" markerHeight="8" refX="9" refY="5" orient="auto"><path d="M0 0L10 5L0 10Z" fill="#b9c6d8"/></marker>
      </defs>
      <rect width="1120" height="368" fill="#191d24"/>
      <g font-family="sans-serif" text-anchor="middle" font-size="19" fill="#f1f5fa">
        <g fill="#232b36" stroke-width="2">
          <rect x="26" y="49" width="222" height="94" rx="10" stroke="#7591ae"/>
          <rect x="26" y="207" width="222" height="94" rx="10" stroke="#7591ae"/>
          <rect x="312" y="49" width="244" height="94" rx="10" stroke="#81c784"/>
          <rect x="312" y="207" width="244" height="94" rx="10" stroke="#ffb74d"/>
          <rect x="624" y="216" width="124" height="76" rx="10" stroke="#ffb74d"/>
          <rect x="839" y="49" width="253" height="252" rx="12" stroke="#8297b4"/>
        </g>
        <g fill="none" stroke="#b9c6d8" stroke-width="2.5" marker-end="url(#tip)">
          <path d="M248 96H308"/><path d="M248 254H308"/><path d="M556 96H835"/>
          <path d="M556 254H620"/><path d="M748 254H835"/>
        </g>
        <text x="137" y="91">Current close</text><text x="137" y="119" fill="#c4d9f5">C</text>
        <text x="137" y="243">High, low and</text><text x="137" y="271">previous close</text>
        <text x="434" y="89" fill="#a4dda7">Ultimate Smoother P</text><text x="434" y="118">Close history</text>
        <text x="434" y="247" fill="#ffca7c">Ultimate Smoother R</text><text x="434" y="276">Range history</text>
        <text x="280" y="239" fill="#ffca7c">TR</text><text x="589" y="239" fill="#ffca7c">S</text>
        <text x="696" y="81" fill="#a4dda7">Center M</text><text x="686" y="262" font-size="24">× m</text>
        <text x="794" y="239" fill="#ffca7c">mS</text>
        <text x="965" y="100">Upper</text><text x="965" y="139" font-size="26"><tspan fill="#a4dda7">M</tspan> + <tspan fill="#ffca7c">mS</tspan></text>
        <path d="M863 175H1068" stroke="#5c6879"/>
        <text x="965" y="218">Lower</text><text x="965" y="257" font-size="26"><tspan fill="#a4dda7">M</tspan> − <tspan fill="#ffca7c">mS</tspan></text>
        <text x="560" y="344" fill="#c3cfdf" font-size="17">Each filter advances once per valid bar. The current close becomes the next bar’s reference.</text>
      </g>
    </svg>
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/true-range.svg
    <svg xmlns="http://www.w3.org/2000/svg" width="1120" height="396" viewBox="0 0 1120 396">
      <title>True range includes the previous close</title>
      <desc>At a previous close of 100, a bar from 98 to 102 has true range 4. A bar from 110 to 112 and a bar from 88 to 90 each have true range 12, although both have a high minus low of 2.</desc>
      <rect width="1120" height="396" fill="#191d24"/>
      <g font-family="sans-serif" fill="#f1f5fa" font-size="18">
        <g text-anchor="middle" font-weight="bold" font-size="22">
          <text x="202" y="38">Inside the bar</text><text x="560" y="38">Gap up</text><text x="918" y="38">Gap down</text>
        </g>
        <path d="M381 20V377M739 20V377" stroke="#414956"/>
        <path d="M28 206H1092" stroke="#aebacc" stroke-width="2" stroke-dasharray="6 6"/>
        <g fill="#cad4e3" font-size="16">
          <text x="32" y="193">Prior close 100</text><text x="399" y="193">Prior close 100</text><text x="757" y="193">Prior close 100</text>
        </g>
        <path d="M550 106V206M908 206V306" stroke="#ffb74d" stroke-width="5" stroke-dasharray="7 4"/>
        <path d="M192 186V226M550 86V106M908 306V326" stroke="#8ac9ff" stroke-width="12"/>
        <path d="M173 186H211M173 226H211M531 86H569M531 106H569M889 306H927M889 326H927" stroke="#8ac9ff" stroke-width="3"/>
        <g text-anchor="end" fill="#bfe0ff">
          <text x="164" y="188">102</text><text x="164" y="236">98</text>
          <text x="522" y="88">112</text><text x="522" y="116">110</text>
          <text x="880" y="308">90</text><text x="880" y="336">88</text>
        </g>
        <path d="M231 186H246V226H231M589 86H604V206H589M947 206H962V326H947" fill="none" stroke="#81c784" stroke-width="3"/>
        <g fill="#a4dda7" font-weight="bold">
          <text x="258" y="198">TR = 4</text><text x="616" y="153">TR = 12</text><text x="974" y="273">TR = 12</text>
        </g>
        <g text-anchor="middle" font-size="18">
          <text x="202" y="369">4 within the bar</text>
          <text x="560" y="369">2 within the bar <tspan fill="#ffbf60">+ 10 gap</tspan></text>
          <text x="918" y="369">2 within the bar <tspan fill="#ffbf60">+ 10 gap</tspan></text>
        </g>
      </g>
    </svg>

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-channel && export ISTUDY=/tmp/ulch-istudy NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules && bash assets/run.sh --svg && node /tmp/ulch-view.cjs assets/*.svg && montage /tmp/ulch-{true-range,channel-construction,s05,s06,s07}.svg.png -tile 1x5 -geometry '820x380+1+2' -background '#15171c' /tmp/ulch-updated.png
    wrote /tmp/tmp.tY4eThxrWl/chart-data.json and /tmp/tmp.tY4eThxrWl/chart-layout.json
    wrote /tmp/tmp.UDCilAVuF1/chart-data.json and /tmp/tmp.UDCilAVuF1/chart-layout.json
    wrote /tmp/tmp.HESRicaPbD/chart-data.json and /tmp/tmp.HESRicaPbD/chart-layout.json
    wrote /tmp/tmp.JE9d3MYQ2f/chart-data.json and /tmp/tmp.JE9d3MYQ2f/chart-layout.json
    wrote /tmp/tmp.5ESkbVvszN/chart-data.json and /tmp/tmp.5ESkbVvszN/chart-layout.json
    wrote /tmp/tmp.nJU6Z7G4K9/chart-data.json and /tmp/tmp.nJU6Z7G4K9/chart-layout.json
    wrote /tmp/tmp.XdJ4xT6D8O/chart-data.json and /tmp/tmp.XdJ4xT6D8O/chart-layout.json
    wrote /tmp/tmp.g4MGIZ3Fdw/chart-data.json and /tmp/tmp.g4MGIZ3Fdw/chart-layout.json
    wrote /tmp/tmp.os7zhMniOG/chart-data.json and /tmp/tmp.os7zhMniOG/chart-layout.json
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s02.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s03.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s04.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s05.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s06.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s07.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s08.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s09.svg
    assets/channel-construction.svg [ 1120, 368, [] ]
    assets/s01.svg [ 1416, 580, [] ]
    assets/s02.svg [ 1416, 632, [] ]
    assets/s03.svg [ 1416, 580, [] ]
    assets/s04.svg [ 1416, 580, [] ]
    assets/s05.svg [ 1416, 632, [] ]
    assets/s06.svg [ 1416, 632, [] ]
    assets/s07.svg [ 1416, 632, [] ]
    assets/s08.svg [ 1416, 632, [] ]
    assets/s09.svg [ 1416, 632, [] ]
    assets/true-range.svg [ 1120, 396, [] ]
    ✓ • 5.45s

## Reasoning

I'm considering the benefits of a time budget. It can help measure progress effectively while implementing a standalone and compact approach. This might streamline my workflow nicely!

## Assistant

I’ll include a measurement script so readers can reproduce the figures’ reported values.

## Activity

    $ apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: notes/indicators/john-ehlers/ultimate-channel/assets/measure.py
        +"""Recompute the studies and check them against the complementary highpass."""
        +
        +import cmath
        +import csv
        +import json
        +import math
        +import os
        +from pathlib import Path
        +from statistics import mean
        +import subprocess
        +from tempfile import TemporaryDirectory
        +
        +
        +ASSETS = Path(__file__).resolve().parent
        +ISTUDY = os.environ.get('ISTUDY', ASSETS.parents[4] / 'go/istudy')
        +TOLERANCE = 1e-11
        +
        +
        +def smooth(samples, period):
        +    angle = math.sqrt(2) * math.pi / period
        +    decay = math.exp(-angle)
        +    second = 2 * decay * math.cos(angle)
        +    third = -decay ** 2
        +    first = (1 + second - third) / 4
        +    rapid = [0.0] * 3
        +    for index in range(3, len(samples)):
        +        difference = samples[index] - 2 * samples[index - 1] + samples[index - 2]
        +        rapid.append(first * difference + second * rapid[-1] + third * rapid[-2])
        +    return [sample - error for sample, error in zip(samples, rapid, strict=True)]
        +
        +
        +def study(settings, directory):
        +    prefix = directory / 'chart'
        +    subprocess.run([ISTUDY, settings, prefix], check=True, stdout=subprocess.DEVNULL)
        +    series = json.loads((directory / 'chart-data.json').read_text())['series']
        +    config = json.loads(settings.read_text())
        +    with (settings.parent / config['data']['file']).open() as source:
        +        rows = list(csv.reader(source, delimiter=';'))
        +    closes = [float(row[4]) for row in rows]
        +    ranges = []
        +    for index, row in enumerate(rows):
        +        high, low = map(float, row[2:4])
        +        assert low <= closes[index] <= high
        +        previous = closes[index - 1] if index else closes[0]
        +        ranges.append(max(high - low, abs(high - previous), abs(low - previous)))
        +    count = config['data'].get('last', len(rows))
        +    times = [row[0] for row in rows[-count:]]
        +    for item in series.values():
        +        assert [point['time'][:10] for point in item['data']] == times
        +    assert [point['close'] for point in series['input']['data']] == closes[-count:]
        +    values = {item['mnemonic']: [point['value'] for point in item['data']]
        +              for item in series.values() if item['type'] == 'scalar'}
        +    for indicator in config['indicators']:
        +        params = indicator['params']
        +        center = smooth(closes, params['length'])[-count:]
        +        span = smooth(ranges, params['strLength'])[-count:]
        +        shift = [params['numStrs'] * value for value in span]
        +        upper = [level + offset for level, offset in zip(center, shift, strict=True)]
        +        lower = [level - offset for level, offset in zip(center, shift, strict=True)]
        +        for index, expected in enumerate((center, span, upper, lower)):
        +            output = indicator['outputs'][str(index)]
        +            if output.get('enabled', True):
        +                actual = values[output['mnemonic']]
        +                assert max(map(abs, (left - right for left, right in zip(actual, expected, strict=True)))) < TOLERANCE
        +    for item in series.values():
        +        if item['type'] == 'band':
        +            for point, upper, lower in zip(item['data'], values['Upper'], values['Lower'], strict=True):
        +                assert [point['lower'], point['upper']] == sorted([upper, lower])
        +    return times, closes[-count:], ranges[-count:], values
        +
        +
        +def excursion(values, target, tolerance):
        +    outside = [index for index, value in enumerate(values) if abs(value - target) > tolerance]
        +    peak = max(values)
        +    trough = min(values)
        +    print(f'first {values[0]:.6f}, peak {peak:.6f} at {values.index(peak)}, '
        +          f'minimum {trough:.6f} at {values.index(trough)}, settles at {max(outside, default=-1) + 1}')
        +
        +
        +def amplitude(values, period):
        +    return 2 * abs(sum(value * cmath.exp(-1j * math.tau * index / period)
        +                       for index, value in enumerate(values))) / len(values)
        +
        +
        +def control(settings, directory, reference, period=None):
        +    config = json.loads(settings.read_text())
        +    if period:
        +        data = directory / 'unit.csv'
        +        with data.open('w') as destination, (ASSETS / config['data']['file']).open() as source:
        +            writer = csv.writer(destination, delimiter=';')
        +            for index, row in enumerate(csv.reader(source, delimiter=';')):
        +                price = 100 + math.cos(math.tau * index / period)
        +                writer.writerow([row[0], price, price, price, price])
        +    else:
        +        data = ASSETS / config['data']['file']
        +        config['indicators'][0]['params']['numStrs'] = 0
        +    config['data']['file'] = str(data)
        +    path = directory / 'control.json'
        +    path.write_text(json.dumps(config))
        +    values = study(path, directory)[3]
        +    if period:
        +        for label, samples in values.items():
        +            baseline = 100 if label.startswith('Center') else 0
        +            for small, large in zip(samples, reference[label], strict=True):
        +                assert abs(4 * (small - baseline) - (large - baseline)) < TOLERANCE
        +    else:
        +        assert values['Upper'] == values['Lower'] == values['Center 20'] == reference['Center 20']
        +        assert values['STR 20'] == reference['STR 20']
        +
        +
        +def report(directory):
        +    for settings in sorted(ASSETS.glob('s[0-9][0-9].json')):
        +        stem = settings.stem
        +        times, closes, ranges, values = study(settings, directory)
        +        print(stem, len(times), 'bars')
        +        if stem in ('s01', 's03', 's04', 's05'):
        +            print('Date, close, TR,', ', '.join(values))
        +            for day in ('2023-11-14', '2023-11-22', '2023-11-24', '2023-11-27', '2023-12-28',
        +                        '2023-12-29', '2024-01-04', '2024-02-22', '2024-02-23'):
        +                index = times.index(day)
        +                print(day, *(round(series[index], 6) for series in (closes, ranges, *values.values())))
        +            if stem == 's01':
        +                control(settings, directory, values)
        +        elif stem in ('s02', 's06'):
        +            for label, samples in values.items():
        +                if stem == 's06' and label == 'Center 20':
        +                    assert all(abs(value - 100) < TOLERANCE for value in samples)
        +                    continue
        +                print(label, end=': ')
        +                target = 10 if stem == 's06' else (110 if label.startswith('Center') else 0)
        +                excursion(samples[128:], target, 0.16 if stem == 's06' else 0.2)
        +        elif stem == 's07':
        +            span = values['STR 20'][50:]
        +            excursion(span, 0, 2)
        +            print('First negative offset:', next(index for index, value in enumerate(span) if value < 0))
        +        else:
        +            period = 8 if stem == 's08' else 64
        +            control(settings, directory, values, period)
        +            for label, samples in values.items():
        +                print(label, 'mean, fundamental, second harmonic, minimum:', mean(samples),
        +                      amplitude(samples, period), amplitude(samples, period / 2), min(samples))
        +
        +
        +if __name__ == '__main__':
        +    with TemporaryDirectory() as temporary:
        +        report(Path(temporary))
        *** End Patch
        PATCH
        cd notes/indicators/john-ehlers/ultimate-channel && ISTUDY=/tmp/ulch-istudy python3 assets/measure.py > /tmp/ulch-measure.log && tail -14 /tmp/ulch-measure.log
    Success. Updated the following files:
    A notes/indicators/john-ehlers/ultimate-channel/assets/measure.py
    STR 60: first 2.570974, peak 11.663091 at 21, minimum 2.570974 at 0, settles at 47
    s07 130 bars
    first 80.088118, peak 80.088118 at 0, minimum -20.712869 at 7, settles at 16
    First negative offset: 4
    s08 512 bars
    STR 5 mean, fundamental, second harmonic, minimum: 1.9999999999999998 1.8301910551867684e-15 1.067315818483341 0.9439954247809453
    Center 20 mean, fundamental, second harmonic, minimum: 100.00000000000001 2.2099642071273635 1.7236265084045284e-13 97.89090622965216
    STR 20 mean, fundamental, second harmonic, minimum: 1.9999999999999998 9.381507045257713e-16 0.26377733780450013 1.7931497586490857
    STR 60 mean, fundamental, second harmonic, minimum: 2.0000000000000004 7.157173678798564e-16 0.0868905004975069 1.9363160013202685
    s09 512 bars
    STR 5 mean, fundamental, second harmonic, minimum: 0.25 1.1421823384124772e-16 0.17042899614948 0.003195157176816822
    Center 20 mean, fundamental, second harmonic, minimum: 99.99999999999999 4.351967991944942 4.370849265288754e-14 95.65144370843932
    STR 20 mean, fundamental, second harmonic, minimum: 0.25 1.0762815427924038e-16 0.2065701080418846 -0.00962622058304658
    STR 60 mean, fundamental, second harmonic, minimum: 0.25 2.7768929321751643e-16 0.12865273206465017 0.11358501142956048
    ✓ • 190ms

## Activity

    Viewed image /tmp/ulch-updated.png

## Activity

    $ rg -n 'Center 20' notes/indicators/john-ehlers/ultimate-channel/assets/s05.json; head -48 /tmp/ulch-measure.log; rg -n 'func \(s .*UpdateBar' -A14 go/indicators/johnehlers/ultimatechannel/ultimatechannel.go; git status --short; head -11 /tmp/ulch-zig.log; rg -n 'Ultimate Channel|Ultimate Smoother|[Ff]igure 1' ../znote/inputs/john-ehlers/tasc/2024-05*/content.md | head -10
    29:                "0": {"mnemonic": "Center 20", "color": "#81c784", "width": 2.1},
    s01 93 bars
    Date, close, TR, Center 20, STR 20, Upper, Lower
    2023-11-14 448.730011 9.869996 444.68877 5.232186 449.920955 439.456584
    2023-11-22 455.019989 3.110016 457.092447 2.797017 459.889464 454.295431
    2023-11-24 455.299988 0.769989 457.848685 2.242357 460.091042 455.606327
    2023-11-27 454.480011 1.410003 458.013621 1.524264 459.537884 456.489357
    2023-12-28 476.690002 1.289978 477.388808 2.615672 480.00448 474.773137
    2023-12-29 475.309998 3.730011 477.620916 2.281596 479.902512 475.33932
    2024-01-04 467.279999 3.910003 472.118335 3.678755 475.797089 468.43958
    2024-02-22 507.5 11.279999 500.735302 5.851161 506.586463 494.88414
    2024-02-23 507.850006 3.029999 503.770706 6.552144 510.32285 497.218563
    s02 384 bars
    Center 5: first 105.780730, peak 112.031203 at 1, minimum 105.780730 at 0, settles at 4
    Center 20: first 101.991188, peak 112.071287 at 7, minimum 101.991188 at 0, settles at 16
    STR 20: first 1.991188, peak 3.505904 at 1, minimum -0.296027 at 11, settles at 14
    Center 60: first 100.713718, peak 112.078863 at 21, minimum 100.713718 at 0, settles at 47
    s03 93 bars
    Date, close, TR, Center 5, Center 20, STR 20, Center 60
    2023-11-14 448.730011 9.869996 446.026168 444.68877 5.232186 432.239212
    2023-11-22 455.019989 3.110016 454.674875 457.092447 2.797017 447.662104
    2023-11-24 455.299988 0.769989 455.544424 457.848685 2.242357 449.848248
    2023-11-27 454.480011 1.410003 455.129248 458.013621 1.524264 451.749019
    2023-12-28 476.690002 1.289978 477.243379 477.388808 2.615672 478.395993
    2023-12-29 475.309998 3.730011 476.182311 477.620916 2.281596 479.182557
    2024-01-04 467.279999 3.910003 466.56426 472.118335 3.678755 478.671316
    2024-02-22 507.5 11.279999 502.612703 500.735302 5.851161 502.785095
    2024-02-23 507.850006 3.029999 509.666165 503.770706 6.552144 504.290332
    s04 93 bars
    Date, close, TR, STR 5, Center 20, STR 20, STR 60
    2023-11-14 448.730011 9.869996 6.560204 444.68877 5.232186 5.148594
    2023-11-22 455.019989 3.110016 2.760526 457.092447 2.797017 3.762194
    2023-11-24 455.299988 0.769989 1.68702 457.848685 2.242357 3.403502
    2023-11-27 454.480011 1.410003 0.687311 458.013621 1.524264 2.957949
    2023-12-28 476.690002 1.289978 1.019323 477.388808 2.615672 3.632759
    2023-12-29 475.309998 3.730011 2.362375 477.620916 2.281596 3.457651
    2024-01-04 467.279999 3.910003 4.430502 472.118335 3.678755 3.75385
    2024-02-22 507.5 11.279999 8.084926 500.735302 5.851161 5.102127
    2024-02-23 507.850006 3.029999 7.894567 503.770706 6.552144 5.446543
    s05 93 bars
    Date, close, TR, Upper 0.5 STR, Lower 0.5 STR, Center 20, STR 20, Upper 1 STR, Lower 1 STR, Upper 2 STR, Lower 2 STR
    2023-11-14 448.730011 9.869996 447.304863 442.072677 444.68877 5.232186 449.920955 439.456584 455.153141 434.224399
    2023-11-22 455.019989 3.110016 458.490956 455.693939 457.092447 2.797017 459.889464 454.295431 462.686481 451.498414
    2023-11-24 455.299988 0.769989 458.969864 456.727506 457.848685 2.242357 460.091042 455.606327 462.3334 453.36397
    2023-11-27 454.480011 1.410003 458.775752 457.251489 458.013621 1.524264 459.537884 456.489357 461.062148 454.965094
    2023-12-28 476.690002 1.289978 478.696644 476.080973 477.388808 2.615672 480.00448 474.773137 482.620152 472.157465
    2023-12-29 475.309998 3.730011 478.761714 476.480118 477.620916 2.281596 479.902512 475.33932 482.184108 473.057724
    2024-01-04 467.279999 3.910003 473.957712 470.278957 472.118335 3.678755 475.797089 468.43958 479.475844 464.760825
    2024-02-22 507.5 11.279999 503.660882 497.809721 500.735302 5.851161 506.586463 494.88414 512.437624 489.032979
    478:func (s *UltimateChannel) UpdateBar(sample *entities.Bar) core.Output {
    479-    centerSample := s.barFunc(sample)
    480-    return wrapEntity(sample.Time, s.mustUpdateComponents(centerSample, sample.Close, sample.High, sample.Low))
    481-}
    482-
    483-// UpdateQuote updates the indicator given the next quote sample.
    484-func (s *UltimateChannel) UpdateQuote(sample *entities.Quote) core.Output {
    485-    price := s.quoteFunc(sample)
    486-    return wrapEntity(sample.Time, s.mustUpdateComponents(price, price, price, price))
    487-}
    488-
    489-// UpdateTrade updates the indicator given the next trade sample.
    490-func (s *UltimateChannel) UpdateTrade(sample *entities.Trade) core.Output {
    491-    price := s.tradeFunc(sample)
    492-    return wrapEntity(sample.Time, s.mustUpdateComponents(price, price, price, price))
    ?? notes/indicators/john-ehlers/ultimate-channel/
    Build Summary: 73/73 steps succeeded; 8/8 tests passed
    test success
    +- run test success 8ms MaxRSS:7M
    |  +- compile test debug native success 2s MaxRSS:150M
    +- run test success 16ms MaxRSS:7M
    |  +- compile test debug native success 2s MaxRSS:148M
    +- run test success 13ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 10ms MaxRSS:5M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 25ms MaxRSS:6M
    1:# Ultimate Channels And Ultimate Bands
    20:## Ultimate Channel
    22:The Keltner channel uses an exponential moving average (EMA) to determine the center of the channel and average true range (ATR) to establish the width of the channel. The ATR has lag due to averaging as well as the lag due to the EMA. With reference to the code listing in the sidebar "The Ultimate Channel Indicator, In EasyLanguage," both averages are replaced with UltimateSmoothers.
    28:An example of the ultimate channel indicator is shown in Figure 1, where both length and STRLength are set to 20 and the NumSTRs is set to 1. Clearly, the channel has nearly zero lag. The channel limits can be smoothed by increasing the input length parameter. Doing this will modestly increase the indicator lag.
    30:![Figure 1: Ultimate Channel](assets/figure-01.png)
    50:## The Ultimate Channel Indicator, In EasyLanguage
    54:Ultimate Channel
    115:- Ehlers, John [2024]. "The Ultimate Smoother," *Technical Analysis of STOCKS & COMMODITIES*, Volume 42, April.
    134:  title   = {Ultimate Channels And Ultimate Bands},
    146:  title        = {Traders' Tips, May 2024: Ultimate Channels And Ultimate Bands},
    ✓ • 19ms

## Activity

    file changes: Completed · 3 changes
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/measure.py
    @@ -63,3 +63,4 @@
                     actual = values[output['mnemonic']]
    -                assert max(map(abs, (left - right for left, right in zip(actual, expected, strict=True)))) < TOLERANCE
    +                errors = (abs(left - right) for left, right in zip(actual, expected, strict=True))
    +                assert max(errors) < TOLERANCE
         for item in series.values():
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s05.json
    @@ -28,3 +28,3 @@
                 "outputs": {
    -                "0": {"mnemonic": "Center 20", "color": "#81c784", "width": 2.1},
    +                "0": {"mnemonic": "Center 20", "color": "#e0e7ef", "width": 1.7, "dash": "2,3"},
                     "1": {"mnemonic": "STR 20", "color": "#81c784", "width": 2.1, "group": "str"},
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/true-range.svg
    @@ -11,3 +11,4 @@
         <g fill="#cad4e3" font-size="16">
    -      <text x="32" y="193">Prior close 100</text><text x="399" y="193">Prior close 100</text><text x="757" y="193">Prior close 100</text>
    +      <text x="32" y="230">Prior close</text><text x="32" y="250">100</text>
    +      <text x="399" y="193">Prior close 100</text><text x="757" y="193">Prior close 100</text>
         </g>

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-channel && export NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules && bash assets/run.sh --svg && node /tmp/ulch-view.cjs assets/true-range.svg assets/s05.svg && montage /tmp/ulch-{true-range,s05}.svg.png -tile 1x2 -geometry '940x440+1+1' -background '#15171c' /tmp/ulch-last.png
    wrote /tmp/tmp.0xPttwwUG2/chart-data.json and /tmp/tmp.0xPttwwUG2/chart-layout.json
    wrote /tmp/tmp.qzlw98Q3rY/chart-data.json and /tmp/tmp.qzlw98Q3rY/chart-layout.json
    wrote /tmp/tmp.52t2cpFN6L/chart-data.json and /tmp/tmp.52t2cpFN6L/chart-layout.json
    wrote /tmp/tmp.rlDl2CLBSt/chart-data.json and /tmp/tmp.rlDl2CLBSt/chart-layout.json
    wrote /tmp/tmp.YUxPZFVqgJ/chart-data.json and /tmp/tmp.YUxPZFVqgJ/chart-layout.json
    wrote /tmp/tmp.Qu5WP6Tfxn/chart-data.json and /tmp/tmp.Qu5WP6Tfxn/chart-layout.json
    wrote /tmp/tmp.ahZjX2R0nA/chart-data.json and /tmp/tmp.ahZjX2R0nA/chart-layout.json
    wrote /tmp/tmp.0Hd3CmQ9Tg/chart-data.json and /tmp/tmp.0Hd3CmQ9Tg/chart-layout.json
    wrote /tmp/tmp.Sx56DyfQx0/chart-data.json and /tmp/tmp.Sx56DyfQx0/chart-layout.json
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s02.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s03.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s04.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s05.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s06.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s07.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s08.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/assets/s09.svg
    assets/true-range.svg [ 1120, 396, [] ]
    assets/s05.svg [ 1416, 632, [] ]
    ✓ • 4.16s

## Assistant

The measurements confirm that smoothed range can turn negative. I’ll explain how that reverses the named boundaries even though the shaded band stays ordered.

## Activity

    file changes: Completed · 2 changes
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/readme.md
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
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/references.bib
    @misc{ehlers2024mesaUltimateChannelBands,
      author       = {Ehlers, John},
      title        = {Ultimate Channel and Ultimate Bands},
      howpublished = {MESA Software},
      url          = {https://www.mesasoftware.com/papers/UltimateChannel.pdf},
      urldate      = {2026-12-31},
      note         = {Undated manuscript. Code Listings 1--2, Figure 1 and Use and Application}
    }
    
    @misc{ehlers2024mesaUltimateSmoother,
      author       = {Ehlers, John},
      title        = {The Ultimate Smoother},
      howpublished = {MESA Software},
      url          = {https://www.mesasoftware.com/papers/UltimateSmoother.pdf},
      urldate      = {2026-12-31},
      note         = {Undated manuscript. Code Listings 3 and 5}
    }
    
    @article{ehlers2024ultimateChannelsBands,
      author  = {Ehlers, John F.},
      title   = {Ultimate Channels and Ultimate Bands},
      journal = {Technical Analysis of Stocks \& Commodities},
      year    = {2024},
      month   = may,
      volume  = {42},
      number  = {5},
      pages   = {8--11},
      url     = {https://store.traders.com/stcov428ulch.html},
      urldate = {2026-12-31},
      note    = {Publisher pagination for V42C05\_791EHLE; the archived transcription begins on page 9}
    }
    
    @article{ehlers2024ultimateSmoother,
      author  = {Ehlers, John F.},
      title   = {The Ultimate Smoother},
      journal = {Technical Analysis of Stocks \& Commodities},
      year    = {2024},
      month   = apr,
      volume  = {42},
      number  = {4},
      pages   = {8--15},
      url     = {https://store.traders.com/stcov428ulsm.html},
      urldate = {2026-12-31}
    }
    
    @misc{mcallister2024ultimateChannelsBandsExcel,
      author       = {McAllister, Ronald},
      title        = {{EhlersUltimateChannelsAndBands.xlsm}},
      year         = {2024},
      month        = may,
      howpublished = {Technical Analysis, Inc.},
      url          = {https://www.traders.com/Documentation/FEEDbk_docs/2024/05/images/code/EhlersUltimateChannelsAndBands.xlsm},
      note         = {Excel workbook accompanying the May Traders' Tips. Archived copy, InputPriceData sheet, raw SPY daily bars in B16:G236}
    }
    
    @article{tradersTips2024may,
      author  = {{Technical Analysis, Inc.}},
      title   = {Traders' Tips},
      journal = {Technical Analysis of Stocks \& Commodities},
      year    = {2024},
      month   = may,
      volume  = {42},
      number  = {5},
      pages   = {42--48},
      url     = {https://store.traders.com/stcov424trti4.html},
      urldate = {2026-12-31},
      note    = {TradeStation, TradingView and Microsoft Excel sections; accompanying listings consulted in the archived May materials}
    }

## Activity

    Viewed image /tmp/ulch-last.png

## Assistant

The charts and diagrams now render cleanly. I’ll finish the response analysis, references, and reproduction instructions.

## Activity

    file changes: Completed · 1 changes
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-channel/readme.md
    @@ -149 +149,171 @@
     Scalar, quote and trade updates treat the selected value as high, low and close together. After the first bar this gives an absolute change, not an observed high–low range. The quote and trade defaults are midpoint and trade price. A nonprice component such as volume is not dimensionally compatible with a price range in a bar-based channel.
    +
    +## Step response
    +
    +### A new price level
    +
    +For the first 128 synthetic bars, open, high, low and close are all 100. At index 128 they all rise to 110 and stay there for 256 bars. The change has offset zero. There is no reset. The center receives a permanent step of 10, but true range is 10 only on the jump bar and zero everywhere else.
    +
    +![Three centers overshoot 110 at different times. The common range response peaks one bar after the price jump, then briefly falls below zero.](assets/s02.svg)
    +
    +*Figure 7. Price step, $P=5,20,60$ with $R=20$ and $m=1$. The upper pane shows price and centers; the lower shows STR. Dates on the synthetic charts are index labels, not market sessions. The view enlarges the transition; measurements use the full record.* [Interactive chart](assets/s02.html)
    +
    +| $P$ | Center at offset 0 | Highest center | Peak offset | Overshoot | Settling offset |
    +|---:|---:|---:|---:|---:|---:|
    +| 5 | 105.7807 | 112.0312 | 1 | 20.31% | 4 |
    +| 20 | 101.9912 | 112.0713 | 7 | 20.71% | 16 |
    +| 60 | 100.7137 | 112.0789 | 21 | 20.79% | 47 |
    +
    +Every center moves on the jump bar. Overshoot is the excess above 110 as a percentage of the ten-unit change. Settling is the first offset from which every remaining reading through offset 255 lies within $110\pm0.20$. Increasing the period moves the peak much later without materially reducing its height in this test.
    +
    +The first STR is 1.9912 on the jump bar. It peaks at 3.5059 one bar later, dips to −0.2960 at offset 11 and stays within 0.20 of zero from offset 14. The delayed maximum does not mark a second price jump. With $P=R=20$ the difference between consecutive center readings equals STR in this particular experiment: the input to the range filter is exactly the first difference of the increasing step. A falling step would give the same range pulse but the opposite price change.
    +
    +### A new range at the same price
    +
    +Now hold the open and close at 100. For 128 bars the high and low are 101 and 99. For the next 256 they are 105 and 95. Every previous close is inside its next bar, so true range steps from 2 to 10 without a gap.
    +
    +![The bars extend farther above and below an unchanged center. All three smoothed ranges overshoot 10 before settling.](assets/s06.svg)
    +
    +*Figure 8. Sustained expansion at offset zero. Center period 20, range periods 5, 20 and 60, multiplier 1. The vertical strokes show high and low; all values are in price units.* [Interactive chart](assets/s06.html)
    +
    +| $R$ | STR at offset 0 | Highest STR | Peak offset | Settling offset |
    +|---:|---:|---:|---:|---:|
    +| 5 | 6.6246 | 11.6250 | 1 | 4 |
    +| 20 | 3.5930 | 11.6570 | 7 | 16 |
    +| 60 | 2.5710 | 11.6631 | 21 | 47 |
    +
    +The center stays at 100. Here the settling tolerance is 0.16, again 2% of the change. The offsets agree with Figure 7 because each matched pair of filters receives the same step shape, just shifted and scaled. The final boundaries are 110 and 90 even though every close is 100. Ultimate Bands on the same closing prices would have zero tracking error throughout.
    +
    +### When the boundaries exchange places
    +
    +For 50 bars set the high to 150 and the low to 50, then set both to 100 for 80 bars. The open and close remain 100. The default STR now responds to a downward step from 100 to zero.
    +
    +![The named upper line crosses below the lower line as STR becomes negative. The shaded interval continues to span the two lines.](assets/s07.svg)
    +
    +*Figure 9. Range contraction at index 50, $(P,R,m)=(20,20,1)$. The short-dashed line is the named upper output, the long-dashed line the lower output. The fill uses ordered endpoints. The lower pane retains the sign of STR.* [Interactive chart](assets/s07.html)
    +
    +STR drops to 80.0881 at offset zero, first becomes negative at offset 4 and reaches −20.7129 at offset 7. The 20.71% overshoot from Figure 7 now appears **below zero**. At that minimum the named upper value is 79.2871 and the named lower value is 120.7129. The graphical band spans 79.2871 to 120.7129 in ascending order. From offset 16 through 79, STR stays within two units of zero.
    +
    +The shaded channel appears to expand again after it pinches shut. Not a single bar in that expansion has a nonzero range. It is the filter’s response to the earlier contraction.
    +
    +## Frequency response
    +
    +Each smoother has a linear frequency response after initialization. The transformation from a price path to true range does not: reversing a price movement can leave its range unchanged. A single gain and phase curve cannot describe the complete channel. The following comparisons use specified periodic inputs instead.
    +
    +Let all four prices on each bar equal $C_t=100+A\cos(2\pi t/T)$, where $T$ is the input cycle in bars, distinct from the two filter periods. True range after the first bar is $|C_t-C_{t-1}|$. Taking the absolute value folds the downward half of the movement upward. For the even cycles used here, range repeats twice per price cycle. [Appendix B](#appendix-b-true-range-under-periodic-excitation) derives the waveform and its mean.
    +
    +![Ten price cycles appear above twenty shorter oscillations in smoothed range. The five-bar range trace has the largest swing.](assets/s08.svg)
    +
    +*Figure 10. Eight-bar cosine, amplitude 4 about 100. The upper pane compares the input with the 20-bar center. The lower pane shows STR for $R=5,20,60$; $m=1$. The view shows the final 80 bars.* [Interactive chart](assets/s08.html)
    +
    +![With a 64-bar price cycle the center swings slightly farther than the price. The 20-bar range trace dips below zero near turns.](assets/s09.svg)
    +
    +*Figure 11. Same experiment with a 64-bar cycle, enlarged to the final 256 bars. The two charts have different vertical scales. Compare amplitudes in price units using the table.* [Interactive chart](assets/s09.html)
    +
    +Each run contains 1,024 bars. Measurements discard the first 512, leaving 64 complete short cycles or eight long ones. The center column gives the amplitude at the driving frequency; the final three columns give STR amplitudes at **twice** that frequency. These are sinusoidal components, not half the measured peak-to-peak range.
    +
    +| Cycle $T$ | Center amplitude | Mean STR, all $R$ | STR amplitude, $R=5$ | $R=20$ | $R=60$ |
    +|---:|---:|---:|---:|---:|---:|
    +| 8 | 2.2100 | 2.0000 | 1.0673 | 0.2638 | 0.0869 |
    +| 64 | 4.3520 | 0.2500 | 0.1704 | 0.2066 | 0.1287 |
    +
    +The short cycle traverses the same price distance in one eighth the time. Its mean range is consequently eight times larger. The center attenuates the eight-bar oscillation but amplifies the 64-bar one slightly. Likewise, at the 32-bar range cycle in Figure 11, the 20-bar smoother produces a larger component than the five-bar smoother. Increasing the period does not reduce the response at every frequency.
    +
    +In Figure 11 the 20-bar STR reaches −0.0096 despite nonnegative raw ranges. In both studies the STR component at the original price frequency is below $10^{-12}$ price units. Repeating each run at amplitude 1 divides the STR series and the center’s excursions from 100 by four. This scaling holds for these inputs; it does not restore the sign discarded by the absolute value.
    +
    +## Interpretation and limitations
    +
    +A boundary moves for two reasons. For the lower line, $\Delta D_t=\Delta M_t-m\Delta S_t$. A rising center and a contracting positive STR reinforce each other, as on November 24. For the upper line the same changes oppose each other. A chart of the boundaries alone can obscure which measurement changed.
    +
    +Three distinctions limit what a crossing can establish:
    +
    +- **Range and direction.** A gap in either direction can increase STR. The size of a gap also depends on the session boundary, the bar interval and whether prices have been adjusted consistently. These studies use raw prices, not total returns.
    +- **Signed reading and visible width.** During an inversion the fill can widen while STR falls. A rule that compares with the named lower line is then different from one that compares with the lesser endpoint.
    +- **Distance and probability.** One STR measures a filtered price span. It is neither a standard deviation nor a confidence limit. Doubling the multiplier doubles the displacement, not a probability of containment.
    +
    +The SPY examples describe selected observations. Evaluating an exit rule would also require a position definition, a crossing convention, executable prices, costs and evidence outside the illustration period. Neither the low-frequency behavior of the smoother nor a same-bar crossing supplies those results.
    +
    +## References
    +
    +[BibTeX](references.bib)
    +
    +Ehlers, J. (n.d.-a). *Ultimate channel and ultimate bands*. MESA Software. [Author manuscript](https://www.mesasoftware.com/papers/UltimateChannel.pdf)
    +
    +Ehlers, J. (n.d.-b). *The ultimate smoother*. MESA Software. [Author manuscript](https://www.mesasoftware.com/papers/UltimateSmoother.pdf)
    +
    +Ehlers, J. F. (2024a, May). Ultimate channels and ultimate bands. *Technical Analysis of Stocks & Commodities, 42*(5), 8–11. [Publisher record](https://store.traders.com/stcov428ulch.html)
    +
    +Ehlers, J. F. (2024b, April). The ultimate smoother. *Technical Analysis of Stocks & Commodities, 42*(4), 8–15. [Publisher record](https://store.traders.com/stcov428ulsm.html)
    +
    +McAllister, R. (2024, May). *EhlersUltimateChannelsAndBands.xlsm* [Excel workbook]. Technical Analysis, Inc. [Original workbook](https://www.traders.com/Documentation/FEEDbk_docs/2024/05/images/code/EhlersUltimateChannelsAndBands.xlsm) · [Data used here](assets/spy-daily.csv)
    +
    +Technical Analysis, Inc. (2024, May). Traders’ tips. *Technical Analysis of Stocks & Commodities, 42*(5), 42–48. [Publisher record](https://store.traders.com/stcov424trti4.html)
    +
    +## Appendix A. The complementary smoother
    +
    +The construction in [One smoothing operation](#one-smoothing-operation) subtracts the highpass output $h_t$ from the input $v_t$. The highpass starts at zero for the three pass-through samples. Its recurrence is driven by a second difference (Ehlers, n.d.-b, Code Listings 3 and 5):
    +
    +$$
    +h_t=c_1(v_t-2v_{t-1}+v_{t-2})+c_2h_{t-1}+c_3h_{t-2}.
    +$$
    +
    +Substitute $h_{t-k}=v_{t-k}-y_{t-k}$ for both past outputs into $y_t=v_t-h_t$. The weights on the three inputs become $1-c_1$, $2c_1-c_2$ and $-(c_1+c_3)$; the output feedback terms retain $c_2,c_3$. This gives the combined recurrence in the body without computing a separate highpass stream.
    +
    +For the linear recurrence with zero initial state, let $z^{-1}$ mean one bar of delay. Collecting terms gives
    +
    +$$
    +H_Q(z)=1-\frac{c_1(1-z^{-1})^2}{1-c_2z^{-1}-c_3z^{-2}}.
    +$$
    +
    +The denominator factors as $(1-ae^{i\theta}z^{-1})(1-ae^{-i\theta}z^{-1})$. The two poles have magnitude $a=e^{-\theta}<1$ in exact arithmetic. A disturbance can oscillate while its envelope decays as $a^k$ after $k$ bars. The envelope falls by a factor of $e$ in $Q/(\sqrt{2}\pi)$ bars. That decay scale is not a priming requirement or a settling time.
    +
    +For a constant input, $z=1$ makes the subtracted numerator zero, so $H_Q(1)=1$. For a two-bar alternation, $z=-1$ makes the subtracted fraction $4c_1/(1+c_2-c_3)=1$, so $H_Q(-1)=0$. Near zero angular frequency $\omega$, the squared difference gives
    +
    +$$
    +H_Q(e^{i\omega})=1+O(\omega^2),\qquad
    +\lim_{\omega\to0}-\frac{d}{d\omega}\arg H_Q(e^{i\omega})=0.
    +$$
    +
    +This is zero **limiting group delay**: the slope of phase tends to zero for very slow oscillations. It is not zero delay at every period. Nor does the formula bound the gain by one. The step peaks in Figure 7 and the 64-bar center amplitude in Figure 11 illustrate the consequences.
    +
    +## Appendix B. True range under periodic excitation
    +
    +For the [periodic studies](#frequency-response) let $\omega=2\pi/T$. With high and low equal to the close, subtraction of adjacent cosines gives, for $t\ge1$,
    +
    +$$
    +\begin{aligned}
    +C_t-C_{t-1}&=-2A\sin(\omega/2)\sin(\omega t-\omega/2),\\
    +\mathrm{TR}_t&=2|A\sin(\omega/2)|\,|\sin(\omega t-\omega/2)|.
    +\end{aligned}
    +$$
    +
    +Advancing $T/2$ samples changes the sign of the inner sine but leaves its absolute value unchanged. For these even, integer periods and zero starting phase the samples include both extrema. From peak to trough they travel $2A$ in one direction and then $2A$ back. Thus the mean absolute change over a complete cycle is $4A/T$ for $A\ge0$. The unity constant gain in Appendix A preserves this mean after transients. With $A=4$, this predicts 2 and 0.25, as observed. A different sampling phase need not include the extrema; a nonzero intrabar range can change the calculation entirely.
    +
    +For $N$ samples covering whole cycles, the amplitude reported for period $q>2$ is
    +
    +$$
    +B(q)=\frac{2}{N}\left|\sum_{k=0}^{N-1}(y_k-\bar y)e^{-2\pi i k/q}\right|.
    +$$
    +
    +Here $N=512$, $q=T$ for the center and $q=T/2$ for STR. The constant term cancels over whole cycles. The absolute value in the range calculation can also produce higher harmonics; $B(T/2)$ describes just one component.
    +
    +## Appendix C. Versions and reproduction
    +
    +The May TradeStation listing uses the previous close directly and starts the smoother recurrence on one-based bar 4. The accompanying TradingView Pine v5 listing uses `ta.tr`, a 1.414 approximation and recursion from zero-based index 4. The extra pass-through sample and platform history can change early readings (Technical Analysis, Inc., 2024, TradeStation and TradingView sections). The references use the publisher’s May pagination, 8–11; the archived transcription begins on page 9. The two MESA manuscripts carry no publication date.
    +
    +The `ultimateChannel` factory returns center, STR, named upper, named lower and ordered band, in that order. See the [Go implementation](../../../../go/indicators/johnehlers/ultimatechannel/ultimatechannel.go), [TypeScript implementation](../../../../ts/indicators/john-ehlers/ultimate-channel/ultimate-channel.ts) and [boundary reversal test](../../../../ts/indicators/john-ehlers/ultimate-channel/ultimate-channel.spec.ts). The charts suppress duplicate outputs except where the shaded band and signed lines convey different information.
    +
    +The [SPY extract](assets/spy-daily.csv) comes from the archived May spreadsheet (McAllister, 2024), sheet `InputPriceData`, cells `B16:G236`, reversed into chronological order. The columns are date, raw open, high, low, close and volume. Volume does not enter the indicator. The first 128 observations begin May 1, 2023. Each market study processes all 221 rows before displaying the last 93 or a selection within them. Changing the view does not restart the filters.
    +
    +From the repository root, with Go, Node.js and Python 3.10 or later:
    +
    +```bash
    +(cd go && go build -o istudy ./cmd/istudy)
    +cd notes/indicators/john-ehlers/ultimate-channel
    +bash assets/run.sh --svg
    +python3 assets/measure.py
    +```
    +
    +The [runner](assets/run.sh) regenerates the synthetic bars and builds standalone HTML charts from the numbered JSON settings. SVG export requires Node-resolvable Playwright and Chromium; omit `--svg` for HTML alone. The [input generator](assets/inputs.py) needs no workbook for a normal run. To recreate the market extract, pass the archived March 15, 2024 data snapshot as the single argument to `python3 assets/inputs.py`. It reads saved worksheet values without executing macros.
    +
    +The [measurement script](assets/measure.py) runs the studies in a temporary directory, checks dates and scalar readings against the three-distance range formula and complementary highpass, verifies the ordered band, and repeats the zero-multiplier and unit-amplitude controls. The absolute tolerance of $10^{-11}$ price units allows for different arithmetic order in the equivalent recurrences. Reported readings use the samples, not interpolated chart positions.

## Reasoning

I'm checking the chart to ensure everything is correct and that there are no unintended effects. I’ll focus on validation to confirm it meets the expected standards.

## Assistant

I’ll check the math rendering, links, bibliography, and reproduction commands against the finished entry.

## Activity

    $ git status --short; git diff --check; git ls-files --others --exclude-standard notes/indicators/john-ehlers/ultimate-channel | wc -l; cd notes/indicators/john-ehlers/ultimate-channel && python3 assets/measure.py >/tmp/ulch-default.log && diff -q /tmp/ulch-{measure,default}.log; wc -w readme.md; du -sh .; rg -n '/home/dev|/tmp/ulch|file:///' . -l; node - <<'JS'
        const katex=require('/tmp/ulb.9HQ8xL/node_modules/katex');const text=require('node:fs').readFileSync('readme.md','utf8');let count=0;const remaining=text.replace(/\$\$([\s\S]*?)\$\$|\$([^\n$]+?)\$/g, (match,display,inline)=>{katex.renderToString(display||inline,{displayMode:!!display,throwOnError:true,strict:'error'});count++;return ''}); console.log('rendered equations:',count,'unpaired:',remaining.includes('$'));
        JS
        python3 - <<'PY'
        import re, json, pathlib, xml.etree.ElementTree as ET
        from pathlib import Path
        text=Path('readme.md').read_text(); bib=Path('references.bib').read_text()
        for link in re.findall(r'\]\(([^)]+)\)',text):
            if link.startswith('https:'): assert link in bib,link
            elif link.startswith('#'): assert link[1:] in [re.sub(r'[^a-z0-9 -]','',heading.lower()).replace(' ','-') for heading in re.findall(r'^#+ (.+)',text,re.M)],link
            else: assert Path(link).is_file(),link
        assert re.findall(r'\*Figure (\d+)\.',text)==list(map(str,range(1,12)))
        entries=re.findall(r'@(\w+)\{(\w+),\n(.*?)\n\}',bib,re.S);assert len(entries)==len(set(key for kind,key,body in entries))==6
        for kind,key,body in entries:
            fields=re.findall(r'^  (\w+) +?= (.*?)(?:,)?$',body,re.M);assert len(fields)==len(dict(fields))==len(body.splitlines());assert {'title','author','url'}<=dict(fields).keys()
            for field,value in fields:assert value.count('{')==value.count('}'),key
            assert dict(fields)['url'][1:-1] in text
        for path in Path('assets').glob('*.svg'):
            assert str(path) in text
            root=ET.parse(path).getroot();assert root.get('viewBox');assert not root.findall('.//{*}script')
        for path in Path('assets').glob('s??.json'):
            assert (path.parent/json.loads(path.read_text())['data']['file']).exists()
            assert str(path.with_suffix('.html')) in text
        print('All links, anchors, figures, BibTeX records and settings OK')
        PY
    ?? notes/indicators/john-ehlers/ultimate-channel/
    40
    4225 readme.md
    6.2M    .
    rendered equations: 109 unpaired: false
    All links, anchors, figures, BibTeX records and settings OK
    ✓ • 398ms

## Activity

    $ git ls-files --others --exclude-standard notes/indicators/john-ehlers/ultimate-channel | sed 's|.*/||' | paste -sd' '; rg -n 'test|[Pp]assed' /tmp/ulch-zig.log | rg 'passed' | head -8; rg -n '## Appendix C|## References|^# ' notes/indicators/john-ehlers/ultimate-channel/readme.md; rg -n -i 'currentbar' ../znote/inputs/john-ehlers/tasc/2024-05*/tips/tradestation-ultimate-smoother.els; rg -n ' +$|\t$' notes/indicators/john-ehlers/ultimate-channel -g '*.py' -g '*.md' -g '*.sh' -g '*.json' -g '*.bib' | head; git status --short
    channel-construction.svg contraction.csv expansion.csv inputs.py measure.py run.sh s01.html s01.json s01.svg s02.html s02.json s02.svg s03.html s03.json s03.svg s04.html s04.json s04.svg s05.html s05.json s05.svg s06.html s06.json s06.svg s07.html s07.json s07.svg s08.html s08.json s08.svg s09.html s09.json s09.svg spy-daily.csv step-up.csv tone-64.csv tone-8.csv true-range.svg readme.md references.bib
    1:Build Summary: 73/73 steps succeeded; 8/8 tests passed
    1:# Ultimate Channel (ULCH)
    236:## References
    300:## Appendix C. Versions and reproduction
    25:if CurrentBar >= 4 then
    29:if CurrentBar < 4 then
    ?? notes/indicators/john-ehlers/ultimate-channel/
    ✓ • 0ms

## Assistant

Implemented the complete [Ultimate Channel entry](notes/indicators/john-ehlers/ultimate-channel/readme.md) following the approved plan.

- Mathematical derivations, historical context, trading applications and limitations.
- Nine interactive HTML charts with matching SVGs and two original explanatory diagrams.
- Daily SPY market data and reproducible synthetic experiments.
- APA 7 references and matching BibTeX bibliography.
- Reproduction and independent numerical verification scripts.

**Validation:** All five languages’ targeted tests passed. All nine studies passed independent numerical checks, all 109 mathematical expressions rendered successfully, and the charts were visually inspected.

The original research document and library implementations remain unchanged.
