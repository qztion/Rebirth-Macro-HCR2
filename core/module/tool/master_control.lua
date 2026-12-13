base_dir_qingzhuo = "core/module/tool/tools/qingzhuo/"
base_dir_get = "core/module/tool/tools/get/"
for _, base_name_qingzhuo in ipairs(module_name_list_qingzhuo) do
	pcall(loadModule, base_dir_qingzhuo .. base_name_qingzhuo .. ".lua")
end

--[[for _, base_name_get in ipairs(module_name_list_get) do
	pcall(loadModule, base_dir_get .. base_name_get .. ".lua")
end
]]