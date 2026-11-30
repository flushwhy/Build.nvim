local M = {}

local is_windows = vim.fn.has("win32") == 1

local function normalize(path)
  if vim.fs.normalize then
    return vim.fs.normalize(path)
  end
  return (path:gsub("\\", "/"))
end

local function join(dir, name)
  return dir:gsub("[\\/]$", "") .. "/" .. name
end

local function find_file(dir, name)
  if name:find("[*?%[]") then
    local matches = vim.fn.glob(join(dir, name), true, true, true)
    for _, path in ipairs(matches) do
      if vim.fn.filereadable(path) == 1 then
        return path:match("[^\\/]+$")
      end
    end
    return nil
  end

  if vim.fn.filereadable(join(dir, name)) == 1 then
    return name
  end
  return nil
end

local function exists(dir, name)
  return find_file(dir, name) ~= nil
end

local function read_json(path)
  if not vim.json then
    return nil
  end
  local ok, data = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(path), "\n"))
  end)
  if ok and type(data) == "table" then
    return data
  end
  return nil
end

local function package_command(dir)
  local data = read_json(join(dir, "package.json"))
  if not data then
    return nil
  end

  local scripts = type(data.scripts) == "table" and data.scripts or {}
  if type(scripts.build) ~= "string" then
    return nil
  end

  local pm = "npm"
  if exists(dir, "bun.lockb") or exists(dir, "bun.lock") then
    pm = "bun"
  elseif exists(dir, "pnpm-lock.yaml") then
    pm = "pnpm"
  elseif exists(dir, "yarn.lock") then
    pm = "yarn"
  end

  return pm .. " run build"
end

local function composer_command(dir)
  local data = read_json(join(dir, "composer.json"))
  local scripts = data and data.scripts
  if type(scripts) ~= "table" or not scripts.build then
    return nil
  end
  return "composer run-script build"
end

local function deno_command(dir)
  local data = read_json(join(dir, "deno.json"))
  local tasks = data and data.tasks
  if type(tasks) ~= "table" or type(tasks.build) ~= "string" then
    return nil
  end
  return "deno task build"
end

local function cmake_command(dir)
  if exists(dir, "build/CMakeCache.txt") then
    return "cmake --build build"
  end
  return "cmake -S . -B build && cmake --build build"
end

local function meson_command(dir)
  if exists(dir, "build/build.ninja") then
    return "meson compile -C build"
  end
  return "meson setup build && meson compile -C build"
end

local function gradle_command(dir)
  if is_windows then
    if exists(dir, "gradlew.bat") then
      return "gradlew.bat build"
    end
  elseif exists(dir, "gradlew") then
    return "./gradlew build"
  end
  return "gradle build"
end

-- Ordered by specificity: project manifests first, generic makefiles last.
M.builtin = {
  -- Compiled languages with a dedicated project manifest.
  { file = "Cargo.toml", command = "cargo build" },
  { file = "go.mod", command = "go build ./..." },
  { file = "build.zig", command = "zig build" },
  { file = "*.odin", command = "odin build ." },
  { file = "*.nimble", command = "nimble build" },
  { file = "v.mod", command = "v build ." },
  { file = "dub.json", command = "dub build" },
  { file = "dub.sdl", command = "dub build" },
  { file = "shard.yml", command = "shards build" },
  { file = "Package.swift", command = "swift build" },
  { file = "rebar.config", command = "rebar3 compile" },
  { file = "build.sbt", command = "sbt compile" },
  { file = "Project.toml", command = 'julia --project -e "using Pkg; Pkg.build()"' },

  -- Native build systems.
  { file = "CMakeLists.txt", command = cmake_command },
  { file = "meson.build", command = meson_command },
  { file = "BUILD.bazel", command = "bazel build //..." },
  { file = "BUILD", command = "bazel build //..." },
  { file = "WORKSPACE.bazel", command = "bazel build //..." },
  { file = "WORKSPACE", command = "bazel build //..." },

  -- JVM, .NET, and scripting ecosystems.
  { file = "*.sln", command = "dotnet build" },
  { file = "*.csproj", command = "dotnet build" },
  { file = "package.json", command = package_command },
  { file = "deno.json", command = deno_command },
  { file = "composer.json", command = composer_command },
  { file = "build.gradle", command = gradle_command },
  { file = "build.gradle.kts", command = gradle_command },
  { file = "settings.gradle", command = gradle_command },
  { file = "settings.gradle.kts", command = gradle_command },
  { file = "pom.xml", command = "mvn package" },
  { file = "justfile", command = "just" },
  { file = "Justfile", command = "just" },
  { file = "mix.exs", command = "mix compile" },
  { file = "stack.yaml", command = "stack build" },
  { file = "cabal.project", command = "cabal build" },
  { file = "pyproject.toml", command = "python -m build" },
  { file = "setup.py", command = "python setup.py build" },
  { file = "Rakefile", command = "bundle exec rake" },
  { file = "Gemfile", command = "bundle exec rake" },

  -- Generic makefiles come last so specific tools win.
  { file = "Makefile", command = "make" },
  { file = "makefile", command = "make" },
  { file = "GNUmakefile", command = "make" },
}

local function chain(root)
  local out, seen = {}, {}
  local dir = root and normalize(root) or nil
  local guard = 0

  while dir and dir ~= "" and not seen[dir] and guard < 64 do
    seen[dir] = true
    out[#out + 1] = dir
    local parent = vim.fs.dirname(dir)
    if not parent or parent == dir then
      break
    end
    dir = parent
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
  if root then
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
  if buf_dir and buf_dir ~= "" and not is_under(buf_dir, cwd) then
    append(chain(buf_dir))
  end
  append(chain(cwd))

  return dirs
end

local function apply_rule(rule, dir)
  local pattern = rule.file or rule[1]
  if not pattern then
    return nil
  end
  local file = find_file(dir, pattern)
  if not file then
    return nil
  end

  local value = rule.command or rule.resolve or rule[2]
  if type(value) == "function" then
    value = value(dir)
  end
  if type(value) ~= "string" or value == "" then
    return nil
  end

  return value, file
end

-- Returns (command, info). `opts` is true/false, a list of custom rules, or a function.
function M.find(opts)
  if opts == false or opts == nil then
    return nil
  end

  if type(opts) == "function" then
    local ok, command = pcall(opts)
    if ok and type(command) == "string" and command ~= "" then
      return command, { source = "function" }
    end
    return nil
  end

  local rules = (type(opts) == "table" and #opts > 0) and opts or M.builtin

  for _, dir in ipairs(candidate_dirs()) do
    for _, rule in ipairs(rules) do
      local command, file = apply_rule(rule, dir)
      if command then
        return command, { file = file, dir = dir }
      end
    end
  end

  return nil
end

return M
