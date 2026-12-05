function getGameStatus()
	gg.clearResults()
	local gameStatusRange = { gg.REGION_C_ALLOC, gg.REGION_OTHER }
	local baseGameStatus = 0
	for i = 1, 2 do
		gg.setRanges(gameStatusRange[i])
		gg.searchNumber(":startup_count", 1)
		gg.refineNumber(":s", 1)
		local getResult = gg.getResults(gg.getResultsCount())
		gg.clearResults()
		if #getResult > 0 then
			local getFirstPointer = gg.getValues({ { address = (getResult[1].address - 0x1) + 0x20, flags = 32 } })[1].value
			baseGameStatus = getFirstPointer + 0x10
			break
		elseif #getResult == 0 and i == 2 then
			gg.alert(L("No Results"))
			baseGameStatus = 0
		end
	end
	if baseGameStatus == 0 then
		return 0
	end
	local getPointer = gg.getValues({ { address = baseGameStatus + 0x70, flags = 32 } })
	return getPointer[1].value
end
