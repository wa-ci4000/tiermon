# Tiermon – Asset-Archiv

## Tiere ins Spiel einbinden

`Tierzuordnung.csv` ordnet jedem der 68 Einträge seine Tier-ID, GLB-Datei und PNG-Datei zu. Verwende die ID aus `assets/data/animals.json` als Schlüssel. Übernimm Seltenheit und Heimatländer aus der vorhandenen Datendatei. Das Archiv enthält Assets und eine Zuordnung, der Projekteinbau erfolgt in der jeweiligen Engine.

- **3D-Ansicht:** Importiere `modelle/tiere/<id>.glb`. Richtungs- und Maßstabsanpassungen gehören an den visuellen Knoten des jeweiligen Tiers.
- **Pixelansicht:** Verwende `pixel/tiere/<id>.png`. Die transparenten 64 × 64-PNGs sind statische Einzelbilder. Stelle den Texturfilter auf Nearest und skaliere ganzzahlig.
- **Arten:** Die Spalte „Abweichung“ kennzeichnet visuelle Stellvertreter. Mehrere Tier-IDs können auf derselben Modellvorlage basieren. Die PNGs geben den aktuellen Modellstand wieder. In der Tabelle erwähnte Farb- und Formanpassungen sind Hinweise für spätere Bearbeitung.
- **Lizenzen:** Die Tierdateien stammen aus der CC0-Bibliothek von Mint. Einzelquellen stehen in der Tabelle. Lizenztext unter <https://creativecommons.org/publicdomain/zero/1.0/>. Die sechs eigens für dieses Archiv erstellten Gebäude und ihre Renderings kannst du in deinem Spiel verwenden und bearbeiten.

## Gebäude

Alle Gebäude haben ein GLB und ein transparentes 96 × 96-PNG. Die Postfiliale hat ein neutrales Briefsymbol und einen gelben Briefkasten. Kollisionsflächen und Eingänge im Spiel separat setzen.

| Gebäude | GLB | Pixelgrafik |
|---|---|---|
| Tierarztpraxis | `modelle/gebaeude/tierarztpraxis.glb` | `pixel/gebaeude/tierarztpraxis.png` |
| Postfiliale | `modelle/gebaeude/postfiliale.glb` | `pixel/gebaeude/postfiliale.png` |
| Wohnhaus | `modelle/gebaeude/wohnhaus.glb` | `pixel/gebaeude/wohnhaus.png` |
| Bäckerei | `modelle/gebaeude/baeckerei.glb` | `pixel/gebaeude/baeckerei.png` |
| Rathaus | `modelle/gebaeude/rathaus.glb` | `pixel/gebaeude/rathaus.png` |
| Bibliothek | `modelle/gebaeude/bibliothek.glb` | `pixel/gebaeude/bibliothek.png` |


## Karte und Kampf

### Karte

- `karte/terrain-32.png` ist ein originaler Pixelatlas mit acht 32 × 32-Kacheln. `karte/terrain-32.json` enthält die Rechtecke, Ebenen und vorgeschlagenen Kollisionen. Gras, hohes Gras, Weg und Wasser bilden die Bodenebene. Baum, Zaun, Fels und Höhleneingang liegen als transparente Objekte darüber. Füge für den Eingang einen Szenenwechsel hinzu und konfiguriere Begegnungen separat für hohes Gras.
- `karte/OpenGameArt-NessTilesPack.zip` enthält zusätzlich Ronen Ness’ 16 × 16 RPG Tilesets Pack. Verwende dessen Übergänge, Waldvarianten und flaches Wasser in einem 16er-Raster. Die beiden Rastergrößen bei Bedarf über ganzzahlige Skalierung vereinheitlichen. Quelle und Lizenz unter <https://opengameart.org/content/rpg-tilesets-pack> (CC0).

### Kampf

- Lade das gegnerische Tier aus `kampf/front/<tier-id>.png` und das eigene aus `kampf/back/<tier-id>.png`. Beide Ansichten wurden aus entgegengesetzten Kamerapositionen am jeweiligen 3D-Modell gerendert. Transparenter Hintergrund, 64 × 64.
- Für den Angriff lade pro Ansicht `<tier-id>_angriff.png`. Der Streifen enthält sechs 80 × 80-Kacheln von links nach rechts. Die Bewegung nutzt Ausholen, Vorstoß und Rückkehr des ganzen Sprites. Dauer und Trefferbild stehen in `kampf/animationen.json`.
- Spiele für Projektile `kampf/effekte/spucken.png` entlang der Flugbahn ab. Setze `kratzen.png` beim Nahkampftreffer und `treffer.png` für den Einschlag auf das Ziel. Die Effektstreifen enthalten je sechs 64 × 64-Kacheln. Bei Bedarf horizontal spiegeln.
- Positioniere die Kampf-Sprites und Animationen am selben Mittelpunkt. Verwende Nearest-Filterung. Der konkrete Angriffstyp kommt aus den Kampfdaten des Spiels. Die Bewegungen sind Sprite-Animationen ohne individuell animierte Gliedmaßen.
