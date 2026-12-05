function qingzhuo.createFolder(s)-- 创建文件夹
	local s = s
	if s:sub(#s) ~= "/" then
		s = s .. "/"
	end
	s = s .. ".tmp"
	gg.saveList(s)
	os.remove(s)
end