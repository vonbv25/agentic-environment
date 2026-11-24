-- Windows-native Neovim configuration
-- Theme: Dracula | Plugin manager: lazy.nvim

-- Leader keys (set before loading plugins)
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Editor settings
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.cursorline = true
vim.opt.termguicolors = true
vim.opt.mouse = "a"
vim.opt.signcolumn = "yes"
vim.opt.scrolloff = 8
vim.opt.wrap = false
vim.opt.undofile = true

-- Indentation
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true
vim.opt.smartindent = true

-- Search and clipboard
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.incsearch = true
vim.opt.hlsearch = true
vim.opt.clipboard = "unnamedplus"

-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
    local output = vim.fn.system({
        "git", "clone", "--filter=blob:none", "--branch=stable",
        "https://github.com/folke/lazy.nvim.git", lazypath,
    })
    if vim.v.shell_error ~= 0 then
        error("Failed to install lazy.nvim:\n" .. output)
    end
end
vim.opt.rtp:prepend(lazypath)

-- Plugins
require("lazy").setup({
    {
        "Mofiqul/dracula.nvim",
        lazy = false,
        priority = 1000,
        config = function()
            vim.cmd.colorscheme("dracula")
        end,
    },
    {
        "stevearc/oil.nvim",
        opts = {},
    },
    {
        "nvim-telescope/telescope.nvim",
        version = "*",
        dependencies = { "nvim-lua/plenary.nvim" },
        opts = {
            defaults = { sorting_strategy = "ascending", layout_config = { prompt_position = "top" } },
        },
    },
    {
        "nvim-lualine/lualine.nvim",
        opts = { options = { theme = "dracula" } },
    },
    {
        "lewis6991/gitsigns.nvim",
        opts = {},
    },
})

-- Visual Studio-inspired shortcuts
local map = vim.keymap.set
local telescope = require("telescope.builtin")

-- Find files and project search
map({"n", "i"}, "<C-t>", telescope.find_files, { desc = "Find files" })
map({"n", "i"}, "<C-p>", telescope.find_files, { desc = "Find files" })
map({"n", "i"}, "<C-,>", telescope.find_files, { desc = "Find files" })
map({"n", "i"}, "<C-S-f>", telescope.live_grep, { desc = "Search project" })
map("n", "<leader>ff", telescope.find_files, { desc = "Find files" })
map("n", "<leader>fg", telescope.live_grep, { desc = "Search project" })
map("n", "<leader>fb", telescope.buffers, { desc = "Open buffers" })
map("n", "<C-f>", "/", { desc = "Find in current file" })
map("i", "<C-f>", "<Esc>/", { desc = "Find in current file" })

-- Save files
map({"n", "i"}, "<C-s>", "<cmd>w<CR>", { desc = "Save file" })
map({"n", "i"}, "<C-S-s>", "<cmd>wa<CR>", { desc = "Save all files" })
map("n", "<leader>wa", "<cmd>wa<CR>", { desc = "Save all files" })
map("n", "<leader>w", "<cmd>w<CR>", { desc = "Save file" })
map("n", "<leader>q", "<cmd>q<CR>", { desc = "Quit" })

-- File explorer and buffer navigation
map("n", "<C-o>", "<cmd>Oil<CR>", { desc = "File explorer" })
map("n", "<leader>e", "<cmd>Oil<CR>", { desc = "File explorer" })
map("n", "<C-w>", "<cmd>bdelete<CR>", { desc = "Close buffer" })
map("n", "<A-Right>", "<cmd>bnext<CR>", { desc = "Next buffer" })
map("n", "<A-Left>", "<cmd>bprevious<CR>", { desc = "Previous buffer" })

-- Go to line
map({"n", "i"}, "<C-g>", function()
    vim.ui.input({ prompt = "Go to line: " }, function(input)
        local line = tonumber(input)
        if line and line >= 1 and line % 1 == 0 then
            line = math.min(line, vim.api.nvim_buf_line_count(0))
            vim.api.nvim_win_set_cursor(0, { line, 0 })
        end
    end)
end, { desc = "Go to line" })

-- Undo and redo
map("n", "<C-z>", "u", { desc = "Undo" })
map("n", "<C-y>", "<C-r>", { desc = "Redo" })
map("i", "<C-z>", "<C-o>u", { desc = "Undo" })
map("i", "<C-y>", "<C-o><C-r>", { desc = "Redo" })

-- Lazygit in a dedicated Neovim tab
map("n", "<leader>gg", function()
    if vim.fn.executable("lazygit") ~= 1 then
        vim.notify("Lazygit is not installed", vim.log.levels.WARN)
        return
    end
    vim.cmd("tabnew")
    vim.cmd("terminal lazygit")
    vim.cmd("startinsert")
end, { desc = "Open Lazygit" })
