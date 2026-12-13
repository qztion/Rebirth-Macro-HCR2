local _scriptDir   = gg.getFile():match("(.*/)") or ""
local _moduleCache = {}
local _moduleLoaded = {}
loadModule = function(name)
	local key = name:gsub("^%./", "")
	if not key:match("%.lua$") then key = key .. ".lua" end
	local path = _scriptDir .. key
	if _moduleLoaded[path] then return _moduleCache[path] end

	local ok, chunk = pcall(dofile, path)
	if not ok then
		print("Error: module load failed -> "..path)
		return nil
	end

	_moduleCache[path] = chunk
	_moduleLoaded[path] = true
	return chunk
end

local _ok, _err = pcall(loadModule, "core/Initialize_allocation.lua")
loadModule("src/main/main.lua")
if not _ok then
	gg.alert("Errors: Initialization module missing\n\n" .. tostring(_err))
	os.exit()
end



while true do
	gg.sleep(100)
	if gg.isVisible(true) then
		gg.setVisible(false)
		local lastFunctionMenu = MenuRecordTable[#MenuRecordTable]
		if lastFunctionMenu then
			qingzhuo.executeFunction(lastFunctionMenu[1], lastFunctionMenu[2])
		else
			main()
		end
	end
end

