--!strict
-- Reine Logik der Wesen (ohne Roblox-APIs, darum mit Lune testbar):
-- welche 66 Wesen es gibt, wie sie heissen, Seltenheit, Mutation, Einnahmen.
local Config = require(script.Parent.Config)

export type Kind = {
	key: string, -- z. B. "toaster+goose"
	body: string, -- Zutat A (Koerper)
	head: string, -- Zutat B (Kopf und Extras)
	name: string,
	index: number, -- Nummer im Sammelbuch (1..66)
}

export type Rarity = { id: string, weight: number, luck: number, multiplier: number, color: { number } }
export type Mutation = { id: string, weight: number, multiplier: number, scale: number }

local Creatures = {}

-- Endungen fuer die zwei Namensteile. Reihenfolge ist Absicht (Toaster + Gans = "Toasterino Gansolini").
local FIRST_ENDINGS = { "ini", "ello", "otto", "ucci", "ilio", "ino", "erino", "etto" }
local SECOND_ENDINGS = { "olini", "ussi", "adoro", "inator", "oni", "ella", "issimo", "ardo" }

local VOWELS = { a = true, e = true, i = true, o = true, u = true }

local function join(root: string, ending: string): string
	-- "Disko" + "olini" -> "Diskolini" (kein doppelter Vokal)
	local last = string.lower(string.sub(root, -1))
	local first = string.sub(ending, 1, 1)
	if VOWELS[last] and VOWELS[first] then
		return string.sub(root, 1, -2) .. ending
	end
	return root .. ending
end

-- Schluessel ist immer sortiert: niedrigere Zutat zuerst (= Koerper).
function Creatures.key(a: string, b: string): string?
	local ia = Config.getIngredientIndex(a)
	local ib = Config.getIngredientIndex(b)
	if not ia or not ib or ia == ib then
		return nil
	end
	if ia < ib then
		return a .. "+" .. b
	end
	return b .. "+" .. a
end

local kinds: { Kind } = {}
local byKey: { [string]: Kind } = {}

for ia = 1, #Config.Ingredients do
	for ib = ia + 1, #Config.Ingredients do
		local a = Config.Ingredients[ia]
		local b = Config.Ingredients[ib]
		local first = FIRST_ENDINGS[(ia * 3 + ib) % #FIRST_ENDINGS + 1]
		local second = SECOND_ENDINGS[(ia + ib * 5) % #SECOND_ENDINGS + 1]
		local kind: Kind = {
			key = a.id .. "+" .. b.id,
			body = a.id,
			head = b.id,
			name = join(a.root, first) .. " " .. join(b.root, second),
			index = #kinds + 1,
		}
		table.insert(kinds, kind)
		byKey[kind.key] = kind
	end
end

Creatures.Kinds = kinds

function Creatures.getKind(key: string): Kind?
	return byKey[key]
end

function Creatures.count(): number
	return #kinds
end

-- Seltenheit -------------------------------------------------------------

function Creatures.getRarity(id: string): (Rarity?, number?)
	for index, rarity in Config.Rarities do
		if rarity.id == id then
			return rarity, index
		end
	end
	return nil, nil
end

-- Gewichte je nach Zutaten: bessere Zutaten = etwas bessere Chancen
function Creatures.rarityWeights(bodyId: string, headId: string): { number }
	local a = Config.getIngredient(bodyId)
	local b = Config.getIngredient(headId)
	local tierSum = (if a then a.tier else 1) + (if b then b.tier else 1)
	local boost = math.clamp((tierSum - 2) / 8, 0, 1)
	local weights = {}
	for index, rarity in Config.Rarities do
		weights[index] = rarity.weight * (1 + boost * rarity.luck)
	end
	return weights
end

-- Wahrscheinlichkeit (0..1) fuer jede Seltenheit, z. B. fuer die Anzeige im Spiel
function Creatures.rarityChances(bodyId: string, headId: string): { number }
	local weights = Creatures.rarityWeights(bodyId, headId)
	local total = 0
	for _, w in weights do
		total += w
	end
	local chances = {}
	for index, w in weights do
		chances[index] = w / total
	end
	return chances
end

local function pick(weights: { number }, roll: number): number
	local total = 0
	for _, w in weights do
		total += w
	end
	local target = math.clamp(roll, 0, 0.999999) * total
	local sum = 0
	for index, w in weights do
		sum += w
		if target < sum then
			return index
		end
	end
	return #weights
end

function Creatures.rollRarity(bodyId: string, headId: string, roll: number): string
	local index = pick(Creatures.rarityWeights(bodyId, headId), roll)
	return Config.Rarities[index].id
end

-- Mutation ---------------------------------------------------------------

function Creatures.getMutation(id: string?): Mutation?
	if not id then
		return nil
	end
	for _, mutation in Config.Mutations.List do
		if mutation.id == id then
			return mutation
		end
	end
	return nil
end

-- rollChance entscheidet OB, rollWhich WELCHE Mutation
function Creatures.rollMutation(rollChance: number, rollWhich: number): string?
	if rollChance >= Config.Mutations.Chance then
		return nil
	end
	local weights = {}
	for index, mutation in Config.Mutations.List do
		weights[index] = mutation.weight
	end
	return Config.Mutations.List[pick(weights, rollWhich)].id
end

-- Einnahmen ----------------------------------------------------------------

-- Muenzen pro Sekunde eines Wesens
function Creatures.income(kindKey: string, rarityId: string, mutationId: string?, rebirths: number?): number
	local kind = byKey[kindKey]
	if not kind then
		return 0
	end
	local a = Config.getIngredient(kind.body)
	local b = Config.getIngredient(kind.head)
	if not a or not b then
		return 0
	end
	local rarity = Creatures.getRarity(rarityId)
	local mutation = Creatures.getMutation(mutationId)
	local value = (a.value + b.value) * Config.Creature.IncomeFactor
	value *= if rarity then rarity.multiplier else 1
	value *= if mutation then mutation.multiplier else 1
	value *= 1 + (rebirths or 0) * Config.Economy.RebirthBonus
	return value
end

function Creatures.sellValue(kindKey: string, rarityId: string, mutationId: string?): number
	local perSecond = Creatures.income(kindKey, rarityId, mutationId, 0)
	return math.max(Config.Creature.SellMinimum, math.floor(perSecond * Config.Creature.SellSeconds))
end

-- Stellplaetze -------------------------------------------------------------

function Creatures.slotCount(slotsBought: number, hasSlotPass: boolean): number
	local count = Config.Base.SlotsStart + math.clamp(slotsBought, 0, Config.Base.SlotsMax - Config.Base.SlotsStart)
	if hasSlotPass then
		count += Config.Base.SlotsGamepassBonus
	end
	return count
end

-- Repariert Stellplaetze nach dem Laden: doppelte oder ungueltige Plaetze bekommen einen freien Platz,
-- wenn keiner frei ist, slot = nil (das Wesen bleibt im Spielstand und kommt zurueck, sobald Platz ist).
function Creatures.sanitizeSlots(creatures: { [string]: any }, slotCount: number)
	local used: { [number]: boolean } = {}
	local homeless = {}
	-- Schluessel sortieren, damit das Ergebnis immer gleich ist
	local uids = {}
	for uid in creatures do
		table.insert(uids, uid)
	end
	table.sort(uids)
	for _, uid in uids do
		local record = creatures[uid]
		local slot = record.slot
		if type(slot) == "number" and slot >= 1 and slot <= slotCount and slot % 1 == 0 and not used[slot] then
			used[slot] = true
		else
			record.slot = nil
			table.insert(homeless, record)
		end
	end
	local nextSlot = 1
	for _, record in homeless do
		while nextSlot <= slotCount and used[nextSlot] do
			nextSlot += 1
		end
		if nextSlot <= slotCount then
			record.slot = nextSlot
			used[nextSlot] = true
		end
	end
end

-- Erster freier Platz (1..slotCount) oder nil. `creatures` ist die Tabelle aus dem Spielstand.
function Creatures.freeSlot(creatures: { [string]: any }, slotCount: number): number?
	local used: { [number]: boolean } = {}
	for _, record in creatures do
		if record.slot then
			used[record.slot] = true
		end
	end
	for slot = 1, slotCount do
		if not used[slot] then
			return slot
		end
	end
	return nil
end

return Creatures
