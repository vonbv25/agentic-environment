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
        -- Edit a directory as a buffer; opened with "-". Neo-tree owns "nvim ." instead.
        "stevearc/oil.nvim",
        opts = { default_file_explorer = false },
    },
    {
        -- Sidebar project tree, like Visual Studio's Solution Explorer
        "nvim-neo-tree/neo-tree.nvim",
        branch = "v3.x",
        lazy = false,
        dependencies = {
            "nvim-lua/plenary.nvim",
            "MunifTanjim/nui.nvim",
            "nvim-tree/nvim-web-devicons",
        },
        opts = {
            close_if_last_window = true,
            filesystem = {
                follow_current_file = { enabled = true },
                use_libuv_file_watcher = true,
                hijack_netrw_behavior = "open_default",
                filtered_items = {
                    hide_dotfiles = false,
                    hide_gitignored = true,
                    hide_by_name = { ".git" },
                },
            },
        },
    },
    {
        -- Press Space (or any prefix) and wait to see the available keys
        "folke/which-key.nvim",
        event = "VeryLazy",
        opts = {
            spec = {
                { "<leader>b", group = "buffer" },
                { "<leader>c", group = "code" },
                { "<leader>f", group = "find" },
                { "<leader>g", group = "git" },
            },
        },
    },
    {
        -- Installs language servers and tools into Neovim's data folder (added to PATH)
        "mason-org/mason.nvim",
        opts = {},
    },
    {
        "WhoIsSethDaniel/mason-tool-installer.nvim",
        dependencies = { "mason-org/mason.nvim" },
        opts = { ensure_installed = { "basedpyright", "ruff" } },
    },
    {
        -- Default server settings used by vim.lsp.enable below
        "neovim/nvim-lspconfig",
    },
    {
        "saghen/blink.cmp",
        version = "1.*",
        opts = {
            keymap = { preset = "enter" },
            completion = { documentation = { auto_show = true } },
            signature = { enabled = true },
            sources = { default = { "lsp", "path", "buffer" } },
        },
    },
    {
        "stevearc/conform.nvim",
        event = "BufWritePre",
        cmd = "ConformInfo",
        opts = {
            formatters_by_ft = {
                python = { "ruff_organize_imports", "ruff_format" },
            },
            format_on_save = { timeout_ms = 2000, lsp_format = "fallback" },
        },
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

-- File explorers and buffer navigation
-- (Ctrl+O and Ctrl+W keep their Vim meanings: jump back, and window commands)
map("n", "<leader>e", "<cmd>Neotree toggle<CR>", { desc = "Project tree" })
map("n", "<C-A-l>", "<cmd>Neotree toggle<CR>", { desc = "Project tree" })
map("n", "-", "<cmd>Oil<CR>", { desc = "Edit parent directory (Oil)" })
map("n", "<leader>bd", "<cmd>bdelete<CR>", { desc = "Close buffer" })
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

-- Language servers: Python (basedpyright for types, ruff for lint)
vim.diagnostic.config({
    virtual_text = true,
    severity_sort = true,
    float = { border = "rounded" },
})

-- Use the project's uv virtualenv (.venv) so imports resolve
local function venv_python(root)
    for _, rel in ipairs({ ".venv/Scripts/python.exe", ".venv/bin/python" }) do
        local path = vim.fs.joinpath(root, rel)
        if vim.uv.fs_stat(path) then
            return path
        end
    end
end

vim.lsp.config("basedpyright", {
    before_init = function(_, config)
        local python = config.root_dir and venv_python(config.root_dir)
        if python then
            -- Mutate in place: the client already holds a reference to this table
            config.settings.python = vim.tbl_extend("force", config.settings.python or {}, {
                pythonPath = python,
            })
        end
    end,
    settings = {
        basedpyright = {
            disableOrganizeImports = true, -- ruff does it
            analysis = { typeCheckingMode = "standard" },
        },
    },
})
vim.lsp.enable({ "basedpyright", "ruff" })

vim.api.nvim_create_autocmd("LspAttach", {
    callback = function(args)
        local client = vim.lsp.get_client_by_id(args.data.client_id)
        if client and client.name == "ruff" then
            client.server_capabilities.hoverProvider = false -- basedpyright's hover is richer
        end
        local function bmap(lhs, rhs, desc)
            map("n", lhs, rhs, { buffer = args.buf, desc = desc })
        end
        bmap("gd", telescope.lsp_definitions, "Go to definition")
        bmap("<F12>", telescope.lsp_definitions, "Go to definition")
        bmap("<S-F12>", telescope.lsp_references, "Find references")
        bmap("<leader>fr", telescope.lsp_references, "Find references")
        bmap("<leader>fs", telescope.lsp_document_symbols, "Symbols in file")
        bmap("<leader>fd", telescope.diagnostics, "Diagnostics")
        bmap("<F2>", vim.lsp.buf.rename, "Rename symbol")
        bmap("<leader>cr", vim.lsp.buf.rename, "Rename symbol")
        bmap("<leader>ca", vim.lsp.buf.code_action, "Code action")
        bmap("<leader>cd", vim.diagnostic.open_float, "Line diagnostics")
    end,
})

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
