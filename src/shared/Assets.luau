--!strict
-- Sound-IDs. Leerer Text = Platzhalter (es wird dann einfach nichts abgespielt).
-- Ich habe keine IDs erfunden. Bitte nur Sounds eintragen, die im Creator Store als frei
-- nutzbar markiert sind, siehe TODO.md.
local Assets = {}

Assets.Sounds = {
	Plop = "", -- Kaufen / Aufheben
	Coin = "", -- Muenzen bekommen
	Error = "", -- Fehler
	Whoosh = "", -- Etwas fliegt
	Alarm = "", -- Dein Wesen wird geklaut
	Squeak = "", -- Quietsche-Gurke
	Click = "", -- Knopf gedrueckt
	Event = "", -- Event startet
} :: { [string]: string }

-- Radio (Gamepass): Songs, die im Creator Store als frei nutzbar markiert sind.
-- Format: { name = "Songname", id = "rbxassetid://DEINE_ZAHL" }. Leer = Radio zeigt "Noch keine Songs".
Assets.Music = {} :: { { name: string, id: string } }

return Assets
