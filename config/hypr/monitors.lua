-- Display 1 = DP-3 (left, primary) · Display 2 = DP-2 (right). Both 2560x1080@60, scale 1.
-- Check names with: hyprctl monitors -j | jq '.[] | {name,x,y,width,height}'
hl.monitor({ output = "DP-3", mode = "2560x1080@60", position = "0x0",    scale = 1 })
hl.monitor({ output = "DP-2", mode = "2560x1080@60", position = "2560x0", scale = 1 })
-- Anything else that gets plugged in: sensible defaults to the right
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

-- Workspaces 1–5 live on Display 1, 6–10 on Display 2 (persistent, so they show in Waybar)
kwk = kwk or {}
kwk.displays = { "DP-3", "DP-2" }
for i = 1, 10 do
    hl.workspace_rule({
        workspace  = tostring(i),
        monitor    = i <= 5 and "DP-3" or "DP-2",
        persistent = true,
        default    = (i == 1 or i == 6),
    })
end
