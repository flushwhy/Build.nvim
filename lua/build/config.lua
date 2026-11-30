local M = {}

M.defaults = {
  -- Default shell command used when `:Build` is called without arguments.
  command = "make",

  -- false: always use `command`. true: auto-detect from project files.
  -- Can also be a table of custom detection rules or a function returning a command.
  detect = false,
  detect_notify = true,

  -- Per-project `.build.nvim.lua` overrides global settings when present.
  -- Command priority: :Build {cmd} -> project file -> detector -> `command`.
  project_config = true,

  -- Discover named tasks for `:Build {task}` (test, dev, lint, ...).
  tasks = true,
  task_notify = true,

  -- Animation scene name, "none", "random", a table of frames, or a factory.
  animation = "flower",

  -- Animation speed and minimum on-screen time (so fast builds still show a few frames).
  fps = 8,
  min_duration = 2500,
  random_start = true,

  -- Floating window geometry (ratios of the editor) and appearance.
  width = 0.55,
  height = 0.55,
  border = "rounded",
  title = " build.nvim ",

  -- How many trailing output lines to show in the result panel.
  tail_lines = 12,

  -- Open the full output panel automatically when a build fails.
  output_on_failure = false,
  output_max_width = nil, -- optional per-line tail truncation width

  -- Put failed build output into the quickfix list using &errorformat.
  quickfix = true,

  -- Remember this many past build results for `:BuildLast` and `Build.status()`.
  history_limit = 50,

  -- Normal-mode mapping for the default build command. Set to false to disable.
  keymap = "<leader>b",

  on_success = nil,
  on_failure = nil,
}

M.options = vim.deepcopy(M.defaults)

local VALID_ANIMATIONS = {
  flower = true,
  stickman = true,
  asciimation = true,
  random = true,
  none = true,
}

-- Scene modules are loaded dynamically so config validation stays in sync with
-- scenes added in lua/build/scenes/.
local ok, animations = pcall(require, "build.animations")
if ok then
  for _, name in ipairs(animations.names()) do
    VALID_ANIMATIONS[name] = true
  end
end

local function positive_number(value, fallback, minimum, maximum)
  value = tonumber(value)
  if not value then
    return fallback
  end
  return math.max(minimum, math.min(maximum, value))
end

---Clamp and normalize numeric options. Safe for global and per-project configs.
function M.normalize(opts)
  opts = opts or {}
  opts.fps = math.floor(positive_number(opts.fps, 8, 1, 60))
  opts.min_duration = positive_number(opts.min_duration, 2500, 0, math.huge)
  opts.tail_lines = math.floor(positive_number(opts.tail_lines, 12, 1, math.huge))
  opts.history_limit = math.floor(positive_number(opts.history_limit, 50, 1, 500))
  return opts
end

function M.setup(opts)
  opts = opts or {}

  for key, _ in pairs(opts) do
    if M.defaults[key] == nil then
      vim.notify("build.nvim: unknown option '" .. key .. "'", vim.log.levels.WARN)
    end
  end

  M.options = M.normalize(vim.tbl_deep_extend("force", vim.deepcopy(M.defaults), opts))

  local anim = M.options.animation
  if type(anim) == "string" and not VALID_ANIMATIONS[anim] then
    vim.notify("build.nvim: unknown animation '" .. anim .. "', using 'flower'", vim.log.levels.WARN)
    M.options.animation = "flower"
  end
end

function M.reset()
  M.options = vim.deepcopy(M.defaults)
end

return M
