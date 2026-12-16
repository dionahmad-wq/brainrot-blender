--!strict
-- Zentrale Sprachdatei. Jeder Text im Spiel kommt von hier.
-- Neue Texte immer in BEIDEN Sprachen eintragen (der Test prueft das).
-- Platzhalter schreibt man so: "{name}".

local Lang = {}

export type LanguageCode = "en" | "de"

Lang.Default = "en" :: LanguageCode
Lang.Supported = { "en", "de" } :: { LanguageCode }

Lang.Strings = {
	en = {
		-- Allgemein
		["hud.coins"] = "Coins",
		["hud.backpack"] = "Backpack",
		["hud.empty"] = "Empty",
		["base.free"] = "Free base",
		["base.yours"] = "YOUR BASE",
		["base.owner"] = "{name}'s Base",

		-- Laufband
		["conveyor.title"] = "INGREDIENTS",
		["conveyor.buy"] = "Buy",
		["conveyor.bought"] = "+1 {item}!",

		-- Fehler / Hinweise
		["error.coins"] = "Not enough coins!",
		["error.full"] = "Backpack is full!",
		["error.far"] = "Get closer!",
		["error.gone"] = "Too slow!",
		["error.slow"] = "Slow down!",

		-- Zutaten
		["ing.pickle"] = "Pickle",
		["ing.sock"] = "Smelly Sock",
		["ing.banana"] = "Banana",
		["ing.duck"] = "Rubber Duck",
		["ing.toaster"] = "Toaster",
		["ing.brush"] = "Toilet Brush",
		["ing.goose"] = "Goose",
		["ing.pizza"] = "Pizza Slice",
		["ing.cactus"] = "Cactus",
		["ing.trumpet"] = "Trumpet",
		["ing.fridge"] = "Fridge",
		["ing.discoball"] = "Disco Ball",
	},
	de = {
		["hud.coins"] = "Münzen",
		["hud.backpack"] = "Rucksack",
		["hud.empty"] = "Leer",
		["base.free"] = "Freie Basis",
		["base.yours"] = "DEINE BASIS",
		["base.owner"] = "Basis von {name}",

		["conveyor.title"] = "ZUTATEN",
		["conveyor.buy"] = "Kaufen",
		["conveyor.bought"] = "+1 {item}!",

		["error.coins"] = "Zu wenig Münzen!",
		["error.full"] = "Rucksack ist voll!",
		["error.far"] = "Geh näher ran!",
		["error.gone"] = "Zu langsam!",
		["error.slow"] = "Nicht so schnell!",

		["ing.pickle"] = "Gurke",
		["ing.sock"] = "Stinkesocke",
		["ing.banana"] = "Banane",
		["ing.duck"] = "Gummiente",
		["ing.toaster"] = "Toaster",
		["ing.brush"] = "Klobürste",
		["ing.goose"] = "Gans",
		["ing.pizza"] = "Pizzastück",
		["ing.cactus"] = "Kaktus",
		["ing.trumpet"] = "Trompete",
		["ing.fridge"] = "Kühlschrank",
		["ing.discoball"] = "Discokugel",
	},
} :: { [string]: { [string]: string } }

-- Waehlt die Sprache aus einem Roblox-Sprachcode wie "de-de" oder "en-us".
function Lang.fromLocale(locale: string?): LanguageCode
	if locale and string.sub(string.lower(locale), 1, 2) == "de" then
		return "de"
	end
	return "en"
end

-- Text holen und Platzhalter ersetzen. Fehlt ein Text, kommt Englisch, sonst der Schluessel selbst.
function Lang.get(language: string, key: string, vars: { [string]: any }?): string
	local tableForLanguage = Lang.Strings[language] or Lang.Strings[Lang.Default]
	local text = tableForLanguage[key] or Lang.Strings[Lang.Default][key] or key
	if vars then
		text = string.gsub(text, "{(%w+)}", function(name: string): string
			local value = vars[name]
			if value == nil then
				return "{" .. name .. "}"
			end
			return tostring(value)
		end)
	end
	return text
end

return Lang
