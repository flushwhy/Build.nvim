# Roadmap

This file records the current state and near-term ideas. Releases are automated
with release-please; publishing still requires release credentials.

## Completed

- Async build runner using `jobstart()` with captured stdout/stderr, cancellation,
  per-project `cwd` and `env`, callbacks, and `BuildNvimStart` /
  `BuildNvimDone` / `BuildNvimCancel` events.
- Floating result panel with `[OK]` / `[FAIL]` / `[CANCELLED]`, elapsed time,
  output tail, and quickfix integration for failures via `&errorformat`.
- Auto-detection from project markers, nearest-directory precedence, custom
  rules/functions, glob markers, and `:BuildDetect`.
- Per-project `.build.nvim.lua` configs with option overrides and the priority
  `explicit command/task → project config → detector → configured command`.
- Named task discovery, `:Build {task}`, `:BuildTasks`, and `:Build` completion.
- Scrollable full-output panel with ANSI stripping and `:BuildOutput`.
- Build history, `:BuildLast`, `:BuildStatus`, and `Build.statusline()`.
- Health checks for resolved commands, project config, tasks, and executables.
- Built-in scenes: `flower`, `stickman`, `jet`, `rocket`, `rain`, `coffee`,
  `rust`, `odin`, `go`, `javascript`, `python`, and `asciimation`; plus `random`,
  `random_start`, custom frames, and `none`. Scene modules auto-load from
  `lua/build/scenes/`.
- `:checkhealth build`, CI checks for lint/typecheck/tests, repro config,
  contribution tooling, issue forms, PR template, demo transcript, and
  `.gitattributes` line-ending rules.

## Near-term ideas

- Add a fuzzy-picker adapter for `:BuildTasks` without making telescope a
  dependency (keep `vim.ui.select` as the default).
- Add task history/frecency so frequently used tasks sort first.
- Stream output into the full-output panel while a build is running.
- Add an optional animated failure summary with parsed diagnostics.
- Keep `release-please-config.json`, `.release-please-manifest.json`,
  `version.txt`, `build.nvim-scm-1.rockspec`, `CHANGELOG.md`, and installation
  URLs in sync with the repository at https://github.com/flushwhy/Build.nvim.
  No LuaRocks upload or GitHub release is implied by this change.

## Non-goals for now

- No new plugin dependencies.
- No network access, remote setup, credentials, or publishing step in local
  packaging work.
- No bundling of the Asciimation film data; the site FAQ says it is not
  distributed.
