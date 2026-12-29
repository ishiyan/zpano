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
