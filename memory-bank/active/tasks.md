# Task: Inline SVG Support and v1.0.0 Config and Class Schema

* Task ID: 58-inline-svg-v1
* Complexity: Level 3
* Type: feature (breaking v1.0.0)

Add inline SVG output support (`output.mode: inline`) alongside a structured `output:` configuration block (`mode: file | inline`, `dir: assets/svg`), orthogonal to `prefers-color-scheme:` (`light | dark | auto` and `background-color`), supporting all six delivery × color-scheme combinations with scoped `mmdc --svgId` identifiers (`jmp-<stem>`), scoped post-processed CSS, plugin-namespaced wrapper classes (`jmp-diagram`, `jmp-diagram__light`, `jmp-diagram__dark`), updated v1.0.0 README documentation, and a verified surgical comment-preserving YAML migration script for the v1.0.0 release notes.

## Pinned Info

### Target Configuration Schema

Canonical v1.0.0 `_config.yml` surface for `mermaid_prebuild` — pinned as the north star for `Configuration`, specs, `README.md`, and the release-notes migration script.

```yaml
mermaid_prebuild:
  enabled: true                  # default: true
  output:
    mode: file                   # file (default) | inline
    dir: assets/svg              # default: assets/svg; only applies when mode: file (warns if set with inline)
  prefers-color-scheme:
    mode: light                  # light (default) | dark | auto
    background-color:
      light: white               # default: white (use `transparent` to inherit page/figure background)
      dark: black                # default: black
  postprocessing:
    text_centering: true         # default: true
    overflow_protection: true    # default: true
    edge_label_padding: 0        # default: 0 (off)
    emoji_width_compensation: {} # optional map of diagram type => boolean
```

### Delivery and Color-Scheme Architecture

Shows how `Configuration` separates delivery (`output`) from theming (`prefers-color-scheme`) and how `Processor`, `Generator`, `MmdcWrapper`, `SvgPostProcessor`, and `Hooks` collaborate across both `file` and `inline` output modes.

```mermaid
flowchart LR
  Config[Configuration<br>output + prefers-color-scheme] --> Proc[Processor<br>digest + convert_block]
  Config --> Gen[Generator<br>cache + HTML builders]
  Config --> Hooks[Hooks<br>startup log + post_write copy]
  Proc --> Gen
  Gen --> Mmdc[MmdcWrapper<br>mmdc -I jmp-stem]
  Gen --> Post[SvgPostProcessor<br>scoped CSS + root bg]
  Proc -->|"file: paths / inline: empty"| Hooks
```

## Component Analysis

### Affected Components

- **`Configuration`** (`lib/jekyll-mermaid-prebuild/configuration.rb`): Parses `mermaid_prebuild` site config → replace top-level `output_dir` with Hash-only `output:` (`mode: file | inline`, `dir: assets/svg`), expose `output_mode`, warn on non-Hash `output`, invalid `output.mode`, and `output.dir` explicitly set with `output.mode: inline`.
- **`MmdcWrapper`** (`lib/jekyll-mermaid-prebuild/mmdc_wrapper.rb`): Shells out to `mmdc` → accept optional `svg_id:` keyword on `.render` and append `["-I", svg_id]` when non-empty.
- **`SvgPostProcessor`** (`lib/jekyll-mermaid-prebuild/svg_post_processor.rb`): Rewrites rendered SVG styles and widths → accept optional `svg_id:` keyword on `.ensure_text_centering` and `.ensure_foreignobject_overflow` to scope injected rules to `#<svg_id>` so inline styles never leak page-wide.
- **`Generator`** (`lib/jekyll-mermaid-prebuild/generator.rb`): Renders cached SVGs and builds figure HTML → pass deterministic `svg_id: "jmp-#{stem}"` to `MmdcWrapper.render` and `SvgPostProcessor`; rename figure/variant classes in `build_figure_html` to `jmp-diagram`, `jmp-diagram__light`, `jmp-diagram__dark`; add `build_inline_figure_html(svg_markup, dark_svg_markup: nil)` for single and `auto` inline figures.
- **`Processor`** (`lib/jekyll-mermaid-prebuild/processor.rb`): Parses Markdown fences, builds cache keys, and replaces blocks → add `"svg_id=jmp"` token to `digest_string_for_cache` to bust stale pre-v1.0 caches automatically; branch `convert_block` on `@config.output_mode == :inline` to read cached SVG(s), call `build_inline_figure_html`, and return `{ svgs: {}, html: html }`.
- **`Hooks`** (`lib/jekyll-mermaid-prebuild/hooks.rb`): Wires Jekyll `:post_read`, `:pre_render`, `:post_write` lifecycle → log `Output mode: inline` (with dual-SVG note when `prefers_color_scheme == :auto`) instead of `Output directory:` in `:post_read` when inline; `:post_write` skips file copying naturally when `svgs` is empty.
- **Test Support Helpers** (`spec/support/configuration_helpers.rb`, `spec/support/html_fragment_helpers.rb`): Shared config double defaults and REXML HTML matchers → add `output_mode` default, update `mermaid_figures` XPath to `jmp-diagram`, and add inline figure/SVG REXML helpers.
- **Documentation & Release Notes** (`README.md`, `memory-bank/active/release-notes-v1.0.0.md`): Public docs and v1.0.0 release notes draft → update `README.md` for v1.0.0 shipping interface only; draft v1.0.0 release notes with a verified surgical `Psych`-based Ruby config-migration script.

### Cross-Module Dependencies

- `Configuration` → `Generator`, `Processor`, `Hooks`: All three read `output_mode` (`:file` or `:inline`) and `output_dir`; `Hooks` also reads `prefers_color_scheme` for the inline-auto startup log.
- `Processor` → `Generator`: `Processor#convert_block` calls `Generator#generate`, `Generator#build_svg_url` + `Generator#build_figure_html` (`:file` mode), or `File.read` + `Generator#build_inline_figure_html` (`:inline` mode).
- `Generator` → `MmdcWrapper` & `SvgPostProcessor`: `Generator` computes `svg_id = "jmp-#{stem}"` and passes the same `svg_id:` to both `MmdcWrapper.render` and `SvgPostProcessor` so rendered root IDs and post-processed CSS selectors match.
- `Processor` → `Hooks`: `Processor#process_content` returns `svgs_to_copy` (`{}` in inline mode), which `Hooks.process_site` merges into `site.data["mermaid_prebuild_svgs"]` and `Hooks.copy_generated_svgs` copies in `:post_write`.

### Boundary Changes

- **Breaking `_config.yml` schema**: Top-level `mermaid_prebuild.output_dir` is replaced by `mermaid_prebuild.output: { mode: file | inline, dir: assets/svg }` (clean break for v1.0.0; no legacy alias in code or README).
- **Breaking HTML CSS classes**: Emitted figure/variant classes change from `mermaid-diagram`, `mermaid-diagram__light`, `mermaid-diagram__dark` to `jmp-diagram`, `jmp-diagram__light`, `jmp-diagram__dark`.
- **Internal Ruby interfaces**:
  - `Configuration#output_mode` reader added (`:file` / `:inline`).
  - `MmdcWrapper.render(..., svg_id: nil)` keyword parameter added.
  - `SvgPostProcessor.ensure_text_centering(svg, svg_id: nil)` and `.ensure_foreignobject_overflow(svg, svg_id: nil)` keyword parameters added.
  - `Generator#build_inline_figure_html(svg_markup, dark_svg_markup: nil)` method added.

### Invariants and Constraints

- Must preserve shared-state DI via `site.data` and stateless `def self.` utility modules (`memory-bank/systemPatterns.md`).
- Must preserve content-based caching in `.jekyll-cache/jekyll-mermaid-prebuild/` across both `file` and `inline` modes (switching `output.mode` reuses the same cached SVG files).
- Must never run `mmdc` for unused variants and must never copy `.svg` files to `_site` in `inline` mode.
- Must scope all Mermaid and post-processed CSS rules and `url(#...)` refs to `#jmp-<stem>` so multi-diagram pages and dual-SVG `auto` figures never collide or leak styles.
- Must keep `README.md` describing only the shipping v1.0.0 interface (migration script belongs exclusively in release notes).
- Must keep RuboCop (`Metrics/ClassLength` max 200), RSpec, and Mutant kill discipline green with zero new runtime dependencies.

## Open Questions

- [x] Config schema and delivery × color-scheme interaction for inline SVG → Resolved: Orthogonal `output: { mode: file | inline, dir: assets/svg }` paired with `prefers-color-scheme:`, full matrix supported via `--svgId` scoping and zero `_site` copies (see `memory-bank/active/creative/creative-inline-svg.md`).
- [x] CSS class naming for emitted figures → Resolved by operator: Keep hardcoded (no configurable override) and rename to plugin-namespaced `jmp-diagram`, `jmp-diagram__light`, `jmp-diagram__dark` for v1.0.0.
- [x] Migration path for `output_dir` → Resolved by operator: No legacy alias or README migration prose; provide a surgical, comment-preserving Ruby script in a collapsible section of the v1.0.0 release notes.

## Test Plan

### Behaviors to Verify

- **Configuration**:
  - Omitted `output:` → `output_mode == :file`, `output_dir == "assets/svg"`, no warning.
  - `output: { "mode" => "inline" }` → `output_mode == :inline`, `output_dir == "assets/svg"`, no warning.
  - `output: { "mode" => "file", "dir" => "/images/diagrams/" }` → `output_mode == :file`, `output_dir == "images/diagrams"`, no warning.
  - `output:` with symbol keys (`{ mode: "inline" }`, `{ dir: "custom" }`) and `Hash` subclass → parsed identically to string keys; string key takes precedence over symbol key.
  - `output: { "mode" => " INLINE " }` (case/whitespace) or custom object responding to `to_s` → normalized to `:inline` without warning; blank/nil mode → defaults to `:file` without warning.
  - Non-Hash `output:` (e.g., `"inline"`) → warns with `expected a Hash`, defaults to `:file` and `"assets/svg"`.
  - Unknown `output.mode` (e.g., `"embed"`) → warns with `Invalid output mode "embed"; using file`, defaults to `:file`.
  - `output: { "mode" => "inline", "dir" => "custom/dir" }` (or `dir: ""`) → warns that `output.dir` is ignored when `output.mode` is `inline`, still returns `:inline`.
  - Removed top-level `output_dir: "custom"` (without `output:`) → ignored (not read); `output_dir` stays `"assets/svg"`.
- **MmdcWrapper**:
  - `MmdcWrapper.render(src, out, theme: :default, svg_id: "jmp-abc12345")` → invokes `mmdc` with `"-I", "jmp-abc12345"`.
  - `MmdcWrapper.render(src, out, theme: :dark, svg_id: "jmp-abc12345-dark")` → invokes `mmdc` with `"-t", "dark", "-I", "jmp-abc12345-dark"`.
  - `MmdcWrapper.render(src, out, svg_id: nil)` or `svg_id: ""` → omits `"-I"` flag.
- **SvgPostProcessor**:
  - `ensure_foreignobject_overflow(svg, svg_id: "jmp-abc")` → injects `#jmp-abc foreignObject{overflow:visible;}` inside `<style>`, idempotent on repeated calls with same `svg_id`.
  - `ensure_text_centering(svg, svg_id: "jmp-abc")` → injects `#jmp-abc foreignObject > div{display:block !important;text-align:center;}` inside `<style>`, idempotent on repeated calls with same `svg_id`.
  - `svg_id: nil` or `svg_id: ""` → injects unscoped rule (existing behavior preserved).
  - Non-string input, missing `<style>`, and raised errors → return original input safely.
- **Generator**:
  - `generate` in `:light` / `:dark` mode → calls `MmdcWrapper.render` with `svg_id: "jmp-#{cache_key}"` and injects `#jmp-#{cache_key}`-scoped post-processing CSS.
  - `generate` in `:auto` mode → calls `MmdcWrapper.render` with `svg_id: "jmp-#{cache_key}"` (light) and `svg_id: "jmp-#{cache_key}-dark"` (dark) and scopes each variant's post-processing CSS to its own ID.
  - `build_figure_html` single → emits `<figure class="jmp-diagram">` with linked `<img>` and no `__light`/`__dark`/`@media`.
  - `build_figure_html` with `dark_url:` → emits `<figure class="jmp-diagram">`, `<style>` targeting `.jmp-diagram__light` and `.jmp-diagram__dark` under `@media (prefers-color-scheme: dark)`, and matching `<a>` elements.
  - `build_inline_figure_html(svg)` → emits `<figure class="jmp-diagram">` containing the SVG directly, with no `<a>`, `<img>`, `__light`, `__dark`, or `@media`.
  - `build_inline_figure_html(light_svg, dark_svg_markup: dark_svg)` → emits `<figure class="jmp-diagram">`, `<style>` toggling `.jmp-diagram__light` / `.jmp-diagram__dark` (`display: block` / `display: none`) under `@media (prefers-color-scheme: dark)`, `<div class="jmp-diagram__light">`, and `<div class="jmp-diagram__dark">` wrapping their respective SVGs.
- **Processor**:
  - `digest_string_for_cache` → includes `"svg_id=jmp"` token so v1.0.0 cache keys are distinct from pre-v1.0 caches.
  - `convert_block` when `output_mode == :inline` and `prefers_color_scheme` is `:light` or `:dark` → reads cached light/single SVG, calls `generator.build_inline_figure_html(svg)` without `dark_svg_markup:`, does not call `build_svg_url` or `build_figure_html`, and returns `{ svgs: {}, html: ... }`.
  - `convert_block` when `output_mode == :inline` and `prefers_color_scheme == :auto` → reads both light and `-dark` cached SVGs, calls `generator.build_inline_figure_html(light_svg, dark_svg_markup: dark_svg)`, and returns `{ svgs: {}, html: ... }`.
  - `process_content` in `:inline` mode (single and multiple diagrams) → replaces all top-level mermaid blocks with inline figure HTML and returns empty `svgs_to_copy` hash `{}`.
- **Hooks**:
  - `initialize_system` with `output: { mode: file }` → logs `Output directory: <dir>`.
  - `initialize_system` with `output: { mode: inline }` and `prefers-color-scheme: { mode: light }` (or `dark`) → logs `Output mode: inline` and does not log `Output directory:`.
  - `initialize_system` with `output: { mode: inline }` and `prefers-color-scheme: { mode: auto }` → logs `Output mode: inline (auto mode embeds both light and dark SVGs per diagram)`.
  - `copy_generated_svgs` after inline `:pre_render` → creates no `_site/<output_dir>` directory and copies zero files.

### Test Infrastructure

- Framework: RSpec (`bundle exec rspec`), RuboCop (`bundle exec rubocop`), Mutant (`bundle exec mutant run`).
- Test location: `spec/jekyll_mermaid_prebuild/` and `spec/support/`.
- Conventions: One spec file per module (Processor split by capability); `instance_double` configured via `ConfigurationHelpers`; structural HTML assertions via REXML in `HtmlFragmentHelpers`; mutation-killing assertions on exact warning messages, frozen duplicates, `is_a?` subclass support, and nil/blank edge cases.
- New test files: none (all tests belong in existing per-module spec files).

### Integration Tests

- **Hooks full lifecycle in inline mode** (`spec/jekyll_mermaid_prebuild/hooks_spec.rb`): Run `initialize_system` → `process_site` → `copy_generated_svgs` with real `Configuration`, `Generator` (stubbing only `MmdcWrapper`), and `Processor` under `output: { mode: inline }` (both `light` and `auto`), verifying inline `<figure class="jmp-diagram">` HTML with scoped `#jmp-...` SVGs in document content and zero files created under `_site`.
- **Real `mmdc` + Kramdown artifact verification** (manual build-phase verification step): Render multi-diagram light, dark, and `auto` inline pages with real `mmdc` and Kramdown to confirm zero `#my-svg` collisions, scoped CSS, valid HTML, and clean visual switching.

## Implementation Plan

### 1. Configuration `output:` block — executable ✅

- Files: `lib/jekyll-mermaid-prebuild/configuration.rb`, `spec/jekyll_mermaid_prebuild/configuration_spec.rb`, `spec/support/configuration_helpers.rb`
- Creative ref: `memory-bank/active/creative/creative-inline-svg.md`

1. Stub tests: Update `spec/support/configuration_helpers.rb` with `output_mode: c::DEFAULT_OUTPUT_MODE`; update existing `output_dir` specs in `spec/jekyll_mermaid_prebuild/configuration_spec.rb` to use `output: { "dir" => ... }`; add empty `it` stubs for `#output_mode`, `#parse_output`, `#normalize_output_mode`, `output.dir` ignored warning in `inline` mode, non-Hash `output`, unknown mode, symbol keys / Hash subclass, and ignored top-level `output_dir`.
2. Stub interface: Add constants `DEFAULT_OUTPUT_MODE`, `OUTPUT_YAML_KEY`, `attr_reader :output_mode`, and empty method signatures `parse_output(value)` and `normalize_output_mode(raw)` in `lib/jekyll-mermaid-prebuild/configuration.rb`.
3. Write tests and run red: Implement all assertions in `spec/jekyll_mermaid_prebuild/configuration_spec.rb` and run `bundle exec rspec spec/jekyll_mermaid_prebuild/configuration_spec.rb` to confirm new tests fail.
4. Write code and run green: Implement `parse_output` and `normalize_output_mode` and wire `initialize` to `parse_output(config[OUTPUT_YAML_KEY])`; run `configuration_spec.rb` until green.

### 2. MmdcWrapper `--svgId` support — executable ✅

- Files: `lib/jekyll-mermaid-prebuild/mmdc_wrapper.rb`, `spec/jekyll_mermaid_prebuild/mmdc_wrapper_spec.rb`
- Creative ref: `memory-bank/active/creative/creative-inline-svg.md`

1. Stub tests: Add empty `it` cases in `spec/jekyll_mermaid_prebuild/mmdc_wrapper_spec.rb` under `.render` for passing `svg_id:` with `:default` and `:dark` themes, and omitting `-I` when `svg_id:` is `nil` or `""`.
2. Stub interface: Update `.render(mermaid_source, output_path, theme: :default, svg_id: nil)` signature and YARD doc in `lib/jekyll-mermaid-prebuild/mmdc_wrapper.rb`.
3. Write tests and run red: Fill in assertions on `Open3.capture3` argv and run `bundle exec rspec spec/jekyll_mermaid_prebuild/mmdc_wrapper_spec.rb` to confirm failure.
4. Write code and run green: Append `["-I", svg_id]` when `svg_id && !svg_id.empty?` in `MmdcWrapper.render`; run `mmdc_wrapper_spec.rb` until green.

### 3. SvgPostProcessor scoped CSS injection — executable ✅

- Files: `lib/jekyll-mermaid-prebuild/svg_post_processor.rb`, `spec/jekyll_mermaid_prebuild/svg_post_processor_spec.rb`
- Creative ref: `memory-bank/active/creative/creative-inline-svg.md`

1. Stub tests: Add empty `it` cases in `spec/jekyll_mermaid_prebuild/svg_post_processor_spec.rb` under `.ensure_foreignobject_overflow` and `.ensure_text_centering` for scoped `#<svg_id>` rule injection, idempotency with `svg_id:`, and fallback to unscoped rule when `svg_id:` is `nil` or `""`.
2. Stub interface: Update `.ensure_foreignobject_overflow(svg_string, svg_id: nil)` and `.ensure_text_centering(svg_string, svg_id: nil)` signatures and YARD docs in `lib/jekyll-mermaid-prebuild/svg_post_processor.rb`.
3. Write tests and run red: Fill in assertions verifying `#<svg_id> foreignObject{overflow:visible;}` and `#<svg_id> foreignObject > div{display:block !important;text-align:center;}` inside `<style>` plus idempotency; run `svg_post_processor_spec.rb` to confirm failure.
4. Write code and run green: Build scoped rule when `svg_id && !svg_id.empty?` (shared private helper or inline rule construction) and preserve idempotency + rescue behavior; run `svg_post_processor_spec.rb` until green.

### 4. Generator scoped IDs, `jmp-diagram*` classes, and inline figure HTML — executable ✅

- Files: `lib/jekyll-mermaid-prebuild/generator.rb`, `spec/support/html_fragment_helpers.rb`, `spec/jekyll_mermaid_prebuild/generator_spec.rb`
- Creative ref: `memory-bank/active/creative/creative-inline-svg.md`

1. Stub tests: Update `spec/support/html_fragment_helpers.rb` (`mermaid_figures` XPath → `jmp-diagram`, add `figure_divs(figure, css_class: nil)` and `element_svgs(element)` helpers); update existing `generator_spec.rb` expectations for `svg_id: "jmp-..."` on `MmdcWrapper.render`, scoped CSS in `already_processed` fixture, and `jmp-diagram*` class assertions; add empty `it` stubs for `#build_inline_figure_html` (single and `auto` dual-SVG cases).
2. Stub interface: Add constants `FIGURE_CLASS`, `LIGHT_CLASS`, `DARK_CLASS`, `SVG_ID_PREFIX` and stub `#build_inline_figure_html(svg_markup, dark_svg_markup: nil)` in `lib/jekyll-mermaid-prebuild/generator.rb`.
3. Write tests and run red: Fill in all assertions in `spec/jekyll_mermaid_prebuild/generator_spec.rb` and run it to confirm failures.
4. Write code and run green: Pass `svg_id: "jmp-#{stem}"` in `generate_one`, `generate_auto`, and `post_process_svg`; update `build_figure_html` to use `jmp-diagram` / `jmp-diagram__light` / `jmp-diagram__dark`; implement `build_inline_figure_html` (single `<figure class="jmp-diagram">` and dual `<div class="jmp-diagram__light">` / `<div class="jmp-diagram__dark">` with `@media (prefers-color-scheme: dark)` CSS using `display: block` / `display: none`); run `generator_spec.rb` until green.

### 5. Processor inline delivery and cache digest bump — executable ✅

- Files: `lib/jekyll-mermaid-prebuild/processor.rb`, `spec/jekyll_mermaid_prebuild/processor_convert_and_digest_spec.rb`, `spec/jekyll_mermaid_prebuild/processor_process_content_spec.rb`
- Creative ref: `memory-bank/active/creative/creative-inline-svg.md`

1. Stub tests: Update `mermaid-diagram` fixture strings in `processor_convert_and_digest_spec.rb` and `processor_process_content_spec.rb` to `jmp-diagram`; add empty `it` stubs for `"svg_id=jmp"` in `#digest_string_for_cache`, `#convert_block` in `:inline` mode (`:light`, `:dark`, `:auto`), and `#process_content` in `:inline` mode returning empty `svgs`.
2. Stub interface: Confirm `Processor#convert_block` and `#digest_string_for_cache` signatures require no external signature changes (internal branching on `@config.output_mode`).
3. Write tests and run red: Implement assertions verifying `File.read` of cached SVG(s), `build_inline_figure_html` arguments, absence of `build_svg_url`/`build_figure_html` calls, and empty `svgs` hash in `:inline` mode; run both processor spec files to confirm failures.
4. Write code and run green: Add `parts << "svg_id=jmp"` in `digest_string_for_cache` and implement the `:inline` branch in `convert_block` (reading light and optional `-dark` cached files, calling `build_inline_figure_html`, returning `{ svgs: {}, html: html }`); run processor specs until green.

### 6. Hooks startup logging and inline end-to-end integration — executable ✅

- Files: `lib/jekyll-mermaid-prebuild/hooks.rb`, `spec/jekyll_mermaid_prebuild/hooks_spec.rb`
- Creative ref: `memory-bank/active/creative/creative-inline-svg.md`

1. Stub tests: Update `mermaid-diagram` fixture in `hooks_spec.rb` to `jmp-diagram`; add empty `it` stubs for `initialize_system` logging in `inline` + `light`/`dark` vs. `inline` + `auto`, and an integration test running `initialize_system` → `process_site` → `copy_generated_svgs` in `inline` (`light` and `auto`) verifying inline HTML and zero `_site` SVG files.
2. Stub interface: No signature changes on `Hooks` module methods.
3. Write tests and run red: Implement assertions in `spec/jekyll_mermaid_prebuild/hooks_spec.rb` and run it to confirm failures.
4. Write code and run green: Update `Hooks.initialize_system` logging branch on `config.output_mode == :inline` (including the `auto` dual-SVG note when `config.prefers_color_scheme == :auto`); run full test suite (`bundle exec rspec`), `bundle exec rubocop`, and `bundle exec mutant run` until all pass.

### 7. README v1.0.0 documentation — prose/policy ✅

- Files: `README.md`
- No tests: prose/policy artifact
- Creative ref: `memory-bank/active/creative/creative-inline-svg.md`

1. Update the Output HTML example (`jmp-diagram`), Configuration YAML sample (`output: { mode: file, dir: assets/svg }`), and Options table (`output` replacing `output_dir`).
2. Add an `Output mode` section documenting `file` vs. `inline`, the CSS-styling recipe (`output.mode: inline` + `prefers-color-scheme.mode: light` + `background-color.light: transparent`), the `inline` + `auto` 2× HTML payload tradeoff, and the inline SVG DOM trust note.
3. Update `Color scheme` and `Caching` sections for `jmp-diagram*` classes and `svg_id` cache behavior, ensuring zero legacy-key or migration prose appears in `README.md`.

### 8. Release notes v1.0.0 draft and surgical migration script — prose/policy ✅

- Files: `memory-bank/active/release-notes-v1.0.0.md`
- No tests: prose/policy artifact (verify script empirically in scratch run against representative `_config.yml` fixtures during build)
- Creative ref: `memory-bank/active/creative/creative-inline-svg.md`

1. Draft GFM v1.0.0 release notes summarizing `output.mode: inline` and both breaking changes (`output_dir` → `output.dir`, `.mermaid-diagram*` → `.jmp-diagram*`), plus a reminder for the `Release-As: 1.0.0` / `feat!:` merge footer.
2. Author and empirically verify a concise Ruby script (stdlib `psych` AST span rewrite) placed in a collapsible `<details>` block that surgically rewrites only `mermaid_prebuild.output_dir` → `output:\n  dir:` while preserving all comments, inline comments, indentation, and unrelated keys (and handling already-migrated or absent keys cleanly as no-ops).
3. Perform real `mmdc` + Kramdown end-to-end artifact verification (multi-diagram light, dark, and `auto` inline HTML) and confirm clean output.

## Technology Validation

No new technology — validation not required. All required capabilities were already verified locally against the existing stack:
- `mmdc 11.14.0` `-I` / `--svgId` flag verified across `flowchart`, `sequenceDiagram`, `classDiagram`, and `stateDiagram-v2` (light and dark): 100% of `url(#...)` refs and Mermaid `<style>` rules are scoped with zero remaining `my-svg` references.
- Kramdown verified on real post-processed `mmdc` SVG output wrapped in `<figure>`: preserves `<svg>` and `<style>` (`>` selectors unescaped).
- Ruby stdlib `Psych.parse` verified to expose `start_line`, `start_column`, `end_line`, `end_column` on `mermaid_prebuild.output_dir` nodes for comment-preserving span rewriting.

## Challenges & Mitigations

- **Mutant kill discipline on new config/post-processor branches**: Mutant will mutate every guard (`nil` vs. `""`, `is_a?(Hash)`, warning text, frozen strings, `svg_id` conditionals) → mirror the existing `parse_prefers_color_scheme` / `normalize_prefers_mode` spec thoroughness in `configuration_spec.rb`, `mmdc_wrapper_spec.rb`, `svg_post_processor_spec.rb`, `generator_spec.rb`, `processor_*_spec.rb`, and `hooks_spec.rb`, and run `bundle exec mutant run` on all touched subjects.
- **REXML parsing of inline SVG in specs**: `HtmlFragmentHelpers#parse_html_fragment` uses REXML, which rejects unescaped `<` or `&` or mismatched tags → keep synthetic SVG test fixtures valid XML (e.g. `<svg id="jmp-abc"><style>#jmp-abc{fill:#333;}</style><g/></svg>`) and verify void-tag normalization does not break `<svg>` attributes.
- **Surgical YAML migration edge cases**: `_config.yml` files vary in indentation (2 vs. 4 spaces), inline comments, quoted vs. unquoted values, block vs. flow mappings, and whether `output:` already exists → handle common block-mapping cases cleanly with `Psych` AST spans, preserve inline comments on the `dir:` line, and bail out safely with a clear message on unusual flow-style mappings rather than corrupting `_config.yml`.
- **RuboCop `Metrics/ClassLength` and `RSpec/ExampleLength`**: `Configuration` currently has 109 code lines (limit 200) and `Generator` has 80 code lines (limit 200), both well within budget, and spec files must keep examples under 20 lines and 8 expectations → run `bundle exec rubocop` after every component step.

## Pre-Mortem

- **Stale `.jekyll-cache/jekyll-mermaid-prebuild/` after upgrading from v0.7.0 to v1.0.0**: Without a digest bump, cached v0.7.0 SVGs (with `id="my-svg"` and unscoped `foreignObject` CSS) would be served directly into inline HTML and collide across diagrams → addressed by Step 5 adding `"svg_id=jmp"` to `Processor#digest_string_for_cache`, forcing automatic clean regeneration on upgrade.
- **Spec helper drift across `instance_double(Configuration)` tests**: Existing specs construct `Configuration` doubles via `configuration_generator_attrs` / `configuration_processor_attrs` (and a couple of direct `instance_double` calls in `hooks_spec.rb`) → Step 1 updates `ConfigurationHelpers` first, and Step 6 updates direct doubles in `hooks_spec.rb` so verified doubles never fail with missing `output_mode`.
- **Duplicate identical Mermaid blocks on the same page in inline mode**: Content-keyed `jmp-<digest>` IDs are unique across distinct diagrams, but two byte-identical diagrams on one page share the same `id` → accepted low-risk limitation (browsers tolerate duplicate non-colliding identical `<style>` blocks, and both have identical `<defs>`); avoids brittle post-render regex ID rewriting.
- **Unverified visual rendering of inline `auto` in browsers**: CSS specificity or layout differences between `<a><img></a>` (`display: inline`) and `<div><svg></svg></div>` (`display: block`) could cause unexpected spacing or clipping → Step 8 includes real `mmdc` + Kramdown artifact inspection before QA.

## Status

- [x] Component analysis complete
- [x] Open questions resolved
- [x] Test planning complete (TDD)
- [x] Implementation plan complete
- [x] Technology validation complete
- [x] Pre-Mortem complete
- [x] Preflight
- [x] Build
- [x] QA (PASS; see `memory-bank/active/.qa-validation-status`)
