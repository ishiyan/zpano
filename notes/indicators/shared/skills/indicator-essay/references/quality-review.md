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
