--!strict
-- tests/run.luau · Unit test bo cuc HUD thuan cho Game 06 (chay: lune run tests/run.luau)

local HudLayout = require("../src/client/HudLayout")
local ShutdownPolicy = require("../src/shared/ShutdownPolicy")

local passed = 0
local failed = 0
local failures: { string } = {}

local function test(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then
		passed += 1
	else
		failed += 1
		table.insert(failures, name .. " -> " .. tostring(err))
	end
end

local function expect(cond: boolean, msg: string)
	if not cond then
		error(msg, 2)
	end
end

local SIZES = {
	{ 320, 568 },
	{ 360, 740 },
	{ 392, 844 },
	{ 844, 390 },
	{ 740, 360 },
	{ 768, 1024 },
	{ 1024, 768 },
	{ 1366, 768 },
	{ 1920, 1080 },
}
local INSETS = { 0, 36, 58 }

local function inside(r: HudLayout.Rect, x0: number, y0: number, w: number, h: number): boolean
	return r.x >= x0 and r.y >= y0 and r.x + r.w <= w and r.y + r.h <= h
end

test("HudLayout: panel chinh nam gon trong man hinh (9 co x touch x 3 inset)", function()
	for _, sz in ipairs(SIZES) do
		for _, touch in ipairs({ true, false }) do
			for _, inset in ipairs(INSETS) do
				local w, h = sz[1], sz[2]
				local L = HudLayout.compute(w, h, touch, inset)
				local tag = string.format("%dx%d touch=%s inset=%d", w, h, tostring(touch), inset)
				expect(L.topPanel.y >= inset, tag .. " topPanel de Roblox topbar")
				for _, r in ipairs({ L.topPanel, L.alertBanner, L.bottomBar }) do
					expect(inside(r, 0, inset, w, h), tag .. string.format(" panel tran (%d,%d,%d,%d)", r.x, r.y, r.w, r.h))
				end
			end
		end
	end
end)

test("HudLayout: topButtons du 2 nut >= 44px, gon trong topPanel va khong chong nhau", function()
	for _, sz in ipairs(SIZES) do
		for _, touch in ipairs({ true, false }) do
			for _, inset in ipairs(INSETS) do
				local w, h = sz[1], sz[2]
				local L = HudLayout.compute(w, h, touch, inset)
				local tag = string.format("%dx%d touch=%s inset=%d", w, h, tostring(touch), inset)
				expect(#L.topButtons == 2, tag .. " phai co dung 2 topButtons")
				for i, b in ipairs(L.topButtons) do
					expect(b.w >= 44 and b.h >= 44, tag .. " nut topPanel < 44px")
					expect(inside(b, 0, 0, L.topPanel.w, L.topPanel.h), tag .. " nut topPanel tran khung")
					for j = i + 1, #L.topButtons do
						expect(not HudLayout.overlaps(b, L.topButtons[j]), tag .. " topButtons chong nhau")
					end
				end
			end
		end
	end
end)

test("HudLayout: topPanel, alertBanner, bottomBar khong chong lan nhau", function()
	for _, sz in ipairs(SIZES) do
		for _, touch in ipairs({ true, false }) do
			for _, inset in ipairs(INSETS) do
				local w, h = sz[1], sz[2]
				local L = HudLayout.compute(w, h, touch, inset)
				local tag = string.format("%dx%d touch=%s inset=%d", w, h, tostring(touch), inset)
				local stack = { L.topPanel, L.alertBanner, L.bottomBar }
				for i = 1, #stack do
					for j = i + 1, #stack do
						expect(not HudLayout.overlaps(stack[i], stack[j]), tag .. string.format(" stack[%d] de stack[%d]", i, j))
					end
				end
			end
		end
	end
end)

test("HudLayout: 4 modal nam gon trong [0..vw, insetTop..vh] va cao >= 180px", function()
	for _, sz in ipairs(SIZES) do
		for _, touch in ipairs({ true, false }) do
			for _, inset in ipairs(INSETS) do
				local w, h = sz[1], sz[2]
				local L = HudLayout.compute(w, h, touch, inset)
				local tag = string.format("%dx%d touch=%s inset=%d", w, h, tostring(touch), inset)
				for _, m in ipairs({ L.shopModal, L.settingsModal, L.helpModal, L.titleCard }) do
					expect(inside(m, 0, inset, w, h), tag .. string.format(" modal tran (%d,%d,%d,%d)", m.x, m.y, m.w, m.h))
					expect(m.h >= 180, tag .. string.format(" modal qua thap (%d)", m.h))
				end
			end
		end
	end
end)

test("ShutdownPolicy: tach nhom da luu, qua han, loi ghi va loai nguoi da roi phong", function()
	local report, plan = ShutdownPolicy.simulateShutdown(
		{ 101, 102, 103, 104 },
		{
			[101] = "saved",
			[102] = "pending",
			[103] = "failed",
			[104] = "saved",
		},
		{
			[101] = true,
			[102] = true,
			[103] = true,
			[104] = false, -- roi phong giua chung
		}
	)
	expect(report.pendingCount == 2, "phai ghi nhan 2 ho so chua xac nhan luu (102 pending + 103 failed)")
	expect(#plan.readyIds == 1 and plan.readyIds[1] == 101, "chi 101 duoc chuyen ngay; 104 da roi khong bi chuyen")
	expect(#plan.delayedIds == 2 and plan.pendingCount == 2, "102 va 103 phai vao nhom cho nha khoa")
	expect(ShutdownPolicy.holdDelaySeconds(false) == 4.0, "phong cho binh thuong 4s")
	expect(ShutdownPolicy.holdDelaySeconds(true) > ShutdownPolicy.holdDelaySeconds(false), "nhom cho lock phai giu lau hon")
end)

test("ShutdownPolicy: retry backoff nap ho so co gioi han va khong lap trung userId", function()
	local totalWait = 0
	for attempt = 1, 5 do
		local d = ShutdownPolicy.loadRetryDelay(attempt)
		expect(d > 0 and d <= 2.0, "delay retry ngoai bien")
		totalWait += d
	end
	expect(totalWait > 2.0 and totalWait <= 8.0, "tong thoi gian cho lock hop ly")

	local dedupPlan = ShutdownPolicy.planTeleport({ 201, 201, 202 }, {
		saved = { [201] = true },
		failed = {},
		pending = { [202] = true },
		pendingCount = 1,
	})
	expect(#dedupPlan.readyIds == 1 and dedupPlan.readyIds[1] == 201, "phai loc trung readyIds")
	expect(#dedupPlan.delayedIds == 1 and dedupPlan.delayedIds[1] == 202, "202 vao delayedIds")

	local totalBudget = ShutdownPolicy.PRIMARY_SAVE_BUDGET_SEC
		+ ShutdownPolicy.RETRY_SAVE_BUDGET_SEC
		+ ShutdownPolicy.POST_TELEPORT_WAIT_SEC
	expect(totalBudget <= ShutdownPolicy.MAX_BIND_TO_CLOSE_BUDGET_SEC and totalBudget < 30.0, "tong BindToClose phai nho hon tran 30s")
end)

print(string.format("Luau tests: %d passed, %d failed", passed, failed))
for _, f in ipairs(failures) do
	print("  FAIL " .. f)
end
if failed > 0 then
	error(string.format("%d test that bai", failed))
end
