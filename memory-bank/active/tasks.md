# Task: Inline SVG Rework — Duplicate ID Deduplication, README User Guide, and Devblog Visual Proof

* Task ID: 58-inline-svg-v1
* Complexity: Level 2
* Type: rework (bug fix and documentation)

Eliminate duplicate DOM `jmp-*` SVG IDs when byte-identical Mermaid diagrams repeat on the same page in `output.mode: inline` by assigning per-page occurrence suffixes (`<cache_key>-2`, `<cache_key>-3`, …) in `Processor` while keeping `file` mode and cross-page caching unchanged; rewrite `README.md` into a concise, scannable user guide (complete commented config block up front, proper Markdown sections instead of dense prose lists, plain language per ISO 24495, step-by-step instructions per ASD-STE100, and architecture-docs principles where appropriate); update `memory-bank/active/release-notes-v1.0.0.md`; verify all 6 `file | inline` × `light | dark | auto` combinations on `../devblog` with headless Chromium light/dark screenshots; and revise PR #71's body with that proof.

## Test Plan (TDD)

### Behaviors to Verify

- **Duplicate identical diagrams on one page in `inline` mode (light/dark)**: Two byte-identical Mermaid blocks in one `Processor#process_content` call with `output_mode: :inline` → first block calls `Generator#generate` with `<cache_key>` and second block calls `Generator#generate` with `"<cache_key>-2"`, producing distinct `jmp-<cache_key>` and `jmp-<cache_key>-2` inline SVGs and returning `{}` for `svgs`.
- **Three identical diagrams on one page in `inline` mode**: Three byte-identical Mermaid blocks in one `Processor#process_content` call with `output_mode: :inline` → blocks use stems `<cache_key>`, `"<cache_key>-2"`, and `"<cache_key>-3"` in document order.
- **Duplicate identical diagrams on one page in `inline` + `auto` mode**: Two byte-identical Mermaid blocks with `output_mode: :inline` and `prefers_color_scheme: :auto` → first block reads `<cache_key>` and `"<cache_key>-dark"`, second block reads `"<cache_key>-2"` and `"<cache_key>-2-dark"`, producing four distinct `jmp-` SVG IDs on the page and returning `{}` for `svgs`.
- **Duplicate identical diagrams on separate pages in `inline` mode**: Two separate `Processor#process_content` calls with the same Mermaid block in `output_mode: :inline` → each page uses the unsuffixed `<cache_key>` (occurrence counter does not leak across pages).
- **Duplicate identical diagrams on one page in `file` mode**: Two byte-identical Mermaid blocks in one `Processor#process_content` call with `output_mode: :file` → both blocks use the same unsuffixed `<cache_key>` (no `-2` suffix), reference the same `/assets/svg/<cache_key>.svg` URL, and return a single-entry `svgs` hash.
- **Direct `Processor#convert_block` call without `seen_keys:`**: `processor.convert_block(block)` in `output_mode: :inline` → defaults cleanly to unsuffixed `<cache_key>` (no `NoMethodError` on nil `seen_keys`).
- **Direct `Processor#convert_block` call with shared `seen_keys:` hash**: Two calls to `processor.convert_block(block, seen_keys: seen)` in `output_mode: :inline` (passing a plain `{}` with no default proc) → first uses `<cache_key>`, second uses `"<cache_key>-2"`; in `output_mode: :file`, both use `<cache_key>` without mutating or suffixing.
- **Forward conversion order with partial generation failure**: Two distinct Mermaid blocks where the first block's `Generator#generate` returns `nil` and the second succeeds → first block remains literal markdown, second block is replaced with figure HTML, string offsets stay intact (`count == 1`).
- **End-to-end `Hooks` lifecycle with duplicate inline diagrams**: Running `Hooks.initialize_system` → `Hooks.process_site` → `Hooks.copy_generated_svgs` on a document containing two byte-identical Mermaid blocks under `output: { mode: inline }` → document receives two `<figure class="jmp-diagram">` elements whose `<svg>` IDs are distinct (`jmp-<key>` and `jmp-<key>-2`), and zero files are created under `_site`.

### Test Infrastructure

- Framework: RSpec (`bundle exec rspec`), RuboCop (`bundle exec rubocop`), Mutant (`bundle exec mutant run`).
- Test location: `spec/jekyll_mermaid_prebuild/`.
- Conventions: `Processor` specs are split across `processor_convert_and_digest_spec.rb` and `processor_process_content_spec.rb`; `Hooks` end-to-end specs live in `hooks_spec.rb`; config doubles use `configuration_processor_attrs` in `spec/support/configuration_helpers.rb`; HTML assertions use REXML helpers in `spec/support/html_fragment_helpers.rb`; Mutant requires 100% kill coverage on every guard and arithmetic boundary.
- New test files: none.

## Implementation Plan

### 1. Per-page inline SVG ID deduplication in `Processor` — executable ✅

- Files: `lib/jekyll-mermaid-prebuild/processor.rb`, `spec/jekyll_mermaid_prebuild/processor_convert_and_digest_spec.rb`, `spec/jekyll_mermaid_prebuild/processor_process_content_spec.rb`, `spec/jekyll_mermaid_prebuild/hooks_spec.rb`

1. Stub tests:
   - In `spec/jekyll_mermaid_prebuild/processor_convert_and_digest_spec.rb`, add empty `it` stubs under `#convert_block` for calling with `seen_keys: {}` twice in `:inline` mode (unsuffixed then `-2`), calling with `seen_keys: {}` twice in `:file` mode (both unsuffixed), and calling without `seen_keys:` in `:inline` mode.
   - In `spec/jekyll_mermaid_prebuild/processor_process_content_spec.rb`, update `"when generation fails for the first block only"` to reflect forward conversion order (`first` fails and stays literal, `second` converts), and add empty `it` stubs under `#process_content` for: two identical blocks in `:inline` (`:light`), three identical blocks in `:inline` (`key`, `key-2`, `key-3`), two identical blocks in `:inline` + `:auto` (`key`/`key-dark` and `key-2`/`key-2-dark`), identical blocks across two separate `process_content` calls in `:inline` (both unsuffixed), and two identical blocks in `:file` mode (both unsuffixed, single `svgs` entry).
   - In `spec/jekyll_mermaid_prebuild/hooks_spec.rb`, add an empty `it` stub inside the inline lifecycle integration context for a document containing two byte-identical Mermaid blocks producing two distinct `jmp-` root SVG IDs and zero `_site` files.
2. Stub interface:
   - Update `Processor#convert_block(block, seen_keys: nil)` signature and YARD comment in `lib/jekyll-mermaid-prebuild/processor.rb`, and add empty private helper stub `render_stem(cache_key, seen_keys)`.
3. Write tests and run red:
   - Implement all assertions in `processor_convert_and_digest_spec.rb`, `processor_process_content_spec.rb`, and `hooks_spec.rb`.
   - Run `bundle exec rspec spec/jekyll_mermaid_prebuild/processor_convert_and_digest_spec.rb spec/jekyll_mermaid_prebuild/processor_process_content_spec.rb spec/jekyll_mermaid_prebuild/hooks_spec.rb` and confirm the new tests fail.
4. Write code and run green:
   - In `Processor#process_content`, initialize `seen_keys = {}`, convert `top_level_blocks` in forward document order passing `seen_keys: seen_keys` into `convert_block`, collect `[block, result]` pairs for non-nil results, and splice replacements into `processed` via `conversions.reverse_each` so string offsets stay valid.
   - In `Processor#convert_block`, compute `stem = render_stem(cache_key, seen_keys)` and pass `stem` to `@generator.generate`, `inline_conversion`, and `@generator.build_svg_url`.
   - Implement private `render_stem(cache_key, seen_keys)` returning `cache_key` unless `@config.output_mode == :inline && seen_keys`, otherwise incrementing `occurrence = seen_keys.fetch(cache_key, 0) + 1`, storing `seen_keys[cache_key] = occurrence`, and returning `occurrence == 1 ? cache_key : "#{cache_key}-#{occurrence}"`.
   - Run `bundle exec rspec`, `bundle exec rubocop`, and `bundle exec mutant run -- 'JekyllMermaidPrebuild::Processor*'` (plus full `bundle exec mutant run`) until 100% green.

### 2. Rewrite `README.md` as a scannable user guide and update `release-notes-v1.0.0.md` — prose/policy ✅

- Files: `README.md`, `memory-bank/active/release-notes-v1.0.0.md`
- No tests: prose/policy artifact

1. Review `README.md` top-to-bottom against `../SumMem/README.md`, `../SumMem/docs/user-guide/`, `../ai-rizz/README.md`, `../ai-rizz/docs/user-guide/`, and `../stockroom/README.md`, plus `.cursor/rules/ai-rizz/markdown-style.mdc`, `/style-iso-24495` (plain language for general prose), `/style-asd-ste100` (Simplified Technical English for step-by-step instructions), and `/architecture-docs` (lead with what is; explain why for Chesterton's fences; inclusion bar).
2. Reorganize `README.md` so all usage documentation fits cleanly in one readable document without bloating:
   - Short, scannable intro, `Why` / `Features`, `Prerequisites`, and `Installation` (crisp ASD-STE100 numbered steps, no parentheticals in headings).
   - `Usage` with a concise fenced example and what the plugin outputs.
   - `Configuration` opening immediately with the **complete, commented configuration block** (all defaults and valid values visible at a glance), followed only by focused sections for non-obvious behavior:
     - `Output Mode` (replacing the lines 89–93 wall of text with short paragraphs, a `file` vs. `inline` comparison, the CSS-theming recipe with `transparent`, inline `auto` weight tradeoff, DOM trust note, and per-page unique `jmp-` IDs).
     - `Color Scheme` (replacing `Color scheme (Mermaid theme)` — no parenthetical in heading — with concise `mode` table, `background-color` / `transparent` notes, and invalid-config fallback).
     - `Text Rendering Fixes` (converting the old 1/2/3 numbered prose list into proper `####` subsections: `Text Centering`, `Overflow Protection`, `Edge Label Padding`).
     - `Emoji Width Compensation` (concise fence explanation: why it exists, when to enable/skip, requirements, multi-line behavior, manual fallback, and example config).
   - Concise `Caching`, `Troubleshooting`, `Development`, and `Contributing` sections.
   - Verify no hard-wrapped prose paragraphs, no clarifying parentheticals in headings, tilde fences for nested Markdown examples, and zero legacy/migration prose (`output_dir` does not appear in `README.md`).
3. Update `memory-bank/active/release-notes-v1.0.0.md` line 5 to replace `"Two identical diagrams on one page share one SVG id. Distinct diagrams do not."` with accurate wording reflecting per-page deduplication (`jmp-<stem>`, `jmp-<stem>-2`, … for repeated identical inline diagrams).

### 3. Real-site verification on `../devblog`, headless Chromium screenshots, and PR #71 body revision — prose/policy ✅

- Files: PR #71 body via `gh pr edit 71`; temporary build/screenshot artifacts in `.scratch/devblog-proof/` (untracked, never committed); temporary edits in `../devblog` restored cleanly before completion
- No tests: prose/policy artifact

1. Confirm `git -C ../devblog --no-pager status --short` is clean before touching `../devblog`.
2. Temporarily point `../devblog/Gemfile` at `gem "jekyll-mermaid-prebuild", path: "/home/mobaxterm/git/jekyll-mermaid-prebuild"` and run `bundle install` in `../devblog`.
3. Write a commented scratch verification script in `.scratch/devblog-proof/` (never committed) that:
   - Builds `../devblog` across all 6 combinations of `output.mode` (`file`, `inline`) × `prefers-color-scheme.mode` (`light`, `dark`, `auto`) using `--config _config.yaml,<override.yaml>` and separate scratch destination directories under `.scratch/devblog-proof/sites/<combo>/` (so `../devblog/_site` stays untouched).
   - Verifies programmatically for each build on `2026/03/21/the-load-bearing-pipeline-was-human.html` and `2026/01/17/all-it-took-was-broken-firmware.html`:
     - Exact `<figure class="jmp-diagram">` counts (4 and 3 respectively), `<svg>` counts (single vs. dual in `auto`), zero `my-svg` occurrences, unique `jmp-*` SVG IDs on each page, and zero files under `_site/assets/svg/` in `inline` mode vs. present SVG files in `file` mode.
   - Serves each built site over a local `127.0.0.1` HTTP server and launches headless Chromium (via Puppeteer from global `@mermaid-js/mermaid-cli` or `uv run --with playwright`) to render the target pages under both `prefers-color-scheme: light` and `prefers-color-scheme: dark` emulation, capturing PNG screenshots to `.scratch/devblog-proof/screenshots/`.
   - Also verifies a test page (or fixture) containing two byte-identical inline diagrams renders with distinct `jmp-<stem>` and `jmp-<stem>-2` root IDs.
4. Visually inspect the captured screenshots using `Read` to confirm diagrams render cleanly with proper light/dark switching, legible text, and no clipping or broken markers.
5. Restore `../devblog/Gemfile` and `../devblog/Gemfile.lock` (`git -C ../devblog --no-pager checkout -- Gemfile Gemfile.lock`) and verify `git -C ../devblog --no-pager status --short` is completely clean.
6. Draft the revised PR #71 body in `.scratch/devblog-proof/pr-body.md` following the project PR template (`Goal`, `What's here`, `How I know it works` with the real `devblog` verification table + embedded light/dark screenshot proof across modes + RSpec/RuboCop/Mutant results, `What changes for a user`, and `Release-As: 1.0.0`), and update PR #71 via `gh pr edit 71 --body-file ... --attach ...` (after pushing the rework commits).

## Technology Validation

No new runtime or test dependencies. Tooling for Step 3 verification was already validated locally:
- Global `@mermaid-js/mermaid-cli` includes Puppeteer + headless Chrome (`~/.cache/puppeteer/chrome/linux-148.0.7778.97/chrome-linux64/chrome`), and `uv run --no-project --with playwright` is also available.
- `gh 2.99.0` supports `gh pr edit 71 --body-file ... --attach <png>#<alt>` to upload screenshots directly into the PR body.
- `mmdc 11.14.0` `-I jmp-11111111` vs. `-I jmp-11111111-2` was probed empirically and confirmed zero overlap across all `jmp-*` root, marker, filter, and CSS IDs.

## Dependencies

- `../devblog` clean git checkout and Bundler environment for Step 3 build verification.
- Local `mmdc` 11.14.0 and headless Chromium for Step 3 rendering and screenshot capture.
- GitHub CLI (`gh`) authenticated for updating PR #71 in Step 3.

## Challenges & Mitigations

- **Existing spec depends on reverse conversion order**: `spec/jekyll_mermaid_prebuild/processor_process_content_spec.rb:520-536` (`"when generation fails for the first block only"`) previously noted that `reverse_each` caused `calls == 1` to fail the second block instead of the first. Switching `process_content` to convert in forward order (for deterministic `1, 2, 3` document-order occurrence suffixes) and splice in reverse order makes that test match its own description; Step 1 updates that test cleanly.
- **Mutant kill coverage on `render_stem` and `process_content`**: Mutant will mutate `output_mode == :inline`, `&& seen_keys`, `fetch(cache_key, 0)`, `+ 1`, and `occurrence == 1`. Step 1 explicitly tests `:file` duplicates, `:inline` 2x and 3x duplicates, `:inline` + `:auto` duplicates, direct `convert_block` with `seen_keys: nil` and `seen_keys: {}`, and separate pages, and runs `bundle exec mutant run` before moving on.
- **Keeping `../devblog` pristine**: Temporary `Gemfile` edits in `../devblog` could leave dirty `Gemfile.lock` or `_site` files if not isolated. Step 3 builds into `.scratch/devblog-proof/sites/` via Jekyll `--destination` and `--config`, checks `git status` before starting, and restores `Gemfile` and `Gemfile.lock` via `git checkout --` immediately after builds complete.
- **Keeps `.scratch/` out of git**: `.scratch/` is not in `.gitignore`. Never run `git add -A` or `git add .`; always stage explicit tracked paths, and never delete `.scratch/` unasked.

## Pre-Mortem

- **Upstream Mermaid unprefixed internal IDs (`L_A_B_0`, `actor0`, `Bob`) appear in DOM validation checks during Step 3**: Our `mmdc 11.14.0` probe showed Mermaid emits unprefixed non-referenced internal IDs even within a single diagram (zero `url(#...)` or `#...` CSS selectors target them). Step 3's programmatic DOM check must assert uniqueness of all `jmp-*` IDs (root `<svg>` and all `url(#...)` targets) rather than failing on upstream Mermaid's unreferenced `actor0`/`L_A_B_0` ids, and we note this honestly if relevant.
- **`../devblog`'s theme (`riggraz/no-style-please`) sets `theme_config.appearance: "light"`**, which means the *page chrome* stays light even when Chromium emulates `prefers-color-scheme: dark`, while `mermaid_prebuild` switches the diagram to its dark variant (`#090909` background). In Step 3 screenshots, verify and note that `prefers-color-scheme: dark` swaps the diagram to the dark SVG (`#090909` background) cleanly (or optionally also check with `theme_config.appearance: "auto"` if `no-style-please` supports it — check during Step 3 so dark screenshots are crystal clear!).
- **PR #71 updated before QA/Reflect commits are pushed**: Updating PR #71's body during Build is fine, and after QA/Reflect (if any follow-up commits happen) ensure the PR body's test/mutant numbers stay accurate after the final push.
- **README rewrite accidentally reintroduces long paragraphs or legacy `output_dir` prose**: Mitigated in Step 2 by reviewing every section against `markdown-style.mdc`, ISO 24495, ASD-STE100, and grepping `README.md` for `output_dir` and long multi-sentence paragraphs before finishing.

## Status

- [x] Initialization complete
- [x] Test planning complete (TDD)
- [x] Implementation plan complete
- [x] Technology validation complete
- [x] Pre-Mortem complete
- [x] Preflight
- [x] Build
- [x] QA

## QA Results

**Result:** PASS (advisories only; the implementation is acceptable as-is)

Independently re-verified: `bundle exec rspec` (491 examples, 0 failures, 520/520 lines), `bundle exec rubocop` (26 files, 0 offenses), `bundle exec mutant run -- 'JekyllMermaidPrebuild::Processor*'` (1075/1075 kills, 100.00%). `git -C ../devblog status --short` is clean, and `.scratch/` is ignored.

- **KISS / DRY / YAGNI: PASS.** `render_stem` is a small private helper next to `inline_conversion`. Converting in document order and splicing in reverse is the simplest correct way to number occurrences. No Generator changes were needed, and nothing speculative was added. The `seen_keys: nil` default is used by the existing direct `convert_block` callers.
- **Completeness: PASS.** Every planned test exists and passes. Preflight Advisory 1 (extra cache files for repeated diagrams) and Advisory 2 (IDs are unique per document, not per HTML page) are both stated accurately in the README Caching and Scoped IDs sections and in the release notes.
- **Regression: PASS.** The `"when generation fails for the first block only"` spec now matches its own description. `file` mode and cross-document caching keep the unsuffixed key; tests check this and also check that `seen_keys` stays empty in `file` mode.
- **Integrity: PASS.** No debug artifacts, placeholders, or magic values. The README matches the code: the figure HTML, `jmp-` scoped rules, the 256-character background limit, the `output` validation warnings, and a config block that lists every key.
- **Advisory 1 (process, act before Reflect): PR #71 body is ahead of the remote branch.** The local `feat/inline-svg` is 7 commits ahead of `origin`, and none of the rework is pushed. Plan Unit 3 step 6 said to update the PR body "after pushing the rework commits". Until the push, the PR body describes per-document deduplication and the rewritten README, but the PR diff contains neither. Push before review or reflection. The test and Mutant numbers in the body match the current HEAD.
- **Advisory 2 (PR body): links to an ephemeral file.** PR #71 links to `memory-bank/active/release-notes-v1.0.0.md` on the `feat/inline-svg` branch. Archive deletes that file and the branch goes away after merge, so the links will break. Before merge, move the migration script into the GitHub Release or Release Please PR, or drop the links.
- **Advisory 3 (README precision, non-blocking).** The Scoped IDs section says every SVG renders with `mmdc -I jmp-<digest>`, but `auto` dark variants use `jmp-<digest>-dark`. The Text Rendering Fixes intro says labels "shift or clip by 7–22%"; the old wording said `<foreignObject>` widths differ by about 7–22% between build environments. Both are small, optional wording fixes.
- **Advisory 4 (for Reflect): `systemPatterns.md` caching paragraph.** It says the 8-character digest is the Generator cache key. In inline mode, repeated diagrams now use `<digest>-N` stems. This only matters inside one subsystem, so it probably does not meet the systemPatterns bar; Reflect should decide.
