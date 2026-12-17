# Task: PR #71 Review Rework — Liquid Labels, Release Notes, mmdc Floor

* Task ID: 58-inline-svg-v1
* Complexity: Level 1
* Type: rework (bug fix and documentation)

## Fix

Inline SVG markup is written into the page before Jekyll runs Liquid. A label such as `${{ github.sha }}` or `{% include nav.html %}` was evaluated. File mode never puts those bytes on that path.

`Generator#build_inline_figure_html` now wraps the figure in `{% raw %}...{% endraw %}` for the single SVG and for the light/dark pair. A literal `{% endraw %}` inside the SVG is split on every occurrence, because Liquid still treats `{%` inside `{{ }}` as a tag. Cached SVG bytes and file-mode HTML are unchanged.

The v1.0.0 release notes no longer contain the config migration script. That section is two sentences and a before/after of `output_dir` → `output.dir`. The README prerequisites and `docs/architecture/svg-rendering-and-postprocessing.md` recommend `mmdc` 11.14.0 or newer and describe the unprefixed `arrowhead`, `filled-head`, and `crosshead` marker ids on older Mermaid.

Files: `lib/jekyll-mermaid-prebuild/generator.rb`, `spec/jekyll_mermaid_prebuild/generator_spec.rb`, `README.md`, `docs/architecture/svg-rendering-and-postprocessing.md`, `memory-bank/active/release-notes-v1.0.0.md`.
