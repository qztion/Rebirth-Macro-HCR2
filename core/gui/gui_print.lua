local original_print = print
local markerHash = "8047e5a754b1dafc184ad2c48a8c1f64fa7521984e20bed9fc78fb0bb4fe437b"

function print(...)
    local args = {...}
    local out = {}
    local skipWrap = false

    for _,v in ipairs(args) do
        local s = tostring(v)
        if string.find(s, markerHash, 1, true) then
            skipWrap = true
            s = string.gsub(s, markerHash, "")
        end
        table.insert(out, s)
    end

    local str = table.concat(out,"\t")

    if not skipWrap then
        str = info.gui.decorative_symbol .. "\t" .. str .. "\t" .. info.gui.decorative_symbol
    end
    original_print(str)
end
