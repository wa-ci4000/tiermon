# Konzept: Länder, Stadtpläne, Forschungsstationen und Universität

Stand: mit den Entscheidungen aus der Abstimmung. Alle Gebäude und Wahrzeichen in Draufsicht, Kacheln 32 × 32 px.

## 1. Ziel

Jedes der 32 Länder wird eine eigene, weitläufige Spielkarte. Man betritt ein Land über ein Grenztor und erkundet dort die Hauptstadt samt Umland (Wald, Wiese, Gebirge, Meer, Höhlen). Die Europakarte bleibt als Reisekarte bestehen und verbindet die Länder über Grenzübergänge.

## 2. Ebenen

| Ebene | Inhalt | Größe (ca.) |
|---|---|---|
| Europakarte | Länder als Knoten, Routen zwischen Grenzen | 300 × 180 Kacheln |
| Land | Umland mit Natur, Grenztore, mehrere Städte nach realer Lage | 150 × 100 Kacheln |
| Stadt | Stadtplan aus Blöcken, Straßen, Parks, Fluss, Wahrzeichen | Teil des Landes, ca. 80 × 60 Kacheln |
| Innenräume | Tierklinik, Post, Supermarkt, Forschungsstation, Zuhause | 10 – 14 × 8 – 12 Kacheln |

## 3. Der Stadtplan

Die Stadt ist ein Raster aus Blöcken (8 × 8 Kacheln, getrennt durch 2 Kacheln breite Straßen). Die Blöcke werden **zufällig** gewählt, pro Land mit anderer Gewichtung.

Blocktypen:
- **Wohnblock:** dicht bebaut mit Wohnhäusern. Deko, nicht betretbar.
- **Gewerbeblock:** größere Gebäude. Deko, nicht betretbar.
- **Park:** Wiese, Bäume, Bänke, Brunnen. Begehbar.
- **Platz:** Pflaster mit Denkmal oder Brunnen. Dort liegen die Eingänge der Dienstleistungsgebäude.
- **Wasser:** Fluss oder Kanal mit Brücken.
- **Wahrzeichen-Block:** großes Landmark auf eigenem Platz.

Begehbar sind nur die Dienstleistungsgebäude (Abschnitt 4). Alle übrigen Gebäude sind blockierend.

## 4. Gebäude mit Funktion

Jede Hauptstadt hat genau eine Instanz jedes Typs:

| Gebäude | Funktion | Innenraum |
|---|---|---|
| Tierklinik | Heilung aller Tiere | Tierärztin des Landes, landestypischer Name |
| Post | Tiertausch mit dem Gehege | Postbeamtin des Landes |
| Supermarkt | Netze, Köder, Abwehrspray | Kassiererin |
| Bahnhof | Schnellreise zu besuchten Orten | Dialog |
| **Forschungsstation** | Arena-Äquivalent, Kampf gegen die Forscherin | Labor mit Forscherin |

Forschungsstation (Arena):
- Die Forscherin des Landes kämpft mit drei Tieren, die typisch für das Land sind (Heimatliste in `animals.json`).
- Sieg ergibt das **Forschungsabzeichen** des Landes. Insgesamt 32 Abzeichen.
- Das Abzeichen schaltet die Lexikon-Informationen zum Land frei (Verbreitung, Gattungsübersicht).

Die Stadt im Startland (Deutschland) hat zusätzlich das Gehege und das Zuhause von Oma Ilse.

## 5. Wahrzeichen und reale Lage

Jedes Land hat zwei bis drei Wahrzeichen. Sie stehen in einem eigenen Wahrzeichen-Block mit Infoschild. Ein Tipp auf das Schild zeigt einen Text aus `texte/de.json`.

**Neu:** Städte und Wahrzeichen werden **nach ihrer realen Lage zueinander** platziert. Jede Stadt bekommt ihre echten Koordinaten (Breiten- und Längengrad). Die Karte wird daraus projiziert. Beispiel: Frankfurt liegt südwestlich von Berlin, also liegt es auf der Deutschlandkarte südwestlich des Brandenburger Tors.

Daraus folgt:
- Jedes Land enthält mehrere Städte. Die Hauptstadt ist die größte, dazu kommen kleinere Städte mit Bahnhof und Tierklinik.
- Die Städte werden über Straßen verbunden, die die reale Lage widerspiegeln.
- Die Koordinaten stehen in einer Datei `assets/data/staedte.json` (Land, Name, Breite, Länge, Wahrzeichen-Liste).

## 6. Häuser zur Deko

- Acht Hausvarianten im Draufsicht-Stil: Satteldach, Walmdach, Flachdach, Eckhaus, Reihenhaus, Hinterhof.
- Pro Land zwei Farbpaletten für Dächer und Fassaden.
- Keine Eingänge, keine Interaktion.

## 7. Universität: der geschlossene Bereich

Ganz am Ende der Europakarte liegt der **Campus einer renommierten Biologieuniversität** (fiktiv: „Universität Eichwald, Fakultät für Biologie“). Er ist geschlossen.

- **Zugang:** Man braucht alle 32 Forschungsabzeichen. Am Campustor steht eine Kontrolle, die das prüft.
- **Inhalt:** Hörsaal, Labore, Gewächshaus, Bibliothek und das Forschungsgehege.
- **Tiere:** Im Campus leben die letzten fünf Tiere, die man noch nicht fangen kann.

**Offene Frage zu den Höhlentieren:** Die fünf Tiere, die bisher in den Höhlen vorkommen (Großes Mausohr, Zwergfledermaus, Braunes Langohr, Große Hufeisennase, Grottenolm), sind genau die letzten fünf. Wenn sie in den Campus wandern, brauchen die Höhlen eine neue Bewohnerschaft. Vorschlag: Höhlenspinne, Höhlenkäfer und Höhlenflohkrebs als drei neue Höhlentiere. Bitte bestätigen oder ersetzen. Die Sprite-Liste enthält beides als Option.

## 8. Wildes Level: Trainingsregel

Das Level wilder Tiere richtet sich nach zwei Dingen:

1. **Führendes Tier:** Ein wildes Tier ist immer mindestens eine Stufe niedriger als das führende Tier im Team. So kann man trainieren.
2. **Länderstufe:** Jedes Land hat eine Stufe von 0 bis 4. Startland ist 0 (Basis Level 3). Mit jeder Stufe steigt die Basis um 4. Später muss man dadurch nachtrainieren.

Die Stufen sind festgelegt in `countries.json` (Feld `stufe`):
- Stufe 0: Deutschland
- Stufe 1: Österreich, Schweiz, Niederlande, Belgien, Dänemark, Frankreich, Polen, Tschechien, Slowakei, Slowenien, Ungarn
- Stufe 2: Italien, Vereinigtes Königreich, Irland, Schweden, Norwegen, Kroatien, Rumänien, Litauen, Lettland, Estland
- Stufe 3: Spanien, Portugal, Griechenland, Serbien, Bulgarien, Ukraine, Belarus, Finnland
- Stufe 4: Island, Albanien

## 9. Entschieden

| Frage | Entscheidung |
|---|---|
| Abzeichen als Schranke ins nächste Land? | Nein. Alle 32 Abzeichen nur für den Campus. |
| Stil der Gebäude | Alles Draufsicht. |
| Stadtpläne | Zufällig aus Blöcken. Wahrzeichen und Städte nach realer Lage. |
| Umfang | Alle 32 Länder gleichzeitig. Berlin ist kein Land, sondern eine Stadt in Deutschland. |

## 10. Umsetzung in Schritten

1. Stadtdaten (`staedte.json`) mit Koordinaten, Wahrzeichen und Städten pro Land.
2. Projektion und Stadtplan-Generator (Blöcke, Straßen, Parks, Fluss) für alle Länder.
3. Grenztore und Reisekarte (Europa bleibt Übersicht).
4. Forschungsstation und Abzeichen mit Lexikon-Freischaltung.
5. Universitätscampus mit Zugangsprüfung und den letzten fünf Tieren.
6. Wahrzeichen, Infoschilder und Dekohäuser.
