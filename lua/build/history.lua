-- Build history and a small statusline-friendly view of the latest build.
-- This module keeps no references to output buffers, only compact snapshots.

local M = {}

M.limit = 50

local entries = {}
local running = nil
local running_clock = os.clock

local function copy(t)
  local out = {}
  for k, v in pairs(t) do
    out[k] = v
  end
  return out
end

local function hrtime()
  local uv = vim and (vim.uv or vim.loop)
  if uv and uv.hrtime then
    return uv.hrtime() / 1e9
  end
  return os.clock()
end

local function trim()
  while #entries > M.limit do
    table.remove(entries, 1)
  end
end

local function output_size(output)
  if type(output) == "table" or type(output) == "string" then
    return #output
  end
  return 0
end

function M.set_limit(n)
  if type(n) ~= "number" or n ~= n then
    return M.limit
  end
  M.limit = math.max(0, math.floor(n))
  trim()
  return M.limit
end

function M.record(payload)
  payload = payload or {}

  local entry = {
    command = payload.command or "",
    ok = not not payload.ok,
    code = payload.code,
    elapsed = payload.elapsed or 0,
    cancelled = not not payload.cancelled,
    time = os.time(),
    output_size = output_size(payload.output),
  }

  entries[#entries + 1] = entry
  trim()
  return copy(entry)
end

function M.all()
  local out = {}
  for i, entry in ipairs(entries) do
    out[i] = copy(entry)
  end
  return out
end

function M.last()
  local entry = entries[#entries]
  return entry and copy(entry) or nil
end

function M.clear()
  for i = #entries, 1, -1 do
    entries[i] = nil
  end
end

function M.count()
  return #entries
end

function M.set_running(session)
  session = session or {}

  running = {
    command = session.command,
    start = session.start or os.clock(),
  }
  -- A supplied start comes from init.lua's hrtime based clock; a defaulted
  -- start is CPU time, so each is paired with the clock that produced it.
  running_clock = type(session.start) == "number" and hrtime or os.clock
end

function M.clear_running()
  running = nil
  running_clock = os.clock
end

function M.status()
  local last = M.last()

  if running then
    return {
      state = "running",
      command = running.command,
      elapsed = math.max(0, running_clock() - running.start),
      last = last,
    }
  end

  if not last then
    return {
      state = "idle",
      elapsed = 0,
      last = nil,
    }
  end

  local state = last.cancelled and "cancelled" or (last.ok and "success" or "failure")
  return {
    state = state,
    command = last.command,
    elapsed = last.elapsed,
    ok = last.ok,
    code = last.code,
    last = last,
  }
end

local function join(parts)
  local out = {}
  for _, part in ipairs(parts) do
    if part ~= nil and part ~= "" then
      out[#out + 1] = tostring(part)
    end
  end
  return table.concat(out, " ")
end

local function truncate(command, max_command)
  if type(max_command) ~= "number" or max_command < 1 then
    return command
  end

  local max = math.floor(max_command)
  if #command <= max then
    return command
  end
  if max <= 3 then
    return command:sub(1, max)
  end
  return command:sub(1, max - 3) .. "..."
end

function M.format(opts)
  opts = opts or {}

  local status = M.status()
  local command = truncate(status.command or "", opts.max_command)
  local text

  if status.state == "running" then
    local seconds = math.max(0, math.floor(status.elapsed or 0))
    text = join({ "running", command, string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60) })
  elseif status.state == "success" then
    text = join({ "ok", command, string.format("%.1fs", status.elapsed or 0) })
  elseif status.state == "failure" then
    text = join({ "fail", command, "exit " .. tostring(status.code or 1) })
  elseif status.state == "cancelled" then
    text = join({ "cancelled", command })
  else
    text = "idle"
  end

  if opts.style == "short" then
    return text
  end
  return "build: " .. text
end

function M.export()
  return {
    entries = M.all(),
    running = running and copy(running) or nil,
  }
end

return M
