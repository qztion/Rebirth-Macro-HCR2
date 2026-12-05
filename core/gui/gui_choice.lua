local original_choice = gg.choice
function gg.choice(options, selected, header)
    local tt = {}
    for i, v in ipairs(options) do
        tt[i] = info.gui.decorative_symbol .. "\t\t" .. v .. "\t\t" .. info.gui.decorative_symbol
    end
    return original_choice(tt, selected, header)
end
