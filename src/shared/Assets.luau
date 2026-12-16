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

return Assets
