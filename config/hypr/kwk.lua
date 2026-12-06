-- KWK window helpers, called from binds.lua (and from scripts via `hyprctl eval 'kwk.snap("tl")'`).
--   kwk.snap(corner)  Ctrl+Alt+1..4 — quarter-tile the active window (tl tr br bl); same key again → back to tiled
--   kwk.float_mode()  Super+Shift+Space / Super+Shift+V — toggle the active workspace between tiling and floating mode
--   kwk.layer_focus() Super+Ctrl+Space — jump focus between the tiled and the floating windows of this workspace
kwk = kwk or {}
kwk.snapped = {}      -- window address → corner it was snapped to

local RUNTIME   = os.getenv("XDG_RUNTIME_DIR") or "/tmp"
local STATEFILE = RUNTIME .. "/kwk-hypr-float"     -- read by Waybar (custom/floatmode)

-- Hyprland returns vectors as {x=,y=} or {a,b}; accept either.
local function vec(t)
    if type(t) ~= "table" then return 0, 0 end
    return t.x or t.w or t.width or t[1] or 0, t.y or t.h or t.height or t[2] or 0
end

-- Monitor reserved area (bar etc.) as left, top, right, bottom
local function reserved(m)
    local r = m.reserved
    if type(r) == "number" then return r, r, r, r end
    if type(r) ~= "table" then return 0, 0, 0, 0 end
    return r.left or r[1] or 0, r.top or r[2] or 0, r.right or r[3] or 0, r.bottom or r[4] or 0
end

local function sel(w)
    local a = tostring(w.address)
    return "address:" .. (a:sub(1, 2) == "0x" and a or ("0x" .. a))
end

local function notify(title, body)
    hl.exec_cmd(string.format(
        "notify-send -a Hyprland -t 1600 -h string:x-canonical-private-synchronous:kwk-hypr %q %q", title, body))
end

-- ── Quarter snapping ─────────────────────────────────────────────────────────
function kwk.snap(corner)
    local w = hl.get_active_window()
    if not w then return end
    local key = tostring(w.address)

    if kwk.snapped[key] == corner then                       -- pressed again: back to the layout
        kwk.snapped[key] = nil
        if not kwk.is_float_ws(w.workspace) then
            hl.dispatch(hl.dsp.window.float({ window = sel(w), action = "disable" }))
        end
        return
    end

    local m = w.monitor or hl.get_active_monitor()
    if not m then return end
    local s = (m.scale and m.scale > 0) and m.scale or 1
    local l, t, r, b = reserved(m)
    local gi, go = kwk.gaps.inner, kwk.gaps.outer
    local mw, mh = m.width / s, m.height / s
    local cw = math.floor((mw - l - r - 2 * go - 2 * gi) / 2)
    local ch = math.floor((mh - t - b - 2 * go - 2 * gi) / 2)
    local x  = m.x + l + go + ((corner == "tr" or corner == "br") and (cw + 2 * gi) or 0)
    local y  = m.y + t + go + ((corner == "bl" or corner == "br") and (ch + 2 * gi) or 0)

    if not w.floating then hl.dispatch(hl.dsp.window.float({ window = sel(w), action = "enable" })) end
    hl.dispatch(hl.dsp.window.resize({ window = sel(w), x = cw, y = ch }))
    hl.dispatch(hl.dsp.window.move({ window = sel(w), x = x, y = y }))
    kwk.snapped[key] = corner
end

-- ── Per-workspace floating mode ──────────────────────────────────────────────
-- State lives in $XDG_RUNTIME_DIR so it survives `hyprctl reload` and is forgotten at logout.
kwk.float_ws = {}
do
    local f = io.open(STATEFILE, "r")
    if f then
        for line in f:lines() do if line ~= "" then kwk.float_ws[line] = true end end
        f:close()
    end
end

-- Hyprland hands workspaces over as userdata (not tables), so don't type-check for "table"
local function ws_key(ws)
    if ws == nil then return nil end
    local ok, k = pcall(function() return ws.id or ws.name end)
    if not ok or k == nil then return nil end
    return tostring(k)
end

function kwk.is_float_ws(ws)
    local k = ws_key(ws)
    return k ~= nil and kwk.float_ws[k] == true
end

local function save_state()
    local f = io.open(STATEFILE, "w")
    if f then
        for k in pairs(kwk.float_ws) do f:write(k, "\n") end
        f:close()
    end
    hl.exec_cmd("pkill -RTMIN+8 waybar")                    -- refresh the Waybar indicator
end

function kwk.float_mode()
    local ws = hl.get_active_workspace()
    local k = ws_key(ws)
    if not k then return end
    local on = not kwk.float_ws[k]
    kwk.float_ws[k] = on or nil

    for _, w in ipairs(hl.get_workspace_windows(ws) or {}) do
        if w.floating ~= on then
            local x, y = vec(w.at)
            local ww, wh = vec(w.size)
            hl.dispatch(hl.dsp.window.float({ window = sel(w), action = on and "enable" or "disable" }))
            if on and ww > 0 then                             -- float in place: keep the tiled geometry
                hl.dispatch(hl.dsp.window.resize({ window = sel(w), x = ww, y = wh }))
                hl.dispatch(hl.dsp.window.move({ window = sel(w), x = x, y = y }))
            end
        end
        if not on then kwk.snapped[tostring(w.address)] = nil end
    end
    save_state()
    notify("Workspace " .. (ws.name or k), on and "Floating mode — windows move freely" or "Tiling mode")
end

-- ── Jump between tiled and floating windows ───────────────────────────────────
-- Focuses the most recently used window of the *other* kind on this workspace (floating ones are raised).
function kwk.layer_focus()
    local ws = hl.get_active_workspace()
    if not ws then return end
    local cur = hl.get_active_window()
    local want_float = not (cur and cur.floating)
    local best
    for _, w in ipairs(hl.get_workspace_windows(ws) or {}) do
        if (w.floating == true) == want_float and not w.hidden then
            if not best or (w.focus_history_id or 0) < (best.focus_history_id or 0) then best = w end
        end
    end
    if not best then
        notify("Workspace " .. (ws.name or ws.id or ""), want_float and "No floating windows here" or "No tiled windows here")
        return
    end
    hl.dispatch(hl.dsp.focus({ window = sel(best) }))
    if want_float then hl.dispatch(hl.dsp.window.bring_to_top()) end
end

-- New windows (and windows moved in) follow their workspace's mode
local function follow_mode(w, ws)
    if w and not w.floating and kwk.is_float_ws(ws or w.workspace) then
        hl.dispatch(hl.dsp.window.float({ window = sel(w), action = "enable" }))
    end
end
hl.on("window.open", function(w) follow_mode(w) end)
hl.on("window.move_to_workspace", function(w, ws) follow_mode(w, ws) end)
hl.on("workspace.active", function() hl.exec_cmd("pkill -RTMIN+8 waybar") end)
hl.on("window.destroy", function(w) if w then kwk.snapped[tostring(w.address)] = nil end end)
