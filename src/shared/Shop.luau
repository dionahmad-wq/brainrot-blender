--!strict
-- Reine Logik fuer den Shop: Stellplatz-Preise und Rebirth.
local Config = require(script.Parent.Config)

local Shop = {}

-- Preis fuer den naechsten Stellplatz oder nil, wenn alle gekauft sind
function Shop.slotPrice(slotsBought: number): number?
	return Config.SlotPrices[slotsBought + 1]
end

function Shop.maxSlotsToBuy(): number
	return Config.Base.SlotsMax - Config.Base.SlotsStart
end

function Shop.rebirthCost(rebirths: number): number
	return Config.Rebirth.BaseCost * Config.Rebirth.CostGrowth ^ rebirths
end

-- Multiplikator der Einnahmen bei so vielen Rebirths
function Shop.rebirthMultiplier(rebirths: number): number
	return 1 + rebirths * Config.Economy.RebirthBonus
end

return Shop
