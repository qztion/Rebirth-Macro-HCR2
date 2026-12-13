local PTR_MIN = 0x10000
local PTR_MAX = 0x7FFFFFFFFFFF

function qingzhuo.isValidPtr(v)
	return type(v) == "number" and v > PTR_MIN and v < PTR_MAX
end

return qingzhuo.isValidPtr
