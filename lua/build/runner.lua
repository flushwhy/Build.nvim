local M = {}

-- Accumulates chunks from jobstart into whole lines (handles CRLF on Windows).
local function new_sink(store)
  local partial = ""

  local sink = function(_, data)
    if not data then
      return
    end
    for _, chunk in ipairs(data) do
      local text = partial .. chunk
      local first, last = text:find("\r?\n")
      while first do
        local line = text:sub(1, first - 1)
        if line ~= "" then
          store[#store + 1] = line
        end
        text = text:sub(last + 1)
        first, last = text:find("\r?\n")
      end
      partial = text
    end
  end

  local function flush()
    if partial ~= "" then
      store[#store + 1] = partial
      partial = ""
    end
  end

  return sink, flush
end

local function normalize_env(env)
  if type(env) ~= "table" then
    return nil
  end
  local out = {}
  for key, value in pairs(env) do
    out[tostring(key)] = tostring(value)
  end
  return out
end

function M.run(opts)
  local stdout, stderr = {}, {}
  local out_sink, flush_out = new_sink(stdout)
  local err_sink, flush_err = new_sink(stderr)
  local finished = false

  local function finish(result)
    -- jobstart can call on_exit even when it returns a non-positive id, so
    -- guard against delivering the same result twice.
    if finished then
      return
    end
    finished = true
    opts.on_exit(result)
  end

  local job_opts = {
    stdout_buffered = false,
    stderr_buffered = false,
    on_stdout = out_sink,
    on_stderr = err_sink,
    on_exit = function(_, code, _)
      flush_out()
      flush_err()

      local combined = {}
      vim.list_extend(combined, stdout)
      vim.list_extend(combined, stderr)

      finish({
        code = code,
        ok = code == 0,
        stdout = stdout,
        stderr = stderr,
        output = combined,
      })
    end,
  }

  if opts.cwd and opts.cwd ~= "" and vim.fn.isdirectory(opts.cwd) == 1 then
    job_opts.cwd = opts.cwd
  end

  local env = normalize_env(opts.env)
  if env and not vim.tbl_isempty(env) then
    job_opts.env = env
  end

  local jobid = vim.fn.jobstart(opts.command, job_opts)

  if jobid <= 0 then
    finish({
      code = -1,
      ok = false,
      stdout = {},
      stderr = {},
      output = { "build.nvim: could not start '" .. opts.command .. "'" },
    })
    return nil
  end

  return jobid
end

function M.stop(jobid)
  if jobid and jobid > 0 then
    vim.fn.jobstop(jobid)
  end
end

return M
