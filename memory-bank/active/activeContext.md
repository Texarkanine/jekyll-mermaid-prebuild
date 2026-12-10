# Active Context

## Current Task: Inline SVG Support and v1.0.0 Config and Class Schema
**Phase:** BUILD - IN PROGRESS (units 1–4 of 8 complete)

## What Was Done
- Completed Level 3 implementation plan in `memory-bank/active/tasks.md` covering 6 executable TDD component units (`Configuration`, `MmdcWrapper`, `SvgPostProcessor`, `Generator`, `Processor`, `Hooks`) and 2 prose/policy units (`README.md`, `memory-bank/active/release-notes-v1.0.0.md` with surgical `Psych` migration script).
- Recorded final operator decisions:
  - Hardcoded plugin-namespaced CSS classes (`jmp-diagram`, `jmp-diagram__light`, `jmp-diagram__dark`) and SVG IDs (`jmp-<stem>`), keeping BEM double-underscore naming and nested variant elements inside `<figure class="jmp-diagram">`.
  - Clean breaking v1.0.0 config change (`output_dir` → `output: { mode: file | inline, dir: assets/svg }`) with automatic v1.0.0 cache-busting (`svg_id=jmp` in cache digest).
  - Surgical comment-preserving Ruby migration script drafted for a collapsible section in v1.0.0 release notes; `README.md` documents only the shipping v1.0.0 interface.
- Completed Preflight validation (`PASS WITH ADVISORY` in `memory-bank/active/.preflight-status`) with 5 non-blocking advisories to fold into Build.

## Next Step
- Continue `/niko-build` at unit 2 (`MmdcWrapper` `--svgId`). Fold in the 5 Preflight advisories as their units come up: scoped/unscoped idempotency specs (unit 3), `Dir.chdir(@temp_dir)` in the Hooks integration test (unit 6), release-notes survival before archive (unit 8), blank-line guard in inline figures (unit 4), scoped Mutant runs per subject then one full run at the end.
