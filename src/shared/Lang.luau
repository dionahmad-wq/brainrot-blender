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

		-- Mixer
		["mixer.mix"] = "MIX!",
		["mixer.goTo"] = "Go to the mixer!",
		["mixer.pick2"] = "Tap 2 ingredients",
		["mixer.pick1"] = "Tap 1 more",
		["mixer.mixing"] = "Mixing...",
		["reveal.perSecond"] = "+{amount}/s",
		["reveal.ok"] = "NICE!",
		["reveal.new"] = "NEW!",
		["announce.rare"] = "{player} mixed an OHIO creature: {name}!",

		-- Wesen
		["creature.sell"] = "Sell",
		["creature.sold"] = "Sold for {amount} coins!",
		["creature.placed"] = "{name} moved into your base!",

		-- Seltenheiten und Mutationen
		["rarity.Normal"] = "Normal",
		["rarity.Sus"] = "Sus",
		["rarity.Cooked"] = "Cooked",
		["rarity.Goofy"] = "Goofy",
		["rarity.Sigma"] = "Sigma",
		["rarity.OHIO"] = "OHIO",
		["mutation.Gold"] = "Gold",
		["mutation.Rainbow"] = "Rainbow",
		["mutation.Giant"] = "Giant",
		["mutation.Tiny"] = "Tiny",

		["error.same"] = "Pick 2 different ones!",
		["error.missing"] = "You don't have that!",
		["error.baseFull"] = "Base is full! Sell a creature.",
		["error.mixerFar"] = "Go to the mixer!",
		["error.mixing"] = "The mixer is still busy!",
		["error.noBase"] = "You have no base!",

		-- Speichern
		["save.locked"] = "Your save is still open on another server. Please rejoin in a minute.",
		["save.offline"] = "Saving is not available right now. Progress will NOT be saved!",

		-- Klauen und Schild
		["creature.steal"] = "Steal",
		["steal.ownerStart"] = "{other} is stealing your {name}!",
		["steal.ownerDone"] = "{other} stole your {name}!",
		["steal.ownerSaved"] = "You saved {name}!",
		["steal.thiefStart"] = "Bring it to your base!",
		["steal.thiefDone"] = "You stole {name}!",
		["steal.thiefSqueaked"] = "SQUEAK! You dropped it!",
		["steal.failed"] = "{name} ran back home!",
		["steal.squeak"] = "SQUEAK!",
		["hud.shield"] = "SHIELD",
		["hud.protected"] = "Newbie shield {time}",
		["shield.on"] = "Shield is up for 60 seconds!",
		["error.protected"] = "This player is still new and protected!",
		["error.shield"] = "This base has a shield!",
		["error.shieldCooldown"] = "Shield is recharging!",
		["error.saveOff"] = "Stealing is off right now!",

		-- Menues
		["menu.book"] = "Book",
		["menu.daily"] = "Daily",
		["menu.shop"] = "Shop",
		["menu.settings"] = "Settings",
		["book.title"] = "Creature Book",
		["book.progress"] = "{count} / {total} found",
		["book.unknown"] = "???",
		["book.claim"] = "Claim",
		["book.claimed"] = "Book reward: +{amount} coins!",
		["book.goal"] = "{count} found",
		["daily.title"] = "Daily Reward",
		["daily.day"] = "Day {day}",
		["daily.claim"] = "Claim!",
		["daily.wait"] = "Come back in {time}",
		["daily.claimed"] = "Daily reward: +{amount} coins!",
		["offline.earned"] = "While you were away: +{amount} coins!",
		["settings.title"] = "Settings",
		["settings.language"] = "Language",
		["board.title"] = "TOP EARNERS",

		-- Events
		["event.PickleRain"] = "PICKLE RAIN! Catch the pickles!",
		["event.Giant"] = "EVERYTHING IS HUGE!",
		["event.MoonGravity"] = "MOON GRAVITY! Jump!",
		["event.DoubleCoins"] = "DOUBLE COINS for 60 seconds!",
		["event.short.PickleRain"] = "Pickle Rain",
		["event.short.Giant"] = "Huge!",
		["event.short.MoonGravity"] = "Moon Gravity",
		["event.short.DoubleCoins"] = "2x Coins",
		["event.next"] = "Next event {time}",

		-- Tutorial (max. 5 Woerter)
		["tut.pick"] = "Tap 2 ingredients!",
		["tut.walk"] = "Walk to the mixer!",
		["tut.mix"] = "Tap MIX!",
		["tut.earn"] = "It earns coins!",
		["tut.buy"] = "Buy more ingredients here!",

		-- Shop
		["shop.title"] = "Shop",
		["shop.slots"] = "Slots: {count}",
		["shop.buySlot"] = "+1 Slot  ${price}",
		["shop.slotsMax"] = "All slots bought!",
		["shop.slotBought"] = "New slot!",
		["shop.rebirth"] = "Rebirth",
		["shop.rebirthInfo"] = "Start over, keep your book. Coins forever: x{now} -> x{next}",
		["shop.rebirthButton"] = "Rebirth  ${price}",
		["shop.rebirthConfirm"] = "Sure? Tap again!",
		["shop.rebirthDone"] = "REBIRTH! Coins now x{multi}",
		["shop.passes"] = "Game Passes",
		["shop.noPasses"] = "No game passes yet.",
		["shop.owned"] = "Owned",
		["pass.VIP"] = "VIP Look",
		["pass.ExtraSlots"] = "+4 Slots",
		["pass.DoubleCoins"] = "2x Coins",
		["pass.Radio"] = "Radio",
		["radio.title"] = "Radio",
		["radio.empty"] = "No songs added yet.",
		["radio.stop"] = "Stop",
		["error.rebirthBusy"] = "Not while someone steals from you!",
		["hud.perSecond"] = "+{amount}/s",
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

		["mixer.mix"] = "MIXEN!",
		["mixer.goTo"] = "Geh zum Mixer!",
		["mixer.pick2"] = "Tippe 2 Zutaten an",
		["mixer.pick1"] = "Noch 1 antippen",
		["mixer.mixing"] = "Mixt...",
		["reveal.perSecond"] = "+{amount}/s",
		["reveal.ok"] = "NICE!",
		["reveal.new"] = "NEU!",
		["announce.rare"] = "{player} hat ein OHIO-Wesen gemixt: {name}!",

		["creature.sell"] = "Verkaufen",
		["creature.sold"] = "Für {amount} Münzen verkauft!",
		["creature.placed"] = "{name} wohnt jetzt in deiner Basis!",

		["rarity.Normal"] = "Normal",
		["rarity.Sus"] = "Sus",
		["rarity.Cooked"] = "Cooked",
		["rarity.Goofy"] = "Goofy",
		["rarity.Sigma"] = "Sigma",
		["rarity.OHIO"] = "OHIO",
		["mutation.Gold"] = "Gold",
		["mutation.Rainbow"] = "Regenbogen",
		["mutation.Giant"] = "Riesig",
		["mutation.Tiny"] = "Winzig",

		["error.same"] = "Nimm 2 verschiedene!",
		["error.missing"] = "Das hast du nicht!",
		["error.baseFull"] = "Basis ist voll! Verkauf ein Wesen.",
		["error.mixerFar"] = "Geh zum Mixer!",
		["error.mixing"] = "Der Mixer ist noch beschäftigt!",
		["error.noBase"] = "Du hast keine Basis!",

		["save.locked"] = "Dein Spielstand ist noch auf einem anderen Server offen. Bitte gleich nochmal beitreten.",
		["save.offline"] = "Speichern geht gerade nicht. Dein Fortschritt wird NICHT gespeichert!",

		["creature.steal"] = "Klauen",
		["steal.ownerStart"] = "{other} klaut dein {name}!",
		["steal.ownerDone"] = "{other} hat dein {name} geklaut!",
		["steal.ownerSaved"] = "Du hast {name} gerettet!",
		["steal.thiefStart"] = "Bring es in deine Basis!",
		["steal.thiefDone"] = "Du hast {name} geklaut!",
		["steal.thiefSqueaked"] = "QUIETSCH! Fallen gelassen!",
		["steal.failed"] = "{name} ist nach Hause gerannt!",
		["steal.squeak"] = "QUIETSCH!",
		["hud.shield"] = "SCHILD",
		["hud.protected"] = "Neulings-Schutz {time}",
		["shield.on"] = "Schild ist 60 Sekunden an!",
		["error.protected"] = "Dieser Spieler ist neu und geschützt!",
		["error.shield"] = "Diese Basis hat ein Schild!",
		["error.shieldCooldown"] = "Schild lädt noch!",
		["error.saveOff"] = "Klauen geht gerade nicht!",

		["menu.book"] = "Buch",
		["menu.daily"] = "Täglich",
		["menu.shop"] = "Shop",
		["menu.settings"] = "Optionen",
		["book.title"] = "Sammelbuch",
		["book.progress"] = "{count} / {total} gefunden",
		["book.unknown"] = "???",
		["book.claim"] = "Abholen",
		["book.claimed"] = "Sammelbuch-Belohnung: +{amount} Münzen!",
		["book.goal"] = "{count} gefunden",
		["daily.title"] = "Tägliche Belohnung",
		["daily.day"] = "Tag {day}",
		["daily.claim"] = "Abholen!",
		["daily.wait"] = "Komm wieder in {time}",
		["daily.claimed"] = "Tägliche Belohnung: +{amount} Münzen!",
		["offline.earned"] = "Während du weg warst: +{amount} Münzen!",
		["settings.title"] = "Optionen",
		["settings.language"] = "Sprache",
		["board.title"] = "TOP-VERDIENER",

		["event.PickleRain"] = "GURKENREGEN! Fang die Gurken!",
		["event.Giant"] = "ALLES IST RIESIG!",
		["event.MoonGravity"] = "MOND-SCHWERKRAFT! Spring!",
		["event.DoubleCoins"] = "DOPPELTE MÜNZEN für 60 Sekunden!",
		["event.short.PickleRain"] = "Gurkenregen",
		["event.short.Giant"] = "Riesig!",
		["event.short.MoonGravity"] = "Mond-Schwerkraft",
		["event.short.DoubleCoins"] = "2x Münzen",
		["event.next"] = "Nächstes Event {time}",

		["tut.pick"] = "Tippe 2 Zutaten an!",
		["tut.walk"] = "Lauf zum Mixer!",
		["tut.mix"] = "Tippe auf MIXEN!",
		["tut.earn"] = "Es verdient Münzen!",
		["tut.buy"] = "Hier gibt's mehr Zutaten!",

		["shop.title"] = "Shop",
		["shop.slots"] = "Stellplätze: {count}",
		["shop.buySlot"] = "+1 Platz  ${price}",
		["shop.slotsMax"] = "Alle Plätze gekauft!",
		["shop.slotBought"] = "Neuer Stellplatz!",
		["shop.rebirth"] = "Rebirth",
		["shop.rebirthInfo"] = "Neu anfangen, Sammelbuch bleibt. Münzen für immer: x{now} -> x{next}",
		["shop.rebirthButton"] = "Rebirth  ${price}",
		["shop.rebirthConfirm"] = "Sicher? Nochmal tippen!",
		["shop.rebirthDone"] = "REBIRTH! Münzen jetzt x{multi}",
		["shop.passes"] = "Gamepässe",
		["shop.noPasses"] = "Noch keine Gamepässe.",
		["shop.owned"] = "Gekauft",
		["pass.VIP"] = "VIP-Look",
		["pass.ExtraSlots"] = "+4 Plätze",
		["pass.DoubleCoins"] = "2x Münzen",
		["pass.Radio"] = "Radio",
		["radio.title"] = "Radio",
		["radio.empty"] = "Noch keine Songs eingetragen.",
		["radio.stop"] = "Stopp",
		["error.rebirthBusy"] = "Nicht, während dich jemand beklaut!",
		["hud.perSecond"] = "+{amount}/s",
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
