-- [focus-mode] Super+Shift+G → kwk-focus. A config reload (Super+Shift+R) always leaves focus mode cleanly.
hl.bind("SUPER + SHIFT + G", hl.dsp.exec_cmd("kwk-focus"), { description = "Focus / game mode toggle" })
hl.on("config.reloaded", function()
    hl.exec_cmd([[f="${XDG_RUNTIME_DIR:-/tmp}/kwk-hypr-focus"; [ -e "$f" ] && rm -f "$f" && swaync-client -df -sw; pkill -RTMIN+9 waybar]])
end)
