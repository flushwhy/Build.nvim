local M = {}

M.FILE = ".build.nvim.lua"

-- Supported keys in a `.build.nvim.lua` file (all optional):
--   command, cwd, env, animation, fps, min_duration, random_start,
--   width, height, border, title, tail_lines, quickfix, detect,
--   detect_notify, keymap, on_success, on_failure.
-- Unknown keys are harmless; `M.merge` keeps them but the plugin ignores them.

local function normalize(path)
  if not path or path == "" then
    return nil
  end

  local ok, absolute = pcall(vim.fn.fnamemodify, path, ":p")
  local value = ok and type(absolute) == "string" and absolute ~= "" and absolute or path
  value = vim.fs.normalize and vim.fs.normalize(value) or value:gsub("\\", "/")

  -- Keep filesystem roots intact while removing cosmetic trailing separators.
  local stripped = value:gsub("[\\/]+$", "")
  if stripped == "" or stripped:match("^%a:$") then
    return value
  end
  return stripped
end

local function join(dir, name)
  return dir:gsub("[\\/]$", "") .. "/" .. name
end

local function chain(root)
  local out, seen = {}, {}
  local dir = normalize(root)
  local guard = 0

  while dir and dir ~= "" and not seen[dir] and guard < 64 do
    seen[dir] = true
    out[#out + 1] = dir

    local parent = vim.fs.dirname(dir)
    if not parent or parent == dir then
      break
    end

    dir = normalize(parent)
    guard = guard + 1
  end

  return out
end

local function is_under(dir, parent)
  if dir == parent then
    return true
  end
  local base = parent:gsub("[\\/]$", "")
  return dir:sub(1, #base) == base and dir:sub(#base + 1, #base + 1):match("[\\/]") ~= nil
end

local function candidate_dirs(root)
  if root ~= nil then
    if type(root) ~= "string" then
      return {}
    end
    return chain(root)
  end

  local cwd = normalize(vim.fn.getcwd())
  local name = vim.api.nvim_buf_get_name(0)
  local buf_dir = name ~= "" and normalize(vim.fs.dirname(name)) or nil

  local dirs, seen = {}, {}
  local function append(list)
    for _, dir in ipairs(list) do
      if not seen[dir] then
        seen[dir] = true
        dirs[#dirs + 1] = dir
      end
    end
  end

  -- Only look at the buffer's own tree when it is outside the working directory.
  if buf_dir and buf_dir ~= "" and cwd and not is_under(buf_dir, cwd) then
    append(chain(buf_dir))
  end
  if cwd then
    append(chain(cwd))
  end

  return dirs
end

local function safe_copy(value)
  if type(value) ~= "table" then
    return nil
  end

  local ok, copy = pcall(vim.deepcopy, value)
  if ok and type(copy) == "table" then
    return copy
  end
  return {}
end

--- Search upward for the nearest project config file.
---@param root string? Directory (or file path) to start from. Defaults to cwd/buffer dir.
---@return string? path
function M.find(root)
  for _, dir in ipairs(candidate_dirs(root)) do
    local path = join(dir, M.FILE)
    if vim.fn.filereadable(path) == 1 then
      return path
    end
  end
  return nil
end

--- Safely execute a Lua config file. Never throws.
---@param path string?
---@return table? opts
function M.load(path)
  if type(path) ~= "string" or path == "" then
    return nil
  end

  local ok, opts = pcall(dofile, path)
  if not ok or type(opts) ~= "table" then
    return nil
  end
  return opts
end

--- Find and load the nearest project config.
---@param root string?
---@return table? opts, string? path
function M.resolve(root)
  local path = M.find(root)
  if not path then
    return nil, nil
  end
  return M.load(path), path
end

--- Merge `project` over `base` without mutating either input.
---@param base table?
---@param project table?
---@return table
function M.merge(base, project)
  local base_valid = type(base) == "table"
  local project_valid = type(project) == "table"

  if not base_valid and not project_valid then
    return {}
  end
  if not base_valid then
    return safe_copy(project) or {}
  end
  if not project_valid then
    return safe_copy(base) or {}
  end

  local left = safe_copy(base) or {}
  local right = safe_copy(project) or {}
  local ok, merged = pcall(vim.tbl_deep_extend, "force", left, right)
  if ok and type(merged) == "table" then
    return merged
  end
  return left
end

--- Extract a usable build command from a config table.
---@param opts table?
---@return string? command
function M.command(opts)
  if type(opts) ~= "table" then
    return nil
  end

  local ok, value = pcall(function()
    return opts.command
  end)
  if not ok or type(value) ~= "string" or value == "" then
    return nil
  end
  return value
end

return M
