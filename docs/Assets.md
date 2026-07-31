# Assets — Quellen & Lizenzen

## Grundsatz

Nur kostenlose Assets, jede Quelle wird hier dokumentiert (Name, Lizenz,
Link). Solange kein passendes Asset vorhanden ist, wird mit einfachen
Platzhaltern gearbeitet (siehe unten) statt Platzhalter unkommentiert zu
lassen.

## Aktueller Stand (v0.1)

| Asset               | Typ      | Quelle                                  | Lizenz | Status      |
|---------------------|----------|------------------------------------------|--------|-------------|
| Spieler-Visual       | Platzhalter | Prozedural (Polygon2D in `player.tscn`) | — | Ersetzen sobald 32x32-Spritesheet vorhanden |
| Arena-Boden/Waende/Deckung | Platzhalter | Prozedural per Pillow (`assets/sprites/placeholder/generate_tiles.py`) | Eigene Generierung, keine externe Quelle | Ersetzen sobald echtes Biom-Tile-Art vorhanden ist |

## Geplante Quellen fuer echtes Pixel-Art (noch nicht eingebunden)

Kandidaten fuer spaeter (CC0/kostenlos, vor Einbindung jeweils Lizenztext
pruefen und hier verlinken): Kenney.nl Asset-Packs, itch.io CC0-Pixel-Art-Packs.
Wird erst relevant, sobald ein Meilenstein tatsaechlich Sprites braucht
(fruehestens v0.4 Enemies oder ein dedizierter Art-Pass).

## v0.2-Ergaenzung

`generate_tiles.py` ist Teil des Repos (nicht nur einmalig ausgefuehrt) -
das Tileset ist damit jederzeit reproduzierbar und nachvollziehbar, ohne
extern nachschlagen zu muessen, woher die Platzhalter-Grafik stammt.
