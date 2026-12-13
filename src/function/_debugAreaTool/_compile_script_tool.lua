function _compile_script_tool()
    local ret = gg.prompt({L("Select the script to be compiled")},{gg.EXT_STORAGE},{"file"})
    if not ret then return end
    local srcPath = ret[1]
    local fd = io.open(srcPath,"r")
    if not fd then print(L("Unable to read source file")) return end
    local src = fd:read("*a")
    fd:close()
    local f,err = load(src)
    if not f then print(L("Script syntax error: ")..tostring(err)) return end
    local bc = string.dump(f)
    local outPath = srcPath..".lua"
    local wfd = io.open(outPath,"wb")
    if not wfd then print(L("Unable to write to output file")) return end
    wfd:write(bc)
    wfd:close()
    print(L("Compilation completed -> ")..outPath)
end