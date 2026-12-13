function qingzhuo.requireClass(classes_parameter)
	if type(classes_parameter) ~= "string" or classes_parameter == "" then
		return nil
	end
	local cached = basicdata.classes[classes_parameter]
	if cached and cached ~= false then
		return cached
	end
	local ok, m = pcall(loadModule, "basicdata/classes/" .. classes_parameter .. ".lua")
	if not ok or type(m) ~= "table" then
		print(L("requireClass error!"))
		return nil
	end
	basicdata.classes[classes_parameter] = m
	return m
end

return qingzhuo.requireClass
