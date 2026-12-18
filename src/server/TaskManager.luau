--!strict
-- Quản lý các nhiệm vụ việc vặt KPI trong siêu thị (Xếp kệ, Lau sàn, Kiểm kho, Quét hóa đơn)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local RemotesInit = require(Shared:WaitForChild("RemotesInit"))

local ServerFolder = script.Parent :: Instance
local AnalyticsTracker = require(ServerFolder:WaitForChild("AnalyticsTracker"))
local DailyRetentionManager = require(ServerFolder:WaitForChild("DailyRetentionManager"))
local DataManager = require(ServerFolder:WaitForChild("DataManager"))

local TaskManager = {}

local storeRef: Model? = nil
local completedCount = 0
local requiredCount = GameConfig.TASKS_REQUIRED_PER_SHIFT
local shiftGenerationToken = 0
local taskParts: { BasePart } = {}

local function activateRandomTasks(maxActive: number)
	local inactive: { BasePart } = {}
	local activeNow = 0
	for _, part in ipairs(taskParts) do
		local prompt = part:FindFirstChildOfClass("ProximityPrompt")
		if prompt and prompt.Enabled then
			activeNow += 1
		else
			table.insert(inactive, part)
		end
	end

	while activeNow < maxActive and #inactive > 0 do
		local pickIdx = math.random(1, #inactive)
		local chosen = table.remove(inactive, pickIdx)
		if chosen then
			local prompt = chosen:FindFirstChildOfClass("ProximityPrompt")
			if prompt then
				prompt.Enabled = true
				chosen.Transparency = 0.25
				activeNow += 1
			end
		end
	end
end

function TaskManager.Init(storeModel: Model)
	storeRef = storeModel
	local folder = storeModel:WaitForChild("TaskPoints")
	taskParts = {}

	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("BasePart") then
			table.insert(taskParts, child)
			local label = tostring(child:GetAttribute("TaskLabel") or "Làm Việc Ca Đêm")

			local prompt = child:FindFirstChildOfClass("ProximityPrompt") or Instance.new("ProximityPrompt")
			prompt.ActionText = label
			prompt.ObjectText = "Nhiệm Vụ KPI (+" .. tostring(GameConfig.REWARDS.TaskCompletedPay) .. " Lương)"
			prompt.HoldDuration = 1.1
			prompt.MaxActivationDistance = 8
			prompt.RequiresLineOfSight = false
			prompt.Enabled = false
			prompt.Parent = child

			prompt.Triggered:Connect(function(player: Player)
				if
					not prompt.Enabled
					or (storeRef and storeRef:GetAttribute("ShiftActive") ~= true)
					or player:GetAttribute("IsKnockedOut") == true
					or player:GetAttribute("InSafeLocker") == true
				then
					return
				end
				prompt.Enabled = false
				child.Transparency = 0.85
				completedCount += 1
				local tokenAtTrigger = shiftGenerationToken

				local floorPart = if storeRef then storeRef.PrimaryPart else nil
				local taskSnd = if floorPart then floorPart:FindFirstChild("TaskCompleteSound") :: Sound? else nil
				if taskSnd then
					taskSnd:Play()
				end

				DataManager.AddPay(player, GameConfig.REWARDS.TaskCompletedPay, "KPITask")
				DataManager.RecordTaskCompleted(player)
				DataManager.RecordShiftContribution(player, "Task")
				AnalyticsTracker.LogCompletedFirstKPITask(player)
				DailyRetentionManager.IncrementQuest(player, "DailyKPI", 1)
				RemotesInit.GetEvent("ShiftAlertBanner"):FireClient(
					player,
					{
						Key = "KpiCompleted",
						Args = {
							"@task:" .. child.Name,
							completedCount,
							requiredCount,
							GameConfig.REWARDS.TaskCompletedPay,
						},
					},
					Color3.fromRGB(95, 235, 145)
				)

				task.delay(4, function()
					if
						shiftGenerationToken == tokenAtTrigger
						and (not storeRef or storeRef:GetAttribute("ShiftActive") == true)
						and completedCount < requiredCount
					then
						activateRandomTasks(3)
					end
				end)
			end)
		end
	end
end

function TaskManager.DisableAllTasks()
	shiftGenerationToken += 1
	for _, part in ipairs(taskParts) do
		local prompt = part:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			prompt.Enabled = false
		end
		part.Transparency = 0.85
	end
end

function TaskManager.ResetForNewShift(targetTasksRequired: number?)
	shiftGenerationToken += 1
	completedCount = 0
	requiredCount = if typeof(targetTasksRequired) == "number" and targetTasksRequired > 0
		then math.floor(targetTasksRequired)
		else GameConfig.TASKS_REQUIRED_PER_SHIFT
	for _, part in ipairs(taskParts) do
		local prompt = part:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			prompt.Enabled = false
		end
		part.Transparency = 0.85
	end
	activateRandomTasks(3)
end

function TaskManager.SetRequiredCount(targetTasksRequired: number)
	if targetTasksRequired <= 0 then
		return
	end
	requiredCount = math.floor(targetTasksRequired)
	if completedCount < requiredCount and (not storeRef or storeRef:GetAttribute("ShiftActive") == true) then
		activateRandomTasks(3)
	end
end

function TaskManager.GetRequiredCount(): number
	return requiredCount
end

function TaskManager.GetCompletedCount(): number
	return completedCount
end

return TaskManager
