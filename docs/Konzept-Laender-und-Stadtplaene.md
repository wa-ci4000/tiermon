# Konzept: Länder, Stadtpläne und Forschungsstationen

Stand: Entwurf zur Abstimmung. Die Grundlage bleibt das Tile-System aus dem Kartenpaket (32 × 32 px) und die Draufsicht.

## 1. Ziel

Jedes Land wird eine eigene, weitläufige Spielkarte. Statt eines Punktes auf der Europakarte betritt man ein Land über ein Grenztor und erkundet dort eine Hauptstadt mit Stadtplan, Wald, Wiesen, Gebirge, Meer und Höhlen. Die Europakarte bleibt als Reisekarte bestehen: Sie verbindet die Länder über Grenzübergänge (Straße, Brücke, Tunnel).

## 2. Ebenen

| Ebene | Inhalt | Größe (ca.) |
|---|---|---|
| Europakarte | Länder als Knoten, Routen zwischen Grenzen | 300 × 180 Kacheln (wie bisher) |
| Land | Hauptstadt im Zentrum, Umland mit Natur, Grenztore | 150 × 100 Kacheln |
| Stadt | Stadtplan mit Blöcken, Straßen, Parks, Fluss, Gebäuden | Teil des Landes, ca. 80 × 60 Kacheln |
| Innenräume | Tierklinik, Post, Supermarkt, Forschungsstation, Zuhause | 10 – 14 × 8 – 12 Kacheln |

Ein Land hat genau eine Hauptstadt. Kleinere Orte im Umland sind Dörfer mit Bahnhof und einer Tierklinik.

## 3. Der Stadtplan

Die Stadt ist ein Raster aus **Blöcken** (8 × 8 Kacheln, getrennt durch 2 Kacheln breite Straßen). Das Raster ergibt die typische europäische Großstadt-Ansicht aus dem Vorbild, mit kleinen Abweichungen pro Land, damit nicht alles gleich aussieht.

Blocktypen (zufällig gewichtet, pro Land anders):

- **Wohnblock:** dicht bebaut mit Wohnhäusern. Die Häuser sind **Deko** und nicht betretbar. Zwischen den Häusern liegen kleine Höfe.
- **Gewerbeblock:** größere Gebäude, ebenfalls Deko.
- **Park:** Wiese, Bäume, Bänke, Brunnen. Begehbar.
- **Platz:** Pflaster mit Denkmal oder Brunnen. Hier liegen die Eingänge der Stadtgebäude.
- **Wasser:** Fluss oder Kanal mit Brücken (Brücken sind Wege).
- **Wahrzeichen-Block:** ein großes Landmark-Gebäude (siehe 5.) auf einem eigenen Platz.

**Begehbar und nicht begehbar:**
- Begehbare Gebäude haben einen Eingang auf dem Platz. Das sind nur die Dienstleistungsgebäude (Abschnitt 4).
- Alle übrigen Gebäude (Wohnhäuser, Gewerbe, Wahrzeichen) sind blockierend. Man sieht sie, man kann aber nicht hinein. Das ist Absicht, damit die Stadt nicht voller leerer Räume ist.

Verkehr als Deko: Straßenbahnen auf Schienen, parkende Autos am Straßenrand, Fahrräder. Sie blockieren nichts.

## 4. Gebäude mit Funktion

Pro Stadt gibt es genau eine Instanz jedes Typs:

| Gebäude | Funktion | Innenraum |
|---|---|---|
| Tierklinik | Heilung aller Tiere (wie bisher) | Tierärztin des Landes, landestypischer Name |
| Post | Tiertausch mit dem Gehege | Postbeamtin des Landes |
| Supermarkt | Netze, Köder, Abwehrspray | Kassiererin |
| Bahnhof | Schnellreise zu besuchten Orten | keiner, Dialog |
| **Forschungsstation** (neu) | Kampf gegen die Forscherin des Landes, Abzeichen | Labor mit Forscherin |
| Zuhause | nur im Start-Land, Gehege | Oma Ilse |

Die Forschungsstation ist neu. Sie hat die Rolle der Arena aus Pokémon:

- Die Leiterin der Station, eine Forscherin, ist die Herausforderung des Landes.
- Sie kämpft mit drei Tieren, die **typisch für das Land** sind (Heimatliste aus `animals.json`). Ihre Gattungen sind bewusst gemischt, damit man sich vorbereiten muss.
- Nach dem Sieg erhält man das **Forschungsabzeichen** des Landes. Sammlung: 32 Abzeichen, eines pro Land.
- Die Station ist optional. Ein Abzeichen öffnet keine Pflicht-Tür, sondern schaltet Lexikon-Informationen zum Land frei (Verbreitung, Gattungsübersicht).
- Entscheidung offen (siehe 8.): Soll ein Abzeichen für den Grenzübergang ins nächste Land nötig sein?

## 5. Wahrzeichen

Jede Stadt hat ein Wahrzeichen. Es steht im Wahrzeichen-Block, ist blockierend und hat ein **Infoschild** davor. Ein Tipp auf das Schild zeigt einen Text über das Bauwerk. Die Texte stehen in `texte/de.json` unter `wahrzeichen`.

Die Liste der Wahrzeichen steht vollständig in `docs/Fehlende-Sprites.md`. Pro Land sind es zwei bis drei Bauwerke. Es sind eigenständige Pixel-Darstellungen, keine Kopien von Fotos oder fremden Illustrationen.

## 6. Häuser zur Deko

Wohnhäuser und Gewerbe wirken nur durch Abwechslung. Dafür gibt es:
- Acht Hausvarianten im Draufsicht-Stil (Satteldach, Walmdach, Flachdach, Eckhaus, Reihenhaus, Hinterhof).
- Pro Land zwei Farbpaletten (Dachfarbe, Fassade), damit Ländern eine eigene Note bekommen.
- Keine Eingänge, keine Interaktion. Sie sind reine Umgebung.

## 7. Umland und Passagen

Das Umland verbindet die Stadt mit den Grenzen. Dort liegen die bekannten Passagen: Wald, Wiese, Gebirge, Meer, Höhlen, Brücken. Höhlen haben ab jetzt eine Begegnungschance von 8 % pro Schritt.

Grenztore sind Eingänge an den Kartenrändern. Ein Grenztor führt in das Nachbarland und landet dort am passenden Tor, nicht am Mittelpunkt.

## 8. Entscheidungen, die noch offen sind

1. **Abzeichen als Schranke:** Soll man das Abzeichen eines Landes brauchen, um ins nächste Land zu kommen? Vorschlag: nein, nur für Lexikon-Inhalte und als Sammelziel.
2. **Stil der Gebäude:** Draufsicht für alle Gebäude (Vorschlag) oder Schrägsicht für Wahrzeichen und Draufsicht für den Rest?
3. **Zufallsstädte vs. handgebaute Städte:** Der Stadtplan kann aus Blöcken zufällig gebaut werden (Vorschlag, schnell, unterschiedlich) oder pro Land von Hand gestaltet werden (aufwendig, eindrucksvoll). Empfehlung: zufällig mit handgesetzten Wahrzeichen und handgesetzten Dienstleistungsgebäuden.
4. **Geschwindigkeit der Umsetzung:** Zuerst Berlin als Muster-Land ausbauen, dann die übrigen 31 Länder über den Generator.

## 9. Umsetzung in Schritten

1. Stadtplan-Generator (Blöcke, Straßen, Parks, Fluss) mit Berlin als Test.
2. Grenztore und Land-Übergänge (Europakarte bleibt Reisekarte).
3. Forschungsstation mit Kampf, Abzeichen und Lexikon-Freischaltung.
4. Wahrzeichen und Infoschilder (nach Abstimmung der Sprites).
5. Ausrollen auf alle 32 Länder.
