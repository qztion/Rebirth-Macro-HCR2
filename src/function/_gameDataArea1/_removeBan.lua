loadModule("src/function/_gameDataArea1/_removeBan/_removeBan_core.lua")

function _removeBan()
    local main_clause = gg.alert(L("Have you already banned it?\n\nIf you have been banned,Please read this clause :\n\n1.You were not successfully unbanned on the server\n2.Without being banned, using this feature may result in your account being banned from the leaderboard, and it may also cause the adventure mode to not be star rated\n3.After using this feature, your account may not be able to connect to the internet"), L("I have read this clause.And prepare to Activate it"), L("I haven't been banned yet.don't use this feature and exit"))
    if main_clause == 1 then
        _removeBan_core()
    else
    return _gameDataArea1()
    end
end