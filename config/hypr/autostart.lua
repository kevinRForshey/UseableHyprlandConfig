-- Session services. Started here (not as systemd user units) so they never run inside GNOME.
-- `uwsm app --` puts each in its own systemd scope (clean logs, killed on logout).
local function start(cmd) hl.exec_cmd("uwsm app -- " .. cmd) end

hl.on("hyprland.start", function()
    hl.exec_cmd("hyprctl setcursor catppuccin-mocha-blue-cursors 32")
    start("/usr/lib/hyprpolkitagent/hyprpolkitagent")
    start("waybar")
    start("swaync")
    start("swayosd-server")
    start("awww-daemon")
    start("hypridle")
    start("nm-applet --indicator")
    start("blueman-applet")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("sleep 1 && waypaper --restore")    -- awww; seeded with kwk-glyphs by 03-config.sh
    -- Startup apps: Brave on Display 1 (WS1, DP-3, focused), kitty on Display 2 (WS6, DP-2, silent).
    hl.exec_cmd("uwsm app -- brave", { workspace = "1" })
    hl.exec_cmd("uwsm app -- kitty", { workspace = "6 silent" })
end)
