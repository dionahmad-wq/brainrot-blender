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
-- value = Grundwert fuer die Einnahmen. Ein Wesen verdient (valueA + valueB) * Creature.IncomeFactor
-- Muenzen pro Sekunde. Teure Zutaten brauchen laenger, bis sie sich bezahlt machen (Balancing).
Config.Ingredients = {
	{ id = "pickle", tier = 1, price = 15, value = 2.5, root = "Gurk" },
	{ id = "sock", tier = 1, price = 20, value = 3.3, root = "Sock" },
	{ id = "banana", tier = 1, price = 25, value = 4.2, root = "Banan" },
	{ id = "duck", tier = 2, price = 80, value = 6.7, root = "Quak" },
	{ id = "toaster", tier = 2, price = 100, value = 8.3, root = "Toast" },
	{ id = "brush", tier = 2, price = 120, value = 10, root = "Schrubb" },
	{ id = "goose", tier = 3, price = 400, value = 20, root = "Gans" },
	{ id = "pizza", tier = 3, price = 500, value = 25, root = "Pizz" },
	{ id = "cactus", tier = 3, price = 600, value = 30, root = "Pieks" },
	{ id = "trumpet", tier = 4, price = 2500, value = 71, root = "Tröt" },
	{ id = "fridge", tier = 4, price = 3000, value = 86, root = "Kühl" },
	{ id = "discoball", tier = 5, price = 12000, value = 200, root = "Disko" },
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

-- Mixer in der Kartenmitte
Config.Mixer = {
	X = 0,
	Z = 0,
	MaxDistance = 32, -- so nah muss man am Mixer sein
	Duration = 3, -- Sekunden Spannung bis zur Enthuellung
	Cooldown = 4.5, -- Sekunden bis man wieder mixen kann
	Cost = 0, -- Mixen selbst kostet nichts (nur die Zutaten)
}

-- Wesen
Config.Creature = {
	IncomeFactor = 0.1, -- Muenzen pro Sekunde = (valueA + valueB) * IncomeFactor * Boni
	SellSeconds = 60, -- Verkaufspreis = so viele Sekunden Einnahmen
	SellMinimum = 5,
	BodyScale = 1.25,
	HeadScale = 0.75,
	SellDistance = 14,
}

-- Seltenheiten. weight = Grundgewicht, luck = wie stark bessere Zutaten diese Stufe foerdern.
Config.Rarities = {
	{ id = "Normal", weight = 600, luck = 0, multiplier = 1, color = { 200, 200, 210 } },
	{ id = "Sus", weight = 220, luck = 0.5, multiplier = 1.5, color = { 255, 90, 110 } },
	{ id = "Cooked", weight = 100, luck = 1, multiplier = 2.5, color = { 255, 150, 40 } },
	{ id = "Goofy", weight = 50, luck = 1.5, multiplier = 4, color = { 90, 230, 90 } },
	{ id = "Sigma", weight = 25, luck = 2, multiplier = 8, color = { 90, 140, 255 } },
	{ id = "OHIO", weight = 5, luck = 2, multiplier = 25, color = { 255, 215, 0 } },
}
Config.AnnounceRarity = "OHIO" -- diese Seltenheit wird dem ganzen Server verkuendet

-- Mutationen: chance = Wahrscheinlichkeit, dass ueberhaupt eine kommt
Config.Mutations = {
	Chance = 0.04,
	List = {
		{ id = "Gold", weight = 40, multiplier = 2, scale = 1 },
		{ id = "Rainbow", weight = 15, multiplier = 3, scale = 1 },
		{ id = "Giant", weight = 25, multiplier = 1.5, scale = 1.6 },
		{ id = "Tiny", weight = 20, multiplier = 1.2, scale = 0.6 },
	},
}

Config.Economy = {
	IncomeTick = 1, -- alle x Sekunden werden Einnahmen gutgeschrieben
	RebirthBonus = 0.5, -- +50 % Einnahmen pro Rebirth (Etappe e)
}

-- Speichern
Config.Save = {
	StoreName = "PlayerData_v1",
	KeyPrefix = "u_",
	AutosaveInterval = 60, -- Sekunden
	LockTimeout = 300, -- nach so vielen Sekunden ohne Erneuerung gilt ein Lock als verwaist
	LoadAttempts = 6,
	SaveAttempts = 4,
}

-- Klauen
Config.Steal = {
	StartDistance = 11, -- so nah muss der Dieb am Wesen sein
	PromptHold = 1.2, -- Sekunden gedrueckt halten
	CarrySpeed = 9, -- Laufgeschwindigkeit beim Tragen (normal 16)
	NormalSpeed = 16,
	Cooldown = 8, -- Sekunden zwischen zwei Klau-Versuchen
	MaxCarryTime = 75, -- danach faellt das Wesen automatisch zurueck
	SqueakRange = 26, -- so nah muss der Besitzer am Dieb sein
	SqueakCooldown = 1.2,
	StunTime = 2, -- so lange steht der Dieb nach der Quietsche-Gurke still
	NewbieProtection = 300, -- Sekunden Spielzeit, in denen man nicht beklaut werden kann
}

-- Basis-Schutzschild
Config.Shield = {
	Duration = 60,
	Cooldown = 180, -- Wartezeit nach Ende des Schilds
}

-- Taegliche Belohnung (Tag 1..7, danach wieder Tag 1)
Config.Daily = {
	Rewards = { 100, 250, 500, 800, 1200, 1800, 3000 },
	Cooldown = 20 * 3600, -- frueheste naechste Abholung
	StreakReset = 48 * 3600, -- wer laenger weg ist, faengt wieder bei Tag 1 an
}

-- Offline-Einnahmen
Config.Offline = {
	MaxSeconds = 8 * 3600, -- hoechstens 8 Stunden
	Factor = 0.5, -- offline verdient man die Haelfte
	MinSeconds = 60, -- unter einer Minute gibt es nichts
}

-- Sammelbuch-Belohnungen
Config.Book = {
	Milestones = {
		{ count = 10, coins = 500 },
		{ count = 25, coins = 5000 },
		{ count = 50, coins = 50000 },
		{ count = 66, coins = 250000 },
	},
	PageSize = 12,
}

-- Server-Events
Config.Events = {
	Interval = 300, -- alle 5 Minuten
	Duration = 60,
	List = { "PickleRain", "Giant", "MoonGravity", "DoubleCoins" },
	MoonGravityFactor = 0.3,
	GiantScale = 2,
	PickleRainMax = 25, -- hoechstens so viele Gurken gleichzeitig
	PickleRainInterval = 0.6,
	PickleRewardSeconds = 5, -- eine Gurke = so viele Sekunden Einnahmen
	PickleRewardMin = 10,
}

-- Bestenliste
Config.Leaderboard = {
	StoreName = "TotalEarned_v1",
	RefreshInterval = 120,
	Size = 10,
}

-- Shop: Stellplaetze mit Muenzen kaufen (Preis fuer den 1., 2., 3. ... gekauften Platz)
Config.SlotPrices = { 500, 1500, 4500, 13500, 40500, 121500 }

-- Rebirth: alles zuruecksetzen (Sammelbuch bleibt), dafuer dauerhaft +50 % Einnahmen
Config.Rebirth = {
	BaseCost = 250000,
	CostGrowth = 4, -- jeder Rebirth kostet 4x so viel wie der vorige
}

-- Gamepaesse (feste Preise in Robux, im Creator Dashboard anlegen). 0 = noch nicht eingerichtet,
-- dann wird der Pass im Shop nicht angezeigt. IDs hier eintragen (siehe README).
-- Wichtig: Muenzen kann man NICHT fuer Robux kaufen, und nichts davon ist Zufall.
Config.Gamepasses = {
	VIP = 0, -- goldenes VIP-Schild und Glitzer (nur Optik)
	ExtraSlots = 0, -- +4 Stellplaetze
	DoubleCoins = 0, -- 2x Muenzen von Wesen
	Radio = 0, -- eigene Musik im Spiel hoeren
}

Config.Remote = {
	-- allgemeine Bremse gegen Spam: maximal so viele Anfragen pro Sekunde und Remote
	MaxRequestsPerSecond = 8,
}

table.freeze(Config)
return Config
