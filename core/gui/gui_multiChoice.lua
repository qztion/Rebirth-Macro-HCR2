local original_multiChoice = gg.multiChoice
function gg.multiChoice(options, selected, header)
    local tt = {}
    for i, v in ipairs(options) do
        tt[i] = info.gui.decorative_symbol .. "\t\t" .. v .. "\t\t" .. info.gui.decorative_symbol
    end
    return original_multiChoice(tt, selected, header)
end
