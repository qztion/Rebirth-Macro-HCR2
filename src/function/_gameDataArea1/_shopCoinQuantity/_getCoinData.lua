function _getCoinData()
    gg.clearResults()
    gg.clearList()
    gg.setRanges(4)
    gg.searchNumber("h 10 63 6F 6E 76 65 72 74")
    gg.refineNumber("16",gg.TYPE_BYTE)
    local resultCount = gg.getResultsCount()
    local searchResultList = gg.getResults(resultCount)
    local prepareReadEntryList = {}
    for i = 1, #searchResultList do
        table.insert(prepareReadEntryList, {address = searchResultList[i].address + 0x20, flags = gg.TYPE_DWORD})
    end
    local readResultEntryList = gg.getValues(prepareReadEntryList)
    local filterFinalEntryList = {}
    for i = 1, #readResultEntryList do
        if type(readResultEntryList[i])=="table" and readResultEntryList[i].value == 33 then
            local addrStore33 = searchResultList[i].address + 0x20
            table.insert(filterFinalEntryList, {address = addrStore33})
        end
    end
    return filterFinalEntryList
end


