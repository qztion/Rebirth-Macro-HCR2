function parseAddressValue(rawText)
    if type(rawText) ~= "string" then
        return nil
    end
    local text = rawText:gsub("%s+", "")
    if text == "" then
        return nil
    end
    if text:match("^0[xX][0-9A-Fa-f]+$") then
        return tonumber(text:sub(3), 16)
    end
    if text:match("^[0-9]+$") then
        return tonumber(text, 10)
    end
    if text:match("^[0-9A-Fa-f]+$") then
        return tonumber(text, 16)
    end
    return nil
end
