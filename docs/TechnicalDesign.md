# Technical Design Document — Project Eclipse

## Engine & Rendering

- Godot 4.7.1, GDScript, Renderer: **Compatibility** (`gl_compatibility`) fest
  in `project.godot` gesetzt — Zielhardware ist Intel-Onboard-Grafik, kein
  Forward+/Mobile-Renderer, keine unnoetigen Shader.
- Basisaufloesung 480x270 (16:9), Viewport-Stretch-Mode `viewport` mit
  `keep`-Aspect fuer sauberes Pixel-Art-Scaling ohne Subpixel-Unschaerfe.
  Standard-Texturfilter global auf Nearest (`textures/canvas_textures/default_texture_filter=0`).

## Architektur-Grundprinzipien

- **Composition over Inheritance:** `HealthComponent`, `HitboxComponent`,
  `HurtboxComponent` sind eigenstaendige, wiederverwendbare Knoten statt
  einer tiefen Vererbungshierarchie (`Entity -> Damageable -> Enemy -> ...`).
  Neue Entitaetstypen bekommen nur die Komponenten, die sie brauchen.
- **Event-driven statt Polling:** `EventBus` (Autoload) ist der zentrale
  Signal-Hub. UI, Audio, Progression hoeren auf Signale statt Nodes per
  `_process` abzufragen oder harte Referenzen auf konkrete Szenen zu halten.
- **Daten statt Code fuer Content:** Waffen/Gegner/Items werden als eigene
  `Resource`-Subklassen (`class_name WeaponData extends Resource` etc.)
  modelliert und als `.tres` pro Feature-Ordner abgelegt. Verhalten liegt in
  einer kleinen generischen Basis-Szene, die die Resource liest — nicht in
  100 Kopien fast-identischen Codes. Wird ab v0.3 (Waffen) eingefuehrt.
- **Object Pooling:** `ObjectPool` (Autoload) stellt generisches Pooling fuer
  kurzlebige Instanzen (Projektile, Gegner, Pickups) bereit, um
  `instantiate()`/`queue_free()`-Overhead bei hunderten Instanzen zu
  vermeiden. In v0.1 ungenutzt, aber vorhanden, damit v0.2 (Combat) nicht
  nachtraeglich umgebaut werden muss.

## Autoloads (Singletons)

| Autoload      | Zweck                                             |
|---------------|----------------------------------------------------|
| `EventBus`    | Globale Signale, entkoppelt Systeme                |
| `GameManager` | Run-Zustand (aktiv/Biom), spaeter Meta-Progression |
| `ObjectPool`  | Generisches Pooling fuer Projektile/Gegner/Pickups |

## Ordnerstruktur

Siehe [FolderStructure.md](FolderStructure.md) fuer die vollstaendige
Begruendung. Kurzfassung: Feature-Ordner (`weapons/`, `enemies/`, `bosses/`,
`abilities/`, `items/`, `characters/`) buendeln Szene+Skript+Resource pro
Content-Einheit; `autoload/`, `scripts/components/`, `resources/` sind die
geteilte Fundament-Ebene.

## v0.1-Entscheidungen (abweichend vom urspruenglichen Plan)

- **Testraum ohne TileMap:** Der urspruengliche Plan sah `TileMapLayer` fuer
  den Boden vor. Ohne echtes Tile-Art-Set haette das ein von Hand
  geschriebenes `TileSet`-Resource ohne Editor-Verifikation bedeutet — hohes
  Risiko, die Szene beim ersten Oeffnen zu zerbrechen. Stattdessen: simple
  `ColorRect`/`StaticBody2D`-Primitiven fuer Boden/Waende. `TileMapLayer`
  kommt, sobald echtes Biom-Tile-Art vorhanden ist (ab dem Biom-Meilenstein).
- **Kamera als Kind des Spielers:** Statt einem separaten Kamera-Rig-Node ist
  `Camera2D` direktes Kind von `Player`, mit `position_smoothing_enabled`.
  Raumgrenzen (`limit_*`) werden vom jeweiligen Raum-Skript zur Laufzeit
  gesetzt (`test_room.gd`). Das ist der idiomatische Godot-Ansatz fuer
  Top-Down-Spiele mit fester Kamera-Kind-Beziehung zum Spieler.

## Verifikation

Godot ist als CLI vorhanden (`Godot_v4.7.1-stable_win64_console.exe`). Vor
jedem Commit wird das Projekt headless geladen:

```
Godot_v4.7.1-stable_win64_console.exe --headless --path . --quit-after 20
```

Exit-Code 0 und keine `SCRIPT ERROR`/`ERROR`-Zeilen im Output gelten als
Mindestkriterium — ersetzt keinen manuellen Spieltest im Editor, faengt aber
Parse-/Lade-Fehler zuverlaessig vor jedem Push ab.

Hinweis: Beim allerersten headless-Lauf eines frischen Projekts (bevor der
Editor je geoeffnet wurde) meldet Godot faelschlich `Could not find type
"X" in the current scope` fuer `class_name`-Typen, weil der globale
Klassen-Cache noch fehlt. Ein einmaliger `--headless --editor --quit-after 8`
Lauf baut den Cache; danach verschwindet der Fehler. Das passiert beim
normalen Oeffnen im echten Editor automatisch und ist kein echter Bug.
