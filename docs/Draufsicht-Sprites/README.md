# Tiermon – Draufsicht-Sprites

Das Archiv ergänzt das vorhandene Spiel. Die PNGs sind im nativen Pixelraster, mit Alphakanal. Im Spiel Nearest-Filter einstellen. Die Gebäude sind für Draufsicht-Karten stilisiert, mit kurzen sichtbaren Fassaden und Eingängen am unteren Rand. Die Wahrzeichen basieren auf vereinfachten Silhouetten. Kleine Details und Grundrisse sind frei interpretiert.

- `sprites.json` listet alle PNGs mit Maß, Herkunft und Lizenz. Mehrfachvarianten behalten den Grundnamen für Variante 1 und erhalten ab Variante 2 den Suffix `_2`. Farben verwenden ASCII-Dateinamen wie `gruen`.
- `wahrzeichen.json` ordnet jede Datei der Landeskennung und der Nummer aus deiner Tabellenreihenfolge zu. Die Tabelle umfasst 99 Wahrzeichen in 32 Ländern. Koordinaten aus den vorhandenen Karten übernehmen.
- Die 36 Wohnhäuser umfassen die 20 Kombinationen aus Dachform und Farbe sowie 16 weitere Dachvarianten. Zusätzlich liegen vier Gewerbebauten und vier Hinterhöfe bei.
- Die 27 NPC-Laufbögen belegen zwei Spalten mit je 32 Pixeln pro Schritt. Zeilen von oben nach unten: vorne, hinten, links, rechts. Die App kann Paletten pro Land anwenden. Namen bleiben im Dialogsystem.
- Die fünf bestätigten Höhlentiere liegen unter `kampf/`. Die drei Vorschläge sind unter `optionale_vorschlaege/` getrennt. Die Front- und Rückansichten sind 64 × 64. Angriffsstreifen laufen von links nach rechts, sechs Frames à 80 × 80. Die Tier-IDs wurden aus den Namen abgeleitet. Mit der Registry abgleichen, insbesondere Umlaute und optionale Einträge.
- Die beiden Straßenbahn-Dateien nutzen wie angefordert 64 × 32. Die senkrechte Variante ist darin mittig platziert. Für die Platzierung den Fußpunkt und die Kollision unabhängig von der Canvasgröße setzen.

## Herkunft

Die projektspezifischen PNGs sind für Tiermon erstellt und unter CC0 1.0 bereitgestellt. `quellen/NessTilesPack.zip` ist das unveränderte 16 × 16 RPG Tilesets Pack von Ronen Ness (CC0). Es eignet sich als zusätzliche Geländereferenz. Der Quellenhinweis steht auch im Original-ZIP. Kenneys CC0 RPG Urban Kit wurde bei der Recherche als allgemeines Vergleichsset berücksichtigt.

- Ronen Ness: https://opengameart.org/content/rpg-tilesets-pack
- Kenney: https://kenney-assets.itch.io/rpg-urban-kit
- CC0: https://creativecommons.org/publicdomain/zero/1.0/
