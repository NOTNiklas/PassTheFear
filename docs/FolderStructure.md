# Ordnerstruktur — Project Eclipse

```
PassTheFear/
├── project.godot
├── .gitignore
├── README.md
├── docs/               # lebende Dokumentation (dieses Verzeichnis)
├── autoload/           # Singletons: EventBus, GameManager, ObjectPool
├── scenes/core/        # Main-Szene, geteilte Kern-Szenen (Testraum)
├── scripts/components/ # wiederverwendbare Komponenten (Health/Hitbox/Hurtbox)
├── resources/          # Resource-BASISKLASSEN (Schema), keine Instanzen
├── characters/         # ein Unterordner pro Held (Szene+Skript zusammen)
├── weapons/            # ein Unterordner pro Waffe (Szene+Skript+.tres)
├── abilities/           # ein Unterordner pro Faehigkeit
├── enemies/            # ein Unterordner pro Gegnertyp
├── bosses/             # ein Unterordner pro Boss
├── items/              # ein Unterordner pro Item
├── ui/                 # HUD, Menüs, Level-Up-Screen
├── effects/            # VFX-Szenen (leichtgewichtig, keine schweren Shader)
├── audio/              # music/, sfx/
├── assets/             # rohe Sprites/Fonts (sprites/, fonts/)
├── save/               # Save-System (ab v0.9)
├── utilities/          # generische Helfer (Math, RNG-Wrapper)
└── tests/              # GUT-Tests (ab v0.3, sobald testbare Logik existiert)
```

## Begruendung

Die vom Studio-Team vorgegebene Struktur (Feature-Ordner pro Content-Typ:
`weapons/`, `enemies/`, `bosses/`, `abilities/`, `items/`) wird beibehalten —
sie ermoeglicht, dass eine neue Waffe komplett in einem Unterordner entsteht
(Szene, Skript, Stat-Resource zusammen), ohne durch drei getrennte
Top-Level-Ordner (scenes/scripts/resources) springen zu muessen. Ergaenzt um:

- **`autoload/`**: fehlte in der urspruenglichen Liste, ist aber fuer
  Event-Bus/Pooling/Game-State zwingend (siehe TechnicalDesign.md).
- **`characters/`**: Helden brauchen einen eigenen Ort, getrennt von
  `enemies/`.
- **`resources/`** ist bewusst nur Schema-Ebene (Basisklassen), nicht
  Ablageort fuer konkrete `.tres`-Dateien — die liegen beim jeweiligen
  Feature.

`tests/` existiert als Ordner, wird aber erst ab v0.3 mit dem GUT-Framework
befuellt (siehe Roadmap.md) — v0.1 hat keine testbare Logik jenseits von
Bewegung, die man spielend statt per Unit-Test verifiziert.

## Ergaenzung ab v0.2

- `weapons/_shared/` — von mehreren Waffen wiederverwendbare Basis-Szenen
  (z.B. `bullet.tscn`). Konkrete Waffen (`weapons/pistol/`) bleiben eigene
  Unterordner wie geplant.
- `utilities/arena_bake.gd` — wiederverwendbares CLI-Tool zum Erzeugen von
  TileMapLayer-Zelldaten ueber die echte Engine-API (siehe TechnicalDesign.md).
