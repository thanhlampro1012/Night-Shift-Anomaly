-- DÁN ĐOẠN LỆNH NÀY VÀO THANH "COMMAND BAR" TRONG ROBLOX STUDIO (CHẾ ĐỘ EDIT)
-- Mục đích: Bung toàn bộ Siêu Thị Tiện Lợi 24h mới nhất (bỏ qua bộ nhớ đệm require của Studio)
-- ra cây Workspace để bạn chỉnh sửa 3D và thêm chi tiết trang trí!

local ServerScriptService = game:GetService("ServerScriptService")
local serverFolder = ServerScriptService:FindFirstChild("Server")
local builderModule = if serverFolder then serverFolder:FindFirstChild("StoreBuilder") else nil

if builderModule and builderModule:IsA("ModuleScript") then
	local freshClone = builderModule:Clone()
	freshClone.Parent = builderModule.Parent
	local ok, err = pcall(function()
		local oldStore = workspace:FindFirstChild("ConvenienceStore")
		if oldStore then
			oldStore:Destroy()
		end
		local StoreBuilder = require(freshClone) :: any
		StoreBuilder.BuildAll()
	end)
	freshClone:Destroy()
	if ok then
		print("[CommandBar] Da bung thanh cong ConvenienceStore (Update 1.9 - 40 Anomalies + 24h 3D Store + 100% VI/EN) ra Workspace!")
	else
		warn("[CommandBar] Loi khi bung map: " .. tostring(err))
	end
else
	warn("[CommandBar] Hay mo file Night_Shift_Anomaly_MVP.rbxlx hoac ket noi Rojo truoc khi chay lenh nay!")
end
