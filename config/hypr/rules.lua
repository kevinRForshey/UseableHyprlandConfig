-- Window + layer rules.

-- Blur + no fringe behind the translucent shell surfaces
for _, ns in ipairs({ "waybar", "rofi", "swaync-control-center", "swaync-notification-window", "logout_dialog", "swayosd", "nwg-dock" }) do
    hl.layer_rule({ name = "kwk-blur-" .. ns, match = { namespace = ns }, blur = true, ignore_alpha = 0.2 })
end

-- Dialogs and utilities float, centred
local floaters = {
    "^(org.pulseaudio.pavucontrol|pavucontrol)$", "^(blueman-manager)$", "^(nm-connection-editor)$",
    "^(nwg-look)$", "^(qt6ct|qt5ct)$", "^(kvantummanager)$", "^(waypaper)$",
    "^(com.gabm.satty)$", "^(org.gnome.Calculator)$", "^(xdg-desktop-portal-gtk)$",
    "^(hyprland-share-picker)$", "^(hyprpolkitagent)$", "^(kwk-keys)$",
}
for i, cls in ipairs(floaters) do
    hl.window_rule({ name = "kwk-float-" .. i, match = { class = cls }, float = true, center = true })
end
hl.window_rule({ name = "kwk-float-satty", match = { class = "^(com.gabm.satty)$" }, size = { "monitor_w * 0.7", "monitor_h * 0.8" } })
hl.window_rule({ name = "kwk-float-dialogs", match = { title = "^(Open File|Save As|Open Folder|File Upload|Choose Files?)(.*)$" }, float = true, center = true })
hl.window_rule({ name = "kwk-pip", match = { title = "^(Picture.in.[Pp]icture)$" }, float = true, pin = true,
                 size = { "monitor_w * 0.25", "monitor_h * 0.25" }, move = { "monitor_w * 0.74", "monitor_h * 0.72" } })

-- Don't let apps maximize themselves out of the tiling layout
hl.window_rule({ name = "kwk-suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })

-- XWayland drag ghost windows (from Hyprland's example config)
hl.window_rule({
    name  = "kwk-fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})
