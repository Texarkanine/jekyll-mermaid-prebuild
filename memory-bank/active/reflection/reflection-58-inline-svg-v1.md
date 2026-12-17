---
task_id: 58-inline-svg-v1
date: 2026-12-16
complexity_level: 3
---

# Reflection: Inline SVG, v1.0.0 Config, and the PR #71 Review

## Summary

Inline SVG delivery shipped beside file mode, with a breaking `output:` block and `jmp-*` classes and ids. Two reworks followed: per-document id suffixes plus a README rewrite, then a PR #71 review that shields inline figures from Liquid, drops the config migration script, and recommends `mmdc` 11.14.0. QA passed on every cycle.

This reflection is the whole task. The header in `progress.md` says Level 1 because the last rework was classified there. The task's highest cycle is Level 3.

## Requirements vs Outcome

The original ten requirements are in the code, the specs, the README, or the release notes. The duplicate-id limitation that the first plan accepted did not stay accepted. The Level 2 rework numbers repeated inline diagrams inside one document (`<key>`, `<key>-2`, `<key>-3`). File mode and separate documents still share the unsuffixed key.

The Level 2 rework also replaced the README with a scannable guide and proved all six `output.mode` × `prefers-color-scheme` combinations on a real site.

The PR #71 review changed three things the earlier cycles had shipped:

- Inline figure HTML is wrapped in `{% raw %}...{% endraw %}`, and every literal `{% endraw %}` inside the SVG is split. File-mode HTML and cached SVG bytes are unchanged.
- The release notes no longer contain a migration script. They show a before and after of `output_dir` → `output.dir`.
- The README and the SVG architecture doc recommend `mmdc` 11.14.0 or newer, and they say what older Mermaid does with `arrowhead`, `filled-head`, and `crosshead`.

Dismissed review items stayed dismissed: unprefixed unreferenced ids such as `actor0`, and non-atomic cache writes. No descendant-id rewriter was added.

## Plan Accuracy

The first eight-unit sequence held. The named challenges showed up inside the units: Mutant on new guards, REXML fixtures, YAML edge cases, and example length. The surprises were the dead Hash check in `output_dir_specified?`, `Hash#[]` versus `Hash#fetch`, and `\s` already matching newlines.

The Level 2 plan also held, in order. Preflight caught the `occurrence == 1` Mutant survivor, the extra cache file for a repeated inline diagram, and the difference between per-document and per-HTML-page ids. Build used `if count` because of that survivor.

The review rework had no plan phase. The approach was chosen before classification: one raw wrap, a split for the literal endraw tag, a before/after in the release notes, and a version note. The surprise was Liquid itself. A single `{{ '{% endraw %}' }}` raises `Liquid::SyntaxError` on Liquid 4.0.4, because `{%` inside `{{ }}` is still a tag. The closer has to be emitted as `{%` plus the rest of the text.

## Creative Phase Review

Option 3 held. `output:` is how the SVG is delivered. `prefers-color-scheme` is the theme and the background. File and inline share one cache and one post-processed SVG. `mmdc -I jmp-<stem>` removed `my-svg` on real multi-diagram light, dark, and auto HTML. The creative doc still says `mermaid-*`. The plan changed that to `jmp-*` before build, and build followed the plan.

The creative pre-mortem named the duplicate id for a repeated diagram and left it as solvable later. That became the Level 2 rework. It also named unprefixed Mermaid ids (`actor0`, `Bob`, `L_A_B_0`) and checked that nothing referenced them. That stayed true on `mmdc` 11.14.0, and it stayed out of scope.

Two things the creative phase did not flag became the review rework. Splicing SVG markup into the page at `:pre_render` feeds it to Liquid. And the sequence-diagram marker ids `arrowhead`, `filled-head`, and `crosshead` are unprefixed until Mermaid 11.14.0. The creative probe used `mmdc` 11.14.0, where those markers are already prefixed, so the probe could not see the older-CLI failure.

## Build & QA Observations

Each build cycle went red then green. The first suite ended at 482 examples, RuboCop clean, Mutant 4345/4345. The Level 2 suite ended at 491 examples and Mutant 4456/4456. The review suite ended at 494 examples, 526/526 lines, and Mutant on `Generator` 512/512.

The expensive work was mutation coverage, not the design. One `{% endraw %}` in a spec leaves `String#sub` alive. Two occurrences make `gsub` the method that passes. `if count` avoided an equivalent `<= 1` survivor on the id suffix.

QA on the first build found wording and duplication only. The user-visible defects had been preflight advisories: the unscoped CSS substring, the hooks spec writing cache files into the repo, a blank line inside `<figure>`, and release notes that lived only under `memory-bank/active/`. The Level 2 QA passed with advisories. The review QA passed with three advisories: whitespace-control `{%- endraw %}` is not split, the raw wrapper has not had a new devblog build, and the 11.14.0 CLI sentence was taken from the review research.

Devblog proof had one environment fact. `jekyll-loading-lazy` meant headless Chromium had to scroll each `file`-mode image into view before its dimensions were real.

## Cross-Phase Analysis

Preflight on the first build was the cheap catch. QA then had nothing functional to find. The creative class name `mermaid-*` did not become a QA defect because the plan had already replaced it.

The duplicate-id acceptance in the first plan was the gap the Level 2 rework closed. Creative had already named it. Leaving it as accepted was a product choice that did not survive contact with a page that repeats a diagram.

The Liquid bug was absent from creative, plan, and both earlier QAs because every check rendered the figure HTML directly, or looked at screenshots of diagrams whose labels had no `{{ }}`. The failure shows up only when Jekyll runs Liquid on `document.content` after the site `:pre_render` hook. File mode hid it, because the label text never enters that string.

The migration script was the opposite shape. It was specified, built, and then deleted. A one-line key rename accumulated a YAML rewriter, and review found folded scalars and an in-place overwrite. The replacement is two sentences and a before/after. The script's edge cases were real. They were also a reason not to own a config rewriter for one key.

## Insights

### Technical

- Inline HTML written at site `:pre_render` is Liquid input. Jekyll renders Liquid before Markdown. File mode does not put diagram text on that path.
- Liquid 4.0.4 treats `{%` inside `{{ }}` as a tag. A literal `{% endraw %}` cannot be emitted as one output variable. Emit `{%`, then the rest of the tag as text.
- One occurrence of `{% endraw %}` in a spec does not kill a `gsub` → `sub` mutation.
- `\s` matches newlines, so `(\n\s*)+\n` and `\n\s*\n` collapse the same blank lines.
- `Hash#[]` and `Hash#fetch` need a missing key before Mutant can tell them apart.
- `mmdc` 11.14.0 (29 April 2026) is the first CLI release whose Mermaid dependency is `^11.14.0`, which is the Mermaid that prefixes sequence, journey, and timeline marker ids. `mmdc` 11.12.0 depends on `mermaid: ^11.0.2`, so a fresh install of that old CLI can still pull a fixed Mermaid. `mmdc --version` of 11.14.0 or newer is the check that pins the fix.
- Mermaid 11.14.0 still emits unprefixed `actor0` and `Alice` ids. Nothing in the SVG references them.
- This repo's Release Please config sets `bump-minor-pre-major`. A `feat!:` commit from 0.7.0 proposes 0.8.0. The 1.0.0 commit also needs `Release-As: 1.0.0`.
- Real-site Chromium checks must scroll `loading="lazy"` images into view.

### Process

- Preflight advisories on this task were the user-visible bugs. QA found wording.
- A one-key config rename does not need a comment-preserving YAML rewriter. A before/after in the release notes is the whole migration.
- `/niko-archive` uses the highest cycle when a rework lowers the header. `/niko-reflect` still reads the header, and Level 1 has no reflect phase. This reflection was run at Level 3 because the operator said to. That gap is [.cursor-rules#143](https://github.com/Texarkanine/.cursor-rules/issues/143).
- The v1.0.0 release notes live under `memory-bank/active/`. Archive has to carry their text, or the GitHub release loses the before/after.
