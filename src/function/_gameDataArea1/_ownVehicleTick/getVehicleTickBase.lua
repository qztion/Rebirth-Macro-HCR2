function getVehicleTickBase()
    gg.clearResults()
    gg.setRanges(gg.REGION_C_DATA)
    gg.searchNumber("42C8000041200000h", gg.TYPE_DWORD)
    local res = gg.getResults(1)
    if #res <= 0 then
        return nil
    end
    local baseAddr = res[1].address - 0x4
    return baseAddr
end

return getVehicleTickBase