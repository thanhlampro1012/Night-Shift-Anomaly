--!strict
-- Bảng Xếp Hạng 3D Toàn Cầu (OrderedDataStore) gắn trên tường sảnh siêu thị (Top 10 Ca Sống Sót & Top 10 Thợ Săn Dị Thường).
-- Bọc 100% trong pcall, tự fallback hiển thị thứ hạng trực tiếp trong phòng khi chạy thử tại Studio không bật API.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DataManager = require(script.Parent:WaitForChild("DataManager"))

local GlobalLeaderboardManager = {}

local IS_STUDIO = RunService:IsStudio()
local REFRESH_INTERVAL_SECONDS = 75
local shiftsOrderedStore: OrderedDataStore? = nil
local anomsOrderedStore: OrderedDataStore? = nil
pcall(function()
	local suffix = if IS_STUDIO then "_STUDIO" else ""
	shiftsOrderedStore = DataStoreService:GetOrderedDataStore("NightShiftAnomaly_LB_Shifts_v1" .. suffix)
	anomsOrderedStore = DataStoreService:GetOrderedDataStore("NightShiftAnomaly_LB_Anoms_v1" .. suffix)
end)

type BoardRefs = {
	RowLabels: { TextLabel },
	FooterLabel: TextLabel,
}

local shiftsBoard: BoardRefs? = nil
local anomsBoard: BoardRefs? = nil
local userNameCache: { [number]: string } = {}
local userNameCacheCount = 0
local MAX_USERNAME_CACHE = 200
local lastSavedValue: { [number]: { Shifts: number, Anoms: number } } = {}

local function cacheDisplayName(userId: number, displayName: string)
	if userNameCache[userId] == nil then
		if userNameCacheCount >= MAX_USERNAME_CACHE then
			table.clear(userNameCache)
			userNameCacheCount = 0
		end
		userNameCacheCount += 1
	end
	userNameCache[userId] = displayName
end

local function resolveDisplayName(userId: number): string
	if userNameCache[userId] then
		return userNameCache[userId]
	end
	local online = Players:GetPlayerByUserId(userId)
	if online then
		cacheDisplayName(userId, online.DisplayName)
		return online.DisplayName
	end
	local ok, fetched = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	if ok and type(fetched) == "string" and #fetched > 0 then
		cacheDisplayName(userId, fetched)
		return fetched
	end
	return "Staff_" .. tostring(userId)
end

local function createBoard3D(
	structureFolder: Folder,
	name: string,
	position: Vector3,
	face: Enum.NormalId,
	titleText: string,
	accentColor: Color3
): BoardRefs
	local existing = structureFolder:FindFirstChild(name)
	if existing then
		existing:Destroy()
	end

	local panel = Instance.new("Part")
	panel.Name = name
	panel.Anchored = true
	panel.CanCollide = false
	panel.Material = Enum.Material.SmoothPlastic
	panel.Color = Color3.fromRGB(16, 20, 28)
	panel.Size = Vector3.new(0.26, 6.2, 4.6)
	panel.CFrame = CFrame.new(position)
	panel.Parent = structureFolder

	local ledLight = Instance.new("PointLight")
	ledLight.Name = "LeaderboardDecorLight"
	ledLight.Color = accentColor
	ledLight.Brightness = 0.35
	ledLight.Range = 9
	ledLight.Shadows = false
	ledLight.Parent = panel

	local sgui = Instance.new("SurfaceGui")
	sgui.Name = "LeaderboardGui"
	sgui.Face = face
	sgui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sgui.CanvasSize = Vector2.new(440, 560)
	sgui.LightInfluence = 0.1
	sgui.AlwaysOnTop = false
	sgui.Parent = panel

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(14, 18, 26)
	bg.BorderSizePixel = 0
	bg.Parent = sgui

	local header = Instance.new("TextLabel")
	header.Position = UDim2.fromOffset(12, 10)
	header.Size = UDim2.new(1, -24, 0, 54)
	header.BackgroundColor3 = Color3.fromRGB(24, 32, 44)
	header.BorderSizePixel = 0
	header.Font = Enum.Font.GothamBold
	header.TextSize = 22
	header.TextColor3 = accentColor
	header.Text = titleText
	header.Parent = bg

	local rows: { TextLabel } = {}
	for idx = 1, 10 do
		local row = Instance.new("TextLabel")
		row.Name = "RankRow_" .. tostring(idx)
		row.Position = UDim2.fromOffset(14, 72 + (idx - 1) * 44)
		row.Size = UDim2.new(1, -28, 0, 38)
		row.BackgroundColor3 = if idx <= 3 then Color3.fromRGB(30, 36, 48) else Color3.fromRGB(20, 25, 34)
		row.BorderSizePixel = 0
		row.Font = if idx <= 3 then Enum.Font.GothamBold else Enum.Font.Gotham
		row.TextSize = 18
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextTruncate = Enum.TextTruncate.AtEnd
		if idx == 1 then
			row.TextColor3 = Color3.fromRGB(255, 220, 85)
		elseif idx == 2 then
			row.TextColor3 = Color3.fromRGB(215, 232, 245)
		elseif idx == 3 then
			row.TextColor3 = Color3.fromRGB(245, 175, 115)
		else
			row.TextColor3 = Color3.fromRGB(190, 210, 230)
		end
		row.Text = string.format("  #%d  Đang tải dữ liệu...", idx)
		row.Parent = bg
		table.insert(rows, row)
	end

	local footer = Instance.new("TextLabel")
	footer.Position = UDim2.fromOffset(14, 518)
	footer.Size = UDim2.new(1, -28, 0, 30)
	footer.BackgroundTransparency = 1
	footer.Font = Enum.Font.Gotham
	footer.TextSize = 14
	footer.TextColor3 = Color3.fromRGB(130, 155, 180)
	footer.Text = "Cập nhật tự động mỗi 75 giây"
	footer.Parent = bg

	return {
		RowLabels = rows,
		FooterLabel = footer,
	}
end

type RankItem = {
	Name: string,
	Value: number,
}

local function renderBoard(board: BoardRefs?, items: { RankItem }, unitLabel: string, sourceLabel: string)
	if not board then
		return
	end
	for idx = 1, 10 do
		local lbl = board.RowLabels[idx]
		local entry = items[idx]
		if entry then
			lbl.Text = string.format("  #%d  %s  •  %d %s", idx, entry.Name, entry.Value, unitLabel)
		else
			lbl.Text = string.format("  #%d  (Trống)", idx)
		end
	end
	board.FooterLabel.Text = sourceLabel
end

local function fetchOrderedTop10(orderedStore: OrderedDataStore?): (boolean, { RankItem })
	if not orderedStore then
		return false, {}
	end
	local ok, pages = pcall(function()
		return orderedStore:GetSortedAsync(false, 10)
	end)
	if not ok or not pages then
		return false, {}
	end
	local pageOk, currentPage = pcall(function()
		return pages:GetCurrentPage()
	end)
	if not pageOk or type(currentPage) ~= "table" then
		return false, {}
	end

	local out: { RankItem } = {}
	for _, entry in ipairs(currentPage) do
		local uid = tonumber(entry.key)
		local val = tonumber(entry.value) or 0
		if uid and val > 0 then
			table.insert(out, {
				Name = resolveDisplayName(uid),
				Value = math.floor(val),
			})
		end
	end
	return true, out
end

local function buildLocalServerFallback(metric: "Shifts" | "Anoms"): { RankItem }
	local out: { RankItem } = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		local prof = DataManager.GetProfile(plr)
		if prof then
			local val = if metric == "Shifts" then prof.ShiftsSurvived else prof.AnomaliesCleared
			table.insert(out, {
				Name = plr.DisplayName,
				Value = val,
			})
		end
	end
	table.sort(out, function(a: RankItem, b: RankItem): boolean
		if a.Value ~= b.Value then
			return a.Value > b.Value
		end
		return a.Name < b.Name
	end)
	return out
end

function GlobalLeaderboardManager.RecordPlayerStats(player: Player)
	local prof = DataManager.GetProfile(player)
	if not prof or not prof.LoadedFromStore or not DataManager.IsReady(player) then
		return
	end
	if RunService:IsStudio() then
		return
	end

	local uid = player.UserId
	local prev = lastSavedValue[uid]
	if prev and prev.Shifts == prof.ShiftsSurvived and prev.Anoms == prof.AnomaliesCleared then
		return
	end
	lastSavedValue[uid] = {
		Shifts = prof.ShiftsSurvived,
		Anoms = prof.AnomaliesCleared,
	}

	local key = tostring(uid)
	if shiftsOrderedStore and prof.ShiftsSurvived > 0 then
		local storeRef: OrderedDataStore = shiftsOrderedStore
		local val = math.floor(prof.ShiftsSurvived)
		task.spawn(function()
			pcall(function()
				storeRef:UpdateAsync(key, function(oldVal: number?): (number, { number }?, {}?)
					local prevNum = if type(oldVal) == "number" then oldVal else 0
					return math.max(prevNum, val), nil, nil
				end)
			end)
		end)
	end
	if anomsOrderedStore and prof.AnomaliesCleared > 0 then
		local storeRef: OrderedDataStore = anomsOrderedStore
		local val = math.floor(prof.AnomaliesCleared)
		task.spawn(function()
			pcall(function()
				storeRef:UpdateAsync(key, function(oldVal: number?): (number, { number }?, {}?)
					local prevNum = if type(oldVal) == "number" then oldVal else 0
					return math.max(prevNum, val), nil, nil
				end)
			end)
		end)
	end
end

function GlobalLeaderboardManager.RefreshBoards()
	local shiftsOk, shiftsList = fetchOrderedTop10(shiftsOrderedStore)
	if shiftsOk and #shiftsList > 0 then
		renderBoard(shiftsBoard, shiftsList, "Ca", "BXH Toàn Cầu • Cập nhật mỗi 75s")
	else
		renderBoard(shiftsBoard, buildLocalServerFallback("Shifts"), "Ca", "BXH Trực Tiếp Trong Phòng")
	end

	local anomsOk, anomsList = fetchOrderedTop10(anomsOrderedStore)
	if anomsOk and #anomsList > 0 then
		renderBoard(anomsBoard, anomsList, "Dị thường", "BXH Toàn Cầu • Cập nhật mỗi 75s")
	else
		renderBoard(anomsBoard, buildLocalServerFallback("Anoms"), "Dị thường", "BXH Trực Tiếp Trong Phòng")
	end
end

function GlobalLeaderboardManager.Init(storeModel: Model)
	local structure = storeModel:FindFirstChild("Structure")
	if structure and structure:IsA("Folder") then
		shiftsBoard = createBoard3D(
			structure,
			"Leaderboard_Shifts",
			Vector3.new(-28.75, 6.2, 24.5),
			Enum.NormalId.Right,
			"TOP 10 CA SỐNG SÓT",
			Color3.fromRGB(105, 245, 175)
		)
		anomsBoard = createBoard3D(
			structure,
			"Leaderboard_Anomalies",
			Vector3.new(28.75, 6.2, 24.5),
			Enum.NormalId.Left,
			"TOP 10 THỢ SĂN DỊ THƯỜNG",
			Color3.fromRGB(255, 205, 85)
		)
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		GlobalLeaderboardManager.RecordPlayerStats(player)
		lastSavedValue[player.UserId] = nil
	end)

	task.spawn(function()
		task.wait(3)
		while true do
			GlobalLeaderboardManager.RefreshBoards()
			task.wait(REFRESH_INTERVAL_SECONDS)
		end
	end)
end

return GlobalLeaderboardManager
