# Codex conversation

## User

Read `notes/indicators/shared/skills/indicator-description/SKILL.md` and plan entriy on the following Ehlers' indicator:
Ultimate Strength Index using `readme/indicators/john-ehlers/ultimate-strength-index/description.md`, write output to `notes/indicators/john-ehlers/ultimate-strength-index/`.

## Assistant

I’ll read the skill and source, then check neighboring entries.

## Activity

    $ wc -l notes/indicators/shared/skills/indicator-description/SKILL.md readme/indicators/john-ehlers/ultimate-strength-index/description.md; cat notes/indicators/shared/skills/indicator-description/SKILL.md; git status --short; rg --files --hidden notes readme -g 'AGENTS.md'; ls notes/indicators/john-ehlers; ls -la {readme,notes}/indicators/john-ehlers/ultimate-strength-index
       39 notes/indicators/shared/skills/indicator-description/SKILL.md
      401 readme/indicators/john-ehlers/ultimate-strength-index/description.md
      440 total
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
    ls: cannot access 'notes/indicators/john-ehlers/ultimate-strength-index': No such file or directory
    readme/indicators/john-ehlers/ultimate-strength-index:
    total 44
    drwxr-xr-x   2 dev dev  4096 Dec 23 15:40 .
    drwxr-xr-x 100 dev dev  4096 Dec 23 19:33 ..
    -rw-r--r--   1 dev dev 34346 Oct 16 13:00 description.md
    ✗ (2) • 0ms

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

    $ cat notes/indicators/shared/skills/indicator-description/references/bibliography.md; cat notes/indicators/shared/skills/indicator-description/references/writing-style.md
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
    ✓ • 0ms

## Activity

    $ cd notes/indicators/shared/skills/indicator-description/references; tail -25 bibliography.md; cat mathematics.md; head -20 illustration-planning.md
    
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
    ✓ • 0ms

## Activity

    $ sed -n '1,125p' readme/indicators/john-ehlers/ultimate-strength-index/description.md
    # Ultimate Strength Index: research prototype master reference
    
    The Ultimate Strength Index (USI) is John F. Ehlers' low-lag variation of RSI, published in November 2024. It separates upward and downward one-bar price changes, averages each over four bars, applies independent UltimateSmoothers, and normalizes the difference of the filtered strengths by their sum. This master consumes one close per `update` and returns a single scalar USI. It uses only standard Python and contains its own smoother, so no sibling indicator module is needed when converting it.
    
    The numeric authority is the November article's EasyLanguage code and the matching TradeStation Traders' Tip. Following the user's established preference, coefficients use full-precision `math.pi` and `math.sqrt(2.0)`. Startup is defined explicitly below because the supplied 252-close record has no preceding chart history. The master preserves the article's **four-bar pre-average**, **strict 0.01 tests on both strengths**, and **persistent previous USI when the guard fails**. These details matter as much as the smoother recurrence.
    
    ## 1. Sources and scope
    
    - [November 2024 article](../../tasc/2024-11-ultimate-strength-index-(usi)/content.md), *Ultimate Strength Index (USI) — Less Lag, More Data*, John F. Ehlers, Technical Analysis of Stocks & Commodities, 42(11), pages 8–12.
    - [November Traders' Tips](../../tasc/2024-11-ultimate-strength-index-(usi)/tips/tips.md) and [TradeStation code](../../tasc/2024-11-ultimate-strength-index-(usi)/tips/TradeStation_USI.els), which repeats the source smoother and USI algorithm.
    - [TradingView](../../tasc/2024-11-ultimate-strength-index-(usi)/tips/TradingView_USI.pine), [NinjaTrader USI](../../tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/UltimateStrengthIndex.cs), [NinjaTrader smoother](../../tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/UltimateSmoother.cs), [NinjaTrader SMA](../../tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/@SMA.cs), [MetaStock](../../tasc/2024-11-ultimate-strength-index-(usi)/tips/MetaStock_USI.txt), [RealTest](../../tasc/2024-11-ultimate-strength-index-(usi)/tips/RealTest_USI.rts), [NeuroShell](../../tasc/2024-11-ultimate-strength-index-(usi)/tips/NeuroShell_USI.txt), [Zorro USI](../../tasc/2024-11-ultimate-strength-index-(usi)/tips/Zorro_USI_Indicator.c), [Zorro smoother](../../tasc/2024-11-ultimate-strength-index-(usi)/tips/Zorro_UltimateSmoother.c), and [Excel workbook](../../tasc/2024-11-ultimate-strength-index-(usi)/tips/UltimateStrengthIndex.xlsm). These platform versions differ in important respects, recorded in Section 8. Workbook macros are not executed as the numeric authority.
    - [April 2024 Ultimate Smoother article](../../tasc/2024-04-the-ultimate-smoother/content.md) and its [Mesa paper](../../tasc/2024-04-the-ultimate-smoother/mesa/content.md), which supply the cancellation-filter derivation used below. Their recurrence is also repeated in the November article.
    - [January 2022 improved RSI article](../../tasc/2022-01-(yet-another)-improved-rsi/content.md), cited by November and used here to explain the Hann-filtered comparison without requiring access to that original document.
    
    There is no `mesa/` paper or book chapter supplied inside the November USI folder. The further-reading books and articles are listed in the bibliography; no unsupplied chapter equations are invented. All three explicit November RSI/MyRSI/USI equations, the complete source coefficient and recursive definitions, the four-bar averages, and the conditional USI assignment are recorded here. Extra transfer-function and delay equations are identified as derivations or as April source context. RSIH is explanatory context, not an additional output implemented in this folder.
    
    ## 2. From RSI to a centered strength balance
    
    For close $C_t$ and the preceding close $C_{t-1}$, define upward and downward strength by the article's branches:
    
    $$SU_t=\begin{cases}C_t-C_{t-1},&C_t>C_{t-1},\\0,&\text{otherwise},\end{cases}
    \qquad
    SD_t=\begin{cases}C_{t-1}-C_t,&C_t<C_{t-1},\\0,&\text{otherwise}.\end{cases}$$
    
    Equivalently, with $\Delta_t=C_t-C_{t-1}$,
    
    $$SU_t=\max(\Delta_t,0),\qquad SD_t=\max(-\Delta_t,0).$$
    
    The raw strengths are nonnegative, one is zero on each changing bar, and both are zero on an unchanged bar. `SD` means **strength down**, not standard deviation. These are absolute price differences, not returns, percentages, highs/lows, or volume-weighted moves.
    
    The article writes its normalized RSI as
    
    $$\boxed{\mathrm{RSI}=\frac{\operatorname{Avg}(SU)}{\operatorname{Avg}(SU)+\operatorname{Avg}(SD)}.}$$
    
    If the denominator is positive, zero upward average gives RSI 0 and zero downward average gives RSI 1. Classical displayed RSI multiplies by 100. The article's generic `Avg` notation describes the strength-average construction; this master does not add a separate traditional RSI or replace USI with Wilder's exponential averaging.
    
    Ehlers maps the balance point to zero by dilation and translation:
    
    $$\mathrm{MyRSI}=2\mathrm{RSI}-1
    =\frac{2\operatorname{Avg}(SU)-\operatorname{Avg}(SU)-\operatorname{Avg}(SD)}
    {\operatorname{Avg}(SU)+\operatorname{Avg}(SD)}.$$
    
    The resulting explicit November equation is
    
    $$\boxed{\mathrm{MyRSI}=\frac{\operatorname{Avg}(SU)-\operatorname{Avg}(SD)}
    {\operatorname{Avg}(SU)+\operatorname{Avg}(SD)}.}$$
    
    The conceptual USI equation replaces those averages by UltimateSmoother filtering:
    
    $$\boxed{\mathrm{USI}=\frac{\operatorname{Ult}(SU)-\operatorname{Ult}(SD)}
    {\operatorname{Ult}(SU)+\operatorname{Ult}(SD)}.}$$
    
    The executable article adds a four-bar preliminary average to each path and a conditional assignment. Omitting either gives a different algorithm. Filtering takes place **before division**, not by smoothing an already calculated RSI; a nonlinear normalization does not commute with filtering.
    
    ## 3. Complete executable USI calculation
    
    ### 3.1 Four-bar preprocessing
    
    The code passes `Average(SU,4)` and `Average(SD,4)` to the two smoothers. Thus
    
    $$A^u_t=\frac{SU_t+SU_{t-1}+SU_{t-2}+SU_{t-3}}4,\qquad
    A^d_t=\frac{SD_t+SD_{t-1}+SD_{t-2}+SD_{t-3}}4.$$
    
    Let $\mathcal U_P$ denote the UltimateSmoother of critical period $P=\text{Length}$. The filtered strengths are
    
    $$U_t=\mathcal U_P(A^u)_t,\qquad D_t=\mathcal U_P(A^d)_t.$$
    
    $U_t$ corresponds to `USU`, and $D_t$ to `USD`. They use **separate filter state**, the same configured period, and one update per observed bar on each path. The short SMA length is always four, independent of Length. No further filter is applied to the normalized result.
    
    ### 3.2 Conditional assignment and persistent output
    
    The source initializes `USI(0)` and assigns it only when its entire condition passes. With $\varepsilon=0.01$, define
    
    $$G_t=(U_t+D_t\ne0)\;\land\;(U_t>\varepsilon)\;\land\;(D_t>\varepsilon).$$
    
    The exact stream definition is
    
    $$\boxed{I_t=\begin{cases}
    \dfrac{U_t-D_t}{U_t+D_t},&G_t,\\[4pt]
    I_{t-1},&\text{otherwise},
    \end{cases}\qquad I_{-1}=0.}$$
    
    The inequality is **strict**. A filtered strength equal to 0.01 fails the condition. The threshold is applied to each filtered strength, not their absolute values and not merely the sum. The denominator test is retained exactly even though the two positive-threshold tests imply a positive sum for ordinary finite values.
    
    When the condition fails, the prior value persists. This is not an instruction to set zero, clamp to an endpoint, return NaN, or skip updating filter histories. A completely flat record initialized from zero produces zero throughout. A purely rising or falling record can also stay at the initialized zero because the opposite strength never exceeds the threshold. After a mixed record has produced a nonzero USI, a later insufficient-strength interval holds that last value. The usual RSI intuition that uninterrupted gains must produce +1 therefore does not describe this guarded source code.
    
    Both raw strengths are nonnegative, but the cancellation IIR can overshoot below zero. Those negative filtered values fail the positive-threshold gate. A successful update uses two positive values, so in exact arithmetic $-1<I_t<1$; held initialized or prior values stay within $[-1,1]$. Binary64 can round a value extremely close to an endpoint onto that endpoint. The implementation does not clamp or rescale to 0–100. The black zero plot in the article is a visual balance reference, not a second computed output.
    
    ### 3.3 Units and partial loss of scale invariance
    
    The ratio is dimensionless. Without the fixed gate, multiplying all price changes by a positive constant would multiply $U_t$ and $D_t$ equally, leaving the ratio unchanged. Translating prices by a constant also leaves changes unchanged, subject to ordinary floating-point subtraction effects.
    
    The fixed 0.01 threshold is in **price-change units**, not relative tolerance units. Scaling prices enough to move strengths across that threshold changes when the ratio updates. The article's normalization is useful across instruments, but the executable gate prevents complete scale invariance. It is not replaced by machine epsilon, a percentage, or a tick-size setting in this master.
    
    ## 4. UltimateSmoother equations and physical background
    
    ### 4.1 Critical period and printed coefficients
    
    A bar is one sample. Frequency $f$ in cycles per bar, wavelength $P$ in bars and angular frequency $\omega$ satisfy
    
    $$P=1/f,\qquad \omega=2\pi f=2\pi/P.$$
    
    The Nyquist wavelength is two bars. The critical period labels the gradual transition between slowly varying components and fast components, not an exact brick-wall cutoff or a rolling-window count. The November source repeats these EasyLanguage coefficients:
    
    $$a_1=\exp\!\left(-\frac{1.414\times3.14159}{P}\right),\qquad
    b_1=2a_1\cos\!\left(\frac{1.414\times180}{P}\text{ degrees}\right),$$
    
    $$c_2=b_1,\qquad c_3=-a_1^2,\qquad c_1=\frac{1+c_2-c_3}{4}.$$
    
    EasyLanguage cosine takes degrees. The exponent uses the printed pi approximation, while the degree cosine implicitly uses the full degrees-to-radians conversion. Replacing both with a truncated-pi radian angle is not bitwise identical to the literal listing.
    
    ### 4.2 Full-precision policy used by this master
    
    The established user preference is to replace the truncated constants by the mathematical constants. In radians:
    
    $$\boxed{\theta=\frac{\sqrt2\,\pi}{P},\qquad a_1=e^{-\theta},\qquad
    c_2=2a_1\cos\theta,\qquad c_3=-a_1^2,\qquad c_1=\frac{1+c_2-c_3}{4}.}$$
    
    The code computes `SQRT_TWO = math.sqrt(2.0)` and `PI = math.pi`. Ports should use their standard binary64 constants and square-root/exponential/cosine operations. These substitutions preserve filter design, recurrence and source startup but slightly change coefficients and expected values from literal-constant platform implementations. The fixture oracle explicitly makes the same substitutions when evaluating the article expressions. No claim of identical values across differing constants or platform initial histories is made.
    
    ### 4.3 Complete source recurrence and startup
    
    For one smoothed input stream $x_t$ and output $y_t$, the source recurrence is
    
    $$\boxed{\begin{aligned}
    ✓ • 0ms

## Activity

    $ sed -n '33,54p;125,231p' readme/indicators/john-ehlers/ultimate-strength-index/description.md
    $$\boxed{\mathrm{RSI}=\frac{\operatorname{Avg}(SU)}{\operatorname{Avg}(SU)+\operatorname{Avg}(SD)}.}$$
    
    If the denominator is positive, zero upward average gives RSI 0 and zero downward average gives RSI 1. Classical displayed RSI multiplies by 100. The article's generic `Avg` notation describes the strength-average construction; this master does not add a separate traditional RSI or replace USI with Wilder's exponential averaging.
    
    Ehlers maps the balance point to zero by dilation and translation:
    
    $$\mathrm{MyRSI}=2\mathrm{RSI}-1
    =\frac{2\operatorname{Avg}(SU)-\operatorname{Avg}(SU)-\operatorname{Avg}(SD)}
    {\operatorname{Avg}(SU)+\operatorname{Avg}(SD)}.$$
    
    The resulting explicit November equation is
    
    $$\boxed{\mathrm{MyRSI}=\frac{\operatorname{Avg}(SU)-\operatorname{Avg}(SD)}
    {\operatorname{Avg}(SU)+\operatorname{Avg}(SD)}.}$$
    
    The conceptual USI equation replaces those averages by UltimateSmoother filtering:
    
    $$\boxed{\mathrm{USI}=\frac{\operatorname{Ult}(SU)-\operatorname{Ult}(SD)}
    {\operatorname{Ult}(SU)+\operatorname{Ult}(SD)}.}$$
    
    The executable article adds a four-bar preliminary average to each path and a conditional assignment. Omitting either gives a different algorithm. Filtering takes place **before division**, not by smoothing an already calculated RSI; a nonlinear normalization does not commute with filtering.
    
    $$\boxed{\begin{aligned}
    y_t={}&(1-c_1)x_t+(2c_1-c_2)x_{t-1}-(c_1+c_3)x_{t-2}\\
    &+c_2y_{t-1}+c_3y_{t-2}.
    \end{aligned}}$$
    
    The source runs the recurrence for one-based `CurrentBar >= 4`; for the first three standalone samples it returns its current input:
    
    $$y_t=x_t,\qquad t=0,1,2.$$
    
    Histories are updated on these startup samples. Recursion begins at zero-based index 3, uses two previous **raw averaged strengths** and two previous **filtered strengths**, and retains the negative sign of $c_3$. Updating a shared filter twice on a bar, substituting previous outputs for previous raw inputs, or beginning recursion one bar later changes the indicator.
    
    ### 4.4 Cancellation transfer functions from the April derivation
    
    The prerequisite April article writes the UltimateSmoother as the unchanged input minus a highpass response:
    
    $$\boxed{H_{\mathrm{US}}(z)=1-
    \frac{c_1(1-2z^{-1}+z^{-2})}{1-c_2z^{-1}-c_3z^{-2}}.}$$
    
    Putting this over a common denominator gives its complete closed form:
    
    $$\boxed{H_{\mathrm{US}}(z)=
    \frac{(1-c_1)+(2c_1-c_2)z^{-1}-(c_1+c_3)z^{-2}}
    {1-c_2z^{-1}-c_3z^{-2}}.}$$
    
    $z^{-1}$ is one bar of delay. The complementary highpass has numerator $c_1(1-z^{-1})^2$. Its two zeros at zero frequency remove constant and linear-ramp components. In derived notation,
    
    $$H_{\mathrm{HP}}(z)=\frac{c_1(1-z^{-1})^2}{1-c_2z^{-1}-c_3z^{-2}},
    \qquad H_{\mathrm{US}}(z)=1-H_{\mathrm{HP}}(z).$$
    
    The derived poles are $a_1e^{\pm j\theta}$. In exact arithmetic their radius is below one for finite positive periods, giving damped recursive memory. The derived e-folding scale is $P/(\sqrt2\pi)$ bars. At DC, $H_{\mathrm{US}}(1)=1$; at Nyquist, $H_{\mathrm{US}}(-1)=0$. Long periods place poles closer to the unit circle, affecting filtering character and transients without requiring that many samples before output is defined. Very large periods can lose coefficient resolution in finite precision; the reference cases extend through 252.
    
    ### 4.5 Inductors, capacitors, and cancellation
    
    Ehlers connects his smoother to analog filters made from inductors and capacitors. Slow physical filters store energy while magnetic and electric fields build up, explaining their delayed response. For physical context the standard energy expressions are
    
    $$E_L=\tfrac12LI^2,\qquad E_C=\tfrac12CV^2.$$
    
    A large woofer responds to slower sound cycles, while a small tweeter handles faster ones. In digital filtering, previous outputs play the role of stored state. The UltimateSmoother leaves an unchanged input path and subtracts an estimate of fast fluctuations: the highpass output is near zero at low frequencies, while at high frequencies it approaches the input and cancels it. This physical analogy explains low lag; no circuit energy or speaker simulation is calculated by USI.
    
    ```mermaid
    flowchart LR
        X[One averaged strength stream] --> A[Unchanged path]
        X --> HP[Two-pole highpass]
        A --> SUB[Subtract highpass response]
        HP --> SUB
        SUB --> Y[UltimateSmoother output]
    ```
    
    Cancellation filters are not convex averages and can overshoot. The November article emphasizes that reducing lag compromises smoothing efficiency: its SU/SD inputs are ragged, prompting the extra four-bar SMA. The two USI paths share the same filter design but maintain independent memory.
    
    ### 4.6 What the lag claim means
    
    The derived low-frequency behavior is $H_{\mathrm{HP}}(e^{j\omega})=O(\omega^2)$ and $H_{\mathrm{US}}(e^{j\omega})=1+O(\omega^2)$. Its limiting group delay at zero frequency is zero; phase shift is not exactly zero at every finite frequency. Group delay is $\tau_g(\omega)=-d\arg H(e^{j\omega})/d\omega$.
    
    The fixed four-bar SMA has transfer function
    
    $$H_4(z)=\frac{1+z^{-1}+z^{-2}+z^{-3}}4.$$
    
    As a symmetric FIR it has a group delay of $(4-1)/2=1.5$ bars away from its zeros and phase discontinuities. The source describes its practical lag penalty as about two bars. Each linear strength path has transfer $H_4(z)H_{\mathrm{US}}(z)$. The complete USI adds nonlinear gain/loss separation, division and conditional persistence, so it has no single linear time-invariant transfer function or universal lag value. Zero crossing timing also depends on data, length and held-output intervals. Low lag is not future-data access or a guarantee that every reversal is identified without delay.
    
    ## 5. RSIH comparison and article application
    
    The November article compares USI with MyRSIH from January 2022. For an RSIH length $N$, the supplied January listing weights one-bar strengths with the Hann window
    
    $$w_k=1-\cos\!\left(\frac{2\pi k}{N+1}\right),\qquad k=1,\ldots,N.$$
    
    $$CU_t=\sum_{k=1}^{N}w_k SU_{t-k+1},\qquad
    CD_t=\sum_{k=1}^{N}w_k SD_{t-k+1},\qquad
    \mathrm{MyRSIH}_t=\frac{CU_t-CD_t}{CU_t+CD_t}$$
    
    when the denominator is nonzero; the source retains its prior value otherwise. January's classical RSI expression is $100-100/(1+CU/CD)$, algebraically equivalent to $100CU/(CU+CD)$ when defined. The common Hann normalization cancels from the ratio. This comparison is a finite weighted window with delay, whereas USI uses four-bar preprocessing followed by recursive cancellation filtering. Neither the Hann filter nor a separate RSIH output is implemented here.
    
    In the November figures, USI Length 28 is compared with MyRSIH Length 14. The article reports USI zero crossings about three bars earlier in that example. Length 112 is four times the swing setting and is used to reduce trend whipsaws. Those chart observations are examples, not guaranteed timing properties or separate parameter defaults; the actual EasyLanguage default remains 14.
    
    The article discusses using zero crossings for bullish/bearish transitions and comparing USI to itself delayed by two bars to approach detection of swing peaks and valleys. The comparison value would be $I_{t-2}$, which requires two prior USI outputs. This master returns only $I_t$: strategies, delayed overlays, buy/sell markers and peak detectors are not additional indicator outputs. A positive held output means the last accepted balance was bullish; it does not prove that today's filtered strengths passed the gate.
    
    ## 6. Configuration, initialization and output contract
    
    | Parameter | Shortcut | Default | Accepted values | Meaning |
    |---|---|---:|---|---|
    | `length` | `L` | 14.0 | Finite real number at least 1 | Critical period of both strength UltimateSmoothers, in bars. |
    
    Fractional Length is valid because it only sets coefficients. The preliminary window is always four bars. The article does not state a minimum; the master adopts the minimum of one shown by the supplied NinjaTrader and TradingView controls. Periods 1–2 serve as boundary tests, and several-bar periods are easier to interpret as filters. MetaStock's narrower 4–150 UI range is a platform choice. There is no artificial upper cap; ordinary finite-precision limitations apply.
    
    `PREAVERAGE_LENGTH=4` and `MINIMUM_STRENGTH=0.01` are fixed source constants, not configuration axes. Do not replace 0.01 with `syminfo.mintick` or machine epsilon when testing these fixtures.
    
    `UltimateStrengthIndex(length=14)` owns two smoother instances, two four-slot strength rings, their shared write index, the preceding close and the last scalar USI. `update(close)` consumes one finite closing price and returns one float. Zero and negative price levels are valid. A NaN or infinity is rejected before any state changes. `reset()` restores all startup state. Length is read-only; construct a fresh instance to change configuration.
    
    ### 6.1 Exact standalone startup policy
    
    The chart listing reads `Close[1]` and four historical strengths, but no prehistory is supplied with `INPUT_CLOSE`. This master defines its standalone initialization as follows:
    
    1. Before the first close, the previous close is absent, the last USI is 0, and both four-slot strength histories are filled with zero.
    2. The first close establishes the baseline and supplies $SU_0=SD_0=0$. It is not compared to an invented zero price.
    3. For the early four-bar averages, unobserved preceding strengths are zero and the divisor remains 4. Equivalently, $SU_t=SD_t=0$ for negative standalone indices.
    4. Both smoothers receive an input on every observed close. At indices 0, 1 and 2 they pass through their current averages, then recurse starting at index 3.
    5. On every bar, evaluate the exact source guard and either update or retain the initialized/persisted USI.
    
    This defines a finite scalar from the first observation, so **`warmup_bars=0`** and **no expected fixture has a leading NaN**. `is_primed` is false before the first observation and true afterward. Primed means the standalone output is defined; it does not promise settled filter transients, four independently observed changes, or a successful guard on that bar. A first-bar value 0 and later held values are valid stateful source outputs, not unavailable results.
    
    A longer chart record or a platform with partial-window divisors, full-window-only SMA, additional pass-through bars or implicit prior closes can produce different early transients. The standalone seed choices are explicit reference conventions, not claims about TradeStation's chart engine initialization. Numerical parity is checked against the article expressions under these conventions and the established full-precision coefficient substitutions.
    
    ### 6.2 Calculation flow and complexity
    
    ```mermaid
    flowchart TD
        A[Observe one close] --> B{Close is finite?}
    ✓ • 0ms

## Activity

    $ sed -n '55,64p;177,184p;230,319p' readme/indicators/john-ehlers/ultimate-strength-index/description.md
    ## 3. Complete executable USI calculation
    
    ### 3.1 Four-bar preprocessing
    
    The code passes `Average(SU,4)` and `Average(SD,4)` to the two smoothers. Thus
    
    $$A^u_t=\frac{SU_t+SU_{t-1}+SU_{t-2}+SU_{t-3}}4,\qquad
    A^d_t=\frac{SD_t+SD_{t-1}+SD_{t-2}+SD_{t-3}}4.$$
    
    Let $\mathcal U_P$ denote the UltimateSmoother of critical period $P=\text{Length}$. The filtered strengths are
    The derived low-frequency behavior is $H_{\mathrm{HP}}(e^{j\omega})=O(\omega^2)$ and $H_{\mathrm{US}}(e^{j\omega})=1+O(\omega^2)$. Its limiting group delay at zero frequency is zero; phase shift is not exactly zero at every finite frequency. Group delay is $\tau_g(\omega)=-d\arg H(e^{j\omega})/d\omega$.
    
    The fixed four-bar SMA has transfer function
    
    $$H_4(z)=\frac{1+z^{-1}+z^{-2}+z^{-3}}4.$$
    
    As a symmetric FIR it has a group delay of $(4-1)/2=1.5$ bars away from its zeros and phase discontinuities. The source describes its practical lag penalty as about two bars. Each linear strength path has transfer $H_4(z)H_{\mathrm{US}}(z)$. The complete USI adds nonlinear gain/loss separation, division and conditional persistence, so it has no single linear time-invariant transfer function or universal lag value. Zero crossing timing also depends on data, length and held-output intervals. Low lag is not future-data access or a guarantee that every reversal is identified without delay.
    
    flowchart TD
        A[Observe one close] --> B{Close is finite?}
        B -- No --> E[Reject without advancing state]
        B -- Yes --> P{Previous close exists?}
        P -- No --> Z[Both raw strengths equal zero]
        P -- Yes --> C[Compute positive upward or downward close difference]
        Z --> H[Insert both strengths into four-slot rings]
        C --> H
        H --> AVG[Sum four strengths newest first and divide each by four]
        AVG --> U[Update upward UltimateSmoother once]
        AVG --> D[Update downward UltimateSmoother once]
        U --> G{Sum nonzero and BOTH filtered strengths greater than 0.01?}
        D --> G
        G -- Yes --> R[USI equals filtered difference divided by filtered sum]
        G -- No --> HOLD[Retain previous USI]
        R --> SAVE[Store current close for the next bar]
        HOLD --> SAVE
        SAVE --> O[Return scalar USI]
    ```
    
    Histories always advance even when USI is held. Persistent storage is eight raw strengths, eight smoother-history scalars, coefficients and counters, the previous close and last USI. Update time and storage are both $O(1)$; Length does not size any price buffer. Python's ring index `(next-1-lag)%4` is nonnegative. Other languages should wrap a decrement at zero or use `(next+4-1-lag)%4` to avoid negative-remainder or unsigned-underflow differences.
    
    The four sums are recomputed in newest-to-oldest order on each bar. A rolling-total implementation may be mathematically equivalent but can change rounding over time. Retain the stated sum order and the article's direct-form smoother multiplication/addition order when comparing fixtures.
    
    ## 7. Streaming example
    
    ```python
    indicator = UltimateStrengthIndex(length=14)
    for close in INPUT_CLOSE:
        usi = indicator.update(close)
        # Use or store this scalar now; subsequent bars have not been observed.
    ```
    
    The first five default outputs on the supplied record, serialized at 15 significant digits, are
    
    ```text
    0.0, 0.0, 0.765645805592544, 0.643886751384232, 0.511060385162539
    ```
    
    The first down movement occurs at index 2, allowing both strengths to pass the gate there. Until then the zero-initialized USI is held. The class needs no array or file at runtime; the array is only convenient example input.
    
    ## 8. Important differences among supplied platform tips
    
    | Implementation | Relevant differences | Reference policy |
    |---|---|---|
    | Article and TradeStation | Length 14, four-bar Average, literal constants, strict 0.01 tests and previous-value retention. | Algorithm and conditional assignment authority; full precision and explicit standalone seeds are documented substitutions. |
    | TradingView | UI default 28; 1.414 with full pi; recursion begins at zero-based bar_index 4; SMA may be unavailable until its window exists; threshold is instrument tick size. | Default 14, full sqrt(2), recursion at index 3, zero-seeded fixed-divisor preprocessing, fixed 0.01 threshold. |
    | NinjaTrader | Skips first bar; underlying smoother starts later; bundled SMA uses a partial-window divisor initially. Preserves strict 0.01 and prior USI. | Same final guard; explicit article-aligned smoother indexing and standalone SMA seeds. |
    | MetaStock | UI Length range 4–150; pass-through before cum(1) reaches 8; checks the sum rather than both 0.01 tests; returns 0 for zero denominator. | All three article guard tests and persistent prior output retained. |
    | RealTest | Default USI length 28; gates recursive strength outputs with `BarNum > rsi_len` (comparison RSI length 14), using zero before that threshold. | Startup depends on the source smoother's CurrentBar 4, not the comparison RSI length. |
    | Zorro | Uses series seeding and immediate recurrence; divides by `fix0(USU+USD)` without the article's two-strength threshold and hold gate. Indicator calls `UltimateSmooth` while supplied function is named `UltimateSmoother`. | Self-contained matching filter, direct guarded ratio and persistent output from the article. |
    | NeuroShell, Wealth-Lab, Excel | Provide built-ins, example strategies, or workbook visuals. | Context; no assumption of numeric equivalence from platform labels alone. |
    
    The master is not intended to reproduce all mutually different tips simultaneously. Source code guards, initialization, constants and averaging conventions determine the actual numeric stream. The selected policy is documented so another language can reproduce the fixtures exactly within binary64/serialization tolerance.
    
    ## 9. Confirmed reference cases
    
    The user confirmed the following **12 cases** before generation, below the limit of 64 parameter combinations. Every case constructs a new instance and consumes all 252 closes. There is one scalar expected array per case.
    
    | Python array | Length | What it tests |
    |---|---:|---|
    | `EXPECTED_L1` | 1 | Minimum period: four-bar pre-average dominates while the source guard remains active. |
    | `EXPECTED_L2` | 2 | Two-bar period: shortest Nyquist-scale smoother coefficients. |
    | `EXPECTED_L3` | 3 | Very short period: rapid strength smoothing after the three startup bars. |
    | `EXPECTED_L4` | 4 | Four-bar period: smoother critical period equals the fixed pre-average length. |
    | `EXPECTED_L8` | 8 | Short practical period: responsive zero crossings with four-bar pre-averaging. |
    | `EXPECTED_L14` | 14 | Article and TradeStation default: fourteen-bar strength smoothing. |
    | `EXPECTED_L20` | 20 | Intermediate period: comparison with the established twenty-bar UltimateSmoother. |
    | `EXPECTED_L28` | 28 | Article swing example: twenty-eight-bar USI compared with fourteen-bar MyRSIH. |
    | `EXPECTED_L28_5` | 28.5 | Fractional period: preserve real-valued coefficients without integer truncation. |
    | `EXPECTED_L56` | 56 | Longer intermediate period: twice the article swing setting. |
    | `EXPECTED_L112` | 112 | Article trend example: four times the twenty-eight-bar swing setting. |
    | `EXPECTED_L252` | 252 | Full-record period: long recursive memory with defined startup and guarded holds. |
    
    Each expected array has 252 finite values. Before it, the first comment is the exact "What it tests" text in this table and the second is `length=<value>`. Parameter shortcut `L` means Length; decimal points become underscores, so 28.5 is named `EXPECTED_L28_5`.
    
    | Language | Fractional-case declaration | NaN spelling |
    |---|---|---|
    | Python | `EXPECTED_L28_5 = [...]` | `math.nan` |
    | Go | `var expectedL28_5 = []float64{...}` | `math.NaN()` |
    | TypeScript | `export const expectedL28_5: number[] = [...];` | `NaN` |
    | Rust | `pub fn expected_l28_5() -> Vec<f64>` | `f64::NAN` |
    | Zig | `pub fn expectedL28_5() [252]f64` | `nan` |
    
    Although no NaNs occur under this defined startup, the renderers support each language's valid spelling. Go package name is `ultimatestrengthindex`; the required math import is kept valid with a blank reference to `math.NaN`. Zig retains `const math = @import("std").math;` and `const nan = math.nan(f64);` at the top. Rust leaves copied input functions inside their existing `#[cfg(test)] pub mod testdata` and appends expected functions at file scope. All copied OHLC inputs and original input function/array names are retained, though only INPUT_CLOSE is used for USI.
    
    ## 10. Reproduction and precision
    
    From this folder:
    
    ✓ • 0ms

## Activity

    $ sed -n '185,188p;320,410p' readme/indicators/john-ehlers/ultimate-strength-index/description.md; rg --files go ts py rs zig | rg 'ultimate[-_]?strength[-_]?index' | head -65; ls ../; ls 'readme/indicators/tasc/2024-11-ultimate-strength-index-(usi)/'; ls '../znote/inputs/john-ehlers/prepared-for-conversion/ultimate-strength-index/'; ls notes/indicators/john-ehlers/ultimate-oscillator/assets
    ## 5. RSIH comparison and article application
    
    The November article compares USI with MyRSIH from January 2022. For an RSIH length $N$, the supplied January listing weights one-bar strengths with the Hann window
    
    ```bash
    python3 ultimate-strength-index.py
    python3 ultimate-strength-index.py --generate-reference-data
    python3 -m unittest discover -p 'test_ultimate_strength_index.py' -v
    ```
    
    The `__main__` embeds the exact shared 252 INPUT_CLOSE values and shows streaming usage. The generation flag writes the 12 Python expected arrays first, reloads their actual serialized values, checks their names, lengths, finiteness and precision, and then translates those written Python values into the other four files with identical comments. Marked generated sections are replaced on repeat runs, preventing duplicate arrays while preserving the original inputs. The generator uses only the standard library.
    
    Use IEEE-754 binary64 in ports: Go float64, Rust/Zig f64, and TypeScript number. Preserve the source expression order; avoid forced fused multiply-add or arithmetic reassociation when seeking the same last bits. Internal filter state is never rounded. Serialization uses `.15g`, meaning **15 significant digits**, not 15 decimal places. A suitable comparison tolerance for the supplied fixture record is `rel_tol=5e-13, abs_tol=5e-13`.
    
    The verification tests independently evaluate expressions extracted from the local November article under the explicit precision and seed choices. Additional tests cover strict threshold boundaries, previous-output retention, monotone and flat data, scale effects, causal prefixes, reset, invalid input handling, fractional lengths, and every output literal and comment across all five languages. Source-expression checks require this repository's original article files; the master classes, generated fixtures, and this mathematical documentation are self-contained for conversion elsewhere. The reference fixture generator rejects infinite outputs. Arithmetic on extraordinarily large finite prices or unresolved huge-period coefficients is outside the tested price-scale domain.
    
    Verification completed on 2026-10-16: all **14 Python tests** passed, including independent article-expression comparisons for every confirmed case and every translated literal and comment. Native Go, Rust and Zig fixture validators passed; TypeScript execution through Node checked all 12 arrays against the written Python values. Each language contains 12 arrays of 252 finite outputs. Regeneration produced byte-for-byte identical fixture files in all five languages.
    
    ## 11. References and BibTeX
    
    1. Ehlers, John F. (2024). *Ultimate Strength Index (USI)*. Technical Analysis of Stocks & Commodities, 42(11), 8–12, November. [Article](https://technical.traders.com/archive/article.asp?file=\V42\C11\870EHLE.pdf).
    2. Technical Analysis, Inc. (2024). *Traders' Tips — November 2024: Ultimate Strength Index (USI)*. [Tips](https://www.traders.com/Documentation/FEEDbk_docs/2024/11/TradersTips.html). Includes the platform sources linked in Section 1.
    3. Ehlers, John F. (2024). *The Ultimate Smoother*. Technical Analysis of Stocks & Commodities, 42(4), 8–15, April. [Article](https://technical.traders.com/archive/article.asp?file=\V42\C04\778EHLE.pdf).
    4. Ehlers, John F. (2024). *The Ultimate Smoother*. Mesa Software. [Paper](https://www.mesasoftware.com/papers/UltimateSmoother.pdf). Year follows the supplied transcription.
    5. Ehlers, John F. (2022). *(Yet Another) Improved RSI: Enhanced With Hann Windowing*. Technical Analysis of Stocks & Commodities, volume 40, January. [Local source](../../tasc/2022-01-(yet-another)-improved-rsi/content.md).
    6. Ehlers, John F. (2014). *Predictive And Successful Indicators*. Technical Analysis of Stocks & Commodities, volume 32, January. Further reading cited by November.
    7. Ehlers, John F. (2004). *Cybernetic Analysis for Stocks and Futures*. John Wiley & Sons. Further-reading book; no chapter supplied.
    8. Ehlers, John F. (2013). *Cycle Analytics for Traders*. John Wiley & Sons. Further-reading book; no chapter supplied.
    9. Ehlers, John F. (2021). *A Technical Description of Market Data for Traders*. Technical Analysis of Stocks & Commodities, volume 39, May. Further reading cited by November.
    10. McAllister, Ron (2024). *UltimateStrengthIndex.xlsm*. Workbook accompanying the November Excel Traders' Tip. Local workbook is linked in Section 1; macros were not run.
    
    ```bibtex
    @article{ehlers2024usi,
      author = {Ehlers, John F.}, title = {Ultimate Strength Index (USI)},
      journal = {Technical Analysis of Stocks \& Commodities},
      volume = {42}, number = {11}, pages = {8--12}, year = {2024}, month = nov,
      url = {https://technical.traders.com/archive/article.asp?file=\V42\C11\870EHLE.pdf}
    }
    @misc{tradersTips2024nov,
      author = {{Technical Analysis, Inc.}},
      title = {Traders' Tips --- November 2024: Ultimate Strength Index (USI)},
      year = {2024}, month = nov,
      url = {https://www.traders.com/Documentation/FEEDbk_docs/2024/11/TradersTips.html}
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
    @article{ehlers2022improvedRSI,
      author = {Ehlers, John F.},
      title = {(Yet Another) Improved RSI: Enhanced With Hann Windowing},
      journal = {Technical Analysis of Stocks \& Commodities},
      volume = {40}, number = {1}, year = {2022}, month = jan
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
    @misc{mcallister2024usiWorkbook,
      author = {McAllister, Ron}, title = {UltimateStrengthIndex.xlsm},
      year = {2024}, month = nov,
      howpublished = {Workbook accompanying the Excel Traders' Tip}
    }
    ```
    rs/src/indicators/john_ehlers/ultimate_strength_index/testdata.rs
    rs/src/indicators/john_ehlers/ultimate_strength_index/ultimate_strength_index.rs
    rs/src/indicators/john_ehlers/ultimate_strength_index/mod.rs
    go/indicators/johnehlers/ultimatestrengthindex/output.go
    go/indicators/johnehlers/ultimatestrengthindex/ultimatestrengthindex_test.go
    go/indicators/johnehlers/ultimatestrengthindex/testdata_test.go
    go/indicators/johnehlers/ultimatestrengthindex/ultimatestrengthindex.go
    go/indicators/johnehlers/ultimatestrengthindex/output_test.go
    go/indicators/johnehlers/ultimatestrengthindex/params.go
    py/indicators/john_ehlers/ultimate_strength_index/test_testdata.py
    py/indicators/john_ehlers/ultimate_strength_index/test_ultimate_strength_index.py
    py/indicators/john_ehlers/ultimate_strength_index/output.py
    py/indicators/john_ehlers/ultimate_strength_index/ultimate_strength_index.py
    py/indicators/john_ehlers/ultimate_strength_index/__init__.py
    py/indicators/john_ehlers/ultimate_strength_index/params.py
    ts/indicators/john-ehlers/ultimate-strength-index/ultimate-strength-index.spec.ts
    ts/indicators/john-ehlers/ultimate-strength-index/output.ts
    ts/indicators/john-ehlers/ultimate-strength-index/testdata.ts
    ts/indicators/john-ehlers/ultimate-strength-index/params.ts
    ts/indicators/john-ehlers/ultimate-strength-index/ultimate-strength-index.ts
    zig/src/indicators/john_ehlers/ultimate_strength_index/testdata.zig
    zig/src/indicators/john_ehlers/ultimate_strength_index/ultimate_strength_index.zig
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
    ls: cannot access 'readme/indicators/tasc/2024-11-ultimate-strength-index-(usi)/': No such file or directory
    __pycache__
    description.md
    test_testdata.py
    test_ultimate_strength_index.py
    testdata.rs
    testdata.ts
    testdata.zig
    testdata_test.go
    ultimate-strength-index.py
    amplitude-step.csv
    analysis.py
    edges.json
    figures.py
    inputs.py
    parallel-cancellation.svg
    raw-frequency-edge.svg
    raw-frequency-width.svg
    raw-phase-delay.svg
    rms-normalization.svg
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
    s10.html
    s10.json
    s10.svg
    step-decomposition.svg
    step-up.csv
    tone-100-a2.csv
    tone-25-a2.csv
    tone-25-a4.csv
    tone-8-25-100-a2.csv
    tone-8-a2.csv
    widths.json
    ✓ • 0ms

## Assistant

I’ll check the prototype against the five ports and published listing.

## Activity

    Searched the web for site:traders.com November 2024 John Ehlers Ultimate Strength Index (USI) TradeStation USU USD

## Activity

    Opened https://traders.com/Documentation/FEEDbk_docs/2024/11/TradersTips.html

## Activity

    $ cat ts/indicators/john-ehlers/ultimate-strength-index/{params,ultimate-strength-index}.ts; cat go/indicators/johnehlers/ultimatestrengthindex/{params,ultimatestrengthindex}.go; ls ../znote/inputs/john-ehlers/tasc/2024-11*; ls ../znote/inputs/john-ehlers/ | head; rg -n -i 'ultimate.?strength.?index' ts/indicators/{core,factory} -g '!*.spec.ts'
    import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
    import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
    import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
    import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';
    
    /** Parameters for Ehlers' Ultimate Strength Index indicator (TASC November 2024). */
    export interface UltimateStrengthIndexParams {
        /** Ultimate Smoother critical period in bars (>= 1). Fractional values are supported. Default: 14. */
        length?: number;
    
        /** Bar component used by updateBar(); undefined defaults to Close. */
        barComponent?: BarComponent;
    
        /** Quote component used by updateQuote(); undefined defaults to Mid. */
        quoteComponent?: QuoteComponent;
    
        /** Trade component used by updateTrade(); undefined defaults to Price. */
        tradeComponent?: TradeComponent;
    }
    
    export type Params = UltimateStrengthIndexParams;
    
    /** Returns Ehlers' November 2024 default parameters. */
    export function defaultParams(): UltimateStrengthIndexParams {
        return {
            length: 14,
        };
    }
    
    /** Formats a numeric parameter cleanly without '-0'. */
    export function formatNumber(value: number): string {
        const normalized = Object.is(value, -0) ? 0 : value;
        return String(normalized);
    }
    
    /** Builds the mnemonic string for Ultimate Strength Index. */
    export function ultimateStrengthIndexMnemonic(params?: UltimateStrengthIndexParams): string {
        const length = params?.length ?? 14;
        const barComp = params?.barComponent ?? DefaultBarComponent;
        const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
        const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
        const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
        return `ulsi(${formatNumber(length)}${compSuffix})`;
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
    import { UltimateStrengthIndexOutput } from './output';
    import {
        UltimateStrengthIndexParams,
        defaultParams,
        formatNumber,
        ultimateStrengthIndexMnemonic,
    } from './params';
    
    export {
        UltimateStrengthIndexOutput,
        UltimateStrengthIndexParams,
        defaultParams,
        formatNumber,
        ultimateStrengthIndexMnemonic,
    };
    
    const SQRT_TWO = Math.sqrt(2.0);
    const MIN_LENGTH = 1.0;
    const PREAVERAGE_LENGTH = 4;
    const PASSTHROUGH_COUNT = 3;
    const MINIMUM_STRENGTH = 0.01;
    
    const ALLOWED_KEYS = new Set<string>([
        'length',
        'barComponent',
        'quoteComponent',
        'tradeComponent',
    ]);
    
    export interface UltimateStrengthIndexState {
        readonly acceptedSamples: number;
        readonly previousClose: number;
        readonly nextIndex: number;
        readonly upHistory: readonly [number, number, number, number];
        readonly downHistory: readonly [number, number, number, number];
        readonly upInput1: number;
        readonly upInput2: number;
        readonly upOutput1: number;
        readonly upOutput2: number;
        readonly downInput1: number;
        readonly downInput2: number;
        readonly downOutput1: number;
        readonly downOutput2: number;
        readonly lastOutput: number;
    }
    
    export interface ResolvedUltimateStrengthIndexParams {
        readonly length: number;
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
    
    /** Ehlers' Ultimate Strength Index bounded oscillator (ULSI). */
    export class UltimateStrengthIndex extends LineIndicator {
        public readonly parameters: ResolvedUltimateStrengthIndexParams;
        private readonly c1: number;
        private readonly c2: number;
        private readonly c3: number;
    
        private count = 0;
        private previousClose = 0.0;
        private nextIndex = 0;
        private readonly upHistory: [number, number, number, number] = [0.0, 0.0, 0.0, 0.0];
        private readonly downHistory: [number, number, number, number] = [0.0, 0.0, 0.0, 0.0];
        private upInput1 = 0.0;
        private upInput2 = 0.0;
        private upOutput1 = 0.0;
        private upOutput2 = 0.0;
        private downInput1 = 0.0;
        private downInput2 = 0.0;
        private downOutput1 = 0.0;
        private downOutput2 = 0.0;
        private lastOutput = 0.0;
        private currentValue = Number.NaN;
    
        public static default(): UltimateStrengthIndex {
            return new UltimateStrengthIndex(defaultParams());
        }
    
        public static fromParams(params?: UltimateStrengthIndexParams): UltimateStrengthIndex {
            return new UltimateStrengthIndex(params);
        }
    
        public constructor(params?: UltimateStrengthIndexParams) {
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
    
            const length = validateReal(params?.length ?? 14.0, 'length', MIN_LENGTH);
    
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
    
            const angle = (SQRT_TWO * Math.PI) / length;
            const a1 = Math.exp(-angle);
            const b1 = 2.0 * a1 * Math.cos(angle);
            const c2 = b1;
            const c3 = -a1 * a1;
            const c1 = (1.0 + c2 - c3) / 4.0;
            if (!Number.isFinite(c1) || !Number.isFinite(c2) || !Number.isFinite(c3)) {
                throw new Error('length must yield finite smoother coefficients');
            }
    
            this.parameters = { length };
            this.c1 = c1;
            this.c2 = c2;
            this.c3 = c3;
    
            this.mnemonic = ultimateStrengthIndexMnemonic({
                length,
                barComponent: params?.barComponent,
                quoteComponent: params?.quoteComponent,
                tradeComponent: params?.tradeComponent,
            });
            this.description = `Ultimate Strength Index ${this.mnemonic}`;
            this.barComponent = params?.barComponent;
            this.quoteComponent = params?.quoteComponent;
            this.tradeComponent = params?.tradeComponent;
            this.reset();
        }
    
        /** Clears streaming state while preserving configuration and coefficients. */
        public reset(): void {
            this.count = 0;
            this.previousClose = 0.0;
            this.nextIndex = 0;
            for (let slot = 0; slot < PREAVERAGE_LENGTH; slot++) {
                this.upHistory[slot] = 0.0;
                this.downHistory[slot] = 0.0;
            }
            this.upInput1 = 0.0;
            this.upInput2 = 0.0;
            this.upOutput1 = 0.0;
            this.upOutput2 = 0.0;
            this.downInput1 = 0.0;
            this.downInput2 = 0.0;
            this.downOutput1 = 0.0;
            this.downOutput2 = 0.0;
            this.lastOutput = 0.0;
            this.currentValue = Number.NaN;
            this.primed = false;
        }
    
        public get length(): number {
            return this.parameters.length;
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
    
        public get state(): UltimateStrengthIndexState {
            return {
                acceptedSamples: this.count,
                previousClose: this.previousClose,
                nextIndex: this.nextIndex,
                upHistory: [
                    this.upHistory[0],
                    this.upHistory[1],
                    this.upHistory[2],
                    this.upHistory[3],
                ],
                downHistory: [
                    this.downHistory[0],
                    this.downHistory[1],
                    this.downHistory[2],
                    this.downHistory[3],
                ],
                upInput1: this.upInput1,
                upInput2: this.upInput2,
                upOutput1: this.upOutput1,
                upOutput2: this.upOutput2,
                downInput1: this.downInput1,
                downInput2: this.downInput2,
                downOutput1: this.downOutput1,
                downOutput2: this.downOutput2,
                lastOutput: this.lastOutput,
            };
        }
    
        /** Describes the output data of the indicator. */
        public metadata(): IndicatorMetadata {
            return buildMetadata(
                IndicatorIdentifier.UltimateStrengthIndex,
                this.mnemonic,
                this.description,
                [{ mnemonic: this.mnemonic, description: this.description }],
            );
        }
    
        /** Updates the Ultimate Strength Index with one scalar observation. */
        public update(sample: number): number {
            const price = validateSample(sample);
            if (Number.isNaN(price)) {
                return Number.NaN;
            }
    
            let up = 0.0;
            let down = 0.0;
            if (this.count > 0) {
                if (price > this.previousClose) {
                    up = price - this.previousClose;
                } else if (price < this.previousClose) {
                    down = this.previousClose - price;
                }
            }
    
            if (!Number.isFinite(up) || !Number.isFinite(down)) {
                throw new Error('one-bar price difference must be finite');
            }
    
            const writeIndex = this.nextIndex;
            let upTotal = 0.0 + up;
            let downTotal = 0.0 + down;
            for (let lag = 1; lag < PREAVERAGE_LENGTH; lag++) {
                const ringIndex = (writeIndex + PREAVERAGE_LENGTH - lag) % PREAVERAGE_LENGTH;
                upTotal = upTotal + this.upHistory[ringIndex];
                downTotal = downTotal + this.downHistory[ringIndex];
            }
    
            if (!Number.isFinite(upTotal) || !Number.isFinite(downTotal)) {
                throw new Error('four-bar strength sum must be finite');
            }
    
            const averagedUp = upTotal / PREAVERAGE_LENGTH;
            const averagedDown = downTotal / PREAVERAGE_LENGTH;
    
            let smoothedUp: number;
            let smoothedDown: number;
            if (this.count < PASSTHROUGH_COUNT) {
                smoothedUp = averagedUp;
                smoothedDown = averagedDown;
            } else {
                smoothedUp =
                    (1.0 - this.c1) * averagedUp +
                    (2.0 * this.c1 - this.c2) * this.upInput1 -
                    (this.c1 + this.c3) * this.upInput2 +
                    this.c2 * this.upOutput1 +
                    this.c3 * this.upOutput2;
                smoothedDown =
                    (1.0 - this.c1) * averagedDown +
                    (2.0 * this.c1 - this.c2) * this.downInput1 -
                    (this.c1 + this.c3) * this.downInput2 +
                    this.c2 * this.downOutput1 +
                    this.c3 * this.downOutput2;
            }
    
            if (!Number.isFinite(smoothedUp) || !Number.isFinite(smoothedDown)) {
                throw new Error('indicator arithmetic overflowed');
            }
    
            const denominator = smoothedUp + smoothedDown;
            if (!Number.isFinite(denominator)) {
                throw new Error('indicator arithmetic overflowed');
            }
    
            let nextOutput = this.lastOutput;
            if (
                denominator !== 0.0 &&
                smoothedUp > MINIMUM_STRENGTH &&
                smoothedDown > MINIMUM_STRENGTH
            ) {
                nextOutput = (smoothedUp - smoothedDown) / denominator;
                if (!Number.isFinite(nextOutput)) {
                    throw new Error('indicator arithmetic overflowed');
                }
            }
    
            this.upHistory[writeIndex] = up;
            this.downHistory[writeIndex] = down;
            this.nextIndex = (writeIndex + 1) % PREAVERAGE_LENGTH;
            this.upInput2 = this.upInput1;
            this.upInput1 = averagedUp;
            this.upOutput2 = this.upOutput1;
            this.upOutput1 = smoothedUp;
            this.downInput2 = this.downInput1;
            this.downInput1 = averagedDown;
            this.downOutput2 = this.downOutput1;
            this.downOutput1 = smoothedDown;
            this.previousClose = price;
            this.lastOutput = nextOutput;
            this.count += 1;
            this.primed = true;
            this.currentValue = nextOutput;
            return nextOutput;
        }
    }
    package ultimatestrengthindex
    
    import (
        "fmt"
    
        "zpano/entities"
        "zpano/indicators/core"
    )
    
    // Params describes parameters to create an instance of Ehlers' Ultimate Strength Index indicator.
    //
    // Explicit zero values are NOT substituted with defaults; use [DefaultParams]
    // to obtain Ehlers' November 2024 TASC article settings.
    type Params struct {
        // Length is the Ultimate Smoother critical period in bars (>= 1). Fractional values are supported. Default: 14.
        Length float64
    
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
    
    // DefaultParams returns a [Params] value populated with Ehlers' November 2024 defaults.
    func DefaultParams() *Params {
        return &Params{
            Length: 14.0,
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
        return fmt.Sprintf("ulsi(%s%s)", formatNumber(p.Length), compSuffix)
    }
    // Package ultimatestrengthindex implements John F. Ehlers' Ultimate Strength Index indicator
    // (Technical Analysis of Stocks & Commodities, November 2024).
    package ultimatestrengthindex
    
    import (
        "errors"
        "fmt"
        "math"
        "sync"
    
        "zpano/entities"
        "zpano/indicators/core"
    )
    
    const (
        minLength        = 1.0
        preaverageLength = 4
        passthroughCount = 3
        minimumStrength  = 0.01
    )
    
    func isFiniteFloat(number float64) bool {
        return !math.IsNaN(number) && !math.IsInf(number, 0)
    }
    
    // UltimateStrengthIndexState holds an immutable diagnostic snapshot of committed internal state.
    type UltimateStrengthIndexState struct {
        AcceptedSamples int
        PreviousClose   float64
        NextIndex       int
        UpHistory       [preaverageLength]float64
        DownHistory     [preaverageLength]float64
        UpInput1        float64
        UpInput2        float64
        UpOutput1       float64
        UpOutput2       float64
        DownInput1      float64
        DownInput2      float64
        DownOutput1     float64
        DownOutput2     float64
        LastOutput      float64
    }
    
    // UltimateStrengthIndex implements Ehlers' Ultimate Strength Index bounded oscillator (ULSI).
    type UltimateStrengthIndex struct {
        mu sync.RWMutex
        core.LineIndicator
    
        params Params
        c1     float64
        c2     float64
        c3     float64
    
        samplesSeen   int
        previousClose float64
        nextIndex     int
        upHistory     [preaverageLength]float64
        downHistory   [preaverageLength]float64
        upInput1      float64
        upInput2      float64
        upOutput1     float64
        upOutput2     float64
        downInput1    float64
        downInput2    float64
        downOutput1   float64
        downOutput2   float64
        lastOutput    float64
        currentValue  float64
    }
    
    // NewUltimateStrengthIndexDefault creates an UltimateStrengthIndex instance with Ehlers' November 2024 defaults.
    func NewUltimateStrengthIndexDefault() (*UltimateStrengthIndex, error) {
        return NewUltimateStrengthIndex(DefaultParams())
    }
    
    // NewUltimateStrengthIndexParams creates an UltimateStrengthIndex instance from supplied parameters.
    func NewUltimateStrengthIndexParams(params *Params) (*UltimateStrengthIndex, error) {
        return NewUltimateStrengthIndex(params)
    }
    
    // NewUltimateStrengthIndex creates an UltimateStrengthIndex instance using the supplied parameters.
    func NewUltimateStrengthIndex(params *Params) (*UltimateStrengthIndex, error) {
        const invalid = "invalid ultimate strength index parameters"
    
        source := params
        if source == nil {
            source = DefaultParams()
        }
    
        if !isFiniteFloat(source.Length) || source.Length < minLength {
            return nil, fmt.Errorf("%s: length must be a finite real >= 1", invalid)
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
    
        angle := math.Sqrt(2.0) * math.Pi / source.Length
        a1 := math.Exp(-angle)
        b1 := 2.0 * a1 * math.Cos(angle)
        c2 := b1
        c3 := -a1 * a1
        c1 := (1.0 + c2 - c3) / 4.0
        if !isFiniteFloat(c1) || !isFiniteFloat(c2) || !isFiniteFloat(c3) {
            return nil, fmt.Errorf("%s: length must yield finite smoother coefficients", invalid)
        }
    
        mnemonic := source.Mnemonic()
        description := "Ultimate Strength Index " + mnemonic
    
        instance := &UltimateStrengthIndex{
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
    func (s *UltimateStrengthIndex) Reset() {
        s.mu.Lock()
        defer s.mu.Unlock()
    
        s.samplesSeen = 0
        s.previousClose = 0.0
        s.nextIndex = 0
        s.upHistory = [preaverageLength]float64{}
        s.downHistory = [preaverageLength]float64{}
        s.upInput1 = 0.0
        s.upInput2 = 0.0
        s.upOutput1 = 0.0
        s.upOutput2 = 0.0
        s.downInput1 = 0.0
        s.downInput2 = 0.0
        s.downOutput1 = 0.0
        s.downOutput2 = 0.0
        s.lastOutput = 0.0
        s.currentValue = math.NaN()
    }
    
    // Length returns the configured Ultimate Smoother critical period in bars.
    func (s *UltimateStrengthIndex) Length() float64 {
        s.mu.RLock()
        defer s.mu.RUnlock()
    
        return s.params.Length
    }
    
    // WarmupBars returns the number of initial unprimed NaN observations (0).
    func (s *UltimateStrengthIndex) WarmupBars() int {
        s.mu.RLock()
        defer s.mu.RUnlock()
    
        return 0
    }
    
    // SamplesSeen returns the number of accepted finite observations processed so far.
    func (s *UltimateStrengthIndex) SamplesSeen() int {
        s.mu.RLock()
        defer s.mu.RUnlock()
    
        return s.samplesSeen
    }
    
    // Value returns the latest published Ultimate Strength Index output (or NaN before first sample).
    func (s *UltimateStrengthIndex) Value() float64 {
        s.mu.RLock()
        defer s.mu.RUnlock()
    
        return s.currentValue
    }
    
    // IsPrimed indicates whether the indicator has accumulated at least 1 valid observation.
    func (s *UltimateStrengthIndex) IsPrimed() bool {
        s.mu.RLock()
        defer s.mu.RUnlock()
    
        return s.samplesSeen >= 1
    }
    
    // State returns an immutable diagnostic snapshot of committed internal state.
    func (s *UltimateStrengthIndex) State() UltimateStrengthIndexState {
        s.mu.RLock()
        defer s.mu.RUnlock()
    
        return UltimateStrengthIndexState{
            AcceptedSamples: s.samplesSeen,
            PreviousClose:   s.previousClose,
            NextIndex:       s.nextIndex,
            UpHistory:       s.upHistory,
            DownHistory:     s.downHistory,
            UpInput1:        s.upInput1,
            UpInput2:        s.upInput2,
            UpOutput1:       s.upOutput1,
            UpOutput2:       s.upOutput2,
            DownInput1:      s.downInput1,
            DownInput2:      s.downInput2,
            DownOutput1:     s.downOutput1,
            DownOutput2:     s.downOutput2,
            LastOutput:      s.lastOutput,
        }
    }
    
    // Metadata describes the output data of the indicator.
    func (s *UltimateStrengthIndex) Metadata() core.Metadata {
        return core.BuildMetadata(
            core.UltimateStrengthIndex,
            s.LineIndicator.Mnemonic,
            s.LineIndicator.Description,
            []core.OutputText{
                {Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
            },
        )
    }
    
    // TryUpdate feeds the next scalar sample and returns the strength index value or an error on invalid/overflowing input.
    func (s *UltimateStrengthIndex) TryUpdate(sample float64) (float64, error) {
        s.mu.Lock()
        defer s.mu.Unlock()
    
        if math.IsInf(sample, 0) {
            return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
        }
        if math.IsNaN(sample) {
            return math.NaN(), nil
        }
    
        var up, down float64
        if s.samplesSeen == 0 {
            up = 0.0
            down = 0.0
        } else if sample > s.previousClose {
            up = sample - s.previousClose
            down = 0.0
        } else if sample < s.previousClose {
            up = 0.0
            down = s.previousClose - sample
        }
    
        if !isFiniteFloat(up) || !isFiniteFloat(down) {
            return math.NaN(), errors.New("one-bar price difference must be finite")
        }
    
        writeIndex := s.nextIndex
        upTotal := 0.0 + up
        downTotal := 0.0 + down
        for lag := 1; lag < preaverageLength; lag++ {
            ringIndex := (writeIndex + preaverageLength - lag) % preaverageLength
            upTotal += s.upHistory[ringIndex]
            downTotal += s.downHistory[ringIndex]
        }
    
        if !isFiniteFloat(upTotal) || !isFiniteFloat(downTotal) {
            return math.NaN(), errors.New("four-bar strength sum must be finite")
        }
    
        averagedUp := upTotal / preaverageLength
        averagedDown := downTotal / preaverageLength
    
        var smoothedUp, smoothedDown float64
        if s.samplesSeen < passthroughCount {
            smoothedUp = averagedUp
            smoothedDown = averagedDown
        } else {
            smoothedUp = (1.0-s.c1)*averagedUp +
                (2.0*s.c1-s.c2)*s.upInput1 -
                (s.c1+s.c3)*s.upInput2 +
                s.c2*s.upOutput1 +
                s.c3*s.upOutput2
            smoothedDown = (1.0-s.c1)*averagedDown +
                (2.0*s.c1-s.c2)*s.downInput1 -
                (s.c1+s.c3)*s.downInput2 +
                s.c2*s.downOutput1 +
                s.c3*s.downOutput2
        }
    
        if !isFiniteFloat(smoothedUp) || !isFiniteFloat(smoothedDown) {
            return math.NaN(), errors.New("indicator arithmetic overflowed")
        }
    
        denominator := smoothedUp + smoothedDown
        if !isFiniteFloat(denominator) {
            return math.NaN(), errors.New("indicator arithmetic overflowed")
        }
    
        nextOutput := s.lastOutput
        if denominator != 0.0 && smoothedUp > minimumStrength && smoothedDown > minimumStrength {
            nextOutput = (smoothedUp - smoothedDown) / denominator
            if !isFiniteFloat(nextOutput) {
                return math.NaN(), errors.New("indicator arithmetic overflowed")
            }
        }
    
        s.upHistory[writeIndex] = up
        s.downHistory[writeIndex] = down
        s.nextIndex = (writeIndex + 1) % preaverageLength
        s.upInput2 = s.upInput1
        s.upInput1 = averagedUp
        s.upOutput2 = s.upOutput1
        s.upOutput1 = smoothedUp
        s.downInput2 = s.downInput1
        s.downInput1 = averagedDown
        s.downOutput2 = s.downOutput1
        s.downOutput1 = smoothedDown
        s.previousClose = sample
        s.lastOutput = nextOutput
        s.samplesSeen++
        s.currentValue = nextOutput
    
        return nextOutput, nil
    }
    
    // Update feeds the next scalar sample and returns the strength index value, panicking on non-NaN invalid/overflowing input.
    func (s *UltimateStrengthIndex) Update(sample float64) float64 {
        computed, err := s.TryUpdate(sample)
        if err != nil {
            panic(err)
        }
        return computed
    }
    assets
    content.md
    tips
    1992-mesa-and-trading-market-cycles
    2001-rocket-science-for-traders
    2004-cybernetic-analysis-for-stocks-and-futures
    2013-cycle-analytics-for-traders
    indicators.md
    prepared-for-conversion
    rocket-science-made-easy
    tasc
    validation-guide.md
    ts/indicators/factory/factory.ts:177:import { UltimateStrengthIndex } from '../john-ehlers/ultimate-strength-index/ultimate-strength-index.js';
    ts/indicators/factory/factory.ts:705:        case IndicatorIdentifier.UltimateStrengthIndex:
    ts/indicators/factory/factory.ts:706:            if (isEmpty(p)) return UltimateStrengthIndex.default();
    ts/indicators/factory/factory.ts:707:            return UltimateStrengthIndex.fromParams(p as any);
    ts/indicators/core/indicator-identifier.ts:222:    /** Identifies Ehlers' __Ultimate Strength Index__ (ULSI) indicator. */
    ts/indicators/core/indicator-identifier.ts:223:    UltimateStrengthIndex = 156,
    ts/indicators/core/descriptors.ts:265:  [IndicatorIdentifier.UltimateStrengthIndex, desc(IndicatorIdentifier.UltimateStrengthIndex, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    ✓ • 0ms

## Activity

    $ cat ../znote/inputs/john-ehlers/tasc/2024-11*/content.md | head -185; cat ../znote/inputs/john-ehlers/tasc/2024-11*/tips/TradeStation_USI.els; ls ../znote/inputs/john-ehlers/tasc/2024-11*/assets
    # Ultimate Strength Index (USI)
    
    - **Author:** John F. Ehlers
    - **Source:** *Technical Analysis of Stocks & Commodities*, Volume 42, November 2024, pp. 8–12
    - **URL:** https://technical.traders.com/archive/article.asp?file=\V42\C11\870EHLE.pdf
    - **Traders' Tips:** https://www.traders.com/Documentation/FEEDbk_docs/2024/11/TradersTips.html
    
    ---
    
    ## Less Lag, More Data
    
    Introducing a new version of the RSI that has an exceptionally small amount of lag. Here's how you can calculate and use it.
    
    Undoubtedly the most popular indicator used by technical traders is J. Welles Wilder's RSI (relative strength index). Its popularity is well deserved because it provides a normalized output regardless of the instrument being analyzed, because it clearly shows cyclic variations in the data, and because it simultaneously shows the strength of trends. A major key to the art of its application and interpretation is the length of data used in its calculations. However, like all technical indicators, it has lag due to the use of historical data in its computation.
    
    Indicator lag is the bane of technical traders. The purpose of this article is to derive a variation of the RSI that offers a significant reduction in lag.
    
    First, I will review the computation of the RSI. I will use my own notation of the variables to facilitate the derivation from the RSI to my ultimate strength index (USI).
    
    ## Computation
    
    If the close of the current bar is higher than the close of the previous bar, their difference is the strength up (SU) for that bar, otherwise SU = 0. Similarly, if the close of the previous bar is higher than the close of the current bar, their difference is the strength down (SD) for that bar, otherwise SD = 0. Both SU and SD are positive numbers. The next step is to average SU and SD over the length of data to be analyzed. The RSI is then calculated as the average of strength up to the average of the total strength. Its equation is:
    
    $$\text{RSI} = \frac{\text{Avg}(SU)}{\text{Avg}(SU) + \text{Avg}(SD)}$$
    
    If the average of SU is zero, the value of the RSI is zero. If the average of SD is zero, the value of the RSI is 1. So, the RSI swings between the values of 0 and 1. The classical RSI multiplies the result by 100.
    
    I prefer the indicator to swing between the limits of −1 and +1 because the zero value becomes the balance point between bullish and bearish conditions. The math operation is a simple dilation and translation to do this. That is, multiply the RSI by 2 so it swings between 0 and 2, and then subtract 1 from that product. After a little algebraic manipulation, the revised RSI becomes:
    
    $$\text{MyRSI} = \frac{\text{Avg}(SU) - \text{Avg}(SD)}{\text{Avg}(SU) + \text{Avg}(SD)}$$
    
    Both RSI and MyRSI have a lot of high-frequency jitter and require additional filtering to sufficiently smooth the indicator to be truly useful. In one of my previous articles, "(Yet Another) Improved RSI," which received the 2022 Readers' Choice Award, I recognized that an average is just a low-pass filter, and I replaced the average with a Hann FIR low-pass filter to get a much smoother indicator. I called that indicator MyRSIH. Although smoother, MyRSIH still had substantial lag.
    
    I developed the UltimateSmoother low-pass filter to minimize filter lag. (See my April 2024 S&C article, "The Ultimate Smoother.") Basically, the UltimateSmoother filters by cancellation, subtracting the result of high-pass filtering from the unfiltered data. This operation in the calculation avoids the necessity of using the very long wavelengths of information in the data, with the result that filtering lag is almost insignificant.
    
    With this background, it is only a small step to create a version of the RSI that has an exceptionally small amount of lag. All I do is replace the average function in MyRSI with an UltimateSmoother low-pass filter. I call this new indicator the ultimate strength index (USI). The equation for USI is:
    
    $$\text{USI} = \frac{\text{Ult}(SU) - \text{Ult}(SD)}{\text{Ult}(SU) + \text{Ult}(SD)}$$
    
    EasyLanguage code for the UltimateSmoother function is given in the sidebar "The Ultimate Smoother, In EasyLanguage." The name of the function in code is `$UltimateSmoother`. The dollar sign in the function name puts this function at the top of the list of functions in the library.
    
    EasyLanguage code for the USI is given in the sidebar "The Ultimate Strength Index, In EasyLanguage." The variables SU and SD are exceptionally ragged waveforms, and therefore I chose a four-bar average within the function calls for the computation of the variables USU and USD. The short averages further reduce the amount of high-frequency chop in the result. This smoothing within the function calls carries a penalty of two bars of lag. The conditional clause in the USI calculation avoids a divide-by-zero problem and cases when both USU and USD have small values.
    
    Interestingly, the USI requires much more data than an RSI to get a useful indicator. Figure 1 shows the USI (in blue) using a length of 28 bars compared to MyRSIH (in red) using a length of 14 bars. Although the USI uses twice as much data in its calculation, it has significantly less lag. For example, the zero crossings of the USI typically precede the zero crossings of the MyRSIH by three bars or so. Both indicators show bullish conditions when they are above zero and bearish conditions when they are below zero. It is obvious that the USI is not as smooth as MyRSIH. Reducing lag comes at the expense of filtering efficiency.
    
    ![Figure 1: The Ultimate Strength Index (USI) vs. MyRSIH. The USI has less lag than the MyRSIH although it's using twice as much data. In this example, the USI (blue) uses a length of 28 bars compared to MyRSIH (red) using a length of 14 bars. Zero crossings of the USI typically precede zero crossings of the MyRSIH by about three bars.](assets/figure-01.png)
    **Figure 1:** The Ultimate Strength Index (USI) vs. MyRSIH. The USI has less lag than the MyRSIH although it's using twice as much data. In this example, the USI (blue) uses a length of 28 bars compared to MyRSIH (red) using a length of 14 bars. Zero crossings of the USI typically precede zero crossings of the MyRSIH by about three bars.
    
    The filtering character of the USI changes when the data length is changed, but there is a minimal impact on lag when this is done. This means that, in general, the data length will be less sensitive when optimized in a strategy.
    
    When used in a strategy, the zero crossings can be used for the timing of buy and sell signals. For example, buy when the indicator crosses over zero and exit or go short when the indicator crosses under zero. Using more data will hold the trend positions longer with less chop. However, using longer data will not have a large effect on the trade entry and exit points.
    
    Trend traders will want to use a longer data length in the computation of the USI to avoid whipsaw trades. With reference to Figure 2, the bottom subgraph is the USI using 28 bars of data — the same as in Figure 1 — while the USI in the first subgraph is tuned for trends using a data length four times longer at 112 bars. The result is that the whipsaws from bullish to bearish and back again, as indicated by the zero crossings of the indicator in the bottom subgraph, are eliminated. While the whipsaws are eliminated, the timing of the onset of the trend in November 2023 is not greatly affected. The trend reversals in May 2024 are also identified. The message here is that the USI still identifies the trend onset in a timely manner even when a large amount of data is used.
    
    ![Figure 2: Different lookback lengths. Trend traders can use a longer data length in the computation of the USI to avoid whipsaw trades. The bottom subgraph is the USI using 28 bars of data (same as in Figure 1) while the top subgraph is the USI using a data length four times longer at 112 bars — so that it is tuned for trends. Despite using a long data length, the trend reversals in May 2024 are still identified by the USI.](assets/figure-02.png)
    **Figure 2:** Different lookback lengths. Trend traders can use a longer data length in the computation of the USI to avoid whipsaw trades. The bottom subgraph is the USI using 28 bars of data (same as in Figure 1) while the top subgraph is the USI using a data length four times longer at 112 bars — so that it is tuned for trends. Despite using a long data length, the trend reversals in May 2024 are still identified by the USI.
    
    When using the shorter data length, it is important to note that the peaks and valleys in the USI are almost perfectly aligned with the peaks and valleys in the price data. In a strategy, we would like to make a long trade entry at the valley and a short trade entry at a peak to make the maximum profit on each swing in the data. We can approach identification of the peaks and valleys by examining the crossovers of the USI with itself delayed by two bars, as shown in Figure 3. There will be some whipsaw trades using this approach, but they can be reduced by altering the USI data length or using some auxiliary rules.
    
    ![Figure 3: USI crossovers. Trade entry and exits are identified by crossovers of USI with itself delayed by two bars.](assets/figure-03.png)
    **Figure 3:** USI crossovers. Trade entry and exits are identified by crossovers of USI with itself delayed by two bars.
    
    ## The UltimateSmoother Function, In EasyLanguage
    
    ```easylanguage
    {
      Ultimate Smoother Function
      (C) 2004-2024 John F. Ehlers
    }
    Inputs:
      Price(numericseries),
      Period(numericsimple);
    Vars:
      a1(0),
      b1(0),
      c1(0),
      c2(0),
      c3(0),
      US(0);
    
    a1 = expvalue(-1.414*3.14159 / Period);
    b1 = 2*a1*Cosine(1.414*180 / Period);
    c2 = b1;
    c3 = -a1*a1;
    c1 = (1 + c2 - c3) / 4;
    
    If CurrentBar >= 4 Then US = (1 - c1)*Price + (2*c1 - c2)*Price[1]
      - (c1 + c3)*Price[2] + c2*US[1] + c3*US[2];
    If CurrentBar < 4 Then US = Price;
    
    $UltimateSmoother = US;
    ```
    
    ## The Ultimate Strength Index (USI), In EasyLanguage
    
    ```easylanguage
    {
      Ultimate Strength Index (USI)
      (C) 2024 John F. Ehlers
    }
    Inputs:
      Length(14);
    Vars:
      SU(0),
      USU(0),
      SD(0),
      USD(0),
      USI(0);
    
    If Close > Close[1] Then SU = Close - Close[1] Else SU = 0;
    USU = $UltimateSmoother(Average(SU, 4), Length);
    If Close < Close[1] Then SD = Close[1] - Close Else SD = 0;
    USD = $UltimateSmoother(Average(SD, 4), Length);
    
    If (USU + USD <> 0 and USU > .01 and USD > .01) Then
      USI = (USU - USD) / (USU + USD);
    
    Plot1(USI, "", blue, 4, 4);
    Plot2(0, "", black, 1, 1);
    ```
    
    ## Conclusions
    
    The ultimate strength index (USI) is an indicator that includes many of the advantages of a traditional RSI with the added benefit of reduced lag in its computation. It shows bullish and bearish conditions that can be altered using different lengths of data. The USI generally uses much more data than an RSI to get similar results. The USI can be successfully used in trend trading by using a long data length. When the data length is shorter, the peaks and valleys of the USI are almost aligned with the major peaks and valleys in the price data. This makes the USI a successful timer for swing trading.
    
    With these attributes, the USI is a valuable asset to keep in your trading toolbox.
    
    ---
    
    *John Ehlers is a retired electrical engineer and a retired technical analyst, specializing in the application of DSP (digital signal processing) to trading. For more information, see www.mesasoftware.com.*
    
    *The code given in this article is available in the Article Code section of our website, Traders.com. See our Traders' Tips section of the magazine beginning on page 46 for implementation of John Ehlers' technique in various technical analysis and trading platforms.*
    
    ## Further Reading
    
    - Ehlers, John [2022]. "(Yet Another) Improved RSI," *Technical Analysis of Stocks & Commodities*, Volume 40, January.
    - Ehlers, John [2024]. "The Ultimate Smoother," *Technical Analysis of Stocks & Commodities*, Volume 42, April.
    - Ehlers, John [2014]. "Predictive And Successful Indicators," *Technical Analysis of Stocks & Commodities*, Volume 32, January.
    - Ehlers, John [2004]. *Cybernetic Analysis For Stocks And Futures*, John Wiley & Sons.
    - Ehlers, John [2013]. *Cycle Analytics For Traders*, John Wiley & Sons.
    - Ehlers, John [2021]. "A Technical Description of Market Data for Traders," *Technical Analysis of Stocks & Commodities*, Volume 39, May.
    
    ---
    
    ## BibTeX
    
    ```bibtex
    @article{ehlers2024usi,
      author    = {John F. Ehlers},
      title     = {Ultimate Strength Index (USI)},
      journal   = {Technical Analysis of Stocks \& Commodities},
      volume    = {42},
      number    = {11},
      pages     = {8--12},
      year      = {2024},
      month     = nov,
      url       = {https://technical.traders.com/archive/article.asp?file=\V42\C11\870EHLE.pdf}
    }
    
    @misc{traderstips2024nov,
      title     = {Traders' Tips: Ultimate Strength Index (USI)},
      year      = {2024},
      month     = nov,
      url       = {https://www.traders.com/Documentation/FEEDbk_docs/2024/11/TradersTips.html},
      note      = {Implementations of Ehlers' Ultimate Strength Index in various platforms}
    }
    ```
    Function: $UltimateSmoother
    
    {
        UltimateSmoother Function
        (C) 2004-2024 John F. Ehlers
    }
    
    inputs:
        Price( numericseries ),
        Period( numericsimple );
    
    variables:
        a1( 0 ),
        b1( 0 ),
        c1( 0 ),
        c2( 0 ),
        c3( 0 ),
        US( 0 );
    
    a1 = ExpValue(-1.414*3.14159 / Period);
    b1 = 2 * a1 * Cosine(1.414*180 / Period);
    c2 = b1;
    c3 = -a1 * a1;
    c1 = (1 + c2 - c3) / 4;
    
    if CurrentBar >= 4 then
     US = (1 - c1)*Price + (2 * c1 - c2) * Price[1]
     - (c1 + c3) * Price[2] + c2*US[1] + c3 * US[2];
    
    if CurrentBar < 4 then
        US = Price;
    
    $UltimateSmoother = US;
    
    Indicator: Ultimate Strength Index (USI)
    
    {
        TASC NOVEMBER 2024
        Ultimate Strength Index (USI)
        (C) 2024 John F. Ehlers
    }
    
    inputs:
        Length( 14 );
    
    variables:
        SU( 0 ),
        USU( 0 ),
        SD( 0 ),
        USD( 0 ),
        USI( 0 );
    
    if Close > Close[1] then
        SU = Close - Close[1]
    else
        SU = 0;
    
    USU = $UltimateSmoother(Average(SU,4), Length);
    
    if Close < Close[1] then
        SD = Close[1] - Close
    else
        SD = 0;
    
    USD = $UltimateSmoother(Average(SD, 4), Length);
    
    If (USU + USD <> 0 and USU > .01 and USD > .01) then
        USI = (USU - USD) / (USU + USD);
    
    Plot1( USI, "USI" );
    Plot2( 0, "Zero Line" );
    figure-01.png
    figure-02.png
    figure-03.png
    ✓ • 0ms

## Activity

    $ sed -n '48,69p' ../znote/inputs/john-ehlers/tasc/2024-11*/content.md; head -8 ../znote/inputs/john-ehlers/tasc/{2022-01-*,2024-04-*}/content.md; sed -n '257,271p' ts/indicators/core/descriptors.ts; sed -n '103,265p' ts/indicators/john-ehlers/ultimate-strength-index/ultimate-strength-index.ts; cat notes/indicators/john-ehlers/ultimate-oscillator/assets/s01.json | head -95; cat notes/indicators/shared/skills/indicator-description/references/indicator-study.md | head -45
    
    The filtering character of the USI changes when the data length is changed, but there is a minimal impact on lag when this is done. This means that, in general, the data length will be less sensitive when optimized in a strategy.
    
    When used in a strategy, the zero crossings can be used for the timing of buy and sell signals. For example, buy when the indicator crosses over zero and exit or go short when the indicator crosses under zero. Using more data will hold the trend positions longer with less chop. However, using longer data will not have a large effect on the trade entry and exit points.
    
    Trend traders will want to use a longer data length in the computation of the USI to avoid whipsaw trades. With reference to Figure 2, the bottom subgraph is the USI using 28 bars of data — the same as in Figure 1 — while the USI in the first subgraph is tuned for trends using a data length four times longer at 112 bars. The result is that the whipsaws from bullish to bearish and back again, as indicated by the zero crossings of the indicator in the bottom subgraph, are eliminated. While the whipsaws are eliminated, the timing of the onset of the trend in November 2023 is not greatly affected. The trend reversals in May 2024 are also identified. The message here is that the USI still identifies the trend onset in a timely manner even when a large amount of data is used.
    
    ![Figure 2: Different lookback lengths. Trend traders can use a longer data length in the computation of the USI to avoid whipsaw trades. The bottom subgraph is the USI using 28 bars of data (same as in Figure 1) while the top subgraph is the USI using a data length four times longer at 112 bars — so that it is tuned for trends. Despite using a long data length, the trend reversals in May 2024 are still identified by the USI.](assets/figure-02.png)
    **Figure 2:** Different lookback lengths. Trend traders can use a longer data length in the computation of the USI to avoid whipsaw trades. The bottom subgraph is the USI using 28 bars of data (same as in Figure 1) while the top subgraph is the USI using a data length four times longer at 112 bars — so that it is tuned for trends. Despite using a long data length, the trend reversals in May 2024 are still identified by the USI.
    
    When using the shorter data length, it is important to note that the peaks and valleys in the USI are almost perfectly aligned with the peaks and valleys in the price data. In a strategy, we would like to make a long trade entry at the valley and a short trade entry at a peak to make the maximum profit on each swing in the data. We can approach identification of the peaks and valleys by examining the crossovers of the USI with itself delayed by two bars, as shown in Figure 3. There will be some whipsaw trades using this approach, but they can be reduced by altering the USI data length or using some auxiliary rules.
    
    ![Figure 3: USI crossovers. Trade entry and exits are identified by crossovers of USI with itself delayed by two bars.](assets/figure-03.png)
    **Figure 3:** USI crossovers. Trade entry and exits are identified by crossovers of USI with itself delayed by two bars.
    
    ## The UltimateSmoother Function, In EasyLanguage
    
    ```easylanguage
    {
      Ultimate Smoother Function
      (C) 2004-2024 John F. Ehlers
    }
    ==> ../znote/inputs/john-ehlers/tasc/2022-01-(yet-another)-improved-rsi/content.md <==
    # (Yet Another) Improved RSI: Enhanced With Hann Windowing
    
    **John F. Ehlers**
    *Technical Analysis of Stocks & Commodities*, Volume 40, January 2022, pp. 26–28
    
    - **Article URL:** <https://technical.traders.com/archive/article.asp?file=\V40\C01\357EHLE.pdf>
    - **Traders' Tips URL:** <https://www.traders.com/Documentation/FEEDbk_docs/2022/01/TradersTips.html>
    
    
    ==> ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/content.md <==
    # The Ultimate Smoother
    
    - **Author:** John F. Ehlers
    - **Publication:** Technical Analysis of STOCKS & COMMODITIES, Volume 42, April 2024, pp. 8--15
    - **Article URL:** [Article PDF](https://technical.traders.com/archive/article.asp?file=\V42\C04\778EHLE.pdf)
    - **Traders' Tips URL:** [Traders' Tips, April 2024](https://www.traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html)
    
    ---
      ])],
      [IndicatorIdentifier.UltimateChannel, desc(IndicatorIdentifier.UltimateChannel, 'John Ehlers', A.Static, I.BarInput, V.NoVolume, [
        out(0, S.Scalar, R.Smoother, P.Price),
        out(1, S.Scalar, R.Volatility, P.Own),
        out(2, S.Scalar, R.Envelope, P.Price),
        out(3, S.Scalar, R.Envelope, P.Price),
        out(4, S.Band, R.Envelope, P.Price),
      ])],
      [IndicatorIdentifier.UltimateStrengthIndex, desc(IndicatorIdentifier.UltimateStrengthIndex, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
        out(0, S.Scalar, R.BoundedOscillator, P.Own),
      ])],
      [IndicatorIdentifier.UniversalOscillator, desc(IndicatorIdentifier.UniversalOscillator, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
        out(0, S.Scalar, R.BoundedOscillator, P.Own),
      ])],
      [IndicatorIdentifier.SyntheticOscillator, desc(IndicatorIdentifier.SyntheticOscillator, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
        private downOutput2 = 0.0;
        private lastOutput = 0.0;
        private currentValue = Number.NaN;
    
        public static default(): UltimateStrengthIndex {
            return new UltimateStrengthIndex(defaultParams());
        }
    
        public static fromParams(params?: UltimateStrengthIndexParams): UltimateStrengthIndex {
            return new UltimateStrengthIndex(params);
        }
    
        public constructor(params?: UltimateStrengthIndexParams) {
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
    
            const length = validateReal(params?.length ?? 14.0, 'length', MIN_LENGTH);
    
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
    
            const angle = (SQRT_TWO * Math.PI) / length;
            const a1 = Math.exp(-angle);
            const b1 = 2.0 * a1 * Math.cos(angle);
            const c2 = b1;
            const c3 = -a1 * a1;
            const c1 = (1.0 + c2 - c3) / 4.0;
            if (!Number.isFinite(c1) || !Number.isFinite(c2) || !Number.isFinite(c3)) {
                throw new Error('length must yield finite smoother coefficients');
            }
    
            this.parameters = { length };
            this.c1 = c1;
            this.c2 = c2;
            this.c3 = c3;
    
            this.mnemonic = ultimateStrengthIndexMnemonic({
                length,
                barComponent: params?.barComponent,
                quoteComponent: params?.quoteComponent,
                tradeComponent: params?.tradeComponent,
            });
            this.description = `Ultimate Strength Index ${this.mnemonic}`;
            this.barComponent = params?.barComponent;
            this.quoteComponent = params?.quoteComponent;
            this.tradeComponent = params?.tradeComponent;
            this.reset();
        }
    
        /** Clears streaming state while preserving configuration and coefficients. */
        public reset(): void {
            this.count = 0;
            this.previousClose = 0.0;
            this.nextIndex = 0;
            for (let slot = 0; slot < PREAVERAGE_LENGTH; slot++) {
                this.upHistory[slot] = 0.0;
                this.downHistory[slot] = 0.0;
            }
            this.upInput1 = 0.0;
            this.upInput2 = 0.0;
            this.upOutput1 = 0.0;
            this.upOutput2 = 0.0;
            this.downInput1 = 0.0;
            this.downInput2 = 0.0;
            this.downOutput1 = 0.0;
            this.downOutput2 = 0.0;
            this.lastOutput = 0.0;
            this.currentValue = Number.NaN;
            this.primed = false;
        }
    
        public get length(): number {
            return this.parameters.length;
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
    
        public get state(): UltimateStrengthIndexState {
            return {
                acceptedSamples: this.count,
                previousClose: this.previousClose,
                nextIndex: this.nextIndex,
                upHistory: [
                    this.upHistory[0],
                    this.upHistory[1],
                    this.upHistory[2],
                    this.upHistory[3],
                ],
                downHistory: [
                    this.downHistory[0],
                    this.downHistory[1],
                    this.downHistory[2],
                    this.downHistory[3],
                ],
                upInput1: this.upInput1,
                upInput2: this.upInput2,
                upOutput1: this.upOutput1,
                upOutput2: this.upOutput2,
                downInput1: this.downInput1,
                downInput2: this.downInput2,
                downOutput1: this.downOutput1,
                downOutput2: this.downOutput2,
                lastOutput: this.lastOutput,
            };
        }
    
        /** Describes the output data of the indicator. */
        public metadata(): IndicatorMetadata {
            return buildMetadata(
                IndicatorIdentifier.UltimateStrengthIndex,
                this.mnemonic,
                this.description,
                [{ mnemonic: this.mnemonic, description: this.description }],
            );
        }
    
        /** Updates the Ultimate Strength Index with one scalar observation. */
        public update(sample: number): number {
            const price = validateSample(sample);
            if (Number.isNaN(price)) {
                return Number.NaN;
            }
    
            let up = 0.0;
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
    ✓ • 0ms

## Activity

    Searched the web for "Ultimate Strength Index" Ehlers November 2024 traders.com USI Traders' Tips

## Activity

    Opened https://traders.com/Documentation/FEEDbk_docs/2024/11/TradersTips.html

## Activity

    Opened https://traders.com/Documentation/FEEDbk_docs/2024/11/TradersTips.html

## Activity

    $ for file in py/indicators/john_ehlers/ultimate_strength_index/ultimate_strength_index.py {zig,rs}/src/indicators/john_ehlers/ultimate_strength_index/ultimate_strength_index.* ts/indicators/john-ehlers/ultimate-strength-index/ultimate-strength-index.ts; do echo $file; rg -n -i 'min.*strength|14\.0|sqrt|nan\(|is_nan|passthrough|denominator |last_output =|lastOutput =|primed|[<>] 3' "$file" | head -28; done; rg -n 'ultimateStrengthIndex|UltimateStrengthIndex' go/indicators/core/identifier.go go/indicators/factory/factory.go; rg -n '^func Test|0\.01' go/indicators/johnehlers/ultimatestrengthindex/ultimatestrengthindex_test.go | head -25; head -40 notes/indicators/shared/data/ant-settings.json; cat notes/indicators/shared/skills/indicator-description/recipes/step-up.json; rg -in 'hann|rsih' go/indicators/core/identifier.go
    py/indicators/john_ehlers/ultimate_strength_index/ultimate_strength_index.py
    40:SQRT_TWO: float = math.sqrt(2.0)
    43:PASSTHROUGH_COUNT: int = 3
    44:MINIMUM_STRENGTH: float = 0.01
    132:        angle = SQRT_TWO * PI / length
    211:        self._last_output = 0.0
    267:    def is_primed(self) -> bool:
    286:        if math.isnan(price):
    319:        if self._samples_seen < PASSTHROUGH_COUNT:
    341:        denominator = smoothed_up + smoothed_down
    347:            denominator != 0.0
    348:            and smoothed_up > MINIMUM_STRENGTH
    349:            and smoothed_down > MINIMUM_STRENGTH
    367:        self._last_output = next_output
    zig/src/indicators/john_ehlers/ultimate_strength_index/ultimate_strength_index.zig
    33:const passthrough_count: usize = 3;
    34:const minimum_strength: f64 = 0.01;
    43:    length: f64 = 14.0,
    124:    current_value: f64 = math.nan(f64),
    136:        const angle = @sqrt(@as(f64, 2.0)) * math.pi / params.length;
    183:            .last_output = 0.0,
    184:            .current_value = math.nan(f64),
    219:        self.last_output = 0.0;
    220:        self.current_value = math.nan(f64);
    252:    pub fn isPrimed(self: *const UltimateStrengthIndex) bool {
    271:            .last_output = self.last_output,
    293:        if (math.isNan(sample)) {
    294:            return math.nan(f64);
    328:        const smoothed_up: f64 = if (self.samples_seen < passthrough_count)
    337:        const smoothed_down: f64 = if (self.samples_seen < passthrough_count)
    350:        const denominator = smoothed_up + smoothed_down;
    356:        if (denominator != 0.0 and smoothed_up > minimum_strength and smoothed_down > minimum_strength) {
    375:        self.last_output = next_output;
    434:        .{ .length_value = 14.0, .expected = testdata.expectedL14() },
    444:fn expectCloseOrNan(actual: f64, expected: f64, tolerance: f64) !void {
    445:    if (math.isNan(expected)) {
    446:        try testing.expect(math.isNan(actual));
    449:    try testing.expect(!math.isNan(actual));
    464:        try testing.expect(!instance.isPrimed());
    465:        try testing.expect(math.isNan(instance.value()));
    469:            try testing.expect(instance.isPrimed());
    475:                try expectCloseOrNan(actual, expected_bar_two, exact_tolerance);
    477:            try expectCloseOrNan(actual, case_item.expected[bar_index], fixture_tolerance);
    rs/src/indicators/john_ehlers/ultimate_strength_index/ultimate_strength_index.rs
    25:const PASSTHROUGH_COUNT: usize = 3;
    26:const MINIMUM_STRENGTH: f64 = 0.01;
    63:            length: 14.0,
    145:        let angle = 2.0_f64.sqrt() * PI / params.length;
    234:        self.last_output = 0.0;
    285:        if sample.is_nan() {
    320:        let (smoothed_up, smoothed_down) = if self.samples_seen < PASSTHROUGH_COUNT {
    340:        let denominator = smoothed_up + smoothed_down;
    346:        if denominator != 0.0
    347:            && smoothed_up > MINIMUM_STRENGTH
    348:            && smoothed_down > MINIMUM_STRENGTH
    368:        self.last_output = next_output;
    382:    fn is_primed(&self) -> bool {
    430:    fn assert_close_or_nan(actual: f64, expected: f64, tolerance: f64, context: &str) {
    431:        if expected.is_nan() {
    432:            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
    454:            ("l14", 14.0, fixtures::expected_l14),
    473:            assert!(!indicator.is_primed());
    474:            assert!(indicator.value().is_nan());
    478:                assert!(indicator.is_primed());
    484:                    assert_close_or_nan(
    491:                assert_close_or_nan(
    497:                assert_close_or_nan(
    562:        assert_eq!(indicator.length(), 14.0);
    594:            length: 14.0,
    635:            assert_close_or_nan(bar_out, scalar_out, EXACT_TOLERANCE, "bar vs scalar");
    636:            assert_close_or_nan(quote_out, scalar_out, EXACT_TOLERANCE, "quote vs scalar");
    637:            assert_close_or_nan(trade_out, scalar_out, EXACT_TOLERANCE, "trade vs scalar");
    ts/indicators/john-ehlers/ultimate-strength-index/ultimate-strength-index.ts
    33:const SQRT_TWO = Math.sqrt(2.0);
    36:const PASSTHROUGH_COUNT = 3;
    37:const MINIMUM_STRENGTH = 0.01;
    78:    if (!Number.isFinite(candidate) && !Number.isNaN(candidate)) {
    104:    private lastOutput = 0.0;
    134:        const length = validateReal(params?.length ?? 14.0, 'length', MIN_LENGTH);
    149:        const angle = (SQRT_TWO * Math.PI) / length;
    194:        this.lastOutput = 0.0;
    196:        this.primed = false;
    261:        if (Number.isNaN(price)) {
    297:        if (this.count < PASSTHROUGH_COUNT) {
    319:        const denominator = smoothedUp + smoothedDown;
    326:            denominator !== 0.0 &&
    327:            smoothedUp > MINIMUM_STRENGTH &&
    328:            smoothedDown > MINIMUM_STRENGTH
    348:        this.lastOutput = nextOutput;
    350:        this.primed = true;
    go/indicators/core/identifier.go:233:    // UltimateStrengthIndex identifies Ehlers' Ultimate Strength Index (ULSI) indicator.
    go/indicators/core/identifier.go:234:    UltimateStrengthIndex Identifier = 157
    go/indicators/core/identifier.go:796:    ultimateStrengthIndex                          = "ultimateStrengthIndex"
    go/indicators/core/identifier.go:1119:    case UltimateStrengthIndex:
    go/indicators/core/identifier.go:1120:        return ultimateStrengthIndex
    go/indicators/core/identifier.go:1612:    case ultimateStrengthIndex:
    go/indicators/core/identifier.go:1613:        *i = UltimateStrengthIndex
    go/indicators/factory/factory.go:1158:    case core.UltimateStrengthIndex:
    go/indicators/factory/factory.go:1160:            return ultimatestrengthindex.NewUltimateStrengthIndexDefault()
    go/indicators/factory/factory.go:1174:        return ultimatestrengthindex.NewUltimateStrengthIndexParams(params)
    56:func TestUltimateStrengthIndexReferenceFixtures(t *testing.T) {
    124:func TestUltimateStrengthIndexMnemonicMetadataAndDescriptor(t *testing.T) {
    256:func TestUltimateStrengthIndexEntityRouting(t *testing.T) {
    297:func TestUltimateStrengthIndexPropertiesAndEdgeCases(t *testing.T) {
    308:        t.Fatalf("strict > 0.01 boundary violated: got %v, want 0.0", got)
    315:    assertCloseOrNaN(t, aboveOut, (0.0101-0.02)/(0.0101+0.02), 1e-12, "above boundary")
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
    {
        "entityKind": "scalar",
        "generatorKind": "step",
        "sampleCount": 384,
        "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        "step": { "value1": 100, "length1": 128, "value2": 110, "length2": 256 }
    }
    60:    // CommodityChannelIndex identifies the Donald Lambert Commodity Channel Index (CCI) indicator.
    61:    CommodityChannelIndex
    230:    // UltimateChannel identifies Ehlers' Ultimate Channel (ULCH) indicator.
    231:    UltimateChannel Identifier = 156
    266:    // MovingAverageDifferenceHann identifies Ehlers' Moving Average Difference-Hann (MADH) indicator.
    267:    MovingAverageDifferenceHann Identifier = 168
    347:    // DirectionalMovementHann identifies Ehlers' Directional Movement Hann (DMH).
    348:    DirectionalMovementHann Identifier = 195
    350:    // RsiHann identifies Ehlers' RSI with Hann windowing (RSIH).
    351:    RsiHann Identifier = 196
    377:    // AdaptiveCommodityChannelIndex identifies Ehlers' Adaptive Commodity Channel Index (ADACCI).
    378:    AdaptiveCommodityChannelIndex Identifier = 205
    380:    // SwamiCommodityChannelIndex identifies Ehlers' Swami Commodity Channel Index (SWACCI).
    381:    SwamiCommodityChannelIndex Identifier = 206
    476:    // JurikCommodityChannelIndex identifies the Jurik Commodity Channel Index (JCCX) indicator.
    477:    JurikCommodityChannelIndex
    734:    commodityChannelIndex = "commodityChannelIndex"
    795:    ultimateChannel                                = "ultimateChannel"
    807:    movingAverageDifferenceHann                    = "movingAverageDifferenceHann"
    834:    directionalMovementHann                        = "directionalMovementHann"
    835:    rsiHann                                        = "rsiHann"
    844:    adaptiveCommodityChannelIndex                  = "adaptiveCommodityChannelIndex"
    845:    swamiCommodityChannelIndex                     = "swamiCommodityChannelIndex"
    872:    jurikCommodityChannelIndex              = "jurikCommodityChannelIndex"
    1016:    case CommodityChannelIndex:
    1017:        return commodityChannelIndex
    1117:    case UltimateChannel:
    1118:        return ultimateChannel
    1141:    case MovingAverageDifferenceHann:
    1142:        return movingAverageDifferenceHann
    1195:    case DirectionalMovementHann:
    1196:        return directionalMovementHann
    1197:    case RsiHann:
    1198:        return rsiHann
    1215:    case AdaptiveCommodityChannelIndex:
    1216:        return adaptiveCommodityChannelIndex
    1217:    case SwamiCommodityChannelIndex:
    1218:        return swamiCommodityChannelIndex
    1254:    case JurikCommodityChannelIndex:
    1255:        return jurikCommodityChannelIndex
    1509:    case commodityChannelIndex:
    1510:        *i = CommodityChannelIndex
    1610:    case ultimateChannel:
    1611:        *i = UltimateChannel
    1634:    case movingAverageDifferenceHann:
    1635:        *i = MovingAverageDifferenceHann
    1688:    case directionalMovementHann:
    1689:        *i = DirectionalMovementHann
    1690:    case rsiHann:
    1691:        *i = RsiHann
    1708:    case adaptiveCommodityChannelIndex:
    1709:        *i = AdaptiveCommodityChannelIndex
    1710:    case swamiCommodityChannelIndex:
    1711:        *i = SwamiCommodityChannelIndex
    1747:    case jurikCommodityChannelIndex:
    1748:        *i = JurikCommodityChannelIndex
    ✓ • 0ms

## Activity

    $ cat go/indicators/johnehlers/rsihann/params.go | head -85; rg -n 'denominator|down|output|value =|numerator|Hann' go/indicators/johnehlers/rsihann/rsihann.go | tail -28; sed -n '297,347p' go/indicators/johnehlers/ultimatestrengthindex/ultimatestrengthindex_test.go; sed -n '44,48p' ../znote/inputs/john-ehlers/tasc/2024-11*/content.md; cat notes/indicators/shared/skills/indicator-description/references/step-response.md | head -25; rg -n 'min|length|tick' ../znote/inputs/john-ehlers/tasc/2024-11*/tips/TradingView_USI.pine | head; git status --short
    package rsihann
    
    import (
        "fmt"
    
        "zpano/entities"
        "zpano/indicators/core"
    )
    
    // Params configures Ehlers' RSI with Hann windowing.
    type Params struct {
        // Length is the number of consecutive differences to weigh (>= 1).
        Length int
        // BarComponent selects the bar input. Zero defaults to Close.
        BarComponent entities.BarComponent
        // QuoteComponent selects the quote input. Zero defaults to Mid.
        QuoteComponent entities.QuoteComponent
        // TradeComponent selects the trade input. Zero defaults to Price.
        TradeComponent entities.TradeComponent
    }
    
    // DefaultParams returns Ehlers' January 2022 defaults.
    func DefaultParams() *Params {
        return &Params{Length: 14}
    }
    
    func (p Params) withDefaultComponents() Params {
        if p.BarComponent == 0 {
            p.BarComponent = entities.DefaultBarComponent
        }
        if p.QuoteComponent == 0 {
            p.QuoteComponent = entities.DefaultQuoteComponent
        }
        if p.TradeComponent == 0 {
            p.TradeComponent = entities.DefaultTradeComponent
        }
        return p
    }
    
    // Mnemonic returns the configured RSI Hann mnemonic.
    func (p Params) Mnemonic() string {
        p = p.withDefaultComponents()
        suffix := core.ComponentTripleMnemonic(p.BarComponent, p.QuoteComponent, p.TradeComponent)
        return fmt.Sprintf("rsih(%d%s)", p.Length, suffix)
    }
    1:// Package rsihann implements John F. Ehlers' RSI with Hann windowing (TASC, January 2022).
    13:// RsiHann compares Hann-weighted gains and losses over consecutive price differences.
    14:type RsiHann struct {
    25:// NewRsiHann creates an RSI Hann instance using the supplied parameters.
    26:func NewRsiHann(params *Params) (*RsiHann, error) {
    48:    instance := &RsiHann{weights: make([]float64, length), prices: make([]float64, length+1)}
    54:    instance.LineIndicator = core.NewLineIndicator(mnemonic, "RSI with Hann windowing (RSIH) "+mnemonic,
    60:func (s *RsiHann) Length() int { return len(s.weights) }
    63:func (s *RsiHann) WarmupBars() int { return s.Length() }
    66:func (s *RsiHann) IsPrimed() bool {
    72:// Value returns the latest accepted output, or NaN during warmup.
    73:func (s *RsiHann) Value() float64 {
    83:func (s *RsiHann) Reset() {
    103:func (s *RsiHann) TryUpdate(sample float64) (float64, error) {
    124:            downChange := older - newer
    129:            if downChange > 0.0 {
    130:                losses += float64(weight * downChange)
    157:func (s *RsiHann) Update(sample float64) float64 {
    165:// Metadata describes the RSI Hann scalar output.
    166:func (s *RsiHann) Metadata() core.Metadata {
    167:    return core.BuildMetadata(core.RsiHann, s.Mnemonic, s.Description,
    func TestUltimateStrengthIndexPropertiesAndEdgeCases(t *testing.T) {
        t.Parallel()
    
        exactBoundary, _ := NewUltimateStrengthIndexDefault()
        if got := exactBoundary.Update(0.0); got != 0.0 {
            t.Fatalf("Update(0.0) = %v, want 0.0", got)
        }
        if got := exactBoundary.Update(0.04); got != 0.0 {
            t.Fatalf("Update(0.04) = %v, want 0.0", got)
        }
        if got := exactBoundary.Update(-0.04); got != 0.0 {
            t.Fatalf("strict > 0.01 boundary violated: got %v, want 0.0", got)
        }
    
        aboveBoundary, _ := NewUltimateStrengthIndexDefault()
        aboveBoundary.Update(0.0)
        aboveBoundary.Update(0.0404)
        aboveOut := aboveBoundary.Update(-0.0396)
        assertCloseOrNaN(t, aboveOut, (0.0101-0.02)/(0.0101+0.02), 1e-12, "above boundary")
    
        for _, rc := range allReferenceCases() {
            constInd, _ := NewUltimateStrengthIndex(&rc.params)
            risingInd, _ := NewUltimateStrengthIndex(&rc.params)
            fallingInd, _ := NewUltimateStrengthIndex(&rc.params)
            for step := 0; step < 80; step++ {
                if got := constInd.Update(50.0); got != 0.0 {
                    t.Fatalf("const series bar %d = %v, want 0.0", step, got)
                }
                if got := risingInd.Update(50.0 + 1.25*float64(step)); got != 0.0 {
                    t.Fatalf("rising series bar %d = %v, want 0.0", step, got)
                }
                if got := fallingInd.Update(500.0 - 1.25*float64(step)); got != 0.0 {
                    t.Fatalf("falling series bar %d = %v, want 0.0", step, got)
                }
            }
        }
    
        baseInd, _ := NewUltimateStrengthIndexDefault()
        shiftedInd, _ := NewUltimateStrengthIndexDefault()
        negatedInd, _ := NewUltimateStrengthIndexDefault()
        for barIndex, price := range testInput {
            baseOut := baseInd.Update(price)
            shiftedOut := shiftedInd.Update(price + 500.0)
            negatedOut := negatedInd.Update(-price)
            assertCloseOrNaN(t, shiftedOut, baseOut, 1e-11, fmt.Sprintf("shift[%d]", barIndex))
            assertCloseOrNaN(t, negatedOut, -baseOut, exactTolerance, fmt.Sprintf("negated[%d]", barIndex))
        }
    
        subject, _ := NewUltimateStrengthIndexDefault()
        clean, _ := NewUltimateStrengthIndexDefault()
        for barIndex := 0; barIndex < 40; barIndex++ {
    Interestingly, the USI requires much more data than an RSI to get a useful indicator. Figure 1 shows the USI (in blue) using a length of 28 bars compared to MyRSIH (in red) using a length of 14 bars. Although the USI uses twice as much data in its calculation, it has significantly less lag. For example, the zero crossings of the USI typically precede the zero crossings of the MyRSIH by three bars or so. Both indicators show bullish conditions when they are above zero and bearish conditions when they are below zero. It is obvious that the USI is not as smooth as MyRSIH. Reducing lag comes at the expense of filtering efficiency.
    
    ![Figure 1: The Ultimate Strength Index (USI) vs. MyRSIH. The USI has less lag than the MyRSIH although it's using twice as much data. In this example, the USI (blue) uses a length of 28 bars compared to MyRSIH (red) using a length of 14 bars. Zero crossings of the USI typically precede zero crossings of the MyRSIH by about three bars.](assets/figure-01.png)
    **Figure 1:** The Ultimate Strength Index (USI) vs. MyRSIH. The USI has less lag than the MyRSIH although it's using twice as much data. In this example, the USI (blue) uses a length of 28 bars compared to MyRSIH (red) using a length of 14 bars. Zero crossings of the USI typically precede zero crossings of the MyRSIH by about three bars.
    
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
    
    14:int length1 = input.int(28, 'USI Length:', minval = 1)
    46:    float eps = syminfo.mintick
    60:float usi = UltimateStrengthIndex(src, length1)
    ✓ • 0ms

## Activity

    $ sed -n '114,150p' go/indicators/johnehlers/rsihann/rsihann.go; head -3 notes/indicators/shared/data/ant.csv; tail -3 notes/indicators/shared/data/ant.csv; sed -n '270,299p' py/indicators/john_ehlers/ultimate_strength_index/ultimate_strength_index.py; rg -n '01|[Tt]rade[Ss]tation' ../znote/inputs/john-ehlers/tasc/2024-11*/tips/tips.md | head -10; rg '^(#|\*\*)' notes/indicators/shared/skills/indicator-description/templates/description.md
        }
    
        result := s.lastOutput
        if s.priceCount >= length {
            // All earlier differences were checked when their newer price arrived.
            newer := sample
            var gains, losses float64
            for _, weight := range s.weights {
                older := s.prices[index]
                upChange := newer - older
                downChange := older - newer
                // Round products before adding to match the source's binary64 arithmetic.
                if upChange > 0.0 {
                    gains += float64(weight * upChange)
                }
                if downChange > 0.0 {
                    losses += float64(weight * downChange)
                }
                newer = older
                index = previousIndex(index, length)
            }
            movement := gains + losses
            if !isFinite(movement) {
                return math.NaN(), errors.New("RSIH weighted price-change sums must be finite")
            }
            if movement != 0.0 {
                result = (gains - losses) / movement
            }
        }
    
        s.prices[s.nextIndex] = sample
        s.nextIndex = (s.nextIndex + 1) % len(s.prices)
        if s.priceCount < len(s.prices) {
            s.priceCount++
        }
        s.lastOutput = result
        if s.priceCount < len(s.prices) {
    2026-11-24 04:00;85.11;81518.42554499999
    2026-11-24 04:01;84.93;156138.434709
    2026-11-24 04:02;84.75;5672.846378
    2026-12-11 19:57;121.2487;915.298
    2026-12-11 19:58;121.2894;1262.1387809999999
    2026-12-11 19:59;121.3093;2900.893002
        def metadata(self) -> Metadata:
            return build_metadata(
                Identifier.ULTIMATE_STRENGTH_INDEX,
                self._line.mnemonic,
                self._line.description,
                [
                    OutputText(
                        mnemonic=self._line.mnemonic,
                        description=self._line.description,
                    )
                ],
            )
    
        def update(self, sample: float) -> float:
            """Consume one scalar sample and return the Ultimate Strength Index value."""
            price = _validate_sample(sample)
            if math.isnan(price):
                return math.nan
    
            if self._samples_seen == 0:
                up = 0.0
                down = 0.0
            elif price > self._previous_close:
                up = price - self._previous_close
                down = 0.0
            elif price < self._previous_close:
                up = 0.0
                down = self._previous_close - price
            else:
                up = 0.0
    12:## TradeStation
    16:**Code:** [`TradeStation_USI.els`](TradeStation_USI.els)
    85:If (USU + USD <> 0 and USU > .01 and USD > .01) then
    94:![Figure 1: TradeStation. A daily chart of the emini S&P 500 continuous futures contract (ES) demonstrates the ultimate strength index indicator applied.](assets/TT-Tradestation.gif)
    96:*This article is for informational purposes. No type of trading or investment recommendation, advice, or strategy is being made, given, or in any manner provided by TradeStation Securities or its affiliates.*
    98:*—John Robinson, TradeStation Securities, Inc., www.TradeStation.com*
    315:    StartDate:    2023-01-01
    316:    EndDate:    2024-08-01
    351:    USI:    if(USU + USD <> 0 and USU > 0.01 and USD > 0.01, (USU - USD) / (USU + USD), USI[1])
    435:  StartDate = 20230801;
    # [Full indicator name] ([abbreviation])
    ## History and development
    ## Purpose and trading applications
    ## Intuition
    ## Parameters
    ## Mathematical formulation
    ## Step response
    ## Frequency response
    ## Interpretation and limitations
    ## References
    ## Appendix A. [Derivation or supplementary comparison]
    ✓ • 0ms

## Assistant

# Proposed entry: Ultimate Strength Index (USI)

**Destination:** `notes/indicators/john-ehlers/ultimate-strength-index/`  
**Source:** `readme/indicators/john-ehlers/ultimate-strength-index/description.md`  
**Factory identifier:** `ultimateStrengthIndex`  
**Library mnemonic:** `ulsi(14)`

The destination does not yet exist. The original research description will remain unchanged.

I have reviewed the supplied description, the five language implementations, the local transcription of Ehlers' November 2024 article, the TradeStation listing and the related indicator-description skill.

## 1. Editorial focus

The central theme will be **the distinction between directional strength, filtering lag and the persistence of a previously calculated reading**.

USI is more than a centered RSI with a different smoothing filter. Its four-bar preprocessing, independent cancellation filters and conditional assignment produce behavior that conventional RSI intuition does not always explain.

The entry will address three particularly interesting properties:

- Increasing the smoothing period changes the filtering characteristics without introducing the same delay as an equivalently long conventional moving average.
- An uninterrupted rise from initialization can produce a USI of zero rather than positive saturation.
- Although the normalization is dimensionless, the fixed strength threshold prevents complete price-scale invariance.

## 2. Proposed article structure

### Definition

Introduce USI as a causal, bounded momentum oscillator measuring the normalized imbalance between independently filtered upward and downward price changes.

Explain the distinction between a newly calculated reading and a retained reading, the nominal range of −1 to +1, and the zero balance line.

### History and development

Trace the development through four stages:

| Publication | Contribution |
|---|---|
| Wilder (1978), *New Concepts in Technical Trading Systems* | Original Relative Strength Index |
| Ehlers (January 2022), *(Yet Another) Improved RSI* | Hann-windowed strength averaging, MyRSIH |
| Ehlers (April 2024), *The Ultimate Smoother* | Low-lag filtering by cancellation |
| Ehlers (November 2024), *Ultimate Strength Index (USI)*, 42(11), 8–12 | Combination of centered strength normalization and cancellation filtering |

Discuss the November article's three examples:

- USI(28) versus MyRSIH(14).
- USI(28) versus USI(112).
- USI versus itself delayed by two bars.

Distinguish Ehlers' reported approximately three-bar crossing advantage in his example from a general delay guarantee.

Verify the remaining publication metadata and cover permissions before inclusion.

### Purpose and trading applications

Cover four interpretations:

- **Directional balance:** positive and negative readings, conditional on the strength gate.
- **Trend identification:** longer periods and the frequency of zero crossings.
- **Swing identification:** shorter periods, extrema and two-bar delayed crossovers.
- **Ambiguous readings:** sustained values caused by conditional persistence rather than continuing directional pressure.

Use observed market examples and counterexamples without presenting any crossover rule as a validated trading strategy.

### Intuition

Develop two complementary explanations.

**Physical analogy — filtering by cancellation.** Explain how subtracting a high-frequency estimate from an unchanged signal differs from accumulating observations in a conventional smoother.

**Measurement analogy — a gated balance.** Two independently filtered strength measurements feed a balance instrument that updates only when both measurements are sufficiently large. Otherwise, the instrument retains its previous indication.

Explain where the analogy breaks down: the cancellation filter can produce negative intermediate strengths, unlike a physical reservoir containing only positive quantities.

### Parameters

| Parameter | Symbol | Default | Domain | Meaning |
|---|---|---:|---|---|
| `length` | \(P\) | 14 | Finite real ≥ 1 | Critical period of both Ultimate Smoothers |
| `barComponent` | \(x_t\) | Close | Bar component | Selected bar input |
| `quoteComponent` | \(x_t\) | Mid | Quote component | Selected quote input |
| `tradeComponent` | \(x_t\) | Price | Trade component | Selected trade input |

Distinguish configurable parameters from fixed algorithm constants:

- Preliminary averaging length: **4**.
- Minimum filtered strength: **0.01**.
- Initial smoother pass-through: **3 samples**.
- Initial USI: **0**.

Use lengths **14, 28 and 112** consistently throughout the main experiments. Include 28.5 in the numerical validation to demonstrate fractional-period support.

### Mathematical formulation

Develop the calculation progressively rather than transcribing the implementation.

**1. Directional decomposition**

\[
\Delta_t=x_t-x_{t-1}
\]

\[
SU_t=\max(\Delta_t,0),\qquad
SD_t=\max(-\Delta_t,0).
\]

**2. From conventional RSI to centered RSI**

Derive the transformation from the conventional 0–100 scale to a signed balance:

\[
2\frac{G_t}{G_t+L_t}-1
=\frac{G_t-L_t}{G_t+L_t}.
\]

Explain why changing the averaging operation before division differs from smoothing an already calculated RSI.

**3. Four-bar preprocessing**

\[
A_t^u=\frac14\sum_{k=0}^{3}SU_{t-k},
\qquad
A_t^d=\frac14\sum_{k=0}^{3}SD_{t-k}.
\]

**4. Independent Ultimate Smoothers**

Derive the full-precision coefficients and recursive equations, explaining the cancellation mechanism and independent state of the two paths.

**5. Conditional normalization**

With \(U_t\) and \(D_t\) denoting the filtered strengths:

\[
I_t=
\begin{cases}
\dfrac{U_t-D_t}{U_t+D_t},
& U_t+D_t\ne0,\ U_t>0.01,\ D_t>0.01,\\[6pt]
I_{t-1},&\text{otherwise}.
\end{cases}
\]

Explain strict inequalities, continued filter updates during held readings, boundedness and the absence of clipping.

**6. A useful alternative interpretation**

Derive the identities

\[
SU_t-SD_t=\Delta_t,\qquad
SU_t+SD_t=|\Delta_t|.
\]

Because both strength paths use the same linear filtering operation \(\mathcal F_P\), the unguarded ratio can be expressed as

\[
I_t=
\frac{\mathcal F_P(\Delta)_t}
     {\mathcal F_P(|\Delta|)_t}.
\]

This provides an intuitive interpretation as filtered directional movement relative to filtered total movement. Explain why the original two-strength gate must still be respected.

**7. Initialization and exceptional cases**

Document the first-close baseline, zero-filled histories, fixed divisor, recursion beginning at index 3, immediate priming, reset behavior and missing samples.

Include a small hand-calculated example demonstrating the strict threshold.

### Step response

Show why the standard upward price step does not necessarily produce an oscillator excursion. Contrast a cold, constant prehistory with a previously active two-sided market.

### Frequency response

Separate the linear strength-processing paths from the nonlinear complete indicator.

Derive the four-bar averaging response and its 1.5-sample group delay, then combine it with the Ultimate Smoother response.

Use controlled periodic experiments for the complete USI. Do not assign a universal frequency response or group delay to the nonlinear, state-retaining oscillator.

### Interpretation and limitations

Reconcile the market and synthetic experiments, covering:

- Responsiveness versus filtering efficiency.
- The difference between balance and stale output.
- Conditional scale invariance.
- Negative intermediate filter excursions.
- Sampling frequency and price denomination.
- Zero crossings versus actual price reversals.
- Immediate availability versus settled filter state.
- Differences from Wilder RSI and Hann-windowed RSI.

## 3. Figure inventory

All predictions below are hypotheses or mathematical expectations to be checked during production, not reported experimental measurements.

### Market studies

Use the shared ANT one-minute closing-price fixture, with its preceding warmup history, last 2,048 observations and visible selection of December 11, 2026, 09:15–16:15 local time.

| Stem | Experiment | Settings | Prediction and numerical check |
|---|---|---|---|
| `s01` | Parameter comparison | USI(14), USI(28), USI(112) | Compare crossing counts, durations on either side of zero and retained readings. |
| `s02` | Ehlers' historical comparison | USI(28), RSIH(14) | Measure matched zero-crossing offsets and unmatched crossings. Test whether the reported timing advantage appears on this dataset. |
| `s03` | Swing interpretation | USI(28) and its two-sample delayed value | Examine crossovers near extrema, additional crossovers and ambiguous cases. |

Price and oscillator values will occupy separate panes. Oscillator comparisons will use consistent scales, zero references, colors and line patterns.

### Step and persistence studies

| Stem | Input and window | Settings | Prediction and numerical check |
|---|---|---|---|
| `s04` | Standard scalar step: 128 samples at 100, then 256 at 110 | 14, 28, 112 | Expect zero throughout because downward strength never becomes sufficient. Verify every output. |
| `s05` | 512 samples alternating between 99 and 100, ending at 100, followed by 512 at 110 | 14, 28, 112 | Measure the excursion, last accepted ratio and subsequent retained value. |
| `s06` | 512 alternating samples, followed by 256 rising samples at +0.25 per sample and 256 falling samples at −0.25 | 14, 28, 112 | Examine gate closure, persistence and reopening during reversal. |

The second and third studies distinguish a genuinely balanced reading from one retained because a strength has become insufficient.

### Empirical frequency studies

Use noiseless scalar sinusoids

\[
x_t=100+A\sin(2\pi t/T)
\]

with zero initial phase, 2,048 observations and an initial 1,024 samples excluded from steady-state measurements.

| Stem | Period \(T\) | Amplitude \(A\) | Purpose |
|---|---:|---:|---|
| `s07` | 8 | 2 | Fast alternating movement and preliminary smoothing |
| `s08` | 32 | 2 | Intermediate swing behavior |
| `s09` | 128 | 2 | Slow movement, prolonged one-sided strengths and persistence |
| `s10` | 32 | 4 | Scale comparison against `s08` |
| `s11` | 32 | 0.05 | Fixed-threshold effects at small price changes |

For each length, measure:

- Peak-to-peak oscillator range.
- Zero-crossing offsets relative to input extrema.
- Fraction of samples satisfying the strength gate.
- Longest uninterrupted held interval.
- Cycle-to-cycle convergence.

The amplitude experiments will distinguish normalization from the effects of the absolute 0.01 threshold.

### Original explanatory SVGs

| Filename | Purpose |
|---|---|
| `strength-paths.svg` | Directional decomposition, four-bar averages, independent smoothers and normalization. |
| `conditional-balance.svg` | Update versus hold regions in the filtered \(U,D\) plane, including the 0.01 boundaries. |
| `strength-path-response.svg` | Calculated magnitude responses of the four-bar average, Ultimate Smoother and combined linear path. |
| `strength-path-delay.svg` | Group delay of the linear stages for periods 14, 28 and 112. |
| `gate-persistence.svg` | Computed filtered strengths, threshold crossings and retained oscillator output for the controlled persistence experiment. |

The linear-response diagrams will explicitly identify their subject as the **strength-processing path**, not the complete USI.

## 4. Proposed appendices

- **Appendix A — Cancellation-filter derivation.** Transfer functions, poles, limiting behavior and the contribution of the four-bar average.
- **Appendix B — Equivalent directional-movement formulation.** Derivation using filtered signed and absolute differences, including the equivalent gate condition.
- **Appendix C — Numerical example and initialization.** Worked startup calculations, threshold equality, flat and monotonic inputs.
- **Appendix D — Published and platform variants.** Relevant differences between EasyLanguage, TradeStation, TradingView, NinjaTrader and zpano.

## 5. Source reconciliation and verification

The preliminary inspection identified several distinctions worth preserving.

| Subject | Published or prototype behavior | zpano behavior |
|---|---|---|
| Coefficients | Printed approximations `1.414` and `3.14159` | Full-precision \(\sqrt2\) and \(\pi\) |
| Startup | Platform-dependent chart history | Explicit zero-seeded standalone initialization |
| Strength threshold | Strict 0.01 in both paths | Preserved |
| Failed condition | Retain previous value | Preserved |
| Missing input | Research prototype rejects NaN | Library ports return NaN without advancing state |
| Fractional period | Supported by research specification | Supported |
| TradingView variant | Default 28, instrument tick threshold | Default 14, absolute 0.01 threshold |

Production verification will include:

- All 12 existing reference cases across the 252-close fixture.
- Cross-language numerical comparisons targeting 13 decimal places.
- Strict threshold equality and immediately-above-threshold cases.
- Reset, missing-input, monotonic-input and causal-prefix checks.
- Independent calculation of all numerical figure claims.
- Standalone HTML and SVG rendering inspection.
- APA 7 references reconciled with BibTeX and verified publication metadata.

## 6. Deliverables

```text
notes/indicators/john-ehlers/ultimate-strength-index/
├── readme.md
├── references.bib
└── assets/
    ├── run.sh
    ├── analysis.py
    ├── inputs.py
    ├── figures.py
    ├── s01.json … s11.json
    ├── s01.html … s11.html
    ├── s01.svg … s11.svg
    ├── synthetic input recipes and CSVs
    ├── strength-paths.svg
    ├── conditional-balance.svg
    ├── strength-path-response.svg
    ├── strength-path-delay.svg
    └── gate-persistence.svg
```

Verified publication covers will be included only where reuse permissions can be established.

**Approval requested:** Shall I proceed with this outline, the eleven studies and five explanatory diagrams?

Following the skill's planning instructions, I have not yet created files or generated figures.

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/SKILL.md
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.16-05-05.account_get-access-token.76.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.16-05-05.account_get-access-token.76.log'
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.16-05-05.version.198.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.16-05-05.version.198.log'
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
    ✗ (-1) • 32m 39s

## Activity

    $ cat readme/indicators/john-ehlers/ultimate-strength-index/description.md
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.16-05-05.account_get-access-token.76.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.16-05-05.account_get-access-token.76.log'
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.16-05-05.version.197.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.16-05-05.version.197.log'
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
    ✗ (-1) • 32m 38s

## Activity

    $ git status --short; rg --files --hidden notes readme -g 'AGENTS.md'; ls -la notes/indicators/john-ehlers; ls -la readme/indicators/john-ehlers/ultimate-strength-index; ls -la notes/indicators/john-ehlers/ultimate-strength-index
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.16-05-05.account_get-access-token.80.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.16-05-05.account_get-access-token.80.log'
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.16-05-05.version.199.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.16-05-05.version.199.log'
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
    ✗ (-1) • 32m 38s

## User

please implement

## Assistant

I’ll check the chart tools and source material, then build the approved studies and entry.

## Activity

    $ git status --short; ls notes/indicators/john-ehlers/ultimate-strength-index; find notes -name AGENTS.md; ls notes/indicators/shared; ls -l go/istudy; which go node zig rustc cargo; ls -la notes/indicators/shared/skills/indicator-description; cat notes/indicators/shared/skills/indicator-description/templates/run.sh; cat notes/indicators/john-ehlers/ultimate-oscillator/assets/{s01,s02}.json | head -135; cat notes/indicators/shared/skills/indicator-description/references/quality-review.md
    ls: cannot access 'notes/indicators/john-ehlers/ultimate-strength-index': No such file or directory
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
    -rwxr-xr-x 1 dev dev 9593043 Dec 29 21:11 go/istudy
    /usr/local/bin/go
    /home/dev/.nvm/versions/node/v26.13.0/bin/node
    /usr/local/bin/zig
    /home/dev/.cargo/bin/rustc
    /home/dev/.cargo/bin/cargo
    total 36
    drwxr-xr-x 7 dev dev 4096 Dec 30 20:53 .
    drwxr-xr-x 4 dev dev 4096 Dec 30 20:23 ..
    -rw-r--r-- 1 dev dev 4895 Dec 30 20:57 SKILL.md
    drwxr-xr-x 2 dev dev 4096 Dec 30 20:56 examples
    drwxr-xr-x 2 dev dev 4096 Dec 30 20:23 recipes
    drwxr-xr-x 2 dev dev 4096 Dec 30 20:56 references
    drwxr-xr-x 2 dev dev 4096 Dec 30 20:23 scripts
    drwxr-xr-x 2 dev dev 4096 Dec 30 20:26 templates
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
        "description":"ANT one-minute closes · critical period / bandwidth · ULOSC in RMS units",
        "include":"../../../shared/data/ant-settings.json",
        "layout":{"linearView":"line","interpolation":"linear","timeTicksFormat":"%H:%M","pricePaneHeight":255,"indicatorPaneHeight":260,"volumeInPricePane":false},
        "indicators": [
            {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":10,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"10 / 2","color":"#ffb74d","width":1.8,"dash":"5,2"}}},
            {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":20,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"20 / 2","color":"#81e6c0","width":2.2,"horizontals":[{"value":0,"color":"#9ba8b7"}]}}},
            {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":30,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"30 / 2","color":"#b3a5ff","width":1.9,"dash":"10,3"}}}
        ]
    }
    {
        "description":"ANT one-minute closes · varying bandwidth · ULOSC in RMS units",
        "include":"s01.json",
        "indicators": [
            {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":20,"bandwidth":1.4}, "outputs":{"0":{"group":"ulosc","mnemonic":"20 / 1.4","color":"#ff96a8","width":1.9,"dash":"5,2"}}},
            {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":20,"bandwidth":2}, "outputs":{"0":{"group":"ulosc","mnemonic":"20 / 2","color":"#81e6c0","width":2.2,"horizontals":[{"value":0,"color":"#9ba8b7"}]}}},
            {"identifier":"ultimateOscillatorEhlers", "params":{"bandEdge":20,"bandwidth":4}, "outputs":{"0":{"group":"ulosc","mnemonic":"20 / 4","color":"#74c3ff","width":1.9,"dash":"10,3"}}}
        ]
    }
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
    ✓ • 0ms

## Activity

    $ cat notes/indicators/shared/make-study.sh; cat notes/indicators/john-ehlers/ultimate-oscillator/assets/{s03,s05}.json; head -110 notes/indicators/john-ehlers/ultimate-oscillator/assets/analysis.py; cat notes/indicators/shared/skills/indicator-description/references/{frequency-response,synthetic-data}.md | head -100; ls ~/.npm/_npx/*/node_modules/{playwright,puppeteer,katex} -d; ls ~/.cache/ms-playwright; which chromium; ls ts/node_modules/.bin | head; head -85 notes/indicators/shared/skills/indicator-description/scripts/export-svg.cjs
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
    {
        "include":"edges.json",
        "description":"Step at 02:08 (index 128) · varying edge · ULOSC in RMS units",
        "data":{"file":"step-up.csv","type":"scalar","key":"input","mnemonic":"Step 100 to 110","delimiter":";","hasHeader":false},
        "layout":{"nav":false,"interpolation":"linear","timeTicksFormat":"%H:%M","pricePaneHeight":155,"indicatorPaneHeight":270,"margin":{"right":45}}
    }
    {
        "description":"Period 8 · amplitude 2 · final 200 samples · ULOSC in RMS units",
        "data":{"file":"tone-8-a2.csv","type":"scalar","key":"input","mnemonic":"Period 8, A = 2","delimiter":";","hasHeader":false,"last":200,"warmup":true},
        "layout":{"nav":false,"interpolation":"linear","timeTicksFormat":"%H:%M","pricePaneHeight":160,"indicatorPaneHeight":185,"margin":{"right":45}},
        "indicators":[{"identifier":"ultimateOscillatorEhlers","params":{"bandEdge":20,"bandwidth":2},"outputs":{"0":{"group":"ulosc","mnemonic":"20 / 2","color":"#81e6c0","width":2.2,"horizontals":[{"value":0,"color":"#9ba8b7"}]}}}]
    }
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
    ls: cannot access '/home/dev/.npm/_npx/*/node_modules/puppeteer': No such file or directory
    ls: cannot access '/home/dev/.npm/_npx/*/node_modules/katex': No such file or directory
    /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright
    chromium-1228
    chromium_headless_shell-1228
    ffmpeg-1011
    glob
    jasmine
    node-which
    rimraf
    tsc
    tsserver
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
    ✓ • 0ms

## Activity

    Searched the web for site:traders.com 2024 November Ultimate Strength Index USI John Robinson Traders Tips Ehlers

## Activity

    Searched the web for site:store.traders.com "Improved RSI" 40 2022 Ehlers 26

## Activity

    $ cat notes/indicators/john-ehlers/ultimate-smoother/references.bib | head -42; cat notes/indicators/shared/skills/indicator-description/templates/description.md | head -50; head -16 notes/indicators/shared/skills/indicator-description/examples/writing-examples.md; rg -n 'offset|shift|delay|MinValue|MaxValue|Domain' go/cmd/istudy -g '*.go' | head -30; head -60 notes/indicators/shared/make-study.cjs; rg -n 'Axis|[yY]Domain|valueRange|horizontal' notes/indicators/shared/indicator-study.html | head -28; which apply_patch; cat ts/package.json | head -65; ls ts/dist/indicators/john-ehlers/ultimate-strength-index; rg -n 'test "' zig/src/indicators/john_ehlers/ultimate_strength_index/ultimate_strength_index.zig; ls ../znote/inputs/welles-wilder; find /usr /home/dev -name 'katex*.js' 2>/dev/null | head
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
    # Three treatments of the same material
    
    These passages illustrate editorial decisions. They are not historical evidence, a bibliography or substitute captions. Check the relevant sources and charts before stating observations in an entry.
    
    ## Definition
    
    **Weak:** The moving average is a powerful and popular tool for identifying trends.
    
    **Essay:** What does a twenty-day average remember about the first of those days? Exactly as much as it remembers about the last.
    
    **Entry:** The simple moving average (SMA) is the arithmetic mean of the most recent $N$ observations, including the current observation. Each contributes a weight of $1/N$. When applied to closing prices, the result has the same units as the price.
    
    ## Historical attribution
    
    **Weak:** Wilder was the first to discover overbought markets.
    
    go/cmd/istudy/csv.go:488:        return nil, errors.New("timezone offset out of range")
    go/cmd/istudy/csv.go:491:    offsetSeconds := sign * (tzHour*3600 + tzMinute*60)
    go/cmd/istudy/csv.go:492:    if offsetSeconds == 0 {
    go/cmd/istudy/csv.go:495:    return time.FixedZone(raw, offsetSeconds), nil
    go/cmd/istudy/timezone.go:90:// every port rejects a malformed database instead of freezing the last offset.
    go/cmd/istudy/timezone.go:194:func offsetSuffix(offset int, negativeZero bool) (string, error) {
    go/cmd/istudy/timezone.go:195:    if offset%60 != 0 || offset <= -86400 || offset >= 86400 {
    go/cmd/istudy/timezone.go:196:        return "", fmt.Errorf("timezone offset cannot be represented as ±HH:MM")
    go/cmd/istudy/timezone.go:199:    if offset < 0 || negativeZero {
    go/cmd/istudy/timezone.go:202:    if offset < 0 {
    go/cmd/istudy/timezone.go:203:        offset = -offset
    go/cmd/istudy/timezone.go:205:    return fmt.Sprintf("%s%02d:%02d", sign, offset/3600, offset%3600/60), nil
    go/cmd/istudy/timezone.go:210:    offset := 0
    go/cmd/istudy/timezone.go:217:            _, offset = clock.wall.In(loc).Zone()
    go/cmd/istudy/timezone.go:221:        _, offset = clock.wall.In(zone.location).Zone()
    go/cmd/istudy/timezone.go:223:        // Enumerate offsets in the surrounding intervals rather than letting
    go/cmd/istudy/timezone.go:225:        offsets := make(map[int]bool)
    go/cmd/istudy/timezone.go:230:            offsets[candidate] = true
    go/cmd/istudy/timezone.go:238:        for candidate := range offsets {
    go/cmd/istudy/timezone.go:242:                offset = candidate
    go/cmd/istudy/timezone.go:256:        suffix, err = offsetSuffix(offset, offset == 0 && strings.HasPrefix(suffix, "-"))
    go/cmd/istudy/timezone.go:262:    return clock.wall.Add(-time.Duration(offset) * time.Second), text, nil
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
    283:  heatmap: undefined, bands: [], lineAreas: [], horizontals: [], lines: [], arrows: []
    287:  hasLine: false, hasArea: true, hasTimeAxis: true,
    307:const verticalAxisWidth = 50;
    309:const timeAxisHeight = 22;
    310:const whitespaceBetweenAxisAndLegend = 8;
    567:  const contentLeft = cfg.axisLeft ? verticalAxisWidth : 0;
    568:  const contentWidth = chartWidth - contentLeft - (cfg.axisRight ? verticalAxisWidth : 0);
    575:  left += whitespaceBetweenAxisAndLegend;
    582:    l += r.width + whitespaceBetweenAxisAndLegend;
    603:    l += w + whitespaceBetweenAxisAndLegend;
    621:    l += w + whitespaceBetweenAxisAndLegend;
    639:    l += w + whitespaceBetweenAxisAndLegend;
    658:    l += w + whitespaceBetweenAxisAndLegend;
    1545:    timeAxis: { top: 0, height: timeAxisHeight },
    1568:  l.timeAxis.top = top;
    1569:  l.timeAxis.height = timeAxisHeight;
    1570:  top += timeAxisHeight;
    1578:    if (nav.hasTimeAxis) {
    1579:      if (!nav.timeTicks || nav.timeTicks > 0) q += timeAxisHeight;
    1594:  const pane = { group: null, timeScale: null, timeAxis: null, timeAnnotation: null };
    1596:  pane.timeAxis = d3.axisBottom(pane.timeScale).tickSizeOuter(0);
    1597:  if (cfg.timeTicksFormat !== undefined) pane.timeAxis.tickFormat(d3.timeFormat(cfg.timeTicksFormat));
    1598:  if (cfg.timeTicks !== undefined) pane.timeAxis.ticks(cfg.timeTicks);
    1599:  else pane.timeAxis.ticks(lh.content.width / defaultWhitespaceBetweenTimeTicks);
    1601:  pane.timeAnnotation = primitives.plot.axisannotation().axis(pane.timeAxis).orient('bottom')
    1602:    .width(annotationWidth).translate([0, lv.timeAxis.top - lv.pricePane.top]);
    1604:  pane.group = svg.append('g').attr('class', 'x axis').attr('height', lv.timeAxis.height)
    1605:    .attr('transform', `translate(${lh.content.left}, ${lv.timeAxis.top})`);
    /home/dev/.codex/tmp/arg0-linux/codex-arg0KtgsAo/apply_patch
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
    ultimate-strength-index.d.ts
    ultimate-strength-index.d.ts.map
    ultimate-strength-index.js
    ultimate-strength-index.js.map
    ultimate-strength-index.spec.d.ts
    ultimate-strength-index.spec.d.ts.map
    ultimate-strength-index.spec.js
    ultimate-strength-index.spec.js.map
    453:test "UltimateStrengthIndex: matches all 12 reference cases across 252 bars" {
    483:test "UltimateStrengthIndex: mnemonic, metadata, and descriptor" {
    534:test "UltimateStrengthIndex: entity adapters and vtable match scalar stream" {
    593:test "UltimateStrengthIndex: threshold, invariants, NaN, Inf, overflow, reset, and validation" {
    ls: cannot access '../znote/inputs/welles-wilder': No such file or directory
    /home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/katex/dist/katex.min.js
    /home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/katex/dist/katex.js
    /home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/mermaid/node_modules/katex/dist/katex.min.js
    /home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/mermaid/node_modules/katex/dist/katex.js
    /home/dev/repos/chi/Mbng/node_modules/katex/dist/katex.min.js
    /home/dev/repos/chi/Mbng/node_modules/katex/dist/katex.js
    /home/dev/.vscode-server/bin/5333c1dd678257d8b3d71cbd683e0923ad2d3d0d/node_modules/katex/dist/katex.min.js
    /home/dev/.vscode-server/bin/5333c1dd678257d8b3d71cbd683e0923ad2d3d0d/node_modules/katex/dist/katex.js
    /home/dev/.vscode-server/bin/5333c1dd678257d8b3d71cbd683e0923ad2d3d0d/extensions/markdown-math/notebook-out/katex.js
    /home/dev/.vscode-server/bin/5333c1dd678257d8b3d71cbd683e0923ad2d3d0d/extensions/mermaid-markdown-features/webview-out/katex-DXDNVO6V.js
    ✓ • 7.25s

## Activity

    $ ls -l {zig/zig-out/bin,rs/target/{debug,release}}/istudy; head -52 py/indicators/john_ehlers/ultimate_strength_index/test_ultimate_strength_index.py; head -50 go/indicators/johnehlers/ultimatestrengthindex/ultimatestrengthindex_test.go; cat ts/jasmine.json; head -20 ts/indicators/john-ehlers/ultimate-strength-index/ultimate-strength-index.spec.ts; ls -lh notes/indicators/shared/data/ant.csv; rg 'domain\(|\.horizontals' notes/indicators/shared/indicator-study.html | head -42; rg -n 'length|Price' go/indicators/johnehlers/rsihann/rsihann.go | head -20; ls /tmp | rg 'katex|mathjax|wilder|usi-' | head; head -55 ../znote/inputs/john-ehlers/tasc/2024-11*/tips/TradingView_USI.pine
    -rwxr-xr-x 2 dev dev 26520240 Dec 29 21:13 rs/target/debug/istudy
    -rwxr-xr-x 2 dev dev  3564480 Dec 25 19:27 rs/target/release/istudy
    -rwxr-xr-x 1 dev dev 66015480 Dec 29 22:01 zig/zig-out/bin/istudy
    """Tests for Ehlers' Ultimate Strength Index indicator."""
    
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
    from py.indicators.john_ehlers.ultimate_strength_index import test_testdata as data
    from py.indicators.john_ehlers.ultimate_strength_index.output import (
        UltimateStrengthIndexOutput,
    )
    from py.indicators.john_ehlers.ultimate_strength_index.params import (
        UltimateStrengthIndexParams,
        default_params,
        format_number,
        ultimate_strength_index_mnemonic,
    )
    from py.indicators.john_ehlers.ultimate_strength_index.ultimate_strength_index import (
        UltimateStrengthIndex,
    )
    
    FIXTURE_TOLERANCE = 5e-13
    EXACT_TOLERANCE = 1e-13
    
    REFERENCE_CASES: tuple[tuple[str, float, list[float]], ...] = (
        ("L1", 1.0, data.EXPECTED_L1),
        ("L2", 2.0, data.EXPECTED_L2),
        ("L3", 3.0, data.EXPECTED_L3),
        ("L4", 4.0, data.EXPECTED_L4),
        ("L8", 8.0, data.EXPECTED_L8),
        ("L14", 14.0, data.EXPECTED_L14),
        ("L20", 20.0, data.EXPECTED_L20),
        ("L28", 28.0, data.EXPECTED_L28),
        ("L28_5", 28.5, data.EXPECTED_L28_5),
        ("L56", 56.0, data.EXPECTED_L56),
    //nolint:testpackage
    package ultimatestrengthindex
    
    import (
        "fmt"
        "math"
        "testing"
        "time"
    
        "zpano/entities"
        "zpano/indicators/core"
        "zpano/indicators/core/outputs/shape"
    )
    
    const (
        fixtureTolerance = 5e-13
        exactTolerance   = 1e-13
    )
    
    type referenceCase struct {
        name     string
        params   Params
        expected []float64
    }
    
    func allReferenceCases() []referenceCase {
        return []referenceCase{
            {"L1", Params{Length: 1.0}, expectedL1},
            {"L2", Params{Length: 2.0}, expectedL2},
            {"L3", Params{Length: 3.0}, expectedL3},
            {"L4", Params{Length: 4.0}, expectedL4},
            {"L8", Params{Length: 8.0}, expectedL8},
            {"L14", Params{Length: 14.0}, expectedL14},
            {"L20", Params{Length: 20.0}, expectedL20},
            {"L28", Params{Length: 28.0}, expectedL28},
            {"L28_5", Params{Length: 28.5}, expectedL28_5},
            {"L56", Params{Length: 56.0}, expectedL56},
            {"L112", Params{Length: 112.0}, expectedL112},
            {"L252", Params{Length: 252.0}, expectedL252},
        }
    }
    
    func assertCloseOrNaN(t *testing.T, actual, expected, tolerance float64, label string) {
        t.Helper()
        if math.IsNaN(expected) {
            if !math.IsNaN(actual) {
                t.Fatalf("%s: expected NaN, got %.17g", label, actual)
            }
            return
        }
    {
      "spec_dir": "dist",
      "spec_files": ["**/*.spec.js"],
      "helpers": [],
      "stopSpecOnExpectationFailure": false,
      "random": false
    }
    import {} from 'jasmine';
    
    import { Bar } from '../../../entities/bar';
    import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
    import { Quote } from '../../../entities/quote';
    import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
    import { Scalar } from '../../../entities/scalar';
    import { Trade } from '../../../entities/trade';
    import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
    import { Adaptivity } from '../../core/adaptivity';
    import { descriptorOf } from '../../core/descriptors';
    import { IndicatorIdentifier } from '../../core/indicator-identifier';
    import { InputRequirement } from '../../core/input-requirement';
    import { Shape } from '../../core/outputs/shape/shape';
    import { Pane } from '../../core/pane';
    import { Role } from '../../core/role';
    import { VolumeUsage } from '../../core/volume-usage';
    import { createIndicator } from '../../factory/factory';
    import * as testdata from './testdata';
    import {
    -rw-r--r-- 1 dev dev 532K Dec 12 13:29 notes/indicators/shared/data/ant.csv
      const fullDates = timeScale._fullDomain || timeScale.domain() || [];
      for (let i = 0; i < (cf.horizontals || []).length; ++i) {
        const h = cf.horizontals[i];
        pane.yQuoteSize = d3.scaleLinear().domain([0, (maxSize || 1) * 1.1]).range([0, zeroY - topY]);
        const timeDomain = timePane.timeScale.zoomable().domain();
        this.yPrice.domain([minPrice, maxPrice]).nice();
      for (let i = 0; i < (cf.horizontals || []).length; ++i) {
        const h = cf.horizontals[i];
        const timeDomain = timePane.timeScale.zoomable().domain();
          this.yValue.domain([minValue, maxValue]).nice();
          this.yValue.domain([minValue, maxValue]).nice();
          domain = primitives.scale.plot.ohlc(data, accessor).domain();
          domain = primitives.scale.plot.quotebar(data, accessor).domain();
          domain = primitives.scale.plot.tradeline(data, accessor).domain();
          domain = primitives.scale.plot.valueline(data, accessor).domain();
        zoomable.domain(zoomableNav.domain());
          zoomable.domain(currentSelectionDomain);
            zoomable.domain(zoomableNav.domain());
            zoomable.domain(event.selection.map(zoomable.invert));
      timePane.timeScale.domain(fullOhlcvDomain);
      if (navPane.timeScale) navPane.timeScale.domain(timePane.timeScale.domain());
      pricePane.yPrice.domain(getLinearYDomain(kind, cfg.ohlcv.data, pricePane.priceAccessor));
      if (navPane.priceScale) navPane.priceScale.domain(pricePane.yPrice.domain());
        pricePane.yVolume.domain(primitives.scale.plot.volume(cfg.ohlcv.data).domain());
      const fullZoomDomain = timePane.timeScale.zoomable().domain().slice();
        timePane.timeScale.zoomable().domain(currentSelectionDomain);
    30:    length := params.Length
    31:    if length < 1 || length >= math.MaxInt/8 {
    32:        return nil, errors.New("RSIH length must be a positive integer that fits in memory")
    48:    instance := &RsiHann{weights: make([]float64, length), prices: make([]float64, length+1)}
    50:        angleDegrees := 360.0 * float64(i+1) / float64(length+1)
    95:func previousIndex(index, length int) int {
    97:        return length
    110:    length := s.Length()
    111:    index := previousIndex(s.nextIndex, length)
    117:    if s.priceCount >= length {
    133:            index = previousIndex(index, length)
    //  TASC Issue: November 2024
    //     Article: Ultimate Strength Index (USI)
    //  Article By: John F. Ehlers
    //    Language: TradingView's Pine Script™ v5
    // Provided By: PineCoders, for tradingview.com
    
    
    //@version=5
    title ='TASC 2024.11 Ultimate Strength Index'
    stitle = 'USI'
    indicator(title, stitle, false)
    
    
    int length1 = input.int(28, 'USI Length:', minval = 1)
    float   src = input.source(close, "Source")
    
    
    // --- Functions ---
    // @function      The UltimateSmoother is a filter created
    //                by subtracting the response of a high-pass
    //                filter from that of an all-pass filter.
    // @param src     Source series.
    // @param period  Critical period.
    // @returns       Smoothed series.
    UltimateSmoother (float src, int period) =>
        float a1 = math.exp(-1.414 * math.pi / period)
        float c2 = 2.0 * a1 * math.cos(1.414 * math.pi / period)
        float c3 = -a1 * a1
        float c1 = (1.0 + c2 - c3) / 4.0
        float us = src
        if bar_index >= 4
            us := (1.0 - c1) * src +
                  (2.0 * c1 - c2) * src[1] -
                  (c1 + c3) * src[2] +
                  c2 * nz(us[1]) + c3 * nz(us[2])
        us
    
    
    // @function Ultimate Strength Index is a new version of
    // the RSI calculation that has a small ammount of lag.
    // @param   src Source Series.
    // @param   l1  Length of Ultimate smoother function.
    // @param   l2  Length of the short period smoothing.
    // @returns USI value.
    UltimateStrengthIndex (float src, int l1=14, int l2=4) =>
        float eps = syminfo.mintick
        float diff = src - src[1]
        float SU = diff > 0.0 ?  diff : 0.0
        float SD = diff < 0.0 ? -diff : 0.0
        USU = UltimateSmoother(ta.sma(SU, l2), l1)
        USD = UltimateSmoother(ta.sma(SD, l2), l1)
        USI = 0.0
        USI := nz(USI[1])
        if USU + USD != 0 and USU > eps and USD > eps
            USI := (USU - USD) / (USU + USD)
    ✓ • 0ms

## Assistant

I’ll run the five port tests while building the studies.

## Activity

    $ cd rs && cargo test --lib ultimate_strength_index >/tmp/usi-cargo.log 2>&1; tail -16 /tmp/usi-cargo.log
    ...
    301 |     pub(crate) fn mu_bearish(&self, o: f64, c: f64, shift: usize) -> f64 {
        |                   ^^^^^^^^^^
    
    warning: `zpano` (lib test) generated 107 warnings (run `cargo fix --lib -p zpano --tests` to apply 10 suggestions)
        Finished `test` profile [unoptimized + debuginfo] target(s) in 0.01s
         Running unittests src/lib.rs (target/debug/build/zpano/c8f1cd57caebed68/out/zpano-c8f1cd57caebed68)
    
    running 4 tests
    test indicators::john_ehlers::ultimate_strength_index::ultimate_strength_index::tests::test_entity_routing ... ok
    test indicators::john_ehlers::ultimate_strength_index::ultimate_strength_index::tests::test_mnemonic_metadata_and_descriptor ... ok
    test indicators::john_ehlers::ultimate_strength_index::ultimate_strength_index::tests::test_reference_fixtures ... ok
    test indicators::john_ehlers::ultimate_strength_index::ultimate_strength_index::tests::test_threshold_invariants_nan_inf_overflow_reset_and_validation ... ok
    
    test result: ok. 4 passed; 0 failed; 0 ignored; 0 measured; 2424 filtered out; finished in 0.00s
    
    ✓ • 0ms

## Activity

    $ cd zig && zig build test -Dtest-filter=UltimateStrengthIndex --summary all >/tmp/usi-zig.log 2>&1; head -8 /tmp/usi-zig.log
    error: checking cache failed: manifest_create ReadOnlyFileSystem
    ✓ • 0ms

## Activity

    $ cd go && go test ./indicators/johnehlers/ultimatestrengthindex && go build -o /tmp/usi-istudy ./cmd/istudy
    ok      zpano/indicators/johnehlers/ultimatestrengthindex    0.004s
    ✓ • 911ms

## Activity

    $ cd zig && zig build test -Dtest-filter=UltimateStrengthIndex --summary all >/tmp/usi-zig.log 2>&1; head -8 /tmp/usi-zig.log
    Build Summary: 73/73 steps succeeded; 9/9 tests passed
    test success
    +- run test success 9ms MaxRSS:8M
    |  +- compile test debug native success 2s MaxRSS:152M
    +- run test success 19ms MaxRSS:8M
    |  +- compile test debug native success 2s MaxRSS:151M
    +- run test success 7ms MaxRSS:8M
    |  +- compile test debug native success 1s MaxRSS:151M
    ✓ • 6.55s

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2024/11/TradersTips.html

## Activity

    Searched the web for site:traders.com November Ultimate strength index USI Ehlers 42 2024

## Activity

    Searched the web for site:store.traders.com The Ultimate smoother Ehlers April 8 2024

## Activity

    Searched the web for site:traders.com "The Ultimate Smoother" 42:04 8–15 778EHLE

## Activity

    $ rg -n 'minValue =|maxValue =|\.minValue|\.maxValue|cf.horizontals' notes/indicators/shared/indicator-study.html | tail -38; rg -n 'MinValue|MaxValue|[yY]Min|[yY]Max|\.Domain|[hH]orizontal' go/cmd/istudy/*.go | head -22; rg -n 'RSIH|USI|Volume|\d{2}-' ../znote/inputs/john-ehlers/tasc/2022-01-*/content.md | head -11; head -40 ../znote/inputs/john-ehlers/tasc/2024-11*/tips/ninja-trader/UltimateStrengthIndex.cs; which convert; python3 -c 'import PIL; print(PIL.__version__)'; git status --short
    1665:  for (let i = 0; i < (cf.horizontals || []).length; ++i) {
    1666:    const h = cf.horizontals[i];
    1961:  for (let i = 0; i < (cf.horizontals || []).length; ++i) {
    1962:    const h = cf.horizontals[i];
    2045:    let minValue = Number.MAX_VALUE;
    2046:    let maxValue = -Number.MAX_VALUE;
    2055:        minValue = Math.min(pF, pL);
    2056:        maxValue = Math.max(pF, pL);
    2074:          if (minValue > d.lower) minValue = d.lower;
    2075:          if (maxValue < d.upper) maxValue = d.upper;
    2084:          if (minValue > d.value) minValue = d.value;
    2085:          if (maxValue < d.value) maxValue = d.value;
    2086:          if (minValue > value) minValue = value;
    2087:          if (maxValue < value) maxValue = value;
    2092:      if (minValue > item.value) minValue = item.value;
    2093:      if (maxValue < item.value) maxValue = item.value;
    2099:          if (minValue > d.value) minValue = d.value;
    2100:          if (maxValue < d.value) maxValue = d.value;
    2105:    if (minValue === maxValue) {
    2106:      const pad = minValue === 0 ? 1 : Math.abs(minValue) * 0.01;
    go/cmd/istudy/study_test.go:59:          "horizontals": [
    go/cmd/istudy/study_test.go:127:    if len(rsiPane.Horizontals) != 2 {
    go/cmd/istudy/study_test.go:128:        t.Fatalf("expected 2 horizontals on RSI pane, got %d", len(rsiPane.Horizontals))
    go/cmd/istudy/study.go:98:    Horizontals []horizontalSpec          `json:"horizontals"`
    go/cmd/istudy/study.go:116:    Horizontals    []horizontalSpec `json:"horizontals"`
    go/cmd/istudy/study.go:119:type horizontalSpec struct {
    go/cmd/istudy/study.go:269:    Horizontals                 []horizontalSpec    `json:"horizontals,omitempty"`
    go/cmd/istudy/study.go:1298:        if len(spec.override.Horizontals) > 0 {
    go/cmd/istudy/study.go:1299:            pane.Horizontals = append(pane.Horizontals, spec.override.Horizontals...)
    go/cmd/istudy/study.go:1331:        if len(indCfg.Horizontals) == 0 {
    go/cmd/istudy/study.go:1335:            indicatorPanes[paneIdx].Horizontals = append(indicatorPanes[paneIdx].Horizontals, indCfg.Horizontals...)
    go/cmd/istudy/study.go:1337:            pricePane.Horizontals = append(pricePane.Horizontals, indCfg.Horizontals...)
    go/cmd/istudy/layout.go:87:    case "annotations", "lines", "bands", "lineAreas", "horizontals":
    4:*Technical Analysis of Stocks & Commodities*, Volume 40, January 2022, pp. 26–28
    35:## Introducing an improved RSI: The RSIH
    37:I call my improved RSI the "RSIH," where the "H" stands for "Hann window." The RSIH is simply the classic RSI dilated and translated to swing from −1 to +1 with Hann windows used to compute CU and CD.
    39:### The RSIH (EasyLanguage Code)
    43:  RSIH - RSI with Hann Windowing
    44:  (C) 2005-2021 John F. Ehlers
    72:The EasyLanguage code for this improved RSI is given in the sidebar above. In Figure 1, the classic RSI and the improved RSIH are shown for comparison. The classic RSI is shown in the first subgraph and the RSIH is shown in the second subgraph in yellow. The length parameter input in both cases is 14.
    74:Bear in mind that 14 may not be the best analysis length. The RSI reaches its peak when there are no "closes down." This is from the cycle valley to the cycle peak of a theoretical sine wave. Thus, the correct RSI analysis length is half the dominant cycle period in the data. The Hann windowing requires that the window length be longer to get the equivalent amount of smoothing of a simple average. So, the best length to use for an RSIH indicator is on the order of the dominant cycle period in the data.
    76:![Figure 1: The RSI vs. The RSIH. The classic RSI indicator (upper pane) is enhanced with Hann windowing to become the RSIH (lower pane). The RSIH has a zero mean and is smoother than the classic RSI.](assets/figure-01.png)
    77:**Figure 1: The RSI vs. The RSIH.** The classic RSI indicator (upper pane) is enhanced with Hann windowing to become the RSIH (lower pane). The RSIH has a zero mean and is smoother than the classic RSI.
    81:My recent research into the nature of market data and the characteristics of cycles that occur in data has led me to make some significant improvements in the indicators and oscillators I use for trading. The research has evolved my outlook on market data and on trend/cycle analytics. It has also led me to update many classic indicators for trading—such as the RSI, as presented in this article. I hope you will find the RSIH, enhanced with Hann windowing, a useful improvement.
    #region Using declarations
    using System;
    using System.Collections.Generic;
    using System.ComponentModel;
    using System.ComponentModel.DataAnnotations;
    using System.Linq;
    using System.Text;
    using System.Threading.Tasks;
    using System.Windows;
    using System.Windows.Input;
    using System.Windows.Media;
    using System.Xml.Serialization;
    using NinjaTrader.Cbi;
    using NinjaTrader.Gui;
    using NinjaTrader.Gui.Chart;
    using NinjaTrader.Gui.SuperDom;
    using NinjaTrader.Gui.Tools;
    using NinjaTrader.Data;
    using NinjaTrader.NinjaScript;
    using NinjaTrader.Core.FloatingPoint;
    using NinjaTrader.NinjaScript.DrawingTools;
    #endregion
    
    //This namespace holds Indicators in this folder and is required. Do not change it.
    namespace NinjaTrader.NinjaScript.Indicators
    {
        public class UltimateStrengthIndex : Indicator
        {
            private Series<double>        sU, sD;
            private UltimateSmoother    uSU, uSD;
    
            protected override void OnStateChange()
            {
                if (State == State.SetDefaults)
                {
                    Description        = @"UltimateSmoother Indicator as published in the November 2024 Stocks and Commodities article titled """"Ultimate Strength Index (USI)"""" by John F. Ehlers.""";
                    Name            = "UltimateStrengthIndex";
                    Calculate        = Calculate.OnBarClose;
                    IsOverlay        = false;
    
    /usr/bin/convert
    12.2.0
    ✓ • 54ms

## Assistant

The viewer has no delay setting, so I’ll derive the two-sample overlay from the calculated USI series.

## Activity

    $ python3 -m unittest py.indicators.john_ehlers.ultimate_strength_index.test_ultimate_strength_index; cd ts && npm run build && node --loader ./loader.js node_modules/.bin/jasmine --config=jasmine.json dist/indicators/john-ehlers/ultimate-strength-index/ultimate-strength-index.spec.js
    .....
    ----------------------------------------------------------------------
    Ran 5 tests in 0.056s
    
    OK
    npm notice run @zpano/ts@1.0.0 build
    npm notice run tsc
    (node:63) ExperimentalWarning: `--experimental-loader` may be removed in the future; instead use `register()`:
    --import 'data:text/javascript,import { register } from "node:module"; import { pathToFileURL } from "node:url"; register("./loader.js", pathToFileURL("./"));'
    (Use `node --trace-warnings ...` to show where the warning was created)
    Started
    ....
    
    
    4 specs, 0 failures
    Finished in 0.26 seconds
    ✓ • 1m 24s

## Activity

    $ cd notes/indicators/john-ehlers && apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: ultimate-strength-index/assets/lengths.json
        +{
        +    "indicators": [
        +        {"identifier":"ultimateStrengthIndex","params":{"length":14},"outputs":{"0":{"key":"usi14","group":"balance","mnemonic":"USI 14","color":"#ffbb63","width":1.8,"dash":"5,2"}}},
        +        {"identifier":"ultimateStrengthIndex","params":{"length":28},"outputs":{"0":{"key":"usi28","group":"balance","mnemonic":"USI 28","color":"#81e6c0","width":2.1,"horizontals":[{"value":-1,"color":"#546273"},{"value":0,"color":"#9ba8b7"},{"value":1,"color":"#546273"}]}}},
        +        {"identifier":"ultimateStrengthIndex","params":{"length":112},"outputs":{"0":{"key":"usi112","group":"balance","mnemonic":"USI 112","color":"#bbaaff","width":1.9,"dash":"11,4"}}}
        +    ]
        +}
        *** Add File: ultimate-strength-index/assets/s01.json
        +{
        +    "include":"../../../shared/data/ant-settings.json",
        +    "description":"ANT · one-minute closes · directional balance by critical period",
        +    "layout":{"linearView":"line","interpolation":"linear","timeTicksFormat":"%H:%M","pricePaneHeight":225,"indicatorPaneHeight":265,"volumeInPricePane":false},
        +    "indicators":[
        +        {"identifier":"ultimateStrengthIndex","params":{"length":14},"outputs":{"0":{"key":"usi14","group":"balance","mnemonic":"USI 14","color":"#ffbb63","width":1.8,"dash":"5,2"}}},
        +        {"identifier":"ultimateStrengthIndex","params":{"length":28},"outputs":{"0":{"key":"usi28","group":"balance","mnemonic":"USI 28","color":"#81e6c0","width":2.1,"horizontals":[{"value":-1,"color":"#546273"},{"value":0,"color":"#9ba8b7"},{"value":1,"color":"#546273"}]}}},
        +        {"identifier":"ultimateStrengthIndex","params":{"length":112},"outputs":{"0":{"key":"usi112","group":"balance","mnemonic":"USI 112","color":"#bbaaff","width":1.9,"dash":"11,4"}}}
        +    ]
        +}
        *** Add File: ultimate-strength-index/assets/s02.json
        +{
        +    "include":"s01.json",
        +    "description":"ANT · one-minute closes · USI versus Hann-weighted RSI",
        +    "indicators":[
        +        {"identifier":"ultimateStrengthIndex","params":{"length":28},"outputs":{"0":{"key":"usi28","group":"balance","mnemonic":"USI 28","color":"#81e6c0","width":2.1,"horizontals":[{"value":-1,"color":"#546273"},{"value":0,"color":"#9ba8b7"},{"value":1,"color":"#546273"}]}}},
        +        {"identifier":"rsiHann","params":{"length":14},"outputs":{"0":{"key":"hann","group":"balance","mnemonic":"RSIH 14","color":"#ff95a8","width":1.9,"dash":"6,3"}}}
        +    ]
        +}
        *** Add File: ultimate-strength-index/assets/s03.json
        +{
        +    "include":"s01.json",
        +    "description":"ANT · one-minute closes · USI and its value two observations earlier",
        +    "indicators":[
        +        {"identifier":"ultimateStrengthIndex","params":{"length":28},"outputs":{"0":{"key":"usi28","group":"balance","mnemonic":"USI 28","color":"#81e6c0","width":2.1,"horizontals":[{"value":-1,"color":"#546273"},{"value":0,"color":"#9ba8b7"},{"value":1,"color":"#546273"}]}}},
        +        {"identifier":"ultimateStrengthIndex","params":{"length":28},"outputs":{"0":{"key":"lagged","group":"balance","mnemonic":"USI 28, t−2","color":"#83c9ff","width":1.9,"dash":"5,3"}}}
        +    ]
        +}
        *** Add File: ultimate-strength-index/assets/s04.json
        +{
        +    "include":"lengths.json",
        +    "description":"Isolated step · index 128 at 02:08 · all three readings coincide",
        +    "data":{"file":"step-up.csv","type":"scalar","key":"input","mnemonic":"Step 100 to 110","delimiter":";","hasHeader":false},
        +    "layout":{"nav":false,"interpolation":"linear","timeTicksFormat":"%H:%M","pricePaneHeight":155,"indicatorPaneHeight":200,"margin":{"right":45}}
        +}
        *** Add File: ultimate-strength-index/assets/s05.json
        +{
        +    "include":"s04.json",
        +    "description":"Step after two-sided movement · index 512 at 08:32 · last 544 samples",
        +    "data":{"file":"active-step.csv","mnemonic":"Alternation, then 110","last":544,"warmup":true}
        +}
        *** Add File: ultimate-strength-index/assets/s06.json
        +{
        +    "include":"s04.json",
        +    "description":"Slope reversal at 12:48 · last 544 samples",
        +    "data":{"file":"reversal.csv","mnemonic":"±0.25 per sample","last":544,"warmup":true}
        +}
        *** Add File: ultimate-strength-index/assets/s07.json
        +{
        +    "include":"s04.json",
        +    "description":"Eight-sample oscillation · final eight cycles",
        +    "data":{"file":"tone-8-a2.csv","mnemonic":"Period 8, A = 2","last":64,"warmup":true}
        +}
        *** Add File: ultimate-strength-index/assets/s08.json
        +{
        +    "include":"s07.json",
        +    "description":"32-sample oscillation · final four cycles",
        +    "data":{"file":"tone-32-a2.csv","mnemonic":"Period 32, A = 2","last":128}
        +}
        *** Add File: ultimate-strength-index/assets/s09.json
        +{
        +    "include":"s07.json",
        +    "description":"128-sample oscillation · final two cycles",
        +    "data":{"file":"tone-128-a2.csv","mnemonic":"Period 128, A = 2","last":256}
        +}
        *** Add File: ultimate-strength-index/assets/s10.json
        +{
        +    "include":"s08.json",
        +    "description":"Double amplitude · final four cycles",
        +    "data":{"file":"tone-32-a4.csv","mnemonic":"Period 32, A = 4"}
        +}
        *** Add File: ultimate-strength-index/assets/s11.json
        +{
        +    "include":"s08.json",
        +    "description":"Small amplitude · final four cycles · all three readings coincide",
        +    "data":{"file":"tone-32-a0.05.csv","mnemonic":"Period 32, A = 0.05"}
        +}
        *** Add File: ultimate-strength-index/assets/inputs.py
        +from datetime import datetime, timedelta
        +from math import sin, tau
        +from pathlib import Path
        +
        +
        +def recipes():
        +    yield 'step-up', [100] * 128 + [110] * 256
        +    alternating = [99, 100] * 256
        +    yield 'active-step', alternating + [110] * 512
        +    ascent = [100 + step / 4 for step in range(1, 257)]
        +    descent = [164 - step / 4 for step in range(1, 257)]
        +    yield 'reversal', alternating + ascent + descent
        +    for period, amplitude in [(8, 2), (32, 2), (128, 2), (32, 4), (32, 0.05)]:
        +        cycle = [100 + amplitude * sin(tau * index / period) for index in range(period)]
        +        yield f'tone-{period}-a{amplitude}', cycle * (2048 // period)
        +
        +
        +if __name__ == '__main__':
        +    start = datetime(2000, 1, 1)
        +    for stem, samples in recipes():
        +        with Path(__file__).with_name(stem + '.csv').open('w') as output:
        +            for index, value in enumerate(samples):
        +                stamp = start + timedelta(minutes=index)
        +                output.write(f'{stamp:%Y-%m-%d %H:%M};{value}\n')
        *** Add File: ultimate-strength-index/assets/run.sh
        +#!/usr/bin/env bash
        +set -euo pipefail
        +cd "$(dirname "$0")"
        +assets=$PWD
        +shared=$(cd "${INDICATOR_SHARED:-../../../shared}" && pwd)
        +python3 inputs.py
        +charts=()
        +for settings in s[0-9][0-9].json; do
        +    name=${settings%.json}
        +    if [[ $name == s03 ]]; then
        +        tmp=$(mktemp -d)
        +        trap 'rm -f "$tmp/chart-data.json" "$tmp/chart-layout.json"; rmdir "$tmp"' EXIT
        +        "${ISTUDY:-$shared/../../../go/istudy}" "$assets/$settings" "$tmp/chart"
        +        python3 - "$tmp/chart-data.json" <<'PY'
        +import json
        +import sys
        +from pathlib import Path
        +
        +path = Path(sys.argv[1])
        +chart = json.loads(path.read_text())
        +series = chart['series']
        +current = series['usi28']['data']
        +for index, point in enumerate(series['lagged']['data']):
        +    point['value'] = current[index - 2]['value'] if index >= 2 else None
        +path.write_text(json.dumps(chart))
        +PY
        +        node "$shared/make-study.cjs" "$tmp/chart-data.json" "$tmp/chart-layout.json" "$name.html"
        +    else
        +        "$shared/make-study.sh" "$assets" "$name"
        +    fi
        +    charts+=("$name.html")
        +done
        +if [[ ${1:-} == --svg ]]; then
        +    node "$shared/skills/indicator-description/scripts/export-svg.cjs" "${charts[@]}"
        +fi
        *** End Patch
        PATCH
        cd ultimate-strength-index && ISTUDY=/tmp/usi-istudy NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules bash assets/run.sh --svg
    Success. Updated the following files:
    A ultimate-strength-index/assets/lengths.json
    A ultimate-strength-index/assets/s01.json
    A ultimate-strength-index/assets/s02.json
    A ultimate-strength-index/assets/s03.json
    A ultimate-strength-index/assets/s04.json
    A ultimate-strength-index/assets/s05.json
    A ultimate-strength-index/assets/s06.json
    A ultimate-strength-index/assets/s07.json
    A ultimate-strength-index/assets/s08.json
    A ultimate-strength-index/assets/s09.json
    A ultimate-strength-index/assets/s10.json
    A ultimate-strength-index/assets/s11.json
    A ultimate-strength-index/assets/inputs.py
    A ultimate-strength-index/assets/run.sh
    wrote /tmp/tmp.z8A6HMvVDx/chart-data.json and /tmp/tmp.z8A6HMvVDx/chart-layout.json
    wrote /tmp/tmp.8FqJfUlV0Y/chart-data.json and /tmp/tmp.8FqJfUlV0Y/chart-layout.json
    wrote /tmp/tmp.fR10hcoNEa/chart-data.json and /tmp/tmp.fR10hcoNEa/chart-layout.json
    wrote /tmp/tmp.4viHiJVYwh/chart-data.json and /tmp/tmp.4viHiJVYwh/chart-layout.json
    wrote /tmp/tmp.yUpYzdfIKY/chart-data.json and /tmp/tmp.yUpYzdfIKY/chart-layout.json
    wrote /tmp/tmp.wvCVY9KYLv/chart-data.json and /tmp/tmp.wvCVY9KYLv/chart-layout.json
    wrote /tmp/tmp.clCnm85wlm/chart-data.json and /tmp/tmp.clCnm85wlm/chart-layout.json
    wrote /tmp/tmp.zNRWMUA9tf/chart-data.json and /tmp/tmp.zNRWMUA9tf/chart-layout.json
    wrote /tmp/tmp.v30EX85054/chart-data.json and /tmp/tmp.v30EX85054/chart-layout.json
    wrote /tmp/tmp.gEOEW7DVby/chart-data.json and /tmp/tmp.gEOEW7DVby/chart-layout.json
    wrote /tmp/tmp.g1O0nzHMAo/chart-data.json and /tmp/tmp.g1O0nzHMAo/chart-layout.json
    browserType.launch: Target page, context or browser has been closed
    Browser logs:
    
    <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-TRbah1 --remote-debugging-pipe --no-startup-window
    <launched> pid=328
    [pid=328][err] [1231/161240.102674:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
    Call log:
      - <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-TRbah1 --remote-debugging-pipe --no-startup-window
      - <launched> pid=328
      - [pid=328][err] [1231/161240.102674:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
      - [pid=328] <gracefully close start>
      - [pid=328] <kill>
      - [pid=328] <will force kill>
      - [pid=328] <process did exit: exitCode=null, signal=SIGTRAP>
      - [pid=328] starting temporary directories cleanup
      - [pid=328] finished temporary directories cleanup
      - [pid=328] <gracefully close end>
    
    Check Playwright and Chromium, or use Save SVG in the viewer.
    ✗ (1) • 1.44s

## Activity

    $ NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules bash assets/run.sh --svg
    wrote /tmp/tmp.f9rkqpUdob/chart-data.json and /tmp/tmp.f9rkqpUdob/chart-layout.json
    wrote /tmp/tmp.robcJa50eD/chart-data.json and /tmp/tmp.robcJa50eD/chart-layout.json
    wrote /tmp/tmp.HH8VpXascG/chart-data.json and /tmp/tmp.HH8VpXascG/chart-layout.json
    wrote /tmp/tmp.eW0iPizmaG/chart-data.json and /tmp/tmp.eW0iPizmaG/chart-layout.json
    wrote /tmp/tmp.1eKWgzMlUQ/chart-data.json and /tmp/tmp.1eKWgzMlUQ/chart-layout.json
    wrote /tmp/tmp.Z3SIgkmL7X/chart-data.json and /tmp/tmp.Z3SIgkmL7X/chart-layout.json
    wrote /tmp/tmp.pSub19yy4R/chart-data.json and /tmp/tmp.pSub19yy4R/chart-layout.json
    wrote /tmp/tmp.ID8mA5IzFY/chart-data.json and /tmp/tmp.ID8mA5IzFY/chart-layout.json
    wrote /tmp/tmp.zHLKQlOcBe/chart-data.json and /tmp/tmp.zHLKQlOcBe/chart-layout.json
    wrote /tmp/tmp.DOKxoYeUfV/chart-data.json and /tmp/tmp.DOKxoYeUfV/chart-layout.json
    wrote /tmp/tmp.SjgQQMPks9/chart-data.json and /tmp/tmp.SjgQQMPks9/chart-layout.json
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s02.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s03.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s04.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s05.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s06.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s07.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s08.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s09.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s10.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s11.svg
    ✓ • 4.72s

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-strength-index/assets && python3 - <<'PY'
        import json
        for filename in ['s01','s03','s11']:
         series=json.JSONDecoder().raw_decode(open(filename+'.html').read().rsplit('loadFile(',1)[1])[0]['series']
         for name,values in series.items(): print(name,len(values['data']),values['data'][0],values['data'][-1])
        PY
        rg -n 'CurrentBar|Period|0.01|.01' ../../../../../../znote/inputs/john-ehlers/tasc/2024-11*/tips/ninja-trader/{UltimateStrengthIndex,UltimateSmoother,@SMA}.cs | head -20; ls -l s01.svg; cat ../../../../..//go/indicators/johnehlers/rsihann/rsihann.go | sed -n '46,54p'
    ant 2048 {'time': '2026-12-10T08:50:00', 'price': 120, 'volume': 36093.270192} {'time': '2026-12-11T19:59:00', 'price': 121.3093, 'volume': 2900.893002}
    usi14 2048 {'time': '2026-12-10T08:50:00', 'value': -0.5885976070349759} {'time': '2026-12-11T19:59:00', 'value': -0.5127382590952841}
    usi28 2048 {'time': '2026-12-10T08:50:00', 'value': -0.5416669767038623} {'time': '2026-12-11T19:59:00', 'value': -0.22289464224959624}
    usi112 2048 {'time': '2026-12-10T08:50:00', 'value': -0.20029594202484632} {'time': '2026-12-11T19:59:00', 'value': 0.08257784252291862}
    ant 2048 {'time': '2026-12-10T08:50:00', 'price': 120, 'volume': 36093.270192} {'time': '2026-12-11T19:59:00', 'price': 121.3093, 'volume': 2900.893002}
    usi28 2048 {'time': '2026-12-10T08:50:00', 'value': -0.5416669767038623} {'time': '2026-12-11T19:59:00', 'value': -0.22289464224959624}
    lagged 2048 {'time': '2026-12-10T08:50:00', 'value': None} {'time': '2026-12-11T19:59:00', 'value': -0.005112778673322862}
    input 128 {'time': '2000-01-02T08:00:00', 'value': 100} {'time': '2000-01-02T10:07:00', 'value': 99.99024548389919}
    usi14 128 {'time': '2000-01-02T08:00:00', 'value': 0} {'time': '2000-01-02T10:07:00', 'value': 0}
    usi28 128 {'time': '2000-01-02T08:00:00', 'value': 0} {'time': '2000-01-02T10:07:00', 'value': 0}
    usi112 128 {'time': '2000-01-02T08:00:00', 'value': 0} {'time': '2000-01-02T10:07:00', 'value': 0}
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/UltimateStrengthIndex.cs:58:            if (CurrentBar < 1)
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/UltimateStrengthIndex.cs:64:            if ((uSU[0] + uSD[0] != 0) && (uSU[0] > 0.01) && (uSD[0] > 0.01))
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/UltimateSmoother.cs:42:                Period                = 20;
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/UltimateSmoother.cs:48:                // a1 = expvalue(-1.414*3.14159 / Period);
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/UltimateSmoother.cs:49:                a1    = Math.Exp(-1.414 * Math.PI / Period);
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/UltimateSmoother.cs:50:                // b1 = 2*a1*Cosine(1.414*180 / Period);
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/UltimateSmoother.cs:51:                b1    = 2 * a1 * Math.Cos(1.414 * Math.PI / Period); // Math.PI is used instead of 180 at the direction of the author
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/UltimateSmoother.cs:63:            if (CurrentBar >= 4)
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/UltimateSmoother.cs:72:        public double Period
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/UltimateSmoother.cs:98:                    if (cacheUltimateSmoother[idx] != null && cacheUltimateSmoother[idx].Period == period && cacheUltimateSmoother[idx].EqualsInput(input))
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/UltimateSmoother.cs:100:            return CacheIndicator<UltimateSmoother>(new UltimateSmoother(){ Period = period }, input, ref cacheUltimateSmoother);
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/@SMA.cs:46:                Period                        = 14;
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/@SMA.cs:61:                if (CurrentBar == 0)
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/@SMA.cs:65:                    double last = Value[1] * Math.Min(CurrentBar, Period);
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/@SMA.cs:67:                    if (CurrentBar >= Period)
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/@SMA.cs:68:                        Value[0] = (last + Input[0] - Input[Period]) / Math.Min(CurrentBar, Period);
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/@SMA.cs:70:                        Value[0] = ((last + Input[0]) / (Math.Min(CurrentBar, Period) + 1));
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/@SMA.cs:78:                sum = priorSum + Input[0] - (CurrentBar >= Period ? Input[Period] : 0);
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/@SMA.cs:79:                Value[0] = sum / (CurrentBar < Period ? CurrentBar + 1 : Period);
    ../../../../../../znote/inputs/john-ehlers/tasc/2024-11-ultimate-strength-index-(usi)/tips/ninja-trader/@SMA.cs:85:        [Display(ResourceType = typeof(Custom.Resource), Name = "Period", GroupName = "NinjaScriptParameters", Order = 0)]
    -rw-r--r-- 1 dev dev 371612 Dec 31 16:12 s01.svg
        }
    
        instance := &RsiHann{weights: make([]float64, length), prices: make([]float64, length+1)}
        for i := range instance.weights {
            angleDegrees := 360.0 * float64(i+1) / float64(length+1)
            instance.weights[i] = 1.0 - math.Cos(angleDegrees*(math.Pi/180.0))
        }
        mnemonic := resolved.Mnemonic()
        instance.LineIndicator = core.NewLineIndicator(mnemonic, "RSI with Hann windowing (RSIH) "+mnemonic,
    ✓ • 33ms

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2024/11/TradersTips.html

## Activity

    Searched the web for "Ultimate Strength Index" site:traders.com 2024 Ehlers

## Activity

    Searched the web for site:store.traders.com "Improved RSI" 40 26 January 2022 Ehlers

## Activity

    Opened https://store.traders.com/ch1j2013.html

## Activity

    Searched the web for site:store.traders.com "The Ultimate Smoother" "42:04" John F Ehlers 2024 8–15

## Assistant

All eleven charts exported. I’ll now verify their data and measure crossings, holds and timing.

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-strength-index/assets && apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: analysis.py
        +import json
        +import math
        +from itertools import groupby
        +from pathlib import Path
        +from statistics import median
        +
        +from inputs import recipes
        +
        +
        +ROOT = Path(__file__).resolve().parent
        +LENGTHS = (14, 28, 112)
        +
        +
        +def coefficients(length):
        +    angle = math.sqrt(2) * math.pi / length
        +    radius = math.exp(-angle)
        +    first = 2 * radius * math.cos(angle)
        +    second = -radius * radius
        +    return (1 + first - second) / 4, first, second
        +
        +
        +def filtered(strengths, length):
        +    scale, first, second = coefficients(length)
        +    averages = [sum(strengths[max(0, index - 3):index + 1][::-1]) / 4
        +                for index in range(len(strengths))]
        +    result = averages[:3]
        +    for index in range(3, len(averages)):
        +        result.append((1 - scale) * averages[index] + (2 * scale - first) * averages[index - 1]
        +                      - (scale + second) * averages[index - 2] + first * result[-1] + second * result[-2])
        +    return result
        +
        +
        +def calculate(prices, length):
        +    changes = [0] + [after - before for before, after in zip(prices, prices[1:])]
        +    upward = filtered([max(change, 0) for change in changes], length)
        +    downward = filtered([max(-change, 0) for change in changes], length)
        +    output, gate = [], []
        +    reading = 0
        +    for gain, loss in zip(upward, downward):
        +        gate.append(min(gain, loss) > 0.01)
        +        if gate[-1]:
        +            reading = (gain - loss) / (gain + loss)
        +        output.append(reading)
        +    return output, gate, upward, downward
        +
        +
        +def hann(prices):
        +    weights = [1 - math.cos(math.tau * lag / 15) for lag in range(1, 15)]
        +    changes = [after - before for before, after in zip(prices, prices[1:])]
        +    output = [0] * 14
        +    for index in range(14, len(prices)):
        +        terms = [weight * change for weight, change in zip(weights, changes[index - 14:index][::-1])]
        +        total = sum(map(abs, terms))
        +        output.append(sum(terms) / total if total else output[-1])
        +    return output
        +
        +
        +def check(number, prices, expected):
        +    html = (ROOT / f's{number:02}.html').read_text()
        +    series = json.JSONDecoder().raw_decode(html.rsplit('loadFile(', 1)[1])[0]['series']
        +    records = series.pop('ant' if number < 4 else 'input')['data']
        +    assert [row.get('value', row.get('price')) for row in records] == prices[-len(records):]
        +    assert series.keys() == expected.keys()
        +    for key, values in expected.items():
        +        points = series[key]['data']
        +        assert [point['time'] for point in points] == [row['time'] for row in records]
        +        actual = [point['value'] for point in points]
        +        target = values[-len(actual):]
        +        if key == 'lagged':
        +            assert actual[:2] == [None, None]
        +            actual, target = actual[2:], target[2:]
        +        error = max(abs(left - right) for left, right in zip(actual, target, strict=True))
        +        assert error < 1e-13, (number, key, error)
        +    print(f's{number:02}: checked {len(records)} displayed records × {len(expected)} series')
        +
        +
        +def crossings(values):
        +    previous = 0
        +    events = []
        +    for index, value in enumerate(values):
        +        if value * previous < 0:
        +            events.append((index, value > 0))
        +        if value:
        +            previous = value
        +    return events
        +
        +
        +def longest(flags):
        +    return max((len(list(run)) for flag, run in groupby(flags) if flag), default=0)
        +
        +
        +def market():
        +    rows = (ROOT / '../../../shared/data/ant.csv').read_text().splitlines()
        +    prices = [float(row.split(';')[1]) for row in rows]
        +    visible = slice(next(index for index, row in enumerate(rows) if row.startswith('2026-12-11 09:15')),
        +                    next(index for index, row in enumerate(rows) if row.startswith('2026-12-11 16:15')) + 1)
        +    paths = {length: calculate(prices, length) for length in LENGTHS}
        +    current = paths[28][0]
        +    delayed = [None, None] + current[:-2]
        +    comparison = hann(prices)
        +    check(1, prices, {f'usi{length}': paths[length][0] for length in LENGTHS})
        +    check(2, prices, {'usi28': current, 'hann': comparison})
        +    check(3, prices, {'usi28': current, 'lagged': delayed})
        +    print('Selection:', len(rows[visible]), 'records')
        +    for length, (output, gate, *_) in paths.items():
        +        values = output[visible]
        +        positive = [value > 0 for value in values]
        +        negative = [value < 0 for value in values]
        +        print(length, 'crossings, positive, negative, longest +/−, holds:', len(crossings(values)),
        +              sum(positive), sum(negative), longest(positive), longest(negative), gate[visible].count(False))
        +    events = crossings(current[visible])
        +    other = crossings(comparison[visible])
        +    candidates = sorted((abs(left - right), left, right) for left, rising in events
        +                        for right, upward in other if rising == upward and abs(left - right) <= 6)
        +    used, paired, offsets = set(), set(), []
        +    for _, left, right in candidates:
        +        if left not in used and right not in paired:
        +            used.add(left)
        +            paired.add(right)
        +            offsets.append(right - left)
        +    print('USI lead vs Hann:', sorted(offsets), 'median', median(offsets),
        +          'unmatched USI/Hann', len(events) - len(used), len(other) - len(paired))
        +    spread = [now - prior for now, prior in zip(current[visible], delayed[visible])]
        +    print('Delayed crossings:', len(crossings(spread)))
        +    for index, _ in crossings(spread)[:10]:
        +        print(rows[visible][index][:16], 'price, USI, delayed:', prices[visible][index],
        +              current[visible][index], delayed[visible][index])
        +
        +
        +def stimuli():
        +    reference = {}
        +    for number, (stem, prices) in enumerate(recipes(), 4):
        +        paths = {length: calculate(prices, length) for length in LENGTHS}
        +        check(number, prices, {f'usi{length}': paths[length][0] for length in LENGTHS})
        +        for length, (output, gate, upward, downward) in paths.items():
        +            if number == 4:
        +                assert prices[127:129] == [100, 110] and not any(output) and not any(gate)
        +            elif number in (5, 6):
        +                tail = output[512:]
        +                updates = [index for index, flag in enumerate(gate[512:]) if flag]
        +                print(length, 'before, first, peak, peak offset, end:', output[511], tail[0], max(tail),
        +                      tail.index(max(tail)), tail[-1], 'update offsets:', updates, 'crossings:', crossings(tail))
        +            else:
        +                period = int(stem.split('-')[1])
        +                values = output[1024:]
        +                accepted = gate[1024:]
        +                discrepancy = max(abs(left - right) for left, right in zip(values, values[period:]))
        +                offsets = sorted({(index - (3 if rising else 1) * period // 4) % period
        +                                  for index, rising in crossings(values)})
        +                print(length, 'range, accepted/cycle, longest hold, offsets, cycle error:',
        +                      max(values) - min(values), sum(accepted) * period / len(values),
        +                      longest(not flag for flag in accepted), offsets, discrepancy)
        +                if number == 8:
        +                    reference[length] = values
        +                if number == 10:
        +                    print('Max change vs A=2:', max(abs(left - right) for left, right in zip(reference[length], values)))
        +
        +
        +if __name__ == '__main__':
        +    market()
        +    stimuli()
        *** End Patch
        PATCH
        python3 -B analysis.py | cut -c1-245
    Success. Updated the following files:
    A analysis.py
    s01: checked 2048 displayed records × 3 series
    s02: checked 2048 displayed records × 2 series
    s03: checked 2048 displayed records × 2 series
    Selection: 421 records
    14 crossings, positive, negative, longest +/−, holds: 55 233 188 29 23 102
    28 crossings, positive, negative, longest +/−, holds: 45 247 174 32 16 60
    112 crossings, positive, negative, longest +/−, holds: 18 263 158 70 66 0
    USI lead vs Hann: [0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 4] median 2 unmatched USI/Hann 14 0
    Delayed crossings: 65
    2026-12-11 09:18 price, USI, delayed: 118.4 0.681776435245589 0.7690994711597002
    2026-12-11 09:30 price, USI, delayed: 119.42 -0.31708237158642316 -0.686276104033755
    2026-12-11 09:34 price, USI, delayed: 117.13 0.041547747826754744 0.20897916841280648
    2026-12-11 09:42 price, USI, delayed: 115.1546 -0.6588183320414174 -0.7964293070194807
    2026-12-11 09:55 price, USI, delayed: 117.8597 0.8180414875122152 0.8869959529946648
    2026-12-11 10:02 price, USI, delayed: 117.63 -0.3248267396123162 -0.35552393520428144
    2026-12-11 10:07 price, USI, delayed: 117.855 0.17257027595029423 0.23181122215313804
    2026-12-11 10:10 price, USI, delayed: 118.53 0.2734921980813124 0.09372559565964528
    2026-12-11 10:18 price, USI, delayed: 118.575 0.2601413882539824 0.45521545453154844
    2026-12-11 10:21 price, USI, delayed: 119.3 0.2390474249380976 0.1750185982288525
    s04: checked 384 displayed records × 3 series
    s05: checked 544 displayed records × 3 series
    14 before, first, peak, peak offset, end: 5.551115123125783e-17 0.4636127611966116 0.9786629231252391 3 0.9786629231252391 update offsets: [0, 1, 2, 3] crossings: []
    28 before, first, peak, peak offset, end: 6.661338147750941e-16 0.303315116370434 0.9603083409844707 5 0.9603083409844707 update offsets: [0, 1, 2, 3, 4, 5] crossings: []
    112 before, first, peak, peak offset, end: -1.04411887978968e-08 0.09834694533541255 0.8985164715249421 19 0.8985164715249421 update offsets: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19] crossings: []
    s06: checked 544 displayed records × 3 series
    14 before, first, peak, peak offset, end: 5.551115123125783e-17 0.08943457138138243 0.8641922315279253 256 -0.5698625003560709 update offsets: [0, 1, 2, 3, 256, 257, 258, 259] crossings: [(259, False)]
    28 before, first, peak, peak offset, end: 6.661338147750941e-16 0.047141501076410255 0.8062197358102637 5 -0.7240556050237323 update offsets: [0, 1, 2, 3, 4, 5, 257, 258, 259, 260, 261] crossings: [(259, False)]
    112 before, first, peak, peak offset, end: -1.04411887978968e-08 0.012243019235110843 0.8745965837418432 19 -0.8982944481947391 update offsets: [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 258, 259, 260, 261, 262, 263,
    s07: checked 64 displayed records × 3 series
    14 range, accepted/cycle, longest hold, offsets, cycle error: 1.506450089750488 8.0 0 [4] 0.0
    28 range, accepted/cycle, longest hold, offsets, cycle error: 0.7642907785311348 8.0 0 [4] 1.0824674490095276e-15
    112 range, accepted/cycle, longest hold, offsets, cycle error: 0.19158220026344114 8.0 0 [4] 8.881784197001252e-16
    s08: checked 128 displayed records × 3 series
    14 range, accepted/cycle, longest hold, offsets, cycle error: 1.1562236262012375 2.0 15 [18] 0.0
    28 range, accepted/cycle, longest hold, offsets, cycle error: 0.7897813505226329 4.0 14 [5] 0.0
    112 range, accepted/cycle, longest hold, offsets, cycle error: 1.24083482584677 32.0 0 [9] 1.6542323066914832e-14
    s09: checked 256 displayed records × 3 series
    14 range, accepted/cycle, longest hold, offsets, cycle error: 0 0.0 1024 [] 0
    28 range, accepted/cycle, longest hold, offsets, cycle error: 0 0.0 1024 [] 0
    112 range, accepted/cycle, longest hold, offsets, cycle error: 0.4422488886405433 4.0 62 [13] 6.494804694057166e-15
    s10: checked 128 displayed records × 3 series
    14 range, accepted/cycle, longest hold, offsets, cycle error: 1.1562236262012453 2.0 15 [18] 0.0
    Max change vs A=2: 4.3298697960381105e-15
    28 range, accepted/cycle, longest hold, offsets, cycle error: 0.7897813505226177 4.0 14 [5] 3.7192471324942744e-15
    Max change vs A=2: 9.547918011776346e-15
    112 range, accepted/cycle, longest hold, offsets, cycle error: 1.2408348258467603 32.0 0 [9] 1.1671219546371958e-14
    Max change vs A=2: 1.0547118733938987e-14
    s11: checked 128 displayed records × 3 series
    14 range, accepted/cycle, longest hold, offsets, cycle error: 0 0.0 1024 [] 0
    28 range, accepted/cycle, longest hold, offsets, cycle error: 0 0.0 1024 [] 0
    112 range, accepted/cycle, longest hold, offsets, cycle error: 0 0.0 1024 [] 0
    ✓ • 344ms

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-strength-index/assets && python3 -B - <<'PY'
        from analysis import *
        for stem,prices in recipes():
         if stem not in ('tone-128-a2','tone-32-a2','active-step','reversal'):continue
         for length in LENGTHS:
          out,gate,up,down=calculate(prices,length)
          if stem.startswith('tone'):
           print(stem,length,out[-1],[(index%128, round(out[index],5)) for index in range(1920,2048) if gate[index]][:9],crossings(out[1024:])[:4],sum(gate))
          elif stem=='reversal':print(length,'rise',out[767],'reopen/close',[index-768 for index in range(768,1024) if gate[index]],crossings(out[767:]))
          else:print(length, [round(val,4) for val in down[512:521]],'range',min(up[508:560]),max(up[508:560]),min(down[508:560]),max(down[508:560]),'tail',up[-1],down[-1])
        rows=(ROOT/'../../../shared/data/ant.csv').read_text().splitlines();prices=[float(row.split(';')[1]) for row in rows];out,gate,up,down=calculate(prices,28);start=next(index for index,row in enumerate(rows) if row.startswith('2026-12-11 09:15'));end=start+421
        for index in range(start,end):
         if (not gate[index] and gate[index-1]) or (index-start in range(22,32)):
          stop=next((pos for pos in range(index,end) if gate[pos]),end)-1 if not gate[index] else index
          print(rows[index][11:16],round(prices[index],4),round(out[index],4),round(up[index],5),round(down[index],5),'to',rows[stop][11:16],prices[stop],round(out[index-1],4))
        PY
        cd ../../../../..; rg 'INPUT_CLOSE|UltimateStrengthIndex\(' py/indicators/john_ehlers/ultimate_strength_index/test_ultimate_strength_index.py | head; rg 'constructor|static .*Params' ts/indicators/john-ehlers/ultimate-strength-index/ultimate-strength-index.ts; ls /tmp/usi*; git status --short
    14 [0.4321, 0.3198, 0.1822, 0.0329, -0.051, -0.0881, -0.0948, -0.0844, -0.0666] range -0.437496050239901 3.051352232765056 -0.09476488911047032 0.49999999999999994 tail -7.1111509787854684e-71 2.4587569998559147e-71
    28 [0.4633, 0.3962, 0.3043, 0.193, 0.1037, 0.0342, -0.0178, -0.0549, -0.0796] range -0.27524443734596454 2.335543501309453 -0.10114427954566763 0.49999999999999956 tail 2.1387098098215132e-35 4.685388492035815e-36
    112 [0.4903, 0.4712, 0.4432, 0.4067, 0.3717, 0.3383, 0.3063, 0.2759, 0.247] range -0.12900154557935806 1.1219717769427122 -0.10378680752830467 0.5000000116275684 tail -3.6348258266493635e-10 -6.537447109480818e-10
    14 rise 0.8399981199245118 reopen/close [0, 1, 2, 3] [(4, False)]
    28 rise 0.8062197358102637 reopen/close [1, 2, 3, 4, 5] [(4, False)]
    112 rise 0.8745965837418432 reopen/close [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19] [(10, False)]
    tone-32-a2 14 -0.5781118131006188 [(10, 0.57811), (26, -0.57811), (42, 0.57811), (58, -0.57811), (74, 0.57811), (90, -0.57811), (106, 0.57811), (122, -0.57811)] [(10, True), (26, False), (42, True), (58, False)] 129
    tone-32-a2 28 0.3702520201683428 [(12, 0.39489), (13, -0.37025), (28, -0.39489), (29, 0.37025), (44, 0.39489), (45, -0.37025), (60, -0.39489), (61, 0.37025), (76, 0.39489)] [(13, False), (29, True), (45, False), (61, True)] 260
    tone-32-a2 112 -0.2547365841698564 [(0, -0.11932), (1, 0.01174), (2, 0.13191), (3, 0.23805), (4, 0.32946), (5, 0.40681), (6, 0.47146), (7, 0.52495), (8, 0.56872)] [(1, True), (17, False), (33, True), (49, False)] 2036
    tone-128-a2 14 0 [] [] 0
    tone-128-a2 28 0 [] [] 0
    tone-128-a2 112 0.22112444432027512 [(44, 0.00815), (45, -0.22112), (108, -0.00815), (109, 0.22112)] [(45, False), (109, True), (173, False), (237, True)] 86
    09:16 118.43 0.7691 0.09642 0.00707 to 09:16 118.43 0.7691
    09:37 115.08 -0.5361 0.20543 0.6803 to 09:37 115.08 -0.3817
    09:38 114.89 -0.6695 0.14377 0.72623 to 09:38 114.89 -0.5361
    09:39 115.075 -0.7525 0.09947 0.70449 to 09:39 115.075 -0.6695
    09:40 114.905 -0.7964 0.07073 0.62416 to 09:40 114.905 -0.7525
    09:41 115.3614 -0.7704 0.06549 0.505 to 09:41 115.3614 -0.7964
    09:42 115.1546 -0.6588 0.08004 0.38914 to 09:42 115.1546 -0.7704
    09:43 115.345 -0.5127 0.09428 0.29263 to 09:43 115.345 -0.6588
    09:44 115.47 -0.2979 0.1123 0.20761 to 09:44 115.47 -0.5127
    09:45 115.735 -0.0305 0.12577 0.13369 to 09:45 115.735 -0.2979
    09:46 116.4 0.3849 0.15482 0.06876 to 09:46 116.4 -0.0305
    09:48 116.12 0.887 0.23273 -0.01471 to 09:54 117.57 0.887
    10:26 119.54 0.7561 0.09539 0.00761 to 10:29 120.18 0.7561
    10:47 119.778 0.4824 0.04212 -0.00073 to 10:50 119.55 0.4824
    11:43 117.895 -0.8478 0.00482 0.21287 to 11:47 117.625 -0.8478
    12:09 118.6278 0.8664 0.17288 0.00032 to 12:12 118.765 0.8664
    12:19 118.07 -0.8071 -0.00283 0.10643 to 12:27 117.58 -0.8071
    13:14 118.07 0.7748 0.1171 0.00839 to 13:14 118.07 0.7748
    13:41 118.96 0.5232 0.03923 0.00956 to 13:48 119.39 0.5232
    13:59 119.3213 -0.7534 0.00562 0.09223 to 14:01 119.1081 -0.7534
    14:27 119.88 0.6119 0.05405 0.00485 to 14:29 119.8 0.6119
    14:57 121.35 0.83 0.11656 0.00749 to 14:59 121.38 0.83
    15:14 120.445 -0.7797 0.0025 0.10609 to 15:19 120.5 -0.7797
    15:42 120.955 0.8654 0.17232 0.00975 to 15:43 121.0754 0.8654
    class TestUltimateStrengthIndex(unittest.TestCase):
            self.assertEqual(len(data.INPUT_CLOSE), 252)
                    indicator = UltimateStrengthIndex(
                    for index, price in enumerate(data.INPUT_CLOSE):
            bar_median = UltimateStrengthIndex(
            scalar_median = UltimateStrengthIndex(UltimateStrengthIndexParams(length=14.0))
            for index in range(len(data.INPUT_CLOSE)):
                close_price = data.INPUT_CLOSE[index]
                const_ind = UltimateStrengthIndex(
                rising_ind = UltimateStrengthIndex(
        public static fromParams(params?: UltimateStrengthIndexParams): UltimateStrengthIndex {
        public constructor(params?: UltimateStrengthIndexParams) {
    /tmp/usi-cargo.log
    /tmp/usi-istudy
    /tmp/usi-zig.log
    ?? notes/indicators/john-ehlers/ultimate-strength-index/
    ✓ • 155ms

## Activity

    $ curl -LsS --max-time 12 'https://www.traders.com/Documentation/FEEDbk_docs/2024/11/TradersTips.html' | rg -im4 'ultimate strength|<title>|robinson'; rg -i -l 'new concepts in technical trading systems' notes/indicators -g '*.bib' | head; cat notes/indicators/shared/skills/indicator-description/references/frequency-response.md | head -22; head -c 460 notes/indicators/john-ehlers/ultimate-strength-index/assets/s01.svg
    curl: (7) Failed to connect to localhost port 3128 after 0 ms: Couldn't connect to server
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
    <svg preserveAspectRatio="xMinYMin meet" width="1416" height="604" viewBox="0 0 1416 604" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"><style>
          text { fill: #e0e0e0; font-family: Arial, Helvetica, sans-serif; }
          .axis path, .axis line { stroke: #aaa; }
          .axis text { fill: #aaa; }
          path.candle.up { fill: #1e1e1e; stroke: #26a69a; }
          path.candle.down { fill: #ef5350; stroke: #ef5350; }
          path.cand
    ✓ • 0ms

## Activity

    $ curl -LsS --max-time 20 'https://www.traders.com/Documentation/FEEDbk_docs/2024/11/TradersTips.html' | rg -im4 'ultimate strength|<title>|robinson'
    <title>Attention Required! | Cloudflare</title>
    ✓ • 280ms

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2024/11/TradersTips.html

## Activity

    Searched the web for site:traders.com "Ultimate Strength Index" Ehlers USI November 2024 42

## Activity

    Searched the web for site:store.traders.com "The Ultimate Smoother" April Ehlers 42 8–15

## Activity

    Opened https://books.google.com/books/about/New_Concepts_in_Technical_Trading_System.html?id=WesJAQAAMAAJ

## Activity

    Searched the web for site:technical.traders.com April 2024 the ultimate smoother Ehlers digital signal processing 778EHLE

## Activity

    Opened https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/

## Reasoning

I’m planning to create a diagram with two rows of small multiples, using log axes from 1/1024 to half. I want to include specific labels and adjustments for clarity in the article.

## Assistant

The 32-sample wave produced a surprise: USI(14) updated only twice per cycle. I’ll illustrate why.

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-strength-index/assets && apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: figures.py
        +import cmath
        +import math
        +from html import escape
        +
        +from analysis import LENGTHS, ROOT, calculate, coefficients
        +from inputs import recipes
        +
        +
        +INK = '#e6edf5'
        +MUTED = '#bacadc'
        +GRID = '#344457'
        +MINT = '#81e6c0'
        +AMBER = '#ffbb63'
        +ROSE = '#ff95a8'
        +STYLES = [(AMBER, '6 3'), (MINT, ''), ('#bbaaff', '12 4')]
        +
        +
        +class Graphic:
        +    def __init__(self, height, title, description):
        +        self.items = [f'<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="{height}" '
        +                      f'viewBox="0 0 1000 {height}" font-family="Arial, sans-serif">',
        +                      f'<title>{escape(title)}</title><desc>{escape(description)}</desc>',
        +                      f'<rect width="1000" height="{height}" fill="#101923"/>']
        +        self.text(35, 39, title, 24, INK, 'start')
        +
        +    def text(self, left, top, label, size=17, color=MUTED, anchor='middle'):
        +        self.items.append(f'<text x="{left}" y="{top}" text-anchor="{anchor}" '
        +                          f'font-size="{size}" fill="{color}">{escape(str(label))}</text>')
        +
        +    def rect(self, left, top, width, height, color):
        +        self.items.append(f'<rect x="{left}" y="{top}" width="{width}" height="{height}" fill="{color}"/>')
        +
        +    def line(self, points, color=GRID, dash='', width=1):
        +        coords = ' '.join(f'{left:.2f},{top:.2f}' for left, top in points)
        +        self.items.append(f'<polyline points="{coords}" fill="none" stroke="{color}" '
        +                          f'stroke-width="{width}" stroke-dasharray="{dash or "none"}"/>')
        +
        +    def save(self, name):
        +        (ROOT / f'{name}.svg').write_text('\n'.join(self.items + ['</svg>', '']))
        +
        +
        +def paths():
        +    chart = Graphic(340, 'Two strength paths, one stored reading',
        +                    'Up and down magnitudes enter separate filters. Only the reading can be held.')
        +    for top, color, expression, symbol in [(104, MINT, 'max(Δ, 0)', 'U'), (192, ROSE, 'max(−Δ, 0)', 'D')]:
        +        chart.line([(105, 148), (105, top), (699, top)], color, width=2)
        +        for left, width, label in [(142, 121, expression), (300, 130, '4-bar mean'), (467, 174, 'Ultimate (P)')]:
        +            chart.rect(left, top - 26, width, 52, '#1e3043')
        +            chart.text(left + width / 2, top + 6, label, 18, color)
        +            chart.line([(left - 11, top - 5), (left - 3, top), (left - 11, top + 5)], color, width=2)
        +        chart.text(669, top - 10, symbol, 18, color)
        +        chart.line([(690, top - 5), (699, top), (690, top + 5)], color, width=2)
        +    chart.text(68, 155, 'Δ', 23, INK)
        +    chart.line([(83, 148), (105, 148)], INK, width=2)
        +    chart.rect(700, 78, 260, 140, '#1e3043')
        +    chart.text(830, 108, 'Both above 0.01?', 20, INK)
        +    chart.text(830, 151, 'Yes: (U − D) / (U + D)', 18, MINT)
        +    chart.text(830, 193, 'No: keep prior USI', 18, AMBER)
        +    chart.line([(35, 254), (960, 254)])
        +    chart.text(500, 299, 'Every accepted sample advances both filters, even when the display stays fixed.', 20, INK)
        +    chart.save('strength-paths')
        +
        +
        +def gate():
        +    chart = Graphic(465, 'Which strength pairs refresh the display?',
        +                    'Only points strictly above and right of the dashed threshold lines update USI.')
        +    chart.rect(115, 80, 350, 300, '#492d3a')
        +    chart.rect(215, 80, 250, 200, '#183f3c')
        +    for index in range(8):
        +        left = 115 + index * 50
        +        chart.text(left, 405, f'{(index - 1) / 100:.2f}', 15)
        +        if index < 7:
        +            chart.text(101, 385 - index * 50, f'{(index - 1) / 100:.2f}', 15, anchor='end')
        +    chart.line([(215, 80), (215, 380)], AMBER, '6 4', 2)
        +    chart.line([(115, 280), (465, 280)], AMBER, '6 4', 2)
        +    chart.line([(215, 280), (415, 80)], MUTED, '3 4', 2)
        +    chart.text(290, 441, 'Upward strength U', 18, INK)
        +    chart.text(115, 70, 'Downward strength D', 16, INK, 'start')
        +    chart.text(279, 128, 'USI < 0', 18, MINT)
        +    chart.text(402, 238, 'USI > 0', 18, MINT)
        +    chart.text(295, 341, 'HOLD', 21, ROSE)
        +    for top, label, color, detail in [(112, 'Refresh', MINT, 'U > 0.01 and D > 0.01'),
        +                                     (218, 'Balance', INK, 'U = D inside the refresh region'),
        +                                     (324, 'Hold the previous reading', ROSE, 'Either strength ≤ 0.01, including equality')]:
        +        chart.text(516, top, label, 22, color, 'start')
        +        chart.text(516, top + 35, detail, 18, MUTED, 'start')
        +    chart.save('conditional-balance')
        +
        +
        +def smoother(length, frequency):
        +    scale, first, second = coefficients(length)
        +    delay = cmath.exp(-1j * math.tau * frequency)
        +    return 1 - scale * (1 - delay)**2 / (1 - first * delay - second * delay**2)
        +
        +
        +def group_delay(length, frequency):
        +    step = 1e-7
        +    ratio = smoother(length, frequency + step) / smoother(length, frequency - step)
        +    return -cmath.phase(ratio) / (2 * step * math.tau)
        +
        +
        +def linear(delay_plot):
        +    measure = 'Group delay (samples)' if delay_plot else 'Magnitude (output / input)'
        +    chart = Graphic(650, f'{measure} · one linear strength path',
        +                    'The upper plot isolates the smoother. The lower plot includes the four-sample mean.')
        +    for index, (length, (color, dash)) in enumerate(zip(LENGTHS, STYLES)):
        +        left = 94 + 166 * index
        +        chart.line([(left, 75), (left + 46, 75)], color, dash, 3)
        +        chart.text(left + 54, 81, f'P = {length}', 17, color, 'start')
        +    chart.line([(617, 75), (663, 75)], INK, '2 4', 2)
        +    chart.text(671, 81, 'Four-sample mean alone', 17, INK, 'start')
        +    octaves = 7 if delay_plot else 9
        +    samples = 128 * octaves
        +    ticks = [0, 5, 10, 15, 20, 25, 30] if delay_plot else [0, 0.3, 0.6, 0.9, 1.2, 1.5]
        +    for panel, label in enumerate(['Ultimate Smoother alone', 'Four-sample mean followed by Ultimate Smoother']):
        +        top = 135 + panel * 255
        +        chart.text(85, top - 12, label, 18, INK, 'start')
        +        def row(value):
        +            return top + 182 * (1 - value / ticks[-1])
        +        for tick in ticks:
        +            chart.line([(85, row(tick)), (965, row(tick))])
        +            chart.text(73, row(tick) + 5, tick, 15, anchor='end')
        +        for octave in range(octaves + 1):
        +            left = 85 + 880 * octave / octaves
        +            chart.line([(left, top), (left, top + 182)])
        +            if panel:
        +                chart.text(left, top + 206, f'1/{2**(10 - octave)}', 15)
        +        for length, (color, dash) in [*zip(LENGTHS, STYLES), (None, (INK, '2 4'))]:
        +            if length is None and not panel:
        +                continue
        +            points = []
        +            for index in range(samples + 1):
        +                frequency = 2**(index / 128 - 10)
        +                if delay_plot:
        +                    value = group_delay(length, frequency) if length else 0
        +                    value += panel * 1.5
        +                else:
        +                    value = abs(smoother(length, frequency)) if length else 1
        +                    if panel:
        +                        value *= abs(math.cos(math.pi * frequency) * math.cos(math.tau * frequency))
        +                assert 0 <= value <= ticks[-1], (length, frequency, value)
        +                points.append((85 + 880 * index / samples, row(value)))
        +            chart.line(points, color, dash, 2.5)
        +            print(label, length, 'maximum on grid:', (row(0) - min(point[1] for point in points)) * ticks[-1] / 182)
        +    chart.text(525, 630, 'Frequency (cycles per sample, logarithmic)', 18, INK)
        +    chart.save('strength-path-delay' if delay_plot else 'strength-path-response')
        +
        +
        +def persistence():
        +    output, accepted, upward, downward = calculate(dict(recipes())['active-step'], 28)
        +    assert [index for index, flag in enumerate(accepted[512:]) if flag] == list(range(6))
        +    chart = Graphic(565, 'USI(28) after the step from 100 to 110',
        +                    'The last update is at offset five. At six the downward filter turns negative.')
        +    chart.text(86, 80, 'Upward U (solid) and downward D (dashed) · price units', 18, INK, 'start')
        +    chart.text(86, 342, 'Displayed USI · dimensionless', 18, INK, 'start')
        +    for top, ticks, traces in [(98, [-0.5, 0, 0.5, 1, 1.5, 2, 2.5], [(upward, MINT, ''), (downward, ROSE, '7 4')]),
        +                               (360, [0, 0.25, 0.5, 0.75, 1], [(output, AMBER, '')])]:
        +        height = 195 if top == 98 else 120
        +        def row(value):
        +            return top + height * (ticks[-1] - value) / (ticks[-1] - ticks[0])
        +        chart.rect(285, top, 680, height, '#263041')
        +        for tick in ticks:
        +            chart.line([(85, row(tick)), (965, row(tick))])
        +            chart.text(73, row(tick) + 6, tick, 16, anchor='end')
        +        for offset in range(-4, 41, 4):
        +            left = 165 + 20 * offset
        +            chart.line([(left, top), (left, top + height)])
        +            if top == 360:
        +                chart.text(left, 507, offset)
        +        chart.line([(285, top), (285, top + height)], INK, '3 3', 1.5)
        +        if top == 98:
        +            chart.line([(85, row(0.01)), (965, row(0.01))], AMBER, '2 4', 2)
        +            chart.text(933, 149, 'Hold from offset 6', 21, INK, 'end')
        +            chart.text(933, 181, 'D = −0.0178 at 6; threshold = 0.01', 17, AMBER, 'end')
        +        else:
        +            chart.text(933, 418, 'USI remains at +0.9603', 20, AMBER, 'end')
        +        for series, color, dash in traces:
        +            chart.line([(165 + 20 * offset, row(series[512 + offset])) for offset in range(-4, 41)], color, dash, 3)
        +    chart.text(525, 545, 'Samples from the jump', 18, INK)
        +    chart.save('gate-persistence')
        +
        +
        +if __name__ == '__main__':
        +    paths()
        +    gate()
        +    linear(False)
        +    linear(True)
        +    persistence()
        *** Update File: run.sh
        @@
         done
        +python3 -B analysis.py
        +python3 -B figures.py
         if [[ ${1:-} == --svg ]]; then
        *** End Patch
        PATCH
        python3 -B figures.py
    Success. Updated the following files:
    A figures.py
    M run.sh
    Ultimate Smoother alone 14 maximum on grid: 1.2649301831699546
    Ultimate Smoother alone 28 maximum on grid: 1.2702048725807766
    Ultimate Smoother alone 112 maximum on grid: 1.2719050318337513
    Four-sample mean followed by Ultimate Smoother 14 maximum on grid: 1.1827586251811095
    Four-sample mean followed by Ultimate Smoother 28 maximum on grid: 1.246640074646589
    Four-sample mean followed by Ultimate Smoother 112 maximum on grid: 1.2703631230976111
    Four-sample mean followed by Ultimate Smoother None maximum on grid: 0.9999764691807701
    Ultimate Smoother alone 14 maximum on grid: 2.314190300971887
    Ultimate Smoother alone 28 maximum on grid: 4.584991989205329
    Ultimate Smoother alone 112 maximum on grid: 18.28702371396294
    Four-sample mean followed by Ultimate Smoother 14 maximum on grid: 3.8141903009718816
    Four-sample mean followed by Ultimate Smoother 28 maximum on grid: 6.084991989205332
    Four-sample mean followed by Ultimate Smoother 112 maximum on grid: 19.787023713962938
    Four-sample mean followed by Ultimate Smoother None maximum on grid: 1.5000000000000038
    ✓ • 89ms

## Reasoning

I'm checking the time budget to improve the figures' font. I think using a renderer might enhance the presentation. Let's refine those details for clarity!

## Activity

    $ which rsvg-convert; python3 -c 'import cairosvg'; du -sh notes/indicators/john-ehlers/ultimate-strength-index; head -10 ../znote/inputs/john-ehlers/tasc/2024-11*/tips/tips.md; rg -n 'CurrentBar|Inputs:|currentBar' ../znote/inputs/john-ehlers/tasc/2024-04-*/content.md | head; ls /tmp | rg -i 'katex|traders|wilder|ultimatesmoother|ultosc' | head -20; git status --short; cat notes/indicators/shared/skills/indicator-description/references/bibliography.md | sed -n '21,27p'
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
        import cairosvg
    ModuleNotFoundError: No module named 'cairosvg'
    9.0M    notes/indicators/john-ehlers/ultimate-strength-index
    # Traders' Tips: Ultimate Strength Index (USI)
    
    - **Article:** "Ultimate Strength Index (USI)" by John F. Ehlers, *Technical Analysis of Stocks & Commodities*, November 2024
    - **URL:** https://www.traders.com/Documentation/FEEDbk_docs/2024/11/TradersTips.html
    
    ---
    
    For this month's Traders' Tips, the focus is John F. Ehlers' article in this issue, "Ultimate Strength Index (USI)." Here, we present the November 2024 Traders' Tips code with possible implementations in various software.
    
    ---
    102:Inputs:
    119:If CurrentBar >= 4 Then $SuperSmoother =
    131:Inputs:
    155:Inputs:
    172:If CurrentBar >= 4 Then $HighPass = c1*(Price - 2*Price[1] +
    183:Inputs:
    205:Inputs:
    223:If CurrentBar >= 4 Then US = (1 - c1)*Price + (2*c1 -
    225:If CurrentBar < 4 Then US = Price;
    235:Inputs:
    ?? notes/indicators/john-ehlers/ultimate-strength-index/
    
    Use [the commented field patterns](../templates/references.bib) as guidance. Replace all instructional text and omit unknown optional fields. Prefer broadly compatible `@book`, `@article`, `@incollection`, `@inproceedings`, `@techreport` and `@misc` entries. Use `@misc` with `howpublished`, `note` and `url` for posts, software or scripts when classic BibTeX compatibility matters.
    
    - Stable keys such as `SurnameYearShortTitle`; add a meaningful suffix for editions or same-year works. Keys are unique inside the article. Use `Family, Given and Family, Given`; protect a corporate author or handle with another brace pair. Preserve spelling and diacritics.
    - Keep titles in their original language and protect case-sensitive tokens (`{RSI}`, `{MQL5}`, `{FFT}`) with braces. Use `pages = {23--29}`, a numeric `year`, `month = sep` when known, and a bare DOI in `doi`. Store full permanent URLs in `url`. Put access dates in ISO `YYYY-MM-DD`. Never use an access year as the publication year.
    - Escape TeX special characters in text fields (`\&`, `\%`, `\_`); don't corrupt URL or DOI strings. Use balanced braces, commas between fields and no duplicate fields. Validate with an available BibTeX parser or check the structure explicitly. Preserve unknown dates as unknown rather than inserting dummy years.
    
    ✓ • 108ms

## Activity

    Searched the web for "Ultimate Strength Index" John Ehlers site:traders.com November 2024 USI

## Activity

    Searched the web for site:store.traders.com 2022 40:01 (Yet another) improved RSI Ehlers

## Activity

    Opened https://store.traders.com/ch1j2013.html

## Activity

    Searched the web for site:technical.traders.com/traderstips/articles/ "The Ultimate Smoother" Ehlers April 2024

## Activity

    Opened https://technical.traders.com/traderstips/articles/the-ultimate-smoother-0000008465/

## Assistant

I’ll compare all 3,024 fixture values across the five implementations.

## Activity

    $ python3 -B - <<'PY'
        import json, tempfile, subprocess, itertools
        from pathlib import Path
        from py.indicators.john_ehlers.ultimate_strength_index.test_ultimate_strength_index import REFERENCE_CASES, data, UltimateStrengthIndex, UltimateStrengthIndexParams
        from datetime import datetime,timedelta
        prices=data.INPUT_CLOSE
        lengths=[length for name,length,expected in REFERENCE_CASES]
        results={}
        results['py']=[list(map(UltimateStrengthIndex(UltimateStrengthIndexParams(length=length)).update,prices)) for length in lengths]
        source="""import { UltimateStrengthIndex } from './dist/indicators/john-ehlers/ultimate-strength-index/ultimate-strength-index.js';
        const [prices,lengths]=JSON.parse(process.argv[1]);console.log(JSON.stringify(lengths.map(length=>{const index=new UltimateStrengthIndex({length});return prices.map(price=>index.update(price));})))"""
        results['ts']=json.loads(subprocess.check_output(['node','--loader','./loader.js','--input-type=module','-e',source,json.dumps([prices,lengths])],cwd='ts'))
        with tempfile.TemporaryDirectory() as scratch:
         base=Path(scratch);start=datetime(2000,1,1)
         (base/'closes.csv').write_text(''.join(f'{start+timedelta(minutes=pos):%Y-%m-%d %H:%M};{value}\n' for pos,value in enumerate(prices)))
         settings={'data':{'type':'scalar','key':'prices','file':'closes.csv','hasHeader':False,'delimiter':';'},'indicators':[{'identifier':'ultimateStrengthIndex','params':{'length':length},'outputs':{'0':{'key':name}}} for name,length,expected in REFERENCE_CASES]}
         (base/'cases.json').write_text(json.dumps(settings))
         for name,binary in [('go','/tmp/usi-istudy'),('rs','rs/target/debug/istudy'),('zig','zig/zig-out/bin/istudy')]:
          subprocess.run([binary,base/'cases.json',base/name],check=True)
          series=json.loads((base/(name+'-data.json')).read_text())['series']
          results[name]=[[point['value'] for point in series[key]['data']] for key,length,expected in REFERENCE_CASES]
        for name,vectors in results.items():
         print(name,len(vectors),min(map(len,vectors)), 'fixture max',max(abs(actual-target) for values,(_,_,expected) in zip(vectors,REFERENCE_CASES,strict=True) for actual,target in zip(values,expected,strict=True)))
        for first,second in itertools.combinations(results,2):
         print(first,second,max(abs(left-right) for values,comparison in zip(results[first],results[second]) for left,right in zip(values,comparison)))
        PY
    (node:44) ExperimentalWarning: `--experimental-loader` may be removed in the future; instead use `register()`:
    --import 'data:text/javascript,import { register } from "node:module"; import { pathToFileURL } from "node:url"; register("./loader.js", pathToFileURL("./"));'
    (Use `node --trace-warnings ...` to show where the warning was created)
    wrote /tmp/tmp18h4gi9a/go-data.json and /tmp/tmp18h4gi9a/go-layout.json
    wrote /tmp/tmp18h4gi9a/rs-data.json and /tmp/tmp18h4gi9a/rs-layout.json
    wrote /tmp/tmp18h4gi9a/zig-data.json and /tmp/tmp18h4gi9a/zig-layout.json
    py 12 252 fixture max 4.996003610813204e-16
    ts 12 252 fixture max 4.996003610813204e-16
    go 12 252 fixture max 4.163336342344337e-15
    rs 12 252 fixture max 4.996003610813204e-16
    zig 12 252 fixture max 4.996003610813204e-16
    py ts 0.0
    py go 3.9968028886505635e-15
    py rs 0.0
    py zig 0.0
    ts go 3.9968028886505635e-15
    ts rs 0
    ts zig 0
    go rs 3.9968028886505635e-15
    go zig 3.9968028886505635e-15
    rs zig 0
    ✓ • 333ms

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-strength-index/assets && NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules node <<'JS'
        const {chromium}=require('playwright'),fs=require('fs');(async()=>{const browser=await chromium.launch();const page=await browser.newPage({offline:true});for (const file of fs.readdirSync('.').filter(name=>name.endsWith('.svg'))){await page.goto('file://'+process.cwd()+'/'+file);const info=await page.evaluate(()=>{const svg=document.documentElement;const box=svg.viewBox.baseVal;return {width:box.width,height:box.height,clipped:[...svg.querySelectorAll('text')].filter(text=>{const bounds=text.getBoundingClientRect();return bounds.x< -1||bounds.right>box.width+1||bounds.y< -1||bounds.bottom>box.height+1}).map(text=>text.textContent).slice(0,3)}});console.log(file,info);await page.setViewportSize({width:info.width,height:info.height});await page.screenshot({path:'/tmp/usi-'+file+'.png'});}await browser.close()})()
        JS
    conditional-balance.svg { width: 1000, height: 465, clipped: [] }
    gate-persistence.svg { width: 1000, height: 565, clipped: [] }
    s01.svg { width: 1416, height: 604, clipped: [] }
    s02.svg { width: 1416, height: 604, clipped: [] }
    s03.svg { width: 1416, height: 604, clipped: [] }
    s04.svg { width: 1416, height: 417, clipped: [] }
    s05.svg { width: 1416, height: 417, clipped: [] }
    s06.svg { width: 1416, height: 417, clipped: [] }
    s07.svg { width: 1416, height: 417, clipped: [] }
    s08.svg { width: 1416, height: 417, clipped: [] }
    s09.svg { width: 1416, height: 417, clipped: [] }
    s10.svg { width: 1416, height: 417, clipped: [] }
    s11.svg { width: 1416, height: 417, clipped: [] }
    strength-path-delay.svg { width: 1000, height: 650, clipped: [] }
    strength-path-response.svg { width: 1000, height: 650, clipped: [] }
    strength-paths.svg { width: 1000, height: 340, clipped: [] }
    ✓ • 1.52s

## Activity

    $ for url in 'https://traders.com/Documentation/FEEDbk_docs/2024/11/TradersTips.html' 'https://technical.traders.com/archive/article.asp?file=%5CV42%5CC11%5C870EHLE.pdf' 'https://store.traders.com/stcov428ulsm.html' 'https://books.google.com/books/about/New_Concepts_in_Technical_Trading_System.html?id=WesJAQAAMAAJ' 'https://technical.traders.com/archive/article.asp?file=%5CV40%5CC01%5C357EHLE.pdf'; do echo "$url"; curl --max-time 12 -sSL "$url" | rg -io -m1 '<title>[^<]{0,160}|<title [^>]+>[^<]{0,160}' | head -1; done
    https://traders.com/Documentation/FEEDbk_docs/2024/11/TradersTips.html
    <title>Attention Required! | Cloudflare
    https://technical.traders.com/archive/article.asp?file=%5CV42%5CC11%5C870EHLE.pdf
    <title>Just a moment...
    https://store.traders.com/stcov428ulsm.html
    <title>Stocks & Commodities V. 42:04 (8
    https://books.google.com/books/about/New_Concepts_in_Technical_Trading_System.html?id=WesJAQAAMAAJ
    <title>New Concepts in Technical Trading Systems - J. Welles Wilder - Google B
    curl: (23) Failure writing output to destination
    https://technical.traders.com/archive/article.asp?file=%5CV40%5CC01%5C357EHLE.pdf
    <title>Just a moment...
    ✓ • 1.96s

## Activity

    $ montage /tmp/usi-s*.svg.png /tmp/usi-conditional*.png /tmp/usi-gate*.png -tile 2x -geometry '555x305+2+3' -background '#1b1b1b' /tmp/usi-contact.jpg; ls /tmp/usi-*.png | wc -l; rg -n 'Wilder|RSI ' ../znote/inputs/john-ehlers/tasc/2022-01-*/content.md | head -5; sed -n '45,74p' ../znote/inputs/john-ehlers/tasc/2024-11*/tips/ninja-trader/UltimateStrengthIndex.cs
    16
    11:Over the years there have been many looks at this venerable, longstanding tool of technical analysis. Here, we introduce an improvement to the RSI that brings this indicator into the age of algorithmic trading. This improved RSI takes advantage of the Hann windowing technique described in an article earlier this year.
    15:The relative strength index (RSI) starts with the concept of closes up and closes down. Closes up is when the sum of the differences of the close of the current bar is higher than the close of the previous bar; otherwise, the difference is ignored. Similarly, closes down is when the sum of the differences of the close of the previous bar is higher than the close of the current bar; otherwise, the difference is ignored. The notation "CU" and "CD" means the summation over the observation period of the indicator. In other words, CU and CD are a type of finite impulse response (FIR) filter similar to the way simple moving averages are. The RSI is a function of the ratio of CU to CD.
    17:Just to be clear, the RSI is not limited to closing prices. Any time series data can be used, because "closes up" is just a notation.
    19:The classic RSI is defined as:
    21:$$RSI = 100 - \frac{100}{1 + RS}\ where\ RS = \frac{CU}{CD}$$
                }
                else if (State == State.DataLoaded)
                {
                    sU = new Series<double>(this, MaximumBarsLookBack.Infinite);
                    sD = new Series<double>(this, MaximumBarsLookBack.Infinite);
    
                    uSU = UltimateSmoother(SMA(sU, 4), Length);
                    uSD = UltimateSmoother(SMA(sD, 4), Length);
                }
            }
    
            protected override void OnBarUpdate()
            {
                if (CurrentBar < 1)
                    return;
    
                sU[0]    = (Close[0] > Close[1]) ? (Close[0] - Close[1]) : 0;
                sD[0]    = (Close[0] < Close[1]) ? (Close[1] - Close[0]) : 0;
    
                if ((uSU[0] + uSD[0] != 0) && (uSU[0] > 0.01) && (uSD[0] > 0.01))
                    USI[0] = (uSU[0] - uSD[0]) / (uSU[0] + uSD[0]);
                else
                    USI[0] = USI[1];
            }
    
            [NinjaScriptProperty]
            [Range(1, int.MaxValue), Display(Name = "Length", GroupName = "Parameters", Order = 0)]
            public int Length
            { get; set; }
    
    ✓ • 288ms

## Activity

    Viewed image /tmp/usi-contact.jpg

## Activity

    $ for url in 'https://store.traders.com/stcov428ulsm.html' 'https://store.traders.com/stcov428ulst.html' 'https://store.traders.com/stcov4026yea.html' 'https://books.google.com/books/about/New_Concepts_in_Technical_Trading_System.html?id=WesJAQAAMAAJ'; do echo "$url"; curl -LsS --max-time 12 "$url" | python3 -c 'import sys,re,html; text=html.unescape(sys.stdin.read());print(re.findall(r"<title>([^<]*)",text)[:1]); print([section[:135] for section in re.findall(r".{0,18}(?:Trend Research|1978|Ultimate Strength Index|Another\) Improved RSI|Hunter Publishing|Subject Area|Relative Strength Index).{0,100}",text,re.I)][:5])'; done
    https://store.traders.com/stcov428ulsm.html
    ['Stocks & Commodities V. 42:04 (8\udc9615): The Ultimate Smoother by John F. Ehlers']
    []
    https://store.traders.com/stcov428ulst.html
    ['Stocks & Commodities V. 42:11 (8\udc9612): Ultimate Strength Index (USI) by John F. Ehlers']
    [' V. 42:11 (8\udc9612): Ultimate Strength Index (USI) by John F. Ehlers</title><link rel="stylesheet" type="text/css" href="css-base.css" /><', ' V. 42:11 (8\udc9612): Ultimate Strength Index (USI) by John F. Ehlers</div><div id="contentarea"><div><h1 id="item-contenttitle">Stocks & C', ' V. 42:11 (8\udc9612): Ultimate Strength Index (USI) by John F. Ehlers</h1><div id="itemarea"><a href="https://s.turbifycdn.com/aah/tradersc', ' V. 42:11 (8\udc9612): Ultimate Strength Index (USI) by John F. Ehlers" class="image-l" title="Stocks & Commodities V. 42:11 (8\udc9612): Ultimat', 'cription</h2><div>Ultimate Strength Index (USI) by John F. Ehlers<br /><br /><i>Introducing a new version of the RSI that has an except']
    https://store.traders.com/stcov4026yea.html
    []
    []
    https://books.google.com/books/about/New_Concepts_in_Technical_Trading_System.html?id=WesJAQAAMAAJ
    ['New Concepts in Technical Trading Systems - J. Welles Wilder - Google B\udcf8ger']
    ['div><span dir=ltr>Trend Research</span>, 1978 - <span dir=ltr>141 sider</span></div></div><div id=synopsis><div id=synopsis-window><', 'd1"><span dir=ltr>Relative Strength Index</span></a> <a href="https://books.google.dk/books?id=WesJAQAAMAAJ&q=reverse+point&hl=da&sourc', 'ue"><span dir=ltr>Trend Research, 1978</span></td></tr><tr class="metadata_row"><td class="metadata_label"><span dir=ltr>Oprindeligt']
    ✓ • 2.51s

## Activity

    $ curl -LsS --max-time 12 'https://store.traders.com/stcov428ulst.html' | rg -o '<a href="[^"]+"[^>]*>[^<]{1,80}' | head -35; curl -LsS --max-time 12 'https://store.traders.com/sitemap.xml' | rg -io 'https?://[^<]*(4026|yean|yea[ni]|anoim|40ye)[^<]*' | head -25; curl -LsS --max-time 12 'https://store.traders.com/stcov4026yean.html' | rg -io '<title>[^<]+'
    <a href="index.html">home
    <a href="info.html">about us
    <a href="privacypolicy.html">privacy policy
    <a href="mailto:circ@Traders.com">send email
    <a href="ind.html">site map
    <a href="https://order.store.turbify.net/traderscom/cgi-bin/wg-order?traderscom">view cart
    <a href="index.html">Home
    <a href="articles.html">Articles
    <a href="volume422024.html">Volume 42 (2024)
    <a href="ch11n2020.html">Chapter 11 (November 2024)
    <a href="magazine.html" title="Magazines">Magazines
    <a href="articles.html" title="Articles">Articles
    <a href="books.html" title="Books">Books
    <a href="tshirts.html" title="S&amp;C Wear">S&C Wear
    <a href="hotdeals.html" title="Hot Deals!">Hot Deals!
    <a href="http://store.traders.com/magazine.html" title="Subscribe">Subscribe
    <a href="http://store.traders.com/magazine.html" title="Renew">Renew
    <a href="helppage.html" title="Help">Help
    <a href="index.html">home
    <a href="info.html">about us
    <a href="privacypolicy.html">privacy policy
    <a href="mailto:circ@Traders.com">send email
    <a href="ind.html">site map
    <a href="https://order.store.turbify.net/traderscom/cgi-bin/wg-order?traderscom">view cart
    <a href="http://technical.traders.com/content/disclaimer.asp">disclaimer
    <a href="http://technical.traders.com/content/privacy.asp">privacy statement.
    <a href="http://www.traders.com" style="color:black; font-weight:bold; font-size:larger;">www.Traders.com
    https://store.traders.com/stcov40262fu.html
    ✗ (1) • 2.21s

## Activity

    $ curl -LsS --max-time 12 https://store.traders.com/volume402022.html | rg -oi '.{0,65}January 2022.{0,35}' | head; curl -LsS --max-time 12 'https://store.traders.com/ch11n2020.html' | rg -io '.{0,90}traders.?( tips|. tips).{0,60}' | head
    6" height="100" border="0" hspace="0" vspace="0" alt="Chapter 1 (January 2022)" title="Chapter 1 (January 2022)"
    ></a><div class="name"><a href="ch1j2013.html" title="Chapter 1 (January 2022)">Chapter 1 (January 2022)</a></di
    ✓ • 1.21s

## Activity

    $ curl -LsS --max-time 12 'https://store.traders.com/ch1j2013.html' | iconv -f cp1252 -t utf8 | rg -io '.{0,120}improved RSI.{0,80}' | head; curl -LsS --max-time 12 'https://store.traders.com/ch11n2020.html' | iconv -f cp1252 -t utf8 | rg -oi '<div class="name"><a [^>]+>' | tail -12
     width="76" height="100" border="0" hspace="0" vspace="0" alt="Stocks &amp; Commodities V. 40:01 (26–28): (Yet Another) Improved RSI by John F. Ehlers" title="Stocks &amp; Commodities V. 40:01 (26–28): (Yet Anoth
    er) Improved RSI by John F. Ehlers" /></a><div class="name"><a href="stcov402yani.html" title="S
    tocks &amp; Commodities V. 40:01 (26–28): (Yet Another) Improved RSI by John F. Ehlers">Stocks & Commodities V. 40:01 (26–28): (Yet Another) Improve
    <div class="name"><a href="stcov421inde.html" title="Stocks &amp; Commodities V. 42:11 (14–17): Indicator Deviation Bands: Extending The Bollinger Bands Concept by Richard Poster, PhD">
    <div class="name"><a href="stcov421trbr.html" title="Stocks &amp; Commodities V. 42:11 (18–23): Trading A Breakout System by Perry J. Kaufman">
    <div class="name"><a href="stcov422trle1.html" title="Stocks &amp; Commodities V. 42:11 (24–28): Trading Leveraged QQQ ETFs Part 2: TQQQ by Massoud Metghalchi, PhD">
    <div class="name"><a href="stcov42236st.html" title="Stocks &amp; Commodities V. 42:11 (29, 36): Strategy Corner by Dave Mabe">
    <div class="name"><a href="stcov423trco.html" title="Stocks &amp; Commodities V. 42:11 (30–36): Trading Commodities: Crafting A Bias Strategy To Leverage Orange Juice Seasonality by Andrea Unger">
    <div class="name"><a href="stcov42341al.html" title="Stocks &amp; Commodities V. 42:11 (37, 41): Algo Q&amp;A by Kevin J. Davey">
    <div class="name"><a href="stcov423capr.html" title="Stocks &amp; Commodities V. 42:11 (38–41): Catching Profitable Market Opportunities By Harnessing Dominant Trends by Azeez Mustapha">
    <div class="name"><a href="stcov424fufo2.html" title="Stocks &amp; Commodities V. 42:11 (42–42): Futures For You by Carley Garner">
    <div class="name"><a href="stcov424mara.html" title="Stocks &amp; Commodities V. 42:11 (44): Market Rap by Emilio Tomasini">
    <div class="name"><a href="stcov424trti8.html" title="Stocks &amp; Commodities V. 42:11 (46–52): Traders’ Tips by Technical Analysis, Inc.">
    <div class="name"><a href="stcov425coco.html" title="Stocks &amp; Commodities V. 42:11 (54–56): Concentric Containment Moving Averages by Howard J. Herman">
    <div class="name"><a href="stcov42643ex.html" title="Stocks &amp; Commodities V. 42:11 (60–62, 43): Explore Your Options by Jay Kaeppel">
    ✓ • 1.20s

## Activity

    $ for file in stcov402yani stcov424trti8; do curl -LsS --max-time 12 "https://store.traders.com/$file.html" | iconv -f cp1252 -t utf8 | rg -oi '<title>[^<]+|.{0,16}Ultimate Strength Index.{0,70}' | head -4; done
    <title>Stocks & Commodities V. 40:01 (26–28): (Yet Another) Improved RSI by John F. Ehlers
    <title>Stocks & Commodities V. 42:11 (46–52): Traders’ Tips by Technical Analysis, Inc.
    in this issue, “Ultimate Strength Index (USI).” Here, we present the November 2024 Traders’ Tips code with po
    ✓ • 1.09s

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-strength-index/assets && python3 -B - <<'PY'
        from analysis import *
        rows=(ROOT/'../../../shared/data/ant.csv').read_text().splitlines();prices=[float(row.split(';')[1]) for row in rows];out,gate,up,down=calculate(prices,28);other=hann(prices);start=next(index for index,row in enumerate(rows) if row.startswith('2026-12-11 09:15'))
        for index in range(start,start+48):
         if index in range(start+24,start+43) or index<start+6 or out[index]*out[index-1]<0 or other[index]*other[index-1]<0:print(rows[index][11:16],prices[index],round(out[index],4),round(other[index],4),gate[index])
        for prices in [[100,102,101,103],[0,0.04,-0.04],[0,0.0404,-0.0396]]:
         print(prices,calculate(prices,14))
        print(coefficients(14))
        PY
        rg -o 'USI 28[^<]{0,10}' s03.svg | head; ls -a; git status --short --untracked-files=all | wc -l
    09:15 118.16 0.7691 0.3104 True
    09:16 118.43 0.7691 0.4875 False
    09:17 118.25 0.8124 0.6115 True
    09:18 118.4 0.6818 0.6611 True
    09:19 118.48 0.6083 0.6635 True
    09:20 118.43 0.5248 0.6418 True
    09:24 118.2891 -0.0557 0.3231 True
    09:27 117.62 -0.5375 -0.0661 True
    09:31 119.326 0.1127 -0.2152 True
    09:33 118.14 0.1738 0.0262 True
    09:35 116.52 -0.1992 0.017 True
    09:36 115.4599 -0.3817 -0.0534 True
    09:39 115.075 -0.7525 -0.3908 True
    09:40 114.905 -0.7964 -0.5146 True
    09:41 115.3614 -0.7704 -0.628 True
    09:42 115.1546 -0.6588 -0.7114 True
    09:43 115.345 -0.5127 -0.7436 True
    09:44 115.47 -0.2979 -0.6918 True
    09:45 115.735 -0.0305 -0.558 True
    09:46 116.4 0.3849 -0.3562 True
    09:47 116.53 0.887 -0.08 True
    09:48 116.12 0.887 0.2127 False
    09:49 117.255 0.887 0.44 False
    09:50 117.5866 0.887 0.5725 False
    09:51 117.875 0.887 0.6335 False
    09:52 118.195 0.887 0.6682 False
    09:53 118.0 0.887 0.689 False
    09:54 117.57 0.887 0.6854 False
    09:55 117.8597 0.818 0.6564 True
    09:56 117.49 0.5636 0.6015 True
    09:57 117.43 0.2682 0.5184 True
    09:59 117.2389 -0.2243 0.2567 True
    10:01 117.18 -0.4025 -0.0607 True
    [100, 102, 101, 103] ([0, 0, 0.3333333333333333, 0.19075841535480909], [False, False, True, True], [0.0, 0.5, 0.5, 0.6358077684720747], [0.0, 0.0, 0.25, 0.4320961157639627])
    [0, 0.04, -0.04] ([0, 0, 0], [False, False, False], [0.0, 0.01, 0.01], [0.0, 0.0, 0.02])
    [0, 0.0404, -0.0396] ([0, 0, -0.3289036544850498], [False, False, True], [0.0, 0.0101, 0.0101], [0.0, 0.0, 0.02])
    (0.7283844630558507, 1.3834420673528127, -0.5300957848705898)
    USI 28
    USI 28, t−2
    .
    ..
    active-step.csv
    analysis.py
    conditional-balance.svg
    figures.py
    gate-persistence.svg
    inputs.py
    lengths.json
    reversal.csv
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
    s10.html
    s10.json
    s10.svg
    s11.html
    s11.json
    s11.svg
    step-up.csv
    strength-path-delay.svg
    strength-path-response.svg
    strength-paths.svg
    tone-128-a2.csv
    tone-32-a0.05.csv
    tone-32-a2.csv
    tone-32-a4.csv
    tone-8-a2.csv
    51
    ✓ • 137ms

## Reasoning

I'm working on enhancing the output for numerical control without making any claims about pricing quirks. I need to ensure the chart coordinates for the market are correct. Let's check those values.

## Assistant

The five ports agreed within 4 × 10⁻¹⁵. I’ll write the entry around the measured results and verified sources.

## Activity

    file changes: Completed · 2 changes
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/readme.md
    # Ultimate Strength Index (USI)
    
    John F. Ehlers’ Ultimate Strength Index (USI) is a momentum oscillator that measures the imbalance between filtered upward and downward changes in a single price series. It reports one dimensionless value between −1 and +1. A **fresh** reading of +0.50 means the filtered upward strength is three times the downward strength. A **held** reading of +0.50 says only that this was the ratio at the last successful update.
    
    The distinction matters even on a simple price chart. Starting from a flat history, a jump from 100 to 110 leaves USI at zero. Starting from alternating prices of 99 and 100, the same jump leaves USI(28) near +0.96, even after the price has been flat for hundreds of observations. The difference lies in the downward strength available at the jump.
    
    This entry describes the guarded November 2024 algorithm as implemented by zpano (`ultimateStrengthIndex`, mnemonic `ulsi`). Each reading includes the latest accepted observation and uses no future data. Later observations do not revise it.
    
    ## History and development
    
    Wilder’s Relative Strength Index (RSI) compares gains and losses in the same instrument, not performance against a benchmark (Wilder, 1978). Ehlers (2022) centered that comparison on zero and used a Hann window to give more weight to changes near the middle of a finite history. He called the result RSIH, also referred to as MyRSIH. Its smoothness comes at a cost: the newest change receives little weight.
    
    In April 2024, Ehlers (2024a) described the [Ultimate Smoother](../ultimate-smoother/readme.md), which subtracts an estimate of fast fluctuations from its input. In November he applied a separate copy to each side of the RSI calculation. The USI article’s compact formula shows the substitution; its EasyLanguage listings also specify a **four-bar mean before each smoother** and a **condition on both strengths before division** (Ehlers, 2024b, “Computation” and the two EasyLanguage sidebars). Those details determine when the line can move.
    
    The three figures in the November article compare USI(28) with MyRSIH(14), contrast periods 28 and 112, and compare USI with its own value two bars earlier. Figures 1–3 below revisit those questions on a different record. They do not reproduce the original charts.
    
    ## Purpose and trading applications
    
    The market studies use the repository’s [ANT one-minute closing prices](../../shared/data/ant.csv), supplied as trade records. They process all earlier rows, retain the last 2,048 and show 421 observations on December 11, 2026, from 09:15 through 16:15 in the file’s local clock. The price is available at the close of each observed minute. Volume is unused. A delay counts records, not elapsed minutes across a gap.
    
    ### Direction and persistence
    
    At 09:45, USI(28) was −0.0305. At 09:46, the close rose from 115.735 to 116.40 and the index crossed to +0.3849. Both strengths passed the update condition. This is a change in the measured balance, not the time of the price low: the close had already been 114.89 at 09:38.
    
    ![Three USI periods follow the same ANT prices; the 112-sample line stays on one side of zero for longer stretches.](assets/s01.svg)
    
    *Figure 1. ANT close above and USI below. Short dashes denote 14, solid 28 and long dashes 112. The center line marks equal strengths on a fresh calculation.* [Interactive chart](assets/s01.html)
    
    | Critical period | Sign changes | Positive / negative readings | Longest positive / negative run | Held readings |
    |---:|---:|---:|---:|---:|
    | 14 | 55 | 233 / 188 | 29 / 23 | 102 |
    | 28 | 45 | 247 / 174 | 32 / 16 | 60 |
    | 112 | 18 | 263 / 158 | 70 / 66 | 0 |
    
    All counts refer to the visible window. A crossing requires a change between successive nonzero signs; an intervening zero does not count as another crossing. Run lengths include held readings. The hold count comes from the two filtered strengths, not from counting identical plotted values.
    
    The distinction is visible at 09:47. USI(28) reached +0.8870, then held through 09:54. The close dipped to 116.12, rose to 118.195 and fell to 117.57 during those seven held observations. At 09:48 the filtered downward strength was **negative**, about −0.0147. The flat line did not mean the balance was unchanged.
    
    ### How early is a crossing?
    
    Ehlers (2024b, Figure 1) described USI(28) crossing zero about three bars before MyRSIH(14) in his example. On ANT, the 09:46 upward crossing preceded RSIH’s by two observations. Other crossings had no nearby counterpart.
    
    ![USI turns above zero before RSIH near the early low and also makes additional crossings.](assets/s02.svg)
    
    *Figure 2. ANT with USI(28), solid, and centered Hann RSI(14), dashed. Both use the same closes and signed scale.* [Interactive chart](assets/s02.html)
    
    Of 45 USI crossings, 31 paired with the 31 RSIH crossings. The median lead was **two samples**, ranging from zero to four. The comparison pairs same-direction crossings within six observations, choosing the smallest absolute separation first, then the earlier USI and RSIH events to break ties. Each event is used once. The 14 unmatched USI crossings are part of the result: the two lines do not simply differ by a fixed delay. The matching window is an analytical choice, not an indicator parameter.
    
    ### Turning versus crossing zero
    
    The difference $I_t-I_{t-2}$ compares today’s balance with its value two observations earlier. A change from negative to positive means the index has begun to gain over this interval. Both readings can still be negative.
    
    ![The current and delayed USI lines cross near local turns even when both are below zero.](assets/s03.svg)
    
    *Figure 3. ANT with USI(28), solid, and the same line delayed two records, dashed. The delayed line is a study overlay, not a second indicator output.* [Interactive chart](assets/s03.html)
    
    At 09:42, USI was −0.6588 against −0.7964 at 09:40. The difference had turned positive four observations before USI crossed zero. At 09:30 the same type of turn occurred at a close of 119.42, yet the close fell to 114.89 by 09:38. The difference changed sign 65 times in the window, compared with 45 zero crossings of USI itself. A turn in the oscillator does not establish a turn in price.
    
    ## Intuition
    
    Imagine a balance with a separate measuring instrument on each side. One receives the size of each rise, the other the size of each fall. A small rise and a large fall are not two equal votes: their magnitudes matter. Each instrument first averages four observations and then subtracts its estimate of rapid fluctuations. Subtracting a rapidly changing component permits a slow component to pass with little delay, but the subtraction can temporarily produce a negative reading. An ordinary balance with physical weights cannot do that.
    
    ![Up and down changes follow matching but separate averaging and smoothing paths before one conditional division.](assets/strength-paths.svg)
    
    *Figure 4. Calculation schematic. The two smoothers have identical coefficients but independent memories. The display can hold while both memories advance.*
    
    The display refreshes only if **each** side exceeds 0.01 in input units. One very strong reading cannot compensate for a weak reading on the other side. Inside the refresh region, a point on the diagonal gives zero. Outside it, even the sign of the display depends on the past.
    
    ![Both strengths must be strictly beyond the dashed lines; crossing either boundary into the shaded hold region preserves the previous index.](assets/conditional-balance.svg)
    
    *Figure 5. The decision in filtered strength coordinates. The threshold lines belong to the hold region. The diagonal marks equal strengths, not a price trend line.*
    
    ## Parameters
    
    | Public setting | Domain and default | Interpretation |
    |---|---|---|
    | `length` ($P$) | Finite real number ≥ 1; default 14 | Critical period in samples of both recursive smoothers. Fractional values such as 28.5 are valid. |
    | `barComponent` | Bar component; close | One selected value per bar. |
    | `quoteComponent` | Quote component; midpoint | One selected value per quote. |
    | `tradeComponent` | Trade component; price | One selected value per trade, as in Figures 1–3. |
    
    Only the selector for the supplied record type applies. A scalar series needs no selector. Changing the component can change the units in which the threshold acts. The four-sample preliminary window and 0.01 cutoff are fixed, not tuning parameters.
    
    The published listing defaults to 14. Periods 28 and 112 are Ehlers’ swing and trend examples, not alternative defaults (Ehlers, 2024b, Figures 1–2). A larger $P$ moves the smoother’s transition toward slower oscillations and extends its memory. It neither prescribes a waiting period of $P$ samples nor guarantees smaller USI swings. Figure 13 shows a counterexample. Values below two are legal configurations, not resolvable cycle lengths in sampled data.
    
    ## Mathematical formulation
    
    ### From price changes to a signed balance
    
    Let $t$ count accepted samples from zero, with $x_t$ the current input. Set the first change to zero; thereafter use the difference from the preceding accepted input. Define upward and downward strength magnitudes by
    
    $$
    \Delta_0=0,\qquad \Delta_t=x_t-x_{t-1}\quad(t\ge1),\qquad
    SU_t=\max(\Delta_t,0),\quad SD_t=\max(-\Delta_t,0).
    $$
    
    These are changes in input units, not percentage returns. An unchanged input contributes zero to both sides. For generic averaged gains $G$ and loss magnitudes $L$ with positive sum, the conventional 0–100 ratio $R=100G/(G+L)$ can be centered as
    
    $$
    2\frac{R}{100}-1=\frac{2G-(G+L)}{G+L}=\frac{G-L}{G+L}.
    $$
    
    Ehlers changes how the two strengths are averaged **before** taking this ratio. Filtering a completed RSI instead would give each past ratio a weight independent of how much movement produced it.
    
    ### The two filters
    
    On each side, set unobserved strengths to zero and divide by four even at startup:
    
    $$
    A^u_t=\frac14\sum_{k=0}^{3}SU_{t-k},\qquad
    A^d_t=\frac14\sum_{k=0}^{3}SD_{t-k}.
    $$
    
    For example, a single upward change of 10 contributes 2.5 to the upward average on four successive samples. Use the following coefficients for both paths, with the angle in radians:
    
    $$
    \theta=\frac{\sqrt{2}\,\pi}{P},\quad a=e^{-\theta},\quad
    c_2=2a\cos\theta,\quad c_3=-a^2,\quad c_1=\frac{1+c_2-c_3}{4}.
    $$
    
    For either average $A$, write $Y$ for its smoothed value. Set $Y_t=A_t$ at $t=0,1,2$. From index 3 onward, use
    
    $$
    \begin{aligned}
    Y_t={}&(1-c_1)A_t+(2c_1-c_2)A_{t-1}-(c_1+c_3)A_{t-2}\\
         &+c_2Y_{t-1}+c_3Y_{t-2}.
    \end{aligned}
    $$
    
    The first line uses **averages** and the second uses previous **outputs**. Retain both histories on each side, including the pass-through samples. Call the resulting outputs $U_t$ and $D_t$. [Appendix A](#appendix-a-cancellation-and-delay) derives the recurrence from the cancellation filter.
    
    ### Update or hold
    
    With $I_{-1}=0$ and $\varepsilon=0.01$, the displayed USI is
    
    $$
    I_t=\begin{cases}
    \dfrac{U_t-D_t}{U_t+D_t}, & U_t+D_t\ne0,\quad U_t>\varepsilon,\quad D_t>\varepsilon,\\[5pt]
    I_{t-1}, & \text{otherwise}.
    \end{cases}
    $$
    
    The nonzero-sum test is redundant for two finite strengths above the cutoff but is retained in the listing. A successful calculation has $|U_t-D_t|<U_t+D_t$, so the ratio lies strictly between −1 and +1 in exact arithmetic. Holding an earlier value preserves that property. No clipping is needed. On a fresh reading, $U_t/D_t=(1+I_t)/(1-I_t)$, which gives the three-to-one interpretation of +0.50.
    
    The first accepted observation yields zero and primes the indicator. A held output still advances the previous price, both averages and both filters. A missing `NaN` sample instead returns `NaN` without advancing any state. Infinite inputs and nonfinite arithmetic are invalid. Reset clears the histories and the stored reading. [Appendix C](#appendix-c-worked-startup) gives a numerical example.
    
    Equivalently, where the condition passes, the numerator is the filtered **signed change** and the denominator is the filtered **absolute change**. This follows from linearity before division. [Appendix B](#appendix-b-directional-movement-and-scale) derives the corresponding gate and explains why rescaling an input can change the result.
    
    ## Step response
    
    The synthetic charts label successive samples one minute apart for display only. Index zero is midnight on January 1, 2000. All experiments start with a reset and run continuously across each transition. The upper trace is the input; the lower pane uses the same −1 to +1 references and line styles as Figure 1.
    
    ### A jump with no prior declines
    
    ![A step from 100 to 110 leaves all three USI traces exactly at zero.](assets/s04.svg)
    
    *Figure 6. Samples 0–127 equal 100 and 128–383 equal 110. USI(14), USI(28) and USI(112) coincide.* [Interactive chart](assets/s04.html)
    
    The downward path receives only zeros, so $D_t=0$ at every sample. The upward path responds, but the display never refreshes. All 384 outputs are zero for each setting. A rising ramp from reset has the same problem. Price-tracking measures such as percentage overshoot or time to reach 90% of the new price are undefined for this comparison.
    
    ### The same jump with an active history
    
    Now alternate 99 and 100 for 512 observations, ending at 100. At index 512 jump to 110 and hold for 512 observations. The initial alternation gives both sides a recent history of movement; the three pre-jump readings are within $1.1\times10^{-8}$ of zero.
    
    ![The three readings rise at the same jump but stop at distinct positive levels while the price remains fixed.](assets/s05.svg)
    
    *Figure 7. Last 32 alternating samples and all 512 samples at 110. The jump at 08:32 is offset zero.* [Interactive chart](assets/s05.html)
    
    | Period | First reading at jump | Last refresh offset | Peak and final reading | Subsequent holds |
    |---:|---:|---:|---:|---:|
    | 14 | 0.4636 | 3 | 0.9787 | 508 |
    | 28 | 0.3033 | 5 | 0.9603 | 506 |
    | 112 | 0.0983 | 19 | 0.8985 | 492 |
    
    For USI(28), $D_t$ falls from 0.0342 at offset 5 to −0.0178 at offset 6. The line stops moving because the filtered decline has become too small, not because the upward filter has settled. Neither side receives another nonzero change. Their responses decay toward zero while the last accepted ratio remains on display.
    
    ![Downward strength drops below the cutoff at offset six; both strengths decay but USI stays at its offset-five reading.](assets/gate-persistence.svg)
    
    *Figure 8. Detail of Figure 7 for period 28. The upper dotted reference is 0.01 in price units. Shading starts at the first failed update after the jump.*
    
    ### When the price reverses
    
    Replace the jump with 256 increments of +0.25 and then 256 of −0.25 after the same alternating history. Price peaks at 164 at index 767. Index 768 is the first lower sample, not the high itself.
    
    ![The index holds across much of each ramp and refreshes briefly around the change in direction.](assets/s06.svg)
    
    *Figure 9. Last 544 samples of the reversal experiment. The first decline occurs at 12:48.* [Interactive chart](assets/s06.html)
    
    Counting that decline as offset zero, the first refresh occurs at offsets 0, 1 and 2 for periods 14, 28 and 112. The first negative readings follow at offsets 3, 3 and 9. At the end of the decline the displays still read −0.5699, −0.7241 and −0.8983. Even the two settings that cross together retain different estimates of strength.
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/references.bib
    @article{ehlers2022improvedRSI,
      author  = {Ehlers, John F.},
      title   = {(Yet Another) Improved {RSI}},
      journal = {Technical Analysis of Stocks \& Commodities},
      year    = {2022},
      month   = jan,
      volume  = {40},
      number  = {1},
      pages   = {26--28},
      url     = {https://store.traders.com/stcov402yani.html},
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
      url     = {https://store.traders.com/stcov428ulsm.html},
      urldate = {2026-12-31}
    }
    
    @article{ehlers2024usi,
      author  = {Ehlers, John F.},
      title   = {Ultimate Strength Index ({USI})},
      journal = {Technical Analysis of Stocks \& Commodities},
      year    = {2024},
      month   = nov,
      volume  = {42},
      number  = {11},
      pages   = {8--12},
      url     = {https://store.traders.com/stcov428ulst.html},
      urldate = {2026-12-31}
    }
    
    @article{tradersTips2024nov,
      author  = {{Technical Analysis, Inc.}},
      title   = {Traders' Tips},
      journal = {Technical Analysis of Stocks \& Commodities},
      year    = {2024},
      month   = nov,
      volume  = {42},
      number  = {11},
      pages   = {46--52},
      url     = {https://store.traders.com/stcov424trti8.html},
      urldate = {2026-12-31},
      note    = {November issue and accompanying platform listings for the Ultimate Strength Index}
    }
    
    @book{Wilder1978NewConcepts,
      author    = {Wilder, Jr., J. Welles},
      title     = {New Concepts in Technical Trading Systems},
      publisher = {Trend Research},
      year      = {1978},
      url       = {https://books.google.com/books/about/New_Concepts_in_Technical_Trading_System.html?id=WesJAQAAMAAJ},
      urldate   = {2026-12-31}
    }

## Assistant

The market and step sections are written. I’ll add the frequency results, derivations and reproduction instructions.

## Activity

    file changes: Completed · 1 changes
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/readme.md
    @@ -189 +189,179 @@
     Counting that decline as offset zero, the first refresh occurs at offsets 0, 1 and 2 for periods 14, 28 and 112. The first negative readings follow at offsets 3, 3 and 9. At the end of the decline the displays still read −0.5699, −0.7241 and −0.8983. Even the two settings that cross together retain different estimates of strength.
    +
    +## Frequency response
    +
    +### What one strength path passes
    +
    +After startup, each path from raw strength to filtered strength is a fixed linear filter. A sinusoidal component at frequency $f$ cycles per sample emerges with its amplitude multiplied by the magnitude of the filter response. A magnitude of one preserves the amplitude; a magnitude above one amplifies it. This statement applies to a component of **strength**, not directly to the price waveform.
    +
    +![The smoother has a peak above unity. Including the four-sample mean reduces that peak and introduces a null at one quarter cycle per sample.](assets/strength-path-response.svg)
    +
    +*Figure 10. Magnitude versus frequency for each Ultimate Smoother alone and with preprocessing. The dotted curve below is the four-sample mean alone. The horizontal scale doubles in frequency at each tick.*
    +
    +Four equally spaced samples of a four-sample sinusoid add to zero. The preliminary mean therefore cancels that component at $f=1/4$, whatever the smoother period. It also cancels alternating signs at $f=1/2$. On the plotted grid the combined paths reach peak magnitudes of 1.183, 1.247 and 1.270 for periods 14, 28 and 112. A filter that can amplify some components need not keep a nonnegative input nonnegative.
    +
    +![The longer smoother has a higher group-delay peak at a lower frequency. Adding the four-sample mean shifts all three curves up by 1.5 samples.](assets/strength-path-delay.svg)
    +
    +*Figure 11. Group delay of the linear stages, in samples, from 1/1024 to 1/8 cycle per sample. The plot stops before the first zero of the mean, where phase is undefined.*
    +
    +Group delay describes the delay of a narrow band of neighboring frequencies. The smoother alone approaches zero delay at very low frequencies, but the preliminary mean adds 1.5 samples. The combined period-112 path reaches nearly 20 samples of group delay on this grid. Neither number predicts when USI will next cross zero. The change of sign, division and hold rule prevent a single linear response from describing the complete oscillator.
    +
    +### Response to specified periodic prices
    +
    +The next five studies apply a noiseless price waveform
    +
    +$$
    +x_t=100+A\sin(2\pi t/T),\qquad 0\le t<2048.
    +$$
    +
    +Here $T$ is the **input cycle length**, distinct from the smoother period $P$. Each trial repeats one sampled cycle and starts at 100 with positive slope. Measurements use the last 1,024 samples, always whole cycles. Across the trials, readings one cycle apart in this half differ by less than $2\times10^{-14}$. Repeating a constant held value also passes this test, so the refresh count is essential.
    +
    +![With an eight-sample price cycle, all settings refresh continuously but the longest period produces the smallest oscillation.](assets/s07.svg)
    +
    +*Figure 12. Period 8, amplitude 2. The last eight cycles are shown.* [Interactive chart](assets/s07.html)
    +
    +At $T=8$ both sides contribute often enough for every reading to refresh. Increasing $P$ from 14 to 112 reduces the peak-to-peak range from 1.5065 to 0.1916. Slowing the price cycle produces a different ordering.
    +
    +![At period 32, USI(14) resembles a square wave, USI(28) has long plateaus and USI(112) changes continuously.](assets/s08.svg)
    +
    +*Figure 13. Period 32, amplitude 2. The last four cycles are shown.* [Interactive chart](assets/s08.html)
    +
    +USI(14) refreshes only at cycle indices 10 and 26. At index 10, two observations after the price peak, the reading jumps **up** to +0.5781. At index 26, two observations after the trough, it jumps **down** to −0.5781. The newly admitted ratio still favors the preceding move. In contrast, USI(112) refreshes on every observation and has the largest range of the three. A shorter smoother has not produced a more current display.
    +
    +![At period 128, the shorter two settings remain at zero; the longest holds alternating positive and negative levels.](assets/s09.svg)
    +
    +*Figure 14. Period 128, amplitude 2. The last two cycles are shown. The 14 and 28 traces coincide at zero.* [Interactive chart](assets/s09.html)
    +
    +Slowing the cycle at fixed amplitude reduces each price increment and separates the runs of gains and losses. At $T=128$ neither shorter setting passes the gate even once in the full trial. Period 112 admits just four updates per cycle in the measurement window.
    +
    +| $T$ | $A$ | $P$ | Peak-to-peak USI | Refreshes per cycle | Longest hold, samples | Crossing offset, samples |
    +|---:|---:|---:|---:|---:|---:|---:|
    +| 8 | 2 | 14 | 1.5065 | 8 | 0 | 4 |
    +| 8 | 2 | 28 | 0.7643 | 8 | 0 | 4 |
    +| 8 | 2 | 112 | 0.1916 | 8 | 0 | 4 |
    +| 32 | 2 | 14 | 1.1562 | 2 | 15 | 18 |
    +| 32 | 2 | 28 | 0.7898 | 4 | 14 | 5 |
    +| 32 | 2 | 112 | 1.2408 | 32 | 0 | 9 |
    +| 128 | 2 | 14, 28 | 0 | 0 | 1,024 | — |
    +| 128 | 2 | 112 | 0.4422 | 4 | 62 | 13 |
    +
    +Offsets count forward from a price peak to a downward crossing, or from a trough to an upward crossing, modulo one cycle. Both directions give the same offset here. An offset of 18 on a 32-sample cycle means the opposite extremum has already passed. It is a timing observation, not a phase-delay estimate. A dash means no crossing; 1,024 is the measurement horizon, not a bound on how long a hold can last.
    +
    +### Changing amplitude without changing period
    +
    +![Doubling price amplitude leaves the three USI traces visually unchanged from the period-32 baseline.](assets/s10.svg)
    +
    +*Figure 15. Period 32, amplitude 4. Compare the final four cycles with Figure 13.* [Interactive chart](assets/s10.html)
    +
    +Doubling the amplitude from 2 to 4 leaves the measured refresh patterns unchanged. Across all three settings, the largest pointwise USI difference in the measurement window is less than $1.1\times10^{-14}$. The same cancellation of scale does not hold for an arbitrarily small input.
    +
    +![The price still oscillates around 100 at amplitude 0.05, but all three USI traces stay at zero.](assets/s11.svg)
    +
    +*Figure 16. Period 32, amplitude 0.05. All three readings coincide at zero over the final four cycles.* [Interactive chart](assets/s11.html)
    +
    +With amplitude 0.05, all three settings record zero refreshes, zero range and no crossing in the last 1,024 observations. The largest possible one-step change is $2A\sin(\pi/T)\approx0.00980$. That alone does not prove the result because the smoother can amplify components. The measured filtered strengths establish that the two tests never pass together.
    +
    +## Interpretation and limitations
    +
    +A sign change tells when the **displayed** balance changed sides. Its absence can mean that the same side continues to dominate or that a new comparison is unavailable. Neither the current price nor the oscillator line alone distinguishes those cases. Inspecting both filtered strengths, or reconstructing them from the same history, does.
    +
    +The ANT example shows fewer crossings at the longer period. The periodic experiments show why this does not establish a universal ordering of responsiveness. The longer filter sometimes preserves enough of the weaker side to allow a fresh calculation when the shorter filters cannot. Period selection changes both the filtered values and the occasions on which they can be compared.
    +
    +Price denomination and sampling interval matter. Quoting the same path in cents rather than dollars changes the meaning of 0.01. Sampling less often changes the sequence of differences, including which rises and declines cancel within a sample. A comparison across instruments should establish comparable input units, histories and refresh rates before interpreting equal index values as equal evidence. A trading rule would additionally require a specified execution time, costs and out-of-sample evaluation. The crossing counts here measure none of those.
    +
    +## References
    +
    +[BibTeX](references.bib)
    +
    +Ehlers, J. F. (2022, January). (Yet another) improved RSI. *Technical Analysis of Stocks & Commodities, 40*(1), 26–28. [Publisher record](https://store.traders.com/stcov402yani.html)
    +
    +Ehlers, J. F. (2024a, April). The ultimate smoother. *Technical Analysis of Stocks & Commodities, 42*(4), 8–15. [Publisher record](https://store.traders.com/stcov428ulsm.html)
    +
    +Ehlers, J. F. (2024b, November). Ultimate strength index (USI). *Technical Analysis of Stocks & Commodities, 42*(11), 8–12. [Publisher record](https://store.traders.com/stcov428ulst.html)
    +
    +Technical Analysis, Inc. (2024, November). Traders’ tips. *Technical Analysis of Stocks & Commodities, 42*(11), 46–52. [Publisher record](https://store.traders.com/stcov424trti8.html)
    +
    +Wilder, J. W., Jr. (1978). *New concepts in technical trading systems*. Trend Research. [Book record](https://books.google.com/books/about/New_Concepts_in_Technical_Trading_System.html?id=WesJAQAAMAAJ)
    +
    +## Appendix A. Cancellation and delay
    +
    +Let $q=z^{-1}$ denote a one-sample delay. For the steady-state linear path, subtract the two-pole high-pass response from the unchanged input (Ehlers, 2024a):
    +
    +$$
    +\begin{aligned}
    +H_{\rm US}(q)&=1-\frac{c_1(1-q)^2}{1-c_2q-c_3q^2}\\
    +&=\frac{(1-c_1)+(2c_1-c_2)q-(c_1+c_3)q^2}{1-c_2q-c_3q^2}.
    +\end{aligned}
    +$$
    +
    +Multiplying the output by the denominator and moving its delayed terms to the right gives [the two-filter recurrence](#the-two-filters). The poles in the $z$ plane are $ae^{\pm i\theta}$. Since $0<a<1$, past disturbances decay. This transfer function does not prescribe the first three pass-through samples.
    +
    +At $q=1$ the subtracted term vanishes. At $q=-1$ it equals one because $4c_1=1+c_2-c_3$. Thus the smoother passes a constant and rejects an alternation. With $q=e^{-i\omega}$ and $\omega=2\pi f$, the subtracted term vanishes quadratically as $\omega$ approaches zero. The limiting phase slope, and hence the smoother’s limiting group delay, is zero.
    +
    +The preliminary average factors into two pairs:
    +
    +$$
    +H_4(q)=\frac{(1+q)(1+q^2)}{4}
    +=e^{-3i\omega/2}\cos(\omega/2)\cos\omega,\qquad H_{\rm path}=H_4H_{\rm US}.
    +$$
    +
    +Between zeros the real cosine factors have constant sign. The phase of the mean therefore has slope $-3/2$. Group delay $-d\arg H/d\omega$ adds under multiplication, giving the 1.5-sample difference in Figure 11. The figures sample 128 points per octave and estimate the smoother’s phase derivative from the phase of the ratio at $f\pm10^{-7}$ cycles per sample, divided by the angular frequency separation with a minus sign.
    +
    +## Appendix B. Directional movement and scale
    +
    +Let $\mathcal F$ include the four-sample mean, smoother and their common linear initialization. The two identities $SU-SD=\Delta$ and $SU+SD=|\Delta|$ imply
    +
    +$$
    +N_t=\mathcal F(\Delta)_t=U_t-D_t,\qquad
    +M_t=\mathcal F(|\Delta|)_t=U_t+D_t.
    +$$
    +
    +Recover the two strengths as $(M_t+N_t)/2$ and $(M_t-N_t)/2$. The smaller is $(M_t-|N_t|)/2$. Consequently the [refresh condition](#update-or-hold) in exact arithmetic is
    +
    +$$
    +M_t>|N_t|+2\varepsilon.
    +$$
    +
    +Only then is $I_t=N_t/M_t$. For a translated and positively rescaled input $x'_t=b+s x_t$, both $M_t$ and $N_t$ acquire the factor $s$. The ratio cancels it, but the condition becomes $M_t>|N_t|+2\varepsilon/s$. This is the source of the contrast between Figures 15 and 16. For numerical reproduction, evaluate the two original strength paths directly: near equality, rearranged floating-point expressions can select different branches.
    +
    +## Appendix C. Worked startup
    +
    +For $P=14$, the coefficients $(c_1,c_2,c_3)$ are approximately $(0.72838446,1.38344207,-0.53009578)$. The following sequence uses full precision internally. The first row establishes the baseline; the fourth is the first recursive update.
    +
    +| Index | Price | $SU$ | $SD$ | $A^u$ | $A^d$ | $U$ | $D$ | USI |
    +|---:|---:|---:|---:|---:|---:|---:|---:|---:|
    +| 0 | 100 | 0 | 0 | 0 | 0 | 0 | 0 | 0 (held) |
    +| 1 | 102 | 2 | 0 | 0.50 | 0 | 0.50 | 0 | 0 (held) |
    +| 2 | 101 | 0 | 1 | 0.50 | 0.25 | 0.50 | 0.25 | 0.333333 |
    +| 3 | 103 | 2 | 0 | 1.00 | 0.25 | 0.635808 | 0.432096 | 0.190758 |
    +
    +At index 2, the ratio is $(0.50-0.25)/(0.50+0.25)=1/3$. At index 3, the downward average stays at 0.25 while its filtered value rises. The index falls even though the price rises. This is an effect of the [recursive histories](#the-two-filters).
    +
    +The strict boundary can be tested before recursion. From reset, prices $(0,0.04,-0.04)$ give strengths $(0.01,0.02)$ at index 2. The output holds at zero. Prices $(0,0.0404,-0.0396)$ instead give $(0.0101,0.02)$ and a fresh reading of approximately −0.328904.
    +
    +## Appendix D. Published and platform variants
    +
    +The November listings differ even where they share the same indicator name (Ehlers, 2024b; Technical Analysis, Inc., 2024, accompanying platform code).
    +
    +| Listing | Distinguishing choices |
    +|---|---|
    +| Article and TradeStation | Length 14; four-sample averages; strict 0.01 tests and previous-value retention. The exponent uses 1.414 and 3.14159, while the cosine takes degrees. Recursion starts at one-based `CurrentBar` 4. |
    +| TradingView, PineCoders | The input control starts at 28. The threshold is the instrument’s minimum tick. The smoother switches to recursion at zero-based index 4. |
    +| NinjaTrader | Skips the first price, uses an initially partial-window mean and starts the smoother recurrence at zero-based index 4. Retains the strict 0.01 tests. |
    +| zpano, plotted here | Uses full-precision square root and pi, zero-filled strength histories, a fixed divisor of four and recursion from zero-based index 3. The first input is a baseline, not a change from price zero. |
    +
    +The explicit seed makes a standalone record reproducible; it does not reconstruct any chart platform’s undisclosed prehistory. Identical period labels do not guarantee identical readings.
    +
    +## Appendix E. Reproducing the figures
    +
    +From the repository root, with Go, Python 3.10+, Node.js and a locally resolvable Playwright installation with Chromium:
    +
    +```bash
    +(cd go && go build ./cmd/istudy)
    +cd notes/indicators/john-ehlers/ultimate-strength-index
    +bash assets/run.sh --svg
    +```
    +
    +Omit `--svg` to rebuild the HTML, numerical checks and original diagrams without a browser. The [runner](assets/run.sh) regenerates the scalar CSVs from [the exact recipes](assets/inputs.py), runs the numbered study settings, then invokes [the independent calculations](assets/analysis.py) and [diagram generator](assets/figures.py). The second line in `s03` is shifted by the runner after calculation, leaving the first two exported points unavailable. Running that settings file alone does not apply the shift.
    +
    +The checker replays the full price histories, compares the saved chart values and timestamps, and measures the gates independently of the plotted line. For the RSIH control it weights the latest 14 changes, newest first, by $1-\cos(2\pi k/15)$ for $k=1,\ldots,14$, then divides the signed weighted sum by the absolute-movement weighted sum, retaining the prior reading if the latter is zero (Ehlers, 2022). The interactive files contain the chart data and viewer; the CSVs and scripts are needed for regeneration, not viewing.

## Assistant

I’ll rebuild from the entry directory and check links, equations, citations and rendered figures.

## Activity

    $ NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules bash assets/run.sh --svg >/tmp/usi-render.log 2>&1 && tail -11 /tmp/usi-render.log
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s02.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s03.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s04.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s05.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s06.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s07.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s08.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s09.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s10.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-strength-index/assets/s11.svg
    ✓ • 5.36s

## Activity

    $ git diff --check; git status --short; cd notes/indicators/john-ehlers/ultimate-strength-index && python3 -B - <<'PY'
        from pathlib import Path
        import re, json, xml.etree.ElementTree as xml
        text=Path('readme.md').read_text(); bib=Path('references.bib').read_text()
        anchors={re.sub('[^a-z0-9 -]','',title.lower()).replace(' ','-') for title in re.findall(r'^#+ (.+)$',text,re.M)}
        links=re.findall(r'\]\(([^)]+)\)',text)
        for target in links:
         if target.startswith('https:'):assert target in bib
         elif target.startswith('#'): assert target[1:] in anchors,target
         else:assert Path(target).is_file(),target
        assert re.findall(r'\*Figure (\d+)\.',text)==list(map(str,range(1,17)))
        for svg in Path('assets').glob('*.svg'):
         assert str(svg) in links
         xml.parse(svg)
        for settings in Path('assets').glob('*.json'):
         data=json.loads(settings.read_text());assert (settings.parent/data.get('include','.')).exists()
         if 'file' in data.get('data',{}):assert (settings.parent/data['data']['file']).exists()
         if re.fullmatch('s[0-9]+',settings.stem):assert str(settings.with_suffix('.html')) in links and settings.with_suffix('.svg').exists()
        records=re.split(r'(?=^@)',bib,flags=re.M)[1:];assert len(records)==len(set(re.findall('@\\w+\\{(\\w+),',bib)))==5
        for record in records:
         assert record.count('{')==record.count('}') and all(field in record for field in ['author','title','year','url']); assert re.search(r'url\s*=\s*\{(.+)\}',record)[1] in links
        print('Checked',len(links),'links,',len(records),'bibliography records, all charts and SVG references')
        PY
        node <<'JS'
        const katex=require('/home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/katex');const text=require('fs').readFileSync('readme.md','utf8');const matches=[...text.matchAll(/(\$\$?)([\s\S]*?)\1/g)];for(const [,delimiter,tex] of matches) katex.renderToString(tex,{displayMode:delimiter==='$$',throwOnError:true});console.log(matches.length,'KaTeX expressions rendered');
        JS
        rg -n ' +$|\t' readme.md references.bib assets/*.{py,sh,json} | head; git ls-files --others --exclude-standard | wc -l; rg -n '(/home/dev|/tmp/|file://)' assets/*.html -m1 | cut -c1-155 | head
    ?? notes/indicators/john-ehlers/ultimate-strength-index/
    Checked 45 links, 5 bibliography records, all charts and SVG references
    88 KaTeX expressions rendered
    53
    ✓ • 173ms

## Reasoning

I'm considering if there's a risk of overengineering with the remaining issues. It’s essential to find a balance that meets the user's needs without adding unnecessary complexity. Let's see!

## Activity

    Viewed image /tmp/usi-s08.svg.png

## Assistant

Implemented the **Ultimate Strength Index (USI)** encyclopedia entry in `notes/indicators/john-ehlers/ultimate-strength-index/readme.md`.

- Complete mathematical derivation, history, applications, limitations and five appendices.
- 11 interactive HTML studies with matching SVG charts.
- 5 original explanatory SVG diagrams.
- APA 7 references, BibTeX and reproducible generation scripts.

**Validation passed:** All five language implementations passed their targeted tests. Across 3,024 reference values per language, the maximum cross-language discrepancy was `4.0e-15`. All 16 figures, 88 mathematical expressions and article links were checked.

The original research description and library implementations remain unchanged.
