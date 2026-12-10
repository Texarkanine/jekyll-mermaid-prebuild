# Active Context

## Current Task: Inline SVG Rework — Duplicate ID Deduplication, README User Guide, and Devblog Visual Proof
**Phase:** PREFLIGHT - COMPLETE (PASS WITH ADVISORY)

## What Was Done
- Completed Level 2 planning in `memory-bank/active/tasks.md` across 3 units:
  1. Executable TDD unit: Per-page inline SVG ID deduplication (`<cache_key>-2`, `<cache_key>-3`, …) in `Processor#process_content` and `#convert_block` (with `file` mode and cross-page caching untouched, and forward conversion + reverse splicing).
  2. Prose/policy unit: `README.md` rewrite into a scannable user guide (complete commented config block up front, proper Markdown sections instead of numbered prose lists, ISO 24495 + ASD-STE100 + `markdown-style.mdc` + `/architecture-docs` principles) and `memory-bank/active/release-notes-v1.0.0.md` update.
  3. Prose/policy verification unit: Real-site verification on `../devblog` across all 6 `file | inline` × `light | dark | auto` combinations with headless Chromium light/dark screenshots, clean `../devblog` restore, and PR #71 body update via `gh pr edit 71 --attach`.
- Empirically verified `mmdc 11.14.0` `-I jmp-11111111` vs. `-I jmp-11111111-2` (zero `jmp-*` ID overlap), global Puppeteer / `uv` Playwright availability, and `gh 2.99.0` `--attach`.

## Next Step
- Save work before Preflight and spawn the Level 2 Preflight subagent (`/niko-preflight`).
