local M = {}

local function basename(path)
  local name = path:gsub("\\", "/"):match("([^/]+)$")
  return name or path
end

local function unquote(token)
  if #token >= 2 then
    local first = token:sub(1, 1)
    local last = token:sub(-1)
    if (first == '"' and last == '"') or (first == "'" and last == "'") then
      return token:sub(2, -2)
    end
  end
  return token
end

local function next_token(str, i)
  local len = #str
  while i <= len and str:sub(i, i):match("%s") do
    i = i + 1
  end
  if i > len then
    return nil, i
  end

  local quote = str:sub(i, i)
  if quote == '"' or quote == "'" then
    i = i + 1
    local start = i
    while i <= len and str:sub(i, i) ~= quote do
      i = i + 1
    end
    local token = str:sub(start, i - 1)
    if i <= len then
      i = i + 1
    end
    return token, i
  end

  local start = i
  while i <= len and not str:sub(i, i):match("%s") do
    i = i + 1
  end
  return str:sub(start, i - 1), i
end

local function is_env_assignment(token)
  return type(token) == "string" and token:match("^[A-Za-z_][A-Za-z0-9_]*=") ~= nil
end

---Return the first executable token from a shell command string.
---@param command any
---@return string|nil
function M.executable(command)
  if type(command) ~= "string" then
    return nil
  end

  local i = 1
  while true do
    local token, next_i = next_token(command, i)
    if not token then
      return nil
    end
    i = next_i

    if is_env_assignment(token) then
      -- skip leading env assignments
    elseif token == "sudo" then
      -- skip sudo
    else
      local exe = unquote(token)
      if exe == "" then
        return nil
      end
      return exe
    end
  end
end

---@param command any
---@return { ok: boolean, executable: string|nil, name: string|nil, missing: boolean }
function M.check_command(command)
  local ok, exe = pcall(M.executable, command)
  if not ok then
    exe = nil
  end

  if type(exe) ~= "string" or exe == "" then
    return { ok = false, executable = nil, name = nil, missing = true }
  end

  local found = false
  ok, found = pcall(vim.fn.executable, exe)
  found = ok and found == 1

  return {
    ok = found,
    executable = exe,
    name = basename(exe),
    missing = not found,
  }
end

---@param commands any
---@return table[]
function M.check_commands(commands)
  if type(commands) ~= "table" then
    return {}
  end

  local out = {}
  local seen = {}
  for _, command in ipairs(commands) do
    local result = M.check_command(command)
    local key = result.executable or ("__nil__:" .. tostring(command))
    if not seen[key] then
      seen[key] = true
      out[#out + 1] = result
    end
  end
  return out
end

---@param tasks any
---@return string[]
function M.check_tasks(tasks)
  if type(tasks) ~= "table" then
    return {}
  end

  local issues = {}
  for _, task in ipairs(tasks) do
    local command = type(task) == "table" and task.command or nil
    local result = M.check_command(command)
    if result.missing then
      local label = type(task) == "table" and task.name or nil
      if type(label) ~= "string" or label == "" then
        label = type(task) == "table" and task.label or nil
      end
      if type(label) ~= "string" or label == "" then
        label = "unknown"
      end
      local name = result.name or "command"
      issues[#issues + 1] = ("task %s: %s not found in PATH"):format(label, name)
    end
  end
  return issues
end

---@param command any
---@return string
function M.report(command)
  local result = M.check_command(command)
  if result.ok then
    return ("default command found: %s"):format(result.name or result.executable)
  end
  local name = result.name or result.executable or "command"
  return ("%s is not on $PATH"):format(name)
end

---@param command any
---@return boolean
function M.is_available(command)
  return M.check_command(command).ok
end

return M
