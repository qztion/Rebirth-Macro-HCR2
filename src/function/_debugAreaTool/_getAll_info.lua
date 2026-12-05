function _getAll_info()
local info_text = qingzhuo.getAllStringsDeep(info) .. "\n\n" .. get_info:getDump()
local info_menu = gg.alert(info_text, L("Back Debug Menu"), L("Copy"))
  if info_menu == 2 then
    gg.copyText(info_text)
    gg.toast(L("Copied!"))
  else
    return _debugAreaTool()
  end
end