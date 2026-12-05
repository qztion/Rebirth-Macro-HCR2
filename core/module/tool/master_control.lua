base_dir = "core/module/tool/qingzhuo/"
for _, base_name in ipairs(module_name_list) do
	pcall(loadModule, base_dir .. base_name .. ".lua")
end
