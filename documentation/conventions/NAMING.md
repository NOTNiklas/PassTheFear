# NAMING AND ID CONVENTIONS

Enforced by `tests/unit/test_data_integrity.gd`.

## Data ids
- Lowercase `snake_case`, regex `^[a-z][a-z0-9_]*$`, ASCII only, English (glossary for DE names).
- Unique per kind. The `.tres` file name equals the id: `data/skills/fireball.tres` → `skill_id = "fireball"`.
- Ids are **stable**: never rename an id that may be in a save. Renames go through an alias table in
  `DB`/`SaveManager.migrate` (needed for the class migration, ADR-0002).
- Prefixes inside a kind only where a second kind is linked by name: support items are
  `support_<support_id>`; class start passive nodes are `start_<class_id>`.
- Statuses, damage types, tags, stats: fixed vocabularies, lowercase (`fire`, `cold`, `lightning`,
  `chaos`, `physical`; `burn`, `poison`, `bleed`, `shock`, `freeze`, `chill`, `stun`).
- Planned kinds: `status_id`, `reaction_id`, `recipe_id`, `region_id`, `dungeon_id`, `boss_phase` ids
  follow the same rules.

## Assets (§46)
`<TYPE>_<Name>[_<Variant>].glb`, PascalCase name. Types: `CHR` playable character, `ENM` enemy,
`BOS` boss, `NPC`, `WPN` weapon, `ARM` armour piece, `ENV` environment piece, `PRP` prop, `VFX`,
`ICO` icon, `TEX` texture. Examples: `CHR_Warden.glb`, `ENM_Skeleton_Archer.glb`, `ENV_Ruin_Wall_A.glb`.
Every asset gets a registry row (Day 15). No random or tool-generated file names in `assets/`.

## Code
- Files `snake_case.gd`; `class_name` PascalCase; constants `UPPER_SNAKE`; private members `_prefix`.
- Signals past tense (`enemy_killed`, `status_applied`).
- New resources: `*Data`; new services: `*Service` (stateless/static) or `*Manager` (stateful autoload);
  per-actor components: noun (`Combatant`, `Hurtbox`, `StatusController`).
- Static typing everywhere; no `:=` on Variant expressions (Godot 4.7 treats it as an error).

## Tests
`tests/<category>/test_<system>.gd`, methods `test_<behaviour>()`; check messages describe the expectation.
