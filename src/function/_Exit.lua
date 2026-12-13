function _Exit()
    local exit_main = gg.alert(L("Are you sure you want to exit Re: Macro? "), L("Yes, I'm sure I'm quitting"), L("Back main menu")) 
    if exit_main == 1 then 
        _Exit_0()
    else
        return main()
    end
end

function _Exit_0()
    print(L([[
Re:Macro
【author infomation】
    author:]]) .. info.project.author ..
L([[   
    My QQ: 3691644708
    My Github:]] .. link.main_link.Mygithub_link ..
L([[
    My Group chat: 1085784632
    My Kwai: love6273552
    My Rtk: love6273552
by · 青浊(qzt)

]]),"8047e5a754b1dafc184ad2c48a8c1f64fa7521984e20bed9fc78fb0bb4fe437b"))
    os.exit()
end