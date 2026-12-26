require("vim._core.ui2").enable({})

vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

vim.o.number = true
vim.o.signcolumn = "yes"
vim.o.scrolloff = 8
vim.o.wrap = false
vim.o.cmdheight = 0
vim.o.laststatus = 3
vim.o.showmode = false
vim.o.termguicolors = true

vim.o.tabstop = 4
vim.o.softtabstop = 4
vim.o.shiftwidth = 4
vim.o.expandtab = true
vim.o.smartindent = true

vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.inccommand = "split"
vim.o.splitbelow = true
vim.o.splitright = true
vim.o.completeopt = "menuone,noselect,fuzzy,nosort"
vim.opt.shortmess:append("c")
vim.opt.clipboard:append("unnamedplus")

vim.o.swapfile = false
vim.o.undodir = vim.fn.stdpath("data") .. "/undodir"
vim.o.undofile = true

vim.api.nvim_create_autocmd("TextYankPost", {
  desc = "Highlight when yanking (copying) text",
  callback = function()
    vim.hl.on_yank()
  end,
})

vim.cmd.colorscheme("catppuccin-mocha")

require("mini.icons").setup()
require("mini.statusline").setup()
require("mini.diff").setup({ view = { style = "sign" } })
require("mini.pairs").setup()
require("mini.surround").setup({
  mappings = {
    add = "gsa",
    delete = "gsd",
    find = "gsf",
    find_left = "gsF",
    highlight = "gsh",
    replace = "gsr",
  },
})

require("mini.files").setup({
  mappings = {
    go_in = "<CR>",
    go_in_plus = "L",
    go_out = "_",
    go_out_plus = "H",
  },
})
vim.keymap.set("n", "-", MiniFiles.open, { desc = "File explorer" })

require("mini.pick").setup()
require("mini.extra").setup()
vim.keymap.set("n", "<leader>pf", MiniPick.builtin.files, { desc = "Find files" })
vim.keymap.set("n", "<leader>ps", function()
  MiniPick.builtin.grep({ pattern = vim.fn.expand("<cword>") })
end, { desc = "Search current word" })
vim.keymap.set("n", "<leader>/", MiniPick.builtin.grep_live, { desc = "Search text" })
vim.keymap.set("n", "<leader>vh", MiniPick.builtin.help, { desc = "Search help" })
vim.keymap.set("n", "<leader>pk", MiniExtra.pickers.keymaps, { desc = "Search keymaps" })

local clue = require("mini.clue")
clue.setup({
  triggers = {
    { mode = "n", keys = "<Leader>" },
    { mode = "n", keys = "g" },
    { mode = "x", keys = "g" },
    { mode = "n", keys = "z" },
    { mode = "n", keys = "<C-w>" },
    { mode = "n", keys = '"' },
    { mode = "n", keys = "'" },
  },
  clues = {
    clue.gen_clues.g(),
    clue.gen_clues.z(),
    clue.gen_clues.windows(),
    clue.gen_clues.registers(),
    clue.gen_clues.marks(),
  },
})
