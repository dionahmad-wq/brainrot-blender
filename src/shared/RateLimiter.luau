--!strict
-- Einfache Bremse: pro Schluessel (z. B. Spieler) nur alle `cooldown` Sekunden erlaubt.
-- Die Uhr kann fuer Tests ausgetauscht werden.
local RateLimiter = {}
RateLimiter.__index = RateLimiter

export type RateLimiter = typeof(setmetatable(
	{} :: { cooldown: number, clock: () -> number, last: { [any]: number } },
	RateLimiter
))

function RateLimiter.new(cooldown: number, clock: (() -> number)?): RateLimiter
	return setmetatable({
		cooldown = cooldown,
		clock = clock or os.clock,
		last = {},
	}, RateLimiter)
end

-- Gibt true zurueck, wenn die Aktion jetzt erlaubt ist (und merkt sich die Zeit).
function RateLimiter.check(self: RateLimiter, key: any): boolean
	local now = self.clock()
	local previous = self.last[key]
	if previous and now - previous < self.cooldown then
		return false
	end
	self.last[key] = now
	return true
end

-- Restzeit bis zur naechsten erlaubten Aktion
function RateLimiter.remaining(self: RateLimiter, key: any): number
	local previous = self.last[key]
	if not previous then
		return 0
	end
	return math.max(0, self.cooldown - (self.clock() - previous))
end

function RateLimiter.forget(self: RateLimiter, key: any)
	self.last[key] = nil
end

return RateLimiter
