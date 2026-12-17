# Project Brief

## User Story

As a Jekyll site maintainer using `jekyll-mermaid-prebuild`, I want to embed pre-rendered Mermaid SVGs inline in my HTML pages (with clean, predictable interactions with color-scheme settings and plugin-namespaced CSS hooks) so that I can style diagrams with page CSS, enable selectable text and diagram links, and avoid extra SVG file requests without shipping unused files or broken dark-mode behavior.

## Use-Case(s)

### Use-Case 1: Inline SVG with Custom Site CSS

A maintainer enables `output: { mode: inline }` (leaving `prefers-color-scheme.mode` at default `light`) and sets `prefers-color-scheme.background-color.light: transparent`. Each Mermaid block embeds a single scoped `<svg>` inside `<figure class="jmp-diagram">`, copies zero files to `_site`, and lets the site's CSS control colors and theming.

### Use-Case 2: Inline SVG with Built-In Dark or Auto Color Scheme

A maintainer enables `output: { mode: inline }` alongside `prefers-color-scheme.mode: dark` or `auto`. Dark mode embeds one dark-themed inline SVG; `auto` mode embeds both light and dark scoped inline SVGs inside `<figure class="jmp-diagram">` toggled via `@media (prefers-color-scheme: dark)` with zero FOUC and zero `_site` file copies, logging a startup info line noting the dual-SVG embed.

### Use-Case 3: File-Linked SVG Output

A maintainer uses default `output: { mode: file, dir: assets/svg }` (or a custom `output.dir`) with `light`, `dark`, or `auto`. Behavior matches prior linked-image output, now using plugin-namespaced wrapper classes (`jmp-diagram`, `jmp-diagram__light`, `jmp-diagram__dark`) and scoped SVG IDs (`jmp-<stem>`).

### Use-Case 4: Upgrading an Existing `_config.yml` to v1.0.0

An existing user upgrading from `0.7.x` to `1.0.0` runs a surgical, comment-preserving Ruby migration script provided in a collapsible section of the GitHub release notes to rewrite `mermaid_prebuild.output_dir` to `mermaid_prebuild.output.dir` without disturbing comments or formatting.

## Requirements

1. Replace top-level `mermaid_prebuild.output_dir` with a Hash-only `mermaid_prebuild.output` config block containing `mode` (`file` default | `inline`) and `dir` (`assets/svg` default). Validate non-Hash values, unknown `mode` values (warn + default to `:file`), and `output.dir` explicitly set alongside `output.mode: inline` (warn that `dir` is ignored).
2. Keep `prefers-color-scheme` (`mode: light | dark | auto` and `background-color: { light, dark }`) orthogonal to `output` and support the full `file | inline` × `light | dark | auto` matrix cleanly.
3. Pass deterministic plugin-namespaced `--svgId` (`jmp-<stem>`) to `mmdc` via `MmdcWrapper.render` so multiple inline diagrams and dual-variant `auto` SVGs never collide on `#my-svg` styles or `url(#...)` defs.
4. Scope `SvgPostProcessor` injected CSS rules (`OVERFLOW_RULE` and `CENTERING_RULE`) to `#<svg_id>` when an `svg_id` is supplied so inline `<style>` rules do not leak document-wide.
5. Rename wrapper CSS classes from `mermaid-diagram` / `mermaid-diagram__light` / `mermaid-diagram__dark` to plugin-namespaced hardcoded classes `jmp-diagram` / `jmp-diagram__light` / `jmp-diagram__dark` across both file-linked and inline figure markup.
6. Wrap inline SVG(s) in `<figure class="jmp-diagram">...</figure>` (single `<svg>` for `light`/`dark`; `<style>` + `<div class="jmp-diagram__light">...</div>` + `<div class="jmp-diagram__dark">...</div>` for `auto`) and return an empty `svgs` hash from `Processor#convert_block` in `inline` mode so `:post_write` skips copying files to `_site`.
7. Update startup logging in `Hooks.initialize_system` to report `Output mode: inline` (including a clear note when `auto` embeds both light and dark SVGs) instead of `Output directory: ...` when in `inline` mode.
8. Ensure cache digest discipline (`Processor#digest_string_for_cache`) covers all bytes-affecting rendering/post-processing settings so stale pre-v1.0 cache entries cannot leak unscoped `#my-svg` SVGs.
9. Update `README.md` to document only the v1.0.0 shipping interface (no migration/legacy prose in `README.md`), including the CSS-styling inline recipe, `inline` + `auto` HTML weight tradeoff, and DOM trust note.
10. Draft and verify a small, surgical, comment-preserving Ruby migration script (`Psych` AST span rewrite for `output_dir` → `output.dir`) and v1.0.0 release notes (covering breaking config key + CSS class renames) in an ephemeral release-notes draft ready for the GitHub Release / Release Please PR.

## Constraints

1. Strict TDD workflow (`.cursor/rules/shared/always-tdd.mdc`) for all executable behavior; keep RSpec, RuboCop (`Metrics/ClassLength` max 200), and Mutant kill discipline green.
2. `README.md` describes only the shipping v1.0.0 interface — no migration instructions or legacy aliases in code or docs.
3. No new runtime gem dependencies; use Ruby stdlib only (including `psych` for the release-notes migration script).
4. Visual/artifact verification with real `mmdc` and Kramdown on multi-diagram light, dark, and `auto` inline output before completion.

## Acceptance Criteria

1. All 6 combinations of `output.mode` (`file`, `inline`) × `prefers-color-scheme.mode` (`light`, `dark`, `auto`) behave as specified with zero wasted `mmdc` calls and zero `_site` file copies in `inline` mode.
2. Generated SVGs carry `id="jmp-<stem>"` with `#jmp-<stem>`-scoped post-processed CSS rules; emitted HTML uses `jmp-diagram`, `jmp-diagram__light`, and `jmp-diagram__dark`.
3. `Configuration` warns cleanly on non-Hash `output`, invalid `output.mode`, and `output.dir` set alongside `output.mode: inline`.
4. Full RSpec suite, RuboCop, and Mutant pass cleanly with no regressions.
5. `README.md` accurately reflects the v1.0.0 interface, and the verified surgical migration script + v1.0.0 release-notes draft is ready for release.

## Rework

### Feedback & Goals

1. **Duplicate DOM `id` on identical inline diagrams**: Two byte-identical Mermaid diagrams on one page are harmless in `file` mode (both `<img>` tags reference one external `.svg` file), but in `inline` mode both embed `<svg id="jmp-<stem>">` into the same document tree, violating SVG/HTML `id` uniqueness. Rework to fix this issue (at minimum warning, or deduplicating per-page IDs — decide cleanly in planning) and update `memory-bank/active/release-notes-v1.0.0.md` accordingly.
2. **README user-guide polish**: Replace dense wall-of-text paragraphs (such as lines 89–93 under `Output mode`) with clear, scannable prose modeled on `../SumMem`, `../ai-rizz`, and `../stockroom`. Because this repo has no ProperDocs site yet, keep all usage documentation in `README.md` without letting it bloat: put a complete, commented configuration block up front in the Configuration section for quick reference, then detail only non-obvious topics. Use proper Markdown sections instead of numbered prose lists (e.g. under cross-browser text rendering fixes), follow `markdown-style.mdc`, apply `/style-iso-24495` for general README prose, `/style-asd-ste100` for step-by-step instructions, and `/architecture-docs` principles where appropriate.
3. **Real-site visual verification & PR #71 body revision**: Temporarily test this checkout against `../devblog` (focusing on `the-load-bearing-pipeline-was-human` and `all-it-took-was-broken-firmware`), verify all `output.mode` (`file`, `inline`) × `prefers-color-scheme.mode` (`light`, `dark`, `auto`) combinations in headless Chromium under light and dark color-scheme preferences with screenshots, restore `../devblog` cleanly, and revise PR #71's body to include that proof.

## Rework

PR #71 review, accepted 2026-12-16.

### Feedback & Goals

1. **Drop the config migration script.** Remove the Ruby script from `memory-bank/active/release-notes-v1.0.0.md`. Replace that section with at most two sentences and a before/after: `mermaid_prebuild.output_dir` becomes `output.dir`. Say that a config which never set `output_dir` needs no edit. This dismisses the folded-scalar rewrite and the in-place overwrite findings.
2. **Keep inline SVG labels out of Liquid.** Wrap the figure from `Generator#build_inline_figure_html` in `{% raw %}...{% endraw %}`, for the single SVG and for the light/dark pair. If the SVG contains the literal `{% endraw %}`, split that occurrence so it cannot close the wrapper. Leave cached SVG bytes and file-mode HTML unchanged.
3. **Recommend `mmdc` 11.14.0 or newer.** In the user-facing docs, state that older Mermaid leaves sequence, journey, and timeline marker ids (`arrowhead`, `filled-head`, `crosshead`) unprefixed, so inline `auto` or two of those diagrams on one page can attach arrows to the other copy. Qualify the absolute claim in `docs/architecture/svg-rendering-and-postprocessing.md`. No runtime version check, and no descendant-id rewriter.

Dismissed, and not part of this rework: unprefixed unreferenced ids such as `actor0`, and non-atomic cache writes.

