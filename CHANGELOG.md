# Changelog

## [0.1.1](https://github.com/flushwhy/Build.nvim/compare/v0.1.0...v0.1.1) (2026-11-30)


### Bug Fixes

* resolve lua-language-server warnings ([a669b04](https://github.com/flushwhy/Build.nvim/commit/a669b047a50cc89712d3792feb86ba8225954d77))


### Continuous Integration

* add release-please and stabilize checks ([8d03bd1](https://github.com/flushwhy/Build.nvim/commit/8d03bd176b410472d9c0fdff6b0ddf7ee0f010f3))

## [Unreleased]

### Features

* Per-project `.build.nvim.lua` configs with `cwd`, `env`, and option overrides
* Named build task discovery for `package.json`, Deno, Composer, Makefile,
  justfile, pyproject.toml, Cargo aliases, and Odin/V/Zig markers
* `:Build {task}`, `:BuildTasks`, `:BuildLast`, `:BuildOutput`, and
  `:BuildStatus` commands
* Scrollable full-output panel with ANSI stripping and error/warning highlights
* Build history, status snapshots, and a statusline formatter
* Health checks for resolved commands, project config, tasks, and executables
* Language-themed `rust`, `odin`, `go`, `javascript`, and `python` scenes
* Auto-detection for Odin (`*.odin`), Zig, Nim, V, D, Crystal, Swift, Erlang,
  Scala, Julia, .NET, Deno, Composer, and Kotlin Gradle projects
* Glob-based detector markers for source/solution files
* `asciimation` space-crawl scene inspired by Simon Jansen's ASCIIMATION
* `jet`, `rocket`, `rain`, and `coffee` scene modules in `lua/build/scenes/`
* Scene modules now auto-load from `lua/build/scenes/`
* `random` animation mode and `random_start` for random frames
* Popup now takes focus so `q` / `<Esc>` reliably cancel and close
* Issue templates, PR template, demo transcript, and roadmap docs

### Changed

* Command priority is now explicit command/task → project config → detector →
  configured command
* `jobstart()` now honors per-project `cwd` and `env`
* Longer default animation window (`min_duration = 2500`) and slower `fps = 8`
* Added `.gitattributes` for consistent Lua/markdown line endings

## [0.1.0] - 2026-11-29

### Features

* Animated floating window with `flower` and `stickman` scenes
* Async `jobstart` build runner with captured stdout/stderr
* Result panel with exit status, elapsed time, and output tail
* Quickfix integration for failed builds using `&errorformat`
* Optional project auto-detection with custom rules and detectors
* `:Build`, `:BuildCancel`, and `:BuildDetect` commands
* `BuildNvimStart`, `BuildNvimDone`, and `BuildNvimCancel` user events
* `:checkhealth build` health check
* CI (StyLua, lua-language-server, mini.test on stable/nightly), repro config,
  and contribution tooling

[0.1.0]: https://github.com/flushwhy/Build.nvim/releases/tag/v0.1.0
