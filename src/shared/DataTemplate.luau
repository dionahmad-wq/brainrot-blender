--!strict
-- So sieht der Spielstand eines Spielers aus. Neue Felder hier ergaenzen;
-- alte Spielstaende bekommen fehlende Felder automatisch (siehe reconcile).
local Config = require(script.Parent.Config)

export type CreatureRecord = {
	kind: string, -- z. B. "pickle+toaster"
	rarity: string,
	mutation: string?,
	slot: number?,
	createdAt: number,
	stolenFrom: number?, -- UserId des frueheren Besitzers (nur Info)
}

export type PlayerData = {
	version: number,
	coins: number,
	totalEarned: number,
	ingredients: { [string]: number },
	creatures: { [string]: CreatureRecord },
	slotsBought: number,
	rebirths: number,
	discovered: { [string]: boolean },
	bookRewards: { [string]: boolean },
	lastDaily: number,
	dailyStreak: number,
	lastOnline: number,
	firstJoin: number,
	playTime: number,
	tutorialDone: boolean,
	language: string?,
	nextCreatureId: number,
}

local DataTemplate = {}

function DataTemplate.new(): PlayerData
	local ingredients: { [string]: number } = {}
	for _, id in Config.StarterIngredients do
		ingredients[id] = (ingredients[id] or 0) + 1
	end
	return {
		version = 1,
		coins = Config.StartCoins,
		totalEarned = 0,
		ingredients = ingredients,
		creatures = {},
		slotsBought = 0,
		rebirths = 0,
		discovered = {},
		bookRewards = {},
		lastDaily = 0,
		dailyStreak = 0,
		lastOnline = 0,
		firstJoin = 0,
		playTime = 0,
		tutorialDone = false,
		language = nil,
		nextCreatureId = 1,
	}
end

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in value do
		copy[key] = deepCopy(inner)
	end
	return copy
end
DataTemplate.deepCopy = deepCopy

-- Ergaenzt fehlende Felder aus der Vorlage, ohne vorhandene Werte zu aendern.
function DataTemplate.reconcile(data: { [string]: any }): PlayerData
	local template = DataTemplate.new() :: any
	for key, value in template do
		if data[key] == nil then
			data[key] = deepCopy(value)
		end
	end
	return data :: any
end

-- Anzahl aller Zutaten im Rucksack
function DataTemplate.ingredientCount(data: PlayerData): number
	local total = 0
	for _, count in data.ingredients do
		total += count
	end
	return total
end

return DataTemplate
