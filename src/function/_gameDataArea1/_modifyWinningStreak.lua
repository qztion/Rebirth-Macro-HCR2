loadModule("src/function/_modifyWinningStreakConfig.lua")
function _modifyWinningStreak()
    local structPtr = getGameStatus
    if not structPtr or structPtr == 0 then return _gameDataArea1() end
    local streakData = readStreakData(structPtr)
    if not streakData then return _gameDataArea1() end
    if streakData.maxPtr == 0 then
        gg.alert(L("There is no record of the highest winning streak yet, so it cannot be modified"))
        return _gameDataArea1()
    end
    local input = gg.prompt({L("Enter the maximum winning streak to be modified:")}, {"0"}, {"number"})
    if not input then return _gameDataArea1() end
    modifyMaxStreak(streakData, input[1])
end
