-- [widgets] KWK desktop widgets on Display 2 (background layer).
hl.on("hyprland.start", function() hl.exec_cmd("uwsm app -- kwk-desk --output " .. (kwk.displays[2] or "DP-2")) end)
hl.layer_rule({ name = "kwk-widgets-noanim", match = { namespace = "kwk-widgets" }, no_anim = true })
