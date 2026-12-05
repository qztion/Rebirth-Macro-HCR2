loadModule("core/gui/loadGuiSwitchConfig.lua")
loadModule("core/gui/readApplicationGlobalConfiguration.lua")
loadGuiSwitchConfig()

if ENABLE_GUI_TOAST == true then
    loadModule("core/gui/gui_toast.lua")
end

if ENABLE_GUI_ALERT == true then
    loadModule("core/gui/gui_alert.lua")
end

if ENABLE_GUI_CHOICE == true then
    loadModule("core/gui/gui_choice.lua")
end

if ENABLE_GUI_MULTICHOICE == true then
    loadModule("core/gui/gui_multichoice.lua")
end

if ENABLE_GUI_PROMPT == true then
    loadModule("core/gui/gui_prompt.lua")
end

if ENABLE_GUI_PRINT == true then
    loadModule("core/gui/gui_print.lua")
end
