function readApplicationGlobalConfiguration()
    local targetSymbolSavePath = info.path.configs.."decorative_symbol.cfg"
    local fileHandle = io.open(targetSymbolSavePath,"r")
    if fileHandle then
        local loadedSymbolContent = fileHandle:read("*a")
        fileHandle:close()
        info.gui.decorative_symbol = loadedSymbolContent
    else
        info.gui.decorative_symbol = info.gui.decorative_symbol
    end
end