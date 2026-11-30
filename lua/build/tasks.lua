local M = {}

local function add(tasks, seen, name, command, source, detail)
  if type(name) ~= "string" or name == "" or type(command) ~= "string" or command == "" then
    return
  end
  if seen[name] then
    return
  end

  seen[name] = true
  tasks[#tasks + 1] = { name = name, command = command, source = source, detail = detail }
end

local function normalize(path)
  if vim.fs and vim.fs.normalize then
    return vim.fs.normalize(path)
  end
  return (path:gsub("\\", "/"))
end

local function join(dir, name)
  return dir:gsub("[\\/]$", "") .. "/" .. name
end

local function find_first(dir, names)
  for _, name in ipairs(names) do
    local path = join(dir, name)
    if name:find("[*?%[]") then
      local matches = vim.fn.glob(path, true, true, true)
      for _, match in ipairs(matches) do
        if vim.fn.filereadable(match) == 1 then
          return match:match("[^\\/]+$")
        end
      end
    elseif vim.fn.filereadable(path) == 1 then
      return name
    end
  end
  return nil
end

local function read_lines(path)
  if vim.fn.filereadable(path) ~= 1 then
    return nil
  end
  local ok, lines = pcall(vim.fn.readfile, path)
  if ok and type(lines) == "table" then
    return lines
  end
  return nil
end

local function read_json(dir, name)
  local lines = read_lines(join(dir, name))
  if not lines or not vim.json or not vim.json.decode then
    return nil
  end
  local ok, data = pcall(vim.json.decode, table.concat(lines, "\n"))
  if ok and type(data) == "table" then
    return data
  end
  return nil
end

local function trim(value)
  return (value:gsub("^%s*(.-)%s*$", "%1"))
end

local function json_entries(tasks, seen, dir, filename, field, source, command_for)
  local data = read_json(dir, filename)
  local entries = data and data[field]
  if type(entries) ~= "table" then
    return
  end

  for name, command in pairs(entries) do
    if type(name) == "string" and type(command) == "string" and command ~= "" then
      local full = command_for(name)
      add(tasks, seen, name, full, source, command)
    end
  end
end

local function package_manager(dir)
  if find_first(dir, { "bun.lockb", "bun.lock" }) then
    return "bun"
  elseif find_first(dir, { "pnpm-lock.yaml" }) then
    return "pnpm"
  elseif find_first(dir, { "yarn.lock" }) then
    return "yarn"
  end
  return "npm"
end

local function make_tasks(tasks, seen, dir)
  local filename = find_first(dir, { "Makefile", "makefile", "GNUmakefile" })
  local lines = filename and read_lines(join(dir, filename))
  if not lines then
    return
  end

  for _, line in ipairs(lines) do
    if not line:match("^[%s\t]") then
      local clean = line:gsub("%s*#.*$", "")
      local target, rest = clean:match("^%s*([%w_%.%/%-]+)%s*:([^=].*)$")
      if not target then
        target, rest = clean:match("^%s*([%w_%.%/%-]+)%s*:%s*$")
      end
      if target and not target:match("^%.") then
        add(tasks, seen, target, "make " .. target, "makefile", trim(rest or "") ~= "" and trim(rest) or filename)
      end
    end
  end
end

local function just_tasks(tasks, seen, dir)
  local filename = find_first(dir, { "justfile", "Justfile" })
  local lines = filename and read_lines(join(dir, filename))
  if not lines then
    return
  end

  for _, line in ipairs(lines) do
    if not line:match("^[%s\t]") then
      local clean = line:gsub("%s*#.*$", "")
      local recipe = clean:match("^%s*([%w_%.%-]+)%s*[^:]-:%s*$")
      if recipe then
        add(tasks, seen, recipe, "just " .. recipe, "justfile", filename)
      end
    end
  end
end

local function toml_value(raw)
  local value = trim(raw)
  value = value:gsub("%s+#.*$", "")
  value = trim(value)

  local quote = value:sub(1, 1)
  if (quote == '"' or quote == "'") and value:sub(-1) == quote and #value >= 2 then
    value = value:sub(2, -2)
  end
  if value == "" then
    return nil
  end
  return value
end

local function toml_entries(tasks, seen, dir, filenames, sections, source, command_for, detail_for)
  local filename = find_first(dir, filenames)
  local lines = filename and read_lines(join(dir, filename))
  if not lines then
    return
  end

  local current = nil
  for _, line in ipairs(lines) do
    local trimmed = trim(line)
    if trimmed ~= "" and not trimmed:match("^#") then
      local section = trimmed:match("^%[([^%]]+)%]")
      if section then
        current = trim(section)
      elseif current and sections[current] then
        local key, raw = trimmed:match("^([%w_%.%-]+)%s*=%s*(.-)$")
        local value = key and toml_value(raw)
        if key and value then
          add(tasks, seen, key, command_for(key, value), source, detail_for(current, value, filename))
        end
      end
    end
  end
end

local function generic_tasks(tasks, seen, dir)
  local marker = find_first(dir, { "*.odin" })
  if marker then
    add(tasks, seen, "build", "odin build .", "generic", marker)
    add(tasks, seen, "run", "odin run .", "generic", marker)
  end

  marker = find_first(dir, { "v.mod", "*.v" })
  if marker then
    add(tasks, seen, "run", "v run .", "generic", marker)
  end

  marker = find_first(dir, { "build.zig" })
  if marker then
    add(tasks, seen, "run", "zig build run", "generic", marker)
  end
end

local function detected_task(tasks, seen)
  if seen.build then
    return
  end

  local ok, command, info = pcall(function()
    return require("build.detect").find(true)
  end)
  if not ok or type(command) ~= "string" or command == "" then
    return
  end

  local detail = type(info) == "table" and (info.file or info.source) or nil
  add(tasks, seen, "build", command, "detect", detail)
end

function M.discover(opts)
  opts = type(opts) == "table" and opts or {}
  local root = opts.root and tostring(opts.root) or vim.fn.getcwd()
  if root == "" then
    root = vim.fn.getcwd()
  end
  root = normalize(root)

  local tasks, seen = {}, {}

  json_entries(tasks, seen, root, "package.json", "scripts", "package.json", function(name)
    return package_manager(root) .. " run " .. name
  end)
  json_entries(tasks, seen, root, "deno.json", "tasks", "deno.json", function(name)
    return "deno task " .. name
  end)
  json_entries(tasks, seen, root, "composer.json", "scripts", "composer.json", function(name)
    return "composer run-script " .. name
  end)

  make_tasks(tasks, seen, root)
  just_tasks(tasks, seen, root)

  toml_entries(
    tasks,
    seen,
    root,
    { "pyproject.toml" },
    { ["project.scripts"] = true, ["tool.poetry.scripts"] = true, ["tool.hatch.scripts"] = true },
    "pyproject.toml",
    function(_, value)
      return value
    end,
    function(section)
      return section
    end
  )

  toml_entries(
    tasks,
    seen,
    root,
    { ".cargo/config.toml", ".cargo/config" },
    { ["alias"] = true },
    "cargo",
    function(name)
      return "cargo " .. name
    end,
    function(_, value)
      return value
    end
  )

  generic_tasks(tasks, seen, root)
  detected_task(tasks, seen)

  table.sort(tasks, function(a, b)
    return a.name < b.name
  end)
  return tasks
end

function M.find(name, opts)
  if type(name) == "table" then
    opts, name = name or opts, "build"
  end
  if type(name) ~= "string" or name == "" then
    name = "build"
  end

  for _, task in ipairs(M.discover(opts)) do
    if task.name == name then
      return task
    end
  end
  return nil
end

function M.names(opts)
  local names = {}
  for _, task in ipairs(M.discover(opts)) do
    names[#names + 1] = task.name
  end
  return names
end

function M.complete()
  return M.names()
end

return M
