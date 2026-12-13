--请使用lua 5.4运行
--请不请使用gg环境下的该lua
if gg ~= nil then
    return
end
local FilePath = "/storage/emulated/0/FG/gentle_packed.lua"
local OutRoot = "/storage/emulated/0/FG/vfs_dump"

local F = io.open(FilePath, "r")
if not F then
    print("无法打开文件")
    return
end
local Text = F:read("*a")
F:close()

local function MkDir(Path)
    os.execute("mkdir -p '" .. Path .. "'")
end

local Pos = 1
while true do
    local KeyStart, KeyEnd, Quote, Key = Text:find('__vfs%[(["\'])(.-)%1%]%s*=', Pos)
    if not KeyStart then break end
    Pos = KeyEnd + 1

    local Bs, Be, EqStr = Text:find('%[(=*)%[', Pos)
    if not Bs then break end
    local ClosePat = '%]' .. EqStr .. '%]'

    local Cs, Ce = Text:find(ClosePat, Be + 1)
    if not Cs then break end

    local Source = Text:sub(Be + 1, Cs - 1)
    local OutPath = OutRoot .. "/" .. Key
    local Dir = OutPath:match("^(.*)/[^/]+$")
    if Dir then
        MkDir(Dir)
    end
    local W = io.open(OutPath, "wb")
    if W then
        W:write(Source)
        W:close()
        print("dump: " .. Key)
    end
    Pos = Ce + 1
end

print("\n完成，输出目录：" .. OutRoot)
