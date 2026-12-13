function _temporaryFullSkin_enable()
    qingzhuo.baseAddressModification(info.game.lib,true,1,cd.fake_skin_offset,gg.TYPE_DWORD,"~A8 MOV W0, #0x1",false)
    gg.toast(L("Temporary Full Skin Unlock Succes!"))
end