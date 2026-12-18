--!strict
-- Công cụ QA test nhanh CHỈ HOẠT ĐỘNG TRONG ROBLOX STUDIO (khóa cứng RunService:IsStudio()).
-- Trên máy chủ LIVE, module tự thoát ngay lập tức và KHÔNG kết nối bất kỳ RemoteEvent nào.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local RemotesInit = require(Shared:WaitForChild("RemotesInit"))

local ServerFolder = script.Parent :: Instance
local AnomalyManager = require(ServerFolder:WaitForChild("AnomalyManager"))
local BlackoutHuntDirector = require(ServerFolder:WaitForChild("BlackoutHuntDirector"))
local DataManager = require(ServerFolder:WaitForChild("DataManager"))

local StudioQAService = {}

export type QAHooks = {
	FastForwardNearDawn: () -> (),
}

local initialized = false

-- 5 điểm quan sát thoáng hoàn toàn (không chạm kệ/quầy/tủ đông) để QA soi từng Dị thường
local ZONE_SAFE_VIEWPOINTS: { [string]: Vector3 } = {
	QuayThuNgan = Vector3.new(-17.0, 3.2, 11.0),
	KeHangA = Vector3.new(-4.8, 3.2, 15.0),
	KeHangB = Vector3.new(19.5, 3.2, 8.0),
	KhoLanh = Vector3.new(-13.0, 3.2, -17.0),
	HanhLangWC = Vector3.new(17.0, 3.2, -19.0),
}

function StudioQAService.Init(hooks: QAHooks)
	-- Khóa an toàn tuyệt đối: trên LIVE không bao giờ đăng ký listener
	if initialized or not RunService:IsStudio() then
		return
	end
	initialized = true

	RemotesInit.GetEvent("StudioQACommandRequest").OnServerEvent:Connect(function(player: Player, rawCmd: any, rawArg: any)
		if not RunService:IsStudio() or typeof(rawCmd) ~= "string" then
			return
		end

		if rawCmd == "SpawnRandom" then
			local ok = AnomalyManager.SpawnRandomAnomaly(nil)
			RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
				player,
				if ok then "[QA] Đã gọi thêm 1 Dị thường ngẫu nhiên!" else "[QA] Toàn bộ 5 khu vực đã đầy Dị thường!",
				Color3.fromRGB(130, 235, 255)
			)
		elseif rawCmd == "SpawnByIndex" and typeof(rawArg) == "number" then
			local idx = math.clamp(math.floor(rawArg), 1, #GameConfig.ANOMALIES)
			local spec = GameConfig.ANOMALIES[idx]
			if spec then
				AnomalyManager.SpawnSpecificAnomaly(spec.Id)
				local char = player.Character
				local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
				if root and root:IsA("BasePart") then
					-- Đưa nhân vật QA tới điểm đứng thoáng trong khu vực và xoay thẳng về phía vật Dị thường
					local viewPos = ZONE_SAFE_VIEWPOINTS[spec.ZoneId] or Vector3.new(0, 3.2, 15)
					local lookTarget = Vector3.new(spec.FocalPos.X, 3.2, spec.FocalPos.Z)
					if (lookTarget - viewPos).Magnitude > 0.5 then
						root.CFrame = CFrame.lookAt(viewPos, lookTarget)
					else
						root.CFrame = CFrame.new(viewPos)
					end
				end
				RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
					player,
					string.format("[QA] #%02d %s (%s)", idx, spec.Title, spec.ZoneId),
					Color3.fromRGB(130, 245, 195)
				)
			end
		elseif rawCmd == "ClearAll" then
			AnomalyManager.ResetAll()
			RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
				player,
				"[QA] Đã xóa sạch toàn bộ Dị thường (kiểm tra khôi phục baseline)!",
				Color3.fromRGB(115, 240, 165)
			)
		elseif rawCmd == "TriggerBlackout" then
			BlackoutHuntDirector.TriggerBlackout()
		elseif rawCmd == "RestorePower" then
			BlackoutHuntDirector.RestorePower("Studio QA")
		elseif rawCmd == "Trigger3AM" then
			BlackoutHuntDirector.TriggerMidShiftScare()
		elseif rawCmd == "AddPay500" then
			DataManager.AddFlatPay(player, 500, "StudioQA", "Gameplay")
			RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
				player,
				"[QA] Đã cộng thử +500 Lương Đêm!",
				Color3.fromRGB(255, 225, 105)
			)
		elseif rawCmd == "FastForward06AM" then
			hooks.FastForwardNearDawn()
			RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
				player,
				"[QA] Đã tua đồng hồ tới 05:57 AM (thắng ca sau ~2.5s)!",
				Color3.fromRGB(125, 245, 180)
			)
		end
	end)
end

return StudioQAService
