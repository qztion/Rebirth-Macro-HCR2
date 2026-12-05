local original_alert = gg.alert
function gg.alert(text, b1, b2, b3)
    return original_alert(info.gui.decorative_symbol .. "\t" .. tostring(text) .. "\t" .. info.gui.decorative_symbol, b1, b2, b3)
end
