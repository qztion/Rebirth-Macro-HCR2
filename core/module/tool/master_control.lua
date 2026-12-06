base_dir = "core/module/tool/qingzhuo/"
base_dir_boot = "core/module/tool/boot/"
for _, base_name in ipairs(module_name_list) do
	pcall(loadModule, base_dir .. base_name .. ".lua")
end

--[[for _, base_name_boot in ipairs(module_name_list_boot) do
	pcall(loadModule, base_dir2 .. base_name_boot .. ".lua")
end]]