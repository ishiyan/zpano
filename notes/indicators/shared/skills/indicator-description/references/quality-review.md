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
