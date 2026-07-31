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

## Aster (Charakter, v0.6-Vorgriff)

Erzeugt mit Pixellab (KI-Pixel-Art-Service, Trial-Abo). Charakter-ID
`a5fe87e7-7d24-4e66-837b-1a1a80d6c841`, Standard-Modus, humanoid, 8
Richtungen, 32x32 Basisgroesse. Lizenz/Nutzung: gemaess Pixellab
Terms of Service (https://pixellab.ai/termsofservice), eigenes
Trial-Konto des Studio-Teams.

Design: interdimensionaler Jaeger, dunkelblauer Mantel mit Cyan-Leuchtstreifen,
Farbpalette #1A284F / #33E6FF / #F2F2F2 / #A9B4C2 / #FFC857. Volle
Design-Notiz liegt im Claude-Projekt-Memory (`aster-character-design`).

Abgelegt unter `assets/sprites/characters/aster/`:

| Ordner | Inhalt | Richtungen | Frames |
|--------|--------|------------|--------|
| `rotations/` | Basis-Idle-Pose je Blickrichtung | 8 | 1 |
| `idle/<dir>/` | Idle-Animation (breathing-idle) | 8 | 4 |
| `walk/<dir>/` | Lauf-Animation (walking) | 8 | 6 |
| `hit/<dir>/` | Treffer-Reaktion (taking-punch) | 8 | 6 |
| `death/<dir>/` | Todesanimation (falling-back-death) | 8 | 7 |

**Offen:** `shoot_moving` (Laufen + Schiessen) und `dash` (Ausweich-Sprint)
sind geplant, aber die Pixellab-Trial-Generierungen sind aufgebraucht
(0/40, siehe `get_balance`). Nachholen, sobald mehr Credits/ein Abo
verfuegbar sind - Prompts stehen im Memory-Eintrag `aster-character-design`.

**v0.3-Vorgriff:** Aster ist vorzeitig (statt regulaer erst in v0.6)
spielbar integriert: `assets/sprites/characters/aster/aster_frames.tres`
buendelt `idle_<dir>`, `walk_<dir>` und `death_<dir>` als
SpriteFrames-Resource (8 Richtungen je Animation), `characters/player/player.tscn`
nutzt sie ueber ein `AnimatedSprite2D` statt des Polygon2D-Platzhalters,
`player.gd` waehlt die Animation aus Bewegungsstatus + Blickrichtung.
`hit/<dir>/` liegt zwar im Repo, ist aber noch nicht verdrahtet.
