# Tiermon – Kartenpaket

## Karte

Alle Einzelkacheln sind RGBA-PNGs im 32er-Raster. `kacheln.json` enthält die Pixelkoordinaten für die vier PNG-Atlanten. Stelle Nearest-Filterung ein. Boden und Wasser flächig einsetzen. Bäume, Felsen, Blumen, Zäune und Brücken in einer separaten Objektebene platzieren. Kollisionen und Begegnungsfelder in der Karte konfigurieren.

Wald, Meer und Binnenwasser haben je zwölf Übergänge. Vier Kanten, vier Außenecken und vier Innenecken. Die Suffixe n/no/o/so/s/sw/w/nw geben die Richtung an. Bei Kanten und Außenecken liegt dort das benannte Terrain. Bei Innenecken liegt dort der Ausschnitt für Wiese oder Sand. Wegnamen nennen die angeschlossenen Seiten. Die Tor-Kacheln zeigen ein offenes Tor.

## Gebäude und Figuren

Die Gebäudesprites sind 96 × 96 px und für eine Grundfläche von 3 × 3 Kartenfeldern gedacht. Enthalten sind der Supermarkt, das große Höhlenportal und die sechs vorhandenen Tiermon-Gebäude. Der Höhleneingang steht außerdem als 32er-Kachel zur Verfügung.

Vier Spieler und fünf NPCs haben jeweils acht einzelne 32 × 32-Frames und einen Laufbogen. Die Bögen sind 64 × 128 px mit Schritt 1 und 2 als Spalten. Zeilen von oben nach unten: vorne, hinten, links, rechts. Beide Schritte beim Laufen zyklisch abspielen. Für Stillstand kann Schritt 1 dienen. Der Kurier fährt Fahrrad. Die Figurenbilder sind Karten-Laufbilder.

## Weitere Assets

`innenraum/` enthält Böden, Wände und Mobiliar. `items/` enthält die vier transparenten Item-Icons. `stadt/` enthält zwei Pflastervarianten und Stadtmöbel. Die Grafiken wurden für Tiermon erstellt oder aus dem bestehenden Tiermon-Paket übernommen. Das ZIP ist das Kartenpaket. Die Tier- und Kampfdateien sind im vorherigen Gesamtarchiv verfügbar.
