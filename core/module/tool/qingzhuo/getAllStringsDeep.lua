qingzhuo.getAllStringsDeep = function(t, visited, outArr, _isSubCall)
    if type(t) ~= "table" then
        return outArr or ""
    end
    visited = visited or {}
    outArr = outArr or {}
    if visited[t] then
        return table.concat(outArr,"\n")
    end
    visited[t] = true
    for k, v in pairs(t) do
        local vt = type(v)
        if vt == "table" then
            qingzhuo.getAllStringsDeep(v, visited, outArr, true)
        elseif vt == "string" then
            table.insert(outArr, k.." : "..v)
        end
    end
    local resultStr = table.concat(outArr,"\n")
    if not _isSubCall then
       -- print(resultStr)
    end
    return resultStr
end
