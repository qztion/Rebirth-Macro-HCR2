function qingzhuo.tableToString(tbl)
    local out = ""
    local function scan(t,prefix)
        for k,v in pairs(t) do
            if type(v)=="table" then
                scan(v,prefix..k..".")
            else
                out = out..prefix..k.." : "..tostring(v).."\n"
            end
        end
    end
    scan(tbl,"")
    return out
end
