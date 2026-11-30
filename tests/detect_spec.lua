---@module 'luassert'

local Detect = require("build.detect")

describe("build.detect", function()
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
    vim.fn.writefile(contents, dir .. "/" .. name)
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

  it("matches custom rule files with string commands", function()
    local dir = project()
    write(dir, "BUILDFILE", { "marker" })

    local command, info = Detect.find({ { "BUILDFILE", "mybuild --all" } })

    assert.are.equal("mybuild --all", command)
    assert.are.equal("BUILDFILE", info.file)
    assert.are.equal(vim.fs.normalize(dir), info.dir)
  end)

  it("supports resolver functions in custom rules", function()
    local dir = project()
    write(dir, ".custom", { "" })

    local command = Detect.find({
      {
        file = ".custom",
        resolve = function(found_dir)
          return "make -C " .. found_dir
        end,
      },
    })

    assert.are.equal("make -C " .. vim.fs.normalize(dir), command)
  end)

  it("supports a detector function", function()
    project()

    assert.are.equal(
      "fn-build",
      Detect.find(function()
        return "fn-build"
      end)
    )
  end)

  it("returns nil when disabled or when nothing matches", function()
    project()

    assert.is_nil(Detect.find(false))
    assert.is_nil(Detect.find({ { "__does_not_exist__", "nope" } }))
  end)

  it("detects Cargo projects", function()
    local dir = project()
    write(dir, "Cargo.toml", { "[package]" })

    local command, info = Detect.find(true)

    assert.are.equal("cargo build", command)
    assert.are.equal("Cargo.toml", info.file)
  end)

  it("detects Odin projects from .odin source files", function()
    local dir = project()
    write(dir, "main.odin", { "package main" })

    local command, info = Detect.find(true)

    assert.are.equal("odin build .", command)
    assert.are.equal("main.odin", info.file)
  end)

  it("detects other compiled language manifests", function()
    local cases = {
      { file = "build.zig", command = "zig build" },
      { file = "main.nimble", command = "nimble build" },
      { file = "v.mod", command = "v build ." },
      { file = "dub.json", command = "dub build" },
      { file = "dub.sdl", command = "dub build" },
      { file = "shard.yml", command = "shards build" },
      { file = "Package.swift", command = "swift build" },
      { file = "rebar.config", command = "rebar3 compile" },
      { file = "build.sbt", command = "sbt compile" },
      { file = "Project.toml", command = 'julia --project -e "using Pkg; Pkg.build()"' },
    }

    for _, case in ipairs(cases) do
      local dir = project()
      write(dir, case.file, { "" })
      assert.are.equal(case.command, Detect.find(true), case.file)
      vim.fn.delete(dir, "rf")
      dirs[#dirs] = nil
    end
  end)

  it("detects .NET projects from solution and project files", function()
    for _, file in ipairs({ "app.sln", "app.csproj" }) do
      local dir = project()
      write(dir, file, { "" })
      assert.are.equal("dotnet build", Detect.find(true), file)
      vim.fn.delete(dir, "rf")
      dirs[#dirs] = nil
    end
  end)

  it("detects Deno and Composer build scripts", function()
    local dir = project()
    write(dir, "deno.json", { '{"tasks":{"build":"deno run build.ts"}}' })
    assert.are.equal("deno task build", Detect.find(true))
    vim.fn.delete(dir, "rf")
    dirs[#dirs] = nil

    dir = project()
    write(dir, "composer.json", { '{"scripts":{"build":"php build.php"}}' })
    assert.are.equal("composer run-script build", Detect.find(true))
  end)

  it("prefers specific manifests over a generic Makefile", function()
    local dir = project()
    write(dir, "build.zig", { "" })
    write(dir, "Makefile", { "all:" })

    assert.are.equal("zig build", Detect.find(true))
  end)

  it("chooses the nearest directory", function()
    local parent = project()
    write(parent, "Makefile", { "all:" })

    local child = parent .. "/nested"
    vim.fn.mkdir(child, "p")
    dirs[#dirs + 1] = child
    vim.api.nvim_set_current_dir(child)
    write(child, "Cargo.toml", { "[package]" })

    local command = Detect.find(true)

    assert.are.equal("cargo build", command)
  end)

  it("uses the lockfile to pick a package manager", function()
    local dir = project()
    write(dir, "package.json", { '{"scripts":{"build":"tsc"}}' })
    write(dir, "yarn.lock", { "# yarn" })

    assert.are.equal("yarn run build", Detect.find(true))
  end)

  it("ignores package.json without a build script", function()
    local dir = project()
    write(dir, "package.json", { '{"scripts":{"test":"jest"}}' })
    write(dir, "Makefile", { "all:" })

    assert.are.equal("make", Detect.find(true))
  end)
end)
