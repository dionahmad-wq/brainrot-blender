--!strict
-- Rechnungen fuer das Laufband. Server und Client rechnen gleich, darum muss nichts
-- jede Sekunde uebers Netz geschickt werden.
local Config = require(script.Parent.Config)

local ConveyorMath = {}

-- Fortschritt 0..1 auf dem Band (kann <0 oder >1 sein, wenn noch nicht da oder schon weg)
function ConveyorMath.alpha(spawnTime: number, now: number): number
	return (now - spawnTime) / Config.Conveyor.TravelTime
end

-- X-Position auf dem Band fuer einen Fortschritt
function ConveyorMath.xAt(alpha: number): number
	local c = Config.Conveyor
	return c.StartX + (c.EndX - c.StartX) * alpha
end

-- Waehlt anhand einer Zufallszahl 0..1 einen Eintrag aus einer Gewichts-Liste.
function ConveyorMath.pickWeighted(weights: { number }, roll: number): number
	local total = 0
	for _, weight in weights do
		total += weight
	end
	local target = roll * total
	local sum = 0
	for index, weight in weights do
		sum += weight
		if target < sum then
			return index
		end
	end
	-- Rundungsfall (roll = 1): letzter Eintrag mit Gewicht > 0
	for index = #weights, 1, -1 do
		if weights[index] > 0 then
			return index
		end
	end
	return 1
end

-- Liefert alle Zutaten-IDs einer Stufe
function ConveyorMath.ingredientsOfTier(tier: number): { string }
	local list = {}
	for _, ingredient in Config.Ingredients do
		if ingredient.tier == tier then
			table.insert(list, ingredient.id)
		end
	end
	return list
end

-- Zieht eine Zutat: erst die Stufe nach Gewicht, dann gleichmaessig innerhalb der Stufe.
-- `maxTier` begrenzt die Stufe (z. B. fuer den Start-Schub mit billigen Zutaten).
function ConveyorMath.rollIngredient(rollTier: number, rollItem: number, maxTier: number?): string
	local weights = table.clone(Config.Conveyor.TierWeights)
	if maxTier then
		for tier = maxTier + 1, #weights do
			weights[tier] = 0
		end
	end
	local tier = ConveyorMath.pickWeighted(weights, rollTier)
	local list = ConveyorMath.ingredientsOfTier(tier)
	local index = math.clamp(math.floor(rollItem * #list) + 1, 1, #list)
	return list[index]
end

return ConveyorMath
