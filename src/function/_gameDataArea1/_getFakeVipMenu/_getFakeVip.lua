function _getFakeVip_enabled()
    local game_status_pointerList = gg.getValuess({{ address = getGameStatus + 0x3A8, flags = 32}})
    if game_status_pointerList[1] == nill then
       gg.alert(L("Pointer not found!"))
        return _gameDataArea1()
    end
    local game_status_pointer = game_status_pointerList[1].value
    if game_status_pointer == nil or game_status_pointer == 0 then 
        return
    end
    local game_status_fakeVip = {{ address = game_status_pointer + 0x2C, flags = 4, value = 1}}
    gg.setValues(game_status_fakeVip)
    gg.addListItems(game_status_fakeVip)
    gg.toast(L("Fake Vip Unlock Succes!"))
end

function _getFakeVip_disabled()
    local game_status_pointerList = gg.getValuess({{ address = getGameStatus + 0x3A8, flags = 32}})
    if game_status_pointerList[1] == nill then
       gg.alert(L("Pointer not found!"))
        return _gameDataArea1()
    end
    local game_status_pointer = game_status_pointerList[1].value
    if game_status_pointer == nil or game_status_pointer == 0 then 
        return
    end
    local game_status_fakeVip = {{ address = game_status_pointer + 0x2C, flags = 4, value = 0}}
    gg.setValues(game_status_fakeVip)
    gg.addListItems(game_status_fakeVip)
    gg.toast(L("Fake Vip Unlock Succes!"))
end

