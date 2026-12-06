-- ╭──────────────────────────────────────────────────────────────╮
-- │  KWK Hyprland — Kode With Kevin                              │
-- │  Managed by ~/Projects/HyprlandSetup (symlinked). Hyprland   │
-- │  0.57+ Lua config; API stubs: /usr/share/hypr/stubs/          │
-- ╰──────────────────────────────────────────────────────────────╯
-- Each require() runs in its own protected scope, so an error in one file doesn't stop the rest.

require("colors")     -- kwk.c palette + kwk.rgba()   (generated from theme/palette.toml)
require("env")        -- NVIDIA + toolkit + cursor environment
require("monitors")   -- DP-3 left / DP-2 right, workspaces 1–5 / 6–10
require("look")       -- general, decoration, animations, layouts, input, misc
require("rules")      -- window + layer rules
require("kwk")        -- kwk.snap() quarter tiling, kwk.float_mode() per-workspace floating
require("binds")      -- every keybinding (Super+/ shows them)
require("autostart")  -- bar, wallpaper, notifications, idle, polkit, applets

-- Optional modules: install.sh links modules/lua/<name>.lua into ~/.config/hypr/modules/
pcall(require, "./modules/*")
-- Personal overrides that the installer never touches: ~/.config/hypr/local.lua
pcall(require, "local")
