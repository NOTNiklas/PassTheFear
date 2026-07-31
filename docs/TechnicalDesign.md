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

## Datengetriebenes Waffensystem (ab v0.3)

`WeaponData` (`resources/weapon_data.gd`) ist die Schema-Basisklasse;
konkrete Waffen sind `.tres`-Instanzen im jeweiligen `weapons/<name>/`-
Ordner (z.B. `weapons/pistol/pistol_data.tres`). Das Verhalten selbst liegt
zentral in `weapons/_shared/ranged_weapon.gd` - eine einzelne generische
Fernkampf-Waffen-Szene, die `WeaponData` liest, statt dass jede Waffe ihr
eigenes fast-identisches Skript bekommt (siehe "Architektur-Grundprinzipien"
oben, "Daten statt Code fuer Content"). Neue Waffen brauchen dadurch in der
Regel nur eine neue `.tres`-Instanz + eine duenne `.tscn`, die
`ranged_weapon.gd` referenziert.

Ausgeruestet wird ueber `WeaponSlot` (`scripts/components/weapon_slot.gd`,
Composition-Component wie Health-/Hitbox-/HurtboxComponent): haelt genau
eine Waffen-Instanz, austauschbar zur Laufzeit per `equip(weapon_scene)`.
`Player` nutzt das ueber `@export var starting_weapon: PackedScene` -
neue Startwaffen brauchen dadurch keine Aenderung an `player.tscn`, nur
einen anderen Szenen-Verweis im Inspector.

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

Hinweis: `--script res://....gd`-Tools (wie `utilities/arena_bake.gd`)
duerfen keine Skripte laden/kompilieren, die Autoload-Singleton-Bezeichner
referenzieren (z.B. `ObjectPool`) - Autoloads sind in diesem CLI-Pfad beim
Skript-Compile-Zeitpunkt noch nicht registriert, das ergibt einen
`Identifier not found`-Compile-Fehler. Betrifft nur eigene `--script`-Tools,
nicht den normalen Spiellauf (`run/main_scene` initialisiert Autoloads vor
dem Laden jeder Szene).

## Collision-Layer-Konvention (ab v0.2)

2D-Physik-Layer sind projektweit fest benannt (siehe `project.godot`
`[layer_names]`), damit neue Waffen/Gegner konsistent eingebunden werden
koennen, ohne die Bedeutung jeder Zahl neu nachschlagen zu muessen:

| Layer | Name               | Traeger                                    |
|-------|---------------------|---------------------------------------------|
| 1     | `world`             | Waende/Deckung (StaticBody2D)               |
| 2     | `player_hurtbox`    | Spieler-Area2D, empfaengt Schaden           |
| 3     | `player_projectile` | Spieler-Projektile (Bullet)                 |
| 4     | `enemy_body`        | Physischer Gegner-Koerper (CharacterBody2D) |
| 5     | `enemy_hurtbox`     | Gegner-Area2D, empfaengt Schaden            |
| 6     | `enemy_hitbox`      | Kontaktschaden-Area2D des Gegners           |

Muster: Jede Waffe/jeder Gegner bekommt eine `HurtboxComponent` (empfangende
Seite, Layer `*_hurtbox`) und optional eine `HitboxComponent` (verursachende
Seite, Layer `*_projectile`/`*_hitbox`). Masken werden so gesetzt, dass nur
die jeweils gegnerische Seite getroffen wird (z.B. Bullet-Mask =
`world | enemy_hurtbox`, nie `player_hurtbox`).

## Gepooltes Combat-Muster (ab v0.2)

`Bullet` (`weapons/_shared/bullet.gd`) und `Chaser` (`enemies/chaser/chaser.gd`)
folgen demselben Reuse-Muster: eine `activate()`/`launch()`-Methode setzt
Position/Zustand beim Entnehmen aus dem `ObjectPool` zurueck, `_ready()`
verbindet Signale nur einmal (Godot ruft `_ready()` nicht erneut auf, wenn
ein Node aus dem Baum entfernt und spaeter wieder hinzugefuegt wird - exakt
das gewuenschte Verhalten fuer Pooling). `HealthComponent.reset()` existiert
aus demselben Grund. Neue Waffen/Gegner sollten dieses Muster uebernehmen
statt `instantiate()`/`queue_free()` direkt zu nutzen.

## Prozedurale Platzhalter-Tiles + Arena-Bake-Tool (ab v0.2)

Das Test-Arena-Tileset (`assets/sprites/placeholder/tileset_arena.png`) wird
per Pillow-Skript (`assets/sprites/placeholder/generate_tiles.py`) erzeugt -
keine externe Quelle, daher lizenzfrei und jederzeit reproduzierbar.

TileMapLayer-Zelldaten werden NICHT von Hand ins `.tscn`-Textformat kodiert
(das Format ist ein binaer gepacktes `PackedByteArray`, hohes Bruchrisiko
ohne Editor-Verifikation). Stattdessen setzt `utilities/arena_bake.gd` - ein
per `godot --headless --script ... --quit` ausfuehrbares Tool - die Zellen
ueber `TileMapLayer.set_cell()` (echte Engine-API) und speichert die Szene
per `PackedScene.pack()` + `ResourceSaver.save()` neu. Wiederverwendbar fuer
kuenftige Biom-Arenen. Physik-Kollision fuer Waende/Deckung laeuft bewusst
ueber separate `StaticBody2D`-Rechtecke, nicht ueber pro-Tile-Physik-Polygone
im TileSet (gleiche Risiko-Abwaegung).

Wichtig: neu hinzugefuegte Textur-Assets muessen vor dem Bake-Lauf importiert
sein, sonst wird der `ExtResource`-Verweis beim Neu-Speichern der Szene
stillschweigend entfernt. Import erzwingen mit:

```
Godot_*_console.exe --headless --import
```

(Ein reiner `--headless --editor --quit-after N`-Lauf importiert Texturen
nicht zuverlaessig - der Scan-Thread wird beim Quit abgebrochen, bevor der
Import abgeschlossen ist.)
