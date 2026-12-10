---
task_id: 58-inline-svg-v1-rework
date: 2026-12-10
complexity_level: 2
---

# Reflection: Inline SVG Rework — Duplicate ID Deduplication, README User Guide, and Devblog Visual Proof

## Summary

The rework eliminated duplicate root/scoped `jmp-*` SVG IDs for repeated byte-identical inline diagrams within one document, rewrote `README.md` into a scannable v1.0.0 user guide, and proved all six `output.mode` × `prefers-color-scheme` combinations on `../devblog` with headless Chromium light/dark screenshots attached to PR #71. All checks passed (491 RSpec examples, 0 RuboCop offenses, 4456/4456 Mutant kills, QA `PASS`).

## Requirements vs Outcome

Every rework goal landed: per-document inline ID deduplication (`<cache_key>-2`, `<cache_key>-3`, …), scannable `README.md` with a complete commented config block up front and proper sections instead of numbered prose essays, updated `release-notes-v1.0.0.md`, and real-site `devblog` verification with light/dark Chromium screenshots in PR #71. QA flagged two minor optional README wording nits (`jmp-<digest>-dark` in `auto` mode and the `7–22%` build-environment attribution) and reminded us to push the rework commits and relocate the release-notes link before merge/archive.

## Plan Accuracy

The three-unit Level 2 plan executed in exact order with no backtracking. Preflight caught three high-value subtleties before build: an equivalent Mutant survivor on `occurrence == 1` (prevented up front by using an `if count` presence check in `render_stem`), the cache-sharing caveat for repeated inline diagrams, and the distinction between per-document vs. per-HTML-page deduplication.

## Build & QA Observations

Unit 1 went red-to-green cleanly and killed all 1075 `Processor` mutations (4456/4456 repo-wide) on the first run. Testing against `../devblog` surfaced one real-world verification detail: `devblog` uses `jekyll-loading-lazy`, so headless Chromium needed to scroll below-the-fold `<img>` figures into view before asserting `complete && naturalWidth > 0`. QA re-ran RSpec, RuboCop, and `Processor` Mutant, verified `../devblog` stayed clean, and passed with non-blocking advisories only.

## Insights

### Technical

- Using `count = seen_keys[key]; if count` instead of `occurrence == 1` avoids an equivalent Mutant survivor (`<= 1`) when occurrence counts always start at 1.
- Real-site visual tests in headless Chromium must account for `loading="lazy"` images (`jekyll-loading-lazy`) by scrolling each figure into view before checking image load metrics.
- Even with `mmdc -I`, Mermaid emits unprefixed non-referenced internal IDs (`L_A_B_0`, `actor0`, `Bob`) inside a single diagram; DOM uniqueness assertions should target `jmp-*` scoped IDs rather than failing on upstream Mermaid's unreferenced internal attributes.

### Process

- Checking `gh pr edit --help` before planning confirmed `gh 2.99.0 --attach` uploads PNG screenshots and rewrites inline markdown references automatically, eliminating manual image hosting for PR proof.
- Keeping a separate `devblog` verification harness under `.scratch/` and building with `--config` + `--destination` proved all 6 combinations on a real blog while keeping `../devblog` clean.

### Million-Dollar Question

If inline delivery and per-document ID uniqueness had been foundational from the start, `Processor` would always have passed a per-document stem allocator into `Generator` (or rewritten the `jmp-<key>` prefix on read inside `inline_conversion`, as Preflight noted, avoiding extra `mmdc` renders for repeated identical diagrams). Given how rarely byte-identical diagrams repeat in one post, delegating `<key>-N` straight to `Generator#generate` keeps zero regex rewriting in the codebase and stays simple.
