local config = require("build.config")
local ui = require("build.ui")
local output = require("build.output")
local runner = require("build.runner")
local animations = require("build.animations")
local detect = require("build.detect")
local project = require("build.project")
local tasks = require("build.tasks")
local history = require("build.history")

local uv = vim.uv or vim.loop
local M = {}

local spinners = { "|", "/", "-", "\\" }
local current = nil
local mapped_key = nil
local last_result = nil

M.did_setup = false

local function emit(name, data)
  vim.api.nvim_exec_autocmds("User", { pattern = name, data = data })
end

local function now()
  return uv.hrtime() / 1e9
end

local function stop_timer(session)
  if session.timer then
    session.timer:stop()
    session.timer:close()
    session.timer = nil
  end
end

local function apply_keymap(cfg)
  if mapped_key and mapped_key ~= cfg.keymap then
    pcall(vim.keymap.del, "n", mapped_key)
  end

  if not cfg.keymap or cfg.keymap == "" then
    mapped_key = nil
    return
  end

  vim.keymap.set("n", cfg.keymap, function()
    M.build()
  end, { desc = "Run build with animation", silent = true })
  mapped_key = cfg.keymap
end

function M.setup(opts)
  config.setup(opts)
  history.set_limit(config.options.history_limit)
  apply_keymap(config.options)
  M.did_setup = true
end

local function render(session)
  if current ~= session or not session.active then
    return
  end

  local elapsed = now() - session.start
  local frames = session.frames
  local frame = 1
  local total = frames and #frames or 0
  local fps = session.cfg.fps or 8

  if total > 0 then
    frame = ((math.floor(elapsed * fps) + (session.frame_offset or 1) - 1) % total) + 1
  end

  ui.update({
    frames = frames,
    frame = frame,
    total = total,
    elapsed = elapsed,
    spinner = spinners[(math.floor(elapsed * fps) % #spinners) + 1],
    command = session.command,
  })
end

local function open_output(payload)
  local ok, title = pcall(output.title, payload)
  local cfg = config.options
  output.open(payload.output or {}, {
    title = ok and title or nil,
    max_width = cfg.output_max_width,
  })
end

local function finish(session, result)
  if current ~= session or not session.active then
    return
  end

  session.active = false
  stop_timer(session)
  current = nil
  history.clear_running()

  local cfg = session.cfg
  local payload = vim.tbl_extend("force", {
    command = session.command,
    elapsed = now() - session.start,
  }, result)

  last_result = payload
  history.record(payload)

  if cfg.quickfix and result.code ~= 0 and result.code ~= 130 then
    local lines = result.output or {}
    if #lines > 0 then
      vim.fn.setqflist({}, " ", {
        title = "build.nvim: " .. session.command,
        lines = lines,
        efm = vim.o.errorformat,
      })
    end
  end

  ui.finish(payload, cfg)

  if cfg.output_on_failure and not payload.ok and not payload.cancelled then
    vim.schedule(function()
      open_output(payload)
    end)
  end

  emit("BuildNvimDone", payload)

  local cb = payload.ok and cfg.on_success or cfg.on_failure
  if type(cb) == "function" then
    pcall(cb, payload)
  end
end

function M.detect(force)
  if force then
    return detect.find(true)
  end
  local opt = config.options.detect
  return detect.find(opt == true and true or opt)
end

local function is_absolute(path)
  return path:sub(1, 1) == "/" or path:sub(1, 1) == "\\" or path:match("^%a:[\\/]") ~= nil
end

local function resolve_path(root, value)
  if not value or value == "" then
    return nil
  end

  value = vim.fs.normalize(value)
  if is_absolute(value) then
    return value
  end

  if root then
    return vim.fs.normalize(root .. "/" .. value:gsub("^[\\/]", ""))
  end

  return vim.fn.fnamemodify(value, ":p")
end

local function load_project(cfg)
  if cfg.project_config == false then
    return nil, nil
  end

  local ok, opts, path = pcall(project.resolve)
  if not ok then
    return nil, nil
  end
  return opts, path
end

local function resolve_command(cmd, cfg)
  local project_opts, project_path = load_project(cfg)

  if cmd and cmd ~= "" then
    if cfg.tasks ~= false then
      local ok, task = pcall(tasks.find, cmd)
      if ok and task and task.command then
        if cfg.task_notify then
          vim.notify(
            ("build.nvim: task '%s' -> '%s' (%s)"):format(cmd, task.command, task.source or "task"),
            vim.log.levels.INFO
          )
        end
        return task.command, project_opts, project_path
      end
    end
    return cmd, project_opts, project_path
  end

  if project_opts then
    local found = project.command(project_opts)
    if found then
      if cfg.detect_notify then
        vim.notify(("build.nvim: detected '%s' from %s"):format(found, project.FILE), vim.log.levels.INFO)
      end
      return found, project_opts, project_path
    end
  end

  if cfg.detect then
    local found, info = detect.find(cfg.detect)
    if found then
      if cfg.detect_notify then
        local source = info and info.file or info and info.source or "detector"
        vim.notify(("build.nvim: detected '%s' from %s"):format(found, source), vim.log.levels.INFO)
      end
      return found, project_opts, project_path
    end
  end

  return cfg.command, project_opts, project_path
end

---Resolve the command that `:Build` would use, including project and task rules.
function M.resolve(cmd)
  local resolved, project_opts, project_path = resolve_command(cmd, config.options)
  local info = project_path and { file = project.FILE, dir = vim.fs.dirname(project_path) } or nil
  return resolved, info, project_opts
end

function M.build(cmd)
  local base_cfg = config.options
  local resolved, project_opts, project_path = resolve_command(cmd, base_cfg)
  local cfg = config.normalize(project.merge(base_cfg, project_opts or {}))

  local root = project_path and vim.fs.dirname(vim.fs.normalize(project_path)) or nil
  local cwd = resolve_path(root, project_opts and project_opts.cwd) or root
  local env = project_opts and project_opts.env or nil

  if current then
    M.cancel()
  end

  local frames = animations.resolve(cfg.animation)
  local frame_count = frames and #frames or 0
  local frame_offset = (cfg.random_start and frame_count > 0) and math.random(frame_count) or 1

  local session = {
    active = true,
    start = now(),
    command = resolved,
    frames = frames,
    frame_offset = frame_offset,
    cfg = cfg,
    cwd = cwd,
    env = env,
    project_path = project_path,
    timer = nil,
    job = nil,
  }
  current = session
  history.set_running({ command = resolved })
  emit("BuildNvimStart", { command = resolved, cwd = cwd })

  ui.open(cfg)

  local ui_state = ui.get_state()
  if ui_state then
    local function close_or_cancel()
      if current == session then
        M.cancel()
      else
        ui.close()
      end
    end
    vim.keymap.set("n", "q", close_or_cancel, {
      buffer = ui_state.buf,
      nowait = true,
      silent = true,
    })
    vim.keymap.set("n", "<Esc>", close_or_cancel, {
      buffer = ui_state.buf,
      nowait = true,
      silent = true,
    })
  end

  render(session)

  local interval = math.max(1, math.floor(1000 / (cfg.fps or 8)))
  local timer = uv.new_timer()
  ---@cast timer any
  if timer then
    session.timer = timer
    timer:start(interval, interval, function()
      vim.schedule(function()
        render(session)
      end)
    end)
  end

  session.job = runner.run({
    command = resolved,
    cwd = cwd,
    env = env,
    on_exit = function(result)
      local elapsed = now() - session.start
      local wait = math.max(0, (cfg.min_duration or 0) - elapsed * 1000)
      local function done()
        vim.schedule(function()
          finish(session, result)
        end)
      end
      if wait <= 0 then
        done()
      else
        vim.defer_fn(done, wait)
      end
    end,
  })

  return session
end

function M.cancel()
  local session = current
  if not session then
    return
  end

  current = nil
  session.active = false
  stop_timer(session)
  runner.stop(session.job)
  history.clear_running()

  local payload = {
    command = session.command,
    elapsed = now() - session.start,
    ok = false,
    code = 130,
    cancelled = true,
    output = {},
  }
  last_result = payload
  history.record(payload)
  ui.finish(payload, session.cfg)
  emit("BuildNvimCancel", { command = session.command })
  emit("BuildNvimDone", payload)
end

function M.dismiss()
  ui.close()
end

function M.is_running()
  return current ~= nil
end

function M.set_animation(name)
  config.options.animation = name
end

function M.scenes()
  return animations.names()
end

function M.tasks()
  local ok, found = pcall(tasks.discover)
  return ok and found or {}
end

function M.task_names()
  local ok, names = pcall(tasks.names)
  return ok and names or {}
end

function M.project()
  local opts, path = project.resolve()
  return opts, path
end

function M.history()
  return history.all()
end

function M.last()
  return history.last()
end

function M.status()
  return history.status()
end

function M.statusline(opts)
  return history.format(opts)
end

function M.show_output()
  if not last_result then
    vim.notify("build.nvim: no build result yet", vim.log.levels.WARN)
    return nil
  end
  return open_output(last_result)
end

M.config = config

return M
