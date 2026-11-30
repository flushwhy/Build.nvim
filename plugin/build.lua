if vim.g.loaded_build_nvim then
  return
end
vim.g.loaded_build_nvim = 1

local function complete_build(arg_lead)
  local items = vim.fn.getcompletion(arg_lead, "shellcmd") or {}
  local seen = {}
  for _, item in ipairs(items) do
    seen[item] = true
  end

  local ok, names = pcall(function()
    return require("build.tasks").names()
  end)
  if ok then
    for _, name in ipairs(names) do
      if name:sub(1, #arg_lead) == arg_lead and not seen[name] then
        items[#items + 1] = name
        seen[name] = true
      end
    end
  end

  table.sort(items)
  return items
end

vim.api.nvim_create_user_command("Build", function(opts)
  require("build").build(opts.args ~= "" and opts.args or nil)
end, {
  nargs = "?",
  complete = complete_build,
  desc = "Run a build command, task, or animation",
})

vim.api.nvim_create_user_command("BuildCancel", function()
  require("build").cancel()
end, {
  desc = "Cancel the running build",
})

vim.api.nvim_create_user_command("BuildDetect", function()
  local command, info = require("build").resolve()
  if command then
    local source = info and info.file or info and info.source or "configured"
    vim.notify("build.nvim: " .. command .. "  (from " .. source .. ")", vim.log.levels.INFO)
  else
    vim.notify("build.nvim: no build command detected", vim.log.levels.WARN)
  end
end, {
  desc = "Show the build command that would run",
})

vim.api.nvim_create_user_command("BuildTasks", function()
  local ok, tasks = pcall(function()
    return require("build.tasks").discover()
  end)

  if not ok or #tasks == 0 then
    vim.notify("build.nvim: no build tasks found", vim.log.levels.WARN)
    return
  end

  vim.ui.select(tasks, {
    prompt = "Build task:",
    format_item = function(task)
      return ("%s  %s  (%s)"):format(task.name, task.command, task.source or "task")
    end,
  }, function(task)
    if task then
      require("build").build(task.command)
    end
  end)
end, {
  desc = "Pick and run a discovered build task",
})

vim.api.nvim_create_user_command("BuildLast", function()
  local payload = require("build").last()
  if not payload or not payload.command then
    vim.notify("build.nvim: no previous build to repeat", vim.log.levels.WARN)
    return
  end
  require("build").build(payload.command)
end, {
  desc = "Rerun the previous build command",
})

vim.api.nvim_create_user_command("BuildOutput", function()
  require("build").show_output()
end, {
  desc = "Show full output from the last build",
})

vim.api.nvim_create_user_command("BuildStatus", function()
  vim.notify("build.nvim: " .. require("build").statusline(), vim.log.levels.INFO)
end, {
  desc = "Show the current build status",
})
