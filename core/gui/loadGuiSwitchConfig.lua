function loadGuiSwitchConfig()
    local cfgTarget = info.path.configs .. "gui_switch.lua"
    local fileHandle = io.open(cfgTarget, "r")
    if fileHandle then
        fileHandle:close()
        dofile(cfgTarget)
        return
    end
    ENABLE_GUI_TOAST = true
    ENABLE_GUI_ALERT = true
    ENABLE_GUI_CHOICE = true
    ENABLE_GUI_MULTICHOICE = true
    ENABLE_GUI_PROMPT = true
    ENABLE_GUI_PRINT = true
end
