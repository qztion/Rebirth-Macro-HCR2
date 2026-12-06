qingzhuo = {}
loadMods = {
    _hasRunSetup = false,
    loadedVfsSet = {}
}

TagVariablesInTheBackgroundOfTheLoopMenu = 0
MenuRecordTable = {}


module_name_list = {
	"getAllStringsDeep",
	"base64Encode-base64Decode",
	"strToHex-hexToStr",
	"searchNumberModify",
	"createFolder",
	"findFunction",
	"executeFunction",
	"tableToString",
	"get_info_getDump",
	"characterToFlagConversion"
}

--[[module_name_list_boot = {
	"application_process_check",
	"memory_judgment",
	"boot_decryption",
	"boot_encryption"
	"load_mod",
}]]





loadModule("core/info/info.lua")
loadModule("core/info/get_info.lua")
loadModule("src/configs/link/main_link.lua")
loadModule("core/module/tool/master_control.lua")
loadModule("core/module/tool/boot/load_mod.lua")
loadModule("core/gui/master_control.lua")
loadModule("src/languageS.lua")
loadModule("src/getGameData/getGameStatus.lua")
loadModule("src/main/main.lua")

setupLanguageSystem()
openLanguageSelectDialog()
readApplicationGlobalConfiguration()

qingzhuo.createFolder(info.path.grassroots_path)
qingzhuo.createFolder(info.path.configs)
qingzhuo.createFolder(info.path.data)
qingzhuo.createFolder(info.path.user)
qingzhuo.createFolder(info.path.offset)
qingzhuo.createFolder(info.path.mods)

getGameStatus = getGameStatus() or nil


