--!strict
-- Xử lý thanh toán Robux an toàn cho Game 6:
-- Idempotent ProcessReceipt + Lưu DataStore tức thì khi mở khóa Gamepass hoặc mua lượt Thực Thể.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))
local RemotesInit = require(Shared:WaitForChild("RemotesInit"))

local Workspace = game:GetService("Workspace")
local DataManager = require(script.Parent:WaitForChild("DataManager"))
local StaffHealthManager = require(script.Parent:WaitForChild("StaffHealthManager"))

local MonetizationService = {}

local productHandlers: { [string]: (Player) -> () } = {}
local lastGiftcodeClock: { [Player]: number } = {}
local lastUpgradeClock: { [Player]: number } = {}
local lastShopClock: { [Player]: number } = {}
local lastSettingsClock: { [Player]: number } = {}
local lastSkinClock: { [Player]: number } = {}

function MonetizationService.RegisterProductHandler(actionName: string, handler: (Player) -> ())
	productHandlers[actionName] = handler
end

function MonetizationService.SyncPerksToClient(player: Player)
	local prof = DataManager.GetProfile(player)
	if not prof then
		return
	end

	player:SetAttribute("HasHighBeam", prof.HasHighBeam)
	player:SetAttribute("FlashlightSkinId", prof.EquippedFlashlightSkin)
	local char = player.Character
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	if hum and player:GetAttribute("InSafeLocker") ~= true and player:GetAttribute("IsKnockedOut") ~= true then
		hum.WalkSpeed = StaffHealthManager.ComputeWalkSpeed(player)
	end
	StaffHealthManager.RefreshNameBadge(player)

	local ownedSkinsCopy: { [string]: boolean } = {}
	for skinId, owned in pairs(prof.OwnedFlashlightSkins) do
		if owned then
			ownedSkinsCopy[skinId] = true
		end
	end

	RemotesInit.GetEvent("PlayerPerksSync"):FireClient(player, {
		HasEMF = prof.HasEMFDetector,
		SabotageCharges = prof.MonsterSabotageCharges,
		HasVIP = prof.HasSeniorVIP,
		HasSprintShoes = prof.HasSprintShoes,
		HasHighBeam = prof.HasHighBeam,
		HasCoffeeBoost = prof.HasCoffeeBoost,
		HasInventoryChiefBadge = prof.HasInventoryChiefBadge,
		OwnedFlashlightSkins = ownedSkinsCopy,
		EquippedFlashlightSkin = prof.EquippedFlashlightSkin,
		Settings = {
			SfxVolume = prof.SettingSfxVolume,
			CameraShake = prof.SettingCameraShake,
			LowSpecMode = prof.SettingLowSpecMode,
			GraphicsQuality = prof.GraphicsQuality,
			Language = prof.SettingLanguage,
		},
	})
end

function MonetizationService.GrantGamepass(player: Player, passKey: string, silent: boolean?)
	local prof = DataManager.GetProfile(player)
	if not prof then
		return
	end

	if passKey == "EMFDetectorPass" then
		prof.HasEMFDetector = true
	elseif passKey == "SeniorStaffVIP" then
		prof.HasSeniorVIP = true
	elseif passKey == "SprintShoesPass" then
		prof.HasSprintShoes = true
	end

	if not silent then
		MonetizationService.SyncPerksToClient(player)
		RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
			player,
			{ Key = "GamepassUnlocked", Args = { "@pass:" .. passKey } },
			Color3.fromRGB(95, 235, 140)
		)
	end
end

function MonetizationService.CheckOwnedPasses(player: Player)
	local anyGranted = false
	for passKey, info in pairs(MonetizationConfig.GAMEPASSES) do
		if player.Parent ~= Players then
			return
		end
		if info.Id > 0 then
			local owns = false
			for attempt = 1, 3 do
				local ok, res = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, info.Id)
				end)
				if ok then
					owns = res == true
					break
				end
				if attempt < 3 then
					task.wait(0.5 * attempt)
				end
			end
			if owns and player.Parent == Players then
				MonetizationService.GrantGamepass(player, passKey, true)
				anyGranted = true
			end
		end
	end
	if anyGranted and player.Parent == Players then
		MonetizationService.SyncPerksToClient(player)
	end
end

function MonetizationService.ExecuteProduct(player: Player, rewardAction: string)
	local prof = DataManager.GetProfile(player)
	if not prof then
		return
	end

	if rewardAction == "GrantMonsterPower" then
		prof.MonsterSabotageCharges += 3
		MonetizationService.SyncPerksToClient(player)
		RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
			player,
			{ Key = "ProductMonsterGranted", Args = {} },
			Color3.fromRGB(220, 95, 255)
		)
		return
	end

	if productHandlers[rewardAction] then
		productHandlers[rewardAction](player)
	end
end

function MonetizationService.Init()
	Players.PlayerRemoving:Connect(function(player: Player)
		lastGiftcodeClock[player] = nil
		lastUpgradeClock[player] = nil
		lastShopClock[player] = nil
		lastSettingsClock[player] = nil
		lastSkinClock[player] = nil
	end)

	-- Mua hoặc trang bị Skin màu ánh đèn pin thẩm mỹ bằng Lương Đêm
	RemotesInit.GetEvent("FlashlightSkinRequest").OnServerEvent:Connect(function(player: Player, rawSkinId: unknown)
		local now = os.clock()
		if lastSkinClock[player] and (now - lastSkinClock[player]) < 0.6 then
			return
		end
		lastSkinClock[player] = now
		if typeof(rawSkinId) ~= "string" then
			return
		end
		local skinSpec = GameConfig.FLASHLIGHT_SKINS[rawSkinId]
		local prof = DataManager.GetProfile(player)
		if not skinSpec or not prof or not DataManager.IsReady(player) then
			return
		end

		if prof.OwnedFlashlightSkins[skinSpec.Id] == true or skinSpec.CostPay <= 0 then
			prof.OwnedFlashlightSkins[skinSpec.Id] = true
			if prof.EquippedFlashlightSkin ~= skinSpec.Id then
				prof.EquippedFlashlightSkin = skinSpec.Id
				MonetizationService.SyncPerksToClient(player)
				task.spawn(DataManager.SavePlayer, player, false)
				RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
					player,
					{ Key = "SkinEquippedMsg", Args = { "@skin:" .. skinSpec.Id } },
					skinSpec.BeamColor
				)
			end
			return
		end

		if player:GetAttribute("InSafeLocker") == true or player:GetAttribute("IsKnockedOut") == true then
			return
		end

		if not DataManager.SpendPay(player, skinSpec.CostPay, "FlashlightSkin_" .. skinSpec.Id) then
			RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
				player,
				{ Key = "NotEnoughPay", Args = { skinSpec.CostPay, prof.NightPay } },
				Color3.fromRGB(255, 95, 85)
			)
			return
		end

		prof.OwnedFlashlightSkins[skinSpec.Id] = true
		prof.EquippedFlashlightSkin = skinSpec.Id
		MonetizationService.SyncPerksToClient(player)
		task.spawn(DataManager.SavePlayer, player, false)
		RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
			player,
			{ Key = "SkinUnlocked", Args = { "@skin:" .. skinSpec.Id } },
			skinSpec.BeamColor
		)
	end)

	-- Lưu tùy chọn cài đặt người chơi (Âm lượng SFX, Rung Cam, 3 Mức Đồ Họa 1..3, Ngôn ngữ VI/EN)
	RemotesInit.GetEvent("UpdateSettingsRequest").OnServerEvent:Connect(function(player: Player, payload: unknown)
		local now = os.clock()
		if lastSettingsClock[player] and (now - lastSettingsClock[player]) < 0.45 then
			return
		end
		lastSettingsClock[player] = now
		if typeof(payload) ~= "table" then
			return
		end
		local prof = DataManager.GetProfile(player)
		if not prof or not DataManager.IsReady(player) then
			return
		end

		local settingsTbl = payload :: { [string]: unknown }
		local changed = false
		if typeof(settingsTbl.SfxVolume) == "number" and settingsTbl.SfxVolume == settingsTbl.SfxVolume and math.abs(settingsTbl.SfxVolume) < math.huge then
			local clamped = math.floor(math.clamp(settingsTbl.SfxVolume, 0, 1) * 100 + 0.5) / 100
			if prof.SettingSfxVolume ~= clamped then
				prof.SettingSfxVolume = clamped
				changed = true
			end
		end
		if typeof(settingsTbl.CameraShake) == "boolean" and prof.SettingCameraShake ~= settingsTbl.CameraShake then
			prof.SettingCameraShake = settingsTbl.CameraShake
			changed = true
		end
		local graphicsProvided = false
		if typeof(settingsTbl.GraphicsQuality) == "number" then
			local gq = settingsTbl.GraphicsQuality
			if gq == 1 or gq == 2 or gq == 3 then
				graphicsProvided = true
				if prof.GraphicsQuality ~= gq then
					prof.GraphicsQuality = gq
					changed = true
				end
				local wantLowSpec = gq == 1
				if prof.SettingLowSpecMode ~= wantLowSpec then
					prof.SettingLowSpecMode = wantLowSpec
					changed = true
				end
			end
		end
		if not graphicsProvided and typeof(settingsTbl.LowSpecMode) == "boolean" and prof.SettingLowSpecMode ~= settingsTbl.LowSpecMode then
			prof.SettingLowSpecMode = settingsTbl.LowSpecMode
			prof.GraphicsQuality = if settingsTbl.LowSpecMode then 1 else 2
			changed = true
		end
		if typeof(settingsTbl.Language) == "string" then
			if (settingsTbl.Language == "vi" or settingsTbl.Language == "en") and prof.SettingLanguage ~= settingsTbl.Language then
				prof.SettingLanguage = settingsTbl.Language
				changed = true
			end
		end
		if changed then
			task.spawn(DataManager.SavePlayer, player, false)
		end
	end)

	-- Xác thực & đổi Giftcode cộng đồng 100% trên Server (lưu RedeemedCodes vào DataStore, 1 lần/tài khoản)
	RemotesInit.GetEvent("RedeemGiftcodeRequest").OnServerEvent:Connect(function(player: Player, rawCode: unknown)
		local resultRemote = RemotesInit.GetEvent("RedeemGiftcodeResult")
		local now = os.clock()
		if lastGiftcodeClock[player] and (now - lastGiftcodeClock[player]) < 1.0 then
			resultRemote:FireClient(player, false, { Key = "GiftCooldown", Args = {} })
			return
		end
		lastGiftcodeClock[player] = now

		if player:GetAttribute("InSafeLocker") == true or player:GetAttribute("IsKnockedOut") == true then
			resultRemote:FireClient(player, false, { Key = "GiftBlockedState", Args = {} })
			return
		end

		if typeof(rawCode) ~= "string" then
			resultRemote:FireClient(player, false, { Key = "GiftInvalid", Args = {} })
			return
		end

		local trimmed = string.gsub(rawCode, "^%s*(.-)%s*$", "%1")
		if #trimmed == 0 or #trimmed > 32 then
			resultRemote:FireClient(player, false, { Key = "GiftEmptyHint", Args = {} })
			return
		end

		local normalized = string.upper(trimmed)
		local spec = GameConfig.GIFTCODES[normalized]
		if not spec then
			resultRemote:FireClient(player, false, { Key = "GiftNotFound", Args = { normalized } })
			return
		end

		local prof = DataManager.GetProfile(player)
		if not prof or not DataManager.IsReady(player) then
			resultRemote:FireClient(player, false, { Key = "GiftProfileLoading", Args = {} })
			return
		end

		if DataManager.HasRedeemedCode(player, normalized) then
			resultRemote:FireClient(player, false, { Key = "GiftAlreadyUsed", Args = { normalized } })
			return
		end

		-- Đánh dấu đã dùng trước khi trao thưởng để chống double-claim
		DataManager.MarkCodeRedeemed(player, normalized)
		if spec.RewardPay > 0 then
			DataManager.AddFlatPay(player, spec.RewardPay, "Giftcode_" .. normalized, "Onboarding")
		end
		if spec.RewardSabotageCharges > 0 then
			prof.MonsterSabotageCharges += spec.RewardSabotageCharges
		end

		MonetizationService.SyncPerksToClient(player)
		DataManager.SavePlayer(player)

		resultRemote:FireClient(player, true, { Key = "GiftSuccessStatus", Args = { normalized, "@code:" .. normalized } })
		RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
			player,
			{ Key = "GiftSuccessBanner", Args = { normalized, "@code:" .. normalized } },
			Color3.fromRGB(95, 245, 155)
		)
	end)

	-- Mua nâng cấp F2P bằng Lương Đêm (NightPay)
	RemotesInit.GetEvent("BuyStaffUpgradeRequest").OnServerEvent:Connect(function(player: Player, upgradeId: unknown)
		local now = os.clock()
		if lastUpgradeClock[player] and (now - lastUpgradeClock[player]) < 0.8 then
			return
		end
		lastUpgradeClock[player] = now

		if player:GetAttribute("InSafeLocker") == true or player:GetAttribute("IsKnockedOut") == true then
			return
		end

		if typeof(upgradeId) ~= "string" then
			return
		end
		local upg = GameConfig.STAFF_UPGRADES[upgradeId]
		local prof = DataManager.GetProfile(player)
		if not upg or not prof or not DataManager.IsReady(player) then
			return
		end

		if (upgradeId == "HighBeamFlashlight" and prof.HasHighBeam)
			or (upgradeId == "NightCoffeeThermos" and prof.HasCoffeeBoost)
			or (upgradeId == "InventoryChiefBadge" and prof.HasInventoryChiefBadge)
		then
			RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
				player,
				{ Key = "UpgradeAlreadyOwned", Args = {} },
				Color3.fromRGB(115, 225, 255)
			)
			return
		end

		if not DataManager.SpendPay(player, upg.CostPay, upgradeId) then
			RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
				player,
				{ Key = "NotEnoughPay", Args = { upg.CostPay, prof.NightPay } },
				Color3.fromRGB(255, 95, 85)
			)
			return
		end

		if upgradeId == "HighBeamFlashlight" then
			prof.HasHighBeam = true
		elseif upgradeId == "NightCoffeeThermos" then
			prof.HasCoffeeBoost = true
		elseif upgradeId == "InventoryChiefBadge" then
			prof.HasInventoryChiefBadge = true
		elseif upgradeId == "SingleSabotageTicket" then
			prof.MonsterSabotageCharges += 1
		end

		MonetizationService.SyncPerksToClient(player)
		DataManager.SavePlayer(player)
		RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
			player,
			{ Key = "UpgradeBought", Args = { "@upg:" .. upgradeId } },
			Color3.fromRGB(95, 240, 145)
		)
	end)

	RemotesInit.GetEvent("ShopPurchaseRequest").OnServerEvent:Connect(function(player: Player, kind: unknown, key: unknown)
		local now = os.clock()
		if lastShopClock[player] and (now - lastShopClock[player]) < 1.0 then
			return
		end
		lastShopClock[player] = now

		if typeof(kind) ~= "string" or typeof(key) ~= "string" then
			return
		end

		-- Cho phép các gói cứu viện khẩn cấp (Hồi Sức / Đóng Cầu Dao) khi đang Ngất hoặc nấp Tủ; chặn các giao dịch thường khác
		local isEmergencyRescue = kind == "Product" and (key == "EmergencyRevive" or key == "InstantPowerOn")
		if not isEmergencyRescue and (player:GetAttribute("InSafeLocker") == true or player:GetAttribute("IsKnockedOut") == true) then
			return
		end

		local prof = DataManager.GetProfile(player)
		if not prof or not DataManager.IsReady(player) then
			return
		end
		local studioFree = MonetizationConfig.DEV_FREE_TEST_IN_STUDIO and RunService:IsStudio()

		if kind == "Gamepass" then
			local info = MonetizationConfig.GAMEPASSES[key]
			if not info then
				return
			end
			if (key == "EMFDetectorPass" and prof.HasEMFDetector)
				or (key == "SeniorStaffVIP" and prof.HasSeniorVIP)
				or (key == "SprintShoesPass" and prof.HasSprintShoes)
			then
				RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
					player,
					{ Key = "GamepassAlreadyOwned", Args = {} },
					Color3.fromRGB(115, 225, 255)
				)
				return
			end
			if studioFree then
				MonetizationService.GrantGamepass(player, key)
			elseif info.Id <= 0 then
				RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
					player,
					{ Key = "GamepassNotReady", Args = {} },
					Color3.fromRGB(255, 185, 85)
				)
			else
				local okPrompt, promptErr = pcall(function()
					MarketplaceService:PromptGamePassPurchase(player, info.Id)
				end)
				if not okPrompt then
					warn("[MonetizationService] PromptGamePassPurchase failed:", promptErr)
				end
			end
		elseif kind == "Product" then
			local info = MonetizationConfig.PRODUCTS[key]
			if not info then
				return
			end
			local storeObj = Workspace:FindFirstChild("ConvenienceStore")
			local blackoutNow = if storeObj then storeObj:GetAttribute("IsBlackout") == true else false
			if key == "InstantPowerOn" and not blackoutNow then
				RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
					player,
					{ Key = "PowerAlreadyOn", Args = {} },
					Color3.fromRGB(255, 210, 95)
				)
				return
			elseif key == "EmergencyRevive" and not StaffHealthManager.NeedsAnyReviveOrHeal() then
				RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
					player,
					{ Key = "StaffAllHealthy", Args = {} },
					Color3.fromRGB(255, 210, 95)
				)
				return
			end

			if studioFree then
				MonetizationService.ExecuteProduct(player, info.RewardAction)
			elseif info.Id <= 0 then
				RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
					player,
					{ Key = "ProductNotReady", Args = {} },
					Color3.fromRGB(255, 185, 85)
				)
			else
				local okPrompt, promptErr = pcall(function()
					MarketplaceService:PromptProductPurchase(player, info.Id)
				end)
				if not okPrompt then
					warn("[MonetizationService] PromptProductPurchase failed:", promptErr)
				end
			end
		end
	end)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased or passId <= 0 then
			return
		end
		for passKey, info in pairs(MonetizationConfig.GAMEPASSES) do
			if info.Id > 0 and info.Id == passId then
				MonetizationService.GrantGamepass(player, passKey)
				DataManager.SavePlayer(player)
			end
		end
	end)

	local receiptBusy: { [number]: boolean } = {}
	MarketplaceService.ProcessReceipt = function(receipt)
		local buyerId = receipt.PlayerId
		if receiptBusy[buyerId] then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		receiptBusy[buyerId] = true

		local okCall, res = pcall(function(): Enum.ProductPurchaseDecision
			local buyer = Players:GetPlayerByUserId(buyerId)
			if buyer and DataManager.IsLoading(buyer) then
				local waitDeadline = os.clock() + 5.0
				while DataManager.IsLoading(buyer) and buyer.Parent == Players and os.clock() < waitDeadline do
					task.wait(0.1)
				end
			end
			local prof = if buyer then DataManager.GetProfile(buyer) else nil
			if not buyer or buyer.Parent ~= Players or not prof or not DataManager.IsReady(buyer) then
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end

			local purchaseId = tostring(receipt.PurchaseId)
			if DataManager.HasProcessedReceipt(buyer, purchaseId) then
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end

			local matchedAction: string? = nil
			for _, info in pairs(MonetizationConfig.PRODUCTS) do
				if info.Id > 0 and info.Id == receipt.ProductId then
					matchedAction = info.RewardAction
					break
				end
			end

			if not matchedAction then
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end

			if matchedAction == "GrantMonsterPower" then
				prof.MonsterSabotageCharges += 3
				DataManager.MarkReceiptProcessed(buyer, purchaseId)
				local saved = DataManager.SavePlayer(buyer)
				if not saved then
					if prof.MonsterSabotageCharges >= 3 then
						prof.MonsterSabotageCharges -= 3
						DataManager.UnmarkReceiptProcessed(buyer, purchaseId)
						return Enum.ProductPurchaseDecision.NotProcessedYet
					end
					-- Đã dùng lượt trong lúc chờ lưu: giữ PurchaseGranted tránh dupe
					warn("[MonetizationService] Khong the rollback MonsterSabotageCharges cho " .. buyer.Name)
				end
				MonetizationService.SyncPerksToClient(buyer)
				RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
					buyer,
					{ Key = "ProductMonsterGranted", Args = {} },
					Color3.fromRGB(220, 95, 255)
				)
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end

			local ok, err = pcall(function()
				MonetizationService.ExecuteProduct(buyer, matchedAction :: string)
			end)
			if not ok then
				warn("[MonetizationService] Loi ProcessReceipt (" .. tostring(matchedAction) .. "): " .. tostring(err))
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end

			DataManager.MarkReceiptProcessed(buyer, purchaseId)
			local savedOk = DataManager.SavePlayer(buyer)
			if not savedOk then
				warn("[MonetizationService] Luu bien lai " .. tostring(matchedAction) .. " that bai cho " .. buyer.Name .. ", thu luu lai o nen.")
				task.delay(1.5, function()
					if buyer.Parent == Players then
						DataManager.SavePlayer(buyer, false)
					end
				end)
			end
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end)

		receiptBusy[buyerId] = nil
		if not okCall or typeof(res) ~= "EnumItem" then
			warn("[MonetizationService] Loi ngoai le ProcessReceipt: " .. tostring(res))
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		return res :: Enum.ProductPurchaseDecision
	end
end

return MonetizationService
