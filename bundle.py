#!/usr/bin/env python3
import os
import datetime

def read_file(path):
    with open(path, "r", encoding="utf-8") as f:
        return f.read()

def escape_lua_longstr(text):
    return text.replace("]=]", "]= ]=]")

def main():
    root_dir = "."
    out_dir = os.path.join(root_dir, "lib", "bundled")
    out_file = os.path.join(out_dir, "Remacro_packed_all.lua")
    os.makedirs(out_dir, exist_ok=True)

    skip_exact = {
        "bundle.py",
        "packed_all.lua",
        "getAllStringsOfTheLFunction.py",
        "extract_vfs.lua",
        "lua_string_dump.lua",
        "start.lua"
    }
    skip_prefix = {
        "tool/",
        "lib/bundled/"
    }

    collect_files = []

    for dirpath, _, filenames in os.walk(root_dir):
        for fname in filenames:
            if not fname.lower().endswith(".lua"):
                continue
            full_path = os.path.join(dirpath, fname)
            rel_path = os.path.relpath(full_path, root_dir)
            rel_path = rel_path.replace(os.sep, "/")

            skip = False
            if rel_path in skip_exact:
                skip = True
            else:
                for p in skip_prefix:
                    if rel_path.startswith(p):
                        skip = True
                        break
            if skip:
                continue

            collect_files.append(rel_path)

    collect_files.sort(key=lambda x: 0 if x == "start.lua" else 1)

    timestamp = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    lines = []
    lines.append(f"-- Packed by bundle.py  •  {timestamp}")
    lines.append("-- Do not edit — regenerate with:  python bundle.py")
    lines.append("")
    lines.append("local __vfs = {}")
    lines.append("")

    for rel_path in collect_files:
        fullpath = os.path.join(root_dir, rel_path)
        content = read_file(fullpath)
        safe_text = escape_lua_longstr(content)
        lines.append(f'__vfs[{repr(rel_path)}] = [=[')
        lines.append(safe_text)
        lines.append("]=]")
        lines.append("")

    loadmodule_code = '''
local _scriptDir   = gg.getFile():match("(.*/)") or ""
local _moduleCache = {}
local _moduleLoaded = {}
MenuRecordTable = {}

loadModule = function(name)
	local key = name:gsub("^%./", "")
	if not key:match("%.lua$") then key = key .. ".lua" end
	local path = key

	if _moduleLoaded[path] then
		return _moduleCache[path]
	end

	if __vfs[path] then
		local chunk, err = load(__vfs[path], "vfs:"..path)
		if not chunk then
			print("VFS load error: "..tostring(err))
			return nil
		end
		local ret = chunk()
		_moduleCache[path] = ret
		_moduleLoaded[path] = true
		return ret
	end

	local diskPath = _scriptDir .. path
	local ok, chunkRet = pcall(dofile, diskPath)
	if not ok then
		return nil
	end
	_moduleCache[path] = chunkRet
	_moduleLoaded[path] = true
	return chunkRet
end
'''
    lines.append(loadmodule_code)

    entry_code = '''
local _ok, _err = pcall(loadModule, "core/Initialize_allocation.lua")
loadModule("src/main/main.lua")
if not _ok then
	gg.alert("Errors: Initialization module missing\\n\\n" .. tostring(_err))
	os.exit()
end

while true do
	gg.sleep(100)
	if gg.isVisible(true) then
		gg.setVisible(false)
		local lastFunctionMenu = MenuRecordTable[#MenuRecordTable]
		if lastFunctionMenu then
			qingzhuo.executeFunction(lastFunctionMenu[1], lastFunctionMenu[2])
		else
			main()
		end
	end
end
'''
    lines.append(entry_code)

    with open(out_file, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))

    print(f"打包完成 -> {out_file}")
    print(f"共嵌入 {len(collect_files)} 个lua模块：")
    for item in collect_files:
        print(f"  - {item}")

if __name__ == "__main__":
    main()
