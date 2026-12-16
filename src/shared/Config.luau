--!strict
-- Alle Zahlen des Spiels an einem Ort: Preise, Chancen, Einnahmen, Zeiten.
-- Dieses Modul ist "pur": es benutzt keine Roblox-APIs und kann deshalb mit Lune getestet werden.

export type Ingredient = {
	id: string,
	tier: number,
	price: number,
	-- Grundwert fuer die Einnahmen eines Wesens (Stufe b)
	value: number,
	-- Wortteile fuer die automatischen Namen (Stufe b)
	root: string,
}

local Config = {}

Config.MaxPlayers = 8
Config.StartCoins = 100

-- Neue Spieler bekommen diese Zutaten geschenkt, damit sie sofort mixen koennen.
Config.StarterIngredients = { "pickle", "sock" }

-- 12 Zutaten, sortiert nach Stufe (tier) und Preis.
Config.Ingredients = {
	{ id = "pickle", tier = 1, price = 15, value = 1, root = "Gurk" },
	{ id = "sock", tier = 1, price = 20, value = 1.3, root = "Sock" },
	{ id = "banana", tier = 1, price = 25, value = 1.6, root = "Banan" },
	{ id = "duck", tier = 2, price = 80, value = 5, root = "Quak" },
	{ id = "toaster", tier = 2, price = 100, value = 6.5, root = "Toast" },
	{ id = "brush", tier = 2, price = 120, value = 8, root = "Schrubb" },
	{ id = "goose", tier = 3, price = 400, value = 25, root = "Gans" },
	{ id = "pizza", tier = 3, price = 500, value = 32, root = "Pizz" },
	{ id = "cactus", tier = 3, price = 600, value = 40, root = "Pieks" },
	{ id = "trumpet", tier = 4, price = 2500, value = 150, root = "Tröt" },
	{ id = "fridge", tier = 4, price = 3000, value = 190, root = "Kühl" },
	{ id = "discoball", tier = 5, price = 12000, value = 800, root = "Disko" },
} :: { Ingredient }

local byId: { [string]: Ingredient } = {}
local indexById: { [string]: number } = {}
for index, ingredient in Config.Ingredients do
	byId[ingredient.id] = ingredient
	indexById[ingredient.id] = index
end

function Config.getIngredient(id: string): Ingredient?
	return byId[id]
end

function Config.getIngredientIndex(id: string): number?
	return indexById[id]
end

-- Inventar
Config.Inventory = {
	MaxIngredients = 12, -- maximal so viele Zutaten gleichzeitig im Rucksack
}

-- Karte (alle Angaben in Studs). Mittelpunkt der Karte ist (0, 0, 0).
Config.Map = {
	GroundY = 0, -- Oberkante des Bodens
	IslandRadius = 180,
	PlazaRadius = 48,
	BaseCount = 8,
	BaseRadius = 115, -- Abstand Kartenmitte -> Basismitte
	BaseSize = 40,
	BaseAngleOffset = 22.5, -- Grad; so liegt keine Basis direkt hinter dem Laufband
}

-- Basis
Config.Base = {
	SlotsStart = 6, -- so viele Stellplaetze hat jeder am Anfang
	SlotsMax = 12, -- so viele kann man mit Muenzen freischalten
	SlotsGamepassBonus = 4, -- +4 Stellplaetze mit Gamepass
	SlotColumns = 4,
	SlotSpacing = 8.5,
	SlotSize = 6.5,
}

-- Laufband in der Mitte
Config.Conveyor = {
	StartX = -34,
	EndX = 34,
	Z = 32,
	BeltHeight = 3, -- Oberkante des Bandes ueber dem Boden
	TravelTime = 26, -- Sekunden von einem Ende zum anderen
	SpawnInterval = 2.0, -- alle x Sekunden kommt eine neue Zutat
	MaxBuyDistance = 16, -- so nah muss man an der Zutat stehen
	BuyCooldown = 0.35, -- Sekunden zwischen zwei Kaeufen
	-- Wie oft eine Stufe auf dem Band auftaucht (Gewichte, keine Prozent)
	TierWeights = { 46, 28, 16, 8, 2 },
	-- In den ersten Sekunden eines Servers sind garantiert billige Zutaten da
	StartBurst = 8,
}

Config.Remote = {
	-- allgemeine Bremse gegen Spam: maximal so viele Anfragen pro Sekunde und Remote
	MaxRequestsPerSecond = 8,
}

table.freeze(Config)
return Config
