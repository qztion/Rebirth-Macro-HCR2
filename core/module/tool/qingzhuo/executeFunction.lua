qingzhuo.findFunction = qingzhuo.findFunction or loadModule("core/module/tool/qingzhuo/findFunction.lua")

function qingzhuo.executeFunction(funcName, params)
	local func = qingzhuo.findFunction(funcName)
	if type(func) == "function" then
		if params and #params > 0 then
			return func(table.unpack(params))
		else
			return func()
		end
	end
	return false
end

return qingzhuo.executeFunction
