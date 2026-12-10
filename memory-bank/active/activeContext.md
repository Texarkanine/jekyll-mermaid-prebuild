# Active Context

## Current Task: Inline SVG Support and v1.0.0 Config and Class Schema
**Phase:** PREFLIGHT - COMPLETE (PASS WITH ADVISORY)

## What Was Done
- Completed Level 3 implementation plan in `memory-bank/active/tasks.md` covering 6 executable TDD component units (`Configuration`, `MmdcWrapper`, `SvgPostProcessor`, `Generator`, `Processor`, `Hooks`) and 2 prose/policy units (`README.md`, `memory-bank/active/release-notes-v1.0.0.md` with surgical `Psych` migration script).
- Recorded final operator decisions:
  - Hardcoded plugin-namespaced CSS classes (`jmp-diagram`, `jmp-diagram__light`, `jmp-diagram__dark`) and SVG IDs (`jmp-<stem>`), keeping BEM double-underscore naming and nested variant elements inside `<figure class="jmp-diagram">`.
  - Clean breaking v1.0.0 config change (`output_dir` → `output: { mode: file | inline, dir: assets/svg }`) with automatic v1.0.0 cache-busting (`svg_id=jmp` in cache digest).
  - Surgical comment-preserving Ruby migration script drafted for a collapsible section in v1.0.0 release notes; `README.md` documents only the shipping v1.0.0 interface.
- Completed Preflight validation (`PASS WITH ADVISORY` in `memory-bank/active/.preflight-status`) with 5 non-blocking advisories to fold into Build.

## Next Step
- Operator invokes `/niko-build` on `feat/inline-svg` to execute the 8-unit TDD implementation plan, incorporating the 5 Preflight advisories (scoped/unscoped idempotency specs, `Dir.chdir(@temp_dir)` in Hooks integration test, release-notes survival before archive, blank-line guard in inline figures, scoped Mutant runs first).
