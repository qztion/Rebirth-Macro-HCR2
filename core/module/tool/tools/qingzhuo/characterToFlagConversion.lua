function qingzhuo.characterToFlagConversion(inputStr)
    local offsetVal = 127397
    local codePointList = {}
    for i = 1, #inputStr do
        local byteCode = string.byte(inputStr, i)
        local targetCode
        if byteCode >= 65 and byteCode <= 90 then
            targetCode = byteCode + offsetVal
        elseif byteCode >= 97 and byteCode <= 122 then
            targetCode = (byteCode - 32) + offsetVal
        end
        if targetCode ~= nil then
            table.insert(codePointList, utf8.char(targetCode))
        end
    end
    local resultStr = table.concat(codePointList)
    return resultStr
end
