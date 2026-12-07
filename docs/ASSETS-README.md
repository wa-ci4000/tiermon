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
