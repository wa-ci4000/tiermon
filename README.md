# Tiermon

Ein Sammelspiel im Stil klassischer Monster-Sammel-Rollenspiele: Statt Fantasiewesen fängst du **echte Tiere**, die in den jeweiligen Ländern heimisch sind.

- **Kontinent:** Europa (Start mit Europa, weitere Kontinente können später ergänzt werden)
- **Region:** Die Karte ist im Stil der Kanto-Region aufgebaut. Jede Stadt entspricht einem Land.
- **Regel:** Ein Tier kann nur in den Ländern begegnen, in denen es laut `assets/data/animals.json` heimisch ist. Elche gibt es in Schweden, Oktopusse in Portugal.

## Steuerung

| Element | Funktion |
|---|---|
| Steuerkreuz (unten links) | Laufen |
| A-Taste (unten rechts) | Mit Wasser: angeln. Sonst nichts. |
| Gebäude-Tür (anlaufen) | Links: Tierklinik (heilt). Rechts: Fangladen (Netze kaufen). |
| Hohes Gras | Zufällige Begegnungen mit heimischen Land- und Lufttieren |
| Menü (oben rechts) | Team, Tierdex, Speichern |

**Kampf:** Angriff, Netz, Großnetz oder Flucht. Typ-Vorteile: Wasser schlägt Land, Land schlägt Luft, Luft schlägt Wasser.

## Projektstruktur

```
assets/data/animals.json     Alle Tiere mit Werten und Heimatländern (Quelle der Wahrheit)
assets/data/countries.json   Alle Länder mit Koordinaten (Städte der Karte)
lib/data/                    Datenmodelle und Laden der JSON-Dateien
lib/game/world.dart          Erzeugung der Europakarte, Städte und Routen
lib/game/rules.dart          Kampfregeln, Fangchance, Begegnungslogik
lib/game/player_state.dart   Spielstand und Speichern
lib/screens/                 Overworld, Kampf, Team, Tierdex
test/                        Tests (u. a. Heimatland-Regel, Datenintegrität)
scripts/bootstrap.sh         Erzeugt android/ und ios/, falls sie fehlen
.github/workflows/           CI für APK, AAB und Xcode-Projekt
```

## Builds über GitHub Actions

Die Workflows laufen bei jedem Push auf `main`, bei Pull Requests, bei Tags `v*` und manuell (Actions → Run workflow).

| Workflow | Runner | Ergebnis (Artefakt) |
|---|---|---|
| `android.yml` | ubuntu-latest | `app-release.apk`, `app-release.aab` |
| `ios.yml` | macos-latest | `Tiermon-Xcode-Projekt.zip` (öffnbar in Xcode), `Tiermon-Runner.app.zip` |

Die Artefakte findest du unter **Actions → Lauf auswählen → Artifacts**.

Die Ordner `android/` und `ios/` werden im CI automatisch mit `flutter create` erzeugt, weil sie im Repo noch nicht enthalten sind. Lokal kannst du sie mit `flutter create --org com.waci3000 --platforms=android,ios .` erzeugen und committen.

### Hinweise zum Veröffentlichen

- **Android:** Die Builds sind mit dem Debug-Schlüssel signiert und eignen sich zum Testen. Für den Play Store brauchst du einen eigenen Upload-Keystore, den du als GitHub-Secret hinterlegst.
- **iOS:** Die Builds sind unsigniert. Zum Installieren auf einem Gerät oder für TestFlight/App Store brauchst du einen Apple-Developer-Account, Zertifikate und ein Provisioning-Profil.

## Tiere und Länder erweitern

1. Neues Land in `assets/data/countries.json` mit `code`, `name`, `lat` und `lon` eintragen.
2. Tiere in `assets/data/animals.json` mit `countries` (Liste der Ländercodes) eintragen.
3. `flutter test` ausführen. Der Test prüft, dass jedes Land mindestens fünf Tiere hat und alle Codes existieren.

## Hinweise

- Die Tierlisten sind ein erster Entwurf. Vor einer Veröffentlichung sollten die Heimatländer von einer zoologischen Quelle geprüft werden, z. B. Roter Liste der IUCN oder nationalen Artenlisten.
- Es werden keine Assets oder Namen aus bestehenden kommerziellen Spielen verwendet. Die Grafik ist selbst gezeichnet, Tiere werden als Emoji dargestellt.

## Noch offen (nächste Schritte)

- Gym-Anführer je Land und eine Hauptstory
- Pixelgrafiken statt Emoji-Tieren und einfacher Formen
- Mehr Länder (Liechtenstein, Luxemburg, Malta, Montenegro, Moldau, Kosovo, Nordmazedonien, Bosnien, Russland) und weitere Kontinente
