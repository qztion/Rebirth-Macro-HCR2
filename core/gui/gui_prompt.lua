local original_prompt = gg.prompt
function gg.prompt(options, defaults, types)
    local tt = {}
    for i, v in ipairs(options) do
        tt[i] = info.gui.decorative_symbol .. "\t\t" .. v .. "\t\t" .. info.gui.decorative_symbol
    end
    return original_prompt(tt, defaults, types)
end
