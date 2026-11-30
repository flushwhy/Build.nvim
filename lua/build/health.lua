---@class BuildNvim.Health
local M = {}

local function check_neovim()
  if vim.fn.has("nvim-0.9") == 1 then
    vim.health.ok("Neovim >= 0.9")
  else
    vim.health.error("build.nvim requires Neovim >= 0.9")
  end
end

local function check_jobstart()
  if vim.fn.exists("*jobstart") == 2 then
    vim.health.ok("jobstart() available")
  else
    vim.health.error("jobstart() not available")
  end
end

local function check_floats()
  local buf = vim.api.nvim_create_buf(false, true)
  local ok, win = pcall(vim.api.nvim_open_win, buf, false, {
    relative = "editor",
    row = 1,
    col = 1,
    width = 10,
    height = 3,
    style = "minimal",
  })

  if ok and win and win > 0 then
    vim.health.ok("floating windows available")
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
  else
    vim.health.error("floating windows could not be created")
  end
end

local function check_setup()
  if require("build").did_setup then
    vim.health.ok("setup() was called")
  else
    vim.health.error("setup() was not called. Call require('build').setup({}) in your config.")
  end
end

local function load_tools()
  local ok, tools = pcall(require, "build.tools")
  return ok and tools or nil
end

local function check_command()
  local cmd = require("build.config").options.command
  local tools = load_tools()

  if not tools then
    vim.health.warn("tool checks unavailable; build.tools could not be loaded")
    return
  end

  local result = tools.check_command(cmd)
  if result.ok then
    vim.health.ok(tools.report(cmd))
  else
    vim.health.warn(tools.report(cmd))
  end
end

local function check_project()
  local cfg = require("build.config").options
  if cfg.project_config == false then
    vim.health.ok("per-project config disabled")
    return
  end

  local ok, opts, path = pcall(function()
    return require("build").project()
  end)

  if not ok then
    vim.health.warn("per-project config could not be loaded")
  elseif path then
    vim.health.ok(("per-project config found: %s"):format(path))
    if opts and opts.command then
      vim.health.info(("project command: %s"):format(tostring(opts.command)))
    end
  else
    vim.health.info("no .build.nvim.lua found in the project tree")
  end
end

local function check_resolved_tools()
  local tools = load_tools()
  if not tools then
    return
  end

  local ok, command = pcall(function()
    return require("build").resolve()
  end)
  if not ok or not command then
    return
  end

  local result = tools.check_command(command)
  if result.ok then
    vim.health.ok(("resolved command tool found: %s"):format(result.executable))
  elseif result.executable then
    vim.health.warn(("%s is not on $PATH (resolved command: %s)"):format(result.executable, command))
  end
end

local function check_tasks()
  local tools = load_tools()
  local ok, found = pcall(function()
    return require("build.tasks").discover()
  end)

  if not ok then
    vim.health.warn("task discovery could not be loaded")
    return
  end

  if #found == 0 then
    vim.health.info("no named build tasks discovered")
    return
  end

  if not tools then
    vim.health.ok(("%d build tasks discovered (tool checks unavailable)"):format(#found))
    return
  end

  local issues = tools.check_tasks(found)
  if #issues == 0 then
    vim.health.ok(("%d build tasks discovered; executables available"):format(#found))
  else
    for _, issue in ipairs(issues) do
      vim.health.warn(issue)
    end
  end
end

local function check_animation()
  local Config = require("build.config")
  local Animations = require("build.animations")
  local animation = Config.options.animation

  if type(animation) == "string" then
    if animation == "none" or animation == "random" or Animations.scenes[animation] then
      vim.health.ok(("animation = %s"):format(animation))
    else
      vim.health.error(("unknown animation: %s"):format(animation))
    end
  elseif type(animation) == "table" or type(animation) == "function" then
    vim.health.ok("animation = custom frames")
  else
    vim.health.error("animation must be a string, table, or function")
  end
end

local function check_detect()
  local detect = require("build.config").options.detect

  if detect == false or detect == true then
    vim.health.ok(("detect = %s"):format(tostring(detect)))
  elseif type(detect) == "table" or type(detect) == "function" then
    vim.health.ok("detect = custom detector")
  else
    vim.health.error("detect must be a boolean, table, or function")
  end
end

---Health check called by `:checkhealth build`
function M.check()
  vim.health.start("build.nvim")

  check_neovim()
  check_jobstart()
  check_floats()
  check_setup()
  check_command()
  check_project()
  check_resolved_tools()
  check_tasks()
  check_animation()
  check_detect()
end

return M
