-- [alt-tab] rofi window switcher. Opens on the previous window; keep Alt held and press Tab / Shift+Tab to move, Enter picks.
local switcher = "pkill -x rofi || rofi -show window -selected-row 1"
    .. [[ -kb-row-down 'Alt+Tab,Down,Control+n' -kb-row-up 'Alt+ISO_Left_Tab,Alt+Shift+Tab,Up,Control+p']]
    .. [[ -kb-element-next '' -kb-element-prev '' -kb-mode-next 'Shift+Right' -kb-mode-previous 'Shift+Left']]
hl.bind("ALT + TAB",         hl.dsp.exec_cmd(switcher),                           { description = "Window switcher" })
hl.bind("ALT + SHIFT + TAB", hl.dsp.exec_cmd(switcher:gsub("row 1", "row 0", 1)), { description = "Window switcher (reverse)" })
