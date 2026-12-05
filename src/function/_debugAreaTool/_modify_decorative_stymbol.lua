function _modify_decorative_stymbol()
    local input = gg.prompt({L("Enter Emoji symbol")},{info.gui.decorative_symbol},{"text"})
    if not input then
        return _debugAreaTool()
    end
    local emojiVal = input[1]
    if not emojiVal or emojiVal == "" then
        return _debugAreaTool()
    end
    info.gui.decorative_symbol = emojiVal
    local targetSymbolSavePath = info.path.configs.."decorative_symbol.cfg"
    local fileHandle = io.open(targetSymbolSavePath,"w")
    if fileHandle then
        fileHandle:write(emojiVal)
        fileHandle:close()
    end
end


