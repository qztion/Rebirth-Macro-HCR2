function qingzhuo.stringToAob(str, withLength)
	if type(str) ~= "string" then
		return nil
	end
	local len = #str
	local parts = { "h" }
	local cursor = 2

	local lengthHex
	if withLength then
		lengthHex = ("%02X"):format(len * 2)
		parts[cursor] = lengthHex
		cursor = cursor + 1
	end
	for i = 1, len do
		parts[cursor + i - 1] = ("%02X"):format(str:byte(i))
	end

	if withLength then
		parts[cursor + len] = "00"
	end
	return table.concat(parts, " "), lengthHex and ("h " .. lengthHex)
end

return qingzhuo.stringToAob
