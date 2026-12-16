# Brainrot Blender (Arbeitstitel)

Ein Roblox-Spiel: Man kauft absurde Zutaten vom Laufband und wirft zwei davon in einen
riesigen Mixer. Heraus kommt ein völlig bescheuertes Wesen, das in der eigenen Basis
Münzen verdient. Andere Spieler können es klauen.

Das ganze Spiel steht als Code in diesem Repo. **Roblox Studio wird nicht gebraucht.**
GitHub baut die Spieldatei und lädt sie zu Roblox hoch.

---

## Stand

| Etappe | Inhalt | Status |
|---|---|---|
| a | Karte, 8 Basen, Münzen, Laufband, automatische Prüfung | ✅ fertig |
| b | Mixer und Wesen-Generator (66 Wesen) | ✅ fertig |
| c | Klauen, Quietsche-Gurke, Schild, Speichern | ✅ fertig |
| d | Menüs, Sammelbuch, Events, Sounds, Tutorial | ✅ fertig (Sounds = Platzhalter) |
| e | Shop, Rebirth, Gamepässe, Feinschliff, Balancing | ✅ fertig |

Offene Punkte, die du erledigen musst (z. B. Sound-IDs), stehen in [TODO.md](TODO.md).

---

## So kommt das Spiel auf Roblox (am iPad, einmalig einrichten)

Alles geht im Browser (Safari) und in der GitHub-App. Plane dafür etwa 15 Minuten ein.

### Schritt 1: Spiel bei Roblox anlegen

1. Öffne in Safari **create.roblox.com** und melde dich an.
2. Tippe auf **Creations** (Kreationen) und dann auf **Create Experience** bzw. **Erlebnis erstellen**.
3. Gib einen Namen ein, z. B. „Brainrot Blender“. Es entsteht ein leeres Spiel.

> ⚠️ Ehrlicher Hinweis: Die offizielle Roblox-Doku beschreibt das Anlegen nur über Studio.
> Ob der Knopf im Browser bei dir direkt ein Spiel anlegt, konnte ich nicht testen.
> Falls er nur „Studio öffnen“ anbietet, brauchst du **einmalig** einen PC oder Mac mit
> Roblox Studio (z. B. bei Freunden oder in der Schule): Neues Baseplate-Spiel öffnen,
> dann **File → Publish**. Danach läuft alles wieder nur übers iPad.

### Schritt 2: Place-ID herausfinden

1. Tippe im Creator Dashboard auf dein Spiel, dann links auf **Places** und auf den Place.
2. Schau in die Adresszeile. Dort steht z. B.
   `.../experiences/1111111/places/2222222/configure`
   - Die Zahl nach `experiences/` ist die **UNIVERSE_ID** (hier 1111111).
   - Die Zahl nach `places/` ist die **PLACE_ID** (hier 2222222).

### Schritt 3: API-Key erstellen

1. Öffne **create.roblox.com/dashboard/credentials** (Tab **API Keys**).
2. Tippe auf **Create API Key**. Gib ihm einen Namen, z. B. „GitHub Publish“.
3. Unter **Access Permissions**: wähle **universe**, dann dein Spiel, dann die
   Berechtigung **publish** (`universe:publish`).
4. Den Schalter **Restrict IP addresses** **aus** lassen (GitHub hat keine feste IP-Adresse).
5. Tippe auf **Save & Generate key** und kopiere den Key.
   **Schreib den Key nirgendwo anders hin, auch nicht in einen Chat.** Er kommt nur in GitHub.

Der Key muss zu deinem eigenen Konto gehören, nicht zu einer Gruppe. Gruppen-Keys
dürfen laut Roblox nicht veröffentlichen.

### Schritt 4: Secrets in GitHub eintragen

1. Öffne das Repo auf **github.com** in Safari (die GitHub-App kann keine Secrets anlegen).
2. **Settings → Secrets and variables → Actions → New repository secret**.
3. Lege diese drei Secrets an:
   - `ROBLOX_API_KEY`: der kopierte Key
   - `PLACE_ID`: die Zahl aus Schritt 2
   - `UNIVERSE_ID`: die andere Zahl aus Schritt 2. Die aktuelle Upload-API braucht sie
     eigentlich nicht, sie schadet aber nicht.

### Schritt 5: Hochladen

1. Im Repo auf **Actions** tippen und links **Publish to Roblox** wählen.
2. **Run workflow** → **Run workflow**.
3. Nach 1 bis 3 Minuten erscheint ein grüner Haken. In der Zusammenfassung steht der Spiel-Link.
4. Öffne die **Roblox-App** und starte dein Spiel. Solange es privat ist, kannst nur du
   (und Leute, die du einlädst) es spielen.

Ein roter Kreis bedeutet einen Fehler. Tippe auf den Lauf, dann siehst du die Meldung.
Häufige Ursachen:
- **401/403**: Der Key ist falsch oder hat nicht die Berechtigung `universe:publish` für dieses Spiel.
- **404**: Die PLACE_ID stimmt nicht.

---

## Gamepässe einrichten (optional)

Das Spiel macht ohne Kauf voll Spaß. Gamepässe sind nur Extras mit festem Preis:
**VIP-Look**, **+4 Stellplätze**, **2x Münzen**, **Radio**. Münzen kann man nie für Robux kaufen.

1. Creator Dashboard → dein Spiel → **Monetization** → **Passes** → **Create a Pass**.
   Name, Bild und Preis festlegen, dann **For Sale** einschalten.
2. Die **Pass-ID** steht in der Adresszeile der Pass-Seite (eine lange Zahl).
3. Auf github.com die Datei `src/shared/Config.luau` öffnen, auf den Stift tippen und bei
   `Config.Gamepasses` die Zahl eintragen, z. B. `VIP = 123456789,`.
4. Speichern (**Commit changes**), dann unter Actions **Publish to Roblox** starten.

Ein Pass mit `0` wird im Shop einfach nicht angezeigt.

## Was passiert bei jedem Push?

Die Action **CI** prüft automatisch:

1. **StyLua**: Ist der Code einheitlich formatiert?
2. **Selene**: Gibt es typische Fehler im Code?
3. **Lune-Tests**: Stimmt die Spiellogik (Preise, Namen, Layout, Bremsen gegen Spam …)?
4. **Rojo**: Lässt sich die Spieldatei `BrainrotBlender.rbxl` bauen?

Die fertige Datei kannst du unter **Actions → Lauf → Artifacts** herunterladen.
Wichtig: Ein grüner Haken heißt nur, dass Code und Logik in Ordnung sind. **Ob das Spiel sich
gut anfühlt, sieht man nur beim Spielen in der Roblox-App.**

---

## Aufbau des Codes

```
src/
  shared/   Code für Server und Client: Config (alle Zahlen), Lang (alle Texte),
            reine Logik (testbar), Baupläne der Zutaten
  server/   Server: baut die Karte, verteilt Basen, Laufband, Münzen. Entscheidet alles.
  client/   Anzeige: Münzen, Rucksack, Laufband-Animation, Schilder, Effekte
tests/      Tests für die Spiellogik (laufen mit Lune, ohne Roblox)
```

- **Zahlen ändern** (Preise, Chancen, Zeiten): `src/shared/Config.luau`
- **Texte ändern** (Englisch und Deutsch): `src/shared/Lang.luau`
- **Sounds und Radio-Songs eintragen**: `src/shared/Assets.luau` (siehe TODO.md)
- **Gamepass-IDs eintragen**: `src/shared/Config.luau` → `Config.Gamepasses`

## So funktioniert das Spiel (Kurzfassung)

1. Zutaten vom Laufband kaufen (Münzen).
2. Zwei verschiedene Zutaten antippen, zum Mixer laufen, **MIXEN!**.
3. Das Wesen zieht in deine Basis und verdient Münzen pro Sekunde (auch offline, max. 8 h, halber Wert).
4. Fremde Wesen gedrückt halten = klauen und langsam heimtragen. Der Besitzer kann mit der
   **Quietsche-Gurke** stoppen. Schutz: **Schild** (60 s) und Neulings-Schutz (erste 5 Minuten).
5. Shop: mehr Stellplätze, **Rebirth** (alles neu, Sammelbuch bleibt, dauerhaft +50 % Münzen).
6. Sammelbuch mit 66 Wesen und Belohnungen, tägliche Belohnung, alle 5 Minuten ein Event.

Am iPad kannst du Dateien direkt auf github.com bearbeiten (Stift-Symbol). Nach dem
Speichern läuft die Prüfung automatisch.
