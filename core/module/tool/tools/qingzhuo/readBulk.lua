function qingzhuo.readBulk(addressTable, batchSize)
	if type(addressTable) ~= "table" then
		return {}
	end
	batchSize = tonumber(batchSize) or 512
	batchSize = math.floor(batchSize)
	if batchSize < 1 then
		batchSize = 512
	elseif batchSize > 512 then
		batchSize = 512
	end

	local results = {}
	local total = #addressTable

	local function readBatch(startIndex, endIndex)

		local headRequests = {}
		local headCount = 0
		for i = startIndex, endIndex do
			local addr = addressTable[i]
			if type(addr) == "number" and addr ~= 0 then
				headCount = headCount + 1
				local n = (headCount - 1) * 4
				headRequests[n + 1] = { address = addr,         flags = 1  }
				headRequests[n + 2] = { address = addr + 0x8,   flags = 4  }
				headRequests[n + 3] = { address = addr + 0xC,   flags = 4  }
				headRequests[n + 4] = { address = addr + 0x10,  flags = 32 }
			end
		end
		if headCount == 0 then return end

		local heads = gg.getValues(headRequests)
		headRequests = nil

		local byteRequests = {}
		local bytePlan = {}
		local requestIndex = 1

		for i = startIndex, endIndex do
			local addr = addressTable[i]
			if type(addr) == "number" and addr ~= 0 then
				local b0   = heads[requestIndex]
				local szLo = heads[requestIndex + 1]
				local szHi = heads[requestIndex + 2]
				local ptr  = heads[requestIndex + 3]
				requestIndex = requestIndex + 4

				local firstByte = b0 and b0.value or 0
				if firstByte < 0 then

					firstByte = firstByte + 256
				end

				local byteCount = 0
				local targetAddress = 0

				if (firstByte & 1) == 0 then

					byteCount = firstByte >> 1
					targetAddress = addr + 1
				else

					local lo = szLo and szLo.value or 0
					local hi = szHi and szHi.value or 0
					if lo < 0 then lo = lo + 0x100000000 end
					if hi < 0 then hi = hi + 0x100000000 end
					byteCount = lo + hi * 0x100000000
					targetAddress = ptr and ptr.value or 0
				end

				if byteCount > 0 and byteCount <= 4096 and targetAddress ~= 0 then
					bytePlan[#bytePlan + 1] = {
						index = i,
						byteCount = byteCount,
						start = #byteRequests + 1,
					}
					for j = 0, byteCount - 1 do
						byteRequests[#byteRequests + 1] = {
							address = targetAddress + j,
							flags = 1
						}
					end
				end
			end
		end
		heads = nil
		if #byteRequests == 0 then return end

		local allBytes = gg.getValues(byteRequests)
		byteRequests = nil

		for _, plan in ipairs(bytePlan) do
			local byteCount = plan.byteCount
			local validChars = {}
			local charCount = 0
			for j = 0, byteCount - 1 do
				local v = allBytes[plan.start + j]
				if not v then break end
				local char = v.value & 0xFF
				if char == 0 then break end
				charCount = charCount + 1
				validChars[charCount] = Stack.BYTE2CHAR.byId[char] or "?"
			end
			if charCount > 0 then
				results[#results + 1] = {
					str = table.concat(validChars),
					address = addressTable[plan.index],
					byteCount = byteCount
				}
			end
		end
		allBytes = nil
		bytePlan = nil
	end

	for startIndex = 1, total, batchSize do
		local endIndex = math.min(startIndex + batchSize - 1, total)
		readBatch(startIndex, endIndex)
	end
	return results
end

return qingzhuo.readBulk
