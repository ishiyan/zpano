# Codex conversation

## User

Read notes/indicators/shared/skills/indicator-essay/SKILL.md and plan an essay on John Ehlers' Autocorrelation Periodogram.
An extended description of the indicator is in `znote` repo from one level above, `../znote/inputs/john-ehlers/prepared-for-conversion/auto-correlation-periodogram/description.md`.

## Assistant

I’ll read the essay guidelines and Ehlers description first.

## Activity

    $ wc -l notes/indicators/shared/skills/indicator-essay/SKILL.md ../znote/inputs/john-ehlers/prepared-for-conversion/auto-correlation-periodogram/description.md; cat notes/indicators/shared/skills/indicator-essay/SKILL.md
       48 notes/indicators/shared/skills/indicator-essay/SKILL.md
      811 ../znote/inputs/john-ehlers/prepared-for-conversion/auto-correlation-periodogram/description.md
      859 total
    ---
    name: indicator-essay
    description: Plan, research, illustrate, write or review a language-independent zpano technical indicator essay. Use when explicitly requested for this series, including chart experiments and APA 7/BibTeX work.
    ---
    
    # Indicator essays
    
    Write for a trader who once knew the Fourier transform rather well, but would appreciate a reminder of which sign goes in the exponent. Give them a question worth investigating, a real chart, a mathematical explanation and a reason to distrust at least one tempting interpretation.
    
    This is a manually loaded workflow. Paths in links are relative to this file; commands start at the zpano root unless noted. Read the linked material for the work at hand. No agent-specific features are required. When unable to execute a step, give the exact handoff and identify the unverified part. Never represent a proposed experiment as one you ran.
    
    ## Choose the assignment
    
    - **Plan or new essay:** follow stages 1–2 first. For a new essay, **stop for approval** after the plan unless the user explicitly requests end-to-end work without a pause. Approval of a specific existing plan is sufficient.
    - **Illustrate:** inventory existing assets, propose any new experiments, then generate the agreed figures. A request to regenerate an existing chart does not need another outline.
    - **Revise or review:** preserve sound work, including hand-tuned layouts. Use the relevant checks below; report review findings instead of rewriting if asked only for a review. Re-plan substantive changes to the argument or figures, not small corrections.
    
    ## 1. Find the question and the evidence
    
    Read [research](references/research.md), [voice](references/writing-style.md) and [essay design](references/essay-structure.md). Identify the exact indicator and variant before researching. Resolve the dash-delimited author/indicator pair from `ts/indicators/`, not from a guessed identifier. Ask for clarification only if multiple candidates remain.
    
    Work in `notes/indicators/<author>/<indicator>/`. The essay is `readme.md`, with `references.bib` beside it and figures in `assets/`. Inspect what's already there. Read the reference code, ports, tests and available technical notes. Check primary sources. Distinguish a documented claim, a deduction from the algorithm, an empirical result and an opinion.
    
    ## 2. Offer a plan a reader could disagree with
    
    Use the [plan template](templates/essay-plan.md), [mathematics](references/mathematics.md) and [illustration decisions](references/illustration-planning.md). Present the plan in the conversation, not as another tracked document unless requested. State the central puzzle, tentative answer, alternatives, sources still needed, a narrative route, and a figure inventory with concrete parameters. Say what could prove the expectation wrong. Explain consequential omissions. Stop here by default.
    
    Worked plans, not reusable prose: [moving average](examples/moving-average-plan.md), [periodogram](examples/periodogram-plan.md), [oscillator](examples/oscillator-plan.md).
    
    ## 3. Run the experiments
    
    After approval, make the smallest informative set of charts. Start with the [market study and export workflow](references/indicator-study.md); add [synthetic inputs](references/synthetic-data.md) and [frequency response](references/frequency-response.md) when justified. Copy [the runner](templates/run.sh) to `assets/run.sh` and adapt the [study](templates/study.json) and [response](templates/frequency-response.json) settings there. The templates are examples for a simple moving average, not universal defaults.
    
    Keep `s01.json → s01.html → s01.svg` and `fr01.json → fr01.html → fr01.svg` together. Use the repository's viewers and dark theme. Inspect the standalone SVG as well as the interactive chart. Record the observations, including awkward ones. If a result contradicts the plan, investigate first and revise the argument; do not tune away the disagreement.
    
    ## 4. Write and check
    
    Compose the essay in English unless requested otherwise. Use [worked voice examples](examples/writing-examples.md) for calibration, not text to recycle. Put each figure at the point where it advances the argument. Explain the indicator as mathematics, not as five APIs. Use [bibliography](references/bibliography.md) for both the readable references and their machine-readable source. Finish with [quality review](references/quality-review.md).
    
    Report what changed, how to reproduce it, which results were actually checked, and any remaining source, parity or visual-review gaps. Keep final HTML and SVG under version control alongside their inputs; no intermediate JSON, local dependencies or binaries. Do not commit, publish, change library behavior or modify sibling repositories as part of authoring an essay.
    
    ## Example requests
    
    - “Read `notes/indicators/shared/skills/indicator-essay/SKILL.md` and plan an essay on Ehlers' autocorrelation periodogram. Compare the book and article.”
    - “Use the indicator-essay skill and the approved plan to write the essay, including the illustrations and bibliography.”
    - “Use this skill end to end without pausing. Write about the simple moving average, emphasizing the cost of smoothing.”
    - “Regenerate only `s02` from its settings. Check whether the caption survives.”
    - “Review this essay for misleading analogies, inconsistent equations, and unsupported claims. Do not edit it.”
    ✓ • 0ms

## Activity

    $ base=notes/indicators/shared/skills/indicator-essay; cat "$base"/references/{research,writing-style,essay-structure,mathematics,illustration-planning}.md "$base"/templates/essay-plan.md "$base"/examples/periodogram-plan.md; rg --files ts/indicators | rg 'correlation.*periodogram'; rg --files --hidden notes -g AGENTS.md; for dir in .. ../znote ../znote/inputs ../znote/inputs/john-ehlers ../znote/inputs/john-ehlers/prepared-for-conversion ../znote/inputs/john-ehlers/prepared-for-conversion/auto-correlation-periodogram; do if test -f "$dir/AGENTS.md"; then cat "$dir/AGENTS.md"; fi; done
    # Research and reconciliation
    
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
    
    For **what this library does**, start with Go and TypeScript plus their tests. For **what the inventor wrote**, use the actual publication. For **what happened on a chart**, use the generated data. If they disagree, name the variants, reproduce the smallest difference and label the one actually plotted. If an important choice is unresolved, surface it at planning time. Never fix a port silently to make a narrative work.
    # The voice: a personal laboratory notebook
    
    An inquisitive practitioner writes to a technically literate equal. The writer has a pencil, a market chart and a healthy suspicion of both. Curiosity supplies the energy. A measurement earns the punchline.
    
    ## Stance
    
    Use **I** when taking responsibility for a choice, an experiment actually performed, an objection or a judgment. Use **we** when the reader can follow the algebra or repeat an observation. Use **you** sparingly, for something the reader can do or see. Let the price, filter or equation be the subject most of the time.
    
    Be candid about uncertainty. “I can't distinguish those two peaks at this resolution” invites a better experiment. “Nobody knows how markets work” merely closes the notebook. If the published recipe is ambiguous, give both plausible readings and an input on which they disagree. A dead end belongs in the essay only when it saves the reader taking the same turn.
    
    Never invent a trading loss, a conversation with the inventor, years of experience, a weekend spent debugging, or an emotional journey. The work itself supplies plenty of material. Name sources for the particular thing they explain or leave unexplained. Avoid borrowed catchphrases, simulated accents or impersonating a named writer.
    
    ## The rhythm of an argument
    
    1. Put an irritant on the first screen: two identical-looking curves, a delayed turn, a suspiciously clean peak, an inconvenient number. Give the reader something specific to check before asking them to trust a definition.
    2. Make a prediction in ordinary language. Change one thing. Show the evidence. Explain the surprise or the reassuring absence of one. Change this order when a derivation makes a better mystery than a chart.
    3. Let paragraph lengths follow the thought. A long derivation can end in a six-word verdict. Avoid consecutive paragraphs with the same rhetorical skeleton. Favor direct verbs, occasional contractions, exact nouns and units. Short parenthetical objections are welcome. Prefer a full stop to a chain of dashes.
    4. Let one section create the need for the next: a slow turning point motivates the step; the step raises the question of noise rejection. Cut any sentence announcing that the subject is important or that the next section will explain it.
    5. End by answering the opening question, ideally with a result the reader can reproduce or a better question made precise. Skip the ceremonial recap and requests for engagement.
    
    ## Humor with a job
    
    Write a short original motto beneath the title as a blockquote, without attributing it to an invented authority. Find the joke in the mechanism: stale samples voting, a clock that changes its mind, a threshold pretending to be a timetable. Search `notes/indicators/*/*/readme.md` for exact wording **and** the same joke in different clothes. Keep a quieter opening if a motto would spoil a serious point. Never reuse the examples in this skill.
    
    Aim irony at the writer's hopeful assumption, the algorithm's inconvenient arithmetic, or market folklore. Never mock readers or losses. A dry aside works best immediately after the evidence and before the reader has forgotten the number. Don't explain the joke. If deleting the humor would remove the only explanation, write the explanation first.
    
    ## Editing pass
    
    Read aloud. Replace “powerful”, “robust”, “significant” and “responsive” with the observation that justifies them. Replace “clearly” with the missing step. Cut generic landscape openings, breathless promises, rhetorical questions with obvious answers, automatic three-item lists and repeated “not X but Y” constructions. Watch for a witty first page that turns into API documentation. Keep necessary precision even when the shorter sentence sounds nicer.
    
    For concrete edits, see [writing examples](../examples/writing-examples.md).
    # Choose the essay the indicator deserves
    
    Use a single question to select sections. A reader should be able to leave after the market example with a useful interpretation, or stay for the proof. There is no mandatory heading sequence or word count. A long essay benefits from a short linked contents list after the opening.
    
    | Material | Include when and how |
    |---|---|
    | Title, motto and puzzle | Name the indicator and its familiar abbreviation. Start close to a surprising chart, calculation or practical decision. Make the question answerable. |
    | Origins | A source explains a design choice, priority, correction or competing definition. Separate publication from invention and popularization. For an ancient anonymous method say what can be established; skip speculative biography. |
    | What is measured | Identify input, output, units, causal information set and time scale. Contrast two situations the output cannot distinguish. Say whether a large value means direction, strength, dispersion, similarity, a period estimate or something else. |
    | Trading interpretation | Start with the reference market study. Walk through one useful reading and one trap. Explain what observation would change the interpretation. For a diagnostic, explain what decision it informs instead of inventing buy/sell signals. |
    | Intuition and analogy | Introduce an analogy when it makes a prediction. Give its mathematical correspondence, test it, and show where it fails. Philosophy earns space by clarifying an assumption about inference, measurement or time. |
    | Construction | Move from the problem to the operation that solves it. Explain the state the indicator remembers, why the coefficients have those signs and how today's observation alters yesterday's answer. Use a short numeric example if the indexing is tricky. |
    | Parameters | Name actual settings, units, legal ranges, defaults and source-dependent interactions. Separate original recommendations, repository defaults and illustrative choices. Use a table for several controls; avoid an inventory of unrelated framework settings. |
    | Experiments | Give the reader the prediction, then show market or controlled evidence. Explain the most interesting discrepancy. Combine sensitivity and synthetic experiments when one figure does both jobs. |
    | Costs and failure cases | Revisit the original decision under noise, jumps, trend, range, gaps or a second time scale. Explain initialization effects and noncausal revisions if relevant. Avoid a generic list of market risks. |
    | Ending | State what was learned, what is still unidentified, and the practical tradeoff. A memorable number or counterexample generally beats an inspirational conclusion. |
    | Appendices and references | Move long expansions, alternative proofs and implementation subtleties out of the main path. Link to them where needed. End with the APA list and a relative link to `references.bib`. |
    
    ## Three possible routes
    
    - A smoother: an untimely turn → the weights → delay on a ramp → step and frequency experiments → the price paid for a quieter line.
    - A cycle estimator: a persuasive ridge → what “period” means locally → the experiment with known periods → estimator construction → what a trader can infer from a broad or split ridge.
    - An oscillator: a threshold that stayed crossed → numerator and denominator → controlled counterexample → regime-dependent reading of the original chart.
    
    ## Trading without hindsight
    
    Describe a hypothetical rule precisely enough to reproduce: information available at the sample close, comparison or crossing, confirmation, earliest possible action, and invalidation. Distinguish an isolated crossing from a persistent state. If the rule observes the close, don't assume execution at that same price. State the effect of fees, spread and slippage where turnover matters. A chart illustrates behavior; it cannot establish expected profit. Do not invent a backtest, cherry-pick only profitable signals, optimize on the illustrated interval or imply personal trading advice.
    
    For a figure walkthrough, locate a recognizable time or sample, name the series and parameters, describe what was knowable then, and only afterwards describe what happened next. If discussing a turning point identified retrospectively, say so.
    # Mathematics that explains the chart
    
    Introduce the operation in words. Define symbols before using them. Use `$...$` inline and `$$` on separate lines around display equations, with blank lines outside. Keep TeX portable; avoid custom macros and raw HTML around mathematics. Label only equations the reader must find again. Render-check subscripts, minus signs, vertical bars in tables, aligned equations and units.
    
    ## A derivation, not a transcription
    
    Set $t$ to a sample index, $x_t$ to the chosen input and $y_t$ to an output. State whether the latest sample is included. Give the batch definition when useful, derive the streaming recurrence, then identify its initial conditions. Explain what each algebraic step buys. Match the actual code's seed, finite window, rounding, clipping and exceptional branches. Separate a steady-state approximation from an exact finite-history result.
    
    For example, an equally weighted trailing mean of length $N$ has
    
    $$
    y_t=\frac{1}{N}\sum_{k=0}^{N-1}x_{t-k},\qquad
    y_t-y_{t-1}=\frac{x_t-x_{t-N}}{N}.
    $$
    
    The overlapping terms cancel. A rising mean says the new observation exceeds the departing one. It need not exceed yesterday's. That distinction suggests a chart worth making. On $x_t=a+bt$, summing the indices gives $y_t=a+b(t-(N-1)/2)$ after priming. The delay is measured in samples, not automatically minutes.
    
    ## A useful physics analogy has a failure boundary
    
    For a leaky update $y_t=(1-\alpha)y_{t-1}+\alpha x_t$, identify $x$ with a driving temperature, $y$ with a thermometer and $1-\alpha$ with the fraction of the previous discrepancy retained. A fixed input gives geometric relaxation. For $0<\alpha<1$, matching that fraction to $e^{-\Delta t/\tau}$ yields $\tau=-\Delta t/\log(1-\alpha)$. A clock-time interpretation needs uniform sampling. This is a model of **measurement memory**. It supplies no physical law forcing prices to coast through a turn.
    
    Other productive contrasts: interference versus a spectral estimator's resolving power; position versus a noisy finite-difference velocity; a feedback controller versus a filter observing a market it doesn't control. A smoothed series may look inertial even after an instantaneous price jump. Ask which apparent property belongs to the instrument and which to the market.
    
    ## Checks worth a sentence
    
    - Test a constant, ramp, impulse or short hand-worked sequence. Check dimensions: returns versus prices, variance versus deviation, degrees versus radians, cycles/sample versus samples/cycle.
    - For weights $h_k$, the sum gives the constant-input gain if the series converges. For a normalized causal smoother, the cumulative weights give the unit-step response. Negative weights permit overshoot; they do not guarantee it.
    - For nonlinear operations, keep denominator and saturation branches explicit. An algebraic cancellation may not apply at zero. For a spectrum distinguish a display transformation from the quantity used to estimate the dominant period.
    - Explain the distinction between lag relative to a ramp, phase delay and group delay. Move a long transform or stability calculation into an appendix, but retain its assumptions, one decisive step and the practical consequence in the main text.
    # Decide what deserves a figure
    
    Write a question for each proposed figure. If two questions have the same answer, combine them. If the reader cannot tell the alternatives apart at essay width, split them. A chart is an experiment, not proof of profitability.
    
    ## Select experiments
    
    | Family | Informative comparison | Common mistake |
    |---|---|---|
    | Fixed linear smoother | Real price with short/default/long windows; settled step; response versus period with phase. | Treating smooth appearance as predictive accuracy. |
    | Adaptive filter | Same trend at two noise levels, a reversal, then a changing period. Include state or effective length if exposed. | Calling a single impulse a universal transfer function. |
    | Momentum, differences | Ramps with a common slope, a slope break, a step, and for linear differences the passband. | Calling decay back to zero “failure to follow price.” |
    | Bounded oscillator | Trending versus alternating changes, persistence beyond a threshold, two lookbacks on matched scales. | Treating a threshold as a scheduled reversal or plotting filter phase for a ratio. |
    | Bands, volatility | Constant mean with a known dispersion change; isolated spike versus sustained variability. | Interpreting empirical band containment as a guaranteed probability. |
    | Dominant period | Known fixed period then a slow period sweep. Compare tracking lag, bias, range limits and warmup. | Equating a smooth point estimate with evidence for one true cycle. |
    | Spectrum, heatmap | Stationary tones separately and together; chirp; optional controlled noise. Keep scale and gradient comparable. | Assuming three inputs guarantee three visible ridges or comparing normalized colors as absolute power. |
    | Volume or OHLC | Change volume with prices fixed, or change range while holding closes fixed. Supply all required fields. | Reconstructing an observed high/low from a closing trade. |
    
    Start with a real usage example (`s01`), normally the shared ANT window. Use published settings where supported, the **actual** library default and one or two contrasting values. Don't call an arbitrary sweep “commonly used.” A single series is better than fictitious parameters for a parameterless indicator. Choose a compatible alternative dataset when required. For a crowded output, group related lines by units, split alternative heatmaps vertically, and move secondary settings to `s02` or later.
    
    Change one variable at a time unless testing an explicit interaction. For a fair comparison hold the data, selection, initialization, palette, y-domain and units fixed where appropriate. Keep line identity across market, step and frequency views. Consider a color plus a dash for distinctions. Test readability at the final article width. Do not rely on hover or a color name alone.
    
    ## Measure a step
    
    Prime the slowest configuration on the first plateau before the transition. Retain enough of the second plateau to distinguish settling from truncation. Show the unsmoothed input and count the first changed observation as $k=0$. Define the normalized response for a unity-gain smoother by
    
    $$
    r_k=\frac{y_{t_0+k}-x_{\rm before}}{x_{\rm after}-x_{\rm before}}.
    $$
    
    Report overshoot $100\max(0,\max_k r_k-1)$ percent of the step and any excursion below the initial level $100\max(0,-\min_k r_k)$. If reporting rise time, give the crossing convention (e.g. first sampled 10% and 90%). Define a settling band and report the earliest sample after which **all remaining observed** samples stay in it. If the run is short, say “not settled in this window.” For non-unity gain, normalize to the justified steady-state levels instead; for a differentiator discuss the transient and return to baseline. Derive monotonicity or ringing from the weights or poles where possible.
    
    ## From evidence to figure
    
    1. Record the prediction and the invalidating outcome in the [plan](../templates/essay-plan.md). Decide which numerical check will distinguish them. Measure from generated samples, not pixels or smoothed paths.
    2. Run the [study](indicator-study.md), [synthetic](synthetic-data.md) or [response](frequency-response.md) recipe. Compare the export with its settings. Check a date, a sample or a known response value directly. If unexpected, verify units, field mapping, seeds, clipping and warmup before changing the experiment.
    3. If a diagram explains more than another plot, author a separate `assets/weights.svg`, `assets/filter-path.svg` or similarly descriptive file. Give it a `viewBox`, intrinsic dimensions, dark background, contrast, legible labels, `<title>` and `<desc>`. Use original geometry and self-contained paths/text; no remote fonts, scripts or raster screenshots. Label a schematic as schematic. Don't redraw a published figure as if it were measured here.
    4. Embed a relative Markdown image. A linked image can open its HTML study; label it as a downloadable local viewer, not a hosted interactive site. Use sequential figure numbers across all asset types. Keep the caption factual and explain the implication in prose.
    
    ```md
    ![A ten-sample mean reaches the new plateau before the twenty-sample mean.](assets/s02.svg)
    
    *Figure 2. A step from 100 to 110 after 128 constant samples. Both lines use trailing, equally weighted observations.* [Interactive study](assets/s02.html) · [Settings](assets/s02.json)
    ```
    
    Adapt this example to the actual series. Reference a time or interval in the discussion; avoid “as you can see.”
    # Plan: [indicator and variant]
    
    **Destination:** `notes/indicators/<author>/<indicator>/` · **Working title and original motto:** …
    
    **Puzzle:** What can a trader find out at time $t$? What tempting inference is unjustified? Give a provisional answer and one result that would change it.
    
    ## Evidence and choices
    
    - Implementation: factory identifier, source variant, inputs/units, output order, seed and first valid sample, verified defaults and constraints. Note meaningful disagreements between code, tests, ports and publication.
    - History: confirmed primary work and exact locator, competing attributions, follow-up sources and cover availability. State what still needs checking.
    - Narrative: describe the opening observation, progression of questions, physical analogy and its limit, derivations in the main text versus appendix, trading use and counterexample, tentative ending.
    
    ## Experiments before prose
    
    | Stem and question | Input, window and warmup | Exact settings and control | Display, units and colors | Prediction, measurement and falsifier |
    |---|---|---|---|---|
    | `s01` Market decision | | | | |
    | `s02` Controlled input, if useful | | | | |
    | `fr01` Response, if justified | | | | |
    
    List additional diagrams, cover sources, new or reused datasets, optional comparisons and reasons to omit standard figures. Identify the intended HTML/SVG outputs, manual review and numerical checks. For a revision identify assets to preserve. Avoid post-hoc conclusions in this plan.
    
    **Decisions requested:** state only consequential unresolved choices. Otherwise ask for approval of the outline and experiments together, then pause unless already authorized to continue.
    # Example plan: autocorrelation periodogram
    
    `notes/indicators/john-ehlers/auto-correlation-periodogram/` · `autoCorrelationPeriodogram` · **Working motto:** “The market has a metronome. Nobody has agreed to wind it.”
    
    **Question.** When is a period estimate a useful horizon, and when does one number conceal several candidates? Begin with a heatmap and a line that looks more certain than the ridge. Compare the spreading of a spectral line with a short listening window. Prices need not contain a persistent oscillator.
    
    **Evidence.** Check the actual article and book listings identified in the local investigation, especially the Fourier angle, search bounds, score normalization, enhancement and period weighting. Resolve article defaults (minimum 8) versus book (10), maximum 48, averaging length 3, enhancement off. Verify the priming count and both output shapes in each port. The existing `s01` is a customized study, not necessarily the default. Preserve it unless the user requests replacement. Derive lag correlation and the projection before the weighted estimate; move coefficient details to an appendix.
    
    | Stem | Experiment and reading |
    |---|---|
    | `s01` | Inspect existing ANT article setting (3–48, averaging 3, enhanced). Keep the period line on the same period axis as the heatmap. Locate a concentrated and a diffuse interval if present. |
    | `s02` | [Sweep](../recipes/linear-period-sweep.json), 96 warmup samples then 1024 samples sweeping 8–40. Use article mode 3–48, averaging 3, enhancement off. Plot a sequential dark-to-hot gradient and thin white line. Compare late versus early tracking error; inspect edges and startup separately. |
    | `s03` | [Three tones](../recipes/three-sinusoids.json), same settings. Compare bins near 8, 16 and 32 against single-tone controls. A single ridge or a blended estimate is a finding, not an export failure. |
    | `s04` if needed | Repeat `s03` changing only enhancement. Keep gradient and ordinate identical. Check whether display contrast changed, estimates changed, or both. |
    
    If comparing sources directly, use an additional matched 10–48 experiment rather than attributing search-band differences to the source. No `ifres` or step: a time-varying spectral estimate is not a scalar LTI filter. End with what would justify shortening a lookback and what would discourage doing so.
    ts/indicators/john-ehlers/auto-correlation-periodogram/auto-correlation-periodogram.spec.ts
    ts/indicators/john-ehlers/auto-correlation-periodogram/output.ts
    ts/indicators/john-ehlers/auto-correlation-periodogram/auto-correlation-periodogram.ts
    ts/indicators/john-ehlers/auto-correlation-periodogram/testdata.ts
    ts/indicators/john-ehlers/auto-correlation-periodogram/params.ts
    ✓ • 0ms

## Activity

    $ base=notes/indicators/shared/skills/indicator-essay; cat "$base"/references/{writing-style,essay-structure,mathematics,illustration-planning,bibliography}.md
    # The voice: a personal laboratory notebook
    
    An inquisitive practitioner writes to a technically literate equal. The writer has a pencil, a market chart and a healthy suspicion of both. Curiosity supplies the energy. A measurement earns the punchline.
    
    ## Stance
    
    Use **I** when taking responsibility for a choice, an experiment actually performed, an objection or a judgment. Use **we** when the reader can follow the algebra or repeat an observation. Use **you** sparingly, for something the reader can do or see. Let the price, filter or equation be the subject most of the time.
    
    Be candid about uncertainty. “I can't distinguish those two peaks at this resolution” invites a better experiment. “Nobody knows how markets work” merely closes the notebook. If the published recipe is ambiguous, give both plausible readings and an input on which they disagree. A dead end belongs in the essay only when it saves the reader taking the same turn.
    
    Never invent a trading loss, a conversation with the inventor, years of experience, a weekend spent debugging, or an emotional journey. The work itself supplies plenty of material. Name sources for the particular thing they explain or leave unexplained. Avoid borrowed catchphrases, simulated accents or impersonating a named writer.
    
    ## The rhythm of an argument
    
    1. Put an irritant on the first screen: two identical-looking curves, a delayed turn, a suspiciously clean peak, an inconvenient number. Give the reader something specific to check before asking them to trust a definition.
    2. Make a prediction in ordinary language. Change one thing. Show the evidence. Explain the surprise or the reassuring absence of one. Change this order when a derivation makes a better mystery than a chart.
    3. Let paragraph lengths follow the thought. A long derivation can end in a six-word verdict. Avoid consecutive paragraphs with the same rhetorical skeleton. Favor direct verbs, occasional contractions, exact nouns and units. Short parenthetical objections are welcome. Prefer a full stop to a chain of dashes.
    4. Let one section create the need for the next: a slow turning point motivates the step; the step raises the question of noise rejection. Cut any sentence announcing that the subject is important or that the next section will explain it.
    5. End by answering the opening question, ideally with a result the reader can reproduce or a better question made precise. Skip the ceremonial recap and requests for engagement.
    
    ## Humor with a job
    
    Write a short original motto beneath the title as a blockquote, without attributing it to an invented authority. Find the joke in the mechanism: stale samples voting, a clock that changes its mind, a threshold pretending to be a timetable. Search `notes/indicators/*/*/readme.md` for exact wording **and** the same joke in different clothes. Keep a quieter opening if a motto would spoil a serious point. Never reuse the examples in this skill.
    
    Aim irony at the writer's hopeful assumption, the algorithm's inconvenient arithmetic, or market folklore. Never mock readers or losses. A dry aside works best immediately after the evidence and before the reader has forgotten the number. Don't explain the joke. If deleting the humor would remove the only explanation, write the explanation first.
    
    ## Editing pass
    
    Read aloud. Replace “powerful”, “robust”, “significant” and “responsive” with the observation that justifies them. Replace “clearly” with the missing step. Cut generic landscape openings, breathless promises, rhetorical questions with obvious answers, automatic three-item lists and repeated “not X but Y” constructions. Watch for a witty first page that turns into API documentation. Keep necessary precision even when the shorter sentence sounds nicer.
    
    For concrete edits, see [writing examples](../examples/writing-examples.md).
    # Choose the essay the indicator deserves
    
    Use a single question to select sections. A reader should be able to leave after the market example with a useful interpretation, or stay for the proof. There is no mandatory heading sequence or word count. A long essay benefits from a short linked contents list after the opening.
    
    | Material | Include when and how |
    |---|---|
    | Title, motto and puzzle | Name the indicator and its familiar abbreviation. Start close to a surprising chart, calculation or practical decision. Make the question answerable. |
    | Origins | A source explains a design choice, priority, correction or competing definition. Separate publication from invention and popularization. For an ancient anonymous method say what can be established; skip speculative biography. |
    | What is measured | Identify input, output, units, causal information set and time scale. Contrast two situations the output cannot distinguish. Say whether a large value means direction, strength, dispersion, similarity, a period estimate or something else. |
    | Trading interpretation | Start with the reference market study. Walk through one useful reading and one trap. Explain what observation would change the interpretation. For a diagnostic, explain what decision it informs instead of inventing buy/sell signals. |
    | Intuition and analogy | Introduce an analogy when it makes a prediction. Give its mathematical correspondence, test it, and show where it fails. Philosophy earns space by clarifying an assumption about inference, measurement or time. |
    | Construction | Move from the problem to the operation that solves it. Explain the state the indicator remembers, why the coefficients have those signs and how today's observation alters yesterday's answer. Use a short numeric example if the indexing is tricky. |
    | Parameters | Name actual settings, units, legal ranges, defaults and source-dependent interactions. Separate original recommendations, repository defaults and illustrative choices. Use a table for several controls; avoid an inventory of unrelated framework settings. |
    | Experiments | Give the reader the prediction, then show market or controlled evidence. Explain the most interesting discrepancy. Combine sensitivity and synthetic experiments when one figure does both jobs. |
    | Costs and failure cases | Revisit the original decision under noise, jumps, trend, range, gaps or a second time scale. Explain initialization effects and noncausal revisions if relevant. Avoid a generic list of market risks. |
    | Ending | State what was learned, what is still unidentified, and the practical tradeoff. A memorable number or counterexample generally beats an inspirational conclusion. |
    | Appendices and references | Move long expansions, alternative proofs and implementation subtleties out of the main path. Link to them where needed. End with the APA list and a relative link to `references.bib`. |
    
    ## Three possible routes
    
    - A smoother: an untimely turn → the weights → delay on a ramp → step and frequency experiments → the price paid for a quieter line.
    - A cycle estimator: a persuasive ridge → what “period” means locally → the experiment with known periods → estimator construction → what a trader can infer from a broad or split ridge.
    - An oscillator: a threshold that stayed crossed → numerator and denominator → controlled counterexample → regime-dependent reading of the original chart.
    
    ## Trading without hindsight
    
    Describe a hypothetical rule precisely enough to reproduce: information available at the sample close, comparison or crossing, confirmation, earliest possible action, and invalidation. Distinguish an isolated crossing from a persistent state. If the rule observes the close, don't assume execution at that same price. State the effect of fees, spread and slippage where turnover matters. A chart illustrates behavior; it cannot establish expected profit. Do not invent a backtest, cherry-pick only profitable signals, optimize on the illustrated interval or imply personal trading advice.
    
    For a figure walkthrough, locate a recognizable time or sample, name the series and parameters, describe what was knowable then, and only afterwards describe what happened next. If discussing a turning point identified retrospectively, say so.
    # Mathematics that explains the chart
    
    Introduce the operation in words. Define symbols before using them. Use `$...$` inline and `$$` on separate lines around display equations, with blank lines outside. Keep TeX portable; avoid custom macros and raw HTML around mathematics. Label only equations the reader must find again. Render-check subscripts, minus signs, vertical bars in tables, aligned equations and units.
    
    ## A derivation, not a transcription
    
    Set $t$ to a sample index, $x_t$ to the chosen input and $y_t$ to an output. State whether the latest sample is included. Give the batch definition when useful, derive the streaming recurrence, then identify its initial conditions. Explain what each algebraic step buys. Match the actual code's seed, finite window, rounding, clipping and exceptional branches. Separate a steady-state approximation from an exact finite-history result.
    
    For example, an equally weighted trailing mean of length $N$ has
    
    $$
    y_t=\frac{1}{N}\sum_{k=0}^{N-1}x_{t-k},\qquad
    y_t-y_{t-1}=\frac{x_t-x_{t-N}}{N}.
    $$
    
    The overlapping terms cancel. A rising mean says the new observation exceeds the departing one. It need not exceed yesterday's. That distinction suggests a chart worth making. On $x_t=a+bt$, summing the indices gives $y_t=a+b(t-(N-1)/2)$ after priming. The delay is measured in samples, not automatically minutes.
    
    ## A useful physics analogy has a failure boundary
    
    For a leaky update $y_t=(1-\alpha)y_{t-1}+\alpha x_t$, identify $x$ with a driving temperature, $y$ with a thermometer and $1-\alpha$ with the fraction of the previous discrepancy retained. A fixed input gives geometric relaxation. For $0<\alpha<1$, matching that fraction to $e^{-\Delta t/\tau}$ yields $\tau=-\Delta t/\log(1-\alpha)$. A clock-time interpretation needs uniform sampling. This is a model of **measurement memory**. It supplies no physical law forcing prices to coast through a turn.
    
    Other productive contrasts: interference versus a spectral estimator's resolving power; position versus a noisy finite-difference velocity; a feedback controller versus a filter observing a market it doesn't control. A smoothed series may look inertial even after an instantaneous price jump. Ask which apparent property belongs to the instrument and which to the market.
    
    ## Checks worth a sentence
    
    - Test a constant, ramp, impulse or short hand-worked sequence. Check dimensions: returns versus prices, variance versus deviation, degrees versus radians, cycles/sample versus samples/cycle.
    - For weights $h_k$, the sum gives the constant-input gain if the series converges. For a normalized causal smoother, the cumulative weights give the unit-step response. Negative weights permit overshoot; they do not guarantee it.
    - For nonlinear operations, keep denominator and saturation branches explicit. An algebraic cancellation may not apply at zero. For a spectrum distinguish a display transformation from the quantity used to estimate the dominant period.
    - Explain the distinction between lag relative to a ramp, phase delay and group delay. Move a long transform or stability calculation into an appendix, but retain its assumptions, one decisive step and the practical consequence in the main text.
    # Decide what deserves a figure
    
    Write a question for each proposed figure. If two questions have the same answer, combine them. If the reader cannot tell the alternatives apart at essay width, split them. A chart is an experiment, not proof of profitability.
    
    ## Select experiments
    
    | Family | Informative comparison | Common mistake |
    |---|---|---|
    | Fixed linear smoother | Real price with short/default/long windows; settled step; response versus period with phase. | Treating smooth appearance as predictive accuracy. |
    | Adaptive filter | Same trend at two noise levels, a reversal, then a changing period. Include state or effective length if exposed. | Calling a single impulse a universal transfer function. |
    | Momentum, differences | Ramps with a common slope, a slope break, a step, and for linear differences the passband. | Calling decay back to zero “failure to follow price.” |
    | Bounded oscillator | Trending versus alternating changes, persistence beyond a threshold, two lookbacks on matched scales. | Treating a threshold as a scheduled reversal or plotting filter phase for a ratio. |
    | Bands, volatility | Constant mean with a known dispersion change; isolated spike versus sustained variability. | Interpreting empirical band containment as a guaranteed probability. |
    | Dominant period | Known fixed period then a slow period sweep. Compare tracking lag, bias, range limits and warmup. | Equating a smooth point estimate with evidence for one true cycle. |
    | Spectrum, heatmap | Stationary tones separately and together; chirp; optional controlled noise. Keep scale and gradient comparable. | Assuming three inputs guarantee three visible ridges or comparing normalized colors as absolute power. |
    | Volume or OHLC | Change volume with prices fixed, or change range while holding closes fixed. Supply all required fields. | Reconstructing an observed high/low from a closing trade. |
    
    Start with a real usage example (`s01`), normally the shared ANT window. Use published settings where supported, the **actual** library default and one or two contrasting values. Don't call an arbitrary sweep “commonly used.” A single series is better than fictitious parameters for a parameterless indicator. Choose a compatible alternative dataset when required. For a crowded output, group related lines by units, split alternative heatmaps vertically, and move secondary settings to `s02` or later.
    
    Change one variable at a time unless testing an explicit interaction. For a fair comparison hold the data, selection, initialization, palette, y-domain and units fixed where appropriate. Keep line identity across market, step and frequency views. Consider a color plus a dash for distinctions. Test readability at the final article width. Do not rely on hover or a color name alone.
    
    ## Measure a step
    
    Prime the slowest configuration on the first plateau before the transition. Retain enough of the second plateau to distinguish settling from truncation. Show the unsmoothed input and count the first changed observation as $k=0$. Define the normalized response for a unity-gain smoother by
    
    $$
    r_k=\frac{y_{t_0+k}-x_{\rm before}}{x_{\rm after}-x_{\rm before}}.
    $$
    
    Report overshoot $100\max(0,\max_k r_k-1)$ percent of the step and any excursion below the initial level $100\max(0,-\min_k r_k)$. If reporting rise time, give the crossing convention (e.g. first sampled 10% and 90%). Define a settling band and report the earliest sample after which **all remaining observed** samples stay in it. If the run is short, say “not settled in this window.” For non-unity gain, normalize to the justified steady-state levels instead; for a differentiator discuss the transient and return to baseline. Derive monotonicity or ringing from the weights or poles where possible.
    
    ## From evidence to figure
    
    1. Record the prediction and the invalidating outcome in the [plan](../templates/essay-plan.md). Decide which numerical check will distinguish them. Measure from generated samples, not pixels or smoothed paths.
    2. Run the [study](indicator-study.md), [synthetic](synthetic-data.md) or [response](frequency-response.md) recipe. Compare the export with its settings. Check a date, a sample or a known response value directly. If unexpected, verify units, field mapping, seeds, clipping and warmup before changing the experiment.
    3. If a diagram explains more than another plot, author a separate `assets/weights.svg`, `assets/filter-path.svg` or similarly descriptive file. Give it a `viewBox`, intrinsic dimensions, dark background, contrast, legible labels, `<title>` and `<desc>`. Use original geometry and self-contained paths/text; no remote fonts, scripts or raster screenshots. Label a schematic as schematic. Don't redraw a published figure as if it were measured here.
    4. Embed a relative Markdown image. A linked image can open its HTML study; label it as a downloadable local viewer, not a hosted interactive site. Use sequential figure numbers across all asset types. Keep the caption factual and explain the implication in prose.
    
    ```md
    ![A ten-sample mean reaches the new plateau before the twenty-sample mean.](assets/s02.svg)
    
    *Figure 2. A step from 100 to 110 after 128 constant samples. Both lines use trailing, equally weighted observations.* [Interactive study](assets/s02.html) · [Settings](assets/s02.json)
    ```
    
    Adapt this example to the actual series. Reference a time or interval in the discussion; avoid “as you can see.”
    # One evidence trail, two bibliographies
    
    Keep `references.bib` beside `readme.md`. The `.bib` file is the machine-readable record. The essay uses **APA 7 author–date citations** and ends with a readable, alphabetized **References** list plus `[BibTeX](references.bib)`. BibTeX is a data format, not a citation style. No renderer, plugin or live citation service should be needed to read the essay.
    
    ## Find and verify
    
    1. Start with bibliographic clues in code, tests, technical descriptions, article sidebars and research notes. Search distinctive title fragments plus author, year and the original indicator name. Search earlier terms and spellings before claiming priority. Distinguish a later reprint, web update, erratum or translation from the original.
    2. For books compare title page, copyright page, edition, publisher catalog, ISBN and a library record. Cite the edition actually consulted. For a journal or magazine check the issue contents, paper or scan for byline, issue date, volume, pages and listing number. A cover alone does not establish an article's content. Separate the author's text from a vendor's implementation in the same issue.
    3. Verify DOI metadata through Crossref, DataCite or the publisher and follow the resolver to check title and authors. Prefer a verified DOI to a database search link. A missing DOI is preferable to a plausible invention. Use an optional book preview only when it is for the correct edition.
    4. For public implementations identify the creator or handle, original posting date, platform, version, source file, stable URL and modification or fork status. Cite a post rather than the forum home, a script rather than a search page, and a commit or tagged release rather than a moving branch. MQL5, TradingView Pine scripts and forum discussions are useful evidence of practice, not automatic evidence of historical priority or correctness.
    5. Open each link and inspect its destination. A redirect, login screen, soft 404 or unrelated PDF is not verification. Distinguish metadata checked from full text read. Record actual access dates in `urldate` for online records; do not fabricate dates. A paywalled abstract may verify a title, not an unseen derivation. If offline, use verifiable local evidence, flag unresolved items and remove claims that depend on them.
    6. Deduplicate by DOI, then by work, edition, year and author. Keep materially different versions separate. Match every in-text citation to a reference and BibTeX key, and every listed entry to a real use. Avoid padding with unused sources. Cite technical claims where made. Cite brief direct quotations with a page or section/paragraph locator; otherwise paraphrase and identify the source.
    
    ## BibTeX conventions
    
    Use [the commented field patterns](../templates/references.bib) as guidance. Replace all instructional text and omit unknown optional fields. Prefer broadly compatible `@book`, `@article`, `@incollection`, `@inproceedings`, `@techreport` and `@misc` entries. Use `@misc` with `howpublished`, `note` and `url` for posts, software or scripts when classic BibTeX compatibility matters.
    
    - Stable keys such as `SurnameYearShortTitle`; add a meaningful suffix for editions or same-year works. Keys are unique inside the essay. Use `Family, Given and Family, Given`; protect a corporate author or handle with another brace pair. Preserve spelling and diacritics.
    - Keep titles in their original language and protect case-sensitive tokens (`{RSI}`, `{MQL5}`, `{FFT}`) with braces. Use `pages = {23--29}`, a numeric `year`, `month = sep` when known, and a bare DOI in `doi`. Store full permanent URLs in `url`. Put access dates in ISO `YYYY-MM-DD`. Never use an access year as the publication year.
    - Escape TeX special characters in text fields (`\&`, `\%`, `\_`); don't corrupt URL or DOI strings. Use balanced braces, commas between fields and no duplicate fields. Validate with an available BibTeX parser or check the structure explicitly. Preserve unknown dates as unknown rather than inserting dummy years.
    
    ## Render APA 7 in Markdown
    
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

    $ base=notes/indicators/shared/skills/indicator-essay; cat "$base"/references/{essay-structure,mathematics,illustration-planning}.md; head -15 "$base"/references/bibliography.md; path=john-ehlers/auto-correlation-periodogram; ls -laR notes/indicators/$path readme/indicators/$path; other=../znote/inputs/john-ehlers/prepared-for-conversion/auto-correlation-periodogram; ls -l "$other"; rg -n '^#' "$other"/description.md; rg '^> |^# ' notes/indicators -g readme.md | head -55
    # Choose the essay the indicator deserves
    
    Use a single question to select sections. A reader should be able to leave after the market example with a useful interpretation, or stay for the proof. There is no mandatory heading sequence or word count. A long essay benefits from a short linked contents list after the opening.
    
    | Material | Include when and how |
    |---|---|
    | Title, motto and puzzle | Name the indicator and its familiar abbreviation. Start close to a surprising chart, calculation or practical decision. Make the question answerable. |
    | Origins | A source explains a design choice, priority, correction or competing definition. Separate publication from invention and popularization. For an ancient anonymous method say what can be established; skip speculative biography. |
    | What is measured | Identify input, output, units, causal information set and time scale. Contrast two situations the output cannot distinguish. Say whether a large value means direction, strength, dispersion, similarity, a period estimate or something else. |
    | Trading interpretation | Start with the reference market study. Walk through one useful reading and one trap. Explain what observation would change the interpretation. For a diagnostic, explain what decision it informs instead of inventing buy/sell signals. |
    | Intuition and analogy | Introduce an analogy when it makes a prediction. Give its mathematical correspondence, test it, and show where it fails. Philosophy earns space by clarifying an assumption about inference, measurement or time. |
    | Construction | Move from the problem to the operation that solves it. Explain the state the indicator remembers, why the coefficients have those signs and how today's observation alters yesterday's answer. Use a short numeric example if the indexing is tricky. |
    | Parameters | Name actual settings, units, legal ranges, defaults and source-dependent interactions. Separate original recommendations, repository defaults and illustrative choices. Use a table for several controls; avoid an inventory of unrelated framework settings. |
    | Experiments | Give the reader the prediction, then show market or controlled evidence. Explain the most interesting discrepancy. Combine sensitivity and synthetic experiments when one figure does both jobs. |
    | Costs and failure cases | Revisit the original decision under noise, jumps, trend, range, gaps or a second time scale. Explain initialization effects and noncausal revisions if relevant. Avoid a generic list of market risks. |
    | Ending | State what was learned, what is still unidentified, and the practical tradeoff. A memorable number or counterexample generally beats an inspirational conclusion. |
    | Appendices and references | Move long expansions, alternative proofs and implementation subtleties out of the main path. Link to them where needed. End with the APA list and a relative link to `references.bib`. |
    
    ## Three possible routes
    
    - A smoother: an untimely turn → the weights → delay on a ramp → step and frequency experiments → the price paid for a quieter line.
    - A cycle estimator: a persuasive ridge → what “period” means locally → the experiment with known periods → estimator construction → what a trader can infer from a broad or split ridge.
    - An oscillator: a threshold that stayed crossed → numerator and denominator → controlled counterexample → regime-dependent reading of the original chart.
    
    ## Trading without hindsight
    
    Describe a hypothetical rule precisely enough to reproduce: information available at the sample close, comparison or crossing, confirmation, earliest possible action, and invalidation. Distinguish an isolated crossing from a persistent state. If the rule observes the close, don't assume execution at that same price. State the effect of fees, spread and slippage where turnover matters. A chart illustrates behavior; it cannot establish expected profit. Do not invent a backtest, cherry-pick only profitable signals, optimize on the illustrated interval or imply personal trading advice.
    
    For a figure walkthrough, locate a recognizable time or sample, name the series and parameters, describe what was knowable then, and only afterwards describe what happened next. If discussing a turning point identified retrospectively, say so.
    # Mathematics that explains the chart
    
    Introduce the operation in words. Define symbols before using them. Use `$...$` inline and `$$` on separate lines around display equations, with blank lines outside. Keep TeX portable; avoid custom macros and raw HTML around mathematics. Label only equations the reader must find again. Render-check subscripts, minus signs, vertical bars in tables, aligned equations and units.
    
    ## A derivation, not a transcription
    
    Set $t$ to a sample index, $x_t$ to the chosen input and $y_t$ to an output. State whether the latest sample is included. Give the batch definition when useful, derive the streaming recurrence, then identify its initial conditions. Explain what each algebraic step buys. Match the actual code's seed, finite window, rounding, clipping and exceptional branches. Separate a steady-state approximation from an exact finite-history result.
    
    For example, an equally weighted trailing mean of length $N$ has
    
    $$
    y_t=\frac{1}{N}\sum_{k=0}^{N-1}x_{t-k},\qquad
    y_t-y_{t-1}=\frac{x_t-x_{t-N}}{N}.
    $$
    
    The overlapping terms cancel. A rising mean says the new observation exceeds the departing one. It need not exceed yesterday's. That distinction suggests a chart worth making. On $x_t=a+bt$, summing the indices gives $y_t=a+b(t-(N-1)/2)$ after priming. The delay is measured in samples, not automatically minutes.
    
    ## A useful physics analogy has a failure boundary
    
    For a leaky update $y_t=(1-\alpha)y_{t-1}+\alpha x_t$, identify $x$ with a driving temperature, $y$ with a thermometer and $1-\alpha$ with the fraction of the previous discrepancy retained. A fixed input gives geometric relaxation. For $0<\alpha<1$, matching that fraction to $e^{-\Delta t/\tau}$ yields $\tau=-\Delta t/\log(1-\alpha)$. A clock-time interpretation needs uniform sampling. This is a model of **measurement memory**. It supplies no physical law forcing prices to coast through a turn.
    
    Other productive contrasts: interference versus a spectral estimator's resolving power; position versus a noisy finite-difference velocity; a feedback controller versus a filter observing a market it doesn't control. A smoothed series may look inertial even after an instantaneous price jump. Ask which apparent property belongs to the instrument and which to the market.
    
    ## Checks worth a sentence
    
    - Test a constant, ramp, impulse or short hand-worked sequence. Check dimensions: returns versus prices, variance versus deviation, degrees versus radians, cycles/sample versus samples/cycle.
    - For weights $h_k$, the sum gives the constant-input gain if the series converges. For a normalized causal smoother, the cumulative weights give the unit-step response. Negative weights permit overshoot; they do not guarantee it.
    - For nonlinear operations, keep denominator and saturation branches explicit. An algebraic cancellation may not apply at zero. For a spectrum distinguish a display transformation from the quantity used to estimate the dominant period.
    - Explain the distinction between lag relative to a ramp, phase delay and group delay. Move a long transform or stability calculation into an appendix, but retain its assumptions, one decisive step and the practical consequence in the main text.
    # Decide what deserves a figure
    
    Write a question for each proposed figure. If two questions have the same answer, combine them. If the reader cannot tell the alternatives apart at essay width, split them. A chart is an experiment, not proof of profitability.
    
    ## Select experiments
    
    | Family | Informative comparison | Common mistake |
    |---|---|---|
    | Fixed linear smoother | Real price with short/default/long windows; settled step; response versus period with phase. | Treating smooth appearance as predictive accuracy. |
    | Adaptive filter | Same trend at two noise levels, a reversal, then a changing period. Include state or effective length if exposed. | Calling a single impulse a universal transfer function. |
    | Momentum, differences | Ramps with a common slope, a slope break, a step, and for linear differences the passband. | Calling decay back to zero “failure to follow price.” |
    | Bounded oscillator | Trending versus alternating changes, persistence beyond a threshold, two lookbacks on matched scales. | Treating a threshold as a scheduled reversal or plotting filter phase for a ratio. |
    | Bands, volatility | Constant mean with a known dispersion change; isolated spike versus sustained variability. | Interpreting empirical band containment as a guaranteed probability. |
    | Dominant period | Known fixed period then a slow period sweep. Compare tracking lag, bias, range limits and warmup. | Equating a smooth point estimate with evidence for one true cycle. |
    | Spectrum, heatmap | Stationary tones separately and together; chirp; optional controlled noise. Keep scale and gradient comparable. | Assuming three inputs guarantee three visible ridges or comparing normalized colors as absolute power. |
    | Volume or OHLC | Change volume with prices fixed, or change range while holding closes fixed. Supply all required fields. | Reconstructing an observed high/low from a closing trade. |
    
    Start with a real usage example (`s01`), normally the shared ANT window. Use published settings where supported, the **actual** library default and one or two contrasting values. Don't call an arbitrary sweep “commonly used.” A single series is better than fictitious parameters for a parameterless indicator. Choose a compatible alternative dataset when required. For a crowded output, group related lines by units, split alternative heatmaps vertically, and move secondary settings to `s02` or later.
    
    Change one variable at a time unless testing an explicit interaction. For a fair comparison hold the data, selection, initialization, palette, y-domain and units fixed where appropriate. Keep line identity across market, step and frequency views. Consider a color plus a dash for distinctions. Test readability at the final article width. Do not rely on hover or a color name alone.
    
    ## Measure a step
    
    Prime the slowest configuration on the first plateau before the transition. Retain enough of the second plateau to distinguish settling from truncation. Show the unsmoothed input and count the first changed observation as $k=0$. Define the normalized response for a unity-gain smoother by
    
    $$
    r_k=\frac{y_{t_0+k}-x_{\rm before}}{x_{\rm after}-x_{\rm before}}.
    $$
    
    Report overshoot $100\max(0,\max_k r_k-1)$ percent of the step and any excursion below the initial level $100\max(0,-\min_k r_k)$. If reporting rise time, give the crossing convention (e.g. first sampled 10% and 90%). Define a settling band and report the earliest sample after which **all remaining observed** samples stay in it. If the run is short, say “not settled in this window.” For non-unity gain, normalize to the justified steady-state levels instead; for a differentiator discuss the transient and return to baseline. Derive monotonicity or ringing from the weights or poles where possible.
    
    ## From evidence to figure
    
    1. Record the prediction and the invalidating outcome in the [plan](../templates/essay-plan.md). Decide which numerical check will distinguish them. Measure from generated samples, not pixels or smoothed paths.
    2. Run the [study](indicator-study.md), [synthetic](synthetic-data.md) or [response](frequency-response.md) recipe. Compare the export with its settings. Check a date, a sample or a known response value directly. If unexpected, verify units, field mapping, seeds, clipping and warmup before changing the experiment.
    3. If a diagram explains more than another plot, author a separate `assets/weights.svg`, `assets/filter-path.svg` or similarly descriptive file. Give it a `viewBox`, intrinsic dimensions, dark background, contrast, legible labels, `<title>` and `<desc>`. Use original geometry and self-contained paths/text; no remote fonts, scripts or raster screenshots. Label a schematic as schematic. Don't redraw a published figure as if it were measured here.
    4. Embed a relative Markdown image. A linked image can open its HTML study; label it as a downloadable local viewer, not a hosted interactive site. Use sequential figure numbers across all asset types. Keep the caption factual and explain the implication in prose.
    
    ```md
    ![A ten-sample mean reaches the new plateau before the twenty-sample mean.](assets/s02.svg)
    
    *Figure 2. A step from 100 to 110 after 128 constant samples. Both lines use trailing, equally weighted observations.* [Interactive study](assets/s02.html) · [Settings](assets/s02.json)
    ```
    
    Adapt this example to the actual series. Reference a time or interval in the discussion; avoid “as you can see.”
    # One evidence trail, two bibliographies
    
    Keep `references.bib` beside `readme.md`. The `.bib` file is the machine-readable record. The essay uses **APA 7 author–date citations** and ends with a readable, alphabetized **References** list plus `[BibTeX](references.bib)`. BibTeX is a data format, not a citation style. No renderer, plugin or live citation service should be needed to read the essay.
    
    ## Find and verify
    
    1. Start with bibliographic clues in code, tests, technical descriptions, article sidebars and research notes. Search distinctive title fragments plus author, year and the original indicator name. Search earlier terms and spellings before claiming priority. Distinguish a later reprint, web update, erratum or translation from the original.
    2. For books compare title page, copyright page, edition, publisher catalog, ISBN and a library record. Cite the edition actually consulted. For a journal or magazine check the issue contents, paper or scan for byline, issue date, volume, pages and listing number. A cover alone does not establish an article's content. Separate the author's text from a vendor's implementation in the same issue.
    3. Verify DOI metadata through Crossref, DataCite or the publisher and follow the resolver to check title and authors. Prefer a verified DOI to a database search link. A missing DOI is preferable to a plausible invention. Use an optional book preview only when it is for the correct edition.
    4. For public implementations identify the creator or handle, original posting date, platform, version, source file, stable URL and modification or fork status. Cite a post rather than the forum home, a script rather than a search page, and a commit or tagged release rather than a moving branch. MQL5, TradingView Pine scripts and forum discussions are useful evidence of practice, not automatic evidence of historical priority or correctness.
    5. Open each link and inspect its destination. A redirect, login screen, soft 404 or unrelated PDF is not verification. Distinguish metadata checked from full text read. Record actual access dates in `urldate` for online records; do not fabricate dates. A paywalled abstract may verify a title, not an unseen derivation. If offline, use verifiable local evidence, flag unresolved items and remove claims that depend on them.
    6. Deduplicate by DOI, then by work, edition, year and author. Keep materially different versions separate. Match every in-text citation to a reference and BibTeX key, and every listed entry to a real use. Avoid padding with unused sources. Cite technical claims where made. Cite brief direct quotations with a page or section/paragraph locator; otherwise paraphrase and identify the source.
    
    ## BibTeX conventions
    
    notes/indicators/john-ehlers/auto-correlation-periodogram:
    total 12
    drwxr-xr-x  3 dev dev 4096 Dec 26 20:54 .
    drwxr-xr-x 11 dev dev 4096 Dec 26 21:27 ..
    drwxr-xr-x  2 dev dev 4096 Dec 26 21:03 assets
    
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets:
    total 3028
    drwxr-xr-x 2 dev dev    4096 Dec 26 21:03 .
    drwxr-xr-x 3 dev dev    4096 Dec 26 20:54 ..
    -rwxr-xr-x 1 dev dev     137 Dec 26 20:55 run.sh
    -rw-r--r-- 1 dev dev 3081921 Dec 26 21:03 s01.html
    -rw-r--r-- 1 dev dev     634 Dec 26 21:03 s01.json
    
    readme/indicators/john-ehlers/auto-correlation-periodogram:
    total 76
    drwxr-xr-x   2 dev dev  4096 Dec 23 15:10 .
    drwxr-xr-x 100 dev dev  4096 Dec 23 19:33 ..
    -rw-r--r--   1 dev dev 44639 Oct 21 13:34 description.md
    -rw-r--r--   1 dev dev 19191 Oct 21 13:38 investigation.md
    -rw-r--r--   1 dev dev  2867 Oct 21 13:38 validation.md
    total 52364
    drwxr-xr-x 2 dev dev     4096 Oct 21 13:34 __pycache__
    -rw-r--r-- 1 dev dev    30472 Oct 21 13:29 auto-correlation-periodogram.py
    -rw-r--r-- 1 dev dev    44639 Oct 21 13:34 description.md
    -rw-r--r-- 1 dev dev    19191 Oct 21 13:38 investigation.md
    -rw-r--r-- 1 dev dev    15942 Oct 21 13:30 test_auto_correlation_periodogram.py
    -rw-r--r-- 1 dev dev 10248499 Oct 21 13:37 test_testdata.py
    -rw-r--r-- 1 dev dev 11258389 Oct 21 13:37 testdata.rs
    -rw-r--r-- 1 dev dev 10255027 Oct 21 13:37 testdata.ts
    -rw-r--r-- 1 dev dev 10372266 Oct 21 13:37 testdata.zig
    -rw-r--r-- 1 dev dev 11352327 Oct 21 13:37 testdata_test.go
    -rw-r--r-- 1 dev dev     2867 Oct 21 13:38 validation.md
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

    $ base=notes/indicators/shared/skills/indicator-essay; cat "$base"/references/{mathematics,illustration-planning}.md; cat notes/indicators/john-ehlers/auto-correlation-periodogram/assets/{s01.json,run.sh}; other=../znote/inputs/john-ehlers/prepared-for-conversion/auto-correlation-periodogram; cmp "$other/description.md" readme/indicators/john-ehlers/auto-correlation-periodogram/description.md; sed -n '1,20p;583,613p;752,820p' "$other/description.md"; ls ../znote/inputs/john-ehlers/; rg --files ../znote | rg -i 'decod|cycle analytics|cycle_analytics|cycle-analytics|autocorrelation.?periodogram.*pdf|auto-correlation-periodogram.*pdf' | head -65
    # Mathematics that explains the chart
    
    Introduce the operation in words. Define symbols before using them. Use `$...$` inline and `$$` on separate lines around display equations, with blank lines outside. Keep TeX portable; avoid custom macros and raw HTML around mathematics. Label only equations the reader must find again. Render-check subscripts, minus signs, vertical bars in tables, aligned equations and units.
    
    ## A derivation, not a transcription
    
    Set $t$ to a sample index, $x_t$ to the chosen input and $y_t$ to an output. State whether the latest sample is included. Give the batch definition when useful, derive the streaming recurrence, then identify its initial conditions. Explain what each algebraic step buys. Match the actual code's seed, finite window, rounding, clipping and exceptional branches. Separate a steady-state approximation from an exact finite-history result.
    
    For example, an equally weighted trailing mean of length $N$ has
    
    $$
    y_t=\frac{1}{N}\sum_{k=0}^{N-1}x_{t-k},\qquad
    y_t-y_{t-1}=\frac{x_t-x_{t-N}}{N}.
    $$
    
    The overlapping terms cancel. A rising mean says the new observation exceeds the departing one. It need not exceed yesterday's. That distinction suggests a chart worth making. On $x_t=a+bt$, summing the indices gives $y_t=a+b(t-(N-1)/2)$ after priming. The delay is measured in samples, not automatically minutes.
    
    ## A useful physics analogy has a failure boundary
    
    For a leaky update $y_t=(1-\alpha)y_{t-1}+\alpha x_t$, identify $x$ with a driving temperature, $y$ with a thermometer and $1-\alpha$ with the fraction of the previous discrepancy retained. A fixed input gives geometric relaxation. For $0<\alpha<1$, matching that fraction to $e^{-\Delta t/\tau}$ yields $\tau=-\Delta t/\log(1-\alpha)$. A clock-time interpretation needs uniform sampling. This is a model of **measurement memory**. It supplies no physical law forcing prices to coast through a turn.
    
    Other productive contrasts: interference versus a spectral estimator's resolving power; position versus a noisy finite-difference velocity; a feedback controller versus a filter observing a market it doesn't control. A smoothed series may look inertial even after an instantaneous price jump. Ask which apparent property belongs to the instrument and which to the market.
    
    ## Checks worth a sentence
    
    - Test a constant, ramp, impulse or short hand-worked sequence. Check dimensions: returns versus prices, variance versus deviation, degrees versus radians, cycles/sample versus samples/cycle.
    - For weights $h_k$, the sum gives the constant-input gain if the series converges. For a normalized causal smoother, the cumulative weights give the unit-step response. Negative weights permit overshoot; they do not guarantee it.
    - For nonlinear operations, keep denominator and saturation branches explicit. An algebraic cancellation may not apply at zero. For a spectrum distinguish a display transformation from the quantity used to estimate the dominant period.
    - Explain the distinction between lag relative to a ramp, phase delay and group delay. Move a long transform or stability calculation into an appendix, but retain its assumptions, one decisive step and the practical consequence in the main text.
    # Decide what deserves a figure
    
    Write a question for each proposed figure. If two questions have the same answer, combine them. If the reader cannot tell the alternatives apart at essay width, split them. A chart is an experiment, not proof of profitability.
    
    ## Select experiments
    
    | Family | Informative comparison | Common mistake |
    |---|---|---|
    | Fixed linear smoother | Real price with short/default/long windows; settled step; response versus period with phase. | Treating smooth appearance as predictive accuracy. |
    | Adaptive filter | Same trend at two noise levels, a reversal, then a changing period. Include state or effective length if exposed. | Calling a single impulse a universal transfer function. |
    | Momentum, differences | Ramps with a common slope, a slope break, a step, and for linear differences the passband. | Calling decay back to zero “failure to follow price.” |
    | Bounded oscillator | Trending versus alternating changes, persistence beyond a threshold, two lookbacks on matched scales. | Treating a threshold as a scheduled reversal or plotting filter phase for a ratio. |
    | Bands, volatility | Constant mean with a known dispersion change; isolated spike versus sustained variability. | Interpreting empirical band containment as a guaranteed probability. |
    | Dominant period | Known fixed period then a slow period sweep. Compare tracking lag, bias, range limits and warmup. | Equating a smooth point estimate with evidence for one true cycle. |
    | Spectrum, heatmap | Stationary tones separately and together; chirp; optional controlled noise. Keep scale and gradient comparable. | Assuming three inputs guarantee three visible ridges or comparing normalized colors as absolute power. |
    | Volume or OHLC | Change volume with prices fixed, or change range while holding closes fixed. Supply all required fields. | Reconstructing an observed high/low from a closing trade. |
    
    Start with a real usage example (`s01`), normally the shared ANT window. Use published settings where supported, the **actual** library default and one or two contrasting values. Don't call an arbitrary sweep “commonly used.” A single series is better than fictitious parameters for a parameterless indicator. Choose a compatible alternative dataset when required. For a crowded output, group related lines by units, split alternative heatmaps vertically, and move secondary settings to `s02` or later.
    
    Change one variable at a time unless testing an explicit interaction. For a fair comparison hold the data, selection, initialization, palette, y-domain and units fixed where appropriate. Keep line identity across market, step and frequency views. Consider a color plus a dash for distinctions. Test readability at the final article width. Do not rely on hover or a color name alone.
    
    ## Measure a step
    
    Prime the slowest configuration on the first plateau before the transition. Retain enough of the second plateau to distinguish settling from truncation. Show the unsmoothed input and count the first changed observation as $k=0$. Define the normalized response for a unity-gain smoother by
    
    $$
    r_k=\frac{y_{t_0+k}-x_{\rm before}}{x_{\rm after}-x_{\rm before}}.
    $$
    
    Report overshoot $100\max(0,\max_k r_k-1)$ percent of the step and any excursion below the initial level $100\max(0,-\min_k r_k)$. If reporting rise time, give the crossing convention (e.g. first sampled 10% and 90%). Define a settling band and report the earliest sample after which **all remaining observed** samples stay in it. If the run is short, say “not settled in this window.” For non-unity gain, normalize to the justified steady-state levels instead; for a differentiator discuss the transient and return to baseline. Derive monotonicity or ringing from the weights or poles where possible.
    
    ## From evidence to figure
    
    1. Record the prediction and the invalidating outcome in the [plan](../templates/essay-plan.md). Decide which numerical check will distinguish them. Measure from generated samples, not pixels or smoothed paths.
    2. Run the [study](indicator-study.md), [synthetic](synthetic-data.md) or [response](frequency-response.md) recipe. Compare the export with its settings. Check a date, a sample or a known response value directly. If unexpected, verify units, field mapping, seeds, clipping and warmup before changing the experiment.
    3. If a diagram explains more than another plot, author a separate `assets/weights.svg`, `assets/filter-path.svg` or similarly descriptive file. Give it a `viewBox`, intrinsic dimensions, dark background, contrast, legible labels, `<title>` and `<desc>`. Use original geometry and self-contained paths/text; no remote fonts, scripts or raster screenshots. Label a schematic as schematic. Don't redraw a published figure as if it were measured here.
    4. Embed a relative Markdown image. A linked image can open its HTML study; label it as a downloadable local viewer, not a hosted interactive site. Use sequential figure numbers across all asset types. Keep the caption factual and explain the implication in prose.
    
    ```md
    ![A ten-sample mean reaches the new plateau before the twenty-sample mean.](assets/s02.svg)
    
    *Figure 2. A step from 100 to 110 after 128 constant samples. Both lines use trailing, equally weighted observations.* [Interactive study](assets/s02.html) · [Settings](assets/s02.json)
    ```
    
    Adapt this example to the actual series. Reference a time or interval in the discussion; avoid “as you can see.”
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
    1992-mesa-and-trading-market-cycles
    2001-rocket-science-for-traders
    2004-cybernetic-analysis-for-stocks-and-futures
    2013-cycle-analytics-for-traders
    indicators.md
    prepared-for-conversion
    rocket-science-made-easy
    tasc
    validation-guide.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch9.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch14_fig_14_1.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch14_fig_01.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch5_fig_5_9.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch16_fig_03.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/cover.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch5_fig_09.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch12_fig_03.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch12_fig_02.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch2_fig_2_3.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch5_fig_04.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch8_fig_05.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch15_fig_15_1.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch3_fig_3_8.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch10_fig_02.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch4_fig_4_4.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch14_fig_14_2.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch16_fig_04.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch13_fig_13_3.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch17_fig_17_3.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch15_fig_02.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch7_fig_03.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch14_fig_02.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch13_fig_13_2.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch11_fig_05.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch8_fig_04.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch7_fig_04.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch8_fig_02.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch4_fig_4_2.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch14_fig_14_5.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch9_fig_02.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch5_fig_5_1.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch17_fig_01.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch16_fig_02.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch3_fig_3_9.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch5_fig_02.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch8_fig_06.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch11_fig_01.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch8_fig_03.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch9_fig_01.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch5_fig_06.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch5_fig_03.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch3_fig_3_1.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch6_fig_03.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch8_fig_01.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch11_fig_04.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch5_fig_08.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch3_fig_3_2.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch6_fig_02.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch1_fig_1_3.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch3_fig_3_3.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch3_fig_3_10.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch5_fig_01.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch5_fig_05.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch17_fig_02.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch4_fig_4_3.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch15_fig_03.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch3_fig_3_6.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch3_fig_3_5.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch15_fig_15_3.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch11_fig_03.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch1_fig_1_2.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch2_fig_2_1.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch5_fig_07.png
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/assets/ch7_fig_01.png
    ✓ • 0ms

## Activity

    $ cat notes/indicators/john-ehlers/auto-correlation-periodogram/assets/{s01.json,run.sh}; other=../znote/inputs/john-ehlers/prepared-for-conversion/auto-correlation-periodogram; sed -n '1,17p;583,613p;752,820p' "$other/description.md"; cat readme/indicators/john-ehlers/auto-correlation-periodogram/validation.md; tail -24 notes/indicators/shared/skills/indicator-essay/references/illustration-planning.md; rg --files ../znote/inputs/john-ehlers/ | rg '2013-cycle-analytics-for-traders/[^/]+$|periodogram|dominant-cycle' | rg -v 'prepared-for-conversion' | head -40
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
    ## Measure a step
    
    Prime the slowest configuration on the first plateau before the transition. Retain enough of the second plateau to distinguish settling from truncation. Show the unsmoothed input and count the first changed observation as $k=0$. Define the normalized response for a unity-gain smoother by
    
    $$
    r_k=\frac{y_{t_0+k}-x_{\rm before}}{x_{\rm after}-x_{\rm before}}.
    $$
    
    Report overshoot $100\max(0,\max_k r_k-1)$ percent of the step and any excursion below the initial level $100\max(0,-\min_k r_k)$. If reporting rise time, give the crossing convention (e.g. first sampled 10% and 90%). Define a settling band and report the earliest sample after which **all remaining observed** samples stay in it. If the run is short, say “not settled in this window.” For non-unity gain, normalize to the justified steady-state levels instead; for a differentiator discuss the transient and return to baseline. Derive monotonicity or ringing from the weights or poles where possible.
    
    ## From evidence to figure
    
    1. Record the prediction and the invalidating outcome in the [plan](../templates/essay-plan.md). Decide which numerical check will distinguish them. Measure from generated samples, not pixels or smoothed paths.
    2. Run the [study](indicator-study.md), [synthetic](synthetic-data.md) or [response](frequency-response.md) recipe. Compare the export with its settings. Check a date, a sample or a known response value directly. If unexpected, verify units, field mapping, seeds, clipping and warmup before changing the experiment.
    3. If a diagram explains more than another plot, author a separate `assets/weights.svg`, `assets/filter-path.svg` or similarly descriptive file. Give it a `viewBox`, intrinsic dimensions, dark background, contrast, legible labels, `<title>` and `<desc>`. Use original geometry and self-contained paths/text; no remote fonts, scripts or raster screenshots. Label a schematic as schematic. Don't redraw a published figure as if it were measured here.
    4. Embed a relative Markdown image. A linked image can open its HTML study; label it as a downloadable local viewer, not a hosted interactive site. Use sequential figure numbers across all asset types. Keep the caption factual and explain the implication in prose.
    
    ```md
    ![A ten-sample mean reaches the new plateau before the twenty-sample mean.](assets/s02.svg)
    
    *Figure 2. A step from 100 to 110 after 128 constant samples. Both lines use trailing, equally weighted observations.* [Interactive study](assets/s02.html) · [Settings](assets/s02.json)
    ```
    
    Adapt this example to the actual series. Reference a time or interval in the discussion; avoid “as you can see.”
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch16.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch9.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch1.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch6.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch10.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch4.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/toc.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch2.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch17.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch15.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch7.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch5.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch13.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch3.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch14.md
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch12.md
    ../znote/inputs/john-ehlers/tasc/2026-dominant-cycle/mesa/content.md
    ../znote/inputs/john-ehlers/tasc/2025-02-drunkards-walk-theory-and-measurement-by-autocorrelation/assets/figure-3-periodogram-2bar.png
    ../znote/inputs/john-ehlers/tasc/2025-02-drunkards-walk-theory-and-measurement-by-autocorrelation/assets/figure-2-periodogram-20bar.png
    ../znote/inputs/john-ehlers/tasc/2025-01-linear-predictive-filters-and-instantaneous-frequency/assets/figure-3-dominant-cycle.png
    ✓ • 0ms

## Assistant

I found the existing ANT study. I’ll check which version it plots against Ehlers’ two recipes.

## Activity

    Searched the web for site:traders.com Ehlers September 2016 "Measuring Market Cycles" autocorrelation periodogram EasyLanguage

## Activity

    Opened https://traders.com/files/Ehlers1609.html

## Activity

    $ other=../znote/inputs/john-ehlers/prepared-for-conversion/auto-correlation-periodogram; sed -n '18,222p' "$other/description.md"; cat notes/indicators/shared/data/ant-settings.json; rg --files go/indicators py/indicators zig/src/indicators rs/src/indicators | rg 'auto_?correlation_?periodogram' | rg -v 'testdata'
    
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
    go/indicators/johnehlers/autocorrelationperiodogram/output.go
    go/indicators/johnehlers/autocorrelationperiodogram/autocorrelationperiodogram.go
    go/indicators/johnehlers/autocorrelationperiodogram/autocorrelationperiodogram_test.go
    go/indicators/johnehlers/autocorrelationperiodogram/output_test.go
    go/indicators/johnehlers/autocorrelationperiodogram/params.go
    zig/src/indicators/john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.zig
    rs/src/indicators/john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.rs
    rs/src/indicators/john_ehlers/auto_correlation_periodogram/mod.rs
    py/indicators/john_ehlers/auto_correlation_periodogram/test_auto_correlation_periodogram.py
    py/indicators/john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.py
    py/indicators/john_ehlers/auto_correlation_periodogram/__init__.py
    py/indicators/john_ehlers/auto_correlation_periodogram/params.py
    py/indicators/john_ehlers/auto_correlation_periodogram/output.py
    ✓ • 0ms

## Activity

    Searched the web for "Measuring Market Cycles" John Ehlers traders.com September 2016 traders tips

## Activity

    Searched the web for site:wiley.com John Ehlers Cycle Analytics for Traders Chapter 8 Autocorrelation periodogram 2013 advanced trading 978

## Activity

    Opened https://traders.com/files/Ehlers1609.html

## Activity

    $ other=../znote/inputs/john-ehlers/prepared-for-conversion/auto-correlation-periodogram; sed -n '134,180p;223,504p' "$other/description.md"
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
    
    ✓ • 0ms

## Activity

    $ other=../znote/inputs/john-ehlers/prepared-for-conversion/auto-correlation-periodogram; sed -n '325,425p;505,582p;614,696p;756,812p' "$other/description.md"; src=../znote/inputs/john-ehlers; ls -l $src/tasc/2016-09-measuring-market-cycles/; rg -n '370|360\s*\*\s*N|0\.995|\.991|\.995|Listing 8-3|LISTING 8-3|DominantCycle|Enhance|HighestPwr' $src/{2013-cycle-analytics-for-traders/{ch8,ch11},tasc/2016-09-measuring-market-cycles/content}.md | head -75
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
    total 32
    drwxr-xr-x 2 dev dev  4096 May 26  2026 assets
    -rw-r--r-- 1 dev dev 23302 May 26  2026 content.md
    drwxr-xr-x 5 dev dev  4096 May 26  2026 tips
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:242:The autocorrelation periodogram is described with reference to the EasyLanguage code in Code Listing 8-3. The autocorrelation periodogram starts with the same code as in Code Listing 8-2. After declaring variables, prefiltering is accomplished by a 48-bar high-pass filter followed by a $10$-bar SuperSmoother described in Equation 3-3. The autocorrelation is accomplished for each value of lag using a textbook Pearson correlation approach.
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:250:In the next block of code a fast attack−slow decay automatic gain control (AGC) is used to normalize the spectral components and to develop the variance of the spectral power over time. The AGC concept was introduced in Chapter 5. If the current power is greater than the variable MaxPwr, then the variable MaxPwr is immediately set to the value of the current power. However, if the current power is less than MaxPwr, then the MaxPwr is allowed to decay to 0.991 of its previous value.
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:256:**Code Listing 8-3. Autocorrelation Periodogram EasyLanguage Code**
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:288:  DominantCycle(0),
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:341:    CosinePart[Period] = CosinePart[Period] + Corr[N]*Cosine(370*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:342:    SinePart[Period] = SinePart[Period] + Corr[N]*Sine(370*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:355:MaxPwr = .995*MaxPwr;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:373:If Sp <> 0 Then DominantCycle = Spx / Sp;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md:374:Plot2(DominantCycle, “DC”, RGB(0, 0, 255), 0, 2);
    ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/content.md:94:  EnhanceResolution(False);
    ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/content.md:122:  DominantCycle(0),
    ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/content.md:177:    CosinePart[Period] = CosinePart[Period] + Corr[N]*Cosine(360*N / Period);
    ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/content.md:178:    SinePart[Period] = SinePart[Period] + Corr[N]*Sine(360*N / Period);
    ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/content.md:201:If EnhanceResolution = True Then Begin
    ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/content.md:208:DominantCycle = 0;
    ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/content.md:222:If Sp <> 0 Then DominantCycle = Spx / Sp;
    ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/content.md:223:If Sp < .25 Then DominantCycle = DominantCycle[1];
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:63:  DominantCycle(0),
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:118:    CosinePart[Period] = CosinePart[Period] + Corr[N]*Cosine(360*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:119:    SinePart[Period] = SinePart[Period] + Corr[N]*Sine(360*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:131:MaxPwr = .991*MaxPwr;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:150:If Sp <> 0 Then DominantCycle = Spx / Sp;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:151:If DominantCycle < 10 Then DominantCycle = 10;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:152:If DominantCycle > 48 Then DominantCycle = 48;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:164:For count = 0 to IntPortion(DominantCycle / 2 - 1) Begin
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:223:  DominantCycle(0);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:275:    CosinePart[Period] = CosinePart[Period] + Corr[N]*Cosine(360*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:276:    SinePart[Period] = SinePart[Period] + Corr[N]*Sine(360*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:288:MaxPwr = .995*MaxPwr;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:307:If Sp <> 0 Then DominantCycle = Spx / Sp;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:308:If DominantCycle < 10 Then DominantCycle = 10;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:309:If DominantCycle > 48 Then DominantCycle = 48;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:323:For count = 0 to DominantCycle - 1 Begin
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:382:  DominantCycle(0);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:434:    CosinePart[Period] = CosinePart[Period] + Corr[N]*Cosine(360*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:435:    SinePart[Period] = SinePart[Period] + Corr[N]*Sine(360*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:447:MaxPwr = .991*MaxPwr[1];
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:466:If Sp <> 0 Then DominantCycle = Spx / Sp;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:467:If DominantCycle < 10 Then DominantCycle = 10;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:468:If DominantCycle > 48 Then DominantCycle = 48;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:484:For count = 0 to DominantCycle - 1 Begin;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:488:AvePrice = AvePrice / DominantCycle;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:491:For count = 0 to DominantCycle - 1 Begin;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:495:RMS = SquareRoot(RMS / DominantCycle);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:555:  DominantCycle(0);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:606:    CosinePart[Period] = CosinePart[Period] + Corr[N]*Cosine(360*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:607:    SinePart[Period] = SinePart[Period] + Corr[N]*Sine(360*N / Period);
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:619:MaxPwr = .995*MaxPwr;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:639:If Sp <> 0 Then DominantCycle = Spx / Sp;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:640:If DominantCycle < 10 Then DominantCycle = 10;
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:654:beta1 = Cosine(360 / (.9*DominantCycle));
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:655:gamma1 = 1 / Cosine(360*Bandwidth / (.9*DominantCycle));
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch11.md:662:Peak = .991*Peak[1];
    ✓ • 0ms

## Activity

    $ src=../znote/inputs/john-ehlers; head -30 $src/tasc/2016-09-measuring-market-cycles/content.md; sed -n '138,230p' $src/tasc/2016-09-measuring-market-cycles/content.md; rg -n '370|\.991|\.995|8-3|DominantCycle|Pwr\[Period\] \>=' $src/2013-cycle-analytics-for-traders/ch8.md; head -26 $src/2013-cycle-analytics-for-traders/toc.md; ls $src/tasc/2016-09-measuring-market-cycles/{,assets}; sed -n '763,815p' $src/prepared-for-conversion/auto-correlation-periodogram/description.md; rg -n '^#|370|\.995' readme/indicators/john-ehlers/auto-correlation-periodogram/investigation.md | head -40
    # Measuring Market Cycles
    
    - **Author:** John Ehlers
    - **Publication:** Technical Analysis of STOCKS & COMMODITIES, Volume 34, September 2016, pp. 11--16
    - **Article URL:** [Article PDF](https://technical.traders.com/archive/article.asp?file=\V34\C09\280EHLE.pdf)
    - **Traders' Tips URL:** [Traders' Tips, September 2016](https://www.traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html)
    
    ---
    
    If you haven't given much thought to why certain parameters are used in indicators, you may be interested to know that it has a lot to do with measured cycle periods. Here's how you can use these measured periods and apply them to your indicators.
    
    Why does the relative strength index (RSI) use 14 bars in its calculation? That was the question I asked when I first used technical analysis. The best answer my broker could give me was "because Welles Wilder says so." You have no idea how dissatisfying that answer is to an engineer! So I began my quest for a better explanation. I discovered that the correct answer to this question is about measuring the cycle periods that are obvious in the data, and then tuning indicators to the measured cycle periods. In this article, I will show you measured cycles in the equity indexes that occurred in 2015 and give some tips on how to use these measurements in your indicators. I'll also give some advice on how to measure the cycle periods yourself.
    
    ## It's No Easy Feat
    
    Even the most casual inspection of price charts makes it clear that there are cycles in the data. The problem is they are frustratingly difficult to measure because they are ephemeral. That is, the cycles come and go, and their periods are constantly changing. And to make things more complicated, market data is noisy, and a low signal-to-noise ratio can cause cycle measurements to be wildly inaccurate. In addition, the market data is fractal. You can look at a chart of daily data and then look at a chart of weekly data, and the charts basically look the same if the scales are removed. In other words, the amplitude of the cyclic swings scales in direct proportion to the cycle period. I call this effect *spectral dilation* because longer cycle periods have larger swings.
    
    Short-term measurement techniques such as the phase accumulator, dual differentiator, or homodyne attempt to measure the bar-to-bar phase shift and then infer the cycle period from these measurements because there are 360 degrees in one complete cycle period. So if the phase shift is 20 degrees between two bars, then the cycle period must be $360/20 = 18$ bars. All such techniques fail because the market data is so noisy.
    
    Averaging over a longer data length increases the signal-to-noise ratio. Thus, a longer sampling of data is required to make a valid cycle period measurement. Some digital signal processing (DSP) techniques, such as the Pisarenko harmonic decomposition or Goertzel algorithms, simply don't converge to a good solution because the market cycle period lengths are always changing. Fast Fourier and discrete Fourier transforms average the data and provide a measured result but because the data length used must be relatively short, the resolution is poor. Wavelets are another way to use a small amount of data to obtain a valid measurement, but their resolution is also poor.
    
    The real kicker is that none of the listed techniques or their cousins account for the effects of spectral dilation (that is, fractal nature) of market data, and therefore these techniques give answers that are skewed toward the longer cycle periods. I know of only two DSP techniques that consider all of the constraints and provide reasonable results. These are the autocorrelation periodogram and MESA.
    
    ## Autocorrelation Periodogram
    
    Just as the name implies, the autocorrelation periodogram is computed by first taking the autocorrelation of the market data and then taking a Fourier transform of the autocorrelation results. For the moment, consider the market data as a pure cycle. If the data is compared to itself a full cycle period back, the result would be a perfect correlation. If the data is compared to itself a half cycle period back, the result would be a perfect anticorrelation. Thus, the autocorrelation swings between the limits of $-1$ and $+1$, regardless of the length of the cycle period. This limited swing strips away all of the spectral dilation in the original market data while retaining its periodicity. Then, taking the Fourier transform of the autocorrelation function gives a true measure of the relative amplitude of all the cycle periods present in the data without bias. The EasyLanguage code to compute the autocorrelation periodogram and to display the spectral results is given in the sidebar "EasyLanguage Code For The Autocorrelation Periodogram" and is also available at http://traders.com/files/Ehlers1609.html.
    
    ## And Now MESA
    
    MESA is an acronym for maximum entropy spectral analysis and is a technique I developed more than 30 years ago. It is no longer a product I offer; rather, it is embedded into indicators I now use to make them adaptive to current market conditions.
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
      // Set the averaging length as M
      M = AvgLength;
      If AvgLength = 0 Then M = Lag;
      Sx = 0;
      Sy = 0;
      Sxx = 0;
      Syy = 0;
      Sxy = 0;
      For count = 0 to M - 1 Begin
        X = Filt[count];
        Y = Filt[Lag + count];
        Sx = Sx + X;
        Sy = Sy + Y;
        Sxx = Sxx + X*X;
        Sxy = Sxy + X*Y;
        Syy = Syy + Y*Y;
      End;
      If (M*Sxx - Sx*Sx)*(M*Syy - Sy*Sy) > 0 Then
        Corr[Lag] = (M*Sxy - Sx*Sy) / SquareRoot((M*Sxx - Sx*Sx)*(M*Syy - Sy*Sy));
    End;
    
    // Compute the Fourier Transform for each Correlation
    For Period = 8 to 48 Begin
      CosinePart[Period] = 0;
      SinePart[Period] = 0;
      For N = 3 to 48 Begin
        CosinePart[Period] = CosinePart[Period] + Corr[N]*Cosine(360*N / Period);
        SinePart[Period] = SinePart[Period] + Corr[N]*Sine(360*N / Period);
      End;
      SqSum[Period] = CosinePart[Period]*CosinePart[Period] + SinePart[Period]*SinePart[Period];
    End;
    
    For Period = 8 to 48 Begin
      R[Period, 2] = R[Period, 1];
      R[Period, 1] = .2*SqSum[Period]*SqSum[Period] + .8*R[Period, 2];
    End;
    
    // Find Maximum Power Level for Normalization
    MaxPwr = 0;
    For Period = 8 to 48 Begin
      If R[Period, 1] > MaxPwr Then MaxPwr = R[Period, 1];
    End;
    
    For Period = 8 to 48 Begin
      Pwr[Period] = R[Period, 1] / MaxPwr;
    End;
    
    // Optionally increase Display Resolution by raising the NormPwr to a higher
    // mathematical power (since the maximum amplitude is unity, cubing all
    // amplitudes further reduces the smaller ones).
    If EnhanceResolution = True Then Begin
      For Period = 8 to 48 Begin
        Pwr[Period] = Power(Pwr[Period], 3);
      End;
    End;
    
    // Compute the dominant cycle using the CG of the spectrum
    DominantCycle = 0;
    PeakPwr = 0;
    For Period = 8 to 48 Begin
      If Pwr[Period] > PeakPwr Then PeakPwr = Pwr[Period];
    End;
    
    Spx = 0;
    Sp = 0;
    For Period = 8 to 48 Begin
      If PeakPwr >= .25 and Pwr[Period] >= .25 Then Begin
        Spx = Spx + Period*Pwr[Period];
        Sp = Sp + Pwr[Period];
      End;
    End;
    If Sp <> 0 Then DominantCycle = Spx / Sp;
    If Sp < .25 Then DominantCycle = DominantCycle[1];
    
    // Plot as a Heatmap
    Color3 = 0;
    For Period = 8 to 48 Begin
      If Pwr[Period] > .5 Then Begin
        Color1 = 255;
        Color2 = 255*(2*Pwr[Period] - 1);
    242:The autocorrelation periodogram is described with reference to the EasyLanguage code in Code Listing 8-3. The autocorrelation periodogram starts with the same code as in Code Listing 8-2. After declaring variables, prefiltering is accomplished by a 48-bar high-pass filter followed by a $10$-bar SuperSmoother described in Equation 3-3. The autocorrelation is accomplished for each value of lag using a textbook Pearson correlation approach.
    250:In the next block of code a fast attack−slow decay automatic gain control (AGC) is used to normalize the spectral components and to develop the variance of the spectral power over time. The AGC concept was introduced in Chapter 5. If the current power is greater than the variable MaxPwr, then the variable MaxPwr is immediately set to the value of the current power. However, if the current power is less than MaxPwr, then the MaxPwr is allowed to decay to 0.991 of its previous value.
    256:**Code Listing 8-3. Autocorrelation Periodogram EasyLanguage Code**
    288:  DominantCycle(0),
    341:    CosinePart[Period] = CosinePart[Period] + Corr[N]*Cosine(370*N / Period);
    342:    SinePart[Period] = SinePart[Period] + Corr[N]*Sine(370*N / Period);
    355:MaxPwr = .995*MaxPwr;
    373:If Sp <> 0 Then DominantCycle = Spx / Sp;
    374:Plot2(DominantCycle, “DC”, RGB(0, 0, 255), 0, 2);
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
    ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/:
    assets
    content.md
    tips
    
    ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/assets:
    figure-01.png
    figure-02.png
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
    1:# Autocorrelation periodogram: source and implementation investigation
    17:## Sources examined
    46:## Article versus book Listing 8-3
    57:| Fourier angles | `360*N/Period` degrees | Local Listing 8-3 says `370*N/Period` degrees |
    59:| Normalization denominator | Maximum of the current smoothed spectrum; reset every bar | Maximum of current spectrum and `0.995*previous_maximum` |
    82:## Mathematical differences
    143:$A_t=\max(0.995 A_{t-1},\max_p R_t(p))$. In either case the
    159:## Book anomalies and precision policy
    161:- **`370` in the Fourier basis:** Chapter 11 repeatedly uses `360`, as does the
    162:  2016 article. A complete turn is $2\pi$, and literal `370` shifts the frequency
    163:  represented by a period label by a factor of $370/360$. This is strong evidence
    167:  Listing 8-3 says `0.995`. Chapter 11 contains examples using each value.
    168:  A Listing 8-3 profile should use `0.995`. This is an algorithm setting, not a
    180:## Audit of the copied indicators
    182:### AutoCorrelationIndicator versus Listing 8-2
    209:### AutoCorrelationPeriodogram versus Listing 8-3
    213:spectral squaring, EMA coefficient 0.2, and AGC decay 0.995.
    218:  local Listing 8-3's `370` degrees.
    244:## Numerical investigation
    265:$2\pi$ basis and code decay 0.995. Internal filtering, correlations, EMA, AGC,
    284:- Maximum corrected-book versus literal-370-book difference: approximately
    296:## Traders' Tips are not interchangeable numeric references
    317:  article and includes integer expressions such as `370/180` in its angle
    325:## Recommendation for the next phase
    358:## Bibliography
    ✓ • 0ms

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html

## Activity

    Searched the web for Ehlers Cycle Analytics for Traders autocorrelation chapter John Wiley 2013 site:wiley.com

## Activity

    Opened https://traders.com/files/Ehlers1609.html

## Activity

    $ ts=ts/indicators/john-ehlers/auto-correlation-periodogram; cat $ts/{params,output}.ts; rg -n 'source|Period|Length|primed|e-1|NaN|dominant|enhance|0\.995|0\.25|0\.5|0\.2|corr\[' $ts/auto-correlation-periodogram.ts | head -120; rg 'it\(|describe\(' $ts/*.spec.ts; study=notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html; rg -n 'autoCorrelationPeriodogram|"spectrum"|"data":|"key":"ant"|ANT@' "$study" | cut -c1-240 | head -30; cat notes/indicators/shared/skills/indicator-essay/recipes/{linear-period-sweep,three-sinusoids}.json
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
    30:    AutoCorrelationPeriodogramParams,
    31:    AutoCorrelationPeriodogramSource,
    32:    autoCorrelationPeriodogramDominantCycleMnemonic,
    33:    autoCorrelationPeriodogramMnemonic,
    35:    resolveMinPeriod,
    39:    AutoCorrelationPeriodogramParams,
    40:    AutoCorrelationPeriodogramSource,
    41:    autoCorrelationPeriodogramDominantCycleMnemonic,
    42:    autoCorrelationPeriodogramMnemonic,
    50:const POWER_SMOOTHING = 0.2;
    52:const BOOK_AGC_DECAY = 0.995;
    53:const ARTICLE_THRESHOLD = 0.25;
    54:const BOOK_THRESHOLD = 0.5;
    57:    'source',
    58:    'minPeriod',
    59:    'maxPeriod',
    60:    'averagingLength',
    61:    'enhanceResolution',
    67:export interface PeriodogramOutput {
    69:    readonly dominantCycle: number;
    72:export interface PeriodogramState {
    81:export interface ResolvedAutoCorrelationPeriodogramParams {
    82:    readonly source: AutoCorrelationPeriodogramSource;
    83:    readonly minPeriod: number;
    84:    readonly maxPeriod: number;
    85:    readonly averagingLength: number;
    86:    readonly enhanceResolution: boolean;
    89:function validateSource(value: unknown): AutoCorrelationPeriodogramSource {
    90:    if (value === AutoCorrelationPeriodogramSource.Article) {
    91:        return AutoCorrelationPeriodogramSource.Article;
    93:    if (value === AutoCorrelationPeriodogramSource.Book) {
    94:        return AutoCorrelationPeriodogramSource.Book;
    96:    throw new Error('source must be "article" or "book"');
    117:    if (!Number.isFinite(value) && !Number.isNaN(value)) {
    118:        throw new Error('sample must be finite or NaN (skipped)');
    123:/** Ehlers' Autocorrelation Periodogram indicator with dominant cycle estimation. */
    124:export class AutoCorrelationPeriodogram implements Indicator {
    125:    public readonly parameters: ResolvedAutoCorrelationPeriodogramParams;
    132:    private readonly historyLength: number;
    153:    private dominant = 0.0;
    155:    private lastOutput!: PeriodogramOutput;
    157:    public static default(): AutoCorrelationPeriodogram {
    158:        return new AutoCorrelationPeriodogram(defaultParams());
    162:        params?: AutoCorrelationPeriodogramParams,
    163:    ): AutoCorrelationPeriodogram {
    164:        return new AutoCorrelationPeriodogram(params);
    167:    public constructor(params?: AutoCorrelationPeriodogramParams) {
    182:        const source = validateSource(
    183:            params?.source ?? AutoCorrelationPeriodogramSource.Article,
    185:        if (params?.minPeriod !== undefined) {
    186:            validateInteger(params.minPeriod, 'minPeriod');
    188:        const minPeriod = validateInteger(
    189:            resolveMinPeriod(source, params?.minPeriod),
    190:            'minPeriod',
    192:        const maxPeriod = validateInteger(params?.maxPeriod ?? 48, 'maxPeriod');
    193:        const averagingLength = validateInteger(
    194:            params?.averagingLength ?? 3,
    195:            'averagingLength',
    197:        const enhanceResolution = validateBoolean(
    198:            params?.enhanceResolution ?? false,
    199:            'enhanceResolution',
    202:        if (minPeriod < 3) {
    203:            throw new Error('minPeriod must be at least 3');
    205:        if (maxPeriod < 5 || maxPeriod <= minPeriod) {
    206:            throw new Error('maxPeriod must be at least 5 and greater than minPeriod');
    208:        if (averagingLength !== 0 && averagingLength < 2) {
    209:            throw new Error('averagingLength must be 0 or at least 2');
    229:        if (source === AutoCorrelationPeriodogramSource.Article) {
    230:            const theta = TWO_PI / maxPeriod;
    232:            hp0 = 0.5 * (1.0 + pole);
    236:            const theta = (INVERSE_SQRT_TWO * TWO_PI) / maxPeriod;
    244:        const decay = Math.exp((-SQRT_TWO * Math.PI) / minPeriod);
    245:        const ss2 = 2.0 * decay * Math.cos((SQRT_TWO * Math.PI) / minPeriod);
    267:            source,
    268:            minPeriod,
    269:            maxPeriod,
    270:            averagingLength,
    271:            enhanceResolution,
    274:        const effectiveMaxWindow = averagingLength === 0 ? maxPeriod : averagingLength;
    275:        this.historyLength = Math.max(3, maxPeriod + effectiveMaxWindow);
    276:        this.binCount = maxPeriod - minPeriod + 1;
    280:            const period = minPeriod + binIndex;
    283:            for (let lag = DFT_LAG_START; lag <= maxPeriod; lag++) {
    296:        const resolvedParams: AutoCorrelationPeriodogramParams = {
    297:            source,
    298:            minPeriod,
    299:            maxPeriod,
    300:            averagingLength,
    301:            enhanceResolution,
    306:        this.mnemonicValue = autoCorrelationPeriodogramMnemonic(resolvedParams);
    308:        this.mnemonicDC = autoCorrelationPeriodogramDominantCycleMnemonic(resolvedParams);
    309:        this.descriptionDC = `Autocorrelation periodogram dominant cycle ${this.mnemonicDC}`;
    314:    public get minPeriod(): number {
    315:        return this.parameters.minPeriod;
    318:    public get maxPeriod(): number {
    319:        return this.parameters.maxPeriod;
    323:        return this.historyLength - 1;
    330:    public get state(): PeriodogramState {
    337:            internalDominantCycle: this.dominant,
    341:    public get output(): PeriodogramOutput {
    351:        this.filtered = new Array<number>(this.historyLength).fill(0.0);
    352:        this.correlations = new Array<number>(this.parameters.maxPeriod + 1).fill(0.0);
    355:        this.dominant = 0.0;
    358:            heatmap: Heatmap.newEmptyHeatmap(new Date(0), this.minPeriod, this.maxPeriod, 1.0),
    359:            dominantCycle: Number.NaN,
    364:        return this.count >= this.historyLength;
    369:            IndicatorIdentifier.AutoCorrelationPeriodogram,
    379:    public update(sample: number, time: Date = new Date(0)): PeriodogramOutput {
    382:        const isBook = configuration.source === AutoCorrelationPeriodogramSource.Book;
    384:        if (Number.isNaN(price)) {
    388:                    configuration.minPeriod,
    389:                    configuration.maxPeriod,
    392:                dominantCycle: Number.NaN,
    409:        const nextFiltered = new Array<number>(this.historyLength);
    411:        for (let index = 1; index < this.historyLength; index++) {
    416:        for (let lag = 0; lag <= configuration.maxPeriod; lag++) {
    418:                configuration.averagingLength !== 0 ? configuration.averagingLength : lag;
    455:        const lagSpan = configuration.maxPeriod - DFT_LAG_START + 1;
    487:            !isBook && configuration.enhanceResolution
    502:                spx += (configuration.minPeriod + binIndex) * weight;
    describe('AutoCorrelationPeriodogram', () => {
        it('matches all 64 reference fixtures', () => {
        it('matches independent degree-based source transcription across all 64 cases', () => {
        it('preserves enhancement placement and book centroid hold', () => {
        it('handles zero power, sine peak at 20, skipped NaN, overflow atomicity, and reset', () => {
        it('validates metadata, mnemonics, entity updates, factory, and invalid params', () => {
    6037:loadFile({"description":"Auto Correlation Periodogram","series":{"ant":{"type":"trade","mnemonic":"ANT@NASDAQ-GS, US03703U1079, 1min","description":"Anthropic, PBC Class A Common Stock, 1 minute closing price, including global session"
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
    ✓ • 0ms

## Activity

    $ node - <<'NODE'
        const text=require('fs').readFileSync('notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html','utf8').split('\n').find(line=>line.startsWith('loadFile({')); console.log(text.slice(-280)); const doc=JSON.parse(text.slice(9,text.lastIndexOf('}')+1)); console.log(Object.keys(doc),Object.keys(doc.series)); for(const [key,series] of Object.entries(doc.series)){console.log(key, Object.keys(series), JSON.stringify(series).slice(0,445));}
        NODE
        rg -n 'Params|AveragingLength|MaxPeriod|MinPeriod|Default' go/indicators/johnehlers/autocorrelationperiodogram/params.go; rg -n 'historyLength|[cC]ount|[pP]ower|[sS]p[xX]? |[cC]orr\[|[dD]ominant|[eE]nhance|AveragingLength|NaN' go/indicators/johnehlers/autocorrelationperiodogram/autocorrelationperiodogram.go | tail -88; rg -n 'autoCorrelationPeriodogram|AutoCorrelationPeriodogram' {go,ts}/indicators/{core,factory} -g '*{identifier,descriptor,factory}*' | head -25
    rmat":",.2f","valueMarginPercentageFactor":0.05},"selection":{"from":"2026-12-11 09:15","to":"2026-12-11 16:15"},"timeAnnotationFormat":"%Y-%m-%d %H:%M","timeTicksFormat":"%Y-%m-%d","volumeInPricePane":true,"volumeLogScale":true,"width":"100%","widthMin":600}, 'embedded layout');
    [stdin]:1
    const text=require('fs').readFileSync('notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html','utf8').split('\n').find(line=>line.startsWith('loadFile({')); console.log(text.slice(-280)); const doc=JSON.parse(text.slice(9,text.lastIndexOf('}')+1)); console.log(Object.keys(doc),Object.keys(doc.series)); for(const [key,series] of Object.entries(doc.series)){console.log(key, Object.keys(series), JSON.stringify(series).slice(0,445));}
                                                                                                                                                                                                                                                                                                                     ^
    
    TypeError: Cannot convert undefined or null to object
        at Object.keys (<anonymous>)
        at [stdin]:1:306
        at runScriptInThisContext (node:internal/vm:219:10)
        at node:internal/process/execution:485:12
        at [stdin]-wrapper:6:24
        at runScriptInContext (node:internal/process/execution:483:60)
        at evalFunction (node:internal/process/execution:317:30)
        at evalTypeScript (node:internal/process/execution:329:3)
        at node:internal/main/eval_stdin:51:5
        at Socket.<anonymous> (node:internal/process/execution:239:5)
    
    Node.js v26.13.0
    72:// Params describes parameters to create an instance of AutoCorrelationPeriodogram.
    74:// MinPeriod == 0 selects the profile default (8 for Article, 10 for Book).
    75:// AveragingLength == 0 selects lag-dependent Pearson windows (M = lag); use
    76:// [DefaultParams] to obtain the default 3-sample window and MaxPeriod = 48.
    77:type Params struct {
    81:    // MinPeriod is the shortest spectrum bin and SuperSmoother cutoff in bars (>= 3).
    83:    MinPeriod int `json:"minPeriod"`
    85:    // MaxPeriod is the longest spectrum bin, high-pass cutoff, and largest lag (>= 5, > MinPeriod). Default: 48.
    86:    MaxPeriod int `json:"maxPeriod"`
    88:    // AveragingLength is the Pearson window length: 0 for lag-dependent (M = lag) or >= 2. Default: 3.
    89:    AveragingLength int `json:"averagingLength"`
    91:    // EnhanceResolution cubes normalized power before centroid in Article mode or squares display power after centroid in Book mode. Default: false.
    95:    // If zero, DefaultBarComponent (Close) is used and omitted from the mnemonic.
    99:    // If zero, DefaultQuoteComponent (Mid) is used and omitted from the mnemonic.
    103:    // If zero, DefaultTradeComponent (Price) is used and omitted from the mnemonic.
    107:// DefaultParams returns a [Params] value populated with Ehlers' 2016 article defaults.
    109:// MinPeriod is left at 0 so that overriding Source to [Book] automatically resolves MinPeriod to 10.
    110:func DefaultParams() *Params {
    111:    return &Params{
    113:        MinPeriod:         0,
    114:        MaxPeriod:         48,
    115:        AveragingLength:   3,
    120:func resolveMinPeriod(source Source, minPeriod int) int {
    130:func formatMnemonic(prefix string, includeBookEnhance bool, params Params) string {
    133:        barComp = entities.DefaultBarComponent
    136:        quoteComp = entities.DefaultQuoteComponent
    139:        tradeComp = entities.DefaultTradeComponent
    142:    resolvedMin := resolveMinPeriod(params.Source, params.MinPeriod)
    154:        params.MaxPeriod,
    155:        params.AveragingLength,
    163:func (p Params) Mnemonic() string {
    168:func (p Params) DominantCycleMnemonic() string {
    2:// Periodogram with dominant cycle estimation.
    27:    powerSmoothing   = 0.2
    28:    powerRetention   = 0.8
    34:// PeriodogramOutput holds one heatmap column and the real-valued dominant cycle period in bars.
    37:    DominantCycle float64
    45:    SmoothedPower         []float64
    47:    InternalDominantCycle float64
    50:// AutoCorrelationPeriodogram implements Ehlers' Autocorrelation Periodogram with dominant cycle.
    64:    historyLength int
    65:    binCount      int
    75:    power         []float64
    77:    dominant      float64
    78:    hasDominant   bool
    118:    if cfg.AveragingLength < 0 || cfg.AveragingLength == 1 {
    145:        math.IsNaN(hp0) || math.IsInf(hp0, 0) || math.IsNaN(hp1) || math.IsInf(hp1, 0) ||
    146:        math.IsNaN(hp2) || math.IsInf(hp2, 0) || math.IsNaN(ss1) || math.IsInf(ss1, 0) ||
    147:        math.IsNaN(ss2) || math.IsInf(ss2, 0) || math.IsNaN(ss3) || math.IsInf(ss3, 0) {
    176:    effectiveMaxWindow := cfg.AveragingLength
    180:    historyLength := max(3, cfg.MaxPeriod+effectiveMaxWindow)
    181:    binCount := cfg.MaxPeriod - cfg.MinPeriod + 1
    184:    cosines := make([][]float64, binCount)
    185:    sines := make([][]float64, binCount)
    186:    for binIndex := range binCount {
    201:    mnemonicDC := cfg.DominantCycleMnemonic()
    208:        descriptionDC: "Autocorrelation periodogram dominant cycle " + mnemonicDC,
    215:        historyLength: historyLength,
    216:        binCount:      binCount,
    233:    s.filtered = make([]float64, s.historyLength)
    235:    s.power = make([]float64, s.binCount)
    237:    s.dominant = 0
    238:    s.hasDominant = false
    241:        DominantCycle: math.NaN(),
    259:// WarmupBars returns the number of leading unavailable samples (historyLength - 1).
    261:    return s.historyLength - 1
    275:    return s.samplesSeen >= s.historyLength
    286:        SmoothedPower:         slices.Clone(s.power),
    288:        InternalDominantCycle: s.dominant,
    309:        DominantCycle: s.lastOutput.DominantCycle,
    327:    return !math.IsNaN(value) && !math.IsInf(value, 0)
    335:    if math.IsNaN(sample) {
    338:            DominantCycle: math.NaN(),
    342:        return PeriodogramOutput{}, errors.New("sample must be finite or NaN (skipped)")
    356:    nextFiltered := make([]float64, s.historyLength)
    358:    copy(nextFiltered[1:], s.filtered[:s.historyLength-1])
    362:        windowLen := s.params.AveragingLength
    367:        for count := range windowLen {
    368:            x := nextFiltered[count]
    369:            y := nextFiltered[lag+count]
    390:    nextPower := make([]float64, s.binCount)
    392:    for binIndex := range s.binCount {
    402:        smoothed := powerSmoothing*squaredSum*squaredSum + powerRetention*s.power[binIndex]
    406:        nextPower[binIndex] = smoothed
    413:    for _, powerValue := range nextPower {
    414:        if powerValue > maximum {
    415:            maximum = powerValue
    419:    normalized := make([]float64, s.binCount)
    421:        for binIndex, powerValue := range nextPower {
    422:            normalized[binIndex] = powerValue / maximum
    427:    if s.params.Source == Article && s.params.EnhanceResolution {
    428:        weights = make([]float64, s.binCount)
    439:    var sp, spx float64
    442:            spx += float64(s.params.MinPeriod+binIndex) * weight
    443:            sp += weight
    447:    dominant := s.dominant
    448:    hasDominant := s.hasDominant
    449:    if sp != 0.0 && (s.params.Source == Book || sp >= articleThreshold) {
    450:        dominant = spx / sp
    451:        hasDominant = true
    453:    if !isFiniteFloat(dominant) {
    454:        return PeriodogramOutput{}, errors.New("dominant-cycle arithmetic overflowed")
    458:    if s.params.Source == Book && s.params.EnhanceResolution {
    468:    s.power = nextPower
    470:    s.dominant = dominant
    471:    s.hasDominant = hasDominant
    475:    if s.samplesSeen >= s.historyLength {
    486:        dominantOut := math.NaN()
    487:        if hasDominant {
    488:            dominantOut = dominant
    500:            DominantCycle: dominantOut,
    512:            DominantCycle: dominantOut,
    517:            DominantCycle: math.NaN(),
    526:// Update feeds the next sample and returns PeriodogramOutput, panicking on non-NaN invalid/overflowing input.
    538:        entities.Scalar{Time: t, Value: result.DominantCycle},
    ts/indicators/factory/factory.ts:153:import { AutoCorrelationPeriodogram } from '../john-ehlers/auto-correlation-periodogram/auto-correlation-periodogram.js';
    ts/indicators/factory/factory.ts:621:        case IndicatorIdentifier.AutoCorrelationPeriodogram:
    ts/indicators/factory/factory.ts:622:            if (isEmpty(p)) return AutoCorrelationPeriodogram.default();
    ts/indicators/factory/factory.ts:623:            return AutoCorrelationPeriodogram.fromParams(p as any);
    go/indicators/factory/factory_test.go:167:func TestFactoryAutoCorrelationPeriodogram(t *testing.T) {
    go/indicators/factory/factory_test.go:170:    defaultIndicator, err := factory.New(core.AutoCorrelationPeriodogram, "{}")
    go/indicators/factory/factory_test.go:184:    bookDefaultIndicator, err := factory.New(core.AutoCorrelationPeriodogram, `{"source": "book", "enhanceResolution": true}`)
    go/indicators/factory/factory_test.go:196:        core.AutoCorrelationPeriodogram,
    go/indicators/factory/factory_test.go:229:        if _, err := factory.New(core.AutoCorrelationPeriodogram, payload); err == nil {
    go/indicators/factory/factory.go:730:    case core.AutoCorrelationPeriodogram:
    go/indicators/factory/factory.go:732:            return autocorrelationperiodogram.NewAutoCorrelationPeriodogramDefault()
    go/indicators/factory/factory.go:753:        return autocorrelationperiodogram.NewAutoCorrelationPeriodogramParams(p)
    go/indicators/core/identifier_test.go:49:        {AutoCorrelationPeriodogram, autoCorrelationPeriodogram},
    go/indicators/core/identifier_test.go:302:        {AutoCorrelationPeriodogram, true},
    go/indicators/core/identifier_test.go:559:        {AutoCorrelationPeriodogram, dqs + autoCorrelationPeriodogram + dqs, true},
    go/indicators/core/identifier_test.go:829:        {AutoCorrelationPeriodogram, dqs + autoCorrelationPeriodogram + dqs, true},
    go/indicators/core/identifier.go:106:    // AutoCorrelationPeriodogram identifies the Autocorrelation Periodogram (acp)
    go/indicators/core/identifier.go:109:    AutoCorrelationPeriodogram
    go/indicators/core/identifier.go:758:    autoCorrelationPeriodogram                     = "autoCorrelationPeriodogram"
    go/indicators/core/identifier.go:1043:    case AutoCorrelationPeriodogram:
    go/indicators/core/identifier.go:1044:        return autoCorrelationPeriodogram
    go/indicators/core/identifier.go:1536:    case autoCorrelationPeriodogram:
    go/indicators/core/identifier.go:1537:        *i = AutoCorrelationPeriodogram
    go/indicators/core/descriptors.go:185:    AutoCorrelationPeriodogram: {
    go/indicators/core/descriptors.go:186:        Identifier: AutoCorrelationPeriodogram, Family: "John Ehlers",
    ✓ • 0ms

## Activity

    $ node - <<'NODE'
        const text=require('fs').readFileSync('notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html','utf8').split('\n').find(line=>line.startsWith('loadFile({')); const doc=JSON.parse(text.slice(9,text.lastIndexOf('}')+1));console.log(Object.keys(doc),JSON.stringify(doc).slice(0,600));
        NODE
        for file in {py,rs/src,zig/src}/indicators/john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.*; do echo "$file"; rg -n 'history_length|history_len|has_dominant|enhance_resolution|AGC_DECAY|agc_decay|threshold|THRESHOLD|smoothed =|smoothed:|is_nan\(|isNan\(|isnan\(|^test |fn test_' "$file" | head -49; done; cat notes/indicators/shared/skills/indicator-essay/references/synthetic-data.md | head -55
    [
      'axisLeft',
      'axisRight',
      'crosshair',
      'description',
      'indicatorPanes',
      'margin',
      'nav',
      'navigationPane',
      'pricePane',
      'selection',
      'timeAnnotationFormat',
      'timeTicksFormat',
      'volumeInPricePane',
      'volumeLogScale',
      'width',
      'widthMin'
    ] {"axisLeft":true,"axisRight":false,"crosshair":true,"description":"Auto Correlation Periodogram","indicatorPanes":[{"heatmap":{"gradient":["#120006","#3d0012","#72001d","#a9002b","#d4003d","#f0004f","#ff5270","#fbe4cf"],"invertGradient":false,"series":"acp-3-48-3-enh"},"height":120,"lines":[{"color":"#FFFFFF","interpolation":"cardinal","series":"acp-dc-3-48-3-enh","width":0.5}],"valueFormat":",.0f","valueMarginPercentageFactor":0.05}],"margin":{"bottom":5,"left":0,"right":35,"top":5},"nav":true,"navigationPane":{"hasArea":true,"hasLine":false,"hasTimeAxis":true,"height":30},"pricePane":{"annot
    py/indicators/john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.py
    49:BOOK_AGC_DECAY = 0.995
    50:ARTICLE_THRESHOLD = 0.25
    51:BOOK_THRESHOLD = 0.5
    121:        if not isinstance(configuration.enhance_resolution, bool):
    122:            raise ValueError("enhance_resolution must be a boolean")
    192:            enhance_resolution=configuration.enhance_resolution,
    198:        self._history_length: int = max(3, last_period + (averaging or last_period))
    237:        self._has_dominant: bool = False
    274:        return self._history_length - 1
    297:        self._filtered = [0.0] * self._history_length
    302:        self._has_dominant = False
    318:        return self._samples_seen >= self._history_length
    343:        enhance = self._parameters.enhance_resolution
    345:        if math.isnan(price):
    406:            smoothed = (
    414:        maximum = BOOK_AGC_DECAY * self._maximum if is_book else 0.0
    428:        threshold = BOOK_THRESHOLD if is_book else ARTICLE_THRESHOLD
    433:            if weight >= threshold and (is_book or peak >= ARTICLE_THRESHOLD):
    438:        has_dominant = self._has_dominant
    439:        if sp != 0.0 and (is_book or sp >= ARTICLE_THRESHOLD):
    441:            has_dominant = True
    456:        self._has_dominant = has_dominant
    470:            public_dominant = dominant if has_dominant else math.nan
    rs/src/indicators/john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.rs
    30:const BOOK_AGC_DECAY: f64 = 0.995;
    31:const ARTICLE_THRESHOLD: f64 = 0.25;
    32:const BOOK_THRESHOLD: f64 = 0.5;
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
    457:        self.history_length - 1
    494:        self.has_dominant = false;
    516:        if sample.is_nan() {
    538:        let mut next_filtered = Vec::with_capacity(self.history_length);
    540:        next_filtered.extend_from_slice(&self.filtered[..self.history_length - 1]);
    593:            let smoothed =
    602:            BOOK_AGC_DECAY * self.maximum
    623:        let weights: Vec<f64> = if !is_book && self.resolved.enhance_resolution {
    632:        let threshold = if is_book {
    633:            BOOK_THRESHOLD
    635:            ARTICLE_THRESHOLD
    647:            if weight >= threshold && (is_book || peak >= ARTICLE_THRESHOLD) {
    655:        let mut has_dominant = self.has_dominant;
    656:        if sp != 0.0 && (is_book || sp >= ARTICLE_THRESHOLD) {
    658:            has_dominant = true;
    664:        let display_values: Vec<f64> = if is_book && self.resolved.enhance_resolution {
    682:        self.has_dominant = has_dominant;
    685:        let current_output = if self.sample_count >= self.history_length {
    698:                dominant_cycle: if has_dominant { dominant } else { f64::NAN },
    728:        self.sample_count >= self.history_length
    772:        if expected.is_nan() {
    774:                actual.is_nan(),
    780:            !actual.is_nan(),
    807:        let mut has_dominant = false;
    900:            let weights: Vec<f64> = if !is_book && params.enhance_resolution {
    926:                has_dominant = true;
    930:            let display = if is_book && params.enhance_resolution {
    935:            records.push((display, dominant, has_dominant));
    942:    fn test_all_64_reference_cases_and_degree_oracle() {
    959:                    enhance_resolution: false,
    974:                    enhance_resolution: true,
    989:                    enhance_resolution: false,
    1004:                    enhance_resolution: true,
    1019:                    enhance_resolution: false,
    zig/src/indicators/john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.zig
    32:const book_agc_decay: f64 = 0.995;
    33:const article_threshold: f64 = 0.25;
    34:const book_threshold: f64 = 0.5;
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
    456:        return self.history_length - 1;
    486:        if (math.isNan(sample)) {
    509:            self.next_filtered[1..self.history_length],
    510:            self.filtered[0 .. self.history_length - 1],
    563:            const smoothed = power_smoothing * squared_sum * squared_sum +
    571:        var maximum: f64 = if (is_book) book_agc_decay * self.maximum else 0.0;
    584:        if (!is_book and self.resolved.enhance_resolution) {
    593:        const threshold = if (is_book) book_threshold else article_threshold;
    603:            if (weight >= threshold and (is_book or peak >= article_threshold)) {
    611:        var has_dominant = self.has_dominant;
    612:        if (sp != 0.0 and (is_book or sp >= article_threshold)) {
    614:            has_dominant = true;
    621:        if (is_book and self.resolved.enhance_resolution) {
    639:        self.has_dominant = has_dominant;
    642:        const current_output: PeriodogramOutput = if (self.sample_count >= self.history_length) blk: {
    652:                .dominant_cycle = if (has_dominant) dominant else math.nan(f64),
    695:        return self.sample_count >= self.history_length;
    732:    if (math.isNan(expected)) {
    733:        try testing.expect(math.isNan(actual));
    751:    has_dominant: bool = false,
    846:            weights[bin_index] = if (!book and self.resolved.enhance_resolution)
    868:            self.has_dominant = true;
    872:            display_out[bin_index] = if (book and self.resolved.enhance_resolution)
    883:            .public_dc = if (self.has_dominant) self.dominant else math.nan(f64),
    925:                try testing.expect(math.isNan(cell));
    927:            try testing.expect(math.isNan(current.heatmap.value_min));
    928:            try testing.expect(math.isNan(current.heatmap.value_max));
    929:            try testing.expect(math.isNan(current.dominant_cycle));
    930:            try testing.expect(math.isNan(expected_min[bar_index]));
    931:            try testing.expect(math.isNan(expected_max[bar_index]));
    932:            try testing.expect(math.isNan(expected_dc[bar_index]));
    949:test "AutoCorrelationPeriodogram matches all 64 reference cases and degree-based oracle" {
    957:            .{ .source = .article, .min_period = 8, .max_period = 24, .averaging_length = 0, .enhance_resolution = false },
    971:            .{ .source = .article, .min_period = 8, .max_period = 24, .averaging_length = 0, .enhance_resolution = true },
    985:            .{ .source = .article, .min_period = 8, .max_period = 24, .averaging_length = 3, .enhance_resolution = false },
    # Synthetic data: an input with a known answer
    
    Use a controlled input to distinguish mechanisms that look alike on prices. State the hypothesis, known input, parameter held constant and measurable discrepancy. Count in samples. Dates in these examples are synthetic labels; they do not identify observed markets.
    
    ## Generate a reproducible CSV
    
    The [Node helper](../scripts/generate-synthetic.cjs) calls the same `generateDataset` and `formatCsv` functions as `notes/indicators/shared/synthetic-data.html`, via `shared/generators.js`. No npm dependencies. Use an existing identical dataset if available. Put reusable inputs under `shared/data/` only when first needed, with `NAME-settings.json` beside `NAME.csv`. Put a one-off recipe and CSV in the indicator's `assets/`; keep the exact recipe or its relative path and generation command. Don't overwrite a shared fixture to suit one figure.
    
    ```sh
    shared=notes/indicators/shared
    skill=$shared/skills/indicator-essay
    node "$skill/scripts/generate-synthetic.cjs" "$skill/recipes/step-up.json" "$shared/data/step-up.csv"
    ```
    
    Example `step-up-settings.json` alongside that CSV:
    
    ```json
    {
      "data": { "file": "./step-up.csv", "type": "scalar", "key": "step", "mnemonic": "100 to 110", "delimiter": ";", "hasHeader": false },
      "layout": { "nav": false, "volumeInPricePane": false, "interpolation": "linear", "margin": { "right": 36 } }
    }
    ```
    
    In `s02.json` replace the market include with `../../../shared/data/step-up-settings.json`. Remove market-only overrides (including intraday ticks). For local data supply `data` directly with `file: "./NAME.csv"`. Use the [study workflow](indicator-study.md) for the rest. Check first and last rows, count, transition index and extrema. Set `data.type` to the actual entity and match CSV options. A synthetic bar's extra fields are generated, not independent evidence.
    
    ## Starting recipes
    
    | Recipe | Construction and check |
    |---|---|
    | [Step up](../recipes/step-up.json) | 128 samples at 100, then 256 at 110. Index 128 is the first change, not the last old sample. Extend both plateaus for slow filters. Reverse levels for a downward test. Zoom around the transition without discarding warmup. |
    | [Linear period sweep](../recipes/linear-period-sweep.json) | 96 warmup samples (12 periods of 8), then 1024 sweep samples from period 8 toward 40, one way. Check the generator's phase convention before reporting pointwise errors. Test inside the estimator's search band first, then deliberately near a boundary. |
    | [Three sinusoids](../recipes/three-sinusoids.json) | 768 samples, equal amplitudes 2, periods 8, 16 and 32, zero starting phases. Constant offset plus cosines; mean 100 over whole cycles. The waveform repeats every 32 samples. These are harmonically related; use a second, non-harmonic set to distinguish fundamental detection from spectral resolution. |
    
    For a sweep the local phase **increment** is proportional to $1/P_t$. A linearly increasing period produces a curved frequency trajectory. Do not substitute $\cos(2\pi t/P_t)$ for integrated phase. Compare estimated period against the known schedule at the correct time; if lag-aligning, show or report the original error too. A trailing estimator sees a range of periods, not just the last one.
    
    For a spectrum first run one tone at a time. Estimate how many periods the analysis window contains and whether adjacent frequencies are resolvable. Then combine tones. A normalized autocorrelation heatmap can show one dominant ridge even when three tones were injected. Try enhancement off, inspect raw values and check whether the axis is lag, period or frequency. Don't promise three stripes or conflate a dominant-cycle line with a power measurement.
    
    ## Customize without changing the mathematics
    
    Start with a copy of the nearest recipe. The common keys are `entityKind` (`scalar`, `trade`, `bar`, `quote`), `generatorKind`, `sampleCount`, and the generator-specific object. Inspect available defaults with `node -p "require('./notes/indicators/shared/generators.js').defaultConfig()"`. Specify anything material to the experiment, especially `waveform.offsetSamples`, `waveform.waveformSamples`, `waveform.repetitionsCount`, `waveform.noiseAmplitudeFraction`, `waveform.noiseSeed`, and `time.startDate`/`time.timeGranularity`. Noise is multiplicative: the same fraction at a different baseline is a different experiment. Record seeds for stochastic paths. Confirm generator-specific framing rather than assuming every control applies to every waveform.
    
    Other choices: `sinusoid` for gain and delay at one period, `square` for repeated jumps, `sawtooth` for ramps, `gbm` and `fbm` for specified stochastic diagnostics. For an interactive experiment open the local synthetic-data viewer, choose generator and entity, set sample framing, time grid, noise and CSV options, inspect the preview, export the CSV and adapt the displayed settings snippet. Save the choices in a recipe and compare the script output before claiming reproducibility.
    ✓ • 0ms

## Activity

    $ node - <<'NODE'
        const text=require('fs').readFileSync('notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html','utf8').split('\n').filter(line=>line.startsWith('loadFile({'));for(const line of text) {console.log(line.slice(0,80),line.slice(-80)); const doc=JSON.parse(line.slice(9,line.lastIndexOf('}')+1));for(const [key,series] of Object.entries(doc.series||{})){console.log(key, Object.keys(series), JSON.stringify(series).slice(0,405));}}
        NODE
        rg -n 'history_len|has_dominant|enhance_resolution|agc_decay|threshold|smoothed =|smoothed:|isNan\(|^test ' zig/src/indicators/john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.zig | head -39; ls notes/indicators/shared/data | head -80; sed -n '178,197p' go/indicators/core/descriptors.go; sed -n '185,228p' ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/content.md; sed -n '343,390p' ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md
    loadFile({"axisLeft":true,"axisRight":false,"crosshair":true,"description":"Auto ":true,"volumeLogScale":true,"width":"100%","widthMin":600}, 'embedded layout');
    loadFile({"description":"Auto Correlation Periodogram","series":{"ant":{"type":" ,{"time":"2026-12-11T19:59:00","value":9.499443932168974}]}}}, 'embedded data');
    ant [ 'type', 'mnemonic', 'description', 'data' ] {"type":"trade","mnemonic":"ANT@NASDAQ-GS, US03703U1079, 1min","description":"Anthropic, PBC Class A Common Stock, 1 minute closing price, including global session","data":[{"time":"2026-12-10T08:50:00","price":120,"volume":36093.270192},{"time":"2026-12-10T08:51:00","price":120.1,"volume":16958.081829},{"time":"2026-12-10T08:52:00","price":120.1,"volume":10982.883274000002},{"time":"2026-12-10T08:53:0
    acp-3-48-3-enh [ 'type', 'mnemonic', 'description', 'data' ] {"type":"heatmap","mnemonic":"acp(3, 48, 3, enh)","description":"Autocorrelation periodogram acp(3, 48, 3, enh)","data":[{"time":"2026-12-10T08:50:00","parameterFirst":3,"parameterLast":48,"parameterResolution":1,"valueMin":5.325880893961992e-9,"valueMax":1,"values":[0.0005077178510838011,0.01360333171581675,0.00012284737730540256,0.05281414329114023,0.0005280466086076926,5.110768009437326e-7,0.0005754
    acp-dc-3-48-3-enh [ 'type', 'mnemonic', 'description', 'data' ] {"type":"scalar","mnemonic":"acp-dc(3, 48, 3, enh)","description":"Autocorrelation periodogram dominant cycle acp-dc(3, 48, 3, enh)","data":[{"time":"2026-12-10T08:50:00","value":12.63903990588746},{"time":"2026-12-10T08:51:00","value":12.607793616489376},{"time":"2026-12-10T08:52:00","value":12.603566583170213},{"time":"2026-12-10T08:53:00","value":10.785719424887963},{"time":"2026-12-10T08:54:00","va
    32:const book_agc_decay: f64 = 0.995;
    33:const article_threshold: f64 = 0.25;
    34:const book_threshold: f64 = 0.5;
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
    456:        return self.history_length - 1;
    486:        if (math.isNan(sample)) {
    509:            self.next_filtered[1..self.history_length],
    510:            self.filtered[0 .. self.history_length - 1],
    563:            const smoothed = power_smoothing * squared_sum * squared_sum +
    571:        var maximum: f64 = if (is_book) book_agc_decay * self.maximum else 0.0;
    584:        if (!is_book and self.resolved.enhance_resolution) {
    593:        const threshold = if (is_book) book_threshold else article_threshold;
    603:            if (weight >= threshold and (is_book or peak >= article_threshold)) {
    611:        var has_dominant = self.has_dominant;
    612:        if (sp != 0.0 and (is_book or sp >= article_threshold)) {
    614:            has_dominant = true;
    621:        if (is_book and self.resolved.enhance_resolution) {
    639:        self.has_dominant = has_dominant;
    642:        const current_output: PeriodogramOutput = if (self.sample_count >= self.history_length) blk: {
    652:                .dominant_cycle = if (has_dominant) dominant else math.nan(f64),
    695:        return self.sample_count >= self.history_length;
    732:    if (math.isNan(expected)) {
    733:        try testing.expect(math.isNan(actual));
    751:    has_dominant: bool = false,
    846:            weights[bin_index] = if (!book and self.resolved.enhance_resolution)
    868:            self.has_dominant = true;
    872:            display_out[bin_index] = if (book and self.resolved.enhance_resolution)
    883:            .public_dc = if (self.has_dominant) self.dominant else math.nan(f64),
    925:                try testing.expect(math.isNan(cell));
    ant-settings.json
    ant.csv
        // ── john ehlers ────────────────────────────────────────────────────────
    
        AutoCorrelationIndicator: {
            Identifier: AutoCorrelationIndicator, Family: "John Ehlers",
            Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
            Outputs: []OutputDescriptor{{Kind: 1 /* Value */, Shape: shape.Heatmap, Role: Correlation, Pane: Own}},
        },
        AutoCorrelationPeriodogram: {
            Identifier: AutoCorrelationPeriodogram, Family: "John Ehlers",
            Adaptivity: Adaptive, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
            Outputs: []OutputDescriptor{
                {Kind: 1 /* Value */, Shape: shape.Heatmap, Role: Spectrum, Pane: Own},
                {Kind: 2 /* DominantCycle */, Shape: shape.Scalar, Role: CyclePeriod, Pane: Own},
            },
        },
        CenterOfGravityOscillator: {
            Identifier: CenterOfGravityOscillator, Family: "John Ehlers",
            Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
            Outputs: []OutputDescriptor{
                {Kind: 1 /* Value */, Shape: shape.Scalar, Role: Oscillator, Pane: Own},
      R[Period, 1] = .2*SqSum[Period]*SqSum[Period] + .8*R[Period, 2];
    End;
    
    // Find Maximum Power Level for Normalization
    MaxPwr = 0;
    For Period = 8 to 48 Begin
      If R[Period, 1] > MaxPwr Then MaxPwr = R[Period, 1];
    End;
    
    For Period = 8 to 48 Begin
      Pwr[Period] = R[Period, 1] / MaxPwr;
    End;
    
    // Optionally increase Display Resolution by raising the NormPwr to a higher
    // mathematical power (since the maximum amplitude is unity, cubing all
    // amplitudes further reduces the smaller ones).
    If EnhanceResolution = True Then Begin
      For Period = 8 to 48 Begin
        Pwr[Period] = Power(Pwr[Period], 3);
      End;
    End;
    
    // Compute the dominant cycle using the CG of the spectrum
    DominantCycle = 0;
    PeakPwr = 0;
    For Period = 8 to 48 Begin
      If Pwr[Period] > PeakPwr Then PeakPwr = Pwr[Period];
    End;
    
    Spx = 0;
    Sp = 0;
    For Period = 8 to 48 Begin
      If PeakPwr >= .25 and Pwr[Period] >= .25 Then Begin
        Spx = Spx + Period*Pwr[Period];
        Sp = Sp + Pwr[Period];
      End;
    End;
    If Sp <> 0 Then DominantCycle = Spx / Sp;
    If Sp < .25 Then DominantCycle = DominantCycle[1];
    
    // Plot as a Heatmap
    Color3 = 0;
    For Period = 8 to 48 Begin
      If Pwr[Period] > .5 Then Begin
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
    ✓ • 0ms

## Assistant

I’ll check the saved heatmap for two similar readings with different underlying peaks.

## Activity

    $ node - <<'NODE'
        const line=require('fs').readFileSync('notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html','utf8').split('\n').find(line=>line.startsWith('loadFile({"description"')); const series=JSON.parse(line.slice(9,line.lastIndexOf('}')+1)).series;const [prices,spectra,periods]=Object.values(series).map(item=>item.data);let rows=[];for(const [index,{time,values}] of spectra.entries()) {if(time<'2026-12-11T09:15:00'||time>'2026-12-11T16:15:00') continue;const dc=periods[index].value;const bins=values.map((value,bin)=>[bin+3,value]).filter(([,value])=>value>=0.25); const round=Math.round(dc);const at=values[round-3]; const peak=values.indexOf(1)+3;const weight=bins.reduce((sum,[bin,value])=>sum+value,0);const center=bins.reduce((sum,[bin,value])=>sum+bin*value,0)/weight; if(Math.abs(center-dc)>1e-10||time!==periods[index].time)throw Error(time); rows.push({time:time.slice(11,16),dc,round,at,peak,bins:bins.map(([bin,value])=>bin+':'+value.toFixed(3)).join(' ')});}
        console.log(rows.length,rows.filter(row=>row.at<.25).length);let candidates=[]; for(const row of rows.filter(row=>row.at<.01)){for(const alt of rows.filter(alt=>alt.at===1&&alt.round===row.round&&alt.bins.split(' ').length<=5)){candidates.push([Math.abs(row.dc-alt.dc),row,alt])}}console.log(candidates.sort(([left],[right])=>left-right).slice(0,4));console.log(rows.sort((left,right)=>left.at-right.at).slice(0,3));
        NODE
        rg -n 'warmup|hold|enhance|20\.0|[eE]-[0-9]+' go/indicators/johnehlers/autocorrelationperiodogram/autocorrelationperiodogram_test.go | head -32; rg -n 'prim|hold|enhance|tolerance|[eE]-[0-9]+' py/indicators/john_ehlers/auto_correlation_periodogram/test_auto_correlation_periodogram.py | head -24; rg -n 'warmUpPeriods|linearPeriod|chirpSweepSamples' notes/indicators/shared/generators.js | head -26
    421 58
    [
      [
        0.003478673036457991,
        {
          time: '10:36',
          dc: 16.37076116476348,
          round: 16,
          at: 0.0005008743052520194,
          peak: 10,
          bins: '10:1.000 21:0.406 22:0.429 23:0.313'
        },
        {
          time: '12:23',
          dc: 16.374239837799937,
          round: 16,
          at: 1,
          peak: 16,
          bins: '15:0.402 16:1.000 17:0.797 18:0.263'
        }
      ],
      [
        0.0036412148458424554,
        {
          time: '11:41',
          dc: 10.344700284483256,
          round: 10,
          at: 0.0001556425977618667,
          peak: 6,
          bins: '6:1.000 13:0.251 14:0.494 15:0.402'
        },
        {
          time: '15:49',
          dc: 10.341059069637414,
          round: 10,
          at: 1,
          peak: 10,
          bins: '10:1.000 11:0.518'
        }
      ],
      [
        0.005122055597276187,
        {
          time: '13:45',
          dc: 9.994877944402724,
          round: 10,
          at: 0.0008814509672728391,
          peak: 9,
          bins: '6:0.840 9:1.000 13:0.834 14:0.460'
        },
        {
          time: '10:37',
          dc: 10,
          round: 10,
          at: 1,
          peak: 10,
          bins: '10:1.000'
        }
      ],
      [
        0.005122055597276187,
        {
          time: '13:45',
          dc: 9.994877944402724,
          round: 10,
          at: 0.0008814509672728391,
          peak: 9,
          bins: '6:0.840 9:1.000 13:0.834 14:0.460'
        },
        {
          time: '10:38',
          dc: 10,
          round: 10,
          at: 1,
          peak: 10,
          bins: '10:1.000'
        }
      ]
    ]
    [
      {
        time: '13:51',
        dc: 7.337933339147721,
        round: 7,
        at: 1.3014284679273922e-9,
        peak: 6,
        bins: '6:1.000 12:0.287'
      },
      {
        time: '13:07',
        dc: 5.644182902147008,
        round: 6,
        at: 0.00000161245914823707,
        peak: 5,
        bins: '5:1.000 8:0.273'
      },
      {
        time: '14:37',
        dc: 10.073651262088138,
        round: 10,
        at: 0.000004245923070158967,
        peak: 9,
        bins: '9:1.000 12:0.557'
      }
    ]
    17:    fixtureTolerance = 1e-11
    18:    oracleTolerance  = 2e-10
    19:    exactTolerance   = 1e-13
    615:            highValue = oneMinusHalfAlpha*oneMinusHalfAlpha*(price-2.0*oldAt(prices, stepIndex-1)+oldAt(prices, stepIndex-2)) +
    782:                        t.Fatalf("[%d] expected empty heatmap before warmup, got len=%d", barIndex, len(result.Heatmap.Values))
    786:                            t.Fatalf("[%d] expected NaN fixture before warmup", barIndex)
    856:    runSeries := func(source Source, enhanced bool) []PeriodogramOutput {
    859:        params.EnhanceResolution = enhanced
    889:    if math.Abs(articlePlain[len(testInput)-1].DominantCycle-articleEnhanced[len(testInput)-1].DominantCycle) < 1e-9 {
    890:        t.Fatalf("expected article enhancement to alter dominant cycle")
    893:    holdCount := 0
    896:            holdCount++
    897:            assertClose(t, bookPlain[barIndex].DominantCycle, bookPlain[barIndex-1].DominantCycle, exactTolerance, "book_hold")
    900:    if holdCount == 0 {
    901:        t.Fatalf("expected at least one book hold bar on testInput")
    967:        sample := 100.0 + math.Sin(2.0*math.Pi*float64(stepIndex)/20.0)
    977:    if peakPeriod != 20.0 {
    978:        t.Fatalf("peakPeriod = %v, want 20.0", peakPeriod)
    1137:        t.Fatalf("book enhanced mnemonic = %q", bookEnhanced.Metadata().Mnemonic)
    1140:        t.Fatalf("book enhanced dc mnemonic = %q", bookEnhanced.Metadata().Outputs[1].Mnemonic)
    1151:        t.Fatalf("unexpected article enhanced mnemonics: %+v", articleEnhanced.Metadata())
    36:FIXTURE_TOLERANCE = 1e-11
    37:ORACLE_TOLERANCE = 2e-10
    38:EXACT_TOLERANCE = 1e-13
    43:        f"_L{first}_H{last}_A{averaging}_E{1 if enhanced else 0}",
    49:            enhance_resolution=enhanced,
    58:    for enhanced in (False, True)
    67:    tolerance: float = EXACT_TOLERANCE,
    73:    bound = max(tolerance, abs(expected) * tolerance)
    169:            if not book and configuration.enhance_resolution
    188:            if book and configuration.enhance_resolution
    232:                    primed = bar_index >= indicator.warmup_bars
    233:                    self.assertEqual(indicator.is_primed(), primed)
    256:                    if not primed:
    328:                    primed = bar_index >= indicator.warmup_bars
    329:                    if primed:
    340:                    expected_dc = dom_ref if primed and has_dom_ref else math.nan
    345:    def test_enhancement_placement_and_book_hold(self) -> None:
    348:            for enhanced in (False, True):
    351:                        source=source, enhance_resolution=enhanced
    354:                records[source, enhanced] = [
    379:        holds = [
    382:        self.assertTrue(holds)
    383:        for step in holds:
    395:            self.assertTrue(indicator.is_primed())
    27:    'linearPeriod',
    170:      case 'linearPeriod': return 'linPer';
    182:      sweep = 'linearPeriod',
    280:        case 'linearPeriod':
    306:        case 'linearPeriod':
    336:        case 'linearPeriod':
    585:      const sweep = CHIRP_SWEEPS.includes(p.chirpSweep) ? p.chirpSweep : 'linearPeriod';
    586:      const sweepSamples = Math.max(2, Math.floor(Number(p.chirpSweepSamples) || 128));
    593:      const warmUpPeriods = Math.max(0, Number(p.warmUpPeriods) || 0);
    594:      const warmUpCount = warmUpPeriods > 0 ? Math.round(initialPeriod * warmUpPeriods) : 0;
    601:      if (warmUpPeriods > 0) {
    602:        moniker = `warmup(${formatCompactNumber(warmUpPeriods)}\u2219${formatCompactNumber(initialPeriod)}) + ${moniker}`;
    1239:        chirpSweepSamples: 128,
    1240:        chirpSweep: 'linearPeriod',
    1242:        warmUpPeriods: 0,
    ✓ • 0ms

## Activity

    Opened https://technical.traders.com/archive/article.asp?file=%5CV34%5CC09%5C280EHLE.pdf

## Activity

    Searched the web for site:wiley.com "Cycle Analytics for Traders" Ehlers autocorrelation 8

## Activity

    Opened https://traders.com/files/Ehlers1609.html

## Activity

    $ sed -n '260,300p;574,626p' notes/indicators/shared/generators.js; sed -n '45,81p' readme/indicators/john-ehlers/auto-correlation-periodogram/investigation.md; sed -n '448,538p' ts/indicators/john-ehlers/auto-correlation-periodogram/auto-correlation-periodogram.ts; rg -n 'AutoCorrelationPeriodogram|autoCorrelationPeriodogram|auto_correlation_periodogram' {py,rs/src,zig/src}/indicators/{core,factory} -g '*{factory,descriptor,identifier}*' | cut -c1-185 | head -28; ls -l notes/indicators/shared/skills/indicator-essay/recipes/; rg -n '^(#|\*)' ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/content.md | head -22
          if (this.isBiDirectional) {
            this.instantFrequency = this.directionForward
              ? this.nextFrequencyForward()
              : this.nextFrequencyBackward();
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
        const offsetSamples = Math.max(0, Math.floor(Number(wf.offsetSamples) || 0));
        const waveformSamples = Math.max(2, Math.floor(Number(wf.waveformSamples) || 128));
        const repetitionsCount = Math.max(0, Math.floor(Number(wf.repetitionsCount) || 0));
        const noiseRatio = clamp(Number(wf.noiseAmplitudeFraction) || 0, 0, 1);
    
        const mids = new Float64Array(sampleCount);
        let moniker = '';
        const kind = cfg.generatorKind || 'chirp';
    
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
    
    ## Article versus book Listing 8-3
    
    | Calculation | 2016 article | 2013 book Listing 8-3 |
    | --- | --- | --- |
    | Input | Close | Close |
    | High-pass filter | One pole, cutoff period 48 | Two poles, cutoff period 48 |
    | SuperSmoother cutoff | 8 | 10 |
    | Analyzed/displayed periods | 8 through 48, inclusive: 41 bins | 10 through 48, inclusive: 39 bins |
    | Pearson averaging | Fixed 3; zero selects the current lag | Fixed 3; zero selects the current lag |
    | Correlation lags | 0 through 48 | 0 through 48 |
    | Fourier summation lags | 3 through 48 | 3 through 48 |
    | Fourier angles | `360*N/Period` degrees | Local Listing 8-3 says `370*N/Period` degrees |
    | Spectrum smoothing | `0.2*SqSum*SqSum + 0.8*previous` | Same |
    | Normalization denominator | Maximum of the current smoothed spectrum; reset every bar | Maximum of current spectrum and `0.995*previous_maximum` |
    | Minimum subtraction | None | None |
    | Resolution enhancement | Optional cube of normalized spectrum, before dominant-cycle calculation | Optional square, commented out, after dominant-cycle calculation |
    | Dominant-cycle threshold | Include bins with power at least 0.25; also require peak at least 0.25 | Include bins with power at least 0.5 |
    | Missing qualifying power | Retain previous dominant cycle when selected power sum is below 0.25 | Retain previous dominant cycle when selected power sum is zero |
    | Dominant-cycle plotting | Calculated internally; no dominant-cycle plot in the sidebar | Explicit blue dominant-cycle line |
    
    Two important consequences:
    
    1. In the article, enhancement changes **both the heatmap and the dominant
       cycle**, because the centroid is computed after cubing the power. In the book,
       the optional display transformation does not change the dominant cycle.
    2. With positive finite power, the article's maximum normalized bin is always
       one, even with enhancement. Its `PeakPwr >= 0.25` condition therefore does not
       provide an absolute signal-strength test. The book's slow-decaying
       denominator can make every current bin fall below 0.5 and cause the dominant
       cycle to hold its previous value.
    
    Both listings define `SqSum` as cosine-part squared plus sine-part squared and
    then square `SqSum` again before smoothing. Thus the input to the EMA is the
    fourth power of the Fourier magnitude. This second squaring must be preserved
    to reproduce the source algorithm.
    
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
    rs/src/indicators/core/descriptors.rs:423:        identifier: AutoCorrelationPeriodogram,
    rs/src/indicators/core/identifier.rs:78:    AutoCorrelationPeriodogram = 24,
    rs/src/indicators/core/identifier.rs:572:            Self::AutoCorrelationPeriodogram => "autoCorrelationPeriodogram",
    rs/src/indicators/core/identifier.rs:802:            "autoCorrelationPeriodogram" => Some(Self::AutoCorrelationPeriodogram),
    py/indicators/factory/factory.py:364:        from ..john_ehlers.auto_correlation_periodogram.params import default_params
    py/indicators/factory/factory.py:365:        from ..john_ehlers.auto_correlation_periodogram.auto_correlation_periodogram import AutoCorrelationPeriodogram
    py/indicators/factory/factory.py:367:            return AutoCorrelationPeriodogram.create_default()
    py/indicators/factory/factory.py:405:        return AutoCorrelationPeriodogram.create(_apply(default_params(), normalized))
    zig/src/indicators/factory/factory.zig:81:const acp_mod = @import("../john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.zig");
    zig/src/indicators/factory/factory.zig:1011:        .auto_correlation_periodogram => blk: {
    zig/src/indicators/factory/factory.zig:1061:            const ind = acp_mod.AutoCorrelationPeriodogram.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
    zig/src/indicators/factory/factory.zig:1062:            const ptr = heapAlloc(acp_mod.AutoCorrelationPeriodogram, allocator, ind) catch return FactoryError.OutOfMemory;
    zig/src/indicators/factory/factory.zig:1063:            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(acp_mod.AutoCorrelationPeriodogram) };
    zig/src/indicators/factory/factory.zig:6481:    const acp_default = try create(allocator, .auto_correlation_periodogram, "{}");
    zig/src/indicators/factory/factory.zig:6488:    const acp_book = try create(allocator, .auto_correlation_periodogram,
    zig/src/indicators/factory/factory.zig:6518:            create(allocator, .auto_correlation_periodogram, bad_json),
    zig/src/indicators/factory/factory.zig:6537:            create(allocator, .auto_correlation_periodogram, bad_json),
    zig/src/indicators/core/identifier.zig:77:    auto_correlation_periodogram = 24,
    zig/src/indicators/core/identifier.zig:564:            .auto_correlation_periodogram => "autoCorrelationPeriodogram",
    zig/src/indicators/core/identifier.zig:830:            .{ "autoCorrelationPeriodogram", Identifier.auto_correlation_periodogram },
    zig/src/indicators/core/identifier.zig:1043:    try testing.expectEqualStrings("autoCorrelationPeriodogram", Identifier.auto_correlation_periodogram.asStr());
    rs/src/indicators/factory/factory.rs:125:use crate::indicators::john_ehlers::auto_correlation_periodogram::auto_correlation_periodogram::{
    rs/src/indicators/factory/factory.rs:126:    AutoCorrelationPeriodogram, AutoCorrelationPeriodogramParams, AutoCorrelationPeriodogramSource,
    rs/src/indicators/factory/factory.rs:1434:        Identifier::AutoCorrelationPeriodogram => {
    rs/src/indicators/factory/factory.rs:1436:                return Ok(Box::new(AutoCorrelationPeriodogram::new_default()?));
    rs/src/indicators/factory/factory.rs:1441:            let mut options = AutoCorrelationPeriodogramParams::default();
    rs/src/indicators/factory/factory.rs:1451:                            options.source = AutoCorrelationPeriodogramSource::from_str(source_text)
    rs/src/indicators/factory/factory.rs:1514:            Ok(Box::new(AutoCorrelationPeriodogram::new(&options)?))
    cut: write error: Broken pipe
    total 12
    -rw-r--r-- 1 dev dev 398 Dec 29 21:23 linear-period-sweep.json
    -rw-r--r-- 1 dev dev 234 Dec 29 21:23 step-up.json
    -rw-r--r-- 1 dev dev 441 Dec 29 21:23 three-sinusoids.json
    1:# Measuring Market Cycles
    14:## It's No Easy Feat
    24:## Autocorrelation Periodogram
    28:## And Now MESA
    34:## The Past Can Be Useful
    39:**Figure 1: Measured market cycles for SPY in 2015.** Here you see the dominant cycle periods and periods where there were no useful cycles. The color ranges from white hot (yellow) at the maximum amplitude, through red hot, to ice cold (black) over a 20-decibel range.
    46:**Figure 2: Enhancing the spectral chart.** Using MESA with the same conditions (48 bars of data), each spectral line is shown with higher resolution than in Figure 1 because the width of the yellow area is much thinner. There is an approximate 20-bar (monthly) cycle period present most of the time.
    48:## Indicator Tuning
    62:## Tips On Using Indicators
    78:## Cycles Can Be Measured
    86:*S&C Contributing Editor John Ehlers is a pioneer in the use of cycles and DSP technical analysis. He is president of MESA Software. MESASoftware.com offers the MESA Phasor and MESA intraday futures strategies.*
    90:## EasyLanguage Code For The Autocorrelation Periodogram
    282:## Further Reading
    290:## BibTeX
    ✓ • 0ms

## Assistant

# Essay plan: John Ehlers’ Autocorrelation Periodogram

**Working title:** *The Autocorrelation Periodogram: A Cycle That Isn't There*

> The average of two frequencies is under no obligation to be playing.

**Destination:** `notes/indicators/john-ehlers/auto-correlation-periodogram/`  
**Indicator:** `autoCorrelationPeriodogram` (`acp`)  
**Scope:** Both Ehlers' 2016 article and his 2013 book, with the article as the principal implementation.

I've read the essay skill and its planning references, the extended description in `znote`, the investigation and validation notes, the original source transcriptions, and the implementation and test paths across all five languages. I've also inspected the numerical data embedded in the existing market study.

There is a particularly good puzzle hiding in that chart.

## 1. The central puzzle

**What does a dominant cycle of 16 bars mean when there is practically no spectral power at 16 bars?**

The existing `assets/s01.html` provides an unusually convenient opening. These are actual values extracted from its embedded data, not predictions about a proposed experiment.

| ANT, December 11, 2026 | 10:36 | 12:23 |
|---|---:|---:|
| Estimated dominant cycle | 16.37076 | 16.37424 |
| Strongest period | 10 | 16 |
| Displayed power at period 16 | 0.000501 | 1.000000 |
| Periods contributing to the centroid | 10, 21, 22, 23 | 15, 16, 17, 18 |

Two estimates differ by less than four thousandths of a bar. One sits almost exactly on the strongest spectral ridge. The other sits in a valley between two groups of contributing periods.

In fact, in **58 of the 421 observations** in the selected market interval, the displayed power at the nearest integer to the dominant-cycle estimate is below the indicator's own inclusion threshold.

This is a much more interesting beginning than a definition of autocorrelation.

**Tentative answer:** The dominant cycle is a summary of a spectral distribution. It is useful as a candidate measurement horizon when that distribution is sufficiently concentrated and persistent. It can be actively misleading when the distribution is broad, split, or fading.

The essay should investigate how much of the apparent organization in the spectrum belongs to the market and how much belongs to the measuring instrument.

## 2. Narrative structure

### I. Two readings of sixteen

Open with the ANT chart and the two observations above.

Suppose I want to adjust the lookback of another indicator using the measured cycle period. Should I make the same adjustment at 10:36 and 12:23?

Introduce the two outputs:

- The **periodogram** — a column of relative spectral scores, one for each candidate period.
- The **dominant cycle** — a real-valued period estimate in bars, superimposed on the heatmap.

Give the reader an immediately useful interpretation of the chart before introducing any mathematics. Explain why neither output identifies the direction of the next price movement.

### II. Listening for an intermittent note

Introduce Ehlers' motivation: market cycles appear to come and go, while the measurement itself requires a history of observations.

Use the analogy of listening to an orchestra through a short recording:

- A sustained note is relatively easy to identify.
- A changing note complicates the measurement.
- Several simultaneous notes create a problem that cannot necessarily be summarized by a single pitch.
- Listening longer improves some distinctions at the expense of learning about the present.

Introduce the competing demands of frequency resolution and temporal localization.

The analogy has a deliberate limit: an orchestra contains instruments that physically oscillate. A market need not contain anything equivalent.

### III. Why not take the Fourier transform of prices?

Explain the motivation for Ehlers' approach rather than immediately presenting his algorithm.

Cover:

- Trends and low-frequency contamination.
- Noise at short periods.
- Ehlers' concept of **spectral dilation**.
- The difficulty of estimating a changing period from instantaneous phase.
- The distinction between Fourier analysis, autocorrelation-based analysis and MESA.

Show how doubling amplitude per octave corresponds to approximately 6.02 dB per octave.

Treat Ehlers' claim that autocorrelation removes spectral dilation as a hypothesis deserving qualification. Normalization removes a common amplitude scale; it does not necessarily remove every bias in a mixture of components.

### IV. A price series meets its former self

Develop autocorrelation from the elementary question: how similar is the recent sequence of observations to the sequence that preceded it by a specified number of bars?

Introduce the roofing filter, then Pearson correlation at each lag.

For an ideal sinusoid averaged over a complete period, derive

$$
x_t=A\cos(\omega t+\phi),
\qquad
\rho(\ell)=\cos(\omega\ell).
$$

A full-period displacement produces agreement; a half-period displacement produces opposition.

Then introduce the uncomfortable practical detail: **Ehlers' default Pearson window contains only three observations.**

Explore what survives of the ideal cosine argument under that restriction. Distinguish a normalized correlation coefficient from reliable statistical evidence of periodicity.

### V. Fourier analysis, but of what?

This is the mathematical center of the essay.

The transform operates across **lags**, not directly across successive prices. For each candidate period \(p\), explain the projection

$$
F_t(p)=\sum_{\ell=3}^{H}
\rho_t(\ell)e^{-i2\pi\ell/p}.
$$

Recover the equivalent sine and cosine components, explain why the sign of the imaginary part does not affect the magnitude, and derive the actual smoothed score:

$$
R_t(p)=0.2\,|F_t(p)|^4+0.8\,R_{t-1}(p).
$$

The fourth power deserves special attention. The squared magnitude is squared again before smoothing. This is intentional, not a transcription mistake.

Explain the relationship to the Wiener–Khinchin theorem without suggesting that this implementation is an ordinary textbook power spectral density estimator.

Then examine an important distinction between the displayed grid and the instrument's resolving power:

$$
\frac{1}{p}-\frac{1}{p+1}
=\frac{1}{p(p+1)}.
$$

A one-bar increment in candidate period does not correspond to a constant frequency increment. Having a separate row for every period does not establish that adjacent cycles can be distinguished.

### VI. How a cycle gets elected

Return to the opening puzzle through normalization, enhancement and the center of gravity.

Derive

$$
D_t=\frac{\sum_{p\in\mathcal S_t}pW_t(p)}
{\sum_{p\in\mathcal S_t}W_t(p)}.
$$

Use the physical analogy of balancing masses on a beam. The balance point need not coincide with any mass.

Work through the actual 10:36 ANT spectrum numerically. Show how a strong 10-bar component and a group around 22 bars produce an estimate near 16.37.

This also provides a natural place to explain why a visually attractive heatmap and a precise-looking decimal estimate can exaggerate our confidence.

### VII. Two Ehlers recipes

Compare the book and article as distinct algorithms, rather than treating the article as a mere republication.

| Feature | 2013 book, corrected Listing 8-3 | September 2016 article |
|---|---|---|
| Default period range | 10–48 | 8–48 |
| Number of bins | 39 | 41 |
| High-pass filter | Two-pole | One-pole |
| SuperSmoother cutoff | 10 bars | 8 bars |
| Pearson window | 3 | 3 |
| Fourier lags | 3–48 | 3–48 |
| Score smoothing | 0.2 / 0.8 | 0.2 / 0.8 |
| Normalization | Decaying maximum, 0.995 | Current maximum |
| Centroid threshold | 0.5 | 0.25 |
| Enhancement | Square after centroid | Cube before centroid |
| Default enhancement | Off | Off |

Two differences deserve their own discussion:

**Brightness is relative.** In article mode, every nonzero spectrum has a brightest bin of one. That does not necessarily mean that the market currently contains a convincing cycle. Book mode retains a decaying reference maximum and can therefore produce a dim spectrum.

**Enhancement is not always cosmetic.** In article mode, enabling enhancement changes both the weights and the contributing set. The effective threshold on unenhanced power becomes

$$
P_t(p)\geq\sqrt[3]{0.25}\approx0.62996.
$$

In book mode, enhancement changes only the displayed values.

Discuss the book's `370°` versus `360°` discrepancy and the `0.991` versus `0.995` decay discrepancy in a short historical and mathematical sidebar.

### VIII. Give the instrument a signal we understand

Move from financial observations to controlled experiments.

Start with an unmistakable stationary sinusoid, then introduce a changing period, simultaneous frequencies, and finally a signal without a deliberately injected cycle.

The purpose is to separate four questions:

1. Can the estimator recover a known period?
2. How quickly can it follow a changing period?
3. Can it distinguish simultaneous periods?
4. How convincing can its output look when there is no intended oscillator?

### IX. What would I do with sixteen bars?

Return to the market chart and Ehlers' original motivation of tuning other indicators.

Discuss a hypothetical adaptive lookback, such as half the estimated cycle for an oscillator. Compare using the scalar estimate unconditionally with consulting the spectral distribution first.

Examine:

- Concentration around the estimated period.
- Persistence across several completed observations.
- Competing ridges and abrupt changes of leadership.
- Boundary estimates and held values.
- The difference between estimating a period and identifying a phase.

End with the two opening observations. The same numerical lookback might be proposed by both, but the evidence supporting that choice is quite different.

No trading-performance claims or invented backtest.

## 3. Illustration and experiment plan

I propose **seven main studies**, including the existing one, and one small explanatory diagram.

All heatmaps should share the existing dark red-to-cream gradient, a common period ordinate with the thin white dominant-cycle line, and comparable normalized color scales. Synthetic studies should retain the generated input above the estimate.

### Figure 1 — `s01`: Two readings of sixteen

**Existing study — preserve its configuration.**

- ANT one-minute trade prices, including the global session.
- Last 2,048 observations, with warmup.
- Selected interval: December 11, 2026, 09:15–16:15, source-local time.
- Article profile, periods 3–48, averaging length 3, enhancement enabled.

Generate the missing SVG from the existing study and verify the two opening observations against the regenerated output.

Explicitly identify this as a customized configuration, not Ehlers' published default.

### Figure 2 — `centroid.svg`: The balance point

An original, compact, two-panel SVG using the actual spectral columns at 10:36 and 12:23.

- Horizontal axis: candidate period in bars.
- Vertical axis: normalized enhanced score.
- Highlight contributing bins.
- Mark the 0.25 threshold.
- Mark the strongest bin and the weighted centroid separately.

This figure should make the opening paradox understandable without requiring the reader to inspect individual heatmap pixels.

### Figure 3 — `s02`: What did enhancement enhance?

Repeat `s01`, changing **only** `enhanceResolution` to `false`.

Measure:

- Changes in the number of contributing bins.
- Absolute displacement of the dominant-cycle estimate.
- Changes at the two opening timestamps.
- Frequency with which the rounded centroid lies outside the contributing set.

**Prediction:** Enhancement will sharpen the image and sometimes materially move the estimated period.

**Falsifier:** If the estimate barely changes throughout this interval, report that result and distinguish mathematical possibility from observed practical importance.

### Figure 4 — `s03`: A known cycle

Generate 768 scalar observations of

$$
x_t=100+5\cos(2\pi t/20).
$$

Use the article defaults: 8–48, averaging length 3, enhancement off. Retain the startup region and evaluate the settled portion separately, beginning at sample 256.

Measure:

- Strongest period bin.
- Centroid bias relative to 20.
- Variation of the estimate with sinusoidal phase.
- Width of the qualifying spectral region.

**Prediction:** The strongest ridge will identify the injected 20-bar cycle, but the centroid need not equal exactly 20 on every observation.

**Falsifier:** A persistently displaced strongest bin, or a perfectly stationary centroid where variation was expected.

### Figure 5 — `s04`: A note that changes its pitch

Use the skill's `linear-period-sweep.json` recipe.

- 96 initial samples at period 8.
- 1,024 subsequent samples sweeping linearly in period from 8 to 40.
- Amplitude 5, baseline 100, no noise.
- Article profile, 3–48, averaging length 3, enhancement off.

Compare the estimated period with the generator's known instantaneous-period schedule. Use accumulated phase rather than substituting a time-dependent period into a stationary cosine formula.

Measure signed error, absolute error and ridge width in short-, middle- and long-period regions.

**Prediction:** Tracking will become more difficult toward the longer periods, where fewer complete cycles fit into the lag span.

**Falsifier:** Comparable or better tracking at the long-period end. Investigate rather than adjust the experiment to obtain the expected result.

### Figure 6 — `s05`: Three notes, one answer

Use the skill's `three-sinusoids.json` recipe.

- 768 scalar samples.
- Periods 8, 16 and 32 bars.
- Equal amplitudes of 2.
- Zero initial phases, mean 100, no noise.
- Article profile, 3–48, averaging length 3, enhancement off.

Run each constituent sinusoid separately as a numerical control before combining them.

Inspect the power at the injected periods, the strongest bins, the centroid, and the extent to which the estimate moves despite a stationary input construction.

The three periods are harmonically related. Include a non-harmonic control with periods 11, 19 and 31 if necessary to distinguish harmonic structure from inadequate resolution.

**Prediction:** Three injected components will not necessarily produce three identifiable ridges, nor will the scalar estimate necessarily identify any one component consistently.

**Falsifier:** Stable, correctly separated ridges and a consistently interpretable dominant period.

### Figure 7 — `s06`: The book and the article hear the same signal

Compare the two source profiles under **matched parameters**.

- Same ANT input, warmup and visible interval as `s01`.
- Both profiles use periods 10–48, averaging length 3, enhancement off.
- Separate vertically aligned heatmaps with identical gradients and period scales.

Measure:

- Differences between centroid estimates.
- Differences between maximum normalized scores.
- Book-profile observations with no qualifying bin.
- Duration of held estimates.

Run a secondary numerical comparison with enhancement enabled to verify that the book's dominant-cycle output remains unchanged while the article's may change.

**Prediction:** Current-maximum normalization and decaying-maximum normalization will convey different impressions of continuity and strength.

**Falsifier:** If the selected interval contains no meaningful divergence, report that and use a controlled signal transition to isolate the mechanism.

### Figure 8 — `s07`: A market without a metronome

Generate a reproducible noise-only scalar series:

- 2,048 observations.
- Constant baseline of 100.
- Seeded independent noise, using the shared generator's supported deterministic noise mechanism.
- Fixed seed `1729` and noise amplitude fraction `0.01`.
- Article profile, 8–48, averaging length 3, enhancement off.
- Exclude the first 256 observations from summary statistics.

Inspect apparent ridge persistence, centroid continuity, concentration and occupancy of the longest-period bins. Verify the generator's noise construction before interpreting the results.

**Prediction:** Even without an injected periodic component, the periodogram can produce organized-looking patches and an apparently meaningful dominant-cycle line.

**Falsifier:** If noise yields visibly and numerically distinct behavior from the controlled periodic examples, document which observable characteristics discriminate between them.

This is an important negative control. Without it, the essay risks demonstrating only that a cycle estimator finds cycles when supplied with cycles.

## 4. Mathematical appendices

Keep the main argument readable and move the detailed engineering into three appendices.

**Appendix A — The roofing filter**

- Derive the one- and two-pole high-pass recurrences.
- Derive the SuperSmoother coefficients.
- Give the transfer functions and explain the endpoint zeros.
- Explain the interaction between filter cutoffs and search bounds.

**Appendix B — The complete estimator**

- Pearson sums and lag-dependent averaging.
- Fourier projection, fourth-power smoothing and normalization.
- Thresholded centroid and enhancement order.
- Numerical degeneracy, retained correlations and held estimates.
- Zero initialization, missing observations and reset semantics.

**Appendix C — How much history is enough?**

- Fixed averaging length: \(B=H+M\).
- Lag-dependent averaging: \(B=2H\).
- Default first public output on the 51st accepted observation.
- Lag-dependent first public output on the 96th accepted observation.
- Why priming is not the same as filter settling.
- Why the apparent 48-bar analysis horizon does not fully describe the estimator's memory.

Include a compact parameter table covering the actual legal ranges, defaults and source-dependent behavior.

## 5. Sources and historical reconciliation

The following sources will anchor the essay.

| Source | Purpose |
|---|---|
| Ehlers, J. F. (2013). *Cycle Analytics for Traders: Advanced Technical Trading Concepts*. Wiley. | Original book formulation, especially Chapters 3, 7, 8 and 11. |
| Chapter 8, Listings 8-2 and 8-3 | Autocorrelation construction and book periodogram. |
| Chapter 11, adaptive indicator examples | Corroboration of the complete-turn Fourier angle and alternative AGC conventions. |
| Ehlers, J. F. (2016, September). Measuring market cycles. *Technical Analysis of Stocks & Commodities, 34*(9), 11–16. | Article formulation, motivation, indicator tuning and EasyLanguage sidebar. |
| September 2016 *Traders' Tips* | Evidence of subsequent implementation differences, not an authoritative numerical oracle. |
| A primary spectral-estimation reference | Historical and mathematical context for Wiener–Khinchin and finite-window spectral resolution. |

The supplied local book chapters and article sidebar substantiate the algorithmic comparison. Public publisher records, article links, original page images and additional spectral references still need independent verification; the online lookups did not return usable results during planning.

In particular, I would **not** state categorically that Ehlers printed a typographical error in Listing 8-3. The available transcription contains `370°`, while Chapter 11 and the article use `360°`. The mathematical correction is well supported; the provenance of the discrepancy remains uncertain.

A book cover exists in the supplied research material. I would include it only after verifying edition and reuse conditions. The magazine cover remains to be located and verified.

The final essay will contain APA 7 references and a matching `references.bib`.

## 6. Deliberate omissions

- **No conventional `ifres` frequency-response chart.** The complete indicator is a nonlinear, stateful spectral estimator, not a scalar linear time-invariant filter. The roofing filter can be analyzed separately in the appendix.
- **No conventional step-response experiment.** A stationary tone and a changing period answer more relevant questions.
- **No exhaustive survey of competing estimators.** MESA and phase-based estimators provide context, not a second essay.
- **No language-specific API tutorial.** The five implementations are evidence for the mathematical contract.
- **No optimization or profitability backtest.** The subject is the reliability and interpretation of a measurement.

## 7. Production and verification

After approval, I would produce:

```text
notes/indicators/john-ehlers/auto-correlation-periodogram/
├── readme.md
├── references.bib
└── assets/
    ├── run.sh
    ├── s01.json / s01.html / s01.svg
    ├── ...
    ├── s07.json / s07.html / s07.svg
    ├── centroid.svg
    └── synthetic recipes and required input data
```

Preserve the customized `s01` study. Generate the remaining figures through the repository's study workflow, inspect both interactive HTML and standalone SVG exports, and derive reported measurements from numerical samples rather than interpolated chart paths.

The existing implementations and tests support the proposed profile distinctions, including the 64-case reference matrix. I have not run a fresh cross-language numerical parity check or generated any new studies during planning.

---

**My recommendation:** Make the two readings of 16.37 the organizing device of the entire essay. It gives the reader a concrete mystery, motivates the mathematics, exposes a subtle limitation of the estimator, and provides a natural ending.

The most interesting result may ultimately be that the heatmap contains information that the dominant-cycle line was designed to discard.

**Shall I proceed with this outline and the seven studies?** No files have been changed.

## User

yes please

## Reasoning

I'm assessing whether I have enough time left to complete my tasks. First, I need to verify which tools I have available in the given context.

## Assistant

I’ll check the chart workflow, then run the approved studies and verify the readings before drafting.

## Activity

    $ git status --short; base=notes/indicators/shared/skills/indicator-essay; cat $base/references/{indicator-study,quality-review}.md $base/templates/run.sh; ls -la notes/indicators/shared; rg --files --hidden -g AGENTS.md notes; which go zig chromium google-chrome node; ls -lah go/istudy zig/zig-out/bin/istudy; ls ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ | head
    # Market studies, runners and SVG export
    
    All commands here start at the repository root. `shared` is `notes/indicators/shared`. Use its adjusted tools, not upstream viewers. The HTML bundlers embed the local D3 libraries and data; opening a finished file needs no web server. The three languages with build scripts are alternatives for the calculation, not three passes over each figure.
    
    ## Set up
    
    ```sh
    shared=notes/indicators/shared
    skill=$shared/skills/indicator-essay
    assets=notes/indicators/common/simple-moving-average/assets
    mkdir -p "$assets"
    (cd go && go build ./cmd/istudy && go build ./cmd/ifres)
    ```
    
    Replace the example destination first. Copy only missing files, never overwrite tuned settings or runners. For a new directory:
    
    ```sh
    cp -n "$skill/templates/run.sh" "$assets/run.sh"
    cp -n "$skill/templates/study.json" "$assets/s01.json"
    cp -n "$skill/templates/frequency-response.json" "$assets/fr01.json"
    ```
    
    Skip `fr01` unless justified. Edit the copies. The study template's include is relative to its **destination**, not its location inside this skill. For all three compiled binaries run `bash "$shared/build-istudy.sh"` and, if needed, `bash "$shared/build-ifres.sh"`. They require Go, Rust/Cargo and Zig. The wrappers default to Go. Set `ISTUDY` or `IFRES` to an absolute executable path to select another build such as `rs/target/release/istudy` or `zig/zig-out/bin/ifres`. Node is needed to bundle the HTML.
    
    ## Write the input, not the generated layout
    
    The [working study template](../templates/study.json) compares three SMAs. A study object has `description`, optional `include`, `data`, optional `layout` and `indicators`. `data` and `indicators` are required after inheritance. Each file may include one parent, relative to itself. Nested objects merge, arrays are replaced by the nearer layer. No cycles. A relative CSV path is resolved first from the file supplying `data.file`, then the process working directory. Keep the former unambiguous.
    
    - Default include: `../../../shared/data/ant-settings.json` from an essay's `assets/`. This fixture describes ANT one-minute closing prices and volumes as `trade` records, including global and US sessions. The shared settings emit the last 2048 records with prior warmup, select 09:15–16:15 on 2026-12-11 in local clock time and mark session boundaries. Distinguish the visible selection from the full data window. Don't assume uninterrupted minutes or quote provenance beyond the fixture. Use `%H:%M` ticks for one day, a date plus time across days.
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
    # Acceptance review
    
    Read the final `readme.md` once as a trader, once as a mathematician, once as a skeptical maintainer. Fix substantive problems before polishing sentences.
    
    ## Argument and evidence
    
    - Can a reader state the question, the measured quantity, the practical implication and one way the interpretation fails? Does the ending actually answer the opening? Is the comparison fair to the alternatives?
    - Is the motto original across the series? Is the narrator reporting real work? Remove decorative biography, repeated jokes, vague claims and filler. Read transitions aloud. Confirm that the analogy predicts something and has an explicit stopping point.
    - Trace each historical date, default, “common” setting and attribution. Label adaptations and uncertainties. Check all five ports at the relevant branches. Never imply they agree if only one was run.
    - Recalculate at least one nontrivial result independently. Check warmup counts, boundary conditions, dimensions, sign, frequency convention, denominator guards and causality. Verify the Markdown renderer displays `$...$` and `$$...$$` correctly. A profitable-looking interval is not performance evidence.
    
    ## Assets and reproduction
    
    - Run `bash assets/run.sh` from the essay directory for a new-style runner. Use `--svg` when Playwright is available or export manually. Inspect all figures at reading size and full size. Open standalone HTML without network and SVG outside the viewer. Check dark background, cropping, line identities, units, tick density, margins, warmup gaps and correctness of annotations.
    - For every figure compare one plotted value, timestamp or transition with generated data. Verify the text against what is actually visible. Confirm a selected viewport, normalization or y-range has not made an inconvenient observation disappear. Distinguish empirical observations from ideal predictions.
    - Check each numbered settings stem has a matching fresh HTML and SVG. Keep local recipes, CSV, optional diagrams and permitted covers. Verify the `include` chain, relative links, image alt text, figure numbering, captions, attribution and context. Confirm the runner covers all settings. Remove only your own scratch outputs; no temporary `*-data.json`, `*-layout.json`, browser caches, build artifacts or machine-specific paths in the article.
    - Check each citation and `references.bib` record in both directions. Verify the APA list, year suffixes, DOI resolution, source identity, editions, cover permissions and actual access dates. Never silently treat an inaccessible source as read.
    - Inspect `git status --short`, `git diff --check` and untracked files. Confirm that the intended assets are trackable, no unrelated essays or binaries changed, and no sibling repository was modified. Report any blocked checks and give reproduction commands. If required artwork or evidence is missing, describe the result as a draft rather than publication-ready.
    #!/usr/bin/env bash
    set -euo pipefail
    shopt -s nullglob
    assets=$(cd "$(dirname "$0")" && pwd)
    shared=$(cd "$assets/../../../shared" && pwd)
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
        node "$shared/skills/indicator-essay/scripts/export-svg.cjs" "${charts[@]}"
    fi
    total 460
    drwxr-xr-x 5 dev dev   4096 Dec 29 21:23 .
    drwxr-xr-x 7 dev dev   4096 Dec 26 21:26 ..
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
    drwxr-xr-x 3 dev dev   4096 Dec 29 21:23 skills
    -rw-r--r-- 1 dev dev  81452 Dec 25 21:50 synthetic-data.html
    /usr/local/bin/go
    /usr/local/bin/zig
    /home/dev/.nvm/versions/node/v26.13.0/bin/node
    -rwxr-xr-x 1 dev dev 9.2M Dec 29 21:11 go/istudy
    -rwxr-xr-x 1 dev dev  63M Dec 29 22:01 zig/zig-out/bin/istudy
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
    ✓ • 0ms

## Activity

    $ base=notes/indicators/shared/skills/indicator-essay; tail -29 $base/references/indicator-study.md; cat $base/scripts/{export-svg,generate-synthetic}.cjs; cat notes/indicators/shared/make-study.sh; rg -n 'noise|Noise|multiSinusoid|sinusoid|constant|uniform' notes/indicators/shared/generators.js | head -95; ls -la ~/.cache/ms-playwright/; ls /tmp | rg 'playwright|svg|chrom|essay'; which convert rsvg-convert inkscape; node -p 'require.resolve("playwright")'; ls rs/target/release/istudy; ls -l notes/indicators/john-ehlers/auto-correlation-periodogram/assets; git ls-files notes/indicators/john-ehlers/auto-correlation-periodogram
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
    22:    'sinusoid',
    23:    'multiSinusoid',
    63:  /** Mulberry32 deterministic uniform PRNG returning values in [0, 1). */
    77:    const uniform = createUniformRng(seed);
    90:        u = 2 * uniform() - 1;
    91:        v = 2 * uniform() - 1;
    190:      noiseRatio = 0.0
    217:      this.noiseRatio = noiseRatio;
    238:      if (this.noiseRatio > delta) {
    239:        moniker = `${moniker} + noise(${this.noiseRatio.toFixed(2)})`;
    577:    const noiseRatio = clamp(Number(wf.noiseAmplitudeFraction) || 0, 0, 1);
    598:        phaseInPi, amplitude, minimalValue, isBiDirectional, noiseRatio
    653:      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
    683:      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
    710:      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
    740:      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
    778:      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
    782:    if (kind === 'sinusoid') {
    783:      const p = cfg.sinusoid || {};
    809:      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
    813:    if (kind === 'multiSinusoid') {
    814:      const p = cfg.multiSinusoid || {};
    855:      if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
    1083:   * Noise Application & Temporal Entity Synthesis
    1086:  function applyNoise(mids, waveformParams) {
    1088:    const noiseRatio = clamp(Number(wf.noiseAmplitudeFraction) || 0, 0, 1);
    1091:    if (noiseRatio <= 0) {
    1095:    const seed = numOr(wf.noiseSeed, 12345678);
    1096:    const uniform = createUniformRng(seed);
    1099:      samples[i] = m + m * noiseRatio * (2 * uniform() - 1);
    1209:        noiseAmplitudeFraction: 0,
    1210:        noiseSeed: 12345678,
    1278:      sinusoid: {
    1284:      multiSinusoid: {
    1312:      case 'sinusoid': return 'Single sinusoid';
    1313:      case 'multiSinusoid': return 'Multiple sinusoids';
    1320:      case 'multiSinusoid': return 'multi-sinusoid';
    1345:      sinusoid: { ...def.sinusoid, ...((userCfg && userCfg.sinusoid) || {}) },
    1346:      multiSinusoid: { ...def.multiSinusoid, ...((userCfg && userCfg.multiSinusoid) || {}) },
    1356:    const samples = applyNoise(mids, cfg.waveform);
    total 24
    drwxr-xr-x  6 dev dev 4096 Jul 15 18:01 .
    drwxr-xr-x 24 dev dev 4096 Dec 14 13:59 ..
    drwxr-xr-x  2 dev dev 4096 Jul 15 18:00 .links
    drwxr-xr-x  3 dev dev 4096 Jul 15 18:01 chromium-1228
    drwxr-xr-x  3 dev dev 4096 Jul 15 18:01 chromium_headless_shell-1228
    drwxr-xr-x  2 dev dev 4096 Jul 15 18:01 ffmpeg-1011
    essay-test
    zpano_essay_edit.py
    /usr/bin/convert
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
    rs/target/release/istudy
    total 3020
    -rwxr-xr-x 1 dev dev     137 Dec 26 20:55 run.sh
    -rw-r--r-- 1 dev dev 3081921 Dec 26 21:03 s01.html
    -rw-r--r-- 1 dev dev     634 Dec 26 21:03 s01.json
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/run.sh
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.json
    ✓ • 25ms

## Activity

    Searched the web for John F Ehlers Cycle Analytics for Traders Chapter 8 autocorrelation site:wiley.com

## Activity

    $ find /home/dev /tmp /usr/local/lib -path '*/playwright/package.json' -o -path '*/katex/package.json' -o -path '*/markdown-it/package.json' 2>/dev/null | head -35; sed -n '626,655p;782,852p;1191,1227p;1240,1255p' notes/indicators/shared/generators.js; cat notes/indicators/shared/skills/indicator-essay/scripts/generate-synthetic.cjs; ls -l ts/dist/cmd/istudy/main.js; rg -n 'heatmap.*[Mm]in|[Mm]in.*heatmap|valueMin|valueMax|gradientScale|heatmapColor' notes/indicators/shared/indicator-study.html | head -45; rg -n 'height|width|pricePaneHeight|heatmapPaneHeight|valueFormat' go/cmd/istudy/ -g '*.go' | head -30
    /home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/katex/package.json
    /home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/mermaid/node_modules/katex/package.json
    /home/dev/.nvm/versions/node/v26.13.0/lib/node_modules/@usebruno/cli/node_modules/markdown-it/package.json
    /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright/package.json
    /home/dev/.npm/_npx/ba4b5775a0ab44e2/node_modules/onnx-proto/node_modules/protobufjs/cli/node_modules/@types/markdown-it/package.json
    /home/dev/.npm/_npx/ba4b5775a0ab44e2/node_modules/onnx-proto/node_modules/protobufjs/cli/node_modules/markdown-it/package.json
    /home/dev/repos/chi/Mbng/node_modules/katex/package.json
    /home/dev/repos/chi/Mbng/node_modules/@types/katex/package.json
    /home/dev/repos/DS4/node_modules/protobufjs/cli/node_modules/@types/markdown-it/package.json
    /home/dev/repos/DS4/node_modules/protobufjs/cli/node_modules/markdown-it/package.json
    /home/dev/.vscode-server/bin/5333c1dd678257d8b3d71cbd683e0923ad2d3d0d/node_modules/katex/package.json
    /tmp/opencode/node_modules/katex/package.json
          return { mids, moniker };
        }
    
        if (kind === 'fbm') {
          const p = cfg.fbm || {};
          const activeCount = Math.max(2, sampleCount - offsetSamples);
          const templateLen = repetitionsCount > 0 ? waveformSamples : activeCount;
          const path = generateFbmPath(templateLen, p);
          const firstVal = path[0];
          const maxActive = repetitionsCount > 0 ? repetitionsCount * templateLen : Infinity;
          let lastVal = firstVal;
          for (let i = 0; i < sampleCount; i++) {
            if (i < offsetSamples) {
              mids[i] = firstVal;
            } else {
              const k = i - offsetSamples;
              if (k < maxActive) {
                lastVal = path[k % templateLen];
              }
              mids[i] = lastVal;
            }
          }
          const h = (Number(p.hurstExponent) || 0.63).toFixed(2);
          const algo = p.algorithm === 'circulant' ? 'circulant' : 'hosking';
          const amp = formatCompactNumber(Number(p.amplitude) || 100);
          const minV = formatCompactNumber(numOr(p.minimalValue, 10));
          moniker = `${minV} + ${amp}\u2219fBm(H=${h}, ${algo}, seed=${Math.floor(Number(p.seed) || 0)})`;
          if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
          return { mids, moniker };
        }
        if (kind === 'sinusoid') {
          const p = cfg.sinusoid || {};
          const amplitude = Math.max(1e-9, Number(p.amplitude) || 100);
          const minimalValue = numOr(p.minimalValue, 10);
          const period = Math.max(2, Number(p.period) || 32);
          const phaseInPi = clamp(Number(p.phaseInPi) || 0, -1, 1);
          const omega = TWO_PI / period;
          const phase = phaseInPi * PI;
          const cycleLen = Math.max(2, Math.round(period));
          const maxActive = repetitionsCount > 0 ? repetitionsCount * cycleLen : Infinity;
    
          const evalAt = k => minimalValue + amplitude + amplitude * Math.cos(omega * k + phase);
          const firstVal = evalAt(0);
          let lastVal = firstVal;
          for (let i = 0; i < sampleCount; i++) {
            if (i < offsetSamples) {
              mids[i] = firstVal;
            } else {
              const k = i - offsetSamples;
              if (k < maxActive) {
                lastVal = evalAt(k);
              }
              mids[i] = lastVal;
            }
          }
          const phasePart = Math.abs(phaseInPi) > 0.00005 ? `, ${phaseInPi.toFixed(2)}\u2219\u03c0` : '';
          moniker = `${formatCompactNumber(minimalValue)} + ${formatCompactNumber(amplitude)}\u2219cos(2\u03c0t/${formatCompactNumber(period)}${phasePart})`;
          if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
          return { mids, moniker };
        }
    
        if (kind === 'multiSinusoid') {
          const p = cfg.multiSinusoid || {};
          const minimalValue = numOr(p.minimalValue, 10);
          const rawComponents = Array.isArray(p.components) && p.components.length > 0
            ? p.components
            : [{ amplitude: 60, period: 64, phaseInPi: 0 }];
    
          const components = rawComponents.map(c => ({
            amplitude: Math.max(1e-9, Number(c.amplitude) || 50),
            period: Math.max(2, Number(c.period) || 16),
            phaseInPi: clamp(Number(c.phaseInPi) || 0, -1, 1),
          }));
    
          const maxActive = repetitionsCount > 0 ? repetitionsCount * waveformSamples : Infinity;
          const evalAt = function(k) {
            let sum = minimalValue;
            for (let m = 0; m < components.length; m++) {
              const comp = components[m];
              sum += comp.amplitude * (1 + Math.cos((TWO_PI * k) / comp.period + comp.phaseInPi * PI));
            }
            return sum;
          };
    
          const firstVal = evalAt(0);
          let lastVal = firstVal;
          for (let i = 0; i < sampleCount; i++) {
            if (i < offsetSamples) {
              mids[i] = firstVal;
            } else {
              const k = i - offsetSamples;
              if (k < maxActive) {
                lastVal = evalAt(k);
              }
              mids[i] = lastVal;
            }
          }
    
          const parts = components.map(c => {
            const ph = Math.abs(c.phaseInPi) > 0.00005 ? `,${c.phaseInPi.toFixed(2)}\u03c0` : '';
            return `${formatCompactNumber(c.amplitude)}\u2219cos(2\u03c0t/${formatCompactNumber(c.period)}${ph})`;
          };
        }
        return out;
      }
    
      /* -------------------------------------------------------------------------
       * Default Configuration & Dataset Generation
       * ----------------------------------------------------------------------- */
    
      function defaultConfig() {
        return {
          entityKind: 'bar',
          generatorKind: 'chirp',
          sampleCount: 256,
          waveform: {
            waveformSamples: 128,
            offsetSamples: 0,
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
            spreadFraction: 0.02,
            askSize: 100,
            chirpSweep: 'linearPeriod',
            isBiDirectional: true,
            warmUpPeriods: 0,
          },
          fbm: {
            amplitude: 100,
            minimalValue: 10,
            hurstExponent: 0.63,
            algorithm: 'hosking',
            seed: 123456789,
            normalize: true,
          },
          gbm: {
            amplitude: 100,
            minimalValue: 10,
            drift: 0.05,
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
    -rw-r--r-- 1 dev dev 3410 Dec 29 21:49 ts/dist/cmd/istudy/main.js
    2060:            if (minIntensity > d.valueMin) minIntensity = d.valueMin;
    2061:            if (maxIntensity < d.valueMax) maxIntensity = d.valueMax;
    2142:            const img = heatColumn(this.yValue, d, periodMin, periodRes, periodInverted, d.valueMin, d.valueMax,
    2175:function heatColumn(yValue, heatmap, periodMin, periodRes, periodInverted, min, max, color, invertColor, width, height) {
    go/cmd/istudy/study.go:75:    Width                any            `json:"width"`
    go/cmd/istudy/study.go:76:    WidthMin             *int           `json:"widthMin"`
    go/cmd/istudy/study.go:77:    WidthMax             *int           `json:"widthMax"`
    go/cmd/istudy/study.go:87:    PricePaneHeight      any            `json:"pricePaneHeight"`
    go/cmd/istudy/study.go:89:    HeatmapPaneHeight    any            `json:"heatmapPaneHeight"`
    go/cmd/istudy/study.go:111:    Width          *float64         `json:"width"`
    go/cmd/istudy/study.go:122:    Width float64 `json:"width,omitempty"`
    go/cmd/istudy/study.go:229:    Width                any             `json:"width"`
    go/cmd/istudy/study.go:230:    WidthMin             *int            `json:"widthMin,omitempty"`
    go/cmd/istudy/study.go:231:    WidthMax             *int            `json:"widthMax,omitempty"`
    go/cmd/istudy/study.go:255:    Height      int  `json:"height"`
    go/cmd/istudy/study.go:263:    Height                      any                 `json:"height,omitempty"`
    go/cmd/istudy/study.go:264:    ValueFormat                 string              `json:"valueFormat,omitempty"`
    go/cmd/istudy/study.go:278:    Width         float64 `json:"width,omitempty"`
    go/cmd/istudy/study.go:309:    Width  float64 `json:"width,omitempty"`
    go/cmd/istudy/study.go:1341:    width := opts.Width
    go/cmd/istudy/study.go:1342:    if width == nil {
    go/cmd/istudy/study.go:1343:        width = "100%"
    go/cmd/istudy/study.go:1345:    widthMin := opts.WidthMin
    go/cmd/istudy/study.go:1346:    if widthMin == nil && opts.WidthMax == nil {
    go/cmd/istudy/study.go:1348:        widthMin = &defaultMin
    go/cmd/istudy/study.go:1374:        Width:                width,
    go/cmd/istudy/study.go:1375:        WidthMin:             widthMin,
    go/cmd/istudy/study_test.go:60:            { "value": 70, "color": "#ef5350", "width": 0.5, "dash": "3,3" },
    go/cmd/istudy/study_test.go:61:            { "value": 30, "color": "#26a69a", "width": 0.5, "dash": "3,3" }
    go/cmd/istudy/timezone.go:95:    blockSize := func(header int, width uint64) (uint64, error) {
    go/cmd/istudy/timezone.go:103:        return c[3]*(width+1) + c[4]*6 + c[5] + c[2]*(width+4) + c[0] + c[1], nil
    go/cmd/istudy/layout.go:12:    case "pricePaneHeight", "indicatorPaneHeight", "heatmapPaneHeight", "interpolation":
    ✓ • 34.13s

## Activity

    $ ls -la /tmp/essay-test; ls $(npm root -g); ls -d /tmp/*/node_modules/playwright*; sed -n '626,655p;782,852p;1191,1227p;1240,1255p' notes/indicators/shared/generators.js; cat notes/indicators/shared/skills/indicator-essay/scripts/generate-synthetic.cjs; ls -l ts/dist/cmd/istudy/main.js; rg -n 'heatmap.*[Mm]in|[Mm]in.*heatmap|valueMin|valueMax|gradientScale|heatmapColor' notes/indicators/shared/indicator-study.html | head -40; ls -la /tmp/ | rg 'node_modules|pw|play|chart'
    total 5788
    drwxr-xr-x    3 dev    dev        4096 Dec 29 22:01 .
    drwxrwxrwt 8850 nobody nogroup  593920 Dec 29 22:34 ..
    drwxr-xr-x    3 dev    dev        4096 Dec 29 21:23 common
    -rw-r--r--    1 dev    dev      116472 Dec 29 21:26 fr01.png
    -rw-r--r--    1 dev    dev      609695 Dec 29 21:58 go-data.json
    -rw-r--r--    1 dev    dev           2 Dec 29 21:58 go-layout.json
    -rw-r--r--    1 dev    dev       32269 Dec 29 21:23 linear-period-sweep.csv
    -rw-r--r--    1 dev    dev     1448731 Dec 29 21:26 preview.png
    -rw-r--r--    1 dev    dev      661288 Dec 29 21:58 py-data.json
    -rw-r--r--    1 dev    dev           2 Dec 29 21:58 py-layout.json
    -rw-r--r--    1 dev    dev      609743 Dec 29 21:58 rs-data.json
    -rw-r--r--    1 dev    dev           3 Dec 29 21:58 rs-layout.json
    -rw-r--r--    1 dev    dev       97381 Dec 29 21:26 s01.png
    -rw-r--r--    1 dev    dev       26099 Dec 29 21:26 s02.png
    -rw-r--r--    1 dev    dev      161624 Dec 29 21:26 s03.png
    -rw-r--r--    1 dev    dev       91498 Dec 29 21:26 s04.png
    lrwxrwxrwx    1 dev    dev          49 Dec 29 21:23 shared -> /home/dev/repos/chi/zpano/notes/indicators/shared
    -rw-r--r--    1 dev    dev      131333 Dec 29 22:01 step-test-data.json
    -rw-r--r--    1 dev    dev         906 Dec 29 22:01 step-test-layout.json
    -rw-r--r--    1 dev    dev        5838 Dec 29 21:23 step-up.csv
    -rw-r--r--    1 dev    dev       21397 Dec 29 21:23 three-sinusoids.csv
    -rw-r--r--    1 dev    dev      609695 Dec 29 21:58 ts-data.json
    -rw-r--r--    1 dev    dev           2 Dec 29 21:58 ts-layout.json
    -rw-r--r--    1 dev    dev         425 Dec 29 21:54 zero-go-data.json
    -rw-r--r--    1 dev    dev           2 Dec 29 21:54 zero-go-layout.json
    -rw-r--r--    1 dev    dev         421 Dec 29 21:54 zero-rs-data.json
    -rw-r--r--    1 dev    dev           3 Dec 29 21:54 zero-rs-layout.json
    -rw-r--r--    1 dev    dev         421 Dec 29 21:54 zero-ts-data.json
    -rw-r--r--    1 dev    dev           2 Dec 29 21:54 zero-ts-layout.json
    -rw-r--r--    1 dev    dev         425 Dec 29 21:54 zero-zig-data.json
    -rw-r--r--    1 dev    dev           2 Dec 29 21:54 zero-zig-layout.json
    -rw-r--r--    1 dev    dev          97 Dec 29 21:54 zero.json
    -rw-r--r--    1 dev    dev      609728 Dec 29 21:58 zig-data.json
    -rw-r--r--    1 dev    dev           2 Dec 29 21:58 zig-layout.json
    @angular
    @anthropic-ai
    @openai
    @usebruno
    npm
    npm-check-updates
    opencode-ai
    ls: cannot access '/tmp/*/node_modules/playwright*': No such file or directory
          return { mids, moniker };
        }
    
        if (kind === 'fbm') {
          const p = cfg.fbm || {};
          const activeCount = Math.max(2, sampleCount - offsetSamples);
          const templateLen = repetitionsCount > 0 ? waveformSamples : activeCount;
          const path = generateFbmPath(templateLen, p);
          const firstVal = path[0];
          const maxActive = repetitionsCount > 0 ? repetitionsCount * templateLen : Infinity;
          let lastVal = firstVal;
          for (let i = 0; i < sampleCount; i++) {
            if (i < offsetSamples) {
              mids[i] = firstVal;
            } else {
              const k = i - offsetSamples;
              if (k < maxActive) {
                lastVal = path[k % templateLen];
              }
              mids[i] = lastVal;
            }
          }
          const h = (Number(p.hurstExponent) || 0.63).toFixed(2);
          const algo = p.algorithm === 'circulant' ? 'circulant' : 'hosking';
          const amp = formatCompactNumber(Number(p.amplitude) || 100);
          const minV = formatCompactNumber(numOr(p.minimalValue, 10));
          moniker = `${minV} + ${amp}\u2219fBm(H=${h}, ${algo}, seed=${Math.floor(Number(p.seed) || 0)})`;
          if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
          return { mids, moniker };
        }
        if (kind === 'sinusoid') {
          const p = cfg.sinusoid || {};
          const amplitude = Math.max(1e-9, Number(p.amplitude) || 100);
          const minimalValue = numOr(p.minimalValue, 10);
          const period = Math.max(2, Number(p.period) || 32);
          const phaseInPi = clamp(Number(p.phaseInPi) || 0, -1, 1);
          const omega = TWO_PI / period;
          const phase = phaseInPi * PI;
          const cycleLen = Math.max(2, Math.round(period));
          const maxActive = repetitionsCount > 0 ? repetitionsCount * cycleLen : Infinity;
    
          const evalAt = k => minimalValue + amplitude + amplitude * Math.cos(omega * k + phase);
          const firstVal = evalAt(0);
          let lastVal = firstVal;
          for (let i = 0; i < sampleCount; i++) {
            if (i < offsetSamples) {
              mids[i] = firstVal;
            } else {
              const k = i - offsetSamples;
              if (k < maxActive) {
                lastVal = evalAt(k);
              }
              mids[i] = lastVal;
            }
          }
          const phasePart = Math.abs(phaseInPi) > 0.00005 ? `, ${phaseInPi.toFixed(2)}\u2219\u03c0` : '';
          moniker = `${formatCompactNumber(minimalValue)} + ${formatCompactNumber(amplitude)}\u2219cos(2\u03c0t/${formatCompactNumber(period)}${phasePart})`;
          if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
          return { mids, moniker };
        }
    
        if (kind === 'multiSinusoid') {
          const p = cfg.multiSinusoid || {};
          const minimalValue = numOr(p.minimalValue, 10);
          const rawComponents = Array.isArray(p.components) && p.components.length > 0
            ? p.components
            : [{ amplitude: 60, period: 64, phaseInPi: 0 }];
    
          const components = rawComponents.map(c => ({
            amplitude: Math.max(1e-9, Number(c.amplitude) || 50),
            period: Math.max(2, Number(c.period) || 16),
            phaseInPi: clamp(Number(c.phaseInPi) || 0, -1, 1),
          }));
    
          const maxActive = repetitionsCount > 0 ? repetitionsCount * waveformSamples : Infinity;
          const evalAt = function(k) {
            let sum = minimalValue;
            for (let m = 0; m < components.length; m++) {
              const comp = components[m];
              sum += comp.amplitude * (1 + Math.cos((TWO_PI * k) / comp.period + comp.phaseInPi * PI));
            }
            return sum;
          };
    
          const firstVal = evalAt(0);
          let lastVal = firstVal;
          for (let i = 0; i < sampleCount; i++) {
            if (i < offsetSamples) {
              mids[i] = firstVal;
            } else {
              const k = i - offsetSamples;
              if (k < maxActive) {
                lastVal = evalAt(k);
              }
              mids[i] = lastVal;
            }
          }
    
          const parts = components.map(c => {
            const ph = Math.abs(c.phaseInPi) > 0.00005 ? `,${c.phaseInPi.toFixed(2)}\u03c0` : '';
            return `${formatCompactNumber(c.amplitude)}\u2219cos(2\u03c0t/${formatCompactNumber(c.period)}${ph})`;
          };
        }
        return out;
      }
    
      /* -------------------------------------------------------------------------
       * Default Configuration & Dataset Generation
       * ----------------------------------------------------------------------- */
    
      function defaultConfig() {
        return {
          entityKind: 'bar',
          generatorKind: 'chirp',
          sampleCount: 256,
          waveform: {
            waveformSamples: 128,
            offsetSamples: 0,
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
            spreadFraction: 0.02,
            askSize: 100,
            chirpSweep: 'linearPeriod',
            isBiDirectional: true,
            warmUpPeriods: 0,
          },
          fbm: {
            amplitude: 100,
            minimalValue: 10,
            hurstExponent: 0.63,
            algorithm: 'hosking',
            seed: 123456789,
            normalize: true,
          },
          gbm: {
            amplitude: 100,
            minimalValue: 10,
            drift: 0.05,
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
    -rw-r--r-- 1 dev dev 3410 Dec 29 21:49 ts/dist/cmd/istudy/main.js
    2060:            if (minIntensity > d.valueMin) minIntensity = d.valueMin;
    2061:            if (maxIntensity < d.valueMax) maxIntensity = d.valueMax;
    2142:            const img = heatColumn(this.yValue, d, periodMin, periodRes, periodInverted, d.valueMin, d.valueMax,
    2175:function heatColumn(yValue, heatmap, periodMin, periodRes, periodInverted, min, max, color, invertColor, width, height) {
    srwxr-xr-x    1 dev    dev            0 May 14  2026 CoreFxPipe_PSHost.DCE36956.23315.None.pwsh
    srwxr-xr-x    1 dev    dev            0 May 14  2026 CoreFxPipe_PSHost.DCE36AF8.24606.None.pwsh
    drwx------    2 dev    dev         4096 Jul  7 17:42 MSBuildTemp0upweP
    drwx------    2 dev    dev         4096 Oct 28 15:46 MSBuildTemp5NwVpw
    drwx------    2 dev    dev         4096 Oct 28 15:46 MSBuildTemp7pwQyL
    drwx------    2 dev    dev         4096 May  5  2026 MSBuildTempJoLbpw
    drwx------    2 dev    dev         4096 Aug  7 14:51 MSBuildTempLnpwry
    drwx------    2 dev    dev         4096 Aug 12 11:45 MSBuildTempUpwSCq
    drwx------    2 dev    dev         4096 Nov  5 11:27 MSBuildTempgpwoMG
    drwx------    2 dev    dev         4096 Sep 28 17:10 MSBuildTemplBpwmL
    drwx------    2 dev    dev         4096 Aug  6 13:34 MSBuildTemppwj0X3
    drwx------    2 dev    dev         4096 Nov 18 09:56 MSBuildTempw00MHp
    drwx------    2 dev    dev         4096 Nov  2 16:10 MSBuildTempw04Ygh
    drwx------    2 dev    dev         4096 Nov 19 17:56 MSBuildTempw0dr2g
    drwx------    2 dev    dev         4096 Jun 19  2026 MSBuildTempw0w9FW
    drwx------    2 dev    dev         4096 Aug 11 15:31 MSBuildTempw12nOY
    drwx------    2 dev    dev         4096 Nov 23 19:47 MSBuildTempw28tG0
    drwx------    2 dev    dev         4096 Aug  6 14:51 MSBuildTempw2hk6l
    drwx------    2 dev    dev         4096 Aug 10 11:52 MSBuildTempw2m6De
    drwx------    2 dev    dev         4096 Aug  6 14:59 MSBuildTempw32A1r
    drwx------    2 dev    dev         4096 Aug  7 14:53 MSBuildTempw47LXf
    drwx------    2 dev    dev         4096 Sep  4 16:12 MSBuildTempw4nJac
    drwx------    2 dev    dev         4096 Oct 22 14:12 MSBuildTempw5TjFV
    drwx------    2 dev    dev         4096 Dec  9 14:31 MSBuildTempw5sv1m
    drwx------    2 dev    dev         4096 Nov 17 13:37 MSBuildTempw7H2Qz
    drwx------    2 dev    dev         4096 Oct 28 15:46 MSBuildTempw7Rm0X
    drwx------    2 dev    dev         4096 Aug  7 17:15 MSBuildTempw7RmFC
    drwx------    2 dev    dev         4096 Nov  5 11:27 MSBuildTempw8WOBL
    drwx------    2 dev    dev         4096 Nov 23 19:47 MSBuildTempw8YX4e
    drwx------    2 dev    dev         4096 Sep  1 11:03 MSBuildTempw9UXhm
    drwx------    2 dev    dev         4096 Sep  3 08:49 MSBuildTempwA6RpD
    drwx------    2 dev    dev         4096 Oct 19 12:05 MSBuildTempwA8EzS
    drwx------    2 dev    dev         4096 Nov 23 12:30 MSBuildTempwAGiPo
    drwx------    2 dev    dev         4096 Dec 22 13:13 MSBuildTempwAZsIs
    drwx------    2 dev    dev         4096 Oct 22 09:39 MSBuildTempwAwbCh
    drwx------    2 dev    dev         4096 Sep 28 16:04 MSBuildTempwBPzmS
    drwx------    2 dev    dev         4096 Sep 10 13:39 MSBuildTempwBijHr
    drwx------    2 dev    dev         4096 Aug 10 11:53 MSBuildTempwC9G0w
    drwx------    2 dev    dev         4096 Aug  6 15:32 MSBuildTempwCcLMT
    drwx------    2 dev    dev         4096 Sep 10 13:29 MSBuildTempwCeO5J
    drwx------    2 dev    dev         4096 Aug 25 10:36 MSBuildTempwDEdGK
    drwx------    2 dev    dev         4096 Nov 23 19:46 MSBuildTempwDOUYQ
    drwx------    2 dev    dev         4096 Sep  8 13:27 MSBuildTempwDZHYi
    drwx------    2 dev    dev         4096 Nov 18 10:42 MSBuildTempwDZe9r
    drwx------    2 dev    dev         4096 Oct 19 12:03 MSBuildTempwDwc1j
    drwx------    2 dev    dev         4096 Aug  7 14:52 MSBuildTempwEWBzx
    drwx------    2 dev    dev         4096 Aug 12 11:48 MSBuildTempwF5ans
    drwx------    2 dev    dev         4096 Aug  6 14:20 MSBuildTempwFKE9e
    drwx------    2 dev    dev         4096 Oct 22 13:49 MSBuildTempwFSrn3
    drwx------    2 dev    dev         4096 Jun 19  2026 MSBuildTempwGdzn2
    drwx------    2 dev    dev         4096 Oct 29 15:43 MSBuildTempwHUyC4
    drwx------    2 dev    dev         4096 Sep 30 16:00 MSBuildTempwHZvbn
    drwx------    2 dev    dev         4096 Nov 23 16:47 MSBuildTempwIHHaL
    drwx------    2 dev    dev         4096 Aug  6 13:32 MSBuildTempwIbYnU
    drwx------    2 dev    dev         4096 Nov 23 12:39 MSBuildTempwJYdue
    drwx------    2 dev    dev         4096 Oct 28 15:46 MSBuildTempwJzNUP
    drwx------    2 dev    dev         4096 Sep 28 17:03 MSBuildTempwKAW3M
    drwx------    2 dev    dev         4096 Oct 27 11:41 MSBuildTempwL9aPe
    drwx------    2 dev    dev         4096 Nov 11 16:44 MSBuildTempwMmtrJ
    drwx------    2 dev    dev         4096 Nov  2 17:08 MSBuildTempwNHlSA
    drwx------    2 dev    dev         4096 Oct 28 15:46 MSBuildTempwNxJ7o
    drwx------    2 dev    dev         4096 Sep 10 15:19 MSBuildTempwOVBAD
    drwx------    2 dev    dev         4096 Sep 10 15:19 MSBuildTempwOf4Zj
    drwx------    2 dev    dev         4096 Aug  6 15:00 MSBuildTempwOlNhj
    drwx------    2 dev    dev         4096 Oct 29 13:54 MSBuildTempwPXY4P
    drwx------    2 dev    dev         4096 Oct 27 11:41 MSBuildTempwPeM9e
    drwx------    2 dev    dev         4096 Jun 24  2026 MSBuildTempwPxkj4
    drwx------    2 dev    dev         4096 Jun 19  2026 MSBuildTempwQ8ka7
    drwx------    2 dev    dev         4096 Oct 28 15:46 MSBuildTempwQVWMn
    drwx------    2 dev    dev         4096 Jun  8  2026 MSBuildTempwQXsDh
    drwx------    2 dev    dev         4096 Aug  7 17:31 MSBuildTempwRG1su
    drwx------    2 dev    dev         4096 Aug 11 10:42 MSBuildTempwRYpGU
    drwx------    2 dev    dev         4096 Sep  1 11:03 MSBuildTempwRrSFY
    drwx------    2 dev    dev         4096 Sep  1 11:03 MSBuildTempwT61SS
    drwx------    2 dev    dev         4096 Sep 15 10:52 MSBuildTempwTCrOt
    drwx------    2 dev    dev         4096 Nov 23 12:26 MSBuildTempwTXt2x
    drwx------    2 dev    dev         4096 Oct 30 13:37 MSBuildTempwV6rrQ
    drwx------    2 dev    dev         4096 Aug  6 14:51 MSBuildTempwVu2oD
    drwx------    2 dev    dev         4096 Oct 29 13:54 MSBuildTempwWQnkp
    drwx------    2 dev    dev         4096 Aug 12 11:47 MSBuildTempwWk7Ls
    drwx------    2 dev    dev         4096 Nov  2 16:10 MSBuildTempwWwUsU
    drwx------    2 dev    dev         4096 Aug  6 15:25 MSBuildTempwX2CZn
    drwx------    2 dev    dev         4096 Oct 28 15:46 MSBuildTempwXgU8e
    drwx------    2 dev    dev         4096 Sep  8 14:32 MSBuildTempwY2BN5
    drwx------    2 dev    dev         4096 Aug 13 10:42 MSBuildTempwYSMk8
    drwx------    2 dev    dev         4096 Jun 19  2026 MSBuildTempwYsNug
    drwx------    2 dev    dev         4096 Nov 17 13:35 MSBuildTempwZuTa6
    drwx------    2 dev    dev         4096 Oct 28 15:46 MSBuildTempwbdk0d
    drwx------    2 dev    dev         4096 Nov 23 12:29 MSBuildTempwcQmHL
    drwx------    2 dev    dev         4096 Aug 11 10:43 MSBuildTempwcT3aP
    drwx------    2 dev    dev         4096 May  5  2026 MSBuildTempwcsL5X
    drwx------    2 dev    dev         4096 Sep 11 16:12 MSBuildTempwcufgU
    drwx------    2 dev    dev         4096 Aug  6 11:56 MSBuildTempwd3PEz
    drwx------    2 dev    dev         4096 Sep 16 11:42 MSBuildTempwdjJNb
    drwx------    2 dev    dev         4096 Nov 17 13:52 MSBuildTempwdkbM8
    drwx------    2 dev    dev         4096 Aug  7 14:47 MSBuildTempwemVUf
    drwx------    2 dev    dev         4096 Oct 19 12:05 MSBuildTempwfeIDJ
    drwx------    2 dev    dev         4096 Oct 28 15:46 MSBuildTempwfeNwu
    drwx------    2 dev    dev         4096 Aug  6 15:32 MSBuildTempwfzxdC
    drwx------    2 dev    dev         4096 Oct 29 12:01 MSBuildTempwgQ2OZ
    drwx------    2 dev    dev         4096 Oct 28 15:46 MSBuildTempwgaVXx
    drwx------    2 dev    dev         4096 Nov 23 14:24 MSBuildTempwhc8BH
    drwx------    2 dev    dev         4096 Sep  9 12:25 MSBuildTempwhtD91
    drwx------    2 dev    dev         4096 Oct  6 11:04 MSBuildTempwiOB0f
    drwx------    2 dev    dev         4096 Oct 15 16:14 MSBuildTempwiWg1S
    drwx------    2 dev    dev         4096 Sep 16 11:42 MSBuildTempwijvbh
    drwx------    2 dev    dev         4096 Jul  6 19:17 MSBuildTempwiyYN2
    drwx------    2 dev    dev         4096 May  5  2026 MSBuildTempwjiLfP
    drwx------    2 dev    dev         4096 Jun 26  2026 MSBuildTempwjyQII
    drwx------    2 dev    dev         4096 Jun  7  2026 MSBuildTempwkKeBd
    drwx------    2 dev    dev         4096 Aug  6 13:20 MSBuildTempwlAJI2
    drwx------    2 dev    dev         4096 Nov 23 12:37 MSBuildTempwlt0s7
    drwx------    2 dev    dev         4096 May 20  2026 MSBuildTempwm7RT2
    drwx------    2 dev    dev         4096 Sep  8 13:27 MSBuildTempwmWG0g
    drwx------    2 dev    dev         4096 Aug 10 11:28 MSBuildTempwmYcv4
    drwx------    2 dev    dev         4096 Oct  1 08:47 MSBuildTempwmiWlu
    drwx------    2 dev    dev         4096 Oct 15 15:05 MSBuildTempwnDOBp
    drwx------    2 dev    dev         4096 Oct 29 12:03 MSBuildTempwnFgG1
    drwx------    2 dev    dev         4096 Jul  6 19:22 MSBuildTempwnrJq7
    drwx------    2 dev    dev         4096 Nov 23 12:26 MSBuildTempwo57Kq
    drwx------    2 dev    dev         4096 Nov 17 13:36 MSBuildTempwoiPFu
    drwx------    2 dev    dev         4096 Aug  6 11:48 MSBuildTempwoyAt3
    drwx------    2 dev    dev         4096 Nov  9 14:25 MSBuildTempwpAv3r
    drwx------    2 dev    dev         4096 Jun 17  2026 MSBuildTempwqYQKp
    drwx------    2 dev    dev         4096 Dec  4 12:44 MSBuildTempwrMDzp
    drwx------    2 dev    dev         4096 Aug  6 14:20 MSBuildTempwrMQJE
    drwx------    2 dev    dev         4096 Oct 28 15:46 MSBuildTempwrakE3
    drwx------    2 dev    dev         4096 Aug  6 13:17 MSBuildTempwrp82Q
    drwx------    2 dev    dev         4096 Nov 23 11:18 MSBuildTempwsVTjq
    drwx------    2 dev    dev         4096 Oct 29 13:54 MSBuildTempwtItnW
    drwx------    2 dev    dev         4096 Sep 28 17:05 MSBuildTempwuXssv
    drwx------    2 dev    dev         4096 Nov 11 16:43 MSBuildTempwuhLUh
    drwx------    2 dev    dev         4096 Oct 28 15:46 MSBuildTempwut1zD
    drwx------    2 dev    dev         4096 Nov 17 13:36 MSBuildTempwv0Qin
    drwx------    2 dev    dev         4096 Oct 28 15:46 MSBuildTempwvXlih
    drwx------    2 dev    dev         4096 Jun  6  2026 MSBuildTempwwCxx5
    drwx------    2 dev    dev         4096 Oct 28 15:46 MSBuildTempwwm675
    drwx------    2 dev    dev         4096 Sep  8 14:32 MSBuildTempwxPr79
    drwx------    2 dev    dev         4096 Nov 23 19:47 MSBuildTempwxoDLT
    drwx------    2 dev    dev         4096 Jun 17  2026 MSBuildTempwyoqSV
    drwx------    2 dev    dev         4096 Nov 23 12:29 MSBuildTempwysglN
    drwx------    2 dev    dev         4096 Nov 17 13:51 MSBuildTempwzOmyw
    drwx------    2 dev    dev         4096 Sep  9 14:59 MSBuildTempwzprwb
    drwx------    2 dev    dev         4096 Oct 19 12:10 MSBuildTempyDpwUX
    ✓ • 118ms

## Activity

    $ sed -n '684,715p;1190,1214p;1250,1264p' notes/indicators/shared/generators.js; cat notes/indicators/shared/skills/indicator-essay/scripts/generate-synthetic.cjs; ls -l ts/dist/cmd/istudy/main.js; rg -n 'heatmap.*[Mm]in|[Mm]in.*heatmap|valueMin|valueMax|gradientScale|heatmapColor' notes/indicators/shared/indicator-study.html | head -40; ls /tmp/node_modules/ 2>/dev/null | head; ls -d ~/.npm/_npx/*/node_modules/playwright /home/dev/repos/chi/*/node_modules/playwright; which apply_patch; ls /tmp/AGENTS.md
          return { mids, moniker };
        }
    
        if (kind === 'step') {
          const p = cfg.step || {};
          const value1 = numOr(p.value1, 10);
          const length1 = Math.max(1, Math.floor(numOr(p.length1, 64)));
          const value2 = numOr(p.value2, 100);
          const length2 = Math.max(1, Math.floor(numOr(p.length2, 192)));
          const cycleLen = length1 + length2;
    
          let lastVal = value1;
          for (let i = 0; i < sampleCount; i++) {
            if (i < offsetSamples) {
              mids[i] = value1;
            } else {
              const k = i - offsetSamples;
              if (repetitionsCount <= 1) {
                lastVal = k < length1 ? value1 : value2;
              } else if (k < repetitionsCount * cycleLen) {
                lastVal = (k % cycleLen) < length1 ? value1 : value2;
              }
              mids[i] = lastVal;
            }
          }
          moniker = `step(${formatCompactNumber(value1)}[${length1}] \u279c ${formatCompactNumber(value2)}[${length2}])`;
          if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
          return { mids, moniker };
        }
    
        if (kind === 'square') {
          const p = cfg.square || {};
            value: samples[i],
          };
        }
        return out;
      }
    
      /* -------------------------------------------------------------------------
       * Default Configuration & Dataset Generation
       * ----------------------------------------------------------------------- */
    
      function defaultConfig() {
        return {
          entityKind: 'bar',
          generatorKind: 'chirp',
          sampleCount: 256,
          waveform: {
            waveformSamples: 128,
            offsetSamples: 0,
            repetitionsCount: 0,
            noiseAmplitudeFraction: 0,
            noiseSeed: 12345678,
          },
          time: {
            startDate: '2025-01-02',
            timeGranularity: 'day1',
            normalize: true,
          },
          gbm: {
            amplitude: 100,
            minimalValue: 10,
            drift: 0.05,
            volatility: 0.2,
            seed: 123456789,
            normalize: true,
          },
          step: {
            value1: 10,
            length1: 64,
            value2: 100,
            length2: 192,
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
    -rw-r--r-- 1 dev dev 3410 Dec 29 21:49 ts/dist/cmd/istudy/main.js
    2060:            if (minIntensity > d.valueMin) minIntensity = d.valueMin;
    2061:            if (maxIntensity < d.valueMax) maxIntensity = d.valueMax;
    2142:            const img = heatColumn(this.yValue, d, periodMin, periodRes, periodInverted, d.valueMin, d.valueMax,
    2175:function heatColumn(yValue, heatmap, periodMin, periodRes, periodInverted, min, max, color, invertColor, width, height) {
    ls: cannot access '/home/dev/repos/chi/*/node_modules/playwright': No such file or directory
    /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright
    /home/dev/.codex/tmp/arg0-linux/codex-arg0KtgsAo/apply_patch
    ls: cannot access '/tmp/AGENTS.md': No such file or directory
    ✗ (2) • 0ms

## Activity

    $ sed -n '2040,2075p;2129,2216p' notes/indicators/shared/indicator-study.html; sed -n '245,264p;296,325p' notes/indicators/shared/generators.js; ls -la ~/.npm/_npx/*/node_modules/playwright/package.json; cat notes/indicators/shared/skills/indicator-essay/examples/writing-examples.md | head -50; command -v pandoc; ls -l go/istudy; rg 'pricePaneHeight|heatmapPaneHeight|timeTicksFormat' go/cmd/istudy -n | head -20; git status --porcelain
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
          item.path.attr('x1', 0).attr('y1', y).attr('x2', item.contentWidth).attr('y2', y);
          if (window._DEBUG) console.log('indicator horiz:', item.value, 'y=', y, 'w=', item.contentWidth);
        });
        this.indicatorLines.forEach(item => item.path.attr('d', item.line));
        if (this.yAxisLeft) this.groupAxisLeft.call(this.yAxisLeft);
        if (this.yAxisRight) this.groupAxisRight.call(this.yAxisRight);
        drawAnnotations(this.annotations, timeScale, this.yValue, lh.content.width, block.height);
        setupDraggableAnnotations(this.annotations, timeScale, this.yValue, lh.content.width, block.height, onDragEnd);
      };
    
      pane.setIndicatorDatum = function() {
        this.indicatorBands.forEach(item => item.path.datum(item.data));
        this.indicatorLineAreas.forEach(item => item.path.datum(item.data));
        this.indicatorLines.forEach(item => item.path.datum(item.data));
      };
    
      return pane;
    }
    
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
    -rw-r--r-- 1 dev dev 1559 Jul 15 17:59 /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright/package.json
    # Voice calibration, not a phrase bank
    
    These are original fragments demonstrating decisions. Do not reuse their jokes, mottos or opening lines in the series.
    
    **Opening.** Instead of “Moving averages are powerful tools widely used to identify trends,” try:
    
    > Yesterday's three closes were 90, 105 and 105. Today the price fell to 102. The three-day mean, evidently not paying attention, rose from 100 to 104. I want to know which of the two is telling the truth.
    
    The arithmetic is reproducible. The new price displaced 90, not 105. No autobiographical pretext was needed.
    
    **From a formula to a question.** Instead of “The smoothing factor controls responsiveness,” try:
    
    > Suppose the price jumps and then has the good manners to sit still. With each observation the filter keeps a fraction $1-\alpha$ of its old error. At $\alpha=0.1$, ten observations leave $0.9^{10}$, about 35%, of the original discrepancy. What exactly did we mean by a fast average?
    
    **Where the analogy stops.** Instead of “Prices have momentum just like massive particles,” try:
    
    > A thermometer takes time to notice that I've moved it from the kitchen to the fridge. We can estimate its time constant quite nicely. It would be rash to conclude that the kitchen is cooling exponentially.
    
    **A surprising chart.** Instead of “The graph clearly confirms excellent frequency resolution,” use a result-specific observation, only after checking the figure:
    
    > I put three tones in. At this contrast I can make out one ridge. Before blaming the other two for poor attendance, I'd like to see the numbers before the display transform.
    
    **A trading interpretation.** Replace “An RSI above 70 means sell” with a testable distinction:
    
    > A run of gains can keep the ratio near its upper limit. The first close above 70 and the first close back below 70 are two different events. A rule that waits for the second has volunteered to wait an unspecified length of time.
    
    **A close.** Avoid “In conclusion, no indicator is perfect.” Return to the original discrepancy:
    
    > Both numbers were telling the truth. I had asked the price about yesterday and the average about three days ago.
    /usr/bin/pandoc
    -rwxr-xr-x 1 dev dev 9593043 Dec 29 21:11 go/istudy
    go/cmd/istudy/study.go:84:    TimeTicksFormat      string         `json:"timeTicksFormat"`
    go/cmd/istudy/study.go:87:    PricePaneHeight      any            `json:"pricePaneHeight"`
    go/cmd/istudy/study.go:89:    HeatmapPaneHeight    any            `json:"heatmapPaneHeight"`
    go/cmd/istudy/study.go:239:    TimeTicksFormat      string          `json:"timeTicksFormat,omitempty"`
    go/cmd/istudy/layout.go:12:    case "pricePaneHeight", "indicatorPaneHeight", "heatmapPaneHeight", "interpolation":
    go/cmd/istudy/settings.json:25:    "timeTicksFormat": "%Y-%m-%d",
    go/cmd/istudy/settings.json:27:    "pricePaneHeight": 300,
    go/cmd/istudy/settings.json:29:    "heatmapPaneHeight": 120,
    go/cmd/istudy/README.md:155:| `timeTicksFormat` | `string` | `"%Y-%m-%d"` | D3 time format string for X-axis tick labels. |
    go/cmd/istudy/README.md:158:| `pricePaneHeight` | `number \| string` | `300` | Height of `pricePane` (pixels or percentage string such as `"35%"`). |
    go/cmd/istudy/README.md:160:| `heatmapPaneHeight` | `number \| string` | `120` | Default height of `indicatorPanes` entries containing a heatmap. |
    go/cmd/istudy/README.md:191:Annotation objects and their nested fields are passed through without interpreting their times or timezone settings. The tool consumes `pricePaneHeight`, `indicatorPaneHeight`, `heatmapPaneHeight`, and `interpolation` to configure generation; these four keys are omitted from the output root. An explicit `pricePane.height` or `indicatorPanes[i].height` takes precedence over a generated height.
    go/cmd/istudy/README.md:294:    "pricePaneHeight": 320
    ✓ • 0ms

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html

## Activity

    Searched the web for site:traders.com "Measuring Market Cycles" September 2016 autocorrelation Ehlers

## Assistant

The viewer rescales each heatmap column. I’ll measure the raw scores so the book’s fading signal doesn’t disappear from the comparison.

## Activity

    $ cd notes/indicators/john-ehlers/auto-correlation-periodogram/assets && apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: run.sh
        @@
        -DOWN=../../../shared
        -UP=../john-ehlers/auto-correlation-periodogram/assets
        +set -euo pipefail
        +assets=$(cd "$(dirname "$0")" && pwd)
        +shared=$(cd "$assets/../../../shared" && pwd)
        +skill="$shared/skills/indicator-essay"
        
        -cd $DOWN
        -./make-study.sh $UP s01
        -cd $UP
        +for recipe in "$assets/tone.json" "$skill/recipes/linear-period-sweep.json" \
        +              "$skill/recipes/three-sinusoids.json" "$assets/noise.json"; do
        +    node "$skill/scripts/generate-synthetic.cjs" "$recipe" "$assets/$(basename "$recipe" .json).csv"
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
        +    node "$skill/scripts/export-svg.cjs" "${charts[@]}"
        +fi
        *** Add File: tone.json
        +{
        +    "entityKind": "scalar",
        +    "generatorKind": "sinusoid",
        +    "sampleCount": 768,
        +    "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        +    "sinusoid": { "minimalValue": 95, "amplitude": 5, "period": 20, "phaseInPi": 0 }
        +}
        *** Add File: noise.json
        +{
        +    "entityKind": "scalar",
        +    "generatorKind": "step",
        +    "sampleCount": 2048,
        +    "waveform": { "noiseAmplitudeFraction": 0.01, "noiseSeed": 1729, "repetitionsCount": 0 },
        +    "step": { "value1": 100, "length1": 1024, "value2": 100, "length2": 1024 }
        +}
        *** Add File: s02.json
        +{
        +  "description": "ANT · article, 3–48 bars · enhancement off",
        +  "include": "../../../shared/data/ant-settings.json",
        +  "layout": { "timeTicksFormat": "%H:%M" },
        +  "indicators": [
        +    {
        +      "identifier": "autoCorrelationPeriodogram",
        +      "params": { "source": "article", "minPeriod": 3, "maxPeriod": 48, "averagingLength": 3, "enhanceResolution": false },
        +      "outputs": {
        +        "0": { "group": "spectrum", "gradient": ["#120006","#3d0012","#72001d","#a9002b","#d4003d","#f0004f","#ff5270","#fbe4cf"] },
        +        "1": { "group": "spectrum", "color": "#FFFFFF", "width": 0.5, "interpolation": "cardinal" }
        +      }
        +    }
        +  ]
        +}
        *** Add File: s03.json
        +{
        +  "description": "One tone · article, 8–48 samples",
        +  "data": { "file": "./tone.csv", "type": "scalar", "key": "tone", "mnemonic": "20-sample cosine", "delimiter": ";", "hasHeader": false },
        +  "layout": {
        +    "width": "100%", "widthMin": 600, "margin": { "top": 5, "right": 35 },
        +    "axisLeft": true, "axisRight": false, "crosshair": true, "nav": false,
        +    "pricePaneHeight": 140, "heatmapPaneHeight": 240, "volumeInPricePane": false,
        +    "timeTicksFormat": "%Y-%m", "timeAnnotationFormat": "%Y-%m-%d", "interpolation": "linear"
        +  },
        +  "indicators": [
        +    {
        +      "identifier": "autoCorrelationPeriodogram",
        +      "params": { "source": "article", "minPeriod": 8, "maxPeriod": 48, "averagingLength": 3, "enhanceResolution": false },
        +      "outputs": {
        +        "0": { "group": "spectrum", "gradient": ["#120006","#3d0012","#72001d","#a9002b","#d4003d","#f0004f","#ff5270","#fbe4cf"] },
        +        "1": { "group": "spectrum", "color": "#FFFFFF", "width": 1, "interpolation": "linear" }
        +      }
        +    }
        +  ]
        +}
        *** Add File: s04.json
        +{
        +  "description": "Linear period sweep · article, 3–48 samples",
        +  "include": "s03.json",
        +  "data": { "file": "./linear-period-sweep.csv", "key": "sweep", "mnemonic": "8 to 40 samples per cycle" },
        +  "indicators": [
        +    {
        +      "identifier": "autoCorrelationPeriodogram",
        +      "params": { "source": "article", "minPeriod": 3, "maxPeriod": 48, "averagingLength": 3, "enhanceResolution": false },
        +      "outputs": {
        +        "0": { "group": "spectrum", "gradient": ["#120006","#3d0012","#72001d","#a9002b","#d4003d","#f0004f","#ff5270","#fbe4cf"] },
        +        "1": { "group": "spectrum", "color": "#FFFFFF", "width": 1, "interpolation": "linear" }
        +      }
        +    }
        +  ]
        +}
        *** Add File: s05.json
        +{
        +  "description": "Three tones · article, 3–48 samples",
        +  "include": "s04.json",
        +  "data": { "file": "./three-sinusoids.csv", "key": "mixture", "mnemonic": "8 + 16 + 32 samples per cycle" }
        +}
        *** Add File: s06.json
        +{
        +  "description": "ANT · article (upper) and book (lower), 10–48 bars",
        +  "include": "../../../shared/data/ant-settings.json",
        +  "layout": { "timeTicksFormat": "%H:%M", "pricePaneHeight": 180, "heatmapPaneHeight": 190 },
        +  "indicators": [
        +    {
        +      "identifier": "autoCorrelationPeriodogram",
        +      "params": { "source": "article", "minPeriod": 10, "maxPeriod": 48, "averagingLength": 3, "enhanceResolution": false },
        +      "outputs": {
        +        "0": { "group": "article", "gradient": ["#120006","#3d0012","#72001d","#a9002b","#d4003d","#f0004f","#ff5270","#fbe4cf"] },
        +        "1": { "group": "article", "color": "#FFFFFF", "width": 1, "interpolation": "linear" }
        +      }
        +    },
        +    {
        +      "identifier": "autoCorrelationPeriodogram",
        +      "params": { "source": "book", "minPeriod": 10, "maxPeriod": 48, "averagingLength": 3, "enhanceResolution": false },
        +      "outputs": {
        +        "0": { "group": "book", "gradient": ["#120006","#3d0012","#72001d","#a9002b","#d4003d","#f0004f","#ff5270","#fbe4cf"] },
        +        "1": { "group": "book", "color": "#FFFFFF", "width": 1, "interpolation": "linear" }
        +      }
        +    }
        +  ]
        +}
        *** Add File: s07.json
        +{
        +  "description": "Uniform noise · article, 8–48 samples",
        +  "include": "s03.json",
        +  "data": { "file": "./noise.csv", "key": "noise", "mnemonic": "Uniform noise around 100 · seed 1729" },
        +  "layout": { "timeTicksFormat": "%Y-%m", "nav": true, "selection": { "from": "2025-09-15", "to": "2026-11-30" } }
        +}
        *** End Patch
        PATCH
        NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules bash run.sh --svg
    Success. Updated the following files:
    A tone.json
    A noise.json
    A s02.json
    A s03.json
    A s04.json
    A s05.json
    A s06.json
    A s07.json
    M run.sh
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/tone.csv: Single sinusoid (scalar, 768 samples, day1), 95 + 5∙cos(2πt/20)
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/linear-period-sweep.csv: Chirp (scalar, 1120 samples, day1), warmup(12∙8) + 95 + 5∙chirp(linPer, 1024, 8 ➜ 40)
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/three-sinusoids.csv: Multiple sinusoids (scalar, 768 samples, day1), 94 + 2∙cos(2πt/8) + 2∙cos(2πt/16) + 2∙cos(2πt/32)
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/noise.csv: Step (scalar, 2048 samples, day1), step(100[1024] ➜ 100[1024]) + noise(0.01)
    wrote /tmp/tmp.5RmlsOCYqJ/chart-data.json and /tmp/tmp.5RmlsOCYqJ/chart-layout.json
    wrote /tmp/tmp.9AMkDFPuEh/chart-data.json and /tmp/tmp.9AMkDFPuEh/chart-layout.json
    wrote /tmp/tmp.FYRD3Dqj6t/chart-data.json and /tmp/tmp.FYRD3Dqj6t/chart-layout.json
    wrote /tmp/tmp.PBhkoRIDST/chart-data.json and /tmp/tmp.PBhkoRIDST/chart-layout.json
    wrote /tmp/tmp.4OPyezoYn2/chart-data.json and /tmp/tmp.4OPyezoYn2/chart-layout.json
    wrote /tmp/tmp.7hqY1SdvLT/chart-data.json and /tmp/tmp.7hqY1SdvLT/chart-layout.json
    wrote /tmp/tmp.PXC1P5TnZm/chart-data.json and /tmp/tmp.PXC1P5TnZm/chart-layout.json
    browserType.launch: Target page, context or browser has been closed
    Browser logs:
    
    <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-dZystz --remote-debugging-pipe --no-startup-window
    <launched> pid=221
    [pid=221][err] [1229/224354.618920:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
    Call log:
      - <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-dZystz --remote-debugging-pipe --no-startup-window
      - <launched> pid=221
      - [pid=221][err] [1229/224354.618920:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
      - [pid=221] <gracefully close start>
      - [pid=221] <kill>
      - [pid=221] <will force kill>
      - [pid=221] <process did exit: exitCode=null, signal=SIGTRAP>
      - [pid=221] starting temporary directories cleanup
      - [pid=221] finished temporary directories cleanup
      - [pid=221] <gracefully close end>
    
    Check Playwright and Chromium, or use Save SVG in the viewer.
    ✗ (1) • 1.64s

## Activity

    $ NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules node notes/indicators/shared/skills/indicator-essay/scripts/export-svg.cjs notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s0?.html
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s02.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s03.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s04.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s05.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s06.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s07.svg
    ✓ • 6.85s

## Activity

    $ git status --short; dir=notes/indicators/john-ehlers/auto-correlation-periodogram/assets; head -3 $dir/{tone,noise,linear-period-sweep,three-sinusoids}.csv; sed -n '244,273p' notes/indicators/shared/generators.js; rg 'loadFile\(\{"description"' $dir/s06.html | cut -c1-300; rg 'loadFile\(\{"axis' $dir/{s03,s06}.html | cut -c1-1100; sed -n '35,77p' ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/content.md; ls -l /tmp/ | rg 'acp-' | head; ls -d /tmp/essay-acp-* || :; which bibtex; ls /usr/share/javascript/mathjax/
     M notes/indicators/john-ehlers/auto-correlation-periodogram/assets/run.sh
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/linear-period-sweep.csv
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/noise.csv
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/noise.json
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
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/three-sinusoids.csv
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/tone.csv
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/tone.json
    ==> notes/indicators/john-ehlers/auto-correlation-periodogram/assets/tone.csv <==
    # Single sinusoid (scalar, 768 samples, day1)
    # 95 + 5∙cos(2πt/20)
    # time;value
    
    ==> notes/indicators/john-ehlers/auto-correlation-periodogram/assets/noise.csv <==
    # Step (scalar, 2048 samples, day1)
    # step(100[1024] ➜ 100[1024]) + noise(0.01)
    # time;value
    
    ==> notes/indicators/john-ehlers/auto-correlation-periodogram/assets/linear-period-sweep.csv <==
    # Chirp (scalar, 1120 samples, day1)
    # warmup(12∙8) + 95 + 5∙chirp(linPer, 1024, 8 ➜ 40)
    # time;value
    
    ==> notes/indicators/john-ehlers/auto-correlation-periodogram/assets/three-sinusoids.csv <==
    # Multiple sinusoids (scalar, 768 samples, day1)
    # 94 + 2∙cos(2πt/8) + 2∙cos(2πt/16) + 2∙cos(2πt/32)
    # time;value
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
          if (this.angle > TWO_PI) {
            this.angle -= TWO_PI;
          } else if (this.angle < -TWO_PI) {
            this.angle += TWO_PI;
          }
    loadFile({"description":"ANT · article (upper) and book (lower), 10–48 bars","series":{"ant":{"type":"trade","mnemonic":"ANT@NASDAQ-GS, US03703U1079, 1min","description":"Anthropic, PBC Class A Common Stock, 1 minute closing price, including global session","data":[{"time":"2026-12-10T08:50:00","
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s03.html:loadFile({"axisLeft":true,"axisRight":false,"crosshair":true,"description":"One tone · article, 8–48 samples","indicatorPanes":[{"heatmap":{"gradient":["#120006","#3d0012","#72001d","#a9002b","#d4003d","#f0004f","#ff5270","#fbe4cf"],"invertGradient":false,"series":"acp-8-48-3"},"height":240,"lines":[{"color":"#FFFFFF","interpolation":"linear","series":"acp-dc-8-48-3","width":1}],"valueFormat":",.0f","valueMarginPercentageFactor":0.05}],"margin":{"bottom":5,"left":0,"right":35,"top":5},"nav":false,"pricePane":{"height":140,"series":["tone"],"valueFormat":",.2f","valueMarginPercentageFactor":0.05},"timeAnnotationFormat":"%Y-%m-%d","timeTicksFormat":"%Y-%m","volumeInPricePane":false,"width":"100%","widthMin":600}, 'embedded layout');
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s06.html:loadFile({"axisLeft":true,"axisRight":false,"crosshair":true,"description":"ANT · article (upper) and book (lower), 10–48 bars","indicatorPanes":[{"heatmap":{"gradient":["#120006","#3d0012","#72001d","#a9002b","#d4003d","#f0004f","#ff5270","#fbe4cf"],"invertGradient":false,"series":"acp-10-48-3"},"height":190,"lines":[{"color":"#FFFFFF","interpolation":"linear","series":"acp-dc-10-48-3","width":1}],"valueFormat":",.0f","valueMarginPercentageFactor":0.05},{"heatmap":{"gradient":["#120006","#3d0012","#72001d","#a9002b","#d4003d","#f0004f","#ff5270","#fbe4cf"],"invertGradient":false,"series":"acp-10-48-3-book"},"height":190,"lines":[{"color":"#FFFFFF","interpolation":"linear","series":"acp-dc-10-48-3-book","width":1}],"valueFormat":",.0f","valueMarginPercentageFactor":0.05}],"margin":{"bottom":5,"left":0,"right":35,"top":5},"nav":true,"navigationPane":{"hasArea":true,"hasLine":false,"hasTimeAxis":true,"height":30},"pricePane":{"annotations":[{"timeZone":"local","type":"zone-daily","zones":[{"color":"rgba(33, 15
    
    The measured market cycles for SPY in 2015 are shown in Figure 1, where I used the autocorrelation periodogram for the measurement. The spectral display is shown below the bar chart. The horizontal scale of the spectral display is exactly the same as the scale for the bar chart. The vertical scale is the length of the cyclic components in the spectrum. The color on the display indicates the amplitude of the spectrum components as a continuum at every location of time and cycle period. The color ranges from white hot (yellow) at the maximum amplitude, through red hot, to ice cold (black) over a 20-decibel range. The autocorrelation periodogram uses a 48-bar block of data for each day on the chart because the vertical scale has a maximum of a 48-bar cycle period and it is necessary to use at least one full cycle period of the longest cycle for the measurement. If the scale were limited to 24 bars, for example, the length of the data used could be halved.
    
    ![Figure 1: Measured market cycles for SPY in 2015. Here you see the dominant cycle periods and periods where there were no useful cycles. The color ranges from white hot (yellow) at the maximum amplitude, through red hot, to ice cold (black) over a 20-decibel range.](assets/figure-01.png)
    **Figure 1: Measured market cycles for SPY in 2015.** Here you see the dominant cycle periods and periods where there were no useful cycles. The color ranges from white hot (yellow) at the maximum amplitude, through red hot, to ice cold (black) over a 20-decibel range.
    
    With reference to Figure 1, the year starts with a dominant cycle period of about 22 bars, decreasing to about 18 bars by the end of January. The cycle period drops to be about 10 bars during February when the prices had the short trend up. In March through May, the cyclic components were all over the place. The smearing, or fuzziness, of the spectral display means there just was no useful cycle during that timeframe. The dominant cycle period early in June was about 24 bars, declining to about 18 bars in mid-August when the price drop occurred. The sharp drop basically destroyed any hope of a rational cycle measurement for a while, and the autocorrelation periodogram responded by displaying a dominant 10-bar cycle for about two months. Then, starting in mid-October, the measured dominant cycle period ranged between 18 and 22 bars for the remainder of the year.
    
    The picture of spectral activity can be enhanced by using MESA with the same conditions---using 48 bars of data to make the measurements. The result is shown in Figure 2, where each spectral line is shown with higher resolution because the width of the yellow area is much thinner. Without going into details, there is an approximate 20-bar (monthly) cycle period present most of the time, with longer cycles also present in the April and September timeframes. I glean from this, as well as from many other measurements, that there is a relatively consistent monthly cycle present in the equity index futures and exchange traded funds (ETFs). I do not ascribe causality to market cycles, but this certainly makes sense from a fundamental perspective. That is, from the middle managers on up, everyone has to make their numbers by the month in corporate America. Other contracts, such as bonds, gold, and oil futures have different spectral signatures, and, since they are more complex, traders can explore these using the autocorrelation periodogram code in the sidebar.
    
    ![Figure 2: Enhancing the spectral chart. Using MESA with the same conditions (48 bars of data), each spectral line is shown with higher resolution than in Figure 1 because the width of the yellow area is much thinner. There is an approximate 20-bar (monthly) cycle period present most of the time.](assets/figure-02.png)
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
    
    1. If the indicator gets stuck at the top or bottom of its range, then you know the data length used in calculating the indicator is too short.
    
    2. If the indicator is lethargic and does not swing fully between the lower limit and the upper limit, then you know the data length used in calculating the indicator is too long.
    
    3. Using a shorter data length causes the indicator to have more of a leading function relative to the market cycle. Conversely, using a longer data length causes the indicator to have more of a lagging function relative to the market cycle. Therefore, an effective composite indicator can be created using the same indicator twice: one with the optimum computation length and the other with a computation length of about 60% of the optimum length. The line crossings can be a clear indication of effective buy and sell points.
    
    4. Oscillator-type indicators are used to find the trade entry and exit points for swing trading or reversion-to-the-mean strategy algorithms. Conventional wisdom has the trader waiting for confirmation of the turn before making the trade. I have shown that the most effective swing trading technique is to anticipate the cyclic turning point.
    
    5. Market cycles are ephemeral. Don't count on them being there all the time. In particular, when the market is in a trend, your cycles-based indicator will typically suggest entering a countertrend position. It is prudent to not get run over by that train.
    
    6. Major moves in the market, such as what occurred in August 2015, virtually destroy useful trading cycles in the data. In this case, the only action a trader can take is to wait until that major move falls outside the computation window of his indicator.
    
    drwxr-xr-x   5 dev    dev         4096 Oct 21 13:37 acp-master-validation
    ls: cannot access '/tmp/essay-acp-*': No such file or directory
    ls: cannot access '/usr/share/javascript/mathjax/': No such file or directory
    ✗ (2) • 70ms

## Activity

    Searched the web for site:wiley.com "Cycle Analytics for Traders" John F. Ehlers 9781118728604

## Activity

    Opened https://doi.org/10.1002/9781118728611

## Activity

    Searched the web for site:traders.com "Measuring Market Cycles" Ehlers September Traders' Tips 2016

## Assistant

All seven charts exported. I’ll compare the measurements with the predictions, including the single-tone and noise controls.

## Activity

    $ dir=notes/indicators/john-ehlers/auto-correlation-periodogram/assets; mkdir -p /tmp/essay-acp; node - <<'NODE'
        const fs=require('fs');for(const stem of ['s01','s03','s06','s07']){const text=fs.readFileSync(`notes/indicators/john-ehlers/auto-correlation-periodogram/assets/${stem}.html`,'utf8');const [layout,doc]=text.split('\n').filter(line=>line.startsWith('loadFile({')).map(line=>JSON.parse(line.slice(9,line.lastIndexOf('}')+1)));console.log(stem,layout.indicatorPanes.map(pane=>[pane.heatmap.series,pane.lines[0].series]),Object.keys(doc.series));for(const series of Object.values(doc.series))console.log(series.type,series.data.length,JSON.stringify(series.data[0]).slice(0,127));}
        NODE
        ls -lh $dir/*.svg; head -c300 $dir/s03.svg; sed -n '4,8p' $dir/tone.csv; sed -n '4,6p' $dir/noise.csv; git diff --stat; head -85 py/indicators/john_ehlers/auto_correlation_periodogram/params.py; rg 'func Test' go/indicators/johnehlers/autocorrelationperiodogram/autocorrelationperiodogram_test.go | tail -10
    s01 [ [ 'acp-3-48-3-enh', 'acp-dc-3-48-3-enh' ] ] [ 'ant', 'acp-3-48-3-enh', 'acp-dc-3-48-3-enh' ]
    trade 2048 {"time":"2026-12-10T08:50:00","price":120,"volume":36093.270192}
    heatmap 2048 {"time":"2026-12-10T08:50:00","parameterFirst":3,"parameterLast":48,"parameterResolution":1,"valueMin":5.325880893961992e-9,"va
    scalar 2048 {"time":"2026-12-10T08:50:00","value":12.63903990588746}
    s03 [ [ 'acp-8-48-3', 'acp-dc-8-48-3' ] ] [ 'tone', 'acp-8-48-3', 'acp-dc-8-48-3' ]
    scalar 768 {"time":"2025-01-02T00:00:00","value":105}
    heatmap 768 {"time":"2025-01-02T00:00:00","parameterFirst":8,"parameterLast":48,"parameterResolution":1,"valueMin":null,"valueMax":null,"va
    scalar 768 {"time":"2025-01-02T00:00:00","value":null}
    s06 [
      [ 'acp-10-48-3', 'acp-dc-10-48-3' ],
      [ 'acp-10-48-3-book', 'acp-dc-10-48-3-book' ]
    ] [
      'ant',
      'acp-10-48-3',
      'acp-dc-10-48-3',
      'acp-10-48-3-book',
      'acp-dc-10-48-3-book'
    ]
    trade 2048 {"time":"2026-12-10T08:50:00","price":120,"volume":36093.270192}
    heatmap 2048 {"time":"2026-12-10T08:50:00","parameterFirst":10,"parameterLast":48,"parameterResolution":1,"valueMin":0.015092565733275352,"v
    scalar 2048 {"time":"2026-12-10T08:50:00","value":19.536504949054027}
    heatmap 2048 {"time":"2026-12-10T08:50:00","parameterFirst":10,"parameterLast":48,"parameterResolution":1,"valueMin":0.004429986104427066,"v
    scalar 2048 {"time":"2026-12-10T08:50:00","value":21.998120023461194}
    s07 [ [ 'acp-8-48-3', 'acp-dc-8-48-3' ] ] [ 'noise', 'acp-8-48-3', 'acp-dc-8-48-3' ]
    scalar 2048 {"time":"2025-01-02T00:00:00","value":99.18971245456487}
    heatmap 2048 {"time":"2025-01-02T00:00:00","parameterFirst":8,"parameterLast":48,"parameterResolution":1,"valueMin":null,"valueMax":null,"va
    scalar 2048 {"time":"2025-01-02T00:00:00","value":null}
    -rw-r--r-- 1 dev dev 764K Dec 29 22:44 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.svg
    -rw-r--r-- 1 dev dev 827K Dec 29 22:44 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s02.svg
    -rw-r--r-- 1 dev dev 460K Dec 29 22:44 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s03.svg
    -rw-r--r-- 1 dev dev 694K Dec 29 22:44 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s04.svg
    -rw-r--r-- 1 dev dev 391K Dec 29 22:44 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s05.svg
    -rw-r--r-- 1 dev dev 1.1M Dec 29 22:44 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s06.svg
    -rw-r--r-- 1 dev dev 504K Dec 29 22:44 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s07.svg
    <svg preserveAspectRatio="xMinYMin meet" width="1416" height="442" viewBox="0 0 1416 442" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"><style>
          text { fill: #e0e0e0; font-family: Arial, Helvetica, sans-serif; }
          .axis path, .axis line { stroke: #aaa; }
        2025-01-02;105
    2025-01-03;104.75528258147577
    2025-01-06;104.04508497187474
    2025-01-07;102.93892626146237
    2025-01-08;101.54508497187474
    2025-01-02;99.18971245456487
    2025-01-03;99.12139888526872
    2025-01-06;100.13660275610164
     .../auto-correlation-periodogram/assets/run.sh     | 24 +++++++++++++++++-----
     1 file changed, 19 insertions(+), 5 deletions(-)
    """Parameters for Ehlers' Autocorrelation Periodogram."""
    
    from __future__ import annotations
    
    from dataclasses import dataclass
    from enum import Enum
    from typing import Optional
    
    from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
    from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
    from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT
    from ...core.component_triple_mnemonic import component_triple_mnemonic
    
    
    class AutoCorrelationPeriodogramSource(str, Enum):
        """Selects the Ehlers source profile for AutoCorrelationPeriodogram."""
    
        ARTICLE = "article"
        """TASC September 2016 'Measuring Market Cycles' sidebar profile (default)."""
    
        BOOK = "book"
        """Corrected Cycle Analytics for Traders (2013), Listing 8-3 profile."""
    
    
    Source = AutoCorrelationPeriodogramSource
    
    
    @dataclass
    class AutoCorrelationPeriodogramParams:
        """Parameters for creating an AutoCorrelationPeriodogram instance.
    
        ``min_period=None`` selects ``8`` for ``"article"`` and ``10`` for ``"book"``.
        ``averaging_length=0`` selects lag-dependent Pearson windows (``M = lag``).
        """
    
        source: AutoCorrelationPeriodogramSource | str = (
            AutoCorrelationPeriodogramSource.ARTICLE
        )
        """Source profile: ``'article'`` (default) or ``'book'``."""
    
        min_period: Optional[int] = None
        """Shortest spectrum bin and SuperSmoother cutoff in bars (>= 3); None selects 8 or 10."""
    
        max_period: int = 48
        """Longest spectrum bin, high-pass cutoff, and largest lag (>= 5, > min_period). Default 48."""
    
        averaging_length: int = 3
        """Pearson window length: 0 for lag-dependent (M = lag) or >= 2. Default 3."""
    
        enhance_resolution: bool = False
        """Cube power before centroid in article mode or square display power after centroid in book mode."""
    
        bar_component: Optional[BarComponent] = None
        """Bar component used by update_bar(); None defaults to Close and is omitted from the mnemonic."""
    
        quote_component: Optional[QuoteComponent] = None
        """Quote component used by update_quote(); None defaults to Mid and is omitted from the mnemonic."""
    
        trade_component: Optional[TradeComponent] = None
        """Trade component used by update_trade(); None defaults to Price and is omitted from the mnemonic."""
    
    
    Params = AutoCorrelationPeriodogramParams
    
    
    def default_params() -> AutoCorrelationPeriodogramParams:
        """Return default Ehlers 2016 article parameters."""
        return AutoCorrelationPeriodogramParams()
    
    
    def resolve_min_period(
        source: AutoCorrelationPeriodogramSource | str,
        min_period: Optional[int],
    ) -> int:
        """Resolve None min_period to 8 for article mode or 10 for book mode."""
        if min_period is not None:
            return min_period
        return 10 if source == AutoCorrelationPeriodogramSource.BOOK.value else 8
    
    
    def _format_mnemonic(
        prefix: str,
        include_book_enhance: bool,
        params: Optional[AutoCorrelationPeriodogramParams] = None,
    ) -> str:
    func TestReferenceFixturesAll64Cases(t *testing.T) {
    func TestIndependentDegreeBasedSourceTranscription(t *testing.T) {
    func TestEnhancementOrderAndBookHold(t *testing.T) {
    func TestZeroPowerAndRetainedUndefinedCorrelation(t *testing.T) {
    func TestSinePeakAt20(t *testing.T) {
    func TestSkippedNaNOverflowAtomicityResetAndImmutability(t *testing.T) {
    func TestSourceEnumJSONAndMethods(t *testing.T) {
    func TestMetadataMnemonicsEntitiesAndValidation(t *testing.T) {
    ✓ • 37ms

## Reasoning

I'm thinking about using Scratch for measurements and possibly including a reproducible script. I want to keep it concise, track stats effectively, and plan for reproducibility of controls and centroid data. I'll need to know the timing involved!

## Activity

    $ apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: /tmp/essay-acp/check.cjs
        +const fs=require('node:fs'), assert=require('node:assert/strict');
        +const dir='notes/indicators/john-ehlers/auto-correlation-periodogram/assets';
        +function study(stem,pane=0){
        + const [layout,doc]=fs.readFileSync(`${dir}/${stem}.html`,'utf8').split('\n').filter(line=>line.startsWith('loadFile({')).map(line=>JSON.parse(line.slice(9,line.lastIndexOf('}')+1)));
        + const config=layout.indicatorPanes[pane],spectra=doc.series[config.heatmap.series].data,periods=doc.series[config.lines[0].series].data,inputs=Object.values(doc.series)[0].data;
        + const rows=spectra.map(({time,values,parameterFirst:base,valueMax:max},index)=>{
        +   const dc=periods[index].value;assert.equal(time,periods[index].time);assert.equal(time,inputs[index].time);
        +   if(!values?.length)return {time,index,dc};
        +   const threshold=pane?0.5:0.25,peak=values.indexOf(max)+base,near=values[Math.round(dc)-base];
        +   const bins=values.map((value,bin)=>[bin+base,value]).filter(([,value])=>value>=threshold);
        +   const weight=bins.reduce((sum,[bin,value])=>sum+value,0);const center=bins.reduce((sum,[bin,value])=>sum+bin*value,0)/weight;
        +   if(bins.length)assert(Math.abs(center-dc)<1e-10);else assert.equal(dc,periods[index-1].value);
        +   let left=peak,right=peak;while(values[left-1-base]>=threshold)left--;while(values[right+1-base]>=threshold)right++;
        +   return {time,index,dc,near,peak,max,bins,count:bins.length,width:right-left+1,values,base};
        + });return inputs[0].price?rows.filter(row=>row.time>='2026-12-11T09:15:00'&&row.time<='2026-12-11T16:15:00'):rows;
        +}
        +const mean=items=>items.reduce((sum,value)=>sum+value,0)/items.length;
        +function stats(items){const sorted=items.slice().sort((left,right)=>left-right);return [sorted[0],mean(items),sorted[Math.floor(items.length/2)],sorted.at(-1)].map(value=>+value.toFixed(6));}
        +function streaks(rows,key){const runs=[];for(const row of rows){const id=key(row);if(id!==runs.at(-1)?.id)runs.push({id,from:row.time,index:row.index,n:0});const run=runs.at(-1);run.n++;run.until=row.time;}return runs.sort((left,right)=>right.n-left.n)}
        +function summary(rows){console.log('n',rows.length,'dc',stats(rows.map(row=>row.dc)),'count',stats(rows.map(row=>row.count)),'outside',rows.filter(row=>row.near<.25).length,'longest',streaks(rows,row=>row.peak)[0],'peak>=40',rows.filter(row=>row.peak>=40).length,'peak=48',rows.filter(row=>row.peak===48).length,'moves',stats(rows.slice(1).map((row,index)=>Math.abs(row.dc-rows[index].dc))));}
        +function compact({time,index,dc,peak,near,max,bins}){return {time,index,dc,peak,near,max,bins}}
        +const enhanced=study('s01'),plain=study('s02'),tone=study('s03'),sweep=study('s04'),mix=study('s05'),article=study('s06'),book=study('s06',1),noise=study('s07');
        +for(const rows of [enhanced,plain]){summary(rows);for(const time of ['10:36','12:23']){const row=rows.find(row=>row.time.includes(time));console.log(compact(row));if(rows===enhanced)console.log(row.values.map(value=>+value.toFixed(6)));}}
        +console.log('enhancement',stats(plain.map((row,index)=>Math.abs(row.dc-enhanced[index].dc))));
        +for(const rows of [tone,sweep,mix,noise]){console.log('first',rows.find(row=>row.values).index,'start 256',rows[256].time,'end',rows.at(-1).time);summary(rows.slice(256));}
        +console.log('tone first period',tone.slice(256,266).map(row=>[row.dc,row.peak,row.count]));
        +for(const [start,end] of [[0,256],[256,512],[512,768],[768,1024]]){const segment=sweep.slice(96+start,96+end);const errors=segment.map(row=>row.dc-(8+32*(row.index-96)/1023));console.log('sweep',start,end,'err',stats(errors),'abs',stats(errors.map(Math.abs)),'width',stats(segment.map(row=>row.width)),segment[0].time,segment.at(-1).time);}
        +console.log('mixture',mix.slice(256,288).map(row=>row.peak));for(const period of [8,16,32])console.log(period,stats(mix.slice(256).map(row=>row.values[period-3])),mix.slice(256).filter(row=>row.peak===period).length);console.log(compact(mix[256]));
        +console.log('matched',stats(book.map((row,index)=>Math.abs(row.dc-article[index].dc))),stats(book.map(row=>row.max)),book.filter(row=>!row.count).length,streaks(book,row=>!row.count).slice(0,3));
        +const run=streaks(book,row=>!row.count).find(run=>run.id);if(run)console.log('hold first',compact(book.find(row=>row.index===run.index)));
        +console.log('noise',noise.find(row=>row.time.startsWith('2025-09-15')).index,noise.find(row=>row.time.startsWith('2026-11-30')).index,streaks(noise.slice(256),row=>row.peak).slice(0,4));
        +console.log('noise shown',streaks(noise.filter(row=>row.time>='2025-09-15'&&row.time<'2026-12-01'),row=>row.peak).slice(0,2));
        +for(const time of ['10:36','12:23']){const offset=enhanced.findIndex(row=>row.time.includes(time)); console.log(enhanced.slice(offset-3,offset+3).map(row=>[row.time,row.dc,row.peak,row.near]));}
        *** End Patch
        PATCH
        node /tmp/essay-acp/check.cjs
    Success. Updated the following files:
    A /tmp/essay-acp/check.cjs
    n 421 dc [ 5, 14.49434, 12.36662, 35.178475 ] count [ 1, 4.15677, 2, 21 ] outside 58 longest {
      id: 9,
      from: '2026-12-11T14:47:00',
      index: 1735,
      n: 48,
      until: '2026-12-11T15:34:00'
    } peak>=40 0 peak=48 0 moves [ 0, 0.401008, 0.072911, 10.138913 ]
    {
      time: '2026-12-11T10:36:00',
      index: 1484,
      dc: 16.37076116476348,
      peak: 10,
      near: 0.0005008743052520194,
      max: 1,
      bins: [
        [ 10, 1 ],
        [ 21, 0.4058406802365098 ],
        [ 22, 0.4289408397170964 ],
        [ 23, 0.3133719187936396 ]
      ]
    }
    [
      0.000007, 0.001351, 0.000009, 0.025487,
      0.000001,        0, 0.020983,        1,
      0.015231, 0.000051,  0.00138, 0.006195,
      0.001799, 0.000501,  0.00157, 0.013003,
      0.076755, 0.237856, 0.405841, 0.428941,
      0.313372, 0.173155, 0.077967, 0.030543,
      0.011065,  0.00393, 0.001444, 0.000572,
      0.000251, 0.000123, 0.000067,  0.00004,
      0.000027,  0.00002, 0.000016, 0.000014,
      0.000014, 0.000015, 0.000016, 0.000019,
      0.000023, 0.000027, 0.000033, 0.000039,
      0.000047, 0.000055
    ]
    {
      time: '2026-12-11T12:23:00',
      index: 1591,
      dc: 16.374239837799937,
      peak: 16,
      near: 1,
      max: 1,
      bins: [
        [ 15, 0.40225696228819385 ],
        [ 16, 1 ],
        [ 17, 0.7969128950345611 ],
        [ 18, 0.2634835370630144 ]
      ]
    }
    [
             0, 0.000027, 0.000396, 0.000295,
             0,        0,        0, 0.000001,
      0.000003,        0, 0.000304, 0.033156,
      0.402257,        1, 0.796913, 0.263484,
      0.041086, 0.003112, 0.000108, 0.000002,
             0,        0,        0,        0,
      0.000001, 0.000007, 0.000033, 0.000105,
      0.000246, 0.000465, 0.000746, 0.001051,
      0.001337, 0.001569, 0.001725, 0.001801,
      0.001801, 0.001742, 0.001639, 0.001508,
      0.001364, 0.001217, 0.001074, 0.000941,
       0.00082, 0.000712
    ]
    n 421 dc [ 7.708438, 15.813394, 12.285742, 35.701838 ] count [ 1, 9.714964, 6, 35 ] outside 115 longest {
      id: 9,
      from: '2026-12-11T14:47:00',
      index: 1735,
      n: 48,
      until: '2026-12-11T15:34:00'
    } peak>=40 0 peak=48 0 moves [ 0, 0.603884, 0.17047, 14.967301 ]
    {
      time: '2026-12-11T10:36:00',
      index: 1484,
      dc: 18.84127815601661,
      peak: 10,
      near: 0.4249811438786581,
      max: 1,
      bins: [
        [ 6, 0.2942867243217335 ],
        [ 9, 0.27581651618066455 ],
        [ 10, 1 ],
        [ 19, 0.4249811438786581 ],
        [ 20, 0.6195901556380549 ],
        [ 21, 0.7403751933735961 ],
        [ 22, 0.7541640029314673 ],
        [ 23, 0.6792349518686484 ],
        [ 24, 0.5573716251839501 ],
        [ 25, 0.42720604831740233 ],
        [ 26, 0.3125865849779694 ]
      ]
    }
    {
      time: '2026-12-11T12:23:00',
      index: 1591,
      dc: 16.469145812945747,
      peak: 16,
      near: 1,
      max: 1,
      bins: [
        [ 14, 0.32125696047103025 ],
        [ 15, 0.7381894881708799 ],
        [ 16, 1 ],
        [ 17, 0.9271221381436534 ],
        [ 18, 0.6410882664975038 ],
        [ 19, 0.34506324622061363 ]
      ]
    }
    enhancement [ 0, 1.879075, 0.755862, 16.846886 ]
    first 50 start 256 2025-12-26T00:00:00 end 2027-12-13T00:00:00
    n 512 dc [ 20.362489, 20.425139, 20.423357, 20.48787 ] count [ 8, 8, 8, 8 ] outside 0 longest {
      id: 20,
      from: '2025-12-26T00:00:00',
      index: 256,
      n: 512,
      until: '2027-12-13T00:00:00'
    } peak>=40 0 peak=48 0 moves [ 0.005099, 0.025106, 0.022579, 0.044444 ]
    first 50 start 256 2025-12-26T00:00:00 end 2029-04-18T00:00:00
    n 864 dc [ 12.060664, 26.615967, 26.66207, 39.425188 ] count [ 3, 13.725694, 13, 24 ] outside 0 longest {
      id: 20,
      from: '2026-11-25T00:00:00',
      index: 494,
      n: 36,
      until: '2027-01-13T00:00:00'
    } peak>=40 2 peak=48 0 moves [ 0.000067, 0.146978, 0.067074, 1.328226 ]
    first 50 start 256 2025-12-26T00:00:00 end 2027-12-13T00:00:00
    n 512 dc [ 8, 8, 8, 8 ] count [ 1, 1, 1, 1 ] outside 0 longest {
      id: 8,
      from: '2025-12-26T00:00:00',
      index: 256,
      n: 512,
      until: '2027-12-13T00:00:00'
    } peak>=40 0 peak=48 0 moves [ 0, 0, 0, 0 ]
    first 50 start 256 2025-12-26T00:00:00 end 2032-11-08T00:00:00
    n 1792 dc [ 8, 12.184578, 10.999575, 34.829291 ] count [ 1, 5.339286, 4, 32 ] outside 344 longest {
      id: 8,
      from: '2028-06-06T00:00:00',
      index: 893,
      n: 108,
      until: '2028-11-02T00:00:00'
    } peak>=40 2 peak=48 1 moves [ 0, 0.343232, 0.053238, 21.263312 ]
    tone first period [
      [ 20.42335726224227, 20, 8 ],
      [ 20.382991007597113, 20, 8 ],
      [ 20.362488519343145, 20, 8 ],
      [ 20.376214830802496, 20, 8 ],
      [ 20.420658539748455, 20, 8 ],
      [ 20.425757607283597, 20, 8 ],
      [ 20.44221559044834, 20, 8 ],
      [ 20.46540867070903, 20, 8 ],
      [ 20.487869857086594, 20, 8 ],
      [ 20.465290682829956, 20, 8 ]
    ]
    sweep 0 256 err [ -1.1261, -0.808426, -0.845212, 0 ] abs [ 0, 0.808426, 0.845552, 1.1261 ] width [ 1, 2.605469, 2, 5 ] 2025-05-16T00:00:00 2026-05-08T00:00:00
    sweep 256 512 err [ -0.896331, -0.48604, -0.538121, 0.323659 ] abs [ 0.006032, 0.507623, 0.540444, 0.896331 ] width [ 4, 7.480469, 7, 12 ] 2026-05-11T00:00:00 2027-05-03T00:00:00
    sweep 512 768 err [ -0.659989, 0.430066, 0.210222, 3.096274 ] abs [ 0.006752, 0.585996, 0.33249, 3.096274 ] width [ 11, 15.53125, 15, 23 ] 2027-05-04T00:00:00 2028-04-25T00:00:00
    sweep 768 1024 err [ -1.013864, 0.744806, 0.59267, 3.179345 ] abs [ 0.009852, 0.916131, 0.692569, 3.179345 ] width [ 19, 21.894531, 22, 24 ] 2028-04-26T00:00:00 2029-04-18T00:00:00
    mixture [
      8, 8, 8, 8, 8, 8, 8, 8, 8,
      8, 8, 8, 8, 8, 8, 8, 8, 8,
      8, 8, 8, 8, 8, 8, 8, 8, 8,
      8, 8, 8, 8, 8
    ]
    8 [ 1, 1, 1, 1 ] 512
    16 [ 0.0056, 0.009412, 0.00924, 0.015248 ] 0
    32 [ 0.000369, 0.001357, 0.001246, 0.00288 ] 0
    {
      time: '2025-12-26T00:00:00',
      index: 256,
      dc: 8,
      peak: 8,
      near: 1,
      max: 1,
      bins: [ [ 8, 1 ] ]
    }
    matched [ 0, 4.758863, 1.073505, 22.066752 ] [ 0.032731, 0.512716, 0.499425, 1 ] 212 [
      {
        id: true,
        from: '2026-12-11T13:37:00',
        index: 1665,
        n: 84,
        until: '2026-12-11T15:00:00'
      },
      {
        id: false,
        from: '2026-12-11T11:39:00',
        index: 1547,
        n: 60,
        until: '2026-12-11T12:38:00'
      },
      {
        id: true,
        from: '2026-12-11T12:42:00',
        index: 1610,
        n: 47,
        until: '2026-12-11T13:28:00'
      }
    ]
    hold first {
      time: '2026-12-11T13:37:00',
      index: 1665,
      dc: 13.52650450218124,
      peak: 14,
      near: 0.45920087087416295,
      max: 0.45920087087416295,
      bins: []
    }
    noise 182 497 [
      {
        id: 8,
        from: '2028-06-06T00:00:00',
        index: 893,
        n: 108,
        until: '2028-11-02T00:00:00'
      },
      {
        id: 8,
        from: '2030-03-05T00:00:00',
        index: 1348,
        n: 62,
        until: '2030-05-29T00:00:00'
      },
      {
        id: 9,
        from: '2027-09-10T00:00:00',
        index: 701,
        n: 56,
        until: '2027-11-26T00:00:00'
      },
      {
        id: 8,
        from: '2027-03-23T00:00:00',
        index: 578,
        n: 53,
        until: '2027-06-03T00:00:00'
      }
    ]
    noise shown [
      {
        id: 8,
        from: '2026-03-17T00:00:00',
        index: 313,
        n: 45,
        until: '2026-05-18T00:00:00'
      },
      {
        id: 8,
        from: '2026-07-13T00:00:00',
        index: 397,
        n: 33,
        until: '2026-08-26T00:00:00'
      }
    ]
    [
      [ '2026-12-11T10:33:00', 22.219122608406888, 22, 1 ],
      [ '2026-12-11T10:34:00', 21.054259356117875, 22, 0.941796442376568 ],
      [ '2026-12-11T10:35:00', 19.882817590933033, 22, 0.5503171521956882 ],
      [
        '2026-12-11T10:36:00',
        16.37076116476348,
        10,
        0.0005008743052520194
      ],
      [ '2026-12-11T10:37:00', 10, 10, 1 ],
      [ '2026-12-11T10:38:00', 10, 10, 1 ]
    ]
    [
      [ '2026-12-11T12:20:00', 15.753501004919043, 16, 1 ],
      [ '2026-12-11T12:21:00', 15.96737059786456, 16, 1 ],
      [ '2026-12-11T12:22:00', 16.002044238721417, 16, 1 ],
      [ '2026-12-11T12:23:00', 16.374239837799937, 16, 1 ],
      [ '2026-12-11T12:24:00', 16.520459912607798, 16, 0.9585883803560759 ],
      [ '2026-12-11T12:25:00', 16.52069773177449, 16, 0.958800994925373 ]
    ]
    ✓ • 168ms

## Activity

    $ curl -fsSL --max-time 12 'https://www.traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html' | head -c450; ls -d /home/dev/.npm/_npx/*/node_modules/{playwright,katex} 2>/dev/null; sed -n '1,74p' ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/tips/tips.md | head -27; rg -il 'Wiener.Khi(n|nt)chin|Wiener.Khi(n|nt)t?chine|Generalized harmonic analysis' ../znote/inputs | head -15; head -c190 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s06.svg
    curl: (7) Failed to connect to localhost port 3128 after 0 ms: Couldn't connect to server
    /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright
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
    
    // Auto Length CCI Strategy
    // based on Dr. John Ehler's
    ../znote/inputs/john-ehlers/1992-mesa-and-trading-market-cycles/ch1.md
    ../znote/inputs/john-ehlers/tasc/20xx-cycles-tutorial/mesa/content.md
    ../znote/inputs/john-ehlers/prepared-for-conversion/auto-correlation-periodogram/description.md
    ../znote/inputs/john-ehlers/tasc/1997-09-do-cycles-exist-in-the-market/content.md
    <svg preserveAspectRatio="xMinYMin meet" width="1416" height="689" viewBox="0 0 1416 689" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"><style>
          text { f
    ✓ • 519ms

## Activity

    $ curl -fsSL --max-time 20 'https://www.traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html' -o /tmp/essay-acp/tips.html; curl -fsSL --max-time 20 'https://api.crossref.org/works/10.1002/9781118728611' -o /tmp/essay-acp/book.json; curl -fsSL --max-time 20 'https://api.crossref.org/works/10.1007/BF01448975' -o /tmp/essay-acp/theorem.json; curl -fsSL --max-time 20 'https://technical.traders.com/archive/article.asp?file=%5CV34%5CC09%5C280EHLE.pdf' -o /tmp/essay-acp/article; file /tmp/essay-acp/{article,tips.html,book.json,theorem.json}
    curl: (22) The requested URL returned error: 403
    curl: (22) The requested URL returned error: 403
    /tmp/essay-acp/article:      cannot open `/tmp/essay-acp/article' (No such file or directory)
    /tmp/essay-acp/tips.html:    cannot open `/tmp/essay-acp/tips.html' (No such file or directory)
    /tmp/essay-acp/book.json:    JSON text data
    /tmp/essay-acp/theorem.json: JSON text data
    ✓ • 4.92s

## Activity

    $ apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: /tmp/essay-acp/controls.cjs
        +const fs=require('node:fs'),path=require('node:path'),{execFileSync}=require('node:child_process');
        +const shared=path.resolve('notes/indicators/shared'),assets=path.resolve(shared,'../john-ehlers/auto-correlation-periodogram/assets'),gen=require(`${shared}/generators.js`);
        +const settings=stem=>JSON.parse(fs.readFileSync(`${assets}/${stem}.json`));
        +function run(name,config){
        + const prefix=`${__dirname}/${name}`;
        + fs.writeFileSync(`${prefix}.json`,JSON.stringify(config));
        + execFileSync('go/istudy',[`${prefix}.json`,prefix],{stdio:'ignore'});
        + return Object.values(JSON.parse(fs.readFileSync(`${prefix}-data.json`)).series).map(series=>series.data);
        +}
        +for(const periods of [[8],[16],[32],[11,19,31],[8,16,32]]){
        + const name='test'+periods.join('-');const recipe={entityKind:'scalar',generatorKind:'multiSinusoid',sampleCount:768,multiSinusoid:{minimalValue:100-2*periods.length,components:periods.map(period=>({amplitude:2,period,phaseInPi:0}))}};
        + fs.writeFileSync(`${__dirname}/${name}.csv`,gen.formatCsv(gen.generateDataset(recipe)));
        + const [input,heatmap,cycles]=run(name,{data:{...settings('s03').data,file:`./${name}.csv`},indicators:settings('s04').indicators});
        + const peaks=heatmap.slice(256).map(row=>row.values.indexOf(row.valueMax)+3),dc=cycles.slice(256).map(row=>row.value);
        + console.log(name,Object.fromEntries([...new Set(peaks)].map(period=>[period,peaks.filter(peak=>peak===period).length])),Math.min(...dc),Math.max(...dc));
        +}
        +for(const enhance of [false,true]){
        + const config=settings('s06');config.include=path.resolve(assets,config.include);for(const indicator of config.indicators)indicator.params.enhanceResolution=enhance;
        + const [input,heatmap,cycles,book,bookCycles]=run('matched'+enhance,config);
        + if(enhance){const [,oldHeat,oldCycles,oldBook,oldBookCycles]=Object.values(require('./matchedfalse-data.json').series).map(series=>series.data);
        + const indices=input.map((row,index)=>index).filter(index=>input[index].time>='2026-12-11T09:15:00'&&input[index].time<='2026-12-11T16:15:00');
        + console.log('changed',indices.filter(index=>Math.abs(oldCycles[index].value-cycles[index].value)>1e-12).length,indices.filter(index=>oldBookCycles[index].value!==bookCycles[index].value).length);
        + for(const clock of ['13:36','13:37','14:00','15:00','15:01']){const index=indices.find(index=>input[index].time.includes(clock));console.log(clock,oldBook[index].valueMax,oldBookCycles[index].value,oldCycles[index].value)}
        + }}
        *** Add File: /tmp/essay-acp/review.cjs
        +const {chromium}=require('playwright'),fs=require('node:fs'),path=require('node:path'),{pathToFileURL}=require('node:url');
        +(async()=>{
        + const browser=await chromium.launch();
        + try{const page=await browser.newPage({viewport:{width:1440,height:1100},timezoneId:'UTC',locale:'en-US',colorScheme:'dark'});
        + await page.route(/^https?:/,route=>route.abort());
        + for(const stem of process.argv.slice(2)){
        + const file=path.resolve('notes/indicators/john-ehlers/auto-correlation-periodogram/assets',stem);
        + for(const ext of (stem==='centroid'?['svg']:['html','svg'])){
        + await page.goto(pathToFileURL(file+'.'+ext).href);
        + if(ext==='html')await page.selectOption('#theme-select','dark');
        + const plot=page.locator(ext==='html'?'#chart-svg svg':'svg').first();
        + await plot.waitFor({state:'visible'});await page.evaluate(()=>document.fonts.ready);
        + await plot.screenshot({path:`${__dirname}/${stem}-${ext}.png`});
        + console.log(stem,ext,await plot.locator('image').count(),await plot.locator('text').count());
        + }} }finally{await browser.close()}
        +})().catch(error=>{console.error(error);process.exitCode=1});
        *** End Patch
        PATCH
        node /tmp/essay-acp/controls.cjs; dir=notes/indicators/john-ehlers/auto-correlation-periodogram/assets; go/istudy $dir/s03.json /tmp/essay-acp/go; zig/zig-out/bin/istudy $dir/s03.json /tmp/essay-acp/zig; rs/target/release/istudy $dir/s03.json /tmp/essay-acp/rs; node --loader ./ts/loader.js ts/dist/cmd/istudy/main.js $dir/s03.json /tmp/essay-acp/ts; PYTHONPATH=. python3 -m py.cmd.istudy $dir/s03.json /tmp/essay-acp/py
    Success. Updated the following files:
    A /tmp/essay-acp/controls.cjs
    A /tmp/essay-acp/review.cjs
    test8 { '8': 512 } 8 8
    test16 { '16': 512 } 16.07098426622735 16.1718795682954
    test32 { '31': 224, '32': 96, '33': 96, '34': 96 } 32.93651896267557 36.04002344618021
    test11-19-31 { '11': 512 } 10.882278681670948 11.396159895846305
    test8-16-32 { '8': 512 } 8 8
    changed 383 0
    13:36 0.5679837657106334 13.52650450218124 13.858564589063306
    13:37 0.45920087087416295 13.52650450218124 13.858086096639942
    14:00 0.29226061953239446 36.47789149872389 30.253234045884852
    15:00 0.5617208196408546 17.48384208940108 18.092937590624118
    15:01 0.5926659765013899 10 10
    wrote /tmp/essay-acp/go-data.json and /tmp/essay-acp/go-layout.json
    wrote /tmp/essay-acp/zig-data.json and /tmp/essay-acp/zig-layout.json
    wrote /tmp/essay-acp/rs-data.json and /tmp/essay-acp/rs-layout.json
    (node:91) ExperimentalWarning: `--experimental-loader` may be removed in the future; instead use `register()`:
    --import 'data:text/javascript,import { register } from "node:module"; import { pathToFileURL } from "node:url"; register("./ts/loader.js", pathToFileURL("./"));'
    (Use `node --trace-warnings ...` to show where the warning was created)
    wrote /tmp/essay-acp/ts-data.json and /tmp/essay-acp/ts-layout.json
    wrote /tmp/essay-acp/py-data.json and /tmp/essay-acp/py-layout.json
    ✓ • 2.15s

## Activity

    $ NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules node /tmp/essay-acp/review.cjs s01 s02 s03 s04 s05 s06 s07
    s01 html 422 43
    s01 svg 422 43
    s02 html 422 43
    s02 svg 422 43
    s03 html 719 31
    s03 svg 719 31
    s04 html 1071 38
    s04 svg 1071 38
    s05 html 719 31
    s05 svg 719 31
    s06 html 844 48
    s06 svg 844 48
    s07 html 317 39
    s07 svg 317 39
    ✓ • 7.92s

## Activity

    $ node - <<'NODE'
        for(const name of ['book','theorem']){const item=require(`/tmp/essay-acp/${name}.json`).message;for(const key of ['author','title','subtitle','container-title','publisher','published','published-print','published-online','volume','issue','page','DOI','ISBN','resource'])console.log(key,item[key])}
        const [input,heat,cycles,book,bookCycles]=Object.values(require('/tmp/essay-acp/matchedfalse-data.json').series).map(series=>series.data);for(const clock of ['13:36','13:37','14:00','15:00','15:01']){const index=input.findIndex(row=>row.time===`2026-12-11T${clock}:00`);console.log(clock,book[index].valueMax,bookCycles[index].value,cycles[index].value)}
        for(const name of ['go','ts','py','rs','zig']){const doc=require(`/tmp/essay-acp/${name}-data.json`);console.log(name,Object.keys(doc.series),Object.values(doc.series).map(series=>[series.data.length,JSON.stringify(series.data[0]).slice(0,170)]));}
        NODE
        rg -n 'Wiener.Khi' ../znote/inputs/john-ehlers/{1992-mesa-and-trading-market-cycles/ch1,tasc/1997-09-do-cycles-exist-in-the-market/content}.md | cut -c1-350; ls /tmp/essay-acp/*png | head
    author [
      {
        given: 'John F.',
        family: 'Ehlers',
        sequence: 'first',
        affiliation: [],
        role: [ [Object] ]
      }
    ]
    title [ 'Cycle Analytics for Traders' ]
    subtitle [ 'Advanced Technical Trading Concepts' ]
    container-title []
    publisher Wiley
    published { 'date-parts': [ [ 2013, 11, 18 ] ] }
    published-print { 'date-parts': [ [ 2013, 11, 18 ] ] }
    published-online { 'date-parts': [ [ 2013, 11, 27 ] ] }
    volume undefined
    issue undefined
    page undefined
    DOI 10.1002/9781118728611
    ISBN [ '9781118728512', '9781118728611' ]
    resource {
      primary: {
        URL: 'https://onlinelibrary.wiley.com/doi/book/10.1002/9781118728611'
      }
    }
    author [
      {
        given: 'S.',
        family: 'Büttgenbach',
        sequence: 'first',
        affiliation: [],
        role: [ [Object] ]
      },
      {
        given: 'M.',
        family: 'Herschel',
        sequence: 'additional',
        affiliation: [],
        role: [ [Object] ]
      },
      {
        given: 'G.',
        family: 'Meisel',
        sequence: 'additional',
        affiliation: [],
        role: [ [Object] ]
      },
      {
        given: 'E.',
        family: 'Schrödl',
        sequence: 'additional',
        affiliation: [],
        role: [ [Object] ]
      },
      {
        given: 'W.',
        family: 'Witte',
        sequence: 'additional',
        affiliation: [],
        role: [ [Object] ]
      }
    ]
    title [
      'Ground state hyperfine structure and nuclear magnetic dipole moments of177Hf and179Hf'
    ]
    subtitle []
    container-title [ 'Zeitschrift für Physik A Hadrons and nuclei' ]
    publisher Springer Science and Business Media LLC
    published { 'date-parts': [ [ 1973, 4 ] ] }
    published-print { 'date-parts': [ [ 1973, 4 ] ] }
    published-online { 'date-parts': [ [ 1973, 4, 1 ] ] }
    volume 260
    issue 2
    page 157-164
    DOI 10.1007/bf01448975
    ISBN undefined
    resource { primary: { URL: 'http://link.springer.com/10.1007/BF01448975' } }
    13:36 0.5679837657106334 13.52650450218124 13.858564589063306
    13:37 0.45920087087416295 13.52650450218124 13.858086096639942
    14:00 0.26640502180816333 13.52650450218124 10.887841223595487
    15:00 0.46517018758728146 13.52650450218124 10
    15:01 0.5926659765013899 10 10
    go [ 'tone', 'acp-8-48-3', 'acp-dc-8-48-3' ] [
      [ 768, '{"time":"2025-01-02T00:00:00","value":105}' ],
      [
        768,
        '{"time":"2025-01-02T00:00:00","parameterFirst":8,"parameterLast":48,"parameterResolution":1,"valueMin":null,"valueMax":null,"values":[]}'
      ],
      [ 768, '{"time":"2025-01-02T00:00:00","value":null}' ]
    ]
    ts [ 'tone', 'acp-8-48-3', 'acp-dc-8-48-3' ] [
      [ 768, '{"time":"2025-01-02T00:00:00","value":105}' ],
      [
        768,
        '{"time":"2025-01-02T00:00:00","parameterFirst":8,"parameterLast":48,"parameterResolution":1,"valueMin":null,"valueMax":null,"values":[]}'
      ],
      [ 768, '{"time":"2025-01-02T00:00:00","value":null}' ]
    ]
    py [ 'tone', 'acp-8-48-3', 'acp-dc-8-48-3' ] [
      [ 768, '{"time":"2025-01-02T00:00:00","value":105}' ],
      [
        768,
        '{"time":"2025-01-02T00:00:00","parameterFirst":8,"parameterLast":48,"parameterResolution":1,"valueMin":null,"valueMax":null,"values":[]}'
      ],
      [ 768, '{"time":"2025-01-02T00:00:00","value":null}' ]
    ]
    rs [ 'tone', 'acp-8-48-3', 'acp-dc-8-48-3' ] [
      [ 768, '{"time":"2025-01-02T00:00:00","value":105}' ],
      [
        768,
        '{"time":"2025-01-02T00:00:00","parameterFirst":8,"parameterLast":48,"parameterResolution":1,"valueMin":null,"valueMax":null,"values":[]}'
      ],
      [ 768, '{"time":"2025-01-02T00:00:00","value":null}' ]
    ]
    zig [ 'tone', 'acp-8-48-3', 'acp-dc-8-48-3' ] [
      [ 768, '{"time":"2025-01-02T00:00:00","value":105}' ],
      [
        768,
        '{"time":"2025-01-02T00:00:00","parameterFirst":8,"parameterLast":48,"parameterResolution":1,"valueMin":null,"valueMax":null,"values":[]}'
      ],
      [ 768, '{"time":"2025-01-02T00:00:00","value":null}' ]
    ]
    /tmp/essay-acp/s01-html.png
    /tmp/essay-acp/s01-svg.png
    /tmp/essay-acp/s02-html.png
    /tmp/essay-acp/s02-svg.png
    /tmp/essay-acp/s03-html.png
    /tmp/essay-acp/s03-svg.png
    /tmp/essay-acp/s04-html.png
    /tmp/essay-acp/s04-svg.png
    /tmp/essay-acp/s05-html.png
    /tmp/essay-acp/s05-svg.png
    ✓ • 0ms

## Activity

    $ curl -fsSL --max-time 18 'https://api.crossref.org/works?query.title=Korrelationstheorie%20der%20station%C3%A4ren%20stochastischen%20Prozesse&query.author=Khintchine&rows=2' -o /tmp/essay-acp/khinchin.json; curl -fsSL --max-time 18 'https://api.crossref.org/works/10.1007/BF02546511' -o /tmp/essay-acp/wiener.json; curl -sSL --max-time 18 'https://doi.org/10.1002/9781118728611' -o /tmp/essay-acp/wiley -w '%{url_effective} %{http_code}\n'; curl -fsSL --max-time 20 'https://traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html' -o /tmp/essay-acp/tips2.html; curl -fsSL --max-time 20 'https://traders.com/files/Ehlers1609.html' -o /tmp/essay-acp/listing.html
    https://onlinelibrary.wiley.com/doi/book/10.1002/9781118728611 403
    curl: (22) The requested URL returned error: 403
    curl: (22) The requested URL returned error: 403
    ✗ (22) • 4.62s

## Activity

    $ cd /tmp/essay-acp && montage s0?-svg.png -tile 2x4 -geometry '710x360+2+2' -background '#eeeeee' chart.png; node - <<'NODE'
        const assert=require('assert/strict');const load=name=>Object.values(require(`./${name}-data.json`).series).map(series=>series.data);const [input,heat,dc]=load('go');for(const name of ['ts','py','rs','zig']){const [prices,spectra,cycles]=load(name);let md=0,mh=0;assert.equal(prices.length,768);for(const [index,row] of heat.entries()){assert.equal(row.time,spectra[index].time);assert.equal(cycles[index].time,dc[index].time);assert.equal(row.values.length,spectra[index].values.length);assert.equal(dc[index].value===null,cycles[index].value===null);md=Math.max(md,Math.abs(dc[index].value-cycles[index].value));row.values.forEach((value,bin)=>mh=Math.max(mh,Math.abs(value-spectra[index].values[bin])))}console.log(name,md,mh)}console.log(heat[256].values.map((value,index)=>[value,index+8]).filter(([value])=>value>=0.25));
        NODE
    ts 3.836930773104541e-13 1.7474910407599964e-13
    py 3.836930773104541e-13 1.7474910407599964e-13
    rs 3.836930773104541e-13 1.7474910407599964e-13
    zig 3.836930773104541e-13 1.7474910407599964e-13
    [
      [ 0.32528736061887187, 17 ],
      [ 0.6506133236558, 18 ],
      [ 0.9099408127105436, 19 ],
      [ 1, 20 ],
      [ 0.9234508459788321, 21 ],
      [ 0.7470427360287222, 22 ],
      [ 0.543867159137293, 23 ],
      [ 0.3626583637091016, 24 ]
    ]
    ✓ • 585ms

## Activity

    Viewed image /tmp/essay-acp/chart.png

## Activity

    Viewed image /tmp/essay-acp/s01-svg.png

## Reasoning

I'm focusing on fixing only the repeated dates in season one while preserving the original configuration. I'll ensure that the horizontal label format changes, but maintain the customized settings as planned.

## Activity

    $ node - <<'NODE'
        for(const item of [require('/tmp/essay-acp/wiener.json').message,...require('/tmp/essay-acp/khinchin.json').message.items]) console.log(item.title,item.author,item.DOI,item.volume,item.issue,item.page,item.published,item['container-title'],item.link)
        NODE
        rg -n 'Wiener|Khint|Khinch' ../znote/inputs/john-ehlers/{1992-mesa-and-trading-market-cycles/ch1,tasc/1997-09-do-cycles-exist-in-the-market/content}.md | cut -c1-300; rg -n 'Round|CCI\(' ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/tips/tips.md | head; sed -n '234,253p' ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md; sed -n '290,324p' ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md; rg -n 'Equation 3-3|3-3|Butterworth' ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch3.md | head -12
    [ 'Generalized harmonic analysis' ] [
      {
        given: 'Norbert',
        family: 'Wiener',
        sequence: 'first',
        affiliation: [],
        role: [ [Object] ]
      }
    ] 10.1007/bf02546511 55 0 117-258 { 'date-parts': [ [ 1930 ] ] } [ 'Acta Mathematica' ] [
      {
        URL: 'http://www.springerlink.com/index/pdf/10.1007/BF02546511',
        'content-type': 'unspecified',
        'content-version': 'vor',
        'intended-application': 'similarity-checking'
      }
    ]
    [ 'Korrelationstheorie der station�ren stochastischen Prozesse' ] [
      {
        given: 'A.',
        family: 'Khintchine',
        sequence: 'first',
        affiliation: [],
        role: [ [Object] ]
      }
    ] 10.1007/bf01449156 109 1 604-615 { 'date-parts': [ [ 1934, 12 ] ] } [ 'Mathematische Annalen' ] [
      {
        URL: 'http://link.springer.com/content/pdf/10.1007/BF01449156.pdf',
        'content-type': 'application/pdf',
        'content-version': 'vor',
        'intended-application': 'text-mining'
      },
      {
        URL: 'http://link.springer.com/article/10.1007/BF01449156/fulltext.html',
        'content-type': 'text/html',
        'content-version': 'vor',
        'intended-application': 'text-mining'
      },
      {
        URL: 'http://link.springer.com/content/pdf/10.1007/BF01449156',
        'content-type': 'unspecified',
        'content-version': 'vor',
        'intended-application': 'similarity-checking'
      }
    ]
    [ 'Der Laplace-Ljapounoffsche Grenzwertsatz' ] [
      {
        given: 'A.',
        family: 'Khintchine',
        sequence: 'first',
        affiliation: [],
        role: [ [Object] ]
      }
    ] 10.1007/978-3-642-49742-1_1 undefined undefined 1-16 { 'date-parts': [ [ 1933 ] ] } [ 'Asymptotische Gesetƶe der Wahrscheinlichkeitsrechnung' ] [
      {
        URL: 'http://link.springer.com/content/pdf/10.1007/978-3-642-49742-1_1.pdf',
        'content-type': 'unspecified',
        'content-version': 'vor',
        'intended-application': 'similarity-checking'
      }
    ]
    ../znote/inputs/john-ehlers/tasc/1997-09-do-cycles-exist-in-the-market/content.md:23:More than a century later, in 1930, mathematician Norbert Wiener provided the major turning point for the theory of spectral analysis when he published his classic paper, "Generalized Harmonic Analysis." Precise sta
    ../znote/inputs/john-ehlers/1992-mesa-and-trading-market-cycles/ch1.md:15:Norbert Wiener provided the major turning point for the theory of spectral analysis in 1930, when he published his classic paper “Generalized Harmonic Analysis.” Among his contributions were precise statistical definitions
    167:CCIValue = CCI( Ceiling( DominantCycle ) );
    
    Construction of the autocorrelation periodogram starts with the autocorrelation function using the minimum three bars of averaging. The cyclic ­information is extracted using a discrete Fourier transform (DFT) of the autocorrelation results. This approach has at least four distinct advantages over other spectral estimation techniques. These are:
    
    1. Rapid response. The spectral estimates start to form within a half-cycle period of their initiation.
    2. Relative cyclic power as a function of time is estimated. The autocorrelation at all cycle periods can be low if there are no cycles present, for example, during a trend. Previous works treated the maximum cycle amplitude at each time bar equally.
    3. The autocorrelation is constrained to be between minus one and plus one regardless of the period of the measured cycle period. This obviates the need to compensate for Spectral Dilation of the cycle amplitude as a function of the cycle period.
    4. The resolution of the cyclic measurement is inherently high and is independent of any windowing function of the price data.
    
    The autocorrelation periodogram is described with reference to the EasyLanguage code in Code Listing 8-3. The autocorrelation periodogram starts with the same code as in Code Listing 8-2. After declaring variables, prefiltering is accomplished by a 48-bar high-pass filter followed by a $10$-bar SuperSmoother described in Equation 3-3. The autocorrelation is accomplished for each value of lag using a textbook Pearson correlation approach.
    
    The DFT is accomplished by correlating the autocorrelation at each value of lag with the cosine and sine of each period of interest. The sum of the squares of each of these values represents the relative power at each period from the familiar trigonometric equation:
    
    $$A^{2} = A^{2}\sin^{2}(x) + A^{2}\cos^{2}(x)$$
    
    There can be large variations in the power measurement from bar to bar, and EMA is used to smooth the power measurement at each period.
    
    In the next block of code a fast attack−slow decay automatic gain control (AGC) is used to normalize the spectral components and to develop the variance of the spectral power over time. The AGC concept was introduced in Chapter 5. If the current power is greater than the variable MaxPwr, then the variable MaxPwr is immediately set to the value of the current power. However, if the current power is less than MaxPwr, then the MaxPwr is allowed to decay to 0.991 of its previous value.
    
    The dominant cycle is extracted from the spectral estimate in the next block of code using a center-of-gravity (CG) algorithm. The CG algorithm measures the average center of two-dimensional objects. It is computed by summing the $Y$ values and independently summing the $X * Y$ values. Dividing the latter by the former yields the average position along the $X$ axis where all the $Y$ values reside. In the case of computing the dominant cycle, the $Y$ values are power and the $X$ values are the periods. Thus, the algorithm computes the average period at which the powers are centered. That is the dominant cycle. The dominant cycle is a value that varies with time and can be used to automatically tune other indicators such as the band-pass filter, commodity channel index (CCI), relative strength index (RSI), Stochastic, and so on.
    
      Color2(0),
      Color3(0);
    
    Arrays:
      Corr[48](0),
      CosinePart[48](0),
      SinePart[48](0),
      SqSum[48](0),
      R[48, 2](0),
      Pwr[48](0);
    
    //Highpass filter cyclic components whose periods are shorter than 48 bars
    alpha1 = (Cosine(.707*360 / 48) + Sine (.707*360 / 48) - 1) / Cosine(.707*360 / 48);
    
    HP = (1 - alpha1 / 2)*(1 - alpha1 / 2)*(Close - 2*Close[1] + Close[2]) + 2*(1 - alpha1)*HP[1] - (1 - alpha1)* (1 - alpha1)*HP[2];
    
    //Smooth with a Super Smoother Filter from equation 3-3
    a1 = expvalue(-1.414*3.14159 / 10);
    b1 = 2*a1*Cosine(1.414*180 / 10);
    c2 = b1;
    c3 = -a1*a1;
    c1 = 1 - c2 - c3;
    Filt = c1*(HP + HP[1]) / 2 + c2*Filt[1] + c3*Filt[2];
    
    //Pearson correlation for each value of lag
    For Lag = 0 to 48 Begin
      //Set the averaging length as M
      M = AvgLength;
      If AvgLength = 0 Then M = Lag;
      Sx = 0;
      Sy = 0;
      Sxx = 0;
      Syy = 0;
      Sxy = 0;
      For count = 0 to M - 1 Begin
    68:A Butterworth filter is a favorite analog filter because its frequency response is maximally flat, near zero frequency. Years ago, I translated analog Butterworth filters to their digital approximations having like degrees in the numerator and denominator of the transfer response. The transfer response is characterized by a single variable: the critical period. The critical period is that where the output is attenuated by $3$ dB relative to the input data.
    70:The digital Butterworth filter approximations included numerators whose coefficients were $[1 2 1] and [1 3 3 1]$ for two- and three-pole con- figurations, respectively. However, for applications to trading, I noted that the primary contribution of the numerator terms was to increase the filter lag. So I created modified versions simply by deleting all but the constant term in the numerator of the Butterworth transfer response.
    72:The equations for the two-pole modified Butterworth filter are:
    85:The equations for the three-pole modified Butterworth filter are:
    100:The frequency responses for two- and three-pole modified Butterworth filters whose critical period was set at a 10-bar cycle are shown in ­Figure 3.8. The three-pole version gives about 6 dB more attenuation at the Nyquist frequency than the two-pole version. That means the output wave amplitude of the three-pole version would be half the wave amplitude at the Nyquist frequency. In some applications, this difference in filtered amplitude could be important.
    104:**Figure 3.8** *Frequency Response of Two- and Three-Pole Modified Butterworth Filters Where Period = 10*
    106:The delay of the two- and three-pole modified Butterworth filters whose critical period was set at a 10-bar cycle is shown in Figure 3.9. The price to be paid for the additional rejection band attenuation is an increase of almost two bars of additional delay near the critical period. In addition, there is greater percentage dispersion distortion across the pass band.
    119:(3-3)
    121:![Figure 3.9: Lags of Two- and Three-Pole Modified Butterworth Filters](assets/ch3_fig_3_9.png)
    123:**Figure 3.9** *Lags of Two- and Three-Pole Modified Butterworth Filters Where Period = 10*
    133:A SuperSmoother filter is used anytime a moving average of any type would otherwise be used, with the result that the SuperSmoother filter output would have substantially less lag for an equivalent amount of smoothing produced by the moving average. For example, a five-bar SMA has a cutoff period of approximately 10 bars and has two bars of lag. A SuperSmoother filter with a cutoff period of 10 bars has a lag a half bar larger than the two-pole modified Butterworth filter shown in Figure 3.9. Therefore, such a SuperSmoother filter has a maximum lag of approximately 1.5 bars and even less lag into the attenuation band of the filter. The differential in lag between moving average and SuperSmoother filter outputs becomes even larger when the cutoff periods are larger.
    ✓ • 0ms

## Activity

    Opened https://doi.org/10.1007/BF02546511

## Activity

    Searched the web for site:traders.com Ehlers measuring market cycles September 2016 autocorrelation 360

## Activity

    Opened https://traders.com/files/Ehlers1609.html

## Activity

    Searched the web for site:traders.com "Measuring Market Cycles" September 2016 11-16 issue ehlers volume 34 article archive

## Activity

    Opened https://store.traders.com/ch9s2012.html

## Assistant

The noise control kept the same strongest period for 108 samples. I’ll show that stretch and label the market charts by time of day.

## Activity

    $ cd notes/indicators/john-ehlers/auto-correlation-periodogram/assets && apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: s01.json
        @@
           "include": "../../../shared/data/ant-settings.json",
        +  "layout": { "timeTicksFormat": "%H:%M" },
        *** Update File: s07.json
        @@
        -  "layout": { "timeTicksFormat": "%Y-%m", "nav": true, "selection": { "from": "2025-09-15", "to": "2026-11-30" } }
        +  "layout": { "timeTicksFormat": "%Y-%m", "nav": true, "selection": { "from": "2028-03-01", "to": "2029-06-01" } }
        *** Add File: centroid.svg
        +<svg xmlns="http://www.w3.org/2000/svg" width="1080" height="610" viewBox="0 0 1080 610" role="img" aria-labelledby="title description">
        +  <title id="title">Two ANT periodograms with the same balance point to two decimal places</title>
        +  <desc id="description">Enhanced article scores, December 11, 2026. At 10:36 periods 10, 21, 22 and 23 qualify, leaving the centroid in a gap. At 12:23 periods 15 through 18 qualify, with the maximum at 16. Both centroids round to 16.37 bars.</desc>
        +  <rect width="1080" height="610" fill="#171b22"/>
        +  <defs>
        +    <g id="axes" font-size="17" fill="#bdc9d6">
        +      <path stroke="#415063" d="M76 -160H1004 M76 -80H1004 M76 0H1004"/>
        +      <path stroke="#ffcb8c" stroke-dasharray="5 5" stroke-width="1.5" d="M76 -40H1004"/>
        +      <g text-anchor="end">
        +        <text x="64" y="-154">1.00</text><text x="64" y="-74">0.50</text>
        +        <text x="64" y="-34" fill="#ffcb8c">0.25</text><text x="64" y="6">0</text>
        +      </g>
        +      <g text-anchor="middle" transform="translate(0 25)">
        +        <text x="90">3</text><text x="150">6</text><text x="230">10</text><text x="350">16</text>
        +        <text x="470">22</text><text x="590">28</text><text x="710">34</text><text x="830">40</text><text x="990">48</text>
        +      </g>
        +    </g>
        +  </defs>
        +  <g font-family="Arial, Helvetica, sans-serif" font-size="18" fill="#f6f8fa">
        +    <text x="30" y="35" font-weight="bold">Enhanced score</text>
        +    <path stroke="#8093a9" stroke-width="14" d="M243 36v-15"/><text x="260" y="35">Excluded</text>
        +    <path stroke="#ff5979" stroke-width="14" d="M405 36v-15"/><text x="422" y="35">Included</text>
        +    <path stroke="#ffdfac" stroke-width="14" d="M554 36v-15"/><text x="571" y="35">Peak</text>
        +    <path stroke="#75eff2" stroke-width="3" d="M672 39v-21"/><text x="686" y="35">Centroid</text>
        +    <path stroke="#ffcb8c" stroke-width="2" stroke-dasharray="5 5" d="M819 29h35"/><text x="864" y="35">Cutoff</text>
        +    <g transform="translate(0 265)">
        +      <use href="#axes"/>
        +      <text x="76" y="-183" font-size="23" font-weight="bold">10:36</text>
        +      <path stroke="#8093a9" stroke-width="15" d="M110 0v-.216 M150 0v-4.078 M210 0v-3.357 M250 0v-2.437 M270 0v-.008 M290 0v-.221 M310 0v-.991 M330 0v-.288 M350 0v-.080 M370 0v-.251 M390 0v-2.080 M410 0v-12.281 M430 0v-38.057 M510 0v-27.705 M530 0v-12.475 M550 0v-4.887 M570 0v-1.770 M590 0v-.629 M610 0v-.231 M630 0v-.092 M650 0v-.040 M670 0v-.020 M690 0v-.011"/>
        +      <path stroke="#ff5979" stroke-width="15" d="M450 0v-64.935 M470 0v-68.631 M490 0v-50.139"/>
        +      <path stroke="#ffdfac" stroke-width="15" d="M230 0v-160"/>
        +      <path stroke="#75eff2" stroke-width="3" d="M357.415 -177V0"/>
        +      <text x="368" y="-182" fill="#75eff2">16.37076</text>
        +      <text x="650" y="-107" font-size="21">Peak at 10 bars</text>
        +      <text x="650" y="-78" fill="#bdc9d6">Score at 16: 0.000501</text>
        +    </g>
        +    <g transform="translate(0 515)">
        +      <use href="#axes"/>
        +      <text x="76" y="-183" font-size="23" font-weight="bold">12:23</text>
        +      <path stroke="#8093a9" stroke-width="15" d="M130 0v-.063 M150 0v-.047 M290 0v-.049 M310 0v-5.305 M410 0v-6.574 M430 0v-.498 M450 0v-.017 M630 0v-.017 M650 0v-.039 M670 0v-.074 M690 0v-.119 M710 0v-.168 M730 0v-.214 M750 0v-.251 M770 0v-.276 M790 0v-.288 M810 0v-.288 M830 0v-.279 M850 0v-.262 M870 0v-.241 M890 0v-.218 M910 0v-.195 M930 0v-.172 M950 0v-.151 M970 0v-.131 M990 0v-.114"/>
        +      <path stroke="#ff5979" stroke-width="15" d="M330 0v-64.361 M370 0v-127.506 M390 0v-42.157"/>
        +      <path stroke="#ffdfac" stroke-width="15" d="M350 0v-160"/>
        +      <path stroke="#75eff2" stroke-width="3" d="M357.485 -177V0"/>
        +      <text x="368" y="-182" fill="#75eff2">16.37424</text>
        +      <text x="650" y="-107" font-size="21">Peak at 16 bars</text>
        +      <text x="650" y="-78" fill="#bdc9d6">Score at 16: 1.000000</text>
        +    </g>
        +    <text x="540" y="584" text-anchor="middle" font-size="20">Candidate period (bars)</text>
        +  </g>
        +</svg>
        *** End Patch
        PATCH
        bash run.sh; head -c 230 s01.html; git diff --stat
    Success. Updated the following files:
    A centroid.svg
    M s01.json
    M s07.json
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/tone.csv: Single sinusoid (scalar, 768 samples, day1), 95 + 5∙cos(2πt/20)
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/linear-period-sweep.csv: Chirp (scalar, 1120 samples, day1), warmup(12∙8) + 95 + 5∙chirp(linPer, 1024, 8 ➜ 40)
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/three-sinusoids.csv: Multiple sinusoids (scalar, 768 samples, day1), 94 + 2∙cos(2πt/8) + 2∙cos(2πt/16) + 2∙cos(2πt/32)
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/noise.csv: Step (scalar, 2048 samples, day1), step(100[1024] ➜ 100[1024]) + noise(0.01)
    wrote /tmp/tmp.y8O4kOYyMh/chart-data.json and /tmp/tmp.y8O4kOYyMh/chart-layout.json
    wrote /tmp/tmp.TJVacIDE0h/chart-data.json and /tmp/tmp.TJVacIDE0h/chart-layout.json
    wrote /tmp/tmp.ThbOc041Kh/chart-data.json and /tmp/tmp.ThbOc041Kh/chart-layout.json
    wrote /tmp/tmp.uYCDdxOEok/chart-data.json and /tmp/tmp.uYCDdxOEok/chart-layout.json
    wrote /tmp/tmp.uWlXX8IUq8/chart-data.json and /tmp/tmp.uWlXX8IUq8/chart-layout.json
    wrote /tmp/tmp.klaPu0booz/chart-data.json and /tmp/tmp.klaPu0booz/chart-layout.json
    wrote /tmp/tmp.Zv1LcRBfwv/chart-data.json and /tmp/tmp.Zv1LcRBfwv/chart-layout.json
    <!DOCTYPE html>
    <html lang="en" data-theme="dark">
    <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Indicator Study</title>
    <!--script src="https://d3js.org/d3.v7.min.js"></ .../auto-correlation-periodogram/assets/run.sh     | 24 +++++++++++++++++-----
     .../auto-correlation-periodogram/assets/s01.html   |  2 +-
     .../auto-correlation-periodogram/assets/s01.json   |  1 +
     3 files changed, 21 insertions(+), 6 deletions(-)
    ✓ • 1.29s

## Reasoning

I'm verifying some approximate positions for tiny bars while also checking for errors in my mapping array. I need to resolve details regarding a magazine article from vol 34, issue 9.

## Activity

    $ export NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules; cd notes/indicators/john-ehlers/auto-correlation-periodogram && bash assets/run.sh --svg && cd ../../../.. && node /tmp/essay-acp/review.cjs s01 s07 centroid
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/tone.csv: Single sinusoid (scalar, 768 samples, day1), 95 + 5∙cos(2πt/20)
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/linear-period-sweep.csv: Chirp (scalar, 1120 samples, day1), warmup(12∙8) + 95 + 5∙chirp(linPer, 1024, 8 ➜ 40)
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/three-sinusoids.csv: Multiple sinusoids (scalar, 768 samples, day1), 94 + 2∙cos(2πt/8) + 2∙cos(2πt/16) + 2∙cos(2πt/32)
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/noise.csv: Step (scalar, 2048 samples, day1), step(100[1024] ➜ 100[1024]) + noise(0.01)
    wrote /tmp/tmp.DsgH8Av1Qc/chart-data.json and /tmp/tmp.DsgH8Av1Qc/chart-layout.json
    wrote /tmp/tmp.bOjZ1KMEj9/chart-data.json and /tmp/tmp.bOjZ1KMEj9/chart-layout.json
    wrote /tmp/tmp.eVlfj9QHan/chart-data.json and /tmp/tmp.eVlfj9QHan/chart-layout.json
    wrote /tmp/tmp.Zxv7FAkqcz/chart-data.json and /tmp/tmp.Zxv7FAkqcz/chart-layout.json
    wrote /tmp/tmp.NMbT1w4JIt/chart-data.json and /tmp/tmp.NMbT1w4JIt/chart-layout.json
    wrote /tmp/tmp.7NtAgNSQLq/chart-data.json and /tmp/tmp.7NtAgNSQLq/chart-layout.json
    wrote /tmp/tmp.1Om96Lwrs4/chart-data.json and /tmp/tmp.1Om96Lwrs4/chart-layout.json
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s02.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s03.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s04.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s05.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s06.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s07.svg
    s01 html 422 43
    s01 svg 422 43
    s07 html 329 41
    s07 svg 329 41
    centroid svg 0 28
    ✓ • 10.54s

## Activity

    Searched the web for "Measuring Market Cycles" Ehlers September 2016 site:traders.com

## Activity

    Opened https://store.traders.com/ch9s2012.html

## Activity

    Searched the web for "Korrelationstheorie der stationären stochastischen Prozesse" Khintchine site:link.springer.com 1934

## Activity

    Viewed image /tmp/essay-acp/centroid-svg.png

## Activity

    Viewed image /tmp/essay-acp/s06-html.png

## Activity

    Viewed image /tmp/essay-acp/s07-svg.png

## Activity

    $ node - <<'NODE'
        const fs=require('fs');const get=stem=>{const line=fs.readFileSync(`notes/indicators/john-ehlers/auto-correlation-periodogram/assets/${stem}.html`,'utf8').split('\n').find(line=>line.startsWith('loadFile({"description"'));return Object.values(JSON.parse(line.slice(9,line.lastIndexOf('}')+1)).series).map(series=>series.data)};const [noise,heat,dc]=get('s07');const eligible=(heat,index)=>heat[index].values[Math.round(dc[index].value)-8]>=.25;const peaks=heat.map(row=>row.values.indexOf(row.valueMax)+8);console.log('noise',peaks.slice(256).filter(value=>value===8).length,dc.slice(893,1001).filter(row=>row.value===8).length,dc.slice(893,1001).filter(row=>row.value===8).at(-1));let best=0,last=0;for(let index=256;index<2048;index++){if(dc[index].value===8)last++;else last=0;if(last>best){best=last;console.log(best===70?index:'',best===70?dc[index].time:'')}}console.log('longest exact',best); const [price,scores,estimates]=get('s01');for(const index of [1482,1483,1484,1589,1590,1591]){console.log(index,estimates[index],scores[index].values.map((score,idx)=>[idx+3,score]).filter(([,score])=>score>=.25).map(([bin])=>bin))}const [sweep,hm,curve]=get('s04');let phase=0,err=0;for(let index=0;index<1120;index++){phase+=2*Math.PI/(8+32*Math.max(index-96,0)/1023);err=Math.max(err,Math.abs(sweep[index].value-100-5*Math.cos(phase)));}console.log('sweep check',err,curve.at(-1));console.log('s03 first',get('s03')[2][50]);console.log('enhanced max',Math.max(...get('s02')[2].slice(1403,1824).map((row,offset)=>Math.abs(row.value-estimates[1403+offset].value))));
        NODE
        cd /tmp/essay-acp; for stem in s0?; do :; done; for stem in s0?-svg.png; do compare -metric AE "$stem" "${stem/-svg/-html}" null: 2>&1; echo " $stem"; done; ls -lh | rg 'html|wiener|wiley'
    noise 557 65 { time: '2028-10-20T00:00:00', value: 8 }
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    longest exact 64
    1482 { time: '2026-12-11T10:34:00', value: 21.054259356117875 } [ 10, 20, 21, 22, 23, 24 ]
    1483 { time: '2026-12-11T10:35:00', value: 19.882817590933033 } [ 10, 20, 21, 22, 23, 24 ]
    1484 { time: '2026-12-11T10:36:00', value: 16.37076116476348 } [ 10, 21, 22, 23 ]
    1589 { time: '2026-12-11T12:21:00', value: 15.96737059786456 } [ 15, 16, 17 ]
    1590 { time: '2026-12-11T12:22:00', value: 16.002044238721417 } [ 15, 16, 17 ]
    1591 { time: '2026-12-11T12:23:00', value: 16.374239837799937 } [ 15, 16, 17, 18 ]
    sweep check 1.9397816686250735e-12 { time: '2029-04-18T00:00:00', value: 39.37586310685212 }
    s03 first { time: '2025-03-13T00:00:00', value: 38.82947268305761 }
    enhanced max 16.846886077809902
    629 s01-svg.png
    633 s02-svg.png
    906 s03-svg.png
    2101 s04-svg.png
    1152 s05-svg.png
    531 s06-svg.png
    1496 s07-svg.png
    -rw-r--r-- 1 dev dev  91K Dec 29 22:51 s01-html.png
    -rw-r--r-- 1 dev dev 112K Dec 29 22:48 s02-html.png
    -rw-r--r-- 1 dev dev  73K Dec 29 22:48 s03-html.png
    -rw-r--r-- 1 dev dev 137K Dec 29 22:48 s04-html.png
    -rw-r--r-- 1 dev dev  73K Dec 29 22:48 s05-html.png
    -rw-r--r-- 1 dev dev 152K Dec 29 22:48 s06-html.png
    -rw-r--r-- 1 dev dev 133K Dec 29 22:51 s07-html.png
    -rw-r--r-- 1 dev dev  39K Dec 29 22:48 wiener.json
    -rw-r--r-- 1 dev dev 5.2K Dec 29 22:48 wiley
    ✓ • 275ms

## Reasoning

I'm checking our budget to ensure it's sufficient. I need to estimate the time and gather correct spectral sources, verifying them through Crossref. I'll attempt to fetch the link resolver and original scans from MIT.

## Activity

    $ curl -sSL --max-time 15 'https://doi.org/10.1007/BF02546511' -w '%{url_effective} %{http_code}\n' -o /tmp/essay-acp/wiener-page; curl -sSL --max-time 15 'https://doi.org/10.1007/BF01449156' -w '%{url_effective} %{http_code}\n' -o /tmp/essay-acp/khintchine-page; curl -sSL --max-time 20 'https://projecteuclid.org/journals/acta-mathematica/volume-55/issue-none/Generalized-harmonic-analysis/10.1007/BF02546511.pdf' -o /tmp/essay-acp/wiener.pdf -w '%{http_code}\n'; file /tmp/essay-acp/wiener.pdf; curl -sSL --max-time 15 'https://api.crossref.org/works/10.1002/9781118728611.ch8' -o /tmp/essay-acp/ch8.json -w '%{http_code}\n'
    https://projecteuclid.org/euclid.acta/1485887877 200
    https://link.springer.com/article/10.1007/BF01449156?error=cookies_not_supported&code=2ebee341-492c-40c2-8aeb-fca5e09bdb34 200
    200
    /tmp/essay-acp/wiener.pdf: HTML document, ASCII text, with very long lines (1162), with no line terminators
    200
    ✓ • 4.37s

## Activity

    Viewed image /tmp/essay-acp/s04-html.png

## Activity

    Viewed image /tmp/essay-acp/s03-svg.png

## Activity

    Viewed image /tmp/essay-acp/s05-html.png

## Activity

    Viewed image /tmp/essay-acp/s02-svg.png

## Activity

    $ head -c 260 /tmp/essay-acp/wiener-page; rg -io '<title>[^<]+|<meta name="citation_[^"]+" content="[^"<>]{1,200}' /tmp/essay-acp/khintchine-page | head -20; node -p 'const item=require("/tmp/essay-acp/ch8.json").message;[item.title,item.page,item.DOI,item.author]'; rg -n -i 'wiener|khintchi' ../znote/inputs/john-ehlers/tasc/1997-09-do-cycles-exist-in-the-market/content.md | cut -c1-811; rg -n 'EnhanceResolution|AvgLength|HP =|HP\s*=|alpha1|alpha2|alpha3|Filt =' ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/content.md | head -22; sed -n '255,297p' ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md; rg -n 'mulberry|Mulberry' notes/indicators/shared/generators.js; ls -la /tmp/essay-acp/*page
    <html style="height:100%"><head><META NAME="ROBOTS" CONTENT="NOINDEX, NOFOLLOW"><meta name="format-detection" content="telephone=no"><meta name="viewport" content="initial-scale=1.0"><meta http-equiv="X-UA-Compatible" content="IE=edge,chrome=1"><script type="t<title>Korrelationstheorie der stationären stochastischen Prozesse | Mathematische Annalen | Springer Nature Link
    <meta name="citation_pdf_url" content="https://link.springer.com/content/pdf/10.1007/BF01449156.pdf
    <meta name="citation_fulltext_html_url" content="https://link.springer.com/article/10.1007/BF01449156
    <meta name="citation_journal_title" content="Mathematische Annalen
    <meta name="citation_journal_abbrev" content="Math. Ann.
    <meta name="citation_publisher" content="Springer-Verlag
    <meta name="citation_issn" content="1432-1807
    <meta name="citation_title" content="Korrelationstheorie der stationären stochastischen Prozesse
    <meta name="citation_volume" content="109
    <meta name="citation_issue" content="1
    <meta name="citation_publication_date" content="1934/12
    <meta name="citation_firstpage" content="604
    <meta name="citation_lastpage" content="615
    <meta name="citation_article_type" content="Article
    <meta name="citation_language" content="de
    <meta name="citation_doi" content="10.1007/BF01449156
    <meta name="citation_springer_api_url" content="http://api.springer.com/xmldata/jats?q=doi:10.1007/BF01449156&amp;api_key=
    <meta name="citation_reference" content="Die ziemlich verbreitete Ausdrucksweise &#8220;durch die Angabe vonx
    <meta name="citation_reference" content="Atti del Congr. Intern. dei Matem. Bologna 1928, B. V, S. 133&#8211;139; insbesondere S. 138.
    <meta name="citation_reference" content="Als Wahrscheinlichkeit einer die Punkte des Phasenraums kennzeichnenden Eigenschaft ist dabei das relative Lebesguesche Ma&#223; der Menge derjenigen Punkte aufzufassen, die diese Eigenschaft aufweise
    [
      [ 'Autocorrelation' ],
      '91-114',
      '10.1002/9781118728611.ch8',
      undefined
    ]
    23:More than a century later, in 1930, mathematician Norbert Wiener provided the major turning point for the theory of spectral analysis when he published his classic paper, "Generalized Harmonic Analysis." Precise statistical definitions of autocorrelation and power spectral density for stationary random processes were among his contributions. The use of Fourier transforms, rather than the Fourier series of traditional harmonic analysis, enabled Wiener to define spectra in terms of a continuum of frequencies rather than as discrete harmonic frequencies.
    94:  EnhanceResolution(False);
    97:  AvgLength(3),
    102:  alpha1(0),
    138:alpha1 = (1 - Sine(360 / 48)) / Cosine(360 / 48);
    139:HP = .5*(1 + alpha1)*(Close - Close[1]) + alpha1*HP[1];
    147:Filt = c1*(HP + HP[1]) / 2 + c2*Filt[1] + c3*Filt[2];
    152:  M = AvgLength;
    153:  If AvgLength = 0 Then M = Lag;
    201:If EnhanceResolution = True Then Begin
    
    **Code Listing 8-3. Autocorrelation Periodogram EasyLanguage Code**
    
    ```easylanguage
    {
      Autocorrelation Periodogram
      © 2013   John F. Ehlers
    }
    Vars:
      AvgLength(3),
      M(0),
      N(0),
      X(0),
      Y(0),
      alpha1(0),
      HP(0),
      a1(0),
      b1(0),
      c1(0),
      c2(0),
      c3(0),
      Filt(0),
      Lag(0),
      count(0),
      Sx(0),
      Sy(0),
      Sxx(0),
      Syy(0),
      Sxy(0),
      Period(0),
      Sp(0),
      Spx(0),
      MaxPwr(0),
      DominantCycle(0),
      Color1(0),
      Color2(0),
      Color3(0);
    
    Arrays:
      Corr[48](0),
      CosinePart[48](0),
      SinePart[48](0),
      SqSum[48](0),
    63:  /** Mulberry32 deterministic uniform PRNG returning values in [0, 1). */
    75:  /** Polar Box-Muller standard Gaussian PRNG N(0, 1) backed by Mulberry32. */
    -rw-r--r-- 1 dev dev 210031 Dec 29 22:52 /tmp/essay-acp/khintchine-page
    -rw-r--r-- 1 dev dev   1158 Dec 29 22:52 /tmp/essay-acp/wiener-page
    ✓ • 0ms

## Activity

    $ sed -n '117,155p;340,389p' go/indicators/johnehlers/autocorrelationperiodogram/autocorrelationperiodogram.go; sed -n '296,316p' ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch8.md; rg -n 'citation_author|Khintchine|Khinchin' /tmp/essay-acp/khintchine-page | cut -c1-180 | head -8; sed -n '288,310p' ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/content.md; rg -n '^[#>]' notes/indicators/ -g readme.md | head; node - <<'NODE'
        const fs=require('fs');const dir='notes/indicators/john-ehlers/auto-correlation-periodogram/assets';const line=fs.readFileSync(`${dir}/s07.html`,'utf8').split('\n').find(line=>line.startsWith('loadFile({"description"'));const [input,hm,dc]=Object.values(JSON.parse(line.slice(9,line.lastIndexOf('}')+1)).series).map(series=>series.data);let run=0;for(let index=256;index<input.length;index++){run=dc[index].value===8?run+1:0;if(run===64)console.log(index-63,index,dc[index-63],dc[index]);}console.log('same three cols',hm.slice(893,1001).filter(row=>row.values[0]===1).length);
        NODE
        }
        if cfg.AveragingLength < 0 || cfg.AveragingLength == 1 {
            return nil, fmt.Errorf("%s: averagingLength must be 0 or >= 2", invalid)
        }
    
        var pole, hp0, hp1, hp2 float64
        if cfg.Source == Article {
            theta := twoPi / float64(cfg.MaxPeriod)
            cosine := math.Cos(theta)
            pole = (1.0 - math.Sin(theta)) / cosine
            hp0 = 0.5 * (1.0 + pole)
            hp1 = pole
            hp2 = 0.0
        } else {
            theta := inverseSqrtTwo * twoPi / float64(cfg.MaxPeriod)
            cosine := math.Cos(theta)
            alpha := (cosine + math.Sin(theta) - 1.0) / cosine
            pole = 1.0 - alpha
            hp0 = (1.0 - alpha/2.0) * (1.0 - alpha/2.0)
            hp1 = 2.0 * pole
            hp2 = pole * pole
        }
    
        a := math.Exp(-sqrtTwo * math.Pi / float64(resolvedMin))
        ss2 := 2.0 * a * math.Cos(sqrtTwo*math.Pi/float64(resolvedMin))
        ss3 := -a * a
        ss1 := 1.0 - ss2 - ss3
        if !(pole > 0.0 && pole < 1.0 && a > 0.0 && a < 1.0 && ss1 > 0.0) ||
            math.IsNaN(hp0) || math.IsInf(hp0, 0) || math.IsNaN(hp1) || math.IsInf(hp1, 0) ||
            math.IsNaN(hp2) || math.IsInf(hp2, 0) || math.IsNaN(ss1) || math.IsInf(ss1, 0) ||
            math.IsNaN(ss2) || math.IsInf(ss2, 0) || math.IsNaN(ss3) || math.IsInf(ss3, 0) {
            return nil, fmt.Errorf("%s: periods must yield finite stable coefficients", invalid)
        }
    
        barComp, quoteComp, tradeComp := cfg.BarComponent, cfg.QuoteComponent, cfg.TradeComponent
        if barComp == 0 {
            barComp = entities.DefaultBarComponent
        }
        if quoteComp == 0 {
        }
        if math.IsInf(sample, 0) {
            return PeriodogramOutput{}, errors.New("sample must be finite or NaN (skipped)")
        }
    
        var high float64
        if s.params.Source == Article {
            high = s.hp0*(sample-s.close1) + s.hp1*s.high1
        } else {
            high = s.hp0*(sample-2.0*s.close1+s.close2) + s.hp1*s.high1 - s.hp2*s.high2
        }
        filteredValue := s.ss1*(high+s.high1)/2.0 + s.ss2*s.filtered[0] + s.ss3*s.filtered[1]
        if !isFiniteFloat(high) || !isFiniteFloat(filteredValue) {
            return PeriodogramOutput{}, errors.New("filter arithmetic overflowed")
        }
    
        nextFiltered := make([]float64, s.historyLength)
        nextFiltered[0] = filteredValue
        copy(nextFiltered[1:], s.filtered[:s.historyLength-1])
    
        nextCorrelations := slices.Clone(s.correlations)
        for lag := 0; lag <= s.params.MaxPeriod; lag++ {
            windowLen := s.params.AveragingLength
            if windowLen == 0 {
                windowLen = lag
            }
            var sx, sy, sxx, syy, sxy float64
            for count := range windowLen {
                x := nextFiltered[count]
                y := nextFiltered[lag+count]
                sx += x
                sy += y
                sxx += x * x
                sxy += x * y
                syy += y * y
            }
            windowFloat := float64(windowLen)
            denominator := (windowFloat*sxx - sx*sx) * (windowFloat*syy - sy*sy)
            if !isFiniteFloat(sx) || !isFiniteFloat(sy) || !isFiniteFloat(sxx) ||
                !isFiniteFloat(syy) || !isFiniteFloat(sxy) || !isFiniteFloat(denominator) {
                return PeriodogramOutput{}, errors.New("Pearson arithmetic overflowed")
            }
            if denominator > 0.0 {
                nextCorrelations[lag] = (windowFloat*sxy - sx*sy) / math.Sqrt(denominator)
            }
            if !isFiniteFloat(nextCorrelations[lag]) {
                return PeriodogramOutput{}, errors.New("Pearson correlation overflowed")
            }
        }
    
      SinePart[48](0),
      SqSum[48](0),
      R[48, 2](0),
      Pwr[48](0);
    
    //Highpass filter cyclic components whose periods are shorter than 48 bars
    alpha1 = (Cosine(.707*360 / 48) + Sine (.707*360 / 48) - 1) / Cosine(.707*360 / 48);
    
    HP = (1 - alpha1 / 2)*(1 - alpha1 / 2)*(Close - 2*Close[1] + Close[2]) + 2*(1 - alpha1)*HP[1] - (1 - alpha1)* (1 - alpha1)*HP[2];
    
    //Smooth with a Super Smoother Filter from equation 3-3
    a1 = expvalue(-1.414*3.14159 / 10);
    b1 = 2*a1*Cosine(1.414*180 / 10);
    c2 = b1;
    c3 = -a1*a1;
    c1 = 1 - c2 - c3;
    Filt = c1*(HP + HP[1]) / 2 + c2*Filt[1] + c3*Filt[2];
    
    //Pearson correlation for each value of lag
    For Lag = 0 to 48 Begin
      //Set the averaging length as M
    72:    <meta name="dc.creator" content="Khintchine, A."/>
    85:    <meta name="citation_reference" content="citation_journal_title=Proc. Nat. Acad. Sci. U. S. A.; citation_title=Proof of the quasiergodic hypothesis; citation_author=J. Neuma
    87:    <meta name="citation_author" content="Khintchine, A."/>
    88:    <meta name="citation_author_institution" content="Moskau"/>
    408:    <script type="application/ld+json">{"mainEntity":{"headline":"Korrelationstheorie der stationären stochastischen Prozesse","description":"","datePublished":"","dateModifie
    756:        <ul class="c-article-author-list c-article-author-list--short" data-test="authors-list" data-component-authors-activator="authors-list"><li class="c-article-author-list
    851:                </p></li><li class="c-article-references__item js-c-reading-companion-references-item" data-counter="11)"><p class="c-article-references__text" id="ref-CR11">Pr
    ---
    
    ## BibTeX
    
    ```bibtex
    @article{ehlers_measuring_cycles_2016,
      author = {Ehlers, John F.},
      title = {Measuring Market Cycles},
      journal = {Technical Analysis of STOCKS \& COMMODITIES},
      volume = {34},
      number = {9},
      pages = {11--16},
      year = {2016},
      month = sep,
      url = {https://technical.traders.com/archive/article.asp?file=\V34\C09\280EHLE.pdf}
    }
    
    @misc{traders_tips_2016_09,
      author = {{Technical Analysis of STOCKS \& COMMODITIES}},
      title = {Traders' Tips: Measuring Market Cycles},
      year = {2016},
      month = sep,
      howpublished = {online},
    901 964 { time: '2028-06-16T00:00:00', value: 8 } { time: '2028-09-13T00:00:00', value: 8 }
    same three cols 108
    ✓ • 0ms

## Assistant

The three-tone input produced one qualifying period throughout the settled window. I’ll build the essay around that result and the two ANT readings.

## Activity

    file changes: Completed · 3 changes
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/assets/centroid.svg
    @@ -33,4 +33,4 @@
           <text x="368" y="-182" fill="#75eff2">16.37076</text>
    -      <text x="650" y="-107" font-size="21">Peak at 10 bars</text>
    -      <text x="650" y="-78" fill="#bdc9d6">Score at 16: 0.000501</text>
    +      <text x="650" y="-119" font-size="21">Peak at 10 bars</text>
    +      <text x="650" y="-90" fill="#bdc9d6">Score at 16: 0.000501</text>
         </g>
    @@ -44,4 +44,4 @@
           <text x="368" y="-182" fill="#75eff2">16.37424</text>
    -      <text x="650" y="-107" font-size="21">Peak at 16 bars</text>
    -      <text x="650" y="-78" fill="#bdc9d6">Score at 16: 1.000000</text>
    +      <text x="650" y="-119" font-size="21">Peak at 16 bars</text>
    +      <text x="650" y="-90" fill="#bdc9d6">Score at 16: 1.000000</text>
         </g>
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/readme.md
    # John Ehlers’ Autocorrelation Periodogram: A Cycle That Isn't There
    
    > The average of two notes is under no obligation to be playing.
    
    At 10:36 the dominant cycle was 16.37 bars. At 12:23 it was 16.37 bars again. I was about to give an oscillator the same eight-bar lookback on both occasions. Then I checked how much of a 16-bar cycle the instrument had actually found.
    
    At 12:23 the score for 16 bars was **1**, the highest possible. At 10:36 it was **0.000501**.
    
    ![ANT price and volume above a periodogram. Near 10:36 the white line leaves a ridge above 20 bars for one at 10; near 12:23 it follows a single ridge around 16.](assets/s01.svg)
    
    *Figure 1. ANT, December 11, 2026, 09:15–16:15, fixture-local time. One-minute trade prices above; candidate periods in bars below. Article calculation, 3–48 bars, three observations per correlation, enhancement on.* [Interactive study](assets/s01.html) · [Settings](assets/s01.json)
    
    Read the lower pane **vertically** first. At any one time, each row asks how well a particular period accounts for a pattern of similarities in recent prices. Pale cells score higher than dark ones in the same column. Read horizontally to follow a ridge through time. The thin white line is a second output of the Autocorrelation Periodogram (ACP): the estimated *dominant cycle*, in bars. It doesn't have to follow the brightest row.
    
    I took the two columns out of the chart, turned them on their sides and kept the numerical scale fixed.
    
    ![Two spectra on identical axes. At 10:36 the centroid falls between a peak at 10 and a group at 21–23. At 12:23 it falls among the qualifying bars at 15–18.](assets/centroid.svg)
    
    *Figure 2. Scores from Figure 1 before the viewer maps them to colors. Gold marks the maximum, pink the other qualifying periods, gray the excluded periods and cyan the weighted mean. The dashed line is the 0.25 cutoff.*
    
    At 10:36 I'd have had to explain why I chose a period in the gap. At 12:23 I could have pointed to a cluster around 16 that had been there for several observations. Neither column told me whether prices were about to rise. One gave me a much better reason to try eight bars.
    
    I picked that pair after looking at the data. To see how unusual the first reading was, I rounded the white line to the nearest whole period at **every** close in the selection, then asked whether that row qualified to help calculate the line. It failed on **58 of 421** closes. That's a property of these settings on this interval, not a failure rate for the market.
    
    [The measurement](#listening-for-a-note) · [The arithmetic of 1637](#how-to-get-1637) · [Two recipes](#two-recipes) · [Controlled signals](#give-it-one-note) · [The lookback decision](#back-to-eight-bars) · [Calculation details](#appendix-a-the-roofing-filter) · [Reproduction](#reproducing-the-studies)
    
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
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/auto-correlation-periodogram/references.bib
    @book{Ehlers2013Cycle,
      author = {Ehlers, John F.},
      title = {Cycle Analytics for Traders: Advanced Technical Trading Concepts},
      publisher = {Wiley},
      year = {2013},
      doi = {10.1002/9781118728611},
      urldate = {2026-12-29}
    }
    
    @article{Ehlers2016Measuring,
      author = {Ehlers, John F.},
      title = {Measuring Market Cycles},
      journal = {Technical Analysis of Stocks \& Commodities},
      year = {2016},
      month = sep,
      volume = {34},
      number = {9},
      pages = {11--16}
    }
    
    @article{Khintchine1934Korrelationstheorie,
      author = {Khintchine, A.},
      title = {Korrelationstheorie der stationären stochastischen {Prozesse}},
      journal = {Mathematische Annalen},
      year = {1934},
      volume = {109},
      number = {1},
      pages = {604--615},
      doi = {10.1007/BF01449156},
      urldate = {2026-12-29}
    }
    
    @misc{McCrary2016TradeStation,
      author = {McCrary, Doug},
      title = {{TradeStation}: September 2016},
      howpublished = {Traders' Tips, Technical Analysis of Stocks \& Commodities},
      year = {2016},
      month = sep,
      url = {https://www.traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html}
    }
    
    @article{Wiener1930Generalized,
      author = {Wiener, Norbert},
      title = {Generalized Harmonic Analysis},
      journal = {Acta Mathematica},
      year = {1930},
      volume = {55},
      pages = {117--258},
      doi = {10.1007/BF02546511},
      urldate = {2026-12-29}
    }

## Assistant

The main draft is in place. I’ll add the calculation details and check the equations, references, and reproduction steps.

## Activity

    $ cd notes/indicators/john-ehlers/auto-correlation-periodogram && apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: readme.md
        @@
        -[The measurement](#listening-for-a-note) · [The arithmetic of 1637](#how-to-get-1637) · [Two recipes](#two-recipes) · [Controlled signals](#give-it-one-note) · [The lookback decision](#back-to-eight-bars) · [Calculation details](#appendix-a-the-roofing-filter) · [Reproduction](#reproducing-the-studies)
        +[The measurement](#listening-for-a-note) · [The arithmetic of 16.37](#how-to-get-1637) · [Two recipes](#two-recipes) · [Controlled signals](#give-it-one-note) · [The lookback decision](#back-to-eight-bars) · [Calculation details](#appendix-a-the-roofing-filter) · [Reproduction](#reproducing-the-studies)
        @@
         At 12:21, 12:22 and 12:23 the peak was 16 each time. The first two groups spanned 15–17 and the last 15–18. Eight bars was a defensible experiment for the next observation. I didn't need the fourth decimal place to make that distinction. I needed the column the decimal came from.
        +
        +## Appendix A: The roofing filter
        +
        +Use radians throughout. Let $z^{-1}$ delay a sequence by one accepted sample. The high-pass stage should reject a constant, so start with a difference, $1-z^{-1}$. Give it a real pole $b$ by dividing by $1-bz^{-1}$. At $z=-1$ the difference has gain 2 and the denominator becomes $1+b$, so the multiplier $(1+b)/2$ makes the gain there unity. The article chooses
        +
        +$$
        +\theta=2\pi/H,\qquad b=\frac{1-\sin\theta}{\cos\theta},\qquad
        +G_A(z)=\frac{1+b}{2}\frac{1-z^{-1}}{1-bz^{-1}}.
        +$$
        +
        +Multiply through by the denominator to recover the update for the high-pass output $h_t$:
        +
        +$$
        +h_t=\frac{1+b}{2}(x_t-x_{t-1})+b h_{t-1}.
        +$$
        +
        +The book uses two such sections with a different pole. Write
        +
        +$$
        +\theta_B=\frac{2\pi}{\sqrt{2}H},\qquad
        +\alpha=\frac{\cos\theta_B+\sin\theta_B-1}{\cos\theta_B},\qquad b_B=1-\alpha.
        +$$
        +
        +Squaring the section gives a second zero at constant input and a repeated pole:
        +
        +$$
        +G_B(z)=\left[\frac{1+b_B}{2}\frac{1-z^{-1}}{1-b_Bz^{-1}}\right]^2,
        +$$
        +
        +$$
        +h_t=(1-\alpha/2)^2(x_t-2x_{t-1}+x_{t-2})+2b_B h_{t-1}-b_B^2h_{t-2}.
        +$$
        +
        +Near zero frequency each difference contributes a factor approximately proportional to frequency. Doubling a very low frequency therefore roughly doubles the one-pole amplitude response and quadruples the two-pole response. That's why the choice matters if the input itself grows toward long periods.
        +
        +Both versions finish with the two-pole SuperSmoother (Ehlers, 2013, Eq. 3-3). Put $u=\sqrt{2}\pi/L$ and $a=e^{-u}$. Multiplying the factors for conjugate poles $ae^{\pm iu}$ gives $1-2a\cos(u)z^{-1}+a^2z^{-2}$. In recurrence notation set
        +
        +$$
        +c_2=2a\cos u,\qquad c_3=-a^2,\qquad c_1=1-c_2-c_3.
        +$$
        +
        +The numerator averages two consecutive inputs, giving a zero at $z=-1$. The choice of $c_1$ makes the low-pass section's gain at $z=1$ equal to one:
        +
        +$$
        +G_{SS}(z)=\frac{c_1(1+z^{-1})/2}{1-c_2z^{-1}-c_3z^{-2}},\qquad
        +f_t=c_1\frac{h_t+h_{t-1}}{2}+c_2f_{t-1}+c_3f_{t-2}.
        +$$
        +
        +The product $G_A G_{SS}$ or $G_B G_{SS}$ describes the linear front end. It cannot describe the normalization, selection or memory of the complete period estimator. That's why there's no single frequency-response curve or step-settling time for the ACP here.
        +
        +## Appendix B: From a window to a column
        +
        +The studies use the `autoCorrelationPeriodogram` identifier. These are the numerical controls, distinct from the choice of input field and display options.
        +
        +| Setting | Admissible values | Effect |
        +|---|---|---|
        +| `source` | `article` (default) or `book` | Selects the entire recipe, including the order of enhancement |
        +| `minPeriod` ($L$) | Integer at least 3 and below $H$; omitted means 8 or 10 respectively | First row and low-pass cutoff period |
        +| `maxPeriod` ($H$) | Integer at least 5 and above $L$; default 48 | Last row, high-pass cutoff period and largest lag |
        +| `averagingLength` | Integer at least 2, or 0; default 3 | Fixed Pearson length, or the lag itself when zero |
        +| `enhanceResolution` | Boolean, default false | Article cube before the centroid or book display square afterwards |
        +
        +The coefficients must remain finite and stable. Custom bounds generalize the published examples. Calculations use full-precision $\pi$ and $\sqrt{2}$ rather than the rounded constants in the listings.
        +
        +For each lag $\ell=0,\ldots,H$ use $M$ pairs, with $M$ fixed or $M=\ell$ as selected. Define $X_j=f_{t-j}$ and $Y_j=f_{t-\ell-j}$ for $0\leq j<M$. Let $S_x,S_y,S_{xx},S_{yy},S_{xy}$ be the sums of $X_j,Y_j,X_j^2,Y_j^2,X_jY_j$, respectively, newest pair first. Expanding the centered dot product gives $S_{xy}-S_xS_y/M$ for $M>0$. Expanding the squared lengths in the same way and clearing the common factors yields
        +
        +$$
        +V=(M S_{xx}-S_x^2)(M S_{yy}-S_y^2),\qquad
        +\rho_t(\ell)=\frac{M S_{xy}-S_xS_y}{\sqrt V}\quad\text{if }V>0.
        +$$
        +
        +Otherwise **retain the preceding correlation at this lag**, initially zero. This also handles the empty lag-zero window in lag-dependent mode. There is no small positive constant added to the denominator. Only lags 3 through $H$ enter the projection, regardless of $L$.
        +
        +Compute the projection and smoothed fourth power as in [The transform runs sideways](#the-transform-runs-sideways). Normalize using the selected divisor; a zero divisor gives an all-zero column. No minimum is subtracted in the numerical estimator. The remaining operations can be written compactly:
        +
        +| Profile | Weights for the centroid | Include when | Returned spectrum |
        +|---|---|---|---|
        +| Article, plain | $P$ | $P\geq0.25$ | $P$ |
        +| Article, enhanced | $P^3$ | $P^3\geq0.25$ | $P^3$ |
        +| Book, plain | $P$ | $P\geq0.5$ | $P$ |
        +| Book, enhanced | $P$ | $P\geq0.5$ | $P^2$ |
        +
        +The article also checks whether the column peak and the sum of included weights reach 0.25. One qualifying row suffices for both. With no qualifying rows retain the previous estimate, leaving it unavailable if none has ever existed. For the enhanced book **display**, the equivalent eligibility test is thus a displayed score of at least $0.5^2=0.25$, but the weights are still unsquared.
        +
        +The first output contains $H-L+1$ dimensionless scores in increasing period order, spacing one bar. The second is the unrounded estimate in bars. The heatmap colors add no units: neither a decibel scale nor probabilities are implied.
        +
        +## Appendix C: How much history is enough?
        +
        +At lag $H$, the oldest of $M$ partners is $f_{t-H-M+1}$. Counting both endpoints takes $H+M$ accepted samples. When $M=\ell$ the furthest reach is $2H$. Thus the first public column with $H=48$ and $M=3$ appears on sample **51**, index **50**. Setting the averaging length to zero moves it to sample **96**, index **95**. This is a history requirement, not the age of all information in the calculation.
        +
        +The standalone calculation initializes absent prices, filter states, correlations, smoothed scores and the normalization reference to zero. It updates them from the first finite sample, masking the outputs until that history is full. The initial internal period of zero isn't a valid estimate. A centroid computed during warmup can subsequently be held. On an all-zero stream the primed spectrum is zero and the period remains unavailable. A positive constant has an initial jump from the assumed zero prehistory, just as in Figure 4.
        +
        +A missing input (`NaN`) yields an empty column and unavailable period for that observation without advancing any state, including the decay of the book divisor. Reset restores the initial conditions. Later prices never revise an earlier calculated column. Missing observations and market closures are reasons to keep the unit **bars** rather than convert the result uncritically to elapsed minutes.
        +
        +## Reproducing the studies
        +
        +From the repository root, with Go and Node.js available:
        +
        +```sh
        +(cd go && go build ./cmd/istudy)
        +cd notes/indicators/john-ehlers/auto-correlation-periodogram
        +bash assets/run.sh --svg
        +```
        +
        +The SVG step needs Node-resolvable Playwright and its Chromium build. Omit `--svg` to rebuild just the inputs and self-contained HTML studies. The interactive links are local files: download and open in a browser if a repository viewer shows source. [The runner](assets/run.sh) uses the shared generator with the [tone](assets/tone.json), [sweep](../../shared/skills/indicator-essay/recipes/linear-period-sweep.json), [mixture](../../shared/skills/indicator-essay/recipes/three-sinusoids.json) and [noise](assets/noise.json) recipes. Figure 2 is a separate vector drawing from the two saved columns, not a screenshot.
        +
        +The [ANT settings](../../shared/data/ant-settings.json) feed earlier history, emit the final 2,048 observations and select the stated 421 closes inclusively. The trade price is the input; volume is shown for context. For a numerical check, run `../../../../go/istudy assets/s01.json /tmp/acp` from the essay directory. In `/tmp/acp-data.json`, match the heatmap and scalar by timestamp. Row $p$ is `values[p - parameterFirst]`. Use the stored observations rather than the interpolated line or a sampled pixel.
        +
        +For the single-component controls in Figure 6, retain one component at a time in a copy of the mixture recipe, setting `minimalValue` to 98 to keep the mean at 100. For the second mixture replace only the periods. Use the same generator and Figure 6 settings with the new CSV. For the extra comparison in Figure 7, set `enhanceResolution` to `true` in **both** indicator entries of a copy of its settings. The 383 changes count absolute differences above $10^{-12}$, not changes rounded to whole bars.
        +
        +## References
        +
        +Ehlers, J. F. (2013). *Cycle analytics for traders: Advanced technical trading concepts*. Wiley. [https://doi.org/10.1002/9781118728611](https://doi.org/10.1002/9781118728611)
        +
        +Ehlers, J. F. (2016, September). Measuring market cycles. *Technical Analysis of Stocks & Commodities, 34*(9), 11–16.
        +
        +Khintchine, A. (1934). Korrelationstheorie der stationären stochastischen Prozesse. *Mathematische Annalen, 109*(1), 604–615. [https://doi.org/10.1007/BF01449156](https://doi.org/10.1007/BF01449156)
        +
        +McCrary, D. (2016, September). [TradeStation: September 2016](https://www.traders.com/Documentation/FEEDbk_docs/2016/09/TradersTips.html). *Traders' Tips, Technical Analysis of Stocks & Commodities*.
        +
        +Wiener, N. (1930). Generalized harmonic analysis. *Acta Mathematica, 55*, 117–258. [https://doi.org/10.1007/BF02546511](https://doi.org/10.1007/BF02546511)
        +
        +[BibTeX](references.bib)
        *** End Patch
        PATCH
        pandoc -f bibtex -t csljson references.bib -o /tmp/essay-acp/refs.json; pandoc -f gfm+tex_math_dollars --mathml -t html readme.md -o /tmp/essay-acp/render.html; wc -w readme.md; rg -o '<h[12] id="[^"]+' /tmp/essay-acp/render.html; rg -o '<math ' /tmp/essay-acp/render.html | wc -l; git diff --check
    Success. Updated the following files:
    M readme.md
    5209 readme.md
    <h2 id="listening-for-a-note
    <h2 id="a-price-meets-its-former-self
    <h2 id="the-transform-runs-sideways
    <h2 id="how-to-get-1637
    <h2 id="two-recipes
    <h2 id="give-it-one-note
    <h2 id="stretching-the-recording
    <h2 id="three-notes-and-one-answer
    <h2 id="a-line-that-remembers
    <h2 id="an-orchestra-of-nobody
    <h2 id="back-to-eight-bars
    <h2 id="appendix-a-the-roofing-filter
    <h2 id="appendix-b-from-a-window-to-a-column
    <h2 id="appendix-c-how-much-history-is-enough
    <h2 id="reproducing-the-studies
    <h2 id="references
    128
    ✓ • 465ms

## Activity

    $ git status --short; git diff --stat; node - <<'NODE'
        const fs=require('fs'),path=require('path'),assert=require('assert/strict');const katex=require(process.env.HOME+'/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/katex');const dir='notes/indicators/john-ehlers/auto-correlation-periodogram';const md=fs.readFileSync(dir+'/readme.md','utf8'),html=fs.readFileSync('/tmp/essay-acp/render.html','utf8');const equations=[...md.matchAll(/\$\$([\s\S]*?)\$\$|\$([^$\n]+)\$/g)];for(const eq of equations)katex.renderToString(eq[1]||eq[2],{displayMode:!!eq[1],throwOnError:true,strict:'error'});console.log(equations.length,'equations passed');let count=0;for(const [,target] of md.matchAll(/\]\(([^\)]+)\)/g)){if(target.startsWith('http')) continue;if(target.startsWith('#'))assert(html.includes(`id="${target.slice(1)}"`),target);else assert(fs.existsSync(path.resolve(dir,target)),target);count++;}console.log(count,'links resolved');const refs=require('/tmp/essay-acp/refs.json');for(const record of refs)console.log(record.id,record.title,record.author[0].family);const doc=fs.readFileSync(`${dir}/assets/s01.html`,'utf8');const line=doc.split('\n').find(line=>line.startsWith('loadFile({"description"'));const [prices,columns,estimates]=Object.values(JSON.parse(line.slice(9,line.lastIndexOf('}')+1)).series).map(series=>series.data);for(const index of [1484,1591]){const values=columns[index].values;let numerator=0,denominator=0;for(let bin=0;bin<values.length;bin++){if(values[bin]>=.25){denominator+=values[bin];numerator+=(bin+3)*values[bin]}}assert.equal(numerator/denominator,estimates[index].value);console.log(columns[index].time,numerator/denominator)}
        NODE
        ls -la /tmp/essay-acp/*svg.png | wc -l; (cd go && go test ./indicators/johnehlers/autocorrelationperiodogram ./cmd/istudy)
     M notes/indicators/john-ehlers/auto-correlation-periodogram/assets/run.sh
     M notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html
     M notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/centroid.svg
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/linear-period-sweep.csv
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/noise.csv
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/noise.json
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
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/three-sinusoids.csv
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/tone.csv
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/assets/tone.json
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/readme.md
    ?? notes/indicators/john-ehlers/auto-correlation-periodogram/references.bib
     .../auto-correlation-periodogram/assets/run.sh     | 24 +++++++++++++++++-----
     .../auto-correlation-periodogram/assets/s01.html   |  2 +-
     .../auto-correlation-periodogram/assets/s01.json   |  1 +
     3 files changed, 21 insertions(+), 6 deletions(-)
    128 equations passed
    42 links resolved
    Ehlers2013Cycle Cycle analytics for traders: Advanced technical trading concepts Ehlers
    Ehlers2016Measuring Measuring market cycles Ehlers
    Khintchine1934Korrelationstheorie Korrelationstheorie der stationären stochastischen Prozesse Khintchine
    McCrary2016TradeStation TradeStation: September 2016 McCrary
    Wiener1930Generalized Generalized harmonic analysis Wiener
    2026-12-11T10:36:00 16.37076116476348
    2026-12-11T12:23:00 16.374239837799937
    8
    ok      zpano/indicators/johnehlers/autocorrelationperiodogram    0.233s
    ok      zpano/cmd/istudy    (cached)
    ✓ • 3.71s

## Activity

    $ node - <<'NODE'
        const fs=require('fs');const script=fs.readFileSync('/tmp/essay-acp/check.cjs','utf8');const doc=fs.readFileSync('notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s04.html','utf8').split('\n').find(line=>line.startsWith('loadFile({"description"'));const [price,columns,periods]=Object.values(JSON.parse(doc.slice(9,doc.lastIndexOf('}')+1)).series).map(series=>series.data);console.log('leading max',periods[96],periods[97],price[96]);console.log('fraction',(10+21*.405841+22*.428941+23*.313372)/(1+.405841+.428941+.313372));
        NODE
        sed -n '1,14p' /tmp/essay-acp/render.html; ls -la /tmp/essay-acp/refs.json; git diff --numstat; git status --porcelain --untracked-files=all | rg -v 'notes/indicators/john-ehlers/auto-correlation-periodogram' || :; rg -n 'x_t=|DominantCycle|ACI' ../znote/inputs/john-ehlers/tasc/2016-09-measuring-market-cycles/content.md | tail -9; rg -n 'Math|calculator|papers' notes/indicators/shared/skills/indicator-essay/references/quality-review.md | head
    leading max { time: '2025-05-16T00:00:00', value: 8 } { time: '2025-05-19T00:00:00', value: 8 } { time: '2025-05-16T00:00:00', value: 103.53553390593274 }
    fraction 16.370762524474504
    <h1
    id="john-ehlers-autocorrelation-periodogram-a-cycle-that-isnt-there">John
    Ehlers’ Autocorrelation Periodogram: A Cycle That Isn't There</h1>
    <blockquote>
    <p>The average of two notes is under no obligation to be playing.</p>
    </blockquote>
    <p>At 10:36 the dominant cycle was 16.37 bars. At 12:23 it was 16.37
    bars again. I was about to give an oscillator the same eight-bar
    lookback on both occasions. Then I checked how much of a 16-bar cycle
    the instrument had actually found.</p>
    <p>At 12:23 the score for 16 bars was <strong>1</strong>, the highest
    possible. At 10:36 it was <strong>0.000501</strong>.</p>
    <p><img src="assets/s01.svg"
    alt="ANT price and volume above a periodogram. Near 10:36 the white line leaves a ridge above 20 bars for one at 10; near 12:23 it follows a single ridge around 16." /></p>
    -rw-r--r-- 1 dev dev 2635 Dec 29 22:59 /tmp/essay-acp/refs.json
    19    5    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/run.sh
    1    1    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html
    1    0    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.json
    122:  DominantCycle(0),
    208:DominantCycle = 0;
    222:If Sp <> 0 Then DominantCycle = Spx / Sp;
    223:If Sp < .25 Then DominantCycle = DominantCycle[1];
    ✓ • 33ms

## Assistant

The equations, links, and Go tests passed. The five ports agreed on every 20-sample peak, but a few numerical differences exceeded the repository’s 13-decimal target.

## Activity

    $ node - <<'NODE'
        const assert=require('node:assert/strict');const load=name=>Object.values(require(`/tmp/essay-acp/${name}-data.json`).series).map(series=>series.data);const [input,heat,dc]=load('go');for(const name of ['go','ts','py','rs','zig']){const [prices,spectra,cycles]=load(name);let md=0,mh=0;const peaks=[];for(const [index,row] of heat.entries()){assert.equal(row.time,spectra[index].time);assert.equal(prices[index].value,input[index].value);assert.equal(cycles[index].time,dc[index].time);assert.equal(row.values.length,spectra[index].values.length);assert.equal(dc[index].value===null,cycles[index].value===null);if(index>=256)peaks.push(spectra[index].values.indexOf(spectra[index].valueMax)+spectra[index].parameterFirst);md=Math.max(md,Math.abs(dc[index].value-cycles[index].value));row.values.forEach((value,bin)=>mh=Math.max(mh,Math.abs(value-spectra[index].values[bin])))}console.log(name,'max abs dc',md,'max abs cells',mh,'20 count after 256',peaks.filter(peak=>peak===20).length)}
        NODE
        ls -lh notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s0?.html; git diff --check; bash -n notes/indicators/john-ehlers/auto-correlation-periodogram/assets/run.sh
    go max abs dc 0 max abs cells 0 20 count after 256 512
    ts max abs dc 3.836930773104541e-13 max abs cells 1.7474910407599964e-13 20 count after 256 512
    py max abs dc 3.836930773104541e-13 max abs cells 1.7474910407599964e-13 20 count after 256 512
    rs max abs dc 3.836930773104541e-13 max abs cells 1.7474910407599964e-13 20 count after 256 512
    zig max abs dc 3.836930773104541e-13 max abs cells 1.7474910407599964e-13 20 count after 256 512
    -rw-r--r-- 1 dev dev 3.0M Dec 29 22:51 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html
    -rw-r--r-- 1 dev dev 2.8M Dec 29 22:51 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s02.html
    -rw-r--r-- 1 dev dev 1.3M Dec 29 22:51 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s03.html
    -rw-r--r-- 1 dev dev 1.8M Dec 29 22:51 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s04.html
    -rw-r--r-- 1 dev dev 1.4M Dec 29 22:51 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s05.html
    -rw-r--r-- 1 dev dev 4.5M Dec 29 22:51 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s06.html
    -rw-r--r-- 1 dev dev 2.6M Dec 29 22:51 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s07.html
    ✓ • 50ms

## Activity

    $ cd notes/indicators/john-ehlers/auto-correlation-periodogram && apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: readme.md
        @@
        -At 10:36 the dominant cycle was 16.37 bars. At 12:23 it was 16.37 bars again. I was about to give an oscillator the same eight-bar lookback on both occasions. Then I checked how much of a 16-bar cycle the instrument had actually found.
        +At 10:36 the dominant cycle was 16.37 bars. At 12:23 it was 16.37 bars again. If I gave an oscillator half the measured period, rounded to the nearest bar, I'd use eight bars both times. Then I checked how much of a 16-bar cycle the instrument had actually found.
        @@
        -## References
        +**Numerical check.** I generated the figures with the Go calculator and replayed Figure 4 in all five implementations. Input values, output timestamps, missing positions and column lengths agreed. Every implementation picked 20 as the strongest period on all 512 settled observations. Across the whole record the largest absolute differences from Go were $3.84\times10^{-13}$ bars in the estimate and $1.75\times10^{-13}$ in a spectral cell. This check does not establish agreement to 13 decimal places or cover every configuration.
        +
        +## References
        *** End Patch
        PATCH
        pandoc -f gfm+tex_math_dollars --mathml -t html readme.md -o /tmp/essay-acp/render.html; git diff --check; node - <<'NODE'
        const fs=require('node:fs'),katex=require(process.env.HOME+'/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/katex');const equations=[...fs.readFileSync('readme.md','utf8').matchAll(/\$\$([\s\S]*?)\$\$|\$([^$\n]+)\$/g)];for(const eq of equations)katex.renderToString(eq[1]||eq[2],{displayMode:!!eq[1],throwOnError:true,strict:'error'});console.log(equations.length,'equations passed');
        NODE
    Success. Updated the following files:
    M readme.md
    130 equations passed
    ✓ • 410ms

## Activity

    $ NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules node - <<'NODE'
        const {chromium}=require('playwright');const fs=require('node:fs'),path=require('node:path'),{pathToFileURL}=require('node:url');(async()=>{const browser=await chromium.launch();try{const page=await browser.newPage({viewport:{width:1080,height:960}});await page.route(/^https?:/,route=>route.abort());const base=pathToFileURL(path.resolve('notes/indicators/john-ehlers/auto-correlation-periodogram')+'/');await page.goto(new URL('assets/centroid.svg',base).href);await page.locator('svg').screenshot({path:'/tmp/essay-acp/final-centroid.png'});await page.goto('file:///tmp/essay-acp/render.html');await page.setContent(`<base href="${base}"><style>body{margin:2em auto;width:880px;font:18px/1.5 Georgia;color:#20242b}img{width:100%}table{font-size:15px}math[display=block]{margin:18px auto}</style>`+fs.readFileSync('/tmp/essay-acp/render.html','utf8'));await page.evaluate(()=>document.fonts.ready);console.log(await page.evaluate(()=>({images:[...document.images].map(image=>image.naturalWidth),math:document.querySelectorAll('math').length,errors:document.querySelectorAll('merror').length,overflow:[...document.querySelectorAll('math[display=block],table,img')].filter(node=>node.scrollWidth>880).length})));await page.screenshot({path:'/tmp/essay-acp/first.png'});await page.locator('#how-to-get-1637').evaluate(node=>node.scrollIntoView());await page.screenshot({path:'/tmp/essay-acp/math.png'});}finally{await browser.close()}})();
        NODE
    {
      images: [
        1416, 1080, 1416,
        1416, 1416, 1416,
        1416, 1416
      ],
      math: 130,
      errors: 0,
      overflow: 0
    }
    ✓ • 1.35s

## Activity

    Viewed image /tmp/essay-acp/first.png

## Activity

    Viewed image /tmp/essay-acp/math.png

## Assistant

Completed **John Ehlers’ Autocorrelation Periodogram: A Cycle That Isn't There**.

The essay is in `notes/indicators/john-ehlers/auto-correlation-periodogram/readme.md`.

It includes seven reproducible interactive studies, eight SVG figures, three mathematical appendices, and an APA bibliography with BibTeX.

**The most interesting experimental findings:**
- Identical 16.37-bar estimates concealed radically different spectra.
- Three equal-amplitude sinusoids produced only one qualifying period across all 512 settled observations.
- Pure pseudorandom noise sustained the same spectral peak for 108 consecutive samples.
- The book variant retained a stale dominant-cycle estimate for 84 consecutive market observations.

**Validation:** All charts were generated and visually reviewed, all 130 mathematical expressions rendered successfully, and the targeted Go tests passed. The five-language replay revealed numerical differences up to `3.84e-13`, documented in the essay.

Original publication access remained limited, so the historical discrepancies are explicitly qualified. No indicator implementation was changed, and nothing was committed.
