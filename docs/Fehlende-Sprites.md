# Fehlende Sprites und Grafiken

Stand: aktualisiert für alle 32 Länder, Draufsicht überall, Universitätscampus, Abzeichen und die Höhlentiere. Vorhanden sind bereits: Kacheln im Kartenpaket (Atlanten, `kacheln.json`), Figuren-Laufbögen (vier Spielerfiguren, Dr. Lena, Greta, Mila, Oma Ilse, Kurier), Tier-Sprites der 68 Stammtiere (Front, Rücken, Angriff), Effekte (Kratzen, Spucken, Treffer, Netz, Köder, Kampfbeginn), Draufsicht-Gebäude für Tierklinik (`tierarztpraxis_top`), Post (`postfiliale_top`), Bahnhof (`bahnhof_top`), Wohnhaus-Platzhalter.

Format: PNG mit Transparenz, Pixel-Art ohne Glättung, alles Draufsicht. Gebäude als Vielfache von 32 px (3 × 3 Kacheln = 96 × 96).

## A. Gebäude mit Funktion (Draufsicht)

| Datei | Größe | Zweck | Anzahl |
|---|---|---|---|
| `supermarkt_top.png` | 96 × 96 | Supermarkt in Draufsicht (bisher isometrisch) | 1 |
| `forschungsstation_top.png` | 96 × 96 | Forschungsstation, Arena-Äquivalent | 1 (Varianten über Palette möglich) |
| `hoehlenportal_top.png` | 64 × 64 | Höhleneingang groß | 1 |

## B. Universitätscampus (geschlossener Bereich)

| Datei | Größe | Zweck | Anzahl |
|---|---|---|---|
| `uni_hauptgebaeude_top.png` | 160 × 128 | Hauptgebäude mit Säulen | 1 |
| `uni_hoersaal_top.png` | 128 × 96 | Hörsaal | 1 |
| `uni_labor_top.png` | 96 × 96 | Labor | 2 |
| `uni_gewaechshaus_top.png` | 128 × 96 | Gewächshaus mit Glasdach | 1 |
| `uni_bibliothek_top.png` | 96 × 96 | Bibliothek | 1 |
| `uni_campustor_top.png` | 96 × 64 | Eingangstor mit Kontrollhäuschen | 1 |
| `uni_zaun_ecke.png`, `uni_zaun_gerade.png`, `uni_zaun_tor.png` | 32 × 32 | Campuszaun | 3 |
| `uni_gehege_top.png` | 128 × 96 | Forschungsgehege für die letzten fünf Tiere | 1 |
| `uni_weg_ecke.png`, `uni_weg_gerade.png` | 32 × 32 | Campusweg, Kiesoptik | 2 |
| `uni_rasen.png` | 32 × 32 | Campusrasen | 2 |

## C. Wahrzeichen (alle Draufsicht, 96 × 96 bis 160 × 160)

Benennung: `wahrzeichen_<land>_<nr>.png`. Lage in der Karte richtet sich nach den Koordinaten der Städte.

| Land | Wahrzeichen |
|---|---|
| DE | Brandenburger Tor, Fernsehturm, Reichstag, Berliner Dom, Siegessäule, Rotes Rathaus, Frankfurter Bankenviertel (Skyline), Kölner Dom |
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
| SE | Stadshuset Stockholm, Gamla-Stan-Kirche, Vasa-Schiff |
| NO | Nidarosdom, Oper Oslo, Bryggen-Hafenhäuser |
| DK | Nyhavn-Häuser, Kleine Meerjungfrau, Schloss Kronborg |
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

Gesamt: rund 85 Wahrzeichen. Für Deutschland kommen Frankfurt und Köln als Städte hinzu, deshalb die zusätzlichen Einträge.

Zusätzlich: `infoschild_top.png` (32 × 32), eine Vorlage reicht.

## D. Wohnhäuser und Gewerbe zur Deko (Draufsicht)

| Datei | Größe | Anzahl |
|---|---|---|
| `wohnhaus_satteldach_<farbe>.png` | 96 × 96 | 4 Farben |
| `wohnhaus_walmdach_<farbe>.png` | 96 × 96 | 4 Farben |
| `wohnhaus_flachdach_<farbe>.png` | 96 × 96 | 4 Farben |
| `wohnhaus_eck_<farbe>.png` | 96 × 96 | 4 Farben |
| `wohnhaus_reihe_<farbe>.png` | 96 × 64 | 4 Farben |
| `gewerbe_<nr>.png` | 128 × 96 | 4 |
| `hinterhof_<nr>.png` | 64 × 64 | 4 |

Farben: rot, grün, grau, braun. Insgesamt 36 Hausbilder plus 8 Gewerbe- und Hinterhofbilder.

## E. Stadt-Dekoration (32 × 32 px, falls nicht anders angegeben)

| Datei | Zweck | Anzahl |
|---|---|---|
| `brunnen.png` | Platzbrunnen | 2 |
| `denkmal_klein.png` | Statue auf Sockel | 2 |
| `bushaltestelle.png` | Haltestelle | 1 |
| `ampel.png` | Ampel | 1 |
| `zebrastreifen_ns.png`, `zebrastreifen_ow.png` | Straßenübergang | 2 |
| `kiosk.png` | Kiosk, 64 × 64 | 1 |
| `gartenzaun_ecke.png`, `gartenzaun_gerade.png`, `gartenzaun_tor.png` | Hofzaun | 3 |
| `baum_gross.png` | Stadtbaum, 64 × 64 | 2 |
| `parkbank_seite.png` | Parkbank | 1 |
| `bluetenbeet.png` | Blumenbeet | 2 |

## F. Verkehr (Deko)

| Datei | Größe | Anzahl |
|---|---|---|
| `auto_<farbe>_ns.png`, `auto_<farbe>_ow.png` | 32 × 32 | 4 Farben × 2 = 8 |
| `strassenbahn_ns.png`, `strassenbahn_ow.png` | 64 × 32 | 2 |
| `fahrrad.png` | 32 × 32 | 2 |
| `schiene_ow.png`, `schiene_ns.png`, `schiene_kurve_*.png` | 32 × 32 | 2 + 4 |

## G. Forschungsstation (Innenraum, 32 × 32 px)

| Datei | Zweck | Anzahl |
|---|---|---|
| `labor_boden.png` | heller Laborboden | 2 |
| `labor_wand.png`, `labor_wand_fenster.png` | Wände | 2 |
| `labor_tisch.png` | Labortisch | 1 |
| `labor_mikroskop.png` | Mikroskop | 1 |
| `labor_vitrine.png` | Vitrine mit Präparaten | 2 |
| `labor_kaefig.png` | Käfig mit Tier | 2 |
| `labor_theke.png` | Empfangstheke | 1 |
| `labor_tuer.png` | Tür | 1 |

## H. Figuren (Laufbögen 64 × 128 px, wie vorhanden)

| Datei | Zweck | Anzahl |
|---|---|---|
| `forscherin_<nr>.png` | Leiterin der Forschungsstation (mehrere Typen, je Land Palette) | 3 |
| `forscher_<nr>.png` | Forscher für Wahrzeichen und Campus | 3 |
| `tierarzt_<nr>.png` | Tierärzte, je Land Kleidungsfarbe | 3 |
| `postbeamtin_<nr>.png` | Postbeamtinnen | 2 |
| `kassiererin_<nr>.png` | Kassiererinnen | 2 |
| `passant_<nr>.png` | Passanten | 8 |
| `campus_student_<nr>.png` | Studierende im Campus | 4 |
| `campus_professor_<nr>.png` | Professoren im Campus | 2 |

Namen aus dem Text, nicht aus dem Bild. Die Länder unterscheiden sich über Paletten, nicht über eigene Figuren.

## I. Abzeichen und Icons (32 × 32 px)

| Datei | Zweck | Anzahl |
|---|---|---|
| `abzeichen_<land>.png` | Forschungsabzeichen pro Land (Landesfarben) | 32 |
| `abzeichen_leer.png` | Platzhalter (noch nicht gewonnen) | 1 |
| `lexikon_symbol.png` | Symbol für Lexikon-Freischaltung | 1 |
| `campus_schluessel.png` | Zugangsschlüssel zum Campus | 1 |

Alternative: ein Standard-Abzeichen, das die App mit der Landesfarbe einfärbt. Dann entfallen die 32 Einzeldateien.

## J. Höhlen und Natur

| Datei | Zweck | Anzahl |
|---|---|---|
| `hoehle_innen_boden.png` | Höhlenboden | 2 |
| `hoehle_innen_wand.png` | Höhlenwand | 1 |
| `hoehle_innen_stalaktit.png` | Stalaktit als Deko | 2 |
| `fledermaus_deko_<nr>.png` | Deko an der Decke | 3 |
| `gebirgsfels_gross.png` | großer Fels, 64 × 64 | 2 |
| `schnee_gipfel.png` | Gipfel mit Schnee | 1 |

## K. Kampf-Sprites für Höhlentiere

Für jedes Tier je drei Dateien: Front (64 × 64), Rücken (64 × 64), Angriffsstreifen (480 × 80, sechs Frames).

| Tier | Status | Dateien |
|---|---|---|
| Großes Mausohr | vorhanden als Emoji, Sprites fehlen | 3 |
| Zwergfledermaus | vorhanden als Emoji, Sprites fehlen | 3 |
| Braunes Langohr | vorhanden als Emoji, Sprites fehlen | 3 |
| Große Hufeisennase | vorhanden als Emoji, Sprites fehlen | 3 |
| Grottenolm | vorhanden als Emoji, Sprites fehlen | 3 |
| Höhlenspinne (Vorschlag) | neu, falls bestätigt | 3 |
| Höhlenkäfer (Vorschlag) | neu, falls bestätigt | 3 |
| Höhlenflohkrebs (Vorschlag) | neu, falls bestätigt | 3 |

Die Benennung folgt der Konvention der Stammtiere: `kampf/front/<id>.png`, `kampf/back/<id>.png`, `kampf/front/<id>_angriff.png`.

## L. Zusammenfassung

| Kategorie | Dateien (ca.) |
|---|---|
| A. Gebäude mit Funktion | 3 |
| B. Universitätscampus | 16 |
| C. Wahrzeichen | ~86 + 1 Infoschild |
| D. Wohnhäuser und Gewerbe | 44 |
| E. Stadt-Dekoration | ~26 |
| F. Verkehr | ~20 |
| G. Forschungsstation (Innenraum) | ~15 |
| H. Figuren | ~24 |
| I. Abzeichen und Icons | 35 (oder 3 bei Einfärbung) |
| J. Höhlen und Natur | ~12 |
| K. Kampf für Höhlentiere | 15 (fünf vorhanden als Emoji) oder 24 mit Vorschlag |
| **Gesamt** | **ca. 300 Dateien** |

Nicht gelistet, weil vorhanden: Kacheln, Spielerfiguren, Kurier, Tierklinik, Post und Bahnhof in Draufsicht, Stammtier-Sprites, Effekte.
