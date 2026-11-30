---@module 'luassert'

local Tasks = require("build.tasks")

describe("build.tasks", function()
  local original_cwd
  local dirs = {}

  local function project()
    local dir = vim.fn.tempname() .. "/proj"
    vim.fn.mkdir(dir, "p")
    dirs[#dirs + 1] = dir
    vim.api.nvim_set_current_dir(dir)
    return dir
  end

  local function write(dir, name, contents)
    local path = dir .. "/" .. name
    vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")
    vim.fn.writefile(contents, path)
  end

  local function task(tasks, name)
    for _, value in ipairs(tasks) do
      if value.name == name then
        return value
      end
    end
    return nil
  end

  before_each(function()
    original_cwd = vim.fn.getcwd()
    dirs = {}
  end)

  after_each(function()
    if original_cwd then
      vim.api.nvim_set_current_dir(original_cwd)
    end
    for _, dir in ipairs(dirs) do
      vim.fn.delete(dir, "rf")
    end
  end)

  it("discovers package.json scripts with the lockfile's package manager", function()
    local dir = project()
    write(dir, "package.json", { '{"scripts":{"build":"tsc","test":"vitest"}}' })
    write(dir, "yarn.lock", { "" })

    local tasks = Tasks.discover({ root = dir })
    local build = task(tasks, "build")

    assert.is_not_nil(build)
    assert.are.equal("yarn run build", build.command)
    assert.are.equal("package.json", build.source)
    assert.are.equal("tsc", build.detail)
    assert.are.equal("yarn run test", task(tasks, "test").command)
  end)

  it("discovers Deno tasks and Composer scripts", function()
    local dir = project()
    write(dir, "deno.json", { '{"tasks":{"check":"deno check main.ts"}}' })
    write(dir, "composer.json", { '{"scripts":{"deploy":"php deploy.php"}}' })

    local tasks = Tasks.discover({ root = dir })
    local check = task(tasks, "check")
    local deploy = task(tasks, "deploy")

    assert.is_not_nil(check)
    assert.are.equal("deno task check", check.command)
    assert.are.equal("deno.json", check.source)
    assert.are.equal("deno check main.ts", check.detail)
    assert.is_not_nil(deploy)
    assert.are.equal("composer run-script deploy", deploy.command)
    assert.are.equal("composer.json", deploy.source)
  end)

  it("discovers Makefile targets and ignores special targets", function()
    local dir = project()
    write(dir, "Makefile", {
      ".PHONY: all build clean",
      "all: build",
      "build: main.o",
      "\tcc -o app main.o",
      "clean:",
    })

    local tasks = Tasks.discover({ root = dir })
    local build = task(tasks, "build")

    assert.is_nil(task(tasks, ".PHONY"))
    assert.is_not_nil(build)
    assert.are.equal("make build", build.command)
    assert.are.equal("makefile", build.source)
    assert.is_not_nil(task(tasks, "clean"))
  end)

  it("discovers justfile recipes with arguments", function()
    local dir = project()
    write(dir, "justfile", { "default:", "  just build", "build arg:", "  echo {{arg}}" })

    local tasks = Tasks.discover({ root = dir })
    local build = task(tasks, "build")

    assert.is_not_nil(build)
    assert.are.equal("just build", build.command)
    assert.are.equal("justfile", build.source)
    assert.is_not_nil(task(tasks, "default"))
  end)

  it("discovers pyproject.toml scripts from supported sections", function()
    local dir = project()
    write(dir, "pyproject.toml", {
      "[project.scripts]",
      'mycli = "pkg.cli:main"',
      "[tool.poetry.scripts]",
      "serve = 'pkg:serve' # local server",
      "[tool.hatch.scripts]",
      'lint = "ruff check ."',
    })

    local tasks = Tasks.discover({ root = dir })

    assert.are.equal("pkg.cli:main", task(tasks, "mycli").command)
    assert.are.equal("project.scripts", task(tasks, "mycli").detail)
    assert.are.equal("pkg:serve", task(tasks, "serve").command)
    assert.are.equal("tool.poetry.scripts", task(tasks, "serve").detail)
    assert.are.equal("ruff check .", task(tasks, "lint").command)
    assert.are.equal("pyproject.toml", task(tasks, "lint").source)
  end)

  it("discovers cargo aliases", function()
    local dir = project()
    write(dir, ".cargo/config.toml", { "[alias]", 'br = "build --release"' })

    local alias = task(Tasks.discover({ root = dir }), "br")

    assert.is_not_nil(alias)
    assert.are.equal("cargo br", alias.command)
    assert.are.equal("cargo", alias.source)
    assert.are.equal("build --release", alias.detail)
  end)

  it("discovers generic Odin build and run tasks", function()
    local dir = project()
    write(dir, "main.odin", { "package main" })

    local tasks = Tasks.discover({ root = dir })
    local build = task(tasks, "build")
    local run = task(tasks, "run")

    assert.is_not_nil(build)
    assert.are.equal("odin build .", build.command)
    assert.are.equal("generic", build.source)
    assert.are.equal("main.odin", build.detail)
    assert.is_not_nil(run)
    assert.are.equal("odin run .", run.command)
  end)

  it("discovers generic V and Zig run tasks", function()
    local dir = project()
    write(dir, "v.mod", { "Module { name: 'app' }" })
    write(dir, "build.zig", { 'const std = @import("std");' })

    local tasks = Tasks.discover({ root = dir })
    local run = task(tasks, "run")

    assert.is_not_nil(run)
    assert.is_true(run.command == "v run ." or run.command == "zig build run")
    assert.are.equal("generic", run.source)
  end)

  it("sorts by name, dedupes by name, and keeps the first source", function()
    local dir = project()
    write(dir, "package.json", { '{"scripts":{"z":"echo z","build":"echo build","a":"echo a"}}' })
    write(dir, "deno.json", { '{"tasks":{"build":"deno run build.ts"}}' })

    local tasks = Tasks.discover({ root = dir })
    local build = task(tasks, "build")

    assert.are.equal(3, #tasks)
    assert.are.equal("a", tasks[1].name)
    assert.are.equal("build", tasks[2].name)
    assert.are.equal("z", tasks[3].name)
    assert.are.equal("npm run build", build.command)
    assert.are.equal("package.json", build.source)
  end)

  it("finds tasks by name and defaults to build", function()
    local dir = project()
    write(dir, "package.json", { '{"scripts":{"build":"tsc","test":"vitest"}}' })

    assert.are.equal("npm run build", Tasks.find("build", { root = dir }).command)
    assert.are.equal("npm run test", Tasks.find("test", { root = dir }).command)
    assert.are.equal("npm run build", Tasks.find(nil, { root = dir }).command)
    assert.is_nil(Tasks.find("missing", { root = dir }))
  end)

  it("lists sorted names for completion", function()
    local dir = project()
    write(dir, "Makefile", { "zeta:", "alpha:" })
    vim.api.nvim_set_current_dir(dir)

    assert.are.same({ "alpha", "build", "zeta" }, Tasks.names())
    assert.are.same(Tasks.names(), Tasks.complete())
  end)

  it("falls back to detection only when no build task was found", function()
    local dir = project()
    write(dir, "Cargo.toml", { "[package]" })

    local tasks = Tasks.discover({ root = dir })
    local build = task(tasks, "build")

    assert.is_not_nil(build)
    assert.are.equal("cargo build", build.command)
    assert.are.equal("detect", build.source)

    write(dir, "package.json", { '{"scripts":{"build":"tsc"}}' })
    assert.are.equal("package.json", task(Tasks.discover({ root = dir }), "build").source)
  end)

  it("does not throw on malformed manifests", function()
    local dir = project()
    write(dir, "package.json", { "{ not json" })
    write(dir, "deno.json", { '{"tasks":' })
    write(dir, "pyproject.toml", { "[project.scripts]", "bad line" })
    write(dir, "Makefile", { "target: deps" })

    assert.has_no.errors(function()
      assert.is_not_nil(task(Tasks.discover({ root = dir }), "target"))
    end)
  end)
end)
