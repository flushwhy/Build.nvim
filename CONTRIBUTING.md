# Contributing to build.nvim

Thanks for helping make this plugin better.

## Getting started

1. Read the [README](README.md) and the help documentation in
   [doc/build.txt](doc/build.txt).
2. Install the dev dependencies below.
3. Run `make check` to verify your setup.

## Prerequisites

| Tool | Version | Required for | Install |
| --- | --- | --- | --- |
| [Neovim](https://github.com/neovim/neovim) | stable (>= 0.9) | tests, dev | [releases](https://github.com/neovim/neovim/releases) |
| [StyLua](https://github.com/JohnnyMorganz/StyLua) | 2.4.1 | lint, format | [releases](https://github.com/JohnnyMorganz/StyLua/releases) |
| [lua-language-server](https://github.com/LuaLS/lua-language-server) | latest | typecheck | [releases](https://github.com/LuaLS/lua-language-server/releases) |

Tests bootstrap [mini.test](https://github.com/echasnovski/mini.test) into
`.tests/` via git on first run and use its built-in assertions. No manual
setup, luarocks, or hererocks build step is required.

## Make targets

| Target | Description |
| --- | --- |
| `make test` | Run all specs in `tests/` |
| `make test-one MODULE=config` | Run `tests/config_spec.lua` |
| `make lint` | Check formatting with StyLua |
| `make format` | Format Lua files with StyLua |
| `make typecheck` | Run lua-language-server over `lua/` |
| `make check` | Run lint + typecheck + tests |
| `make dev` | Launch Neovim with `repro/repro.lua` |
| `make clean` | Remove `.repro/` and `.tests/` |

## Writing tests

Specs live in `tests/` and use `describe`/`it` with luassert assertions:

```lua
---@module 'luassert'

local Config = require("build.config")

describe("build.config", function()
  before_each(function()
    Config.reset()
  end)

  it("uses make by default", function()
    assert.are.equal("make", Config.options.command)
  end)
end)
```

Keep tests deterministic: avoid real long-running builds, restore the working
directory if you change it, and clean up any temporary files.

## Workflow

1. Fork and clone the repository.
2. Create a branch (`git checkout -b feat/my-change`).
3. Make changes, add tests, and update `doc/build.txt` and README if needed.
4. Run `make format` and `make check`.
5. Commit with [conventional commits](https://www.conventionalcommits.org/)
   (`feat:`, `fix:`, `docs:`, `test:`, `refactor:`).
6. Open a pull request describing the change.

## CI

| Workflow | Trigger | Jobs |
| --- | --- | --- |
| `ci.yml` | Push/PR to `main` | StyLua lint, typecheck, tests (stable + nightly) |
| `release-github.yml` | Push to `main` | release-please PR, changelog, tag, and GitHub release |
| `release-luarocks.yml` | Tag `v*.*.*` | LuaRocks publish |

## Releases

Releases are managed by
[release-please](https://github.com/googleapis/release-please). It owns
`CHANGELOG.md`, `version.txt`, and `.release-please-manifest.json`, and derives
version bumps from conventional commit messages on `main`.

When a release PR is merged, release-please creates the `vX.Y.Z` tag and GitHub
release. That tag triggers `.github/workflows/release-luarocks.yml`, which
publishes to LuaRocks when `LUAROCKS_API_KEY` is configured.

The release workflow prefers a repository secret named `PAT` and falls back to
`GITHUB_TOKEN`. A PAT is optional, but needed if you want CI checks to run on
release PRs created by release-please.

## Bug reports

Reproduce with `nvim -u repro/repro.lua`, run `:checkhealth build`, and include
your config, steps, and any `.repro/` logs in the issue.
