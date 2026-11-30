-- repro/repro.lua serves as a reproducible environment for plugin issues.
--
-- 1. Clone build.nvim and cd into it
-- 2. Run `nvim -u repro/repro.lua`
-- 3. Run :checkhealth build
-- 4. Press <leader>b (or run :Build) to reproduce the issue
-- 5. Report this file and any logs from .repro/ in the issue

vim.env.LAZY_STDPATH = ".repro"
load(vim.fn.system("curl -s https://raw.githubusercontent.com/folke/lazy.nvim/main/bootstrap.lua"))()

local plugins = {
  {
    dir = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h"),
    lazy = false,
    opts = {
      command = "echo repro-build",
      detect = false,
      animation = "random",
      fps = 8,
      min_duration = 2500,
      random_start = true,
      keymap = "<leader>b",
    },
  },
}

require("lazy.minit").repro({ spec = plugins })

local function log(name, data)
  print(("[repro] %s: %s"):format(name, vim.inspect(data)))
end

vim.api.nvim_create_autocmd("User", {
  pattern = "BuildNvimStart",
  callback = function(args)
    log("Start", args.data)
  end,
})

vim.api.nvim_create_autocmd("User", {
  pattern = "BuildNvimDone",
  callback = function(args)
    log("Done", args.data)
  end,
})

vim.api.nvim_create_autocmd("User", {
  pattern = "BuildNvimCancel",
  callback = function(args)
    log("Cancel", args.data)
  end,
})

-- RESOURCES:
--   - https://lazy.folke.io/developers#reprolua
