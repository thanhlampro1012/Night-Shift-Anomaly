--!strict
-- Chính sách điều phối Soft-Shutdown thuần (không phụ thuộc Roblox API, dùng chung cho server và unit test Lune).

local ShutdownPolicy = {}

ShutdownPolicy.PRIMARY_SAVE_BUDGET_SEC = 8.0
ShutdownPolicy.RETRY_SAVE_BUDGET_SEC = 4.0
ShutdownPolicy.POST_TELEPORT_WAIT_SEC = 6.0
ShutdownPolicy.MAX_BIND_TO_CLOSE_BUDGET_SEC = 22.0

export type SaveOutcome = "saved" | "failed" | "pending"

export type ShutdownSaveReport = {
	saved: { [number]: boolean },
	failed: { [number]: boolean },
	pending: { [number]: boolean },
	pendingCount: number,
}

export type TeleportPlan = {
	readyIds: { number },
	delayedIds: { number },
	pendingCount: number,
}

-- Thời gian giữ ở phòng chờ trước khi trả về server mới:
-- nếu người chơi chưa kịp nhả SessionLock ở server cũ, chờ thêm để tránh kẹt khóa.
function ShutdownPolicy.holdDelaySeconds(lockPending: boolean): number
	return if lockPending then 8.0 else 4.0
end

-- Độ trễ retry khi nạp hồ sơ bị SessionLock đang bận (bounded, không bao giờ thay bằng profile rỗng).
function ShutdownPolicy.loadRetryDelay(attempt: number): number
	local clamped = math.clamp(attempt, 1, 5)
	return 0.4 * clamped
end

-- Lập kế hoạch chuyển phòng chỉ cho người còn ở lại trong phòng, tách nhóm đã lưu xong và nhóm chờ nhả khóa.
function ShutdownPolicy.planTeleport(activeUserIds: { number }, report: ShutdownSaveReport): TeleportPlan
	local readyIds: { number } = {}
	local delayedIds: { number } = {}
	local seen: { [number]: boolean } = {}

	for _, uid in ipairs(activeUserIds) do
		if not seen[uid] then
			seen[uid] = true
			if report.saved[uid] == true and report.pending[uid] ~= true and report.failed[uid] ~= true then
				table.insert(readyIds, uid)
			else
				table.insert(delayedIds, uid)
			end
		end
	end

	return {
		readyIds = readyIds,
		delayedIds = delayedIds,
		pendingCount = #delayedIds,
	}
end

-- Chạy chuỗi shutdown thuần cho kiểm thử giả lập (save chậm quá hạn, save lỗi, người rời giữa chừng).
function ShutdownPolicy.simulateShutdown(
	initialUserIds: { number },
	saveOutcomeByUser: { [number]: SaveOutcome },
	stillPresentAfterSave: { [number]: boolean }
): (ShutdownSaveReport, TeleportPlan)
	local saved: { [number]: boolean } = {}
	local failed: { [number]: boolean } = {}
	local pending: { [number]: boolean } = {}
	local pendingCount = 0

	for _, uid in ipairs(initialUserIds) do
		local outcome = saveOutcomeByUser[uid] or "pending"
		if outcome == "saved" then
			saved[uid] = true
		elseif outcome == "failed" then
			failed[uid] = true
			pendingCount += 1
		else
			pending[uid] = true
			pendingCount += 1
		end
	end

	local report: ShutdownSaveReport = {
		saved = saved,
		failed = failed,
		pending = pending,
		pendingCount = pendingCount,
	}

	local activeIds: { number } = {}
	for _, uid in ipairs(initialUserIds) do
		if stillPresentAfterSave[uid] == true then
			table.insert(activeIds, uid)
		end
	end

	return report, ShutdownPolicy.planTeleport(activeIds, report)
end

return ShutdownPolicy
