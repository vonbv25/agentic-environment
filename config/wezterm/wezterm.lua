local wezterm = require("wezterm")
local config = wezterm.config_builder()

-- Shell
config.default_prog = { "pwsh.exe", "-NoLogo" }

-- Appearance
config.font = wezterm.font("Hack Nerd Font")
config.color_scheme = "Dracula"
config.font_size = 14.0
config.window_background_opacity = 0.65

-- Transparency
config.window_background_opacity = 0.8

-- Window
config.window_decorations = "TITLE | RESIZE"
config.hide_tab_bar_if_only_one_tab = true

-- Tab bar
config.enable_tab_bar = true
config.hide_tab_bar_if_only_one_tab = false
config.use_fancy_tab_bar = true
config.show_new_tab_button_in_tab_bar = true
config.show_tabs_in_tab_bar = true
config.tab_bar_at_bottom = false

config.window_padding = {
    left = 10,
    right = 10,
    top = 10,
    bottom = 10,
}

return config