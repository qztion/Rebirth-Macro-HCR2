function compileSelectedExternalScriptFile()
    local ret = gg.prompt({"选择待编译脚本"},{gg.EXT_STORAGE},{"file"})
    if not ret then return end
    local srcPath = ret[1]
    local fd = io.open(srcPath,"r")
    if not fd then print("无法读取源文件") return end
    local src = fd:read("*a")
    fd:close()
    local f,err = load(src)
    if not f then print("脚本语法错误: "..tostring(err)) return end
    local bc = string.dump(f)
    local outPath = srcPath..".lua"
    local wfd = io.open(outPath,"wb")
    if not wfd then print("无法写入输出文件") return end
    wfd:write(bc)
    wfd:close()
    print("编译完成 -> "..outPath)
end
compileSelectedExternalScriptFile()