---
task_id: 58-inline-svg-v1
date: 2026-12-10
complexity_level: 3
---

# Reflection: Inline SVG Support and v1.0.0 Config and Class Schema

## Summary

Inline SVG delivery shipped beside the existing file mode, with a breaking `output:` config block, `jmp-*` classes and ids, and a verified config migration script in the v1.0.0 release notes. QA passed with no source changes.

## Requirements vs Outcome

All ten requirements in the project brief are in the code, specs, README, or release notes. Nothing was dropped. The build added no product behavior beyond the plan. Two identical diagrams on one page still share an SVG id; that limitation was accepted in the plan and left as accepted.

## Plan Accuracy

The eight-unit sequence held. No unit had to be reordered. The challenges that were named up front were the ones that showed up: Mutant on new guards, REXML fixture validity, YAML indent and flow-style edges, and example-length limits. The surprises were inside those challenges, not beside them. `output_dir_specified?`'s Hash check was unreachable, `Hash#[]` and `Hash#fetch` were indistinguishable until a missing key was tested, and `\s` already spans newlines so the repeated blank-line group did nothing.

## Creative Phase Review

Option 3, the orthogonal `output:` block, held. File and inline share one cache and one post-processed SVG. `mmdc -I` removed `my-svg` on real multi-diagram light, dark, and auto HTML. The creative doc still says `mermaid-*` class names. The plan replaced those with `jmp-*` before build, and build followed the plan. The "inline plus auto cannot work" premise was already disproved in creative, and the implementation confirmed it.

## Build & QA Observations

Component TDD stayed red-then-green. The full suite ended at 482 examples, RuboCop clean, and Mutant 4345/4345. The expensive loop was mutation coverage on the new branches, not the feature design. QA re-ran RSpec and RuboCop, re-checked the migration script, and reported four non-blocking notes: a duplicated `jmp` literal, a missing YARD comment, a repeated toggle stylesheet, and a dense README paragraph. No functional gap.

## Cross-Phase Analysis

Preflight's advisories were the defects that would have been user-visible. The unscoped-substring guard, the hooks spec writing cache files into the repo, the Kramdown blank line inside `<figure>`, and the release notes living only under `memory-bank/active/` were all named before implementation. Build folded each one in. QA then had nothing functional left to catch. The creative name `mermaid-*` did not cause a QA finding because the plan and active context already recorded `jmp-*` as the decision that wins.

## Insights

### Technical

- A second type check after the caller has already required that type is dead, and Mutant will say so. `parse_output` only asks whether `dir` is present once mode is already `:inline`, which only a Hash can produce.
- In a blank-line collapse, `\s` matches newlines. `(\n\s*)+\n` and `\n\s*\n` do the same work.
- `Hash#[]` and `Hash#fetch` need a missing-key example before Mutant can tell them apart. The lookup now raises `KeyError`.
- This repo's Release Please config sets `bump-minor-pre-major`. A `feat!:` commit from 0.7.0 proposes 0.8.0. The 1.0.0 commit also needs `Release-As: 1.0.0`.

### Process

- On this task the preflight advisories were cheaper than finding the same bugs in QA. The blank-line split and the unscoped CSS substring would have shipped.
- The migration script exists only in `memory-bank/active/release-notes-v1.0.0.md`. Archive deletes that directory. Copy the draft into the archive entry and the release PR body first.
