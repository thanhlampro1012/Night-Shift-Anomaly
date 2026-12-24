--!strict
-- Quản lý trao Huy hiệu Roblox chính thức (BadgeService) an toàn:
-- Bọc 100% pcall, tự bỏ qua khi chạy trong Studio hoặc BadgeId == 0, có bộ nhớ đệm chống spam API & tự dọn khi rời phòng.

local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local BadgeManager = {}

local sessionAwarded: { [Player]: { [string]: boolean } } = {}

Players.PlayerRemoving:Connect(function(player: Player)
	sessionAwarded[player] = nil
end)

function BadgeManager.Award(player: Player, badgeKey: string)
	local spec = GameConfig.BADGES[badgeKey]
	if not spec or spec.Id <= 0 then
		return
	end
	if RunService:IsStudio() or player.Parent ~= Players then
		return
	end

	local seen = sessionAwarded[player]
	if not seen then
		seen = {}
		sessionAwarded[player] = seen
	end
	if seen[badgeKey] then
		return
	end
	seen[badgeKey] = true

	local userId = player.UserId
	local badgeId = spec.Id
	task.spawn(function()
		local okHas, alreadyHas = pcall(function()
			return BadgeService:UserHasBadgeAsync(userId, badgeId)
		end)
		if okHas and alreadyHas then
			return
		end
		if player.Parent ~= Players then
			return
		end
		local okAward, err = pcall(function()
			BadgeService:AwardBadgeAsync(userId, badgeId)
		end)
		if not okAward then
			warn("[BadgeManager] Khong the trao huy hieu " .. badgeKey .. ": " .. tostring(err))
			local curSeen = sessionAwarded[player]
			if curSeen then
				curSeen[badgeKey] = nil
			end
		end
	end)
end

return BadgeManager
