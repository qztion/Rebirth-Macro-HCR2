local original_toast = gg.toast
function gg.toast(text, fast)
    return original_toast(info.gui.decorative_symbol .. "\t" .. tostring(text) .. "\t" .. info.gui.decorative_symbol, fast)
end
