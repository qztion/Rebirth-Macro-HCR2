function qingzhuo.strToHex(str, reverse)
    reverse = not not reverse
    if type(str) ~= "string" then
        print(L("Error: strToHex failed, input must be string type."))
        return nil
    end
    local bytes = {}
    for i = 1, #str do
        bytes[#bytes + 1] = str:byte(i)
    end
    if reverse then
        local tmp = {}
        for i = #bytes, 1, -1 do
            tmp[#tmp + 1] = bytes[i]
        end
        bytes = tmp
    end
    local out = {}
    for _,b in ipairs(bytes) do
        out[#out + 1] = string.format("%02X", b)
    end
    return table.concat(out)
end

function qingzhuo.hexToStr(hex, reverse)
    reverse = not not reverse
    if type(hex) ~= "string" then
        print(L("Error: hexToStr failed, input must be string type."))
        return nil
    end
    hex = hex:gsub("%s+", "")
    if #hex % 2 ~= 0 then
        print(L("Error: hexToStr failed, hex string length invalid."))
        return nil
    end
    if hex:find("[^0-9A-Fa-f]") then
        print(L("Error: hexToStr failed, contains invalid hex character."))
        return nil
    end
    local bytes = {}
    for i = 1, #hex, 2 do
        local s = hex:sub(i, i + 1)
        bytes[#bytes + 1] = tonumber(s, 16)
    end
    if reverse then
        local tmp = {}
        for i = #bytes, 1, -1 do
            tmp[#tmp + 1] = bytes[i]
        end
        bytes = tmp
    end
    local out = {}
    for _,b in ipairs(bytes) do
        out[#out + 1] = string.char(b)
    end
    return table.concat(out)
end
