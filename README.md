# build.nvim

A tiny Neovim plugin that runs your build command while a floating window
animates a flower growing, two stickmen fighting, a jet dogfight, or an
Asciimation-inspired space crawl, then shows the result and the tail of the
captured output.

No plugin dependencies — just Neovim >= 0.9 and your build tool.

See [docs/demo.md](docs/demo.md) for a text demo and
[docs/ROADMAP.md](docs/ROADMAP.md) for what is planned next.

## Demo

```
      \    |    /
     -- \(***) / --
      /    |    \
          |
        \ | /
         / \
     ==============

       |  cargo build
   frame 5/7  |  0.4s  |  q to cancel
```

On exit the animation is replaced by `[OK]`, `[FAIL]`, or `[CANCELLED]`, the
elapsed time, and the last lines of output. Failures also go into the quickfix
list using `&errorformat`.

## Setup

```lua
require("build").setup({
  command = "make",          -- fallback command
  detect = false,            -- true to auto-detect from project files
  detect_notify = true,      -- announce the detected command
  project_config = true,     -- read .build.nvim.lua when present
  tasks = true,              -- discover named tasks (test, dev, lint, ...)
  task_notify = true,        -- announce :Build {task} resolution
  animation = "flower",      -- scene name | "random" | "none" | custom frames
  fps = 8,
  min_duration = 2500,       -- ms, so fast builds still animate
  random_start = true,       -- begin each build at a random frame
  width = 0.55,              -- float size as a ratio of the editor
  height = 0.55,
  border = "rounded",
  title = " build.nvim ",
  tail_lines = 12,           -- output lines in the result panel
  output_on_failure = false, -- auto-open the full output panel on failure
  output_max_width = nil,    -- optional per-line truncation in that panel
  quickfix = true,
  history_limit = 50,        -- results kept for :BuildLast / Build.status()
  keymap = "<leader>b",      -- false to disable
  on_success = nil,          -- function(result)
  on_failure = nil,          -- function(result)
})
```

Calling `setup()` is optional; without it the defaults above are used. With
`detect = false` and no `.build.nvim.lua`, `:Build` runs `command`. The full
command priority is documented under [Auto-detection](#auto-detection).

## API

```lua
local Build = require("build")

-- Start the configured/detected build, or pass a one-off command.
local session = Build.build()
local other = Build.build("cargo test")

-- Control and inspect the current build.
Build.cancel()             -- stop the job and show a cancelled result
Build.dismiss()            -- close the popup without cancelling
Build.is_running()         -- true while a build is active

-- Inspect resolution without building.
Build.resolve()            -- full priority: task/project/detector/config
Build.detect()             -- uses your `detect` setting; returns command, info
Build.detect(true)         -- force built-in detection
Build.project()            -- .build.nvim.lua options and path
Build.tasks()              -- discovered task list
Build.task_names()         -- sorted task names, useful for completion

-- History and statusline.
Build.history()            -- recent result snapshots
Build.last()               -- most recent snapshot
Build.status()             -- { state, command, elapsed, ok, code, last }
Build.statusline()         -- formatted status string
Build.show_output()        -- open the full output panel

-- Animations.
Build.set_animation("stickman")
Build.scenes()             -- all built-in names plus "random"
```

`on_success` / `on_failure` and `BuildNvimDone` receive:

```lua
{
  command = "cargo build",
  ok = true,
  code = 0,
  elapsed = 2.34,          -- seconds
  output = { "...", "..." }, -- stdout followed by stderr
  stdout = { "..." },
  stderr = { "..." },
}
```

## Events

Subscribe instead of polling:

```lua
vim.api.nvim_create_autocmd("User", {
  pattern = "BuildNvimDone",
  callback = function(args)
    vim.notify("build finished: " .. args.data.command)
  end,
})
```

Also fired: `BuildNvimStart` (`data = { command }`) and `BuildNvimCancel`
(`data = { command }`).

## Commands

- `:Build` — run the resolved command
- `:Build {cmd}` — run `{cmd}` instead; always overrides detection
- `:Build {task}` — run a discovered task such as `test` or `dev`
- `:BuildDetect` — print the command that would run, with its source
- `:BuildTasks` — pick a discovered task with `vim.ui.select`
- `:BuildLast` — rerun the previous command
- `:BuildOutput` — show full output from the last build
- `:BuildStatus` — print a statusline-friendly status
- `:BuildCancel` — stop the running build

`q` / `<Esc>` in the popup cancel a running build and close a finished one.

## Health

`:checkhealth build` verifies Neovim version, `jobstart()`, floating windows,
`setup()`, the configured command, project config, discovered tasks and their
executables, animation, and detection settings.

## Auto-detection

Set `detect = true`. Detection starts in the current buffer's directory when it
is outside the working directory, otherwise in the working directory, then
walks upward. **Nearest directory wins**; within one directory markers are
checked in this order:

| Marker(s) | Command |
| --- | --- |
| `Cargo.toml` | `cargo build` |
| `go.mod` | `go build ./...` |
| `build.zig` | `zig build` |
| `*.odin` | `odin build .` |
| `*.nimble` | `nimble build` |
| `v.mod` | `v build .` |
| `dub.json`, `dub.sdl` | `dub build` |
| `shard.yml` | `shards build` |
| `Package.swift` | `swift build` |
| `rebar.config` | `rebar3 compile` |
| `build.sbt` | `sbt compile` |
| `Project.toml` | `julia --project -e "using Pkg; Pkg.build()"` |
| `CMakeLists.txt` | `cmake -S . -B build && cmake --build build` |
| `meson.build` | `meson setup build && meson compile -C build` |
| `BUILD.bazel`, `BUILD`, `WORKSPACE`, `WORKSPACE.bazel` | `bazel build //...` |
| `*.sln`, `*.csproj` | `dotnet build` |
| `package.json` | `<pm> run build` |
| `deno.json` | `deno task build` |
| `composer.json` | `composer run-script build` |
| `build.gradle`, `build.gradle.kts`, `settings.gradle`, `settings.gradle.kts` | Gradle wrapper or `gradle build` |
| `pom.xml` | `mvn package` |
| `justfile`, `Justfile` | `just` |
| `mix.exs` | `mix compile` |
| `stack.yaml`, `cabal.project` | `stack build` / `cabal build` |
| `pyproject.toml`, `setup.py` | `python -m build` / `python setup.py build` |
| `Rakefile`, `Gemfile` | `bundle exec rake` |
| `Makefile`, `makefile`, `GNUmakefile` | `make` |

`package.json` is only used when it has a `scripts.build` entry; the lockfile
selects `npm`, `pnpm`, `yarn`, or `bun`. `deno.json` needs a `tasks.build` entry
and `composer.json` needs a `scripts.build` entry. Glob markers such as
`*.odin`, `*.sln`, and `*.csproj` match the first file in the project root. CMake
and Meson skip configuration when an existing `build/` cache is found. If nothing
matches, `command` is used.

### Command priority

`:Build` resolves its command in this order:

```text
:Build {cmd}/{task} → .build.nvim.lua → detector → configured command
```

An explicit shell command always wins. A single word that matches a discovered
task name is treated as a task; anything else is passed to the shell unchanged.

### Project config

When `project_config = true`, build.nvim walks upward from the buffer/current
directory looking for `.build.nvim.lua`:

```lua
-- .build.nvim.lua
return {
  command = "odin build src -debug",
  cwd = "src",            -- relative to this file's directory
  env = { ODIN_ROOT = "/opt/odin" },
  animation = "odin",
  fps = 12,
  min_duration = 1800,
  tail_lines = 20,
  output_on_failure = true,
  quickfix = true,
}
```

Any global option can be overridden per project. `cwd` defaults to the
directory containing the config file. Set `project_config = false` to ignore
these files.

### Named tasks

With `tasks = true`, build.nvim discovers scripts/recipes/targets and exposes
them to `:Build {task}` and `:BuildTasks`:

| Source | Examples |
| --- | --- |
| `package.json`, `deno.json`, `composer.json` | `build`, `test`, `dev`, `lint` |
| `Makefile`, `justfile` | declared targets and recipes |
| `pyproject.toml` | `project.scripts`, `poetry.scripts`, `hatch.scripts` |
| `.cargo/config.toml` | `[alias]` entries |
| Odin/V/Zig markers | `build`, `run` |

Task names also appear in `:Build` tab completion. Use `task_notify = false`
to suppress the `task 'test' -> 'npm test'` message.

Custom detector rules replace the built-in list:

```lua
require("build").setup({
  detect = {
    { file = "BUILDFILE", command = "mybuild --all" },
    { file = ".custom", resolve = function(dir) return "make -C " .. dir end },
    { "Makefile", "make -j4" }, -- shorthand
  },
})
```

A function returning a command (or `nil`) works too:

```lua
require("build").setup({
  detect = function()
    return vim.fn.filereadable("Cargo.toml") == 1 and "cargo build" or nil
  end,
})
```

To extend rather than replace the built-ins:

```lua
local builtin = require("build.detect").builtin
require("build").setup({
  detect = vim.list_extend({ { file = ".mytool", command = "mytool build" } }, builtin),
})
```

## Custom animations

A scene is a list of frames; a frame is a list of lines. A flat list of lines is
treated as one frame, and a factory function is accepted as well.

```lua
require("build").setup({
  animation = {
    { "  (*)  ", "   |   ", "  / \\  " },
    { "  ( )  ", "   |   ", "  / \\  " },
  },
})
```

Use `animation = "random"` to pick a different built-in scene for each build,
and `random_start = true` to begin at a random frame within that scene. Set
`random_start = false` to always start at frame 1. `animation = "none"` hides
the art but keeps the spinner and status.

The `asciimation` scene is an original tribute inspired by Simon Jansen's
[Star Wars Asciimation](https://www.asciimation.co.nz/). The film data itself is
not bundled — the site FAQ says the source/text file is not distributed.

### Built-in scenes

`flower`, `stickman`, `jet`, `rocket`, `rain`, `coffee`, `asciimation`, `rust`,
`odin`, `go`, `javascript`, `python`, and `random`. Extra scenes live in
`lua/build/scenes/`; each file returns a list of frames and is loaded
automatically, so no registry edit is needed.

## Highlights

All groups are defined with `default = true`, so your highlights take
precedence: `BuildNvimBody`, `BuildNvimBorder`, `BuildNvimTitle`,
`BuildNvimStatus`, `BuildNvimSuccess`, `BuildNvimFailure`, `BuildNvimMuted`, and
`BuildNvimOutput`.

## Installation

### lazy.nvim

```lua
{
  dir = "https://github.com/flushwhy/Build.nvim",
  config = function()
    require("build").setup({ detect = true })
  end,
}
```

### packer.nvim

```lua
use({
  "https://github.com/flushwhy/Build.nvim",
  config = function()
    require("build").setup({ detect = true })
  end,
})
```

### Manual

```sh
git clone https://github.com/flushwhy/Build.nvim ~/.config/nvim/pack/plugins/start/build.nvim
```

On Windows use `%LOCALAPPDATA%\nvim\pack\plugins\start\build.nvim`.

## Development

```sh
make test        # mini.test specs
make lint        # StyLua --check
make format      # StyLua
make typecheck   # lua-language-server
make check       # lint + typecheck + test
make dev         # nvim -u repro/repro.lua
```

See [CONTRIBUTING.md](CONTRIBUTING.md), [CHANGELOG.md](CHANGELOG.md), the help
documentation in [doc/build.txt](doc/build.txt), and the issue/PR templates in
`.github/`.

CI runs on pushes and pull requests to `main`: formatting, typechecking, and
tests against Neovim stable and nightly.

Releases are managed by
[release-please](https://github.com/googleapis/release-please) using
conventional commits. See [CONTRIBUTING.md](CONTRIBUTING.md) for the release
workflow.

## License

[MIT](LICENSE) © build.nvim contributors.
