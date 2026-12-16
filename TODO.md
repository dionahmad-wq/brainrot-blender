# TODO (Dinge, die ich als Code nicht selbst erledigen kann)

## Sounds (Platzhalter)
Alle Sound-IDs in `src/shared/Assets.luau` sind leer, weil ich IDs nicht prüfen kann und keine
erfinden darf. Ohne ID spielt das Spiel einfach keinen Ton ab, es geht nichts kaputt.

So findest du freie Sounds am iPad:
1. Öffne in Safari **create.roblox.com/store/audio** (Creator Store, Kategorie Audio).
2. Suche z. B. „pop“, „coin“, „error buzz“, „whoosh“.
3. Achte darauf, dass der Sound frei nutzbar ist. Laut Roblox-Doku sind die Audios im Creator
   Store „free-to-use“. Nimm am besten welche, die von **Roblox** selbst hochgeladen wurden.
4. Öffne den Sound. In der Adresszeile steht eine Zahl, z. B. `.../store/asset/123456789/...`
5. Trage sie in `src/shared/Assets.luau` ein: `Plop = "rbxassetid://123456789",`

| Name | Wofür | Status |
|---|---|---|
| Plop | Zutat gekauft | offen |
| Coin | Münzen bekommen | offen |
| Error | Fehler-Meldung | offen |
| Whoosh | Etwas fliegt, Enthüllung, Durchsage | offen |
| Alarm | Dein Wesen wird geklaut | offen |
| Squeak | Quietsche-Gurke bonkt den Dieb | offen |
| Click | Knopf gedrückt (noch nicht benutzt) | offen |
| Event | Event startet (noch nicht benutzt) | offen |

## Einmalig einrichten
- [ ] Spiel auf create.roblox.com anlegen (siehe README, Schritt 1)
- [ ] API-Key mit `universe:publish` erstellen (README, Schritt 3)
- [ ] GitHub Secrets `ROBLOX_API_KEY`, `PLACE_ID` (und optional `UNIVERSE_ID`) eintragen
- [ ] Servergröße auf **8 Spieler** stellen: Creator Dashboard → dein Spiel → **Places** →
      Place antippen → **Configure** / **Access** → Max. Spieler = 8.
      (Das Spiel hat genau 8 Basen. Ein 9. Spieler hätte keine Basis.)

## Radio-Songs (Platzhalter)
`Assets.Music` in `src/shared/Assets.luau` ist leer. Freie Musik findest du im Creator Store
(create.roblox.com/store/audio, Filter „Music“). Eintrag z. B.:
`{ name = "Chill Beat", id = "rbxassetid://123456789" },`

## Vor dem Veröffentlichen für alle
- [ ] Gamepässe anlegen und IDs in `Config.Gamepasses` eintragen (README, Abschnitt Gamepässe)
- [ ] Spiel-Icon und Thumbnails hochladen (Ideen in MARKETING.md)
- [ ] Fragebogen zur Altersfreigabe (Maturity & Compliance) im Creator Dashboard ausfüllen
- [ ] Spiel auf **Public** stellen
