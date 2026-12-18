# Changelog

## [1.0.1](https://github.com/Texarkanine/jekyll-mermaid-prebuild/compare/v1.0.0...v1.0.1) (2026-12-18)


### Bug Fixes

* **deps:** bump addressable from 2.9.0 to 2.10.0 ([#72](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/72)) ([377cc49](https://github.com/Texarkanine/jekyll-mermaid-prebuild/commit/377cc498711ec7c176903d81e6475e0a2d4641c5))
* **deps:** bump concurrent-ruby from 1.3.6 to 1.3.7 ([#73](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/73)) ([8f730bf](https://github.com/Texarkanine/jekyll-mermaid-prebuild/commit/8f730bf46935b0b36192dabb501df4e15b24e437))

## [1.0.0](https://github.com/Texarkanine/jekyll-mermaid-prebuild/compare/v0.7.0...v1.0.0) (2026-12-17)


### ⚠ BREAKING CHANGES

* embed SVGs inline and replace output_dir with output ([#71](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/71))

### Features

* embed SVGs inline and replace output_dir with output ([#71](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/71)) ([3de6130](https://github.com/Texarkanine/jekyll-mermaid-prebuild/commit/3de6130d715f053b01172a996728762e814357b1))


### Bug Fixes

* **ci:** let the lockfile job commit inside the Ruby image ([#66](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/66)) ([01c836c](https://github.com/Texarkanine/jekyll-mermaid-prebuild/commit/01c836c0be97c10f711f9fbd20af484846b01d58))

## [0.7.0](https://github.com/Texarkanine/jekyll-mermaid-prebuild/compare/v0.6.0...v0.7.0) (2026-08-13)


### Features

* **hooks:** append elapsed time to completion logs ([#49](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/49)) ([5ae967b](https://github.com/Texarkanine/jekyll-mermaid-prebuild/commit/5ae967bbfe704f952fd04a885009d672f5df5dd6))

## [0.6.0](https://github.com/Texarkanine/jekyll-mermaid-prebuild/compare/v0.5.0...v0.6.0) (2026-07-19)


### ⚠ BREAKING CHANGES

* **test:** add Mutant mutation testing with 100% kill ([#44](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/44))

### Features

* **test:** add Mutant mutation testing with 100% kill ([#44](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/44)) ([e86a82a](https://github.com/Texarkanine/jekyll-mermaid-prebuild/commit/e86a82a6eba5dc0fc037ff0f3451d12708a4f629))


### Bug Fixes

* **deps-dev:** migrate SimpleCov add_filter to skip ([#41](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/41)) ([#42](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/42)) ([bc068f0](https://github.com/Texarkanine/jekyll-mermaid-prebuild/commit/bc068f0268e2d974a061a1474d0973306d860f8e))

## [0.5.0](https://github.com/Texarkanine/jekyll-mermaid-prebuild/compare/v0.4.0...v0.5.0) (2026-03-22)


### Features

* support "dark mode" (resolves [#11](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/11)) ([#20](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/20)) ([1ae9322](https://github.com/Texarkanine/jekyll-mermaid-prebuild/commit/1ae93225d9f6089d3d85ce18d06f44310fea3895))

## [0.4.0](https://github.com/Texarkanine/jekyll-mermaid-prebuild/compare/v0.3.2...v0.4.0) (2026-03-22)


### ⚠ BREAKING CHANGES

* Additional pre-processing options to compensate for headless chromium environmental differences. ([#18](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/18))

### Features

* Additional pre-processing options to compensate for headless chromium environmental differences. ([#18](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/18)) ([10b4250](https://github.com/Texarkanine/jekyll-mermaid-prebuild/commit/10b4250fe558c47325cfec178c5b2d8845c68f11))

## [0.3.2](https://github.com/Texarkanine/jekyll-mermaid-prebuild/compare/v0.3.1...v0.3.2) (2026-03-22)


### Bug Fixes

* block diagram node label centering and clipping w/ latest Mermaid ([#16](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/16)) ([ae250c1](https://github.com/Texarkanine/jekyll-mermaid-prebuild/commit/ae250c14fd04d3f1826a70b8af339ced67bb988a))

## [Unreleased]

### Features

* Optional `block_edge_label_padding` widens block-diagram edge-label `<foreignObject>` widths after mmdc to prevent clipping caused by cross-browser text measurement differences on non-Mac build hosts.

### Bug Fixes

* Inject `foreignObject > div { display: block !important; text-align: center }` into every generated SVG so that label text centers correctly when the viewing browser's font metrics differ from the generating headless Chromium. Fixes left-shifted labels visible when mmdc runs on a different OS than the viewer.

## [0.3.1](https://github.com/Texarkanine/jekyll-mermaid-prebuild/compare/v0.3.0...v0.3.1) (2026-03-13)


### Bug Fixes

* Avoid clipping flowchart labels when labels include emoji on non-mac build pipelines ([#12](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/12)) ([5ba9518](https://github.com/Texarkanine/jekyll-mermaid-prebuild/commit/5ba951821fe89b6d0554b14ee28efe4932ed46a5))

## [0.3.0](https://github.com/Texarkanine/jekyll-mermaid-prebuild/compare/v0.2.1...v0.3.0) (2026-01-18)


### Features

* standardize config across Jekyll gem repos ([#6](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/6)) ([dbd9c3a](https://github.com/Texarkanine/jekyll-mermaid-prebuild/commit/dbd9c3a657bd364c4aa3467db15a21e56c22e4c7))

## [0.2.1](https://github.com/Texarkanine/jekyll-mermaid-prebuild/compare/v0.2.0...v0.2.1) (2026-01-18)


### Bug Fixes

* Allow literal mermaid code examples to remain un-rendered. ([#4](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/4)) ([6a4e2e1](https://github.com/Texarkanine/jekyll-mermaid-prebuild/commit/6a4e2e1aa43145fde757c64dc20d7189c4eb4489))

## [0.2.0](https://github.com/Texarkanine/jekyll-mermaid-prebuild/compare/v0.1.0...v0.2.0) (2026-01-17)


### Features

* initial release ([#1](https://github.com/Texarkanine/jekyll-mermaid-prebuild/issues/1)) ([073a8e7](https://github.com/Texarkanine/jekyll-mermaid-prebuild/commit/073a8e71f7eaa5cf1a87e05e9340399df0831166))


### Bug Fixes

* **ci:** Add gemfile.lock autoupdate workflow ([dc44f4d](https://github.com/Texarkanine/jekyll-mermaid-prebuild/commit/dc44f4de1123a009514ac5ca92806708f1f3ec45))
* **ci:** copy/paste error ([030fd6f](https://github.com/Texarkanine/jekyll-mermaid-prebuild/commit/030fd6f098c97f6fb4f1ce5f7783b604c1ad3013))
* **ci:** release-please.yaml didn't include codecov publish ([ca6b611](https://github.com/Texarkanine/jekyll-mermaid-prebuild/commit/ca6b611b948d64f60a48b796d143b102d7befe61))
* ignore .rspec_status ([ea3f3a7](https://github.com/Texarkanine/jekyll-mermaid-prebuild/commit/ea3f3a7af00eee823b5b763bcfde67dcc222733a))
