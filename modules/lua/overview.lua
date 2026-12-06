-- [overview] Hyprspace workspace overview on Super+A. Plugins are loaded by hyprpm at login.
hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")
hl.on("hyprland.start", function()
    -- reload the config once the plugin is in, so the options below get applied
    hl.exec_cmd([[hyprpm reload -n && hyprctl reload || notify-send -a Hyprland -u normal "Overview plugin not loaded" "Run: hyprpm update"]])
end)

-- Plugin options only exist once Hyprspace is loaded (otherwise they'd show up as config errors).
local loaded = false
for _, p in ipairs(hl.get_loaded_plugins() or {}) do
    if p.name and p.name:lower():find("hyprspace") then loaded = true end
end
if loaded then hl.config({ plugin = { overview = {
    panelColor = kwk.rgba("mantle", 0.88),
    panelBorderColor = kwk.rgba("blue", 0.4),
    workspaceActiveBorder = kwk.rgba("blue", 1),
    workspaceInactiveBorder = kwk.rgba("surface1", 0.6),
    workspaceBorderSize = 2,
    panelHeight = 220,
    gapsIn = 10, gapsOut = 20,
    autoDrag = true,
    exitOnClick = true,
    switchOnDrop = true,
} } }) end

hl.bind("SUPER + A", function()
    if hl.plugin and hl.plugin.overview then hl.plugin.overview.toggle()
    else hl.notification.create({ text = "Overview plugin not loaded — run hyprpm update", timeout = 4000 }) end
end, { description = "Workspace overview" })
