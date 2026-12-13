# GameGuardian 102.1 Lua 开发手册

> **来源**：`android.ext.Script` 反编译代码（VERSION 折算 `102.1`、BUILD 折算 `16158`）
>
> **内容**：常量、函数签名、表结构、注意点、逆向可抠点

`版本 102.1`　`Build 16158`　`函数 100 个`　`内存字段 8 个`

## 目录

- **速记** ｜ 零、先记这几条
- **常量篇** ｜ [一 环境常量](#一环境常量) · [二 数据类型](#二数据类型常量写内存搜索都要用) · [三 比较方式](#三比较方式常量) · [四 内存区域](#四内存区域常量) · [五 读写与冻结](#五读写模式与冻结常量) · [六 保护与指针](#六内存保护与指针常量) · [七 界面与汇编](#七界面与汇编常量)
- **接口篇** ｜ [八 模块与版本](#八模块与版本) · [九 弹窗与提示](#九弹窗与提示) · [十 悬浮按钮与界面](#十悬浮按钮与界面) · [十一 目标进程](#十一目标进程) · [十二 搜索结果](#十二搜索结果与数值修改) · [十三 搜索](#十三搜索) · [十四 保存列表](#十四保存列表) · [十五 内存区域与读写](#十五内存区域与读写) · [十六 时间与速度](#十六时间与速度) · [十七 编解码调试网络存档](#十七编解码调试网络存档) · [十八 内部接口](#十八内部接口源码标注-do-not-use)
- **标准库篇** ｜ [十九 os](#十九os-命名空间) · [二十 string](#二十string-命名空间) · [二十一 io](#二十一io-命名空间) · [二十二 debug](#二十二debug-命名空间)
- **结构篇** ｜ [二十三 表结构](#二十三表结构代码里直接照这个写) · [二十四 参数个数](#二十四每个接口的参数个数源码-z2-声明)
- **实践篇** ｜ [二十五 注意点](#二十五注意点) · [二十六 源码可抠点](#二十六从源码里能抠出来的东西)

---

## 零、先记这几条

1. **本包版本**：`gg.VERSION = "102.1"`，`gg.BUILD = 16158`，起始判定 `gg.require("102.1", 16158)`。
2. **函数共 100 个**：`gg.*` 73 个，`os / string / io / debug` 27 个。
3. **所有涉及内存条目的表**，键只认 8 个字段：`address`、`value`、`flags`、`name`、`freeze`、`freezeType`、`freezeFrom`、`freezeTo`。
4. `internal1` / `internal2` / `internal3` 源码里写死 **do not use**，禁止调用。
5. 地址一律按 `long` 传，脚本里直接写 `0x` 常量最稳。

---

# 常量篇

## 一、环境常量

| 常量 | 值 | 说明 | 用法 |
| --- | --- | --- | --- |
| `gg.VERSION` | `"102.1"` | 版本字符串 | `if gg.VERSION >= "102.1" then end` |
| `gg.VERSION_INT` | 运行时由版本串生成 | 版本号折算成的整数 | `local v = gg.VERSION_INT` |
| `gg.BUILD` | `16158` | 构建号 | `gg.require(nil, gg.BUILD)` |
| `gg.PACKAGE` | 运行时取 | GG 自身包名 | `local p = gg.PACKAGE` |
| `gg.ANDROID_SDK_INT` | 运行时取 | 当前系统 SDK 等级 | `if gg.ANDROID_SDK_INT >= 30 then end` |
| `gg.FILES_DIR` | — | GG 私有文件目录绝对路径 | `gg.FILES_DIR .. "/cfg.lua"` |
| `gg.CACHE_DIR` | — | GG 私有缓存目录绝对路径 | `gg.CACHE_DIR .. "/tmp.bin"` |
| `gg.EXT_FILES_DIR` | — | 外置文件目录，取不到时自动回退成 `FILES_DIR` | `gg.EXT_FILES_DIR .. "/dump"` |
| `gg.EXT_CACHE_DIR` | — | 外置缓存目录，取不到时自动回退成 `CACHE_DIR` | 用法同上 |
| `gg.EXT_STORAGE` | — | 外置存储根路径 | `gg.EXT_STORAGE .. "/Download"` |

## 二、数据类型常量（写内存、搜索都要用）

| 常量 | 值 | 说明 |
| --- | --- | --- |
| `gg.TYPE_AUTO` | 127 | 自动识别类型 |
| `gg.TYPE_BYTE` | 1 | 单字节，范围 -128~127 |
| `gg.TYPE_WORD` | 2 | 2 字节 |
| `gg.TYPE_DWORD` | 4 | 4 字节整数，最常用 |
| `gg.TYPE_XOR` | 8 | 异或加密值 |
| `gg.TYPE_FLOAT` | 16 | 单精度浮点 |
| `gg.TYPE_QWORD` | 32 | 8 字节整数 |
| `gg.TYPE_DOUBLE` | 64 | 双精度浮点 |

## 三、比较方式常量

| 常量 | 值 | 说明 |
| --- | --- | --- |
| `gg.SIGN_EQUAL` | `536870912`（`0x20000000`） | 等于 |
| `gg.SIGN_NOT_EQUAL` | `268435456`（`0x10000000`） | 不等于 |
| `gg.SIGN_LESS_OR_EQUAL` | `134217728`（`0x08000000`） | 小于等于 |
| `gg.SIGN_GREATER_OR_EQUAL` | `67108864`（`0x04000000`） | 大于等于 |
| `gg.SIGN_FUZZY_EQUAL` | `536870912` | 模糊搜索：没变 |
| `gg.SIGN_FUZZY_NOT_EQUAL` | `268435456` | 模糊搜索：变了 |
| `gg.SIGN_FUZZY_LESS` | `134217728` | 模糊搜索：变小 |
| `gg.SIGN_FUZZY_GREATER` | `67108864` | 模糊搜索：变大 |
| `gg.SIGN_INEQUAL` | `268435456` | `SIGN_NOT_EQUAL` 的别名 |
| `gg.SIGN_SMALLER` | `134217728` | `SIGN_LESS_OR_EQUAL` 的别名 |
| `gg.SIGN_LARGER` | `67108864` | `SIGN_GREATER_OR_EQUAL` 的别名 |

## 四、内存区域常量

| 常量 | 值 | 说明 |
| --- | --- | --- |
| `gg.REGION_C_HEAP` | 1 | C 堆 |
| `gg.REGION_JAVA_HEAP` | 2 | Java 堆 |
| `gg.REGION_C_ALLOC` | 4 | C 分配区 |
| `gg.REGION_C_DATA` | 8 | C 数据段 |
| `gg.REGION_C_BSS` | 16 | C BSS 段 |
| `gg.REGION_ANONYMOUS` | 32 | 匿名映射 |
| `gg.REGION_STACK` | 64 | 栈 |
| `gg.REGION_JAVA` | 65536 | 整个 Java 区 |
| `gg.REGION_CODE_APP` | 16384 | 应用代码段 |
| `gg.REGION_CODE_SYS` | 32768 | 系统代码段 |
| `gg.REGION_BAD` | 131072 | 不可访问区 |
| `gg.REGION_PPSSPP` | 262144 | PPSSPP 模拟器区 |
| `gg.REGION_ASHMEM` | 524288 | 共享内存 |
| `gg.REGION_VIDEO` | 1048576 | 显存映射 |
| `gg.REGION_OTHER` | -2080896 | 其余全部 |

## 五、读写模式与冻结常量

| 常量 | 值 | 说明 |
| --- | --- | --- |
| `gg.LOAD_VALUES` | 2 | 载入列表时只带值 |
| `gg.LOAD_VALUES_FREEZE` | 3 | 载入列表时带值和冻结状态 |
| `gg.LOAD_APPEND` | 8 | 追加而不是覆盖 |
| `gg.SAVE_AS_TEXT` | 1 | 列表存成可读文本而不是二进制 |
| `gg.FREEZE_NORMAL` | 0 | 普通冻结 |
| `gg.FREEZE_MAY_INCREASE` | 1 | 允许变大 |
| `gg.FREEZE_MAY_DECREASE` | 2 | 允许变小 |
| `gg.FREEZE_IN_RANGE` | 3 | 区间内随机 |

## 六、内存保护与指针常量

| 常量 | 值 | 说明 |
| --- | --- | --- |
| `gg.PROT_NONE` | 0 | 不可访问 |
| `gg.PROT_READ` | 2 | 可读 |
| `gg.PROT_WRITE` | 1 | 可写 |
| `gg.PROT_EXEC` | 4 | 可执行 |
| `gg.POINTER_NO` | 4 | 不是指针 |
| `gg.POINTER_READ_ONLY` | 8 | 指针指向只读区 |
| `gg.POINTER_WRITABLE` | 16 | 指针指向可写区 |
| `gg.POINTER_EXECUTABLE` | 2 | 指针指向可执行区 |
| `gg.POINTER_EXECUTABLE_WRITABLE` | 1 | 指针指向可执行可写区 |

## 七、界面与汇编常量

| 常量 | 值 | 说明 |
| --- | --- | --- |
| `gg.TAB_SETTINGS` | 0 | 设置页 |
| `gg.TAB_SEARCH` | 1 | 搜索页 |
| `gg.TAB_SAVED_LIST` | 2 | 保存列表页 |
| `gg.TAB_MEMORY_EDITOR` | 3 | 内存编辑器页 |
| `gg.ASM_ARM` | 4 | ARM 模式 |
| `gg.ASM_THUMB` | 5 | Thumb 模式 |
| `gg.ASM_ARM64` | 6 | ARM64 模式 |
| `gg.DUMP_SKIP_SYSTEM_LIBS` | 1 | 转储时跳过系统库 |

---

# 接口篇

## 八、模块与版本

| 函数 | 签名 | 说明 | 示例 |
| --- | --- | --- | --- |
| `gg.require` | `gg.require([string version = nil [, int build = 0]]) -> nil` | 不满足直接抛错中止脚本 | `gg.require("102.1", 16158)` |
| `gg.getLocale` | `gg.getLocale() -> string` | 取界面语言代码，做多语言分支用 | `local l = gg.getLocale()` |
| `gg.numberToLocale` | `gg.numberToLocale(string num) -> string` | 把标准数字转成本地写法 | `gg.numberToLocale("1.5")` |
| `gg.numberFromLocale` | `gg.numberFromLocale(string num) -> string` | 把本地写法转回标准数字，存值前用 | `gg.numberFromLocale("1,5")` |

## 九、弹窗与提示

| 函数 | 签名 | 说明 | 示例 |
| --- | --- | --- | --- |
| `gg.toast` | `gg.toast(string text [, bool fast = false]) -> nil` | 底部短提示，不阻塞脚本 | `gg.toast("已启动", true)` |
| `gg.alert` | `gg.alert(string text [, string positive = 'ok' [, string negative = nil [, string neutral = nil]]]) -> int` | 返回 0 取消、1 正、2 负、3 中 | `local r = gg.alert("继续？", "是", "否")` |
| `gg.choice` | `gg.choice(table items [, string selected = nil [, string message = nil]]) -> string \|\| nil` | 单选，返回选中项文字 | `local c = gg.choice({"攻击", "防御"}, nil, "选模式")` |
| `gg.multiChoice` | `gg.multiChoice(table items [, table selection = {} [, string message = nil]]) -> table \|\| nil` | 多选，返回下标表 | `local t = gg.multiChoice({"血量", "金币"}, nil, "选要改的")` |
| `gg.prompt` | `gg.prompt(table prompts [, table defaults = {} [, table types = {}]]) -> nil \|\| table` | 返回以 `prompts` 的键为键的值表 | `local r = gg.prompt({"数值"}, {"100"}, {"number"})` |
| `gg.copyText` | `gg.copyText(string text [, bool fixLocale = true]) -> nil` | 复制到剪贴板，第二参默认按区域修正符号 | `gg.copyText("abc", false)` |

## 十、悬浮按钮与界面

| 函数 | 签名 | 说明 | 示例 |
| --- | --- | --- | --- |
| `gg.isVisible` | `gg.isVisible() -> bool` | GG 界面是否可见 | `if gg.isVisible(true) then gg.setVisible(false) end` |
| `gg.setVisible` | `gg.setVisible(bool visible) -> nil` | 显示或隐藏 GG 界面 | `gg.setVisible(false)` |
| `gg.showUiButton` | `gg.showUiButton() -> nil` | 显示悬浮按钮 | `gg.showUiButton()` |
| `gg.hideUiButton` | `gg.hideUiButton() -> nil` | 隐藏悬浮按钮 | `gg.hideUiButton()` |
| `gg.isClickedUiButton` | `gg.isClickedUiButton() -> bool \|\| nil` | 悬浮按钮是否被点过 | `while not gg.isClickedUiButton() do gg.sleep(100) end` |
| `gg.getActiveTab` | `gg.getActiveTab() -> int` | 当前标签 0 设置 / 1 搜索 / 2 保存列表 / 3 内存编辑器 | `if gg.getActiveTab() == 1 then end` |

## 十一、目标进程

| 函数 | 签名 | 说明 | 示例 |
| --- | --- | --- | --- |
| `gg.getTargetPackage` | `gg.getTargetPackage() -> string \|\| nil` | 目标包名 | `local pkg = gg.getTargetPackage()` |
| `gg.getSelectedPackage` | `gg.getSelectedPackage()` | 与 `gg.getTargetPackage` 同一对象，别名 | `gg.getSelectedPackage()` |
| `gg.getTargetInfo` | `gg.getTargetInfo() -> table \|\| nil` | 目标信息表 | `local i = gg.getTargetInfo()` |
| `gg.isPackageInstalled` | `gg.isPackageInstalled(string pkg) -> bool` | 包名是否已安装 | `gg.isPackageInstalled("com.a.b")` |
| `gg.processKill` | `gg.processKill() -> bool` | 结束目标进程 | `gg.processKill()` |
| `gg.processPause` | `gg.processPause() -> bool` | 暂停目标进程 | `gg.processPause()` |
| `gg.processResume` | `gg.processResume() -> bool` | 恢复目标进程 | `gg.processResume()` |
| `gg.processToggle` | `gg.processToggle() -> bool` | 暂停/恢复切换 | `gg.processToggle()` |
| `gg.isProcessPaused` | `gg.isProcessPaused() -> bool` | 是否已暂停 | `if gg.isProcessPaused() then end` |

## 十二、搜索结果与数值修改

| 函数 | 签名 | 说明 | 示例 |
| --- | --- | --- | --- |
| `gg.getResultsCount` | `gg.getResultsCount() -> long` | 结果总条数 | `local n = gg.getResultsCount()` |
| `gg.getResultCount` | `gg.getResultCount()` | 与 `gg.getResultsCount` 同一对象，别名 | `gg.getResultCount()` |
| `gg.getResults` | `gg.getResults(int maxCount [, int skip = 0 [, long addressMin [, long addressMax [, string valueMin [, string valueMax [, int type [, string fractional [, int pointer]]]]]]]]) -> table \|\| string` | 按条件取结果，最多 9 个参数 | `local t = gg.getResults(100)` |
| `gg.getSelectedResults` | `gg.getSelectedResults() -> table \|\| string` | 界面勾选的结果 | `local t = gg.getSelectedResults()` |
| `gg.getSelectedElements` | `gg.getSelectedElements() -> table \|\| string` | 界面选中的元素（结果或列表条目） | `local t = gg.getSelectedElements()` |
| `gg.editAll` | `gg.editAll(string value, int type) -> count \|\| string` | 把所有结果改成同一个值，返回条数 | `local n = gg.editAll("9999", gg.TYPE_DWORD)` |
| `gg.setValues` | `gg.setValues(table values) -> true \|\| string` | 批量写值，每条给 `address`、`flags`，可带 `value` 或冻结字段 | `gg.setValues({{address = 0x1234, flags = gg.TYPE_DWORD, value = 100}})` |
| `gg.getValues` | `gg.getValues(table values) -> table \|\| string` | 批量读值，返回带 `value` 的表 | `local t = gg.getValues({{address = 0x1234, flags = gg.TYPE_DWORD}})` |
| `gg.getValuesRange` | `gg.getValuesRange(table values) -> table \|\| string` | 查每个地址属于哪个内存段，返回段名 | `local t = gg.getValuesRange({{address = 0x1234, flags = gg.TYPE_DWORD}})` |
| `gg.removeResults` | `gg.removeResults(table results) -> true \|\| string` | 从结果里删掉指定条目 | `gg.removeResults(t)` |
| `gg.loadResults` | `gg.loadResults(table results) -> true \|\| string` | 把条目整批塞进结果列表 | `gg.loadResults({{address = 0x1234, flags = gg.TYPE_DWORD}})` |
| `gg.clearResults` | `gg.clearResults() -> nil` | 清空搜索结果 | `gg.clearResults()` |
| `gg.gotoAddress` | `gg.gotoAddress(long address) -> nil` | 内存编辑器跳到该地址 | `gg.gotoAddress(0x1234)` |

## 十三、搜索

| 函数 | 签名 | 说明 | 示例 |
| --- | --- | --- | --- |
| `gg.searchNumber` | `gg.searchNumber(string text [, int type = gg.TYPE_AUTO [, bool encrypted = false [, int sign = gg.SIGN_EQUAL [, long memoryFrom = 0 [, long memoryTo = -1 [, long limit = 0]]]]]]) -> true \|\| string` | 首次数值搜索，加密值第三参传 `true` | `gg.searchNumber("100", gg.TYPE_DWORD, false, gg.SIGN_EQUAL, 0, -1)` |
| `gg.refineNumber` | 参数同 `gg.searchNumber` | 在已有结果里再筛一次 | `gg.refineNumber("200", gg.TYPE_DWORD)` |
| `gg.searchAddress` | `gg.searchAddress(string text [, long mask = -1 [, int type = gg.TYPE_AUTO [, int sign = gg.SIGN_EQUAL [, long memoryFrom = 0 [, long memoryTo = -1 [, long limit = 0]]]]]]) -> true \|\| string` | 按地址值搜索 | `gg.searchAddress("0x1000")` |
| `gg.refineAddress` | 参数同 `gg.searchAddress` | 在已有结果里按地址再筛 | `gg.refineAddress("0x1000")` |
| `gg.startFuzzy` | `gg.startFuzzy([int type = gg.TYPE_AUTO [, long memoryFrom = 0 [, long memoryTo = -1 [, long limit = 0]]]]) -> true \|\| string` | 模糊搜索第一步，只记初值 | `gg.startFuzzy(gg.TYPE_DWORD)` |
| `gg.searchFuzzy` | `gg.searchFuzzy([string difference = '0' [, int sign = gg.SIGN_FUZZY_EQUAL [, int type = gg.TYPE_AUTO [, long memoryFrom = 0 [, long memoryTo = -1 [, long limit = 0]]]]]]) -> true \|\| string` | 模糊搜索下一步，差值是字符串，可写 `"10"`、`"-10"`、`"10~20"` | `gg.searchFuzzy("-10", gg.SIGN_FUZZY_GREATER)` |
| `gg.searchPointer` | `gg.searchPointer(int maxOffset [, long memoryFrom = 0 [, long memoryTo = -1 [, long limit = 0]]]) -> true \|\| string` | 找指针与偏移链 | `gg.searchPointer(0x100)` |

## 十四、保存列表

| 函数 | 签名 | 说明 | 示例 |
| --- | --- | --- | --- |
| `gg.loadList` | `gg.loadList(string file [, int flags = 0]) -> true \|\| string` | 载入列表，`flags` 可用 `LOAD_APPEND`、`LOAD_VALUES_FREEZE` | `gg.loadList("/sdcard/a.txt", gg.LOAD_APPEND)` |
| `gg.saveList` | `gg.saveList(string file [, int flags = 0]) -> true \|\| string` | 保存列表，`flags` 可用 `SAVE_AS_TEXT` | `gg.saveList("/sdcard/a.txt", gg.SAVE_AS_TEXT)` |
| `gg.clearList` | `gg.clearList() -> true \|\| string` | 清空保存列表 | `gg.clearList()` |
| `gg.addListItems` | `gg.addListItems(table items) -> true \|\| string` | 追加条目，8 个字段全可用 | `gg.addListItems({{address = 0x1234, flags = gg.TYPE_DWORD, value = 100}})` |
| `gg.getListItems` | `gg.getListItems() -> table \|\| string` | 读列表全部条目 | `local t = gg.getListItems()` |
| `gg.removeListItems` | `gg.removeListItems(table items) -> true \|\| string` | 删列表条目 | `gg.removeListItems(t)` |
| `gg.getSelectedListItems` | `gg.getSelectedListItems() -> table \|\| string` | 列表里被勾选的条目 | `local t = gg.getSelectedListItems()` |

## 十五、内存区域与读写

| 函数 | 签名 | 说明 | 示例 |
| --- | --- | --- | --- |
| `gg.getRanges` | `gg.getRanges() -> int` | 当前搜索区域掩码 | `local r = gg.getRanges()` |
| `gg.setRanges` | `gg.setRanges(int ranges) -> nil` | 设置搜索区域，多个用位或 | `gg.setRanges(gg.REGION_C_ALLOC \| gg.REGION_C_BSS)` |
| `gg.getRangesList` | `gg.getRangesList([mixed filter = '']) -> table` | 列内存段，`filter` 可传包名或地址 | `local t = gg.getRangesList("libil2cpp.so")` |
| `gg.copyMemory` | `gg.copyMemory(long from, long to, int bytes) -> true \|\| string` | 复制内存 | `gg.copyMemory(0x1000, 0x2000, 0x100)` |
| `gg.dumpMemory` | `gg.dumpMemory(long from, long to, string dir [, int flags = nil]) -> true \|\| string` | 转储到目录，`flags` 用 `DUMP_SKIP_SYSTEM_LIBS` | `gg.dumpMemory(0x1000, 0x2000, "/sdcard/d", gg.DUMP_SKIP_SYSTEM_LIBS)` |
| `gg.allocatePage` | `gg.allocatePage([int mode = gg.PROT_READ \| gg.PROT_EXEC [, long address = 0]) -> long \|\| string` | 在目标里申请可执行页，写汇编钩子用 | `local p = gg.allocatePage()` |

## 十六、时间与速度

| 函数 | 签名 | 说明 | 示例 |
| --- | --- | --- | --- |
| `gg.sleep` | `gg.sleep(int milliseconds) -> nil` | 暂停指定毫秒 | `gg.sleep(100)` |
| `gg.timeJump` | `gg.timeJump(string time) -> true \|\| string` | 调目标时间，可正可负 | `gg.timeJump("02:00:00")` |
| `gg.setSpeed` | `gg.setSpeed(double speed) -> true \|\| string` | 加速倍率，1 是正常 | `gg.setSpeed(2.5)` |
| `gg.getSpeed` | `gg.getSpeed() -> double` | 当前倍率 | `local s = gg.getSpeed()` |
| `gg.unrandomizer` | `gg.unrandomizer([long qword [, long qincr [, double double_ [, double dincr]]]]) -> true \|\| string` | 关随机数 | `gg.unrandomizer()` |

## 十七、编解码、调试、网络、存档

| 函数 | 签名 | 说明 | 示例 |
| --- | --- | --- | --- |
| `gg.bytes` | `gg.bytes(string text [, string encoding = 'UTF-8']) -> table` | 字符串转字节表 | `local b = gg.bytes("ABC")` |
| `gg.disasm` | `gg.disasm(int type, long address, int opcode) -> string` | 反汇编一条指令 | `gg.disasm(gg.ASM_ARM64, 0x1234, 0xD503201F)` |
| `gg.getFile` | `gg.getFile() -> string` | 当前脚本文件路径 | `gg.toast(gg.getFile())` |
| `gg.getLine` | `gg.getLine() -> int` | 当前执行行号 | `gg.toast(gg.getLine())` |
| `gg.makeRequest` | `gg.makeRequest(string url [, table headers = {} [, string data = nil]]) -> table \|\| string` | 返回含 `code`、`content` 的表 | `local r = gg.makeRequest("https://a.com/x", {}, "a=1")` |
| `gg.saveVariable` | `gg.saveVariable(mixed variable, string filename) -> true \|\| string` | 变量存文件 | `gg.saveVariable({lv = 5}, "/sdcard/cfg.lua")` |
| `gg.skipRestoreState` | `gg.skipRestoreState() -> nil` | 脚本结束不自动还原改过的值 | `gg.skipRestoreState()` |

## 十八、内部接口（源码标注 do not use）

| 函数 | 参数 | 说明 |
| --- | --- | --- |
| `gg.internal1` | 4 个 | 走 native 直接执行字节码；脚本里禁止调用 |
| `gg.internal2` | 2 个 | 把闭包序列化到文件并生成 `.tail`；脚本里禁止调用 |
| `gg.internal3` | — | 就是 `searchPointer` 对象本身，别名；脚本里禁止调用 |

> ⚠️ 这三个接口源码里写死 **do not use**，任何脚本都不要调。

---

# 标准库篇

## 十九、os 命名空间

| 接口 | 说明 | 示例 |
| --- | --- | --- |
| `os.exit` | 直接结束脚本，可带退出码 | `os.exit(1)` |
| `os.remove` | 最多 1 个参数，删文件 | `os.remove("/sdcard/a.txt")` |
| `os.rename` | 最多 2 个参数，改名或移动 | `os.rename("/sdcard/a.txt", "/sdcard/b.txt")` |
| `os.tmpname` | 不带参数，返回临时文件名 | `local f = os.tmpname()` |

## 二十、string 命名空间

| 接口 | 说明 | 示例 |
| --- | --- | --- |
| `string.format` | 内部会把 `"%,d"` 强制换成 `"%d"`，避免本地化报错 | `string.format("值=%d", 100)` |
| `string.dump` | 最多 1 个参数，函数序列化成字节码字符串 | `local s = string.dump(func)` |

## 二十一、io 命名空间

| 接口 | 说明 | 示例 |
| --- | --- | --- |
| `io.open` | 最多 2 个参数（路径、模式） | `local f = io.open("/sdcard/a.txt", "w")` |
| `io.input` | 最多 1 个参数，设默认输入 | `io.input("/sdcard/a.txt")` |
| `io.output` | 最多 1 个参数，设默认输出 | `io.output("/sdcard/b.txt")` |
| `io.tmpfile` | 不带参数，打开临时文件 | `local f = io.tmpfile()` |
| `io.lines` | 最多 1 个参数，按行迭代 | `for l in io.lines("/sdcard/a.txt") do print(l) end` |

## 二十二、debug 命名空间

| 接口 | 参数 | 说明 | 示例 |
| --- | --- | --- | --- |
| `debug.debug` | 0 个 | 进交互调试 | — |
| `debug.gethook` | 1 个 | 取钩子 | — |
| `debug.getinfo` | 3 个 | 取栈帧信息 | `debug.getinfo(1, "nSl")` |
| `debug.getlocal` | 3 个 | 取局部变量 | `debug.getlocal(1, 1)` |
| `debug.getmetatable` | 1 个 | 取元表 | — |
| `debug.getregistry` | 0 个 | 取注册表 | — |
| `debug.getupvalue` | 2 个 | 取上值 | — |
| `debug.getuservalue` | 1 个 | 取 userdata 附加值 | — |
| `debug.sethook` | 4 个 | 设钩子 | — |
| `debug.setlocal` | 4 个 | 改局部变量 | — |
| `debug.setmetatable` | 2 个 | 设元表 | — |
| `debug.setupvalue` | 3 个 | 改上值 | — |
| `debug.setuservalue` | 2 个 | 设 userdata 附加值 | — |
| `debug.traceback` | 3 个 | 取调用栈文本 | `print(debug.traceback("err"))` |
| `debug.upvalueid` | 2 个 | 取上值标识 | — |
| `debug.upvaluejoin` | 4 个 | 让两个闭包共享上值 | — |

---

# 结构篇

## 二十三、表结构（代码里直接照这个写）

### 条目结构

| 条目 | 认的键 | 写法 |
| --- | --- | --- |
| 结果条目 | 只认 3 个键：`address`（地址）、`value`（值）、`flags`（类型） | `{address = 0x1234, flags = gg.TYPE_DWORD, value = 100}` |
| 保存列表条目 | 8 个键全可用：`address`、`value`、`flags`、`name`、`freeze`、`freezeType`、`freezeFrom`、`freezeTo`；冻结写法见右 | `{address = 0x1234, flags = gg.TYPE_DWORD, value = 100, freeze = true, freezeType = gg.FREEZE_NORMAL}` |

### 字段白名单

| 白名单 | 接口 | 认的键 | 掩码 |
| --- | --- | --- | --- |
| 写值白名单 | `setValues`、`getValues` | `address` + `value` + `flags` | 7 |
| 载入白名单 | `loadResults`、`removeResults` | `address` + `flags` | 5 |
| 只读地址类 | `getValuesRange`、`removeListItems` | 只认 `address` | 1 |
| 列表白名单 | `addListItems` | 认全部 8 个字段 | 255 |

### `getTargetInfo` 字段

```
cmdLine、pid、x64、RSS、sharedUserId、sharedUserLabel、versionCode、versionName、activities、installer、enabledSetting、backupAgentName、className、dataDir、descriptionRes、flags、icon、labelRes、logo、manageSpaceActivityName、permission、processName、publicSourceDir、sourceDir、targetSdkVersion、taskAffinity、theme
```

### 其余速查

- `getRangesList` 条目：`start`、`end`、`type`、`name`、`internalName`、`state`
- `prompt` types：常用 `text`、`number`、`path`、`file`、`directory`、`checkbox`，对应不同输入控件
- `getResults` 参数顺序：`maxCount`、`skip`、`addressMin`、`addressMax`、`valueMin`、`valueMax`、`type`、`fractional`、`pointer`

## 二十四、每个接口的参数个数（源码 Z2 声明）

| 参数个数 | 接口 |
| --- | --- |
| 0 个 | `gg.isVisible`、`gg.showUiButton`、`gg.hideUiButton`、`gg.isClickedUiButton`、`gg.getActiveTab`、`gg.getTargetPackage`、`gg.getSelectedPackage`、`gg.getTargetInfo`、`gg.processKill`、`gg.processPause`、`gg.processResume`、`gg.processToggle`、`gg.isProcessPaused`、`gg.getResultsCount`、`gg.getResultCount`、`gg.clearResults`、`gg.getSelectedResults`、`gg.getSelectedElements`、`gg.getSpeed`、`gg.getRanges`、`gg.clearList`、`gg.getListItems`、`gg.getSelectedListItems`、`gg.getFile`、`gg.getLine`、`gg.skipRestoreState`、`gg.getLocale` |
| 1 个 | `gg.setVisible`、`gg.isPackageInstalled`、`gg.removeResults`、`gg.loadResults`、`gg.setValues`、`gg.getValues`、`gg.getValuesRange`、`gg.timeJump`、`gg.setSpeed`、`gg.setRanges`、`gg.gotoAddress`、`gg.addListItems`、`gg.removeListItems`、`gg.getRangesList`、`gg.sleep`、`gg.numberToLocale`、`gg.numberFromLocale` |
| 2 个 | `gg.toast`、`gg.copyText`、`gg.bytes`、`gg.editAll`、`gg.require`、`gg.saveVariable`、`gg.loadList`、`gg.saveList`、`gg.allocatePage`、`gg.internal2` |
| 3 个 | `gg.choice`、`gg.multiChoice`、`gg.prompt`、`gg.copyMemory`、`gg.disasm`、`gg.makeRequest` |
| 4 个 | `gg.alert`、`gg.dumpMemory`、`gg.startFuzzy`、`gg.searchPointer`、`gg.unrandomizer`、`gg.internal1` |
| 6 个 | `gg.searchFuzzy` |
| 7 个 | `gg.searchNumber`、`gg.refineNumber`、`gg.searchAddress`、`gg.refineAddress` |
| 9 个 | `gg.getResults` |

---

# 实践篇

## 二十五、注意点

1. `gg.alert` 取消返回 **0**，不是 `nil`；`gg.choice` 返回字符串；`gg.multiChoice` 返回下标表，别混。
2. `gg.prompt` 返回的表用 `prompts` 里的元素当键，中文键也行，取值写 `r["数值"]`。
3. `gg.getResults` 不给条数只会取默认量，遍历结果前先 `gg.getResultsCount` 判断，别硬跑几万条。
4. `gg.editAll` 只动搜索结果，不动保存列表；列表要用 `gg.setValues` 或循环 `addListItems`。
5. 搜索前先 `gg.setRanges`，否则用的是上次残留的区域。
6. 一条记录里 `value` 和 `flags` 必须配对，缺 `flags` 会被判为非法字段。
7. 冻结要 `freeze = true`，配合 `freezeType`、`freezeFrom`、`freezeTo`。
8. 脚本结束默认会还原改过的值，需要保留就调 `gg.skipRestoreState`。
9. `gg.sleep` 单位是毫秒；`gg.timeJump` 要传时间字符串不是数字；`gg.setSpeed` 传倍率。
10. `gg.require` 不满足条件直接抛错终止脚本，放在脚本最前面。
11. `os.exit` 就地结束，后续代码不会执行，收尾逻辑要放在它前面。
12. 弹窗类接口在死循环里会卡界面，配 `gg.isVisible` 或悬浮按钮做循环控制。
13. busy 类接口（搜索、取结果、改速度等）失败时返回的是错误字符串，不像普通接口那样抛异常，返回值要判。
14. 混合类型搜索数字用字符串写，比如 `"100~200"`，范围限定用 `memoryFrom` / `memoryTo`。
15. 地址别做浮点运算，直接写常量或用 `string.format("0x%X", addr)` 输出。

## 二十六、附加内容

1. 字段名总表就叫 `t0`，8 个字段按顺序是 `address`、`value`、`flags`、`name`、`freeze`、`freezeType`、`freezeFrom`、`freezeTo`；另有两张索引表 `u0`（前 3 个）和 `v0`（全部 8 个），就是结果表和列表条目的字段集合。
2. 各接口的合法字段白名单是 `Y2(掩码)` 算出来的：`7` 是 `address/value/flags`，`5` 是 `address/flags`，`1` 只有 `address`，`255` 是全部 8 个。报错时提示的「允许的键」就是这张表。
3. 每个接口的 `Z2()` 返回自己的最大参数个数，日志记录时按它截断；所以函数签名的参数上限能从源码直接读出来，就是第二十四节那张表。
4. `ApiFunction` 里有个 `h0()`，会把 `l3()` 的签名串加工成 `` `function 名字(参数) end, -- 完整签名` `` 这种带注释的桩代码 —— 想要一份「函数骨架 + 签名注释」的 Lua 骨架文件，用的就是这套逻辑。
5. `j3()` 和 `wrap` 会把每次 API 调用连同参数写进调试日志，还把耗时累加进 `globals.b0`，抓脚本卡顿就看这个日志。
6. `string.format` 被重写，内部把 `"%,d"` 换成 `"%d"`；自己写代码也别用 `%,d`，某些语言环境下会报错。
7. `os` 和 `io` 两个库整体被 `IoLibSafe`、`OsLibSafe` 替换，`remove`、`rename`、`tmpname`、`input`、`output`、`tmpfile`、`lines` 再各套一层 `wrap`，限制参数个数并记录调用。
8. `gg.require` 的判定：版本串转数字后如果大于 `80000` 就减 `80000`（兼容 8.x 老写法），再和当前版本比；build 阈值是 `16158`，任一不满足直接抛错。
9. `EXT_FILES_DIR`、`EXT_CACHE_DIR` 取外置目录失败时会回退成 `FILES_DIR`、`CACHE_DIR`，所以脚本里不能假设外置目录一定可用。
10. `internal1` 有 4 个参数，走 native 直接执行字节码；`internal2` 把闭包 dump 到文件并额外生成一个 `.tail` 文件。
11. busy 接口返回 null 时，会把 native 回传的错误文本（存在 `Script.l0`）当字符串返回，所以看到「返回字符串」多半是执行失败。
12. `gg.getFile` 返回当前脚本路径、`gg.getLine` 返回当前行号，这两个是给报错定位用的调试接口，不是读文件的。
13. 版本号不是写死的：`VERSION` 由 `109.0 - 6.9` 算出 `"102.1"`，`BUILD` 由 `16412.7 - 254.7` 算出 `16158`，说明这包就是 `102.1 / 16158`。
14. 脚本沙箱加载的库固定是 `base`、`package`、`bit32`、`table`、`string`、`utf8`、`math`、`io`（安全版）、`os`（安全版）、`debug`，没有别的基础库，别指望 `require` 原生模块。