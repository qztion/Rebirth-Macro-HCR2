--[[
qingzhuo.searchNumberModify(clearSearchList, clearSavedList, memRange, searchValue, searchType, refineValue, refineType, takeCountArg, setNewValue, setNewType)
参数说明：
clearSearchList: boolean
    true = 清空GG搜索结果列表(gg.clearResults())
    false = 不清空搜索结果列表
clearSavedList: boolean
    true = 清空GG保存列表(gg.clearList())
    false = 不清空保存列表
memRange: number
    设置搜索的内存范围，例如 gg.REGION_C_HEAP | gg.REGION_C_ALLOC
searchValue: string|number
    gg.searchNumber 使用的搜索目标数值
searchType: number
    gg.searchNumber 使用的数据类型，如 gg.TYPE_DWORD、gg.TYPE_FLOAT
refineValue: nil|string|number
    改善数值；传入nil代表不执行gg.refineNumber改善操作；有值则执行改善
refineType: number
    gg.refineNumber 使用的数据类型，仅refineValue不为nil时生效
takeCountArg: boolean|number
    若为true：获取当前全部搜索结果数量(gg.getResultCount())作为读取条数
    若为false：固定读取100000条结果
    若为数字：直接使用该数字作为读取结果条数
setNewValue: string|number
    gg.editAll 要批量修改成的目标数值
setNewType: number
    gg.editAll 批量修改使用的数据类型，如 gg.TYPE_DWORD、gg.TYPE_FLOAT

逻辑流程：
1. 根据布尔参数决定是否清空搜索列表、保存列表
2. 设置内存范围，执行 gg.searchNumber 搜索
3. refineValue不为nil时执行 gg.refineNumber 数值改善
4. 解析 takeCountArg 得到读取结果条数，调用 gg.getResults 获取结果
5. 搜索结果不为空时，执行 gg.editAll 批量修改全部结果
]]
function qingzhuo.searchNumberModify(clearSearchList, clearSavedList, memRange, searchValue, searchType, refineValue, refineType, takeCountArg, setNewValue, setNewType)
    if clearSearchList then
        gg.clearResults()
    end
    if clearSavedList then
        gg.clearList()
    end
    gg.setRanges(memRange)
    gg.searchNumber(searchValue, searchType)

    if refineValue ~= nil then
        gg.refineNumber(refineValue, refineType)
    end

    local takeCount
    if type(takeCountArg) == "boolean" then
        if takeCountArg then
            takeCount = gg.getResultCount()
        else
            takeCount = 100000
        end
    else
        takeCount = takeCountArg
    end

    local res = gg.getResults(takeCount)
    if res and #res > 0 then
        gg.editAll(setNewValue, setNewType)
    end
end
