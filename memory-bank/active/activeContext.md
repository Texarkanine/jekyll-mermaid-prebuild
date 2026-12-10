# Active Context

## Current Task: Inline SVG Rework — Duplicate ID Deduplication, README User Guide, and Devblog Visual Proof
**Phase:** QA - COMPLETE (PASS)

## What Was Done
- **Unit 1 (executable TDD)**: Added per-document inline SVG ID deduplication in `/home/mobaxterm/git/jekyll-mermaid-prebuild/lib/jekyll-mermaid-prebuild/processor.rb` (`Processor#process_content` converts in forward document order with a per-document `seen_keys` hash and splices in reverse order; `Processor#convert_block(block, seen_keys: nil)` delegates stem selection to private `render_stem`). First occurrence keeps `<cache_key>` (sharing cache with `file` mode), and 2nd+ identical inline occurrences in the same document use `<cache_key>-2`, `<cache_key>-3`, … (`file` mode and separate documents remain unsuffixed). Added tests in:
  - `/home/mobaxterm/git/jekyll-mermaid-prebuild/spec/jekyll_mermaid_prebuild/processor_convert_and_digest_spec.rb`
  - `/home/mobaxterm/git/jekyll-mermaid-prebuild/spec/jekyll_mermaid_prebuild/processor_process_content_spec.rb`
  - `/home/mobaxterm/git/jekyll-mermaid-prebuild/spec/jekyll_mermaid_prebuild/hooks_spec.rb`
- **Unit 2 (prose/policy)**: Rewrote `/home/mobaxterm/git/jekyll-mermaid-prebuild/README.md` into a concise, scannable user guide (complete commented config block up front, proper Markdown sections instead of numbered prose lists, zero parentheticals in headings, ISO 24495 general prose, ASD-STE100 step-by-step instructions, accurate per-document ID and caching notes, zero legacy/migration prose) and updated `/home/mobaxterm/git/jekyll-mermaid-prebuild/memory-bank/active/release-notes-v1.0.0.md`.
- **Unit 3 (real-site visual proof + PR #71)**: Verified all 6 `file | inline` × `light | dark | auto` combinations against `../devblog` (`the-load-bearing-pipeline-was-human` and `all-it-took-was-broken-firmware`), captured and visually inspected headless Chromium screenshots under light and dark `prefers-color-scheme` emulation, verified real `mmdc` + Kramdown duplicate inline deduplication (`4` distinct root IDs, `74/74` unique `jmp-*` IDs), restored `../devblog` to clean git state, and updated PR #71 with the verification matrix and attached screenshots.
- **Verification**: `bundle exec rspec` (491 examples, 0 failures, 520/520 lines), `bundle exec rubocop` (26 files, 0 offenses), `bundle exec mutant run` (4456/4456 kills, 0 alive, 100.00% coverage).

## Key Implementation Decisions
- Implemented `render_stem` using `count = seen_keys[cache_key]; if count ... else ... end` instead of an integer comparison (`occurrence == 1`), avoiding an equivalent Mutant survivor (`<= 1`) flagged by Preflight Advisory #6.
- Incorporated Preflight Advisories #1 and #2 into `README.md` and `release-notes-v1.0.0.md` (explicitly noting per-document deduplication scope and separate `-2`/`-3` cache entries for repeated inline diagrams).

## Deviations
- None — built to plan (with Preflight advisories folded in cleanly).

## Next Step
- Save work before QA and spawn the Level 2 QA subagent (`/niko-qa`).
