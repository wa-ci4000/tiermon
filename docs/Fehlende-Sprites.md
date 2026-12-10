# Fehlende Sprites und Grafiken

Stand: vollständige Liste für das Konzept aus `docs/Konzept-Laender-und-Stadtplaene.md`. Vorhanden sind bereits: Kacheln im Kartenpaket (Atlanten), Figuren-Laufbögen (vier Spielerfiguren, Dr. Lena, Greta, Mila, Oma Ilse, Kurier), Tier-Sprites für die bestehenden 68 Tiere (Front, Rücken, Angriff), Effekte, Gebäude Tierklinik/Post/Supermarkt/Bahnhof in Draufsicht.

Format für alle Sprites: PNG mit Transparenz, Pixel-Art ohne Glättung. Gebäude in Draufsicht, passend zur bestehenden Tierklinik (96 × 96 Pixel für 3 × 3 Kacheln, andere Größen als Vielfache von 32).

## A. Gebäude mit Funktion (Draufsicht, 96 × 96)

| Datei | Zweck | Anzahl |
|---|---|---|
| `forschungsstation_top.png` | Forschungsstation, neues Gebäude | 1 (oder 1 je Land) |
| `forschungsstation_innen.png` | Dekoration Labor (optional, wenn nur Innenraum) | 1 |
| `hoehlenportal_top.png` | Höhleneingang groß (ersetzt die kleine Kachel) | 1 |

## B. Wahrzeichen (Draufsicht oder Schrägsicht, 96 × 96 bis 160 × 160)

Pro Land zwei bis drei Bauwerke. Namen sind die Bezeichnung für die Datei: `wahrzeichen_<land>_<nr>.png`.

| Land | Wahrzeichen |
|---|---|
| DE | Brandenburger Tor, Fernsehturm, Reichstag, Berliner Dom |
| AT | Stephansdom, Riesenrad, Schloss Schönbrunn |
| CH | Kapellbrücke, Berner Münster, Jet d'Eau |
| FR | Eiffelturm, Arc de Triomphe, Notre-Dame |
| IT | Kolosseum, Petersdom, Schiefer Turm von Pisa |
| ES | Sagrada Família, Alhambra, Cibeles-Brunnen |
| PT | Torre de Belém, Jerónimos-Kloster, Ponte Dom Luís I |
| NL | Windmühle, Grachtenhaus, Kanalbrücke |
| BE | Atomium, Rathaus Brüssel, Belfried Brügge |
| GB | Big Ben, Tower Bridge, London Eye |
| IE | Rundturm, Ha'penny Bridge, Kirchturm Dublin |
| SE | Stadshuset Stockholm, Gamla-Stan-Kirche, Vasa-Schiff im Hafen |
| NO | Nidarosdom, Oper Oslo, Bryggen-Hafenhäuser |
| DK | Nyhavn-Häuser, Kleine Meerjungfrau (Statue), Schloss Kronborg |
| FI | Dom Helsinki, Festung Suomenlinna, Kathedrale Turku |
| IS | Hallgrímskirkja, Harpa-Konzerthaus |
| PL | Wawel, Marienkirche Danzig, Königsschloss Warschau |
| CZ | Karlsbrücke, Prager Burg, Altstädter Rathaus |
| SK | Burg Bratislava, Blaue Kirche, Michaelertor |
| HU | Parlament Budapest, Fischerbastei, Kettenbrücke |
| SI | Drachenbrücke, Burg Ljubljana, Insel im Bleder See |
| HR | Diokletianspalast, Stadtmauer Dubrovnik, Glockenturm Zagreb |
| RO | Schloss Peleș, Schwarze Kirche Brașov, Parlamentspalast |
| BG | Alexander-Newski-Kathedrale, Rila-Kloster, Nationalbibliothek Sofia |
| GR | Parthenon, Akropolis-Tor, Kloster Meteora |
| UA | Sophienkathedrale, Lawra-Kloster, Oper Odessa |
| BY | Nationalbibliothek Minsk, Schloss Mir |
| LT | Gediminas-Turm, Kathedrale Vilnius, Burg Trakai |
| LV | Schwarzhäupterhaus, Freiheitsdenkmal, Domkirche Riga |
| EE | Rathaus Tallinn, Alexander-Newski-Kathedrale Tallinn, Kiek in de Kök |
| RS | Festung Belgrad, Tempel des heiligen Sava, Kalemegdan-Tor |
| AL | Skanderbeg-Denkmal, Et'hem-Bey-Moschee, Burg Kruja |

Gesamt: rund 80 Wahrzeichen, davon Berlin bereits 4 (Tor, Turm, Reichstag, Dom) plus Siegessäule und Rotes Rathaus als Zusatz.

Zusätzlich je Wahrzeichen ein **Infoschild** (32 × 32 px), sofern nicht als Kachel im Stadtset vorhanden: `infoschild.png` (1 Vorlage reicht).

## C. Wohnhäuser und Gewerbe zur Deko (Draufsicht)

| Datei | Größe | Anzahl |
|---|---|---|
| `wohnhaus_satteldach_<farbe>.png` | 96 × 96 | 4 Farben |
| `wohnhaus_walmdach_<farbe>.png` | 96 × 96 | 4 Farben |
| `wohnhaus_flachdach_<farbe>.png` | 96 × 96 | 4 Farben |
| `wohnhaus_eck_<farbe>.png` | 96 × 96 | 4 Farben |
| `wohnhaus_reihe_<farbe>.png` | 96 × 64 | 4 Farben |
| `gewerbe_<nr>.png` | 128 × 96 | 4 |
| `hinterhof_<nr>.png` | 64 × 64 | 4 |

Farbpaletten: rote Dächer, grüne Dächer, graue Dächer, braune Dächer. Insgesamt 36 Hausbilder.

## D. Stadt-Dekoration (32 × 32 px je Kachel, außer angegeben)

| Datei | Zweck | Anzahl |
|---|---|---|
| `brunnen.png` | Platz-Brunnen | 2 Varianten |
| `denkmal_klein.png` | Statue auf Sockel | 2 |
| `bushaltestelle.png` | Haltestelle | 1 |
| `ampel.png` | Ampel | 1 |
| `zebrastreifen_ns.png`, `zebrastreifen_ow.png` | Straßenübergang | 2 |
| `kiosk.png` | Kiosk 64 × 64 | 1 |
| `gartenzaun_ecke.png`, `gartenzaun_gerade.png`, `gartenzaun_tor.png` | Zaun für Höfe | 3 |
| `baum_gross.png` | Stadtbaum 64 × 64 | 2 Varianten |
| `strassenlampe.png` | Laterne oben (aus Stadt-Set ersetzbar) | 1 |
| `parkbank_seite.png` | Bank seitlich | 1 |
| `bluetenbeet.png` | Blumenbeet | 2 |

## E. Verkehr (Deko, 32 × 32 oder 64 × 32)

| Datei | Zweck | Anzahl |
|---|---|---|
| `auto_<farbe>_ns.png`, `auto_<farbe>_ow.png` | parkendes Auto | 4 Farben × 2 Richtungen = 8 |
| `strassenbahn_ns.png`, `strassenbahn_ow.png` (64 × 32) | Straßenbahn | 2 |
| `fahrrad.png` | Fahrrad | 2 Varianten |
| `schiene_ow.png`, `schiene_ns.png`, `schiene_kurve_*.png` | Straßenbahnschiene | 2 + 4 Kurven |

## F. Forschungsstation und Labor (Innenraum, 32 × 32 px)

| Datei | Zweck | Anzahl |
|---|---|---|
| `labor_boden.png` | heller Labor-Boden | 2 Varianten |
| `labor_wand.png`, `labor_wand_fenster.png` | Wände | 2 |
| `labor_tisch.png` | Labortisch | 1 |
| `labor_mikroskop.png` | Mikroskop auf Tisch | 1 |
| `labor_vitrine.png` | Vitrine mit Präparaten | 2 |
| `labor_kaefig.png` | Käfig mit Tier | 2 |
| `labor_theke.png` | Empfangstheke | 1 |
| `labor_tuer.png` | Tür | 1 |

## G. Figuren (Laufbögen, 64 × 128 px wie vorhanden)

Vorhanden: 4 Spielerfiguren, Dr. Lena, Greta, Mila, Oma Ilse, Kurier. Benötigt:

| Datei | Zweck | Anzahl |
|---|---|---|
| `forscherin.png` | Leiterin der Forschungsstation | 3 (eine je Typ) |
| `forscher_<nr>.png` | Forscher für Wahrzeichen und Station | 3 |
| `tierarzt_<farbe>.png` | Tierärzte, je Land andere Haar- oder Kleidungsfarbe | 3 Varianten |
| `postbeamtin_<nr>.png` | Postbeamtinnen | 2 |
| `passant_<nr>.png` | Passanten auf der Straße | 8 |
| `kind_<nr>.png` | Kinder, Dekoration | 2 |

Hinweis: Für die Länder genügen Varianten. Die Namen kommen aus dem Text, nicht aus dem Bild.

## H. Forschungsabzeichen und Icons (32 × 32 px)

| Datei | Zweck | Anzahl |
|---|---|---|
| `abzeichen_<land>.png` | Forschungsabzeichen pro Land (Muster des Landes) | 32 |
| `abzeichen_leer.png` | Platzhalter (noch nicht gewonnen) | 1 |
| `lexikon_symbol.png` | Symbol für Lexikon-Freischaltung | 1 |

Alternativ kann ein Standard-Abzeichen mit Landesfarbe in der App gefärbt werden. Dann entfallen die 32 Einzeldateien.

## I. Höhlen und Natur

| Datei | Zweck | Anzahl |
|---|---|---|
| `hoehle_innen_boden.png` | Höhlenboden (ersetzt Farbe) | 2 |
| `hoehle_innen_wand.png` | Höhlenwand | 1 |
| `hoehle_innen_stalaktit.png` | Stalaktit als Deko | 2 |
| `fledermaus_<nr>.png` | Deko an der Decke | 3 |
| `gebirgsfels_gross.png` | großer Fels 64 × 64 | 2 |
| `schnee_gipfel.png` | Gipfel mit Schnee | 1 |

## J. Kampf-Sprites für neue Höhlentiere (fehlen derzeit, Emoji-Platzhalter)

Für jedes der fünf Höhlentiere je drei Dateien: Front (64 × 64), Rücken (64 × 64), Angriffsstreifen (480 × 80, sechs Frames).

| Tier | Dateien |
|---|---|
| Großes Mausohr | `grosses_mausohr.png`, `grosses_mausohr_back.png`, `grosses_mausohr_angriff.png` |
| Zwergfledermaus | `zwergfledermaus.png`, `zwergfledermaus_back.png`, `zwergfledermaus_angriff.png` |
| Braunes Langohr | `braunes_langohr.png`, `braunes_langohr_back.png`, `braunes_langohr_angriff.png` |
| Große Hufeisennase | `grosse_hufeisennase.png`, `grosse_hufeisennase_back.png`, `grosse_hufeisennase_angriff.png` |
| Grottenolm | `grottenolm.png`, `grottenolm_back.png`, `grottenolm_angriff.png` |

Gesamt: 15 Dateien.

**Hinweis zur Struktur:** Im Kampf-Set liegen die Front-Bilder unter `kampf/front/`, die Rückseiten unter `kampf/back/`, die Angriffsstreifen mit Suffix `_angriff`. Die Namen oben sind nach dieser Konvention, nicht nach dem Schema der Abschnitte oben.

## K. Zusammenfassung

| Kategorie | Dateien (ca.) |
|---|---|
| A. Gebäude mit Funktion | 3 |
| B. Wahrzeichen (32 Länder) | ~80 + 1 Infoschild |
| C. Wohnhäuser und Gewerbe | 36 + 8 Gewerbe/Hinterhof |
| D. Stadt-Dekoration | ~25 |
| E. Verkehr | ~20 |
| F. Labor und Forschungsstation | ~15 |
| G. Figuren | ~20 |
| H. Abzeichen und Icons | 34 (oder 2 bei Einfärbung) |
| I. Höhlen und Natur | ~10 |
| J. Kampf für 5 Höhlentiere | 15 |
| **Gesamt** | **ca. 260 Dateien** |

Nicht gelistet, weil bereits vorhanden: Kacheln (Atlanten), Spielerfiguren und Kurier, Tierklinik, Post, Supermarkt und Bahnhof in Draufsicht, Tier-Sprites der 68 Stammtiere, Effekte (Kratzen, Spucken, Treffer, Netz, Köder, Kampfbeginn).
