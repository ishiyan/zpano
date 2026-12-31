# Codex conversation

## User

Read `notes/indicators/shared/skills/indicator-description/SKILL.md` and plan entriy on the following Ehlers' indicator:
Ultimate Bands using `readme/indicators/john-ehlers/ultimate-bands/description.md`, write output to `notes/indicators/john-ehlers/ultimate-bands/`.

## Assistant

I’ll read the skill and Ultimate Bands description, then check nearby entries for the expected format.

## Activity

    $ ls -la notes/indicators/john-ehlers/ultimate-bands/; ls notes/indicators/john-ehlers/; ls notes/indicators/shared/skills/indicator-description; wc -l notes/indicators/shared/skills/indicator-description/SKILL.md readme/indicators/john-ehlers/ultimate-bands/description.md; ls readme/indicators/john-ehlers/ultimate-bands/
    ls: cannot access 'notes/indicators/john-ehlers/ultimate-bands/': No such file or directory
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
    ultimate-smoother
    SKILL.md
    examples
    recipes
    references
    scripts
    templates
       39 notes/indicators/shared/skills/indicator-description/SKILL.md
      511 readme/indicators/john-ehlers/ultimate-bands/description.md
      550 total
    description.md
    ✓ • 0ms

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/SKILL.md; rg --files notes/indicators/shared/skills/indicator-description notes/indicators/john-ehlers/ultimate-smoother; rg --files --hidden notes readme -g AGENTS.md; git status --short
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
    notes/indicators/john-ehlers/ultimate-smoother/references.bib
    notes/indicators/john-ehlers/ultimate-smoother/readme.md
    notes/indicators/shared/skills/indicator-description/scripts/generate-synthetic.cjs
    notes/indicators/shared/skills/indicator-description/scripts/export-svg.cjs
    notes/indicators/john-ehlers/ultimate-smoother/assets/step-up.json
    notes/indicators/john-ehlers/ultimate-smoother/assets/s01.html
    notes/indicators/john-ehlers/ultimate-smoother/assets/fr02.html
    notes/indicators/john-ehlers/ultimate-smoother/assets/s04.html
    notes/indicators/john-ehlers/ultimate-smoother/assets/fr01.html
    notes/indicators/john-ehlers/ultimate-smoother/assets/s05.html
    notes/indicators/john-ehlers/ultimate-smoother/assets/s02.svg
    notes/indicators/john-ehlers/ultimate-smoother/assets/s05.svg
    notes/indicators/john-ehlers/ultimate-smoother/assets/s03.json
    notes/indicators/john-ehlers/ultimate-smoother/assets/fr01.json
    notes/indicators/john-ehlers/ultimate-smoother/assets/fr02.svg
    notes/indicators/john-ehlers/ultimate-smoother/assets/s05.json
    notes/indicators/john-ehlers/ultimate-smoother/assets/s04.svg
    notes/indicators/john-ehlers/ultimate-smoother/assets/ramp-reversal.json
    notes/indicators/john-ehlers/ultimate-smoother/assets/run.sh
    notes/indicators/john-ehlers/ultimate-smoother/assets/s02.json
    notes/indicators/john-ehlers/ultimate-smoother/assets/s02.html
    notes/indicators/john-ehlers/ultimate-smoother/assets/s03.svg
    notes/indicators/john-ehlers/ultimate-smoother/assets/s01.json
    notes/indicators/john-ehlers/ultimate-smoother/assets/s01.svg
    notes/indicators/john-ehlers/ultimate-smoother/assets/s03.html
    notes/indicators/john-ehlers/ultimate-smoother/assets/fr02.json
    notes/indicators/john-ehlers/ultimate-smoother/assets/fr01.svg
    notes/indicators/john-ehlers/ultimate-smoother/assets/highpass-cancellation.svg
    notes/indicators/john-ehlers/ultimate-smoother/assets/response.go
    notes/indicators/john-ehlers/ultimate-smoother/assets/s04.json
    notes/indicators/shared/skills/indicator-description/SKILL.md
    notes/indicators/john-ehlers/ultimate-smoother/assets/step-up.csv
    notes/indicators/john-ehlers/ultimate-smoother/assets/pole-zero-diagram.svg
    notes/indicators/john-ehlers/ultimate-smoother/assets/ramp-reversal.csv
    notes/indicators/shared/skills/indicator-description/examples/periodogram-plan.md
    notes/indicators/shared/skills/indicator-description/examples/moving-average-plan.md
    notes/indicators/shared/skills/indicator-description/examples/writing-examples.md
    notes/indicators/shared/skills/indicator-description/examples/oscillator-plan.md
    notes/indicators/shared/skills/indicator-description/references/synthetic-data.md
    notes/indicators/shared/skills/indicator-description/recipes/three-sinusoids.json
    notes/indicators/shared/skills/indicator-description/references/step-response.md
    notes/indicators/shared/skills/indicator-description/templates/references.bib
    notes/indicators/shared/skills/indicator-description/references/quality-review.md
    notes/indicators/shared/skills/indicator-description/references/writing-style.md
    notes/indicators/shared/skills/indicator-description/recipes/linear-period-sweep.json
    notes/indicators/shared/skills/indicator-description/recipes/step-up.json
    notes/indicators/shared/skills/indicator-description/templates/description.md
    notes/indicators/shared/skills/indicator-description/templates/run.sh
    notes/indicators/shared/skills/indicator-description/templates/study.json
    notes/indicators/shared/skills/indicator-description/templates/description-plan.md
    notes/indicators/shared/skills/indicator-description/templates/frequency-response.json
    notes/indicators/shared/skills/indicator-description/templates/step-response.json
    notes/indicators/shared/skills/indicator-description/references/research.md
    notes/indicators/shared/skills/indicator-description/references/bibliography.md
    notes/indicators/shared/skills/indicator-description/references/mathematics.md
    notes/indicators/shared/skills/indicator-description/references/description-structure.md
    notes/indicators/shared/skills/indicator-description/references/indicator-study.md
    notes/indicators/shared/skills/indicator-description/references/frequency-response.md
    notes/indicators/shared/skills/indicator-description/references/illustration-planning.md
    ✓ • 0ms

## Activity

    $ cd notes/indicators/shared/skills/indicator-description && cat templates/description-plan.md references/{research,bibliography,description-structure,writing-style,mathematics,illustration-planning}.md examples/{moving-average,oscillator}-plan.md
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

    $ cat notes/indicators/shared/skills/indicator-description/references/bibliography.md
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

    $ cat notes/indicators/shared/skills/indicator-description/references/{writing-style,mathematics,illustration-planning}.md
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

    $ cat notes/indicators/shared/skills/indicator-description/references/mathematics.md; head -15 notes/indicators/shared/skills/indicator-description/references/illustration-planning.md; cat notes/indicators/shared/skills/indicator-description/templates/study.json; cat notes/indicators/shared/skills/indicator-description/recipes/step-up.json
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
        "entityKind": "scalar",
        "generatorKind": "step",
        "sampleCount": 384,
        "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        "step": { "value1": 100, "length1": 128, "value2": 110, "length2": 256 }
    }
    ✓ • 0ms

## Activity

    $ sed -n '1,185p' readme/indicators/john-ehlers/ultimate-bands/description.md
    # Ultimate Bands: research prototype master reference
    
    This standalone, standard-library-only Python master processes one close at a time. It returns the UltimateSmoother center, the historical residual RMS called SD in the article, and both band boundaries. The center is available immediately; the other fields require a full residual window.
    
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
    
    ✓ • 0ms

## Activity

    $ sed -n '27,100p;186,270p' readme/indicators/john-ehlers/ultimate-bands/description.md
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
    ✓ • 0ms

## Activity

    $ sed -n '271,411p' readme/indicators/john-ehlers/ultimate-bands/description.md
    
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
    
    ## 7. Ultimate Bands configuration and streaming contract
    
    | Parameter | Source name / shortcut | Default | Accepted values | Meaning |
    |---|---|---:|---|---|
    | `length` | `Length` / `L` | 20 | Integer at least 1 | Both close-smoother critical period and residual-square window count. |
    | `num_sds` | `NumSDs` / `M` | 1.0 | Finite real number at least 0 | Multiplier of the source's residual RMS. |
    
    Length must be an actual integer; `20.0`, `10.5`, and booleans are rejected rather than rounded or truncated. Unlike the standalone smoother, Bands uses the same Length in an inclusive historical loop, so a fractional value would have ambiguous window semantics. No sample-count or multiplier upper cap is imposed. Period 1 is an algebraic boundary case below the two-bar Nyquist wavelength. Configure once at construction; use a new instance to change the window or multiplier.
    
    ```python
    indicator = UltimateBands(length=20, num_sds=1)
    result = indicator.update(91.5)
    # BandsResult(center=91.5, standard_deviation=NaN, upper=NaN, lower=NaN)
    ```
    
    `update(close)` returns a named tuple with fields `center`, `standard_deviation`, `upper`, and `lower`. `standard_deviation` is named after the source's `SD` and means the RMS with conditional zero-sum retention in Section 6, not centered standard deviation. All finite binary64-compatible closes are supported; zero and negative values are valid. NaN and infinity are rejected before the smoother or residual ring is updated. `reset()` clears the smoother history, squared-residual ring and persistent SD value.
    
    ### 7.1 Priming and unavailable chart history
    
    The source assumes historical `Close[count]` and `Smooth[count]` can be accessed, but no preceding chart data is supplied for the 252-value reference. The standalone master publishes a band only after a **full $N$-residual window** exists. Missing historical residuals are not synthesized, padded with zeros, or replaced by a partial-window mean.
    
    At $t=0,1,2$, the underlying smoother outputs the price unchanged; its actual residuals are therefore zero and count as valid window observations. For $0\leq t<N-1$, the center is valid but SD and both bounds are **NaN**. At $t=N-1$, the first complete sum is calculated. Subsequently every bar evicts the oldest square and includes the newest. Thus `warmup_bars=N-1` refers to SD and the bounds, while `center` has no NaN prefix. `is_primed` becomes true when that first window is complete.
    
    For Length 1, all fields are valid from the first sample, and SD initially remains zero. For Length 3, the first complete residual window consists of the three startup zeros. For Length 252 on the supplied 252 closes, only index 251 has a primed SD and boundary pair. A zero multiplier does not bypass the window requirement: bounds remain NaN until the window is available, then collapse onto the center.
    
    The persistent internal SD starts at zero. Returning NaN before priming does not assign NaN to that persistent variable. Once primed, preserve `If Sum <> 0` precisely: a later zero-sum window retains prior SD. This differs from ideal unconditional RMS when the prior value was nonzero, but it is the behavior of the article and matching TradeStation code.
    
    ### 7.2 Ring-buffer calculation and arithmetic order
    
    Store squared residuals in a circular array of capacity $N$, filling it incrementally. Let `next` be the next slot to overwrite after insertion. The newest square is at
    
    $$i_k=(\mathrm{next}-1-k)\bmod N,\qquad k=0,\ldots,N-1.$$
    
    The source uses left-to-right sequential addition starting with the newest residual. Recompute that full sum every bar, with no compensated summation or rolling-total update. A running sum is faster but can change binary64 results and accumulate drift. The master deliberately takes $O(N)$ time per update and $O(N)$ persistent memory to preserve the direct research recurrence.
    
    Python modulo returns a nonnegative index. Ports using unsigned indices or a remainder operator with negative results should avoid underflow by computing `(next + N - 1 - k) % N`, or by decrementing and wrapping at zero. Growing storage during warmup avoids allocating an arbitrarily large requested window before observing prices.
    
    ```mermaid
    flowchart TD
        A[Observe one close] --> B{Close is finite?}
        B -- No --> E[Reject without advancing state]
        B -- Yes --> M[Update UltimateSmoother once\nFirst three centers equal close]
        M --> R[Compute close minus same-bar center\nMultiply residual by itself]
        R --> I[Insert square into ring\nAdvance next write index]
        I --> P{N residuals available?}
        P -- No --> NA[Return valid center and NaN for SD and both bounds]
        P -- Yes --> S[Sum exactly N squares newest first]
        S --> Z{Sum is nonzero?}
        Z -- Yes --> SD[SD equals square root of Sum divided by N]
        Z -- No --> KEEP[Retain previous persistent SD]
        SD --> W[Displacement equals NumSDs times SD]
        KEEP --> W
        W --> U[Upper equals center plus displacement\nLower equals center minus displacement]
        U --> O[Return center, SD, upper, lower]
    ```
    
    The squared residual is analogous to instantaneous tracking-error energy. Averaging that quantity and taking a square root returns a price-scale measure, much like RMS measurement of an electrical signal. This is a statistical width around the cancellation-filter center, not a second physical filter or a forecast. The rectangular residual window can introduce width delay even though the center has low limiting delay at zero frequency.
    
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
    
    The user confirmed all **12 cases** before generation. This is below the limit of 64 parameter combinations. Each case starts a fresh instance and consumes 252 chronological closes.
    
    | Array stem | Length | NumSDs | What it tests |
    |---|---:|---:|---|
    | `EXPECTED_L20_M1` | 20 | 1 | Article default: twenty-bar historical residual RMS with unit width. |
    | `EXPECTED_L1_M1` | 1 | 1 | Minimum window: one residual, immediate priming, and zero-sum SD retention. |
    | `EXPECTED_L2_M1` | 2 | 1 | Two-bar window: newest-first residual summation and short warmup. |
    | `EXPECTED_L3_M1` | 3 | 1 | Three-bar window: first full window consists of pass-through residuals. |
    | `EXPECTED_L5_M1` | 5 | 1 | Short window: eviction of startup zeros and rapid residual-width response. |
    | `EXPECTED_L8_M1` | 8 | 1 | Intermediate short window: residual ring-buffer wraparound. |
    | `EXPECTED_L40_M1` | 40 | 1 | Long window: historical residuals paired with their own smoothed prices. |
    | `EXPECTED_L60_M1` | 60 | 1 | Longer window: extended warmup and slower RMS width changes. |
    | `EXPECTED_L252_M1` | 252 | 1 | Full-record window: only the final band pair is primed. |
    | `EXPECTED_L20_M0` | 20 | 0 | Zero multiplier: primed bands collapse to the center but keep window warmup. |
    | `EXPECTED_L20_M0_5` | 20 | 0.5 | Fractional multiplier: half-width without changing residual RMS. |
    | `EXPECTED_L20_M2` | 20 | 2 | Double multiplier: doubled band displacement without changing residual RMS. |
    
    Every stem has four scalar arrays: `CENTER`, `SD`, `UPPER`, `LOWER`. The suffix distinguishes the result field without introducing another parameter combination. For example, `EXPECTED_L20_M1_UPPER` is the upper boundary for the default case. Decimal points in parameter tokens become underscores.
    
    There are **48 arrays of 252 values per language**. Each center array is entirely finite. SD, upper and lower arrays have exactly `length-1` leading NaNs, followed by finite values.
    ✓ • 0ms

## Activity

    $ sed -n '336,368p;412,$p' readme/indicators/john-ehlers/ultimate-bands/description.md; rg --files ts/indicators go/indicators py/indicators zig/src/indicators rs/src/indicators | rg -i 'ultimate.?bands'; ls -d readme/indicators/tasc/2024-0{4,5}* ../znote*/inputs/john-ehlers/prepared-for-conversion/ultimate-bands; cat notes/indicators/shared/data/ant-settings.json
    
    At $t=0,1,2$, the underlying smoother outputs the price unchanged; its actual residuals are therefore zero and count as valid window observations. For $0\leq t<N-1$, the center is valid but SD and both bounds are **NaN**. At $t=N-1$, the first complete sum is calculated. Subsequently every bar evicts the oldest square and includes the newest. Thus `warmup_bars=N-1` refers to SD and the bounds, while `center` has no NaN prefix. `is_primed` becomes true when that first window is complete.
    
    For Length 1, all fields are valid from the first sample, and SD initially remains zero. For Length 3, the first complete residual window consists of the three startup zeros. For Length 252 on the supplied 252 closes, only index 251 has a primed SD and boundary pair. A zero multiplier does not bypass the window requirement: bounds remain NaN until the window is available, then collapse onto the center.
    
    The persistent internal SD starts at zero. Returning NaN before priming does not assign NaN to that persistent variable. Once primed, preserve `If Sum <> 0` precisely: a later zero-sum window retains prior SD. This differs from ideal unconditional RMS when the prior value was nonzero, but it is the behavior of the article and matching TradeStation code.
    
    ### 7.2 Ring-buffer calculation and arithmetic order
    
    Store squared residuals in a circular array of capacity $N$, filling it incrementally. Let `next` be the next slot to overwrite after insertion. The newest square is at
    
    $$i_k=(\mathrm{next}-1-k)\bmod N,\qquad k=0,\ldots,N-1.$$
    
    The source uses left-to-right sequential addition starting with the newest residual. Recompute that full sum every bar, with no compensated summation or rolling-total update. A running sum is faster but can change binary64 results and accumulate drift. The master deliberately takes $O(N)$ time per update and $O(N)$ persistent memory to preserve the direct research recurrence.
    
    Python modulo returns a nonnegative index. Ports using unsigned indices or a remainder operator with negative results should avoid underflow by computing `(next + N - 1 - k) % N`, or by decrementing and wrapping at zero. Growing storage during warmup avoids allocating an arbitrarily large requested window before observing prices.
    
    ```mermaid
    flowchart TD
        A[Observe one close] --> B{Close is finite?}
        B -- No --> E[Reject without advancing state]
        B -- Yes --> M[Update UltimateSmoother once\nFirst three centers equal close]
        M --> R[Compute close minus same-bar center\nMultiply residual by itself]
        R --> I[Insert square into ring\nAdvance next write index]
        I --> P{N residuals available?}
        P -- No --> NA[Return valid center and NaN for SD and both bounds]
        P -- Yes --> S[Sum exactly N squares newest first]
        S --> Z{Sum is nonzero?}
        Z -- Yes --> SD[SD equals square root of Sum divided by N]
        Z -- No --> KEEP[Retain previous persistent SD]
        SD --> W[Displacement equals NumSDs times SD]
        KEEP --> W
        W --> U[Upper equals center plus displacement\nLower equals center minus displacement]
    
    Before every array, the first comment is the exact table text from "What it tests". The next comment contains all parameter names and values. All five files carry identical comments and serialized numeric data.
    
    | Language | Example declaration | NaN spelling |
    |---|---|---|
    | Python | `EXPECTED_L20_M1_UPPER = [...]` | `math.nan` |
    | Go | `var expectedL20_M1_UPPER = []float64{...}` | `math.NaN()` |
    | TypeScript | `export const expectedL20_M1_UPPER: number[] = [...];` | `NaN` |
    | Rust | `pub fn expected_l20_m1_upper() -> Vec<f64>` | `f64::NAN` |
    | Zig | `pub fn expectedL20_M1_UPPER() [252]f64` | `nan` |
    
    The Go package is `ultimatebands`. Its required math import is retained with a blank reference to `math.NaN` even if no fixture needs NaNs. Zig keeps `const math = @import("std").math;` and `const nan = math.nan(f64);` at the top. Rust retains the copied input functions inside their original `#[cfg(test)] pub mod testdata` and appends expected functions at file scope. Existing input declarations and all OHLC values are preserved.
    
    ## 10. Reproduction, precision and verification
    
    From this folder:
    
    ```bash
    python3 ultimate-bands.py
    python3 ultimate-bands.py --generate-reference-data
    python3 -m unittest discover -p 'test_ultimate_bands.py' -v
    ```
    
    The `__main__` embeds the exact 252 shared INPUT_CLOSE values.
    
    The no-flag example constructs a default instance, streams all observations, and prints sample named results and the approved parameter cases. The generation flag regenerates the five expected-data sections. There is no runtime dependency on a sibling indicator folder; both the underlying smoother and fixture helpers are included in the master file. Conversion agents should port the classes and result types, not the Python AST parsing and file-generation tooling.
    
    Compute in IEEE-754 binary64 using full-precision standard pi and `sqrt(2.0)`. Preserve the source expression order and signs, including negative $c_3$. Do not feed rounded display values back into recursion. Floats are serialized with `.15g`, giving **15 significant digits** rather than 15 digits after the decimal point. A fixture comparison tolerance of `rel_tol=5e-13, abs_tol=5e-13` accommodates serialization and ordinary last-bit math-library differences at these price scales. Compare NaNs by classification, never by equality.
    
    The generator verifies each embedded input array against the copied Python fixture. It computes Python outputs, writes the Python arrays, reloads the actual written values, and checks all expected names, lengths, NaN locations and serialization precision. Only then does it translate those written values into Go, TypeScript, Rust and Zig. Re-running replaces marked generated sections rather than duplicating arrays; all copied input data is retained. The generated array names include a field suffix because a multiple-output indicator cannot be verified with a single boundary array.
    
    The tests independently evaluate expressions extracted from the source articles with the explicit full-precision coefficient substitutions. They also verify analytic and synthetic boundary cases, causal prefixes, reset, invalid input handling, correct NaN warmup, input integrity, every expected value, and the comments and numeric literals in all translated files. A missing array is a failure. Arithmetic on extraordinarily large finite magnitudes can overflow binary64; use price-scale data as in these fixtures. No infinite output is permitted by the fixture generator.
    
    Verification completed on 2026-10-16: all **14 Python tests** passed, including independent source-expression comparisons for all 12 confirmed cases, exact NaN warmup, zero-sum SD retention, and every translated fixture value and comment. Native Go, Rust and Zig validators passed; TypeScript execution through Node verified all 48 arrays against the written Python values. All five fixture files regenerated byte-for-byte identically, with 252 values in every expected array.
    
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
    go/indicators/johnehlers/ultimatebands/output.go
    go/indicators/johnehlers/ultimatebands/ultimatebands_test.go
    go/indicators/johnehlers/ultimatebands/ultimatebands.go
    go/indicators/johnehlers/ultimatebands/testdata_test.go
    go/indicators/johnehlers/ultimatebands/output_test.go
    go/indicators/johnehlers/ultimatebands/params.go
    zig/src/indicators/john_ehlers/ultimate_bands/testdata.zig
    zig/src/indicators/john_ehlers/ultimate_bands/ultimate_bands.zig
    ts/indicators/john-ehlers/ultimate-bands/ultimate-bands.spec.ts
    ts/indicators/john-ehlers/ultimate-bands/output.ts
    ts/indicators/john-ehlers/ultimate-bands/ultimate-bands.ts
    ts/indicators/john-ehlers/ultimate-bands/testdata.ts
    ts/indicators/john-ehlers/ultimate-bands/params.ts
    py/indicators/john_ehlers/ultimate_bands/test_testdata.py
    py/indicators/john_ehlers/ultimate_bands/output.py
    py/indicators/john_ehlers/ultimate_bands/ultimate_bands.py
    py/indicators/john_ehlers/ultimate_bands/__init__.py
    py/indicators/john_ehlers/ultimate_bands/test_ultimate_bands.py
    py/indicators/john_ehlers/ultimate_bands/params.py
    rs/src/indicators/john_ehlers/ultimate_bands/testdata.rs
    rs/src/indicators/john_ehlers/ultimate_bands/ultimate_bands.rs
    rs/src/indicators/john_ehlers/ultimate_bands/mod.rs
    ls: cannot access 'readme/indicators/tasc/2024-04*': No such file or directory
    ls: cannot access 'readme/indicators/tasc/2024-05*': No such file or directory
    ../znote/inputs/john-ehlers/prepared-for-conversion/ultimate-bands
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
    ✓ • 0ms

## Activity

    $ sed -n '441,474p' readme/indicators/john-ehlers/ultimate-bands/description.md; cat ts/indicators/john-ehlers/ultimate-bands/{params,output,ultimate-bands}.ts; ls ../znote/inputs/john-ehlers/tasc/2024-0{4,5}*/; ls ../znote/inputs/john-ehlers/prepared-for-conversion/ultimate-bands/; cat notes/indicators/john-ehlers/ultimate-smoother/references.bib | head -62
    The generator verifies each embedded input array against the copied Python fixture. It computes Python outputs, writes the Python arrays, reloads the actual written values, and checks all expected names, lengths, NaN locations and serialization precision. Only then does it translate those written values into Go, TypeScript, Rust and Zig. Re-running replaces marked generated sections rather than duplicating arrays; all copied input data is retained. The generated array names include a field suffix because a multiple-output indicator cannot be verified with a single boundary array.
    
    The tests independently evaluate expressions extracted from the source articles with the explicit full-precision coefficient substitutions. They also verify analytic and synthetic boundary cases, causal prefixes, reset, invalid input handling, correct NaN warmup, input integrity, every expected value, and the comments and numeric literals in all translated files. A missing array is a failure. Arithmetic on extraordinarily large finite magnitudes can overflow binary64; use price-scale data as in these fixtures. No infinite output is permitted by the fixture generator.
    
    Verification completed on 2026-10-16: all **14 Python tests** passed, including independent source-expression comparisons for all 12 confirmed cases, exact NaN warmup, zero-sum SD retention, and every translated fixture value and comment. Native Go, Rust and Zig validators passed; TypeScript execution through Node verified all 48 arrays against the written Python values. All five fixture files regenerated byte-for-byte identically, with 252 values in every expected array.
    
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
    import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
    import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
    import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
    import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';
    
    /** Parameters for John F. Ehlers' UltimateBands (TASC May 2024). */
    export interface UltimateBandsParams {
        /** Shared Ultimate Smoother critical period and residual RMS window length (integer >= 1). Default: 20. */
        length?: number;
    
        /** Nonnegative band width scale factor (>= 0). Default: 1. */
        numStandardDeviations?: number;
    
        /** Bar component used by updateBar(); undefined defaults to Close. */
        barComponent?: BarComponent;
    
        /** Quote component used by updateQuote(); undefined defaults to Mid. */
        quoteComponent?: QuoteComponent;
    
        /** Trade component used by updateTrade(); undefined defaults to Price. */
        tradeComponent?: TradeComponent;
    }
    
    export type Params = UltimateBandsParams;
    
    /** Returns Ehlers' May 2024 Ultimate Bands default parameters. */
    export function defaultParams(): UltimateBandsParams {
        return {
            length: 20,
            numStandardDeviations: 1,
        };
    }
    
    /** Formats a numeric parameter cleanly without '-0'. */
    export function formatNumber(value: number): string {
        const normalized = Object.is(value, -0) ? 0 : value;
        return String(normalized);
    }
    
    function buildMnemonic(prefix: string, params?: UltimateBandsParams): string {
        const length = params?.length ?? 20;
        const numStandardDeviations = params?.numStandardDeviations ?? 1;
        const barComp = params?.barComponent ?? DefaultBarComponent;
        const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
        const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
        const compSuffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
        return `${prefix}(${formatNumber(length)}, ${formatNumber(numStandardDeviations)}${compSuffix})`;
    }
    
    /** Builds the primary center mnemonic for UltimateBands. */
    export function ultimateBandsMnemonic(params?: UltimateBandsParams): string {
        return buildMnemonic('ulb', params);
    }
    
    /** Builds the residual RMS (standard deviation) mnemonic for UltimateBands. */
    export function ultimateBandsStandardDeviationMnemonic(params?: UltimateBandsParams): string {
        return buildMnemonic('ulb-sd', params);
    }
    
    /** Builds the upper-band scalar mnemonic for UltimateBands. */
    export function ultimateBandsUpperMnemonic(params?: UltimateBandsParams): string {
        return buildMnemonic('ulb-upper', params);
    }
    
    /** Builds the lower-band scalar mnemonic for UltimateBands. */
    export function ultimateBandsLowerMnemonic(params?: UltimateBandsParams): string {
        return buildMnemonic('ulb-lower', params);
    }
    
    /** Builds the composite band mnemonic for UltimateBands. */
    export function ultimateBandsBandMnemonic(params?: UltimateBandsParams): string {
        return buildMnemonic('ulb-band', params);
    }
    /** Enumerates outputs of Ehlers' UltimateBands. */
    export enum UltimateBandsOutput {
        /** The Ultimate Smoother center line. */
        Center = 0,
        /** The root-mean-square of same-bar smoother residuals. */
        StandardDeviation = 1,
        /** The upper band (center + numStandardDeviations * standardDeviation). */
        Upper = 2,
        /** The lower band (center - numStandardDeviations * standardDeviation). */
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
        UltimateBandsParams,
        defaultParams,
        ultimateBandsBandMnemonic,
        ultimateBandsLowerMnemonic,
        ultimateBandsMnemonic,
        ultimateBandsStandardDeviationMnemonic,
        ultimateBandsUpperMnemonic,
    } from './params';
    
    export { UltimateBandsOutput } from './output';
    export {
        Params,
        UltimateBandsParams,
        defaultParams,
        formatNumber,
        ultimateBandsBandMnemonic,
        ultimateBandsLowerMnemonic,
        ultimateBandsMnemonic,
        ultimateBandsStandardDeviationMnemonic,
        ultimateBandsUpperMnemonic,
    } from './params';
    
    export const PASSTHROUGH_COUNT = 3;
    
    const SQRT_TWO = Math.sqrt(2.0);
    
    const ALLOWED_KEYS = new Set([
        'length',
        'numStandardDeviations',
        'barComponent',
        'quoteComponent',
        'tradeComponent',
    ]);
    
    export interface BandsOutput {
        readonly center: number;
        readonly standardDeviation: number;
        readonly upper: number;
        readonly lower: number;
    }
    
    export interface UltimateBandsState {
        readonly acceptedSamples: number;
        readonly price1: number;
        readonly price2: number;
        readonly output1: number;
        readonly output2: number;
        readonly persistentStandardDeviation: number;
    }
    
    export interface ResolvedUltimateBandsParams {
        readonly length: number;
        readonly numStandardDeviations: number;
    }
    
    function unavailableOutput(): BandsOutput {
        return {
            center: Number.NaN,
            standardDeviation: Number.NaN,
            upper: Number.NaN,
            lower: Number.NaN,
        };
    }
    
    function validateLength(value: unknown): number {
        if (typeof value !== 'number' || !Number.isInteger(value) || value < 1) {
            throw new Error('length must be an integer >= 1');
        }
        return value;
    }
    
    function validateNumStandardDeviations(value: unknown): number {
        if (typeof value !== 'number' || !Number.isFinite(value) || value < 0.0) {
            throw new Error('numStandardDeviations must be a finite real >= 0');
        }
        return value;
    }
    
    function validateSample(value: unknown): number {
        if (typeof value !== 'number') {
            throw new Error('sample must be a real number; NaN may mark missing data');
        }
        if (!Number.isFinite(value) && !Number.isNaN(value)) {
            throw new Error('sample must not be infinite');
        }
        return value;
    }
    
    /** John F. Ehlers' Ultimate Bands indicator (TASC May 2024). */
    export class UltimateBands implements Indicator {
        public readonly parameters: ResolvedUltimateBandsParams;
        private readonly c1: number;
        private readonly c2: number;
        private readonly c3: number;
        private readonly mnemonicValue: string;
        private readonly descriptionValue: string;
        private readonly mnemonicSd: string;
        private readonly descriptionSd: string;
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
        private price1 = 0.0;
        private price2 = 0.0;
        private output1 = 0.0;
        private output2 = 0.0;
        private readonly squaresRing: Float64Array;
        private ringHead = 0;
        private persistentSd = 0.0;
        private lastOutput: BandsOutput = unavailableOutput();
    
        public static default(): UltimateBands {
            return new UltimateBands(defaultParams());
        }
    
        public static fromParams(params?: UltimateBandsParams): UltimateBands {
            return new UltimateBands(params);
        }
    
        public constructor(params?: UltimateBandsParams) {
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
    
            const length = validateLength(params?.length ?? 20);
            const numStandardDeviations = validateNumStandardDeviations(
                params?.numStandardDeviations ?? 1.0,
            );
    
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
    
            this.parameters = { length, numStandardDeviations };
            this.c1 = c1;
            this.c2 = c2;
            this.c3 = c3;
            this.squaresRing = new Float64Array(length);
    
            this.barComponentFunc = barComponentValue(barComp);
            this.quoteComponentFunc = quoteComponentValue(quoteComp);
            this.tradeComponentFunc = tradeComponentValue(tradeComp);
    
            const resolvedParams: UltimateBandsParams = {
                length,
                numStandardDeviations,
                barComponent: barComp,
                quoteComponent: quoteComp,
                tradeComponent: tradeComp,
            };
            this.mnemonicValue = ultimateBandsMnemonic(resolvedParams);
            this.descriptionValue = `Ultimate Bands ${this.mnemonicValue}`;
            this.mnemonicSd = ultimateBandsStandardDeviationMnemonic(resolvedParams);
            this.descriptionSd = `Ultimate Bands standard deviation ${this.mnemonicSd}`;
            this.mnemonicUpper = ultimateBandsUpperMnemonic(resolvedParams);
            this.descriptionUpper = `Ultimate Bands upper ${this.mnemonicUpper}`;
            this.mnemonicLower = ultimateBandsLowerMnemonic(resolvedParams);
            this.descriptionLower = `Ultimate Bands lower ${this.mnemonicLower}`;
            this.mnemonicBand = ultimateBandsBandMnemonic(resolvedParams);
            this.descriptionBand = `Ultimate Bands band ${this.mnemonicBand}`;
    
            this.reset();
        }
    
        public get length(): number {
            return this.parameters.length;
        }
    
        public get numStandardDeviations(): number {
            return this.parameters.numStandardDeviations;
        }
    
        public get warmupBars(): number {
            return this.parameters.length - 1;
        }
    
        public get samplesSeen(): number {
            return this.count;
        }
    
        public get center(): number {
            return this.lastOutput.center;
        }
    
        public get standardDeviation(): number {
            return this.lastOutput.standardDeviation;
        }
    
        public get upper(): number {
            return this.lastOutput.upper;
        }
    
        public get lower(): number {
            return this.lastOutput.lower;
        }
    
        public get output(): BandsOutput {
            return {
                center: this.lastOutput.center,
                standardDeviation: this.lastOutput.standardDeviation,
                upper: this.lastOutput.upper,
                lower: this.lastOutput.lower,
            };
        }
    
        public get state(): UltimateBandsState {
            return {
                acceptedSamples: this.count,
                price1: this.price1,
                price2: this.price2,
                output1: this.output1,
                output2: this.output2,
                persistentStandardDeviation: this.persistentSd,
            };
        }
    
        public reset(): void {
            this.count = 0;
            this.price1 = 0.0;
            this.price2 = 0.0;
            this.output1 = 0.0;
            this.output2 = 0.0;
            this.squaresRing.fill(0.0);
            this.ringHead = 0;
            this.persistentSd = 0.0;
            this.lastOutput = unavailableOutput();
        }
    
        public isPrimed(): boolean {
            return this.count >= this.parameters.length;
        }
    
        public metadata(): IndicatorMetadata {
            return buildMetadata(
                IndicatorIdentifier.UltimateBands,
                this.mnemonicValue,
                this.descriptionValue,
                [
                    { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                    { mnemonic: this.mnemonicSd, description: this.descriptionSd },
                    { mnemonic: this.mnemonicUpper, description: this.descriptionUpper },
                    { mnemonic: this.mnemonicLower, description: this.descriptionLower },
                    { mnemonic: this.mnemonicBand, description: this.descriptionBand },
                ],
            );
        }
    
        public update(value: number): BandsOutput {
            const sample = validateSample(value);
            if (Number.isNaN(sample)) {
                return unavailableOutput();
            }
    
            let center: number;
            if (this.count < PASSTHROUGH_COUNT) {
                center = sample;
            } else {
                center =
                    (1.0 - this.c1) * sample +
                    (2.0 * this.c1 - this.c2) * this.price1 -
                    (this.c1 + this.c3) * this.price2 +
                    this.c2 * this.output1 +
                    this.c3 * this.output2;
            }
    
            if (!Number.isFinite(center)) {
                throw new Error('indicator arithmetic overflowed');
            }
    
            const residual = sample - center;
            const square = residual * residual;
            if (!Number.isFinite(square)) {
                throw new Error('residual square overflowed');
            }
    
            const prospectiveCount = this.count + 1;
            let nextSd = this.persistentSd;
            let computed: BandsOutput;
    
            if (prospectiveCount < this.parameters.length) {
                computed = {
                    center,
                    standardDeviation: Number.NaN,
                    upper: Number.NaN,
                    lower: Number.NaN,
                };
            } else {
                let sumSquares = 0.0;
                sumSquares += square;
                let cursor = this.ringHead;
                for (let step = 1; step < this.parameters.length; step += 1) {
                    cursor = cursor === 0 ? this.parameters.length - 1 : cursor - 1;
                    sumSquares += this.squaresRing[cursor];
                }
                if (!Number.isFinite(sumSquares)) {
                    throw new Error('residual sum of squares overflowed');
                }
    
                if (sumSquares !== 0.0) {
                    nextSd = Math.sqrt(sumSquares / this.parameters.length);
                }
    
                const displacement = this.parameters.numStandardDeviations * nextSd;
                const upper = center + displacement;
                const lower = center - displacement;
                if (!Number.isFinite(upper) || !Number.isFinite(lower)) {
                    throw new Error('band displacement overflowed');
                }
                computed = {
                    center,
                    standardDeviation: nextSd,
                    upper,
                    lower,
                };
            }
    
            this.price2 = this.price1;
            this.price1 = sample;
            this.output2 = this.output1;
            this.output1 = center;
            this.squaresRing[this.ringHead] = square;
            this.ringHead = this.ringHead + 1 === this.parameters.length ? 0 : this.ringHead + 1;
            this.persistentSd = nextSd;
            this.count = prospectiveCount;
            this.lastOutput = computed;
    
            return computed;
        }
    
        private wrapEntity(timestamp: Date, computed: BandsOutput): IndicatorOutput {
            const s0 = new Scalar();
            s0.time = timestamp;
            s0.value = computed.center;
    
            const s1 = new Scalar();
            s1.time = timestamp;
            s1.value = computed.standardDeviation;
    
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
                band.lower = computed.lower;
                band.upper = computed.upper;
            }
    
            return [s0, s1, s2, s3, band];
        }
    
        public updateScalar(sample: Scalar): IndicatorOutput {
            return this.wrapEntity(sample.time, this.update(sample.value));
        }
    
        public updateBar(sample: Bar): IndicatorOutput {
            return this.wrapEntity(sample.time, this.update(this.barComponentFunc(sample)));
        }
    
        public updateQuote(sample: Quote): IndicatorOutput {
            return this.wrapEntity(sample.time, this.update(this.quoteComponentFunc(sample)));
        }
    
        public updateTrade(sample: Trade): IndicatorOutput {
            return this.wrapEntity(sample.time, this.update(this.tradeComponentFunc(sample)));
        }
    }
    ../znote/inputs/john-ehlers/tasc/2024-04-the-ultimate-smoother/:
    assets
    content.md
    mesa
    tips
    
    ../znote/inputs/john-ehlers/tasc/2024-05-ultimate-channels-and-ultimate-bands/:
    assets
    content.md
    mesa
    tips
    __pycache__
    description.md
    test_testdata.py
    test_ultimate_bands.py
    testdata.rs
    testdata.ts
    testdata.zig
    testdata_test.go
    ultimate-bands.py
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
      urldate = {2026-12-31}
    }
    
    @article{traderstips2024apr,
      author  = {{Technical Analysis, Inc.}},
      title   = {Traders' Tips},
      journal = {Technical Analysis of Stocks \& Commodities},
      year    = {2024},
      month   = apr,
      volume  = {42},
      number  = {4},
      pages   = {46--52},
      url     = {https://store.traders.com/stcov424trti3.html},
      urldate = {2026-12-31},
      note    = {Accompanying online listings: {TradeStation} and {TradingView} sections}
    }
    ✓ • 0ms

## Assistant

I found the April and May source listings. I’ll check them against the five ports before proposing experiments.

## Activity

    Searched the web for site:store.traders.com "Ultimate Channels And Ultimate Bands" Ehlers 9 2024 May

## Activity

    Searched the web for "Ultimate Bands" "Ultimate Channels" "TradeStation" site:traders.com May 2024 TradersTips

## Activity

    Opened https://www.mesasoftware.com/papers/UltimateChannel.pdf

## Activity

    $ sed -n '437,440p' readme/indicators/john-ehlers/ultimate-bands/description.md; rg -n 'length|StandardDeviations|default|NaN|Finite|count|theta|squares|persistent|reset|[Mm]etadata|[Pp]rimed' ts/indicators/john-ehlers/ultimate-bands/{params,ultimate-bands}.ts --no-filename; rg 'it\(' ts/indicators/john-ehlers/ultimate-bands/ultimate-bands.spec.ts; rg -n 'Length|StandardDeviations|default|NaN|Finite|count|theta|squares|persistent|Reset|[Pp]rimed|Inf' go/indicators/johnehlers/ultimatebands/{params,ultimatebands}.go --no-filename
    The no-flag example constructs a default instance, streams all observations, and prints sample named results and the approved parameter cases. The generation flag regenerates the five expected-data sections. There is no runtime dependency on a sibling indicator folder; both the underlying smoother and fixture helpers are included in the master file. Conversion agents should port the classes and result types, not the Python AST parsing and file-generation tooling.
    
    Compute in IEEE-754 binary64 using full-precision standard pi and `sqrt(2.0)`. Preserve the source expression order and signs, including negative $c_3$. Do not feed rounded display values back into recursion. Floats are serialized with `.15g`, giving **15 significant digits** rather than 15 digits after the decimal point. A fixture comparison tolerance of `rel_tol=5e-13, abs_tol=5e-13` accommodates serialization and ordinary last-bit math-library differences at these price scales. Compare NaNs by classification, never by equality.
    
    8:    /** Shared Ultimate Smoother critical period and residual RMS window length (integer >= 1). Default: 20. */
    9:    length?: number;
    12:    numStandardDeviations?: number;
    14:    /** Bar component used by updateBar(); undefined defaults to Close. */
    17:    /** Quote component used by updateQuote(); undefined defaults to Mid. */
    20:    /** Trade component used by updateTrade(); undefined defaults to Price. */
    26:/** Returns Ehlers' May 2024 Ultimate Bands default parameters. */
    27:export function defaultParams(): UltimateBandsParams {
    29:        length: 20,
    30:        numStandardDeviations: 1,
    41:    const length = params?.length ?? 20;
    42:    const numStandardDeviations = params?.numStandardDeviations ?? 1;
    47:    return `${prefix}(${formatNumber(length)}, ${formatNumber(numStandardDeviations)}${compSuffix})`;
    23:import { buildMetadata } from '../../core/build-metadata';
    26:import { IndicatorMetadata } from '../../core/indicator-metadata';
    31:    defaultParams,
    43:    defaultParams,
    57:    'length',
    58:    'numStandardDeviations',
    77:    readonly persistentStandardDeviation: number;
    81:    readonly length: number;
    82:    readonly numStandardDeviations: number;
    87:        center: Number.NaN,
    88:        standardDeviation: Number.NaN,
    89:        upper: Number.NaN,
    90:        lower: Number.NaN,
    96:        throw new Error('length must be an integer >= 1');
    101:function validateNumStandardDeviations(value: unknown): number {
    102:    if (typeof value !== 'number' || !Number.isFinite(value) || value < 0.0) {
    103:        throw new Error('numStandardDeviations must be a finite real >= 0');
    110:        throw new Error('sample must be a real number; NaN may mark missing data');
    112:    if (!Number.isFinite(value) && !Number.isNaN(value)) {
    139:    private count = 0;
    144:    private readonly squaresRing: Float64Array;
    146:    private persistentSd = 0.0;
    149:    public static default(): UltimateBands {
    150:        return new UltimateBands(defaultParams());
    172:        const length = validateLength(params?.length ?? 20);
    173:        const numStandardDeviations = validateNumStandardDeviations(
    174:            params?.numStandardDeviations ?? 1.0,
    190:        const angle = (SQRT_TWO * Math.PI) / length;
    197:        this.parameters = { length, numStandardDeviations };
    201:        this.squaresRing = new Float64Array(length);
    208:            length,
    209:            numStandardDeviations,
    225:        this.reset();
    228:    public get length(): number {
    229:        return this.parameters.length;
    232:    public get numStandardDeviations(): number {
    233:        return this.parameters.numStandardDeviations;
    237:        return this.parameters.length - 1;
    241:        return this.count;
    271:            acceptedSamples: this.count,
    276:            persistentStandardDeviation: this.persistentSd,
    280:    public reset(): void {
    281:        this.count = 0;
    286:        this.squaresRing.fill(0.0);
    288:        this.persistentSd = 0.0;
    292:    public isPrimed(): boolean {
    293:        return this.count >= this.parameters.length;
    296:    public metadata(): IndicatorMetadata {
    297:        return buildMetadata(
    313:        if (Number.isNaN(sample)) {
    318:        if (this.count < PASSTHROUGH_COUNT) {
    329:        if (!Number.isFinite(center)) {
    335:        if (!Number.isFinite(square)) {
    339:        const prospectiveCount = this.count + 1;
    340:        let nextSd = this.persistentSd;
    343:        if (prospectiveCount < this.parameters.length) {
    346:                standardDeviation: Number.NaN,
    347:                upper: Number.NaN,
    348:                lower: Number.NaN,
    354:            for (let step = 1; step < this.parameters.length; step += 1) {
    355:                cursor = cursor === 0 ? this.parameters.length - 1 : cursor - 1;
    356:                sumSquares += this.squaresRing[cursor];
    358:            if (!Number.isFinite(sumSquares)) {
    359:                throw new Error('residual sum of squares overflowed');
    363:                nextSd = Math.sqrt(sumSquares / this.parameters.length);
    366:            const displacement = this.parameters.numStandardDeviations * nextSd;
    369:            if (!Number.isFinite(upper) || !Number.isFinite(lower)) {
    384:        this.squaresRing[this.ringHead] = square;
    385:        this.ringHead = this.ringHead + 1 === this.parameters.length ? 0 : this.ringHead + 1;
    386:        this.persistentSd = nextSd;
    387:        this.count = prospectiveCount;
    412:        if (Number.isNaN(computed.lower) || Number.isNaN(computed.upper)) {
    413:            band.lower = Number.NaN;
    414:            band.upper = Number.NaN;
            it(`matches reference fixture ${refCase.name}`, () => {
        it('formats primary and secondary mnemonics and component suffixes', () => {
        it('exposes accurate metadata and descriptor entries', () => {
        it('validates parameters, missing NaN samples, reset, entity updates, and factory', () => {
    18:    minLength        = 1
    22:func isFiniteFloat(number float64) bool {
    23:    return !math.IsNaN(number) && !math.IsInf(number, 0)
    45:    nan := math.NaN()
    83:    squaresRing  []float64
    85:    persistentSd float64
    89:// NewUltimateBandsDefault creates an UltimateBands instance with Ehlers' May 2024 defaults.
    108:    if source.Length < minLength {
    111:    if !isFiniteFloat(source.NumStandardDeviations) || source.NumStandardDeviations < 0.0 {
    112:        return nil, fmt.Errorf("%s: numStandardDeviations must be a finite real >= 0", invalid)
    141:    period := float64(source.Length)
    173:        squaresRing:      make([]float64, source.Length),
    178:// Reset clears all streaming state while preserving configuration and coefficients.
    179:func (s *UltimateBands) Reset() {
    188:    clear(s.squaresRing)
    190:    s.persistentSd = 0.0
    194:// Length returns the shared Ultimate Smoother period and residual RMS window length.
    195:func (s *UltimateBands) Length() int {
    199:    return s.params.Length
    202:// NumStandardDeviations returns the configured band width scale factor.
    203:func (s *UltimateBands) NumStandardDeviations() float64 {
    207:    return s.params.NumStandardDeviations
    210:// WarmupBars returns the number of initial unprimed NaN band observations (Length - 1).
    215:    return s.params.Length - 1
    266:// IsPrimed indicates whether all Length residuals have been accumulated.
    267:func (s *UltimateBands) IsPrimed() bool {
    271:    return s.samplesSeen >= s.params.Length
    285:        PersistentStandardDeviation: s.persistentSd,
    310:    if math.IsInf(sample, 0) {
    311:        return BandsOutput{}, errors.New("sample must be finite or NaN (missing sample)")
    313:    if math.IsNaN(sample) {
    329:    if !isFiniteFloat(center) {
    335:    if !isFiniteFloat(square) {
    340:    nextSd := s.persistentSd
    343:    if prospectiveCount < s.params.Length {
    344:        nan := math.NaN()
    355:        for step := 1; step < s.params.Length; step++ {
    357:                cursor = s.params.Length - 1
    361:            sumSquares += s.squaresRing[cursor]
    363:        if !isFiniteFloat(sumSquares) {
    364:            return BandsOutput{}, errors.New("residual sum of squares overflowed")
    368:            nextSd = math.Sqrt(sumSquares / float64(s.params.Length))
    371:        displacement := float64(s.params.NumStandardDeviations * nextSd)
    374:        if !isFiniteFloat(upper) || !isFiniteFloat(lower) {
    389:    s.squaresRing[s.ringHead] = square
    390:    if s.ringHead+1 == s.params.Length {
    395:    s.persistentSd = nextSd
    402:// Update feeds the next scalar sample and returns BandsOutput, panicking on non-NaN invalid/overflowing input.
    418:    if math.IsNaN(computed.Lower) || math.IsNaN(computed.Upper) {
    12:// Explicit zero values are NOT substituted with defaults (`NumStandardDeviations: 0`
    14:// May 2024 default settings.
    16:    // Length is the shared Ultimate Smoother critical period and residual RMS window length (>= 1). Default: 20.
    17:    Length int
    19:    // NumStandardDeviations scales the residual RMS to form upper and lower bands (>= 0). Default: 1.
    20:    NumStandardDeviations float64
    24:    // If zero, the default (BarClosePrice) is used and the component is not shown in the indicator mnemonic.
    29:    // If zero, the default (QuoteMidPrice) is used and the component is not shown in the indicator mnemonic.
    34:    // If zero, the default (TradePrice) is used and the component is not shown in the indicator mnemonic.
    38:// DefaultParams returns a [Params] value populated with Ehlers' May 2024 defaults.
    41:        Length:                20,
    42:        NumStandardDeviations: 1.0,
    68:        params.Length,
    69:        formatNumber(params.NumStandardDeviations),
    ✓ • 0ms

## Activity

    $ sed -n '302,328p' ts/indicators/john-ehlers/ultimate-bands/ultimate-bands.ts; sed -n '309,330p' go/indicators/johnehlers/ultimatebands/ultimatebands.go; rg -n 'isnan|is_nan|isNan|sum_squares|persistent_sd|pass_through|PASSTHROUGH|[Cc]ount <|samples_seen <|sqrt\(|SQRT|num_standard_deviations:|length: .*20|is_inf|isInf|isinf' py/indicators/john_ehlers/ultimate_bands/{params,ultimate_bands}.py rs/src/indicators/john_ehlers/ultimate_bands/ultimate_bands.rs zig/src/indicators/john_ehlers/ultimate_bands/ultimate_bands.zig | sed -E 's#^([^/]+)/[^:]+:#\1:#' | head -105; rg -in 'ultimate.?bands' {ts,go,py}/indicators/{factory,core} {rs,zig}/src/indicators/{factory,core} | rg -i 'case |=>|identifier|descriptor|params|= .*ultimate' |head -45
                    { mnemonic: this.mnemonicValue, description: this.descriptionValue },
                    { mnemonic: this.mnemonicSd, description: this.descriptionSd },
                    { mnemonic: this.mnemonicUpper, description: this.descriptionUpper },
                    { mnemonic: this.mnemonicLower, description: this.descriptionLower },
                    { mnemonic: this.mnemonicBand, description: this.descriptionBand },
                ],
            );
        }
    
        public update(value: number): BandsOutput {
            const sample = validateSample(value);
            if (Number.isNaN(sample)) {
                return unavailableOutput();
            }
    
            let center: number;
            if (this.count < PASSTHROUGH_COUNT) {
                center = sample;
            } else {
                center =
                    (1.0 - this.c1) * sample +
                    (2.0 * this.c1 - this.c2) * this.price1 -
                    (this.c1 + this.c3) * this.price2 +
                    this.c2 * this.output1 +
                    this.c3 * this.output2;
            }
    
    
        if math.IsInf(sample, 0) {
            return BandsOutput{}, errors.New("sample must be finite or NaN (missing sample)")
        }
        if math.IsNaN(sample) {
            return unavailableOutput(), nil
        }
    
        var center float64
        if s.samplesSeen < passthroughCount {
            center = sample
        } else {
            term0 := float64((1.0 - s.c1) * sample)
            term1 := float64((2.0*s.c1 - s.c2) * s.price1)
            term2 := float64((s.c1 + s.c3) * s.price2)
            term3 := float64(s.c2 * s.output1)
            term4 := float64(s.c3 * s.output2)
            center = float64(float64(float64(term0+term1)-term2)+term3) + term4
        }
    
        if !isFiniteFloat(center) {
            return BandsOutput{}, errors.New("indicator arithmetic overflowed")
    zig:48:    length: i32 = 20,
    zig:49:    num_standard_deviations: f64 = 1.0,
    zig:144:    num_standard_deviations: f64,
    zig:172:    persistent_sd: f64 = 0.0,
    zig:217:        const angle = (@sqrt(2.0) * math.pi) / period;
    zig:333:        self.persistent_sd = 0.0;
    zig:392:            .persistent_standard_deviation = self.persistent_sd,
    zig:432:        if (math.isInf(sample)) {
    zig:435:        if (math.isNan(sample)) {
    zig:439:        const center_value: f64 = if (self.samples_seen < passthrough_count)
    zig:459:        var next_sd = self.persistent_sd;
    zig:462:        if (prospective_count < self.resolved.length) {
    zig:471:            var sum_squares: f64 = 0.0;
    zig:472:            sum_squares += square;
    zig:476:                sum_squares += self.squares_ring[cursor];
    zig:478:            if (!math.isFinite(sum_squares)) {
    zig:482:            if (sum_squares != 0.0) {
    zig:484:                next_sd = @sqrt(sum_squares / denom);
    zig:507:        self.persistent_sd = next_sd;
    zig:525:        if (math.isNan(computed.lower) or math.isNan(computed.upper)) {
    zig:565:    if (math.isNan(expected)) {
    zig:566:        try testing.expect(math.isNan(actual));
    zig:676:    try testing.expect(math.isNan(missing.center));
    zig:677:    try testing.expect(math.isNan(missing.standard_deviation));
    py:18:    length: int = 20
    py:24:    num_standard_deviations: float = 1.0
    py:45:SQRT_TWO: float = math.sqrt(2.0)
    py:46:PASSTHROUGH_COUNT: int = 3
    py:98:    if math.isinf(price):
    py:149:        angle = SQRT_TWO * PI / period
    py:164:        self._num_standard_deviations: float = num_standard_deviations
    py:195:        self._persistent_sd: float = 0.0
    py:219:        self._persistent_sd = 0.0
    py:270:            self._persistent_sd,
    py:302:        if math.isnan(price):
    py:305:        if self._samples_seen < PASSTHROUGH_COUNT:
    py:325:        next_sd = self._persistent_sd
    py:327:        if prospective_count < self._length:
    py:330:            sum_squares = 0.0
    py:331:            sum_squares += square
    py:335:                sum_squares += self._squares_ring[cursor]
    py:336:            if not math.isfinite(sum_squares):
    py:339:            if sum_squares != 0.0:
    py:340:                next_sd = math.sqrt(sum_squares / self._length)
    py:357:        self._persistent_sd = next_sd
    py:363:        if math.isnan(computed.lower) or math.isnan(computed.upper):
    rs:24:const PASSTHROUGH_COUNT: usize = 3;
    rs:68:    pub num_standard_deviations: f64,
    rs:82:            length: 20,
    rs:83:            num_standard_deviations: 1.0,
    rs:168:    pub num_standard_deviations: f64,
    rs:186:    persistent_sd: f64,
    rs:207:        let angle = 2.0_f64.sqrt() * PI / length_float;
    rs:279:                num_standard_deviations: params.num_standard_deviations,
    rs:291:            persistent_sd: 0.0,
    rs:315:        self.persistent_sd = 0.0;
    rs:366:            persistent_standard_deviation: self.persistent_sd,
    rs:376:        if sample.is_infinite() {
    rs:379:        if sample.is_nan() {
    rs:383:        let center = if self.samples_seen < PASSTHROUGH_COUNT {
    rs:404:        let mut next_sd = self.persistent_sd;
    rs:406:        let computed = if prospective_count < self.parameters.length {
    rs:414:            let mut sum_squares = 0.0;
    rs:415:            sum_squares += square;
    rs:423:                sum_squares += self.squares_ring[cursor];
    rs:425:            if !sum_squares.is_finite() {
    rs:429:            if sum_squares != 0.0 {
    rs:430:                next_sd = (sum_squares / (self.parameters.length as f64)).sqrt();
    rs:457:        self.persistent_sd = next_sd;
    rs:472:    let band_item = if computed.lower.is_nan() || computed.upper.is_nan() {
    rs:543:            if want.is_nan() {
    rs:545:                    got.is_nan(),
    rs:550:                    !got.is_nan(),
    rs:564:        num_standard_deviations: f64,
    rs:764:                length: 20,
    rs:765:                num_standard_deviations: -0.0,
    rs:772:                length: 20,
    rs:773:                num_standard_deviations: 0.5,
    rs:826:                num_standard_deviations: 2.5,
    rs:904:            num_standard_deviations: 1.0,
    rs:911:        assert!(out0.standard_deviation.is_nan());
    rs:915:        assert!(out1.standard_deviation.is_nan());
    rs:925:            num_standard_deviations: 1.0,
    rs:940:        let angle = 2.0_f64.sqrt() * PI / 1.0;
    rs:972:            num_standard_deviations: -0.1,
    rs:977:            num_standard_deviations: f64::NAN,
    rs:982:            num_standard_deviations: f64::INFINITY,
    rs:999:                assert!(nan_out.center.is_nan());
    rs:1000:                assert!(nan_out.standard_deviation.is_nan());
    rs:1001:                assert!(nan_out.upper.is_nan());
    rs:1002:                assert!(nan_out.lower.is_nan());
    rs:1013:            if expected.standard_deviation.is_nan() {
    rs:1014:                assert!(actual.standard_deviation.is_nan());
    rs:1033:            if fresh_out.standard_deviation.is_nan() {
    rs:1034:                assert!(reset_out.standard_deviation.is_nan());
    rs:1088:            num_standard_deviations: 1.0,
    rs/src/indicators/core/descriptors.rs:1177:        identifier: UltimateBands,
    rs/src/indicators/core/identifier.rs:176:    /// Identifies Ehlers' Ultimate Bands (ULB) indicator, pairing an Ultimate Smoother
    rs/src/indicators/core/identifier.rs:178:    UltimateBands = 154,
    rs/src/indicators/core/identifier.rs:614:            Self::UltimateBands => "ultimateBands",
    rs/src/indicators/core/identifier.rs:844:            "ultimateBands" => Some(Self::UltimateBands),
    py/indicators/core/identifier.py:240:    # Identifies Ehlers' Ultimate Bands (ULB) indicator, an Ultimate Smoother
    py/indicators/core/identifier.py:242:    ULTIMATE_BANDS = 154
    zig/src/indicators/core/identifier.zig:159:    /// Identifies Ehlers' Ultimate Bands (ULB) indicator.
    zig/src/indicators/core/identifier.zig:160:    ultimate_bands = 154,
    zig/src/indicators/core/identifier.zig:600:            .ultimate_bands => "ultimateBands",
    zig/src/indicators/core/identifier.zig:866:            .{ "ultimateBands", Identifier.ultimate_bands },
    py/indicators/factory/factory.py:1281:    if identifier == Identifier.ULTIMATE_BANDS:
    py/indicators/factory/factory.py:1285:        from ..john_ehlers.ultimate_bands.params import default_params
    py/indicators/factory/factory.py:1325:        return UltimateBands.create(_apply(default_params(), normalized))
    zig/src/indicators/core/descriptors.zig:207:    .{ .identifier = .ultimate_bands, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
    py/indicators/core/descriptors.py:293:    Id.ULTIMATE_BANDS: _d(
    py/indicators/core/descriptors.py:294:        Id.ULTIMATE_BANDS, "John Ehlers", A.STATIC, I.SCALAR_INPUT, V.NO_VOLUME,
    go/indicators/core/descriptors.go:471:    UltimateBands: {
    go/indicators/core/descriptors.go:472:        Identifier: UltimateBands, Family: "John Ehlers",
    go/indicators/core/identifier.go:227:    // UltimateBands identifies Ehlers' Ultimate Bands (ULB) indicator.
    go/indicators/core/identifier.go:228:    UltimateBands Identifier = 155
    go/indicators/core/identifier.go:794:    ultimateBands                                  = "ultimateBands"
    go/indicators/core/identifier.go:1115:    case UltimateBands:
    go/indicators/core/identifier.go:1116:        return ultimateBands
    go/indicators/core/identifier.go:1608:    case ultimateBands:
    go/indicators/core/identifier.go:1609:        *i = UltimateBands
    go/indicators/core/identifier_test.go:85:        {UltimateBands, ultimateBands},
    go/indicators/core/identifier_test.go:338:        {UltimateBands, true},
    go/indicators/core/identifier_test.go:595:        {UltimateBands, dqs + ultimateBands + dqs, true},
    go/indicators/core/identifier_test.go:865:        {UltimateBands, dqs + ultimateBands + dqs, true},
    rs/src/indicators/factory/factory.rs:246:use crate::indicators::john_ehlers::ultimate_bands::{UltimateBands, UltimateBandsParams};
    rs/src/indicators/factory/factory.rs:2723:        Identifier::UltimateBands => {
    rs/src/indicators/factory/factory.rs:2730:            let mut options = UltimateBandsParams::default();
    rs/src/indicators/factory/factory.rs:6956:        let ulb_default = create_indicator(Identifier::UltimateBands, "{}").unwrap();
    rs/src/indicators/factory/factory.rs:6965:            Identifier::UltimateBands,
    rs/src/indicators/factory/factory.rs:6972:            Identifier::UltimateBands,
    rs/src/indicators/factory/factory.rs:6992:                create_indicator(Identifier::UltimateBands, bad_ulb_json).is_err(),
    go/indicators/factory/factory.go:1119:    case core.UltimateBands:
    go/indicators/factory/factory.go:1131:        params := ultimatebands.DefaultParams()
    go/indicators/factory/factory.go:1136:        return ultimatebands.NewUltimateBandsParams(params)
    zig/src/indicators/factory/factory.zig:133:const ulb_mod = @import("../john_ehlers/ultimate_bands/ultimate_bands.zig");
    zig/src/indicators/factory/factory.zig:2033:        .ultimate_bands => blk: {
    zig/src/indicators/factory/factory.zig:2075:            var instance = ulb_mod.UltimateBands.init(allocator, options) catch |err| switch (err) {
    zig/src/indicators/factory/factory.zig:2080:            const ptr = heapAlloc(ulb_mod.UltimateBands, allocator, instance) catch return FactoryError.OutOfMemory;
    zig/src/indicators/factory/factory.zig:2081:            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(ulb_mod.UltimateBands) };
    ✓ • 0ms

## Activity

    $ cd ../znote/inputs/john-ehlers/tasc/2024-05-ultimate-channels-and-ultimate-bands && cat content.md && cat tips/tradestation-ultimate-bands.els && rg -in 'stdev|bar_index' tips/tradingview-ultimate-channels-bands.pine; rg -n 'Code Listing|CurrentBar|^#|[Pp]age' ../2024-04-the-ultimate-smoother/content.md |head -36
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
    
    Inputs:
        Length(20),
        NumSDs(1);
    
    Vars:
        Smooth(0),
        Sum(0),
        count(0),
        SD(0),
        UpperBand(0),
        LowerBand(0);
    
    Smooth = $UltimateSmoother(Close, Length);
    
    Sum = 0;
    For count = 0 to Length - 1 Begin
        Sum = Sum + (Close[count] - Smooth[count])*(Close[count] - Smooth[count]);
    End;
    If Sum <> 0 Then SD = SquareRoot(Sum / Length);
    UpperBand = Smooth + NumSDs*SD;
    LowerBand = Smooth - NumSDs*SD;
    Plot1(UpperBand, "", Blue, 4, 4);
    Plot2(LowerBand, "", Blue, 4, 4);
    ```
    
    ## Further Reading
    
    - Ehlers, John [2024]. "The Ultimate Smoother," *Technical Analysis of STOCKS & COMMODITIES*, Volume 42, April.
    - Ehlers, John [2014]. "Predictive And Successful Indicators," *Technical Analysis of STOCKS & COMMODITIES*, Volume 32, January.
    - Ehlers, John [2004]. *Cybernetic Analysis For Stocks And Futures*, John Wiley & Sons.
    
    ## About The Author
    
    John Ehlers is a retired electrical engineer and a retired technical analyst, specializing in the application of DSP (digital signal processing) to trading. For more information, see [www.mesasoftware.com](http://www.mesasoftware.com).
    
    ---
    
    The code given in this article is available in the S&C Article Code section of the website, [Traders.com](https://www.traders.com). See the [Traders' Tips](https://www.traders.com/Documentation/FEEDbk_docs/2024/05/TradersTips.html) coding section of the magazine beginning on page 42 for implementation of John Ehlers' technique in various technical analysis programs and trading platforms.
    
    ---
    
    ## BibTeX
    
    ```bibtex
    @article{ehlers2024ultimate_channels,
      author  = {Ehlers, John F.},
      title   = {Ultimate Channels And Ultimate Bands},
      journal = {Technical Analysis of STOCKS \& COMMODITIES},
      year    = {2024},
      month   = may,
      volume  = {42},
      number  = {5},
      pages   = {9--11},
      url     = {https://technical.traders.com/archive/article.asp?file=\V42\C05\791EHLE.pdf}
    }
    
    @misc{traders_tips_2024_05,
      author       = {{Technical Analysis of STOCKS \& COMMODITIES}},
      title        = {Traders' Tips, May 2024: Ultimate Channels And Ultimate Bands},
      year         = {2024},
      month        = may,
      howpublished = {online},
      url          = {https://www.traders.com/Documentation/FEEDbk_docs/2024/05/TradersTips.html}
    }
    ```
    {
        TASC MAY 2024
        Ultimate Bands
        (c) 2024 John F. Ehlers
    }
    
    inputs:
        Length( 20 ),
        NumSDs( 1 );
    
    variables:
        Smooth( 0 ),
        Sum( 0 ),
        Count( 0 ),
        SD( 0 ),
        UpperBand( 0 ),
        LowerBand( 0 );
    
    Smooth = $UltimateSmoother(Close, Length);
    Sum = 0;
    
    for Count = 0 to Length - 1
    begin
        Sum = Sum + (Close[Count]
         - Smooth[Count]) * (Close[Count] - Smooth[Count]);
    end;
    
    if Sum <> 0 then
        SD = SquareRoot(Sum / Length);
    
    UpperBand = Smooth + NumSDs * SD;
    LowerBand = Smooth - NumSDs * SD;
    
    Plot1(UpperBand, "Upper Band");
    Plot2(LowerBand, "Lower Band");
    35:    if bar_index >= 4
    63:    float sd  = ta.stdev(src - mid, length) * mult
    1:# The Ultimate Smoother
    10:## Digital Signal Processing: Smoothing Data With Less Lag
    16:## SuperSmoother
    37:## High-Pass Filter
    41:## Band-Pass Filter
    54:## UltimateSmoother
    84:## Conclusions
    95:## SuperSmoother Function, In EasyLanguage
    119:If CurrentBar >= 4 Then $SuperSmoother =
    125:## Plot SuperSmoother And EMA
    148:## High-Pass Filter Function, In EasyLanguage
    172:If CurrentBar >= 4 Then $HighPass = c1*(Price - 2*Price[1] +
    177:## Band-Pass Filter, In EasyLanguage
    198:## UltimateSmoother Function, In EasyLanguage
    223:If CurrentBar >= 4 Then US = (1 - c1)*Price + (2*c1 -
    225:If CurrentBar < 4 Then US = Price;
    229:## UltimateSmoother Example Filter
    246:## Further Reading
    251:## About The Author
    257:The code given in this article is available in the S&C Article Code section of the website, [Traders.com](https://www.traders.com). See the [Traders' Tips](https://www.traders.com/Documentation/FEEDbk_docs/2024/04/TradersTips.html) coding section of the magazine beginning on page 46 for implementation of John Ehlers' technique in various technical analysis programs and trading platforms.
    261:## BibTeX
    272:  pages   = {8--15},
    ✓ • 0ms

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2024/05/TradersTips.html

## Activity

    Searched the web for Ehlers Ultimate Channels and Ultimate Bands May 2024 traders.com 2024 05 UltimateChannel.pdf John Ehlers traders tips

## Activity

    Opened https://traders.com/Documentation/FEEDbk_docs/2024/05/TradersTips.html

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/references/indicator-study.md | head -48; cat notes/indicators/shared/skills/indicator-description/references/step-response.md | head -35; cat notes/indicators/shared/skills/indicator-description/references/frequency-response.md | tail -14; sed -n '471,486p' go/indicators/core/descriptors.go; rg -n -i 'ultimate.?bands' ts/indicators/{core,factory} | head -16; rg -n -i 'retain|zero.sum' ../znote/inputs/john-ehlers/prepared-for-conversion/ultimate-bands/test_ultimate_bands.py -A18; ls -lh notes/indicators/shared/data/ant.csv; ps -u dev -o pid,ppid,etime,comm | tail -28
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
        UltimateBands: {
            Identifier: UltimateBands, Family: "John Ehlers",
            Adaptivity: Static, InputRequirement: ScalarInput, VolumeUsage: NoVolume,
            Outputs: []OutputDescriptor{
                {Kind: 1 /* Center */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
                {Kind: 2 /* StandardDeviation */, Shape: shape.Scalar, Role: Volatility, Pane: Own},
                {Kind: 3 /* Upper */, Shape: shape.Scalar, Role: Envelope, Pane: Price},
                {Kind: 4 /* Lower */, Shape: shape.Scalar, Role: Envelope, Pane: Price},
                {Kind: 5 /* Band */, Shape: shape.Band, Role: Envelope, Pane: Price},
            },
        },
        UltimateChannel: {
            Identifier: UltimateChannel, Family: "John Ehlers",
            Adaptivity: Static, InputRequirement: BarInput, VolumeUsage: NoVolume,
            Outputs: []OutputDescriptor{
                {Kind: 1 /* Center */, Shape: shape.Scalar, Role: Smoother, Pane: Price},
    ts/indicators/factory/factory.ts:175:import { UltimateBands } from '../john-ehlers/ultimate-bands/ultimate-bands.js';
    ts/indicators/factory/factory.ts:697:        case IndicatorIdentifier.UltimateBands:
    ts/indicators/factory/factory.ts:698:            if (isEmpty(p)) return UltimateBands.default();
    ts/indicators/factory/factory.ts:699:            return UltimateBands.fromParams(p as any);
    ts/indicators/core/descriptors.ts:251:  [IndicatorIdentifier.UltimateBands, desc(IndicatorIdentifier.UltimateBands, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    ts/indicators/core/indicator-identifier.ts:216:    /** Identifies Ehlers' __Ultimate Bands__ (ULB) indicator. */
    ts/indicators/core/indicator-identifier.ts:217:    UltimateBands = 154,
    244:    def test_conditional_zero_sum_retains_previous_sd(self):
    245-        # Controlled centers make an exact all-zero window after nonzero RMS.
    246-        # This isolates the source's conditional assignment from IIR roundoff.
    247-        class ControlledCenter:
    248-            def __init__(self):
    249-                self.values = iter([10,9,10])
    250-            def update(self,close):
    251-                return next(self.values)
    252-        i = MASTER.UltimateBands(1)
    253-        i._center_filter = ControlledCenter()
    254-        a,b,c = [i.update(10) for _ in range(3)]
    255-        self.assertEqual(a.standard_deviation,0)
    256-        self.assertEqual(b.standard_deviation,1)
    257-        self.assertEqual(c.standard_deviation,1)
    258-        self.assertEqual((c.upper,c.lower),(11,9))
    259-
    260-    def test_multiplier_scaling_preserves_sd_and_warmup(self):
    261-        rows = [run(MASTER.UltimateBands(20,m),INPUTS,252) for m in (0,0.5,1,2)]
    262-        for t in range(252):
    -rw-r--r-- 1 dev dev 532K Dec 12 13:29 notes/indicators/shared/data/ant.csv
        PID    PPID     ELAPSED COMMAND
          1       0       00:00 codex
          2       1       00:00 bash
         26       2       00:00 ps
         27       2       00:00 tail
    ✓ • 0ms

## Activity

    Searched the web for John Ehlers Ultimate Bands Traders Tips May 2024

## Activity

    Opened https://www.mesasoftware.com/papers/UltimateChannel.pdf

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/references/step-response.md; cat notes/indicators/shared/skills/indicator-description/references/synthetic-data.md | head -30; rg -n '##|# ' notes/indicators/shared/skills/indicator-description/templates/description.md; git status --short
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
    4:# [Full indicator name] ([abbreviation])
    8:## History and development
    12:## Purpose and trading applications
    20:## Intuition
    24:## Parameters
    32:## Mathematical formulation
    36:## Step response
    40:## Frequency response
    44:## Interpretation and limitations
    48:## References
    54:## Appendix A. [Derivation or supplementary comparison]
    ✓ • 0ms

## Activity

    Opened https://store.traders.com/stcov428ulsm.html

## Activity

    Searched the web for site:traders.com "Ultimate Channels And Ultimate Bands" Ehlers 2024 TradeStation

## Activity

    Opened https://www.mesasoftware.com/papers/UltimateChannel.pdf

## Assistant

# Proposed entry: Ultimate Bands (ULB)

**Destination:** `notes/indicators/john-ehlers/ultimate-bands/`  
**Source:** `readme/indicators/john-ehlers/ultimate-bands/description.md`  
**Factory identifier:** `ultimateBands`

The destination does not yet exist. The existing Ultimate Smoother entry will serve as a companion reference, avoiding unnecessary duplication of its detailed filter analysis.

## 1. Editorial outline

**Definition.** Ultimate Bands form a symmetric price envelope around an Ultimate Smoother. Their width measures the recent root mean square (RMS) of historical tracking errors, rather than the dispersion of prices around a single current average.

**History and development.**

- Bollinger Bands and the motivation for reducing moving-average lag.
- Ehlers’ April 2024 introduction of the Ultimate Smoother.
- His May 2024 *Ultimate Channels And Ultimate Bands* article, distinguishing the two constructions.
- Differences between the original EasyLanguage algorithm and subsequent platform implementations.

The original MESA paper and May TradeStation listing confirm the calculation, including the conditional assignment of the residual RMS. ([mesasoftware.com](https://www.mesasoftware.com/papers/UltimateChannel.pdf))

**Purpose and trading applications.**

- Assessing price displacement relative to recent tracking errors.
- Distinguishing an expanding envelope from a changing trend.
- Explaining Ehlers’ proposed trend-following exit convention.
- Demonstrating why an outside-band observation does not necessarily predict a reversal.

**Intuition.** Use the analogy of an RMS meter measuring the tracking error of a moving reference. Explain why the center can follow a trend closely while the envelope remains wide after a disturbance. Emphasize that the measurement describes the filter’s tracking performance, not an intrinsic or unconditional market volatility.

## 2. Parameters

| Parameter | Default | Domain | Experimental values |
|---|---:|---|---|
| `length` | 20 | Integer ≥ 1 | 10, 20, 40 |
| `numStandardDeviations` | 1 | Finite real ≥ 0 | 0, 0.5, 1, 2 |
| Input component | Close / Mid / Price | Scalar-compatible | Trade price and synthetic scalar |

The entry will emphasize that `length` controls **two different mechanisms simultaneously**: the smoother’s critical period and the residual averaging window.

## 3. Mathematical formulation

Derive the calculation in five stages:

1. Ultimate Smoother coefficients and recursive center \(M_t\).
2. Contemporaneous tracking error \(e_t=x_t-M_t\).
3. Trailing sum of squared errors.
4. Conditional residual RMS.
5. Upper and lower boundaries.

The defining equations are

\[
Q_t=\sum_{k=0}^{N-1}(x_{t-k}-M_{t-k})^2,
\]

\[
\sigma_t=
\begin{cases}
\sqrt{Q_t/N},&Q_t\ne0,\\
\sigma_{t-1},&Q_t=0,
\end{cases}
\]

\[
U_t=M_t+m\sigma_t,\qquad
L_t=M_t-m\sigma_t.
\]

Include three particularly useful derivations:

- **RMS versus standard deviation:** \(\mathrm{RMS}^2=\operatorname{Var}(e)+\bar e^2\).
- **Tracking-error interpretation:** the residual is the complementary high-pass output of the Ultimate Smoother.
- **Containment bound:** because the current squared error participates in its own width calculation, \(\lvert e_t\rvert\leq\sqrt N\,\sigma_t\). Explain the resulting restriction on possible band crossings.

**Implementation reconciliation.** Code inspection across all five ports identifies the following details to document:

- Full-precision \(\sqrt2\) and \(\pi\), rather than the printed approximations.
- First three accepted observations pass through unchanged.
- Center available immediately; boundaries require \(N\) accepted observations.
- Exactly zero residual sum retains the preceding RMS.
- Missing `NaN` samples produce unavailable outputs without advancing state, unlike the research prototype’s rejection policy.
- Four scalar outputs and one composite band output.

Numerical parity will be verified during production, not presumed from inspection.

## 4. Figure inventory

All results below are **predictions to test**, not measured findings.

| Asset | Experiment | Expected behavior and verification |
|---|---|---|
| `s01` | ANT one-minute trades, December 11, 2026, 09:15–16:15 local time; shared 2,048-record window and prior warmup; \(N=20,m=1\). | Identify contrasting excursions and measure center direction, width and time outside the envelope. |
| `s02` | Standard step: 128 samples at 100 followed by 256 at 110; \(N=10,20,40\), \(m=1\). | Measure center overshoot, settling time, peak RMS and the effect of the initial error leaving the window. |
| `s03` | Same market interval; compare \(N=10,20,40\), keeping \(m=1\). | Separate changes in center responsiveness from changes in residual dispersion. |
| `s04` | Same market interval; \(N=20\), \(m=0.5,1,2\). | Verify identical centers and RMS values, proportional boundary displacement and changing containment. |
| `s05` | Isolated impulse: 128 samples at 100, one at 110, then 255 at 100. | Demonstrate how a single disturbance can affect width long after price returns to its original level. |
| `s06` | Sinusoid about 100, period 8, amplitude changing from 1 to 4 at index 512; 1,024 samples. | Isolate sustained dispersion changes without changing the underlying mean. Check settled RMS scaling. |
| `s07`, `s08` | Separate noiseless sinusoids, periods 8 and 64, amplitude 2, mean 100; 1,024 samples each, discard first 512. | Measure residual magnitude, width modulation and containment across the three lengths. |
| `s09` | Matched synthetic ramp and reversal; \(N=10,20,40\). | Test near-zero steady tracking error on a ramp and renewed widening at the reversal. |

The market charts will show price, center and boundaries together, with residual RMS in a separate pane. Comparable settings will retain consistent colors and line styles.

**Original explanatory diagrams:**

- `residual-window.svg` — historical prices paired with their respective historical centers, contrasted with deviations from today’s center.
- `bands-construction.svg` — input, smoother, residual, squaring, rectangular averaging, square root, multiplier and symmetric boundaries.

## 5. Frequency response

Ultimate Bands are nonlinear because of squaring, square-root extraction and conditional state retention. Consequently, the composite indicator has no universal linear transfer function.

Instead, derive the sinusoidal response of the **linear residual path**:

\[
H_e(z)=1-H_{\mathrm{US}}(z).
\]

For a settled sinusoidal input of amplitude \(A\), when the residual window contains an integer number of squared-signal periods, the predicted RMS is

\[
\sigma=\frac{A}{\sqrt2}
\left|1-H_{\mathrm{US}}(e^{j\omega})\right|.
\]

Use `s07` and `s08` to verify this result where applicable and demonstrate width modulation where the window does not contain complete squared-signal periods.

## 6. Interpretation and limitations

Conclude with a focused comparison of:

- Ultimate Bands versus conventional Bollinger Bands.
- Ultimate Bands versus Ultimate Channel.
- Residual RMS versus centered residual standard deviation.
- Low center lag versus finite-window width memory.
- Historical containment versus probabilistic confidence intervals.
- Filter overshoot, startup effects and persistent-width edge cases.

## 7. References and deliverables

The bibliography will prioritize Ehlers’ April and May 2024 publications, the corresponding MESA papers and relevant Traders’ Tips implementations. Publication covers will be included only if matching images and reuse permissions can be established.

Proposed appendices:

- **Appendix A:** Residual transfer function and sinusoidal RMS derivation.
- **Appendix B:** RMS identity, containment bound and limiting cases.
- **Appendix C:** Reproducibility and implementation differences.

```text
notes/indicators/john-ehlers/ultimate-bands/
├── readme.md
├── references.bib
└── assets/
    ├── run.sh
    ├── s01–s09.{json,html,svg}
    ├── synthetic recipes and CSV inputs
    ├── residual-window.svg
    └── bands-construction.svg
```

Production will use the shared `istudy` tooling, reproducible synthetic inputs, numerical checks against the implementation, standalone HTML charts, inspected SVG exports, and matched APA 7 and BibTeX references.

**Approval requested:** Shall I proceed with this outline, nine chart studies and two explanatory diagrams?

Following the skill’s planning workflow, I have not created files or generated figures yet.

## Activity

    $ git status --short; rg --files --hidden notes readme -g AGENTS.md; cat notes/indicators/shared/skills/indicator-description/SKILL.md; cat readme/indicators/john-ehlers/ultimate-bands/description.md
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.14-20-20.account_get-access-token.79.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.14-20-20.account_get-access-token.79.log'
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
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.14-20-21.version.198.log'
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
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-31.14-20-21.version.198.log'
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
    ✗ (-1) • 37m 40s

## User

please implement

## Assistant

I’ll check the chart tooling, then build the nine studies and verify their calculations before writing the entry.

## Activity

    $ git status --short; ls -ld notes/indicators/john-ehlers/ultimate-bands; find notes -name AGENTS.md; ls -l go/istudy; command -v go node zig cargo; ls -d ts/node_modules ~/.npm/_npx/*/node_modules/playwright*; cat notes/indicators/shared/skills/indicator-description/{templates/run.sh,references/quality-review.md}; cat notes/indicators/john-ehlers/ultimate-smoother/assets/{s02,s03}.json
    ls: cannot access 'notes/indicators/john-ehlers/ultimate-bands': No such file or directory
    -rwxr-xr-x 1 dev dev 9593043 Dec 29 21:11 go/istudy
    /usr/local/bin/go
    /home/dev/.nvm/versions/node/v26.13.0/bin/node
    /usr/local/bin/zig
    /home/dev/.cargo/bin/cargo
    /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright
    /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright-core
    ts/node_modules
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
    {
        "description": "Ultimate Smoother: a permanent change from 100 to 110 at sample 128",
        "data": {
            "file": "./step-up.csv",
            "type": "scalar",
            "key": "step",
            "mnemonic": "100 to 110",
            "delimiter": ";",
            "hasHeader": false
        },
        "layout": {
            "nav": true,
            "linearView": "line",
            "volumeInPricePane": false,
            "interpolation": "linear",
            "pricePaneHeight": 410,
            "margin": {
                "right": 36
            },
            "timeTicksFormat": "%b %d",
            "selection": {
                "from": "2025-06-13",
                "to": "2025-09-03"
            },
            "pricePane": {
                "annotations": [
                    {
                        "type": "vline",
                        "time": "2025-07-01",
                        "color": "#adc1d4",
                        "dash": "3,4",
                        "width": 1.5
                    }
                ]
            }
        },
        "indicators": [
            {
                "identifier": "ultimateSmoother",
                "params": {
                    "period": 10
                },
                "outputs": {
                    "0": {
                        "color": "#ffb74d",
                        "width": 2,
                        "dash": "5,2"
                    }
                }
            },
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
                "identifier": "ultimateSmoother",
                "params": {
                    "period": 40
                },
                "outputs": {
                    "0": {
                        "color": "#ce93d8",
                        "width": 2,
                        "dash": "10,3"
                    }
                }
            }
        ]
    }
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
    ✓ • 0ms

## Activity

    $ cat notes/indicators/shared/{make-study.sh,skills/indicator-description/scripts/export-svg.cjs}; cat notes/indicators/shared/skills/indicator-description/references/indicator-study.md | tail -46; cat notes/indicators/john-ehlers/ultimate-smoother/assets/ramp-reversal.json; head -3 notes/indicators/shared/data/ant.csv; tail -3 notes/indicators/shared/data/ant.csv; ls /tmp | head; cat ts/package.json | head -55; ls -l go/istudy; go/istudy --help | head -50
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
    {
        "entityKind": "scalar",
        "generatorKind": "sawtooth",
        "sampleCount": 256,
        "waveform": {
            "waveformSamples": 128,
            "noiseAmplitudeFraction": 0,
            "repetitionsCount": 1
        },
        "sawtooth": {
            "minimalValue": 100,
            "amplitude": 31.75,
            "sawtoothShape": "linear",
            "isBiDirectional": true
        }
    }
    2026-11-24 04:00;85.11;81518.42554499999
    2026-11-24 04:01;84.93;156138.434709
    2026-11-24 04:02;84.75;5672.846378
    2026-12-11 19:57;121.2487;915.298
    2026-12-11 19:58;121.2894;1262.1387809999999
    2026-12-11 19:59;121.3093;2900.893002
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
    ls: write error: Broken pipe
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
    -rwxr-xr-x 1 dev dev 9593043 Dec 29 21:11 go/istudy
    istudy: read settings "--help": open --help: no such file or directory
    ✓ • 0ms

## Activity

    Searched the web for site:store.traders.com "Ultimate Channels And Ultimate Bands" Ehlers 42 May 2024

## Activity

    Opened https://store.traders.com/ind.html

## Activity

    $ curl -fsSL --max-time 10 'https://www.traders.com/Documentation/FEEDbk_docs/2024/05/TradersTips.html' | rg -im4 'Ultimate Bands|Ultimate Channels|<title>'; ls -l ts/dist/cmd/istudy/main.js rs/target/{release,debug}/istudy zig/zig-out/bin/istudy; git ls-files go/istudy; ls ~/.cache/ms-playwright; which apply_patch pdftotext; rg -n 'mnemonic|group|enabled|outputs' go/cmd/istudy/*go | head -30; ls ../znote/inputs/john-ehlers/tasc/2024-05*/mesa; head -15 ../znote/inputs/john-ehlers/tasc/2024-05*/mesa/content.md; head -12 ../znote/inputs/john-ehlers/tasc/2024-05*/tips/tips.md; ls -a /tmp/AGENTS.md; mktemp -d /tmp/ulb.XXXXXX
    curl: (7) Failed to connect to localhost port 3128 after 0 ms: Couldn't connect to server
    -rwxr-xr-x 2 dev dev 26520240 Dec 29 21:13 rs/target/debug/istudy
    -rwxr-xr-x 2 dev dev  3564480 Dec 25 19:27 rs/target/release/istudy
    -rw-r--r-- 1 dev dev     3410 Dec 31 13:59 ts/dist/cmd/istudy/main.js
    -rwxr-xr-x 1 dev dev 66015480 Dec 29 22:01 zig/zig-out/bin/istudy
    chromium-1228
    chromium_headless_shell-1228
    ffmpeg-1011
    /home/dev/.codex/tmp/arg0-linux/codex-arg0KtgsAo/apply_patch
    /usr/bin/pdftotext
    go/cmd/istudy/study_test.go:45:        "mnemonic": "SYNTH 1D"
    go/cmd/istudy/study_test.go:412:          "outputs": {
    go/cmd/istudy/study_test.go:413:            "0": { "enabled": false },
    go/cmd/istudy/study_test.go:414:            "2": { "enabled": false },
    go/cmd/istudy/study_test.go:415:            "3": { "group": "shared_osc", "color": "#112233" },
    go/cmd/istudy/study_test.go:416:            "4": { "group": "shared_osc", "renderAs": "lineArea", "baseline": 0.5 }
    go/cmd/istudy/study_test.go:432:        t.Fatalf("expected 5 series (1 quote + 4 enabled BB outputs), got %d", len(dataFile.Series))
    go/cmd/istudy/study_test.go:438:        t.Fatalf("expected custom group 'shared_osc' to merge BB own outputs into 1 pane, got %d", len(layoutFile.IndicatorPanes))
    go/cmd/istudy/study.go:20:    "zpano/indicators/core/outputs"
    go/cmd/istudy/study.go:21:    "zpano/indicators/core/outputs/shape"
    go/cmd/istudy/study.go:65:    Mnemonic     string  `json:"mnemonic"`
    go/cmd/istudy/study.go:99:    Outputs     map[string]outputOverride `json:"outputs"`
    go/cmd/istudy/study.go:103:    Enabled        *bool            `json:"enabled"`
    go/cmd/istudy/study.go:105:    Mnemonic       string           `json:"mnemonic"`
    go/cmd/istudy/study.go:107:    Group          string           `json:"group"`
    go/cmd/istudy/study.go:163:    Mnemonic       string `json:"mnemonic,omitempty"`
    go/cmd/istudy/study.go:276:    Mnemonic      string  `json:"mnemonic,omitempty"`
    go/cmd/istudy/study.go:285:    Mnemonic      string `json:"mnemonic,omitempty"`
    go/cmd/istudy/study.go:292:    Mnemonic      string  `json:"mnemonic,omitempty"`
    go/cmd/istudy/study.go:300:    Mnemonic       string `json:"mnemonic,omitempty"`
    go/cmd/istudy/study.go:367:    mnemonic     string
    go/cmd/istudy/study.go:372:    groupKey     string
    go/cmd/istudy/study.go:651:            mnemonic    string
    go/cmd/istudy/study.go:670:            mnemonic := fmt.Sprintf("%s[%d]", meta.Mnemonic, outIdx)
    go/cmd/istudy/study.go:676:                    mnemonic = outMeta.Mnemonic
    go/cmd/istudy/study.go:732:                mnemonic:    mnemonic,
    go/cmd/istudy/study.go:745:            displayMnemonic := item.mnemonic
    go/cmd/istudy/study.go:750:            baseKey := deriveOutputKey(cfg.Key, meta.Mnemonic, item.mnemonic, item.outputIdx, outputCount, item.override)
    go/cmd/istudy/study.go:753:            groupKey := ""
    go/cmd/istudy/study.go:755:                groupKey = resolveOwnPaneGroupKey(
    assets
    content.md
    # Ultimate Channel and Ultimate Bands
    
    **By John Ehlers**
    
    - **Downloaded from:** [Mesa Software — Ultimate Channel](https://www.mesasoftware.com/papers/UltimateChannel.pdf)
    
    ---
    
    A key element in the construction of Keltner Channels and Bollinger Bands is the use of moving averages to determine the nominal center of their ranges. Use of moving averages in the indicators introduces lag, and lag leads to delayed entry and exit signals. In this article I explore the use of the Ultimate Smoother[^1] instead of moving averages to mitigate indicator lag.
    
    ## Ultimate Channel
    
    The Keltner Channel uses an Exponential Moving Average (EMA) to determine the center of the channel and Average True Range (ATR) to establish the width of the channel. The ATR has lag due to averaging as well as the lag due to the EMA. With reference to Code Listing 1, both averages are replaced with Ultimate Smoothers.
    
    The True High (TH) is the Close of the previous bar if it is higher than the High of the current bar, otherwise it is the High of the current bar. Similarly, the True Low (TL) is the close of the previous bar if it is lower than the Low of the current bar, otherwise it is the Low of the current bar. The True Range is the difference between the True High and the True Low. Rather than compute the ATR, the code mitigates lag by computing the Smooth True Range (STR) using the UltimateSmoother Function. For flexibility the length of the data used to compute the STR is an input variable. The Upper Channel value is computed as the UltimateSmoother of Closes plus the STR times the input multiplier. Similarly, the Lower Channel value is computed as the UltimateSmoother of Closes minus the STR times the input multiplier.
    # Traders' Tips: Ultimate Channels And Ultimate Bands
    
    - **Publication:** Technical Analysis of STOCKS & COMMODITIES, May 2024
    - **Article:** "Ultimate Channels And Ultimate Bands" by John F. Ehlers
    - **Traders' Tips URL:** [Traders' Tips, May 2024](https://www.traders.com/Documentation/FEEDbk_docs/2024/05/TradersTips.html)
    
    ---
    
    ![Tips Article Thumbnail](assets/TT-Ehlers.gif)
    
    For this month's Traders' Tips, the focus is John F. Ehlers' article in this issue, "Ultimate Channels And Ultimate Bands." Here, we present the May 2024 Traders' Tips code with possible implementations in various software.
    
    ls: cannot access '/tmp/AGENTS.md': No such file or directory
    /tmp/ulb.9HQ8xL
    ✓ • 0ms

## Activity

    $ curl -fsSL --max-time 20 'https://www.traders.com/Documentation/FEEDbk_docs/2024/05/TradersTips.html' | rg -im4 'Ultimate Bands|Ultimate Channels|<title>'
    curl: (22) The requested URL returned error: 403
    ✗ (1) • 192ms

## Activity

    $ for url in https://www.mesasoftware.com/papers/Ultimate{Channel,Smoother}.pdf; do curl -fsSL --max-time 15 "$url" | pdftotext - - | rg -i 'Code Listing|Ultimate Band|SD =|currentbar' | head -18; done; for url in https://store.traders.com/stcov428ulsm.html https://store.traders.com/stcov429ulch.html https://traders.com/Documentation/FEEDbk_docs/2024/05/TradersTips.html; do curl -fsSL --max-time 15 "$url" | rg -i '<title>|<h1>|ta.stdev\(src|Sum &lt;' | cut -c 1-220 | head; done
    ULTIMATE CHANNEL and ULTIMATE BANDS
    Code Listing 1. EasyLanguage Code for the Ultimate Channel Indicator
    ULTIMATE BANDS
    the indicator. With reference to Code Listing 2, both averages are replaced with Ultimate
    Code Listing 2. EasyLanguage Code for the Ultimate Band Indicator
    Ultimate Bands
    If Sum <> 0 Then SD = SquareRoot(Sum / Length);
    An example Ultimate Band indicator is shown in Figure 2, where the Length is set to 20
    moderately increase the indicator lag. Interestingly, the Ultimate Band indicator does not
    Figure 2. The Ultimate Band Also Has Minimum Lag Compared to Bollinger Bands
    The Ultimate Channel and Ultimate Band indicators can be used about the same way
    SuperSmoother is repeated in Code Listing 1. Here, it is written as a function so that it
    Code Listing 1. SUPERSMOOTHER FUNCTION
    If CurrentBar >= 4 Then $SuperSmoother = c1*(Price + Price[1]) / 2 +
    If Currentbar < 4 Then $SuperSmoother = Price;
    filter. For brevity, critical period is the input “Period’ in Code Listing 1.
    these two smoothers is given in Code Listing 2, and the comparison chart is shown in
    Code Listing 2. Plot SuperSmoother and EMA
    for a High Pass filter function is given in Code Listing 3.
    Code Listing 3. EasyLanguage High Pass Filter Function
    If CurrentBar >= 4 Then $HighPass = c1*(Price - 2*Price[1] + Price[2]) +
    If Currentbar < 4 Then $HighPass = 0;
    way, the relative phase shift across the pass band is nearly consistent. Code Listing 4 is
    Code Listing 4. EasyLanguage Band Pass Filter
    This transfer function is translated to EasyLanguage code in Code Listing 5. Code Listing
    Code Listing 5. EasyLanguage Function for the UltimateSmoother
    If CurrentBar >= 4 Then US = (1 - c1)*Price + (2*c1 - c2)*Price[1] - (c1 + c3)*Price[2]
    If CurrentBar < 4 Then US = Price;
    Code Listing 6.
    <title>Stocks & Commodities V. 42:04 (8�15): The Ultimate Smoother by John F. Ehlers</title><link rel="stylesheet" type="text/css" href="css-base.css" /><link rel="stylesheet" type="text/css" href="css-element.css" /><li
    curl: (22) The requested URL returned error: 404
    curl: (22) The requested URL returned error: 403
    ✓ • 3.38s

## Activity

    $ curl -fsSL --max-time 15 https://store.traders.com/stcov428ulsm.html | tr '>' '\n' | rg -i 'apr(il)?2024|apr24|may|2024|stcov42' | cut -c1-210 |head -25; curl -fsSL --max-time 15 https://store.traders.com/sitemap.xml | rg -oi '.{0,42}(stcov429|stcov42.*?ulch|may2024).{0,24}' |head -15
     &gt; <a href="volume422024.html"
    Volume 42 (2024)</a
    Chapter 4 (April 2024)</a
    <form method="POST" action="https://order.store.turbify.net/traderscom/cgi-bin/wg-order?traderscom+stcov428ulsm"
    <input name="vwitem" type="hidden" value="stcov428ulsm" /
    <input type="hidden" name=".autodone" value="https://store.traders.com/stcov428ulsm.html" /
    <div class="ys_promoitempage" id="ys_promoitempage" itemid="stcov428ulsm" itemcode="V42C04_778EHLE" categoryflag="0"
    <img id="ys_social_custom_tweet_icon" src="https://s.turbifycdn.com/ae/store/secure/twitter.png" onClick="tweetwindowopen('https://twitter.com/share?count=none&text=Stocks+%26+Commodities+V.+42%3a04+(8%9615)%3a
    <fb:like href="https://store.traders.com/stcov428ulsm.html" layout="standard" show_faces="false" width="350" action="like" colorscheme="light"
    <fb:like href="https://store.traders.com/stcov428ulsm.html" layout="standard" show_faces="false" width="350" action="like" colorscheme="light"
    var PAGE_ATTRS = {'storeId': 'traderscom', 'itemId': 'stcov428ulsm', 'isOrderable': '1', 'name': 'Stocks & Commodities V. 42:04 (815): The Ultimate Smoother by John F. Ehlers', 'salePrice': '3.95', 'listPrice':
     Volume 42 (2024)
     Chapter 4 (April 2024)', 'upc': ''};</script
    function csell_GLOBAL_INIT_TAG() { var csell_token_map = {}; csell_token_map['TOK_SPACEID'] = '2022276099'; csell_token_map['TOK_URL'] = ''; csell_token_map['TOK_STORE_ID'] = 'traderscom'; csell_token_map['TOK_
    var csell_token_map = {}; csell_token_map['TOK_PAGE'] = 'p'; csell_token_map['TOK_CURR_SYM'] = '$'; csell_token_map['TOK_WS_URL'] = 'https://traderscom.csell.store.turbify.net/cs/recommend?itemids=stcov428ulsm&
     <loc>https://store.traders.com/stcov428ulch.html</loc>
    ✓ • 2.10s

## Activity

    $ curl -fsSL https://store.traders.com/stcov428ulch.html | iconv -f WINDOWS-1252 -t UTF8 | tr '>' '\n' | rg -i 'Ultimate Channels|Chapter 5|itemcode=|href="ch' |head -9 |cut -c1-240; curl -fsSL https://store.traders.com/volume422024.html | tr '>' '\n' | rg -i -B1 'May 2024' | head
    Stocks & Commodities V. 42:05 (8–11): Ultimate Channels And Ultimate Bands by John F. Ehlers</title
     &gt; <a href="ch5m2019.html"
    Chapter 5 (May 2024)</a
     &gt; Stocks & Commodities V. 42:05 (8–11): Ultimate Channels And Ultimate Bands by John F. Ehlers</div
    Stocks & Commodities V. 42:05 (8–11): Ultimate Channels And Ultimate Bands by John F. Ehlers</h1
    <img src="https://s.turbifycdn.com/aah/traderscom/thumbnail-20149.gif" width="136" height="180" border="0" hspace="0" vspace="0" alt="Stocks &amp; Commodities V. 42:05 (8–11): Ultimate Channels And Ultimate Bands by John F. Ehlers" class=
    <div class="ys_promoitempage" id="ys_promoitempage" itemid="stcov428ulch" itemcode="V42C05_791EHLE" categoryflag="0"
    Ultimate Channels And Ultimate Bands by John F. Ehlers<br /
    var PAGE_ATTRS = {'storeId': 'traderscom', 'itemId': 'stcov428ulch', 'isOrderable': '1', 'name': 'Stocks & Commodities V. 42:05 (811): Ultimate Channels And Ultimate Bands by John F. Ehl€', 'salePrice': '2.95', 'listPrice': '2.95', 'brand
    <a href="ch5m2019.html"
    <img src="https://s.turbifycdn.com/aah/traderscom/thumbnail-15514.gif" width="76" height="100" border="0" hspace="0" vspace="0" alt="Chapter 5 (May 2024)" title="Chapter 5 (May 2024)" /
    --
    <div class="name"
    <a href="ch5m2019.html" title="Chapter 5 (May 2024)"
    Chapter 5 (May 2024)</a
    ✓ • 1.15s

## Activity

    $ curl -fsSL https://store.traders.com/ch5m2019.html | iconv -f WINDOWS-1252 -t UTF8 | tr '>' '\n' | rg -i 'tip[s]|ultimate channels' |cut -c1-200 |head -15; for url in https://www.mesasoftware.com/papers/Ultimate{Channel,Smoother}.pdf; do curl -fsSL "$url" | pdftotext - - | head -4; done
    <img src="https://s.turbifycdn.com/aah/traderscom/thumbnail-19241.gif" width="76" height="100" border="0" hspace="0" vspace="0" alt="Stocks &amp; Commodities V. 42:05 (8–11): Ultimate Channels And U
    <a href="stcov428ulch.html" title="Stocks &amp; Commodities V. 42:05 (8–11): Ultimate Channels And Ultimate Bands by John F. Ehlers"
    Stocks & Commodities V. 42:05 (8–11): Ultimate Channels And Ultimate Bands by John F. Ehlers</a
    <img src="https://s.turbifycdn.com/aah/traderscom/thumbnail-19249.gif" width="76" height="100" border="0" hspace="0" vspace="0" alt="Stocks &amp; Commodities V. 42:05 (42–48): Traders’ Tips by Tec
    <a href="stcov424trti4.html" title="Stocks &amp; Commodities V. 42:05 (42–48): Traders’ Tips by Technical Analysis, Inc."
    Stocks & Commodities V. 42:05 (42–48): Traders’ Tips by Technical Analysis, Inc.</a
    <div id="ys_promoitem" itemid="stcov424trti4" itemcode="V42C05_799TIPS"
    ULTIMATE CHANNEL and ULTIMATE BANDS
    By John Ehlers
    A key element in the construction of Kelner Channels and Bollinger Bands is the use of
    moving averages to determine the nominal center of their ranges. Use of moving
    THE ULTIMATE SMOOTHER
    By John Ehlers
    A smoother is a Low Pass filter that passes the low frequency components of the input
    data spectrum essentially unchanged and rejects or attenuates the high frequency
    ✓ • 2.69s

## Activity

    $ cd notes/indicators/john-ehlers/ultimate-smoother/assets && sed -n '1p;104p;110p;128p;129p;154p;177p;192p;220p;256p' ramp-reversal.csv; sed -n '1p;129p;256p;384p' step-up.csv; cd - >/dev/null; cat notes/indicators/shared/skills/indicator-description/recipes/three-sinusoids.json; cat notes/indicators/shared/skills/indicator-description/scripts/generate-synthetic.cjs | head -65; rg 'isNaN|epsilon|TOLERANCE|toBeCloseTo|5e-' ts/indicators/john-ehlers/ultimate-bands/ultimate-bands.spec.ts; sed -n '725,792p' go/cmd/istudy/study.go; for tool in katex pandoc bibtex; do which $tool; done; find /usr/share ~/.npm/_npx -iname 'katex*.js' 2>/dev/null |head
    # Sawtooth (scalar, 256 samples, day1)
    2025-05-22;125
    2025-05-30;126.5
    2025-06-25;131
    2025-06-26;131.25
    2025-07-31;126.25
    2025-09-02;120.5
    2025-09-23;116.75
    2025-10-31;109.75
    2025-12-22;100.75
    # Step (scalar, 384 samples, day1)
    2025-06-26;100
    2025-12-22;110
    2026-06-18;110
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
    const FIXTURE_TOLERANCE = 5e-12;
        if (Number.isNaN(expected)) {
            expect(Number.isNaN(actual)).withContext(context).toBeTrue();
            expect(Math.abs(actual - expected)).withContext(context).toBeLessThanOrEqual(FIXTURE_TOLERANCE);
            expect(Number.isNaN(missing.center)).toBeTrue();
            expect(Number.isNaN(missing.standardDeviation)).toBeTrue();
            expect(Number.isNaN((out0[4] as Band).lower)).toBeTrue();
            expect((out2[4] as Band).lower).toBeCloseTo((out2[3] as Scalar).value, 13);
            expect((out2[4] as Band).upper).toBeCloseTo((out2[2] as Scalar).value, 13);
                    if outRole == core.BoundedOscillator {
                        hasOwnBoundedOscillator = true
                    }
                }
    
                prelim = append(prelim, preliminaryOutput{
                    outputIdx:   outIdx,
                    mnemonic:    mnemonic,
                    description: description,
                    outShape:    outShape,
                    role:        outRole,
                    dest:        dest,
                    override:    ov,
                    hasOverride: hasOv,
                })
            }
    
            overlayHeatmapAndLines := ownHeatmapCount == 1 && ownScalarCount > 0
    
            for _, item := range prelim {
                displayMnemonic := item.mnemonic
                if item.hasOverride && strings.TrimSpace(item.override.Mnemonic) != "" {
                    displayMnemonic = strings.TrimSpace(item.override.Mnemonic)
                }
    
                baseKey := deriveOutputKey(cfg.Key, meta.Mnemonic, item.mnemonic, item.outputIdx, outputCount, item.override)
                seriesKey := chart.UniqueKey(baseKey, usedKeys)
    
                groupKey := ""
                if item.dest == destOwn {
                    groupKey = resolveOwnPaneGroupKey(
                        indIdx,
                        item.outputIdx,
                        item.outShape,
                        item.role,
                        item.override.Group,
                        overlayHeatmapAndLines,
                        hasOwnOscillator,
                        hasOwnBoundedOscillator,
                    )
                }
    
                allSpecs = append(allSpecs, resolvedOutputSpec{
                    indicatorIdx: indIdx,
                    outputIdx:    item.outputIdx,
                    seriesKey:    seriesKey,
                    mnemonic:     displayMnemonic,
                    description:  item.description,
                    outputShape:  item.outShape,
                    role:         item.role,
                    targetPane:   item.dest,
                    groupKey:     groupKey,
                    override:     item.override,
                    hasOverride:  item.hasOverride,
                })
            }
        }
    
        return allSpecs, nil
    }
    
    func resolveOwnPaneGroupKey(
        indIdx, outIdx int,
        outShape shape.Shape,
        role core.Role,
        explicitGroup string,
        overlayHeatmapAndLines bool,
        hasOwnOscillator bool,
    /usr/bin/pandoc
    ✓ • 137ms

## Assistant

The publisher lists May pages 8–11, not 9–11. I’ll use the catalog range and document the discrepancy.

## Activity

    $ sed -n '1,6p;130,135p' notes/indicators/john-ehlers/ultimate-smoother/assets/ramp-reversal.csv; node -e 'for(const index of [104,128,193,488,512,584,768,832,896,960,1023])console.log(index,new Date(Date.UTC(2025,0,1+index)).toISOString().slice(0,10))'; rg 'description|include|selection' notes/indicators/john-ehlers/ultimate-smoother/assets/s01.json; ls /usr/share/javascript |rg 'math'; python3 -c 'import importlib.util; print([mod for mod in ["bibtexparser","pybtex","PIL","numpy","lxml"] if importlib.util.find_spec(mod)])'; which convert; cat notes/indicators/shared/skills/indicator-description/templates/description.md
    # Sawtooth (scalar, 256 samples, day1)
    # 100 + 31.75∙sawtooth(linear, L=128, bidir)
    # time;value
    2025-01-02;100
    2025-01-03;100.25
    2025-01-06;100.5
    2025-06-27;131.5
    2025-06-30;131.75
    2025-07-01;131.75
    2025-07-02;131.5
    2025-07-03;131.25
    2025-07-04;131
    104 2025-04-15
    128 2025-05-09
    193 2025-07-13
    488 2026-05-04
    512 2026-05-28
    584 2026-08-08
    768 2027-02-08
    832 2027-04-13
    896 2027-06-16
    960 2027-08-19
    1023 2027-10-21
        "description": "Ultimate Smoother: three critical periods on ANT one-minute trade prices",
        "include": "../../../shared/data/ant-settings.json",
    ['PIL', 'numpy']
    /usr/bin/convert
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
    ✓ • 12ms

## Assistant

I’ll add the study settings, reproducible inputs, and chart runner now.

## Activity

    $ apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: notes/indicators/john-ehlers/ultimate-bands/assets/run.sh
        +#!/usr/bin/env bash
        +set -euo pipefail
        +assets=$(cd "$(dirname "$0")" && pwd)
        +shared=$(cd "${INDICATOR_SHARED:-$assets/../../../shared}" && pwd)
        +scripts="$shared/skills/indicator-description/scripts"
        +for recipe in step-up ramp-reversal; do
        +    node "$scripts/generate-synthetic.cjs" "$assets/$recipe.json" "$assets/$recipe.csv"
        +done
        +node "$assets/signals.cjs"
        +charts=()
        +for settings in "$assets"/s[0-9][0-9].json; do
        +    name=$(basename "$settings" .json)
        +    "$shared/make-study.sh" "$assets" "$name"
        +    charts+=("$assets/$name.html")
        +done
        +if [[ ${1:-} == --svg ]]; then
        +    node "$scripts/export-svg.cjs" "${charts[@]}"
        +fi
        *** Add File: notes/indicators/john-ehlers/ultimate-bands/assets/step-up.json
        +{
        +    "entityKind": "scalar",
        +    "generatorKind": "step",
        +    "sampleCount": 384,
        +    "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        +    "step": { "value1": 100, "length1": 128, "value2": 110, "length2": 256 }
        +}
        *** Add File: notes/indicators/john-ehlers/ultimate-bands/assets/ramp-reversal.json
        +{
        +    "entityKind": "scalar",
        +    "generatorKind": "sawtooth",
        +    "sampleCount": 256,
        +    "waveform": { "waveformSamples": 128, "noiseAmplitudeFraction": 0, "repetitionsCount": 1 },
        +    "sawtooth": { "minimalValue": 100, "amplitude": 31.75, "sawtoothShape": "linear", "isBiDirectional": true }
        +}
        *** Add File: notes/indicators/john-ehlers/ultimate-bands/assets/signals.cjs
        +'use strict';
        +
        +const { writeFileSync } = require('node:fs');
        +const { join } = require('node:path');
        +
        +function signal(name, count, value) {
        +    const rows = Array.from({ length: count }, (_, index) => {
        +        const date = new Date(Date.UTC(2021, 0, index + 1)).toISOString().slice(0, 10);
        +        return `${date};${value(index)}`;
        +    });
        +    writeFileSync(join(__dirname, `${name}.csv`), rows.join('\n') + '\n');
        +}
        +
        +function tone(index, period, amplitude) {
        +    return 100 + amplitude * Math.sin(2 * Math.PI * (index % period) / period);
        +}
        +
        +signal('impulse', 384, index => index === 128 ? 110 : 100);
        +signal('amplitude-change', 1024, index => tone(index, 8, index < 512 ? 1 : 4));
        +for (const period of [8, 64]) {
        +    signal(`tone-${period}`, 1024, index => tone(index, period, 2));
        +}
        *** Add File: notes/indicators/john-ehlers/ultimate-bands/assets/s01.json
        +{
        +    "description": "Ultimate Bands on ANT: price, center and one residual RMS on either side",
        +    "include": "../../../shared/data/ant-settings.json",
        +    "layout": { "linearView": "line", "timeTicksFormat": "%H:%M", "pricePaneHeight": 360, "indicatorPaneHeight": 155 },
        +    "indicators": [
        +        {
        +            "identifier": "ultimateBands", "params": { "length": 20, "numStandardDeviations": 1 },
        +            "outputs": {
        +                "0": { "mnemonic": "Center 20", "color": "#81c784", "width": 2 },
        +                "1": { "mnemonic": "Residual RMS 20", "color": "#81c784", "width": 2 },
        +                "2": { "mnemonic": "Upper", "color": "#ffcc80", "width": 1.6, "dash": "6,2" },
        +                "3": { "mnemonic": "Lower", "color": "#ffcc80", "width": 1.6, "dash": "6,2" },
        +                "4": { "enabled": false }
        +            }
        +        }
        +    ]
        +}
        *** Add File: notes/indicators/john-ehlers/ultimate-bands/assets/s02.json
        +{
        +    "description": "Permanent step at sample 128: center above, residual RMS below",
        +    "data": { "file": "./step-up.csv", "type": "scalar", "key": "input", "mnemonic": "Step", "delimiter": ";", "hasHeader": false },
        +    "layout": {
        +        "nav": true, "linearView": "line", "volumeInPricePane": false, "interpolation": "linear",
        +        "pricePaneHeight": 315, "indicatorPaneHeight": 185, "margin": { "right": 36 }, "timeTicksFormat": "%b %d",
        +        "selection": { "from": "2025-06-13", "to": "2025-10-10" }
        +    },
        +    "indicators": [
        +        {
        +            "identifier": "ultimateBands", "params": { "length": 10, "numStandardDeviations": 1 },
        +            "outputs": {
        +                "0": { "mnemonic": "Center 10", "color": "#ffb74d", "width": 2, "dash": "5,2" },
        +                "1": { "mnemonic": "RMS 10", "group": "rms", "color": "#ffb74d", "width": 2, "dash": "5,2" },
        +                "2": { "enabled": false }, "3": { "enabled": false }, "4": { "enabled": false }
        +            }
        +        },
        +        {
        +            "identifier": "ultimateBands", "params": { "length": 20, "numStandardDeviations": 1 },
        +            "outputs": {
        +                "0": { "mnemonic": "Center 20", "color": "#81c784", "width": 2.2 },
        +                "1": { "mnemonic": "RMS 20", "group": "rms", "color": "#81c784", "width": 2.2 },
        +                "2": { "enabled": false }, "3": { "enabled": false }, "4": { "enabled": false }
        +            }
        +        },
        +        {
        +            "identifier": "ultimateBands", "params": { "length": 40, "numStandardDeviations": 1 },
        +            "outputs": {
        +                "0": { "mnemonic": "Center 40", "color": "#ce93d8", "width": 2, "dash": "10,3" },
        +                "1": { "mnemonic": "RMS 40", "group": "rms", "color": "#ce93d8", "width": 2, "dash": "10,3" },
        +                "2": { "enabled": false }, "3": { "enabled": false }, "4": { "enabled": false }
        +            }
        +        }
        +    ]
        +}
        *** Add File: notes/indicators/john-ehlers/ultimate-bands/assets/s03.json
        +{
        +    "description": "ANT: changing the shared length changes both the center and the residual RMS",
        +    "include": "../../../shared/data/ant-settings.json",
        +    "layout": { "linearView": "line", "timeTicksFormat": "%H:%M", "pricePaneHeight": 350, "indicatorPaneHeight": 180 },
        +    "indicators": [
        +        {
        +            "identifier": "ultimateBands", "params": { "length": 10, "numStandardDeviations": 1 },
        +            "outputs": {
        +                "0": { "mnemonic": "Center 10", "color": "#ffb74d", "width": 2, "dash": "5,2" },
        +                "1": { "mnemonic": "RMS 10", "group": "rms", "color": "#ffb74d", "width": 2, "dash": "5,2" },
        +                "2": { "enabled": false }, "3": { "enabled": false }, "4": { "enabled": false }
        +            }
        +        },
        +        {
        +            "identifier": "ultimateBands", "params": { "length": 20, "numStandardDeviations": 1 },
        +            "outputs": {
        +                "0": { "mnemonic": "Center 20", "color": "#81c784", "width": 2.2 },
        +                "1": { "mnemonic": "RMS 20", "group": "rms", "color": "#81c784", "width": 2.2 },
        +                "2": { "enabled": false }, "3": { "enabled": false }, "4": { "enabled": false }
        +            }
        +        },
        +        {
        +            "identifier": "ultimateBands", "params": { "length": 40, "numStandardDeviations": 1 },
        +            "outputs": {
        +                "0": { "mnemonic": "Center 40", "color": "#ce93d8", "width": 2, "dash": "10,3" },
        +                "1": { "mnemonic": "RMS 40", "group": "rms", "color": "#ce93d8", "width": 2, "dash": "10,3" },
        +                "2": { "enabled": false }, "3": { "enabled": false }, "4": { "enabled": false }
        +            }
        +        }
        +    ]
        +}
        *** Add File: notes/indicators/john-ehlers/ultimate-bands/assets/s04.json
        +{
        +    "description": "ANT: nested boundaries at 0.5, 1 and 2 times the same 20-sample residual RMS",
        +    "include": "s01.json",
        +    "indicators": [
        +        {
        +            "identifier": "ultimateBands", "params": { "length": 20, "numStandardDeviations": 0.5 },
        +            "outputs": {
        +                "0": { "enabled": false }, "1": { "enabled": false }, "4": { "enabled": false },
        +                "2": { "mnemonic": "+0.5", "color": "#ffb74d", "dash": "3,3", "width": 1.5 },
        +                "3": { "mnemonic": "−0.5", "color": "#ffb74d", "dash": "3,3", "width": 1.5 }
        +            }
        +        },
        +        {
        +            "identifier": "ultimateBands", "params": { "length": 20, "numStandardDeviations": 1 },
        +            "outputs": {
        +                "0": { "mnemonic": "Center 20", "color": "#eeeeee", "width": 1.5 },
        +                "1": { "mnemonic": "Shared RMS 20", "color": "#81c784", "width": 2 },
        +                "2": { "mnemonic": "+1", "color": "#81c784", "width": 1.5 },
        +                "3": { "mnemonic": "−1", "color": "#81c784", "width": 1.5 },
        +                "4": { "enabled": false }
        +            }
        +        },
        +        {
        +            "identifier": "ultimateBands", "params": { "length": 20, "numStandardDeviations": 2 },
        +            "outputs": {
        +                "0": { "enabled": false }, "1": { "enabled": false }, "4": { "enabled": false },
        +                "2": { "mnemonic": "+2", "color": "#ce93d8", "dash": "10,3", "width": 1.8 },
        +                "3": { "mnemonic": "−2", "color": "#ce93d8", "dash": "10,3", "width": 1.8 }
        +            }
        +        }
        +    ]
        +}
        *** Add File: notes/indicators/john-ehlers/ultimate-bands/assets/s05.json
        +{
        +    "include": "s02.json",
        +    "description": "A single observation at 110: the price returns before the width contracts",
        +    "data": { "file": "./impulse.csv", "mnemonic": "Impulse" },
        +    "layout": { "selection": { "from": "2021-04-25", "to": "2021-07-18" } }
        +}
        *** Add File: notes/indicators/john-ehlers/ultimate-bands/assets/s06.json
        +{
        +    "include": "s02.json",
        +    "description": "Period 8 at a fixed mean: amplitude increases from 1 to 4 at sample 512",
        +    "data": { "file": "./amplitude-change.csv", "mnemonic": "Amplitude change" },
        +    "layout": { "selection": { "from": "2022-05-04", "to": "2022-08-08" } }
        +}
        *** Add File: notes/indicators/john-ehlers/ultimate-bands/assets/s07.json
        +{
        +    "include": "s02.json",
        +    "description": "Eight-sample sinusoid: residual RMS over whole and partial cycles",
        +    "data": { "file": "./tone-8.csv", "mnemonic": "Period 8" },
        +    "layout": { "selection": { "from": "2023-08-19", "to": "2023-10-21" } }
        +}
        *** Add File: notes/indicators/john-ehlers/ultimate-bands/assets/s08.json
        +{
        +    "include": "s02.json",
        +    "description": "Sixty-four-sample sinusoid: tracking error and the changing width",
        +    "data": { "file": "./tone-64.csv", "mnemonic": "Period 64" },
        +    "layout": { "selection": { "from": "2023-06-16", "to": "2023-10-21" } }
        +}
        *** Add File: notes/indicators/john-ehlers/ultimate-bands/assets/s09.json
        +{
        +    "include": "s02.json",
        +    "description": "A ramp reverses after two equal highs: the residual responds to the change in slope",
        +    "data": { "file": "./ramp-reversal.csv", "mnemonic": "Reversal" },
        +    "layout": { "selection": { "from": "2025-05-30", "to": "2025-10-10" } }
        +}
        *** End Patch
        PATCH
        cd notes/indicators/john-ehlers/ultimate-bands && NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules bash assets/run.sh --svg
    Success. Updated the following files:
    A notes/indicators/john-ehlers/ultimate-bands/assets/run.sh
    A notes/indicators/john-ehlers/ultimate-bands/assets/step-up.json
    A notes/indicators/john-ehlers/ultimate-bands/assets/ramp-reversal.json
    A notes/indicators/john-ehlers/ultimate-bands/assets/signals.cjs
    A notes/indicators/john-ehlers/ultimate-bands/assets/s01.json
    A notes/indicators/john-ehlers/ultimate-bands/assets/s02.json
    A notes/indicators/john-ehlers/ultimate-bands/assets/s03.json
    A notes/indicators/john-ehlers/ultimate-bands/assets/s04.json
    A notes/indicators/john-ehlers/ultimate-bands/assets/s05.json
    A notes/indicators/john-ehlers/ultimate-bands/assets/s06.json
    A notes/indicators/john-ehlers/ultimate-bands/assets/s07.json
    A notes/indicators/john-ehlers/ultimate-bands/assets/s08.json
    A notes/indicators/john-ehlers/ultimate-bands/assets/s09.json
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/step-up.csv: Step (scalar, 384 samples, day1), step(100[128] ➜ 110[256])
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/ramp-reversal.csv: Sawtooth (scalar, 256 samples, day1), 100 + 31.75∙sawtooth(linear, L=128, bidir)
    wrote /tmp/tmp.s2gIqOEr9I/chart-data.json and /tmp/tmp.s2gIqOEr9I/chart-layout.json
    wrote /tmp/tmp.O9lNl1CWV0/chart-data.json and /tmp/tmp.O9lNl1CWV0/chart-layout.json
    wrote /tmp/tmp.xgiBaJsIbJ/chart-data.json and /tmp/tmp.xgiBaJsIbJ/chart-layout.json
    wrote /tmp/tmp.6qcCV6Q81m/chart-data.json and /tmp/tmp.6qcCV6Q81m/chart-layout.json
    wrote /tmp/tmp.iWGDCx9f1t/chart-data.json and /tmp/tmp.iWGDCx9f1t/chart-layout.json
    wrote /tmp/tmp.5luU6EvcON/chart-data.json and /tmp/tmp.5luU6EvcON/chart-layout.json
    wrote /tmp/tmp.YOSX31vnL1/chart-data.json and /tmp/tmp.YOSX31vnL1/chart-layout.json
    wrote /tmp/tmp.c9GmD9lmv7/chart-data.json and /tmp/tmp.c9GmD9lmv7/chart-layout.json
    wrote /tmp/tmp.TukqOatywz/chart-data.json and /tmp/tmp.TukqOatywz/chart-layout.json
    browserType.launch: Target page, context or browser has been closed
    Browser logs:
    
    <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-zjHDAj --remote-debugging-pipe --no-startup-window
    <launched> pid=248
    [pid=248][err] [1231/143847.283066:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
    Call log:
      - <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-zjHDAj --remote-debugging-pipe --no-startup-window
      - <launched> pid=248
      - [pid=248][err] [1231/143847.283066:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
      - [pid=248] <gracefully close start>
      - [pid=248] <kill>
      - [pid=248] <will force kill>
      - [pid=248] <process did exit: exitCode=null, signal=SIGTRAP>
      - [pid=248] starting temporary directories cleanup
      - [pid=248] finished temporary directories cleanup
      - [pid=248] <gracefully close end>
    
    Check Playwright and Chromium, or use Save SVG in the viewer.
    ✗ (1) • 1.17s

## Activity

    $ NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules bash assets/run.sh --svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/step-up.csv: Step (scalar, 384 samples, day1), step(100[128] ➜ 110[256])
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/ramp-reversal.csv: Sawtooth (scalar, 256 samples, day1), 100 + 31.75∙sawtooth(linear, L=128, bidir)
    wrote /tmp/tmp.utXWymiyXK/chart-data.json and /tmp/tmp.utXWymiyXK/chart-layout.json
    wrote /tmp/tmp.j8vvzGSC7i/chart-data.json and /tmp/tmp.j8vvzGSC7i/chart-layout.json
    wrote /tmp/tmp.BaFRfH4rsY/chart-data.json and /tmp/tmp.BaFRfH4rsY/chart-layout.json
    wrote /tmp/tmp.IdyHuBY2td/chart-data.json and /tmp/tmp.IdyHuBY2td/chart-layout.json
    wrote /tmp/tmp.7HX5FJocS0/chart-data.json and /tmp/tmp.7HX5FJocS0/chart-layout.json
    wrote /tmp/tmp.vzZDriM9cG/chart-data.json and /tmp/tmp.vzZDriM9cG/chart-layout.json
    wrote /tmp/tmp.rQDwmrYFar/chart-data.json and /tmp/tmp.rQDwmrYFar/chart-layout.json
    wrote /tmp/tmp.Vk51yJmVPR/chart-data.json and /tmp/tmp.Vk51yJmVPR/chart-layout.json
    wrote /tmp/tmp.XeEN9IWNaX/chart-data.json and /tmp/tmp.XeEN9IWNaX/chart-layout.json
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s02.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s03.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s04.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s05.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s06.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s07.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s08.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s09.svg
    ✓ • 4.19s

## Activity

    $ assets=notes/indicators/john-ehlers/ultimate-bands/assets; scratch=/tmp/ulb.9HQ8xL; for file in "$assets"/s0?.json; do go/istudy "$file" "$scratch/$(basename "$file" .json)"; done; head -c 540 $scratch/s01-data.json; head -c 950 $scratch/s02-layout.json; ls -l $assets/*svg; node -e 'for (const idx of [1,2,4]){const data=require(`/tmp/ulb.9HQ8xL/s0${idx}-data.json`); console.log(Object.keys(data),Object.keys(data.series), Object.values(data.series).map(item=>[item.key,item.mnemonic, Object.keys(item)]))}'
    wrote /tmp/ulb.9HQ8xL/s01-data.json and /tmp/ulb.9HQ8xL/s01-layout.json
    wrote /tmp/ulb.9HQ8xL/s02-data.json and /tmp/ulb.9HQ8xL/s02-layout.json
    wrote /tmp/ulb.9HQ8xL/s03-data.json and /tmp/ulb.9HQ8xL/s03-layout.json
    wrote /tmp/ulb.9HQ8xL/s04-data.json and /tmp/ulb.9HQ8xL/s04-layout.json
    wrote /tmp/ulb.9HQ8xL/s05-data.json and /tmp/ulb.9HQ8xL/s05-layout.json
    wrote /tmp/ulb.9HQ8xL/s06-data.json and /tmp/ulb.9HQ8xL/s06-layout.json
    wrote /tmp/ulb.9HQ8xL/s07-data.json and /tmp/ulb.9HQ8xL/s07-layout.json
    wrote /tmp/ulb.9HQ8xL/s08-data.json and /tmp/ulb.9HQ8xL/s08-layout.json
    wrote /tmp/ulb.9HQ8xL/s09-data.json and /tmp/ulb.9HQ8xL/s09-layout.json
    {
      "description": "Ultimate Bands on ANT: price, center and one residual RMS on either side",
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
              "volume"{
      "axisLeft": true,
      "axisRight": false,
      "crosshair": true,
      "description": "Permanent step at sample 128: center above, residual RMS below",
      "indicatorPanes": [
        {
          "height": 185,
          "lines": [
            {
              "color": "#ffb74d",
              "dash": "5,2",
              "interpolation": "linear",
              "series": "ulb-sd-10-1",
              "width": 2
            },
            {
              "color": "#81c784",
              "interpolation": "linear",
              "series": "ulb-sd-20-1",
              "width": 2.2
            },
            {
              "color": "#ce93d8",
              "dash": "10,3",
              "interpolation": "linear",
              "series": "ulb-sd-40-1",
              "width": 2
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
        "right": 36,
        "top": 5
      },
      "nav": true,
      "navigationPane": {
        "hasArea": true-rw-r--r-- 1 dev dev 598642 Dec 31 14:39 notes/indicators/john-ehlers/ultimate-bands/assets/s01.svg
    -rw-r--r-- 1 dev dev  97653 Dec 31 14:39 notes/indicators/john-ehlers/ultimate-bands/assets/s02.svg
    -rw-r--r-- 1 dev dev 674469 Dec 31 14:39 notes/indicators/john-ehlers/ultimate-bands/assets/s03.svg
    -rw-r--r-- 1 dev dev 737200 Dec 31 14:39 notes/indicators/john-ehlers/ultimate-bands/assets/s04.svg
    -rw-r--r-- 1 dev dev 101413 Dec 31 14:39 notes/indicators/john-ehlers/ultimate-bands/assets/s05.svg
    -rw-r--r-- 1 dev dev 245182 Dec 31 14:39 notes/indicators/john-ehlers/ultimate-bands/assets/s06.svg
    -rw-r--r-- 1 dev dev 249303 Dec 31 14:39 notes/indicators/john-ehlers/ultimate-bands/assets/s07.svg
    -rw-r--r-- 1 dev dev 250788 Dec 31 14:39 notes/indicators/john-ehlers/ultimate-bands/assets/s08.svg
    -rw-r--r-- 1 dev dev  73589 Dec 31 14:39 notes/indicators/john-ehlers/ultimate-bands/assets/s09.svg
    [ 'description', 'series' ] [
      'ant',
      'ulb-20-1',
      'ulb-sd-20-1',
      'ulb-upper-20-1',
      'ulb-lower-20-1'
    ] [
      [
        undefined,
        'ANT@NASDAQ-GS, US03703U1079, 1min',
        [ 'type', 'mnemonic', 'description', 'data' ]
      ],
      [
        undefined,
        'Center 20',
        [ 'type', 'mnemonic', 'description', 'data' ]
      ],
      [
        undefined,
        'Residual RMS 20',
        [ 'type', 'mnemonic', 'description', 'data' ]
      ],
      [ undefined, 'Upper', [ 'type', 'mnemonic', 'description', 'data' ] ],
      [ undefined, 'Lower', [ 'type', 'mnemonic', 'description', 'data' ] ]
    ]
    [ 'description', 'series' ] [
      'input',
      'ulb-10-1',
      'ulb-sd-10-1',
      'ulb-20-1',
      'ulb-sd-20-1',
      'ulb-40-1',
      'ulb-sd-40-1'
    ] [
      [ undefined, 'Step', [ 'type', 'mnemonic', 'data' ] ],
      [
        undefined,
        'Center 10',
        [ 'type', 'mnemonic', 'description', 'data' ]
      ],
      [
        undefined,
        'RMS 10',
        [ 'type', 'mnemonic', 'description', 'data' ]
      ],
      [
        undefined,
        'Center 20',
        [ 'type', 'mnemonic', 'description', 'data' ]
      ],
      [
        undefined,
        'RMS 20',
        [ 'type', 'mnemonic', 'description', 'data' ]
      ],
      [
        undefined,
        'Center 40',
        [ 'type', 'mnemonic', 'description', 'data' ]
      ],
      [
        undefined,
        'RMS 40',
        [ 'type', 'mnemonic', 'description', 'data' ]
      ]
    ]
    [ 'description', 'series' ] [
      'ant',
      'ulb-upper-20-0-5',
      'ulb-lower-20-0-5',
      'ulb-20-1',
      'ulb-sd-20-1',
      'ulb-upper-20-1',
      'ulb-lower-20-1',
      'ulb-upper-20-2',
      'ulb-lower-20-2'
    ] [
      [
        undefined,
        'ANT@NASDAQ-GS, US03703U1079, 1min',
        [ 'type', 'mnemonic', 'description', 'data' ]
      ],
      [ undefined, '+0.5', [ 'type', 'mnemonic', 'description', 'data' ] ],
      [ undefined, '−0.5', [ 'type', 'mnemonic', 'description', 'data' ] ],
      [
        undefined,
        'Center 20',
        [ 'type', 'mnemonic', 'description', 'data' ]
      ],
      [
        undefined,
        'Shared RMS 20',
        [ 'type', 'mnemonic', 'description', 'data' ]
      ],
      [ undefined, '+1', [ 'type', 'mnemonic', 'description', 'data' ] ],
      [ undefined, '−1', [ 'type', 'mnemonic', 'description', 'data' ] ],
      [ undefined, '+2', [ 'type', 'mnemonic', 'description', 'data' ] ],
      [ undefined, '−2', [ 'type', 'mnemonic', 'description', 'data' ] ]
    ]
    ✓ • 230ms

## Assistant

All nine charts exported. I’ll check their values against independent calculations and the other four ports.

## Activity

    $ scratch=/tmp/ulb.9HQ8xL; assets=notes/indicators/john-ehlers/ultimate-bands/assets; head -c 540 $scratch/s02-data.json; node -e 'console.log(require("/tmp/ulb.9HQ8xL/s02-data.json").series["ulb-20-1"].data[0])'; for num in 01 02 07; do PYTHONDONTWRITEBYTECODE=1 python3 -m py.cmd.istudy "$assets/s$num.json" "$scratch/python$num"; node --no-warnings --loader ./ts/loader.js ts/dist/cmd/istudy/main.js "$assets/s$num.json" "$scratch/ts$num"; rs/target/debug/istudy "$assets/s$num.json" "$scratch/rs$num"; zig/zig-out/bin/istudy "$assets/s$num.json" "$scratch/zig$num"; done; head -c 340 $assets/s01.svg; ls -la /tmp/ulb.9HQ8xL/*01-data*; ls -la /tmp | rg -i 'mathjax|katex|bibtex' |head
    {
      "description": "Permanent step at sample 128: center above, residual RMS below",
      "series": {
        "input": {
          "type": "scalar",
          "mnemonic": "Step",
          "data": [
            {
              "time": "2025-01-02T00:00:00",
              "value": 100
            },
            {
              "time": "2025-01-03T00:00:00",
              "value": 100
            },
            {
              "time": "2025-01-06T00:00:00",
              "value": 100
            },
            {
              "time": "2025-01-07T00:00:00",
              "value": 100
            },
            {
              { time: '2025-01-02T00:00:00', value: 100 }
    wrote /tmp/ulb.9HQ8xL/python01-data.json and /tmp/ulb.9HQ8xL/python01-layout.json
    wrote /tmp/ulb.9HQ8xL/ts01-data.json and /tmp/ulb.9HQ8xL/ts01-layout.json
    wrote /tmp/ulb.9HQ8xL/rs01-data.json and /tmp/ulb.9HQ8xL/rs01-layout.json
    wrote /tmp/ulb.9HQ8xL/zig01-data.json and /tmp/ulb.9HQ8xL/zig01-layout.json
    wrote /tmp/ulb.9HQ8xL/python02-data.json and /tmp/ulb.9HQ8xL/python02-layout.json
    wrote /tmp/ulb.9HQ8xL/ts02-data.json and /tmp/ulb.9HQ8xL/ts02-layout.json
    wrote /tmp/ulb.9HQ8xL/rs02-data.json and /tmp/ulb.9HQ8xL/rs02-layout.json
    wrote /tmp/ulb.9HQ8xL/zig02-data.json and /tmp/ulb.9HQ8xL/zig02-layout.json
    wrote /tmp/ulb.9HQ8xL/python07-data.json and /tmp/ulb.9HQ8xL/python07-layout.json
    wrote /tmp/ulb.9HQ8xL/ts07-data.json and /tmp/ulb.9HQ8xL/ts07-layout.json
    wrote /tmp/ulb.9HQ8xL/rs07-data.json and /tmp/ulb.9HQ8xL/rs07-layout.json
    wrote /tmp/ulb.9HQ8xL/zig07-data.json and /tmp/ulb.9HQ8xL/zig07-layout.json
    <svg preserveAspectRatio="xMinYMin meet" width="1416" height="629" viewBox="0 0 1416 629" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"><style>
          text { fill: #e0e0e0; font-family: Arial, Helvetica, sans-serif; }
          .axis path, .axis line { stroke: #aaa; }
          .axis text { fill: #aaa; }
          path.-rw-r--r-- 1 dev dev 1072280 Dec 31 14:39 /tmp/ulb.9HQ8xL/python01-data.json
    -rw-r--r-- 1 dev dev 1072280 Dec 31 14:39 /tmp/ulb.9HQ8xL/rs01-data.json
    -rw-r--r-- 1 dev dev 1072280 Dec 31 14:39 /tmp/ulb.9HQ8xL/s01-data.json
    -rw-r--r-- 1 dev dev 1072280 Dec 31 14:39 /tmp/ulb.9HQ8xL/ts01-data.json
    -rw-r--r-- 1 dev dev 1072280 Dec 31 14:39 /tmp/ulb.9HQ8xL/zig01-data.json
    ✓ • 4.56s

## Reasoning

I'm thinking about writing a measurement script as a local artifact. A small check.py could help generate independent data effectively, and I'll consider the time and cost involved in this process.

## Activity

    $ scratch=/tmp/ulb.9HQ8xL; assets=notes/indicators/john-ehlers/ultimate-bands/assets; for num in 03 04 05 06 08 09; do PYTHONDONTWRITEBYTECODE=1 python3 -m py.cmd.istudy "$assets/s$num.json" "$scratch/python$num"; node --no-warnings --loader ./ts/loader.js ts/dist/cmd/istudy/main.js "$assets/s$num.json" "$scratch/ts$num"; rs/target/debug/istudy "$assets/s$num.json" "$scratch/rs$num"; zig/zig-out/bin/istudy "$assets/s$num.json" "$scratch/zig$num"; done; cd "$scratch"; for num in 0{1..9}; do for language in python ts rs zig; do cmp "s$num-data.json" "$language$num-data.json"; done; done
    wrote /tmp/ulb.9HQ8xL/python03-data.json and /tmp/ulb.9HQ8xL/python03-layout.json
    wrote /tmp/ulb.9HQ8xL/ts03-data.json and /tmp/ulb.9HQ8xL/ts03-layout.json
    wrote /tmp/ulb.9HQ8xL/rs03-data.json and /tmp/ulb.9HQ8xL/rs03-layout.json
    wrote /tmp/ulb.9HQ8xL/zig03-data.json and /tmp/ulb.9HQ8xL/zig03-layout.json
    wrote /tmp/ulb.9HQ8xL/python04-data.json and /tmp/ulb.9HQ8xL/python04-layout.json
    wrote /tmp/ulb.9HQ8xL/ts04-data.json and /tmp/ulb.9HQ8xL/ts04-layout.json
    wrote /tmp/ulb.9HQ8xL/rs04-data.json and /tmp/ulb.9HQ8xL/rs04-layout.json
    wrote /tmp/ulb.9HQ8xL/zig04-data.json and /tmp/ulb.9HQ8xL/zig04-layout.json
    wrote /tmp/ulb.9HQ8xL/python05-data.json and /tmp/ulb.9HQ8xL/python05-layout.json
    wrote /tmp/ulb.9HQ8xL/ts05-data.json and /tmp/ulb.9HQ8xL/ts05-layout.json
    wrote /tmp/ulb.9HQ8xL/rs05-data.json and /tmp/ulb.9HQ8xL/rs05-layout.json
    wrote /tmp/ulb.9HQ8xL/zig05-data.json and /tmp/ulb.9HQ8xL/zig05-layout.json
    wrote /tmp/ulb.9HQ8xL/python06-data.json and /tmp/ulb.9HQ8xL/python06-layout.json
    wrote /tmp/ulb.9HQ8xL/ts06-data.json and /tmp/ulb.9HQ8xL/ts06-layout.json
    wrote /tmp/ulb.9HQ8xL/rs06-data.json and /tmp/ulb.9HQ8xL/rs06-layout.json
    wrote /tmp/ulb.9HQ8xL/zig06-data.json and /tmp/ulb.9HQ8xL/zig06-layout.json
    wrote /tmp/ulb.9HQ8xL/python08-data.json and /tmp/ulb.9HQ8xL/python08-layout.json
    wrote /tmp/ulb.9HQ8xL/ts08-data.json and /tmp/ulb.9HQ8xL/ts08-layout.json
    wrote /tmp/ulb.9HQ8xL/rs08-data.json and /tmp/ulb.9HQ8xL/rs08-layout.json
    wrote /tmp/ulb.9HQ8xL/zig08-data.json and /tmp/ulb.9HQ8xL/zig08-layout.json
    wrote /tmp/ulb.9HQ8xL/python09-data.json and /tmp/ulb.9HQ8xL/python09-layout.json
    wrote /tmp/ulb.9HQ8xL/ts09-data.json and /tmp/ulb.9HQ8xL/ts09-layout.json
    wrote /tmp/ulb.9HQ8xL/rs09-data.json and /tmp/ulb.9HQ8xL/rs09-layout.json
    wrote /tmp/ulb.9HQ8xL/zig09-data.json and /tmp/ulb.9HQ8xL/zig09-layout.json
    s02-data.json python02-data.json differ: byte 82218, line 3736
    s02-data.json rs02-data.json differ: byte 83475, line 3784
    s02-data.json zig02-data.json differ: byte 83475, line 3784
    s05-data.json python05-data.json differ: byte 83353, line 3736
    s05-data.json rs05-data.json differ: byte 84506, line 3780
    s05-data.json zig05-data.json differ: byte 84506, line 3780
    s09-data.json python09-data.json differ: byte 63513, line 2696
    s09-data.json rs09-data.json differ: byte 48326, line 2108
    s09-data.json zig09-data.json differ: byte 48326, line 2108
    ✗ (1) • 10.56s

## Activity

    $ cd /tmp/ulb.9HQ8xL && python3 - <<'PY'
        import json, itertools, math, cmath
        for num in [1,3,4,2,5,6,7,8,9]:
            series=json.load(open(f's{num:02d}-data.json'))['series']; rows=next(iter(series.values()))['data']; times=[row['time'][11:16] for row in rows]; prices=[row.get('price',row.get('value')) for row in rows]; print('STUDY',num,len(rows));
            def vals(key):return [row['value'] for row in series[key]['data']]
            for length in ([20] if num in [1,4] else [10,20,40]):
                mid=vals(f'ulb-{length}-1'); rms=vals(f'ulb-sd-{length}-1'); error=[price-center for price,center in zip(prices,mid)]; print(length,end=' ')
                if num in [1,3,4]:
                    view=[idx for idx,row in enumerate(rows) if '2026-12-11T09:15:00'<=row['time']<='2026-12-11T16:15:00']; peak=max(view,key=rms.__getitem__); print(len(view),'peak',times[peak],rms[peak], 'mean',sum(rms[idx] for idx in view)/len(view));
                    if num==1:
                        for mult in [0.5,1,2]: print(mult, sum(abs(error[idx])>rms[idx]*mult for idx in view),sum(error[idx]>rms[idx]*mult for idx in view));
                        events=[]
                        for direction,group in itertools.groupby(view,lambda idx: 1 if error[idx]>rms[idx] else -1 if error[idx]<-rms[idx] else 0):
                            indices=list(group); idx=indices[0]; end=indices[-1];
                            if direction and idx+10<=view[-1]: events.append((len(indices),times[idx],times[end],direction,*[round(val,4) for val in [prices[idx],mid[idx],rms[idx],mid[idx]+direction*rms[idx],prices[end],prices[idx+1],prices[idx+10],mid[idx]-mid[idx-1],mid[idx-1]-mid[idx-2]]]))
                        print('longest',*sorted(events,reverse=True)[:5],sep='\n'); print('brief',*sorted([item for item in events if item[0]==1],key=lambda item: item[3]*(item[10]-item[4]))[:5],sep='\n');
                if num in [2,5,9]:
                    width=rms[128:]; centers=mid[128:]; print('center0',centers[0], 'rms0',width[0], 'width peak, offset',max(width),width.index(max(width)), 'exit', width[length-1],width[length], 'tail',width[-1], 'max tracking',max(abs(val) for val in error[128:]))
                    if num==2: print('overshoot %, peak, settle', (max(centers)-110)*10,centers.index(max(centers)),max(idx for idx,val in enumerate(centers) if abs(val-110)>0.2)+1,'backdip',min(centers[centers.index(max(centers)):]),'rms <0.01',max(idx for idx,val in enumerate(width) if val>0.01)+1)
                    if num==9: print('ramp max',max(map(abs,error[:128])),'e peak after',max(error[128:]),min(error[128:]),'width before',rms[127]);
                if num==6: print('rms before/after',[(min(seq),max(seq))for seq in [rms[256:512],rms[768:]]]);
                if num in [7,8]:
                    period=8 if num==7 else 64; delay=cmath.exp(-2j*math.pi/period); angle=math.sqrt(2)*math.pi/length; decay=math.exp(-angle); second=2*decay*math.cos(angle); third=-decay**2; first=(1+second-third)/4; gain=first*(1-delay)**2/(1-second*delay-third*delay**2);print('ampl',2*abs(gain),'rms theory',math.sqrt(2)*abs(gain),'min,max',min(rms[512:]),max(rms[512:]),'outside',sum(abs(error[idx])>rms[idx] for idx in range(512,1024)), 'meas RMS',math.sqrt(sum(val**2 for val in error[512:])/512))
        PY
    STUDY 1 2048
    20 421 peak 09:49 0.8323304310753772 mean 0.2558495806810942
    0.5 260 118
    1 135 59
    2 25 11
    longest
    (5, '13:54', '13:58', -1, 119.6609, 119.8061, 0.092, 119.7141, 119.2, 119.58, 119.24, 0.0113, 0.0383)
    (5, '12:12', '12:16', -1, 118.765, 119.0373, 0.2612, 118.7761, 118.24, 118.5877, 117.725, 0.0777, 0.1951)
    (4, '15:18', '15:21', 1, 120.51, 120.2844, 0.1624, 120.4467, 120.78, 120.5, 119.8, -0.0182, -0.0683)
    (4, '12:04', '12:07', 1, 117.96, 117.5718, 0.3026, 117.8743, 118.56, 118.06, 118.5502, 0.0622, -0.0676)
    (4, '11:40', '11:43', -1, 118.44, 119.1092, 0.2442, 118.865, 117.895, 118.46, 117.57, -0.1656, 0.023)
    brief
    (1, '15:54', '15:54', -1, 119.91, 120.4519, 0.2903, 120.1616, 119.91, 121.295, 121.64, -0.1766, -0.0769)
    (1, '10:31', '10:31', 1, 120.89, 120.2851, 0.2122, 120.4973, 120.89, 120.61, 119.5938, 0.2138, 0.1153)
    (1, '10:18', '10:18', -1, 118.575, 118.9325, 0.2686, 118.6639, 118.575, 118.965, 119.87, -0.0627, 0.0542)
    (1, '09:58', '09:58', -1, 116.9704, 117.7903, 0.6496, 117.1407, 116.9704, 117.2389, 118.19, -0.2682, -0.1831)
    (1, '13:02', '13:02', -1, 117.2394, 117.3628, 0.1087, 117.254, 117.2394, 117.425, 118.12, -0.0898, -0.0583)
    STUDY 3 2048
    10 421 peak 09:39 0.670541033333311 mean 0.17226203436004708
    20 421 peak 09:49 0.8323304310753772 mean 0.2558495806810942
    40 421 peak 10:06 0.993810589808614 mean 0.3542015909079992
    STUDY 4 2048
    20 421 peak 09:49 0.8323304310753772 mean 0.2558495806810942
    STUDY 2 384
    10 center0 103.57678349681566 rms0 2.0311994054444678 width peak, offset 2.33515187609641 9 exit 2.33515187609641 1.1523859235463416 tail 1.0048591735576161e-14 max tracking 6.423216503184335
    overshoot %, peak, settle 21.1503577689561 3 8 backdip 109.90889253438206 rms <0.01 23
    20 center0 101.99118821291412 rms0 1.790824757492559 width peak, offset 2.362133822824158 19 exit 2.362133822824158 1.5404565022041297 tail 1.2789769243681803e-13 max tracking 8.008811787085875
    overshoot %, peak, settle 20.712869202107527 7 16 backdip 109.91009411241579 rms <0.01 46
    40 center0 101.05120075015043 rms0 1.4149293976565425 width peak, offset 2.3693094431478463 39 exit 2.3693094431478463 1.9004692220481163 tail 1.668873784888716e-10 max tracking 8.948799249849571
    overshoot %, peak, settle 20.77909249683188 14 31 backdip 109.91007859147562 rms <0.01 92
    STUDY 5 384
    10 center0 103.57678349681566 rms0 2.0311994054444678 width peak, offset 2.7935782953745663 9 exit 2.7935782953745663 1.917918805322894 tail 2.842170943040401e-14 max tracking 6.423216503184335
    20 center0 101.99118821291412 rms0 1.790824757492559 width peak, offset 2.108433955581055 19 exit 2.108433955581055 1.112857075141146 tail 3.1776437161565094e-15 max tracking 8.008811787085875
    40 center0 101.05120075015043 rms0 1.4149293976565425 width peak, offset 1.536612234250521 39 exit 1.536612234250521 0.5992939105311312 tail 2.0862103680769543e-11 max tracking 8.948799249849571
    STUDY 6 1024
    10 rms before/after [(0.5527435846728462, 0.6371994263847904), (2.210974338691381, 2.5487977055391484)]
    20 rms before/after [(0.6982913581596722, 0.6982913581596975), (2.793165432638723, 2.793165432638752)]
    40 rms before/after [(0.7065459093357339, 0.7065459093391824), (2.826183637346246, 2.826183637347567)]
    STUDY 7 1024
    10 ampl 1.6870667792142473 rms theory 1.1929363598969422 min,max 1.1054871693456962 1.2743988527695818 outside 256 meas RMS 1.1929363598969527
    20 ampl 1.9750662183947008 rms theory 1.3965827163193636 min,max 1.3965827163193563 1.3965827163193743 outside 256 meas RMS 1.3965827163193651
    40 ampl 1.9984136148463993 rms theory 1.4130918186734105 min,max 1.413091818673405 1.4130918186734158 outside 256 meas RMS 1.4130918186734116
    STUDY 8 1024
    10 ampl 0.048887526128416604 rms theory 0.034568701240837905 min,max 0.01348228460043253 0.04699168238007614 outside 256 meas RMS 0.03456870124083545
    20 ampl 0.1944061923065647 rms theory 0.13746593688462794 min,max 0.09998196610710176 0.16672544515008925 outside 256 meas RMS 0.13746593688463288
    40 ampl 0.7277053608028438 rms theory 0.5145653953294941 min,max 0.4659939500197051 0.5589317764149188 outside 256 meas RMS 0.5145653953295654
    STUDY 9 256
    10 center0 131.91058041257958 rms0 0.05077998513610181 width peak, offset 0.18595209385265166 9 exit 0.18595209385265166 0.17891765169142781 tail 3.96887572940413e-14 max tracking 0.34653990096057896
    ramp max 5.684341886080802e-14 e peak after 0.014760369036849852 -0.34653990096057896 width before 8.987733679556355e-15
    20 center0 131.95022029467714 rms0 0.04477061893731191 width peak, offset 0.3759359251685972 19 exit 0.3759359251685972 0.3732976354850823 tail 1.9924167681402675e-11 max tracking 0.7224903091892543
    ramp max 8.526512829121202e-14 e peak after 0.03114783532627996 -0.7224903091892543 width before 5.034334430979002e-14
    40 center0 131.97371998124632 rms0 0.03537323494142615 width peak, offset 0.754123056537058 39 exit 0.754123056537058 0.7533328452951098 tail 5.887766559119496e-05 max tracking 1.447025916280296
    ramp max 3.126388037344441e-13 e peak after 0.06264192719110895 -1.447025916280296 width before 6.535448328331153e-14
    ✓ • 68ms

## Activity

    $ cd /tmp/ulb.9HQ8xL && python3 - <<'PY'
        import json
        for num in range(1,10):
            def load(prefix):return json.load(open(f'{prefix}0{num}-data.json'))['series']
            base=load('s'); print(num,end=' ')
            for port in ['ts','python','rs','zig']:
                other=load(port); assert base.keys()==other.keys(); delta=[]
                for key,values in base.items():
                    for left,right in zip(values['data'],other[key]['data'],strict=True):
                        assert left['time']==right['time'] and left.keys()==right.keys()
                        for name in left:
                            if name!='time' and left[name]!=right[name]:delta.append(abs(left[name]-right[name]))
                print(port,len(delta),max(delta,default=0),end=' ')
            print()
        PY
        which rsvg-convert; which inkscape; ls -lh /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/*.svg; sed -n '3734,3737p' {python02,s02}-data.json; ls /usr/share/nodejs |rg 'mathjax|katex'; npm cache ls |rg 'katex|mathjax' |head
    1 ts 0 0 python 0 0 rs 0 0 zig 0 0
    2 ts 0 0 python 0 0 rs 0 0 zig 0 0
    3 ts 0 0 python 0 0 rs 0 0 zig 0 0
    4 ts 0 0 python 0 0 rs 0 0 zig 0 0
    5 ts 0 0 python 0 0 rs 0 0 zig 0 0
    6 ts 0 0 python 0 0 rs 0 0 zig 0 0
    7 ts 0 0 python 0 0 rs 0 0 zig 0 0
    8 ts 0 0 python 0 0 rs 0 0 zig 0 0
    9 ts 0 0 python 0 0 rs 0 0 zig 0 0
    -rw-r--r-- 1 dev dev 585K Dec 31 14:39 /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s01.svg
    -rw-r--r-- 1 dev dev  96K Dec 31 14:39 /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s02.svg
    -rw-r--r-- 1 dev dev 659K Dec 31 14:39 /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s03.svg
    -rw-r--r-- 1 dev dev 720K Dec 31 14:39 /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s04.svg
    -rw-r--r-- 1 dev dev 100K Dec 31 14:39 /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s05.svg
    -rw-r--r-- 1 dev dev 240K Dec 31 14:39 /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s06.svg
    -rw-r--r-- 1 dev dev 244K Dec 31 14:39 /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s07.svg
    -rw-r--r-- 1 dev dev 245K Dec 31 14:39 /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s08.svg
    -rw-r--r-- 1 dev dev  72K Dec 31 14:39 /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s09.svg
            {
              "time": "2025-08-14T00:00:00",
              "value": 8.90276662950319e-05
            },
    make-fetch-happen:request-cache:https://registry.npmjs.org/@types/katex/-/katex-0.16.8.tgz
    make-fetch-happen:request-cache:https://registry.npmjs.org/@types/mathjax/-/mathjax-0.0.40.tgz
    make-fetch-happen:request-cache:https://registry.npmjs.org/@types%2fkatex
    make-fetch-happen:request-cache:https://registry.npmjs.org/@types%2fmathjax
    make-fetch-happen:request-cache:https://registry.npmjs.org/katex
    make-fetch-happen:request-cache:https://registry.npmjs.org/katex/-/katex-0.16.45.tgz
    make-fetch-happen:request-cache:https://registry.npmjs.org/katex/-/katex-0.16.47.tgz
    make-fetch-happen:request-cache:https://registry.npmjs.org/katex/-/katex-0.17.0.tgz
    make-fetch-happen:request-cache:https://registry.npmjs.org/katex/-/katex-0.18.10.tgz
    make-fetch-happen:request-cache:https://registry.npmjs.org/katex/-/katex-0.19.1.tgz
    ✓ • 1.58s

## Reasoning

I'm observing how my time budget looks right now—it’s around 14:40, which gives me plenty of room. I want to ensure the figures I inspect are of high quality.

## Activity

    $ npm install --prefix /tmp/ulb.9HQ8xL --offline --ignore-scripts --no-audit --no-fund katex@0.16.47; rg -n 'desired|viewBox|chart-svg' notes/indicators/shared/make-study.cjs |head; cat /tmp/ulb.9HQ8xL/s04-layout.json |head -88; git status -u |head -55; cat ../znote/inputs/john-ehlers/tasc/2024-05*/tips/tradingview-ultimate-channels-bands.pine | sed -n '24,68p'
    npm error code ENOTCACHED
    npm error request to https://registry.npmjs.org/katex failed: cache mode is 'only-if-cached' but no cached response is available.
    npm error Log files were not written due to an error writing to the directory: /home/dev/.npm/_logs
    npm error You can rerun the command with `--loglevel=verbose` to see the logs in your terminal
    {
      "axisLeft": true,
      "axisRight": false,
      "crosshair": true,
      "description": "ANT: nested boundaries at 0.5, 1 and 2 times the same 20-sample residual RMS",
      "indicatorPanes": [
        {
          "height": 155,
          "lines": [
            {
              "color": "#81c784",
              "interpolation": "linear",
              "series": "ulb-sd-20-1",
              "width": 2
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
        "height": 360,
        "lines": [
          {
            "color": "#ffb74d",
            "dash": "3,3",
            "interpolation": "linear",
            "series": "ulb-upper-20-0-5",
            "width": 1.5
          },
          {
            "color": "#ffb74d",
            "dash": "3,3",
            "interpolation": "linear",
            "series": "ulb-lower-20-0-5",
            "width": 1.5
          },
          {
            "color": "#eeeeee",
            "interpolation": "linear",
            "series": "ulb-20-1",
            "width": 1.5
          },
          {
            "color": "#81c784",
            "interpolation": "linear",
            "series": "ulb-upper-20-1",
            "width": 1.5
          },
          {
    On branch main
    Your branch is up to date with 'origin/main'.
    
    Untracked files:
      (use "git add <file>..." to include in what will be committed)
        notes/indicators/john-ehlers/ultimate-bands/assets/amplitude-change.csv
        notes/indicators/john-ehlers/ultimate-bands/assets/impulse.csv
        notes/indicators/john-ehlers/ultimate-bands/assets/ramp-reversal.csv
        notes/indicators/john-ehlers/ultimate-bands/assets/ramp-reversal.json
        notes/indicators/john-ehlers/ultimate-bands/assets/run.sh
        notes/indicators/john-ehlers/ultimate-bands/assets/s01.html
        notes/indicators/john-ehlers/ultimate-bands/assets/s01.json
        notes/indicators/john-ehlers/ultimate-bands/assets/s01.svg
        notes/indicators/john-ehlers/ultimate-bands/assets/s02.html
        notes/indicators/john-ehlers/ultimate-bands/assets/s02.json
        notes/indicators/john-ehlers/ultimate-bands/assets/s02.svg
        notes/indicators/john-ehlers/ultimate-bands/assets/s03.html
        notes/indicators/john-ehlers/ultimate-bands/assets/s03.json
        notes/indicators/john-ehlers/ultimate-bands/assets/s03.svg
        notes/indicators/john-ehlers/ultimate-bands/assets/s04.html
        notes/indicators/john-ehlers/ultimate-bands/assets/s04.json
        notes/indicators/john-ehlers/ultimate-bands/assets/s04.svg
        notes/indicators/john-ehlers/ultimate-bands/assets/s05.html
        notes/indicators/john-ehlers/ultimate-bands/assets/s05.json
        notes/indicators/john-ehlers/ultimate-bands/assets/s05.svg
        notes/indicators/john-ehlers/ultimate-bands/assets/s06.html
        notes/indicators/john-ehlers/ultimate-bands/assets/s06.json
        notes/indicators/john-ehlers/ultimate-bands/assets/s06.svg
        notes/indicators/john-ehlers/ultimate-bands/assets/s07.html
        notes/indicators/john-ehlers/ultimate-bands/assets/s07.json
        notes/indicators/john-ehlers/ultimate-bands/assets/s07.svg
        notes/indicators/john-ehlers/ultimate-bands/assets/s08.html
        notes/indicators/john-ehlers/ultimate-bands/assets/s08.json
        notes/indicators/john-ehlers/ultimate-bands/assets/s08.svg
        notes/indicators/john-ehlers/ultimate-bands/assets/s09.html
        notes/indicators/john-ehlers/ultimate-bands/assets/s09.json
        notes/indicators/john-ehlers/ultimate-bands/assets/s09.svg
        notes/indicators/john-ehlers/ultimate-bands/assets/signals.cjs
        notes/indicators/john-ehlers/ultimate-bands/assets/step-up.csv
        notes/indicators/john-ehlers/ultimate-bands/assets/step-up.json
        notes/indicators/john-ehlers/ultimate-bands/assets/tone-64.csv
        notes/indicators/john-ehlers/ultimate-bands/assets/tone-8.csv
    
    nothing added to commit but untracked files present (use "git add" to track)
    // --- Functions ---
    // @function Applies the UltimateSmoother filter.
    // @param    src        Source series.
    // @param    period     Critical period.
    // @returns  us         Smoothed series.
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
    
    
    // @function Uses the UltimateSmoother to calculate
    //           the center of the channel and the smooth
    //           true range (STR) that defines the width.
    // @param    length     Critical period for the center.
    // @param    lengthSTR  Critical period for the STR.
    // @param    mult       STR multiplier.
    // @returns  tuple      Upper and lower channel series.
    UltimateChannel(int length, int lengthSTR, float mult) =>
        float mid = UltimateSmoother(close, length)
        float str = UltimateSmoother(ta.tr,lengthSTR) * mult
        [mid + str, mid - str]
    
    
    // @function Uses the UltimateSmoother to calculate
    //           the center of the band.
    // @param    length     Critical period.
    // @param    mult       Standard deviation multiplier.
    // @returns  tuple      Upper and lower band series.
    UltimateBands(float src, int length, float mult) =>
        float mid = UltimateSmoother(src, length)
        float sd  = ta.stdev(src - mid, length) * mult
        [mid + sd, mid - sd]
    
    
    // --- Calculations ---
    [uc, lc] = if mode == M00
    ✓ • 375ms

## Activity

    $ npm install --prefix /tmp/ulb.9HQ8xL --ignore-scripts --no-audit --no-fund katex@0.16.47
    
    added 2 packages in 749ms
    ✓ • 670ms

## Reasoning

I'm thinking about creating visual previews and diagrams to illustrate the differences between values. I need to construct a second diagram with dual paths for clarity in the center.

## Assistant

All five ports matched on every plotted value and timestamp. I’ll add diagrams showing why a steady trend can have zero width.

## Activity

    $ apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: notes/indicators/john-ehlers/ultimate-bands/assets/residual-window.svg
        +<svg xmlns="http://www.w3.org/2000/svg" width="1120" height="470" viewBox="0 0 1120 470" role="img" aria-labelledby="title desc">
        +  <title id="title">Four observations, two ways to measure distance</title>
        +  <desc id="desc">A ramp from 100 to 103 is tracked exactly. Pairing prices with their own centers gives zero error. Measuring all prices from the final center, 103, gives errors of minus three, minus two, minus one and zero.</desc>
        +  <rect width="1120" height="470" rx="12" fill="#101923"/>
        +  <style>
        +    text { font-family: Arial, sans-serif; font-size: 19px; fill: #d7e3ef }
        +    .heading { font-weight: bold; font-size: 23px; fill: #f3f7fb }
        +    .result { font-weight: bold; font-size: 22px; fill: #98e1af }
        +    .grid { stroke: #304153; stroke-width: 1 }
        +    .ticks text { fill: #aebfd0; font-size: 17px; text-anchor: middle }
        +  </style>
        +  <defs>
        +    <g id="plot">
        +      <path class="grid" d="M68 99H470 M68 159H470 M68 219H470 M68 279H470"/>
        +      <g class="ticks">
        +        <text x="36" y="105">103</text><text x="36" y="165">102</text>
        +        <text x="36" y="225">101</text><text x="36" y="285">100</text>
        +        <text x="90" y="317">t − 3</text><text x="210" y="317">t − 2</text>
        +        <text x="330" y="317">t − 1</text><text x="450" y="317">t</text>
        +      </g>
        +      <path d="M90 279L450 99" stroke="#81bfff" stroke-width="3"/>
        +      <g fill="#81bfff">
        +        <circle cx="90" cy="279" r="6"/><circle cx="210" cy="219" r="6"/>
        +        <circle cx="330" cy="159" r="6"/><circle cx="450" cy="99" r="6"/>
        +      </g>
        +    </g>
        +  </defs>
        +  <path stroke="#364a5e" d="M560 30V404 M34 411H1086"/>
        +  <g transform="translate(35,0)">
        +    <text class="heading" x="10" y="45">Ultimate Bands: center at each sample</text>
        +    <use href="#plot"/>
        +    <g fill="none" stroke="#98e1af" stroke-width="3">
        +      <circle cx="90" cy="279" r="11"/><circle cx="210" cy="219" r="11"/>
        +      <circle cx="330" cy="159" r="11"/><circle cx="450" cy="99" r="11"/>
        +    </g>
        +    <text x="16" y="358">Errors:  0,  0,  0,  0</text>
        +    <text class="result" x="16" y="391">RMS = 0</text>
        +  </g>
        +  <g transform="translate(589,0)">
        +    <text class="heading" x="10" y="45">Alternative: only the final center</text>
        +    <use href="#plot"/>
        +    <path d="M90 271V99 M210 211V99 M330 151V99" stroke="#ffc47d" stroke-width="3" stroke-dasharray="6 4"/>
        +    <path d="M90 99H450" stroke="#98e1af" stroke-width="2.5"/>
        +    <g stroke="#98e1af" fill="none" stroke-width="3">
        +      <circle cx="90" cy="99" r="11"/><circle cx="210" cy="99" r="11"/>
        +      <circle cx="330" cy="99" r="11"/><circle cx="450" cy="99" r="11"/>
        +    </g>
        +    <text x="16" y="358">Errors:  −3,  −2,  −1,  0</text>
        +    <text x="16" y="391" style="fill:#ffc47d;font-size:22px;font-weight:bold">RMS = √(14 / 4) ≈ 1.871</text>
        +  </g>
        +  <circle cx="303" cy="440" r="6" fill="#81bfff"/><text x="321" y="447">Price</text>
        +  <circle cx="439" cy="440" r="10" stroke="#98e1af" stroke-width="3" fill="none"/><text x="462" y="447">Reference center</text>
        +  <path d="M677 440h40" stroke="#ffc47d" stroke-width="3" stroke-dasharray="6 4"/><text x="729" y="447">Distance</text>
        +</svg>
        *** Add File: notes/indicators/john-ehlers/ultimate-bands/assets/bands-construction.svg
        +<svg xmlns="http://www.w3.org/2000/svg" width="1120" height="430" viewBox="0 0 1120 430" role="img" aria-labelledby="title desc">
        +  <title id="title">How Ultimate Bands combine a recursive center with a finite window</title>
        +  <desc id="desc">The same input goes to the Ultimate Smoother and to a subtraction. The squared differences are summed over N observations. At a nonzero sum, take the square root of the mean, otherwise retain the previous scale. Add and subtract the scaled result at the current center.</desc>
        +  <defs>
        +    <marker id="arrow" markerWidth="8" markerHeight="8" refX="7" refY="4" orient="auto"><path d="M0 0L8 4L0 8Z" fill="#afc2d6"/></marker>
        +  </defs>
        +  <rect fill="#101923" width="1120" height="430" rx="12"/>
        +  <style>
        +    text { font-family: Arial, sans-serif; font-size: 19px; fill: #edf4fd; text-anchor: middle }
        +    .label { font-size: 17px; fill: #b6c8da }
        +    .math { font-weight: bold; font-size: 22px }
        +    .box { fill: #18293a; stroke: #50718c; stroke-width: 1.6 }
        +    .trace { fill: none; stroke: #afc2d6; stroke-width: 2.5; marker-end: url(#arrow) }
        +  </style>
        +  <g class="box">
        +    <rect x="28" y="55" width="140" height="98" rx="12"/>
        +    <rect x="226" y="55" width="244" height="98" rx="12" stroke="#81c784"/>
        +    <rect x="226" y="239" width="244" height="109" rx="12"/>
        +    <rect x="534" y="239" width="262" height="109" rx="12" stroke="#ffbd71"/>
        +    <rect x="859" y="239" width="232" height="109" rx="12" stroke="#ffbd71"/>
        +    <rect x="859" y="39" width="232" height="130" rx="12" stroke="#81c784"/>
        +  </g>
        +  <path class="trace" d="M168 104H222"/><path class="trace" d="M98 153V293H222"/>
        +  <path class="trace" d="M348 153V235"/><path class="trace" d="M470 104H855"/>
        +  <path class="trace" d="M470 293H530"/><path class="trace" d="M796 293H855"/>
        +  <path class="trace" d="M975 239V173"/>
        +  <text x="98" y="94">Input</text><text class="math" x="98" y="127">xₜ</text>
        +  <text x="348" y="92">Ultimate Smoother</text><text class="math" x="348" y="128" style="fill:#98e1af">Period N</text>
        +  <text class="math" x="654" y="87" style="fill:#98e1af">Current center Mₜ</text>
        +  <text class="label" x="654" y="136">Recursive history</text>
        +  <text x="975" y="71">Boundaries</text><text class="math" x="975" y="108">Mₜ + mσₜ</text><text class="math" x="975" y="143">Mₜ − mσₜ</text>
        +  <text x="348" y="279">Same-sample error</text><text class="math" x="348" y="319">eₜ = xₜ − Mₜ</text>
        +  <text x="665" y="279">Sum the last N squares</text><text class="math" x="665" y="319" style="fill:#ffca89">Qₜ = Σ e²</text>
        +  <text x="975" y="276">If Qₜ &gt; 0</text><text class="math" x="975" y="318" style="fill:#ffca89">σₜ = √(Qₜ / N)</text>
        +  <text class="label" x="560" y="397">First N − 1 samples: center only.   •   Full window with Qₜ = 0: keep the preceding σ, initially zero.</text>
        +</svg>
        *** End Patch
        PATCH
        apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: /tmp/ulb.9HQ8xL/look.cjs
        +const {chromium}=require('playwright');
        +const {readdirSync}=require('node:fs');
        +const path=require('node:path');
        +(async()=>{
        +    const browser=await chromium.launch();
        +    const page=await browser.newPage({viewport:{width:1440,height:900},offline:true});
        +    for(const file of readdirSync('assets').filter(name=>name.endsWith('.svg'))){
        +        await page.goto('file://'+path.resolve('assets',file));
        +        const svg=page.locator('svg').first();
        +        await svg.screenshot({path:`${__dirname}/${file}.png`});
        +        const out=await svg.evaluate(root=>{
        +            const area=root.getBoundingClientRect();
        +            return [...root.querySelectorAll('text')].filter(text=>{
        +                const box=text.getBoundingClientRect();
        +                return box.width && (box.left<area.left-1 || box.right>area.right+1 || box.top<area.top-1 || box.bottom>area.bottom+1);
        +            }).map(text=>text.textContent);
        +        });
        +        console.log(file,out.slice(0,5));
        +    }
        +    await browser.close();
        +})();
        *** End Patch
        PATCH
    Success. Updated the following files:
    A notes/indicators/john-ehlers/ultimate-bands/assets/residual-window.svg
    A notes/indicators/john-ehlers/ultimate-bands/assets/bands-construction.svg
    Success. Updated the following files:
    A /tmp/ulb.9HQ8xL/look.cjs
    ✓ • 0ms

## Activity

    $ NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules node /tmp/ulb.9HQ8xL/look.cjs
    bands-construction.svg []
    residual-window.svg []
    s01.svg []
    s02.svg []
    s03.svg []
    s04.svg []
    s05.svg []
    s06.svg []
    s07.svg []
    s08.svg []
    s09.svg []
    ✓ • 2.07s

## Activity

    $ cd /tmp/ulb.9HQ8xL && montage s0{1,2,3,4}.svg.png -tile 2x2 -geometry 760x370+2+2 first.png && montage s0{5,6,7,8,9}.svg.png -tile 2x3 -geometry 710x340+2+2 second.png && montage {residual-window,bands-construction}.svg.png -tile 1x2 -geometry 900x390+2+2 diagrams.png; head -c 220 /tmp/ulb.9HQ8xL/s09-layout.json
    {
      "axisLeft": true,
      "axisRight": false,
      "crosshair": true,
      "description": "A ramp reverses after two equal highs: the residual responds to the change in slope",
      "indicatorPanes": [
        {
          "height": 185,
    
    ✓ • 481ms

## Activity

    Viewed image /tmp/ulb.9HQ8xL/first.png

## Activity

    Viewed image /tmp/ulb.9HQ8xL/second.png

## Activity

    Viewed image /tmp/ulb.9HQ8xL/diagrams.png

## Activity

    $ cd /tmp/ulb.9HQ8xL && python3 - <<'PY'
        import json,math
        raw=json.load(open('s01-data.json'))['series']; times=[row['time'][11:16] for row in raw['ant']['data']]; price,center,scale,upper,lower=[[row.get('value',row.get('price')) for row in item['data']] for item in raw.values()];
        for idx in range(len(times)-620,len(times)-230):
            if (price[idx]<lower[idx] and price[idx-1]>=lower[idx-1] and center[idx]>center[idx-1] and (price[idx+1]>=lower[idx+1] or times[idx] in ('12:12','13:54'))) or '12:11'<=times[idx]<='12:17' or '15:53'<=times[idx]<='15:56':print(times[idx],*[round(val,5) for val in [price[idx],center[idx-1],center[idx],scale[idx],lower[idx],upper[idx],price[idx+1],price[idx+10]]]);
        PY
        cd - >/dev/null; wc -l notes/indicators/shared/data/ant.csv; sed -n '1,55p' notes/indicators/shared/skills/indicator-description/examples/writing-examples.md; git status --short; rg 'name|Author|TradingView' ../znote/inputs/john-ehlers/tasc/2024-05*/tips/tips.md |head -15
    09:54 117.57 118.28278 118.35209 0.73236 117.61973 119.08445 117.8597 118.1423
    10:56 119.745 119.92473 119.93115 0.15923 119.77192 120.09038 120.0522 119.5
    12:11 118.9452 118.76452 118.95958 0.27004 118.68954 119.22963 118.765 117.88
    12:12 118.765 118.95958 119.03731 0.2612 118.77611 119.29852 118.5877 117.725
    12:13 118.5877 119.03731 119.00157 0.27429 118.72728 119.27586 118.5502 117.767
    12:14 118.5502 119.00157 118.91018 0.2766 118.63357 119.18678 118.465 117.7437
    12:15 118.465 118.91018 118.80016 0.28658 118.51359 119.08674 118.24 117.55
    12:16 118.24 118.80016 118.64473 0.28881 118.35591 118.93354 118.25 117.325
    12:17 118.25 118.64473 118.47914 0.28024 118.1989 118.75938 118.215 117.58
    13:47 119.19 119.32606 119.33055 0.10317 119.22738 119.43372 119.39 119.2087
    13:54 119.6609 119.79477 119.80606 0.09197 119.71409 119.89803 119.58 119.24
    14:29 119.8 119.91248 119.933 0.11048 119.82251 120.04348 119.82 120.168
    15:44 120.8063 121.07041 121.11495 0.23341 120.88154 121.34837 120.95 119.91
    15:53 120.71 120.70536 120.62851 0.26418 120.36433 120.89269 119.91 121.45
    15:54 119.91 120.62851 120.45191 0.29032 120.16159 120.74223 121.295 121.64
    15:55 121.295 120.45191 120.44393 0.3471 120.09683 120.79102 121.475 121.11
    15:56 121.475 120.44393 120.76296 0.3806 120.38236 121.14356 121.74 121.1159
    14249 notes/indicators/shared/data/ant.csv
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
    
    **Weak:** The longer average is smoother but a little slower.
    
    **Essay:** Price has completed its entire journey by the time the longer average takes its first quarter-point step.
    
    **Entry:** For the step from 100 to 110, the first affected values of the 10- and 40-sample averages are 101 and 100.25, respectively. Each new observation replaces one pre-step value. The averages reach 110 on the tenth and fortieth post-change observations, counting the first changed sample as one. Neither exceeds 110 because each output is a convex combination of the two levels.
    
    ## Questions and limitations
    
    **Weak:** An RSI above 70 signals that a reversal is imminent.
    ?? notes/indicators/john-ehlers/ultimate-bands/
    ## TradingView: May 2024
    The TradingView Pine Script code provided here implements indicators based on the concepts of Keltner channels and Bollinger Bands, as discussed in John Ehlers' article in this issue, titled "Ultimate Channels And Ultimate Bands." In the article, he replaces the traditional moving averages with his UltimateSmoother to mitigate lag in the indicators.
    The TradingView Pine Script code implementing the two example indicators, *ultimate channels* and *ultimate bands*, is as follows. Example charts showing the ultimate channels and ultimate bands indicators are shown in Figure 7.
    //    Language: TradingView's Pine Script™ v5
    ![Figure 7: TradingView](assets/TT-Tradingview.gif)
    The indicators are available on TradingView from the PineCodersTASC account: [https://www.tradingview.com/u/PineCodersTASC/#published-scripts](https://www.tradingview.com/u/PineCodersTASC/#published-scripts)
    --PineCoders, for TradingView, [www.TradingView.com](http://www.tradingview.com/)
    ✓ • 35ms

## Activity

    $ cd /tmp/ulb.9HQ8xL && python3 - <<'PY'
        import json
        series=json.load(open('s01-data.json'))['series'];
        for rows in zip(*(item['data'] for item in series.values())):
            if '2026-12-11T13:46'<=rows[0]['time']<'2026-12-11T14:01':print(rows[0]['time'][11:16],*[round(row.get('value',row.get('price')),6) for row in rows]);
        PY
        cd - >/dev/null; rg 'title|^#' ../znote/inputs/john-ehlers/tasc/2024-05*/mesa/content.md |tail -20; sed -n '210,230p' ../znote/inputs/john-ehlers/tasc/2024-04*/content.md; tail -3 notes/indicators/john-ehlers/ultimate-bands/assets/ramp-reversal.csv; git ls-files notes/indicators/john-ehlers/ultimate-smoother/readme.md; ls notes/indicators/{common,john-bollinger}/*boll* 2>/dev/null
    13:46 119.235 119.326058 0.103588 119.429647 119.22247
    13:47 119.19 119.33055 0.103167 119.433717 119.227383
    13:48 119.39 119.354963 0.077365 119.432328 119.277598
    13:49 119.598 119.446725 0.080689 119.527414 119.366036
    13:50 119.73 119.577007 0.086865 119.663872 119.490142
    13:51 119.71 119.689731 0.085922 119.775654 119.603809
    13:52 119.69 119.756447 0.084132 119.840579 119.672314
    13:53 119.71 119.794769 0.086057 119.880825 119.708712
    13:54 119.6609 119.806059 0.09197 119.898029 119.714089
    13:55 119.58 119.777882 0.10083 119.878712 119.677051
    13:56 119.41 119.69741 0.117884 119.815294 119.579527
    13:57 119.2087 119.555875 0.140868 119.696743 119.415007
    13:58 119.2 119.403812 0.148029 119.55184 119.255783
    13:59 119.3213 119.312953 0.14775 119.460702 119.165203
    14:00 119.29 119.268473 0.147807 119.41628 119.120666
    # Ultimate Channel and Ultimate Bands
    ## Ultimate Channel
    ## Ultimate Bands
    ## Use and Application
    ## Code Listing 1. EasyLanguage Code for the Ultimate Channel Indicator
    ## Code Listing 2. EasyLanguage Code for the Ultimate Band Indicator
    ## BibTeX
      title        = {Ultimate Channel and Ultimate Bands},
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
    
    If CurrentBar >= 4 Then US = (1 - c1)*Price + (2*c1 -
        c2)*Price[1] - (c1 + c3)*Price[2] + c2*US[1] + c3*US[2];
    If CurrentBar < 4 Then US = Price;
    $UltimateSmoother = US;
    ```
    
    ## UltimateSmoother Example Filter
    
    2025-12-23;100.5
    2025-12-24;100.25
    2025-12-25;100
    notes/indicators/john-ehlers/ultimate-smoother/readme.md
    ✗ (2) • 7ms

## Assistant

Two lower-band crossings seven minutes apart lasted one and five observations. I’ll zoom the multiplier chart so readers can compare them.

## Activity

    $ apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: notes/indicators/john-ehlers/ultimate-bands/assets/s04.json
        @@
             "include": "s01.json",
        +    "layout": { "selection": { "from": "2026-12-11 13:40", "to": "2026-12-11 14:05" }, "volumeInPricePane": false },
        *** Add File: notes/indicators/john-ehlers/ultimate-bands/assets/measure.py
        +"""Check the plotted series against a complementary high-pass and summarize the studies."""
        +
        +import cmath
        +import json
        +import math
        +import os
        +from pathlib import Path
        +import statistics
        +import subprocess
        +import tempfile
        +
        +
        +ASSETS = Path(__file__).resolve().parent
        +ISTUDY = os.environ.get('ISTUDY', ASSETS.parents[4] / 'go/istudy')
        +
        +
        +def coefficients(length):
        +    angle = math.sqrt(2) * math.pi / length
        +    decay = math.exp(-angle)
        +    second = 2 * decay * math.cos(angle)
        +    third = -decay ** 2
        +    return (1 + second - third) / 4, second, third
        +
        +
        +def check_series(prices, centers, widths, length):
        +    first, second, third = coefficients(length)
        +    errors = [0.0] * 3
        +    for index in range(3, len(prices)):
        +        change = prices[index] - 2 * prices[index - 1] + prices[index - 2]
        +        errors.append(first * change + second * errors[-1] + third * errors[-2])
        +    scale = 0.0
        +    for index, (price, center, width) in enumerate(zip(prices, centers, widths, strict=True)):
        +        assert abs(price - center - errors[index]) < 1e-11
        +        if index < length - 1:
        +            assert width is None
        +            continue
        +        total = math.fsum(error ** 2 for error in errors[index + 1 - length:index + 1])
        +        if total:
        +            scale = math.sqrt(total / length)
        +        assert abs(width - scale) < 1e-11
        +
        +
        +def summarize(stem, series):
        +    market = 'ant' in series
        +    rows = series['ant' if market else 'input']['data']
        +    prices = [row['price' if market else 'value'] for row in rows]
        +    times = [row['time'] for row in rows]
        +
        +    def values(key):
        +        data = series[key]['data']
        +        assert [row['time'] for row in data] == times
        +        return [row['value'] for row in data]
        +
        +    if market:
        +        view = [index for index, time in enumerate(times)
        +                if '2026-12-11T09:15:00' <= time <= '2026-12-11T16:15:00']
        +        assert len(view) == 421
        +        history = (ASSETS / '../../../shared/data/ant.csv').read_text().splitlines()
        +        full_prices = [float(row.split(';')[1]) for row in history]
        +        assert full_prices[-len(prices):] == prices
        +    for length in ([20] if stem in ('s01', 's04') else [10, 20, 40]):
        +        centers = values(f'ulb-{length}-1')
        +        widths = values(f'ulb-sd-{length}-1')
        +        print(stem, length, end=': ')
        +        if market:
        +            peak = max(view, key=widths.__getitem__)
        +            print('mean, peak, time', statistics.mean(widths[index] for index in view), widths[peak], times[peak])
        +            if stem in ('s01', 's04'):
        +                for multiplier in ([1] if stem == 's01' else [0.5, 1, 2]):
        +                    suffix = str(multiplier).replace('.', '-')
        +                    upper = values(f'ulb-upper-20-{suffix}')
        +                    lower = values(f'ulb-lower-20-{suffix}')
        +                    for index in view:
        +                        assert upper[index] == centers[index] + multiplier * widths[index]
        +                        assert lower[index] == centers[index] - multiplier * widths[index]
        +                    print('  multiplier, outside', multiplier, sum(not lower[index] <= prices[index] <= upper[index] for index in view))
        +            continue
        +        check_series(prices, centers, widths, length)
        +        if stem in ('s02', 's05', 's09'):
        +            tail = widths[128:]
        +            print('first center, peak RMS, offset, RMS at N', centers[128], max(tail), tail.index(max(tail)), tail[length])
        +            if stem == 's02':
        +                response = centers[128:]
        +                settle = 1 + max(index for index, level in enumerate(response) if abs(level - 110) > 0.2)
        +                print('  overshoot %, offset, settle', 10 * (max(response) - 110), response.index(max(response)), settle)
        +        elif stem == 's06':
        +            print('RMS ranges', [(min(part), max(part)) for part in (widths[256:512], widths[768:])])
        +        else:
        +            period = 8 if stem == 's07' else 64
        +            first, second, third = coefficients(length)
        +            delay = cmath.exp(-2j * math.pi / period)
        +            gain = first * (1 - delay) ** 2 / (1 - second * delay - third * delay ** 2)
        +            errors = [price - center for price, center in zip(prices[512:], centers[512:])]
        +            cycle_rms = math.sqrt(statistics.mean(error ** 2 for error in errors))
        +            assert abs(cycle_rms - math.sqrt(2) * abs(gain)) < 1e-11
        +            print('cycle RMS, width range, outside', cycle_rms, min(widths[512:]), max(widths[512:]),
        +                  sum(abs(error) > width for error, width in zip(errors, widths[512:])))
        +
        +
        +if __name__ == '__main__':
        +    with tempfile.TemporaryDirectory() as directory:
        +        prefix = Path(directory) / 'chart'
        +        for settings in sorted(ASSETS.glob('s[0-9][0-9].json')):
        +            subprocess.run([ISTUDY, settings, prefix], check=True, stdout=subprocess.DEVNULL)
        +            summarize(settings.stem, json.loads((Path(directory) / 'chart-data.json').read_text())['series'])
        *** End Patch
        PATCH
        python3 notes/indicators/john-ehlers/ultimate-bands/assets/measure.py
    Success. Updated the following files:
    A notes/indicators/john-ehlers/ultimate-bands/assets/measure.py
    M notes/indicators/john-ehlers/ultimate-bands/assets/s04.json
    s01 20: mean, peak, time 0.2558495806810942 0.8323304310753772 2026-12-11T09:49:00
      multiplier, outside 1 135
    s02 10: first center, peak RMS, offset, RMS at N 103.57678349681566 2.33515187609641 9 1.1523859235463416
      overshoot %, offset, settle 21.1503577689561 3 8
    s02 20: first center, peak RMS, offset, RMS at N 101.99118821291412 2.362133822824158 19 1.5404565022041297
      overshoot %, offset, settle 20.712869202107527 7 16
    s02 40: first center, peak RMS, offset, RMS at N 101.05120075015043 2.3693094431478463 39 1.9004692220481163
      overshoot %, offset, settle 20.77909249683188 14 31
    s03 10: mean, peak, time 0.17226203436004708 0.670541033333311 2026-12-11T09:39:00
    s03 20: mean, peak, time 0.2558495806810942 0.8323304310753772 2026-12-11T09:49:00
    s03 40: mean, peak, time 0.3542015909079992 0.993810589808614 2026-12-11T10:06:00
    s04 20: mean, peak, time 0.2558495806810942 0.8323304310753772 2026-12-11T09:49:00
      multiplier, outside 0.5 260
      multiplier, outside 1 135
      multiplier, outside 2 25
    s05 10: first center, peak RMS, offset, RMS at N 103.57678349681566 2.7935782953745663 9 1.917918805322894
    s05 20: first center, peak RMS, offset, RMS at N 101.99118821291412 2.108433955581055 19 1.112857075141146
    s05 40: first center, peak RMS, offset, RMS at N 101.05120075015043 1.536612234250521 39 0.5992939105311312
    s06 10: RMS ranges [(0.5527435846728462, 0.6371994263847904), (2.210974338691381, 2.5487977055391484)]
    s06 20: RMS ranges [(0.6982913581596722, 0.6982913581596975), (2.793165432638723, 2.793165432638752)]
    s06 40: RMS ranges [(0.7065459093357339, 0.7065459093391824), (2.826183637346246, 2.826183637347567)]
    s07 10: cycle RMS, width range, outside 1.1929363598969527 1.1054871693456962 1.2743988527695818 256
    s07 20: cycle RMS, width range, outside 1.3965827163193651 1.3965827163193563 1.3965827163193743 256
    s07 40: cycle RMS, width range, outside 1.4130918186734116 1.413091818673405 1.4130918186734158 256
    s08 10: cycle RMS, width range, outside 0.03456870124083545 0.01348228460043253 0.04699168238007614 256
    s08 20: cycle RMS, width range, outside 0.13746593688463288 0.09998196610710176 0.16672544515008925 256
    s08 40: cycle RMS, width range, outside 0.5145653953295654 0.4659939500197051 0.5589317764149188 256
    s09 10: first center, peak RMS, offset, RMS at N 131.91058041257958 0.18595209385265166 9 0.17891765169142781
    s09 20: first center, peak RMS, offset, RMS at N 131.95022029467714 0.3759359251685972 19 0.3732976354850823
    s09 40: first center, peak RMS, offset, RMS at N 131.97371998124632 0.754123056537058 39 0.7533328452951098
    ✓ • 420ms

## Activity

    $ apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: notes/indicators/john-ehlers/ultimate-bands/assets/measure.py
        @@
        -    for index, (price, center, width) in enumerate(zip(prices, centers, widths, strict=True)):
        +    start = len(prices) - len(centers)
        +    for index, (price, center, width) in enumerate(zip(prices[start:], centers, widths, strict=True), start):
        @@
        -    if market:
        +    full_prices = prices
        +    if market:
        @@
                 centers = values(f'ulb-{length}-1')
                 widths = values(f'ulb-sd-{length}-1')
        +        check_series(full_prices, centers, widths, length)
        @@
        -        check_series(prices, centers, widths, length)
                 if stem in ('s02', 's05', 's09'):
        *** End Patch
        PATCH
        python3 notes/indicators/john-ehlers/ultimate-bands/assets/measure.py |tail -4; ls -lh notes/indicators/john-ehlers/ultimate-bands/assets/*html | head -2; git diff --check; rg -n '^(#|.*Traders)' notes/indicators/john-ehlers/ultimate-smoother/readme.md |tail -12
    Success. Updated the following files:
    M notes/indicators/john-ehlers/ultimate-bands/assets/measure.py
    s08 40: cycle RMS, width range, outside 0.5145653953295654 0.4659939500197051 0.5589317764149188 256
    s09 10: first center, peak RMS, offset, RMS at N 131.91058041257958 0.18595209385265166 9 0.17891765169142781
    s09 20: first center, peak RMS, offset, RMS at N 131.95022029467714 0.3759359251685972 19 0.3732976354850823
    s09 40: first center, peak RMS, offset, RMS at N 131.97371998124632 0.754123056537058 39 0.7533328452951098
    -rw-r--r-- 1 dev dev 1.1M Dec 31 14:39 notes/indicators/john-ehlers/ultimate-bands/assets/s01.html
    -rw-r--r-- 1 dev dev 634K Dec 31 14:39 notes/indicators/john-ehlers/ultimate-bands/assets/s02.html
    81:### From two paths to one update
    100:### Initialization and gaps
    108:### Worked example
    122:## Step response
    146:### A slope reversal
    156:## Frequency response
    192:## Interpretation and limitations
    200:## References
    212:Technical Analysis, Inc. (2024, April). Traders’ tips. *Technical Analysis of Stocks & Commodities, 42*(4), 46–52. [Issue record](https://store.traders.com/stcov424trti3.html)
    214:## Appendix A. Poles and zeros
    230:## Appendix B. Ramp tracking and delay
    242:## Appendix C. Reproducing the studies
    ✓ • 494ms

## Activity

    $ NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules bash assets/run.sh --svg && NODE_PATH=$HOME/.npm/_npx/e41f203b7505f1fb/node_modules node /tmp/ulb.9HQ8xL/look.cjs
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/step-up.csv: Step (scalar, 384 samples, day1), step(100[128] ➜ 110[256])
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/ramp-reversal.csv: Sawtooth (scalar, 256 samples, day1), 100 + 31.75∙sawtooth(linear, L=128, bidir)
    wrote /tmp/tmp.8moXbEzhwZ/chart-data.json and /tmp/tmp.8moXbEzhwZ/chart-layout.json
    wrote /tmp/tmp.LMYflxCnLq/chart-data.json and /tmp/tmp.LMYflxCnLq/chart-layout.json
    wrote /tmp/tmp.k2JMIziY69/chart-data.json and /tmp/tmp.k2JMIziY69/chart-layout.json
    wrote /tmp/tmp.R3Pnd0s42D/chart-data.json and /tmp/tmp.R3Pnd0s42D/chart-layout.json
    wrote /tmp/tmp.QRiMwGZsYY/chart-data.json and /tmp/tmp.QRiMwGZsYY/chart-layout.json
    wrote /tmp/tmp.mF2EAY8GHV/chart-data.json and /tmp/tmp.mF2EAY8GHV/chart-layout.json
    wrote /tmp/tmp.KNTZwfRgSx/chart-data.json and /tmp/tmp.KNTZwfRgSx/chart-layout.json
    wrote /tmp/tmp.a0T319v6uw/chart-data.json and /tmp/tmp.a0T319v6uw/chart-layout.json
    wrote /tmp/tmp.1gaUMrTRvq/chart-data.json and /tmp/tmp.1gaUMrTRvq/chart-layout.json
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s02.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s03.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s04.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s05.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s06.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s07.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s08.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/assets/s09.svg
    bands-construction.svg []
    residual-window.svg []
    s01.svg []
    s02.svg []
    s03.svg []
    s04.svg []
    s05.svg []
    s06.svg []
    s07.svg []
    s08.svg []
    s09.svg []
    ✓ • 6.52s

## Activity

    $ curl -fsSL https://store.traders.com/stcov424trti4.html | iconv -f WINDOWS-1252 -t UTF8 | tr '>' '\n' | rg 'title$|Ehlers|V. 42:05' |head -5 |cut -c1-190
    <title
    Stocks & Commodities V. 42:05 (42–48): Traders’ Tips by Technical Analysis, Inc.</title
     &gt; Stocks & Commodities V. 42:05 (42–48): Traders’ Tips by Technical Analysis, Inc.</div
    Stocks & Commodities V. 42:05 (42–48): Traders’ Tips by Technical Analysis, Inc.</h1
    <img src="https://s.turbifycdn.com/aah/traderscom/thumbnail-18838.gif" width="136" height="180" border="0" hspace="0" vspace="0" alt="Stocks &amp; Commodities V. 42:05 (42–48): Traders’
    ✓ • 603ms

## Activity

    Viewed image /tmp/ulb.9HQ8xL/s04.svg.png

## Assistant

The independent calculation confirms the widths. I’ll write the entry around the measured examples, including why a crossing doesn’t predict what follows.

## Activity

    file changes: Completed · 2 changes
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/readme.md
    # Ultimate Bands (ULB)
    
    Ultimate Bands measure how far a price series has been straying from its [Ultimate Smoother](../ultimate-smoother/readme.md). The center follows the smoother. The upper and lower boundaries sit an equal distance above and below it, normally a multiple of the root mean square (RMS) of recent tracking errors. All four quantities have the units of the input.
    
    Each price is compared with **its own center at the time**, not with today's center. A price that advances by the same amount at every observation can therefore trace a rising line with no band width at all. A single abrupt change can leave wide bands after price has stopped moving.
    
    ## History and development
    
    Ehlers (2024b) introduced the Ultimate Smoother in April 2024 as a way to reduce the delay introduced by smoothing. Instead of averaging the input directly, the filter subtracts an estimate of its rapidly changing component. In May, Ehlers (2024a) applied this construction to two price envelopes. The distinction between them lies in what sets their width.
    
    - **Ultimate Channel** smooths true range, which includes the current high and low and gaps from the previous close. Its range filter can have a different period from its center.
    - **Ultimate Bands** use a single series. The center is recursive, but the width uses an equally weighted window of squared deviations. One length controls both.
    
    The May discussion compares Ultimate Bands with Bollinger Bands. The difference goes beyond replacing the moving average in the middle. Conventional Bollinger Bands measure the dispersion of a window of prices about their common mean. Ehlers' second code listing instead pairs each close with its historical smoother value and sums the squared differences. There is no second Ultimate Smoother acting on those squares (Ehlers, n.d.-a, Code Listings 1–2). That listing defines the variant here. [Appendix C](#appendix-c-versions-and-reproduction) distinguishes two platform implementations.
    
    ## Purpose and trading applications
    
    The center answers a question about direction: is the estimated level rising or falling? The boundary answers a different question: is the current departure from that level large compared with the departures recorded recently? Ehlers (n.d.-a, “Use and Application”) proposed following the direction of the center and using a breach on the opposite side as an exit. A close outside the envelope establishes a displacement, not the duration of the move.
    
    ![ANT price falls sharply after 09:30. The center turns upward while the tracking-error scale is still increasing.](assets/s01.svg)
    
    *Figure 1. ANT one-minute trade prices, December 11, 2026, 09:15–16:15 on the supplied local clock. The green center and dashed boundaries use length 20 and multiplier 1. The lower pane shows residual RMS in price units. Gray bars show volume, which the calculation ignores.* [Interactive chart](assets/s01.html)
    
    Two downward crossings in Figure 1 started with a rising center. [Figure 4](#multiplier-and-containment) shows the same observations at a larger scale.
    
    | Local time | Price | Center | Lower boundary | What followed |
    |---|---:|---:|---:|---|
    | 13:47 | 119.1900 | 119.3305 | 119.2274 | Price returned inside at 13:48 at 119.3900. |
    | 13:54 | 119.6609 | 119.8061 | 119.7141 | Five consecutive observations closed below the lower band, ending at 119.2000 at 13:58. |
    
    Both preceding closes were inside. The first breach lasted one observation; the second persisted even as the lower boundary fell. At 13:59 price returned inside at 119.3213, still well below the price at the second crossing. Reentry can result from movement of the boundary as well as recovery of the price.
    
    These are comparisons of completed observations with boundaries calculated **including** those observations. A boundary known before the next close would be the preceding boundary, a different test. Neither comparison establishes an executable stop price. Assessing an exit rule would require a position definition, execution timing, costs and independent observations.
    
    ## Intuition
    
    An RMS meter connected to the difference between a moving target and a tracking device measures how far the device misses. Errors in opposite directions both contribute because the meter squares them. A large miss counts heavily, then ceases to contribute directly when it leaves the measurement window. The meter cannot tell which way the target moved from the error magnitude alone.
    
    ![On a four-point ramp the four historical centers coincide with prices, but measuring from the final center creates three nonzero distances.](assets/residual-window.svg)
    
    *Figure 2. Four prices rising by one unit per sample. With exact tracking and a fresh start the left-hand RMS is zero. Replacing the four historical centers with the last center gives 1.871. The right-hand calculation illustrates the change of reference; it is not a Bollinger Bands calculation.*
    
    In Ultimate Bands, the tracking device is itself calculated from price. Changing its period changes the errors presented to the meter. A wide envelope can reflect poor tracking of a turn, persistent short-period movement or one old shock. The width alone cannot distinguish them.
    
    ## Parameters
    
    | Control | Domain and units | Default | Effect |
    |---|---|---|---|
    | `length` $N$ | Integer ≥ 1, samples | 20 | Sets the critical period of the center and the number of squared errors in the window. |
    | `numStandardDeviations` $m$ | Finite real ≥ 0, dimensionless | 1 | Multiplies the scale to obtain the distance to each boundary. Does not change the center or scale. |
    | Input | One scalar per observation | Bar close, quote midpoint or trade price | The chosen component supplies both the center and the error. No volume or high–low range is required. |
    
    The defaults reproduce the settings in Ehlers' example (n.d.-a, Figure 2). Lengths 10 and 40 and the alternative multipliers below are comparisons, not recommendations. A sample is an accepted observation, not necessarily a fixed interval of clock time.
    
    ### Changing the shared length
    
    ![The three centers track the morning turn differently, while the 40-sample RMS peaks later than the shorter two.](assets/s03.svg)
    
    *Figure 3. Same 421 ANT observations as Figure 1. Centers above and RMS below for 10 (short dashes), 20 (solid) and 40 (long dashes) samples. The multiplier is 1. The synthetic comparisons use the same line styles.* [Interactive chart](assets/s03.html)
    
    | Length | Mean RMS | Maximum RMS | Local time of maximum |
    |---:|---:|---:|---|
    | 10 | 0.1723 | 0.6705 | 09:39 |
    | 20 | 0.2558 | 0.8323 | 09:49 |
    | 40 | 0.3542 | 0.9938 | 10:06 |
    
    The longer settings produced larger average widths in this interval. The difference cannot be attributed to averaging more squares alone: each setting also produced a different center. The isolated shock in Figure 7 reverses the ordering of peak widths.
    
    ### Multiplier and containment
    
    ![At 13:47 and 13:54 price passes the one-RMS lower boundary but remains above the two-RMS boundary.](assets/s04.svg)
    
    *Figure 4. ANT, 13:40–14:05, from the same calculation window. The three pairs lie 0.5 (short dashes), 1 (solid) and 2 (long dashes) RMS units from one 20-sample center. The lower pane is common to all three.* [Interactive chart](assets/s04.html)
    
    At 13:54 the distance below the center was 0.1452, or about 1.58 times the RMS of 0.0920. This close was outside the first two envelopes and inside the third. Across the full **09:15–16:15** selection, 260, 135 and 25 of 421 observations respectively lay strictly outside. These counts measure occupancy, not the number of separate crossings. Widening a fixed envelope can only remove outside observations; the counts do not estimate future coverage.
    
    ## Mathematical formulation
    
    Let $t$ count accepted samples from zero, $x_t$ denote the selected price, and $M_t$ the center. Each update produces one center, then one error, then, if a full window is available, a scale and a pair of boundaries.
    
    ![The current center feeds both the subtraction and the boundaries. The error squares alone pass through a finite window.](assets/bands-construction.svg)
    
    *Figure 5. The same length sets two kinds of memory. The smoother depends recursively on prior outputs. The sum contains exactly the most recent N error squares.*
    
    ### Center and seed
    
    Write the angle in radians and define the decay factor and three coefficients:
    
    $$
    \begin{aligned}
    \theta &= \sqrt{2}\,\pi/N, & a &= \exp(-\theta),\\
    c_2 &= 2a\cos\theta, & c_3 &= -a^2,\\
    c_1 &= (1+c_2-c_3)/4.
    \end{aligned}
    $$
    
    For $t=0,1,2$, set $M_t=x_t$. Store the input and output histories even on these pass-through samples. From $t=3$ onward use
    
    $$
    \begin{aligned}
    M_t={}&(1-c_1)x_t+(2c_1-c_2)x_{t-1}-(c_1+c_3)x_{t-2}\\
         &+c_2M_{t-1}+c_3M_{t-2}.
    \end{aligned}
    $$
    
    The last two terms feed past **centers** back into the calculation. The preceding three terms use raw prices. This is the combined form of the subtraction described in [Appendix A](#appendix-a-the-residual-and-a-periodic-input). The implementation uses full-precision constants in place of the printed 1.414 and 3.14159 and converts the degree-based cosine to radians (Ehlers, n.d.-b, Code Listing 5).
    
    ### Scale and boundaries
    
    Record the error $e_t=x_t-M_t$ before advancing to the next input. At $t\ge N-1$, sum the newest square and the preceding $N-1$ squares:
    
    $$
    Q_t=\sum_{k=0}^{N-1}e_{t-k}^2,\qquad
    \sigma_t=\begin{cases}
    \sqrt{Q_t/N}, & Q_t>0,\\
    \sigma_{t-1}, & Q_t=0.
    \end{cases}
    $$
    
    The stored scale starts at zero. The conditional assignment in the EasyLanguage listing matters: an exactly zero sum **retains** the last scale, even if that scale was positive (Ehlers, n.d.-a, Code Listing 2). A tiny positive sum instead produces a new, tiny scale. With an all-zero first window the scale is zero. The square root restores price units after averaging squared prices differences.
    
    The half-width is $w_t=m\sigma_t$. Upper and lower boundaries and total width are
    
    $$
    U_t=M_t+w_t,\qquad L_t=M_t-w_t,\qquad U_t-L_t=2m\sigma_t.
    $$
    
    The label `standardDeviation` refers to $\sigma_t$, not to $w_t$. No residual mean is subtracted and no sample-size correction is applied. [Appendix B](#appendix-b-dispersion-and-the-crossing-bound) shows the difference and derives a limit on crossings.
    
    ### Availability and exceptional inputs
    
    The center is available immediately. The first three errors are genuine zeros and count toward the window. Before sample $N-1$, the scale and both boundaries are unavailable, not zero. For $N=20$ the first complete result is at index 19. Even $m=0$ requires this history, after which both boundaries equal the center. For $N=1$ the first output is already complete; a one-sample window is an algebraic edge case, not a resolvable one-sample cycle.
    
    A missing value (`NaN`) returns unavailable outputs without advancing either history. Infinite inputs and arithmetic overflow are errors. Reset clears the histories and stored scale. Appending samples does not revise earlier results, but starting the calculation with different prehistory can change them.
    
    ## Step response
    
    Consider 128 observations at 100 followed by 256 at 110, with no reset at the change. Offset zero is index 128. Since the first new price enters the center with weight $1-c_1$, the first center is $100+10(1-c_1)$. Only one error is nonzero in exact arithmetic, so the first RMS is $10c_1/\sqrt N$.
    
    For $N=20$, the center is 101.9912 and the error is 8.0088. The RMS is 1.7908. With $m=1$, the boundaries are approximately 100.2004 and 103.7820. The new price is already outside, although its own error has widened the envelope.
    
    ![The three centers overshoot 110 by similar amounts at different times. The RMS falls abruptly when the initial error leaves each window.](assets/s02.svg)
    
    *Figure 6. Permanent step, with centers above and RMS below. The display enlarges the transition; measurements include all 256 post-step samples. Dates on all synthetic charts label observations, not market sessions.* [Interactive chart](assets/s02.html)
    
    | $N$ | First center | Overshoot (% of step) | Peak offset | Settling offset | Peak RMS | RMS at offset $N$ |
    |---:|---:|---:|---:|---:|---:|---:|
    | 10 | 103.5768 | 21.15% | 3 | 8 | 2.3352 | 1.1524 |
    | 20 | 101.9912 | 20.71% | 7 | 16 | 2.3621 | 1.5405 |
    | 40 | 101.0512 | 20.78% | 14 | 31 | 2.3693 | 1.9005 |
    
    The center responds at offset zero in all cases. Overshoot is the excess above 110 divided by the ten-unit step, not by the final price. Settling begins at the first offset after which the center stays within 110 ± 0.2 through offset 255. All three centers subsequently dip to about 109.91 after their peaks. This damped movement comes from the recursive filter; the input never falls below 110 after the jump.
    
    The RMS starts and ends near zero, so a percentage of its net change would be misleading. Its peak occurs at offset $N-1$ in each run. The next observation removes the first large error from the window. In exact arithmetic the change in the sum is $Q_t-Q_{t-1}=e_t^2-e_{t-N}^2$. The drop depends on the departing error as much as the incoming one.
    
    ### One isolated observation
    
    ![The isolated spike is gone after one sample. Elevated RMS persists for about one window, with the shortest window producing the highest peak.](assets/s05.svg)
    
    *Figure 7. One sample at 110 at index 128, with 128 samples at 100 before it and 255 at 100 after it. Same lengths, multiplier and units as Figure 6.* [Interactive chart](assets/s05.html)
    
    The first observation is indistinguishable from the permanent step. On the next observation price returns to 100, but the center still carries part of the spike. Peak RMS values for lengths 10, 20 and 40 are now 2.7936, 2.1084 and 1.5366. The short window gives the isolated disturbance more weight. For length 20 the RMS falls from 2.1084 to 1.1129 when the first error expires. The remaining width records the center's response to the spike.
    
    ### Sustained change in dispersion
    
    ![A larger oscillation about an unchanged mean raises the residual scale to a lasting new level instead of producing a single pulse.](assets/s06.svg)
    
    *Figure 8. An eight-sample sine wave about 100 changes amplitude from 1 to 4 at index 512. The change is at a zero crossing; the first different price occurs at 513. All 1,024 samples form one continuous run.* [Interactive chart](assets/s06.html)
    
    Over samples 256–511 and 768–1023, the 20-sample RMS changes from 0.6983 to 2.7932. The fourfold increase persists because every cycle supplies new errors. At length 10 the RMS varies within each cycle: its range changes from 0.5527–0.6372 to 2.2110–2.5488. This variation occurs even with constant amplitude on either side of the change.
    
    ## Frequency response
    
    The center and the residual have linear frequency responses after initialization. The boundaries do not: squaring, taking a square root and retaining a value at zero break linear superposition. A response curve for the center would omit the changing distance to each boundary.
    
    For a settled sinusoid with amplitude $A$ and angular frequency $\omega$, let $H_e$ denote the response of the residual filter. Its sinusoidal error has amplitude $B=A\lvert H_e(e^{j\omega})\rvert$. Squaring the error produces a constant term and an oscillation at twice the frequency. A window covering whole cycles of that oscillation gives the constant scale $B/\sqrt{2}$; a partial cycle can leave a ripple. [Appendix A](#appendix-a-the-residual-and-a-periodic-input) gives the finite-window expression.
    
    ![On the fast sine wave the ten-sample RMS oscillates but the twenty- and forty-sample scales are flat.](assets/s07.svg)
    
    *Figure 9. Period 8, amplitude 2, mean 100. The final 64 samples show eight cycles. The square of the residual repeats every four samples.* [Interactive chart](assets/s07.html)
    
    ![On the slow sine wave all three centers closely follow price, but their tracking errors and RMS ranges differ substantially.](assets/s08.svg)
    
    *Figure 10. Period 64, otherwise identical to Figure 9. The final 128 samples show two cycles. The RMS axis is rescaled; compare numerical values rather than panel heights.* [Interactive chart](assets/s08.html)
    
    Each run starts at zero phase and contains 1,024 noiseless observations. The table uses indices 512–1023, an integer number of cycles in both runs. **Cycle RMS** measures all 512 residuals together. **Rolling RMS** is the range of the actual indicator over those same observations.
    
    | Period | $N$ | Cycle RMS | Rolling RMS |
    |---:|---:|---:|---:|
    | 8 | 10 | 1.1929 | 1.1055–1.2744 |
    | 8 | 20 | 1.3966 | 1.3966–1.3966 |
    | 8 | 40 | 1.4131 | 1.4131–1.4131 |
    | 64 | 10 | 0.0346 | 0.0135–0.0470 |
    | 64 | 20 | 0.1375 | 0.1000–0.1667 |
    | 64 | 40 | 0.5146 | 0.4660–0.5589 |
    
    At period 8, lengths 20 and 40 span five and ten complete cycles of the squared error. At period 64 the squared error repeats every 32 samples, so none of the windows cancels the ripple. The 20-sample cycle RMS falls by about a factor of ten between the two inputs despite identical price amplitude. Yet at $m=1$ every case has 256 of 512 observations outside. Equal occupancy can conceal very different tracking errors.
    
    ## Interpretation and limitations
    
    The most direct counterexample to interpreting band width as price movement is a sustained linear trend. The residual filter responds to second differences. A ramp has constant first differences, so it supplies no new forcing to the residual. Reversing its slope changes that immediately.
    
    ![Price and centers coincide on the rising ramp, then diverge at the reversal. RMS peaks highest for the longest length.](assets/s09.svg)
    
    *Figure 11. Two 128-sample ramps from 100 to 131.75 and back at 0.25 price units per sample. Indices 127 and 128 both equal 131.75. The lower pane shows the response to the turn.* [Interactive chart](assets/s09.html)
    
    During the first 128 observations the maximum absolute tracking error across lengths was below $4\times10^{-13}$ price units. At the second equal high, the 20-sample center had already risen to 131.9502, above every input. After the turn, peak RMS values were 0.1860, 0.3759 and 0.7541 for lengths 10, 20 and 40. The slopes on either side have the same magnitude. The elevated width reflects the change of direction and the time needed for the center to follow it.
    
    Consequently, a narrow band can accompany a large directional move. A wide one can survive a return to a fixed price. A boundary does not represent a Gaussian confidence limit, and low delay for a slowly varying center does not remove the finite memory of the width. Changing the sampling interval, component or length changes which movements count as tracking errors.
    
    ## References
    
    [BibTeX](references.bib)
    
    Ehlers, J. (n.d.-a). *Ultimate channel and ultimate bands*. MESA Software. [Author manuscript](https://www.mesasoftware.com/papers/UltimateChannel.pdf)
    
    Ehlers, J. (n.d.-b). *The ultimate smoother*. MESA Software. [Author manuscript](https://www.mesasoftware.com/papers/UltimateSmoother.pdf)
    
    Ehlers, J. F. (2024a, May). Ultimate channels and ultimate bands. *Technical Analysis of Stocks & Commodities, 42*(5), 8–11. [Publisher record](https://store.traders.com/stcov428ulch.html)
    
    Ehlers, J. F. (2024b, April). The ultimate smoother. *Technical Analysis of Stocks & Commodities, 42*(4), 8–15. [Publisher record](https://store.traders.com/stcov428ulsm.html)
    
    Technical Analysis, Inc. (2024, May). Traders’ tips. *Technical Analysis of Stocks & Commodities, 42*(5), 42–48. [Publisher record](https://store.traders.com/stcov424trti4.html)
    
    ## Appendix A. The residual and a periodic input
    
    Subtract the center recurrence from $x_t$ and collect the terms in $x_{t-1}-M_{t-1}$ and $x_{t-2}-M_{t-2}$. This gives the complementary high-pass filter (Ehlers, n.d.-b, Code Listings 3 and 5):
    
    $$
    e_t=c_1(x_t-2x_{t-1}+x_{t-2})+c_2e_{t-1}+c_3e_{t-2}.
    $$
    
    The initial three errors vanish. Hence a linear ramp starting at the first sample is tracked exactly in real arithmetic. A later slope change excites a transient whose characteristic roots are $a\exp(\pm j\theta)$, where $j^2=-1$. Their magnitude $a<1$ explains the decay in [Figure 6](#step-response).
    
    With $z^{-1}$ denoting a one-sample delay, the ratio of the residual to the input in the transform domain is
    
    $$
    H_e(z)=1-H_{\mathrm{US}}(z)=\frac{c_1(1-z^{-1})^2}{1-c_2z^{-1}-c_3z^{-2}}.
    $$
    
    For a settled input $x_t=b+A\sin(\omega t)$ of period $P>2$, set $\omega=2\pi/P$ and $z=\exp(j\omega)$. Write the residual as $e_t=B\sin(\omega t+\phi)$ with $B=A\lvert H_e(z)\rvert$ and $\phi=\arg H_e(z)$. Applying $2\sin^2 u=1-\cos(2u)$ and summing the finite geometric series gives
    
    $$
    \begin{aligned}
    \frac{Q_t}{N}
    &=\frac{B^2}{2}\left[1-\frac{1}{N}\sum_{k=0}^{N-1}\cos(2\omega t+2\phi-2\omega k)\right]\\
    &=\frac{B^2}{2}\left[1-\frac{\sin(N\omega)}{N\sin\omega}
    \cos\big(2\omega t+2\phi-(N-1)\omega\big)\right].
    \end{aligned}
    $$
    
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
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/ultimate-bands/references.bib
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

## Assistant

The article is in place. I’ll check the equations, links, bibliography, and final chart data.

## Activity

    $ assets=notes/indicators/john-ehlers/ultimate-bands/assets; scratch=/tmp/ulb.9HQ8xL; go/istudy "$assets/s04.json" "$scratch/zoom"; cmp "$scratch/zoom-data.json" "$scratch/s04-data.json"; python3 - <<'PY'
        import json
        from pathlib import Path
        root=Path('/tmp/ulb.9HQ8xL'); data=json.loads((root/'s01-data.json').read_text())['series']; print([row for row in data['ulb-20-1']['data'] if row['time']=='2026-12-11T13:47:00']); print([row for row in data['ant']['data'] if row['time']=='2026-12-11T13:47:00']);
        PY
        cd notes/indicators/john-ehlers/ultimate-bands && python3 assets/measure.py >/tmp/ulb.9HQ8xL/final.log && pandoc -f gfm+tex_math_dollars -t html5 --mathml --fail-if-warnings readme.md -o /tmp/ulb.9HQ8xL/article.html; node <<'JS'
        const katex=require('/tmp/ulb.9HQ8xL/node_modules/katex');
        const text = require('node:fs').readFileSync('readme.md','utf8'); let count=0;
        for(const [,delimiter,formula] of text.matchAll(/(\${1,2})([\s\S]+?)\1/g)) {
          katex.renderToString(formula,{displayMode:delimiter==='$$',throwOnError:true,strict:'error'}); count++;
        }
        console.log('KaTeX equations:',count);
        JS
        wc -w readme.md; rg -o '<h[23] id="[^" ]+' /tmp/ulb.9HQ8xL/article.html; du -sh .; git status -u --short | wc -l; git diff --check; rg -l '/home/dev|/tmp/ulb' .; tail -4 /tmp/ulb.9HQ8xL/final.log
    wrote /tmp/ulb.9HQ8xL/zoom-data.json and /tmp/ulb.9HQ8xL/zoom-layout.json
    [{'time': '2026-12-11T13:47:00', 'value': 119.33054973881693}]
    [{'time': '2026-12-11T13:47:00', 'price': 119.19, 'volume': 67942.15766}]
    KaTeX equations: 70
    3655 readme.md
    <h2 id="history-and-development
    <h2 id="purpose-and-trading-applications
    <h2 id="intuition
    <h2 id="parameters
    <h3 id="changing-the-shared-length
    <h3 id="multiplier-and-containment
    <h2 id="mathematical-formulation
    <h3 id="center-and-seed
    <h3 id="scale-and-boundaries
    <h3 id="availability-and-exceptional-inputs
    <h2 id="step-response
    <h3 id="one-isolated-observation
    <h3 id="sustained-change-in-dispersion
    <h2 id="frequency-response
    <h2 id="interpretation-and-limitations
    <h2 id="references
    <h2 id="appendix-a-the-residual-and-a-periodic-input
    <h2 id="appendix-b-dispersion-and-the-crossing-bound
    <h2 id="appendix-c-versions-and-reproduction
    12M    .
    42
    s08 40: cycle RMS, width range, outside 0.5145653953295654 0.4659939500197051 0.5589317764149188 256
    s09 10: first center, peak RMS, offset, RMS at N 131.91058041257958 0.18595209385265166 9 0.17891765169142781
    s09 20: first center, peak RMS, offset, RMS at N 131.95022029467714 0.3759359251685972 19 0.3732976354850823
    s09 40: first center, peak RMS, offset, RMS at N 131.97371998124632 0.754123056537058 39 0.7533328452951098
    ✓ • 851ms

## Activity

    $ apply_patch <<'PATCH'
        *** Begin Patch
        *** Update File: notes/indicators/john-ehlers/ultimate-bands/readme.md
        @@
        -The defaults reproduce the settings in Ehlers' example (n.d.-a, Figure 2). Lengths 10 and 40 and the alternative multipliers below are comparisons, not recommendations. A sample is an accepted observation, not necessarily a fixed interval of clock time.
        +The defaults reproduce the published example (Ehlers, n.d.-a, Figure 2). Lengths 10 and 40 and the alternative multipliers below are comparisons, not recommendations. A sample is an accepted observation, not necessarily a fixed interval of clock time.
        @@
        -The stored scale starts at zero. The conditional assignment in the EasyLanguage listing matters: an exactly zero sum **retains** the last scale, even if that scale was positive (Ehlers, n.d.-a, Code Listing 2). A tiny positive sum instead produces a new, tiny scale. With an all-zero first window the scale is zero. The square root restores price units after averaging squared prices differences.
        +The stored scale starts at zero. The conditional assignment in the EasyLanguage listing matters: an exactly zero sum **retains** the last scale, even if that scale was positive (Ehlers, n.d.-a, Code Listing 2). A tiny positive sum instead produces a new, tiny scale. With an all-zero first window the scale is zero. The square root restores price units after averaging squared price differences.
        *** End Patch
        PATCH
        cd notes/indicators/john-ehlers/ultimate-bands && pandoc -f bibtex -t csljson --fail-if-warnings references.bib -o /tmp/ulb.9HQ8xL/bib.json && pandoc -f gfm+tex_math_dollars -t html5 --mathml --fail-if-warnings readme.md -o /tmp/ulb.9HQ8xL/article.html && python3 - <<'PY'
        import re, json, pathlib, xml.etree.ElementTree as etree
        root=pathlib.Path('/tmp/ulb.9HQ8xL'); article=(root/'article.html').read_text(); records=json.loads((root/'bib.json').read_text()); assert len(set(entry['id'] for entry in records))==len(records)==5; assert set(re.findall('href="(https:.*?)"',article))=={entry['URL'] for entry in records}; print([(item['id'],item.get('page')) for item in records]); print('MathML',article.count('<math '));
        for link in re.findall('(?:href|src)="(.*?)"',article):
            if link.startswith('#'): assert f'id="{link[1:]}"' in article, link
            elif not link.startswith('https:'):assert pathlib.Path(link).is_file(), link
        for file in pathlib.Path('assets').glob('*.svg'):
            assert str(file) in article; assert etree.parse(file).getroot().tag.endswith('svg');
            if file.stem.startswith('s0'):
                assert str(file.with_suffix('.html')) in article; assert file.with_suffix('.json').exists();
        figs=re.findall(r'\*Figure (\d+)\.',pathlib.Path('readme.md').read_text()); assert list(map(int,figs))==list(range(1,12));print('References, figures and links OK')
        PY
        rg -n '^ +$|[[:blank:]]+$' -g '*.md' -g '*.bib' -g '*.py' -g '*.sh' -g '*.json' -g '*.cjs' .; git status --short --untracked-files=normal; git diff --check
    Success. Updated the following files:
    M notes/indicators/john-ehlers/ultimate-bands/readme.md
    [('ehlers2024mesaUltimateChannelBands', None), ('ehlers2024mesaUltimateSmoother', None), ('ehlers2024ultimateChannelsBands', '8-11'), ('ehlers2024ultimateSmoother', '8-15'), ('tradersTips2024may', '42-48')]
    MathML 70
    References, figures and links OK
    ?? ./
    ✓ • 190ms

## Assistant

All 70 equations rendered, and the links and bibliography passed validation. I’ll run the focused indicator tests next.

## Activity

    $ (cd go && go test ./indicators/johnehlers/ultimatebands); PYTHONDONTWRITEBYTECODE=1 python3 -m unittest py.indicators.john_ehlers.ultimate_bands.test_ultimate_bands; git status --short; git diff --check
    ok      zpano/indicators/johnehlers/ultimatebands    0.004s
    .......
    ----------------------------------------------------------------------
    Ran 7 tests in 0.018s
    
    OK
    ?? notes/indicators/john-ehlers/ultimate-bands/
    ✓ • 371ms

## Assistant

Implemented the **Ultimate Bands (ULB)** encyclopedia entry in `notes/indicators/john-ehlers/ultimate-bands/readme.md`.

- Complete mathematical derivation, interpretation, limitations and three appendices.
- Nine reproducible studies with interactive HTML and SVG charts.
- Two original explanatory diagrams.
- APA 7 references and `references.bib`.
- Chart regeneration and numerical verification scripts.

**Validation:** All five language implementations produced identical plotted values and timestamps. All 70 mathematical expressions rendered successfully. Go and Python indicator tests passed.

The original research description and indicator implementations remain unchanged.
