info = {
   project = {
       name = "Rebirth:Macro-HCR2",
       version = "1.3",
       author = "Qzt",
       abbreviated_name = "re:macro",
       internal_version = "c34a046db5a65664bb6cb27436dea64bd537122ealpha_1.3",
       internal_version_num = "13a"
   },
   game = {
       name = "Hill Climb Racing 2",
       package = "com.fingersoft.hcr2",
       lib = "libcocos2dcpp.so",
       target_version = "1.77.0",
       memory_region = (gg.REGION_C_DATA | gg.REGION_C_BSS | gg.REGION_CODE_APP),
       arch = "arm64-v8a"
   },
   gui = {
       decorative_symbol = "⚡",
       language = "en_us"
   },
   path = {
       grassroots_path = "/sdcard/re_macro/",
       offset = "/sdcard/re_macro/offset/",
       data = "/sdcard/re_macro/data/",
       user = "/sdcard/re_macro/user/",
       configs = "/sdcard/re_macro/configs/",
       mods = "/sdcard/re_macro/mods/"
   }
}
--qingzhuo.getAllStringsDeep(info)
