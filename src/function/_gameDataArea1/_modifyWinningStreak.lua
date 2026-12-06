loadModule("src/function/_gameDataArea1/_modifyWinningStreakConfig.lua")
function _modifyWinningStreak()
    local structPtr = getGameStatus
    if not structPtr or structPtr == 0 then return main() end
    local streakData = readStreakData(structPtr)
    if not streakData then return main() end
    if streakData.maxPtr == 0 then
        gg.alert(L("There is no record of the highest winning streak yet, so it cannot be modified"))
        return main()
    end
    local input = gg.prompt({L("Enter the maximum winning streak to be modified:")}, {"0"}, {"number"})
    if not input then return main() end
    modifyMaxStreak(streakData, input[1])
    gg.toast(L("Modified Success"))
end
