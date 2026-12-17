# Progress

Implement inline SVG support alongside a clean v1.0.0 `output:` configuration block (`mode: file | inline`, `dir: assets/svg`), plugin-namespaced CSS wrapper classes (`jmp-diagram`, `jmp-diagram__light`, `jmp-diagram__dark`) and SVG IDs (`jmp-<stem>`), scoped post-processed CSS, full `file | inline` × `light | dark | auto` matrix support, updated README, and a verified surgical config-migration script for v1.0.0 release notes.

**Complexity:** Level 1

## 2026-12-10 - CREATIVE & COMPLEXITY ANALYSIS - COMPLETE

* Work completed
    - Explored PR #58 and 4 architectural/config options in `memory-bank/active/creative/creative-inline-svg.md`
    - Empirically verified `mmdc 11.14.0` `--svgId` scoping across 4 diagram types and Kramdown parsing of inline SVGs
    - Verified Ruby stdlib `Psych.parse` line/column spans for surgical YAML config migration
    - Initialized active memory bank (`projectbrief.md`, `activeContext.md`, `tasks.md`, `progress.md`) and classified task as Level 3
* Decisions made
    - Orthogonal `output: { mode: file | inline, dir: assets/svg }` block paired with `prefers-color-scheme:` supporting all 6 combinations (including `inline` + `auto`)
    - Rename wrapper classes to plugin-namespaced hardcoded `jmp-diagram`, `jmp-diagram__light`, `jmp-diagram__dark` and SVG IDs to `jmp-<stem>` for v1.0.0
    - Keep `README.md` describing only the v1.0.0 interface; provide a surgical, comment-preserving Ruby migration script in a collapsible section of the v1.0.0 release notes
* Insights
    - Without `mmdc -I`, `#my-svg` styles and `url(#...)` defs collide across multiple inline diagrams and break `auto` mode; with `-I`, 100% of `url(#...)` refs and Mermaid `<style>` rules are scoped
    - `Configuration` is currently 174 lines against a RuboCop `Metrics/ClassLength` limit of 200 lines; plan must keep class size cleanly under limit

## 2026-12-10 - PLAN - COMPLETE

* Work completed
    - Completed Level 3 component analysis, TDD test plan, 8-step implementation plan (6 executable TDD units + 2 prose/policy units), challenges/mitigations, and pre-mortem in `memory-bank/active/tasks.md`
    - Updated `memory-bank/active/activeContext.md` with final operator decisions and plan status
* Decisions made
    - Keep BEM double-underscore plugin-namespaced classes (`jmp-diagram`, `jmp-diagram__light`, `jmp-diagram__dark`) nested inside `<figure class="jmp-diagram">`
    - Add `"svg_id=jmp"` to `Processor#digest_string_for_cache` to automatically invalidate stale pre-v1.0 caches on upgrade while sharing cache between `file` and `inline` modes
    - Draft v1.0.0 release notes + verified surgical `Psych` AST config-migration script in `memory-bank/active/release-notes-v1.0.0.md`
* Insights
    - `Configuration` has 109 code lines (well under RuboCop's 200-line `Metrics/ClassLength` limit), giving ample headroom for `parse_output` and `normalize_output_mode`
    - Scoped `#jmp-<stem> foreignObject...` rules work in both standalone `<img>` SVGs and inline HTML SVGs, so cached SVG bytes stay identical across `file` and `inline` modes

## 2026-12-10 - PREFLIGHT - COMPLETE

* Work completed
    - Validated `memory-bank/active/tasks.md` against the codebase (TDD encoding, conventions, dependency impact, conflicts, completeness)
    - Wrote `memory-bank/active/.preflight-status`; first line: `PASS WITH ADVISORY`
* Decisions made
    - No in-phase plan edits required (no TDD step swaps or strikes)
* Insights
    - Advisories: scoped/unscoped idempotency-guard test case, hooks integration spec needs a temp working directory, release-notes draft survives archive only if relocated, guard against blank lines inside inline figures for Kramdown

## 2026-12-10 - BUILD - COMPLETE

* Work completed
    - Shipped units 1–8: `output` config, `mmdc -I`, scoped CSS, `jmp-*` HTML, inline processor delivery, hooks logging and inline lifecycle, README, and verified v1.0.0 release notes with the Psych span-rewrite script
    - Folded in the five preflight advisories, including `Dir.chdir` in the hooks integration spec and the blank-line collapse inside inline figures
    - Real `mmdc` 11.14.0 plus Kramdown on two inline diagrams in light, dark, and auto: 2, 2, and 4 `<svg>` elements, scoped `jmp-` ids, no `my-svg`, and the result parsed as XML
    - `bundle exec rspec`: 482 examples, 0 failures, line coverage 507/507. `bundle exec rubocop`: 26 files, no offenses. `bundle exec mutant run`: 4345/4345 kills, 100% coverage
* Decisions made
    - Dropped the dead Hash guard in `output_dir_specified?`. Inline cache lookups use `Hash#fetch`. Blank-line collapse is `gsub(/\n\s*\n/, "\n")`
    - The 1.0.0 commit needs both `feat!:` and `Release-As: 1.0.0` because `bump-minor-pre-major` is true
    - Archive must copy `memory-bank/active/release-notes-v1.0.0.md` into the archive entry and the release PR body before `active/` is deleted
* Insights
    - File and inline modes share cached SVG bytes. Switching `output.mode` does not change the digest. The `svg_id=jmp` token is what invalidates pre-v1 caches
    - A flow-style `mermaid_prebuild` mapping, tab indentation, or a config that already has both `output` and `output_dir` is left unchanged by the migration script

## 2026-12-10 - QA - COMPLETE

* Work completed
    - Reviewed the build against `tasks.md`, `projectbrief.md`, `creative-inline-svg.md`, and `systemPatterns.md` for KISS, DRY, YAGNI, completeness, regression, integrity, and documentation
    - Re-ran `bundle exec rspec` (482 examples, 0 failures, 507/507 lines) and `bundle exec rubocop` (no offenses); exercised the release-notes migration script on a commented fixture
    - Wrote `memory-bank/active/.qa-validation-status`; first line: `PASS`
* Decisions made
    - No blocking findings; no source edits made during QA
* Insights
    - Advisories only: `"svg_id=jmp"` literal duplicates `Generator::SVG_ID_PREFIX`, `Hooks.output_line` lacks a YARD comment, toggle `<style>` text is repeated across the two figure builders, and one README paragraph is dense

## 2026-12-10 - REFLECT - COMPLETE

* Work completed
    - Wrote `memory-bank/active/reflection/reflection-58-inline-svg-v1.md`
    - Reconciled persistent files: `productContext.md` no longer says every diagram becomes a linked image
* Decisions made
    - Archive must copy the v1.0.0 release-notes draft out of `memory-bank/active/` before that directory is deleted
* Insights
    - The preflight advisories were the user-visible bugs. QA found wording and duplication only
    - `\s` matches newlines, so a repeated `(\n\s*)` group does not collapse more blank lines than `\n\s*\n`
    - `bump-minor-pre-major` keeps `feat!:` on 0.7.0 at 0.8.0; `Release-As: 1.0.0` is what forces the major

## 2026-12-10 - REWORK INITIATED (from Level 3)

* Operator feedback
    - Fix the duplicate DOM `id` issue when two byte-identical Mermaid diagrams appear on the same page in `output.mode: inline` (file mode is unaffected because both figures reference one external `.svg` file; inline mode duplicates `<svg id="jmp-<stem>">` in one document tree — emit a warning or fix unique per-page IDs).
    - Rewrite `README.md` into a crisp, scannable user guide (eliminating long wall-of-text paragraphs like lines 89–93): include a complete, commented config block for quick access and only go into detail on non-obvious behavior; match the documentation style of `../SumMem`, `../ai-rizz`, and `../stockroom` without adding a ProperDocs site.
    - Verify the full `file | inline` × `light | dark | auto` matrix on a real Jekyll site (`../devblog`, specifically `the-load-bearing-pipeline-was-human` and `all-it-took-was-broken-firmware`), capture headless Chromium screenshots under both light and dark `prefers-color-scheme` emulation to prove all combinations work, and revise PR #71's body with that proof.
    - Update `memory-bank/active/release-notes-v1.0.0.md` to reflect the duplicate-ID rework.

## 2026-12-10 - COMPLEXITY ANALYSIS - COMPLETE

* Work completed
    - Classified rework as **Level 2** (Simple Enhancement): scoped to duplicate inline DOM `id` handling, `README.md` user-guide rewrite, `release-notes-v1.0.0.md` update, `../devblog` real-site visual proof via headless Chromium, and PR #71 body revision.
    - Recorded README writing-style constraints from operator: complete commented config block up front, detail only non-obvious topics, sections instead of numbered prose lists (e.g. cross-browser text rendering fixes), `markdown-style.mdc`, `/style-iso-24495` for general prose, `/style-asd-ste100` for step-by-step instructions, and `/architecture-docs` principles where appropriate.
    - Stubbed `memory-bank/active/tasks.md` and updated `memory-bank/active/activeContext.md`.

## 2026-12-10 - PLAN - COMPLETE

* Work completed
    - Wrote Level 2 rework plan in `memory-bank/active/tasks.md` with 3 units: (1) TDD per-page inline SVG ID deduplication in `Processor`, (2) `README.md` user-guide rewrite + `release-notes-v1.0.0.md` update, and (3) `../devblog` 6-combo verification with headless Chromium light/dark screenshots and PR #71 body revision.
    - Verified `mmdc 11.14.0` `-I` scoping with `-2` suffix (zero `jmp-*` overlap), local Puppeteer/Playwright availability, and `gh 2.99.0 --attach`.
    - Updated `memory-bank/active/activeContext.md` to `PLAN - COMPLETE`.
* Decisions made
    - Fix duplicate inline SVG IDs per page via occurrence suffix (`<cache_key>-2`, `<cache_key>-3`, …) in `Processor` (inline mode only) rather than leaving duplicate DOM IDs with a warning; `file` mode and cross-page caching remain unchanged.
    - Convert top-level blocks in forward document order and splice replacements in reverse order so occurrence indices match reading order.

## 2026-12-10 - PREFLIGHT - COMPLETE

* Work completed
    - Checked the Level 2 rework plan in `memory-bank/active/tasks.md` against the code: Processor, Generator, hooks and processor specs, RuboCop limits, and the devblog post paths and mermaid block counts (4 and 3)
    - Wrote `memory-bank/active/.preflight-status`; first line: `PASS WITH ADVISORY`
* Decisions made
    - No in-phase plan edits (no TDD step swap and no strike)
* Insights
    - Each repeated inline diagram triggers a new `mmdc` render and writes a `<key>-N.svg` cache file. This makes README line 237 ("switching `output.mode` does not re-render") false. Radical alternative: rewrite the `jmp-<key>` prefix in the cached SVG so no extra render happens
    - IDs are unique per document's content, not per rendered HTML page. A layout that prints several posts' content in full can still repeat an ID
    - Devblog builds write to devblog's cwd-relative `.jekyll-cache`, which `git status` does not show

## 2026-12-10 - BUILD (REWORK) - COMPLETE

* Work completed
    - Unit 1 (TDD): Added per-document inline SVG ID deduplication (`<cache_key>-2`, `<cache_key>-3`, …) in `Processor#process_content` / `#convert_block` / `#render_stem`, keeping `file` mode and separate documents unsuffixed, and converting in forward order before reverse-splicing.
    - Unit 2: Rewrote `README.md` as a scannable user guide (complete commented config block up front, proper Markdown sections instead of numbered prose lists, zero parentheticals in headings, ISO 24495 + ASD-STE100 + `markdown-style.mdc`) and updated `memory-bank/active/release-notes-v1.0.0.md`.
    - Unit 3: Built `../devblog` across all 6 `file | inline` × `light | dark | auto` combinations, verified HTML/SVG assertions on `the-load-bearing-pipeline-was-human` (4 diagrams) and `all-it-took-was-broken-firmware` (3 diagrams), captured and visually inspected headless Chromium light/dark screenshots, verified real `mmdc` + Kramdown duplicate inline deduplication (`74/74` unique `jmp-*` IDs), restored `../devblog` cleanly, and revised PR #71 with attached screenshot proof.
    - Full verification: `bundle exec rspec` (491 examples, 0 failures, 520/520 lines), `bundle exec rubocop` (26 files, 0 offenses), `bundle exec mutant run` (4456/4456 kills, 0 alive, 100.00% coverage).
* Decisions made
    - Used `if count` presence check in `render_stem` rather than `occurrence == 1`, avoiding the equivalent Mutant survivor (`<= 1`) identified by Preflight.
    - Folded Preflight Advisories #1 and #2 into `README.md` and `release-notes-v1.0.0.md` for exact caching and per-document ID scoping claims.
* Insights
    - `../devblog` uses `jekyll-loading-lazy`, so Chromium verification needed to scroll diagrams into view to trigger lazy `<img>` loading in `file` mode.
    - Switching `../devblog` from `file` to `inline` reused all cached SVGs (45 diagrams converted in 1–2s with zero extra `mmdc` runs) and produced pixel-identical dimensions (`560×271` and `560×262`) across modes.





## 2026-12-10 - QA (REWORK) - COMPLETE (PASS)

* Work completed
    - Reviewed the rework diff (`9aa78d1..304c9d8`) against the plan for KISS, DRY, YAGNI, completeness, regressions, integrity, and documentation.
    - Re-ran the checks independently: RSpec (491 examples, 0 failures, 100% lines), RuboCop (0 offenses), and Mutant on `Processor*` (1075/1075 kills).
    - Wrote `memory-bank/active/.qa-validation-status` (`PASS`) and recorded findings under `## QA Results` in `tasks.md`.
* Decisions made
    - PASS: the implementation is acceptable as-is. Four advisories, none of which needs a Build rerun.
* Insights
    - The 7 rework commits are not pushed yet, but PR #71's body already describes them. Push before Reflect.
    - PR #71 links to the ephemeral `memory-bank/active/release-notes-v1.0.0.md`. Those links will break after archive and merge.

## 2026-12-10 - REFLECT (REWORK) - COMPLETE

* Work completed
    - Wrote `memory-bank/active/reflection/reflection-58-inline-svg-v1-rework.md`
    - Reconciled persistent files: skipped `productContext.md`, `systemPatterns.md`, and `techContext.md` (no facts invalidated and no new system-level contracts; `-N` repeat stems are internal to `Processor`)
* Decisions made
    - Push `feat/inline-svg` so PR #71's diff matches its updated proof body; stop at Reflect terminal node for operator review and `/niko-archive`
* Insights
    - `if count` in `render_stem` avoided an equivalent Mutant survivor (`<= 1`) caught early by Preflight
    - Real-site Chromium checks must scroll lazy-loaded images (`jekyll-loading-lazy`) into view before checking image dimensions

## 2026-12-16 - REWORK INITIATED (from Level 2)

* Operator feedback
    - Accepted the PR #71 review dispositions from this session.
    - Delete the `_config.yml` migration script. Replace it with a two-sentence before/after of `output_dir` → `output.dir`.
    - Wrap inline figures in `{% raw %}...{% endraw %}`, and split a literal `{% endraw %}` inside the SVG. Leave cached SVG bytes and file mode unchanged.
    - Document a recommended minimum of `mmdc` 11.14.0, and qualify the architecture doc's claim about unprefixed `url(#...)` targets. No runtime check and no id rewriter.
    - Dismiss unprefixed unreferenced ids (`actor0` and similar) and non-atomic cache writes.
* Decisions made
    - Current complexity at rework entry is Level 2. Reclassify before build.

## 2026-12-16 - COMPLEXITY ANALYSIS - COMPLETE

* Work completed
    - Classified the PR #71 review rework as Level 1
* Decisions made
    - The only behavior change is a bug fix in `Generator#build_inline_figure_html`. The release-note replacement and the `mmdc` 11.14.0 note are prose. The approach was already chosen, so this skips plan, creative, and preflight.
* Insights
    - A later `/niko` resume must read this Level 1 field, not the Level 2 rework this cycle started from.

## 2026-12-16 - BUILD - COMPLETE

* Work completed
    - Wrapped `Generator#build_inline_figure_html` in `{% raw %}...{% endraw %}`, and split every literal `{% endraw %}` in the SVG
    - Removed the config migration script from `memory-bank/active/release-notes-v1.0.0.md` and replaced it with a before/after
    - Recommended `mmdc` 11.14.0 or newer in `README.md` and qualified the unprefixed-id claim in `docs/architecture/svg-rendering-and-postprocessing.md`
    - 494 RSpec examples, 0 failures, 526/526 lines. RuboCop clean on the changed Ruby files. Mutant `Generator*` 512/512 kills
* Decisions made
    - Emit a literal `{% endraw %}` as `{%` plus the rest of the tag. Liquid still parses `{%` inside `{{ }}` as a tag, so a single output variable cannot carry the whole closer
* Insights
    - One `{% endraw %}` in a spec leaves `String#sub` alive. The spec uses two occurrences so `gsub` is the method that passes

## 2026-12-16 - QA - COMPLETE (PASS)

* Work completed
    - Reviewed commit `01f401d` against the rework plan for KISS, DRY, YAGNI, completeness, regression, integrity, and documentation
    - Re-ran the checks independently: RSpec (494 examples, 0 failures, 526/526 lines), RuboCop (26 files, 0 offenses), Mutant on `Generator*` (512/512 kills)
    - Empirically verified on the project's Liquid 4.0.4 that the naive `{{ '{% endraw %}' }}` escape raises `Liquid::SyntaxError`, confirming the `{{ '{%' }} endraw %}` split is required
    - Wrote `memory-bank/active/.qa-validation-status` (`PASS`) and recorded findings under `## QA Results` in `tasks.md`
* Decisions made
    - PASS: the implementation is acceptable as-is. Three advisories, none needing a Build rerun
* Insights
    - Liquid's tokenizer mis-parses `{%` inside `{{ }}`, so the endraw closer cannot ride in a single output tag; splitting it is minimal, not defensive bloat
    - Liquid consumes the `{% raw %}` wrapper before Kramdown runs, so the post-Liquid bytes Kramdown sees are identical to the output already verified on the real site

## 2026-12-16 - REFLECT - COMPLETE

* Work completed
    - Reflected at Level 3, the highest cycle, over the operator's instruction. `/niko-reflect` on its own would have followed the Level 1 header and found no reflect phase
    - Updated `memory-bank/active/reflection/reflection-58-inline-svg-v1.md` to cover the original build, the duplicate-id rework, and the PR #71 review
    - Opened https://github.com/Texarkanine/.cursor-rules/issues/143 so reflect uses the same highest-cycle rule as archive
* Decisions made
    - The whole task stays Level 3 for reflect and archive. The Level 1 header is the last rework's classification, not the task's level
* Insights
    - Archive was taught that the header can lie. Reflect was not. A Level 1 rework of a Level 3 task currently skips reflect unless the operator names the higher level

