loadModule("core/info/get_info.lua")
function get_info:getDump()
    local targetInfo = gg.getTargetInfo()
    if targetInfo then
        self.processBasic.pid = targetInfo.pid or 0
        self.processBasic.processName = targetInfo.processName or "unknown"
        self.processBasic.packageName = targetInfo.packageName or "unknown"
        self.processBasic.uid = targetInfo.uid or 0
        self.memoryStatus.memResident = targetInfo.rss or 0
        self.memoryStatus.memVirtual = targetInfo.vss or 0
    else
        self.processBasic.pid = 0
        self.processBasic.processName = "unknown"
        self.processBasic.packageName = "unknown"
        self.processBasic.uid = 0
        self.memoryStatus.memResident = 0
        self.memoryStatus.memVirtual = 0
    end
    return qingzhuo.tableToString(self)
end
