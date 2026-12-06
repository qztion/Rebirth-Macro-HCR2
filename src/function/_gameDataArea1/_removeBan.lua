loadModule("src/function/_gameDataArea1/_removeBan/_removeBan_core.lua")
loadModule("src/function/_gameDataArea1/_removeBan/clause.lua")
function _removeBan()
    local main_clause = gg.alert(_removeTheBanClause)
    if main_clause == 1 then
        _removeBan_core()
    else
    return _gameDataArea1()
    end
end