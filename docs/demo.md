# Demo

This transcript uses a small Rust project with `Cargo.toml` and the default
`flower` scene. Everything after `:Build` is the floating popup: the build's
stdout/stderr is captured and shown in the result panel rather than printed to
the terminal. `min_duration = 2500` keeps short builds on screen for at least
2.5 seconds.

## Running a build

```text
$ pwd
/home/dev/build-demo
$ ls
Cargo.toml  src
$ nvim src/main.rs
:Build cargo build
```

An explicit command after `:Build` always overrides auto-detection. The
animation frame below is flower frame 6/7; the status line matches the current
popup (`q` or `<Esc>` cancels while running).

```text
╭──────────────────────── build.nvim ────────────────────────╮
│                                                            │
│                        \   |   /                           │
│                       -- \(*) / --                         │
│                        /   |   \                           │
│                           |                                │
│                         \ | /                              │
│                          / \                               │
│                       ==============                       │
│                                                            │
│                       |  cargo build                       │
│          frame 6/7  |  0.4s  |  q/<Esc> to cancel          │
╰────────────────────────────────────────────────────────────╯
```

When `cargo build` exits, the animation is replaced by the result header and
the last `tail_lines` captured lines. Long lines are clipped from the left, so
the final Cargo line below shows its tail.

```text
╭──────────────────────── build.nvim ────────────────────────╮
│                                                            │
│                [OK] build succeeded in 2.5s                │
│                                                            │
│  +--------------------------------------------------------+│
│  |    Compiling build_demo v0.1.0 (/home/dev/build-demo)  |│
│  | warning: unused variable: `seed`                       |│
│  |   --> src/main.rs:12:9                                 |│
│  |    |                                                   |│
│  | 12 |     let seed = 42;                                |│
│  |    |         ^^^^^ help: prefix with underscore        |│
│  |    |                                                   |│
│  | warning: `build_demo` generated 1 warning              |│
│  | ` profile [unoptimized + debuginfo] target(s) in 0.42s |│
│  +--------------------------------------------------------+│
│                                                            │
│                      [q/<Esc>] close                       │
╰────────────────────────────────────────────────────────────╯
```

Press `q` or `<Esc>` to close the finished popup. On failure the header becomes
`[FAIL] build exited with code <code> after <seconds>s`, the output goes into
the quickfix list when `quickfix = true`, and the hint includes `:copen`. Set
`output_on_failure = true` to open the scrollable full-output panel
automatically, or run `:BuildOutput` at any time after a build.

## Inspecting the resolved command

`:BuildDetect` reports the command that `:Build` would use, including its
source. It does not start the build:

```text
:BuildDetect
build.nvim: cargo build  (from Cargo.toml)
```

With a `.build.nvim.lua` file, project config wins over detection:

```text
:BuildDetect
build.nvim: cargo build --release  (from .build.nvim.lua)
```

If nothing matches, it reports `build.nvim: no build command detected` and
`:Build` falls back to the configured `command`.

## Named tasks

Discovered scripts, targets, and recipes are available as tasks:

```text
:BuildTasks
```

This opens `vim.ui.select` with entries like:

```text
build  cargo build  (Cargo.toml)
test   cargo test   (Cargo.toml)
run    cargo run    (generic)
```

You can also call them directly, use completion, or repeat the last command:

```text
:Build test
:BuildLast
:BuildStatus
build.nvim: build: ok cargo test 2.1s
```

Task sources include `package.json`, `deno.json`, `composer.json`, `Makefile`,
`justfile`, `pyproject.toml`, `.cargo/config.toml`, and Odin/V/Zig markers.
