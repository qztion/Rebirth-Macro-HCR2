_getCoinData = loadModule("src/function/_gameDataArea1/_shopCoinQuantity/_getCoinData.lua") or _getCoinData()
function _shopCoinQuantity()
    local promptResponse = gg.prompt({L("Please enter coin quantity"), L("Please enter price")}, {"10000000", "1"}, {"number", "number"})
    if promptResponse == nil then
        return
    end
    local validCoinAddressList = _getCoinData
    if #validCoinAddressList == 0 then
        return
    end
    local floatWriteVal = promptResponse[1]
    local dwordWriteVal = promptResponse[2]
    local numFloat = tonumber(floatWriteVal)
    local numDword = tonumber(dwordWriteVal)
    local fMin, fMax = -3.402823466e38, 3.402823466e38
    local iMin, iMax = -2147483648, 2147483647
    if not numFloat or not numDword then
        return
    end
    if numFloat < fMin or numFloat > fMax or numDword < iMin or numDword > iMax then
        return
    end
    local prepareWriteEntryList = {}
    for i = 1, #validCoinAddressList do
        local baseFrom33 = validCoinAddressList[i].address
        local floatAddr = baseFrom33 - 0x4
        local dwordAddr = baseFrom33 - 0x8
        local floatEntry = {address = floatAddr, flags = gg.TYPE_FLOAT, value = floatWriteVal}
        local dwordEntry = {address = dwordAddr, flags = gg.TYPE_DWORD, value = dwordWriteVal}
        table.insert(prepareWriteEntryList, floatEntry)
        table.insert(prepareWriteEntryList, dwordEntry)
    end
    gg.setValues(prepareWriteEntryList)
end
