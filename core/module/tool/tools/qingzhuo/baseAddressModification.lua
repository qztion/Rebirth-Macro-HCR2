function qingzhuo.baseAddressModification(libraryName, isUseStart, rangeIndex, offset, valueType, setValue, enableFreeze)
    local rangeList = gg.getRangesList(libraryName)
    local targetRange = rangeList[rangeIndex]
    local baseAddr
    if isUseStart then
        baseAddr = targetRange.start
    else
        baseAddr = targetRange["end"]
    end
    local targetAddress = baseAddr + offset
    local writeItem = {
        address = targetAddress,
        flags = valueType,
        value = setValue
    }
    if enableFreeze then
        writeItem.freeze = true
        writeItem.freezeType = gg.FREEZE_NORMAL
    end
    gg.setValues({writeItem})
end
