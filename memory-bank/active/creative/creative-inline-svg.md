# Architecture Decision: Inline SVG Support

## Requirements & Constraints

### Functional Requirements

1. **Inline SVG embedding**: Allow Jekyll site maintainers to embed pre-rendered Mermaid `<svg>` markup directly into rendered page HTML instead of writing external `.svg` files referenced by `<img>` tags (requested in [PR #58](https://github.com/Texarkanine/jekyll-mermaid-prebuild/pull/58)).
2. **Predictable color-scheme interaction**: Eliminating silent overrides or broken combinations between inline delivery and `prefers-color-scheme` (`light`, `dark`, `auto`, and `background-color`).
3. **No wasted work or dead artifacts**: Inline mode must not copy unused `.svg` files into `_site`, and must never run `mmdc` for variants whose output is discarded.
4. **Safe multi-diagram inline HTML**: Multiple inline diagrams on the same page must not collide on SVG IDs, `<style>` rules, or `url(#...)` marker/gradient references, and post-processed CSS must not leak onto unrelated page elements.

### Ranked Quality Attributes

1. **Configuration clarity and predictability** — Every valid configuration produces obvious, working behavior with no silent overrides or dead options.
2. **Correctness of rendered HTML and SVG** — Inline diagrams render cleanly through Kramdown across light/dark themes, multiple diagrams per page, and browser `prefers-color-scheme` toggles.
3. **Consistency with existing patterns** — Follow established Hash-based YAML grouping (`prefers-color-scheme:`, `postprocessing:`), `Configuration` validation/warning semantics, and cache-digest discipline.
4. **Simplicity and maintainability** — Reuse existing `Generator`, `SvgPostProcessor`, and `Processor` pipelines rather than duplicating them for inline vs. file output.

### Technical Constraints & Verified Facts

- **Breaking changes are explicitly acceptable**: The gem is at `v0.7.0`, and the operator confirmed that rearranging `_config.yml` input (including a breaking version bump) is fine if it produces a cleaner interface.
- **Empirical `mmdc` findings (verified with `mmdc 11.14.0` across `flowchart`, `sequenceDiagram`, `classDiagram`, and `stateDiagram-v2` in both default and dark themes)**:
  - `mmdc` emits a single-line `<svg ...>...</svg>` with no XML prolog or `DOCTYPE`.
  - Without `-I` / `--svgId`, every diagram hardcodes `id="my-svg"`, scopes all `<style>` rules to `#my-svg`, and prefixes markers/gradients with `my-svg`. Inlining two diagrams on one page causes `#my-svg` style clobbering and broken `url(#my-svg_...)` references (especially if an earlier diagram is hidden via `display: none` or `<details>`).
  - With `mmdc -I <svg_id>`, `my-svg` disappears completely, 100% of `url(#...)` references are prefixed with `<svg_id>`, and 100% of Mermaid `<style>` rules are scoped to `#<svg_id>`.
  - `mmdc` always emits `background-color: white;` inside the root `<svg style="...">` inline attribute regardless of theme. Because inline `style` beats author stylesheets, `SvgPostProcessor.apply_root_svg_background` remains essential for inline SVGs (especially `transparent`).
  - `SvgPostProcessor::OVERFLOW_RULE` and `CENTERING_RULE` are currently unscoped (`foreignObject{...}` and `foreignObject > div{...}`), which leaks document-wide when an SVG is inlined.
- **Kramdown verification**: Tested real `mmdc` output (including `<style>` containing `>` selectors and `<foreignObject>` HTML) through Kramdown both bare and wrapped in `<figure class="mermaid-diagram">`. Kramdown preserves the SVG and `<style>` contents without escaping `>`.

### Scope Boundaries

- **In scope**: Configuration schema for inline vs. file output, interaction with `prefers-color-scheme` and `background-color`, HTML wrapper structure, SVG ID/CSS scoping, cache key discipline, and `:post_write` copy behavior.
- **Out of scope**: Per-diagram overrides in Markdown fences, arbitrary Mermaid theme enums beyond `:default` / `:dark` (`forest`, `neutral`), and client-side JavaScript theme switchers.

## Components

Inline SVG support spans six existing components with clear boundaries:

```mermaid
flowchart LR
  Config[Configuration] --> Gen[Generator]
  Config --> Proc[Processor]
  Config --> Hooks[Hooks]
  Proc --> Gen
  Gen --> Mmdc[MmdcWrapper]
  Gen --> Post[SvgPostProcessor]
  Proc --> Hooks
```

- **`Configuration`**: Parses `output` delivery settings (`mode`, `dir`) and `prefers-color-scheme` (`mode`, `background-color`), validates values, and logs warnings on invalid or ignored keys (e.g., `output.dir` when `output.mode` is `inline`).
- **`MmdcWrapper`**: Passes `-I <svg_id>` to `mmdc` so each generated SVG has a deterministic, scoped root ID and prefixed `url(#...)` defs.
- **`SvgPostProcessor`**: Applies text centering, overflow protection (scoped to `#<svg_id>` so inline styles never leak page-wide), root `background-color`, and edge-label padding.
- **`Generator`**: Renders cached `.svg` files under `.jekyll-cache/jekyll-mermaid-prebuild/` (unchanged caching model for both modes) and builds `<figure class="mermaid-diagram">` HTML for both file-linked (`<a><img></a>`) and inline (`<svg>`) output, including single-variant and dual-variant `auto` markup.
- **`Processor`**: Computes cache digests (including anything that alters cached SVG bytes), invokes `Generator`, and returns `{ svgs:, html: }` — returning an empty `svgs` hash in `inline` mode so nothing is queued for `_site`.
- **`Hooks`**: Logs the active output mode at `:post_read` (avoiding misleading `Output directory:` logs in `inline` mode) and skips `:post_write` copying naturally when `svgs` is empty.

## Options Evaluated

- **Option 1 — PR #58 flat boolean (`inline_svg: true|false`) with silent override**: Adds `inline_svg` beside `output_dir` and `prefers-color-scheme`, reading the light cached file first in `Processor#convert_block` and ignoring `prefers-color-scheme.mode: auto`. Conflicts with existing reliability patterns because it silently discards dark renders, copies unused SVGs to `_site`, and omits SVG ID scoping.
- **Option 2 — Add `inline` to `prefers-color-scheme.mode` (`light|dark|auto|inline`)**: Reuses the existing `mode` enum so `inline` and `auto` are mutually exclusive by construction. Conflicts with existing configuration semantics because `prefers-color-scheme` is explicitly modeled on CSS color preference, leaving `background-color: { light, dark }` ambiguous, leaving `output_dir` dangling at top level, and making `inline` + `dark` impossible.
- **Option 3 — Orthogonal `output:` block (`mode: file|inline`, `dir:`) + existing `prefers-color-scheme:` with full working matrix**: Separates *how/where SVGs are delivered* (`output:`) from *what theme and background they render with* (`prefers-color-scheme:`), and makes every combination (`file|inline` × `light|dark|auto`) work cleanly with `--svgId` scoping and zero `_site` file copies in inline mode. Aligns directly with the Hash-based grouping already used for `prefers-color-scheme:` and `postprocessing:`.
- **Option 4 — Discriminated top-level `linked:` vs. `inline:` config blocks (`inline` forbids `auto`)**: Splits delivery into mutually exclusive sub-hashes (`linked:` owns `dir` + `prefers-color-scheme`; `inline:` owns `theme` + single `background-color`), forbidding `inline` + `auto`. Conflicts with simplicity and existing `prefers-color-scheme:` conventions while still requiring runtime warnings in YAML when both blocks are written.

## Analysis

| Criterion | Option 1: PR #58 Boolean | Option 2: `pcs.mode: inline` | Option 3: `output:` + `prefers-color-scheme:` | Option 4: Split `linked:` / `inline:` |
|-----------|--------------------------|------------------------------|-----------------------------------------------|---------------------------------------|
| Config clarity & predictability | Poor — silent `auto` override, dead `output_dir`, copies unused files | Poor — category mismatch (`inline` is not a color scheme), ambiguous `background-color` slots, dead `output_dir` | High — one domain per block (`output` vs. `prefers-color-scheme`), `dir` scoped inside `output:`, every combination works | Medium — avoids `inline`+`auto`, but deeply nested, duplicates theme/background keys, and YAML still permits specifying both blocks |
| Support for user personas | Breaks `auto` users; forgets `transparent`/copy cleanup for CSS customizers | Serves light CSS customizers only; blocks dark-site inline users and zero-CSS `auto` inline users | Serves all personas: CSS customizers use default `mode: light` + `transparent`, dark sites use `mode: dark`, zero-CSS sites use `mode: auto` | Serves light/dark inline users; artificially blocks `inline` + `auto` |
| Simplicity | Low code, high bug count | Low code, awkward special cases for `background-color` | Medium — reuses existing `generate_auto`, `build_figure_html`, and `SvgPostProcessor` cleanly | Medium-High — two separate schema shapes and parsing paths |
| Maintainability | Poor — hidden precedence bugs | Medium — conflated enum makes future delivery or theme options harder | High — orthogonal axes extend cleanly (e.g., future Mermaid themes or output flags) | Medium — duplicated schema surface to test and document |
| Breaking-change scope | None | None | Small — `output_dir` moves to `output.dir` (`prefers-color-scheme:` unchanged) | Large — moves both `output_dir` and `prefers-color-scheme:` |
| Risk & reversibility | High — ships broken `auto` contract | High — hard to untangle `inline` from `prefers-color-scheme` later | Low — clean boundaries, reversible before `1.0` | Medium — over-structured schema is hard to flatten later |

### Key Insights

- **The premise that `inline` + `auto` cannot work is empirically false**: The original concern behind Option 2 was that an inlined SVG cannot swap content for `prefers-color-scheme: dark`, so `inline` + `auto` would be a broken combination users shouldn't be allowed to choose. Testing `mmdc -I <svg_id>` proved that two scoped inline SVGs inside `<figure class="mermaid-diagram">` with the exact same `@media (prefers-color-scheme: dark)` CSS toggle used by linked `auto` mode work cleanly without style or `url(#...)` collisions.
- **Not every inline user wants to hand-write Mermaid dark-mode CSS**: Some users inline SVGs specifically to restyle them with site CSS (like the PR #58 author — who gets a single SVG by leaving `prefers-color-scheme.mode` at its default `light` and setting `background-color: { light: transparent }`). Others inline SVGs for selectable/searchable text, clickable Mermaid `click` links, accessibility, or zero extra HTTP requests — and still want `dark` or `auto` themes out of the box.
- **`background-color` is still load-bearing in inline mode**: Because `mmdc` injects `background-color: white;` as an inline `style` attribute on `<svg>`, `prefers-color-scheme.background-color` remains directly useful in inline mode (most notably `transparent`, which lets page or `.mermaid-diagram` CSS control the background without `!important`). Keeping the same defaults (`white` / `black`) across `file` and `inline` avoids hidden cross-option surprises when switching `output.mode`.
- **`output_dir` belongs inside `output:`**: Nesting `dir` under `output:` alongside `mode: file | inline` makes the relationship obvious in `_config.yml`, mirrors the Hash-only `prefers-color-scheme:` and `postprocessing:` groups, and gives `Configuration` a natural place to warn when `output.dir` is set with `output.mode: inline`.

## Decision

### Choice Pre-Mortem

- **Inline `auto` HTML weight or unexpected dual DOM**: If a site already uses `prefers-color-scheme.mode: auto` and switches `output.mode: inline`, each diagram embeds two full SVGs (~25–50 KB combined per diagram) in the page HTML instead of one. *Status: Checked (technical correctness verified with `mmdc 11.14.0`; remaining tradeoff is product preference — whether to ship dual inline SVGs for `auto` or reject `inline` + `auto` with a warning. Easily adjusted before implementation without changing the `output:` schema).*
- **Identical diagram repeated twice on the same page**: Because `--svgId` derived from the content digest (`mermaid-<stem>`) is deterministic per unique diagram, pasting the exact same Mermaid block twice in one Markdown file would produce two elements with the same `id` on that page. *Status: Checked — solvable at inline-insertion time in `Processor#process_content` by deduplicating repeated IDs per document, or accepting content-keyed IDs when diagrams are distinct.*
- **Mermaid's unprefixed internal element IDs (`actor0`, `Bob`, `L_A_B_0`, `edge0`)**: Even with `mmdc -I`, Mermaid leaves some non-`url()` element IDs unprefixed, so two sequence diagrams with the same actors (or dual `auto` copies) produce duplicate non-referenced `id` attributes. *Status: Checked via `mmdc 11.14.0` probe — zero `url(#...)` references and zero CSS selectors target those unprefixed IDs, so browser rendering is unaffected; still worth noting in docs and visual browser checks.*

**Selected**: Option 3 — Orthogonal `output:` block (`mode: file | inline`, `dir: assets/svg`) paired with existing `prefers-color-scheme:` (`mode: light | dark | auto`, `background-color: { light, dark }`), supporting the full delivery × color-scheme matrix.

**Rationale**: Option 3 eliminates every defect in PR #58 (silent `auto` override, wasted `mmdc` runs, unused `_site` copies, `#my-svg` collisions, unscoped CSS leakage) without introducing the category error, `background-color` ambiguity, and `inline` + `dark` lockout of Option 2 or the over-nested schema duplication of Option 4. Every configuration combination has clear, working semantics, and `output:` matches the codebase's established Hash-only config group style (`prefers-color-scheme:`, `postprocessing:`).

**Tradeoff**: Moving `output_dir` to `output.dir` is a breaking config change for users who customized `output_dir` (explicitly accepted by the operator), and `inline` + `auto` trades larger HTML payloads (~2× inline SVG bytes per diagram) for zero-CSS automatic light/dark switching.

## Implementation Notes

### Proposed `_config.yml` Shape

```yaml
mermaid_prebuild:
  enabled: true
  output:
    mode: file             # file (default) | inline
    dir: assets/svg        # default: assets/svg; only applies when mode: file
  prefers-color-scheme:
    mode: light            # light (default) | dark | auto
    background-color:
      light: white         # default: white (use `transparent` to inherit page/figure background)
      dark: black          # default: black
  postprocessing:
    text_centering: true
    overflow_protection: true
    edge_label_padding: 0
    emoji_width_compensation: {}
```

### Component Boundaries & Changes

- **`Configuration`**:
  - Replace top-level `output_dir` parsing with `parse_output(config["output"])` (Hash-only, mirroring `parse_prefers_color_scheme`): exposes `output_mode` (`:file` or `:inline`, default `:file`) and `output_dir` (default `"assets/svg"`).
  - Warn if `output` is non-Hash, if `output.mode` is unknown (fall back to `:file`), if `output.dir` is explicitly set when `output.mode` is `:inline`, or if the removed top-level `output_dir` key is present (helpful migration warning if desired, or clean break — decide in plan phase).
- **`MmdcWrapper`**:
  - Add optional `svg_id:` keyword to `MmdcWrapper.render(mermaid_source, output_path, theme: :default, svg_id: nil)` passing `["-I", svg_id]` when provided.
- **`SvgPostProcessor`**:
  - Scope injected CSS rules (`OVERFLOW_RULE`, `CENTERING_RULE`) to `#<svg_id>` when an `svg_id` is supplied (e.g., `##{svg_id} foreignObject{overflow:visible;}` and `##{svg_id} foreignObject > div{display:block !important;text-align:center;}`), preventing document-wide CSS leakage when inlined while remaining valid in standalone `.svg` files.
- **`Generator`**:
  - Pass deterministic `svg_id: "mermaid-#{stem}"` to `MmdcWrapper.render` and `SvgPostProcessor` (so light gets `mermaid-<key>` and dark gets `mermaid-<key>-dark`).
  - Add `build_inline_figure_html(light_svg, dark_svg: nil)` (or unify into `build_figure_html`) wrapping inline SVG(s) in `<figure class="mermaid-diagram">...</figure>` — single `<svg>` for `light`/`dark`, and `<style>` + `<div class="mermaid-diagram__light">...</div><div class="mermaid-diagram__dark">...</div>` for `auto`.
- **`Processor`**:
  - Include `svg_id` / scoping-affecting parameters in `digest_string_for_cache` if cached SVG bytes change between modes (note: if `mermaid-#{stem}` and scoped post-processing CSS are used unconditionally for both `file` and `inline`, the cached `.svg` bytes are identical across `file` and `inline` — switching modes requires zero re-rendering!).
  - In `convert_block`, when `output_mode == :inline`, read the cached SVG file(s), build inline figure HTML, and return `{ svgs: {}, html: html }` so no files are copied to `_site`.
  - Consider per-document deduplication in `process_content` if the exact same diagram appears twice on one page in `inline` mode.
- **`Hooks`**:
  - In `initialize_system`, log `Output mode: inline` when inline, or `Output directory: #{config.output_dir}` when file mode.
  - `copy_generated_svgs` already no-ops cleanly when `svgs` is empty.
- **Documentation & Security Note**:
  - Document `output.mode` (`file` / `inline`), `output.dir`, the recommended CSS-theming recipe (`output.mode: inline` + `prefers-color-scheme.mode: light` + `background-color.light: transparent`), the HTML payload tradeoff of `inline` + `auto`, and note that `inline` embeds rendered SVG markup directly into the page DOM (same trust model as author-supplied HTML).
  - Verify visually in a real browser during implementation (light, dark, `auto`, multi-diagram page, and CSS background override).

### Open Confirmation Points for Plan Phase

1. Confirm `inline` + `auto` dual-SVG support vs. warning/rejecting `inline` + `auto` if 2× inline HTML size is unwanted.
2. Confirm whether `output_dir` → `output.dir` breaking move is preferred (recommended) or keeping top-level `output_dir` alongside a new `output_mode` key.
3. Confirm whether inline `<svg>` should be wrapped in `<figure class="mermaid-diagram">` (recommended for consistent styling hook and `auto` structure) vs. bare `<svg>`.
