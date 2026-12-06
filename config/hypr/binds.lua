-- Keybindings. Every bind has a description: Super+/ (kwk-keys) lists them from `hyprctl binds -j`.
-- Keep in sync with CLAUDE.md "## Keybindings" (the PDF is generated from those tables).

local SUPER = "SUPER"
local function app(cmd) return hl.dsp.exec_cmd("uwsm app -- " .. cmd) end
local function sh(cmd)  return hl.dsp.exec_cmd(cmd) end
local function bind(keys, action, desc, opts)
    opts = opts or {}
    opts.description = desc
    return hl.bind(keys, action, opts)
end

-- ── Required ────────────────────────────────────────────────────────────────
bind("SUPER + SPACE", sh("pkill -x rofi || rofi -show drun"),                            "Application menu")
bind("SUPER + T",     app("kitty"),                                                        "Terminal")
bind("SUPER + B",     sh([[uwsm app -- "$(xdg-settings get default-web-browser)"]]),      "Default browser")
bind("SUPER + E",     app("nautilus --new-window"),                                        "File manager")

bind("CTRL + ALT + 1", function() kwk.snap("tl") end, "Window → top-left quarter")
bind("CTRL + ALT + 2", function() kwk.snap("tr") end, "Window → top-right quarter")
bind("CTRL + ALT + 3", function() kwk.snap("br") end, "Window → bottom-right quarter")
bind("CTRL + ALT + 4", function() kwk.snap("bl") end, "Window → bottom-left quarter")

for n, out in ipairs(kwk.displays) do
    bind("CTRL + SHIFT + " .. n, hl.dsp.window.move({ monitor = out }), "Move window to Display " .. n .. " (" .. out .. ")")
end

bind("SUPER + SHIFT + SPACE", function() kwk.float_mode() end, "Workspace: tiling ⇄ floating mode")
bind("SUPER + SHIFT + V",     function() kwk.float_mode() end, "Workspace: tiling ⇄ floating mode (alt key)")
-- Caps Lock still works normally (non_consuming); this just refreshes the Waybar CAPS pill right away
bind("Caps_Lock", sh("pkill -RTMIN+10 waybar"), "Caps Lock (refresh Waybar indicator)",
     { non_consuming = true, release = true, ignore_mods = true })
bind("SUPER + CTRL + SPACE",  function() kwk.layer_focus() end, "Focus: jump between tiled ⇄ floating windows")

-- ── Windows ─────────────────────────────────────────────────────────────────
bind("SUPER + Q",         hl.dsp.window.close(),                                    "Close window")
bind("SUPER + F",         hl.dsp.window.fullscreen({ mode = "fullscreen" }),        "Fullscreen")
bind("SUPER + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized" }),         "Maximize (keep bar + gaps)")
bind("SUPER + V",         hl.dsp.window.float({ action = "toggle" }),               "Toggle floating (this window)")
bind("SUPER + P",         hl.dsp.window.pseudo(),                                   "Pseudo-tile")
bind("SUPER + J",         hl.dsp.layout("togglesplit"),                             "Toggle split direction")

local dirs = { left = "left", right = "right", up = "up", down = "down" }
for key, d in pairs(dirs) do
    bind("SUPER + " .. key,           hl.dsp.focus({ direction = d }),           "Focus " .. d)
    bind("SUPER + SHIFT + " .. key,   hl.dsp.window.move({ direction = d }),     "Move window " .. d .. " (crosses displays at the edge)")
end
bind("SUPER + H", hl.dsp.focus({ direction = "left" }),  "Focus left")
bind("SUPER + K", hl.dsp.focus({ direction = "up" }),    "Focus up")
bind("SUPER + L", hl.dsp.focus({ direction = "right" }), "Focus right")

local step = 40
local resize = { left = { -step, 0 }, right = { step, 0 }, up = { 0, -step }, down = { 0, step } }
for key, v in pairs(resize) do
    bind("SUPER + CTRL + " .. key, hl.dsp.window.resize({ x = v[1], y = v[2], relative = true }),
         "Resize window " .. key, { repeating = true })
end

hl.bind("SUPER + mouse:272", hl.dsp.window.drag(),   { mouse = true, description = "Move window (drag)" })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Resize window (drag)" })

-- ── Workspaces ──────────────────────────────────────────────────────────────
for i = 1, 10 do
    local key = i % 10
    local where = i <= 5 and "Display 1" or "Display 2"
    bind("SUPER + " .. key,         hl.dsp.focus({ workspace = i }),       "Workspace " .. i .. " (" .. where .. ")")
    bind("SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), "Send window to workspace " .. i)
end
bind("SUPER + TAB",        hl.dsp.focus({ workspace = "previous" }), "Previous workspace")
bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "e+1" }),      "Next workspace")
bind("SUPER + mouse_up",   hl.dsp.focus({ workspace = "e-1" }),      "Previous workspace (scroll)")

-- ── System & tools ──────────────────────────────────────────────────────────
bind("SUPER + ESCAPE",         sh("loginctl lock-session"),                               "Lock screen")
bind("SUPER + SHIFT + ESCAPE", sh("pkill -x wlogout || wlogout -b 5 -p layer-shell"),     "Power menu")
bind("SUPER + N",              sh("swaync-client -t -sw"),                                "Notification center")
bind("SUPER + CTRL + V",       sh("cliphist list | rofi -dmenu -p ' clipboard' -display-columns 2 | cliphist decode | wl-copy"),
                                                                                          "Clipboard history")
bind("SUPER + W",              app("waypaper"),                                           "Wallpaper picker")
bind("SUPER + SLASH",          sh("kwk-keys"),                                            "Keybinding cheat sheet")

bind("Print", function()
    local m = hl.get_active_monitor()
    if m then hl.exec_cmd("grim -o " .. m.name .. " - | satty -f - --early-exit --copy-command wl-copy") end
end, "Screenshot: monitor → annotate")
bind("SHIFT + Print", function()
    local w = hl.get_active_window()
    if not w then return end
    local at, sz = w.at or {}, w.size or {}
    local x, y = at.x or at[1] or 0, at.y or at[2] or 0
    local ww, wh = sz.x or sz[1] or 0, sz.y or sz[2] or 0
    hl.exec_cmd(string.format("grim -g '%d,%d %dx%d' - | satty -f - --early-exit --copy-command wl-copy", x, y, ww, wh))
end, "Screenshot: window → annotate")
bind("SUPER + SHIFT + S", sh([[grim -g "$(slurp -d)" - | satty -f - --early-exit --copy-command wl-copy]]),
                          "Screenshot: region → annotate")

bind("SUPER + SHIFT + R", function()
    hl.dispatch(hl.dsp.reload_config())
    hl.exec_cmd("pkill -SIGUSR2 waybar")
end, "Reload Hyprland + Waybar")
bind("SUPER + SHIFT + Q", sh("uwsm stop"), "Exit Hyprland")

-- Volume with OSD, media keys (work on the lock screen too)
local L = { locked = true }
local LR = { locked = true, repeating = true }
bind("XF86AudioRaiseVolume", sh("swayosd-client --output-volume raise"),       "Volume up", LR)
bind("XF86AudioLowerVolume", sh("swayosd-client --output-volume lower"),       "Volume down", LR)
bind("XF86AudioMute",        sh("swayosd-client --output-volume mute-toggle"), "Mute", L)
bind("XF86AudioMicMute",     sh("swayosd-client --input-volume mute-toggle"),  "Mute microphone", L)
bind("XF86AudioPlay",        sh("playerctl play-pause"), "Play / pause", L)
bind("XF86AudioPause",       sh("playerctl play-pause"), "Play / pause", L)
bind("XF86AudioNext",        sh("playerctl next"),       "Next track", L)
bind("XF86AudioPrev",        sh("playerctl previous"),   "Previous track", L)
