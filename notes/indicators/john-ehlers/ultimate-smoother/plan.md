# Codex conversation

## User

Read `notes/indicators/shared/skills/indicator-description/SKILL.md` and plan entriy on the following Ehlers' indicator:
Ultimate Smoother using `readme/indicators/john-ehlers/ultimate-smoother/description.md`, write output to `notes/indicators/john-ehlers/ultimate-smoother/`.

## Assistant

I’ll read the skill and source, then check neighboring entries for conventions.

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/SKILL.md; ls -la notes/indicators/john-ehlers/ultimate-smoother/; wc -l readme/indicators/john-ehlers/ultimate-smoother/description.md; rg --files notes/indicators | rg -i 'plan|ultimate-smoother' | head -100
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
    ls: cannot access 'notes/indicators/john-ehlers/ultimate-smoother/': No such file or directory
    401 readme/indicators/john-ehlers/ultimate-smoother/description.md
    notes/indicators/shared/skills/indicator-essay/examples/moving-average-plan.md
    notes/indicators/shared/skills/indicator-essay/examples/oscillator-plan.md
    notes/indicators/shared/skills/indicator-essay/examples/periodogram-plan.md
    notes/indicators/shared/skills/indicator-essay/references/illustration-planning.md
    notes/indicators/john-ehlers/descr-plan-super-smoother.md
    notes/indicators/john-ehlers/essay-plan-auto-correlation-periodogram.md
    notes/indicators/shared/skills/indicator-essay/templates/essay-plan.md
    notes/indicators/shared/skills/indicator-description/examples/moving-average-plan.md
    notes/indicators/shared/skills/indicator-description/examples/oscillator-plan.md
    notes/indicators/shared/skills/indicator-description/examples/periodogram-plan.md
    notes/indicators/shared/skills/indicator-description/references/illustration-planning.md
    notes/indicators/shared/skills/indicator-description/templates/description-plan.md
    ✓ • 0ms

## Activity

    $ rg --files --hidden notes readme -g AGENTS.md; git status --short; cd notes/indicators/shared/skills/indicator-description && cat templates/description-plan.md references/{research,bibliography,description-structure,writing-style,mathematics,illustration-planning}.md examples/moving-average-plan.md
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

    $ cat readme/indicators/john-ehlers/ultimate-smoother/description.md
    # Ultimate Smoother: research prototype master reference
    
    This folder provides a streaming, standard-library-only reference for John F. Ehlers' **The Ultimate Smoother**, published in April 2024. One observed scalar input produces one filtered scalar output. The filter is a second-order infinite impulse response (IIR) lowpass, constructed by subtracting a two-pole highpass response from the unchanged input. It accepts closing prices or other scalar indicators, with no future-data access or rolling input array.
    
    The algorithm follows the article's **April 2024 UltimateSmoother recurrence and startup branch**. Following the user's established preference, its coefficients use full-precision `math.pi` and `math.sqrt(2.0)` in place of the source's printed 3.14159 and 1.414. The original mathematical listings and the precise master coefficient policy are both recorded below. Expected values generated here represent this full-precision variant and therefore differ slightly from literal-constant platform implementations.
    
    ## 1. Sources and scope
    
    The supplied sources are:
    
    - [TASC article](../../tasc/2024-04-the-ultimate-smoother/content.md), *The Ultimate Smoother — Digital Signal Processing: Smoothing Data With Less Lag*, John F. Ehlers, volume 42, issue 4, April 2024, pages 8–15.
    - [Mesa paper](../../tasc/2024-04-the-ultimate-smoother/mesa/content.md), *The Ultimate Smoother*, containing the same theory, transfer functions, and six code listings.
    - [April 2024 Traders' Tips](../../tasc/2024-04-the-ultimate-smoother/tips/tips.md), with TradeStation, TradingView, NinjaTrader, RealTest, Zorro, and other platform examples.
    - [TradeStation function](../../tasc/2024-04-the-ultimate-smoother/tips/tradestation-ultimate-smoother-function.els) and [indicator](../../tasc/2024-04-the-ultimate-smoother/tips/tradestation-ultimate-smoother-indicator.els), [TradingView code](../../tasc/2024-04-the-ultimate-smoother/tips/tradingview-ultimate-smoother.pine), [NinjaTrader code](../../tasc/2024-04-the-ultimate-smoother/tips/ninja-trader/UltimateSmoother.cs), [RealTest code](../../tasc/2024-04-the-ultimate-smoother/tips/realtest-ultimate-smoother.txt), [Zorro function](../../tasc/2024-04-the-ultimate-smoother/tips/zorro-ultimate-smoother.c), and [Zorro comparison](../../tasc/2024-04-the-ultimate-smoother/tips/zorro-ultimate-smoother-comparison.c).
    - [Excel workbook](../../tasc/2024-04-the-ultimate-smoother/tips/EhlersUltimateSmoother.xlsm) by Ron McAllister, accompanying the comparisons discussed in Traders' Tips. The workbook's macros are not executed or used as the numeric authority.
    
    There is no book chapter in the supplied folder. The article cites Ehlers' 2004 book and January 2014 article; both are included in the bibliography. All mathematical material supplied for the UltimateSmoother and its related filter comparisons is transcribed below so conversion agents need no original article access. Transfer-function consequences and physical explanations beyond those listings are identified as derivations.
    
    The master implements **UltimateSmoother only**. The EMA, SuperSmoother, highpass, and bandpass equations are included as theoretical context and to explain its derivation; their outputs are not additional fixture arrays or extra configuration parameters.
    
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
    
    The first observed price is immediately a valid output, so **`warmup_bars` is 0** and expected arrays have no leading NaNs. The three pass-through values are initialization outputs, not missing outputs. A period of 252 does not require 252 inputs before returning a value.
    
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
    
    ## 6. Configuration, output contract, and calculation flow
    
    | Parameter | Shortcut | Default | Accepted values | Meaning |
    |---|---|---:|---|---|
    | `period` | `P` | 20.0 | Finite real number at least 1.0 | Critical-period coefficient setting, in bars. Fractional values are supported. |
    
    The article's example and most platform defaults use 20. The supplied NinjaTrader UI permits values from 1 upward; this master adopts that minimum. Period 1 is an algebraic boundary case below the two-bar Nyquist wavelength, not a suggested market-analysis setting. Practical critical periods of several bars or more provide more interpretable lowpass behavior. The selected fixtures include period 10.5 to catch accidental integer truncation.
    
    `update(price)` returns one float. `is_primed` is false before the first successful call and true afterward. `warmup_bars` is 0. `reset()` clears both input histories, both output histories, and the startup count. A zero or negative input is valid; a NaN or infinity raises `ValueError` before any state is changed. A nonfinite calculated output is likewise rejected before state is committed.
    
    ```mermaid
    flowchart TD
        A[Receive one scalar input] --> B{Input is finite?}
        B -- No --> E[Raise error; preserve all histories]
        B -- Yes --> C{Fewer than three previous successful inputs?}
        C -- Yes --> D[Output equals current input]
        C -- No --> F[Compute article recurrence with two previous inputs and two previous outputs]
        D --> G{Output is finite?}
        F --> G
        G -- No --> E
        G -- Yes --> H[Shift old histories and store current input and output]
        H --> I[Increment successful sample count]
        I --> J[Return one filtered float]
    ```
    
    Only four historical scalars, a count, the period, and three coefficients are stored. Calculation and persistent memory are $O(1)$ per update. Array storage in the fixture generator is separate tooling, not part of the streaming filter.
    
    Use IEEE-754 binary64 for arithmetic (`f64`, `float64`, or JavaScript `number`). Preserve the source's multiplication, addition, and subtraction order, especially the third term's explicit minus sign and the negative $c_3$. Avoid forced fused multiply-add or reassociation when trying to reproduce the same last bits. The September 2025 Continuation Index uses different coefficient names for the equivalent smoother; the mathematical filter is the same, while arithmetic rearrangement can change last-bit results.
    
    Serialize generated fixture floats at **15 significant digits** using `.15g`, only after computing the stream in full binary64 precision. A suitable fixture tolerance is `rel_tol=5e-13, abs_tol=5e-13` for these price-scale data. Do not round outputs before storing their recursive state. If a later port adds a missing-value policy, it must be tested separately rather than altering these defined startup outputs.
    
    ## 7. Differences among supplied platform implementations
    
    | Source | Coefficients and startup | Relationship to this reference |
    |---|---|---|
    | TASC / Mesa / TradeStation | Printed 1.414 and 3.14159; degree cosine; pass-through while one-based CurrentBar < 4. | Algorithmic and startup authority; master substitutes full-precision constants. |
    | RealTest | Printed constants; `BarNum >= 4` recursion; otherwise price. | Same intended one-based startup and recurrence, apart from precision policy. |
    | TradingView | Full pi but still 1.414; zero-based `bar_index >= 4`. | Four initial pass-through samples rather than three, plus approximate square root. |
    | NinjaTrader | Full pi but still 1.414; zero-based `CurrentBar >= 4`. | Same four-sample startup difference. Its comment records use of radians at the author's direction. |
    | Zorro | Full PI but still 1.414; `series(*Data,4)` seeds output history from current price and recurrence executes immediately. | Platform-specific price history and initial series seeding determine the early values. |
    | Excel / other platforms | Described charts and integration examples, with their own history and runtime conventions. | Contextual comparisons; not an independently executed numeric authority here. |
    
    Wealth-Lab's example crosses a period-20 UltimateSmoother against a period-20 EMA for entries and exits. Excel exposes the EMA alpha numerator as a control and compares highpass and bandpass outputs. Zorro's comparison uses period 30 and plots UltimateSmoother, SuperSmoother, and an EMA with $\alpha=3/30$. These examples illustrate use; they are not a second output or a strategy implemented in this master.
    
    ## 8. Confirmed reference parameter cases
    
    The user confirmed all **12 periods** before expected-output generation. They are fewer than the limit of 64. A single scalar parameter makes a targeted list sufficient.
    
    | Python expected array | `period` | What it tests |
    |---|---:|---|
    | `EXPECTED_P1` | 1 | Minimum supported period: valid coefficients and defined startup at one bar. |
    | `EXPECTED_P2` | 2 | Nyquist-period boundary: shortest two-bar critical period. |
    | `EXPECTED_P3` | 3 | Very short period: fast damping and strong direct-input contribution. |
    | `EXPECTED_P5` | 5 | Short-period smoothing: rapid response to price changes. |
    | `EXPECTED_P8` | 8 | Intermediate short period: transition between rapid and moderate damping. |
    | `EXPECTED_P10_5` | 10.5 | Fractional period: preserve real-valued coefficient calculation without truncation. |
    | `EXPECTED_P15` | 15 | Fifteen-bar period used as the fast band edge in the article's comparison. |
    | `EXPECTED_P20` | 20 | Article and Traders' Tips default: twenty-bar critical period. |
    | `EXPECTED_P30` | 30 | Thirty-bar period used in the Zorro smoother comparison. |
    | `EXPECTED_P40` | 40 | Longer smoothing horizon: slower pole damping and reversal response. |
    | `EXPECTED_P60` | 60 | Quarter-length horizon: sustained filter memory over daily bars. |
    | `EXPECTED_P252` | 252 | Full-record-length period: long memory while startup outputs remain immediately valid. |
    
    Each case starts a fresh filter and consumes all 252 `INPUT_CLOSE` values. Every expected array contains 252 finite outputs. The first three values match the first three input closes exactly; there is no unprimed NaN prefix. The generator supports each language's NaN spelling, but no missing values should be inserted in these valid-startup fixtures.
    
    Before every array, copy the table's exact "What it tests" text as one comment line, followed by `period=<value>` on the next comment line. Parameter naming uses `P`, with underscores replacing decimal points. For the fractional case:
    
    | Language | Expected declaration |
    |---|---|
    | Python | `EXPECTED_P10_5 = [...]` |
    | Go | `var expectedP10_5 = []float64{...}` |
    | TypeScript | `export const expectedP10_5: number[] = [...];` |
    | Rust | `pub fn expected_p10_5() -> Vec<f64>` |
    | Zig | `pub fn expectedP10_5() [252]f64` |
    
    The Go package is `ultimatesmoother`, omitting separators from the folder name. It imports `math`; a blank reference to `math.NaN` keeps that requested import valid because these arrays contain no NaNs. Rust keeps the copied inputs in their existing `#[cfg(test)] pub mod testdata` and appends expected functions at file scope. Zig retains `const math = @import("std").math;` and `const nan = math.nan(f64);` at the top.
    
    Valid language NaN spellings are Python `math.nan`, Go `math.NaN()`, TypeScript `NaN`, Rust `f64::NAN`, and Zig `nan`. Existing input declaration names and all copied OHLC arrays are preserved. TypeScript uses a valid exported `number[]` constant, and Zig functions explicitly return `[252]f64` arrays.
    
    ## 9. Reproduction and verification
    
    From this folder:
    
    ```bash
    python3 ultimate-smoother.py
    python3 -m unittest discover -p 'test_ultimate_smoother.py' -v
    ```
    
    The script embeds all 252 closes copied from the shared `test_testdata.py`. It demonstrates streaming on the default and prints the confirmed cases. The first five default outputs are
    
    ```text
    91.5, 94.815, 94.375, 94.165977832698, 93.9584337081153
    ```
    
    The tests compare the streaming filter with independent batch evaluation of expressions extracted from the supplied April 2024 EasyLanguage article, with the explicitly documented full-precision coefficient substitutions. They also verify exact startup, causality, reset, constant and ramp preservation, highpass complement, Nyquist rejection, overshoot, fractional periods, invalid-input state preservation, copied input integrity, and every expected value and pair of comments across the five languages. Missing expected arrays are a test failure.
    
    Regenerate all five languages with
    
    ```bash
    python3 ultimate-smoother.py --generate-reference-data
    ```
    
    The generator verifies the embedded input against the copied Python fixture, computes each stream, appends Python expected arrays at 15 significant digits, and reads those arrays back to verify names, counts, finite outputs, and precision. It then appends language-specific representations of those written Python values to Go, TypeScript, Rust, and Zig. Marked generated sections are replaced on regeneration, preventing duplicated arrays and preserving all copied input data.
    
    Verification completed on 2026-10-16: all 15 Python tests passed, and native Go, Rust, and Zig fixture validators and a TypeScript runtime validator passed. Every language contains all 12 expected arrays of 252 values. Regenerating the fixtures produced byte-for-byte identical files in all five languages.
    
    ## 10. References and BibTeX
    
    1. Ehlers, John F. (2024). "The Ultimate Smoother — Smoothing Data With Less Lag." *Technical Analysis of Stocks & Commodities*, 42(4), pp. 8–15, April. [Article PDF](https://technical.traders.com/archive/article.asp?file=\V42\C04\778EHLE.pdf).
    2. Ehlers, John F. (2024). "The Ultimate Smoother." [Mesa Software paper](https://www.mesasoftware.com/papers/UltimateSmoother.pdf). The year follows the supplied transcription's bibliography.
    3. Technical Analysis, Inc. (2024). ["Traders' Tips — April 2024: The Ultimate Smoother"](https://www.traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html). Contributors include John Robinson (TradeStation), Gene Geren / Eugene (Wealth-Lab), NinjaTrader, PineCoders (TradingView), Ward Systems Group (NeuroShell), Marsten Parker (RealTest), Optuma, Petra Volkova (Zorro), and Ron McAllister (Excel).
    4. Ehlers, John F. (2014). "Predictive And Successful Indicators." *Technical Analysis of Stocks & Commodities*, 32, January. Cited by the article and Mesa paper for earlier smoothing work.
    5. Ehlers, John F. (2004). *Cybernetic Analysis for Stocks and Futures*. John Wiley & Sons. Cited by both supplied source documents.
    6. McAllister, Ron (2024). *EhlersUltimateSmoother.xlsm*. Workbook accompanying the Excel Traders' Tip. [Workbook](https://www.traders.com/Documentation/FEEDbk_docs/2024/04/images/code/EhlersUltimateSmoother.xlsm).
    
    ```bibtex
    @article{ehlers2024ultimateSmoother,
      author = {Ehlers, John F.}, title = {The Ultimate Smoother: Smoothing Data With Less Lag},
      journal = {Technical Analysis of Stocks \& Commodities},
      year = {2024}, volume = {42}, number = {4}, pages = {8--15}, month = apr,
      url = {https://technical.traders.com/archive/article.asp?file=\V42\C04\778EHLE.pdf}
    }
    
    @misc{ehlersMesaUltimateSmoother,
      author = {Ehlers, John F.}, title = {The Ultimate Smoother},
      year = {2024}, howpublished = {Mesa Software},
      url = {https://www.mesasoftware.com/papers/UltimateSmoother.pdf},
      note = {Year follows the supplied transcription's bibliography}
    }
    
    @misc{traderstips2024apr,
      author = {{Technical Analysis, Inc.}}, title = {Traders' Tips --- April 2024: The Ultimate Smoother},
      year = {2024}, month = apr,
      howpublished = {Technical Analysis of Stocks \& Commodities},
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
    
    @misc{mcallister2024ultimateSmootherExcel,
      author = {McAllister, Ron}, title = {EhlersUltimateSmoother.xlsm},
      year = {2024}, month = apr,
      howpublished = {Workbook accompanying Traders' Tips},
      url = {https://www.traders.com/Documentation/FEEDbk_docs/2024/04/images/code/EhlersUltimateSmoother.xlsm}
    }
    ```
    ✓ • 0ms

## Activity

    $ sed -n '38,181p' readme/indicators/john-ehlers/ultimate-smoother/description.md; ls -la readme/indicators/john-ehlers/ultimate-smoother; ls notes/indicators/john-ehlers/; rg --files | rg '(ultimate[-_]?smoother|2024-04-the-ultimate)' | head -75
    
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
    
    The first observed price is immediately a valid output, so **`warmup_bars` is 0** and expected arrays have no leading NaNs. The three pass-through values are initialization outputs, not missing outputs. A period of 252 does not require 252 inputs before returning a value.
    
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
    
    total 40
    drwxr-xr-x   2 dev dev  4096 Dec 23 15:40 .
    drwxr-xr-x 100 dev dev  4096 Dec 23 19:33 ..
    -rw-r--r--   1 dev dev 29530 Oct 16 11:16 description.md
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
    readme/indicators/john-ehlers/ultimate-smoother/description.md
    go/indicators/johnehlers/ultimatesmoother/output.go
    go/indicators/johnehlers/ultimatesmoother/ultimatesmoother_test.go
    go/indicators/johnehlers/ultimatesmoother/testdata_test.go
    go/indicators/johnehlers/ultimatesmoother/output_test.go
    go/indicators/johnehlers/ultimatesmoother/params.go
    go/indicators/johnehlers/ultimatesmoother/ultimatesmoother.go
    zig/src/indicators/john_ehlers/ultimate_smoother/ultimate_smoother.zig
    zig/src/indicators/john_ehlers/ultimate_smoother/testdata.zig
    ts/indicators/john-ehlers/ultimate-smoother/ultimate-smoother.ts
    ts/indicators/john-ehlers/ultimate-smoother/params.ts
    ts/indicators/john-ehlers/ultimate-smoother/output.ts
    ts/indicators/john-ehlers/ultimate-smoother/ultimate-smoother.spec.ts
    ts/indicators/john-ehlers/ultimate-smoother/testdata.ts
    rs/src/indicators/john_ehlers/ultimate_smoother/testdata.rs
    rs/src/indicators/john_ehlers/ultimate_smoother/ultimate_smoother.rs
    rs/src/indicators/john_ehlers/ultimate_smoother/mod.rs
    py/indicators/john_ehlers/ultimate_smoother/ultimate_smoother.py
    py/indicators/john_ehlers/ultimate_smoother/test_testdata.py
    py/indicators/john_ehlers/ultimate_smoother/test_ultimate_smoother.py
    py/indicators/john_ehlers/ultimate_smoother/output.py
    py/indicators/john_ehlers/ultimate_smoother/__init__.py
    py/indicators/john_ehlers/ultimate_smoother/params.py
    ✓ • 2ms

## Activity

    $ sed -n '101,107p;182,319p' readme/indicators/john-ehlers/ultimate-smoother/description.md; cat notes/indicators/shared/skills/indicator-description/references/research.md | tail -16; ls -d ../znote*/inputs/*/*/*ultimate*smoother* ../znote*/inputs/*/tasc/2024-04* readme/indicators/tasc/2024-04*
    
    $$\boxed{\begin{aligned}
    y_t={}&(1-c_1)x_t+(2c_1-c_2)x_{t-1}-(c_1+c_3)x_{t-2}\\
    &+c_2y_{t-1}+c_3y_{t-2}.
    \end{aligned}}$$
    
    $x_t$ is the current raw price and $y_t$ is the current filtered output. The middle terms read previous **raw inputs**, while the last two read previous **outputs**. The sign of $c_3$ is negative. The last term remains written as $+c_3y_{t-2}$ to match the article's April 2024 notation.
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
    
    ## 6. Configuration, output contract, and calculation flow
    
    | Parameter | Shortcut | Default | Accepted values | Meaning |
    |---|---|---:|---|---|
    | `period` | `P` | 20.0 | Finite real number at least 1.0 | Critical-period coefficient setting, in bars. Fractional values are supported. |
    
    The article's example and most platform defaults use 20. The supplied NinjaTrader UI permits values from 1 upward; this master adopts that minimum. Period 1 is an algebraic boundary case below the two-bar Nyquist wavelength, not a suggested market-analysis setting. Practical critical periods of several bars or more provide more interpretable lowpass behavior. The selected fixtures include period 10.5 to catch accidental integer truncation.
    
    `update(price)` returns one float. `is_primed` is false before the first successful call and true afterward. `warmup_bars` is 0. `reset()` clears both input histories, both output histories, and the startup count. A zero or negative input is valid; a NaN or infinity raises `ValueError` before any state is changed. A nonfinite calculated output is likewise rejected before state is committed.
    
    ```mermaid
    flowchart TD
        A[Receive one scalar input] --> B{Input is finite?}
        B -- No --> E[Raise error; preserve all histories]
        B -- Yes --> C{Fewer than three previous successful inputs?}
        C -- Yes --> D[Output equals current input]
        C -- No --> F[Compute article recurrence with two previous inputs and two previous outputs]
        D --> G{Output is finite?}
        F --> G
        G -- No --> E
        G -- Yes --> H[Shift old histories and store current input and output]
        H --> I[Increment successful sample count]
        I --> J[Return one filtered float]
    ```
    
    Only four historical scalars, a count, the period, and three coefficients are stored. Calculation and persistent memory are $O(1)$ per update. Array storage in the fixture generator is separate tooling, not part of the streaming filter.
    
    Use IEEE-754 binary64 for arithmetic (`f64`, `float64`, or JavaScript `number`). Preserve the source's multiplication, addition, and subtraction order, especially the third term's explicit minus sign and the negative $c_3$. Avoid forced fused multiply-add or reassociation when trying to reproduce the same last bits. The September 2025 Continuation Index uses different coefficient names for the equivalent smoother; the mathematical filter is the same, while arithmetic rearrangement can change last-bit results.
    
    Serialize generated fixture floats at **15 significant digits** using `.15g`, only after computing the stream in full binary64 precision. A suitable fixture tolerance is `rel_tol=5e-13, abs_tol=5e-13` for these price-scale data. Do not round outputs before storing their recursive state. If a later port adds a missing-value policy, it must be tested separately rather than altering these defined startup outputs.
    
    ## 7. Differences among supplied platform implementations
    
    | Source | Coefficients and startup | Relationship to this reference |
    |---|---|---|
    | TASC / Mesa / TradeStation | Printed 1.414 and 3.14159; degree cosine; pass-through while one-based CurrentBar < 4. | Algorithmic and startup authority; master substitutes full-precision constants. |
    | RealTest | Printed constants; `BarNum >= 4` recursion; otherwise price. | Same intended one-based startup and recurrence, apart from precision policy. |
    | TradingView | Full pi but still 1.414; zero-based `bar_index >= 4`. | Four initial pass-through samples rather than three, plus approximate square root. |
    | NinjaTrader | Full pi but still 1.414; zero-based `CurrentBar >= 4`. | Same four-sample startup difference. Its comment records use of radians at the author's direction. |
    | Zorro | Full PI but still 1.414; `series(*Data,4)` seeds output history from current price and recurrence executes immediately. | Platform-specific price history and initial series seeding determine the early values. |
    | Excel / other platforms | Described charts and integration examples, with their own history and runtime conventions. | Contextual comparisons; not an independently executed numeric authority here. |
    
    Wealth-Lab's example crosses a period-20 UltimateSmoother against a period-20 EMA for entries and exits. Excel exposes the EMA alpha numerator as a control and compares highpass and bandpass outputs. Zorro's comparison uses period 30 and plots UltimateSmoother, SuperSmoother, and an EMA with $\alpha=3/30$. These examples illustrate use; they are not a second output or a strategy implemented in this master.
    
    ## 8. Confirmed reference parameter cases
    
    The user confirmed all **12 periods** before expected-output generation. They are fewer than the limit of 64. A single scalar parameter makes a targeted list sufficient.
    
    | Python expected array | `period` | What it tests |
    |---|---:|---|
    | `EXPECTED_P1` | 1 | Minimum supported period: valid coefficients and defined startup at one bar. |
    | `EXPECTED_P2` | 2 | Nyquist-period boundary: shortest two-bar critical period. |
    | `EXPECTED_P3` | 3 | Very short period: fast damping and strong direct-input contribution. |
    | `EXPECTED_P5` | 5 | Short-period smoothing: rapid response to price changes. |
    | `EXPECTED_P8` | 8 | Intermediate short period: transition between rapid and moderate damping. |
    | `EXPECTED_P10_5` | 10.5 | Fractional period: preserve real-valued coefficient calculation without truncation. |
    | `EXPECTED_P15` | 15 | Fifteen-bar period used as the fast band edge in the article's comparison. |
    | `EXPECTED_P20` | 20 | Article and Traders' Tips default: twenty-bar critical period. |
    | `EXPECTED_P30` | 30 | Thirty-bar period used in the Zorro smoother comparison. |
    | `EXPECTED_P40` | 40 | Longer smoothing horizon: slower pole damping and reversal response. |
    | `EXPECTED_P60` | 60 | Quarter-length horizon: sustained filter memory over daily bars. |
    | `EXPECTED_P252` | 252 | Full-record-length period: long memory while startup outputs remain immediately valid. |
    
    Each case starts a fresh filter and consumes all 252 `INPUT_CLOSE` values. Every expected array contains 252 finite outputs. The first three values match the first three input closes exactly; there is no unprimed NaN prefix. The generator supports each language's NaN spelling, but no missing values should be inserted in these valid-startup fixtures.
    
    Before every array, copy the table's exact "What it tests" text as one comment line, followed by `period=<value>` on the next comment line. Parameter naming uses `P`, with underscores replacing decimal points. For the fractional case:
    
    | Language | Expected declaration |
    |---|---|
    | Python | `EXPECTED_P10_5 = [...]` |
    | Go | `var expectedP10_5 = []float64{...}` |
    | TypeScript | `export const expectedP10_5: number[] = [...];` |
    | Rust | `pub fn expected_p10_5() -> Vec<f64>` |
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
    ../znote/inputs/john-ehlers/prepared-for-conversion/ultimate-smoother
    ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother
    ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother
    ls: cannot access 'readme/indicators/tasc/2024-04*': No such file or directory
    ✗ (2) • 0ms

## Activity

    $ sed -n '109,120p;254,292p;320,325p' readme/indicators/john-ehlers/ultimate-smoother/description.md; cd notes/indicators/shared/skills/indicator-description && cat references/bibliography.md references/description-structure.md
    The numerator is not an EMA coefficient. Replacing the formula with $\alpha x_t+(1-\alpha)y_{t-1}$, or substituting an EMA span rule, gives a different filter.
    
    ### 3.4 Source startup and the exact standalone sequence
    
    The source specifies `If CurrentBar < 4 Then US = Price` and applies the recurrence on `CurrentBar >= 4`. For a standalone stream with zero-based index $t$ and `CurrentBar=t+1`, this means
    
    $$\boxed{y_t=x_t\quad\text{for }t=0,1,2,}$$
    
    followed by the recurrence for $t\geq3$. Each pass-through sample also populates both raw-input and output histories. No synthetic prior price is used once recursion begins.
    
    The first observed price is immediately a valid output, so **`warmup_bars` is 0** and expected arrays have no leading NaNs. The three pass-through values are initialization outputs, not missing outputs. A period of 252 does not require 252 inputs before returning a value.
    
    
    `update(price)` returns one float. `is_primed` is false before the first successful call and true afterward. `warmup_bars` is 0. `reset()` clears both input histories, both output histories, and the startup count. A zero or negative input is valid; a NaN or infinity raises `ValueError` before any state is changed. A nonfinite calculated output is likewise rejected before state is committed.
    
    ```mermaid
    flowchart TD
        A[Receive one scalar input] --> B{Input is finite?}
        B -- No --> E[Raise error; preserve all histories]
        B -- Yes --> C{Fewer than three previous successful inputs?}
        C -- Yes --> D[Output equals current input]
        C -- No --> F[Compute article recurrence with two previous inputs and two previous outputs]
        D --> G{Output is finite?}
        F --> G
        G -- No --> E
        G -- Yes --> H[Shift old histories and store current input and output]
        H --> I[Increment successful sample count]
        I --> J[Return one filtered float]
    ```
    
    Only four historical scalars, a count, the period, and three coefficients are stored. Calculation and persistent memory are $O(1)$ per update. Array storage in the fixture generator is separate tooling, not part of the streaming filter.
    
    Use IEEE-754 binary64 for arithmetic (`f64`, `float64`, or JavaScript `number`). Preserve the source's multiplication, addition, and subtraction order, especially the third term's explicit minus sign and the negative $c_3$. Avoid forced fused multiply-add or reassociation when trying to reproduce the same last bits. The September 2025 Continuation Index uses different coefficient names for the equivalent smoother; the mathematical filter is the same, while arithmetic rearrangement can change last-bit results.
    
    Serialize generated fixture floats at **15 significant digits** using `.15g`, only after computing the stream in full binary64 precision. A suitable fixture tolerance is `rel_tol=5e-13, abs_tol=5e-13` for these price-scale data. Do not round outputs before storing their recursive state. If a later port adds a missing-value policy, it must be tested separately rather than altering these defined startup outputs.
    
    ## 7. Differences among supplied platform implementations
    
    | Source | Coefficients and startup | Relationship to this reference |
    |---|---|---|
    | TASC / Mesa / TradeStation | Printed 1.414 and 3.14159; degree cosine; pass-through while one-based CurrentBar < 4. | Algorithmic and startup authority; master substitutes full-precision constants. |
    | RealTest | Printed constants; `BarNum >= 4` recursion; otherwise price. | Same intended one-based startup and recurrence, apart from precision policy. |
    | TradingView | Full pi but still 1.414; zero-based `bar_index >= 4`. | Four initial pass-through samples rather than three, plus approximate square root. |
    | NinjaTrader | Full pi but still 1.414; zero-based `CurrentBar >= 4`. | Same four-sample startup difference. Its comment records use of radians at the author's direction. |
    | Zorro | Full PI but still 1.414; `series(*Data,4)` seeds output history from current price and recurrence executes immediately. | Platform-specific price history and initial series seeding determine the early values. |
    | Excel / other platforms | Described charts and integration examples, with their own history and runtime conventions. | Contextual comparisons; not an independently executed numeric authority here. |
    
    Wealth-Lab's example crosses a period-20 UltimateSmoother against a period-20 EMA for entries and exits. Excel exposes the EMA alpha numerator as a control and compares highpass and bandpass outputs. Zorro's comparison uses period 30 and plots UltimateSmoother, SuperSmoother, and an EMA with $\alpha=3/30$. These examples illustrate use; they are not a second output or a strategy implemented in this master.
    
    ## 8. Confirmed reference parameter cases
    
    | Zig | `pub fn expectedP10_5() [252]f64` |
    
    The Go package is `ultimatesmoother`, omitting separators from the folder name. It imports `math`; a blank reference to `math.NaN` keeps that requested import valid because these arrays contain no NaNs. Rust keeps the copied inputs in their existing `#[cfg(test)] pub mod testdata` and appends expected functions at file scope. Zig retains `const math = @import("std").math;` and `const nan = math.nan(f64);` at the top.
    
    Valid language NaN spellings are Python `math.nan`, Go `math.NaN()`, TypeScript `NaN`, Rust `f64::NAN`, and Zig `nan`. Existing input declaration names and all copied OHLC arrays are preserved. TypeScript uses a valid exported `number[]` constant, and Zig functions explicitly return `[252]f64` arrays.
    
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

    $ cat notes/indicators/shared/skills/indicator-description/references/bibliography.md; cat notes/indicators/shared/skills/indicator-description/references/illustration-planning.md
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

    $ cd notes/indicators/shared/skills/indicator-description && tail -27 references/bibliography.md && cat references/writing-style.md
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

    $ cat notes/indicators/shared/skills/indicator-description/references/mathematics.md; cat ts/indicators/john-ehlers/ultimate-smoother/{params,ultimate-smoother}.ts; cat go/indicators/johnehlers/ultimatesmoother/{params,ultimatesmoother}.go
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
    import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
    import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
    import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
    import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';
    
    /** Parameters for Ehlers' Ultimate Smoother indicator (TASC April 2024). */
    export interface UltimateSmootherParams {
        /** Critical period in bars (>= 1). Fractional values are supported. Default: 20. */
        period?: number;
    
        /** Bar component used by updateBar(); undefined defaults to Close. */
        barComponent?: BarComponent;
    
        /** Quote component used by updateQuote(); undefined defaults to Mid. */
        quoteComponent?: QuoteComponent;
    
        /** Trade component used by updateTrade(); undefined defaults to Price. */
        tradeComponent?: TradeComponent;
    }
    
    export type Params = UltimateSmootherParams;
    
    /** Returns Ehlers' April 2024 default parameters. */
    export function defaultParams(): UltimateSmootherParams {
        return {
            period: 20,
        };
    }
    
    /** Formats a numeric parameter cleanly without '-0'. */
    export function formatNumber(value: number): string {
        const normalized = Object.is(value, -0) ? 0 : value;
        return String(normalized);
    }
    
    /** Builds the mnemonic string for Ultimate Smoother. */
    export function ultimateSmootherMnemonic(params?: UltimateSmootherParams): string {
        const period = params?.period ?? 20;
        const barComp = params?.barComponent ?? DefaultBarComponent;
        const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
        const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
        const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
        return `ulsm(${formatNumber(period)}${compSuffix})`;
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
    import { UltimateSmootherOutput } from './output';
    import {
        UltimateSmootherParams,
        defaultParams,
        formatNumber,
        ultimateSmootherMnemonic,
    } from './params';
    
    export {
        UltimateSmootherOutput,
        UltimateSmootherParams,
        defaultParams,
        formatNumber,
        ultimateSmootherMnemonic,
    };
    
    const SQRT_TWO = Math.sqrt(2.0);
    const MIN_PERIOD = 1.0;
    const PASSTHROUGH_COUNT = 3;
    
    const ALLOWED_KEYS = new Set<string>([
        'period',
        'barComponent',
        'quoteComponent',
        'tradeComponent',
    ]);
    
    export interface UltimateSmootherState {
        readonly acceptedSamples: number;
        readonly price1: number;
        readonly price2: number;
        readonly output1: number;
        readonly output2: number;
    }
    
    export interface ResolvedUltimateSmootherParams {
        readonly period: number;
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
    
    /** Ehlers' second-order Ultimate Smoother low-pass filter (ULSM). */
    export class UltimateSmoother extends LineIndicator {
        public readonly parameters: ResolvedUltimateSmootherParams;
        private readonly c1: number;
        private readonly c2: number;
        private readonly c3: number;
    
        private count = 0;
        private price1 = 0.0;
        private price2 = 0.0;
        private output1 = 0.0;
        private output2 = 0.0;
        private currentValue = Number.NaN;
    
        public static default(): UltimateSmoother {
            return new UltimateSmoother(defaultParams());
        }
    
        public static fromParams(params?: UltimateSmootherParams): UltimateSmoother {
            return new UltimateSmoother(params);
        }
    
        public constructor(params?: UltimateSmootherParams) {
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
    
            const period = validateReal(params?.period ?? 20.0, 'period', MIN_PERIOD);
    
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
    
            const angle = (SQRT_TWO * Math.PI) / period;
            const a1 = Math.exp(-angle);
            const b1 = 2.0 * a1 * Math.cos(angle);
            const c2 = b1;
            const c3 = -a1 * a1;
            const c1 = (1.0 + c2 - c3) / 4.0;
    
            this.parameters = { period };
            this.c1 = c1;
            this.c2 = c2;
            this.c3 = c3;
    
            this.mnemonic = ultimateSmootherMnemonic({
                period,
                barComponent: params?.barComponent,
                quoteComponent: params?.quoteComponent,
                tradeComponent: params?.tradeComponent,
            });
            this.description = `Ultimate Smoother ${this.mnemonic}`;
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
            this.output1 = 0.0;
            this.output2 = 0.0;
            this.currentValue = Number.NaN;
            this.primed = false;
        }
    
        public get period(): number {
            return this.parameters.period;
        }
    
        public get warmupBars(): number {
            return 0;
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
    
        public get state(): UltimateSmootherState {
            return {
                acceptedSamples: this.count,
                price1: this.price1,
                price2: this.price2,
                output1: this.output1,
                output2: this.output2,
            };
        }
    
        /** Describes the output data of the indicator. */
        public metadata(): IndicatorMetadata {
            return buildMetadata(
                IndicatorIdentifier.UltimateSmoother,
                this.mnemonic,
                this.description,
                [{ mnemonic: this.mnemonic, description: this.description }],
            );
        }
    
        /** Updates the Ultimate Smoother with one scalar observation. */
        public update(sample: number): number {
            const price = validateSample(sample);
            if (Number.isNaN(price)) {
                return Number.NaN;
            }
    
            const candidate =
                this.count < PASSTHROUGH_COUNT
                    ? price
                    : (1.0 - this.c1) * price +
                      (2.0 * this.c1 - this.c2) * this.price1 -
                      (this.c1 + this.c3) * this.price2 +
                      this.c2 * this.output1 +
                      this.c3 * this.output2;
    
            if (!Number.isFinite(candidate)) {
                throw new Error('indicator arithmetic overflowed');
            }
    
            this.price2 = this.price1;
            this.price1 = price;
            this.output2 = this.output1;
            this.output1 = candidate;
            this.count += 1;
            this.primed = true;
            this.currentValue = candidate;
            return candidate;
        }
    }
    package ultimatesmoother
    
    import (
        "fmt"
    
        "zpano/entities"
        "zpano/indicators/core"
    )
    
    // Params describes parameters to create an instance of Ehlers' Ultimate Smoother indicator.
    //
    // Explicit zero values are NOT substituted with defaults; use [DefaultParams]
    // to obtain Ehlers' April 2024 TASC article settings.
    type Params struct {
        // Period is the critical period in bars (>= 1). Fractional values are supported. Default: 20.
        Period float64
    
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
    
    // DefaultParams returns a [Params] value populated with Ehlers' April 2024 defaults.
    func DefaultParams() *Params {
        return &Params{
            Period: 20.0,
        }
    }
    
    func formatNumber(value float64) string {
        if value == 0 {
            value = 0
        }
        return fmt.Sprintf("%g", value)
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
        return fmt.Sprintf("ulsm(%s%s)", formatNumber(p.Period), compSuffix)
    }
    // Package ultimatesmoother implements John F. Ehlers' Ultimate Smoother indicator
    // (Technical Analysis of Stocks & Commodities, April 2024).
    package ultimatesmoother
    
    import (
        "errors"
        "fmt"
        "math"
        "sync"
    
        "zpano/entities"
        "zpano/indicators/core"
    )
    
    const (
        minPeriod        = 1.0
        passthroughCount = 3
    )
    
    func isFiniteFloat(number float64) bool {
        return !math.IsNaN(number) && !math.IsInf(number, 0)
    }
    
    // UltimateSmootherState holds an immutable diagnostic snapshot of committed internal state.
    type UltimateSmootherState struct {
        AcceptedSamples int
        Price1          float64
        Price2          float64
        Output1         float64
        Output2         float64
    }
    
    // UltimateSmoother implements Ehlers' second-order Ultimate Smoother low-pass filter (ULSM).
    type UltimateSmoother struct {
        mu sync.RWMutex
        core.LineIndicator
    
        params Params
        c1     float64
        c2     float64
        c3     float64
    
        samplesSeen  int
        price1       float64
        price2       float64
        output1      float64
        output2      float64
        currentValue float64
    }
    
    // NewUltimateSmootherDefault creates an UltimateSmoother instance with Ehlers' April 2024 defaults.
    func NewUltimateSmootherDefault() (*UltimateSmoother, error) {
        return NewUltimateSmoother(DefaultParams())
    }
    
    // NewUltimateSmootherParams creates an UltimateSmoother instance from supplied parameters.
    func NewUltimateSmootherParams(params *Params) (*UltimateSmoother, error) {
        return NewUltimateSmoother(params)
    }
    
    // NewUltimateSmoother creates an UltimateSmoother instance using the supplied parameters.
    func NewUltimateSmoother(params *Params) (*UltimateSmoother, error) {
        const invalid = "invalid ultimate smoother parameters"
    
        source := params
        if source == nil {
            source = DefaultParams()
        }
    
        if !isFiniteFloat(source.Period) || source.Period < minPeriod {
            return nil, fmt.Errorf("%s: period must be a finite real >= 1", invalid)
        }
    
        barComp := source.BarComponent
        if barComp == 0 {
            barComp = entities.DefaultBarComponent
        }
        quoteComp := source.QuoteComponent
        if quoteComp == 0 {
            quoteComp = entities.DefaultQuoteComponent
        }
        tradeComp := source.TradeComponent
        if tradeComp == 0 {
            tradeComp = entities.DefaultTradeComponent
        }
    
        barFunc, err := entities.BarComponentFunc(barComp)
        if err != nil {
            return nil, fmt.Errorf("%s: %w", invalid, err)
        }
        quoteFunc, err := entities.QuoteComponentFunc(quoteComp)
        if err != nil {
            return nil, fmt.Errorf("%s: %w", invalid, err)
        }
        tradeFunc, err := entities.TradeComponentFunc(tradeComp)
        if err != nil {
            return nil, fmt.Errorf("%s: %w", invalid, err)
        }
    
        angle := math.Sqrt(2.0) * math.Pi / source.Period
        a1 := math.Exp(-angle)
        b1 := 2.0 * a1 * math.Cos(angle)
        c2 := b1
        c3 := -a1 * a1
        c1 := (1.0 + c2 - c3) / 4.0
    
        mnemonic := source.Mnemonic()
        description := "Ultimate Smoother " + mnemonic
    
        instance := &UltimateSmoother{
            params:       *source,
            c1:           c1,
            c2:           c2,
            c3:           c3,
            currentValue: math.NaN(),
        }
        instance.LineIndicator = core.NewLineIndicator(
            mnemonic,
            description,
            barFunc,
            quoteFunc,
            tradeFunc,
            instance.Update,
        )
    
        return instance, nil
    }
    
    // Reset clears all streaming state while preserving configuration and coefficients.
    func (s *UltimateSmoother) Reset() {
        s.mu.Lock()
        defer s.mu.Unlock()
    
        s.samplesSeen = 0
        s.price1 = 0.0
        s.price2 = 0.0
        s.output1 = 0.0
        s.output2 = 0.0
        s.currentValue = math.NaN()
    }
    
    // Period returns the configured critical period in bars.
    func (s *UltimateSmoother) Period() float64 {
        s.mu.RLock()
        defer s.mu.RUnlock()
    
        return s.params.Period
    }
    
    // WarmupBars returns the number of initial unprimed NaN observations (0).
    func (s *UltimateSmoother) WarmupBars() int {
        s.mu.RLock()
        defer s.mu.RUnlock()
    
        return 0
    }
    
    // SamplesSeen returns the number of accepted finite observations processed so far.
    func (s *UltimateSmoother) SamplesSeen() int {
        s.mu.RLock()
        defer s.mu.RUnlock()
    
        return s.samplesSeen
    }
    
    // Value returns the latest published Ultimate Smoother output (or NaN before first sample).
    func (s *UltimateSmoother) Value() float64 {
        s.mu.RLock()
        defer s.mu.RUnlock()
    
        return s.currentValue
    }
    
    // IsPrimed indicates whether the indicator has accumulated at least 1 valid observation.
    func (s *UltimateSmoother) IsPrimed() bool {
        s.mu.RLock()
        defer s.mu.RUnlock()
    
        return s.samplesSeen >= 1
    }
    
    // State returns an immutable diagnostic snapshot of committed internal state.
    func (s *UltimateSmoother) State() UltimateSmootherState {
        s.mu.RLock()
        defer s.mu.RUnlock()
    
        return UltimateSmootherState{
            AcceptedSamples: s.samplesSeen,
            Price1:          s.price1,
            Price2:          s.price2,
            Output1:         s.output1,
            Output2:         s.output2,
        }
    }
    
    // Metadata describes the output data of the indicator.
    func (s *UltimateSmoother) Metadata() core.Metadata {
        return core.BuildMetadata(
            core.UltimateSmoother,
            s.LineIndicator.Mnemonic,
            s.LineIndicator.Description,
            []core.OutputText{
                {Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
            },
        )
    }
    
    // TryUpdate feeds the next scalar sample and returns the smoothed value or an error on invalid/overflowing input.
    func (s *UltimateSmoother) TryUpdate(sample float64) (float64, error) {
        s.mu.Lock()
        defer s.mu.Unlock()
    
        if math.IsInf(sample, 0) {
            return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
        }
        if math.IsNaN(sample) {
            return math.NaN(), nil
        }
    
        var candidate float64
        if s.samplesSeen < passthroughCount {
            candidate = sample
        } else {
            candidate = (1.0-s.c1)*sample +
                (2.0*s.c1-s.c2)*s.price1 -
                (s.c1+s.c3)*s.price2 +
                s.c2*s.output1 +
                s.c3*s.output2
        }
    
        if !isFiniteFloat(candidate) {
            return math.NaN(), errors.New("indicator arithmetic overflowed")
        }
    
        s.price2 = s.price1
        s.price1 = sample
        s.output2 = s.output1
        s.output1 = candidate
        s.samplesSeen++
        s.currentValue = candidate
    
        return candidate, nil
    }
    
    // Update feeds the next scalar sample and returns the smoothed value, panicking on non-NaN invalid/overflowing input.
    func (s *UltimateSmoother) Update(sample float64) float64 {
        computed, err := s.TryUpdate(sample)
        if err != nil {
            panic(err)
        }
        return computed
    }
    ✓ • 0ms

## Assistant

The prototype and library handle missing samples differently. I’ll check all five ports and the publication.

## Activity

    Searched the web for site:traders.com Ehlers Ultimate Smoother 2024 April 42 8 15 traders tips EasyLanguage

## Activity

    Searched for 'Code Listing 6' in https://www.mesasoftware.com/papers/UltimateSmoother.pdf

## Activity

    $ for path in ../AGENTS.md ../znote/AGENTS.md ../znote/inputs/AGENTS.md ../znote/inputs/john-ehlers/{,tasc/,tasc/2024-04-the-ultimate-smoother/}AGENTS.md; do if test -f "$path"; then head -50 "$path"; fi; done; ls ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother; cat notes/indicators/shared/skills/indicator-description/templates/{study,step-response,frequency-response}.json; cat notes/indicators/shared/skills/indicator-description/recipes/step-up.json; cat notes/indicators/john-ehlers/super-smoother/assets/fr01.json | head -80; rg -n 'default|Default|period|[pP]ole|angle|[sS]mooth|[aA]verag' ts/indicators/john-ehlers/super-smoother/params.ts | head -50
    assets
    content.md
    mesa
    tips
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
        "description": "SMA: smoothing and phase at three window lengths",
        "signalLength": 1024,
        "indicators": [
            { "key": "sma-10", "identifier": "simpleMovingAverage", "params": { "length": 10 } },
            { "key": "sma-20", "identifier": "simpleMovingAverage", "params": { "length": 20 } },
            { "key": "sma-40", "identifier": "simpleMovingAverage", "params": { "length": 40 } }
        ],
        "layout": {
            "xMode": "period", "xScale": "log", "minPeriod": 2, "maxPeriod": 256,
            "interpolation": "linear", "legend": true,
            "lines": [
                { "series": "sma-10", "color": "#ffb74d" },
                { "series": "sma-20", "color": "#81c784" },
                { "series": "sma-40", "color": "#ce93d8" }
            ],
            "charts": [
                { "title": "Amplitude relative to the first bin", "yMode": "amplitudeDb", "minDb": -65, "maxDb": 5 },
                { "title": "Wrapped phase (ignore response nulls)", "yMode": "phaseDeg", "minDeg": -180, "maxDeg": 180 }
            ]
        }
    }
    {
        "entityKind": "scalar",
        "generatorKind": "step",
        "sampleCount": 384,
        "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        "step": { "value1": 100, "length1": 128, "value2": 110, "length2": 256 }
    }
    {
        "description": "Super Smoother: attenuation and phase by critical period",
        "signalLength": 1024,
        "indicators": [
            { "key": "ss-5", "identifier": "superSmoother", "params": { "shortestCyclePeriod": 5 } },
            { "key": "ss-10", "identifier": "superSmoother", "params": { "shortestCyclePeriod": 10 } },
            { "key": "ss-20", "identifier": "superSmoother", "params": { "shortestCyclePeriod": 20 } }
        ],
        "layout": {
            "xMode": "period", "xScale": "log", "minPeriod": 2, "maxPeriod": 256,
            "interpolation": "linear", "legend": "shared",
            "lines": [
                { "series": "ss-5", "color": "#ffb74d", "width": 2, "dash": "5,2" },
                { "series": "ss-10", "color": "#81c784", "width": 2.2 },
                { "series": "ss-20", "color": "#ce93d8", "width": 2, "dash": "10,3" }
            ],
            "charts": [
                { "title": "Amplitude relative to the first bin", "yMode": "amplitudeDb", "minDb": -95, "maxDb": 5 },
                { "title": "Wrapped phase", "yMode": "phaseDeg", "minDeg": -180, "maxDeg": 180 }
            ]
        }
    }
    1:import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
    2:import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
    3:import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
    6:/** Describes parameters to create an instance of Ehlers' SuperSmoother indicator. */
    7:export interface SuperSmootherParams {
    8:    /** Shortest cycle period in bars (>= 2). Default: 10. */
    11:    /** Bar component used when updating with a bar sample; undefined defaults to Close. */
    14:    /** Quote component used when updating with a quote sample; undefined defaults to Mid. */
    17:    /** Trade component used when updating with a trade sample; undefined defaults to Price. */
    21:export type Params = SuperSmootherParams;
    23:export function defaultParams(): SuperSmootherParams {
    32:export function superSmootherMnemonic(params?: SuperSmootherParams): string {
    34:    const barComp = params?.barComponent ?? DefaultBarComponent;
    35:    const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
    36:    const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
    ✓ • 0ms

## Activity

    $ cat notes/indicators/shared/data/ant-settings.json; head -22 ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/content.md; rg -in 'listing|currentbar|passband|precision|pages|issue|vol\.|42:|1\.414|zero lag' ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/content.md | tail -42; ls -lah ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/assets; cat notes/indicators/shared/skills/indicator-description/references/frequency-response.md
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
    # The Ultimate Smoother
    
    - **Author:** John F. Ehlers
    - **Publication:** Technical Analysis of STOCKS & COMMODITIES, Volume 42, April 2024, pp. 8--15
    - **Article URL:** [Article PDF](https://technical.traders.com/archive/article.asp?file=\V42\C04\778EHLE.pdf)
    - **Traders' Tips URL:** [Traders' Tips, April 2024](https://www.traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html)
    
    ---
    
    ## Digital Signal Processing: Smoothing Data With Less Lag
    
    First, we introduced you to a super smoother. Here, we introduce an ultimate smoother. It's an advancement you won't want to miss.
    
    A smoother is a low-pass filter that passes the low-frequency components of the input data spectrum essentially unchanged and rejects or attenuates the high-frequency components in the data. This rejection of the high-frequency components produces an output waveform that is smoother than the input waveform. Early in my engineering career, I designed filters using real inductors and real capacitors. This experience enabled me to invent the SuperSmoother as well as the UltimateSmoother, which I will describe later in this article.
    
    ## SuperSmoother
    
    The SuperSmoother digital filter was translated from an analog filter having a maximally flat Butterworth low-pass response with a reduced lag. The EasyLanguage code for the SuperSmoother is shown in the sidebar, "SuperSmoother Function, In EasyLanguage." Here, it is written as a function so that it can be used in indicators and strategies as easily as a moving average.
    
    The SuperSmoother is a second-order infinite impulse response (IIR) filter, meaning that it uses two previous calculations of the filter output in the current calculation of the filter response. The defining parameter of the SuperSmoother is the critical period. Critical period is the wavelength that divides the pass band and the reject band. Conceptually, think of it being the wavelength where all longer wavelengths are passed unaffected to the output and all shorter wavelengths are completely rejected at the output. Actually, there is a more gradual transition from the pass band to the stop band. The sharpness of this transition, to a greater degree, depends on the order of the IIR filter. For brevity, critical period is the input "period" in the code listing in the "SuperSmoother Function" sidebar.
    
    An exponential moving average (EMA) is a first-order IIR filter, using only one previous calculation. It is a smoother described by the equation:
    20:The SuperSmoother is a second-order infinite impulse response (IIR) filter, meaning that it uses two previous calculations of the filter output in the current calculation of the filter response. The defining parameter of the SuperSmoother is the critical period. Critical period is the wavelength that divides the pass band and the reject band. Conceptually, think of it being the wavelength where all longer wavelengths are passed unaffected to the output and all shorter wavelengths are completely rejected at the output. Actually, there is a more gradual transition from the pass band to the stop band. The sharpness of this transition, to a greater degree, depends on the order of the IIR filter. For brevity, critical period is the input "period" in the code listing in the "SuperSmoother Function" sidebar.
    58:The UltimateSmoother conceptually has zero lag in the pass band and has minimum lag in the transition band because only a high-frequency filter is involved. The idea of the UltimateSmoother is described with reference to the schematic in Figure 3.
    79:The UltimateSmoother example is plotted in Figure 4. The amazing feature of the UltimateSmoother is that it has zero lag in the pass band. The lack of lag in Figure 4 can be compared to the lag of a SuperSmoother and EMA in Figure 1. In all cases, the critical period was set to 20 bars. The UltimateSmoother can be applied to any input data, including other indicators.
    82:**FIGURE 4: ULTIMATESMOOTHER.** The UltimateSmoother has zero lag in the pass band.
    86:1. The UltimateSmoother has zero lag in the passband.
    113:a1 = expvalue(-1.414*3.14159 / Period);
    114:b1 = 2*a1*Cosine(1.414*180 / Period);
    119:If CurrentBar >= 4 Then $SuperSmoother =
    122:If Currentbar < 4 Then $SuperSmoother = Price;
    166:a1 = expvalue(-1.414*3.14159 / Period);
    167:b1 = 2*a1*Cosine(1.414*180 / Period);
    172:If CurrentBar >= 4 Then $HighPass = c1*(Price - 2*Price[1] +
    174:If Currentbar < 4 Then $HighPass = 0;
    217:a1 = expvalue(-1.414*3.14159 / Period);
    218:b1 = 2*a1*Cosine(1.414*180 / Period);
    223:If CurrentBar >= 4 Then US = (1 - c1)*Price + (2*c1 -
    225:If CurrentBar < 4 Then US = Price;
    272:  pages   = {8--15},
    total 3.6M
    drwxr-xr-x 2 dev dev 4.0K May 23  2026 .
    drwxr-xr-x 5 dev dev 4.0K Jun 15  2026 ..
    -rw-r--r-- 1 dev dev 1.2M May 23  2026 figure-01.png
    -rw-r--r-- 1 dev dev 1.3M May 23  2026 figure-02.png
    -rw-r--r-- 1 dev dev 146K May 23  2026 figure-03.png
    -rw-r--r-- 1 dev dev 1.1M May 23  2026 figure-04.png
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
    ✓ • 0ms

## Activity

    $ rg -n 'warmup|Warmup|IsPrimed|reset|Reset|impulse' go/cmd/ifres/ -g '*.go' | head -70; rg -n 'warmup|Warmup|IsPrimed|reset|Reset|impulse' go/indicators/core/*frequ* -g '*.go' | head -50; rg -n -i 'ultimate.?smoother' {go,ts,py}/indicators/{core,factory} {rs,zig}/src/indicators/{core,factory} -g '!*.spec.*' -g '!test*' -g '!*_test.go' | head -70; cat notes/indicators/john-ehlers/descr-plan-super-smoother.md | head -55
    go/cmd/ifres/main.go:20:    maxWarmup                   = 10000
    go/cmd/ifres/main.go:94:        warmup := detectWarmup(updater, probe)
    go/cmd/ifres/main.go:99:        response, err := frequencyresponse.Calculate(cfg.SignalLength, ind.(frequencyresponse.Updater), warmup, phaseDegreesUnwrappingLimit)
    go/cmd/ifres/main.go:104:            printFrequencyResponse(response, warmup)
    go/cmd/ifres/main.go:122:            "mnemonic": response.Label, "warmup": warmup,
    go/cmd/ifres/main.go:170:// detectWarmup feeds zeros into the indicator until it is primed,
    go/cmd/ifres/main.go:172:func detectWarmup(updater frequencyresponse.Updater, ind core.Indicator) int {
    go/cmd/ifres/main.go:173:    for i := range maxWarmup {
    go/cmd/ifres/main.go:174:        if ind.IsPrimed() {
    go/cmd/ifres/main.go:181:    return maxWarmup
    go/cmd/ifres/main.go:185:func printFrequencyResponse(fr *frequencyresponse.FrequencyResponse, warmup int) {
    go/cmd/ifres/main.go:186:    fmt.Printf("=== %s (warmup=%d) ===\n", fr.Label, warmup)
    go/indicators/core/frequencyresponse/frequencyresponse_test.go:78:        const warmup = 5
    go/indicators/core/frequencyresponse/frequencyresponse_test.go:83:        actual := prepareFilteredSignal(length, filter, warmup)
    go/indicators/core/frequencyresponse/frequencyresponse_test.go:111:        const warmup = 128
    go/indicators/core/frequencyresponse/frequencyresponse_test.go:115:        actual, _ := Calculate(length, filter, warmup, 179)
    go/indicators/core/frequencyresponse/frequencyresponse.go:60:// Calculate calculates a frequency response of a given impulse signal length
    go/indicators/core/frequencyresponse/frequencyresponse.go:68:// The impulse signal length should be an integer of a power of 2 and be greater than 4.
    go/indicators/core/frequencyresponse/frequencyresponse.go:70:func Calculate(signalLength int, filter Updater, warmup int, phaseDegreesUnwrappingLimit float64) (*FrequencyResponse, error) {
    go/indicators/core/frequencyresponse/frequencyresponse.go:91:    signal := prepareFilteredSignal(signalLength, filter, warmup)
    go/indicators/core/frequencyresponse/frequencyresponse.go:120:func prepareFilteredSignal(signalLength int, filter Updater, warmup int) []float64 {
    go/indicators/core/frequencyresponse/frequencyresponse.go:126:    for i := 0; i < warmup; i++ {
    zig/src/indicators/core/identifier.zig:155:    /// Identifies Ehlers' Ultimate Smoother (ULSM) indicator.
    zig/src/indicators/core/identifier.zig:156:    ultimate_smoother = 152,
    zig/src/indicators/core/identifier.zig:598:            .ultimate_smoother => "ultimateSmoother",
    zig/src/indicators/core/identifier.zig:864:            .{ "ultimateSmoother", Identifier.ultimate_smoother },
    zig/src/indicators/factory/factory.zig:131:const ulsm_mod = @import("../john_ehlers/ultimate_smoother/ultimate_smoother.zig");
    zig/src/indicators/factory/factory.zig:1943:        .ultimate_smoother => blk: {
    zig/src/indicators/factory/factory.zig:1980:            const instance = ulsm_mod.UltimateSmoother.init(options) catch return FactoryError.IndicatorInitFailed;
    zig/src/indicators/factory/factory.zig:1981:            const ptr = heapAlloc(ulsm_mod.UltimateSmoother, allocator, instance) catch return FactoryError.OutOfMemory;
    zig/src/indicators/factory/factory.zig:1982:            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(ulsm_mod.UltimateSmoother) };
    zig/src/indicators/factory/factory.zig:7030:    const ulsm_default = try create(allocator, .ultimate_smoother, "");
    zig/src/indicators/factory/factory.zig:7035:    try std.testing.expectEqualStrings("Ultimate Smoother ulsm(20)", ulsm_meta.description);
    zig/src/indicators/factory/factory.zig:7039:        .ultimate_smoother,
    zig/src/indicators/factory/factory.zig:7049:        create(allocator, .ultimate_smoother,
    zig/src/indicators/factory/factory.zig:7055:        create(allocator, .ultimate_smoother,
    zig/src/indicators/factory/factory.zig:7061:        create(allocator, .ultimate_smoother,
    zig/src/indicators/factory/factory.zig:7067:        create(allocator, .ultimate_smoother,
    zig/src/indicators/core/descriptors.zig:205:    .{ .identifier = .ultimate_smoother, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    rs/src/indicators/factory/factory.rs:239:use crate::indicators::john_ehlers::ultimate_smoother::{
    rs/src/indicators/factory/factory.rs:240:    UltimateSmoother, UltimateSmootherParams,
    rs/src/indicators/factory/factory.rs:2629:        Identifier::UltimateSmoother => {
    rs/src/indicators/factory/factory.rs:2631:                return Ok(Box::new(UltimateSmoother::new_default()?));
    rs/src/indicators/factory/factory.rs:2636:            let mut options = UltimateSmootherParams::default();
    rs/src/indicators/factory/factory.rs:2671:            Ok(Box::new(UltimateSmoother::new(&options)?))
    rs/src/indicators/factory/factory.rs:6892:        let ulsm_default = create_indicator(Identifier::UltimateSmoother, "{}").unwrap();
    rs/src/indicators/factory/factory.rs:6896:            "Ultimate Smoother ulsm(20)"
    rs/src/indicators/factory/factory.rs:6901:            Identifier::UltimateSmoother,
    rs/src/indicators/factory/factory.rs:6918:                create_indicator(Identifier::UltimateSmoother, bad_ulsm_json).is_err(),
    rs/src/indicators/core/identifier.rs:132:    /// lag-correlation map of Ultimate-Smoother prices across `[0, max_lag]`.
    rs/src/indicators/core/identifier.rs:170:    /// Identifies Ehlers' Ultimate Smoother (ULSM) indicator, a second-order
    rs/src/indicators/core/identifier.rs:172:    UltimateSmoother = 152,
    rs/src/indicators/core/identifier.rs:176:    /// Identifies Ehlers' Ultimate Bands (ULB) indicator, pairing an Ultimate Smoother
    rs/src/indicators/core/identifier.rs:179:    /// Identifies Ehlers' Ultimate Channel (ULCH) indicator, pairing an Ultimate Smoother
    rs/src/indicators/core/identifier.rs:180:    /// center line with an Ultimate Smoother smoothed-true-range envelope.
    rs/src/indicators/core/identifier.rs:183:    /// normalized balance of Ultimate Smoother-filtered upward and downward strengths.
    rs/src/indicators/core/identifier.rs:612:            Self::UltimateSmoother => "ultimateSmoother",
    rs/src/indicators/core/identifier.rs:842:            "ultimateSmoother" => Some(Self::UltimateSmoother),
    rs/src/indicators/core/descriptors.rs:1151:        identifier: UltimateSmoother,
    py/indicators/factory/factory.py:1191:    if identifier == Identifier.ULTIMATE_SMOOTHER:
    py/indicators/factory/factory.py:1195:        from ..john_ehlers.ultimate_smoother.params import default_params
    py/indicators/factory/factory.py:1196:        from ..john_ehlers.ultimate_smoother.ultimate_smoother import UltimateSmoother
    py/indicators/factory/factory.py:1198:            return UltimateSmoother.create_default()
    py/indicators/factory/factory.py:1216:                    f"invalid ultimate smoother parameters: unsupported key {key!r}"
    py/indicators/factory/factory.py:1220:                    f"invalid ultimate smoother parameters: duplicate key {key!r}"
    py/indicators/factory/factory.py:1224:                    f"invalid ultimate smoother parameters: {key!r} cannot be None"
    py/indicators/factory/factory.py:1233:        return UltimateSmoother.create(_apply(default_params(), normalized))
    ts/indicators/core/indicator-identifier.ts:210:    /** Identifies Ehlers' __Ultimate Smoother__ (ULSM) indicator. */
    ts/indicators/core/indicator-identifier.ts:211:    UltimateSmoother = 152,
    ts/indicators/factory/factory.ts:173:import { UltimateSmoother } from '../john-ehlers/ultimate-smoother/ultimate-smoother.js';
    ts/indicators/factory/factory.ts:689:        case IndicatorIdentifier.UltimateSmoother:
    ts/indicators/factory/factory.ts:690:            if (isEmpty(p)) return UltimateSmoother.default();
    ts/indicators/factory/factory.ts:691:            return UltimateSmoother.fromParams(p as any);
    ts/indicators/core/descriptors.ts:245:  [IndicatorIdentifier.UltimateSmoother, desc(IndicatorIdentifier.UltimateSmoother, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    py/indicators/core/identifier.py:181:    # Pearson lag-correlation map of Ultimate-Smoother prices.
    py/indicators/core/identifier.py:232:    # Identifies Ehlers' Ultimate Smoother (ULSM) indicator, a second-order
    py/indicators/core/identifier.py:234:    ULTIMATE_SMOOTHER = 152
    py/indicators/core/identifier.py:240:    # Identifies Ehlers' Ultimate Bands (ULB) indicator, an Ultimate Smoother
    py/indicators/core/identifier.py:245:    # Smoother center line with an Ultimate Smoother smoothed-true-range envelope.
    py/indicators/core/identifier.py:249:    # normalized balance of Ultimate Smoother-filtered upward and downward strengths.
    go/indicators/factory/factory.go:147:    "zpano/indicators/johnehlers/ultimatesmoother"
    go/indicators/factory/factory.go:1082:    case core.UltimateSmoother:
    go/indicators/factory/factory.go:1084:            return ultimatesmoother.NewUltimateSmootherDefault()
    go/indicators/factory/factory.go:1093:        params := ultimatesmoother.DefaultParams()
    go/indicators/factory/factory.go:1098:        return ultimatesmoother.NewUltimateSmootherParams(params)
    py/indicators/core/descriptors.py:287:    Id.ULTIMATE_SMOOTHER: _d(
    py/indicators/core/descriptors.py:288:        Id.ULTIMATE_SMOOTHER, "John Ehlers", A.STATIC, I.SCALAR_INPUT, V.NO_VOLUME,
    go/indicators/core/descriptors.go:457:    UltimateSmoother: {
    go/indicators/core/descriptors.go:458:        Identifier: UltimateSmoother, Family: "John Ehlers",
    go/indicators/core/descriptors.go:558:            {Kind: 2 /* UltimateSmoother */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
    go/indicators/core/identifier.go:221:    // UltimateSmoother identifies Ehlers' Ultimate Smoother (ULSM) indicator.
    go/indicators/core/identifier.go:222:    UltimateSmoother Identifier = 153
    # Codex conversation
    
    ## User
    
    Read `notes/indicators/shared/skills/indicator-description/SKILL.md` and plan an entry on Ehlers' Super Smoother using readme/indicators/john-ehlers/super-smoother/description.md.”
    Write output to `notes/indicators/john-ehlers/super-smoother/`.
    
    ## Assistant
    
    I’ll read the skill and description, then check nearby planning examples.
    
    ## Activity
    
        $ cat readme/indicators/john-ehlers/super-smoother/description.md; ls -la readme/indicators/john-ehlers/super-smoother; ls notes/indicators/shared
        # SuperSmoother: research prototype master
    
        This is John F. Ehlers' **two-pole SuperSmoother**, book equation 3-3 and the first filter in “Predictive And Successful Indicators” (January 2014). The master file is `super-smoother.py`, class `SuperSmoother`. It is a causal, scalar, streaming low-pass filter with default critical period 10 bars. It is not the three-pole modified Butterworth filter described earlier in the book.
    
        ## Principles and physical analogy
    
        A smoothing filter should remove short-period fluctuations while introducing as little delay as practicable. The article begins with an electronic filter built from inductors and capacitors. In an analog circuit, stored magnetic and electric energy produces a second-order response; the maximally flat Butterworth response is a useful starting point. A normalized analog two-pole low-pass has
    
        $$H_a(s)=\frac{\omega_c^2}{s^2+\sqrt2\,\omega_cs+\omega_c^2},\qquad \omega_c=2\pi/L,$$
    
        with poles $s=-\omega_c/\sqrt2\pm i\omega_c/\sqrt2$. Mapping one-bar pole evolution into discrete time gives the exponentially damped rotating poles used below. This analog expression and pole interpretation explain the design; the exact recurrence, not a separately discretized analog circuit, is the implementation authority.
    
        The book explains that the digital Butterworth numerator adds delay. Ehlers first removes its delayed numerator terms, then adds a two-sample moving average to introduce a zero at Nyquist for a cost of half a bar. The result retains a recursive denominator with a sharper transition than a comparable short nonrecursive moving average.
    
        Daily closes are sampled values, not a continuous waveform. Nyquist is 0.5 cycles per bar, a two-bar period; one and two octaves below are four- and eight-bar periods. Ehlers describes short-period aliasing noise and recommends about 10 bars as a useful low-pass critical period. This filter attenuates short periods; it cannot reconstruct information already lost by sampling. The source's 12 dB/octave two-pole attenuation is an approximate filter-design description, with an additional exact Nyquist zero from the input average.
    
        For comparison, a symmetric $N$-element nonrecursive filter has lag $(N-1)/2$. Increasing an SMA's length adds lag and does not uniformly eliminate its stopband lobes. Recursive filtering uses feedback to obtain strong smoothing with a short state vector, while accepting frequency-dependent delay and possible transient overshoot.
    
        ## Full mathematical calculation
    
        Let $x_t$ be the current scalar, $y_t$ the output, and $L$ the critical cycle period in bars. With angles in radians, equation 3-3 becomes
    
        $$
        \begin{aligned}
        \beta &= \frac{\sqrt{2}\pi}{L},\\
        a &= e^{-\beta},\\
        c_2 &= 2a\cos\beta,\\
        c_3 &= -a^2,\\
        c_1 &= 1-c_2-c_3,\\
        y_t &= \frac{c_1(x_t+x_{t-1})}{2}+c_2y_{t-1}+c_3y_{t-2}.
        \end{aligned}
        $$
    
        The two poles are $a e^{\pm i\beta}$, inside the unit circle because $0<a<1$ for positive finite $L$. The transfer function of this recurrence is
    
        $$H_{SS}(z)=\frac{\frac{c_1}{2}(1+z^{-1})}{1-c_2z^{-1}-c_3z^{-2}}.$$
    
        At DC, $z=1$, numerator and denominator are both $c_1$, so the gain is 1: constant inputs are preserved once the declared initial state is included. At Nyquist, $z=-1$, the numerator is zero, suppressing an alternating two-bar component after its initial transient. This is the purpose of the two-element input average. It adds halfcat: write error: Broken pipe
     a bar of linear-phase delay to the modified recursive Butterworth denominator.
    
        For a sinusoid of angular frequency $\omega=2\pi/T$, evaluate $H_{SS}(e^{i\omega})$. The gain is its magnitude; the phase is its argument. Group delay is $-d\arg H/d\omega$, so recursive-filter delay depends on frequency. The low-frequency group delay of this actual recurrence is
    
    ✓ • 0ms

## Activity

    $ sed -n '79,105p;168,182p' go/cmd/ifres/main.go; sed -n '120,143p' go/indicators/core/frequencyresponse/frequencyresponse.go; rg -n -i '20\.0|20;|isnan|is_nan|isfinite|is_finite|infinite|inf\(|passthrough|candidate|price_?1 =|samples_?[Ss]een (>=|<)|[Aa]ngle =|[Pp]eriod <|[Pp]eriod >=' ts/indicators/john-ehlers/ultimate-smoother/ultimate-smoother.ts py/indicators/john_ehlers/ultimate_smoother/ultimate_smoother.py {rs,zig}/src/indicators/john_ehlers/ultimate_smoother/ultimate_smoother.* | sed -E 's/^.*ultimate[-_]smoother\.([a-z]+):/\1:/' | head -125; sed -n '46,96p' ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/content.md; ls ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/assets; rg -n -i 'ultimate|\bperiod\b|[Pp]rimed' ts/indicators/john-ehlers/ultimate-smoother/ultimate-smoother.spec.ts | head -28
            if params == "" {
                params = "{}"
            }
            if params[0] != '{' {
                return fmt.Errorf("indicators[%d].params must be an object", index)
            }
            probe, err := factory.New(entry.Identifier, params)
            if err != nil {
                return fmt.Errorf("indicators[%d]: %w", index, err)
            }
            updater, ok := probe.(frequencyresponse.Updater)
            outputs := probe.Metadata().Outputs
            if !ok || len(outputs) == 0 || outputs[0].Shape != shape.Scalar {
                return fmt.Errorf("%s requires a scalar update method", entry.Identifier)
            }
            warmup := detectWarmup(updater, probe)
            ind, err := factory.New(entry.Identifier, params)
            if err != nil {
                return err
            }
            response, err := frequencyresponse.Calculate(cfg.SignalLength, ind.(frequencyresponse.Updater), warmup, phaseDegreesUnwrappingLimit)
            if err != nil {
                return fmt.Errorf("%s: %w", entry.Identifier, err)
            }
            if summary {
                printFrequencyResponse(response, warmup)
                continue
    }
    
    // detectWarmup feeds zeros into the indicator until it is primed,
    // returning the number of samples needed.
    func detectWarmup(updater frequencyresponse.Updater, ind core.Indicator) int {
        for i := range maxWarmup {
            if ind.IsPrimed() {
                return i
            }
    
            updater.Update(0)
        }
    
        return maxWarmup
    }
    func prepareFilteredSignal(signalLength int, filter Updater, warmup int) []float64 {
        const (
            zero = 0
            one  = 1000
        )
    
        for i := 0; i < warmup; i++ {
            filter.Update(zero)
        }
    
        signal := make([]float64, signalLength)
        signal[0] = filter.Update(one)
    
        for i := 1; i < signalLength; i++ {
            signal[i] = filter.Update(zero)
        }
    
        return signal
    }
    
    func parseSpectrum(length int, signal []float64, power, amplitude, phase, phaseUnwrapped *Component, phaseDegreesUnwrappingLimit float64) {
        const rad2deg = float64(180) / math.Pi
    
        pmin := math.Inf(1)
    zig:32:const passthrough_count: usize = 3;
    zig:41:    period: f64 = 20.0,
    zig:112:        if (!math.isFinite(params.period) or params.period < min_period) {
    zig:116:        const angle = @sqrt(@as(f64, 2.0)) * math.pi / params.period;
    zig:148:            .price_1 = 0.0,
    zig:175:        self.price_1 = 0.0;
    zig:212:        return self.samples_seen >= 1;
    zig:218:            .price_1 = self.price_1,
    zig:240:        if (math.isInf(sample)) {
    zig:243:        if (math.isNan(sample)) {
    zig:247:        const candidate: f64 = if (self.samples_seen < passthrough_count)
    zig:256:        if (!math.isFinite(candidate)) {
    zig:261:        self.price_1 = sample;
    zig:263:        self.output_1 = candidate;
    zig:265:        self.current_value = candidate;
    zig:267:        return candidate;
    zig:324:        .{ .period_value = 20.0, .expected = testdata.expectedP20() },
    zig:333:    if (math.isNan(expected)) {
    zig:334:        try testing.expect(math.isNan(actual));
    zig:337:    try testing.expect(!math.isNan(actual));
    zig:352:        try testing.expect(math.isNan(instance.value()));
    zig:358:            if (bar_index < passthrough_count) {
    zig:422:    var via_bar = try UltimateSmoother.init(.{ .period = 20.0, .bar_component = .open });
    zig:426:    var via_scalar = try UltimateSmoother.init(.{ .period = 20.0 });
    zig:430:    var via_quote = try UltimateSmoother.init(.{ .period = 20.0, .quote_component = .mid });
    zig:434:    var via_trade = try UltimateSmoother.init(.{ .period = 20.0, .trade_component = .price });
    zig:502:            try testing.expect(math.isNan(nan_out));
    zig:513:    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    zig:515:    try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
    zig:518:    var overflow_ind = try UltimateSmoother.init(.{ .period = 20.0 });
    zig:532:    try testing.expect(math.isNan(subject.value()));
    zig:545:    try testing.expectError(error.InvalidPeriod, UltimateSmoother.init(.{ .period = math.inf(f64) }));
    zig:546:    try testing.expectError(error.InvalidPeriod, UltimateSmoother.init(.{ .period = -math.inf(f64) }));
    ts:35:const PASSTHROUGH_COUNT = 3;
    ts:56:function validateReal(candidate: unknown, name: string, minimum: number): number {
    ts:57:    if (typeof candidate !== 'number' || !Number.isFinite(candidate) || candidate < minimum) {
    ts:60:    return candidate;
    ts:63:function validateSample(candidate: unknown): number {
    ts:64:    if (typeof candidate !== 'number') {
    ts:67:    if (!Number.isFinite(candidate) && !Number.isNaN(candidate)) {
    ts:70:    return candidate;
    ts:81:    private price1 = 0.0;
    ts:114:        const period = validateReal(params?.period ?? 20.0, 'period', MIN_PERIOD);
    ts:129:        const angle = (SQRT_TWO * Math.PI) / period;
    ts:157:        this.price1 = 0.0;
    ts:208:        if (Number.isNaN(price)) {
    ts:212:        const candidate =
    ts:213:            this.count < PASSTHROUGH_COUNT
    ts:221:        if (!Number.isFinite(candidate)) {
    ts:226:        this.price1 = price;
    ts:228:        this.output1 = candidate;
    ts:231:        this.currentValue = candidate;
    ts:232:        return candidate;
    py:42:PASSTHROUGH_COUNT: int = 3
    py:62:    if not math.isfinite(numeric) or numeric < minimum:
    py:74:    if math.isinf(numeric):
    py:121:        angle = SQRT_TWO * PI / period
    py:174:        self._price1 = 0.0
    py:215:        return self._samples_seen >= 1
    py:233:        if math.isnan(price):
    py:236:        if self._samples_seen < PASSTHROUGH_COUNT:
    py:237:            candidate = price
    py:239:            candidate = (
    py:247:        if not math.isfinite(candidate):
    py:251:        self._price1 = price
    py:253:        self._output1 = candidate
    py:255:        self._current_value = candidate
    py:256:        return candidate
    rs:24:const PASSTHROUGH_COUNT: usize = 3;
    rs:61:            period: 20.0,
    rs:118:        if !params.period.is_finite() || params.period < MIN_PERIOD {
    rs:125:        let angle = 2.0_f64.sqrt() * PI / params.period;
    rs:187:        self.price_1 = 0.0;
    rs:229:        if sample.is_infinite() {
    rs:232:        if sample.is_nan() {
    rs:236:        let candidate = if self.samples_seen < PASSTHROUGH_COUNT {
    rs:246:        if !candidate.is_finite() {
    rs:251:        self.price_1 = sample;
    rs:253:        self.output_1 = candidate;
    rs:255:        self.current_value = candidate;
    rs:257:        Ok(candidate)
    rs:268:        self.samples_seen >= 1
    rs:316:        if expected.is_nan() {
    rs:317:            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
    rs:320:                actual.is_finite() && (actual - expected).abs() <= tolerance,
    rs:340:            ("p20", 20.0, fixtures::expected_p20),
    rs:358:            assert!(indicator.value().is_nan());
    rs:364:                if bar_index < PASSTHROUGH_COUNT {
    rs:369:                        &format!("{label} passthrough[{bar_index}]"),
    rs:489:            period: 20.0,
    rs:495:            period: 20.0,
    rs:500:            period: 20.0,
    rs:506:            period: 20.0,
    rs:554:        for period_value in [1.0, 2.0, 3.0, 5.0, 8.0, 10.5, 15.0, 20.0, 30.0, 40.0, 60.0, 252.0] {
    rs:578:                assert!(nan_out.is_nan());
    rs:607:        assert!(subject.value().is_nan());
    
    The sidebar "Band-Pass Filter, In EasyLanguage" provides an example of such a band-pass filter. The pass band is set to be the octave between a 15-bar cycle period and a 30-bar cycle period. These inputs can be adjusted to obtain the best results for a given set of data. The band-pass filter output is an oscillator-style indicator and can be used directly as an indicator. An example of the filter response is shown in Figure 2.
    
    ![Figure 2: Band-Pass Filter](assets/figure-02.png)
    **FIGURE 2: BAND-PASS FILTER.** The band-pass filter gives an oscillator-style indicator output.
    
    This band-pass filter is superior to a second-order band-pass filter because it provides sharper transitions between the pass band and the stop bands. Think of it this way: The second-order band pass applies one order to the upper filter edge and one order to the lower filter edge, whereas this band-pass filter applies two orders to both the upper and lower band edges.
    
    ## UltimateSmoother
    
    Like the band-pass filter, the UltimateSmoother is comprised of two component filters. Smoothing filters always involve lag in their output, and lag is to be avoided if possible. From my analog filter design experience, I know that lower-frequency filters require larger inductors and capacitors, and the lag results from the increased energy required to build up the electric and magnetic fields in these components. Think in terms of big woofer speakers for low-frequency sound and tiny tweeters that produce high-frequency sound. That concept is lost with digital filters, where the filters are just code. But the principle is the same. You know a moving average becomes smoother the longer you make the average. That is the same thing as putting more energy into the filter. You also know that longer moving averages have more lag.
    
    The UltimateSmoother conceptually has zero lag in the pass band and has minimum lag in the transition band because only a high-frequency filter is involved. The idea of the UltimateSmoother is described with reference to the schematic in Figure 3.
    
    ![Figure 3: Derivation of the UltimateSmoother](assets/figure-03.png)
    **FIGURE 3: DERIVATION OF THE ULTIMATESMOOTHER.** The UltimateSmoother is constructed by subtracting the high-pass filter response (blue) from the input data (black). The resulting filter response is shown in red.
    
    The input data is mathematically described as an all-pass filter, shown in black. The response of a high-pass filter is shown in blue. The UltimateSmoother response is a result of subtracting the high-pass response from the all-pass response, and is shown in red. At the very low frequencies, the high-pass filter has virtually no amplitude, and so the result of the subtraction is that the UltimateSmoother output is the same as the input data in terms of both amplitude and lag. On the other hand, the response of the high-pass filter is almost the same as the input data and therefore the filtering is accomplished by cancellation.
    
    > The UltimateSmoother can be applied to any input data, including other indicators.
    
    For the mathematically inclined, the subtraction of the high-pass filter from the all-pass filter transfer function is described in terms of z transforms as:
    
    $$\text{Transfer} = 1 - \frac{c_1 \times (1 - 2 \times z^{-1} + z^{-2})}{1 - c_2 \times z^{-1} - c_3 \times z^{-2}}$$
    
    Putting over a common denominator, the transfer function in closed form is:
    
    $$\text{Transfer} = \frac{(1 - c_1) + (2 c_1 - c_2) \times z^{-1} - (c_1 + c_3) \times z^{-2}}{1 - c_2 \times z^{-1} - c_3 \times z^{-2}}$$
    
    This transfer function is translated to EasyLanguage code in the sidebar "UltimateSmoother Function, In EasyLanguage" which shows the UltimateSmoother written as a function.
    
    Writing the EasyLanguage code for an UltimateSmoother filter is simple, as shown in the sidebar, "UltimateSmoother Example Filter."
    
    The UltimateSmoother example is plotted in Figure 4. The amazing feature of the UltimateSmoother is that it has zero lag in the pass band. The lack of lag in Figure 4 can be compared to the lag of a SuperSmoother and EMA in Figure 1. In all cases, the critical period was set to 20 bars. The UltimateSmoother can be applied to any input data, including other indicators.
    
    ![Figure 4: UltimateSmoother](assets/figure-04.png)
    **FIGURE 4: ULTIMATESMOOTHER.** The UltimateSmoother has zero lag in the pass band.
    
    ## Conclusions
    
    1. The UltimateSmoother has zero lag in the passband.
    2. The UltimateSmoother is created by subtracting the response of a high-pass filter from the input data.
    3. The UltimateSmoother output is not quite as smooth as that of the SuperSmoother because filtering is accomplished by cancellation. Amplitude and phase response of the high-pass filter in its pass band is not exactly the same as that of the input data.
    4. The SuperSmoother is recommended for use instead of an EMA. In most cases, it can also be used instead of a simple moving average.
    5. The best band-pass filter is created by the serial filtering of a high-pass filter and a SuperSmoother.
    6. Band-pass filters should have a bandwidth exceeding an octave.
    7. Code for the UltimateSmoother, SuperSmoother, and high-pass filter are provided as functions so they can be called as easily as a moving average.
    8. The critical period is the defining parameter for filters. The critical period describes the period that separates the pass band from the stop band.
    
    ## SuperSmoother Function, In EasyLanguage
    
    figure-01.png
    figure-02.png
    figure-03.png
    figure-04.png
    21:    UltimateSmoother,
    22:    UltimateSmootherOutput,
    23:    UltimateSmootherParams,
    26:    ultimateSmootherMnemonic,
    27:} from './ultimate-smoother';
    34:    readonly params: UltimateSmootherParams;
    39:    { name: 'P1', params: { period: 1 }, expected: testdata.expectedP1 },
    40:    { name: 'P2', params: { period: 2 }, expected: testdata.expectedP2 },
    41:    { name: 'P3', params: { period: 3 }, expected: testdata.expectedP3 },
    42:    { name: 'P5', params: { period: 5 }, expected: testdata.expectedP5 },
    43:    { name: 'P8', params: { period: 8 }, expected: testdata.expectedP8 },
    44:    { name: 'P10_5', params: { period: 10.5 }, expected: testdata.expectedP10_5 },
    45:    { name: 'P15', params: { period: 15 }, expected: testdata.expectedP15 },
    46:    { name: 'P20', params: { period: 20 }, expected: testdata.expectedP20 },
    47:    { name: 'P30', params: { period: 30 }, expected: testdata.expectedP30 },
    48:    { name: 'P40', params: { period: 40 }, expected: testdata.expectedP40 },
    49:    { name: 'P60', params: { period: 60 }, expected: testdata.expectedP60 },
    50:    { name: 'P252', params: { period: 252 }, expected: testdata.expectedP252 },
    67:describe('UltimateSmoother', () => {
    72:            const indicator = new UltimateSmoother(rc.params);
    74:            expect(indicator.isPrimed()).toBeFalse();
    80:                expect(indicator.isPrimed()).withContext(`${rc.name}[${barIndex}] primed`).toBeTrue();
    98:        expect(ultimateSmootherMnemonic(defaultParams())).toBe('ulsm(20)');
    100:            ultimateSmootherMnemonic({
    101:                period: 20,
    107:        expect(ultimateSmootherMnemonic({ period: 10.5 })).toBe('ulsm(10.5)');
    108:        expect(ultimateSmootherMnemonic({ period: 15, barComponent: BarComponent.Median })).toBe(
    111:        expect(ultimateSmootherMnemonic({ period: 15, quoteComponent: QuoteComponent.Bid })).toBe(
    ✓ • 0ms

## Activity

    $ rg -n '20\.0|isnan|is_nan|isfinite|is_finite|is_infinite|isinf|PASSTHROUGH|candidate|samples_seen (>=|<)|angle =|period <|period >=' py/indicators/john_ehlers/ultimate_smoother/{params,ultimate_smoother}.py rs/src/indicators/john_ehlers/ultimate_smoother/ultimate_smoother.rs | cut -d/ -f5- | head -68; rg -n -A28 '^## UltimateSmoother Function' ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/content.md; head -15 ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/mesa/content.md; rg -n 'bar_index|CurrentBar|1\.414|3\.14159' ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/tips/{tradestation-ultimate-smoother-function.els,tradingview-ultimate-smoother.pine,ninja-trader/UltimateSmoother.cs} | cut -d/ -f7-; cat notes/indicators/shared/skills/indicator-description/references/step-response.md; ls notes/indicators/shared/data/; rg -n 'angle|sqrt|PI|c1|c2|c3|Math.exp' ts/indicators/john-ehlers/super-smoother/super-smoother.ts
    ultimate_smoother/ultimate_smoother.rs:24:const PASSTHROUGH_COUNT: usize = 3;
    ultimate_smoother/ultimate_smoother.rs:61:            period: 20.0,
    ultimate_smoother/ultimate_smoother.rs:118:        if !params.period.is_finite() || params.period < MIN_PERIOD {
    ultimate_smoother/ultimate_smoother.rs:125:        let angle = 2.0_f64.sqrt() * PI / params.period;
    ultimate_smoother/ultimate_smoother.rs:229:        if sample.is_infinite() {
    ultimate_smoother/ultimate_smoother.rs:232:        if sample.is_nan() {
    ultimate_smoother/ultimate_smoother.rs:236:        let candidate = if self.samples_seen < PASSTHROUGH_COUNT {
    ultimate_smoother/ultimate_smoother.rs:246:        if !candidate.is_finite() {
    ultimate_smoother/ultimate_smoother.rs:253:        self.output_1 = candidate;
    ultimate_smoother/ultimate_smoother.rs:255:        self.current_value = candidate;
    ultimate_smoother/ultimate_smoother.rs:257:        Ok(candidate)
    ultimate_smoother/ultimate_smoother.rs:268:        self.samples_seen >= 1
    ultimate_smoother/ultimate_smoother.rs:316:        if expected.is_nan() {
    ultimate_smoother/ultimate_smoother.rs:317:            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
    ultimate_smoother/ultimate_smoother.rs:320:                actual.is_finite() && (actual - expected).abs() <= tolerance,
    ultimate_smoother/ultimate_smoother.rs:340:            ("p20", 20.0, fixtures::expected_p20),
    ultimate_smoother/ultimate_smoother.rs:358:            assert!(indicator.value().is_nan());
    ultimate_smoother/ultimate_smoother.rs:364:                if bar_index < PASSTHROUGH_COUNT {
    ultimate_smoother/ultimate_smoother.rs:489:            period: 20.0,
    ultimate_smoother/ultimate_smoother.rs:495:            period: 20.0,
    ultimate_smoother/ultimate_smoother.rs:500:            period: 20.0,
    ultimate_smoother/ultimate_smoother.rs:506:            period: 20.0,
    ultimate_smoother/ultimate_smoother.rs:554:        for period_value in [1.0, 2.0, 3.0, 5.0, 8.0, 10.5, 15.0, 20.0, 30.0, 40.0, 60.0, 252.0] {
    ultimate_smoother/ultimate_smoother.rs:578:                assert!(nan_out.is_nan());
    ultimate_smoother/ultimate_smoother.rs:607:        assert!(subject.value().is_nan());
    ultimate_smoother.py:42:PASSTHROUGH_COUNT: int = 3
    ultimate_smoother.py:62:    if not math.isfinite(numeric) or numeric < minimum:
    ultimate_smoother.py:74:    if math.isinf(numeric):
    ultimate_smoother.py:121:        angle = SQRT_TWO * PI / period
    ultimate_smoother.py:215:        return self._samples_seen >= 1
    ultimate_smoother.py:233:        if math.isnan(price):
    ultimate_smoother.py:236:        if self._samples_seen < PASSTHROUGH_COUNT:
    ultimate_smoother.py:237:            candidate = price
    ultimate_smoother.py:239:            candidate = (
    ultimate_smoother.py:247:        if not math.isfinite(candidate):
    ultimate_smoother.py:253:        self._output1 = candidate
    ultimate_smoother.py:255:        self._current_value = candidate
    ultimate_smoother.py:256:        return candidate
    params.py:18:    period: float = 20.0
    params.py:21:    Must be a finite real number >= 1.0. Fractional values are supported. The default value is 20.0.
    198:## UltimateSmoother Function, In EasyLanguage
    199-
    200-```easylanguage
    201-{
    202-    UltimateSmoother Function
    203-    (C) 2004-2024 John F. Ehlers
    204-}
    205-Inputs:
    206-    Price(numericseries),
    207-    Period(numericsimple);
    208-
    209-Vars:
    210-    a1(0),
    211-    b1(0),
    212-    c1(0),
    213-    c2(0),
    214-    c3(0),
    215-    US(0);
    216-
    217-a1 = expvalue(-1.414*3.14159 / Period);
    218-b1 = 2*a1*Cosine(1.414*180 / Period);
    219-c2 = b1;
    220-c3 = -a1*a1;
    221-c1 = (1 + c2 - c3) / 4;
    222-
    223-If CurrentBar >= 4 Then US = (1 - c1)*Price + (2*c1 -
    224-    c2)*Price[1] - (c1 + c3)*Price[2] + c2*US[1] + c3*US[2];
    225-If CurrentBar < 4 Then US = Price;
    226-$UltimateSmoother = US;
    # The Ultimate Smoother
    
    **By John Ehlers**
    
    - **Downloaded from:** [Mesa Software — UltimateSmoother](https://www.mesasoftware.com/papers/UltimateSmoother.pdf)
    
    ---
    
    A smoother is a Low Pass filter that passes the low frequency components of the input data spectrum essentially unchanged and rejects or attenuates the high frequency components in the data. This rejection of the high frequency components produces an output waveform that is smoother than the input waveform. Early in my engineering career I designed filters using real inductors and real capacitors. This experience enabled me to invent the SuperSmoother[^1][^2] as well as the UltimateSmoother described later in this article.
    
    ## SuperSmoother
    
    The SuperSmoother digital filter was translated from an analog filter having a maximally flat Butterworth low pass response with a reduced lag. The EasyLanguage code for the SuperSmoother is repeated in Code Listing 1. Here, it is written as a function so that it can be used in indicators and strategies as easily as a moving average.
    
    The SuperSmoother is a second order IIR (acronym for Infinite Impulse Response) filter, meaning that it uses two previous calculations of the filter output in the current calculation of the filter response. The defining parameter of the SuperSmoother is the critical period. Critical period is the wavelength that divides the pass band and the reject band. Conceptually, think of it being the wavelength where all longer wavelengths are passed unaffected to the output and all shorter wavelengths are completely rejected at the output. Actually, there is a more gradual transition from the pass band to the stop band. The sharpness of this transition, to a greater degree, depends on the order of the IIR filter. For brevity, critical period is the input "Period" in Code Listing 1.
    tips/ninja-trader/UltimateSmoother.cs:48:                // a1 = expvalue(-1.414*3.14159 / Period);
    tips/ninja-trader/UltimateSmoother.cs:49:                a1    = Math.Exp(-1.414 * Math.PI / Period);
    tips/ninja-trader/UltimateSmoother.cs:50:                // b1 = 2*a1*Cosine(1.414*180 / Period);
    tips/ninja-trader/UltimateSmoother.cs:51:                b1    = 2 * a1 * Math.Cos(1.414 * Math.PI / Period); // Math.PI is used instead of 180 at the direction of the author
    tips/ninja-trader/UltimateSmoother.cs:63:            if (CurrentBar >= 4)
    tips/tradingview-ultimate-smoother.pine:28:    float a1 = math.exp(-1.414 * math.pi / period)
    tips/tradingview-ultimate-smoother.pine:29:    float c2 = 2.0 * a1 * math.cos(1.414 * math.pi / period)
    tips/tradingview-ultimate-smoother.pine:33:    if bar_index >= 4
    tips/tradestation-ultimate-smoother-function.els:19:a1 = ExpValue(-1.414*3.14159 / Period);
    tips/tradestation-ultimate-smoother-function.els:20:b1 = 2 * a1 * Cosine(1.414*180 / Period);
    tips/tradestation-ultimate-smoother-function.els:25:if CurrentBar >= 4 then
    tips/tradestation-ultimate-smoother-function.els:29:if CurrentBar < 4 then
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
    ant-settings.json
    ant.csv
    10:    const smootherAngle = (Math.SQRT2 * Math.PI) / period;
    11:    const a1 = Math.exp(-smootherAngle);
    12:    const c2 = 2 * a1 * Math.cos(smootherAngle);
    13:    const c3 = -a1 * a1;
    14:    return [1 - c2 - c3, c2, c3];
    22:    private readonly c1: number;
    23:    private readonly c2: number;
    24:    private readonly c3: number;
    54:        [this.c1, this.c2, this.c3] = smootherCoefficients(shortest);
    103:        const output = (this.c1 * (sample + this.input1)) / 2 + this.c2 * this.output1 + this.c3 * this.output2;
    ✓ • 0ms

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html

## Activity

    Searched the web for Ehlers The Ultimate Smoother April 2024 site:traders.com

## Activity

    Searched the web for "42:04" "The Ultimate Smoother" Ehlers site:shop.traders.com OR site:store.traders.com

## Reasoning

I'm quickly checking the math for my predictions. I need to ensure everything makes sense in my plan without trying any experiments beyond just verifying calculations manually.

## Assistant

I found a startup issue in the frequency tool. I’ll check how to measure the filter after initialization.

## Activity

    $ head -18 notes/indicators/shared/skills/indicator-description/references/{frequency-response,illustration-planning}.md; head -40 notes/indicators/shared/skills/indicator-description/templates/run.sh; sed -n '70,116p' ts/indicators/john-ehlers/super-smoother/super-smoother.ts; sed -n '250,254p' readme/indicators/john-ehlers/ultimate-smoother/description.md; rg -n 'passthroughCount|defaultPeriod|Period:' go/indicators/johnehlers/ultimatesmoother/{params,ultimatesmoother}.go; head -3 notes/indicators/shared/data/ant.csv; tail -3 notes/indicators/shared/data/ant.csv; python3 -B -c 'import math
        for period in (10, 20, 40):
            angle = math.sqrt(2)*math.pi/period
            radius = math.exp(-angle)
            coeff = (1+2*radius*math.cos(angle)+radius**2)/4
            print(period, 100+10*(1-coeff))'; git status --short
    ==> notes/indicators/shared/skills/indicator-description/references/frequency-response.md <==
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
    
    ==> notes/indicators/shared/skills/indicator-description/references/illustration-planning.md <==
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
            return this.warmupCount;
        }
    
        /** Returns the latest calculated scalar value (NaN before priming). */
        public value(): number {
            return this.currentValue;
        }
    
        /** Describes the output data of the indicator. */
        public metadata(): IndicatorMetadata {
            return buildMetadata(IndicatorIdentifier.SuperSmoother, this.mnemonic, this.description, [
                { mnemonic: this.mnemonic, description: this.description },
            ]);
        }
    
        /** Consumes one scalar sample and returns the current SuperSmoother value. */
        public update(sample: number): number {
            if (typeof sample !== 'number') {
                throw new Error('sample must be finite or NaN');
            }
            if (Number.isNaN(sample)) {
                return Number.NaN;
            }
            if (!Number.isFinite(sample)) {
                throw new Error('sample must be finite or NaN');
            }
    
            if (this.count === 0) {
                this.input1 = sample;
                this.output1 = sample;
                this.output2 = sample;
            }
    
            const output = (this.c1 * (sample + this.input1)) / 2 + this.c2 * this.output1 + this.c3 * this.output2;
            this.input1 = sample;
            this.output2 = this.output1;
            this.output1 = output;
            this.count += 1;
    
            if (this.count > this.warmupCount) {
                this.primed = true;
                this.currentValue = output;
                return output;
            }
            return Number.NaN;
        }
    }
    |---|---|---:|---|---|
    | `period` | `P` | 20.0 | Finite real number at least 1.0 | Critical-period coefficient setting, in bars. Fractional values are supported. |
    
    The article's example and most platform defaults use 20. The supplied NinjaTrader UI permits values from 1 upward; this master adopts that minimum. Period 1 is an algebraic boundary case below the two-bar Nyquist wavelength, not a suggested market-analysis setting. Practical critical periods of several bars or more provide more interpretable lowpass behavior. The selected fixtures include period 10.5 to catch accidental integer truncation.
    
    go/indicators/johnehlers/ultimatesmoother/ultimatesmoother.go:17:    passthroughCount = 3
    go/indicators/johnehlers/ultimatesmoother/ultimatesmoother.go:221:    if s.samplesSeen < passthroughCount {
    go/indicators/johnehlers/ultimatesmoother/params.go:37:        Period: 20.0,
    2026-11-24 04:00;85.11;81518.42554499999
    2026-11-24 04:01;84.93;156138.434709
    2026-11-24 04:02;84.75;5672.846378
    2026-12-11 19:57;121.2487;915.298
    2026-12-11 19:58;121.2894;1262.1387809999999
    2026-12-11 19:59;121.3093;2900.893002
    10 103.57678349681565
    20 101.99118821291412
    40 101.05120075015046
    ✓ • 5ms

## Reasoning

I'm considering how to plan effectively by selecting specific market windows based on observations. It might help to check the volume dates and frequency syntax for a clearer strategy.

## Activity

    $ awk -F';' '$1 ~ /^2026-12-11 (09|1[0-6]):(00|15|30|45)$/ {print $1,$2}' notes/indicators/shared/data/ant.csv; rg -n 'bar_index|CurrentBar|1\.414|3\.14159' ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/tips/{tradestation-ultimate-smoother-function.els,tradingview-ultimate-smoother.pine,ninja-trader/UltimateSmoother.cs} | cut -d/ -f7-; rg -n 'Code Listing [56]|CODE LISTING [56]' ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/mesa/content.md; cat notes/indicators/shared/make-fres.sh | head -90; rg -n 'warmupCount' ts/indicators/john-ehlers/super-smoother/super-smoother.ts; rg -n 'ultimateSmoother|UltimateSmoother' ts/indicators/{factory,core} -g '!*.spec.ts' | head -15
    2026-12-11 09:00 117.8
    2026-12-11 09:15 118.16
    2026-12-11 09:30 119.42
    2026-12-11 09:45 115.735
    2026-12-11 10:00 117.48
    2026-12-11 10:15 118.66
    2026-12-11 10:30 119.925
    2026-12-11 10:45 119.775
    2026-12-11 11:00 119.64
    2026-12-11 11:15 118.825
    2026-12-11 11:30 119.255
    2026-12-11 11:45 117.48
    2026-12-11 12:00 117.7121
    2026-12-11 12:15 118.465
    2026-12-11 12:30 117.73
    2026-12-11 12:45 117.88
    2026-12-11 13:00 117.4973
    2026-12-11 13:15 117.88
    2026-12-11 13:30 118.595
    2026-12-11 13:45 119.27
    2026-12-11 14:00 119.29
    2026-12-11 14:15 119.48
    2026-12-11 14:30 119.82
    2026-12-11 14:45 120.835
    2026-12-11 15:00 121.66
    2026-12-11 15:15 120.3716
    2026-12-11 15:30 119.64
    2026-12-11 15:45 120.95
    2026-12-11 16:00 121.5
    2026-12-11 16:15 121.2554
    2026-12-11 16:30 121.46
    2026-12-11 16:45 121.4912
    tips/ninja-trader/UltimateSmoother.cs:48:                // a1 = expvalue(-1.414*3.14159 / Period);
    tips/ninja-trader/UltimateSmoother.cs:49:                a1    = Math.Exp(-1.414 * Math.PI / Period);
    tips/ninja-trader/UltimateSmoother.cs:50:                // b1 = 2*a1*Cosine(1.414*180 / Period);
    tips/ninja-trader/UltimateSmoother.cs:51:                b1    = 2 * a1 * Math.Cos(1.414 * Math.PI / Period); // Math.PI is used instead of 180 at the direction of the author
    tips/ninja-trader/UltimateSmoother.cs:63:            if (CurrentBar >= 4)
    tips/tradingview-ultimate-smoother.pine:28:    float a1 = math.exp(-1.414 * math.pi / period)
    tips/tradingview-ultimate-smoother.pine:29:    float c2 = 2.0 * a1 * math.cos(1.414 * math.pi / period)
    tips/tradingview-ultimate-smoother.pine:33:    if bar_index >= 4
    tips/tradestation-ultimate-smoother-function.els:19:a1 = ExpValue(-1.414*3.14159 / Period);
    tips/tradestation-ultimate-smoother-function.els:20:b1 = 2 * a1 * Cosine(1.414*180 / Period);
    tips/tradestation-ultimate-smoother-function.els:25:if CurrentBar >= 4 then
    tips/tradestation-ultimate-smoother-function.els:29:if CurrentBar < 4 then
    70:This transfer function is translated to EasyLanguage code in Code Listing 5. Code Listing 5 is the Ultimate Smoother written as a function.
    72:Writing the EasyLanguage Code for an UltimateSmoother filter is simple, as shown in Code Listing 6. The UltimateSmoother example is plotted in Figure 4. The amazing feature of the UltimateSmoother is that it has zero lag in the Pass Band. The lack of lag in Figure 4 can be compared to the lag of a SuperSmoother and EMA in Figure 1. In all cases the critical period was set to 20 bars. The UltimateSmoother can be applied to any input data, including other indicators.
    190:## Code Listing 5. EasyLanguage Function for the UltimateSmoother
    222:## Code Listing 6. UltimateSmoother Example Filter
    #!/usr/bin/env bash
    set -euo pipefail
    
    shared=$(cd "$(dirname "$0")" && pwd)
    assets=${1:?expected assets directory}
    name=${2:?expected settings basename}
    binary=${IFRES:-"$shared/../../../go/ifres"}
    tmp=$(mktemp -d)
    trap 'rm -f "$tmp/chart-data.json" "$tmp/chart-layout.json"; rmdir "$tmp"' EXIT
    "$binary" "$assets/$name.json" "$tmp/chart"
    node "$shared/make-fres.cjs" "$tmp/chart-data.json" "$tmp/chart-layout.json" "$assets/$name.html"
    21:    private readonly warmupCount = 2;
    70:        return this.warmupCount;
    109:        if (this.count > this.warmupCount) {
    ts/indicators/core/indicator-identifier.ts:211:    UltimateSmoother = 152,
    ts/indicators/factory/factory.ts:173:import { UltimateSmoother } from '../john-ehlers/ultimate-smoother/ultimate-smoother.js';
    ts/indicators/factory/factory.ts:689:        case IndicatorIdentifier.UltimateSmoother:
    ts/indicators/factory/factory.ts:690:            if (isEmpty(p)) return UltimateSmoother.default();
    ts/indicators/factory/factory.ts:691:            return UltimateSmoother.fromParams(p as any);
    ts/indicators/core/descriptors.ts:245:  [IndicatorIdentifier.UltimateSmoother, desc(IndicatorIdentifier.UltimateSmoother, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    ✓ • 0ms

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html

## Activity

    Searched the web for "The Ultimate Smoother" "April 2024" Ehlers Traders Tips site:traders.com

## Activity

    Searched for 'Code Listing 5' in https://www.mesasoftware.com/papers/UltimateSmoother.pdf

## Assistant

# Proposed entry: Ultimate Smoother (ULSM)

**Destination:** `notes/indicators/john-ehlers/ultimate-smoother/`  
**Source:** `readme/indicators/john-ehlers/ultimate-smoother/description.md`  
**Factory identifier:** `ultimateSmoother`

I've read the description skill, its supporting editorial guidelines, the supplied research document, the original article transcription, and the implementations in all five languages.

The destination does not yet exist. This will be a new encyclopedia entry, preserving the supplied research document.

## 1. Definition

The Ultimate Smoother is a causal, second-order infinite impulse response (IIR) low-pass filter developed by John F. Ehlers. It estimates the underlying level of a scalar time series by subtracting a high-pass-filtered component from the original input.

The central theme of the entry will be **smoothing through cancellation rather than averaging**, and the consequences of that distinction for lag, attenuation, overshoot and interpretation.

The output retains the input's units and requires no future observations.

## 2. History and development

Establish the relationship between the Ultimate Smoother and Ehlers' earlier filtering work.

- **2004 —** *Cybernetic Analysis for Stocks and Futures*. Historical background on digital filtering and the Super Smoother.
- **2014 —** *Predictive And Successful Indicators*. Earlier treatment of smoothing and aliasing noise.
- **2024 —** *The Ultimate Smoother*, published in the April issue of *Technical Analysis of Stocks & Commodities*, volume 42, issue 4.
- **2024 —** Accompanying platform implementations in April's *Traders' Tips*.

The author's Mesa paper provides the high-pass construction, transfer functions, EasyLanguage implementation and comparison with the Super Smoother. Its Figures 3–4 and Code Listings 5–6 are particularly relevant. ([mesasoftware.com](https://www.mesasoftware.com/papers/UltimateSmoother.pdf))

Distinguish the original publication from subsequent implementations and avoid attributing earlier mathematical techniques exclusively to Ehlers.

Include publication covers only when the correct editions and reuse permissions can be established.

## 3. Purpose and trading applications

Explain what a trader can investigate with the smoother:

- Estimating the direction and level of a developing trend.
- Suppressing short-period price fluctuations while retaining slower movements.
- Recognizing changes in the slope of a smoothed price series.
- Comparing price with a low-lag reference line.
- Smoothing another indicator rather than price itself.

Use the market study to contrast a sustained directional movement with an abrupt reversal.

The counterexample will examine whether a smoothed line can continue moving beyond a price extremum or suggest persistence after the underlying movement has reversed.

Distinguish descriptive applications from evidence of predictive accuracy or profitability.

## 4. Intuition

### 4.1. Stored energy and filter memory

Introduce Ehlers' physical motivation through inductors, capacitors and damped electrical systems.

Explain how stored energy in a physical filter corresponds, by analogy, to retained output history in a recursive digital filter.

Introduce the distinction between the memory of the measuring instrument and the behavior of the measured market.

### 4.2. Cancellation instead of averaging

Explain the construction using two parallel signal paths:

- An unchanged input path.
- A high-pass path estimating rapid fluctuations.

Subtracting the second from the first produces the smoothed output.

An original conceptual diagram, `assets/highpass-cancellation.svg`, will illustrate the construction, including the subtraction signs and the behavior of slow and fast components.

### 4.3. The meaning of zero lag

Address the author's zero-lag characterization directly. ([mesasoftware.com](https://www.mesasoftware.com/papers/UltimateSmoother.pdf))

Distinguish:

- Exact preservation of a constant.
- Exact preservation of a correctly initialized linear ramp.
- Zero limiting group delay at zero frequency.
- Frequency-dependent delay for finite-period oscillations.
- The transient response to an unexpected reversal.

The important conceptual distinction is that **removing delay for particular classes of signals does not provide information about future prices**.

## 5. Parameters

| Parameter | Meaning | Default | Valid domain |
|---|---|---:|---|
| `period` | Critical period, \(P\), in samples | 20 | Finite real number ≥ 1 |
| `barComponent` | Input component of a bar | Close | Supported bar components |
| `quoteComponent` | Input component of a quote | Mid | Supported quote components |
| `tradeComponent` | Input component of a trade | Price | Supported trade components |

Use **10, 20 and 40** as the principal experimental settings.

Explain that the critical period is neither a rolling window length nor a required number of observations before output becomes available.

Discuss fractional periods, the mathematical boundary at \(P=1\), the two-sample Nyquist wavelength and the increasing persistence of the filter state at larger periods.

Use \(P=10.5\) as a numerical validation case.

## 6. Mathematical formulation

### 6.1. Coefficients

Introduce the angular parameter and damping factor:

\[
\theta=\frac{\sqrt{2}\pi}{P},
\qquad
a_1=e^{-\theta}.
\]

Then derive

\[
c_2=2a_1\cos\theta,\qquad
c_3=-a_1^2,\qquad
c_1=\frac{1+c_2-c_3}{4}.
\]

Explain why the library uses full-precision mathematical constants rather than the printed decimal approximations in the original listing.

### 6.2. The complementary high-pass filter

Starting with the second difference of the input, establish

\[
h_t=c_1(x_t-2x_{t-1}+x_{t-2})
+c_2h_{t-1}+c_3h_{t-2}.
\]

Explain why the second difference vanishes for both constant and linear inputs.

### 6.3. Derivation of the Ultimate Smoother

Begin with the defining identity

\[
y_t=x_t-h_t.
\]

Substitute \(h_{t-k}=x_{t-k}-y_{t-k}\) and collect terms to obtain the implemented recurrence:

\[
\boxed{
\begin{aligned}
y_t={}&(1-c_1)x_t+(2c_1-c_2)x_{t-1}\\
&-(c_1+c_3)x_{t-2}\\
&+c_2y_{t-1}+c_3y_{t-2}.
\end{aligned}
}
\]

Emphasize the distinction between previous raw inputs and previous filtered outputs.

### 6.4. Initialization and exceptional inputs

Document the behavior of the actual library:

- The first three accepted inputs pass through unchanged.
- Recursive calculation begins with the fourth accepted input.
- The first accepted input produces a valid output immediately.
- Missing `NaN` observations return `NaN` without advancing the state.
- Infinite inputs and arithmetic overflow are rejected without committing state.
- Reset restores the original initialization conditions.

**An important source discrepancy:** the supplied research prototype rejects `NaN`, whereas the production implementations treat it as a missing observation. The entry will describe the production behavior and identify this difference.

Also explain the four-observation startup used by the published TradingView implementation, resulting from its zero-based indexing. ([traders.com](https://traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html))

### 6.5. Worked numerical example

Use the first observations of the shared 252-close fixture with \(P=20\).

Show coefficient calculation, the three pass-through observations and the first two recursive calculations. Verify the results against the production implementation rather than merely reproducing the supplied table.

### 6.6. Transfer function

Derive

\[
H_{\mathrm{US}}(z)=
1-\frac{c_1(1-z^{-1})^2}
{1-c_2z^{-1}-c_3z^{-2}}.
\]

Use this expression to establish:

- Unity gain at zero frequency.
- Complete cancellation at Nyquist.
- Preservation of a linear ramp.
- Stability of the damped poles.
- The distinction between low-frequency delay and general phase delay.

Retain the essential results in the main text and move the longer derivations into appendices.

## 7. Proposed figure inventory

### Market studies

Use the existing shared ANT one-minute trade dataset, with its configured warmup history and the selected interval of **11 December 2026, 09:15–16:15**, in the dataset's local time.

| Asset | Purpose | Settings | Prediction and check |
|---|---|---|---|
| `s01` | Critical-period comparison | Price and ULSM(10, 20, 40) | Examine short-term fluctuations, turning points and tracking errors. |
| `s02` | Standard step response | ULSM(10, 20, 40) | Measure initial response, overshoot, ringing and settling time. |
| `s03` | Comparison with related smoothers | ULSM(20), Super Smoother(20), EMA with \(\alpha=0.15\) | Compare tracking and smoothness under identical market conditions. |
| `s04` | Comparative step response | Same three filters as `s03` | Separate response speed from overshoot and settling. |
| `s05` | Linear ramp and slope reversal | ULSM(10, 20, 40), deterministic piecewise-linear input | Verify ramp preservation and measure the transient following a reversal. |
| `fr01` | Frequency response | ULSM(10, 20, 40) | Examine gain, attenuation and wrapped phase. |
| `fr02` | Comparative frequency response | Same three filters as `s03` | Establish the attenuation and phase trade-offs behind their different behavior. |

The proposed EMA comparison follows Ehlers' published \(\alpha=3/P\) convention, rather than the conventional EMA span formula. ([mesasoftware.com](https://www.mesasoftware.com/papers/UltimateSmoother.pdf))

### Original explanatory illustrations

| Asset | Purpose |
|---|---|
| `highpass-cancellation.svg` | Illustrate the unchanged path, high-pass path and complementary subtraction. |
| `pole-zero-diagram.svg` | Show the poles and zeros for the default configuration, including Nyquist cancellation. |

All numerical charts will retain their settings, reproducible inputs, standalone interactive HTML and matching SVG exports.

## 8. Step response

Use the skill's standard step experiment:

\[
x_t=
\begin{cases}
100,&0\leq t<128,\\
110,&128\leq t<384.
\end{cases}
\]

The filter is initialized on the first plateau and is not reset at the transition.

For a settled input, the first changed output follows directly from the recurrence:

\[
y_{128}=100+10(1-c_1).
\]

The following are **analytical predictions**, not measurements from generated charts.

| Period | Predicted first output |
|---:|---:|
| 10 | 103.576783496816 |
| 20 | 101.991188212914 |
| 40 | 101.051200750150 |

Measure from the generated numerical arrays:

- Initial response and first crossing of the target.
- Maximum percentage overshoot and its sample offset.
- Subsequent excursions below the target.
- Settling time within a ±2% band of the step amplitude.
- Final steady-state error.

Explain how negative impulse-response contributions and damped recursive memory permit overshoot without implying instability.

## 9. Frequency response

Use a 1,024-sample impulse response, repeating the calculation at 2,048 samples to check convergence.

Display amplitude in decibels and phase in degrees against logarithmic cycle period, covering approximately 2–256 samples.

Investigate:

- Gain approaching unity at long periods.
- Possible amplification above unity in portions of the passband.
- The actual half-power frequency relative to the configured critical period.
- Attenuation of short-period movements.
- Phase and group delay near the transition region.
- The exact analytical zero at Nyquist.

### Important frequency-study consideration

I found a startup issue that affects the proposed experiment.

`go/cmd/ifres/main.go:172` detects warmup by checking when the indicator first becomes primed. The Ultimate Smoother becomes primed after one observation but continues passing inputs through unchanged for three observations.

Consequently, the standard frequency-response probe would inject its impulse during initialization rather than during normal recursive operation.

I propose to:

- Use an entry-local reproducible calculation that supplies at least three zero observations before the impulse.
- Verify its response against the analytical transfer function.
- Retain the standard frequency-chart presentation and export workflow.
- Leave the library and shared CLI implementations unchanged.

This prevents an initialization artifact from being presented as the filter's frequency response.

## 10. Interpretation and limitations

Reconcile the market, step, ramp and frequency experiments.

Cover the following distinctions:

- Low lag versus accurate prediction.
- Smoothness versus responsiveness.
- Ramp preservation versus reversal tracking.
- Overshoot versus genuine continuation of market movement.
- Critical period versus an exact half-power cutoff.
- Immediate output availability versus settled filter behavior.
- Suppression of high-frequency components versus recovery of information already lost through sampling.

Conclude with a comparison of the Ultimate Smoother, Super Smoother and EMA, based on the properties demonstrated rather than a universal ranking.

## 11. References and appendices

Use APA 7 citations, an alphabetized reference list and a matching `references.bib`.

Proposed appendices:

- **Appendix A — Transfer function, poles and zeros.** Algebraic derivation, stability and transient decay.
- **Appendix B — Constant and ramp preservation.** Double high-pass zero and limiting group delay.
- **Appendix C — Frequency-response calculation.** Analytical evaluation, impulse initialization, normalization and numerical verification.

## 12. Deliverables and verification

The approved entry will be written to:

```text
notes/indicators/john-ehlers/ultimate-smoother/
├── readme.md
├── references.bib
└── assets/
    ├── run.sh
    ├── highpass-cancellation.svg
    ├── pole-zero-diagram.svg
    ├── step-up.json
    ├── step-up.csv
    ├── ramp-reversal.json
    ├── ramp-reversal.csv
    ├── s01–s05.{json,html,svg}
    ├── fr01–fr02.{json,html,svg}
    └── frequency-response helper
```

Verification will include numerical fixture comparisons across the five implementations, independent mathematical checks, chart inspection, bibliography reconciliation and the skill's editorial quality review.

---

**Approval requested:** I recommend proceeding with these seven numerical studies, two original diagrams and three mathematical appendices, including the initialization-corrected frequency-response experiment.

No files or figures have been generated yet, in accordance with the skill's planning and approval requirement.

## Activity

    $ git status --short; rg --files --hidden notes readme -g AGENTS.md; cat notes/indicators/shared/skills/indicator-description/SKILL.md; ls -la notes/indicators/john-ehlers/ultimate-smoother/; wc -l readme/indicators/john-ehlers/ultimate-smoother/description.md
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.13-53-13.account_get-access-token.81.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.13-53-13.account_get-access-token.81.log'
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.13-53-14.version.202.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.13-53-14.version.202.log'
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
    ✗ (130) • 8m 44s

## User

please implement

## Assistant

I’ll check the chart tools and fixtures, then build the approved studies and entry.

## Activity

    $ git status --short; ls -la notes/indicators/shared; ls -l go/{istudy,ifres} ; ls notes/indicators/john-ehlers/super-smoother/assets; cat notes/indicators/shared/skills/indicator-description/references/indicator-study.md; cat notes/indicators/shared/skills/indicator-description/references/quality-review.md; which node go zig cargo chromium; ls -la /tmp | head -30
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
    drwxr-xr-x 4 dev dev   4096 Dec 30 20:23 skills
    -rw-r--r-- 1 dev dev  81452 Dec 25 21:50 synthetic-data.html
    -rwxr-xr-x 1 dev dev 8583204 Dec 29 21:48 go/ifres
    -rwxr-xr-x 1 dev dev 9593043 Dec 29 21:11 go/istudy
    filter-structure.svg
    fr01.html
    fr01.json
    fr01.svg
    fr02.html
    fr02.json
    fr02.svg
    nyquist-cancellation.svg
    run.sh
    s01.html
    s01.json
    s01.svg
    s02.html
    s02.json
    s02.svg
    step-up.csv
    step-up.json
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
    /home/dev/.nvm/versions/node/v26.13.0/bin/node
    /usr/local/bin/go
    /usr/local/bin/zig
    /home/dev/.cargo/bin/cargo
    total 2171712
    drwxrwxrwt 8853 nobody nogroup   593920 Dec 31 13:53 .
    drwxr-xr-x   34 nobody nogroup     4096 Dec 26 12:47 ..
    -rw-r--r--    1 dev    dev      8202200 Jun  2  2026 .3afd72fcef3f3fff-00000000.so
    -rw-r--r--    1 dev    dev      8202200 Jun  7  2026 .3afeff7ddf5f3ffb-00000000.so
    -rw-r--r--    1 dev    dev      8202200 Jun  7  2026 .3afeff7defff3ffe-00000000.so
    -rw-r--r--    1 dev    dev      8202200 Jun  7  2026 .3afeff7eef1b3ffa-00000000.so
    -rw-r--r--    1 dev    dev     10139328 Jul  6 18:59 .5bfffde4c997cdf6-00000000.so
    -rw-r--r--    1 dev    dev     10139328 Jun 30  2026 .5bfffdf569dff5f3-00000000.so
    -rw-r--r--    1 dev    dev     10139328 Jul  5 18:07 .5bfffdfb3bf7c7e2-00000000.so
    -rw-r--r--    1 dev    dev     10139328 Jun 13  2026 .5bfffdfef9dfe5c7-00000000.so
    -rw-r--r--    1 dev    dev     10139328 Jun 14  2026 .5bffffa01b9f57da-00000000.so
    -rw-r--r--    1 dev    dev     10139328 Jun 14  2026 .5bffffa19df775d7-00000000.so
    -rw-r--r--    1 dev    dev     10139328 Jul  5 17:52 .5bffffa3999fcdeb-00000000.so
    -rw-r--r--    1 dev    dev     10139328 Jul  7 11:25 .5bffffb0dd9ff7c7-00000000.so
    -rw-r--r--    1 dev    dev     10139328 Jul  5 17:35 .5bffffb849bff7c2-00000000.so
    -rw-r--r--    1 dev    dev     10139328 Jun 23  2026 .5bffffb9bbfff5df-00000000.so
    -rw-r--r--    1 dev    dev     10139328 Jul  5 17:44 .5bffffbd4dd7dff3-00000000.so
    -rw-r--r--    1 dev    dev     10139328 Jun 23  2026 .5bffffe26d9fd7e3-00000000.so
    -rw-r--r--    1 dev    dev     10139328 Jul  5 17:48 .5bffffecbbd755ee-00000000.so
    -rw-r--r--    1 dev    dev     10139328 Jun 14  2026 .5bfffff89fff6dc6-00000000.so
    -rw-r--r--    1 dev    dev     13622688 Jul  7 15:00 .79ec2befef3fefd5-00000000.so
    -rw-r--r--    1 dev    dev     13622688 Aug  3 12:27 .79ec6ecdfcbdefcd-00000000.so
    -rw-r--r--    1 dev    dev     13622688 Aug  3 12:34 .79ec6fedf4bdefef-00000000.so
    -rw-r--r--    1 dev    dev      8199928 Jun  1  2026 .79fcfc477bfbf2f1-00000000.so
    -rw-r--r--    1 dev    dev      8200120 May 20  2026 .79fdc77df99afffd-00000000.so
    -rw-r--r--    1 dev    dev      8199928 May 24  2026 .79feff6e9b7be639-00000000.so
    -rw-r--r--    1 dev    dev      8200120 May 24  2026 .79fff737b998f3dd-00000000.so
    -rw-r--r--    1 dev    dev      4699808 May 10  2026 .7bef4d8b97ffffbf-00000000.so
    -rw-r--r--    1 dev    dev      4699808 May 15  2026 .7befcfafddff7fbf-00000000.so
    ls: write error: Broken pipe
    ✓ • 20ms

## Activity

    $ cat notes/indicators/john-ehlers/super-smoother/assets/{s01,s02,fr02}.json; cat notes/indicators/shared/skills/indicator-description/scripts/export-svg.cjs | head -100; cat notes/indicators/shared/skills/indicator-description/templates/description.md; head -125 go/cmd/ifres/main.go; head -60 go/indicators/common/exponentialmovingaverage/params.go; head go/go.mod; cat ts/package.json | head -70; ls -la ~/.cache/ms-playwright; which google-chrome; cat notes/indicators/shared/skills/indicator-description/scripts/generate-synthetic.cjs | head -90
    {
        "description": "Super Smoother: three critical periods on ANT one-minute prices",
        "include": "../../../shared/data/ant-settings.json",
        "layout": {
            "linearView": "line", "interpolation": "linear", "timeTicksFormat": "%H:%M",
            "pricePaneHeight": 430, "volumeInPricePane": false
        },
        "indicators": [
            { "identifier": "superSmoother", "params": { "shortestCyclePeriod": 5 }, "outputs": { "0": { "color": "#ffb74d", "width": 1.8, "dash": "5,2" } } },
            { "identifier": "superSmoother", "params": { "shortestCyclePeriod": 10 }, "outputs": { "0": { "color": "#81c784", "width": 2.2 } } },
            { "identifier": "superSmoother", "params": { "shortestCyclePeriod": 20 }, "outputs": { "0": { "color": "#ce93d8", "width": 2, "dash": "10,3" } } }
        ]
    }
    {
        "description": "Super Smoother: a single change of level at sample 128",
        "data": { "file": "./step-up.csv", "type": "scalar", "key": "step", "mnemonic": "100 to 110", "delimiter": ";", "hasHeader": false },
        "layout": {
            "nav": true, "linearView": "line", "volumeInPricePane": false, "interpolation": "linear",
            "pricePaneHeight": 410, "margin": { "right": 36 }, "timeTicksFormat": "%b %d",
            "selection": { "from": "2025-06-13", "to": "2025-09-03" },
            "pricePane": { "annotations": [ { "type": "vline", "time": "2025-07-01", "color": "#adc1d4", "dash": "3,4", "width": 1.5 } ] }
        },
        "indicators": [
            { "identifier": "superSmoother", "params": { "shortestCyclePeriod": 5 }, "outputs": { "0": { "color": "#ffb74d", "width": 1.8, "dash": "5,2" } } },
            { "identifier": "superSmoother", "params": { "shortestCyclePeriod": 10 }, "outputs": { "0": { "color": "#81c784", "width": 2.2 } } },
            { "identifier": "superSmoother", "params": { "shortestCyclePeriod": 20 }, "outputs": { "0": { "color": "#ce93d8", "width": 2, "dash": "10,3" } } }
        ]
    }
    {
        "description": "SS(10), five-sample mean and exponential average matched to SS(10) at half power",
        "signalLength": 1024,
        "indicators": [
            { "key": "ss-10", "identifier": "superSmoother", "params": { "shortestCyclePeriod": 10 } },
            { "key": "sma-5", "identifier": "simpleMovingAverage", "params": { "length": 5 } },
            { "key": "ema", "identifier": "exponentialMovingAverage", "params": { "smoothingFactor": 0.45065543409703324 } }
        ],
        "layout": {
            "xMode": "period", "xScale": "log", "minPeriod": 2, "maxPeriod": 256,
            "interpolation": "linear", "legend": "shared",
            "lines": [
                { "series": "ss-10", "color": "#81c784", "width": 2.2 },
                { "series": "sma-5", "color": "#64b5f6", "width": 2, "dash": "5,2" },
                { "series": "ema", "color": "#ff8a80", "width": 2, "dash": "10,3", "mnemonic": "EMA (α = 0.450655)" }
            ],
            "charts": [
                { "title": "Amplitude relative to the first bin", "yMode": "amplitudeDb", "minDb": -95, "maxDb": 5 },
                { "title": "Wrapped phase (undefined at nulls)", "yMode": "phaseDeg", "minDeg": -180, "maxDeg": 180 }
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
    package main
    
    import (
        "bytes"
        "encoding/json"
        "fmt"
        "math"
        "os"
        "path/filepath"
        "strings"
    
        "zpano/cmd/internal/chart"
        "zpano/indicators/core"
        "zpano/indicators/core/frequencyresponse"
        "zpano/indicators/core/outputs/shape"
        "zpano/indicators/factory"
    )
    
    const (
        maxWarmup                   = 10000
        phaseDegreesUnwrappingLimit = 179.0
    )
    
    type settingsEntry struct {
        Key        string          `json:"key"`
        Identifier core.Identifier `json:"identifier"`
        Params     json.RawMessage `json:"params"`
    }
    
    type settings struct {
        Description  string          `json:"description"`
        SignalLength int             `json:"signalLength"`
        Indicators   []settingsEntry `json:"indicators"`
        Layout       json.RawMessage `json:"layout"`
    }
    
    func main() {
        if err := run(os.Args[1:]); err != nil {
            fmt.Fprintln(os.Stderr, "ifres:", err)
            os.Exit(1)
        }
    }
    
    func run(args []string) error {
        summary := len(args) > 0 && args[0] == "--summary"
        if summary {
            args = args[1:]
        }
        if len(args) < 1 || len(args) > 2 || (summary && len(args) != 1) {
            return fmt.Errorf("usage: ifres <settings.json> [output-prefix-or-dir] | ifres --summary <settings.json>")
        }
        raw, err := os.ReadFile(args[0])
        if err != nil {
            return err
        }
        cfg := settings{SignalLength: 1024, Layout: json.RawMessage("{}")}
        var target any = &cfg
        if bytes.HasPrefix(bytes.TrimSpace(raw), []byte("[")) {
            target = &cfg.Indicators
        }
        if err := json.Unmarshal(raw, target); err != nil {
            return err
        }
        if len(cfg.Indicators) == 0 || cfg.Layout[0] != '{' {
            return fmt.Errorf("expected a nonempty indicators array and an optional layout object")
        }
        if cfg.SignalLength < 4 || cfg.SignalLength&(cfg.SignalLength-1) != 0 {
            return fmt.Errorf("signalLength must be a power of two >= 4")
        }
        var series bytes.Buffer
        series.WriteByte('{')
        used := make(map[string]bool)
        var frequencies []float64
        for index, entry := range cfg.Indicators {
            if descriptor, ok := core.DescriptorOf(entry.Identifier); !ok || descriptor.InputRequirement != core.ScalarInput {
                return fmt.Errorf("indicators[%d]: expected a scalar-input indicator", index)
            }
            params := string(entry.Params)
            if params == "" {
                params = "{}"
            }
            if params[0] != '{' {
                return fmt.Errorf("indicators[%d].params must be an object", index)
            }
            probe, err := factory.New(entry.Identifier, params)
            if err != nil {
                return fmt.Errorf("indicators[%d]: %w", index, err)
            }
            updater, ok := probe.(frequencyresponse.Updater)
            outputs := probe.Metadata().Outputs
            if !ok || len(outputs) == 0 || outputs[0].Shape != shape.Scalar {
                return fmt.Errorf("%s requires a scalar update method", entry.Identifier)
            }
            warmup := detectWarmup(updater, probe)
            ind, err := factory.New(entry.Identifier, params)
            if err != nil {
                return err
            }
            response, err := frequencyresponse.Calculate(cfg.SignalLength, ind.(frequencyresponse.Updater), warmup, phaseDegreesUnwrappingLimit)
            if err != nil {
                return fmt.Errorf("%s: %w", entry.Identifier, err)
            }
            if summary {
                printFrequencyResponse(response, warmup)
                continue
            }
            frequencies = response.NormalizedFrequency
            key := strings.TrimSpace(entry.Key)
            if key == "" {
                key = chart.Slug(response.Label)
            }
            if key == "" {
                key = fmt.Sprintf("series-%d", index+1)
            }
            if index > 0 {
                series.WriteByte(',')
            }
            encoded, _ := json.Marshal(chart.UniqueKey(key, used))
            series.Write(encoded)
            series.WriteByte(':')
            if err := json.NewEncoder(&series).Encode(map[string]any{
                "mnemonic": response.Label, "warmup": warmup,
                "powerPercent": component(response.PowerPercent), "powerDecibel": component(response.PowerDecibel),
                "amplitudePercent": component(response.AmplitudePercent), "amplitudeDecibel": component(response.AmplitudeDecibel),
                "phaseDegrees": component(response.PhaseDegrees), "phaseDegreesUnwrapped": component(response.PhaseDegreesUnwrapped),
    package exponentialmovingaverage
    
    import "zpano/entities"
    
    // ExponentialMovingAverageLengthParams describes parameters to create an instance of the indicator
    // based on length.
    type ExponentialMovingAverageLengthParams struct {
        // Length is the length (the number of time periods, ℓ) of the moving window to calculate the average.
        //
        // The value should be greater than or equal to 1.
        Length int
    
        // FirstIsAverage indicates whether the very first exponential moving average value is
        // a simple average of the first 'period' (the most widely documented approach) or
        // the first input value (used in Metastock).
        FirstIsAverage bool
    
        // BarComponent indicates the component of a bar to use when updating the indicator with a bar sample.
        //
        // If zero, the default (BarClosePrice) is used and the component is not shown in the indicator mnemonic.
        BarComponent entities.BarComponent
    
        // QuoteComponent indicates the component of a quote to use when updating the indicator with a quote sample.
        //
        // If zero, the default (QuoteMidPrice) is used and the component is not shown in the indicator mnemonic.
        QuoteComponent entities.QuoteComponent
    
        // TradeComponent indicates the component of a trade to use when updating the indicator with a trade sample.
        //
        // If zero, the default (TradePrice) is used and the component is not shown in the indicator mnemonic.
        TradeComponent entities.TradeComponent
    }
    
    // ExponentialMovingAverageSmoothingFactorParams describes parameters to create an instance of the indicator
    // based on smoothing factor.
    type ExponentialMovingAverageSmoothingFactorParams struct {
        // SmoothingFactor is the smoothing factor, α in (0,1), of the exponential moving average.
        //
        // The equivalent length ℓ is:
        //    ℓ = 2/α - 1, 0<α≤1, 1≤ℓ.
        SmoothingFactor float64
    
        // FirstIsAverage indicates whether the very first exponential moving average value is
        // a simple average of the first 'period' (the most widely documented approach) or
        // the first input value (used in Metastock).
        FirstIsAverage bool
    
        // BarComponent indicates the component of a bar to use when updating the indicator with a bar sample.
        //
        // If zero, the default (BarClosePrice) is used and the component is not shown in the indicator mnemonic.
        BarComponent entities.BarComponent
    
        // QuoteComponent indicates the component of a quote to use when updating the indicator with a quote sample.
        //
        // If zero, the default (QuoteMidPrice) is used and the component is not shown in the indicator mnemonic.
        QuoteComponent entities.QuoteComponent
    
        // TradeComponent indicates the component of a trade to use when updating the indicator with a trade sample.
        //
        // If zero, the default (TradePrice) is used and the component is not shown in the indicator mnemonic.
    module zpano
    
    go 1.27.4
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
    total 24
    drwxr-xr-x  6 dev dev 4096 Jul 15 18:01 .
    drwxr-xr-x 24 dev dev 4096 Dec 14 13:59 ..
    drwxr-xr-x  2 dev dev 4096 Jul 15 18:00 .links
    drwxr-xr-x  3 dev dev 4096 Jul 15 18:01 chromium-1228
    drwxr-xr-x  3 dev dev 4096 Jul 15 18:01 chromium_headless_shell-1228
    drwxr-xr-x  2 dev dev 4096 Jul 15 18:01 ffmpeg-1011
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
    ✓ • 0ms

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/templates/description.md; tail -32 notes/indicators/shared/skills/indicator-description/scripts/export-svg.cjs; rg -n 'ramp|triangle|triangleWave|sawtooth' notes/indicators/shared/generators.js | head -48; cat notes/indicators/shared/make-fres.cjs; sed -n '106,164p' go/cmd/ifres/main.go; head -85 go/indicators/core/frequencyresponse/frequencyresponse.go; rg 'test "' zig/src/indicators/john_ehlers/ultimate_smoother/ultimate_smoother.zig; ls /tmp/*/node_modules/playwright/package.json; npm root -g; ls -d ts/node_modules; cat ts/jasmine.json; head -10 ts/indicators/john-ehlers/ultimate-smoother/testdata.ts; ls -lah ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/mesa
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
    21:    'sawtooth',
    744:    if (kind === 'sawtooth') {
    745:      const p = cfg.sawtooth || {};
    748:      const shape = SAWTOOTH_SHAPES.includes(p.sawtoothShape) ? p.sawtoothShape : 'linear';
    750:      const rampLen = waveformSamples;
    751:      const cycleLen = isBiDirectional ? 2 * rampLen : rampLen;
    753:      const logDenom = Math.log(rampLen);
    757:        if (shape === 'logarithmic') return Math.log(1 + (rampLen - 1) * u) / logDenom;
    769:            const u = pos < rampLen
    770:              ? pos / (rampLen - 1)
    771:              : (2 * rampLen - 1 - pos) / (rampLen - 1);
    777:      moniker = `${formatCompactNumber(minimalValue)} + ${formatCompactNumber(amplitude)}\u2219sawtooth(${shape}, L=${rampLen}${isBiDirectional ? ', bidir' : ''})`;
    1272:      sawtooth: {
    1275:        sawtoothShape: 'linear',
    1311:      case 'sawtooth': return 'Sawtooth';
    1344:      sawtooth: { ...def.sawtooth, ...((userCfg && userCfg.sawtooth) || {}) },
    const { mkdirSync, readFileSync, writeFileSync } = require('node:fs');
    const { dirname, join } = require('node:path');
    
    const args = process.argv.slice(2);
    if (args.length < 1 || args.length > 3) {
      throw new Error('Usage: node make-fres.cjs <fres-data.json> [fres-layout.json] [output.html]');
    }
    
    const dataPath = args[0];
    let layoutPath = null;
    let outputPath = 'fres.html';
    
    if (args.length === 2) {
      if (args[1].toLowerCase().endsWith('.json')) {
        layoutPath = args[1];
      } else {
        outputPath = args[1];
      }
    } else if (args.length === 3) {
      layoutPath = args[1];
      outputPath = args[2];
    }
    
    const inlineJson = filePath => JSON.stringify(JSON.parse(readFileSync(filePath, 'utf8')))
      .replaceAll('<', '\\u003c');
    
    const calls = [];
    if (layoutPath) {
      calls.push(`loadFile(${inlineJson(layoutPath)}, 'embedded layout');`);
    }
    calls.push(`loadFile(${inlineJson(dataPath)}, 'embedded data');`);
    
    const script = `<script>\n${calls.join('\n')}\n</script>`;
    
    const d3v7min = readFileSync(join(__dirname, './d3/d3.v7.min.js'), 'utf8')
      .replaceAll('</script', '<\\/script');
    
    const html = readFileSync(join(__dirname, 'indicator-fres.html'), 'utf8')
      .replace('<script src="./d3/d3.v7.min.js"></script>', () => `<script>\n${d3v7min}\n</script>`)
      .replace('</body>', () => `${script}\n</body>`);
    
    mkdirSync(dirname(outputPath), { recursive: true });
    writeFileSync(outputPath, html);
            }
            frequencies = response.NormalizedFrequency
            key := strings.TrimSpace(entry.Key)
            if key == "" {
                key = chart.Slug(response.Label)
            }
            if key == "" {
                key = fmt.Sprintf("series-%d", index+1)
            }
            if index > 0 {
                series.WriteByte(',')
            }
            encoded, _ := json.Marshal(chart.UniqueKey(key, used))
            series.Write(encoded)
            series.WriteByte(':')
            if err := json.NewEncoder(&series).Encode(map[string]any{
                "mnemonic": response.Label, "warmup": warmup,
                "powerPercent": component(response.PowerPercent), "powerDecibel": component(response.PowerDecibel),
                "amplitudePercent": component(response.AmplitudePercent), "amplitudeDecibel": component(response.AmplitudeDecibel),
                "phaseDegrees": component(response.PhaseDegrees), "phaseDegreesUnwrapped": component(response.PhaseDegreesUnwrapped),
            }); err != nil {
                return err
            }
        }
        if summary {
            return nil
        }
        series.WriteByte('}')
        data, err := json.Marshal(map[string]any{
            "description": cfg.Description, "signalLength": cfg.SignalLength,
            "frequencies": frequencies, "series": json.RawMessage(series.Bytes()),
        })
        if err != nil {
            return err
        }
        output := ""
        if len(args) == 2 {
            output = args[1]
        }
        dataPath, layoutPath := chart.OutputPaths(output, "fres")
        if err := os.MkdirAll(filepath.Dir(dataPath), 0o755); err != nil {
            return err
        }
        if err := os.WriteFile(dataPath, data, 0o644); err != nil {
            return err
        }
        return os.WriteFile(layoutPath, cfg.Layout, 0o644)
    }
    
    func finite(value float64) any {
        if math.IsNaN(value) || math.IsInf(value, 0) {
            return nil
        }
        return value
    }
    
    func component(source frequencyresponse.Component) map[string]any {
        values := make([]any, len(source.Data))
        for index, value := range source.Data {
    package frequencyresponse
    
    import (
        "fmt"
        "math"
    
        "zpano/indicators/core"
    )
    
    // Component contains a single calculated filter frequency response component data.
    type Component struct {
        Data []float64
        Min  float64
        Max  float64
    }
    
    func newComponent(length int) Component {
        return Component{
            Data: make([]float64, length),
            Min:  math.Inf(-1),
            Max:  math.Inf(1),
        }
    }
    
    // FrequencyResponse contains calculated filter frequency response data.
    //
    // All slices have the same spectrum length.
    type FrequencyResponse struct {
        // Label is the mnemonic of the filter used to calculate the frequency response.
        Label string
    
        // NormalizedFrequency is a frequency in units of cycles per 2 samples, 1 being the Nyquist frequency.
        NormalizedFrequency []float64
    
        // PowerPercent is spectrum power in percentages from a maximum value.
        PowerPercent Component
    
        // PowerDecibel is spectrum power in decibels.
        PowerDecibel Component
    
        // AmplitudePercent is spectrum amplitude in percentages from a maximum value.
        AmplitudePercent Component
    
        // AmplitudeDecibel is spectrum amplitude in decibels.
        AmplitudeDecibel Component
    
        // PhaseDegrees is phase in degrees in range [-180, 180].
        PhaseDegrees Component
    
        // PhaseDegreesUnwrapped is phase in degrees unwrapped.
        PhaseDegreesUnwrapped Component
    }
    
    // Updater describes a filter which frequency response is to be calculated.
    type Updater interface {
        Metadata() core.Metadata
        Update(sample float64) float64
    }
    
    // Calculate calculates a frequency response of a given impulse signal length
    // using the filter update function.
    //
    // The warm-up counter argument specifies how many times to update filter
    // with zero value before calculations.
    //
    // The phaseDegreesUnwrappingLimit controls the phase unwrapping threshold (use 179 as default).
    //
    // The impulse signal length should be an integer of a power of 2 and be greater than 4.
    // Realistic values are 512, 1024, 2048, 4096.
    func Calculate(signalLength int, filter Updater, warmup int, phaseDegreesUnwrappingLimit float64) (*FrequencyResponse, error) {
        if !isValidSignalLength(signalLength) {
            const format = "length should be power of 2 and not less than 4: %d"
            return nil, fmt.Errorf(format, signalLength)
        }
    
        spectrumLength := signalLength/2 - 1
    
        fr := &FrequencyResponse{
            Label:                 filter.Metadata().Mnemonic,
            NormalizedFrequency:   make([]float64, spectrumLength),
            PowerPercent:          newComponent(spectrumLength),
            PowerDecibel:          newComponent(spectrumLength),
            AmplitudePercent:      newComponent(spectrumLength),
            AmplitudeDecibel:      newComponent(spectrumLength),
            PhaseDegrees:          newComponent(spectrumLength),
    test "UltimateSmoother: matches all 12 reference cases across 252 bars" {
    test "UltimateSmoother: mnemonic, metadata, and descriptor" {
    test "UltimateSmoother: entity adapters and vtable match scalar stream" {
    test "UltimateSmoother: constants, ramps, NaN, Inf, overflow, reset, and validation" {
    ls: cannot access '/tmp/*/node_modules/playwright/package.json': No such file or directory
    /home/dev/.nvm/versions/node/v26.13.0/lib/node_modules
    ts/node_modules
    {
      "spec_dir": "dist",
      "spec_files": ["**/*.spec.js"],
      "helpers": [],
      "stopSpecOnExpectationFailure": false,
      "random": false
    }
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
    total 28K
    drwxr-xr-x 3 dev dev 4.0K Jun 15  2026 .
    drwxr-xr-x 5 dev dev 4.0K Jun 15  2026 ..
    drwxr-xr-x 2 dev dev 4.0K Jun 15  2026 assets
    -rw-r--r-- 1 dev dev  14K Jun 15  2026 content.md
    ✓ • 25ms

## Activity

    Searched the web for site:traders.com Ehlers The Ultimate Smoother April 2024 42 8 15

## Activity

    Searched the web for site:wiley.com Cybernetic Analysis for Stocks and Futures Ehlers 2004 super smoother

## Activity

    $ cat notes/indicators/john-ehlers/super-smoother/references.bib | head -68; sed -n '85,120p;140,212p' go/indicators/core/frequencyresponse/frequencyresponse.go; sed -n '105,144p' go/cmd/ifres/main.go; sed -n '740,778p' notes/indicators/shared/generators.js; rg -n 'waveformSamples|isBiDirectional' notes/indicators/shared/generators.js | head -25; rg -n 'amplitudeDecibel|phaseDegreesUnwrapped' notes/indicators/shared/indicator-fres.html | head -16; node -p 'require.resolve("playwright")'; ls $(npm root -g); which apply_patch; ls -l /usr/bin/{rustc,cargo}; cat notes/indicators/shared/skills/indicator-description/references/synthetic-data.md | head -35; sed -n '126,130p;181p' notes/indicators/john-ehlers/super-smoother/assets/step-up.csv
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
            PhaseDegrees:          newComponent(spectrumLength),
            PhaseDegreesUnwrapped: newComponent(spectrumLength),
        }
    
        prepareFrequencyDomain(spectrumLength, fr.NormalizedFrequency)
    
        signal := prepareFilteredSignal(signalLength, filter, warmup)
        directRealFastFourierTransform(signal)
        parseSpectrum(spectrumLength, signal, &fr.PowerPercent, &fr.AmplitudePercent,
            &fr.PhaseDegrees, &fr.PhaseDegreesUnwrapped, phaseDegreesUnwrappingLimit)
        toDecibels(spectrumLength, &fr.PowerPercent, &fr.PowerDecibel)
        toPercents(spectrumLength, &fr.PowerPercent, &fr.PowerPercent)
        toDecibels(spectrumLength, &fr.AmplitudePercent, &fr.AmplitudeDecibel)
        toPercents(spectrumLength, &fr.AmplitudePercent, &fr.AmplitudePercent)
    
        return fr, nil
    }
    
    func isValidSignalLength(length int) bool {
        for length > 4 {
            if length%2 != 0 {
                return false
            }
            length /= 2
        }
    
        return length == 4
    }
    
    func prepareFrequencyDomain(spectrumLength int, freq []float64) {
        for i := 0; i < spectrumLength; i++ {
            freq[i] = float64(1+i) / float64(spectrumLength)
        }
    }
    
    func prepareFilteredSignal(signalLength int, filter Updater, warmup int) []float64 {
    func parseSpectrum(length int, signal []float64, power, amplitude, phase, phaseUnwrapped *Component, phaseDegreesUnwrappingLimit float64) {
        const rad2deg = float64(180) / math.Pi
    
        pmin := math.Inf(1)
        pmax := math.Inf(-1)
        amin := math.Inf(1)
        amax := math.Inf(-1)
    
        for i, k := 0, 2; i < length; i++ {
            re := signal[k]
            k++
            im := signal[k]
            k++
    
            // Wrapped phase -- atan2 returns radians in the [-π, π] range.
            // We convert them into [-180, 180] degree range.
            phase.Data[i] = -math.Atan2(im, re) * rad2deg
            phaseUnwrapped.Data[i] = 0
    
            pwr := re*re + im*im
            power.Data[i] = pwr
            pmin = math.Min(pmin, pwr)
            pmax = math.Max(pmax, pwr)
    
            amp := math.Sqrt(pwr)
            amplitude.Data[i] = amp
            amin = math.Min(amin, amp)
            amax = math.Max(amax, amp)
        }
    
        unwrapPhaseDegrees(length, phase.Data, phaseUnwrapped, phaseDegreesUnwrappingLimit)
        phase.Min = -180
        phase.Max = 180
        power.Min = pmin
        power.Max = pmax
        amplitude.Min = amin
        amplitude.Max = amax
    }
    
    func unwrapPhaseDegrees(length int, wrapped []float64, unwrapped *Component, limit float64) {
        k := 0.0
    
        min := wrapped[0]
        max := min
        unwrapped.Data[0] = min
    
        for i := 1; i < length; i++ {
            w := wrapped[i]
            increment := wrapped[i] - wrapped[i-1]
    
            if increment > limit {
                k -= increment
            } else if increment < -limit {
                k += increment
            }
    
            w += k
            min = math.Min(min, w)
            max = math.Max(max, w)
            unwrapped.Data[i] = w
        }
    
        unwrapped.Min = min
        unwrapped.Max = max
    }
    
    func toDecibels(length int, src, tgt *Component) {
        const (
            five     = 5
            ten      = 10
            twenty   = 20
            hundreed = 100
        )
                continue
            }
            frequencies = response.NormalizedFrequency
            key := strings.TrimSpace(entry.Key)
            if key == "" {
                key = chart.Slug(response.Label)
            }
            if key == "" {
                key = fmt.Sprintf("series-%d", index+1)
            }
            if index > 0 {
                series.WriteByte(',')
            }
            encoded, _ := json.Marshal(chart.UniqueKey(key, used))
            series.Write(encoded)
            series.WriteByte(':')
            if err := json.NewEncoder(&series).Encode(map[string]any{
                "mnemonic": response.Label, "warmup": warmup,
                "powerPercent": component(response.PowerPercent), "powerDecibel": component(response.PowerDecibel),
                "amplitudePercent": component(response.AmplitudePercent), "amplitudeDecibel": component(response.AmplitudeDecibel),
                "phaseDegrees": component(response.PhaseDegrees), "phaseDegreesUnwrapped": component(response.PhaseDegreesUnwrapped),
            }); err != nil {
                return err
            }
        }
        if summary {
            return nil
        }
        series.WriteByte('}')
        data, err := json.Marshal(map[string]any{
            "description": cfg.Description, "signalLength": cfg.SignalLength,
            "frequencies": frequencies, "series": json.RawMessage(series.Bytes()),
        })
        if err != nil {
            return err
        }
        output := ""
        if len(args) == 2 {
            output = args[1]
        }
          if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
          return { mids, moniker };
        }
    
        if (kind === 'sawtooth') {
          const p = cfg.sawtooth || {};
          const amplitude = Math.max(1e-9, Number(p.amplitude) || 100);
          const minimalValue = numOr(p.minimalValue, 10);
          const shape = SAWTOOTH_SHAPES.includes(p.sawtoothShape) ? p.sawtoothShape : 'linear';
          const isBiDirectional = Boolean(p.isBiDirectional);
          const rampLen = waveformSamples;
          const cycleLen = isBiDirectional ? 2 * rampLen : rampLen;
          const maxActive = repetitionsCount > 0 ? repetitionsCount * cycleLen : Infinity;
          const logDenom = Math.log(rampLen);
    
          const evalShape = function(u) {
            if (shape === 'quadratic') return u * u;
            if (shape === 'logarithmic') return Math.log(1 + (rampLen - 1) * u) / logDenom;
            return u;
          };
    
          let lastVal = minimalValue;
          for (let i = 0; i < sampleCount; i++) {
            if (i < offsetSamples) {
              mids[i] = minimalValue;
            } else {
              const k = i - offsetSamples;
              if (k < maxActive) {
                const pos = k % cycleLen;
                const u = pos < rampLen
                  ? pos / (rampLen - 1)
                  : (2 * rampLen - 1 - pos) / (rampLen - 1);
                lastVal = minimalValue + amplitude * evalShape(u);
              }
              mids[i] = lastVal;
            }
          }
          moniker = `${formatCompactNumber(minimalValue)} + ${formatCompactNumber(amplitude)}\u2219sawtooth(${shape}, L=${rampLen}${isBiDirectional ? ', bidir' : ''})`;
          if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
    213:      this.isBiDirectional = Boolean(biDirectional);
    233:      moniker += this.isBiDirectional ? ', bidir)' : ')';
    256:        if (this.isBiDirectional) {
    260:      if (this.isBiDirectional) {
    575:    const waveformSamples = Math.max(2, Math.floor(Number(wf.waveformSamples) || 128));
    592:      const isBiDirectional = Boolean(p.isBiDirectional);
    598:        phaseInPi, amplitude, minimalValue, isBiDirectional, noiseRatio
    632:      const templateLen = repetitionsCount > 0 ? waveformSamples : activeCount;
    660:      const templateLen = repetitionsCount > 0 ? waveformSamples : activeCount;
    749:      const isBiDirectional = Boolean(p.isBiDirectional);
    750:      const rampLen = waveformSamples;
    751:      const cycleLen = isBiDirectional ? 2 * rampLen : rampLen;
    777:      moniker = `${formatCompactNumber(minimalValue)} + ${formatCompactNumber(amplitude)}\u2219sawtooth(${shape}, L=${rampLen}${isBiDirectional ? ', bidir' : ''})`;
    826:      const maxActive = repetitionsCount > 0 ? repetitionsCount * waveformSamples : Infinity;
    1206:        waveformSamples: 128,
    1241:        isBiDirectional: true,
    1276:        isBiDirectional: false,
    344:  amplitudeDb:       { field: 'amplitudeDecibel',      label: 'Amplitude, dB',         suffix: ' dB', kind: 'db'  },
    347:  phaseDegUnwrapped: { field: 'phaseDegreesUnwrapped', label: 'Unwrapped phase, deg \u00b0', suffix: ' \u00b0', kind: 'deg' }
    358:  'amplitudeDecibel',
    361:  'phaseDegreesUnwrapped'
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
    @angular
    @anthropic-ai
    @openai
    @usebruno
    npm
    npm-check-updates
    opencode-ai
    /home/dev/.codex/tmp/arg0-linux/codex-arg0KtgsAo/apply_patch
    -rwxr-xr-x 1 nobody nogroup 21363840 Mar 24  2026 /usr/bin/cargo
    -rwxr-xr-x 1 nobody nogroup    14424 Mar 24  2026 /usr/bin/rustc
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
    2025-06-23;100
    2025-06-24;100
    2025-06-25;100
    2025-06-26;100
    2025-06-27;100
    2025-09-08;110
    ✓ • 51ms

## Activity

    $ sed -n '740,775p;1194,1212p' notes/indicators/shared/generators.js; sed -n '12,58p' go/cmd/ifres/main.go; cat ~/.cache/ms-playwright/.links/*; ls -d ~/.npm/_npx/*/node_modules/playwright*; rg -n 'playwright|NODE_PATH' notes/indicators/shared/skills/indicator-description/references/indicator-study.md; ls -d /tmp/*playwright*; rg '^(def |class |from )' py/indicators/john_ehlers/ultimate_smoother/test_ultimate_smoother.py | head; sed -n '123,135p' notes/indicators/john-ehlers/super-smoother/assets/step-up.csv; rg 'readme.md|notes|html' .gitignore; ls -d ../znote/inputs/john-ehlers/{tasc/2014-01*,*cyber*}; sed -n '1,40p' notes/indicators/shared/make-study.sh; rg -n 'func New\(' go/indicators/factory/factory.go
          if (noiseRatio > 0.00005) moniker += ` + noise(${noiseRatio.toFixed(2)})`;
          return { mids, moniker };
        }
    
        if (kind === 'sawtooth') {
          const p = cfg.sawtooth || {};
          const amplitude = Math.max(1e-9, Number(p.amplitude) || 100);
          const minimalValue = numOr(p.minimalValue, 10);
          const shape = SAWTOOTH_SHAPES.includes(p.sawtoothShape) ? p.sawtoothShape : 'linear';
          const isBiDirectional = Boolean(p.isBiDirectional);
          const rampLen = waveformSamples;
          const cycleLen = isBiDirectional ? 2 * rampLen : rampLen;
          const maxActive = repetitionsCount > 0 ? repetitionsCount * cycleLen : Infinity;
          const logDenom = Math.log(rampLen);
    
          const evalShape = function(u) {
            if (shape === 'quadratic') return u * u;
            if (shape === 'logarithmic') return Math.log(1 + (rampLen - 1) * u) / logDenom;
            return u;
          };
    
          let lastVal = minimalValue;
          for (let i = 0; i < sampleCount; i++) {
            if (i < offsetSamples) {
              mids[i] = minimalValue;
            } else {
              const k = i - offsetSamples;
              if (k < maxActive) {
                const pos = k % cycleLen;
                const u = pos < rampLen
                  ? pos / (rampLen - 1)
                  : (2 * rampLen - 1 - pos) / (rampLen - 1);
                lastVal = minimalValue + amplitude * evalShape(u);
              }
              mids[i] = lastVal;
            }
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
        "zpano/cmd/internal/chart"
        "zpano/indicators/core"
        "zpano/indicators/core/frequencyresponse"
        "zpano/indicators/core/outputs/shape"
        "zpano/indicators/factory"
    )
    
    const (
        maxWarmup                   = 10000
        phaseDegreesUnwrappingLimit = 179.0
    )
    
    type settingsEntry struct {
        Key        string          `json:"key"`
        Identifier core.Identifier `json:"identifier"`
        Params     json.RawMessage `json:"params"`
    }
    
    type settings struct {
        Description  string          `json:"description"`
        SignalLength int             `json:"signalLength"`
        Indicators   []settingsEntry `json:"indicators"`
        Layout       json.RawMessage `json:"layout"`
    }
    
    func main() {
        if err := run(os.Args[1:]); err != nil {
            fmt.Fprintln(os.Stderr, "ifres:", err)
            os.Exit(1)
        }
    }
    
    func run(args []string) error {
        summary := len(args) > 0 && args[0] == "--summary"
        if summary {
            args = args[1:]
        }
        if len(args) < 1 || len(args) > 2 || (summary && len(args) != 1) {
            return fmt.Errorf("usage: ifres <settings.json> [output-prefix-or-dir] | ifres --summary <settings.json>")
        }
        raw, err := os.ReadFile(args[0])
        if err != nil {
            return err
        }
        cfg := settings{SignalLength: 1024, Layout: json.RawMessage("{}")}
        var target any = &cfg
        if bytes.HasPrefix(bytes.TrimSpace(raw), []byte("[")) {
    /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright-core/home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright
    /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright-core
    76:npm install --prefix "$tools" playwright
    77:"$tools/node_modules/.bin/playwright" install chromium
    78:export NODE_PATH="$tools/node_modules${NODE_PATH:+:$NODE_PATH}"
    ls: cannot access '/tmp/*playwright*': No such file or directory
    from __future__ import annotations
    from py.entities.bar import Bar
    from py.entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
    from py.entities.quote import Quote
    from py.entities.quote_component import DEFAULT_QUOTE_COMPONENT, QuoteComponent
    from py.entities.scalar import Scalar
    from py.entities.trade import Trade
    from py.entities.trade_component import DEFAULT_TRADE_COMPONENT, TradeComponent
    from py.indicators.core.adaptivity import Adaptivity
    from py.indicators.core.descriptors import descriptor_of
    2025-06-18;100
    2025-06-19;100
    2025-06-20;100
    2025-06-23;100
    2025-06-24;100
    2025-06-25;100
    2025-06-26;100
    2025-06-27;100
    2025-06-30;100
    2025-07-01;110
    2025-07-02;110
    2025-07-03;110
    2025-07-04;110
    ../znote/inputs/john-ehlers/2004-cybernetic-analysis-for-stocks-and-futures
    ../znote/inputs/john-ehlers/tasc/2014-01-predictive-and-successful-indicators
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
    289:func New(identifier core.Identifier, params string) (core.Indicator, error) {
    ✓ • 0ms

## Activity

    $ cd zig && zig build test -Dtest-filter=UltimateSmoother --summary all 2>&1 | tail -30; exit ${PIPESTATUS[0]}
    error: checking cache failed: manifest_create ReadOnlyFileSystem
    ✗ (2) • 0ms

## Activity

    $ cd rs && cargo test --lib ultimate_smoother 2>&1 | tail -18; exit ${PIPESTATUS[0]}
    295 |     pub(crate) fn mu_bullish(&self, o: f64, c: f64, shift: usize) -> f64 {
        |                   ^^^^^^^^^^
    ...
    301 |     pub(crate) fn mu_bearish(&self, o: f64, c: f64, shift: usize) -> f64 {
        |                   ^^^^^^^^^^
    
    warning: `zpano` (lib test) generated 107 warnings (run `cargo fix --lib -p zpano --tests` to apply 10 suggestions)
        Finished `test` profile [unoptimized + debuginfo] target(s) in 0.02s
         Running unittests src/lib.rs (target/debug/build/zpano/c8f1cd57caebed68/out/zpano-c8f1cd57caebed68)
    
    running 4 tests
    test indicators::john_ehlers::ultimate_smoother::ultimate_smoother::tests::test_mnemonic_metadata_and_descriptor ... ok
    test indicators::john_ehlers::ultimate_smoother::ultimate_smoother::tests::test_entity_adapters_match_scalar_stream ... ok
    test indicators::john_ehlers::ultimate_smoother::ultimate_smoother::tests::test_constants_ramps_nan_inf_overflow_reset_and_validation ... ok
    test indicators::john_ehlers::ultimate_smoother::ultimate_smoother::tests::test_reference_fixtures ... ok
    
    test result: ok. 4 passed; 0 failed; 0 ignored; 0 measured; 2424 filtered out; finished in 0.00s
    
    ✓ • 0ms

## Activity

    $ cd go && go test ./indicators/johnehlers/ultimatesmoother
    ok      zpano/indicators/johnehlers/ultimatesmoother    0.005s
    ✓ • 250ms

## Activity

    $ python3 -B -m unittest py.indicators.john_ehlers.ultimate_smoother.test_ultimate_smoother; head -18 ../znote/inputs/john-ehlers/tasc/2014-01-predictive-and-successful-indicators/content.md; ls ../znote/inputs/john-ehlers/2004-cybernetic*; ls -lh notes/indicators/john-ehlers/super-smoother/assets/*.svg; rg -n -i 'traders|smoother' ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/tips/tips.md | head -15
    .....
    ----------------------------------------------------------------------
    Ran 5 tests in 0.029s
    
    OK
    # Predictive And Successful Indicators
    
    - **Author:** John F. Ehlers, PhD
    - **Publication:** Technical Analysis of STOCKS & COMMODITIES, Volume 32, January 2014, pp. 16--25
    - **Article URL:** [Article PDF](https://technical.traders.com/archive/article.asp?file=\V32\C01\692EHLE.pdf)
    - **Traders' Tips URL:** [Traders' Tips, January 2014](https://www.traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html)
    
    ---
    
    Have you ever thought about how the high-to-low price swings increase as the time interval increases on a chart? This tends to create more noise and distorts indicators. Here are a couple of filters you can incorporate into your trading system to smooth data and remove indicator distortions.
    
    ---
    
    Indicators are typically constructed from filters of one kind or another. Since the price data basically constitutes a stochastic process, and since the filters can only use historical data and have no insight into future data, there is no such thing as a truly predictive indicator. Predictions are usually made by other techniques such as extrapolating a trendline, cross-correlations such as volume leads price, or in context with another filter such as a divergence. All of these techniques are anecdotal.
    
    In this article, I will show you how to carefully craft novel filters to conquer the vagaries of market data, and how to combine them into advanced indicators. Then I will demonstrate how even advanced indicators fail if they are used in the conventional way. Then, using measured probability density functions, I will show how to make the indicators predictive with a high probability of success.
    
    ## Noise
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
    -rw-r--r-- 1 dev dev 3.1K Dec 30 21:29 notes/indicators/john-ehlers/super-smoother/assets/filter-structure.svg
    -rw-r--r-- 1 dev dev  57K Dec 30 21:26 notes/indicators/john-ehlers/super-smoother/assets/fr01.svg
    -rw-r--r-- 1 dev dev  57K Dec 30 21:26 notes/indicators/john-ehlers/super-smoother/assets/fr02.svg
    -rw-r--r-- 1 dev dev 2.7K Dec 30 21:29 notes/indicators/john-ehlers/super-smoother/assets/nyquist-cancellation.svg
    -rw-r--r-- 1 dev dev 368K Dec 30 21:26 notes/indicators/john-ehlers/super-smoother/assets/s01.svg
    -rw-r--r-- 1 dev dev  79K Dec 30 21:26 notes/indicators/john-ehlers/super-smoother/assets/s02.svg
    1:# Traders' Tips: The Ultimate Smoother
    4:- **Article:** "The Ultimate Smoother" by John F. Ehlers
    5:- **Traders' Tips URL:** [Traders' Tips, April 2024](https://www.traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html)
    11:For this month's Traders' Tips, the focus is John F. Ehlers' article in this issue, "The Ultimate Smoother." Here, we present the April 2024 Traders' Tips code with possible implementations in various software.
    13:The Traders' Tips section is provided to help the reader implement a selected technique from an article in this issue or another recent issue. The entries here are contributed by software developers or programmers for software that is capable of customization.
    19:In his article in this issue, "The Ultimate Smoother," John Ehlers introduces an enhanced smoother, termed the UltimateSmoother, as an evolution of his previously developed SuperSmoother. The UltimateSmoother is not limited to price data and can be applied to other indicators.
    21:The $UltimateSmoother function and accompanying indicator are provided here. The UltimateSmoother example filter from Ehlers' article has been slightly modified here to accept a user-defined price as an input.
    23:**Function: $UltimateSmoother** ([tradestation-ultimate-smoother-function.els](tradestation-ultimate-smoother-function.els))
    28:    UltimateSmoother Function
    57:$UltimateSmoother = US;
    60:**Indicator: Ultimate Smoother** ([tradestation-ultimate-smoother-indicator.els](tradestation-ultimate-smoother-indicator.els))
    65:    UltimateSmoother
    76:US = $UltimateSmoother(Price, Period);
    83:**FIGURE 1: TRADESTATION.** This TradeStation daily chart of the continuous emini S&P 500 futures contract displays a segment from 2023 and 2024 with the UltimateSmoother applied.
    93:In his article in this issue, titled "The Ultimate Smoother," John Ehlers introduces an "EMA killer"--a smoothing indicator with one of its highlights being zero lag in the passband.
    ✓ • 137ms

## Activity

    $ zig build test -Dtest-filter=UltimateSmoother --summary all
    Build Summary: 73/73 steps succeeded; 9/9 tests passed
    test success
    +- run test success 12ms MaxRSS:5M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 15ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 8ms MaxRSS:6M
    |  +- compile test debug native success 2s MaxRSS:150M
    +- run test success 12ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 13ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:152M
    +- run test success 6ms MaxRSS:6M
    |  +- compile test debug native success 2s MaxRSS:150M
    +- run test success 5ms MaxRSS:8M
    |  +- compile test debug native success 841ms MaxRSS:151M
    +- run test success 4ms MaxRSS:8M
    |  +- compile test debug native success 753ms MaxRSS:149M
    +- run test success 7ms MaxRSS:8M
    |  +- compile test debug native success 858ms MaxRSS:152M
    +- run test success 13ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 6ms MaxRSS:6M
    |  +- compile test debug native success 2s MaxRSS:152M
    +- run test success 20ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 6ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 13ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 13ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 5ms MaxRSS:8M
    |  +- compile test debug native success 733ms MaxRSS:149M
    +- run test success 5ms MaxRSS:8M
    |  +- compile test debug native success 805ms MaxRSS:150M
    +- run test success 17ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 18ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test 4 pass (4 total) 18ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:534M
    +- run test success 20ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 11ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:149M
    +- run test success 19ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:149M
    +- run test success 14ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 7ms MaxRSS:7M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 5ms MaxRSS:8M
    |  +- compile test debug native success 733ms MaxRSS:150M
    +- run test success 6ms MaxRSS:6M
    |  +- compile test debug native success 2s MaxRSS:201M
    +- run test success 7ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:149M
    +- run test 5 pass (5 total) 6ms MaxRSS:8M
    |  +- compile test debug native success 805ms MaxRSS:160M
    +- run test success 13ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:151M
    +- run test success 12ms MaxRSS:7M
    |  +- compile test debug native success 2s MaxRSS:151M
    +- run test success 10ms MaxRSS:6M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 28ms MaxRSS:5M
    |  +- compile test debug native success 1s MaxRSS:150M
    +- run test success 17ms MaxRSS:6M
    |  +- compile test debug native success 2s MaxRSS:151M
    +- run test success 15ms MaxRSS:7M
    |  +- compile test debug native success 2s MaxRSS:525M
    +- run test success 38ms MaxRSS:7M
       +- compile test debug native success 2s MaxRSS:523M
    
    ✓ • 5.06s

## Activity

    Opened https://www.mesasoftware.com/papers/UltimateSmoother.pdf

## Activity

    Searched the web for "The Ultimate Smoother" April 2024 Ehlers site:traders.com

## Activity

    Searched the web for site:traders.com "Predictive And Successful Indicators" Ehlers 2014 January 16 25

## Activity

    $ cd ts && npm test -- --filter=UltimateSmoother
    npm notice run @zpano/ts@1.0.0 test
    npm notice run npm run build && node --loader ./loader.js node_modules/.bin/jasmine --config=jasmine.json --filter=UltimateSmoother
    npm notice run @zpano/ts@1.0.0 build
    npm notice run tsc
    (node:35) ExperimentalWarning: `--experimental-loader` may be removed in the future; instead use `register()`:
    --import 'data:text/javascript,import { register } from "node:module"; import { pathToFileURL } from "node:url"; register("./loader.js", pathToFileURL("./"));'
    (Use `node --trace-warnings ...` to show where the warning was created)
    Started
    ....
    
    
    Ran 4 of 24131 specs
    4 specs, 0 failures
    Finished in 0.566 seconds
    ✓ • 1m 10s

## Assistant

All five ports passed their targeted tests. I’ll build the studies with an explicit frequency-probe warmup.

## Activity

    $ sed -n '120,143p;160,169p' go/cmd/ifres/main.go; head -35 notes/indicators/shared/make-study.cjs; rg -n 'Figure 13.8|FIGURE 13.8|Super Smoother' ../znote/inputs/john-ehlers/2004-cybernetic*/ch13.md | head; head -14 ../znote/inputs/john-ehlers/2004-cybernetic*/toc.md; rg -n 'UltimateSmoother|[Rr]eference|^\[\^' ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/mesa/content.md | tail -9; git status --short; ls notes/indicators/john-ehlers/ultimate-smoother/assets
            series.WriteByte(':')
            if err := json.NewEncoder(&series).Encode(map[string]any{
                "mnemonic": response.Label, "warmup": warmup,
                "powerPercent": component(response.PowerPercent), "powerDecibel": component(response.PowerDecibel),
                "amplitudePercent": component(response.AmplitudePercent), "amplitudeDecibel": component(response.AmplitudeDecibel),
                "phaseDegrees": component(response.PhaseDegrees), "phaseDegreesUnwrapped": component(response.PhaseDegreesUnwrapped),
            }); err != nil {
                return err
            }
        }
        if summary {
            return nil
        }
        series.WriteByte('}')
        data, err := json.Marshal(map[string]any{
            "description": cfg.Description, "signalLength": cfg.SignalLength,
            "frequencies": frequencies, "series": json.RawMessage(series.Bytes()),
        })
        if err != nil {
            return err
        }
        output := ""
        if len(args) == 2 {
            output = args[1]
    }
    
    func component(source frequencyresponse.Component) map[string]any {
        values := make([]any, len(source.Data))
        for index, value := range source.Data {
            values[index] = finite(value)
        }
        return map[string]any{"data": values, "min": finite(source.Min), "max": finite(source.Max)}
    }
    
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
    1:# Chapter 13: Super Smoothers
    420:There is a polynomial in the numerator as well as the denominator. The significance of the polynomial in the numerator is that it represents the finite impulse response (FIR) part of the filter. This part is like a simple moving average. The denominator forms the iterative part of the filter calculation and is the infinite impulse response (IIR) part of the filter. The FIR part of the filter sharpens the filter rejection response, but it also contributes to lag in the response. Recognizing that the parts of a Butterworth filter are separable, I form the multipole super smoothing filters by simply deleting the polynomial in the numerator. Since the transfer response must be unity when $Z^{-1} = 1$, I replace the polynomial with the fixed coefficient $C[0] = 1 - B[1] + B[2]$. The EasyLanguage and EFS codes for the two-pole Super Smoother are given in Figures 13.8 and 13.9, respectively. The coefficients are in Table 13.3.
    422:The transfer response of the two-pole Super Smoother is shown in Figure 13.10. Note that it is almost identical to the transfer response of the Regularized filter shown in Figure 13.2. The difference between the two is that the characteristics of the Super Smoother are determined by a single parameter and the flatness of the passband response is guaranteed.
    424:The order of Super Smoother filters can be increased indefinitely to increase the sharpness of the filter rejection, just as with Butterworth filters. The EasyLanguage and EFS codes to implement the three-pole Super Smoother filter are given in Figures 13.11 and 13.12, respectively.
    426:Table 13.4 lists the coefficients of three-pole Super Smoother filters as a function of their cutoff period. It is provided as a convenience for readers who may want only to quickly access the coefficient values rather than compute them.
    428:Figure 13.13 shows that a three-pole Super Smoother filter has far more attenuation in the reject band than the two-pole filters of Figures 13.2 and 13.10. The passbands are identical in all three cases.
    432:  Two Pole Super Smoother
    457:**Figure 13.8** *EasyLanguage Code to Compute the Two-Pole Super Smoother Filter*
    461:  Title:        Two Pole Super Smoother
    481:    setStudyTitle("2-Pole Super Smoother");
    # Cybernetic Analysis for Stocks and Futures: Cutting-Edge DSP Technology to Improve Your Trading
    
    ![Cover](assets/cover.jpg)
    
    **Author:** John F. Ehlers
    
    **Year:** 2004
    
    ## BibTeX
    
    ```bibtex
    @Book{ehlers2004cybernetic,
      author    = {Ehlers, John F.},
      title     = {Cybernetic Analysis for Stocks and Futures: Cutting-Edge DSP Technology to Improve Your Trading},
    85:7. Code for the UltimateSmoother, SuperSmoother, and High Pass filter are provided as functions so they can be called as easily as a moving average.
    190:## Code Listing 5. EasyLanguage Function for the UltimateSmoother
    219:$UltimateSmoother = US;
    222:## Code Listing 6. UltimateSmoother Example Filter
    226:UltimateSmoother Filter
    234:US = $UltimateSmoother(Close, Period);
    250:  url          = {https://www.mesasoftware.com/papers/UltimateSmoother.pdf}
    254:[^1]: John Ehlers, *Cybernetic Analysis for Stocks and Futures*, John Wiley & Sons, 2004
    255:[^2]: John Ehlers, "Predictive and Successful Indicators", *TASC*, January 2014
    ls: cannot access 'notes/indicators/john-ehlers/ultimate-smoother/assets': No such file or directory
    ✗ (2) • 0ms

## Activity

    $ cd notes/indicators/john-ehlers && apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: ultimate-smoother/assets/response.go
        +package main
        +
        +import (
        +	"encoding/json"
        +	"os"
        +
        +	"zpano/indicators/core"
        +	"zpano/indicators/core/frequencyresponse"
        +	"zpano/indicators/factory"
        +)
        +
        +func component(values frequencyresponse.Component) map[string]any {
        +	return map[string]any{"data": values.Data, "min": values.Min, "max": values.Max}
        +}
        +
        +func main() {
        +	var settings struct {
        +		Description  string
        +		SignalLength int
        +		Layout       json.RawMessage
        +		Indicators   []struct {
        +			Key        string
        +			Identifier core.Identifier
        +			Params     json.RawMessage
        +		}
        +	}
        +	if err := json.NewDecoder(os.Stdin).Decode(&settings); err != nil {
        +		panic(err)
        +	}
        +	const prehistory = 128
        +	series := make(map[string]any)
        +	for _, entry := range settings.Indicators {
        +		indicator, err := factory.New(entry.Identifier, string(entry.Params))
        +		if err != nil {
        +			panic(err)
        +		}
        +		response, err := frequencyresponse.Calculate(settings.SignalLength, indicator.(frequencyresponse.Updater), prehistory, 179)
        +		if err != nil {
        +			panic(err)
        +		}
        +		series[entry.Key] = map[string]any{
        +			"mnemonic": response.Label, "warmup": prehistory,
        +			"amplitudeDecibel": component(response.AmplitudeDecibel), "amplitudePercent": component(response.AmplitudePercent),
        +			"phaseDegrees": component(response.PhaseDegrees), "phaseDegreesUnwrapped": component(response.PhaseDegreesUnwrapped),
        +			"powerDecibel": component(response.PowerDecibel), "powerPercent": component(response.PowerPercent),
        +		}
        +	}
        +	frequencies := make([]float64, settings.SignalLength/2-1)
        +	for index := range frequencies {
        +		frequencies[index] = 2 * float64(index+1) / float64(settings.SignalLength)
        +	}
        +	if err := os.WriteFile(os.Args[1], settings.Layout, 0644); err != nil {
        +		panic(err)
        +	}
        +	if err := json.NewEncoder(os.Stdout).Encode(map[string]any{
        +		"description": settings.Description, "signalLength": settings.SignalLength,
        +		"frequencies": frequencies, "series": series,
        +	}); err != nil {
        +		panic(err)
        +	}
        +}
        *** Add File: ultimate-smoother/assets/run.sh
        +#!/usr/bin/env bash
        +set -euo pipefail
        +assets=$(cd "$(dirname "$0")" && pwd)
        +shared=$(cd "${INDICATOR_SHARED:-$assets/../../../shared}" && pwd)
        +scripts=$shared/skills/indicator-description/scripts
        +scratch=$(mktemp -d)
        +trap 'rm -f "$scratch/response" "$scratch/data.json" "$scratch/layout.json"; rmdir "$scratch"' EXIT
        +
        +for recipe in step-up ramp-reversal; do
        +    node "$scripts/generate-synthetic.cjs" "$assets/$recipe.json" "$assets/$recipe.csv"
        +done
        +(cd "$assets/../../../../../go" && go build -o "$scratch/response" "$assets/response.go")
        +charts=()
        +for settings in "$assets"/s[0-9][0-9].json "$assets"/fr[0-9][0-9].json; do
        +    name=$(basename "$settings" .json)
        +    if [[ $name == fr* ]]; then
        +        "$scratch/response" "$scratch/layout.json" < "$settings" > "$scratch/data.json"
        +        node "$shared/make-fres.cjs" "$scratch/data.json" "$scratch/layout.json" "$assets/$name.html"
        +    else
        +        "$shared/make-study.sh" "$assets" "$name"
        +    fi
        +    charts+=("$assets/$name.html")
        +done
        +if [[ ${1:-} == --svg ]]; then
        +    node "$scripts/export-svg.cjs" "${charts[@]}"
        +fi
        *** End Patch
        PATCH
        ls ultimate-smoother/assets; chmod +x ultimate-smoother/assets/run.sh; cd ultimate-smoother && NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules bash assets/run.sh --svg
    Success. Updated the following files:
    A ultimate-smoother/assets/response.go
    A ultimate-smoother/assets/run.sh
    response.go
    run.sh
    ENOENT: no such file or directory, open '/home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-smoother/assets/step-up.json'
    ✗ (1) • 0ms

## Activity

    $ ps -eo pid,ppid,etimes,comm,wchan:20 | rg 'bash|sleep|docker|kubectl|curl|az |login|sudo|ping|system|ssh' | tail -38; ls notes/indicators/john-ehlers/ultimate-smoother/assets; ls -l /tmp/*ulsm*; sed -n '235,254p' ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/mesa/content.md; rg -n 'super.?smoother|listing' ../znote/inputs/john-ehlers/tasc/2014-01-predictive-and-successful-indicators/content.md -i | head -10; cat notes/indicators/shared/skills/indicator-description/references/quality-review.md | head -18
          2       1       0 bash            do_wait
    response.go
    run.sh
    ls: cannot access '/tmp/*ulsm*': No such file or directory
    Plot1(US, "", blue, 4, 4);
    ```
    
    ---
    
    *John Ehlers is a retired electrical engineer and a retired technical analyst, specializing in the application of DSP to trading. For more information, see [www.mesasoftware.com](https://www.mesasoftware.com).*
    
    ## BibTeX
    
    ```bibtex
    @misc{ehlers_ultimate_smoother,
      author       = {John F. Ehlers},
      title        = {The Ultimate Smoother},
      year         = {2024},
      howpublished = {online},
      url          = {https://www.mesasoftware.com/papers/UltimateSmoother.pdf}
    }
    ```
    
    [^1]: John Ehlers, *Cybernetic Analysis for Stocks and Futures*, John Wiley & Sons, 2004
    24:I have developed a stunning new filter that sharply attenuates aliasing noise while minimizing filtering lag. I call this new filter the SuperSmoother. Once you know about this filter, you will never need to use an EMA or SMA again. I started the design of the SuperSmoother using real inductors and capacitors as if it were in an electronic circuit. I then converted this analog filter into a digital filter. After this conversion, I saw that I could alter the transfer response to minimize filter lag. Figure 1 shows the filtering response of the SuperSmoother compared to the response of an EMA when the critical period of both was set to be a 10-bar period. The EMA only has 13 decibels (dB) of rejection at the Nyquist frequency, whereas the SuperSmoother virtually eliminates aliasing noise.
    26:![Figure 1: EMA vs. SuperSmoother](assets/figure-01.png)
    27:**FIGURE 1: EXPONENTIAL MOVING AVERAGE VS. SUPERSMOOTHER.** An EMA has only modest noise attenuation while a SuperSmoother virtually eliminates aliasing noise.
    29:The EasyLanguage code to compute the SuperSmoother filter is given in sidebar "EasyLanguage Code To Compute The SuperSmoother Filter." If you are converting this code to another programming language, please note that the trigonometric function angles are in degrees, whereas they are in radians in most other programming languages. Note also that the suffix notation [N] means the value N bars ago in the recursive calculations. I have set the critical period to be a 10-bar period in the code example to eliminate aliasing noise. However, the critical period can be a generalized input variable. This makes the SuperSmoother an outstanding generic smoothing filter.
    47:I call the combination of the SuperSmoother filter and the second-order high-pass filter a roofing filter because it provides a roof over the data spectrum, so the data is preprocessed for use with any indicator that may follow. The roofing filter is not a bad indicator in its own right. The EasyLanguage code for computing the roofing filter can be found in sidebar "EasyLanguage Code To Compute The Roofing Filter." In a sense, the roofing filter is a kind of bandpass filter. The roofing filter differs from a bandpass filter because the rejection response on the high-frequency side is specifically designed to reject aliasing noise, and the second-order rejection response on the low-frequency side is specifically designed to eliminate the effects of spectral dilation.
    56:The computation of the MESA Stochastic is a simple one, where the current value of the roofing filter is differenced from the lowest value over the observation period, and the difference is normalized to the range between the highest and lowest value of the roofing filter over the observation period. Rather than use the usual arcane multiple smoothings, I smooth the stochastic just once using a SuperSmoother.
    69:The SuperSmoother has about two bars of lag, both in the roofing filter and stochastic. You can only make a trade entry on the bar after the signal, so there is another bar of lag. In addition, you average about three bars of lag, waiting for confirmation. When I added these lags, I found that they total eight bars. That's eight bars of lag in an expected 10-bar move. No wonder the trading strategy is a consistent loser!
    92:Nothing has changed in the indicator calculations. There are still two bars of lag due to the SuperSmoother in the roofing filter and stochastic calculation. There is still a one-bar lag, making the trade entry after getting the signal. The difference is that now there is a minus three bars of lag because you are anticipating the turning point of the MESA Stochastic indicator. Therefore, there is a net two-bar lag of your trade entry relative to the nominal extremes in price movement. In other words, you have virtually predicted the point at which the price will reverse its swing.
    101:I have shown a stunning new SuperSmoother filter that eliminates the aliasing noise that plagues much of technical analysis. The sharp attenuation of the SuperSmoother makes it an excellent candidate as a generalized smoothing filter. In fact, its superior attenuation and low lag suggest that it can be a nearly universal replacement for EMAs and SMAs.
    107:I use the principles of the SuperSmoother and roofing filter at StockSpotter.com. The free indicators are all smooth to enable reliable interpretation, and they all have a nominally zero mean so that interpretive distortions are removed. The trading results of the signals are documented at the website.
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
    
    ✓ • 0ms

## Activity

    $ cd notes/indicators/john-ehlers && apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: ultimate-smoother/assets/step-up.json
        +{
        +    "entityKind": "scalar",
        +    "generatorKind": "step",
        +    "sampleCount": 384,
        +    "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        +    "step": { "value1": 100, "length1": 128, "value2": 110, "length2": 256 }
        +}
        *** Add File: ultimate-smoother/assets/ramp-reversal.json
        +{
        +    "entityKind": "scalar",
        +    "generatorKind": "sawtooth",
        +    "sampleCount": 256,
        +    "waveform": { "waveformSamples": 128, "noiseAmplitudeFraction": 0, "repetitionsCount": 1 },
        +    "sawtooth": { "minimalValue": 100, "amplitude": 31.75, "sawtoothShape": "linear", "isBiDirectional": true }
        +}
        *** Add File: ultimate-smoother/assets/s01.json
        +{
        +    "description": "Ultimate Smoother: three critical periods on ANT one-minute trade prices",
        +    "include": "../../../shared/data/ant-settings.json",
        +    "layout": {
        +        "linearView": "line", "interpolation": "linear", "timeTicksFormat": "%H:%M",
        +        "pricePaneHeight": 440, "volumeInPricePane": false
        +    },
        +    "indicators": [
        +        { "identifier": "ultimateSmoother", "params": { "period": 10 }, "outputs": { "0": { "color": "#ffb74d", "width": 1.9, "dash": "5,2" } } },
        +        { "identifier": "ultimateSmoother", "params": { "period": 20 }, "outputs": { "0": { "color": "#81c784", "width": 2.2 } } },
        +        { "identifier": "ultimateSmoother", "params": { "period": 40 }, "outputs": { "0": { "color": "#ce93d8", "width": 2, "dash": "10,3" } } }
        +    ]
        +}
        *** Add File: ultimate-smoother/assets/s02.json
        +{
        +    "description": "Ultimate Smoother: a permanent change from 100 to 110 at sample 128",
        +    "data": { "file": "./step-up.csv", "type": "scalar", "key": "step", "mnemonic": "100 to 110", "delimiter": ";", "hasHeader": false },
        +    "layout": {
        +        "nav": true, "linearView": "line", "volumeInPricePane": false, "interpolation": "linear",
        +        "pricePaneHeight": 410, "margin": { "right": 42 }, "timeTicksFormat": "%b %d",
        +        "selection": { "from": "2025-06-17", "to": "2025-09-09" },
        +        "pricePane": { "annotations": [ { "type": "vline", "time": "2025-07-01", "color": "#adc1d4", "dash": "3,4", "width": 1.5 } ] }
        +    },
        +    "indicators": [
        +        { "identifier": "ultimateSmoother", "params": { "period": 10 }, "outputs": { "0": { "color": "#ffb74d", "width": 1.9, "dash": "5,2" } } },
        +        { "identifier": "ultimateSmoother", "params": { "period": 20 }, "outputs": { "0": { "color": "#81c784", "width": 2.2 } } },
        +        { "identifier": "ultimateSmoother", "params": { "period": 40 }, "outputs": { "0": { "color": "#ce93d8", "width": 2, "dash": "10,3" } } }
        +    ]
        +}
        *** Add File: ultimate-smoother/assets/s03.json
        +{
        +    "description": "Cancellation, two-pole smoothing and exponential averaging on ANT",
        +    "include": "s01.json",
        +    "indicators": [
        +        { "identifier": "ultimateSmoother", "params": { "period": 20 }, "outputs": { "0": { "color": "#81c784", "width": 2.2 } } },
        +        { "identifier": "superSmoother", "params": { "shortestCyclePeriod": 20 }, "outputs": { "0": { "color": "#64b5f6", "width": 2, "dash": "5,2" } } },
        +        { "identifier": "exponentialMovingAverage", "params": { "smoothingFactor": 0.15 }, "outputs": { "0": { "color": "#ff8a80", "width": 2, "dash": "10,3" } } }
        +    ]
        +}
        *** Add File: ultimate-smoother/assets/s04.json
        +{
        +    "description": "Response to the same step: ULSM(20), Super Smoother(20) and EMA with alpha 0.15",
        +    "include": "s02.json",
        +    "indicators": [
        +        { "identifier": "ultimateSmoother", "params": { "period": 20 }, "outputs": { "0": { "color": "#81c784", "width": 2.2 } } },
        +        { "identifier": "superSmoother", "params": { "shortestCyclePeriod": 20 }, "outputs": { "0": { "color": "#64b5f6", "width": 2, "dash": "5,2" } } },
        +        { "identifier": "exponentialMovingAverage", "params": { "smoothingFactor": 0.15 }, "outputs": { "0": { "color": "#ff8a80", "width": 2, "dash": "10,3" } } }
        +    ]
        +}
        *** Add File: ultimate-smoother/assets/s05.json
        +{
        +    "description": "Ultimate Smoother: a slope of +0.25, one flat interval, then −0.25 per sample",
        +    "include": "s02.json",
        +    "data": { "file": "./ramp-reversal.csv", "key": "ramp", "mnemonic": "Ramp reversal" },
        +    "layout": { "selection": { "from": "2025-06-09", "to": "2025-07-31" } }
        +}
        *** Add File: ultimate-smoother/assets/fr01.json
        +{
        +    "description": "Ultimate Smoother: gain and phase at three critical periods",
        +    "signalLength": 1024,
        +    "indicators": [
        +        { "key": "us10", "identifier": "ultimateSmoother", "params": { "period": 10 } },
        +        { "key": "us20", "identifier": "ultimateSmoother", "params": { "period": 20 } },
        +        { "key": "us40", "identifier": "ultimateSmoother", "params": { "period": 40 } }
        +    ],
        +    "layout": {
        +        "xMode": "period", "xScale": "log", "minPeriod": 2, "maxPeriod": 256,
        +        "interpolation": "linear", "legend": "shared",
        +        "lines": [
        +            { "series": "us10", "color": "#ffb74d", "width": 1.9, "dash": "5,2" },
        +            { "series": "us20", "color": "#81c784", "width": 2.2 },
        +            { "series": "us40", "color": "#ce93d8", "width": 2, "dash": "10,3" }
        +        ],
        +        "charts": [
        +            { "title": "Amplitude relative to bin 1 (dB)", "yMode": "amplitudeDb", "minDb": -75, "maxDb": 5 },
        +            { "title": "Wrapped phase (degrees)", "yMode": "phaseDeg", "minDeg": -100, "maxDeg": 10 }
        +        ]
        +    }
        +}
        *** Add File: ultimate-smoother/assets/fr02.json
        +{
        +    "description": "ULSM(20), Super Smoother(20) and EMA with alpha 0.15",
        +    "signalLength": 1024,
        +    "indicators": [
        +        { "key": "us20", "identifier": "ultimateSmoother", "params": { "period": 20 } },
        +        { "key": "ss20", "identifier": "superSmoother", "params": { "shortestCyclePeriod": 20 } },
        +        { "key": "ema", "identifier": "exponentialMovingAverage", "params": { "smoothingFactor": 0.15 } }
        +    ],
        +    "layout": {
        +        "xMode": "period", "xScale": "log", "minPeriod": 2, "maxPeriod": 256,
        +        "interpolation": "linear", "legend": "shared",
        +        "lines": [
        +            { "series": "us20", "color": "#81c784", "width": 2.2 },
        +            { "series": "ss20", "color": "#64b5f6", "width": 2, "dash": "5,2" },
        +            { "series": "ema", "color": "#ff8a80", "width": 2, "dash": "10,3", "mnemonic": "EMA (α = 0.15)" }
        +        ],
        +        "charts": [
        +            { "title": "Amplitude relative to bin 1 (dB)", "yMode": "amplitudeDb", "minDb": -95, "maxDb": 5 },
        +            { "title": "Wrapped phase (degrees)", "yMode": "phaseDeg", "minDeg": -160, "maxDeg": 10 }
        +        ]
        +    }
        +}
        *** End Patch
        PATCH
        sed -n '120,143p;160,169p' ../../../go/cmd/ifres/main.go; cat ../shared/make-study.cjs | head -35; head -15 ../../../go/cmd/ifres/main.go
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.14-00-32.account_get-access-token.78.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.14-00-32.account_get-access-token.78.log'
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.14-00-33.version.200.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.14-00-33.version.200.log'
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
    ✗ (130) • 1m 21s

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-smoother && node <<'NODE' | apply_patch
        const base = '../../../shared/skills/indicator-description';
        const colors = ['#ffb74d','#81c784','#ce93d8','#64b5f6','#ff8a80'];
        const cases = [['us10','ultimateSmoother',{period:10}],['us20','ultimateSmoother',{period:20}],['us40','ultimateSmoother',{period:40}],['ss20','superSmoother',{shortestCyclePeriod:20}],['ema','exponentialMovingAverage',{smoothingFactor:0.15}]];
        const styles=colors.map((color,index)=>({color,width:index===1?2.2:2,dash:['5,2',undefined,'10,3','5,2','10,3'][index]}));
        const periods=[0,1,2], comparison=[1,3,4];
        const indicators=list=>list.map(index=>({identifier:cases[index][1],params:cases[index][2],outputs:{0:styles[index]}}));
        const market=require('../super-smoother/assets/s01.json');
        const step=require('../super-smoother/assets/s02.json');
        console.log('*** Begin Patch');
        function add(stem,body){const text=JSON.stringify(body,null,4).replace(/\{\n +"identifier": [\s\S]*?\n        \}/g,part=>JSON.stringify(JSON.parse(part))).replace(/\{\n +"key": "(?:us|ss|ema)[\s\S]*?\n        \}/g,part=>JSON.stringify(JSON.parse(part)));console.log('*** Add File: assets/'+stem+'.json\n+'+text.replaceAll('\n','\n+'))}
        add('step-up',require(base+'/recipes/step-up.json'));
        add('ramp-reversal',{entityKind:'scalar',generatorKind:'sawtooth',sampleCount:256,waveform:{waveformSamples:128,noiseAmplitudeFraction:0,repetitionsCount:1},sawtooth:{minimalValue:100,amplitude:31.75,sawtoothShape:'linear',isBiDirectional:true}});
        add('s01',{...market,description:'Ultimate Smoother: three critical periods on ANT one-minute trade prices',indicators:indicators(periods)});
        add('s02',{...step,description:'Ultimate Smoother: a permanent change from 100 to 110 at sample 128',indicators:indicators(periods)});
        add('s03',{description:'Three smoothers on ANT: ULSM(20), Super Smoother(20) and EMA with alpha 0.15',include:'s01.json',indicators:indicators(comparison)});
        add('s04',{description:'Step comparison: ULSM(20), Super Smoother(20) and EMA with alpha 0.15',include:'s02.json',indicators:indicators(comparison)});
        add('s05',{description:'Ultimate Smoother: a slope of +0.25, one flat interval, then −0.25 per sample',include:'s02.json',data:{file:'./ramp-reversal.csv',key:'ramp',mnemonic:'Ramp reversal'},layout:{selection:{from:'2025-06-09',to:'2025-07-31'}}});
        for(const [stem,indices] of [['fr01',periods],['fr02',comparison]]){
        const {layout}=structuredClone(require('../super-smoother/assets/fr01.json'));
        layout.lines=indices.map(index=>({series:cases[index][0],...styles[index],mnemonic:index===4?'EMA (α = 0.15)':undefined}));
        layout.charts=[{title:'Amplitude relative to bin 1 (dB)',yMode:'amplitudeDb',minDb:stem==='fr01'?-75:-95,maxDb:5},{title:'Wrapped phase (degrees)',yMode:'phaseDeg',minDeg:stem==='fr01'?-100:-160,maxDeg:10}];
        add(stem,{description:stem==='fr01'?'Ultimate Smoother: gain and phase at three critical periods':'ULSM(20), Super Smoother(20) and EMA with alpha 0.15',signalLength:1024,indicators:indices.map(index=>{const [key,identifier,params]=cases[index];return {key,identifier,params}}),layout});}
        console.log('*** End Patch');
        NODE
        NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules bash assets/run.sh --svg
    node:internal/modules/cjs/loader:1607
      throw err;
      ^
    
    Error: Cannot find module '../../../shared/skills/indicator-description/recipes/step-up.json'
    Require stack:
    - /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-smoother/[stdin]
        at Module._resolveFilename (node:internal/modules/cjs/loader:1603:15)
        at wrapResolveFilename (node:internal/modules/cjs/loader:1145:27)
        at defaultResolveImplForCJSLoading (node:internal/modules/cjs/loader:1169:10)
        at resolveForCJSWithHooks (node:internal/modules/cjs/loader:1196:12)
        at Module._load (node:internal/modules/cjs/loader:1370:5)
        at wrapModuleLoad (node:internal/modules/cjs/loader:261:19)
        at Module.require (node:internal/modules/cjs/loader:1713:12)
        at require (node:internal/modules/helpers:318:16)
        at [stdin]:11:15
        at runScriptInThisContext (node:internal/vm:219:10) {
      code: 'MODULE_NOT_FOUND',
      requireStack: [
        '/home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-smoother/[stdin]'
      ]
    }
    
    Node.js v26.13.0
    Invalid patch: The last line of the patch must be '*** End Patch'
    ENOENT: no such file or directory, open '/home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-smoother/assets/step-up.json'
    ✗ (1) • 0ms

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-smoother && node <<'NODE' | apply_patch
        const colors=['#ffb74d','#81c784','#ce93d8','#64b5f6','#ff8a80'];
        const cases=[['us10','ultimateSmoother',{period:10}],['us20','ultimateSmoother',{period:20}],['us40','ultimateSmoother',{period:40}],['ss20','superSmoother',{shortestCyclePeriod:20}],['ema','exponentialMovingAverage',{smoothingFactor:0.15}]];
        const styles=colors.map((color,index)=>({color,width:index===1?2.2:2,dash:['5,2',undefined,'10,3','5,2','10,3'][index]}));
        const periods=[0,1,2], comparison=[1,3,4];
        const indicators=list=>list.map(index=>({identifier:cases[index][1],params:cases[index][2],outputs:{0:styles[index]}}));
        console.log('*** Begin Patch');
        function add(stem,body){const text=JSON.stringify(body,null,4);console.log('*** Add File: assets/'+stem+'.json\n+'+text.replaceAll('\n','\n+'))}
        add('step-up',require('../../shared/skills/indicator-description/recipes/step-up.json'));
        add('ramp-reversal',{entityKind:'scalar',generatorKind:'sawtooth',sampleCount:256,waveform:{waveformSamples:128,noiseAmplitudeFraction:0,repetitionsCount:1},sawtooth:{minimalValue:100,amplitude:31.75,sawtoothShape:'linear',isBiDirectional:true}});
        add('s01',{...require('../super-smoother/assets/s01.json'),description:'Ultimate Smoother: three critical periods on ANT one-minute trade prices',indicators:indicators(periods)});
        add('s02',{...require('../super-smoother/assets/s02.json'),description:'Ultimate Smoother: a permanent change from 100 to 110 at sample 128',indicators:indicators(periods)});
        add('s03',{description:'Three smoothers on ANT: ULSM(20), Super Smoother(20) and EMA with alpha 0.15',include:'s01.json',indicators:indicators(comparison)});
        add('s04',{description:'Step comparison: ULSM(20), Super Smoother(20) and EMA with alpha 0.15',include:'s02.json',indicators:indicators(comparison)});
        add('s05',{description:'Ultimate Smoother: a slope of +0.25, one flat interval, then −0.25 per sample',include:'s02.json',data:{file:'./ramp-reversal.csv',key:'ramp',mnemonic:'Ramp reversal'},layout:{selection:{from:'2025-06-09',to:'2025-07-31'}}});
        for(const [stem,indices] of [['fr01',periods],['fr02',comparison]]){
        const {layout}=structuredClone(require('../super-smoother/assets/fr01.json'));
        layout.lines=indices.map(index=>({series:cases[index][0],...styles[index],mnemonic:index===4?'EMA (α = 0.15)':undefined}));
        layout.charts=[{title:'Amplitude relative to bin 1 (dB)',yMode:'amplitudeDb',minDb:stem==='fr01'?-75:-95,maxDb:5},{title:'Wrapped phase (degrees)',yMode:'phaseDeg',minDeg:stem==='fr01'?-100:-160,maxDeg:10}];
        add(stem,{description:stem==='fr01'?'Ultimate Smoother: gain and phase at three critical periods':'ULSM(20), Super Smoother(20) and EMA with alpha 0.15',signalLength:1024,indicators:indices.map(index=>{const [key,identifier,params]=cases[index];return {key,identifier,params}}),layout});}
        console.log('*** End Patch');
        NODE
        NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules bash assets/run.sh --svg
    Success. Updated the following files:
    A assets/step-up.json
    A assets/ramp-reversal.json
    A assets/s01.json
    A assets/s02.json
    A assets/s03.json
    A assets/s04.json
    A assets/s05.json
    A assets/fr01.json
    A assets/fr02.json
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-smoother/assets/step-up.csv: Step (scalar, 384 samples, day1), step(100[128] ➜ 110[256])
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-smoother/assets/ramp-reversal.csv: Sawtooth (scalar, 256 samples, day1), 100 + 31.75∙sawtooth(linear, L=128, bidir)
    wrote /tmp/tmp.LjzxkgGpbr/chart-data.json and /tmp/tmp.LjzxkgGpbr/chart-layout.json
    wrote /tmp/tmp.bDIlGMfLKE/chart-data.json and /tmp/tmp.bDIlGMfLKE/chart-layout.json
    wrote /tmp/tmp.z9iN4C5YRC/chart-data.json and /tmp/tmp.z9iN4C5YRC/chart-layout.json
    wrote /tmp/tmp.poLbv3j1J1/chart-data.json and /tmp/tmp.poLbv3j1J1/chart-layout.json
    wrote /tmp/tmp.fuE0gEV7KH/chart-data.json and /tmp/tmp.fuE0gEV7KH/chart-layout.json
    browserType.launch: Target page, context or browser has been closed
    Browser logs:
    
    <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-uTEQks --remote-debugging-pipe --no-startup-window
    <launched> pid=234
    [pid=234][err] [1231/140254.808543:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
    Call log:
      - <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-uTEQks --remote-debugging-pipe --no-startup-window
      - <launched> pid=234
      - [pid=234][err] [1231/140254.808543:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
      - [pid=234] <gracefully close start>
      - [pid=234] <kill>
      - [pid=234] <will force kill>
      - [pid=234] <process did exit: exitCode=null, signal=SIGTRAP>
      - [pid=234] starting temporary directories cleanup
      - [pid=234] finished temporary directories cleanup
      - [pid=234] <gracefully close end>
    
    Check Playwright and Chromium, or use Save SVG in the viewer.
    ✗ (1) • 1.18s

## Activity

    $ NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules bash assets/run.sh --svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-smoother/assets/step-up.csv: Step (scalar, 384 samples, day1), step(100[128] ➜ 110[256])
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-smoother/assets/ramp-reversal.csv: Sawtooth (scalar, 256 samples, day1), 100 + 31.75∙sawtooth(linear, L=128, bidir)
    wrote /tmp/tmp.hOrjRlrvkx/chart-data.json and /tmp/tmp.hOrjRlrvkx/chart-layout.json
    wrote /tmp/tmp.mAzh0OPkdc/chart-data.json and /tmp/tmp.mAzh0OPkdc/chart-layout.json
    wrote /tmp/tmp.ZgQL57s35a/chart-data.json and /tmp/tmp.ZgQL57s35a/chart-layout.json
    wrote /tmp/tmp.GQPO8InsAi/chart-data.json and /tmp/tmp.GQPO8InsAi/chart-layout.json
    wrote /tmp/tmp.VUmshIxAt1/chart-data.json and /tmp/tmp.VUmshIxAt1/chart-layout.json
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-smoother/assets/s01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-smoother/assets/s02.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-smoother/assets/s03.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-smoother/assets/s04.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-smoother/assets/s05.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-smoother/assets/fr01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-smoother/assets/fr02.svg
    ✓ • 3.10s

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-smoother/assets && for name in s01 s02 s03 s04 s05 fr01 fr02; do rg '^loadFile\(' "$name.html" | cut -c1-270; done; python3 - <<'PY'
        import json,re,math
        for stem in ['s01','s02','s03','s04','s05','fr01','fr02']:
         data=json.loads(re.search(r"^loadFile\((.*), 'embedded data'\);",open(stem+'.html').read(),re.M)[1]);print(stem,data.keys())
         if 'series' in data:
          for key,val in data['series'].items():print(key,str(val)[:120])
        PY
        which convert; which rsvg-convert; which pandoc; ls /usr/share/nodejs | rg 'mathjax|katex'; python3 -c 'import numpy,scipy, PIL, cairosvg'
    loadFile({"axisLeft":true,"axisRight":false,"crosshair":true,"description":"Ultimate Smoother: three critical periods on ANT one-minute trade prices","indicatorPanes":[],"linearView":"line","margin":{"bottom":5,"left":0,"right":35,"top":5},"nav":true,"navigationPane":{"
    loadFile({"description":"Ultimate Smoother: three critical periods on ANT one-minute trade prices","series":{"ant":{"type":"trade","mnemonic":"ANT@NASDAQ-GS, US03703U1079, 1min","description":"Anthropic, PBC Class A Common Stock, 1 minute closing price, including global
    loadFile({"axisLeft":true,"axisRight":false,"crosshair":true,"description":"Ultimate Smoother: a permanent change from 100 to 110 at sample 128","indicatorPanes":[],"linearView":"line","margin":{"bottom":5,"left":0,"right":36,"top":5},"nav":true,"navigationPane":{"hasAr
    loadFile({"description":"Ultimate Smoother: a permanent change from 100 to 110 at sample 128","series":{"step":{"type":"scalar","mnemonic":"100 to 110","data":[{"time":"2025-01-02T00:00:00","value":100},{"time":"2025-01-03T00:00:00","value":100},{"time":"2025-01-06T00:0
    loadFile({"axisLeft":true,"axisRight":false,"crosshair":true,"description":"Three smoothers on ANT: ULSM(20), Super Smoother(20) and EMA with alpha 0.15","indicatorPanes":[],"linearView":"line","margin":{"bottom":5,"left":0,"right":35,"top":5},"nav":true,"navigationPane
    loadFile({"description":"Three smoothers on ANT: ULSM(20), Super Smoother(20) and EMA with alpha 0.15","series":{"ant":{"type":"trade","mnemonic":"ANT@NASDAQ-GS, US03703U1079, 1min","description":"Anthropic, PBC Class A Common Stock, 1 minute closing price, including gl
    loadFile({"axisLeft":true,"axisRight":false,"crosshair":true,"description":"Step comparison: ULSM(20), Super Smoother(20) and EMA with alpha 0.15","indicatorPanes":[],"linearView":"line","margin":{"bottom":5,"left":0,"right":36,"top":5},"nav":true,"navigationPane":{"has
    loadFile({"description":"Step comparison: ULSM(20), Super Smoother(20) and EMA with alpha 0.15","series":{"step":{"type":"scalar","mnemonic":"100 to 110","data":[{"time":"2025-01-02T00:00:00","value":100},{"time":"2025-01-03T00:00:00","value":100},{"time":"2025-01-06T00
    loadFile({"axisLeft":true,"axisRight":false,"crosshair":true,"description":"Ultimate Smoother: a slope of +0.25, one flat interval, then −0.25 per sample","indicatorPanes":[],"linearView":"line","margin":{"bottom":5,"left":0,"right":36,"top":5},"nav":true,"navigationP
    loadFile({"description":"Ultimate Smoother: a slope of +0.25, one flat interval, then −0.25 per sample","series":{"ramp":{"type":"scalar","mnemonic":"Ramp reversal","data":[{"time":"2025-01-02T00:00:00","value":100},{"time":"2025-01-03T00:00:00","value":100.25},{"time
    loadFile({"xMode":"period","xScale":"log","minPeriod":2,"maxPeriod":256,"interpolation":"linear","legend":"shared","lines":[{"series":"us10","color":"#ffb74d","width":2,"dash":"5,2"},{"series":"us20","color":"#81c784","width":2.2},{"series":"us40","color":"#ce93d8","wid
    loadFile({"description":"Ultimate Smoother: gain and phase at three critical periods","frequencies":[0.001953125,0.00390625,0.005859375,0.0078125,0.009765625,0.01171875,0.013671875,0.015625,0.017578125,0.01953125,0.021484375,0.0234375,0.025390625,0.02734375,0.029296875,
    loadFile({"xMode":"period","xScale":"log","minPeriod":2,"maxPeriod":256,"interpolation":"linear","legend":"shared","lines":[{"series":"us20","color":"#81c784","width":2.2},{"series":"ss20","color":"#64b5f6","width":2,"dash":"5,2"},{"series":"ema","color":"#ff8a80","widt
    loadFile({"description":"ULSM(20), Super Smoother(20) and EMA with alpha 0.15","frequencies":[0.001953125,0.00390625,0.005859375,0.0078125,0.009765625,0.01171875,0.013671875,0.015625,0.017578125,0.01953125,0.021484375,0.0234375,0.025390625,0.02734375,0.029296875,0.03125
    s01 dict_keys(['description', 'series'])
    ant {'type': 'trade', 'mnemonic': 'ANT@NASDAQ-GS, US03703U1079, 1min', 'description': 'Anthropic, PBC Class A Common Stock,
    ulsm-10 {'type': 'scalar', 'mnemonic': 'ulsm(10)', 'description': 'Ultimate Smoother ulsm(10)', 'data': [{'time': '2026-12-10T08
    ulsm-20 {'type': 'scalar', 'mnemonic': 'ulsm(20)', 'description': 'Ultimate Smoother ulsm(20)', 'data': [{'time': '2026-12-10T08
    ulsm-40 {'type': 'scalar', 'mnemonic': 'ulsm(40)', 'description': 'Ultimate Smoother ulsm(40)', 'data': [{'time': '2026-12-10T08
    s02 dict_keys(['description', 'series'])
    step {'type': 'scalar', 'mnemonic': '100 to 110', 'data': [{'time': '2025-01-02T00:00:00', 'value': 100}, {'time': '2025-01-0
    ulsm-10 {'type': 'scalar', 'mnemonic': 'ulsm(10)', 'description': 'Ultimate Smoother ulsm(10)', 'data': [{'time': '2025-01-02T00
    ulsm-20 {'type': 'scalar', 'mnemonic': 'ulsm(20)', 'description': 'Ultimate Smoother ulsm(20)', 'data': [{'time': '2025-01-02T00
    ulsm-40 {'type': 'scalar', 'mnemonic': 'ulsm(40)', 'description': 'Ultimate Smoother ulsm(40)', 'data': [{'time': '2025-01-02T00
    s03 dict_keys(['description', 'series'])
    ant {'type': 'trade', 'mnemonic': 'ANT@NASDAQ-GS, US03703U1079, 1min', 'description': 'Anthropic, PBC Class A Common Stock,
    ulsm-20 {'type': 'scalar', 'mnemonic': 'ulsm(20)', 'description': 'Ultimate Smoother ulsm(20)', 'data': [{'time': '2026-12-10T08
    ss-20 {'type': 'scalar', 'mnemonic': 'ss(20)', 'description': 'Super Smoother ss(20)', 'data': [{'time': '2026-12-10T08:50:00'
    ema-12-0-15000000 {'type': 'scalar', 'mnemonic': 'ema(12, 0.15000000)', 'description': 'Exponential moving average ema(12, 0.15000000)', '
    s04 dict_keys(['description', 'series'])
    step {'type': 'scalar', 'mnemonic': '100 to 110', 'data': [{'time': '2025-01-02T00:00:00', 'value': 100}, {'time': '2025-01-0
    ulsm-20 {'type': 'scalar', 'mnemonic': 'ulsm(20)', 'description': 'Ultimate Smoother ulsm(20)', 'data': [{'time': '2025-01-02T00
    ss-20 {'type': 'scalar', 'mnemonic': 'ss(20)', 'description': 'Super Smoother ss(20)', 'data': [{'time': '2025-01-02T00:00:00'
    ema-12-0-15000000 {'type': 'scalar', 'mnemonic': 'ema(12, 0.15000000)', 'description': 'Exponential moving average ema(12, 0.15000000)', '
    s05 dict_keys(['description', 'series'])
    ramp {'type': 'scalar', 'mnemonic': 'Ramp reversal', 'data': [{'time': '2025-01-02T00:00:00', 'value': 100}, {'time': '2025-0
    ulsm-10 {'type': 'scalar', 'mnemonic': 'ulsm(10)', 'description': 'Ultimate Smoother ulsm(10)', 'data': [{'time': '2025-01-02T00
    ulsm-20 {'type': 'scalar', 'mnemonic': 'ulsm(20)', 'description': 'Ultimate Smoother ulsm(20)', 'data': [{'time': '2025-01-02T00
    ulsm-40 {'type': 'scalar', 'mnemonic': 'ulsm(40)', 'description': 'Ultimate Smoother ulsm(40)', 'data': [{'time': '2025-01-02T00
    fr01 dict_keys(['description', 'frequencies', 'series', 'signalLength'])
    us10 {'amplitudeDecibel': {'data': [0, 0.002486957876946874, 0.00662693135751534, 0.012412499917916304, 0.019833302614995326,
    us20 {'amplitudeDecibel': {'data': [0, 0.009912438169133625, 0.026356851651648514, 0.04921958319220625, 0.07834312517368892,
    us40 {'amplitudeDecibel': {'data': [0, 0.039307390220803054, 0.10362566894401123, 0.19121297310426544, 0.2997238913601347, 0.
    fr02 dict_keys(['description', 'frequencies', 'series', 'signalLength'])
    ema {'amplitudeDecibel': {'data': [0, -0.018465204993264598, -0.04906637925002577, -0.0915473892882391, -0.14555957768874025
    ss20 {'amplitudeDecibel': {'data': [0, -5.035960945225347e-05, -0.00015957351061371332, -0.0003655617937265523, -0.0007214057
    us20 {'amplitudeDecibel': {'data': [0, 0.009912438169133625, 0.026356851651648514, 0.04921958319220625, 0.07834312517368892,
    /usr/bin/convert
    /usr/bin/pandoc
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
        import numpy,scipy, PIL, cairosvg
    ModuleNotFoundError: No module named 'scipy'
    ✗ (1) • 369ms

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-smoother/assets && python3 - <<'PY'
        import re, json, numpy as np
        for stem in ['s01','s03','s02','s04','s05']:
         data=json.loads(re.search(r"^loadFile\((.*), 'embedded data'\);",open(stem+'.html').read(),re.M)[1])['series'];print(stem,data.keys()); times=np.array([row['time'] for row in next(iter(data.values()))['data']]); values=np.array([[row.get('price',row.get('value')) for row in item['data']] for item in data.values()],dtype=float)
         if stem in ('s01','s03'):
          select=(times>='2026-12-11T09:15')&(times<='2026-12-11T16:15:00'); print(sum(select)); vals=values[:,select]; print('mae', np.mean(abs(vals-vals[0]),axis=1), 'mean abs diff', np.mean(abs(np.diff(vals)),axis=1))
          for time,outputs in zip(times[select],vals.T):
           if '14:45'<=time[11:16]<='15:10' or time[11:16] in ['14:30','15:15','15:30','09:30','09:45','10:30']:print(time[11:16],np.round(outputs,5))
         elif stem=='s05':
          for row in values:print('top',np.argmax(row), np.max(row),'initial err',np.max(abs(row[:128]-values[0,:128])),'reversal err', np.max(abs(row-values[0])),row[127:134],row[-1])
         else:
          for row in values:
           signal=row[128:]; peak=np.argmax(signal); print('baseline, first, 90%, cross, peak k, value, dip, dip k, settle, end',row[127],signal[0],np.argmax(signal>=109),np.where(signal>=110)[0][:1],peak,max(signal),min(signal[peak:]),peak+np.argmin(signal[peak:]),max(np.where(abs(signal-110)>.2)[0],default=-1)+1,signal[-1]);
        PY
        python3 -c 'import PIL, cairosvg'; cat s01.svg | head -c350; git status --short
    s01 dict_keys(['ant', 'ulsm-10', 'ulsm-20', 'ulsm-40'])
    421
    mae [0.         0.13800487 0.20631984 0.28058534] mean abs diff [0.18123636 0.1333384  0.10278716 0.07108815]
    09:30 [119.42    118.14729 117.99127 118.17782]
    09:45 [115.735   115.62688 114.9818  114.81337]
    10:30 [119.925   120.12015 120.07126 120.02009]
    14:30 [119.82    119.86449 119.91426 119.89838]
    14:45 [120.835   120.91714 120.70318 120.5812 ]
    14:46 [120.75    120.94735 120.80663 120.67009]
    14:47 [120.75    120.89016 120.85493 120.73504]
    14:48 [120.585   120.77214 120.84476 120.77003]
    14:49 [120.5     120.60769 120.77444 120.76952]
    14:50 [120.64    120.54323 120.72197 120.76987]
    14:51 [120.7447  120.61102 120.72503 120.79146]
    14:52 [120.8775  120.74444 120.77171 120.83153]
    14:53 [121.2226  120.98712 120.89991 120.91341]
    14:54 [121.19    121.21463 121.05621 121.01484]
    14:55 [121.305   121.33555 121.18472 121.10895]
    14:56 [121.38    121.43095 121.30992 121.20735]
    14:57 [121.35    121.46388 121.40175 121.29387]
    14:58 [121.5481  121.51251 121.4912  121.38239]
    14:59 [121.38    121.52717 121.55121 121.4579 ]
    15:00 [121.66    121.55724 121.60508 121.53027]
    15:01 [121.57    121.62814 121.67074 121.60797]
    15:02 [121.21    121.49301 121.61883 121.62304]
    15:03 [121.43    121.36129 121.53958 121.61525]
    15:04 [121.425   121.37356 121.51422 121.62509]
    15:05 [121.33    121.3565  121.47119 121.6181 ]
    15:06 [121.27    121.29936 121.40532 121.59089]
    15:07 [121.      121.15799 121.28905 121.52799]
    15:08 [121.0665  121.02124 121.16179 121.44755]
    15:09 [121.15    121.0217  121.09989 121.38976]
    15:10 [121.08    121.04863 121.06355 121.33868]
    15:15 [120.3716  120.36046 120.48956 120.81218]
    15:30 [119.64    119.55319 119.63123 119.77844]
    s03 dict_keys(['ant', 'ulsm-20', 'ss-20', 'ema-12-0-15000000'])
    421
    mae [0.         0.20631984 0.32024826 0.28938843] mean abs diff [0.18123636 0.10278716 0.06107439 0.05108814]
    09:30 [119.42    117.99127 118.11059 118.225  ]
    09:45 [115.735   114.9818  115.20331 115.82815]
    10:30 [119.925   120.07126 119.66822 119.53837]
    14:30 [119.82    119.91426 119.80701 119.75327]
    14:45 [120.835   120.70318 120.36087 120.37299]
    14:46 [120.75    120.80663 120.44934 120.42954]
    14:47 [120.75    120.85493 120.52984 120.47761]
    14:48 [120.585   120.84476 120.59234 120.49372]
    14:49 [120.5     120.77444 120.62848 120.49466]
    14:50 [120.64    120.72197 120.64703 120.51646]
    14:51 [120.7447  120.72503 120.66251 120.5507 ]
    14:52 [120.8775  120.77171 120.68418 120.59972]
    14:53 [121.2226  120.89991 120.727   120.69315]
    14:54 [121.19    121.05621 120.79234 120.76768]
    14:55 [121.305   121.18472 120.87021 120.84828]
    14:56 [121.38    121.30992 120.95748 120.92804]
    14:57 [121.35    121.40175 121.04565 120.99133]
    14:58 [121.5481  121.4912  121.13408 121.07485]
    14:59 [121.38    121.55121 121.21686 121.12062]
    15:00 [121.66    121.60508 121.29391 121.20153]
    15:01 [121.57    121.67074 121.3687  121.2568 ]
    15:02 [121.21    121.61883 121.41834 121.24978]
    15:03 [121.43    121.53958 121.4424  121.27681]
    15:04 [121.425   121.51422 121.45666 121.29904]
    15:05 [121.33    121.47119 121.45954 121.30368]
    15:06 [121.27    121.40532 121.44878 121.29863]
    15:07 [121.      121.28905 121.41708 121.25384]
    15:08 [121.0665  121.16179 121.36641 121.22574]
    15:09 [121.15    121.09989 121.31352 121.21438]
    15:10 [121.08    121.06355 121.26391 121.19422]
    15:15 [120.3716  120.48956 120.90495 120.87002]
    15:30 [119.64    119.63123 120.06995 120.10028]
    s02 dict_keys(['step', 'ulsm-10', 'ulsm-20', 'ulsm-40'])
    baseline, first, 90%, cross, peak k, value, dip, dip k, settle, end 100.0 110.0 0 [0] 0 110.0 110.0 0 0 110.0
    baseline, first, 90%, cross, peak k, value, dip, dip k, settle, end 100.0 103.57678349681566 2 [2] 3 112.11503577689561 109.90889253438206 10 8 110.00000000000001
    baseline, first, 90%, cross, peak k, value, dip, dip k, settle, end 100.0 101.99118821291412 3 [4] 7 112.07128692021075 109.91009411241579 21 16 110.00000000000013
    baseline, first, 90%, cross, peak k, value, dip, dip k, settle, end 100.0 101.05120075015043 6 [7] 14 112.07790924968319 109.91007859147562 42 31 110.00000000000439
    s04 dict_keys(['step', 'ulsm-20', 'ss-20', 'ema-12-0-15000000'])
    baseline, first, 90%, cross, peak k, value, dip, dip k, settle, end 100.0 110.0 0 [0] 0 110.0 110.0 0 0 110.0
    baseline, first, 90%, cross, peak k, value, dip, dip k, settle, end 100.0 101.99118821291412 3 [4] 7 112.07128692021075 109.91009411241579 21 16 110.00000000000013
    baseline, first, 90%, cross, peak k, value, dip, dip k, settle, end 100.0 100.39518159550849 8 [10] 13 110.43146569601105 109.98142404752436 27 19 109.99999999999989
    baseline, first, 90%, cross, peak k, value, dip, dip k, settle, end 100.0 101.5 14 [] 201 109.99999999999996 109.99999999999996 201 24 109.99999999999996
    s05 dict_keys(['ramp', 'ulsm-10', 'ulsm-20', 'ulsm-40'])
    top 127 131.75 initial err 0.0 reversal err 0.0 [131.75 131.75 131.5  131.25 131.   130.75 130.5 ] 100.0
    top 128 131.91058041257958 initial err 5.684341886080802e-14 reversal err 0.34653990096057896 [131.75       131.91058041 131.8465399  131.58527191 131.24574895
     130.89671111 130.56883623] 100.0
    top 129 132.0130132883316 initial err 8.526512829121202e-14 reversal err 0.7224903091892543 [131.75       131.95022029 132.01301329 131.92305466 131.72249031
     131.44708945 131.125705  ] 99.99999999999996
    top 130 132.17659534154365 initial err 3.126388037344441e-13 reversal err 1.447025916280296 [131.75       131.97371998 132.12165514 132.17659534 132.15033207
     132.05410093 131.89844428] 100.00000319020977
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
        import PIL, cairosvg
    ModuleNotFoundError: No module named 'cairosvg'
    cat: write error: Broken pipe
    <svg preserveAspectRatio="xMinYMin meet" width="1416" height="529" viewBox="0 0 1416 529" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"><style>
          text { fill: #e0e0e0; font-family: Arial, Helvetica, sans-serif; }
          .axis path, .axis line { stroke: #aaa; }
          .axis text { fill: #aaa; }
          path.candle.up ?? ../
    ✓ • 293ms

## Assistant

The charts show ULSM(20) rising after price turns. I’ll verify the step and frequency measurements independently.

## Activity

    $ assets=$PWD/notes/indicators/john-ehlers/ultimate-smoother/assets; (cd go && go build -o /tmp/ulsm-response "$assets/response.go"); cd "$assets"; for stem in fr01 fr02; do sed 's/1024/2048/' $stem.json | /tmp/ulsm-response /tmp/ulsm-layout.json > /tmp/ulsm-$stem-long.json; done; python3 - <<'PY'
        import numpy as np, math, json,re,cmath
        for stem in ['fr01','fr02']:
         data=json.loads(re.search(r"^loadFile\((.*), 'embedded data'\);",open(stem+'.html').read(),re.M)[1]);long=json.load(open('/tmp/ulsm-'+stem+'-long.json'))
         for name,series in data['series'].items():
          period=20 if name=='ema' else int(name[2:]);angle=np.pi*math.sqrt(2)/period;radius=math.exp(-angle);feedback=2*radius*math.cos(angle);neg=-radius**2;scale=(1+feedback-neg)/4
          def response(frequency):
           delay=np.exp(-2j*np.pi*frequency);den=1-feedback*delay-neg*delay**2
           if name=='ss20':return (1-feedback-neg)*(1+delay)/(2*den)
           if name=='ema':return .15/(1-.85*delay)
           return 1-scale*(1-delay)**2/den
          exact=response(np.arange(1,512)/1024); amp=np.array(series['amplitudeDecibel']['data']);phase=np.array(series['phaseDegrees']['data']);lng=long['series'][name]; diffdb=np.array(lng['amplitudeDecibel']['data'])[1::2];phase2=np.array(lng['phaseDegrees']['data'])[1::2]
          print(name,'db/phase errors',max(abs(amp-20*np.log10(abs(exact)/abs(exact[0])))),max(abs(phase-np.angle(exact,deg=True))), 'long',max(abs(diffdb-diffdb[0]-amp)),max(abs(phase2-phase)),'ranges', min(amp), max(amp),min(phase),max(phase));print('bin peak k,T,dB',amp.argmax()+1,1024/(amp.argmax()+1),max(amp),'bin 32,128',amp[31],phase[31],amp[127],phase[127]);
          low,high=0,.5
          for iteration in range(60):
           mid=(low+high)/2
           if abs(response(mid))**2>.5:low=mid
           else:high=mid
          print('half power T',1/mid,'gain at P',abs(response(1/period)),'gain phase delay at T=32',abs(response(1/32)),np.angle(response(1/32),deg=True),-np.angle(response(1/32))*32/(2*np.pi))
          if name=='us20':print('coefs', angle,radius,scale,feedback,neg,'poles',radius*np.exp(1j*angle),'zeros',np.roots([1-scale,2*scale-feedback,-scale-neg]));print('worked',scale*(95.095-2*94.375+94.815),scale*(93.78-2*95.095+94.375)+feedback*(95.095-94.165977832698))
        PY
        ls -d /usr/lib/*/librsvg*; find /home/dev/.npm /usr/share /home/dev/repos/chi -name 'katex.min.js' -o -name 'tex-svg.js' 2>/dev/null | head -12; gofmt -l response.go; git status --short -uall | head -40
    us10 db/phase errors 7.034373084024992e-13 8.256506589532364e-12 long 5.329070518200751e-13 4.618527782440651e-12 ranges -57.040698092488 1.9962980064592364 -89.95723549041958 -7.807289727719983e-05
    bin peak k,T,dB 78 13.128205128205128 1.9962980064592364 bin 32,128 0.7291688507061388 -2.323222160854041 0.43609043478253984 -48.47515674235079
    half power T 5.414095343776067 gain at P 1.1978119010552368 gain phase delay at T=32 1.0876769288454342 -2.3232221608540518 0.20650863652036014
    us20 db/phase errors 7.460698725481052e-13 2.5693225325085223e-11 long 7.176481631177012e-13 4.760636329592671e-12 ranges -63.26314812911906 2.0624657871635534 -89.9799980525133 -0.0006085061785745968
    bin peak k,T,dB 40 25.6 2.0624657871635534 bin 32,128 1.8750605563036562 -14.035999923039007 -5.156806830830005 -72.6222777003037
    half power T 10.013003199881304 gain at P 1.2180269670507955 gain phase delay at T=32 1.2414196570883937 -14.03599992303903 1.2476444376034692
    coefs 0.2221441469079183 0.8007999231818286 0.8008811787085879 1.5622441978663288 -0.6412805169680226 poles (0.7811220989331644+0.1764335102135368j) zeros [-1.          0.80153479]
    worked 0.9290221673019592 -0.17843370811523118
    us40 db/phase errors 1.2079226507921703e-12 2.631850293255411e-11 long 1.4495071809506044e-12 9.478640095039736e-12 ranges -69.34630281414081 2.0704779192959717 -89.9901776889524 -0.0048322478050061195
    bin peak k,T,dB 20 51.2 2.0704779192959717 bin 32,128 0.7524738490522802 -47.22631301347816 -11.357644854749951 -82.04659981203983
    half power T 19.58520623150941 gain at P 1.2230658924203504 gain phase delay at T=32 1.0921564584228511 -47.2263130134781 4.197894490086942
    ema db/phase errors 2.4868995751603507e-14 1.2168044349891716e-13 long 2.1316282072803006e-14 1.8829382497642655e-13 ranges -21.81539614435152 0.0 -58.211360894514584 -0.16152867179326946
    bin peak k,T,dB 1 1024.0 0.0 bin 32,128 -3.888640245716799 -44.91276285628798 -13.63552921729986 -56.42456217614481
    half power T 38.576063182594126 gain at P 0.4613661288707937 gain phase delay at T=32 0.6386447641620455 -44.91276285628798 3.9922455872255984
    ss20 db/phase errors 1.9326762412674725e-12 8.630252068542177e-11 long 2.4584778657299466e-12 1.2934719961776864e-10 ranges -82.41894678223117 0.0 -127.28714329091892 -1.420044842090236
    bin peak k,T,dB 1 1024.0 0.0 bin 32,128 -0.6307380979965949 -50.20896354540631 -16.266259400096757 -125.2286318635732
    half power T 20.08295735399742 gain at P 0.7041735869212019 gain phase delay at T=32 0.9299559601258448 -50.20896354540633 4.463018981813896
    us20 db/phase errors 7.460698725481052e-13 2.5693225325085223e-11 long 7.176481631177012e-13 4.760636329592671e-12 ranges -63.26314812911906 2.0624657871635534 -89.9799980525133 -0.0006085061785745968
    bin peak k,T,dB 40 25.6 2.0624657871635534 bin 32,128 1.8750605563036562 -14.035999923039007 -5.156806830830005 -72.6222777003037
    half power T 10.013003199881304 gain at P 1.2180269670507955 gain phase delay at T=32 1.2414196570883937 -14.03599992303903 1.2476444376034692
    coefs 0.2221441469079183 0.8007999231818286 0.8008811787085879 1.5622441978663288 -0.6412805169680226 poles (0.7811220989331644+0.1764335102135368j) zeros [-1.          0.80153479]
    worked 0.9290221673019592 -0.17843370811523118
    /usr/lib/x86_64-linux-gnu/librsvg-2.so.2
    /usr/lib/x86_64-linux-gnu/librsvg-2.so.2.50.0
    /home/dev/repos/chi/Proeftuin/assets/mathjax/es5/tex-svg.js
    /home/dev/repos/chi/Mbng/dist/proeftuin/browser/assets/mathjax/es5/tex-svg.js
    /home/dev/repos/chi/Mbng/node_modules/katex/dist/katex.min.js
    /home/dev/repos/chi/Mbng/node_modules/mathjax/es5/tex-svg.js
    ?? fr01.html
    ?? fr01.json
    ?? fr01.svg
    ?? fr02.html
    ?? fr02.json
    ?? fr02.svg
    ?? ramp-reversal.csv
    ?? ramp-reversal.json
    ?? response.go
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
    ?? s04.json
    ?? s04.svg
    ?? s05.html
    ?? s05.json
    ?? s05.svg
    ?? step-up.csv
    ?? step-up.json
    ✓ • 3.31s

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html

## Activity

    Searched the web for site:traders.com John Ehlers The Ultimate Smoother 42 2024 8 15 April

## Activity

    Opened https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-smoother/assets; python3 - <<'PY'
        from xml.etree import ElementTree as ET
        import glob
        for svg in glob.glob('*.svg'):
         root=ET.parse(svg);print(svg,' '.join(''.join(el.itertext()) for el in root.iter('{*}text'))[:430]); print(' '.join(el.text or '' for el in root.findall('.//{*}text'))[:340])
        PY
        ls -lh *.svg; cd ../../../../../; rg -n 'def __init__|class Ultimate|def update' py/indicators/john_ehlers/ultimate_smoother/ultimate_smoother.py; rg '^([a-z]+ )?(INPUT|TEST|EXPECTED|test_input|input_close)' py/indicators/john_ehlers/ultimate_smoother/test_testdata.py | head -3; head -9 py/indicators/john_ehlers/ultimate_smoother/test_testdata.py; ls -l /tmp/AGENTS.md ../Mbng/AGENTS.md; git status --short
    s05.svg
     Ramp reversal  ulsm(10) ulsm(20) ulsm(40) Jun 09 Jun 16 Jun 23 Jun 30 Jul 07 Jul 14 Jul 21 Jul 28 125.50 126.00 126.50 127.00 127.50 128.00 128.50 129.00 129.50 130.00 130.50 131.00 131.50 132.00 132.50 Feb 2025 Mar 2025 Apr 2025 May 2025 Jun 2025 Jul 2025 Aug 2025 Sep 2025 Oct 2025 Nov 2025 Dec 2025
    s02.svg
     100 to 110  ulsm(10) ulsm(20) ulsm(40) Jun 16 Jun 23 Jun 30 Jul 07 Jul 14 Jul 21 Jul 28 Aug 04 Aug 11 Aug 18 Aug 25 Sep 01 99.00 99.50 100.00 100.50 101.00 101.50 102.00 102.50 103.00 103.50 104.00 104.50 105.00 105.50 106.00 106.50 107.00 107.50 108.00 108.50 109.00 109.50 110.00 110.50 111.00 111.50 112.00 112.50 113.00 Feb 2025 Mar 20
    s04.svg
     100 to 110  ulsm(20) ss(20) ema(12, 0.15000000) Jun 16 Jun 23 Jun 30 Jul 07 Jul 14 Jul 21 Jul 28 Aug 04 Aug 11 Aug 18 Aug 25 Sep 01 99.00 99.50 100.00 100.50 101.00 101.50 102.00 102.50 103.00 103.50 104.00 104.50 105.00 105.50 106.00 106.50 107.00 107.50 108.00 108.50 109.00 109.50 110.00 110.50 111.00 111.50 112.00 112.50 113.00 Feb 20
    fr02.svg
    ulsm(20) ss(20) EMA (α = 0.15) Amplitude relative to bin 1 (dB) 2 3 4 5 6 7 8 9 10 20 30 40 50 60 70 80 90 100 200 −80.00 −60.00 −40.00 −20.00 0.00 Period, samples Amplitude, dB Wrapped phase (degrees) 2 3 4 5 6 7 8 9 10 20 30 40 50 60 70 80 90 100 200 −150.00 −100.00 −50.00 0.00 Period, samples Phase, deg °
    s03.svg
     ANT@NASDAQ-GS, US03703U1079, 1min  ulsm(20) ss(20) ema(12, 0.15000000) 09:30 10:00 10:30 11:00 11:30 12:00 12:30 13:00 13:30 14:00 14:30 15:00 15:30 16:00 114.00 114.50 115.00 115.50 116.00 116.50 117.00 117.50 118.00 118.50 119.00 119.50 120.00 120.50 121.00 121.50 122.00 122.50 123.00 Dec 11
    s01.svg
     ANT@NASDAQ-GS, US03703U1079, 1min  ulsm(10) ulsm(20) ulsm(40) 09:30 10:00 10:30 11:00 11:30 12:00 12:30 13:00 13:30 14:00 14:30 15:00 15:30 16:00 114.00 114.50 115.00 115.50 116.00 116.50 117.00 117.50 118.00 118.50 119.00 119.50 120.00 120.50 121.00 121.50 122.00 122.50 123.00 Dec 11
    fr01.svg
    ulsm(10) ulsm(20) ulsm(40) Amplitude relative to bin 1 (dB) 2 3 4 5 6 7 8 9 10 20 30 40 50 60 70 80 90 100 200 −60.00 −40.00 −20.00 0.00 Period, samples Amplitude, dB Wrapped phase (degrees) 2 3 4 5 6 7 8 9 10 20 30 40 50 60 70 80 90 100 200 −100.00 −80.00 −60.00 −40.00 −20.00 0.00 Period, samples Phase, deg °
    -rw-r--r-- 1 dev dev  58K Dec 31 14:03 fr01.svg
    -rw-r--r-- 1 dev dev  57K Dec 31 14:03 fr02.svg
    -rw-r--r-- 1 dev dev 368K Dec 31 14:03 s01.svg
    -rw-r--r-- 1 dev dev  80K Dec 31 14:03 s02.svg
    -rw-r--r-- 1 dev dev 368K Dec 31 14:03 s03.svg
    -rw-r--r-- 1 dev dev  80K Dec 31 14:03 s04.svg
    -rw-r--r-- 1 dev dev  56K Dec 31 14:03 s05.svg
    45:class UltimateSmootherState(NamedTuple):
    79:class UltimateSmoother(Indicator):
    82:    def __init__(self, params: Optional[UltimateSmootherParams] = None) -> None:
    230:    def update(self, sample: float) -> float:
    258:    def update_scalar(self, sample: Scalar) -> Output:
    261:    def update_bar(self, sample: Bar) -> Output:
    264:    def update_quote(self, sample: Quote) -> Output:
    267:    def update_trade(self, sample: Trade) -> Output:
    INPUT_CLOSE = [
    INPUT_HIGH = [
    INPUT_LOW = [
    import math
    
    INPUT_CLOSE = [
        91.500000, 94.815000, 94.375000, 95.095000, 93.780000, 94.625000, 92.530000, 92.750000, 90.315000, 92.470000,
        96.125000, 97.250000, 98.500000, 89.875000, 91.000000, 92.815000, 89.155000, 89.345000, 91.625000, 89.875000,
        88.375000, 87.625000, 84.780000, 83.000000, 83.500000, 81.375000, 84.440000, 89.250000, 86.375000, 86.250000,
        85.250000, 87.125000, 85.815000, 88.970000, 88.470000, 86.875000, 86.815000, 84.875000, 84.190000, 83.875000,
        83.375000, 85.500000, 89.190000, 89.440000, 91.095000, 90.750000, 91.440000, 89.000000, 91.000000, 90.500000,
        89.030000, 88.815000, 84.280000, 83.500000, 82.690000, 84.750000, 85.655000, 86.190000, 88.940000, 89.280000,
    ls: cannot access '/tmp/AGENTS.md': No such file or directory
    -rw-r--r-- 1 dev dev 8856 Nov 25 12:50 ../Mbng/AGENTS.md
    ?? notes/indicators/john-ehlers/ultimate-smoother/
    ✓ • 28ms

## Activity

    $ python3 -B - <<'PY'
        from py.indicators.john_ehlers.ultimate_smoother.ultimate_smoother import UltimateSmoother
        from py.indicators.john_ehlers.ultimate_smoother.test_testdata import INPUT_CLOSE
        indicator=UltimateSmoother();print(list(map(indicator.update,INPUT_CLOSE[:5])))
        import math
        angle=1.414*math.pi/20;radius=math.exp(-1.414*3.14159/20);print(95.095-1.16*(1+2*radius*math.cos(angle)+radius*radius)/4)
        PY
        /usr/bin/python3 -c 'import gi; from gi.repository import Rsvg; import cairo'; ls -d /usr/share/nodejs/* | rg 'markdown|bibtex'; rg -n -i 'alpha|3 /|3/|period\(' ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/content.md | head -14; head -12 ../Mbng/AGENTS.md; ls -la notes/indicators/john-ehlers/ultimate-smoother; rg 'href|<script' notes/indicators/john-ehlers/ultimate-smoother/assets/s01.svg | cut -c1-170 | head -4
    [91.5, 94.815, 94.375, 94.16597783269805, 93.95843370811528]
    94.1659465690598
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
      File "/usr/lib/python3/dist-packages/gi/importer.py", line 133, in create_module
        raise ImportError('cannot import name %s, '
    ImportError: cannot import name Rsvg, introspection typelib not found
    24:$$\text{EMA} = \alpha \times \text{Price} + (1 - \alpha) \times \text{EMA}[1]$$
    28:The performance of an EMA can be compared to the performance of a SuperSmoother by letting alpha be equal to 3 divided by period. The code to plot the comparison of these two smoothers is given in the sidebar, "Plot SuperSmoother And EMA." The comparison chart is shown in Figure 1.
    104:    Period(numericsimple);
    141:aa = 3 / Length;
    157:    Period(numericsimple);
    184:    LowerPeriod(30),
    185:    UpperPeriod(15);
    207:    Period(numericsimple);
    236:    Period(20);
    # AGENTS.md — Coding Agent Instructions for Mbng
    
    ## Repository Overview
    
    Angular 22 monorepo workspace with three projects:
    
    - **`projects/mb`** — Reusable Angular library (charts, theming, indicators, data utilities, KaTeX, color tools). Built with `@angular/build:library`.
    - **`projects/notes`** — SSG documentation/notes site consuming the `mb` library.
    - **`projects/proeftuin`** — Experimental playground app for the `mb` library.
    
    Languages: TypeScript (~5.9.2), SCSS, HTML. Framework: Angular 21 with Angular Material (M3).
    
    total 12
    drwxr-xr-x  3 dev dev 4096 Dec 31 14:01 .
    drwxr-xr-x 14 dev dev 4096 Dec 31 14:01 ..
    drwxr-xr-x  2 dev dev 4096 Dec 31 14:03 assets
    ✓ • 119ms

## Assistant

The FFT agrees with the equations. I’ll add both diagrams and the source records, then inspect the figures.

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-smoother && apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: assets/highpass-cancellation.svg
        +<svg xmlns="http://www.w3.org/2000/svg" width="1060" height="410" viewBox="0 0 1060 410" role="img" aria-labelledby="title desc">
        +  <title id="title">Ultimate Smoother: two paths, one subtraction</title>
        +  <desc id="desc">The present input goes directly to a positive terminal. Its second difference drives a two-pole high-pass filter whose output is subtracted. For a steady ramp the correction vanishes; for an alternating input it cancels the signal in steady state.</desc>
        +  <defs>
        +    <marker id="arrow" markerWidth="9" markerHeight="9" refX="8" refY="4" orient="auto"><path fill="#c0cee0" d="M0 0 8 4 0 8Z"/></marker>
        +  </defs>
        +  <rect width="1060" height="410" rx="14" fill="#101824"/>
        +  <g font-family="Arial, sans-serif" fill="#edf4ff">
        +    <text x="38" y="46" font-size="25" font-weight="bold">Removing a component by subtraction</text>
        +    <g fill="none" stroke="#c0cee0" stroke-width="2.6" marker-end="url(#arrow)">
        +      <path d="M90 124H746"/>
        +      <path d="M165 124V235H248"/>
        +      <path d="M599 235H782V160"/>
        +      <path d="M816 124H904"/>
        +    </g>
        +    <circle cx="165" cy="124" r="5" fill="#c0cee0"/>
        +    <circle cx="782" cy="124" r="32" fill="#192838" stroke="#c0cee0" stroke-width="2"/>
        +    <rect x="251" y="188" width="348" height="94" rx="12" fill="#29271f" stroke="#ffb74d" stroke-width="2"/>
        +    <g text-anchor="middle" font-size="21">
        +      <text x="60" y="131" font-style="italic">xₜ</text>
        +      <text x="427" y="106">Unchanged input</text>
        +      <text x="425" y="224" fill="#ffcf88" font-weight="bold">Two-pole high-pass filter</text>
        +      <text x="425" y="258" font-size="19">Driven by the second difference</text>
        +      <text x="685" y="221" fill="#ffcf88">hₜ</text>
        +      <text x="782" y="133" font-size="28">Σ</text>
        +      <text x="732" y="107" font-size="26">+</text>
        +      <text x="805" y="185" font-size="28" fill="#ffcf88">−</text>
        +      <text x="972" y="131" fill="#95dfaf" font-size="23">yₜ = xₜ − hₜ</text>
        +    </g>
        +    <path stroke="#3c4f64" d="M38 311H1022"/>
        +    <g font-size="19">
        +      <text x="40" y="346" fill="#95dfaf" font-weight="bold">Constant slope</text>
        +      <text x="40" y="378">With aligned history, hₜ = 0 and yₜ = xₜ.</text>
        +      <text x="538" y="346" fill="#95dfaf" font-weight="bold">Alternating +1 and −1</text>
        +      <text x="538" y="378">After transients, hₜ follows xₜ and yₜ tends to 0.</text>
        +    </g>
        +  </g>
        +</svg>
        *** Add File: assets/pole-zero-diagram.svg
        +<svg xmlns="http://www.w3.org/2000/svg" width="980" height="488" viewBox="0 0 980 488" role="img" aria-labelledby="title desc">
        +  <title id="title">Poles and zeros of the Ultimate Smoother at period 20</title>
        +  <desc id="desc">Two poles at 0.78112 plus and minus 0.17643 i lie inside the unit circle. The zeros are on the real axis at minus one and 0.80153. Only the first is on the unit circle.</desc>
        +  <rect width="980" height="488" rx="14" fill="#101824"/>
        +  <g font-family="Arial, sans-serif" fill="#edf4ff">
        +    <text x="32" y="42" font-size="25" font-weight="bold">Ultimate Smoother · P = 20</text>
        +    <g fill="none" stroke-width="1.6">
        +      <circle cx="268" cy="257" r="170" stroke="#92abc4"/>
        +      <path d="M56 257H476M268 66V450" stroke="#71869e"/>
        +      <path d="M268 257L400.79 227.01M268 257L400.79 286.99" stroke="#92abc4" stroke-dasharray="5 4"/>
        +    </g>
        +    <g font-size="17" fill="#bacbe0">
        +      <text x="84" y="287">−1</text><text x="440" y="283">1</text><text x="248" y="281">0</text>
        +      <text x="280" y="86">i</text><text x="280" y="441">−i</text>
        +      <text x="446" y="242">Re</text><text x="231" y="78">Im</text>
        +    </g>
        +    <g stroke="#ffbe65" stroke-width="3.5" stroke-linecap="round">
        +      <path d="M393.79 220.01l14 14m-14 0 14-14M393.79 279.99l14 14m-14 0 14-14"/>
        +      <path d="M520 111l14 14m-14 0 14-14"/>
        +    </g>
        +    <g stroke="#83dcb5" stroke-width="3.5" fill="#101824">
        +      <circle cx="98" cy="257" r="7"/><circle cx="404.26" cy="257" r="7"/><circle cx="527" cy="263" r="7"/>
        +    </g>
        +    <g font-size="21" font-weight="bold">
        +      <text x="554" y="125" fill="#ffbe65">Poles · 0.78112 ± 0.17643 i</text>
        +      <text x="554" y="270" fill="#83dcb5">Zeros · −1 and 0.80153</text>
        +    </g>
        +    <g font-size="19">
        +      <text x="554" y="162">Both have radius 0.80080.</text>
        +      <text x="554" y="191">Each transient mode decays with time.</text>
        +      <text x="554" y="307">The zero at −1 cancels the alternating</text>
        +      <text x="554" y="336">two-sample cycle. The other zero is</text>
        +      <text x="554" y="365">inside the circle, so it gives no null</text>
        +      <text x="554" y="394">at a real sinusoidal frequency.</text>
        +    </g>
        +  </g>
        +</svg>
        *** End Patch
        PATCH
        which bibtex; which bibtool; python3 -c 'import bibtexparser'; cat ../../../../../dev/null 2>/dev/null || true
    Success. Updated the following files:
    A assets/highpass-cancellation.svg
    A assets/pole-zero-diagram.svg
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
        import bibtexparser
    ModuleNotFoundError: No module named 'bibtexparser'
    ✓ • 62ms

## Activity

    Opened https://store.traders.com/stcov321pran.html

## Activity

    Searched the web for site:traders.com 2024 Ehlers "The Ultimate Smoother" April 42 8 pages

## Activity

    Opened https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/

## Activity

    $ NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules node <<'NODE'
        const {chromium}=require('playwright'), fs=require('fs'), path=require('path');
        (async()=>{const browser=await chromium.launch();const page=await browser.newPage({viewport:{width:1600,height:1100}});await page.route(/^https?:/,route=>route.abort());for (const file of fs.readdirSync('notes/indicators/john-ehlers/ultimate-smoother/assets').filter(file=>file.endsWith('.svg'))){await page.goto('file://'+path.resolve('notes/indicators/john-ehlers/ultimate-smoother/assets',file));const svg=page.locator('svg').first();console.log(file,await svg.evaluate(svg=>{const size=svg.getBoundingClientRect();return [...svg.querySelectorAll('text')].filter(node=>{const box=node.getBoundingClientRect();return box.width && (box.left<0||box.right>size.right||box.top<0||box.bottom>size.bottom)}).map(node=>node.textContent)}));await svg.screenshot({path:'/tmp/ulsm-'+file+'.png'});}await browser.close()})();
        NODE
    fr01.svg []
    fr02.svg []
    highpass-cancellation.svg []
    pole-zero-diagram.svg []
    s01.svg []
    s02.svg []
    s03.svg []
    s04.svg []
    s05.svg []
    ✓ • 1.42s

## Activity

    $ montage /tmp/ulsm-{s01,s03,s02,s04,s05,highpass-cancellation,fr01,fr02,pole-zero-diagram}.svg.png -tile 2x -geometry '720x340+4+6' -gravity center -background '#293542' /tmp/ulsm-all.jpg; cat ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/content.md | tail -34; cat notes/indicators/john-ehlers/super-smoother/readme.md | rg '^Ehlers|^Technical Analysis|^## ' | tail -20
    ## About The Author
    
    John Ehlers is a retired electrical engineer and a retired technical analyst, specializing in the application of DSP (digital signal processing) to trading. For more information, see [www.mesasoftware.com](http://www.mesasoftware.com).
    
    ---
    
    The code given in this article is available in the S&C Article Code section of the website, [Traders.com](https://www.traders.com). See the [Traders' Tips](https://www.traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html) coding section of the magazine beginning on page 46 for implementation of John Ehlers' technique in various technical analysis programs and trading platforms.
    
    ---
    
    ## BibTeX
    
    ```bibtex
    @article{ehlers2024ultimate_smoother,
      author  = {Ehlers, John F.},
      title   = {The Ultimate Smoother},
      journal = {Technical Analysis of STOCKS \& COMMODITIES},
      year    = {2024},
      month   = apr,
      volume  = {42},
      number  = {4},
      pages   = {8--15},
      url     = {https://technical.traders.com/archive/article.asp?file=\V42\C04\778EHLE.pdf}
    }
    
    @misc{traders_tips_2024_04,
      author       = {{Technical Analysis of STOCKS \& COMMODITIES}},
      title        = {Traders' Tips, April 2024: The Ultimate Smoother},
      year         = {2024},
      month        = apr,
      howpublished = {online},
      url          = {https://www.traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html}
    }
    ```
    ## History and development
    Ehlers (2014, Figure 1 and the SuperSmoother code sidebar) used closing prices and a ten-bar setting to illustrate the trade-off between noise attenuation and lag. The comparison here uses that version. It is neither the earlier direct-input filter nor an adaptive filter that changes its coefficients as prices arrive.
    ## Purpose and trading applications
    ## Intuition
    Ehlers (2014) described a design inspired by inductors and capacitors. In a damped electrical circuit, energy can pass between magnetic and electric storage while resistance dissipates it. After a voltage change, the measured voltage can pass its final value, reverse and settle, even when the driving voltage has stopped changing.
    ## Parameters
    ## Mathematical formulation
    ## Step response
    ## Frequency response
    Ehlers (2013, chap. 3) compared SS(10) with a five-sample simple moving average (SMA). Figure 6 retains that comparison and adds an exponential moving average (EMA) matched to the **actual half-power frequency** of SS(10). Matching one point makes the cutoff comparable without assuming the remaining responses coincide.
    ## Interpretation and limitations
    ## References
    Ehlers, J. F. (2004). *Cybernetic analysis for stocks and futures: Cutting-edge DSP technology to improve your trading*. Wiley. [Publisher catalog](https://www.wiley-vch.de/en/areas-interest/finance-economics-law/cybernetic-analysis-for-stocks-and-futures-978-0-471-46307-8)
    Ehlers, J. F. (2013). *Cycle analytics for traders: Advanced technical trading concepts*. Wiley. [https://doi.org/10.1002/9781118728611](https://doi.org/10.1002/9781118728611)
    Ehlers, J. F. (2014, January). Predictive and successful indicators. *Technical Analysis of Stocks & Commodities, 32*(1), 16–25. [Article record](https://store.traders.com/stcov321pran.html)
    Technical Analysis, Inc. (2014, January). Traders’ tips. *Technical Analysis of Stocks & Commodities, 32*(1), 56–60. [Issue record](https://store.traders.com/stcov325trti.html) · [Online listings](https://www.traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html)
    ## Appendix A. From analog poles to the digital recurrence
    ## Appendix B. Amplitude, phase and group delay
    ## Appendix C. Initialization and numerical reproduction
    ✓ • 88ms

## Activity

    Viewed image /tmp/ulsm-all.jpg

## Activity

    Opened https://www.mesasoftware.com/papers/UltimateSmoother.pdf

## Activity

    Searched the web for site:traders.com "The Ultimate Smoother" Ehlers April 2024 8 15

## Activity

    Opened https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/

## Reasoning

I'm considering the remaining time and whether I need to add a check script. It doesn't seem necessary, but I definitely need to fix the formula related to the clock dates and use the projection period.

## Assistant

The seven charts and two diagrams are ready. I’ll write the entry around the measured results and explain how to reproduce them.

## Activity

    file changes: Completed · 2 changes
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-smoother/readme.md
    # Ultimate Smoother (ULSM)
    
    The Ultimate Smoother estimates the current level of a scalar series by subtracting a high-pass estimate of its rapid fluctuations. It returns one value in the input's units. On closing prices, the value for a bar becomes available at its close. Later observations do not revise it.
    
    This causal, second-order infinite impulse response (IIR) filter can follow a straight rising or falling line exactly. **When the slope changes, the smoother can continue in the old direction and exceed every observed price.** Both behaviors come from the same subtraction. This entry describes the full-precision, three-sample initialization used by zpano's `ultimateSmoother`.
    
    ## History and development
    
    Ehlers (2004, chap. 13, Figure 13.8) presented a two-pole Super Smoother driven by the current input. In a later treatment of sampling noise, he drove the filter with the average of the current and preceding observations (Ehlers, 2014, Figure 1 and the SuperSmoother code sidebar). That later [Super Smoother](../super-smoother/readme.md) is the comparison here.
    
    In April 2024, Ehlers presented a different way to reduce delay: put a two-pole filter in the path **subtracted** from the price. His Figures 3 and 4 show the construction and a 20-bar example (Ehlers, 2024). The author's manuscript gives the high-pass and Ultimate Smoother functions separately (Ehlers, n.d., Listings 3 and 5). The accompanying platform examples differ in their first few outputs (Technical Analysis, Inc., 2024).
    
    ## Purpose and trading applications
    
    The slope of the line describes the direction of the filtered level. The gap between price and the line measures the component removed by the filter. These answer different questions: a positive slope can coexist with a price below the line.
    
    ![The three estimates rise together in the afternoon but separate as the price turns down around 15:00.](assets/s01.svg)
    
    *Figure 1. ANT one-minute trade prices as supplied in the [shared dataset](../../shared/data/ant.csv), 11 December 2026, 09:15–16:15 local clock time. Short dashes: ULSM(10); solid: ULSM(20); long dashes: ULSM(40). All lines use the same earlier history and price scale.* [Interactive chart](assets/s01.html)
    
    From 14:30 to 15:00 the price rose from 119.82 to 121.66. ULSM(20) rose from 119.914 to 121.605. At 15:01 the price **fell** to 121.57, while the estimate **rose** to 121.671, above the price at both times. At 15:02 even the longer ULSM(40) was still rising, from 121.608 to 121.623, as price fell to 121.21. A change of side relative to the line can come from movement in the line itself.
    
    ### Tracking and smoothness
    
    Compare ULSM(20) with the Super Smoother at the same critical period and an exponential moving average (EMA). The EMA gives the current input weight $\alpha=3/20=0.15$, following Ehlers (n.d., Listing 2). This is not the usual 20-sample span convention $2/21$. The chart legend reports the library's rounded equivalent span of 12 alongside the actual weight.
    
    ![The Ultimate Smoother follows the opening decline more closely than the other estimates but also makes a deeper turn.](assets/s03.svg)
    
    *Figure 2. The same trades and interval as Figure 1. Solid: ULSM(20); short dashes: Super Smoother(20); long dashes: EMA with weight 0.15. Equal nominal settings do not imply equal attenuation.* [Interactive chart](assets/s03.html)
    
    Two measurements separate closeness from smoothness. The first averages the absolute distance from the simultaneous price over the 421 selected observations. The second averages the absolute change in each line over the 420 adjacent pairs. Both are in price units.
    
    | Series | Mean absolute distance from price | Mean absolute one-sample change |
    |---|---:|---:|
    | Price | 0 | 0.1812 |
    | ULSM(10) | 0.1380 | 0.1333 |
    | ULSM(20) | 0.2063 | 0.1028 |
    | ULSM(40) | 0.2806 | 0.0711 |
    | Super Smoother(20) | 0.3202 | 0.0611 |
    | EMA, $\alpha=0.15$ | 0.2894 | 0.0511 |
    
    ULSM(20) stays closer to price than either comparison filter in this interval, but moves more from one observation to the next. Closeness to the current price says nothing about error against the next price. The raw price itself wins the first comparison by definition.
    
    ## Intuition
    
    Ehlers (2024) traced his approach to filters built with inductors and capacitors. In a damped circuit, stored energy can keep the output moving after the driving voltage stops changing. Here the two preceding filter outputs carry memory forward. A sudden change can leave a correction that persists, reverses sign and decays even if the price stays fixed. That motion belongs to the measuring instrument. It requires no corresponding force in the market.
    
    ![A direct path carries the input to a plus sign. A high-pass path carries a correction to a minus sign.](assets/highpass-cancellation.svg)
    
    *Figure 3. Equivalent signal paths, shown schematically. The implementation combines them into one recurrence. The high-pass correction is not a second published line.*
    
    The correction responds to **changes in slope**. A price that rises by exactly one unit on every observation has no such change. An input alternating between positive and negative one changes slope every time. The filter leaves the first input alone and, after a transient, cancels the second. Between these extremes the timing of the correction matters. Subtracting a wave that is partly out of phase with the input can enlarge the result.
    
    ## Parameters
    
    | Public setting | Domain and units | Default | Effect |
    |---|---|---|---|
    | `period` ($P$) | Finite real number ≥ 1, in samples | 20 | Sets the damping and rotation of the recursive response. |
    | `barComponent` | Supported bar field or derived component | Close | Selects the scalar from each bar. |
    | `quoteComponent` | Supported quote component | Mid | Selects the scalar from each quote. |
    | `tradeComponent` | Price or volume | Price | Selects the scalar from each trade. |
    
    Only the selector for the supplied entity applies. Direct scalar input needs none of them. A value of 10.5 sets the coefficients without rounding to 10 or 11. A value of 1 is legal, although a one-sample oscillation cannot be distinguished from a constant at this sampling rate. The shortest distinct sinusoidal period is two samples.
    
    The **critical period** is a design parameter, not a window length, a startup count or necessarily the cycle period at half power. Increasing it from 10 to 40 reduces the motion in Figure 1 but prolongs the response to a new level in Figure 4. A sample is an accepted observation. On irregular trades, 20 samples need not span 20 minutes.
    
    ## Mathematical formulation
    
    Let $x_t$ be the current scalar, $y_t$ its filtered value and $h_t=x_t-y_t$ the component removed. Count accepted inputs from $t=0$. Compute the following constants once, with angles in radians:
    
    $$
    \begin{aligned}
    \theta &= \frac{\sqrt{2}\,\pi}{P}, & a_1 &= e^{-\theta},\\
    c_2 &= 2a_1\cos\theta, & c_3 &= -a_1^2,\\
    c_1 &= \frac{1+c_2-c_3}{4}.
    \end{aligned}
    $$
    
    The printed EasyLanguage function uses $1.414$ and $3.14159$ in the exponential and a cosine of $1.414\times180/P$ **degrees** (Ehlers, n.d., Listing 5). The library uses full-precision $\sqrt{2}$ and $\pi$ in both calculations. The normalization of $c_1$ makes the high-pass gain exactly one at the alternating frequency in exact arithmetic.
    
    ### From two paths to one update
    
    The difference between successive increments is $\Delta^2 x_t=(x_t-x_{t-1})-(x_{t-1}-x_{t-2})$. It drives the high-pass correction:
    
    $$
    h_t=c_1\Delta^2 x_t+c_2h_{t-1}+c_3h_{t-2}.
    $$
    
    Substitute $h_{t-j}=x_{t-j}-y_{t-j}$ in the two feedback terms. Subtracting the result from $x_t$ gives the single update used from $t=3$ onward:
    
    $$
    \begin{aligned}
    y_t={}&(1-c_1)x_t+(2c_1-c_2)x_{t-1}-(c_1+c_3)x_{t-2}\\
         &+c_2y_{t-1}+c_3y_{t-2}.
    \end{aligned}
    $$
    
    The first row uses raw inputs; the second uses filtered outputs. The final plus sign is intentional: $c_3$ is already negative. Shift both histories only after evaluating the whole expression. Two past inputs and two past outputs suffice, regardless of $P$. Feedback can carry an observation's influence far beyond those two samples.
    
    ### Initialization and gaps
    
    Set $y_t=x_t$ for $t=0,1,2$, equivalently $h_t=0$. Each value enters both histories. The first input therefore gives a valid output, but only the fourth uses the recurrence. Reset clears the histories and count, keeping the coefficients. Starting a new calculation at the left edge of a chart need not reproduce the corresponding section of a longer calculation.
    
    The [research prototype](../../../../readme/indicators/john-ehlers/ultimate-smoother/description.md) rejects all nonfinite inputs. In the [Go](../../../../go/indicators/johnehlers/ultimatesmoother/ultimatesmoother.go) and [TypeScript](../../../../ts/indicators/john-ehlers/ultimate-smoother/ultimate-smoother.ts) library updates, a missing `NaN` returns `NaN` for that observation without advancing the count or changing the last valid state. An infinity or a nonfinite calculated result signals an error before the histories change. Zero and negative inputs are valid.
    
    The TradeStation example starts recursion at one-based bar 4. The published TradingView example tests zero-based `bar_index >= 4`, leaving **four** inputs unchanged (Technical Analysis, Inc., 2024, TradeStation and TradingView sections). This distinction can matter more than coefficient rounding near the beginning of a record.
    
    ### Worked example
    
    At $P=20$, $\theta\approx0.222144146908$ and $a_1\approx0.800799923182$. The resulting coefficients are $c_1\approx0.800881178709$, $c_2\approx1.562244197866$ and $c_3\approx-0.641280516968$. The first five [reference closes](../../../../ts/indicators/john-ehlers/ultimate-smoother/testdata.ts) give the following values. Display rounding does not enter the histories.
    
    | $t$ | Input $x_t$ | Correction $h_t$ | Output $y_t$ |
    |---:|---:|---:|---:|
    | 0 | 91.500 | 0 | 91.500 |
    | 1 | 94.815 | 0 | 94.815 |
    | 2 | 94.375 | 0 | 94.375 |
    | 3 | 95.095 | 0.929022167302 | 94.165977832698 |
    | 4 | 93.780 | −0.178433708115 | 93.958433708115 |
    
    At $t=3$ the increment changes from $-0.440$ to $+0.720$, so $h_3=1.160c_1$. At $t=4$ it changes from $+0.720$ to $-1.315$, so $h_4=-2.035c_1+c_2h_3$. The negative correction puts the output above the input. Using the printed constants instead gives $y_3\approx94.165946569060$; a four-sample pass-through gives $95.095$.
    
    ## Step response
    
    The input stays at 100 for indices 0–127, jumps to 110 at index 128 and stays there through 383. Each filter runs continuously. Offset $k=0$ denotes the first new input, not the last old one. Because the old correction is zero, the first new correction is $10c_1$ and the first output is $100+10(1-c_1)$.
    
    ![The short-period filter rises first. All three overshoot 110 by about two units before returning to the new level.](assets/s02.svg)
    
    *Figure 4. [Step input](assets/step-up.csv) in scalar units. The vertical marker at July 1 denotes index 128. Dates are synthetic labels, and connecting segments are not extra observations. Line styles follow Figure 1.* [Interactive chart](assets/s02.html)
    
    All three respond at offset zero, using a change exceeding $10^{-9}$ units as the threshold. Unity constant gain fixes the target at 110. Overshoot is the peak excess divided by the **ten-unit change**, not by 110. Settling is the earliest offset after which all remaining values through $k=255$ lie in $[109.8,110.2]$.
    
    | $P$ | First output | First $k$ at or above 110 | Peak (offset) | Overshoot | Settling offset |
    |---:|---:|---:|---:|---:|---:|
    | 10 | 103.5768 | 2 | 112.1150 (3) | 21.15% | 8 |
    | 20 | 101.9912 | 4 | 112.0713 (7) | 20.71% | 16 |
    | 40 | 101.0512 | 7 | 112.0779 (14) | 20.78% | 31 |
    
    The first change agrees with the coefficient calculation. The correction receives opposite second differences, $+10$ and $-10$, on consecutive samples, then no further drive. Its stored response changes sign, pushing the output above 110. The subsequent troughs are 109.9089, 109.9101 and 109.9101 at offsets 10, 21 and 42. These dips are below the target, not below the starting level. All three final errors are under $5\times10^{-12}$ units. Increasing $P$ stretches the excursion much more than it changes the height.
    
    ![ULSM crosses the new level first and overshoots most. The Super Smoother overshoots slightly and the EMA approaches from below.](assets/s04.svg)
    
    *Figure 5. Identical step, axes and observation horizon. Solid: ULSM(20); short dashes: Super Smoother(20); long dashes: EMA with weight 0.15.* [Interactive chart](assets/s04.html)
    
    The three lines first reach 109, or 90% of the move, at offsets 3, 8 and 14 respectively. The Super Smoother peaks at 110.4315 at offset 13 and settles at 19. The EMA closes 15% of the remaining gap on each update, never overshoots and settles at 24. Judging by the first crossing alone would miss ULSM(20)'s much larger excursion.
    
    ### A slope reversal
    
    A level jump and a change of slope are different stimuli. The [ramp](assets/ramp-reversal.csv) rises from 100 by 0.25 per sample to 131.75 at index 127, repeats 131.75 at 128 and then falls by 0.25 per sample to 100 at 255.
    
    ![The lines coincide on the ascent. The slower estimates peak above 131.75 after the descent starts.](assets/s05.svg)
    
    *Figure 6. Detail around the flat interval ending at index 128 (July 1). The navigator shows the full synthetic input. Units and styles follow Figure 4.* [Interactive chart](assets/s05.html)
    
    On the ascent all three estimates match the input to within $4\times10^{-13}$ units. The two successive changes of slope each give $\Delta^2x_t=-0.25$. ULSM(10) peaks at 131.911 at index 128, ULSM(20) at 132.013 at 129 and ULSM(40) at 132.177 at 130. The input is already down to 131.25 at the last peak. The same filter can track a ramp without delay and still turn late. [Appendix B](#appendix-b-ramp-tracking-and-delay) explains why.
    
    ## Frequency response
    
    For a sinusoid of period $T$ samples, the angular frequency is $\omega=2\pi/T$ radians per sample. Gain is the output amplitude divided by the input amplitude after transients decay. Phase describes the displacement within the cycle. With $z^{-1}$ denoting a one-sample delay, the high-pass subtraction gives
    
    $$
    H(z)=1-\frac{c_1(1-z^{-1})^2}{1-c_2z^{-1}-c_3z^{-2}}.
    $$
    
    At zero frequency, $z=1$ and the correction vanishes. At the Nyquist frequency, $z=-1$ and the correction has gain $4c_1/(1+c_2-c_3)=1$ with no phase shift, so the output vanishes. [Appendix A](#appendix-a-poles-and-zeros) derives these properties from the recurrence.
    
    ![Each response has a small gain peak above zero decibels and increasing attenuation toward the two-sample period.](assets/fr01.svg)
    
    *Figure 7. ULSM(10, 20, 40), with the styles of Figure 1. Amplitude relative to each filter's first nonzero Fourier bin and wrapped phase in degrees. Period increases to the right on a logarithmic scale. The exact two-sample null has no defined phase and is not plotted.* [Interactive chart](assets/fr01.html)
    
    The largest measured bin and the theoretical half-power point answer different questions. The former is a discrete observation. The latter solves $\lvert H(e^{i\omega})\rvert^2=1/2$ relative to unity constant gain, on the side toward shorter periods.
    
    | $P$ | Peak bin | Peak period (samples) | Peak relative to bin 1 (dB) | Half-power period (samples) |
    |---:|---:|---:|---:|---:|
    | 10 | 78 | 13.13 | +2.00 | 5.41 |
    | 20 | 40 | 25.60 | +2.06 | 10.01 |
    | 40 | 20 | 51.20 | +2.07 | 19.59 |
    
    At $T=P=20$ the absolute amplitude ratio is **1.218**, not $1/\sqrt{2}$. A 20-sample oscillation grows by about 22% even though the output looks smoother overall. The critical period labels the design, not a boundary beyond which every oscillation shrinks.
    
    ![At long periods ULSM has less phase displacement, but at eight samples it attenuates less than either comparison filter.](assets/fr02.svg)
    
    *Figure 8. Amplitude and phase for the three filters in Figure 5. Identical frequency bins and input impulse; each amplitude uses its own bin-1 reference.* [Interactive chart](assets/fr02.html)
    
    | Filter | 32-sample phase | Phase delay (samples) | 8-sample amplitude (dB) |
    |---|---:|---:|---:|
    | ULSM(20) | −14.04° | 1.25 | −5.16 |
    | Super Smoother(20) | −50.21° | 4.46 | −16.27 |
    | EMA, $\alpha=0.15$ | −44.91° | 3.99 | −13.64 |
    
    The 32-sample wave is delayed least by ULSM(20), but the eight-sample wave survives much more strongly. The comparison uses Ehlers' settings, not matched cutoffs: the Super Smoother and EMA have half-power periods of 20.08 and 38.58 samples respectively. [Appendix C](#appendix-c-reproducing-the-studies) gives the measurement procedure.
    
    ## Interpretation and limitations
    
    Ehlers' description of zero passband lag (2024, Figure 4) has a precise low-frequency limit: group delay tends to zero as frequency tends to zero. It is not an identity at every frequency in the passband. Figure 8 measures a nonzero delay even for a cycle longer than the critical period.
    
    A crossover can reflect a new price movement, the decay of a previous correction, or both. Figure 5 produces crossings with **no further change in price**. Likewise, applying the smoother to another indicator preserves that indicator's units but need not preserve its bounds. Clipping a smoothed oscillator back into its nominal range would produce a different, nonlinear calculation.
    
    The filter cannot recover movements lost in sampling. It cannot distinguish unwanted noise from a meaningful movement at the same frequency. Evaluating a trading rule would require a specified decision time, execution assumptions, costs and observations outside the interval used to choose the rule. The line measures a filtered level, not the probability that the current direction will persist.
    
    ## References
    
    [BibTeX](references.bib)
    
    Ehlers, J. (n.d.). *The ultimate smoother*. MESA Software. [Author manuscript](https://www.mesasoftware.com/papers/UltimateSmoother.pdf)
    
    Ehlers, J. F. (2004). *Cybernetic analysis for stocks and futures: Cutting-edge DSP technology to improve your trading*. John Wiley & Sons. [Publisher catalog](https://www.wiley-vch.de/en/areas-interest/finance-economics-law/finance-investments-13fi/trading-13fi4/cybernetic-analysis-for-stocks-and-futures-978-0-471-46307-8)
    
    Ehlers, J. F. (2014, January). Predictive and successful indicators. *Technical Analysis of Stocks & Commodities, 32*(1), 16–25. [Article record](https://technical.traders.com/traderstips/articles/predictive-and-successful-indicators-0000006381/)
    
    Ehlers, J. F. (2024, April). The ultimate smoother. *Technical Analysis of Stocks & Commodities, 42*(4), 8–15. [Article record](https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/)
    
    Technical Analysis, Inc. (2024, April). *Traders’ tips: April 2024*. Traders.com. [Platform listings](https://traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html)
    
    ## Appendix A. Poles and zeros
    
    Let $q=z^{-1}$ and $D(q)=1-c_2q-c_3q^2$. For the recursive part operating from zero state, the transformed correction satisfies $D(q)H_{\mathrm{HP}}(z)=c_1(1-q)^2$. Subtracting from the direct path and expanding gives
    
    $$
    H(z)=\frac{(1-c_1)+(2c_1-c_2)q-(c_1+c_3)q^2}{D(q)}.
    $$
    
    The denominator factors as $(1-a_1e^{i\theta}q)(1-a_1e^{-i\theta}q)$. Its roots in the $z$ plane, the poles, are $a_1e^{\pm i\theta}$. For a finite positive $P$, $0<a_1<1$ in exact arithmetic. A disturbance therefore has a decaying envelope proportional to $a_1^k$ after $k$ samples. Its decay time to $1/e$ of the envelope is $-1/\ln a_1=P/(\sqrt{2}\pi)$ samples. This is not the 2% settling time measured in the [step experiment](#step-response). Very large periods can bring the poles too close to unity for the coefficients to remain well resolved in finite precision.
    
    Multiplying the numerator by $z^2$ gives $(1-c_1)(z+1)(z-z_0)$, where $z_0=(c_1+c_3)/(1-c_1)$. A sinusoid corresponds to a point on the unit circle. A zero on that circle cancels its frequency; a zero strictly inside does not.
    
    ![The two poles lie inside the unit circle. One zero lies on the circle at minus one and the other inside near the poles.](assets/pole-zero-diagram.svg)
    
    *Figure 9. Complex plane for ULSM(20), with equal real and imaginary scales. Crosses mark poles and circles mark zeros. The double zero at positive one belongs to the subtracted high-pass filter, not to the smoother.*
    
    ## Appendix B. Ramp tracking and delay
    
    For $x_t=A+Bt$, $\Delta^2x_t=0$. The initial corrections are all zero, so the feedback recurrence gives $h_t=0$ by induction. A constant is the special case $B=0$. If the slope starts only after some other history, the old correction must first decay, as in the [reversal study](#a-slope-reversal).
    
    The same second difference explains the low-frequency behavior. Near zero, $1-e^{-i\omega}=i\omega+O(\omega^2)$, while $D(1)=1-c_2-c_3>0$. Thus
    
    $$
    H(e^{i\omega})=1+\frac{c_1}{D(1)}\omega^2+O(\omega^3).
    $$
    
    The leading change is real and positive. It accounts for gain above unity near zero without a first-order phase shift. For continuous phase $\phi(\omega)=\arg H(e^{i\omega})$ in radians, the phase delay of a sinusoid is $-\phi(\omega)/\omega$ and the group delay of a narrow band is $-d\phi/d\omega$. Since $\phi(\omega)=O(\omega^3)$ here, both delays tend to zero. Neither limit specifies the time of a peak after an abrupt change.
    
    ## Appendix C. Reproducing the studies
    
    The [market settings](../../shared/data/ant-settings.json) feed earlier records to the filters, emit the last 2,048 trades and select the visible interval separately. Both comparisons use the supplied trade price without inferring high, low or adjustment history. The synthetic inputs come from the [step](assets/step-up.json) and [ramp](assets/ramp-reversal.json) recipes.
    
    The first valid output is too early to start an impulse test. The default `ifres` probe would feed one zero and place the impulse in the pass-through branch. The [local frequency helper](assets/response.go) instead feeds **128 zeros** to each library filter before a single impulse of 1,000 followed by 1,023 zeros. It uses the shared Go Fourier calculation and labels each bin with its actual normalized frequency $2k/N$. For $N=1024$, the retained bins are $k=1,\ldots,511$ and the cycle period is $N/k$. Neither DC nor Nyquist is a measured bin.
    
    For complex transform values $F_k$, the chart reports $20\log_{10}(\lvert F_k\rvert/\lvert F_1\rvert)$ and wrapped phase. Bin 1 is close to DC but not identical to it. The analytical comparison filters, using the notation of Appendix A, are
    
    $$
    H_{\mathrm{SS}}(z)=\frac{(1-c_2-c_3)(1+q)}{2D(q)},\qquad
    H_{\mathrm{EMA}}(z)=\frac{\alpha}{1-(1-\alpha)q}.
    $$
    
    Evaluating the three formulas at $\omega=2\pi k/N$ and using the same amplitude reference reproduces the plotted bins within $2\times10^{-12}$ dB and $10^{-10}$ degrees. Doubling the impulse record to 2,048 samples and comparing common frequencies with the same reference changes the results by less than $3\times10^{-12}$ dB and $2\times10^{-10}$ degrees. The half-power periods in the [frequency study](#frequency-response) use the continuous formulas, not rounded bin positions.
    
    From the repository root, with Go, Node.js and [Playwright with Chromium](../../shared/skills/indicator-description/references/indicator-study.md) available:
    
    ```sh
    (cd go && go build ./cmd/istudy)
    bash notes/indicators/john-ehlers/ultimate-smoother/assets/run.sh --svg
    ```
    
    The [runner](assets/run.sh) regenerates both CSVs and the seven standalone HTML charts. Omit `--svg` to skip browser export. Figures 3 and 9 are independent SVG diagrams.
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-smoother/references.bib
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
      url     = {https://technical.traders.com/traderstips/articles/predictive-and-successful-indicators-0000006381/},
      urldate = {2026-12-31}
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
      url     = {https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/},
      urldate = {2026-12-31}
    }
    
    @misc{traderstips2024apr,
      author       = {{Technical Analysis, Inc.}},
      title        = {Traders' Tips: April 2024},
      year         = {2024},
      month        = apr,
      howpublished = {Traders.com},
      url          = {https://traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html},
      urldate      = {2026-12-31}
    }

## Activity

    Opened https://technical.traders.com/traderstips/articles/predictive-and-successful-indicators-0000006381/

## Activity

    Searched the web for site:traders.com "The Ultimate Smoother" Ehlers store April 2024 8

## Activity

    Opened https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/

## Activity

    Searched the web for site:mesasoftware.com "The Ultimate Smoother" Ehlers papers

## Activity

    Searched for 'Code Listing 3' in https://www.mesasoftware.com/papers/UltimateSmoother.pdf

## Assistant

I’ll check the rendered math, links, bibliography, and final file inventory.

## Activity

    $ git status --short; git diff --check; cd notes/indicators/john-ehlers/ultimate-smoother && bash -n assets/run.sh && pandoc -f bibtex -t csljson references.bib | python3 -c 'import json,sys;records=json.load(sys.stdin);print([row["id"] for row in records]);assert len(records)==len({row["id"] for row in records})==5'; pandoc -f markdown+tex_math_dollars -t html --mathml readme.md | python3 -c 'import sys,re; text=sys.stdin.read(); print("MathML expressions",text.count("<math"));print([anchor for anchor in re.findall("href=\"#(.*?)\"",text) if "id=\""+anchor+"\"" not in text])'; node <<'NODE'
        const fs=require('fs'), katex=require('../../../../../Mbng/node_modules/katex');const text=fs.readFileSync('readme.md','utf8');let count=0;for(const match of text.matchAll(/(\${1,2})(.*?)\1/gs)){katex.renderToString(match[2],{displayMode:match[1]==='$$',throwOnError:true});count++} console.log(count,'KaTeX equations');
        NODE
        python3 - <<'PY'
        import re, pathlib, json, xml.etree.ElementTree as ET
        file=pathlib.Path('readme.md').read_text();bib=pathlib.Path('references.bib').read_text(); links=re.findall(r'\]\(([^)]+)\)',file);print('links',len(links));assert all(pathlib.Path(link).exists() for link in links if not link.startswith(('https:', '#')));assert set(re.findall(r'https://[^}]+',bib))==set(link for link in links if link.startswith('https:')); assert re.findall(r'\*Figure (\d+)\.', file)==list('123456789');
        for svg in pathlib.Path('assets').glob('*.svg'):
         ET.parse(svg);assert str(svg) in file
        for chart in pathlib.Path('assets').glob('*.html'):
         assert str(chart) in file and chart.with_suffix('.json').exists() and chart.with_suffix('.svg').exists(); assert '/home/dev/' not in chart.read_text()
        print('Links and figures OK')
        PY
        ls -lh assets/ | tail -10; du -sh .; git ls-files --others --exclude-standard | wc -l
    ?? notes/indicators/john-ehlers/ultimate-smoother/
    ['ehlersMesaUltimateSmoother', 'ehlers2004cyberneticAnalysis', 'ehlers2014predictiveIndicators', 'ehlers2024ultimateSmoother', 'traderstips2024apr']
    MathML expressions 111
    ['appendix-b-ramp-tracking-and-delay', 'appendix-a-poles-and-zeros', 'appendix-c-reproducing-the-studies']
    111 KaTeX equations
    links 42
    Links and figures OK
    -rw-r--r-- 1 dev dev 1.1K Dec 31 14:02 s03.json
    -rw-r--r-- 1 dev dev 368K Dec 31 14:03 s03.svg
    -rw-r--r-- 1 dev dev 573K Dec 31 14:03 s04.html
    -rw-r--r-- 1 dev dev 1.1K Dec 31 14:02 s04.json
    -rw-r--r-- 1 dev dev  80K Dec 31 14:03 s04.svg
    -rw-r--r-- 1 dev dev 551K Dec 31 14:03 s05.html
    -rw-r--r-- 1 dev dev  372 Dec 31 14:02 s05.json
    -rw-r--r-- 1 dev dev  56K Dec 31 14:03 s05.svg
    -rw-r--r-- 1 dev dev 5.8K Dec 31 14:03 step-up.csv
    -rw-r--r-- 1 dev dev  290 Dec 31 14:02 step-up.json
    5.9M    .
    31
    ✓ • 615ms

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-smoother && pandoc -f markdown+gfm_auto_identifiers -t html readme.md | rg '<h2 id="appendix'; rg -n '^## Code Listing' ../../../../../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/mesa/content.md; python3 - <<'PY'
        import re,urllib.request,concurrent.futures
        def check(url):
         try:
          with urllib.request.urlopen(url,timeout=8) as response:
           data=response.read(300000);print(response.status,response.url, re.findall(b'(?is)<title>(.*?)</title>',data)[:1] or data[:8])
         except Exception as error:print(url,error)
        with concurrent.futures.ThreadPoolExecutor(5) as pool:list(pool.map(check,re.findall(r'https://[^}]+',open('references.bib').read())))
        PY
    [WARNING] Could not convert TeX math
      \begin{aligned}
      \theta &= \frac{\sqrt{2}\,\pi}{P}, & a_1 &= e^{-\theta},\\
      c_2 &= 2a_1\cos\theta, & c_3 &= -a_1^2,\\
      c_1 &= \frac{1+c_2-c_3}{4}.
      \end{aligned}
      , rendering as TeX
    [WARNING] Could not convert TeX math \sqrt{2}, rendering as TeX
    [WARNING] Could not convert TeX math
      \begin{aligned}
      y_t={}&(1-c_1)x_t+(2c_1-c_2)x_{t-1}-(c_1+c_3)x_{t-2}\\
           &+c_2y_{t-1}+c_3y_{t-2}.
      \end{aligned}
      , rendering as TeX
    [WARNING] Could not convert TeX math
      H(z)=1-\frac{c_1(1-z^{-1})^2}{1-c_2z^{-1}-c_3z^{-2}}.
      , rendering as TeX
    [WARNING] Could not convert TeX math 1/\sqrt{2}, rendering as TeX
    [WARNING] Could not convert TeX math
      H(z)=\frac{(1-c_1)+(2c_1-c_2)q-(c_1+c_3)q^2}{D(q)}.
      , rendering as TeX
    [WARNING] Could not convert TeX math -1/\ln a_1=P/(\sqrt{2}\pi), rendering as TeX
    [WARNING] Could not convert TeX math
      H(e^{i\omega})=1+\frac{c_1}{D(1)}\omega^2+O(\omega^3).
      , rendering as TeX
    [WARNING] Could not convert TeX math
      H_{\mathrm{SS}}(z)=\frac{(1-c_2-c_3)(1+q)}{2D(q)},\qquad
      H_{\mathrm{EMA}}(z)=\frac{\alpha}{1-(1-\alpha)q}.
      , rendering as TeX
    <h2 id="appendix-a-poles-and-zeros">Appendix A. Poles and zeros</h2>
    <h2 id="appendix-b-ramp-tracking-and-delay">Appendix B. Ramp tracking
    <h2 id="appendix-c-reproducing-the-studies">Appendix C. Reproducing the
    90:## Code Listing 1. SuperSmoother Function
    120:## Code Listing 2. Plot SuperSmoother and EMA
    139:## Code Listing 3. EasyLanguage High Pass Filter Function
    169:## Code Listing 4. EasyLanguage Band Pass Filter
    190:## Code Listing 5. EasyLanguage Function for the UltimateSmoother
    222:## Code Listing 6. UltimateSmoother Example Filter
    https://www.wiley-vch.de/en/areas-interest/finance-economics-law/finance-investments-13fi/trading-13fi4/cybernetic-analysis-for-stocks-and-futures-978-0-471-46307-8 <urlopen error [Errno 1] Operation not permitted>
    https://www.mesasoftware.com/papers/UltimateSmoother.pdf <urlopen error [Errno 1] Operation not permitted>
    https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/ <urlopen error [Errno 1] Operation not permitted>
    https://traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html <urlopen error [Errno 1] Operation not permitted>
    https://technical.traders.com/traderstips/articles/predictive-and-successful-indicators-0000006381/ <urlopen error [Errno 1] Operation not permitted>
    ✓ • 484ms

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-smoother && python3 - <<'PY'
        import re,urllib.request,concurrent.futures
        def check(url):
         try:
          with urllib.request.urlopen(url,timeout=12) as response:
           data=response.read(300000);print(response.status,response.url, re.findall(b'(?is)<title>(.*?)</title>',data)[:1] or data[:8])
         except Exception as error:print(url,error)
        with concurrent.futures.ThreadPoolExecutor(5) as pool:list(pool.map(check,re.findall(r'https://[^}]+',open('references.bib').read())))
        PY
    https://traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html <urlopen error [SSL: CERTIFICATE_VERIFY_FAILED] certificate verify failed: Missing Authority Key Identifier (_ssl.c:1081)>
    https://www.wiley-vch.de/en/areas-interest/finance-economics-law/finance-investments-13fi/trading-13fi4/cybernetic-analysis-for-stocks-and-futures-978-0-471-46307-8 <urlopen error [SSL: CERTIFICATE_VERIFY_FAILED] certificate verify failed: Missing Authority Key Identifier (_ssl.c:1081)>
    https://technical.traders.com/traderstips/articles/predictive-and-successful-indicators-0000006381/ <urlopen error [SSL: CERTIFICATE_VERIFY_FAILED] certificate verify failed: Missing Authority Key Identifier (_ssl.c:1081)>
    https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/ <urlopen error [SSL: CERTIFICATE_VERIFY_FAILED] certificate verify failed: Missing Authority Key Identifier (_ssl.c:1081)>
    https://www.mesasoftware.com/papers/UltimateSmoother.pdf <urlopen error [SSL: CERTIFICATE_VERIFY_FAILED] certificate verify failed: Missing Authority Key Identifier (_ssl.c:1081)>
    ✓ • 515ms

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-smoother && sed -n 's/^ *url *=[ ]*{\([^}]*\)}.*/\1/p' references.bib | while read -r url; do curl -sSL --max-time 12 -w '%{http_code} %{url_effective}\n' "$url" | grep -aEi -o '<title>[^<]*|[0-9]{3} https://[^ ]+|^%PDF-.{3}' | head -3; done
    %PDF-1.7
    200 https://www.mesasoftware.com/papers/UltimateSmoother.pdf
    <title>Wiley-VCH - Cybernetic Analysis for Stocks and Futures
    200 https://www.wiley-vch.de/en/areas-interest/finance-economics-law/finance-investments-13fi/trading-13fi4/cybernetic-analysis-for-stocks-and-futures-978-0-471-46307-8
    <title>Attention Required! | Cloudflare
    403 https://technical.traders.com/traderstips/articles/predictive-and-successful-indicators-0000006381/
    <title>Attention Required! | Cloudflare
    403 https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/
    <title>Attention Required! | Cloudflare
    403 https://traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html
    ✓ • 2.34s

## Activity

    Searched the web for site:store.traders.com "The Ultimate Smoother" John Ehlers April 2024 42 8

## Activity

    Opened https://store.traders.com/stcov424trti3.html

## Activity

    Searched for 'Ultimate Smoother' in https://store.traders.com/ind.html

## Assistant

Three publisher links blocked direct checks. I’ll verify the catalog records before finalizing the bibliography.

## Activity

    $ for url in https://store.traders.com/stcov424trti3.html https://store.traders.com/stcov321pran.html https://www.traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html; do curl -sSL --max-time 12 -w '%{http_code} %{url_effective}\n' "$url" | grep -aEi -o '<title>[^<]*|[0-9]{3} https://[^ ]+|href="[^"]*"[^>]*>[^<]*April 2024[^<]*' | head -5; done; curl -sSL --max-time 12 https://www.mesasoftware.com/papers/UltimateSmoother.pdf | pdftotext - - | grep -iE 'by John|Code Listing 5|UltimateSmoother Function|2024' | head -12
    <title>Stocks & Commodities V. 42:04 (46
    href="ch4a2020.html">Chapter 4 (April 2024)
    200 https://store.traders.com/stcov424trti3.html
    <title>Stocks & Commodities V. 32:1 (16-25): Predictive And Successful Indicators by John F. Ehlers, PhD
    200 https://store.traders.com/stcov321pran.html
    <title>Attention Required! | Cloudflare
    403 https://traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html
    By John Ehlers
    (C) 2004-2024 John F. Ehlers
    (C) 2004-2024 John F. Ehlers
    This transfer function is translated to EasyLanguage code in Code Listing 5. Code Listing
    Code Listing 5. EasyLanguage Function for the UltimateSmoother
    (C) 2004-2024 John F. Ehlers
    ✓ • 2.91s

## Activity

    $ curl -sSL --max-time 12 https://store.traders.com/ch4a2020.html | grep -aioE '.{0,120}(ultimate smoother|stcov42|<title>).{0,120}' | head -16; curl -sSL --max-time 12 https://store.traders.com/stcov424trti3.html | grep -aiE '(<title>|ultimate smoother|<h1)' | cut -c1-230 | head -8
    !DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Strict//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-strict.dtd"><html><head><title>Chapter 4 (April 2024)</title><link rel="stylesheet" type="text/css" href="css-base.css" /><link rel="stylesheet" type="
    100%" class="vertical" id="contents-table"><tr><td width="33%" class="horizontal-seperator vertical-seperator"><a href="stcov42652ex.html"><img src="https://s.turbifycdn.com/aah/traderscom/thumbnail-19254.gif" width="76" height="100" border="0" hs
    7, 52): Explore Your Options by Jay Kaeppel" /></a><div class="name"><a href="stcov42652ex.html" title="Stocks &amp; Commodities V. 42:04 (6
    7, 52): Explore Your Options by Jay Kaeppel</a></div><div class="price-bold">$2.95</div><div id="ys_promoitem" itemid="stcov42652ex" itemcode="V42C04_777KAEP"></div></td><td width="33%" class="horizontal-seperator vertical-seperator"><a href="stc
    15): The Ultimate Smoother by John F. Ehlers" title="Stocks &amp; Commodities V. 42:04 (8
    15): The Ultimate Smoother by John F. Ehlers" /></a><div class="name"><a href="stcov428ulsm.html" title="Stocks &amp; Commodities V. 42:04 (8
    15): The Ultimate Smoother by John F. Ehlers">Stocks & Commodities V. 42:04 (8
    15): The Ultimate Smoother by John F. Ehlers</a></div><div class="price-bold">$3.95</div><div id="ys_promoitem" itemid="stcov428ulsm" itemcode="V42C04_778EHLE"></div></td><td width="33%" class="horizontal-seperator"><a href="stcov42121se.html"><im
    ndex: Confusion Or A Conviction Indicator? by Steve J. Godwin and Louisa C. Schneider" /></a><div class="name"><a href="stcov42121se.html" title="Stocks &amp; Commodities V. 42:04 (16
    ? by Steve J. Godwin and Louisa C. Schneider</a></div><div class="price-bold">$3.95</div><div id="ys_promoitem" itemid="stcov42121se" itemcode="V42C04_779GODW"></div></td></tr><tr><td width="33%" class="horizontal-seperator vertical-seperator"><a
    href="stcov422mara.html"><img src="https://s.turbifycdn.com/aah/traderscom/thumbnail-19257.gif" width="76" height="100" border="0" hs
    21): Market Rap by Emilio Tomasini" /></a><div class="name"><a href="stcov422mara.html" title="Stocks &amp; Commodities V. 42:04 (20
    21): Market Rap by Emilio Tomasini</a></div><div class="price-bold">$2.95</div><div id="ys_promoitem" itemid="stcov422mara" itemcode="V42C04_780TOMA"></div></td><td width="33%" class="horizontal-seperator vertical-seperator"><a href="stc
    27): Testing And Validating A Trading Model by Jacinta Chan, PhD" /></a><div class="name"><a href="stcov422tean.html" title="Stocks &amp; Commodities V. 42:04 (22
    idating A Trading Model by Jacinta Chan, PhD</a></div><div class="price-bold">$3.95</div><div id="ys_promoitem" itemid="stcov422tean" itemcode="V42C04_781CHAN"></div></td><td width="33%" class="horizontal-seperator"><a href="stcov422deri.html"><im
    31): Determining Risk Before It Happens by Perry J. Kaufman" /></a><div class="name"><a href="stcov422deri.html" title="Stocks &amp; Commodities V. 42:04 (28
    <title>Stocks & Commodities V. 42:04 (46�52): Traders� Tips by Technical Analysis, Inc.</title><link rel="stylesheet" type="text/css" href="css-base.css" /><link rel="stylesheet" type="text/css" href="css-element.css" /><link rel=
            <div id="bodyshell"><div id="bodycontent"><div class="breadcrumbs"><a href="index.html">Home</a> &gt; <a href="articles.html">Articles</a> &gt; <a href="volume422024.html">Volume 42 (2024)</a> &gt; <a href="ch4a2020.html">
    </div><div id="caption"><h2 id="itempage-captiontitle">Product Description</h2><div>Traders� Tips by Technical Analysis, Inc.<br /><br />For this month�s Traders� Tips, the focus is John Ehlers� article in this issue, �The Ultimat
    ✓ • 1.31s

## Activity

    $ curl -sSL --max-time 12 https://store.traders.com/stcov428ulsm.html | grep -aiEo '<title>[^<]*|<div id="caption">.{0,275}' | head -2
    <title>Stocks & Commodities V. 42:04 (8
    <div id="caption"><h2 id="itempage-captiontitle">Product Description</h2><div>The Ultimate Smoother by John F. Ehlers<br /><br /><i>First, we introduced you to a super smoother. Here, we introduce an ultimate smoother. It
    ✓ • 517ms

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-smoother && apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: references.bib
        @@
        -  url     = {https://technical.traders.com/traderstips/articles/predictive-and-successful-indicators-0000006381/},
        +  url     = {https://store.traders.com/stcov321pran.html},
        @@
        -  url     = {https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/},
        +  url     = {https://store.traders.com/stcov428ulsm.html},
        @@
        -@misc{traderstips2024apr,
        -  author       = {{Technical Analysis, Inc.}},
        -  title        = {Traders' Tips: April 2024},
        -  year         = {2024},
        -  month        = apr,
        -  howpublished = {Traders.com},
        -  url          = {https://traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html},
        -  urldate      = {2026-12-31}
        +@article{traderstips2024apr,
        +  author  = {{Technical Analysis, Inc.}},
        +  title   = {Traders' Tips},
        +  journal = {Technical Analysis of Stocks \& Commodities},
        +  year    = {2024},
        +  month   = apr,
        +  volume  = {42},
        +  number  = {4},
        +  pages   = {46--52},
        +  url     = {https://store.traders.com/stcov424trti3.html},
        +  urldate = {2026-12-31},
        +  note    = {Accompanying online listings: {TradeStation} and {TradingView} sections}
        *** Update File: readme.md
        @@
        -Ehlers, J. F. (2014, January). Predictive and successful indicators. *Technical Analysis of Stocks & Commodities, 32*(1), 16–25. [Article record](https://technical.traders.com/traderstips/articles/predictive-and-successful-indicators-0000006381/)
        +Ehlers, J. F. (2014, January). Predictive and successful indicators. *Technical Analysis of Stocks & Commodities, 32*(1), 16–25. [Article record](https://store.traders.com/stcov321pran.html)
        @@
        -Ehlers, J. F. (2024, April). The ultimate smoother. *Technical Analysis of Stocks & Commodities, 42*(4), 8–15. [Article record](https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/)
        +Ehlers, J. F. (2024, April). The ultimate smoother. *Technical Analysis of Stocks & Commodities, 42*(4), 8–15. [Article record](https://store.traders.com/stcov428ulsm.html)
        @@
        -Technical Analysis, Inc. (2024, April). *Traders’ tips: April 2024*. Traders.com. [Platform listings](https://traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html)
        +Technical Analysis, Inc. (2024, April). Traders’ tips. *Technical Analysis of Stocks & Commodities, 42*(4), 46–52. [Issue record](https://store.traders.com/stcov424trti3.html)
        *** End Patch
        PATCH
        pandoc -f markdown+gfm_auto_identifiers -t html --mathml readme.md | python3 -c 'import sys,re; text=sys.stdin.read();assert all("id=\""+anchor+"\"" in text for anchor in re.findall("href=\"#(.*?)\"",text));print("Anchors OK; MathML expressions:",text.count("<math"))'; pandoc -f bibtex -t csljson references.bib | python3 -c 'import sys,json,re; records=json.load(sys.stdin); assert len(records)==5 and {row["URL"] for row in records}==set(re.findall(r"https://[^)]+",open("readme.md").read())); print("Five matching bibliography records")'; git status --short --untracked-files=all | tail -11; git diff --check; rg -n ' +$' readme.md references.bib assets/*.{json,go,sh} || true
    Success. Updated the following files:
    M references.bib
    M readme.md
    Anchors OK; MathML expressions: 111
    Five matching bibliography records
    ?? assets/s03.svg
    ?? assets/s04.html
    ?? assets/s04.json
    ?? assets/s04.svg
    ?? assets/s05.html
    ?? assets/s05.json
    ?? assets/s05.svg
    ?? assets/step-up.csv
    ?? assets/step-up.json
    ?? readme.md
    ?? references.bib
    ✓ • 328ms

## Assistant

Implemented the **Ultimate Smoother (ULSM)** encyclopedia entry in `notes/indicators/john-ehlers/ultimate-smoother/`.

- `readme.md` — complete article with mathematical derivations, measured results and three appendices.
- `references.bib` — five verified bibliographic records with matching APA 7 citations.
- `assets/` — seven interactive HTML charts with matching SVGs, two original diagrams, synthetic datasets and a reproducible runner.

**Validation:** Targeted indicator tests passed in all five languages. All 111 mathematical expressions rendered successfully. Frequency-response measurements agree with the analytical transfer functions, and all nine figures were visually inspected.

The frequency study uses corrected initialization without modifying the library or shared CLI tools.

Regenerate the charts with `bash notes/indicators/john-ehlers/ultimate-smoother/assets/run.sh --svg`.

The original research document remains unchanged.
