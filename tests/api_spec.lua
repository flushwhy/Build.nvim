---@module 'luassert'

local Build = require("build")
local history = require("build.history")
local ui = require("build.ui")

describe("build.nvim API", function()
  local original_cwd
  local dirs = {}

  local function temp_project()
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
    Build.setup({
      keymap = false,
      detect = false,
      animation = "none",
      min_duration = 0,
      task_notify = false,
    })
  end)

  after_each(function()
    if Build.is_running() then
      Build.cancel()
    end
    if original_cwd then
      vim.api.nvim_set_current_dir(original_cwd)
    end
    for _, dir in ipairs(dirs) do
      vim.fn.delete(dir, "rf")
    end
  end)

  it("records that setup was called", function()
    assert.is_true(Build.did_setup)
  end)

  it("lists the built-in scenes", function()
    local scenes = Build.scenes()

    assert.is_true(vim.tbl_contains(scenes, "flower"))
    assert.is_true(vim.tbl_contains(scenes, "stickman"))
  end)

  it("changes animations at runtime", function()
    Build.set_animation("stickman")

    assert.are.equal("stickman", Build.config.options.animation)
  end)

  it("reports no active build initially", function()
    assert.is_false(Build.is_running())
  end)

  it("installs a normal-mode mapping when configured", function()
    Build.setup({ keymap = "<leader>x" })

    assert.is_true(vim.fn.maparg("<leader>x", "n") ~= "")
    pcall(vim.keymap.del, "n", "<leader>x")
  end)

  it("uses the configured command when detection is off", function()
    Build.setup({ command = "echo configured", detect = false, keymap = false })
    local session = Build.build()

    assert.are.equal("echo configured", session.command)
    Build.cancel()
  end)

  it("lets an explicit command override the default", function()
    local session = Build.build("echo explicit")

    assert.are.equal("echo explicit", session.command)
    Build.cancel()
  end)

  it("focuses the popup and lets q cancel then close it", function()
    Build.setup({ keymap = false, detect = false, animation = "none", min_duration = 2000 })
    Build.build("echo quick")
    local st = ui.get_state()

    assert.is_true(vim.api.nvim_get_current_win() == st.win)

    local q
    for _, mapping in ipairs(vim.api.nvim_buf_get_keymap(st.buf, "n")) do
      if mapping.lhs == "q" then
        q = mapping.callback
      end
    end
    assert.is_not_nil(q)

    q()
    assert.is_false(Build.is_running())
    assert.is_true(ui.is_open())

    q()
    assert.is_false(ui.is_open())
  end)

  it("starts animations from a random frame by default", function()
    Build.setup({ keymap = false, detect = false, animation = "flower", min_duration = 2000 })
    local session = Build.build("echo quick")

    assert.is_true(session.frame_offset >= 1)
    assert.is_true(session.frame_offset <= #session.frames)
    Build.cancel()
  end)

  it("prefers a project config over the detector and global command", function()
    Build.setup({ keymap = false, detect = true, animation = "none", min_duration = 0, task_notify = false })
    local dir = temp_project()
    write(dir, ".build.nvim.lua", { 'return { command = "echo project", animation = "rocket" }' })
    write(dir, "Makefile", { "all:" })

    local command, info = Build.resolve()

    assert.are.equal("echo project", command)
    assert.are.equal(".build.nvim.lua", info.file)

    local session = Build.build()
    assert.are.equal("echo project", session.command)
    assert.are.equal("rocket", session.cfg.animation)
    assert.are.equal(vim.fs.normalize(dir), session.cwd)
  end)

  it("lets an explicit shell command override project config", function()
    local dir = temp_project()
    write(dir, ".build.nvim.lua", { 'return { command = "echo project" }' })
    write(dir, "package.json", { '{"scripts":{"test":"vitest"}}' })

    assert.are.equal("echo explicit", Build.resolve("echo explicit"))
    assert.are.equal("npm run test", Build.resolve("test"))
    assert.are.equal("echo project", Build.resolve())

    local session = Build.build("echo explicit")
    assert.are.equal("echo explicit", session.command)
  end)

  it("resolves single-word task names", function()
    local dir = temp_project()
    write(dir, "package.json", { '{"scripts":{"test":"vitest"}}' })

    assert.are.equal("npm run test", Build.resolve("test"))

    local session = Build.build("test")
    assert.are.equal("npm run test", session.command)
  end)

  it("records history and status for cancelled builds", function()
    history.clear()
    Build.build("echo one")

    assert.are.equal("running", Build.status().state)

    Build.cancel()

    assert.is_true(history.last().cancelled)
    assert.are.equal("cancelled", Build.status().state)
    assert.are.equal(1, history.count())
  end)
end)
