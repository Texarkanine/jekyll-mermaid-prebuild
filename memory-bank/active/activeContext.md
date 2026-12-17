# Active Context

## Current Task: PR #71 Review Rework — Liquid Labels, Release Notes, mmdc Floor
**Phase:** QA - COMPLETE (PASS)

## What Was Done
- Wrapped inline figures in a Liquid raw tag, and split every literal `{% endraw %}` inside the SVG.
- Replaced the config migration script in the v1.0.0 release notes with a before/after.
- Documented `mmdc` 11.14.0 as the recommended minimum, in the README and in the SVG architecture doc.
- Verification: 494 RSpec examples, 0 failures, 526/526 lines. RuboCop clean on the changed Ruby files. Mutant on `Generator*` 512/512 kills.
- QA passed with three advisories. None need another build.

## Next Step
- Run `/niko-archive` to archive the whole task.
