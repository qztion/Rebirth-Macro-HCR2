function _Github_project_repository()
    local link_menu = gg.alert(L("Github project link: ") .. link.main_link.Mygithub_project_link, L("Copy"), L("Back Debug Menu"))
    if link_menu == 1 then 
        gg.copyText(link.main_link.Mygithub_project_link)
    else
        return _debugAreaTool()
    end
end