# Projektregeln: Brainrot Blender

Roblox-Spiel, komplett als Code (Rojo + Luau). Der Besitzer arbeitet nur am iPad, ohne Roblox Studio.
Mit ihm wird auf Deutsch, einfach und ohne Fachchinesisch gesprochen.

## Technik
- Rojo-Projekt: `src/shared` -> ReplicatedStorage.Shared, `src/server` -> ServerScriptService.Server,
  `src/client` -> StarterPlayerScripts.Client.
- Jede Datei beginnt mit `--!strict`. Kommentare im Code auf Deutsch.
- **Alle Zahlen** (Preise, Chancen, Einnahmen, Zeiten) gehoeren in `src/shared/Config.luau`.
- **Alle Texte** gehoeren in `src/shared/Lang.luau`, immer in Englisch UND Deutsch.
- **Sound-/Asset-IDs** gehoeren in `src/shared/Assets.luau`. Niemals IDs erfinden: unbekannt -> "" und Eintrag in TODO.md.
- Gamepass-IDs kommen in die Config (Etappe e).
- Reine Logik (ohne Roblox-APIs) in eigene Module in `src/shared`, damit Lune sie testen kann
  (`tests/specs/*.spec.luau`). Module duerfen sich dort nur per `require(script.Parent.X)` laden.

## Sicherheit / Fairness
- Der Server entscheidet alles (Muenzen, Kaeufe, Mixen, Klauen). Jeder RemoteEvent-Handler laeuft ueber
  `Guard.connect` und prueft selbst: Typ, Entfernung, Abklingzeit, Besitz. Dem Client nie vertrauen.
- Remotes nur in `src/shared/Net.luau` anlegen.
- Kein Zufall gegen Robux. Muenzen sind nicht fuer Robux kaufbar. Kein Kaufdruck, keine Countdown-Tricks.
  Monetarisierung nur ueber feste Gamepaesse (VIP-Optik, +4 Stellplaetze, 2x Muenzen, Radio).
- Kindgerecht. Nur eigene Namen/Figuren, keine bekannten Brainrot-Figuren, keine Marken.
- Beim Klauen/Speichern darf nie ein Wesen verdoppelt werden oder verschwinden.

## Karte / Performance
- Karte komplett per Code. **Verboten:** PartOperation/Unions, EditableMesh, EditableImage,
  SurfaceAppearance, BaseWrap (die Publishing-API aktualisiert sie nicht).
- Wenige Parts, CastShadow aus bei Kleinkram, Effekte begrenzen (schwache Handys).
- UI zuerst fuers Handy: grosse Buttons, dicke Schrift (FredokaOne), UIScale nach Bildschirmgroesse.

## Aufbau (Server-Dienste)
PlayerDataService (Laden/Speichern, Session-Lock), BaseService (8 Basen), ConveyorService (Laufband),
CreatureService (Wesen, Einnahmen, Verkaufen, transfer), MixerService, StealService (Klauen, Quietsche-Gurke),
ShieldService, RewardService (Taeglich, Sammelbuch, Offline, Sprache, Tutorial), EventService,
LeaderboardService, ShopService (Plaetze, Rebirth), GamepassService.
Reine, getestete Logik in shared: Config, Lang, Creatures, Rewards, Shop, SessionLock, ConveyorMath,
BaseLayout, Format, RateLimiter, DataTemplate.

## Pruefen vor jedem Commit
```
stylua src tests
selene src
luau-lsp analyze --definitions=globalTypes.d.luau --sourcemap=sourcemap.json src   (siehe ci.yml)
lune run tests/run
rojo build default.project.json -o build/BrainrotBlender.rbxl
```
Werkzeug-Versionen stehen in `rokit.toml`. CI (`.github/workflows/ci.yml`) macht dasselbe.
Veroeffentlichen: `.github/workflows/publish.yml` (manuell), Open Cloud Assets API
`PATCH https://apis.roblox.com/assets/v1/assets/{placeId}`, Secrets `ROBLOX_API_KEY`, `PLACE_ID`.

## Arbeitsweise
- In Etappen, jede spielbar und einzeln committet. Nach jeder Etappe: Testliste (max. 8 Punkte) fuers iPad.
- Ehrlich sagen, was nicht getestet werden konnte. "Build gruen" heisst nicht "funktioniert im Spiel".
- Nie nach dem API-Key fragen und ihn nie in Code oder Chat schreiben.
