# Changelog

## [v0.1] — Spielbarer Kern

### Added

- Godot-4.7-Projektgrundgerüst (Compatibility-Renderer, Pixel-Art-Viewport
  480x270 mit Integer-Scaling)
- Autoloads: `EventBus`, `GameManager`, `ObjectPool`
- Basis-Komponenten: `HealthComponent`, `HitboxComponent`, `HurtboxComponent`
- Spieler: 8-Richtungs-Movement, Dash (Cooldown + kurze FSM: Idle/Move/Dash)
- Kamera (Kind des Spielers, Smoothing, raumgebundene Limits)
- Testraum (Boden/Waende als Primitiven, kein Combat)
- Vollstaendige lebende Dokumentation (dieses Verzeichnis)

## [v0.2] — Combat + erste Arena

### Added

- Gepooltes Projektil-System (`weapons/_shared/bullet.gd`, ueber `ObjectPool`)
- Startwaffe "Pistol" (Mauszielung, Dauerfeuer mit Cooldown, ohne
  Rarity/Evolution/Mods - das volle Waffensystem kommt mit v0.3)
- Chaser-Testgegner (`enemies/chaser/`): laeuft auf den Spieler zu,
  Kontaktschaden, gepoolt
- `EnemySpawner`: haelt eine feste Anzahl Gegner am Leben, respawnt verzoegert
- HUD (`ui/hud.tscn`): HP-Balken ueber `EventBus.player_health_changed`
- Neue Arena (`scenes/core/arena.tscn`, ersetzt `test_room.tscn`):
  TileMapLayer-Boden mit Grasvariation, Wand- und Deckungs-Tiles (Platzhalter,
  prozedural per Pillow generiert), 3 Deckungs-Cluster, 4 Gegner-Spawnpunkte
- `utilities/arena_bake.gd`: wiederverwendbares CLI-Tool, das TileMapLayer-
  Zellen ueber die echte Engine-API setzt statt das binaere Tile-Format von
  Hand zu kodieren
- Collision-Layer-Konvention (siehe TechnicalDesign.md): 6 benannte 2D-Physik-
  Layer fuer world/player/enemy Interaktionen

### Changed

- `HealthComponent` bekommt `reset()` fuer Wiederverwendung gepoolter Entitaeten
- `Player` sendet Health-Aenderungen jetzt ueber `EventBus` an die HUD

## [v0.3] — Weapons (in Arbeit)

### Added

- `WeaponData` (`resources/weapon_data.gd`): datengetriebenes Waffen-Schema
  (Level, Rarity, Basiswerte, Mods-/Synergie-Tag-Slots) mit
  `get_damage()`/`get_fire_rate()`-Skalierung
- `weapons/_shared/ranged_weapon.gd`: generische Fernkampf-Waffen-Logik,
  liest alle Werte aus `WeaponData` statt eigene Stat-Exports zu hardcoden;
  unterstuetzt Multi-Pellet-Streuung
- Zweite Startwaffe "Shotgun" (`weapons/shotgun/`): 4 Pellets, 30 Grad
  Streuung, Uncommon-Rarity - testet den Datenschicht-Pfad, den Pistol allein
  nicht abdeckt
- Erste Rarity-Stufen (Common/Uncommon/Rare/Epic/Legendary) mit
  Schadensmultiplikatoren, siehe Balancing.md

- `WeaponSlot` (`scripts/components/weapon_slot.gd`): wiederverwendbarer
  Waffen-Mountpoint (Composition, wie Health-/Hitbox-/HurtboxComponent),
  haelt/tauscht die aktive Waffen-Instanz zur Laufzeit ueber `equip()`

### Changed

- Pistol (`weapons/pistol/`) auf `WeaponData` umgestellt: `pistol.gd`
  entfernt, Verhalten kommt jetzt aus `ranged_weapon.gd` + `pistol_data.tres`
  (gleiche Werte wie zuvor, jetzt datengetrieben statt hartcodiert)
- `Player` ruestet seine Startwaffe jetzt ueber `WeaponSlot` + neues
  `@export var starting_weapon: PackedScene` aus (Default Pistol), statt
  Pistol als fest verdrahteten Kind-Node in `player.tscn` zu haben

### Bekannt offen

- Kein Runtime-Waffenwechsel/Pickup waehrend eines Runs - `WeaponSlot`
  unterstuetzt es technisch, es fehlt nur der Trigger dafuer
- v0.2 ist jetzt per PR (#1) gemerged; v0.3 laeuft auf eigenem Branch
  (`feature/v0.3-weapons`) weiter
