--!strict
-- Session-Lock: Ein Spielstand darf immer nur von EINEM Server gleichzeitig benutzt werden.
-- Sonst koennte man z. B. schnell den Server wechseln und Wesen verdoppeln.
-- Reine Logik, damit sie getestet werden kann.

export type Lock = { jobId: string, time: number }
export type Stored = { data: any?, lock: Lock? }

local SessionLock = {}

-- "take": wir duerfen den Spielstand uebernehmen. "locked": ein anderer Server benutzt ihn gerade.
function SessionLock.decide(stored: Stored?, jobId: string, now: number, timeout: number): "take" | "locked"
	if not stored or type(stored) ~= "table" then
		return "take"
	end
	local lock = stored.lock
	if not lock or type(lock) ~= "table" then
		return "take"
	end
	if lock.jobId == jobId then
		return "take"
	end
	-- Ein Lock, der lange nicht erneuert wurde, gehoert zu einem abgestuerzten Server
	if type(lock.time) ~= "number" or now - lock.time > timeout then
		return "take"
	end
	return "locked"
end

-- Darf dieser Server speichern? Nur wenn der Lock (noch) ihm gehoert oder keiner da ist.
function SessionLock.canWrite(stored: Stored?, jobId: string): boolean
	if not stored or type(stored) ~= "table" then
		return true
	end
	local lock = stored.lock
	return not lock or type(lock) ~= "table" or lock.jobId == jobId
end

return SessionLock
