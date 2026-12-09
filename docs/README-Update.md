# Tiermon – Gesamtpaket

## Tiere

Tier-ID als gemeinsamen Registry-Schlüssel für `modelle/tiere/<id>.glb`, `pixel/tiere/<id>.png` sowie `kampf/front` und `kampf/back` verwenden. Die 36 zuvor nur nach Namen geprüften Tiere wurden in Vorder- und Rückansicht gesichtet. `Tier-Sichtpruefung.csv` enthält den Status für alle 68. Zwei Salamander-Materialien wurden angepasst, zusammen mit Dex-, Front-, Rück- und Angriffssprites. Es bleiben 32 Stellvertreter inklusive der beiden überarbeiteten Salamander. Die Datei Ersatzsuche-Tiermodelle.md lag hier nicht vor. Die alten Stellvertreter sind in der Tabelle einzeln benannt.

## Karte

`karte/kartenpaket` enthält die Kachel- und Figurenatlanten aus dem Kartenpaket. Verwende `zaun_gerade_ns` für die Senkrechte, die vier `zaun_ecke_*`-Kacheln für Kurven und `zaun_tor_ns` bzw. `zaun_tor_ow` für offene Tore. Neue Gebäude sind zusätzliche 96 × 96-PNGs. Rathaus und Bibliothek wurden als Sprites ersetzt. Für die Entwürfe in `karte/staedte` sind Koordinaten in Kacheln angegeben und nullbasiert. Die Bodenmatrix ist zeilenweise. Gebäudeposition bezeichnet links oben, der Eingang liegt vor dem 3 × 3-Fußabdruck. Jeder Entwurf enthält 4 bis 5 Gebäude und eine Ortsliste. Kollisionen und Szenenwechsel im Projekt setzen.

## Kampf, Audio und App

- `kampf/neue-effekte.json` beschreibt die horizontalen Streifen. Der Netzwurf enthält Flug, Öffnen und Landen. Setze das letzte Netzbild über das Zieltier, bevor du das Ergebnis anzeigst. Bei einer anderen Kampfanordnung den Streifen spiegeln oder den Effekt als Overlay positionieren. Der Kampf-Wipe endet deckend. Wechsle die Szene dann und blende die Abdeckung aus.
- `audio/audio-map.json` enthält vier Stereo-OGG-Loops für Karte, Stadt, Innenraum und Kampf sowie fünf kurze Mono-Effekte. Loop pro Szene aktivieren. Schritte an den Schrittwechsel binden, Fangen bei Erfolg, Heilung bei bestätigter Anwendung.
- `app/icon-1024.png` ist das neue App-Icon. `app/startbildschirm.png` liefert die Titelgrafik. Die Flutter-Launcher- und Splash-Konfiguration gehört ins Spielprojekt.
- `texte/de.json` enthält Dialoge für Mila und Oma Ilse, Ortsbeschreibungen und ein optionales Hauptziel. `LIZENZEN.md` dokumentiert die Quellen.

Die bisherige Asset-Struktur liegt ebenfalls im ZIP. Die Stadtentwürfe und die neuen Assets wurden auf Dateiebene geprüft. Sie sind noch nicht in Flutter eingebunden.
