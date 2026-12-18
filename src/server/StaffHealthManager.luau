--!strict
-- Hệ thống Ngất Xỉu & Cứu Đồng Đội (v2.1 Hardened):
-- Khóa đồng thời WalkSpeed, JumpPower, JumpHeight & HumanoidStateType.Jumping cho cả R15 & R6.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local RemotesInit = require(Shared:WaitForChild("RemotesInit"))

local ServerFolder = script.Parent :: Instance
local DataManager = require(ServerFolder:WaitForChild("DataManager"))

local StaffHealthManager = {}

function StaffHealthManager.ComputeWalkSpeed(player: Player): number
	local prof = DataManager.GetProfile(player)
	local spd = 16.0
	if prof then
		if prof.HasSprintShoes then
			spd += 3.5
		end
		if prof.HasCoffeeBoost then
			spd += 1.6
		end
	end
	return spd
end

function StaffHealthManager.RefreshNameBadge(player: Player)
	local prof = DataManager.GetProfile(player)
	local char = player.Character
	local head = if char then char:FindFirstChild("Head") else nil
	if not prof or not head or not head:IsA("BasePart") then
		return
	end

	local rankTitle = "Thực Tập Sinh Ca Đêm"
	for _, r in ipairs(GameConfig.STAFF_RANKS) do
		if prof.ShiftsSurvived >= r.MinShifts then
			rankTitle = r.Title
			break
		end
	end

	local badge = head:FindFirstChild("StaffNameBadge") :: BillboardGui?
	if not badge then
		local created = Instance.new("BillboardGui")
		created.Name = "StaffNameBadge"
		created.Size = UDim2.fromOffset(175, 36)
		created.StudsOffset = Vector3.new(0, 2.2, 0)
		created.MaxDistance = 55
		created.Parent = head
		badge = created
	end
	if badge then
		local lbl = badge:FindFirstChild("BadgeLabel") :: TextLabel?
		if not lbl then
			local createdLbl = Instance.new("TextLabel")
			createdLbl.Name = "BadgeLabel"
			createdLbl.Size = UDim2.fromScale(1, 1)
			createdLbl.BackgroundTransparency = 0.25
			createdLbl.BackgroundColor3 = Color3.fromRGB(16, 20, 28)
			createdLbl.Font = Enum.Font.GothamBold
			createdLbl.TextScaled = true
			createdLbl.Parent = badge
			lbl = createdLbl
		end
		if lbl then
			local hasLegend40 = DataManager.HasLegend40Badge(player)
			local prefixParts: { string } = {}
			if prof.HasSeniorVIP then
				table.insert(prefixParts, "[VIP]")
			end
			if hasLegend40 then
				table.insert(prefixParts, "[HUYỀN THOẠI]")
			elseif prof.HasInventoryChiefBadge then
				table.insert(prefixParts, "[KIỂM KHO ★]")
			end
			local prefix = if #prefixParts > 0 then (table.concat(prefixParts, " ") .. " ") else ""
			lbl.Text = string.format("%s%s\n<%s>", prefix, player.DisplayName, rankTitle)

			if hasLegend40 or prof.HasInventoryChiefBadge then
				badge.Size = UDim2.fromOffset(235, 40)
			else
				badge.Size = UDim2.fromOffset(175, 36)
			end

			if hasLegend40 then
				lbl.TextColor3 = Color3.fromRGB(255, 190, 255)
			elseif prof.HasSeniorVIP then
				lbl.TextColor3 = Color3.fromRGB(255, 222, 85)
			elseif prof.HasInventoryChiefBadge then
				lbl.TextColor3 = Color3.fromRGB(105, 248, 205)
			else
				lbl.TextColor3 = Color3.fromRGB(210, 235, 255)
			end

			local strokeInst = lbl:FindFirstChild("BadgeStroke")
			local stroke: UIStroke? = if strokeInst and strokeInst:IsA("UIStroke") then strokeInst else nil
			if hasLegend40 or prof.HasInventoryChiefBadge or prof.HasSeniorVIP then
				if not stroke then
					local createdStroke = Instance.new("UIStroke")
					createdStroke.Name = "BadgeStroke"
					createdStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
					createdStroke.Thickness = 1.4
					createdStroke.Parent = lbl
					stroke = createdStroke
				end
				if stroke then
					stroke.Enabled = true
					if hasLegend40 then
						stroke.Color = Color3.fromRGB(225, 115, 255)
					elseif prof.HasSeniorVIP then
						stroke.Color = Color3.fromRGB(255, 205, 65)
					else
						stroke.Color = Color3.fromRGB(70, 225, 180)
					end
				end
			elseif stroke then
				stroke.Enabled = false
			end
		end
	end
end

local function clearKnockoutAttachments(char: Model)
	local root = char:FindFirstChild("HumanoidRootPart")
	if root then
		local p = root:FindFirstChild("StaffRevivePrompt")
		if p then
			p:Destroy()
		end
		local b = root:FindFirstChild("KnockoutBillboard")
		if b then
			b:Destroy()
		end
	end
end

function StaffHealthManager.ReviveStaffMember(player: Player, hpAmount: number?)
	player:SetAttribute("IsKnockedOut", false)
	local char = player.Character
	if not char then
		return
	end
	clearKnockoutAttachments(char)

	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Sit = false
		hum.Health = math.clamp(hpAmount or 70, 30, hum.MaxHealth)
		if player:GetAttribute("InSafeLocker") ~= true then
			hum.WalkSpeed = StaffHealthManager.ComputeWalkSpeed(player)
			hum.JumpPower = 50
			hum.JumpHeight = 7.2
			hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		end
	end
end

function StaffHealthManager.KnockOutPlayer(player: Player)
	if player:GetAttribute("IsKnockedOut") == true or player:GetAttribute("InSafeLocker") == true then
		return
	end
	local char = player.Character
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	local root = if char then char:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	if not char or not hum or not root then
		return
	end

	player:SetAttribute("IsKnockedOut", true)
	hum.Health = 5
	hum.WalkSpeed = 0
	hum.JumpPower = 0
	hum.JumpHeight = 0
	hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	hum.Sit = true
	clearKnockoutAttachments(char)

	local bb = Instance.new("BillboardGui")
	bb.Name = "KnockoutBillboard"
	bb.Size = UDim2.fromOffset(185, 42)
	bb.StudsOffset = Vector3.new(0, 3.3, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 90
	bb.Parent = root

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = Color3.fromRGB(170, 22, 28)
	lbl.BackgroundTransparency = 0.15
	lbl.Font = Enum.Font.GothamBold
	lbl.TextScaled = true
	lbl.TextColor3 = Color3.fromRGB(255, 235, 235)
	lbl.Text = "BỊ NGẤT - CỨU DẬY [E]!"
	lbl.Parent = bb

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "StaffRevivePrompt"
	prompt.ActionText = "Đỡ Dậy " .. player.DisplayName
	prompt.ObjectText = "Nhân Viên Gục Ngã"
	prompt.HoldDuration = 1.6
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("KnockoutOwnerName", player.DisplayName)
	prompt.Parent = root

	prompt.Triggered:Connect(function(helper: Player)
		if
			helper == player
			or player:GetAttribute("IsKnockedOut") ~= true
			or helper:GetAttribute("IsKnockedOut") == true
			or helper:GetAttribute("InSafeLocker") == true
		then
			return
		end
		StaffHealthManager.ReviveStaffMember(player, 70)
		DataManager.AddPay(helper, GameConfig.REWARDS.TeammateRevivePay, "TeammateRevive")
		DataManager.RecordTeammateRevive(helper)
		DataManager.RecordShiftContribution(helper, "Revive")
		RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
			{
				Key = "StaffRevived",
				Args = {
					helper.DisplayName,
					player.DisplayName,
					GameConfig.REWARDS.TeammateRevivePay,
				},
			},
			Color3.fromRGB(95, 240, 150)
		)
	end)

	RemotesInit.GetEvent("ShiftAlertBanner"):FireAllClients(
		{ Key = "StaffKnockedOut", Args = { player.DisplayName } },
		Color3.fromRGB(255, 75, 75)
	)
end

function StaffHealthManager.ApplyStalkerDamage(player: Player, amount: number)
	if amount <= 0 or player:GetAttribute("IsKnockedOut") == true or player:GetAttribute("InSafeLocker") == true then
		return
	end
	local char = player.Character
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	if not hum or hum.Health <= 0 then
		return
	end

	if (hum.Health - amount) <= 2 then
		StaffHealthManager.KnockOutPlayer(player)
	else
		hum:TakeDamage(amount)
	end
end

function StaffHealthManager.BindCharacter(player: Player, character: Model)
	player:SetAttribute("IsKnockedOut", false)
	local humObj = character:WaitForChild("Humanoid", 5)
	local hum = if humObj and humObj:IsA("Humanoid") then humObj else nil
	if not hum then
		return
	end
	hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	hum.WalkSpeed = StaffHealthManager.ComputeWalkSpeed(player)
	StaffHealthManager.RefreshNameBadge(player)

	hum:GetPropertyChangedSignal("Sit"):Connect(function()
		if player:GetAttribute("IsKnockedOut") == true and not hum.Sit then
			hum.Sit = true
		end
	end)

	hum.HealthChanged:Connect(function(hp: number)
		if hp <= 1 then
			if player:GetAttribute("InSafeLocker") == true then
				-- Chống soft-lock trong Tủ Sắt nếu người chơi bấm Reset Character từ menu ESC
				hum.Health = 25
			elseif player:GetAttribute("IsKnockedOut") ~= true then
				StaffHealthManager.KnockOutPlayer(player)
			end
		elseif player:GetAttribute("IsKnockedOut") == true and hp < 5 then
			hum.Health = 5
		end
	end)
end

function StaffHealthManager.ReviveEveryoneFull()
	for _, plr in ipairs(Players:GetPlayers()) do
		StaffHealthManager.ReviveStaffMember(plr, 100)
	end
end

function StaffHealthManager.AreAllStaffKnockedOut(): boolean
	local list = Players:GetPlayers()
	if #list == 0 then
		return false
	end
	local activeCount = 0
	for _, plr in ipairs(list) do
		local c = plr.Character
		if c and c:FindFirstChild("HumanoidRootPart") then
			activeCount += 1
			if plr:GetAttribute("IsKnockedOut") ~= true then
				return false
			end
		end
	end
	return activeCount > 0
end

function StaffHealthManager.NeedsAnyReviveOrHeal(): boolean
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr:GetAttribute("IsKnockedOut") == true then
			return true
		end
		local c = plr.Character
		local h = if c then c:FindFirstChildOfClass("Humanoid") else nil
		if not h or h.Health < (h.MaxHealth - 10) then
			return true
		end
	end
	return false
end

return StaffHealthManager
