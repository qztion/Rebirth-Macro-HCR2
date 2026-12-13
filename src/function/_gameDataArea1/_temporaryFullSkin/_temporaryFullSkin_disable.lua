function _temporaryFullSkin_disable()
    qingzhuo.baseAddressModification(info.game.lib,true,1,cd.fake_skin_offset,gg.TYPE_DWORD,"~A8 MOV W0, WZR",false)
    gg.toast(L("Disable Temporary Full Skin!"))
end