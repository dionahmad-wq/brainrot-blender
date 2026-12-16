--!strict
-- Reine Logik fuer Belohnungen: taegliche Belohnung, Offline-Einnahmen, Sammelbuch, Events.
local Config = require(script.Parent.Config)

local Rewards = {}

export type DailyResult = { ok: boolean, streak: number, coins: number, wait: number }

-- Kann man jetzt abholen? Gibt neue Serie, Muenzen und ggf. Wartezeit zurueck.
function Rewards.daily(lastDaily: number, streak: number, now: number): DailyResult
	local elapsed = now - lastDaily
	if lastDaily > 0 and elapsed < Config.Daily.Cooldown then
		return { ok = false, streak = streak, coins = 0, wait = Config.Daily.Cooldown - elapsed }
	end
	local newStreak = if lastDaily > 0 and elapsed <= Config.Daily.StreakReset then streak + 1 else 1
	local rewards = Config.Daily.Rewards
	local day = ((newStreak - 1) % #rewards) + 1
	return { ok = true, streak = newStreak, coins = rewards[day], wait = 0 }
end

-- Welcher Tag (1..7) als naechstes dran ist (fuer die Anzeige)
function Rewards.nextDay(lastDaily: number, streak: number, now: number): number
	local elapsed = now - lastDaily
	local nextStreak = if lastDaily > 0 and elapsed <= Config.Daily.StreakReset then streak + 1 else 1
	if lastDaily > 0 and elapsed < Config.Daily.Cooldown then
		nextStreak = streak + 1
	end
	return ((nextStreak - 1) % #Config.Daily.Rewards) + 1
end

function Rewards.offline(lastOnline: number, now: number, incomePerSecond: number): number
	if lastOnline <= 0 or incomePerSecond <= 0 then
		return 0
	end
	local away = now - lastOnline
	if away < Config.Offline.MinSeconds then
		return 0
	end
	away = math.min(away, Config.Offline.MaxSeconds)
	return math.floor(away * incomePerSecond * Config.Offline.Factor)
end

function Rewards.countDiscovered(discovered: { [string]: boolean }): number
	local count = 0
	for _, value in discovered do
		if value then
			count += 1
		end
	end
	return count
end

-- Darf Meilenstein `index` abgeholt werden?
function Rewards.canClaimBook(index: number, discoveredCount: number, claimed: { [string]: boolean }): boolean
	local milestone = Config.Book.Milestones[index]
	if not milestone then
		return false
	end
	return discoveredCount >= milestone.count and not claimed[tostring(milestone.count)]
end

-- Naechstes Event (nie zweimal dasselbe hintereinander)
function Rewards.nextEvent(previous: string?, roll: number): string
	local list = {}
	for _, id in Config.Events.List do
		if id ~= previous then
			table.insert(list, id)
		end
	end
	local index = math.clamp(math.floor(roll * #list) + 1, 1, #list)
	return list[index]
end

return Rewards
