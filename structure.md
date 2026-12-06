## 目录简要说明
| 路径 | 用途 |
| ---- | ---- |
| `core/` | 核心底层模块，GUI、信息读取、工具函数 |
| `core/gui` | 弹窗、选择框、提示、控件等界面组件 |
| `core/info` | 基础信息获取 |
| `core/module/tool` | qingzhuo工具集、启动加载器、通用处理脚本 |
| `src/configs/lang` | 多语言配置：德、英、西、法、日、韩、俄、简中、港繁、台繁 |
| `src/configs/link` | 链接配置 |
| `src/function` | 功能分区：退出、调试工具、游戏数据修改模块 |
| `src/getGameData` | 游戏状态读取 |
| `src/main` | 程序入口主逻辑 |
| `lib/` | 打包后文件所在处 |
| `*.py` | 打包、字符串提取、结构生成辅助脚本 |
| `start.lua` | 启动入口 |
 
*当前为初始版本*

./
├── LICENSE
├── README.md
├── bundle.py
├── core
│   ├── Initialize_allocation.lua
│   ├── gui
│   │   ├── gui_alert.lua
│   │   ├── gui_choice.lua
│   │   ├── gui_multiChoice.lua
│   │   ├── gui_print.lua
│   │   ├── gui_prompt.lua
│   │   ├── gui_toast.lua
│   │   ├── loadGuiSwitchConfig.lua
│   │   ├── master_control.lua
│   │   └── readApplicationGlobalConfiguration.lua
│   ├── info
│   │   ├── get_info.lua
│   │   └── info.lua
│   └── module
│       └── tool
│           ├── boot
│           │   └── load_mod.lua
│           ├── master_control.lua
│           └── qingzhuo
│               ├── base64Encode-base64Decode.lua
│               ├── characterToFlagConversion.lua
│               ├── createFolder.lua
│               ├── executeFunction.lua
│               ├── findFunction.lua
│               ├── getAllStringsDeep.lua
│               ├── get_info_getDump.lua
│               ├── load_mod.lua
│               ├── searchNumberModify.lua
│               ├── strToHex-hexToStr.lua
│               └── tableToString.lua
├── extract_vfs.lua
├── getAllStringsOfTheLFunction.py
├── lib
│   └── bundled
│       └── notice.md
├── lua_string_dump.lua
├── src
│   ├── configs
│   │   ├── lang
│   │   │   ├── de_de.lua
│   │   │   ├── en_us.lua
│   │   │   ├── es_es.lua
│   │   │   ├── fr_fr.lua
│   │   │   ├── ja_jp.lua
│   │   │   ├── ko_kr.lua
│   │   │   ├── ru_ru.lua
│   │   │   ├── zh_cn.lua
│   │   │   ├── zh_hk.lua
│   │   │   └── zh_tw.lua
│   │   └── link
│   │       └── main_link.lua
│   ├── function
│   │   ├── _Exit.lua
│   │   ├── _debugAreaTool
│   │   │   ├── _Github_project_repository.lua
│   │   │   ├── _debuggingHook_decorative_stymbol_menu.lua
│   │   │   ├── _getAll_info.lua
│   │   │   └── _modify_decorative_stymbol.lua
│   │   ├── _debugAreaTool.lua
│   │   ├── _gameDataArea1
│   │   │   ├── _getFakeVipMenu
│   │   │   │   ├── _getFakeVip_disable.lua
│   │   │   │   └── _getFakeVip_enable.lua
│   │   │   ├── _getFakeVipMenu.lua
│   │   │   ├── _modifyWinningStreak.lua
│   │   │   ├── _modifyWinningStreakConfig.lua
│   │   │   ├── _ownVehicleTick
│   │   │   │   ├── getVehicleTickBase.lua
│   │   │   │   ├── modifyVehicleTick.lua
│   │   │   │   └── ownVehicleTickValues.lua
│   │   │   ├── _ownVehicleTick.lua
│   │   │   ├── _removeBan
│   │   │   │   ├── _removeBan_core.lua
│   │   │   │   └── clause.lua
│   │   │   └── _removeBan.lua
│   │   ├── _gameDataArea1.lua
│   │   ├── _gameDataArea2.lua
│   │   ├── gameDataArea3.lua
│   │   └── ownVehicleTickValues.lua
│   ├── getGameData
│   │   └── getGameStatus.lua
│   ├── languageS.lua
│   └── main
│       └── main.lua
├── start.lua
├── structure.md
└── structure_tree.py

