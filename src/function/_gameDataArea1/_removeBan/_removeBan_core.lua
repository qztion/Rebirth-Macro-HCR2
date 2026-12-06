function _removeBan_core()
    gg.setRanges(8)
    gg.clearResults()
    gg.searchNumber("~A8 LSR W0, W8, #0x7",gg.TYPE_DWORD)
    local searchResult=gg.getResults(1)[1]
    if not searchResult then
      gg.alert(L("No search results!"))
      return _gameDataArea1()
    end
    local addr1=searchResult.address - 0xC
    local modifyTable1={{address=addr1,flags=gg.TYPE_DWORD,value="~A8 RET"}}
    gg.setValues(modifyTable1)
    local addr2=searchResult.address - 0x10
    local modifyTable2={{address=addr2,flags=gg.TYPE_DWORD,value="~A8 MOV W0, WZR"}}
    gg.setValues(modifyTable2)
    gg.alert(L("Removed ban Success"))
end