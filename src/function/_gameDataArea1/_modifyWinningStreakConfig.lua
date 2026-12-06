function readStreakData(structPtr)
    if not structPtr or structPtr == 0 then return nil end
    local streakData = {
        key = gg.getValues({{address = structPtr + 0x6AC, flags = 4}})[1].value or 0,
        curPtr = gg.getValues({{address = structPtr + 0x768, flags = 32}})[1].value or 0,
        maxPtr = gg.getValues({{address = structPtr + 0x770, flags = 32}})[1].value or 0
    }
    streakData.curVal = streakData.curPtr ~= 0 and (gg.getValues({{address = streakData.curPtr + 0x1C, flags = 4}})[1].value or 0) or 0
    streakData.maxVal = streakData.maxPtr ~= 0 and (gg.getValues({{address = streakData.maxPtr + 0x1C, flags = 4}})[1].value or 0) or 0
    return streakData
end

function modifyMaxStreak(streakData, newNum)
    if not streakData or streakData.maxPtr == 0 then return false end
    local num = math.min(2147483647, math.max(0, math.floor(newNum or 0)))
    gg.setValues({
        {address = streakData.maxPtr + 0x18, flags = 4, value = streakData.key},
        {address = streakData.maxPtr + 0x1C, flags = 4, value = num},
        {address = streakData.maxPtr + 0x20, flags = 4, value = 0},
        {address = streakData.maxPtr + 0x24, flags = 4, value = 0}
    })
    return true
end
