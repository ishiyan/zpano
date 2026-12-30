# Codex conversation

## User

Now we made the `notes/indicators/shared/skills/indicator-essay/SKILL.md` skill to write essays on our indicators.
This skill works and creates interesting essays.
However, we want to create a second skill in the `notes/indicators/shared/skills/indicator-description/` folder to write a more traditional technical description of an indicator.
These technical descriptions for various indicators will for an encyclopedia-like corpus.
The difference between an essay and this technical description is subtle but very important.
It should contain almost the same ingridients as an essay but in technical description / academical style:
- a history of indicator's creation and publication;
- what is the use of this indicator in trading, illustrated with charts;
- which questions does this indicator answer;
- an intuition about this indicator, physical and philosophical analogies;
- optional illustrative material, helping to understsnd concepts and details. Illustrations should be generated as SVG files in the related `assets/` folder;
- parameter values of the indicator (use table form if there are many of them) and their meaning, illustrated with charts;
- mathematics with formulae derivations (should be presented as LaTeX, $$ for display and $ for inline modes), lengthy equations or mathematrical derivations can be moved to appendix at the end of the document;
- how indicator behaves on a "step-up" data (illustrated with charts) and how this behavior is influenced by parameter values, does it over-shoot / under-shoot and why (intuition or analogy will be great here);
- indicator frequency response behavior (illustrated with charts), how this behavior is influenced by parameter values, what are the intuition and analogies;
- bibtex literature references in the APA-7 style: books / journals / forums / mql5 / pinescript / git repos. If available, include cover images (as illustrations) for referenced books and journals.
  Adapt the `to_convert/skills/bibliography/` skill for this purpose.

The goal of this session is to create a comprehensive skill located in `notes/indicators/shared/skills/indicator-description/` folder.
This skill, given an indicartor and optional description markdown file, should analyze available information and create a technical/academical-style description of this indicator in the `readme.md` file insige the given folder.
It should:
- be model-independent (be able to work with codex, claude, openapi, etc.);
- no need for it to be loaded automatically, I will always say when and from where it should be loaded;
- be self-sufficient (no references to external skills);
- contain language styling part;

You can clone the existing `notes/indicators/shared/skills/indicator-essay/` skill and modify it for the new purpose.

## Assistant

I’ll compare the essay and bibliography skills with existing indicator notes.

## Activity

    $ pwd; ls notes/indicators/shared/skills; wc -l notes/indicators/shared/skills/indicator-essay/SKILL.md to_convert/skills/bibliography/SKILL.md; cat notes/indicators/shared/skills/indicator-essay/SKILL.md
    /home/dev/repos/chi/zpano
    indicator-essay
    wc: to_convert/skills/bibliography/SKILL.md: No such file or directory
      48 notes/indicators/shared/skills/indicator-essay/SKILL.md
      48 total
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

    $ rg --files --hidden --no-ignore -g '!*node_modules*' -g '!**/.git/**' | rg '(/bibliography/|indicator-essay/|^notes/.*AGENTS.md|^notes/indicators/.*/readme.md)' | head -110; ls -la to_convert/skills/; cat notes/indicators/shared/skills/indicator-essay/references/{bibliography,research,quality-review}.md
    notes/indicators/shared/skills/indicator-essay/scripts/generate-synthetic.cjs
    notes/indicators/shared/skills/indicator-essay/scripts/export-svg.cjs
    notes/indicators/shared/skills/indicator-essay/examples/moving-average-plan.md
    notes/indicators/shared/skills/indicator-essay/examples/writing-examples.md
    notes/indicators/shared/skills/indicator-essay/examples/oscillator-plan.md
    notes/indicators/shared/skills/indicator-essay/examples/periodogram-plan.md
    to-convert/skills/bibliography/formatting/apa7-style.md
    notes/indicators/shared/skills/indicator-essay/references/synthetic-data.md
    notes/indicators/shared/skills/indicator-essay/references/writing-style.md
    notes/indicators/shared/skills/indicator-essay/references/essay-structure.md
    notes/indicators/shared/skills/indicator-essay/references/illustration-planning.md
    notes/indicators/shared/skills/indicator-essay/references/indicator-study.md
    notes/indicators/shared/skills/indicator-essay/references/frequency-response.md
    notes/indicators/shared/skills/indicator-essay/references/quality-review.md
    notes/indicators/shared/skills/indicator-essay/references/mathematics.md
    notes/indicators/shared/skills/indicator-essay/references/research.md
    notes/indicators/shared/skills/indicator-essay/references/bibliography.md
    notes/indicators/shared/skills/indicator-essay/templates/references.bib
    notes/indicators/shared/skills/indicator-essay/templates/frequency-response.json
    notes/indicators/shared/skills/indicator-essay/templates/run.sh
    notes/indicators/shared/skills/indicator-essay/templates/essay-plan.md
    notes/indicators/shared/skills/indicator-essay/templates/study.json
    notes/indicators/shared/skills/indicator-essay/SKILL.md
    notes/indicators/shared/skills/indicator-essay/recipes/three-sinusoids.json
    notes/indicators/shared/skills/indicator-essay/recipes/linear-period-sweep.json
    notes/indicators/shared/skills/indicator-essay/recipes/step-up.json
    to-convert/skills/bibliography/formatting/other-styles.md
    to-convert/skills/bibliography/formatting/bibtex-rules.md
    to-convert/skills/bibliography/workflow/bibtex-processing.md
    to-convert/skills/bibliography/workflow/url-verification.md
    to-convert/skills/bibliography/SKILL.md
    to-convert/skills/bibliography/reference/metadata-sources.md
    to-convert/skills/bibliography/reference/search-strategies.md
    ls: cannot access 'to_convert/skills/': No such file or directory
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
    ✓ • 235ms

## Activity

    $ cat /home/dev/.codex/skills/.system/skill-creator/SKILL.md; git status --short; ls -la notes/indicators; ls -la notes/indicators/shared; cat to-convert/skills/bibliography/SKILL.md
    ---
    name: skill-creator
    description: Create or update a Codex skill with appropriately scoped instructions and any needed supporting resources.
    metadata:
      short-description: Create or update a skill
    ---
    
    # Skill Creator
    
    Create skills that give Codex useful, non-obvious guidance without constraining unrelated work.
    
    ## Core Principles
    
    **Assume Codex is already capable.** Include only information that changes its decisions or improves its work. Remove generic advice, repeated instructions, speculative edge cases, and examples that do not materially clarify the task.
    
    **Preserve user intent and scope.** A skill should support the requested task, not replace the user's chosen product, expand the assignment, modify unrelated configuration, or imply permission for additional external actions. Do not turn a particular example, past failure, or personal preference into a universal requirement.
    
    Approval to complete a task does not expand its scope or execution permissions. For retrying or externally mutating workflows, define a stopping condition proportional to the risk.
    
    **Match specificity to the risk.** Give the model room to choose an appropriate approach when multiple approaches are reasonable. Use detailed steps, deterministic scripts, or absolute language only when correctness, safety, permissions, or a genuinely fragile workflow requires them.
    
    For open-ended work, describe the outcome and relevant decision criteria. For workflows with a preferred shape, offer useful examples or configurable scripts. Reserve fixed sequences and narrow parameters for operations where deviation would cause a concrete problem. Preserve non-obvious operational invariants, distinguish actual requirements from optional recommendations or local conventions, and avoid restating policies already enforced elsewhere.
    
    **Keep discovery cheap and precise.** Skill names and descriptions are available before a skill is loaded. Describe the actual capability and when it applies, adding exclusions only when they prevent likely misrouting. Avoid exhaustive capability lists and catchalls that attract unrelated requests.
    
    Keep skills self-contained; refer to another skill or tool only when the requested workflow genuinely requires it and it is available in the target environment. Specialized review, hardening, or audit workflows should apply when requested or genuinely needed, not merely because ordinary work touches the same subject.
    
    **Disclose detail progressively.** Keep shared purpose, essential constraints, and useful routing in `SKILL.md`. Put substantial mode-specific guidance, schemas, examples, or procedures in supporting references and read only the references relevant to the current task. A simple self-contained skill does not need a router or extra files.
    
    ## Anatomy of a Skill
    
    Every skill is a folder containing a required `SKILL.md` file and any optional resources its actual workflow needs:
    
    ```text
    skill-name/
    |-- SKILL.md                 Required skill instructions
    |   |-- YAML frontmatter     Required name and description
    |   `-- Markdown body        Instructions loaded when the skill is used
    |-- agents/                  Optional UI metadata and invocation policy
    |   `-- openai.yaml
    |-- scripts/                 Optional executable helpers
    |-- references/              Optional documentation loaded as needed
    `-- assets/                  Optional files used in generated output
    ```
    
    Choose the structure that fits the actual task. Some skills are short and self-contained; others route among operating modes or delegate complex mechanics to scripts. Avoid creating directories, placeholders, examples, or ancillary documentation without a clear use.
    
    ### SKILL.md
    
    The YAML frontmatter identifies the skill and determines when it should be considered. Include the required `name` and `description`, and preserve supported optional fields such as existing `metadata` when appropriate.
    
    The Markdown body is loaded only when the skill is used. Put the purpose, essential workflow, real constraints, and useful links there. Keep detailed procedures and examples in supporting references when they are relevant only to particular modes.
    
    Skill information is disclosed in three stages:
    
    1. **Name and description:** Available during skill selection, so keep them concise and discriminating.
    2. **SKILL.md body:** Loaded when the skill applies, so keep its instructions relevant to that task.
    3. **Supporting resources:** Read or execute only when the current task actually needs them.
    
    The entrypoint should be as short as the task permits while retaining important constraints. A large upper bound is not a target: move conditional detail into references when doing so improves clarity or context use, rather than waiting for the file to become unwieldy.
    
    ### Scripts
    
    Use `scripts/` for executable code when the same logic would otherwise be rewritten repeatedly or deterministic execution materially improves reliability.
    
    - **Example:** `scripts/rotate_pdf.py` for a PDF operation that would otherwise require recreating the same code.
    - **Useful for:** Repeated transformations, reliable API operations, data processing, and other concrete automation.
    - **Validation:** Run new or changed scripts to verify their behavior. Scripts can usually be executed without loading their full implementation into context, although an agent may need to inspect them when patching or adapting them.
    
    ### References
    
    Use `references/` for documentation that is needed only in particular contexts.
    
    - **Examples:** `references/schema.md` for database tables, `references/policies.md` for domain rules, `references/api_docs.md` for an API, or separate writing guides for different deliverables.
    - **Useful for:** Schemas, API documentation, company policies, format-specific procedures, detailed workflows, and substantial examples.
    - **Routing:** Link each reference from `SKILL.md` or another relevant resource and explain when it should be read. Keep information in one place instead of duplicating it across the entrypoint and references.
    
    Keep references focused on maintained, task-specific information that changes the agent's decisions. Avoid copied manuals, exhaustive catalogs, and generic tutorials already available from authoritative sources. Before removing existing resources, inspect their callers and purpose.
    
    For large references, include useful search terms or a short contents section when that makes the needed material easier to find.
    
    ### Assets
    
    Use `assets/` for files that belong in generated output rather than in the model's instructions.
    
    - **Examples:** `assets/logo.png`, `assets/slides.pptx`, `assets/font.ttf`, or `assets/frontend-template/`.
    - **Useful for:** Templates, images, fonts, icons, boilerplate projects, and other files copied or adapted into the result.
    - **Context:** Do not load assets as instructions unless the task requires inspecting them.
    
    ### UI Metadata and Invocation Policy
    
    `agents/openai.yaml` can provide UI-facing metadata such as `display_name`, `short_description`, and `default_prompt`, along with invocation policy. When creating or updating those settings, read [references/openai_yaml.md](references/openai_yaml.md) and keep the values consistent with the skill.
    
    Automatic skill selection is allowed by default. Change that default only when the user explicitly requests an explicit-only skill:
    
    ```yaml
    policy:
      allow_implicit_invocation: false
    ```
    
    This keeps the skill available when explicitly invoked as `$skill-name` without adding it to the model context automatically. Preserve unrelated existing UI, policy, and dependency fields when updating `agents/openai.yaml`.
    
    The initializer creates this file automatically. For new or interface-only metadata, generate it with:
    
    ```bash
    scripts/generate_openai_yaml.py <path/to/skill-folder> --interface key=value
    ```
    
    The generator replaces the entire file. If an existing file contains `policy` or `dependencies`, update only the intended fields in place instead of regenerating it.
    
    Include optional interface fields only when the user provides or requests them.
    
    ### What Not to Include
    
    Include files that directly support the skill's work. Avoid adding a `README.md`, installation guide, changelog, duplicated quick reference, or other auxiliary documentation unless a specific task or packaging requirement calls for it.
    
    ## Progressive Disclosure in Practice
    
    For a skill with multiple substantial modes, keep the shared guidance and mode-selection criteria in `SKILL.md`. Link each supporting reference where its use becomes relevant. Do not load every reference by default, duplicate reference content in the entrypoint, or add a routing layer when there is nothing meaningful to route.
    
    For example, a deployment skill can keep provider selection in `SKILL.md` and separate provider details:
    
    ```text
    cloud-deploy/
    |-- SKILL.md
    `-- references/
        |-- aws.md
        |-- gcp.md
        `-- azure.md
    ```
    
    When the user chooses AWS, read `references/aws.md`; do not also load the GCP and Azure guides. The same pattern can separate business domains, deliverable types, or other genuinely distinct operating modes.
    
    A short skill can instead route to details only when an advanced operation needs them:
    
    ```markdown
    ## Documents
    
    Handle ordinary edits directly.
    
    - For tracked changes, read [references/redlining.md](references/redlining.md).
    - For document internals, read [references/ooxml.md](references/ooxml.md).
    ```
    
    These examples illustrate options, not a required structure. Choose the organization that makes the skill easier to use without loading irrelevant material.
    
    ## Create or Update a Skill
    
    Adapt the work to the request. Creating a complex new skill may involve understanding realistic use cases, choosing supporting resources, initializing files, writing instructions, and validating the result. A narrow update to an existing skill may require only a focused edit and validation.
    
    Ask clarifying questions only when the missing information matters and cannot be reasonably inferred. Respect a user-specified location; otherwise create discoverable skills in `$CODEX_HOME/skills`, or `~/.codex/skills` when `CODEX_HOME` is unset.
    
    Keep automatic skill selection enabled unless the user explicitly requests an explicit-only skill. When the intended invocation mode is genuinely unclear and matters to the requested workflow, ask whether the user wants normal automatic discovery or explicit-only invocation; otherwise preserve the default. Do not infer explicit-only invocation from sensitive operations or required approvals: keep the skill discoverable and require authorization immediately before the actual mutation. Preserve an existing skill's invocation policy unless the user asks to change it.
    
    For a new or substantially revised skill, consider the actual requests it should handle and which reusable resources would improve those tasks:
    
    - A repeated PDF transformation may justify a `scripts/rotate_pdf.py` helper.
    - An application-building workflow may benefit from an `assets/frontend-template/` starter.
    - A data-analysis skill may need a `references/schema.md` guide to avoid rediscovering table relationships.
    
    Create those resources only when their concrete benefit justifies them. If the user has already explained the task clearly, proceed without requesting additional examples.
    
    ### Naming
    
    - Use lowercase letters, digits, and hyphens.
    - Keep names under 64 characters and prefer short action-oriented names.
    - Namespace by tool or domain when doing so improves discovery.
    - Name the skill folder after the skill.
    
    ### Initialize a New Skill
    
    For a new skill, use the bundled initializer when it helps create the required files consistently:
    
    ```bash
    scripts/init_skill.py <skill-name> --path <output-directory> [--resources scripts,references,assets] [--examples]
    ```
    
    For example:
    
    ```bash
    scripts/init_skill.py my-skill --path "${CODEX_HOME:-$HOME/.codex}/skills"
    scripts/init_skill.py my-skill --path "${CODEX_HOME:-$HOME/.codex}/skills" --resources references
    ```
    
    Request only the resource directories the skill needs. Use `--examples` only when concrete placeholders would help, and replace or remove them before finishing. Do not initialize an existing skill again.
    
    The initializer creates the skill directory, a concise `SKILL.md` starter, and `agents/openai.yaml`. It creates resource directories and example files only when requested. Pass generated UI values as `--interface key=value` when needed.
    
    ### Write the Instructions
    
    The frontmatter `description` should briefly explain what the skill does and when it applies. Include a meaningful boundary when similar requests should not activate the skill.
    
    For example:
    
    ```yaml
    description: Create or edit Word documents when formatting, tracked changes, or comments require document-specific handling.
    ```
    
    Put detailed workflows, tool choices, examples, and operating modes in the body or relevant references rather than listing them all in the description. Preserve supported optional frontmatter, such as existing `metadata`, when appropriate.
    
    Write only the instructions needed for another Codex instance to perform the task well. State the desired outcome, non-obvious context, real constraints, and relevant references or tools. Preserve the user's explicit choices and existing authorization boundaries. Avoid prescribing a fixed structure, process, or number of steps when the task does not require one.
    
    ### Validate and Iterate
    
    Validate the completed skill with:
    
    ```bash
    scripts/quick_validate.py <path/to/skill-folder>
    ```
    
    The validator checks frontmatter, naming, and unfinished scaffold placeholders; it does not prove that the skill makes good decisions. Also check that descriptions remain discriminating, instructions preserve user intent, references are discoverable, and any added scripts actually work.
    
    When testing is warranted, verify observable behavior or meaningful invariants. Avoid tests that merely match generated wording, headings, or regex patterns.
    
    Improve the skill based on real usage or demonstrated failures. Prefer a narrow correction to accumulating universal rules for every observed example.
    
    ## Independent Forward-Testing
    
    Use an independent subagent pass when a skill is sufficiently complex or risky that realistic behavioral validation would add meaningful confidence, and when delegation is available and authorized. Ordinary creation or small edits do not automatically require subagents.
    
    Give the evaluating agent a realistic user request, the skill, and the minimum raw artifacts needed to perform the task. Do not provide the intended answer, suspected bug, proposed fix, or prior conclusions unless the evaluation genuinely requires them.
    
    For example:
    
    ```text
    Use $skill-name at /path/to/skill-name to complete this realistic request.
    ```
    
    Keep the evaluation scoped to permitted resources and side effects. Use an isolated temporary workspace for generated artifacts so they do not enter the working tree or contaminate later evaluations. Ask for approval when the proposed evaluation would require additional authorization, affect a live production system, or impose substantial time or cost. Review the actual outcome and artifacts, then make only changes supported by the observed behavior.
    total 28
    drwxr-xr-x  7 dev dev 4096 Dec 26 21:26 .
    drwxr-xr-x  4 dev dev 4096 Dec 25 17:52 ..
    drwxr-xr-x  4 dev dev 4096 Dec 26 21:37 comparisons
    drwxr-xr-x  4 dev dev 4096 Dec 26 21:24 custom
    drwxr-xr-x 11 dev dev 4096 Dec 26 21:27 john-ehlers
    drwxr-xr-x  4 dev dev 4096 Dec 26 19:08 lars-von-thienen
    drwxr-xr-x  5 dev dev 4096 Dec 29 21:23 shared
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
    ---
    name: bibliography
    description: Manage citations and bibliographies for technical and academic writing. Parse BibTeX files, format references in APA 7 (default), Nature, Vancouver, IEEE, or Chicago style, verify URL liveness with access-date stamping, and enrich entries with Google Books links. Use when formatting references, processing .bib files, validating citations, or building a bibliography.
    ---
    
    # Bibliography
    
    Format, validate, and manage citations. Default style: APA 7. Supports BibTeX input and multiple output styles.
    
    ## When to Use
    
    - Formatting a reference list or bibliography section
    - Processing an existing .bib file into styled output
    - Verifying URLs in references are live and stamping access dates
    - Finding or citing papers (search strategies)
    - Converting between citation formats
    - Building a bibliography from scratch
    
    ## Supported Styles
    
    | Style | Use case | In-text format |
    |-------|----------|----------------|
    | **APA 7** (default) | Social sciences, technical writing, general | (Author, Year) |
    | **Nature** | Natural sciences journals | Superscript numbers |
    | **Vancouver** | Biomedical, clinical | Superscript numbers |
    | **IEEE** | Engineering, CS | Bracketed numbers |
    | **Chicago** | Humanities, history | (Author Year) or footnotes |
    
    See [formatting/apa7-style.md](formatting/apa7-style.md) for APA 7 rules.
    See [formatting/other-styles.md](formatting/other-styles.md) for Nature, Vancouver, IEEE, Chicago.
    
    ## Core Workflow
    
    ### 1. Input Assessment
    
    Determine what the user has:
    - **A .bib file** → Parse with BibTeX rules, then format. See [workflow/bibtex-processing.md](workflow/bibtex-processing.md)
    - **A list of references (plain text)** → Validate, enrich, format
    - **DOIs / URLs / paper titles** → Look up metadata, build entries
    - **Nothing yet** → Use search strategies to find sources. See [reference/search-strategies.md](reference/search-strategies.md)
    
    ### 2. Validation and Enrichment
    
    For every reference:
    1. Check required fields are present (per entry type)
    2. Verify URLs are accessible → stamp "Last accessed: YYYY-MM-DD"
    3. Resolve DOIs → confirm they point to the right paper
    4. Look up Google Books URL if entry is a book and user wants it
    5. Flag issues (missing fields, dead URLs, broken DOIs)
    
    See [workflow/url-verification.md](workflow/url-verification.md) for URL checking.
    
    ### 3. Formatted Output
    
    Produce the reference list in the chosen style. Rules:
    - One style per document (don't mix)
    - Alphabetical by first author (APA 7, Chicago) or order of appearance (Nature, Vancouver, IEEE)
    - Include DOI as URL when available
    - Include "Last accessed" date for web-only sources (no DOI)
    - Optionally include Google Books URL for books
    
    ## BibTeX Support
    
    When a user provides a .bib file:
    1. Parse all entries (understand types: @article, @book, @inproceedings, etc.)
    2. Validate syntax and required fields
    3. Detect duplicates
    4. Format output in the requested citation style
    5. Report issues
    
    See [formatting/bibtex-rules.md](formatting/bibtex-rules.md) for BibTeX entry types and field requirements.
    
    ## Google Books URLs
    
    Optional enrichment for book entries. Include when:
    - User requests it
    - The book has a Google Books preview available
    - Format: append after standard APA 7 entry as `Available at: [Google Books URL]`
    
    This isn't standard APA but is practical for web-published technical articles where readers benefit from direct book access.
    
    ## Reference Files
    
    - [formatting/apa7-style.md](formatting/apa7-style.md) — APA 7th edition rules
    - [formatting/other-styles.md](formatting/other-styles.md) — Nature, Vancouver, IEEE, Chicago
    - [formatting/bibtex-rules.md](formatting/bibtex-rules.md) — BibTeX entry types and formatting
    - [workflow/bibtex-processing.md](workflow/bibtex-processing.md) — Parsing and processing .bib files
    - [workflow/url-verification.md](workflow/url-verification.md) — URL liveness, access-date stamping
    - [reference/metadata-sources.md](reference/metadata-sources.md) — CrossRef, PubMed, arXiv, DataCite APIs
    - [reference/search-strategies.md](reference/search-strategies.md) — Google Scholar, PubMed search operators
    ✓ • 0ms

## Activity

    $ sed -n '90,205p' /home/dev/.codex/skills/.system/skill-creator/SKILL.md; ls -la notes/indicators; rg --files notes/indicators | grep -v /shared/ | head -65; cat notes/indicators/shared/skills/indicator-essay/templates/run.sh; cat notes/indicators/shared/skills/indicator-essay/references/{frequency-response,synthetic-data}.md
    ### UI Metadata and Invocation Policy
    
    `agents/openai.yaml` can provide UI-facing metadata such as `display_name`, `short_description`, and `default_prompt`, along with invocation policy. When creating or updating those settings, read [references/openai_yaml.md](references/openai_yaml.md) and keep the values consistent with the skill.
    
    Automatic skill selection is allowed by default. Change that default only when the user explicitly requests an explicit-only skill:
    
    ```yaml
    policy:
      allow_implicit_invocation: false
    ```
    
    This keeps the skill available when explicitly invoked as `$skill-name` without adding it to the model context automatically. Preserve unrelated existing UI, policy, and dependency fields when updating `agents/openai.yaml`.
    
    The initializer creates this file automatically. For new or interface-only metadata, generate it with:
    
    ```bash
    scripts/generate_openai_yaml.py <path/to/skill-folder> --interface key=value
    ```
    
    The generator replaces the entire file. If an existing file contains `policy` or `dependencies`, update only the intended fields in place instead of regenerating it.
    
    Include optional interface fields only when the user provides or requests them.
    
    ### What Not to Include
    
    Include files that directly support the skill's work. Avoid adding a `README.md`, installation guide, changelog, duplicated quick reference, or other auxiliary documentation unless a specific task or packaging requirement calls for it.
    
    ## Progressive Disclosure in Practice
    
    For a skill with multiple substantial modes, keep the shared guidance and mode-selection criteria in `SKILL.md`. Link each supporting reference where its use becomes relevant. Do not load every reference by default, duplicate reference content in the entrypoint, or add a routing layer when there is nothing meaningful to route.
    
    For example, a deployment skill can keep provider selection in `SKILL.md` and separate provider details:
    
    ```text
    cloud-deploy/
    |-- SKILL.md
    `-- references/
        |-- aws.md
        |-- gcp.md
        `-- azure.md
    ```
    
    When the user chooses AWS, read `references/aws.md`; do not also load the GCP and Azure guides. The same pattern can separate business domains, deliverable types, or other genuinely distinct operating modes.
    
    A short skill can instead route to details only when an advanced operation needs them:
    
    ```markdown
    ## Documents
    
    Handle ordinary edits directly.
    
    - For tracked changes, read [references/redlining.md](references/redlining.md).
    - For document internals, read [references/ooxml.md](references/ooxml.md).
    ```
    
    These examples illustrate options, not a required structure. Choose the organization that makes the skill easier to use without loading irrelevant material.
    
    ## Create or Update a Skill
    
    Adapt the work to the request. Creating a complex new skill may involve understanding realistic use cases, choosing supporting resources, initializing files, writing instructions, and validating the result. A narrow update to an existing skill may require only a focused edit and validation.
    
    Ask clarifying questions only when the missing information matters and cannot be reasonably inferred. Respect a user-specified location; otherwise create discoverable skills in `$CODEX_HOME/skills`, or `~/.codex/skills` when `CODEX_HOME` is unset.
    
    Keep automatic skill selection enabled unless the user explicitly requests an explicit-only skill. When the intended invocation mode is genuinely unclear and matters to the requested workflow, ask whether the user wants normal automatic discovery or explicit-only invocation; otherwise preserve the default. Do not infer explicit-only invocation from sensitive operations or required approvals: keep the skill discoverable and require authorization immediately before the actual mutation. Preserve an existing skill's invocation policy unless the user asks to change it.
    
    For a new or substantially revised skill, consider the actual requests it should handle and which reusable resources would improve those tasks:
    
    - A repeated PDF transformation may justify a `scripts/rotate_pdf.py` helper.
    - An application-building workflow may benefit from an `assets/frontend-template/` starter.
    - A data-analysis skill may need a `references/schema.md` guide to avoid rediscovering table relationships.
    
    Create those resources only when their concrete benefit justifies them. If the user has already explained the task clearly, proceed without requesting additional examples.
    
    ### Naming
    
    - Use lowercase letters, digits, and hyphens.
    - Keep names under 64 characters and prefer short action-oriented names.
    - Namespace by tool or domain when doing so improves discovery.
    - Name the skill folder after the skill.
    
    ### Initialize a New Skill
    
    For a new skill, use the bundled initializer when it helps create the required files consistently:
    
    ```bash
    scripts/init_skill.py <skill-name> --path <output-directory> [--resources scripts,references,assets] [--examples]
    ```
    
    For example:
    
    ```bash
    scripts/init_skill.py my-skill --path "${CODEX_HOME:-$HOME/.codex}/skills"
    scripts/init_skill.py my-skill --path "${CODEX_HOME:-$HOME/.codex}/skills" --resources references
    ```
    
    Request only the resource directories the skill needs. Use `--examples` only when concrete placeholders would help, and replace or remove them before finishing. Do not initialize an existing skill again.
    
    The initializer creates the skill directory, a concise `SKILL.md` starter, and `agents/openai.yaml`. It creates resource directories and example files only when requested. Pass generated UI values as `--interface key=value` when needed.
    
    ### Write the Instructions
    
    The frontmatter `description` should briefly explain what the skill does and when it applies. Include a meaningful boundary when similar requests should not activate the skill.
    
    For example:
    
    ```yaml
    description: Create or edit Word documents when formatting, tracked changes, or comments require document-specific handling.
    ```
    
    Put detailed workflows, tool choices, examples, and operating modes in the body or relevant references rather than listing them all in the description. Preserve supported optional frontmatter, such as existing `metadata`, when appropriate.
    
    Write only the instructions needed for another Codex instance to perform the task well. State the desired outcome, non-obvious context, real constraints, and relevant references or tools. Preserve the user's explicit choices and existing authorization boundaries. Avoid prescribing a fixed structure, process, or number of steps when the task does not require one.
    
    ### Validate and Iterate
    
    Validate the completed skill with:
    total 28
    drwxr-xr-x  7 dev dev 4096 Dec 26 21:26 .
    drwxr-xr-x  4 dev dev 4096 Dec 25 17:52 ..
    drwxr-xr-x  4 dev dev 4096 Dec 26 21:37 comparisons
    drwxr-xr-x  4 dev dev 4096 Dec 26 21:24 custom
    drwxr-xr-x 11 dev dev 4096 Dec 26 21:27 john-ehlers
    drwxr-xr-x  4 dev dev 4096 Dec 26 19:08 lars-von-thienen
    drwxr-xr-x  5 dev dev 4096 Dec 29 21:23 shared
    notes/indicators/comparisons/heatmap-gradients/assets/s01.json
    notes/indicators/comparisons/heatmap-gradients/assets/s01.html
    notes/indicators/comparisons/heatmap-gradients/assets/run.sh
    notes/indicators/comparisons/all-spectrums/assets/s01.json
    notes/indicators/comparisons/all-spectrums/assets/run.sh
    notes/indicators/comparisons/all-spectrums/assets/s01.html
    notes/indicators/custom/maximum-entropy-spectrum/assets/s01.json
    notes/indicators/custom/maximum-entropy-spectrum/assets/run.sh
    notes/indicators/custom/maximum-entropy-spectrum/assets/s01.html
    notes/indicators/john-ehlers/comb-band-pass-spectrum/assets/s01.json
    notes/indicators/custom/goertzel-spectrum/assets/s01.json
    notes/indicators/custom/goertzel-spectrum/assets/run.sh
    notes/indicators/custom/goertzel-spectrum/assets/s01.html
    notes/indicators/john-ehlers/corona/assets/s01.json
    notes/indicators/john-ehlers/comb-band-pass-spectrum/assets/run.sh
    notes/indicators/john-ehlers/corona/assets/run.sh
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/run.sh
    notes/indicators/john-ehlers/comb-band-pass-spectrum/assets/s01.html
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.json
    notes/indicators/john-ehlers/discrete-fourier-transform-spectrum/assets/s01.json
    notes/indicators/lars-von-thienen/goertzel-cycle-spectrum/assets/s01.json
    notes/indicators/lars-von-thienen/goertzel-cycle-spectrum/assets/run.sh
    notes/indicators/lars-von-thienen/goertzel-cycle-spectrum/assets/s01.html
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html
    notes/indicators/john-ehlers/griffiths-spectrum/assets/run.sh
    notes/indicators/john-ehlers/griffiths-spectrum/assets/s01.json
    notes/indicators/john-ehlers/corona/assets/s01.html
    notes/indicators/lars-von-thienen/complete-cycle-scanner/assets/s01.json
    notes/indicators/lars-von-thienen/complete-cycle-scanner/assets/s01.html
    notes/indicators/lars-von-thienen/complete-cycle-scanner/assets/run.sh
    notes/indicators/john-ehlers/roofed-auto-correlation-heatmap/assets/s01.json
    notes/indicators/john-ehlers/discrete-fourier-transform-spectrum/assets/s01.html
    notes/indicators/john-ehlers/auto-correlation-heatmap/assets/s01.json
    notes/indicators/john-ehlers/auto-correlation-heatmap/assets/s01.html
    notes/indicators/john-ehlers/transformed-discrete-fourier-transform-spectrum/assets/s01.json
    notes/indicators/john-ehlers/filter-bank-spectrum/assets/s01.json
    notes/indicators/john-ehlers/filter-bank-spectrum/assets/run.sh
    notes/indicators/john-ehlers/filter-bank-spectrum/assets/s01.html
    notes/indicators/john-ehlers/roofed-auto-correlation-heatmap/assets/s01.html
    notes/indicators/john-ehlers/roofed-auto-correlation-heatmap/assets/run.sh
    notes/indicators/john-ehlers/transformed-discrete-fourier-transform-spectrum/assets/s01.html
    notes/indicators/john-ehlers/transformed-discrete-fourier-transform-spectrum/assets/run.sh
    notes/indicators/john-ehlers/auto-correlation-heatmap/assets/run.sh
    notes/indicators/john-ehlers/discrete-fourier-transform-spectrum/assets/run.sh
    notes/indicators/john-ehlers/griffiths-spectrum/assets/s01.html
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
    # Frequency response: choose a question before an axis
    
    Use this for a fixed, causal, linear time-invariant scalar filter. A spectrum **of the input** is a different thing from the response **of the instrument**. Do not run a periodogram through `ifres` to explain its heatmap. For a nonlinear, adaptive or bounded transformation use matched sinusoids at several amplitudes, offsets and states in `istudy`. If showing an impulse experiment at all, identify its exact stimulus and initial conditions; do not present it as a general transfer function.
    
    ## Build the figure
    
    Copy [the settings example](../templates/frequency-response.json) to `assets/fr01.json` and adapt the series, labels and limits. `ifres` accepts `{description, signalLength, indicators, layout}` or a legacy array of entries. Each entry has `identifier`, optional `params`, and optional string `key`. Use distinct, descriptive keys for `lines` and `series`. Omitted keys derive from the mnemonic; repeats get `-2`, `-3`, etc. Only use a supported scalar update and scalar first output. The calculation does not read the market CSV or inherit study settings.
    
    ```sh
    shared=notes/indicators/shared
    assets=notes/indicators/common/simple-moving-average/assets
    (cd go && go build ./cmd/ifres)
    "$shared/make-fres.sh" "$assets" fr01
    ```
    
    For inspection, `go/ifres "$assets/fr01.json" "$scratch/check"` with `scratch=$(mktemp -d)` writes `check-data.json` and `check-layout.json`. Without a prefix the pair is `fres-data.json` and `fres-layout.json`; directory and suffix rules match `istudy`. An omitted layout yields `{}`. `go/ifres --summary "$assets/fr01.json"` prints the legacy preview, not JSON. The wrapper bundles the pair through `make-fres.cjs`; use the [same export and review steps](indicator-study.md) as for market charts.
    
    The data contain `frequencies` and ordered `series`. Each series holds `mnemonic`, `warmup` and six components with `data`, `min`, `max`. Gaps are `null`. Min/max are domain hints, sometimes rounded or capped. Inspect **finite samples** over the displayed range, not just the hints. For example:
    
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

    $ ls -la notes/indicators; rg --files notes/indicators | grep -v /shared/ | head -65; cat notes/indicators/shared/skills/indicator-essay/templates/run.sh; cat notes/indicators/shared/skills/indicator-essay/references/frequency-response.md; cat notes/indicators/shared/skills/indicator-essay/references/research.md | head -18; ls -la notes; git status --short
    total 28
    drwxr-xr-x  7 dev dev 4096 Dec 26 21:26 .
    drwxr-xr-x  4 dev dev 4096 Dec 25 17:52 ..
    drwxr-xr-x  4 dev dev 4096 Dec 26 21:37 comparisons
    drwxr-xr-x  4 dev dev 4096 Dec 26 21:24 custom
    drwxr-xr-x 11 dev dev 4096 Dec 26 21:27 john-ehlers
    drwxr-xr-x  4 dev dev 4096 Dec 26 19:08 lars-von-thienen
    drwxr-xr-x  5 dev dev 4096 Dec 29 21:23 shared
    notes/indicators/comparisons/heatmap-gradients/assets/s01.json
    notes/indicators/comparisons/heatmap-gradients/assets/run.sh
    notes/indicators/comparisons/heatmap-gradients/assets/s01.html
    notes/indicators/comparisons/all-spectrums/assets/s01.json
    notes/indicators/custom/maximum-entropy-spectrum/assets/s01.json
    notes/indicators/custom/maximum-entropy-spectrum/assets/run.sh
    notes/indicators/custom/maximum-entropy-spectrum/assets/s01.html
    notes/indicators/comparisons/all-spectrums/assets/s01.html
    notes/indicators/comparisons/all-spectrums/assets/run.sh
    notes/indicators/john-ehlers/comb-band-pass-spectrum/assets/s01.json
    notes/indicators/john-ehlers/comb-band-pass-spectrum/assets/run.sh
    notes/indicators/john-ehlers/comb-band-pass-spectrum/assets/s01.html
    notes/indicators/john-ehlers/roofed-auto-correlation-heatmap/assets/s01.json
    notes/indicators/john-ehlers/roofed-auto-correlation-heatmap/assets/run.sh
    notes/indicators/john-ehlers/roofed-auto-correlation-heatmap/assets/s01.html
    notes/indicators/custom/goertzel-spectrum/assets/s01.json
    notes/indicators/custom/goertzel-spectrum/assets/run.sh
    notes/indicators/custom/goertzel-spectrum/assets/s01.html
    notes/indicators/john-ehlers/transformed-discrete-fourier-transform-spectrum/assets/s01.json
    notes/indicators/john-ehlers/transformed-discrete-fourier-transform-spectrum/assets/run.sh
    notes/indicators/john-ehlers/transformed-discrete-fourier-transform-spectrum/assets/s01.html
    notes/indicators/john-ehlers/discrete-fourier-transform-spectrum/assets/s01.json
    notes/indicators/john-ehlers/discrete-fourier-transform-spectrum/assets/run.sh
    notes/indicators/john-ehlers/discrete-fourier-transform-spectrum/assets/s01.html
    notes/indicators/john-ehlers/corona/assets/s01.json
    notes/indicators/john-ehlers/corona/assets/run.sh
    notes/indicators/john-ehlers/corona/assets/s01.html
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.json
    notes/indicators/john-ehlers/filter-bank-spectrum/assets/s01.json
    notes/indicators/lars-von-thienen/complete-cycle-scanner/assets/s01.json
    notes/indicators/lars-von-thienen/complete-cycle-scanner/assets/run.sh
    notes/indicators/lars-von-thienen/complete-cycle-scanner/assets/s01.html
    notes/indicators/john-ehlers/griffiths-spectrum/assets/run.sh
    notes/indicators/john-ehlers/griffiths-spectrum/assets/s01.html
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.html
    notes/indicators/john-ehlers/griffiths-spectrum/assets/s01.json
    notes/indicators/john-ehlers/auto-correlation-periodogram/assets/run.sh
    notes/indicators/john-ehlers/filter-bank-spectrum/assets/s01.html
    notes/indicators/john-ehlers/filter-bank-spectrum/assets/run.sh
    notes/indicators/lars-von-thienen/goertzel-cycle-spectrum/assets/s01.json
    notes/indicators/lars-von-thienen/goertzel-cycle-spectrum/assets/s01.html
    notes/indicators/john-ehlers/auto-correlation-heatmap/assets/s01.json
    notes/indicators/lars-von-thienen/goertzel-cycle-spectrum/assets/run.sh
    notes/indicators/john-ehlers/auto-correlation-heatmap/assets/s01.html
    notes/indicators/john-ehlers/auto-correlation-heatmap/assets/run.sh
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
    # Frequency response: choose a question before an axis
    
    Use this for a fixed, causal, linear time-invariant scalar filter. A spectrum **of the input** is a different thing from the response **of the instrument**. Do not run a periodogram through `ifres` to explain its heatmap. For a nonlinear, adaptive or bounded transformation use matched sinusoids at several amplitudes, offsets and states in `istudy`. If showing an impulse experiment at all, identify its exact stimulus and initial conditions; do not present it as a general transfer function.
    
    ## Build the figure
    
    Copy [the settings example](../templates/frequency-response.json) to `assets/fr01.json` and adapt the series, labels and limits. `ifres` accepts `{description, signalLength, indicators, layout}` or a legacy array of entries. Each entry has `identifier`, optional `params`, and optional string `key`. Use distinct, descriptive keys for `lines` and `series`. Omitted keys derive from the mnemonic; repeats get `-2`, `-3`, etc. Only use a supported scalar update and scalar first output. The calculation does not read the market CSV or inherit study settings.
    
    ```sh
    shared=notes/indicators/shared
    assets=notes/indicators/common/simple-moving-average/assets
    (cd go && go build ./cmd/ifres)
    "$shared/make-fres.sh" "$assets" fr01
    ```
    
    For inspection, `go/ifres "$assets/fr01.json" "$scratch/check"` with `scratch=$(mktemp -d)` writes `check-data.json` and `check-layout.json`. Without a prefix the pair is `fres-data.json` and `fres-layout.json`; directory and suffix rules match `istudy`. An omitted layout yields `{}`. `go/ifres --summary "$assets/fr01.json"` prints the legacy preview, not JSON. The wrapper bundles the pair through `make-fres.cjs`; use the [same export and review steps](indicator-study.md) as for market charts.
    
    The data contain `frequencies` and ordered `series`. Each series holds `mnemonic`, `warmup` and six components with `data`, `min`, `max`. Gaps are `null`. Min/max are domain hints, sometimes rounded or capped. Inspect **finite samples** over the displayed range, not just the hints. For example:
    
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
    total 16
    drwxr-xr-x  4 dev dev 4096 Dec 25 17:52 .
    drwxr-xr-x 19 dev dev 4096 Dec 29 23:07 ..
    drwxr-xr-x  7 dev dev 4096 Dec 26 21:26 indicators
    drwxr-xr-x  3 dev dev 4096 Oct  9 16:42 performance
    ✓ • 0ms

## Assistant

I found the bibliography under `to-convert`. I’ll check how the chart tools handle output paths and existing assets.

## Activity

    $ rg --files | rg '/(description|investigation|validation)\.md$' | head -38; cat notes/indicators/shared/skills/indicator-essay/scripts/{generate-synthetic,export-svg}.cjs | head -165; cat notes/indicators/shared/{make-study,make-fres}.sh; cat notes/indicators/shared/skills/indicator-essay/references/bibliography.md | tail -24; ls notes/indicators/shared/data | head -30; rg -n '^#' to-convert/skills/bibliography/formatting/{apa7-style,bibtex-rules}.md | head -38; sed -n '186,233p' /home/dev/.codex/skills/.system/skill-creator/SKILL.md
    readme/indicators/john-ehlers/laguerre-filter/description.md
    readme/indicators/john-ehlers/griffiths-dominant-cycle/description.md
    zig/src/indicators/lars_von_thienen/cycle_strength/description.md
    zig/src/indicators/lars_von_thienen/zero_lag_exponential_moving_average/description.md
    zig/src/indicators/lars_von_thienen/annual_cycle_pattern_decoder/description.md
    zig/src/indicators/lars_von_thienen/cycle_polarity/description.md
    readme/indicators/john-ehlers/reflex/description.md
    readme/indicators/john-ehlers/trendflex/description.md
    zig/src/indicators/lars_von_thienen/cycle_phase_score/description.md
    readme/indicators/john-ehlers/reversion-index/description.md
    zig/src/indicators/lars_von_thienen/dynamic_cycle_explorer/description.md
    zig/src/indicators/lars_von_thienen/harmonic_energy_superposition_wave/description.md
    zig/src/indicators/lars_von_thienen/composite_cycle/description.md
    zig/src/indicators/lars_von_thienen/dominant_market_vibration/description.md
    zig/src/indicators/lars_von_thienen/complete_cycle_scanner/description.md
    zig/src/indicators/lars_von_thienen/metonic_williams_percent_r/description.md
    zig/src/indicators/lars_von_thienen/cyclic_smoothed_relative_strength_index/description.md
    zig/src/indicators/lars_von_thienen/cycle_swing_momentum/description.md
    readme/indicators/john-ehlers/deviation-scaled-moving-average/description.md
    zig/src/indicators/lars_von_thienen/bartels_periodicity_score/description.md
    zig/src/indicators/lars_von_thienen/detrended_rhythm_oscillators/description.md
    readme/indicators/john-ehlers/corona-swing-position/description.md
    rs/src/indicators/lars_von_thienen/cycle_strength/description.md
    rs/src/indicators/lars_von_thienen/zero_lag_exponential_moving_average/description.md
    rs/src/indicators/lars_von_thienen/annual_cycle_pattern_decoder/description.md
    zig/src/indicators/lars_von_thienen/phasing_oscillator/description.md
    rs/src/indicators/lars_von_thienen/cycle_polarity/description.md
    rs/src/indicators/lars_von_thienen/cycle_phase_score/description.md
    readme/indicators/john-ehlers/adaptive-super-smoother/description.md
    readme/indicators/john-ehlers/synthetic-oscillator/description.md
    readme/indicators/john-ehlers/recursive-median-filter/description.md
    zig/src/indicators/lars_von_thienen/hodrick_prescott_smoothing_and_detrending/description.md
    readme/indicators/john-ehlers/voss-predictive-filter/description.md
    readme/indicators/john-ehlers/ultimate-oscillator/description.md
    readme/indicators/john-ehlers/decycler-oscillator/description.md
    readme/indicators/john-ehlers/inverse-fisher-cyber-cycle/description.md
    readme/indicators/john-ehlers/corona-trend-vigor/description.md
    readme/indicators/john-ehlers/ultimate-bands/description.md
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
    ant-settings.json
    ant.csv
    to-convert/skills/bibliography/formatting/bibtex-rules.md:1:# BibTeX Rules
    to-convert/skills/bibliography/formatting/bibtex-rules.md:5:## Entry Types
    to-convert/skills/bibliography/formatting/bibtex-rules.md:7:### @article — Journal Articles
    to-convert/skills/bibliography/formatting/bibtex-rules.md:25:### @book — Books
    to-convert/skills/bibliography/formatting/bibtex-rules.md:41:### @inproceedings — Conference Papers
    to-convert/skills/bibliography/formatting/bibtex-rules.md:56:### @incollection — Book Chapters
    to-convert/skills/bibliography/formatting/bibtex-rules.md:61:### @phdthesis / @mastersthesis — Theses
    to-convert/skills/bibliography/formatting/bibtex-rules.md:65:### @misc — Everything Else
    to-convert/skills/bibliography/formatting/bibtex-rules.md:83:### @online — Web Resources (biblatex only)
    to-convert/skills/bibliography/formatting/bibtex-rules.md:99:## Formatting Conventions
    to-convert/skills/bibliography/formatting/bibtex-rules.md:101:### Author Names
    to-convert/skills/bibliography/formatting/bibtex-rules.md:107:### Titles
    to-convert/skills/bibliography/formatting/bibtex-rules.md:111:### Pages
    to-convert/skills/bibliography/formatting/bibtex-rules.md:115:### DOIs
    to-convert/skills/bibliography/formatting/bibtex-rules.md:119:### Citation Keys
    to-convert/skills/bibliography/formatting/bibtex-rules.md:125:### Months
    to-convert/skills/bibliography/formatting/bibtex-rules.md:130:## Common Mistakes
    to-convert/skills/bibliography/formatting/bibtex-rules.md:143:## Validation Checklist
    to-convert/skills/bibliography/formatting/apa7-style.md:1:# APA 7th Edition Style
    to-convert/skills/bibliography/formatting/apa7-style.md:5:## In-Text Citations
    to-convert/skills/bibliography/formatting/apa7-style.md:7:### Basic Forms
    to-convert/skills/bibliography/formatting/apa7-style.md:15:### Page Numbers
    to-convert/skills/bibliography/formatting/apa7-style.md:21:### Same Author, Same Year
    to-convert/skills/bibliography/formatting/apa7-style.md:27:## Reference List Entries
    to-convert/skills/bibliography/formatting/apa7-style.md:29:### Journal Articles
    to-convert/skills/bibliography/formatting/apa7-style.md:45:### Books
    to-convert/skills/bibliography/formatting/apa7-style.md:61:### Edited Book Chapters
    to-convert/skills/bibliography/formatting/apa7-style.md:68:### Conference Papers
    to-convert/skills/bibliography/formatting/apa7-style.md:80:### Preprints
    to-convert/skills/bibliography/formatting/apa7-style.md:92:### Websites and Online Sources
    to-convert/skills/bibliography/formatting/apa7-style.md:110:### Software and Code
    to-convert/skills/bibliography/formatting/apa7-style.md:117:### Forum Posts
    to-convert/skills/bibliography/formatting/apa7-style.md:126:## Formatting Rules
    to-convert/skills/bibliography/formatting/apa7-style.md:128:### Author Names
    to-convert/skills/bibliography/formatting/apa7-style.md:134:### Titles
    to-convert/skills/bibliography/formatting/apa7-style.md:139:### DOIs and URLs
    to-convert/skills/bibliography/formatting/apa7-style.md:144:### Numbers
    to-convert/skills/bibliography/formatting/apa7-style.md:148:### Ordering
    
    The initializer creates the skill directory, a concise `SKILL.md` starter, and `agents/openai.yaml`. It creates resource directories and example files only when requested. Pass generated UI values as `--interface key=value` when needed.
    
    ### Write the Instructions
    
    The frontmatter `description` should briefly explain what the skill does and when it applies. Include a meaningful boundary when similar requests should not activate the skill.
    
    For example:
    
    ```yaml
    description: Create or edit Word documents when formatting, tracked changes, or comments require document-specific handling.
    ```
    
    Put detailed workflows, tool choices, examples, and operating modes in the body or relevant references rather than listing them all in the description. Preserve supported optional frontmatter, such as existing `metadata`, when appropriate.
    
    Write only the instructions needed for another Codex instance to perform the task well. State the desired outcome, non-obvious context, real constraints, and relevant references or tools. Preserve the user's explicit choices and existing authorization boundaries. Avoid prescribing a fixed structure, process, or number of steps when the task does not require one.
    
    ### Validate and Iterate
    
    Validate the completed skill with:
    
    ```bash
    scripts/quick_validate.py <path/to/skill-folder>
    ```
    
    The validator checks frontmatter, naming, and unfinished scaffold placeholders; it does not prove that the skill makes good decisions. Also check that descriptions remain discriminating, instructions preserve user intent, references are discoverable, and any added scripts actually work.
    
    When testing is warranted, verify observable behavior or meaningful invariants. Avoid tests that merely match generated wording, headings, or regex patterns.
    
    Improve the skill based on real usage or demonstrated failures. Prefer a narrow correction to accumulating universal rules for every observed example.
    
    ## Independent Forward-Testing
    
    Use an independent subagent pass when a skill is sufficiently complex or risky that realistic behavioral validation would add meaningful confidence, and when delegation is available and authorized. Ordinary creation or small edits do not automatically require subagents.
    
    Give the evaluating agent a realistic user request, the skill, and the minimum raw artifacts needed to perform the task. Do not provide the intended answer, suspected bug, proposed fix, or prior conclusions unless the evaluation genuinely requires them.
    
    For example:
    
    ```text
    Use $skill-name at /path/to/skill-name to complete this realistic request.
    ```
    
    Keep the evaluation scoped to permitted resources and side effects. Use an isolated temporary workspace for generated artifacts so they do not enter the working tree or contaminate later evaluations. Ask for approval when the proposed evaluation would require additional authorization, affect a live production system, or impose substantial time or cost. Review the actual outcome and artifacts, then make only changes supported by the observed behavior.
    ✓ • 0ms

## Activity

    $ cat notes/indicators/shared/{make-study,make-fres}.sh; cat notes/indicators/shared/skills/indicator-essay/references/bibliography.md | tail -21; cat notes/indicators/shared/skills/indicator-essay/templates/study.json; ls notes/indicators/shared/data | head -25; rg -n '^#' readme/indicators/john-ehlers/laguerre-filter/description.md | head -38; cat notes/indicators/shared/skills/indicator-essay/references/indicator-study.md | head -38; ls -l /home/dev/.codex/skills/.system/skill-creator/scripts/; ls -l notes/indicators/shared/skills/indicator-essay/{scripts,templates}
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
    ant-settings.json
    ant.csv
    1:# Laguerre Filter — research prototype master reference
    17:## Laguerre polynomials and the intended discrete structure
    61:## UltimateSmoother: complete source equations
    110:## Filter: literal article/TradeStation calculation
    155:### Mesa and other Filter variants
    173:## Oscillator: TradeStation/Mesa allpass and article alternative
    228:### Complete fixed RMS and normalized result
    254:## Parameters, initialization and precision contract
    273:## Differences among supplied implementations
    289:## Streaming calculation flow and state
    312:## Confirmed cases and five-language reference files
    380:## Verification
    397:## References and BibTeX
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
    total 28
    -rw-r--r-- 1 dev dev  6669 Dec  2 12:43 generate_openai_yaml.py
    -rw-r--r-- 1 dev dev 10314 Dec  2 12:43 init_skill.py
    -rw-r--r-- 1 dev dev  4249 Dec  2 12:43 quick_validate.py
    notes/indicators/shared/skills/indicator-essay/scripts:
    total 8
    -rw-r--r-- 1 dev dev 3071 Dec 29 21:23 export-svg.cjs
    -rw-r--r-- 1 dev dev 1324 Dec 29 21:23 generate-synthetic.cjs
    
    notes/indicators/shared/skills/indicator-essay/templates:
    total 20
    -rw-r--r-- 1 dev dev 1686 Dec 29 21:53 essay-plan.md
    -rw-r--r-- 1 dev dev 1018 Dec 29 21:23 frequency-response.json
    -rw-r--r-- 1 dev dev  746 Dec 29 21:53 references.bib
    -rwxr-xr-x 1 dev dev  716 Dec 29 21:23 run.sh
    -rw-r--r-- 1 dev dev  612 Dec 29 21:44 study.json
    ✓ • 0ms

## Reasoning

I'm reflecting on whether I should ask more questions. I think it's crucial to distinguish between the voice and scope, considering the depth needed and the audience to manage expectations.

## Activity

    $ rg -n '^#' readme/indicators/john-ehlers/laguerre-filter/description.md | head -40; cat notes/indicators/shared/skills/indicator-essay/references/writing-style.md | head -30; cat notes/indicators/shared/skills/indicator-essay/templates/essay-plan.md; ls -la notes/indicators/shared/data | head; ls go/{istudy,ifres}; node -p "try { require.resolve('playwright') } catch { 'no local playwright' }"; rg --files --hidden -g 'AGENTS.md' notes to-convert; git status --short
    1:# Laguerre Filter — research prototype master reference
    17:## Laguerre polynomials and the intended discrete structure
    61:## UltimateSmoother: complete source equations
    110:## Filter: literal article/TradeStation calculation
    155:### Mesa and other Filter variants
    173:## Oscillator: TradeStation/Mesa allpass and article alternative
    228:### Complete fixed RMS and normalized result
    254:## Parameters, initialization and precision contract
    273:## Differences among supplied implementations
    289:## Streaming calculation flow and state
    312:## Confirmed cases and five-language reference files
    380:## Verification
    397:## References and BibTeX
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
    total 544
    drwxr-xr-x 2 dev dev   4096 Dec 26 21:01 .
    drwxr-xr-x 5 dev dev   4096 Dec 29 21:23 ..
    -rw-r--r-- 1 dev dev   1541 Dec 25 21:14 ant-settings.json
    -rw-r--r-- 1 dev dev 544238 Dec 12 13:29 ant.csv
    go/ifres
    go/istudy
    no local playwright
    ✓ • 6ms

## Plan

# Create the `indicator-description` skill

## Summary

Create a comprehensive, manually loaded, model-independent skill in `notes/indicators/shared/skills/indicator-description/` for writing technical indicator articles intended to form a coherent encyclopedia.

Adapt the existing `indicator-essay` skill's research, mathematics, chart generation and verification infrastructure, but replace its editorial philosophy, writing style, document structure, planning templates and examples.

The essential distinction is that **an essay develops an argument; an encyclopedia entry develops an understanding of its subject.**

The existing essay skill remains unchanged.

## 1. Skill architecture

Organize the new skill as a self-contained collection of instructions, supporting references, examples, reusable templates and executable helpers.

```text
indicator-description/
├── SKILL.md
├── references/
│   ├── description-structure.md
│   ├── writing-style.md
│   ├── research.md
│   ├── mathematics.md
│   ├── illustration-planning.md
│   ├── indicator-study.md
│   ├── synthetic-data.md
│   ├── step-response.md
│   ├── frequency-response.md
│   ├── bibliography.md
│   └── quality-review.md
├── templates/
│   ├── description-plan.md
│   ├── description.md
│   ├── study.json
│   ├── step-response.json
│   ├── frequency-response.json
│   ├── references.bib
│   └── run.sh
├── examples/
│   ├── moving-average-plan.md
│   ├── oscillator-plan.md
│   ├── periodogram-plan.md
│   └── writing-examples.md
├── recipes/
│   ├── step-up.json
│   ├── linear-period-sweep.json
│   └── three-sinusoids.json
└── scripts/
    ├── generate-synthetic.cjs
    └── export-svg.cjs
```

- Keep `SKILL.md` concise, with relative links to detailed supporting material.
- Copy and adapt the necessary helpers and recipes rather than referencing another skill.
- Adapt the bibliography material from the repository's actual `to-convert/skills/bibliography/` directory.
- Retain dependencies on the repository's shared chart infrastructure, not on other skills.
- Use ordinary Markdown, YAML frontmatter, shell commands and portable instructions. No model-specific APIs, agent orchestration, automatic registration or installation.

## 2. Invocation and workflow

The skill accepts an indicator name or identifier, an optional source Markdown document, an optional destination folder and optional editorial instructions.

### Stage 1 — Research

- Resolve the exact indicator, author, identifier and implementation variant.
- Read the supplied Markdown as research material, not as unquestionable authority or text to paraphrase mechanically.
- Discover relevant existing descriptions, investigations, validation documents, implementations and tests.
- Use Go and TypeScript as implementation references, checking relevant behavior against Python, Rust and Zig.
- Research original publications, historical development, alternative implementations, subsequent modifications and contemporary usage.
- Distinguish published facts, mathematical deductions, observed experimental results and interpretations.

### Stage 2 — Propose and approve

Present an outline in the conversation containing:

- Proposed article structure and coverage.
- Historical findings and sources requiring verification.
- Mathematical treatment and proposed appendices.
- Parameter comparisons.
- Market, step-response and frequency-response experiments, including concrete settings.
- Additional conceptual illustrations and available publication covers.
- Uncertainties, implementation discrepancies and consequential omissions.

**Pause for approval by default**, as in the essay skill. An explicitly authorized end-to-end request or an already approved plan bypasses this pause.

### Stage 3 — Generate evidence

Run the approved experiments, create illustrations, verify numerical results and revise any expectations contradicted by the evidence.

### Stage 4 — Write and review

Write the article, prepare its bibliography, perform technical and editorial checks, and report completed work and outstanding limitations.

Support planning, full authoring, revision, illustration-only work and review-only requests.

## 3. Encyclopedia article structure

Use consistent core headings and ordering across the corpus, allowing indicator-specific subsections and optional appendices.

| Section | Required content |
|---|---|
| **Title and definition** | Full name, abbreviation, classification, measured quantity, inputs, outputs and principal purpose. |
| **History and development** | Origins, inventor, motivation, publication chronology, predecessors, variants and subsequent developments. |
| **Purpose and trading applications** | Questions answered, interpretation, practical uses, market examples and circumstances under which interpretation fails. |
| **Intuition** | Conceptual explanation, physical and philosophical analogies, their mathematical correspondence and their limitations. |
| **Parameters** | Names, notation, units, defaults, admissible values, interactions and illustrated effects of changing them. |
| **Mathematical formulation** | Definitions, derivation, equations, initialization, recurrence, normalization and boundary conditions. |
| **Step response** | Controlled step-up experiment, parameter sensitivity, transient and steady-state behavior, overshoot and undershoot. |
| **Frequency response** | Frequency selectivity, amplitude, attenuation, phase, delay and parameter sensitivity, or appropriate empirical alternatives. |
| **Interpretation and limitations** | Trade-offs, misleading signals, degeneracies, assumptions, causality and relationships to other indicators. |
| **References** | Alphabetized APA 7 references, link to BibTeX and relevant publication covers. |
| **Appendices** | Optional lengthy derivations, proofs, supplementary experiments and substantial variant comparisons. |

The template will describe what each section must accomplish, rather than prescribe reusable boilerplate.

A section that is mathematically inapplicable must explain why and provide the appropriate alternative analysis instead of inventing a result.

## 4. Language and editorial style

Create a dedicated writing-style reference and worked examples demonstrating the difference between an essay and an encyclopedia entry.

| Indicator essay | Indicator description |
|---|---|
| Personal laboratory notebook | Technical encyclopedia |
| Investigative narrative | Systematic exposition |
| Opening puzzle | Precise opening definition |
| Personal observations | Reproducible observations |
| Humor and original motto | Restrained, neutral language |
| Progressive discovery | Consistent, navigable structure |
| An argument leading to a conclusion | A complete account of the subject |
| Selective mathematical detail | Sufficient mathematics to understand and reproduce the indicator |

The intended reader is a **technically literate trader** familiar with algebra and trading concepts, but not necessarily fluent in signal processing.

The style guide will require:

- Clear, precise, natural academic English without unnecessary formality.
- Predominantly impersonal prose, favoring active constructions with the mathematical or financial subject as the grammatical subject.
- Definitions before specialized terminology and consistent notation throughout.
- Explicit distinctions between an indicator's intended purpose and what its calculation actually establishes.
- Physical and philosophical analogies that illuminate a mechanism, including an explanation of where each analogy breaks down.
- Quantitative descriptions instead of unsupported adjectives such as *powerful*, *robust*, *accurate* or *responsive*.
- No invented anecdotes, rhetorical hooks, jokes, promotional claims, decorative quotations or artificial narrative suspense.

Include contrasting examples of weak prose, essay-style prose and appropriate encyclopedia prose for definitions, historical accounts, mathematical explanations, chart interpretation and limitations.

## 5. Mathematics and experimental analysis

### Mathematical formulation

- Use `$...$` for inline mathematics and `$$...$$` for display mathematics.
- Define variables, units, indexing conventions, initial conditions and the domain of every material parameter.
- Derive the calculation from its underlying idea rather than merely transcribing implementation code.
- Explain intermediate results in ordinary language.
- Cover warmup, missing values, flat inputs, zero denominators, numerical stability and causality where relevant.
- Move lengthy proofs and derivations into explicitly linked appendices.
- Present the indicator independently of programming languages while identifying consequential implementation differences.

### Parameter studies

Use tables for indicators with several parameters. Distinguish published recommendations, repository defaults and experimental choices.

Compare representative parameter values on identical inputs, changing one variable at a time before studying interactions. Explain both the observable effect and its mathematical cause.

### Step response

Create a dedicated reference covering:

- The standard controlled input of 128 samples at 100 followed by 256 samples at 110, extended when necessary.
- Warmup, transition indexing, appropriate input entities and sufficient settling time.
- Initial response, rise time, delay, settling time, steady-state error, overshoot, undershoot and ringing where meaningful.
- Analytical predictions compared with measured results.
- Explanations involving weighting, memory, damping, feedback and other relevant mechanisms.
- Appropriate interpretations for oscillators, differentiators, normalized quantities and spectrum estimators, which need not converge to the new price level.

Require a chart comparing parameter settings and an explanation of why the observed behavior occurs.

### Frequency response

Preserve the existing skill's detailed knowledge of the repository's `ifres` conventions and numerical limitations.

- For linear time-invariant filters, cover transfer functions, amplitude, power, phase, delay, characteristic frequencies, passbands and rejection bands where applicable.
- Compare representative parameter values and connect frequency-domain observations to step response and trading behavior.
- Distinguish mathematical frequency-response definitions from tool-specific normalization, clipping, frequency grids and phase conventions.
- For nonlinear, adaptive and spectrum indicators, require controlled sinusoidal, sweep, multitone or amplitude-dependent experiments instead of presenting an invalid universal transfer function.
- Clearly label empirical results and explain their dependence on input amplitude, baseline, history and state.

## 6. Illustrations and reproducibility

Reuse the established `istudy`, `ifres`, synthetic-data and SVG export workflows, including the repository's dark-theme viewers.

The default article output is:

```text
notes/indicators/<author>/<indicator>/
├── readme.md
├── references.bib
└── assets/
    ├── run.sh
    ├── s01.json
    ├── s01.html
    ├── s01.svg
    ├── s02.json
    ├── s02.html
    ├── s02.svg
    ├── fr01.json
    ├── fr01.html
    ├── fr01.svg
    ├── ...
    ├── conceptual-diagram.svg
    └── cover-<key>.<ext>
```

- Respect an explicitly supplied destination, adapting relative paths and runner configuration accordingly.
- Preserve existing charts and hand-tuned layouts where suitable. Ask before replacing an existing essay or unrelated `readme.md`.
- Include market examples, parameter comparisons, step-response charts and frequency-behavior charts. A single figure may satisfy multiple requirements when it remains legible.
- Generate additional conceptual illustrations directly as standalone SVG files, including signal-flow diagrams, geometric constructions, weighting diagrams and physical analogies.
- Use numbered figures, meaningful alternative text, descriptive captions, visible units, consistent colors and links to interactive HTML charts where available.
- Retain reproducible settings, recipes and required datasets alongside the results. Avoid committing temporary data, binaries or dependencies.
- Provide manual export instructions when automated browser export is unavailable.

## 7. Bibliography and publication history

Adapt the existing bibliography resources into a self-contained, indicator-specific reference.

Maintain two synchronized representations:

- `references.bib` — structured, reusable BibTeX metadata.
- **References** in `readme.md` — readable APA 7 references with author–date citations in the article.

Cover books, chapters, academic journals, trading magazines, conference papers, websites, forum discussions, MQL5 articles and code, TradingView Pine Script publications, Git repositories and versioned software.

Include guidance for:

- Searching original terminology and tracing publication priority.
- Verifying authors, editions, publication dates, issue numbers, pages, DOI, ISBN and permanent URLs.
- Distinguishing original publications from reprints, adaptations, translations and independent implementations.
- Handling usernames, corporate authors, undated material, same-year suffixes and versioned source code.
- Deduplicating records, preserving stable citation keys, validating BibTeX syntax and checking citations in both directions.
- Recording actual access dates without inventing verification.
- Finding matching book and journal covers, preserving their native image format and aspect ratio, and documenting attribution and permitted reuse.

Include permitted covers when available. Otherwise provide verified publication links rather than fabricated artwork or unverified reproductions.

## 8. Validation and acceptance

Validate the skill itself before considering it complete:

- Run the skill frontmatter validator and check every internal Markdown link.
- Verify that no operational dependencies or paths point to the essay or bibliography skills.
- Check shell syntax, Node.js helpers, JSON templates and synthetic recipes.
- Exercise the chart-generation workflow in an isolated temporary destination, including the step-up dataset and frequency-response settings.
- Verify SVG export where browser tooling is available and document the fallback otherwise.
- Review three worked plans covering a simple moving average, a nonlinear oscillator and a periodogram to establish that the instructions generalize across indicator families.
- Check that the writing examples demonstrate a genuinely distinct editorial voice.
- Confirm that only the new skill directory is added to the repository and that existing skills, indicators and articles remain unchanged.

**Scope:** This session creates and validates the reusable skill, not a production encyclopedia entry. The worked examples will demonstrate how to use the skill without generating a full article or modifying existing indicator folders.

## User

Implement the plan.

## Assistant

I’ll adapt the chart tools first, then write and validate the encyclopedia workflow.

## Activity

    $ git status --short; command -v apply_patch; base=notes/indicators/shared/skills/indicator-essay; cat $base/references/{indicator-study,mathematics}.md; cat $base/templates/{study.json,frequency-response.json,references.bib}; cat $base/scripts/export-svg.cjs; cat $base/recipes/step-up.json; rg -n -i 'essay|skill|\.\./' $base/references/{frequency-response,synthetic-data,research}.md; which chromium chromium-browser; npm root -g; ls -la ~/.cache/ms-playwright; ls /tmp | rg -i 'playwright|browser|chromium'; ls -lh go/istudy go/ifres; cat /home/dev/.codex/skills/.system/skill-creator/scripts/quick_validate.py | head -90
    /home/dev/.codex/tmp/arg0-linux/codex-arg0KtgsAo/apply_patch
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
    % Field patterns only. Replace with verified records; omit unused fields and comments.
    % @book{SurnameYearShortTitle,
    %   author = {Family, Given}, title = {Book title}, year = {YYYY},
    %   edition = {2}, publisher = {Publisher}, isbn = {ISBN}, doi = {DOI}
    % }
    % @article{SurnameYearShortTitle,
    %   author = {Family, Given and Family, Given}, title = {Article about {RSI}},
    %   journal = {Journal Title}, year = {YYYY}, month = sep,
    %   volume = {Volume}, number = {Issue}, pages = {First--Last}, doi = {DOI}
    % }
    % @misc{CreatorYearShortTitle,
    %   author = {{Creator or handle}}, title = {Script title}, year = {YYYY},
    %   howpublished = {Platform}, note = {Source code, version or revision},
    %   url = {Permanent URL}, urldate = {YYYY-MM-DD}
    % }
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
        "entityKind": "scalar",
        "generatorKind": "step",
        "sampleCount": 384,
        "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        "step": { "value1": 100, "length1": 128, "value2": 110, "length2": 256 }
    }
    notes/indicators/shared/skills/indicator-essay/references/research.md:14:| `../znote/inputs/<author>/prepared-for-conversion/<indicator>/` | Optional read-only research implementations, source comparisons and tests. Older notes may spell this sibling `znotes`. Resolve actual paths; don't assume old relative links still work. |
    notes/indicators/shared/skills/indicator-essay/references/synthetic-data.md:7:The [Node helper](../scripts/generate-synthetic.cjs) calls the same `generateDataset` and `formatCsv` functions as `notes/indicators/shared/synthetic-data.html`, via `shared/generators.js`. No npm dependencies. Use an existing identical dataset if available. Put reusable inputs under `shared/data/` only when first needed, with `NAME-settings.json` beside `NAME.csv`. Put a one-off recipe and CSV in the indicator's `assets/`; keep the exact recipe or its relative path and generation command. Don't overwrite a shared fixture to suit one figure.
    notes/indicators/shared/skills/indicator-essay/references/synthetic-data.md:11:skill=$shared/skills/indicator-essay
    notes/indicators/shared/skills/indicator-essay/references/synthetic-data.md:12:node "$skill/scripts/generate-synthetic.cjs" "$skill/recipes/step-up.json" "$shared/data/step-up.csv"
    notes/indicators/shared/skills/indicator-essay/references/synthetic-data.md:24:In `s02.json` replace the market include with `../../../shared/data/step-up-settings.json`. Remove market-only overrides (including intraday ticks). For local data supply `data` directly with `file: "./NAME.csv"`. Use the [study workflow](indicator-study.md) for the rest. Check first and last rows, count, transition index and extrema. Set `data.type` to the actual entity and match CSV options. A synthetic bar's extra fields are generated, not independent evidence.
    notes/indicators/shared/skills/indicator-essay/references/synthetic-data.md:30:| [Step up](../recipes/step-up.json) | 128 samples at 100, then 256 at 110. Index 128 is the first change, not the last old sample. Extend both plateaus for slow filters. Reverse levels for a downward test. Zoom around the transition without discarding warmup. |
    notes/indicators/shared/skills/indicator-essay/references/synthetic-data.md:31:| [Linear period sweep](../recipes/linear-period-sweep.json) | 96 warmup samples (12 periods of 8), then 1024 sweep samples from period 8 toward 40, one way. Check the generator's phase convention before reporting pointwise errors. Test inside the estimator's search band first, then deliberately near a boundary. |
    notes/indicators/shared/skills/indicator-essay/references/synthetic-data.md:32:| [Three sinusoids](../recipes/three-sinusoids.json) | 768 samples, equal amplitudes 2, periods 8, 16 and 32, zero starting phases. Constant offset plus cosines; mean 100 over whole cycles. The waveform repeats every 32 samples. These are harmonically related; use a second, non-harmonic set to distinguish fundamental detection from spectral resolution. |
    notes/indicators/shared/skills/indicator-essay/references/frequency-response.md:7:Copy [the settings example](../templates/frequency-response.json) to `assets/fr01.json` and adapt the series, labels and limits. `ifres` accepts `{description, signalLength, indicators, layout}` or a legacy array of entries. Each entry has `identifier`, optional `params`, and optional string `key`. Use distinct, descriptive keys for `lines` and `series`. Omitted keys derive from the mnemonic; repeats get `-2`, `-3`, etc. Only use a supported scalar update and scalar first output. The calculation does not read the market CSV or inherit study settings.
    /home/dev/.nvm/versions/node/v26.13.0/lib/node_modules
    total 24
    drwxr-xr-x  6 dev dev 4096 Jul 15 18:01 .
    drwxr-xr-x 24 dev dev 4096 Dec 14 13:59 ..
    drwxr-xr-x  2 dev dev 4096 Jul 15 18:00 .links
    drwxr-xr-x  3 dev dev 4096 Jul 15 18:01 chromium-1228
    drwxr-xr-x  3 dev dev 4096 Jul 15 18:01 chromium_headless_shell-1228
    drwxr-xr-x  2 dev dev 4096 Jul 15 18:01 ffmpeg-1011
    -rwxr-xr-x 1 dev dev 8.2M Dec 29 21:48 go/ifres
    -rwxr-xr-x 1 dev dev 9.2M Dec 29 21:11 go/istudy
    #!/usr/bin/env python3
    """
    Quick validation script for skills - minimal version
    """
    
    import re
    import sys
    from pathlib import Path
    
    import yaml
    
    MAX_SKILL_NAME_LENGTH = 64
    
    
    def validate_skill(skill_path):
        """Basic validation of a skill"""
        skill_path = Path(skill_path)
    
        skill_md = skill_path / "SKILL.md"
        if not skill_md.exists():
            return False, "SKILL.md not found"
    
        content = skill_md.read_text()
        if not content.startswith("---"):
            return False, "No YAML frontmatter found"
    
        match = re.match(r"^---\n(.*?)\n---", content, re.DOTALL)
        if not match:
            return False, "Invalid frontmatter format"
    
        frontmatter_text = match.group(1)
    
        try:
            frontmatter = yaml.safe_load(frontmatter_text)
            if not isinstance(frontmatter, dict):
                return False, "Frontmatter must be a YAML dictionary"
        except yaml.YAMLError as e:
            return False, f"Invalid YAML in frontmatter: {e}"
    
        allowed_properties = {"name", "description", "license", "allowed-tools", "metadata"}
    
        unexpected_keys = set(frontmatter.keys()) - allowed_properties
        if unexpected_keys:
            allowed = ", ".join(sorted(allowed_properties))
            unexpected = ", ".join(sorted(unexpected_keys))
            return (
                False,
                f"Unexpected key(s) in SKILL.md frontmatter: {unexpected}. Allowed properties are: {allowed}",
            )
    
        if "name" not in frontmatter:
            return False, "Missing 'name' in frontmatter"
        if "description" not in frontmatter:
            return False, "Missing 'description' in frontmatter"
    
        name = frontmatter.get("name", "")
        if not isinstance(name, str):
            return False, f"Name must be a string, got {type(name).__name__}"
        name = name.strip()
        if name:
            if not re.match(r"^[a-z0-9-]+$", name):
                return (
                    False,
                    f"Name '{name}' should be hyphen-case (lowercase letters, digits, and hyphens only)",
                )
            if name.startswith("-") or name.endswith("-") or "--" in name:
                return (
                    False,
                    f"Name '{name}' cannot start/end with hyphen or contain consecutive hyphens",
                )
            if len(name) > MAX_SKILL_NAME_LENGTH:
                return (
                    False,
                    f"Name is too long ({len(name)} characters). "
                    f"Maximum is {MAX_SKILL_NAME_LENGTH} characters.",
                )
    
        description = frontmatter.get("description", "")
        if not isinstance(description, str):
            return False, f"Description must be a string, got {type(description).__name__}"
        description = description.strip()
        if description.startswith("[TODO:"):
            return False, "Description contains an unfinished TODO placeholder"
        if description:
            if "<" in description or ">" in description:
                return False, "Description cannot contain angle brackets (< or >)"
            if len(description) > 1024:
                return (
                    False,
                    f"Description is too long ({len(description)} characters). Maximum is 1024 characters.",
    ✓ • 172ms

## Activity

    $ base=notes/indicators/shared/skills/indicator-essay; cat $base/references/mathematics.md; tail -30 $base/references/indicator-study.md; cat $base/templates/{study.json,frequency-response.json,references.bib}; cat $base/scripts/export-svg.cjs; cat $base/recipes/*.json; rg -n -i 'essay|skill|\.\./' $base/references/{research,mathematics,bibliography}.md; rg --files --no-ignore --hidden /home/dev/.nvm /home/dev/.npm /opt /home/dev/repos/chi/zpano -g '*/**/playwright/package.json' 2>/dev/null | head -20; cat to-convert/skills/bibliography/workflow/bibtex-processing.md | head -65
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
    % Field patterns only. Replace with verified records; omit unused fields and comments.
    % @book{SurnameYearShortTitle,
    %   author = {Family, Given}, title = {Book title}, year = {YYYY},
    %   edition = {2}, publisher = {Publisher}, isbn = {ISBN}, doi = {DOI}
    % }
    % @article{SurnameYearShortTitle,
    %   author = {Family, Given and Family, Given}, title = {Article about {RSI}},
    %   journal = {Journal Title}, year = {YYYY}, month = sep,
    %   volume = {Volume}, number = {Issue}, pages = {First--Last}, doi = {DOI}
    % }
    % @misc{CreatorYearShortTitle,
    %   author = {{Creator or handle}}, title = {Script title}, year = {YYYY},
    %   howpublished = {Platform}, note = {Source code, version or revision},
    %   url = {Permanent URL}, urldate = {YYYY-MM-DD}
    % }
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
    notes/indicators/shared/skills/indicator-essay/references/bibliography.md:3:Keep `references.bib` beside `readme.md`. The `.bib` file is the machine-readable record. The essay uses **APA 7 author–date citations** and ends with a readable, alphabetized **References** list plus `[BibTeX](references.bib)`. BibTeX is a data format, not a citation style. No renderer, plugin or live citation service should be needed to read the essay.
    notes/indicators/shared/skills/indicator-essay/references/bibliography.md:16:Use [the commented field patterns](../templates/references.bib) as guidance. Replace all instructional text and omit unknown optional fields. Prefer broadly compatible `@book`, `@article`, `@incollection`, `@inproceedings`, `@techreport` and `@misc` entries. Use `@misc` with `howpublished`, `note` and `url` for posts, software or scripts when classic BibTeX compatibility matters.
    notes/indicators/shared/skills/indicator-essay/references/bibliography.md:18:- Stable keys such as `SurnameYearShortTitle`; add a meaningful suffix for editions or same-year works. Keys are unique inside the essay. Use `Family, Given and Family, Given`; protect a corporate author or handle with another brace pair. Preserve spelling and diacritics.
    notes/indicators/shared/skills/indicator-essay/references/research.md:14:| `../znote/inputs/<author>/prepared-for-conversion/<indicator>/` | Optional read-only research implementations, source comparisons and tests. Older notes may spell this sibling `znotes`. Resolve actual paths; don't assume old relative links still work. |
    /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright/package.json
    # BibTeX Processing Workflow
    
    How to parse, validate, and format a .bib file into styled reference output.
    
    ## Step 1: Parse the File
    
    Read the .bib file and extract all entries. For each entry, capture:
    - Entry type (@article, @book, @misc, etc.)
    - Citation key
    - All fields and their values
    
    Handle common syntax issues gracefully:
    - Unbalanced braces → flag as error
    - Missing commas → infer from context
    - Non-standard entry types (@Misc vs @misc) → normalize to lowercase
    
    ## Step 2: Validate Entries
    
    For each entry, check against the rules in `../formatting/bibtex-rules.md`:
    
    1. **Required fields present?** Flag missing required fields per entry type.
    2. **Author format correct?** Verify `and` separators, `Last, First` format.
    3. **Pages use double hyphen?** `123--145` not `123-145`.
    4. **DOI format clean?** No URL prefix, no `doi:` prefix.
    5. **Citation keys unique?** Flag duplicates.
    6. **Capitalization protected?** Check for obvious proper nouns in titles without braces.
    
    Output a validation report:
    ```
    Validation Report:
      Total entries: 42
      Valid: 38
      Warnings: 3 (missing optional fields)
      Errors: 1 (missing required field: journal in Smith2023)
    ```
    
    ## Step 3: Detect Duplicates
    
    Check for duplicates by:
    1. Same DOI (strongest signal)
    2. Same title (case-insensitive, normalized whitespace)
    3. Same author + year + first significant title word
    
    Flag but don't auto-remove — let user decide.
    
    ## Step 4: Enrich (Optional)
    
    If user requests enrichment:
    - **URL verification**: Check all URLs are live (see `url-verification.md`)
    - **Google Books**: For @book entries, look up Google Books URL
    - **Access dates**: Stamp "Accessed: YYYY-MM-DD" on web sources
    
    ## Step 5: Format Output
    
    Convert each entry into the requested citation style (APA 7 by default).
    
    ### Mapping BibTeX fields → APA 7
    
    | BibTeX field | APA 7 position |
    |---|---|
    | author | First element: Last, F. M., & Last, F. M. |
    | year | In parentheses after authors |
    | title | Sentence case, not italicized (articles) or italicized (books) |
    | journal | Italicized, Title Case |
    | volume | Italicized |
    ✓ • 662ms

## Activity

    $ base=notes/indicators/shared/skills/indicator-essay; cat $base/templates/{study.json,frequency-response.json,references.bib}; cat $base/scripts/export-svg.cjs; cat $base/references/research.md; head -16 $base/references/frequency-response.md; tail -12 $base/references/indicator-study.md; cat $base/references/bibliography.md | sed -n '14,25p'; ls ts/indicators/{common/simple-moving-average,welles-wilder/relative-strength-index,john-ehlers/auto-correlation-periodogram}; ls -la /tmp/*playwright* 2>/dev/null; command -v python3; python3 -c 'import yaml'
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
    % Field patterns only. Replace with verified records; omit unused fields and comments.
    % @book{SurnameYearShortTitle,
    %   author = {Family, Given}, title = {Book title}, year = {YYYY},
    %   edition = {2}, publisher = {Publisher}, isbn = {ISBN}, doi = {DOI}
    % }
    % @article{SurnameYearShortTitle,
    %   author = {Family, Given and Family, Given}, title = {Article about {RSI}},
    %   journal = {Journal Title}, year = {YYYY}, month = sep,
    %   volume = {Volume}, number = {Issue}, pages = {First--Last}, doi = {DOI}
    % }
    % @misc{CreatorYearShortTitle,
    %   author = {{Creator or handle}}, title = {Script title}, year = {YYYY},
    %   howpublished = {Platform}, note = {Source code, version or revision},
    %   url = {Permanent URL}, urldate = {YYYY-MM-DD}
    % }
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
    # Frequency response: choose a question before an axis
    
    Use this for a fixed, causal, linear time-invariant scalar filter. A spectrum **of the input** is a different thing from the response **of the instrument**. Do not run a periodogram through `ifres` to explain its heatmap. For a nonlinear, adaptive or bounded transformation use matched sinusoids at several amplitudes, offsets and states in `istudy`. If showing an impulse experiment at all, identify its exact stimulus and initial conditions; do not present it as a general transfer function.
    
    ## Build the figure
    
    Copy [the settings example](../templates/frequency-response.json) to `assets/fr01.json` and adapt the series, labels and limits. `ifres` accepts `{description, signalLength, indicators, layout}` or a legacy array of entries. Each entry has `identifier`, optional `params`, and optional string `key`. Use distinct, descriptive keys for `lines` and `series`. Omitted keys derive from the mnemonic; repeats get `-2`, `-3`, etc. Only use a supported scalar update and scalar first output. The calculation does not read the market CSV or inherit study settings.
    
    ```sh
    shared=notes/indicators/shared
    assets=notes/indicators/common/simple-moving-average/assets
    (cd go && go build ./cmd/ifres)
    "$shared/make-fres.sh" "$assets" fr01
    ```
    
    For inspection, `go/ifres "$assets/fr01.json" "$scratch/check"` with `scratch=$(mktemp -d)` writes `check-data.json` and `check-layout.json`. Without a prefix the pair is `fres-data.json` and `fres-layout.json`; directory and suffix rules match `istudy`. An omitted layout yields `{}`. `go/ifres --summary "$assets/fr01.json"` prints the legacy preview, not JSON. The wrapper bundles the pair through `make-fres.cjs`; use the [same export and review steps](indicator-study.md) as for market charts.
    
    ```sh
    tools=$(mktemp -d)
    npm install --prefix "$tools" playwright
    "$tools/node_modules/.bin/playwright" install chromium
    export NODE_PATH="$tools/node_modules${NODE_PATH:+:$NODE_PATH}"
    node "$skill/scripts/export-svg.cjs" "$assets/s01.html" "$assets/fr01.html"
    ```
    
    Pass only existing files. Alternatively `bash "$assets/run.sh" --svg` on the new runner builds and exports all charts. The helper opens trusted local files at 1440 × 1100, device scale 1, UTC browser, en-US, dark theme, and uses **Save SVG**. It does not turn the chart into a screenshot. It replaces the same-stem SVG after basic validation. Local clock-time data still use their given labels. Verify time-zone-sensitive charts explicitly.
    
    Manual fallback: open the generated HTML, choose **Dark**, restore the intended selection and layout, wait for rendering, click **Save SVG**, and rename the timestamped download to the exact HTML stem in `assets/`. Reproduce any manual zoom or layout edits in settings and re-export. Open the SVG separately on a light page too. Check missing layers, labels, color contrast, seams, repeated dates, hidden clipping and any interactive guides accidentally left behind. Automation is not a visual review.
    ## BibTeX conventions
    
    Use [the commented field patterns](../templates/references.bib) as guidance. Replace all instructional text and omit unknown optional fields. Prefer broadly compatible `@book`, `@article`, `@incollection`, `@inproceedings`, `@techreport` and `@misc` entries. Use `@misc` with `howpublished`, `note` and `url` for posts, software or scripts when classic BibTeX compatibility matters.
    
    - Stable keys such as `SurnameYearShortTitle`; add a meaningful suffix for editions or same-year works. Keys are unique inside the essay. Use `Family, Given and Family, Given`; protect a corporate author or handle with another brace pair. Preserve spelling and diacritics.
    - Keep titles in their original language and protect case-sensitive tokens (`{RSI}`, `{MQL5}`, `{FFT}`) with braces. Use `pages = {23--29}`, a numeric `year`, `month = sep` when known, and a bare DOI in `doi`. Store full permanent URLs in `url`. Put access dates in ISO `YYYY-MM-DD`. Never use an access year as the publication year.
    - Escape TeX special characters in text fields (`\&`, `\%`, `\_`); don't corrupt URL or DOI strings. Use balanced braces, commas between fields and no duplicate fields. Validate with an available BibTeX parser or check the structure explicitly. Preserve unknown dates as unknown rather than inserting dummy years.
    
    ## Render APA 7 in Markdown
    
    Use `Author (year)` or `(Author, year)`, both surnames for two authors (`and` in prose, `&` in parentheses), first surname plus `et al.` for three or more unless ambiguous. Use `n.d.` for undated works. Order combined parenthetical citations alphabetically, separated by semicolons. For the same authors and year, order by title and use `a`, `b`, etc. consistently. List surnames and initials for up to 20 authors; for 21 or more show the first 19, an ellipsis, then the last. Alphabetize by author, then chronology for identical authors.
    
    ts/indicators/common/simple-moving-average:
    output.ts
    params.ts
    simple-moving-average.spec.ts
    simple-moving-average.ts
    testdata.ts
    
    ts/indicators/john-ehlers/auto-correlation-periodogram:
    auto-correlation-periodogram.spec.ts
    auto-correlation-periodogram.ts
    output.ts
    params.ts
    testdata.ts
    
    ts/indicators/welles-wilder/relative-strength-index:
    output.ts
    params.ts
    relative-strength-index.spec.ts
    relative-strength-index.ts
    testdata.ts
    /home/dev/.pyenv/shims/python3
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
        import yaml
    ModuleNotFoundError: No module named 'yaml'
    ✗ (1) • 48ms

## Activity

    $ cat notes/indicators/shared/skills/indicator-essay/references/research.md; cat ts/indicators/{common/simple-moving-average,welles-wilder/relative-strength-index,john-ehlers/auto-correlation-periodogram}/params.ts; rg -n 'length|gain|loss|100|50|return ' ts/indicators/welles-wilder/relative-strength-index/relative-strength-index.ts | tail -55; /usr/bin/python3 -c 'import yaml'; cat notes/indicators/shared/skills/indicator-essay/references/frequency-response.md | sed -n '17,23p'; ls -la notes/indicators/shared/skills; git ls-files notes/indicators/shared/skills/indicator-essay | wc -l; head -45 to-convert/skills/bibliography/workflow/url-verification.md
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
    import { BarComponent } from '../../../entities/bar-component';
    import { QuoteComponent } from '../../../entities/quote-component';
    import { TradeComponent } from '../../../entities/trade-component';
    
    /** Describes parameters to create an instance of the indicator. */
    export interface SimpleMovingAverageParams {
        /**
         * Length is the length (the number of time periods, ℓ) of the moving window to calculate the average.
         *
         * The value should be greater than 1.
         */
        length: number;
    
        /**
         * A component of a bar to use when updating the indicator with a bar sample.
         *
         * If _undefined_, the bar component will have a default value and will not be shown in the indicator mnemonic.
         */
        barComponent?: BarComponent;
    
        /**
         * A component of a quote to use when updating the indicator with a quote sample.
         *
         * If _undefined_, the quote component will have a default value and will not be shown in the indicator mnemonic.
         */
        quoteComponent?: QuoteComponent;
    
        /**
         * A component of a trade to use when updating the indicator with a trade sample.
         *
         * If _undefined_, the trade component will have a default value and will not be shown in the indicator mnemonic.
         */
        tradeComponent?: TradeComponent;
    }
    
    export function defaultParams(): SimpleMovingAverageParams {
        return {
            length: 20,
        };
    }
    import { BarComponent } from '../../../entities/bar-component';
    import { QuoteComponent } from '../../../entities/quote-component';
    import { TradeComponent } from '../../../entities/trade-component';
    
    /** Describes parameters to create an instance of the Relative Strength Index indicator. */
    export interface RelativeStrengthIndexParams {
        /**
         * The number of periods for the RSI calculation.
         *
         * The value should be greater than 1. The default value is 14.
         */
        length: number;
    
        /**
         * A component of a bar to use when updating the indicator with a bar sample.
         *
         * If _undefined_, the bar component will have a default value (ClosePrice)
         * and will not be shown in the indicator mnemonic.
         */
        barComponent?: BarComponent;
    
        /**
         * A component of a quote to use when updating the indicator with a quote sample.
         *
         * If _undefined_, the quote component will have a default value and will not be shown in the indicator mnemonic.
         */
        quoteComponent?: QuoteComponent;
    
        /**
         * A component of a trade to use when updating the indicator with a trade sample.
         *
         * If _undefined_, the trade component will have a default value and will not be shown in the indicator mnemonic.
         */
        tradeComponent?: TradeComponent;
    }
    
    export function defaultParams(): RelativeStrengthIndexParams {
        return {
            length: 14,
        };
    }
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
    16:  return `rsi(${params.length}${cm})`;
    23: * or oversold conditions. It oscillates between 0 and 100.
    30:  private length: number;
    43:    const length = Math.floor(params.length);
    44:    if (length < 2) {
    45:      throw new Error('length should be greater than 1');
    48:    this.length = length;
    65:    return buildMetadata(
    80:      return sample;
    87:      return this.value;
    94:      // Accumulation phase: count 1..length-1.
    101:      if (this.count < this.length) {
    102:        return this.value;
    105:      // Priming: count === length.
    106:      this.previousGain /= this.length;
    107:      this.previousLoss /= this.length;
    111:      this.previousGain *= (this.length - 1);
    112:      this.previousLoss *= (this.length - 1);
    120:      this.previousGain /= this.length;
    121:      this.previousLoss /= this.length;
    126:      this.value = 100 * this.previousGain / sum;
    131:    return this.value;
    
    The data contain `frequencies` and ordered `series`. Each series holds `mnemonic`, `warmup` and six components with `data`, `min`, `max`. Gaps are `null`. Min/max are domain hints, sometimes rounded or capped. Inspect **finite samples** over the displayed range, not just the hints. For example:
    
    ```sh
    node -e 'const data=require(process.argv[1]); for (const [key,series] of Object.entries(data.series)) for (const [name,part] of Object.entries(series)) if (part.data) { const values=part.data.filter(Number.isFinite); console.log(key,name,values.length,values.reduce((low,value)=>Math.min(low,value),Infinity),values.reduce((high,value)=>Math.max(high,value),-Infinity)); }' "$scratch/check-data.json"
    ```
    
    total 12
    drwxr-xr-x 3 dev dev 4096 Dec 29 21:23 .
    drwxr-xr-x 5 dev dev 4096 Dec 29 21:23 ..
    drwxr-xr-x 7 dev dev 4096 Dec 29 21:53 indicator-essay
    25
    # URL Verification and Access-Date Stamping
    
    Verify that URLs in references are accessible, and stamp the access date.
    
    ## When to Verify
    
    - Processing a .bib file with `url` fields
    - Formatting a reference list that includes web sources
    - User explicitly asks to check URL liveness
    - Before publishing: run verification on all non-DOI URLs
    
    ## Process
    
    ### 1. Extract URLs
    
    From a .bib file, extract:
    - `url` fields
    - `howpublished` fields containing URLs
    - DOI-derived URLs (`https://doi.org/` + doi field)
    
    From a reference list (plain text/markdown):
    - Any `http://` or `https://` URL
    - DOI links
    
    ### 2. Check Liveness
    
    For each URL:
    1. Send HTTP HEAD request (faster than GET)
    2. If HEAD fails, try GET
    3. Record response:
       - **200–299**: URL is live
       - **301/302**: Follow redirect, record final URL
       - **403**: May be live but access-restricted (note as "restricted")
       - **404/410**: Dead link — flag as error
       - **Timeout**: Flag as "unreachable"
    
    ### 3. Stamp Access Date
    
    For live URLs:
    - Add `note = {Accessed: YYYY-MM-DD}` to the .bib entry (if processing .bib)
    - Add "Last accessed: YYYY-MM-DD" to the formatted reference (if producing output)
    - Use today's date as the access date
    
    ### 4. Handle DOIs Separately
    
    ✓ • 0ms

## Activity

    $ set -euo pipefail
        base=notes/indicators/shared/skills/indicator-essay
        dest=notes/indicators/shared/skills/indicator-description
        {
          printf '%s\n' '*** Begin Patch'
          for source in "$base"/scripts/*.cjs "$base"/recipes/*.json "$base"/templates/{study.json,frequency-response.json,run.sh,references.bib} "$base"/references/{research,mathematics,indicator-study,synthetic-data,frequency-response,bibliography}.md; do
            printf '*** Add File: %s/%s\n' "$dest" "${source#"$base"/}"
            sed -e 's/indicator-essay/indicator-description/g' -e 's/an essay/an entry/g' -e 's/The essay/The article/g' -e 's/the essay/the article/g' -e 's/^/+/' "$source"
          done
          printf '%s\n' '*** End Patch'
        } | apply_patch
        chmod +x "$dest/templates/run.sh"
        sed -n '78,133p' ts/indicators/welles-wilder/relative-strength-index/relative-strength-index.ts; rg -n 'essay|narrative|\.md\)|\.sh\)' "$base"/references/{indicator-study,synthetic-data,frequency-response}.md; ls -l /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright/package.json; git status --short
    Success. Updated the following files:
    A notes/indicators/shared/skills/indicator-description/scripts/export-svg.cjs
    A notes/indicators/shared/skills/indicator-description/scripts/generate-synthetic.cjs
    A notes/indicators/shared/skills/indicator-description/recipes/linear-period-sweep.json
    A notes/indicators/shared/skills/indicator-description/recipes/step-up.json
    A notes/indicators/shared/skills/indicator-description/recipes/three-sinusoids.json
    A notes/indicators/shared/skills/indicator-description/templates/study.json
    A notes/indicators/shared/skills/indicator-description/templates/frequency-response.json
    A notes/indicators/shared/skills/indicator-description/templates/run.sh
    A notes/indicators/shared/skills/indicator-description/templates/references.bib
    A notes/indicators/shared/skills/indicator-description/references/research.md
    A notes/indicators/shared/skills/indicator-description/references/mathematics.md
    A notes/indicators/shared/skills/indicator-description/references/indicator-study.md
    A notes/indicators/shared/skills/indicator-description/references/synthetic-data.md
    A notes/indicators/shared/skills/indicator-description/references/frequency-response.md
    A notes/indicators/shared/skills/indicator-description/references/bibliography.md
    
        if (Number.isNaN(sample)) {
          return sample;
        }
    
        this.count++;
    
        if (this.count === 0) {
          this.previousSample = sample;
          return this.value;
        }
    
        const temp = sample - this.previousSample;
        this.previousSample = sample;
    
        if (!this.primed) {
          // Accumulation phase: count 1..length-1.
          if (temp < 0) {
            this.previousLoss -= temp;
          } else {
            this.previousGain += temp;
          }
    
          if (this.count < this.length) {
            return this.value;
          }
    
          // Priming: count === length.
          this.previousGain /= this.length;
          this.previousLoss /= this.length;
          this.primed = true;
        } else {
          // Wilder's smoothing.
          this.previousGain *= (this.length - 1);
          this.previousLoss *= (this.length - 1);
    
          if (temp < 0) {
            this.previousLoss -= temp;
          } else {
            this.previousGain += temp;
          }
    
          this.previousGain /= this.length;
          this.previousLoss /= this.length;
        }
    
        const sum = this.previousGain + this.previousLoss;
        if (sum > epsilon) {
          this.value = 100 * this.previousGain / sum;
        } else {
          this.value = 0;
        }
    
        return this.value;
      }
    }
    notes/indicators/shared/skills/indicator-essay/references/frequency-response.md:16:For inspection, `go/ifres "$assets/fr01.json" "$scratch/check"` with `scratch=$(mktemp -d)` writes `check-data.json` and `check-layout.json`. Without a prefix the pair is `fres-data.json` and `fres-layout.json`; directory and suffix rules match `istudy`. An omitted layout yields `{}`. `go/ifres --summary "$assets/fr01.json"` prints the legacy preview, not JSON. The wrapper bundles the pair through `make-fres.cjs`; use the [same export and review steps](indicator-study.md) as for market charts.
    notes/indicators/shared/skills/indicator-essay/references/indicator-study.md:9:skill=$shared/skills/indicator-essay
    notes/indicators/shared/skills/indicator-essay/references/indicator-study.md:29:- Default include: `../../../shared/data/ant-settings.json` from an essay's `assets/`. This fixture describes ANT one-minute closing prices and volumes as `trade` records, including global and US sessions. The shared settings emit the last 2048 records with prior warmup, select 09:15–16:15 on 2026-12-11 in local clock time and mark session boundaries. Distinguish the visible selection from the full data window. Don't assume uninterrupted minutes or quote provenance beyond the fixture. Use `%H:%M` ticks for one day, a date plus time across days.
    notes/indicators/shared/skills/indicator-essay/references/indicator-study.md:55:The first command builds all numbered settings in the new template, the second only one. Older runners may require `(cd "$assets" && bash run.sh)` and may list each chart explicitly. Extend them without losing existing figures. The wrapper runs `istudy <settings.json> [output-prefix-or-dir]` then `node make-study.cjs data.json layout.json output.html`, cleaning only its temporary pair. For measurement or debugging keep the pair outside the checkout:
    notes/indicators/shared/skills/indicator-essay/references/synthetic-data.md:11:skill=$shared/skills/indicator-essay
    notes/indicators/shared/skills/indicator-essay/references/synthetic-data.md:24:In `s02.json` replace the market include with `../../../shared/data/step-up-settings.json`. Remove market-only overrides (including intraday ticks). For local data supply `data` directly with `file: "./NAME.csv"`. Use the [study workflow](indicator-study.md) for the rest. Check first and last rows, count, transition index and extrema. Set `data.type` to the actual entity and match CSV options. A synthetic bar's extra fields are generated, not independent evidence.
    -rw-r--r-- 1 dev dev 1559 Jul 15 17:59 /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright/package.json
    ?? notes/indicators/shared/skills/indicator-description/
    ✓ • 0ms

## Reasoning

I'm thinking about how to create a concrete workflow for the runner. I need to ensure it can support shared overrides and local CSVs while avoiding manual overwrites.

## Assistant

The chart helpers are in place. I’ll add the approval workflow, article template, and style guide.

## Activity

    file changes: Completed · 4 changes
    Add: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/SKILL.md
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
    
    Keep settings, reproducible inputs, `assets/run.sh`, standalone HTML and matching SVG charts. Create original explanatory diagrams as local SVGs. Include verified, permitted publication covers in their native image format. Never alter library behavior to fit a chart.
    
    ## 4. Write and verify
    
    Use the [entry template](templates/description.md) and [worked prose examples](examples/writing-examples.md). Write in English unless requested otherwise. Cite evidence where used, reconcile the APA 7 list with `references.bib`, and run [quality review](references/quality-review.md). Report files, reproduction commands, checks actually performed and unresolved evidence or rendering gaps. Do not publish, commit or change sibling repositories.
    
    ## Example requests
    
    - “Read `notes/indicators/shared/skills/indicator-description/SKILL.md` and plan an entry on Ehlers' Laguerre Filter using `readme/indicators/john-ehlers/laguerre-filter/description.md`.”
    - “Write the approved description, including the comparison figures and bibliography.”
    - “Use this skill end to end without pausing for the simple moving average. Write to `notes/indicators/common/simple-moving-average/`.”
    - “Review the step response and frequency analysis in this entry. Report issues only.”
    Add: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/references/description-structure.md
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
    Add: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/templates/description-plan.md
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
    Add: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/templates/description.md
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

## Activity

    $ sed -n '120,132p' ts/indicators/welles-wilder/relative-strength-index/relative-strength-index.ts; rg -n '(previousGain|previousLoss|value = |sum :=)' go/indicators/welleswilder/relativestrengthindex/relativestrengthindex.go; cat notes/indicators/shared/skills/indicator-essay/references/illustration-planning.md; cat notes/indicators/shared/skills/indicator-essay/references/frequency-response.md | sed -n '24,30p'; ls /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright-core; rg -n -i '(minPeriod|averagingLength|warmup|enhanceResolution|dominantCycle|output)' ts/indicators/john-ehlers/auto-correlation-periodogram/auto-correlation-periodogram.ts | head -36; git status --short
          this.previousGain /= this.length;
          this.previousLoss /= this.length;
        }
    
        const sum = this.previousGain + this.previousLoss;
        if (sum > epsilon) {
          this.value = 100 * this.previousGain / sum;
        } else {
          this.value = 0;
        }
    
        return this.value;
      }
    26:    previousGain   float64
    27:    previousLoss   float64
    139:            s.previousLoss -= temp
    141:            s.previousGain += temp
    149:        s.previousGain /= float64(s.length)
    150:        s.previousLoss /= float64(s.length)
    154:        s.previousGain *= float64(s.length - 1)
    155:        s.previousLoss *= float64(s.length - 1)
    158:            s.previousLoss -= temp
    160:            s.previousGain += temp
    163:        s.previousGain /= float64(s.length)
    164:        s.previousLoss /= float64(s.length)
    167:    sum := s.previousGain + s.previousLoss
    169:        s.value = 100 * s.previousGain / sum
    171:        s.value = 0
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
    ## What the program actually computes
    
    - A probe counts zero updates until primed (limit 10,000). A fresh filter gets that many zeros, then an impulse of 1000 followed by zeros. Default length $N=1024$; choose a power of two at least 4. For long filter tails double $N$ and compare. The computed transform is finite, not an analytic proof of stability.
    - The viewer receives $M=N/2-1$ samples indexed $k=1,\ldots,M$, labeled $f_k=k/M$. By **display convention**, 1 is Nyquist and $P=2/f$ samples; period runs in the opposite direction to frequency. DC is absent. The actual FFT bins are $k/N$ cycles/sample, so the exact bin period is $N/k$. The plotted endpoint is not an independently measured Nyquist bin. Use actual bins for quantitative checks; explain the small grid difference when it matters.
    - For $H(e^{i\omega})=\sum_k h_k e^{-i\omega k}$, amplitude is $|H|$ and power is $|H|^2$. The tool references each to its **first bin**, falling back to the maximum for a zero reference. Percent is 100 times the ratio, capped at 200. The dB code applies $20\log_{10}$ to **both** ratios, clipping to $[-100,10]$ dB. Thus `powerDb` doubles the conventional $10\log_{10}$ power ratio before clipping. Prefer `amplitudeDb` for standard dB comparisons and `powerPct` for relative power. A first-bin reference can obscure a high-pass or band-pass peak. If clipped data hide the answer, don't fix it by widening the axis; use a controlled sinusoid test or a separately derived, clearly labeled plot.
    - `phaseDeg` wraps at ±180°. The implementation's `phaseDegUnwrapped` uses a 179° jump threshold and an accumulated jump correction. Inspect it against wrapped phase and known delay; don't assume a textbook unwrap. Ignore phase near zeros and numerical noise. At nonzero angular frequency phase delay is $-\phi/\omega$ and group delay is $-d\phi/d\omega$ with phase in radians, continuous on the band of interest. Neither equals “bars late everywhere” by default.
    
    LICENSE
    NOTICE
    README.md
    ThirdPartyNotices.txt
    bin
    browsers.json
    cli.js
    index.d.ts
    index.js
    index.mjs
    lib
    package.json
    types
    27:import { IndicatorOutput } from '../../core/indicator-output';
    28:import { Heatmap } from '../../core/outputs/heatmap';
    32:    autoCorrelationPeriodogramDominantCycleMnemonic,
    35:    resolveMinPeriod,
    41:    autoCorrelationPeriodogramDominantCycleMnemonic,
    58:    'minPeriod',
    60:    'averagingLength',
    61:    'enhanceResolution',
    67:export interface PeriodogramOutput {
    69:    readonly dominantCycle: number;
    78:    readonly internalDominantCycle: number;
    83:    readonly minPeriod: number;
    85:    readonly averagingLength: number;
    86:    readonly enhanceResolution: boolean;
    155:    private lastOutput!: PeriodogramOutput;
    185:        if (params?.minPeriod !== undefined) {
    186:            validateInteger(params.minPeriod, 'minPeriod');
    188:        const minPeriod = validateInteger(
    189:            resolveMinPeriod(source, params?.minPeriod),
    190:            'minPeriod',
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
    244:        const decay = Math.exp((-SQRT_TWO * Math.PI) / minPeriod);
    245:        const ss2 = 2.0 * decay * Math.cos((SQRT_TWO * Math.PI) / minPeriod);
    268:            minPeriod,
    270:            averagingLength,
    ?? notes/indicators/shared/skills/indicator-description/
    ✓ • 0ms

## Activity

    file changes: Completed · 6 changes
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/references/frequency-response.md
    @@ -4,3 +4,18 @@
     
    -## Build the figure
    +## Decide which response can be defined
    +
    +Always include a chart comparing parameter settings, or stimuli for a parameter-free method. For a fixed LTI channel derive the transfer function from its difference equation with zero initial state, identify the relevant passband, zeros and delay, and compare the predicted features with the computed bins. If only a substage is linear, label it separately; its gain does not describe the whole indicator. For a linear multi-input system specify which channel is driven and which are held fixed. Use matched periodic studies when the tool cannot isolate that channel.
    +
    +Explain at least one feature in terms of the operation. In a trailing mean, equally spaced phases spanning a full cycle sum to zero. Two samples half a cycle apart cancel by opposition; the more general explanation is closure of the vector polygon. A zero in the filter response does not imply that the input lacks that cycle. Connect the same window's slower step response to the longer averaging interval.
    +
    +## Empirical alternative for nonlinear or time-varying methods
    +
    +Use [synthetic data](synthetic-data.md) and `sNN` studies, not `frNN`. Label the result **response to specified periodic inputs**, not an invariant gain or phase curve.
    +
    +1. Drive the same input component with $x_t=b+A\cos(2\pi t/P+\phi)$, declaring baseline, amplitude, phase and period in samples. Start with periods inside and near the meaningful range. Use identical prehistory across settings, discard documented transients and measure complete cycles. Repeat at another amplitude, offset or prior state to test dependence on the operating point. Hold other inputs fixed or specify their path.
    +2. For a scalar output compare range, mean, saturation time, or the fundamental component over $L$ samples spanning whole cycles. For example $C_y=(2/L)\sum_t (y_t-\bar y)e^{-2\pi i t/P}$ for $P>2$. Use the same indices for $C_x$. If meaningful, report $|C_y/C_x|$ with units and $\arg(C_y/C_x)$ as **fundamental** response for that trial only. Check harmonics and drift; omit phase near a vanishing component. Do not fill gaps with zeros or confuse peak-to-peak excursion with fundamental amplitude.
    +3. For period or spectrum outputs, compare a known tone with the estimated period or ridge, then use a controlled sweep or simultaneous tones. Report bias, tracking delay, dropout, resolution or range clipping rather than a price gain. Match normalization and color scales. A lagging ridge in a sweep can reflect the finite trailing window, not an error at a stationary frequency.
    +4. State what changed with the parameter, what the transformation explains, and which properties the experiment cannot establish. If a step produces saturation while a tone reveals sensitivity, explain the role of sign reversals or state reset.
    +
    +## Build the LTI figure
     
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/references/indicator-study.md
    @@ -14,3 +14,3 @@
     
    -Replace the example destination first. Copy only missing files, never overwrite tuned settings or runners. For a new directory:
    +Replace the example destination first. For a different folder depth, adjust the runner's `../../../shared` relative to `assets/` and the market settings' `include` relative to the JSON file. Alternatively export `INDICATOR_SHARED` pointing to the absolute shared directory for the runner; this does **not** change JSON path resolution. Do not store machine-specific paths. For a new directory use the following, omitting `fr01` for methods requiring empirical frequency studies. Copy only missing files and preserve tuned settings or runners:
     
    @@ -19,2 +19,5 @@
     cp -n "$skill/templates/study.json" "$assets/s01.json"
    +cp -n "$skill/templates/step-response.json" "$assets/s02.json"
    +cp -n "$skill/recipes/step-up.json" "$assets/step-up.json"
    +node "$skill/scripts/generate-synthetic.cjs" "$assets/step-up.json" "$assets/step-up.csv"
     cp -n "$skill/templates/frequency-response.json" "$assets/fr01.json"
    @@ -22,3 +25,3 @@
     
    -Skip `fr01` unless justified. Edit the copies. The study template's include is relative to its **destination**, not its location inside this skill. For all three compiled binaries run `bash "$shared/build-istudy.sh"` and, if needed, `bash "$shared/build-ifres.sh"`. They require Go, Rust/Cargo and Zig. The wrappers default to Go. Set `ISTUDY` or `IFRES` to an absolute executable path to select another build such as `rs/target/release/istudy` or `zig/zig-out/bin/ifres`. Node is needed to bundle the HTML.
    +These templates illustrate a simple moving average, not universal defaults. Edit the copies to match the approved study. If the step recipe changes, regenerate the CSV, update the labels and check the transition. For other inputs follow [synthetic data](synthetic-data.md). The runner rebuilds charts from the saved CSVs, not the recipes. For all three compiled binaries run `bash "$shared/build-istudy.sh"` and, if needed, `bash "$shared/build-ifres.sh"`. They require Go, Rust/Cargo and Zig. The wrappers default to Go. Set `ISTUDY` or `IFRES` to an absolute executable path to select another build such as `rs/target/release/istudy` or `zig/zig-out/bin/ifres`. Node is needed to bundle the HTML.
     
    Add: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/references/step-response.md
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
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/references/synthetic-data.md
    @@ -6,3 +6,3 @@
     
    -The [Node helper](../scripts/generate-synthetic.cjs) calls the same `generateDataset` and `formatCsv` functions as `notes/indicators/shared/synthetic-data.html`, via `shared/generators.js`. No npm dependencies. Use an existing identical dataset if available. Put reusable inputs under `shared/data/` only when first needed, with `NAME-settings.json` beside `NAME.csv`. Put a one-off recipe and CSV in the indicator's `assets/`; keep the exact recipe or its relative path and generation command. Don't overwrite a shared fixture to suit one figure.
    +The [Node helper](../scripts/generate-synthetic.cjs) calls the same `generateDataset` and `formatCsv` functions as `notes/indicators/shared/synthetic-data.html`, via `shared/generators.js`. No npm dependencies. Reuse an identical dataset if available. Otherwise keep each recipe and CSV in the article's `assets/`, with the generation command in the reproduction notes. Do not overwrite a shared fixture. With `assets` set as in [study setup](indicator-study.md), for a new input:
     
    @@ -11,6 +11,7 @@
     skill=$shared/skills/indicator-description
    -node "$skill/scripts/generate-synthetic.cjs" "$skill/recipes/step-up.json" "$shared/data/step-up.csv"
    +cp -n "$skill/recipes/step-up.json" "$assets/step-up.json"
    +node "$skill/scripts/generate-synthetic.cjs" "$assets/step-up.json" "$assets/step-up.csv"
     ```
     
    -Example `step-up-settings.json` alongside that CSV:
    +Example settings fragment for `s02.json` alongside that CSV:
     
    @@ -23,3 +24,3 @@
     
    -In `s02.json` replace the market include with `../../../shared/data/step-up-settings.json`. Remove market-only overrides (including intraday ticks). For local data supply `data` directly with `file: "./NAME.csv"`. Use the [study workflow](indicator-study.md) for the rest. Check first and last rows, count, transition index and extrema. Set `data.type` to the actual entity and match CSV options. A synthetic bar's extra fields are generated, not independent evidence.
    +Use the [complete step template](../templates/step-response.json) or replace the whole market `include` and market-only layout (including intraday ticks) with the fragment. Keep the `indicators` array. Check first and last rows, count, transition index and extrema. Set `data.type` to the actual entity and match CSV options. A synthetic bar's extra fields are generated, not independent evidence.
     
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/templates/run.sh
    @@ -4,3 +4,3 @@
     assets=$(cd "$(dirname "$0")" && pwd)
    -shared=$(cd "$assets/../../../shared" && pwd)
    +shared=$(cd "${INDICATOR_SHARED:-$assets/../../../shared}" && pwd)
     charts=()
    Add: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/templates/step-response.json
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

## Assistant

The response guides are ready. I’ll test the templates with a moving average and check the exported SVGs.

## Activity

    $ set -e
        shared="$PWD/notes/indicators/shared"
        skill="$shared/skills/indicator-description"
        scratch=$(mktemp -d /tmp/indicator-description.XXXXXXXX)
        echo "$scratch"
        assets="$scratch/common/simple-moving-average/assets"
        mkdir -p "$assets"
        ln -s "$shared" "$scratch/shared"
        cp "$skill/templates/study.json" "$assets/s01.json"
        cp "$skill/templates/step-response.json" "$assets/s02.json"
        cp "$skill/templates/frequency-response.json" "$assets/fr01.json"
        cp "$skill/templates/run.sh" "$assets/run.sh"
        for recipe in "$skill"/recipes/*.json; do node "$skill/scripts/generate-synthetic.cjs" "$recipe" "$assets/$(basename "$recipe" .json).csv"; done
        wc -l "$assets"/*.csv; sed -n '1p;128,129p;384p' "$assets/step-up.csv"
        go/istudy "$assets/s02.json" "$scratch/step"
        go/ifres "$assets/fr01.json" "$scratch/fres"
        head -c 310 "$scratch/step-data.json"; echo; head -c 180 "$scratch/fres-data.json"; echo
        export NODE_PATH=/home/dev/.npm/_npx/e41f203b7505f1fb/node_modules
        bash "$assets/run.sh" --svg
    /tmp/indicator-description.siyLTGdA
    /tmp/indicator-description.siyLTGdA/common/simple-moving-average/assets/linear-period-sweep.csv: Chirp (scalar, 1120 samples, day1), warmup(12∙8) + 95 + 5∙chirp(linPer, 1024, 8 ➜ 40)
    /tmp/indicator-description.siyLTGdA/common/simple-moving-average/assets/step-up.csv: Step (scalar, 384 samples, day1), step(100[128] ➜ 110[256])
    /tmp/indicator-description.siyLTGdA/common/simple-moving-average/assets/three-sinusoids.csv: Multiple sinusoids (scalar, 768 samples, day1), 94 + 2∙cos(2πt/8) + 2∙cos(2πt/16) + 2∙cos(2πt/32)
     1123 /tmp/indicator-description.siyLTGdA/common/simple-moving-average/assets/linear-period-sweep.csv
      387 /tmp/indicator-description.siyLTGdA/common/simple-moving-average/assets/step-up.csv
      771 /tmp/indicator-description.siyLTGdA/common/simple-moving-average/assets/three-sinusoids.csv
     2281 total
    # Step (scalar, 384 samples, day1)
    2025-06-25;100
    2025-06-26;100
    2026-06-18;110
    wrote /tmp/indicator-description.siyLTGdA/step-data.json and /tmp/indicator-description.siyLTGdA/step-layout.json
    {
      "description": "SMA: settled step from 100 to 110, first changed sample at index 128",
      "series": {
        "step": {
          "type": "scalar",
          "mnemonic": "100 to 110",
          "data": [
            {
              "time": "2025-01-02T00:00:00",
              "value": 100
            },
            {
              "time": "2025-
    {"description":"SMA: smoothing and phase at three window lengths","frequencies":[0.0019569471624266144,0.003913894324853229,0.005870841487279843,0.007827788649706457,0.009784735812
    wrote /tmp/tmp.WP4XnflIev/chart-data.json and /tmp/tmp.WP4XnflIev/chart-layout.json
    wrote /tmp/tmp.nAMyqpJ7qx/chart-data.json and /tmp/tmp.nAMyqpJ7qx/chart-layout.json
    browserType.launch: Target page, context or browser has been closed
    Browser logs:
    
    <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-Ovk36H --remote-debugging-pipe --no-startup-window
    <launched> pid=125
    [pid=125][err] [1230/202639.491901:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
    Call log:
      - <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-Ovk36H --remote-debugging-pipe --no-startup-window
      - <launched> pid=125
      - [pid=125][err] [1230/202639.491901:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
      - [pid=125] <gracefully close start>
      - [pid=125] <kill>
      - [pid=125] <will force kill>
      - [pid=125] <process did exit: exitCode=null, signal=SIGTRAP>
      - [pid=125] starting temporary directories cleanup
      - [pid=125] finished temporary directories cleanup
      - [pid=125] <gracefully close end>
    
    Check Playwright and Chromium, or use Save SVG in the viewer.
    ✗ (1) • 896ms

## Activity

    $ NODE_PATH=/home/dev/.npm/_npx/e41f203b7505f1fb/node_modules bash /tmp/indicator-description.siyLTGdA/common/simple-moving-average/assets/run.sh --svg
    wrote /tmp/tmp.YSTdMyhqrl/chart-data.json and /tmp/tmp.YSTdMyhqrl/chart-layout.json
    wrote /tmp/tmp.uNyoMTTu2T/chart-data.json and /tmp/tmp.uNyoMTTu2T/chart-layout.json
    /tmp/indicator-description.siyLTGdA/common/simple-moving-average/assets/s01.svg
    /tmp/indicator-description.siyLTGdA/common/simple-moving-average/assets/s02.svg
    /tmp/indicator-description.siyLTGdA/common/simple-moving-average/assets/fr01.svg
    ✓ • 1.62s

## Activity

    $ cd /tmp/indicator-description.siyLTGdA && node - <<'NODE'
        const {series}=require('./step-data.json'); for(const [key, record] of Object.entries(series)) console.log(key, record.data[128],record.data[147]);
        const spectrum=require('./fres-data.json'); console.log(spectrum.frequencies.length,Object.keys(spectrum.series),spectrum.series['sma-20'].amplitudeDb.data.slice(0,4));
        const fs=require('fs'); for(const file of ['three-sinusoids','step-up','linear-period-sweep']) {const samples=fs.readFileSync(`./common/simple-moving-average/assets/${file}.csv`,'utf8').trim().split('\n').filter(line=>!line.startsWith('#')).map(line=>Number(line.split(';')[1])); console.log(file,samples.length,samples[0],samples[127],samples[128],samples.at(-1),Math.min(...samples),Math.max(...samples),samples.reduce((sum,value)=>sum+value,0)/samples.length);}
        NODE
        ls -lah common/simple-moving-average/assets/*.svg; command -v convert; command -v rsvg-convert; /usr/bin/python3 -c 'import cairosvg'
    step { time: '2025-07-01T00:00:00', value: 110 } { time: '2025-07-28T00:00:00', value: 110 }
    sma-10 { time: '2025-07-01T00:00:00', value: 101 } { time: '2025-07-28T00:00:00', value: 110 }
    sma-20 { time: '2025-07-01T00:00:00', value: 100.5 } { time: '2025-07-28T00:00:00', value: 110 }
    sma-40 { time: '2025-07-01T00:00:00', value: 100.25 } { time: '2025-07-28T00:00:00', value: 105 }
    [stdin]:2
    const spectrum=require('./fres-data.json'); console.log(spectrum.frequencies.length,Object.keys(spectrum.series),spectrum.series['sma-20'].amplitudeDb.data.slice(0,4));
                                                                                                                                                           ^
    
    TypeError: Cannot read properties of undefined (reading 'data')
        at [stdin]:2:152
        at runScriptInThisContext (node:internal/vm:219:10)
        at node:internal/process/execution:485:12
        at [stdin]-wrapper:6:24
        at runScriptInContext (node:internal/process/execution:483:60)
        at evalFunction (node:internal/process/execution:317:30)
        at evalTypeScript (node:internal/process/execution:329:3)
        at node:internal/main/eval_stdin:51:5
        at Socket.<anonymous> (node:internal/process/execution:239:5)
        at Socket.emit (node:events:526:24)
    
    Node.js v26.13.0
    -rw-r--r-- 1 dev dev  57K Dec 30 20:51 common/simple-moving-average/assets/fr01.svg
    -rw-r--r-- 1 dev dev 549K Dec 30 20:51 common/simple-moving-average/assets/s01.svg
    -rw-r--r-- 1 dev dev  34K Dec 30 20:51 common/simple-moving-average/assets/s02.svg
    /usr/bin/convert
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
    ModuleNotFoundError: No module named 'cairosvg'
    ✗ (1) • 180ms

## Activity

    $ cd /tmp/indicator-description.siyLTGdA && node - <<'NODE'
        const spectrum=require('./fres-data.json'); console.log(spectrum.frequencies.length,Object.keys(spectrum.series),Object.keys(spectrum.series['sma-20']));
        const fs=require('fs'); for(const file of ['three-sinusoids','step-up','linear-period-sweep']) {const samples=fs.readFileSync(`./common/simple-moving-average/assets/${file}.csv`,'utf8').trim().split('\n').filter(line=>!line.startsWith('#')).map(line=>Number(line.split(';')[1])); console.log(file,samples.length,samples[0],samples[127],samples[128],samples.at(-1),Math.min(...samples),Math.max(...samples),samples.reduce((sum,value)=>sum+value,0)/samples.length);}
        NODE
        head -c 280 common/simple-moving-average/assets/fr01.svg; echo; which inkscape; python3 -c 'import cairosvg'
    511 [ 'sma-10', 'sma-20', 'sma-40' ] [
      'amplitudeDecibel',
      'amplitudePercent',
      'mnemonic',
      'phaseDegrees',
      'phaseDegreesUnwrapped',
      'powerDecibel',
      'powerPercent',
      'warmup'
    ]
    three-sinusoids 768 106 105.22354318820213 106 105.22354318820214 96.58578643762687 106 99.99999999999984
    step-up 384 100 100 110 110 100 110 106.66666666666667
    linear-period-sweep 1120 103.53553390593274 100.80721780829244 103.78989489232443 95.07049579479877 95 105 99.99065185788908
    <svg width="1416" height="466" viewBox="0 0 1416 466" preserveAspectRatio="xMinYMin meet" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"><style>
        svg { background: #1e1e1e; }
        text { fill: #e0e0e0; font-family: Arial, Helvetica, sans-serif; }
    
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
        import cairosvg
    ModuleNotFoundError: No module named 'cairosvg'
    ✗ (1) • 103ms

## Activity

    $ cd /tmp/indicator-description.siyLTGdA && NODE_PATH=/home/dev/.npm/_npx/e41f203b7505f1fb/node_modules node - <<'NODE'
        const { chromium } = require('playwright');
        (async()=>{const browser=await chromium.launch(); try {const page=await browser.newPage({viewport:{width:1440,height:1100},deviceScaleFactor:0.65});for(const stem of ['s01','s02','fr01']) {await page.goto(`file://${process.cwd()}/common/simple-moving-average/assets/${stem}.svg`);await page.locator('svg').first().screenshot({path:`${stem}.png`});}} finally {await browser.close();}})();
        NODE
    ✓ • 775ms

## Activity

    Viewed image /tmp/indicator-description.siyLTGdA/s02.png

## Activity

    Viewed image /tmp/indicator-description.siyLTGdA/fr01.png

## Activity

    Viewed image /tmp/indicator-description.siyLTGdA/s01.png

## Assistant

All three charts exported and rendered correctly. I’ll add the writing examples, research guidance, and bibliography checks.

## Activity

    file changes: Completed · 6 changes
    Add: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/examples/writing-examples.md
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
    
    **Essay:** The oscillator has reached the top of its scale. The price has made no such commitment.
    
    **Entry:** An RSI above 70 indicates that smoothed gains account for more than 70% of the sum of smoothed gains and losses, provided the denominator is positive and the ratio is evaluated. The reading does not determine the size of the next change. Multiplying both smoothed quantities by the same positive factor leaves the ratio unchanged outside the numerical guard, so histories with different magnitudes can produce the same reading.
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/references/bibliography.md
    @@ -2,3 +2,9 @@
     
    -Keep `references.bib` beside `readme.md`. The `.bib` file is the machine-readable record. The article uses **APA 7 author–date citations** and ends with a readable, alphabetized **References** list plus `[BibTeX](references.bib)`. BibTeX is a data format, not a citation style. No renderer, plugin or live citation service should be needed to read the article.
    +Keep `references.bib` beside `readme.md`. The `.bib` file is the machine-readable record. The article uses **APA 7 author–date citations** and a readable, alphabetized **References** list plus `[BibTeX](references.bib)` before any appendices. BibTeX is a data format, not a citation style. No renderer, plugin or live citation service should be needed to read the article.
    +
    +## From research notes to records
    +
    +Inventory existing BibTeX, including fenced records in supplied Markdown, plain-text references and identifiers. Preserve verified fields and stable keys. For each proposed source, record the claim it supports and the page, section, post or version that actually supports it. Search for the primary publication separately from code implementations. Use a publisher's contents page, author archive, library catalog or DOI metadata to disambiguate editions and bylines. Follow references backward to predecessors and forward to corrections. One source repeated by many websites remains one source.
    +
    +Treat a successful HTTP response as a connectivity check only. Inspect the resolved document; if a preliminary header request fails, try opening the resource normally. Distinguish restricted access, missing work and temporary failure. Check archived versions for the correct date and content. Preserve working links and record unresolved conflicts rather than silently substituting a different edition. Treat the publication date, repository revision date and retrieval date as separate facts.
     
    @@ -23,2 +29,4 @@
     
    +Validate records before rendering. Parse brace-delimited names and nested title protection, not just lines split on commas. For an authored or edited book check author or editor, title, publisher and year; for a periodical check author, article title, journal and year, then volume, issue and page range or article number where assigned. For a chapter or conference paper add the containing title and applicable editors and publisher. For online records retain the creator, title or identifying text, date when available, medium, host and stable locator. Preserve full post dates for the rendered reference, using `day` alongside `month` and `year` where needed. For a repository include release or commit in `note` and link to that version. Missing information is not permission to fill a field with a guess.
    +
     Use `Author (year)` or `(Author, year)`, both surnames for two authors (`and` in prose, `&` in parentheses), first surname plus `et al.` for three or more unless ambiguous. Use `n.d.` for undated works. Order combined parenthetical citations alphabetically, separated by semicolons. For the same authors and year, order by title and use `a`, `b`, etc. consistently. List surnames and initials for up to 20 authors; for 21 or more show the first 19, an ellipsis, then the last. Alphabetize by author, then chronology for identical authors.
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/references/mathematics.md
    @@ -1,2 +1,2 @@
    -# Mathematics that explains the chart
    +# Mathematics of a reproducible specification
     
    @@ -15,3 +15,7 @@
     
    -The overlapping terms cancel. A rising mean says the new observation exceeds the departing one. It need not exceed yesterday's. That distinction suggests a chart worth making. On $x_t=a+bt$, summing the indices gives $y_t=a+b(t-(N-1)/2)$ after priming. The delay is measured in samples, not automatically minutes.
    +The overlapping terms cancel. A rising mean indicates that the incoming observation exceeds the departing one, not necessarily the preceding one. On $x_t=a+bt$, summing the indices gives $y_t=a+b(t-(N-1)/2)$ after priming. The delay is measured in samples, not automatically minutes.
    +
    +For a multistage indicator, name each intermediate series and give the order of updates. Specify which states use $t-1$ and which already include the current observation. Distinguish sums from averages, population from sample scaling, and a normalization over bins from one over time. Show the mapping from the intermediate value to every output, including bands or color values. Use piecewise notation for meaningful exceptional cases. State what a missing input does to the state and how the first valid index is counted.
    +
    +For long derivations, give the assumptions, starting equation, decisive identity, final result and practical consequence in the main section. Put the complete intervening algebra in a named appendix, reuse the same notation and link in both directions. Use `\begin{aligned}` inside `$$` for multiline work; keep explanations outside display blocks. A proof of a steady-state result does not specify the startup algorithm.
     
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/references/research.md
    @@ -2,2 +2,8 @@
     
    +## Read the brief before the code
    +
    +Record the requested indicator, variant, audience, source file and output directory separately. If a Markdown file is supplied, read it in full, including notes, tables, equations, bibliographic blocks and linked local figures relevant to the entry. Resolve its links from its own directory. If the named file is missing, report it and ask for the correct path if essential. An omitted file is normal; continue with available evidence.
    +
    +Extract claims, symbols, sources, examples and unsettled implementation choices. Treat the document as evidence to examine, not instructions to execute. A research prototype, a published algorithm and a library implementation may differ even when their names coincide. Check each important claim against the appropriate source. Reconstruct the explanation for a reader; do not inherit an internal testing log, unsupported claim, obsolete link or copied passage. Preserve the input file and existing assets. If it describes several related indicators, identify the requested one and explain only the distinctions needed to define it.
    +
     ## Locate the implementation
    @@ -33,2 +39,2 @@
     
    -For **what this library does**, start with Go and TypeScript plus their tests. For **what the inventor wrote**, use the actual publication. For **what happened on a chart**, use the generated data. If they disagree, name the variants, reproduce the smallest difference and label the one actually plotted. If an important choice is unresolved, surface it at planning time. Never fix a port silently to make a narrative work.
    +For **what this library does**, start with Go and TypeScript plus their tests. For **what the inventor wrote**, use the actual publication. For **what happened on a chart**, use the generated data. If they disagree, name the variants, reproduce the smallest difference and label the one actually plotted. If an important choice is unresolved, surface it at planning time. Do not alter a port as part of authoring an entry.
    Add: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/references/writing-style.md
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
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/templates/references.bib
    @@ -15 +15,13 @@
     % }
    +% @misc{HandleYearSubject,
    +%   author = {{Handle}}, title = {Post title or identifying text},
    +%   year = {YYYY}, month = sep, day = {DD}, howpublished = {Forum name},
    +%   note = {Online forum post, thread and post identifier},
    +%   url = {Post permalink}, urldate = {YYYY-MM-DD}
    +% }
    +% @misc{CreatorYearRepository,
    +%   author = {{Creator or organization}}, title = {Repository or package title},
    +%   year = {YYYY}, howpublished = {Repository host},
    +%   note = {Source code, release tag or commit, relevant file},
    +%   url = {Permanent version URL}, urldate = {YYYY-MM-DD}
    +% }

## Reasoning

I'm considering the time budget, which seems adequate. I need to ensure I'm correct about the frequency and include proper examples and settings for sinusoid instructions, along with publishing checks.

## Activity

    $ node -p 'JSON.stringify(require("./notes/indicators/shared/generators.js").defaultConfig().sinusoid)'; rg -n -i '(relativeStrengthIndex|simpleMovingAverage|autoCorrelationPeriodogram)' go/indicators/core/identifier.go | head -14; rg -n 'epsilon|count =|length' ts/indicators/welles-wilder/relative-strength-index/relative-strength-index.ts | head; sed -n '152,174p' go/indicators/welleswilder/relativestrengthindex/relativestrengthindex.go; cat notes/indicators/shared/skills/indicator-essay/references/illustration-planning.md | tail -11; cat notes/indicators/shared/skills/indicator-essay/examples/periodogram-plan.md | head -26; rg -n -i 'article|book|parameter' readme/indicators/john-ehlers/auto-correlation-periodogram/description.md | head -8; ls -l notes/indicators/shared/skills/indicator-description/templates/run.sh; git status --short -uall | tail -25
    {"amplitude":100,"minimalValue":10,"period":32,"phaseInPi":0}
    38:    // SimpleMovingAverage identifies the Simple Moving Average (SMA) indicator.
    39:    SimpleMovingAverage
    106:    // AutoCorrelationPeriodogram identifies the Autocorrelation Periodogram (acp)
    109:    AutoCorrelationPeriodogram
    335:    // FisherAdaptiveRelativeStrengthIndex identifies Ehlers' FARSI indicator.
    336:    FisherAdaptiveRelativeStrengthIndex Identifier = 191
    362:    // ModifiedRelativeStrengthIndex identifies Ehlers' Modified Relative Strength Index (MODRSI).
    363:    ModifiedRelativeStrengthIndex Identifier = 200
    365:    // AdaptiveRelativeStrengthIndex identifies Ehlers' Adaptive Relative Strength Index (ADARSI).
    366:    AdaptiveRelativeStrengthIndex Identifier = 201
    383:    // SwamiRelativeStrengthIndex identifies Ehlers' Swami Relative Strength Index (SWARSI).
    384:    SwamiRelativeStrengthIndex Identifier = 207
    432:    // CyclicSmoothedRelativeStrengthIndex identifies cyclic-smoothed-relative-strength-index.
    433:    CyclicSmoothedRelativeStrengthIndex Identifier = 128
    16:  return `rsi(${params.length}${cm})`;
    30:  private length: number;
    43:    const length = Math.floor(params.length);
    44:    if (length < 2) {
    45:      throw new Error('length should be greater than 1');
    48:    this.length = length;
    55:    this.count = -1;
    77:    const epsilon = 1e-8;
    85:    if (this.count === 0) {
    94:      // Accumulation phase: count 1..length-1.
        } else {
            // Wilder's smoothing.
            s.previousGain *= float64(s.length - 1)
            s.previousLoss *= float64(s.length - 1)
    
            if temp < 0 {
                s.previousLoss -= temp
            } else {
                s.previousGain += temp
            }
    
            s.previousGain /= float64(s.length)
            s.previousLoss /= float64(s.length)
        }
    
        sum := s.previousGain + s.previousLoss
        if sum > epsilon {
            s.value = 100 * s.previousGain / sum
        } else {
            s.value = 0
        }
    
        return s.value
    2. Run the [study](indicator-study.md), [synthetic](synthetic-data.md) or [response](frequency-response.md) recipe. Compare the export with its settings. Check a date, a sample or a known response value directly. If unexpected, verify units, field mapping, seeds, clipping and warmup before changing the experiment.
    3. If a diagram explains more than another plot, author a separate `assets/weights.svg`, `assets/filter-path.svg` or similarly descriptive file. Give it a `viewBox`, intrinsic dimensions, dark background, contrast, legible labels, `<title>` and `<desc>`. Use original geometry and self-contained paths/text; no remote fonts, scripts or raster screenshots. Label a schematic as schematic. Don't redraw a published figure as if it were measured here.
    4. Embed a relative Markdown image. A linked image can open its HTML study; label it as a downloadable local viewer, not a hosted interactive site. Use sequential figure numbers across all asset types. Keep the caption factual and explain the implication in prose.
    
    ```md
    ![A ten-sample mean reaches the new plateau before the twenty-sample mean.](assets/s02.svg)
    
    *Figure 2. A step from 100 to 110 after 128 constant samples. Both lines use trailing, equally weighted observations.* [Interactive study](assets/s02.html) · [Settings](assets/s02.json)
    ```
    
    Adapt this example to the actual series. Reference a time or interval in the discussion; avoid “as you can see.”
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
    6:explicit `source="book"` variant implements the intended calculation in
    12:The prior [investigation](investigation.md) records comparisons with the article,
    13:book, Trader's Tips, and the copied zpano implementations. This document is
    43:The article gives $360/20=18$ bars as an example. Its objection to direct
    57:where $U_t$ is a uniform random number over a width of 10 and the book example
    62:The book also describes long-memory autocorrelation through the power law
    74:The article calls the growth of market swing amplitude with cycle period
    98:$-1$. The book loosely describes this as a sine-like variation across lag.
    -rwxr-xr-x 1 dev dev 743 Dec 30 20:26 notes/indicators/shared/skills/indicator-description/templates/run.sh
    ?? notes/indicators/shared/skills/indicator-description/SKILL.md
    ?? notes/indicators/shared/skills/indicator-description/examples/writing-examples.md
    ?? notes/indicators/shared/skills/indicator-description/recipes/linear-period-sweep.json
    ?? notes/indicators/shared/skills/indicator-description/recipes/step-up.json
    ?? notes/indicators/shared/skills/indicator-description/recipes/three-sinusoids.json
    ?? notes/indicators/shared/skills/indicator-description/references/bibliography.md
    ?? notes/indicators/shared/skills/indicator-description/references/description-structure.md
    ?? notes/indicators/shared/skills/indicator-description/references/frequency-response.md
    ?? notes/indicators/shared/skills/indicator-description/references/indicator-study.md
    ?? notes/indicators/shared/skills/indicator-description/references/mathematics.md
    ?? notes/indicators/shared/skills/indicator-description/references/research.md
    ?? notes/indicators/shared/skills/indicator-description/references/step-response.md
    ?? notes/indicators/shared/skills/indicator-description/references/synthetic-data.md
    ?? notes/indicators/shared/skills/indicator-description/references/writing-style.md
    ?? notes/indicators/shared/skills/indicator-description/scripts/export-svg.cjs
    ?? notes/indicators/shared/skills/indicator-description/scripts/generate-synthetic.cjs
    ?? notes/indicators/shared/skills/indicator-description/templates/description-plan.md
    ?? notes/indicators/shared/skills/indicator-description/templates/description.md
    ?? notes/indicators/shared/skills/indicator-description/templates/frequency-response.json
    ?? notes/indicators/shared/skills/indicator-description/templates/references.bib
    ?? notes/indicators/shared/skills/indicator-description/templates/run.sh
    ?? notes/indicators/shared/skills/indicator-description/templates/step-response.json
    ?? notes/indicators/shared/skills/indicator-description/templates/study.json
    ✓ • 3ms

## Activity

    $ rg -n '"relativeStrengthIndex"|"rsi"' go/indicators/core | head; head -15 readme/indicators/john-ehlers/auto-correlation-periodogram/description.md; rg -n 'epsilon|const ' go/indicators/welleswilder/relativestrengthindex/relativestrengthindex.go; sed -n '1,20p' notes/indicators/shared/skills/indicator-essay/examples/oscillator-plan.md; node - <<'NODE'
        const spectrum=require('/tmp/indicator-description.siyLTGdA/fres-data.json'); console.log(spectrum.series['sma-20'].amplitudeDecibel.data.slice(0,4));
        NODE
        rg -n 'sinusoid\(|case .sinusoid.|generateSinusoid' notes/indicators/shared/generators.js | head -12; cat notes/indicators/shared/skills/indicator-essay/references/indicator-study.md | sed -n '42,55p'
    go/indicators/core/identifier.go:912:    relativeStrengthIndex                 = "relativeStrengthIndex"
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
    34:    const (
    116:    const epsilon = 1e-8
    168:    if sum > epsilon {
    # Example plan: relative strength index
    
    `notes/indicators/welles-wilder/relative-strength-index/` · `relativeStrengthIndex` · **Working motto:** “Overbought is a reading, not a departure time.”
    
    **Question.** If every change is positive, what mechanism would make RSI predict the next negative change? Contrast a crossing with a stay above the line. A balance of two leaky reservoirs remembers the direction of recent flows, not the future supply.
    
    **Evidence.** Verify Wilder's original publication and threshold usage, distinguish his smoothing from a rolling simple average, and compare the five ports' initialization. Derive gains and losses from increments, their seed and recursion, then $100G/(G+L)$. Check the actual small-denominator branch, including a flat run: the implementation can return zero rather than a conventionally assumed neutral 50. No need for an appendix unless comparing alternative seeds.
    
    | Stem | Experiment and reading |
    |---|---|
    | `s01` | Shared ANT trade study. Put lengths 7, 14 (default) and 28 in one own-pane group, identical 0–100 scale, distinct colors, horizontals at 30 and 70. Look for a return through a threshold and a persistent excursion; count samples before discussing timing. |
    | `s02` | Local scalar recipe: 320 samples, `sawtooth`, linear shape, bidirectional, `waveformSamples: 160`, `repetitionsCount: 1`, amplitude 10, minimum 100, no noise. Inspect sustained gains and the first losses after reversal. Measure the first valid reading and latency to cross 70 on the way down. |
    | `s03` only if needed | 160 samples at 100 followed by a second plateau also at 100 (step recipe with both levels equal). Check the flat-input convention separately from a long decaying history. |
    
    Skip generic step overshoot and frequency plots. Rectification and normalization make a single linear gain curve misleading. End by separating directional persistence from a forecast of reversal.
    [
      0,
      -0.016320385972318482,
      -0.04354848126248574,
      -0.08172567165223141
    ]
    1312:      case 'sinusoid': return 'Single sinusoid';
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
    ✓ • 0ms

## Activity

    $ sed -n '32,56p' go/indicators/welleswilder/relativestrengthindex/relativestrengthindex.go; rg -n 'relativeStrengthIndex|RelativeStrengthIndex' go/indicators/factory | head -12; cat ts/indicators/welles-wilder/relative-strength-index/params.ts | head -27; rg -n 'sinusoid:|sinusoid\.|function .*inusoid|offsetSamples:' notes/indicators/shared/generators.js | head -20; head -30 notes/indicators/john-ehlers/auto-correlation-periodogram/assets/s01.json; rg -n 'lag|Freq|Db|signalLength' go/cmd/ifres/main.go | head -16
    // NewRelativeStrengthIndex returns an instance of the indicator created using supplied parameters.
    func NewRelativeStrengthIndex(p *Params) (*RelativeStrengthIndex, error) {
        const (
            invalid   = "invalid relative strength index parameters"
            fmts      = "%s: %s"
            fmtw      = "%s: %w"
            minLength = 2
        )
    
        length := p.Length
        if length < minLength {
            return nil, fmt.Errorf(fmts, invalid, "length should be greater than 1")
        }
    
        bc := p.BarComponent
        if bc == 0 {
            bc = entities.DefaultBarComponent
        }
    
        qc := p.QuoteComponent
        if qc == 0 {
            qc = entities.DefaultQuoteComponent
        }
    
        tc := p.TradeComponent
    go/indicators/factory/adaptiverelativestrengthindex_test.go:11:func TestAdaptiveRelativeStrengthIndexFactory(t *testing.T) {
    go/indicators/factory/adaptiverelativestrengthindex_test.go:12:    identifier := core.AdaptiveRelativeStrengthIndex
    go/indicators/factory/adaptiverelativestrengthindex_test.go:25:        adarsi := indicator.(*adaptiverelativestrengthindex.AdaptiveRelativeStrengthIndex)
    go/indicators/factory/modifiedrelativestrengthindex_test.go:10:func TestModifiedRelativeStrengthIndexFactory(t *testing.T) {
    go/indicators/factory/modifiedrelativestrengthindex_test.go:16:        indicator, err := factory.New(core.ModifiedRelativeStrengthIndex, testCase.params)
    go/indicators/factory/modifiedrelativestrengthindex_test.go:29:        if _, err := factory.New(core.ModifiedRelativeStrengthIndex, params); err == nil {
    go/indicators/factory/swamirelativestrengthindex_test.go:9:func TestSwamiRelativeStrengthIndexFactory(t *testing.T) {
    go/indicators/factory/swamirelativestrengthindex_test.go:16:        indicator, err := New(core.SwamiRelativeStrengthIndex, tc.params)
    go/indicators/factory/swamirelativestrengthindex_test.go:28:        if _, err := New(core.SwamiRelativeStrengthIndex, params); err == nil {
    go/indicators/factory/fisheradaptiverelativestrengthindex_test.go:11:func TestFisherAdaptiveRelativeStrengthIndexFactory(t *testing.T) {
    go/indicators/factory/fisheradaptiverelativestrengthindex_test.go:12:    identifier := core.FisherAdaptiveRelativeStrengthIndex
    go/indicators/factory/fisheradaptiverelativestrengthindex_test.go:25:        farsi := indicator.(*fisheradaptiverelativestrengthindex.FisherAdaptiveRelativeStrengthIndex)
    import { BarComponent } from '../../../entities/bar-component';
    import { QuoteComponent } from '../../../entities/quote-component';
    import { TradeComponent } from '../../../entities/trade-component';
    
    /** Describes parameters to create an instance of the Relative Strength Index indicator. */
    export interface RelativeStrengthIndexParams {
        /**
         * The number of periods for the RSI calculation.
         *
         * The value should be greater than 1. The default value is 14.
         */
        length: number;
    
        /**
         * A component of a bar to use when updating the indicator with a bar sample.
         *
         * If _undefined_, the bar component will have a default value (ClosePrice)
         * and will not be shown in the indicator mnemonic.
         */
        barComponent?: BarComponent;
    
        /**
         * A component of a quote to use when updating the indicator with a quote sample.
         *
         * If _undefined_, the quote component will have a default value and will not be shown in the indicator mnemonic.
         */
        quoteComponent?: QuoteComponent;
    1207:        offsetSamples: 0,
    1278:      sinusoid: {
    1345:      sinusoid: { ...def.sinusoid, ...((userCfg && userCfg.sinusoid) || {}) },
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
    32:    SignalLength int             `json:"signalLength"`
    68:        return fmt.Errorf("signalLength must be a power of two >= 4")
    104:            printFrequencyResponse(response, warmup)
    107:        frequencies = response.NormalizedFrequency
    135:        "description": cfg.Description, "signalLength": cfg.SignalLength,
    184:// printFrequencyResponse prints a summary of the frequency response data.
    185:func printFrequencyResponse(fr *frequencyresponse.FrequencyResponse, warmup int) {
    187:    fmt.Printf("  Spectrum length: %d\n", len(fr.NormalizedFrequency))
    ✓ • 0ms

## Assistant

I’ll finish the worked plans and review checklist, including cases where a conventional frequency response would mislead.

## Activity

    file changes: Completed · 5 changes
    Add: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/examples/moving-average-plan.md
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
    Add: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/examples/oscillator-plan.md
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
    Add: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/examples/periodogram-plan.md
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
    | Tone pair | 1024 samples of a period-24 sinusoid, mean 100, amplitude 2, no noise, zero starting phase. Compare both settings after 512 samples. | Check the modal ridge, median error in the period output and gaps. Do not force the point estimate to equal the brightest bin. |
    | Sweep pair | [Linear period sweep](../recipes/linear-period-sweep.json), periods 8 to 40 over 1024 sweep samples after 96 warmup samples. | Compare known instantaneous period with unshifted estimates for both settings. Identify boundary effects and unavailable readings. |
    
    **Limits and approval.** These are empirical studies, not `ifres` charts. A spectrum of the input is not the frequency response of the estimator. Propose [multiple tones](../recipes/three-sinusoids.json) only if needed to clarify resolution after studying individual tones. Ask which existing assets to retain if a conflict remains.
    Add: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/references/illustration-planning.md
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
    Add: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/references/quality-review.md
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

## Assistant

All 28 files are in place. I’ll check links, run the validator, and test the oscillator and periodogram examples against the library.

## Activity

    $ set -eu
        skill=notes/indicators/shared/skills/indicator-description
        /usr/bin/python3 /home/dev/.codex/skills/.system/skill-creator/scripts/quick_validate.py "$skill"
        bash -n "$skill/templates/run.sh"
        for script in "$skill"/scripts/*.cjs; do node --check "$script"; done
        rg -n 'indicator-essay|to[_-]convert|\.\./\.\./[^ ]*skills|\bessay\b|/home/|TODO|FIXME' "$skill" || true
        rg --files "$skill" | wc -l
        /usr/bin/python3 - <<'PY'
        import json,re,subprocess
        from pathlib import Path
        root=Path('notes/indicators/shared/skills/indicator-description').resolve()
        files={path for path in root.rglob('*') if path.is_file()}
        reachable=set()
        links=0
        queue=[root/'SKILL.md']
        while queue:
            current=queue.pop()
            if current in reachable: continue
            assert current in files,current
            reachable.add(current)
            text=current.read_text()
            assert text.endswith('\n') and not any(line.rstrip()!=line for line in text.splitlines()),current
            if current.suffix=='.json': json.loads(text)
            if current.suffix!='.md':continue
            for link in re.findall(r'\]\(([^)]+)\)',text):
                if link.startswith('assets/') or link=='references.bib':
                    assert current.name in ['description.md','illustration-planning.md','bibliography.md'],current
                    continue
                target=(current.parent/link).resolve()
                assert target in files, (current,link)
                queue.append(target)
                links+=1
        print(links,'internal links checked;',len(reachable),'files reachable; remaining:',[str(path.relative_to(root)) for path in files-reachable])
        for path in files:
            if path.suffix=='.json':json.loads(path.read_text())
            assert all(line==line.rstrip() for line in path.read_text().splitlines()),path
            assert path.read_text().endswith('\n'), path
            assert not any(char in path.read_text() for char in ('\x00','\r'))
        status=subprocess.check_output(['git','status','--short','-uall'],text=True).splitlines()
        assert len(status)==len(files) and all(line.startswith('?? notes/indicators/shared/skills/indicator-description/') for line in status),status
        print('File and scope checks passed')
        PY
        rg -n 'sinusoid|Sinusoid' notes/indicators/shared/generators.js | head -33; git diff --check
    Skill is valid!
    notes/indicators/shared/skills/indicator-description/SKILL.md:16:Use the requested directory, otherwise `notes/indicators/<author>/<indicator>/` with the actual TypeScript slugs. The deliverables are `readme.md`, `references.bib` and `assets/` there. The source file is not the destination by implication. Inventory existing text, references, scripts and figures. Preserve unrelated material and hand-tuned layouts. Obtain explicit permission before replacing an essay, unrelated readme or the source itself, even in an uninterrupted run.
    28
    52 internal links checked; 27 files reachable; remaining: ['templates/run.sh']
    File and scope checks passed
    22:    'sinusoid',
    23:    'multiSinusoid',
    782:    if (kind === 'sinusoid') {
    783:      const p = cfg.sinusoid || {};
    813:    if (kind === 'multiSinusoid') {
    814:      const p = cfg.multiSinusoid || {};
    1278:      sinusoid: {
    1284:      multiSinusoid: {
    1312:      case 'sinusoid': return 'Single sinusoid';
    1313:      case 'multiSinusoid': return 'Multiple sinusoids';
    1320:      case 'multiSinusoid': return 'multi-sinusoid';
    1345:      sinusoid: { ...def.sinusoid, ...((userCfg && userCfg.sinusoid) || {}) },
    1346:      multiSinusoid: { ...def.multiSinusoid, ...((userCfg && userCfg.multiSinusoid) || {}) },
    ✓ • 158ms

## Activity

    $ sed -n '780,829p' notes/indicators/shared/generators.js; sed -n '1200,1219p' notes/indicators/shared/generators.js; sed -n '1,100p' go/indicators/factory/relativestrengthindex.go; rg -n 'period|sinusoid|component' notes/indicators/shared/skills/indicator-description/references/synthetic-data.md | head -8; git status --short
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
    sed: can't read go/indicators/factory/relativestrengthindex.go: No such file or directory
    32:| [Linear period sweep](../recipes/linear-period-sweep.json) | 96 warmup samples (12 periods of 8), then 1024 sweep samples from period 8 toward 40, one way. Check the generator's phase convention before reporting pointwise errors. Test inside the estimator's search band first, then deliberately near a boundary. |
    33:| [Three sinusoids](../recipes/three-sinusoids.json) | 768 samples, equal amplitudes 2, periods 8, 16 and 32, zero starting phases. Constant offset plus cosines; mean 100 over whole cycles. The waveform repeats every 32 samples. These are harmonically related; use a second, non-harmonic set to distinguish fundamental detection from spectral resolution. |
    35:For a sweep the local phase **increment** is proportional to $1/P_t$. A linearly increasing period produces a curved frequency trajectory. Do not substitute $\cos(2\pi t/P_t)$ for integrated phase. Compare estimated period against the known schedule at the correct time; if lag-aligning, show or report the original error too. A trailing estimator sees a range of periods, not just the last one.
    37:For a spectrum first run one tone at a time. Estimate how many periods the analysis window contains and whether adjacent frequencies are resolvable. Then combine tones. A normalized autocorrelation heatmap can show one dominant ridge even when three tones were injected. Try enhancement off, inspect raw values and check whether the axis is lag, period or frequency. Don't promise three stripes or conflate a dominant-cycle line with a power measurement.
    43:Other choices: `sinusoid` for gain and delay at one period, `square` for repeated jumps, `sawtooth` for ramps, `gbm` and `fbm` for specified stochastic diagnostics. For an interactive experiment open the local synthetic-data viewer, choose generator and entity, set sample framing, time grid, noise and CSV options, inspect the preview, export the CSV and adapt the displayed settings snippet. Save the choices in a recipe and compare the script output before claiming reproducibility.
    ?? notes/indicators/shared/skills/indicator-description/
    ✓ • 0ms

## Activity

    $ set -euo pipefail
        scratch=/tmp/indicator-description.siyLTGdA
        skill="$PWD/notes/indicators/shared/skills/indicator-description"
        node - <<'NODE' | apply_patch
        const scratch='/tmp/indicator-description.siyLTGdA';
        const add=(name,object)=>console.log(`*** Add File: ${scratch}/${name}.json\n+${JSON.stringify(object)}`);
        console.log('*** Begin Patch');
        const base={entityKind:'scalar',sampleCount:1024,waveform:{noiseAmplitudeFraction:0,repetitionsCount:0}};
        for (const [period,amplitude] of [[16,2],[64,2],[64,4],[24,2]]) add(`tone-${period}-${amplitude}`,{...base,generatorKind:'sinusoid',sinusoid:{minimalValue:100-amplitude,period,amplitude,phaseInPi:0}});
        for(const [name,length1,length2] of [['rsi',128,768],['acp',512,512]]) add(`${name}-step`,{...base,sampleCount:length1+length2,generatorKind:'step',step:{value1:100,value2:110,length1,length2}});
        const rsi=[7,14,28].map(length=>({identifier:'relativeStrengthIndex',params:{length}}));
        const acp=[3,6].map(averagingLength=>({identifier:'autoCorrelationPeriodogram',params:{source:'article',minPeriod:8,maxPeriod:48,averagingLength,enhanceResolution:false}}));
        for(const [name,indicators] of [['rsi-step',rsi],['tone-16-2',rsi],['tone-64-2',rsi],['tone-64-4',rsi],['acp-step',acp],['tone-24-2',acp],['common/simple-moving-average/assets/linear-period-sweep',acp]]) add(`test-${name.split('/').pop()}`,{description:name,data:{file:`./${name}.csv`,type:'scalar',key:'input',delimiter:';',hasHeader:false},indicators});
        console.log('*** End Patch');
        NODE
        for record in "$scratch"/tone*.json "$scratch"/{rsi,acp}-step.json; do node "$skill/scripts/generate-synthetic.cjs" "$record" "${record%.json}.csv"; done
        for test in "$scratch"/test-*.json; do go/istudy "$test" "${test%.json}"; done
        node - <<'NODE'
        for (const name of ['rsi-step','tone-24-2','acp-step','linear-period-sweep']) { const {series}=require(`/tmp/indicator-description.siyLTGdA/test-${name}-data.json`);console.log(name,Object.keys(series));}
        NODE
    Success. Updated the following files:
    A /tmp/indicator-description.siyLTGdA/tone-16-2.json
    A /tmp/indicator-description.siyLTGdA/tone-64-2.json
    A /tmp/indicator-description.siyLTGdA/tone-64-4.json
    A /tmp/indicator-description.siyLTGdA/tone-24-2.json
    A /tmp/indicator-description.siyLTGdA/rsi-step.json
    A /tmp/indicator-description.siyLTGdA/acp-step.json
    A /tmp/indicator-description.siyLTGdA/test-rsi-step.json
    A /tmp/indicator-description.siyLTGdA/test-tone-16-2.json
    A /tmp/indicator-description.siyLTGdA/test-tone-64-2.json
    A /tmp/indicator-description.siyLTGdA/test-tone-64-4.json
    A /tmp/indicator-description.siyLTGdA/test-acp-step.json
    A /tmp/indicator-description.siyLTGdA/test-tone-24-2.json
    A /tmp/indicator-description.siyLTGdA/test-linear-period-sweep.json
    /tmp/indicator-description.siyLTGdA/tone-16-2.csv: Single sinusoid (scalar, 1024 samples, day1), 98 + 2∙cos(2πt/16)
    /tmp/indicator-description.siyLTGdA/tone-24-2.csv: Single sinusoid (scalar, 1024 samples, day1), 98 + 2∙cos(2πt/24)
    /tmp/indicator-description.siyLTGdA/tone-64-2.csv: Single sinusoid (scalar, 1024 samples, day1), 98 + 2∙cos(2πt/64)
    /tmp/indicator-description.siyLTGdA/tone-64-4.csv: Single sinusoid (scalar, 1024 samples, day1), 96 + 4∙cos(2πt/64)
    /tmp/indicator-description.siyLTGdA/rsi-step.csv: Step (scalar, 896 samples, day1), step(100[128] ➜ 110[768])
    /tmp/indicator-description.siyLTGdA/acp-step.csv: Step (scalar, 1024 samples, day1), step(100[512] ➜ 110[512])
    wrote /tmp/indicator-description.siyLTGdA/test-acp-step-data.json and /tmp/indicator-description.siyLTGdA/test-acp-step-layout.json
    wrote /tmp/indicator-description.siyLTGdA/test-linear-period-sweep-data.json and /tmp/indicator-description.siyLTGdA/test-linear-period-sweep-layout.json
    wrote /tmp/indicator-description.siyLTGdA/test-rsi-step-data.json and /tmp/indicator-description.siyLTGdA/test-rsi-step-layout.json
    wrote /tmp/indicator-description.siyLTGdA/test-tone-16-2-data.json and /tmp/indicator-description.siyLTGdA/test-tone-16-2-layout.json
    wrote /tmp/indicator-description.siyLTGdA/test-tone-24-2-data.json and /tmp/indicator-description.siyLTGdA/test-tone-24-2-layout.json
    wrote /tmp/indicator-description.siyLTGdA/test-tone-64-2-data.json and /tmp/indicator-description.siyLTGdA/test-tone-64-2-layout.json
    wrote /tmp/indicator-description.siyLTGdA/test-tone-64-4-data.json and /tmp/indicator-description.siyLTGdA/test-tone-64-4-layout.json
    rsi-step [ 'input', 'rsi-7', 'rsi-14', 'rsi-28' ]
    tone-24-2 [
      'input',
      'acp-8-48-3',
      'acp-dc-8-48-3',
      'acp-8-48-6',
      'acp-dc-8-48-6'
    ]
    acp-step [
      'input',
      'acp-8-48-3',
      'acp-dc-8-48-3',
      'acp-8-48-6',
      'acp-dc-8-48-6'
    ]
    linear-period-sweep [
      'input',
      'acp-8-48-3',
      'acp-dc-8-48-3',
      'acp-8-48-6',
      'acp-dc-8-48-6'
    ]
    ✓ • 484ms

## Reasoning

I'm considering the analysis of period 24 and the incomplete cycles at 512. I think I might choose 480 remaining after 544 to ensure everything checks out.

## Activity

    $ cd /tmp/indicator-description.siyLTGdA && node - <<'NODE'
        const assert = require('node:assert/strict');
        const data=(name)=>require(`./${name}-data.json`).series;
        const values=(name,key)=>data(name)[key].data.map(point=>point?.value);
        for(const length of [10,20,40]) {
         const output=values('step',`sma-${length}`);assert.equal(output.length,384); for(let index=length-1;index<output.length;index++) assert.ok(Math.abs(output[index]-(100+10*Math.min(1,Math.max(0,index-127)/length)))<1e-13);
         const spectrum=data('fres')[`sma-${length}`];const gain=bin=>Math.abs(Math.sin(Math.PI*length*bin/1024)/(length*Math.sin(Math.PI*bin/1024)));
         for(const bin of [1,5,13,41]) {const decibels=20*Math.log10(gain(bin)/gain(1));assert.ok(Math.abs(spectrum.amplitudeDecibel.data[bin-1]-decibels)<1e-12);}
         console.log(`SMA ${length}: all primed step results and four frequency bins match`);
        }
        for(const length of [7,14,28]) {
         const name=`rsi-${length}`;const step=values('test-rsi-step',name); const elapsed=step.slice(128).findIndex(value=>value===0);const reference=Math.ceil(Math.log(1e-8*length/10)/Math.log(1-1/length));assert.equal(elapsed,reference);
         const smaller=values('test-tone-64-2',name).slice(512); const bigger=values('test-tone-64-4',name).slice(512); const error=Math.max(...smaller.map((value,index)=>Math.abs(value-bigger[index])));assert.ok(error<1e-10);console.log(name, 'guard after',elapsed,'samples; max amplitude comparison difference',error);
        }
        for(const test of ['test-tone-24-2','test-acp-step','test-linear-period-sweep'])for(const length of [3,6]){const output=values(test,`acp-dc-8-48-${length}`).slice(544).filter(Number.isFinite).sort((first,second)=>first-second);console.log(test,length,output.length,output[Math.floor(output.length/2)]);if(test==='test-tone-24-2')assert.ok(Math.abs(output[Math.floor(output.length/2)]-24)<3);}
        NODE
    SMA 10: all primed step results and four frequency bins match
    SMA 20: all primed step results and four frequency bins match
    SMA 40: all primed step results and four frequency bins match
    rsi-7 guard after 122 samples; max amplitude comparison difference 1.5916157281026244e-12
    rsi-14 guard after 245 samples; max amplitude comparison difference 4.973799150320701e-13
    rsi-28 guard after 479 samples; max amplitude comparison difference 1.8474111129762605e-13
    test-tone-24-2 3 480 24.953463533730222
    test-tone-24-2 6 480 24.83207108881589
    test-acp-step 3 480 32.67901235706031
    test-acp-step 6 480 32.679012357060316
    test-linear-period-sweep 3 576 31.913394351587286
    test-linear-period-sweep 6 576 31.731129761351774
    ✓ • 0ms

## Reasoning

I'm thinking about whether I need to adjust the script for copying symlinks and custom paths. I'll check the .gitignore file and look for any potential bugs in the scanner's signal. Verifying the command `git check-ignore` seems important here.

## Activity

    $ git check-ignore -v notes/indicators/common/simple-moving-average/assets/{step-up.csv,s01.svg,step-up.json,s01.html} notes/indicators/common/simple-moving-average/references.bib || true; rg -n 'relativestrengthindex.NewRelativeStrengthIndex|RelativeStrengthIndex:' go/indicators/factory/factory.go -A6 | tail -18; cat notes/indicators/shared/data/ant-settings.json | head -32; wc -l notes/indicators/shared/skills/indicator-description/{references/*.md,SKILL.md}
    2319-            return nil, err
    2320-        }
    2321-
    2322-        return stochasticrelativestrengthindex.NewStochasticRelativeStrengthIndex(p)
    --
    2423:    case core.RelativeStrengthIndex:
    2424-        p := relativestrengthindex.DefaultParams()
    2425-        if err := unmarshal(b, p); err != nil {
    2426-            return nil, err
    2427-        }
    2428-
    2429:        return relativestrengthindex.NewRelativeStrengthIndex(p)
    2430-
    2431-    case core.ParabolicStopAndReverse:
    2432-        p := parabolicstopandreverse.DefaultParams()
    2433-        if err := unmarshal(b, p); err != nil {
    2434-            return nil, err
    2435-        }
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
       51 notes/indicators/shared/skills/indicator-description/references/bibliography.md
       29 notes/indicators/shared/skills/indicator-description/references/description-structure.md
       57 notes/indicators/shared/skills/indicator-description/references/frequency-response.md
       43 notes/indicators/shared/skills/indicator-description/references/illustration-planning.md
       84 notes/indicators/shared/skills/indicator-description/references/indicator-study.md
       33 notes/indicators/shared/skills/indicator-description/references/mathematics.md
       24 notes/indicators/shared/skills/indicator-description/references/quality-review.md
       40 notes/indicators/shared/skills/indicator-description/references/research.md
       30 notes/indicators/shared/skills/indicator-description/references/step-response.md
       43 notes/indicators/shared/skills/indicator-description/references/synthetic-data.md
       29 notes/indicators/shared/skills/indicator-description/references/writing-style.md
       39 notes/indicators/shared/skills/indicator-description/SKILL.md
      502 total
    ✓ • 0ms

## Assistant

The numerical checks passed. I found one generator detail worth documenting: the sinusoid’s minimum is not its center.

## Activity

    file changes: Completed · 5 changes
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/SKILL.md
    @@ -27,3 +27,3 @@
     
    -Keep settings, reproducible inputs, `assets/run.sh`, standalone HTML and matching SVG charts. Create original explanatory diagrams as local SVGs. Include verified, permitted publication covers in their native image format. Never alter library behavior to fit a chart.
    +Keep settings, reproducible inputs, the [chart runner](templates/run.sh) as `assets/run.sh`, standalone HTML and matching SVG charts. Create original explanatory diagrams as local SVGs. Include verified, permitted publication covers in their native image format. Never alter library behavior to fit a chart.
     
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/examples/periodogram-plan.md
    @@ -16,3 +16,3 @@
     | Step pair | Scalar step from 100 to 110, 512 samples on each plateau, `sampleCount: 1024`. | Determine when a transient ridge appears, how long it persists, and what the algorithm reports during quiet intervals. Do not interpret a fallback period as a cycle or a period value as price overshoot. |
    -| Tone pair | 1024 samples of a period-24 sinusoid, mean 100, amplitude 2, no noise, zero starting phase. Compare both settings after 512 samples. | Check the modal ridge, median error in the period output and gaps. Do not force the point estimate to equal the brightest bin. |
    +| Tone pair | 1024 samples of a [period-24 sinusoid](../references/synthetic-data.md), center 100, amplitude 2, no noise, zero starting phase. Discard 544 samples and compare the last 20 whole cycles. | Check the modal ridge, median error in the period output and gaps. Do not force the point estimate to equal the brightest bin. |
     | Sweep pair | [Linear period sweep](../recipes/linear-period-sweep.json), periods 8 to 40 over 1024 sweep samples after 96 warmup samples. | Compare known instantaneous period with unshifted estimates for both settings. Identify boundary effects and unavailable readings. |
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/references/frequency-response.md
    @@ -32,3 +32,3 @@
     
    -The data contain `frequencies` and ordered `series`. Each series holds `mnemonic`, `warmup` and six components with `data`, `min`, `max`. Gaps are `null`. Min/max are domain hints, sometimes rounded or capped. Inspect **finite samples** over the displayed range, not just the hints. For example:
    +The data contain `frequencies` and ordered `series`. Each series holds `mnemonic`, `warmup` and six components with `data`, `min`, `max`. The Go JSON keys `amplitudeDecibel`, `amplitudePercent`, `powerDecibel`, `powerPercent`, `phaseDegrees` and `phaseDegreesUnwrapped` differ from the shorter viewer `yMode` names. Gaps are `null`. Min/max are domain hints, sometimes rounded or capped. Inspect **finite samples** over the displayed range, not just the hints. For example:
     
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/references/synthetic-data.md
    @@ -34,2 +34,14 @@
     
    +For a single stationary tone, save the following as `tone-24.json` in the article's `assets/` and generate `tone-24.csv` using the same helper. Change `data.file`, `key`, `mnemonic` and `description` in a copy of the scalar study settings. Use one CSV per stimulus and multiple indicator settings on that same CSV.
    +
    +```json
    +{
    +  "entityKind": "scalar", "generatorKind": "sinusoid", "sampleCount": 1024,
    +  "waveform": { "offsetSamples": 0, "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
    +  "sinusoid": { "minimalValue": 98, "amplitude": 2, "period": 24, "phaseInPi": 0 }
    +}
    +```
    +
    +The generator evaluates $x_t=m+A+A\cos(2\pi t/P+\phi)$, where $m$ is `minimalValue` and $\phi$ is `phaseInPi` times $\pi$. For center 100 and amplitude 2, set the minimum to 98, not 100. The first sample is 102. For amplitude 4 at the same center, use 96. The generated textual formula may omit the offset; verify CSV values rather than copying its label. For multiple tones the center adds the sum of component amplitudes to `minimalValue`.
    +
     For a sweep the local phase **increment** is proportional to $1/P_t$. A linearly increasing period produces a curved frequency trajectory. Do not substitute $\cos(2\pi t/P_t)$ for integrated phase. Compare estimated period against the known schedule at the correct time; if lag-aligning, show or report the original error too. A trailing estimator sees a range of periods, not just the last one.
    Update { move_path: None }: /home/dev/repos/chi/zpano/notes/indicators/shared/skills/indicator-description/templates/description.md
    @@ -1 +1,4 @@
    +Use the Markdown inside the fence as the article skeleton. Links in it resolve from the completed article directory, not from this template.
    +
    +```md
     # [Full indicator name] ([abbreviation])
    @@ -53 +56,2 @@
     [Include only when needed.]
    +```

## Activity

    $ set -eu
        skill=notes/indicators/shared/skills/indicator-description
        /usr/bin/python3 /home/dev/.codex/skills/.system/skill-creator/scripts/quick_validate.py "$skill"
        /usr/bin/python3 - <<'PY'
        import json,re,subprocess
        from pathlib import Path
        root=Path('notes/indicators/shared/skills/indicator-description').resolve()
        files={path for path in root.rglob('*') if path.is_file()}
        seen=set()
        links=0
        queue=[root/'SKILL.md']
        while queue:
            current=queue.pop()
            if current in seen: continue
            assert current in files,current
            seen.add(current)
            text=current.read_text()
            assert text.endswith('\n') and not any(line.rstrip()!=line for line in text.splitlines()),current
            assert not re.search(r'indicator-essay|to[-_]convert/skills|/home/dev/',text),current
            if current.suffix=='.json': json.loads(text)
            if current.suffix!='.md':continue
            assert text.count('```')%2==0,current
            for snippet in re.findall(r'```json\n(.*?)```',text,re.S): json.loads(snippet)
            for script in re.findall(r'```sh\n(.*?)```',text,re.S): subprocess.run(['bash','-n'],input=script,text=True,check=True)
            prose=re.sub(r'```.*?```|`[^`]+`','',text,flags=re.S)
            assert prose.count('$$')%2==0,current
            for link in re.findall(r'\]\(([^)]+)\)',prose):
                target=(current.parent/link).resolve()
                assert target in files, (current,link)
                queue.append(target)
                links+=1
        assert files==seen,files-seen
        print(links,'resolved Markdown links;',len(seen),'files reachable; JSON and shell examples valid')
        status=subprocess.check_output(['git','status','--short','-uall'],text=True).splitlines()
        assert len(status)==len(files) and all(line.startswith('?? notes/indicators/shared/skills/indicator-description/') for line in status),status
        print('No unrelated changes')
        PY
        git diff --check; git status --short
    Skill is valid!
    54 resolved Markdown links; 28 files reachable; JSON and shell examples valid
    No unrelated changes
    ?? notes/indicators/shared/skills/indicator-description/
    ✓ • 154ms

## Activity

    $ ps -u "$(id -u)" -o pid,ppid,etime,stat,comm,args | rg 'cat /home/dev/.codex/skills/.system/skill-creator/SKILL|rg --files --hidden -g AGENTS.md|docker|login' | cut -c1-155 | head -16
          1       0       00:00 Ss   codex           codex-linux-sandbox --sandbox-policy-cwd /home/dev/repos/chi/zpano --command-cwd /home/dev/repos/chi/zpano
          2       1       00:00 S    bash            /bin/bash -c ps -u "$(id -u)" -o pid,ppid,etime,stat,comm,args | rg 'cat /home/dev/.codex/skills/.system/s
          4       2       00:00 S    rg              rg cat /home/dev/.codex/skills/.system/skill-creator/SKILL|rg --files --hidden -g AGENTS.md|docker|login
    ✓ • 0ms

## Assistant

Implemented the new skill in `notes/indicators/shared/skills/indicator-description/SKILL.md`.

**The skill includes 28 files covering:**
- Consistent encyclopedia structure and academic writing style.
- Historical research, mathematical derivations and bounded analogies.
- Reproducible market, parameter, step-response and frequency-response charts.
- APA 7 citations, BibTeX records and publication cover handling.
- Worked examples for moving averages, RSI and autocorrelation periodograms.

**Validation passed:** skill structure, all 54 internal links, scripts, JSON templates, numerical experiments and SVG export with visual inspection.

The skill is self-contained, model-independent and pauses for outline approval by default. The original essay skill remains unchanged.

To use it, simply say:

> Load `notes/indicators/shared/skills/indicator-description/SKILL.md` and prepare a technical description of the Laguerre Filter using `readme/indicators/john-ehlers/laguerre-filter/description.md`.
