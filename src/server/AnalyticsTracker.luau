--!strict
-- Theo dõi Phễu Tân Thủ 4 bước & Dòng chảy tiền tệ Lương Đêm trên Roblox Creator Hub qua AnalyticsService.
-- Bọc 100% trong pcall, tự bỏ qua êm ái khi chạy thử trong Studio và tự dọn RAM khi người chơi rời phòng.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local analyticsService: any = nil
pcall(function()
	analyticsService = game:GetService("AnalyticsService")
end)

local AnalyticsTracker = {}

local CURRENCY_NIGHT_PAY = "LuongDem"
local loggedOnboardingSteps: { [Player]: { [number]: boolean } } = {}

Players.PlayerRemoving:Connect(function(player: Player)
	loggedOnboardingSteps[player] = nil
end)

local function canSendLiveAnalytics(player: Player): boolean
	if RunService:IsStudio() then
		return false
	end
	if analyticsService == nil then
		return false
	end
	if player.Parent ~= Players then
		return false
	end
	return true
end

local function logOnboardingStep(player: Player, step: number, stepName: string)
	local seen = loggedOnboardingSteps[player]
	if not seen then
		seen = {}
		loggedOnboardingSteps[player] = seen
	end
	if seen[step] then
		return
	end
	seen[step] = true

	if not canSendLiveAnalytics(player) then
		return
	end

	local svc = analyticsService
	pcall(function()
		svc:LogOnboardingFunnelStepEvent(player, step, stepName)
	end)
end

-- Phễu Tân Thủ 4 bước theo đúng chuẩn Roblox Creator Hub
function AnalyticsTracker.LogEnteredStore(player: Player)
	logOnboardingStep(player, 1, "EnteredStore")
end

function AnalyticsTracker.LogCompletedFirstKPITask(player: Player)
	logOnboardingStep(player, 2, "CompletedFirstKPITask")
end

function AnalyticsTracker.LogClearedFirstAnomaly(player: Player)
	logOnboardingStep(player, 3, "ClearedFirstAnomaly")
end

function AnalyticsTracker.LogFinishedFirstShift(player: Player)
	logOnboardingStep(player, 4, "FinishedFirstShift")
end

-- Dòng chảy tiền tệ Lương Đêm (Source: KPI / Dị thường / Cứu đội / Thắng ca / MVP / Giftcode; Sink: Shop Ca Đêm)
function AnalyticsTracker.LogNightPaySource(
	player: Player,
	amount: number,
	endingBalance: number,
	transactionType: string?,
	itemSku: string?
)
	if not canSendLiveAnalytics(player) then
		return
	end
	local safeAmount = math.floor(amount)
	if safeAmount <= 0 then
		return
	end
	local safeEnding = math.max(0, math.floor(endingBalance))
	local txType = transactionType or "Gameplay"
	local svc = analyticsService

	pcall(function()
		local flowEnum = (Enum :: any).AnalyticsEconomyFlowType
		if flowEnum and flowEnum.Source then
			svc:LogEconomyEvent(
				player,
				flowEnum.Source,
				CURRENCY_NIGHT_PAY,
				safeAmount,
				safeEnding,
				txType,
				itemSku
			)
		end
	end)
end

function AnalyticsTracker.LogNightPaySink(
	player: Player,
	amount: number,
	endingBalance: number,
	itemSku: string?
)
	if not canSendLiveAnalytics(player) then
		return
	end
	local safeAmount = math.floor(amount)
	if safeAmount <= 0 then
		return
	end
	local safeEnding = math.max(0, math.floor(endingBalance))
	local svc = analyticsService

	pcall(function()
		local flowEnum = (Enum :: any).AnalyticsEconomyFlowType
		if flowEnum and flowEnum.Sink then
			svc:LogEconomyEvent(
				player,
				flowEnum.Sink,
				CURRENCY_NIGHT_PAY,
				safeAmount,
				safeEnding,
				"Shop",
				itemSku
			)
		end
	end)
end

return AnalyticsTracker
