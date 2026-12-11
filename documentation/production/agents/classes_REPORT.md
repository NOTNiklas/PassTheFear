# Class Designer (classes) – VS-02 report

Branch `worktree-agent-classes` (from `claude/bold-knuth-ehkjew` d4ae5af). Commits: 5d779d5 (engine +
data), 6325639 (docs + tests), 2c54657 (HQ characters, Warden review, loop bot fix), plus this report.

## Work steps

1. Generic class-mechanic layer: `ClassMechanic` base (factory, gain/spend/decay, HUD text/colour,
   `modify_activation` hook called by `AbilityRunner` after the resource spend). Combat Focus ported.
2. Arcanist: Arcane Energy resonance (alternate elements → chain, bonus, mana; Overload discharge that
   splits damage across the chain and inflicts up to two ailments). Skills Arcane Missiles (homing),
   Flame Rift (line ground target), Frost Prison (area freeze with own duration), Arcane Overload.
3. Shadowblade: Shadow Resonance (crit/marked/step/kill gains) and shadow copies that repeat Blood
   Blade on nearby enemies with the real class model as a translucent silhouette. Skills Shadow Thrust,
   Blood Blade, Phantom Step, Deadly Mark; reactions Phantom Burst (crit on Shadow Mark, new
   `critical_hit` trigger) and Blood Blaze (fire on bleed); Shadow Mark now +10 % damage taken.
4. Engine features added on the way: projectile homing, `ground_shape = line`, per-skill
   `status_duration`, `extra_status`, damage split (`split_types`), `status_override`, `hit_blocked`
   event, skill VFX styles (`SkillVfx`), procedural sounds `arcane` / `shadow`.
5. Data (tools/gen_data.py): classes, 8 skills, 3 items (Resonant Rod, Shade Dagger, Nightglass Dirk),
   2 reactions, class areas + mastery notables for all three core classes in the passive tree; class
   starts are class-locked.
6. Meshy HQ characters for both classes (t-pose draft → texture → rig → 7 clips + rig running → merge
   → AssetCheck → registry `class:arcanist` / `class:shadowblade`).
7. VS-02f Warden review with small fixes and documented big gaps (WARDEN.md).
8. Tests (20 new) and loop/balance runs; loop bot fix for backward escapes.

## DEVELOPMENT REPORT

- **Day/block:** VS-02, 2026-12-11.
- **Goal:** Arcanist and Shadowblade fully playable core classes; Warden reviewed.
- **Implemented features:** see work steps 1–7. Class selection lists 9 classes (core first:
  warden, arcanist, shadowblade); HUD shows each mechanic's bar, colour and text; main menu shows the
  mechanic description.
- **Changed/new files:** new `scripts/classes/{class_mechanic,arcane_energy,shadow_resonance,
  shadow_copy}.gd`, `scripts/abilities/skill_vfx.gd`, `tests/support/class_arena.gd`,
  `tests/integration/test_{arcanist,shadowblade}.gd`, `documentation/gameplay/classes/{ARCANIST,
  SHADOWBLADE}.md`, `assets/characters/meshy/CHR_{Arcanist,Shadowblade}_HQ.*`; changed
  `scripts/classes/combat_focus.gd`, `scripts/abilities/{skill_definition,skill_executor,
  ability_runner}.gd`, `scripts/progression/{class_definition,passive_tree_data}.gd`, `tools/gen_data.py`
  and generated `data/**`, `WARDEN.md`, `test_warden.gd`.
  **Outside my ownership (kept small):** `scripts/player/player.gd`, `scripts/ui/{hud,main_menu,ui_kit}.gd`,
  `scripts/core/{combat_events,db,sfx}.gd`, `scripts/combat/{damage_service,hit_data,projectile}.gd`,
  `scripts/reactions/reaction_manager.gd`, `data/items/*`, `data/reactions/*`,
  `data/status_effects/mark_shadow.tres`, `data/passive_tree*`, `tests/unit/{test_status_effects,
  test_data_integrity}.gd`, `tests/integration/loop_driver.gd`, `assets/asset_registry.json` (two
  additive entries), `assets/characters/meshy/` (two new characters).
- **Successful tests:** full suite 208 passed / 0 failed (173 scripts). Loop driver
  `LOOP=1 LOOP_CLASSES=arcanist,shadowblade,mercenary`: 0 failures – Arcanist 14 kills, 0 deaths,
  boss 43 s, 4 assists; Shadowblade 14 kills, 0 deaths, boss 153 s, 9 assists; Mercenary (shares Smoke
  Dash) 0 failures. AssetCheck: both characters 1.80 m, ~15.7k tris, 1 material, 2048 tex, 28 bones,
  8 clips, LOD – 0 failing. Balance (BALANCE=1, 20 s forest): Arcanist 17 kills / 39.2 dps / 23 taken;
  Shadowblade 9 / 19.0 / 77; Warden 9 / 24.7 / 38; Warrior 9 / 20.1 / 38; Sorcerer 12 / 38.6 / 72.
- **Failed tests (and resolved):** first loop run failed the Shadowblade boss (bot stuck approaching
  for Smoke Dash, range −6, while the boss regenerated) → driver fix. Warden counter test failed only in
  the full suite because other suites leave a `"test"` stat source (block −1000) on `GameState.stats`
  → the test removes it.
- **Fixed bugs:** loop bot stall on negative-range skills (also affected the Mercenary); typed-variant
  parse error in `_ground_target`.
- **Open problems:** Shadowblade is the weakest core class in the probe (19 dps, 77 taken; the probe
  does not sequence mark → crit → Blood Blade); boss takes 150 s in the loop. Candidate tuning: Shadow
  Thrust weapon ×1.2 → ×1.35 or +5 % base crit on the Shade Dagger – needs a design pass with real play.
  Mastery choice (3 per class) is only a VS hook (one notable each). Warden: leap movement for Ground
  Breaker and an active guard skill (WARDEN.md). Pre-existing: three suites leak a `"test"` stat source
  onto `GameState.stats` (owners: enemy/boss tests).
- **Technical risks:** shadow copies instance the full class model (≤ 3 per Blood Blade, 0.75 s life);
  fine at 145 fps in the loop, watch in big packs. `modify_activation` runs before use time, so a
  cancelled action still consumes resonance.
- **Architecture changes:** `ClassMechanic` base + factory replaces Warden-specific Focus wiring;
  player HUD and AbilityRunner only use the base API. New combat event `hit_blocked`; new reaction
  trigger `critical_hit`.
- **Performance:** loop 143–145 fps headless; no new per-frame allocations beyond VFX lifetimes.
- **Next block:** Shadowblade tuning with a human playtest, mastery choice system, Warden leap.
- **Acceptance status:** VS-02a–f done; ready to merge (open items above are tuning/post-VS).

Meshy credits spent: 84 of 160 (2 × 5 drafts, 2 × 10 textures, 2 rig checks, 2 × 5 rigs, 14 × 3 clips);
balance stayed far above the 500 reserve.
