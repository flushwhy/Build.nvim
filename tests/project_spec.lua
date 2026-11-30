---@module 'luassert'

local Project = require("build.project")

describe("build.project", function()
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

  it("finds a project file in the current directory", function()
    local dir = project()
    write(dir, Project.FILE, {
      "return {",
      '  command = "from-cwd",',
      "}",
    })

    local path = Project.find()

    assert.is_not_nil(path)
    assert.are.equal(1, vim.fn.filereadable(path))
    assert.are.equal(vim.fs.normalize(dir .. "/" .. Project.FILE), vim.fs.normalize(path))
  end)

  it("searches parent directories", function()
    local parent = project()
    write(parent, Project.FILE, {
      "return {",
      '  command = "from-parent",',
      "}",
    })

    local child = parent .. "/nested"
    vim.fn.mkdir(child, "p")
    dirs[#dirs + 1] = child
    vim.api.nvim_set_current_dir(child)

    local path = Project.find()

    assert.is_not_nil(path)
    assert.are.equal(vim.fs.normalize(parent .. "/" .. Project.FILE), vim.fs.normalize(path))
  end)

  it("loads valid Lua tables", function()
    local dir = project()
    write(dir, Project.FILE, {
      "return {",
      '  command = "from-file",',
      "  fps = 12,",
      "}",
    })
    local path = Project.find(dir)

    local opts = Project.load(path)

    assert.is_not_nil(opts)
    assert.are.equal("from-file", Project.command(opts))
    assert.are.equal(12, opts.fps)
  end)

  it("rejects invalid Lua and non-table returns", function()
    local dir = project()
    local path = dir .. "/" .. Project.FILE

    write(dir, Project.FILE, { "return {" })
    assert.is_nil(Project.load(path))

    write(dir, Project.FILE, { 'return "not a table"' })
    assert.is_nil(Project.load(path))
    assert.is_nil(Project.load(nil))
    assert.is_nil(Project.load(dir .. "/missing.lua"))
  end)

  it("resolves options and config path", function()
    local parent = project()
    write(parent, Project.FILE, {
      "return {",
      '  command = "resolved",',
      "  fps = 20,",
      "}",
    })

    local child = parent .. "/deep/child"
    vim.fn.mkdir(child, "p")
    dirs[#dirs + 1] = child
    vim.api.nvim_set_current_dir(child)

    local opts, path = Project.resolve()

    assert.is_not_nil(opts)
    assert.are.equal("resolved", Project.command(opts))
    assert.are.equal(20, opts.fps)
    assert.are.equal(vim.fs.normalize(parent .. "/" .. Project.FILE), vim.fs.normalize(path))
  end)

  it("returns nil values when no project file exists", function()
    project()

    local opts, path = Project.resolve()

    assert.is_nil(opts)
    assert.is_nil(path)
    assert.is_nil(Project.find())
  end)

  it("merges project options over a base table", function()
    local base = {
      command = "make",
      fps = 8,
      env = { CI = "0", SHELL = "/bin/sh" },
      ui = { width = 0.5, height = 0.5 },
    }
    local project_opts = {
      fps = 20,
      env = { CI = "1" },
      ui = { width = 0.7 },
    }

    local merged = Project.merge(base, project_opts)

    assert(merged ~= base)
    assert(merged ~= project_opts)
    assert.are.equal("make", merged.command)
    assert.are.equal(20, merged.fps)
    assert.are.equal("1", merged.env.CI)
    assert.are.equal("/bin/sh", merged.env.SHELL)
    assert.are.equal(0.7, merged.ui.width)
    assert.are.equal(0.5, merged.ui.height)
    assert.are.equal("0", base.env.CI)
    assert.are.equal(0.5, base.ui.width)
    assert.are.equal("1", project_opts.env.CI)
  end)

  it("handles invalid merge inputs", function()
    local base = { command = "make", env = { A = "1" } }

    assert.are.equal("make", Project.merge(base, nil).command)
    assert.are.equal("make", Project.merge(nil, { command = "make" }).command)
    assert.are.equal("1", Project.merge(base, "bad").env.A)
    assert.is_not_nil(Project.merge(nil, nil))
    assert.are.equal(0, vim.tbl_count(Project.merge(nil, nil)))
  end)

  it("reads only non-empty string commands", function()
    assert.are.equal("cargo build", Project.command({ command = "cargo build" }))
    assert.is_nil(Project.command({ command = "" }))
    assert.is_nil(Project.command({ command = 42 }))
    assert.is_nil(Project.command(nil))
    assert.is_nil(Project.command("make"))
  end)
end)
