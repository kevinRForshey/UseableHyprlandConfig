-- Look & feel — values mirror the KWK GNOME rice (see CLAUDE.md "Config values").
local c = kwk.c

kwk.gaps = { inner = 5, outer = 10 }   -- kwk.snap() uses these too

hl.config({
    general = {
        gaps_in     = kwk.gaps.inner,
        gaps_out    = kwk.gaps.outer,
        border_size = 2,
        col = {
            active_border   = { colors = { kwk.rgba("blue"), kwk.rgba("lavender") }, angle = 45 },
            inactive_border = kwk.rgba("overlay0", 0.67),
        },
        layout           = "dwindle",
        resize_on_border = true,
        allow_tearing    = false,
        snap = { enabled = true, window_gap = 10, monitor_gap = 10 },
    },

    decoration = {
        rounding         = 12,
        rounding_power   = 2,
        active_opacity   = 1.0,
        inactive_opacity = 1.0,
        shadow = {
            enabled      = true,
            range        = 12,
            render_power = 3,
            color        = 0xaa11111b,
        },
        glow = {             -- soft blue halo around the focused window only (fades in/out via fadeGlow)
            enabled        = true,
            range          = 14,
            render_power   = 3,
            color          = kwk.rgba("blue", 0.45),
            color_inactive = kwk.rgba("blue", 0),
        },
        blur = {             -- only visible behind translucent surfaces (bar, menus, notifications)
            enabled  = true,
            size     = 6,
            passes   = 2,
            vibrancy = 0.17,
        },
    },

    animations = { enabled = true },

    dwindle = {
        preserve_split = true,
        smart_split    = false,
    },

    input = {
        kb_layout    = "us",
        follow_mouse = 1,
        sensitivity  = 0,
        touchpad     = { natural_scroll = false },
    },

    misc = {
        force_default_wallpaper  = 0,
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        focus_on_activate        = true,
        background_color         = "rgb(" .. c.crust .. ")",
        font_family              = kwk.font.ui,
    },

    cursor = {
        no_hardware_cursors     = 0,   -- set 1 if the NVIDIA cursor glitches
        sync_gsettings_theme    = true,
    },

    ecosystem = {
        no_update_news  = false,
        no_donation_nag = true,
    },
})

-- Curves (from Hyprland's defaults) + KWK extras
hl.curve("easeOutQuint", { type = "bezier", points = { {0.23, 1}, {0.32, 1} } })
hl.curve("easeOutBack",  { type = "bezier", points = { {0.34, 1.56}, {0.64, 1} } })   -- overshoots ~10%
hl.curve("overshot",     { type = "bezier", points = { {0.05, 0.9}, {0.1, 1.05} } })
hl.curve("linear",       { type = "bezier", points = { {0, 0}, {1, 1} } })
hl.curve("almostLinear", { type = "bezier", points = { {0.5, 0.5}, {0.75, 1} } })
hl.curve("quick",        { type = "bezier", points = { {0.15, 0}, {0.1, 1} } })
hl.curve("easy",         { type = "spring", mass = 1, stiffness = 238, damping = 24 })   -- GNOME-like, no bounce
hl.curve("bouncy",       { type = "spring", mass = 1, stiffness = 260, damping = 16 })   -- visible wobble on landing

-- Opening windows pop in with a little bounce, moves/snaps/swaps spring into place,
-- closing windows shrink away; menus/notifications slide+pop; workspaces slide with a fade.
hl.animation({ leaf = "global",         enabled = true, speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",         enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",        enabled = true, speed = 4.79, spring = "easy" })
hl.animation({ leaf = "windowsIn",      enabled = true, speed = 4.1,  spring = "bouncy", style = "popin 80%" })
hl.animation({ leaf = "windowsMove",    enabled = true, speed = 4.5,  spring = "bouncy" })
hl.animation({ leaf = "windowsOut",     enabled = true, speed = 2.2,  bezier = "easeOutQuint", style = "popin 75%" })
hl.animation({ leaf = "fadeIn",         enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",        enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",           enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "fadeSwitch",     enabled = true, speed = 3,    bezier = "easeOutQuint" })   -- focus change
hl.animation({ leaf = "fadeShadow",     enabled = true, speed = 3,    bezier = "easeOutQuint" })
hl.animation({ leaf = "fadeGlow",       enabled = true, speed = 4,    bezier = "easeOutQuint" })   -- glow follows focus
hl.animation({ leaf = "layers",         enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",       enabled = true, speed = 3.5,  bezier = "easeOutBack",  style = "popin 90%" })
hl.animation({ leaf = "layersOut",      enabled = true, speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeLayersIn",   enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut",  enabled = true, speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",     enabled = true, speed = 4,    bezier = "easeOutQuint", style = "slidefade 20%" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4,  bezier = "overshot",     style = "slidefadevert 20%" })
hl.animation({ leaf = "zoomFactor",     enabled = true, speed = 7,    bezier = "quick" })
