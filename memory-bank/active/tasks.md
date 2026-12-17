# Task: PR #71 Review Rework — Liquid Labels, Release Notes, mmdc Floor

* Task ID: 58-inline-svg-v1
* Complexity: Level 1
* Type: rework (bug fix and documentation)

## Fix

Inline SVG markup is written into the page before Jekyll runs Liquid. A label such as `${{ github.sha }}` or `{% include nav.html %}` was evaluated. File mode never puts those bytes on that path.

`Generator#build_inline_figure_html` now wraps the figure in `{% raw %}...{% endraw %}` for the single SVG and for the light/dark pair. A literal `{% endraw %}` inside the SVG is split on every occurrence, because Liquid still treats `{%` inside `{{ }}` as a tag. Cached SVG bytes and file-mode HTML are unchanged.

The v1.0.0 release notes no longer contain the config migration script. That section is two sentences and a before/after of `output_dir` → `output.dir`. The README prerequisites and `docs/architecture/svg-rendering-and-postprocessing.md` recommend `mmdc` 11.14.0 or newer and describe the unprefixed `arrowhead`, `filled-head`, and `crosshead` marker ids on older Mermaid.

Files: `lib/jekyll-mermaid-prebuild/generator.rb`, `spec/jekyll_mermaid_prebuild/generator_spec.rb`, `README.md`, `docs/architecture/svg-rendering-and-postprocessing.md`, `memory-bank/active/release-notes-v1.0.0.md`.

## QA Results

**PASS** (2026-12-16)

- Re-ran independently: RSpec 494 examples / 0 failures / 526 of 526 lines, RuboCop 26 files / no offenses, Mutant on `Generator*` 512/512 kills.
- Empirically confirmed on the project's Liquid 4.0.4 that `{{ '{% endraw %}' }}` raises `Liquid::SyntaxError`; the `{{ '{%' }} endraw %}` split in `shield_from_liquid` is the minimal correct form, not over-engineering.
- All three rework items verified complete: raw-wrapped single and dual inline figures with endraw splitting (cached SVG bytes and file-mode HTML untouched), migration script replaced by a two-sentence before/after, `mmdc` 11.14.0 floor documented in README and the architecture doc's absolute claim qualified.
- Advisories only: whitespace-control endraw variants (`{%- endraw %}`) unsplit (adversarial-only, out of scope); raw wrapper not yet through a real-site build (Liquid consumes it before Kramdown, and post-Liquid bytes match the previously verified output); the "first CLI release with the prefix fix" sentence is operator-supplied review ground truth.
