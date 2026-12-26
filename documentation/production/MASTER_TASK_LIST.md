# MASTER TASK LIST – ASHEN COVENANT

Statuses: NOT_STARTED · IN_PROGRESS · BLOCKED · REVIEW · COMPLETED.
Rule (§81): no task is skipped without a written reason; BLOCKED tasks name cause and proposed fix.
"Existing" marks work already present from the prototype that must be verified/aligned, not rewritten.

Last update: 2026-12-10 (Day 5)

## Technical Spike (Days 1–20)

### Day 1 – Project analysis and technical planning
| ID | Task | Status | Notes |
|---|---|---|---|
| D01-01 | Inspect repository, Godot version, scenes, scripts, config, assets, tests | COMPLETED | PROJECT_AUDIT.md |
| D01-02 | Verify MCP/asset integrations without changing the workflow | COMPLETED | Meshy: balance/account read-only |
| D01-03 | Performance baseline probe (`PERF=1`) | COMPLETED | `tests/perf_driver.gd` |
| D01-04 | PROJECT_AUDIT.md | COMPLETED | production/ |
| D01-05 | TECHNICAL_ARCHITECTURE.md | COMPLETED | architecture/ |
| D01-06 | SYSTEM_DEPENDENCIES.md | COMPLETED | architecture/ |
| D01-07 | RISK_REGISTER.md | COMPLETED | production/ |
| D01-08 | ADR-0001…0005 | COMPLETED | architecture/decisions/ |
| D01-09 | MASTER_TASK_LIST.md, DEVELOPMENT_LOG.md | COMPLETED | production/ |
| D01-10 | Concrete Day 2 plan | COMPLETED | production/DAY_02_PLAN.md |

### Day 2 – Project foundation
| ID | Task | Status | Notes |
|---|---|---|---|
| D02-01 | Review core directories; document folder ownership | COMPLETED | conventions/PROJECT_STRUCTURE.md |
| D02-02 | Global system responsibilities (autoload contracts) | COMPLETED | architecture/SYSTEM_RESPONSIBILITIES.md |
| D02-03 | Data resource definitions (existing + planned schemas) | COMPLETED | architecture/DATA_RESOURCES.md (generated field tables) |
| D02-04 | ID conventions + validator (`tools/validate_data` / test) | COMPLETED | conventions/NAMING.md + tests/unit/test_data_integrity.gd (6 checks, all green) |
| D02-05 | Error handling policy | COMPLETED | conventions/ERROR_HANDLING.md |
| D02-06 | Logging: `Log` helper with levels/channels + tests | COMPLETED | scripts/core/log.gd + tests/unit/test_log.gd; adopted in DB + SaveManager |
| D02-07 | Test structure: unit/integration/regression/performance + runner discovery | COMPLETED | tests/{unit,integration,regression,performance}; conventions/TESTING.md |
| D02-08 | Documentation structure + index; old docs/PLAN.md points to new docs | COMPLETED | documentation/README.md; docs/PLAN.md + README point to it |
| D02-09 | Rename project to Ashen Covenant (title, menu, README); save path migration | COMPLETED | project name/menu/README; SaveManager imports legacy saves (regression test) |
| D02-10 | Performance budgets document | COMPLETED | architecture/PERFORMANCE_BUDGETS.md; PERF=1 prints BUDGET lines |
| D02-11 | Glossary DE↔EN | COMPLETED | gameplay/GLOSSARY.md |

### Day 3 – Character controller
| ID | Task | Status | Notes |
|---|---|---|---|
| D03-01 | CharacterBody3D movement (existing) – verify, extract `PlayerMovement` component | COMPLETED | PlayerMotor extracted; regression test_movement_speed_and_direction |
| D03-02 | Camera (existing `IsoCameraRig`) – verify, settings for distance | COMPLETED | IsoCameraRig.set_distance (clamped) + test |
| D03-03 | Mouse aim (existing) | COMPLETED | cursor snap via PlayerInput.snap_to_cursor |
| D03-04 | Controller input: right-stick aim, skill buttons, auto-target | COMPLETED | right-stick aim actions, `PlayerInput.aim_stick`/`pick_target` (70° cone); status corrected Day 6 |
| D03-05 | Dodge (existing) – verify i-frames, distance, cancel rules | COMPLETED | distance/i-frames/cooldown regression + unit tests; dodge cancels skill recovery |
| D03-06 | Animation state machine (explicit states instead of ad-hoc play calls) | COMPLETED | `AnimStateMachine` priorities DEAD>DODGE>ACTION>HIT>RUN/IDLE; status corrected Day 6 |
| D03-07 | Movement regression tests | COMPLETED | `tests/integration/test_player_controller.gd`; status corrected Day 6 |

### Day 4 – Combat foundation
| ID | Task | Status | Notes |
|---|---|---|---|
| D04-01 | Basic attack (existing) – verify | COMPLETED | basic attack verified through new hit path (test_combat) |
| D04-02 | Hitbox / Hurtbox components | COMPLETED | Hurtbox/HitQuery/Hitbox; all hit paths migrated off group scans |
| D04-03 | Action phases (startup/active/recovery, hit window, cancel rules) | COMPLETED | AbilityRunner phases STARTUP/ACTIVE/RECOVERY; dodge cancel rules |
| D04-04 | Damage calculation (existing `DamageService`) – unit tests extended | COMPLETED | DamageService unchanged; existing unit tests + integration tests |
| D04-05 | Hit reactions (stagger, flash, knockback) | COMPLETED | knockback, crit hit-stop (local), flash, stagger |
| D04-06 | Enemy life, death, loot trigger (existing) – tests | COMPLETED | death event, hurtbox disabled, no corpse hits (test) |
| D04-07 | Combat integration tests | COMPLETED | `tests/integration/test_combat.gd` (8 tests); status corrected Day 6 |

### Day 5 – Skill engine
| ID | Task | Status | Notes |
|---|---|---|---|
| D05-01 | SkillData fields per §17 (level, scaling attributes, modifier slots, cast time) | COMPLETED | fields per §17 (levels, scaling attributes, modifier slots, delivery); KNOWN_TAGS |
| D05-02 | SkillManager (AbilityRunner) – resource cost, cooldown, cast time, tags | COMPLETED | AbilityRunner cost/cooldown/cast speed/phases; activation_mods |
| D05-03 | Skill level progression | COMPLETED | `GameState.skill_level()`, `level_damage_mult`, `mana_cost_at`; status corrected Day 6 |
| D05-04 | First three skills fully data-driven + tests | COMPLETED | `test_new_skills_from_data_only` (three data-only skills); status corrected Day 6 |

### Day 6 – Status effect system
| ID | Task | Status | Notes |
|---|---|---|---|
| D06-01 | StatusEffectData resource | COMPLETED | `scripts/status/status_effect_data.gd`, 12 resources in `data/status_effects/` (gen_data.py) |
| D06-02 | StatusManager / per-combatant StatusController | COMPLETED | `StatusController` per `Combatant` (facade kept), ticked by StatusService 10 Hz |
| D06-03 | Burn, poison, slow, freeze, bleed, marks | COMPLETED | burn, poison, bleed, chill, freeze, stun, shock + brittle, wet, mark_shadow/blood/soul |
| D06-04 | Duration and stacking rules | COMPLETED | stack rules strongest / independent / stacks, max_stacks, boss duration mult, immunity |
| D06-05 | CombatEvents dispatcher (OnStatusApplied/Expired …) | COMPLETED | `CombatEvents` autoload: priorities, depth guard MAX_DEPTH 4, drop counter |
| D06-06 | Tests (regression for existing ailments + new) | COMPLETED | `tests/regression/test_status_regression.gd` (6, written before the refactor), `tests/unit/test_status_effects.gd` (8) |

### Day 7 – Elemental reaction engine
| ID | Task | Status | Notes |
|---|---|---|---|
| D07-01 | ReactionData + ReactionManager | COMPLETED | `ReactionData` (`scripts/reactions/`), `ReactionManager` autoload, `ReactionZone`; 5 resources |
| D07-02 | Priorities, trigger rules | COMPLETED | triggers hit/status_applied, priority (one reaction per event+target), per-target cooldown |
| D07-03 | Fire+Poison (toxic burn), Ice shatter, Water+Lightning (electric field) | COMPLETED | toxic_burn, shatter, electrified_ground (+ steam_burst, overload) |
| D07-04 | Loop protection | COMPLETED | event depth guard + max_chain_depth + cooldown; cyclic-definition test |
| D07-05 | Integration tests | COMPLETED | `tests/integration/test_reactions.gd` (9) + world spread test in test_combat |

### Day 8 – Skill modifiers
| ID | Task | Status | Notes |
|---|---|---|---|
| D08-01 | SkillModifierData with families (morph/element/trigger/echo/sacrifice) | COMPLETED | `SupportDefinition.family` + typed family fields; 9 new modifiers (2 morph, 3 element, 2 trigger, 1 echo, 1 sacrifice) |
| D08-02 | Compatibility rules (tags) | COMPLETED | tags + `allowed_behaviors` + one modifier per family; `GameState.socket_problem()` reasons |
| D08-03 | Modifier management (slots, UI hook) | COMPLETED | skills panel shows family badge and greyed-out gems with the reason |
| D08-04 | ≥ 3 skills with distinct working variants + tests | COMPLETED | Ember Lance (morph, sacrifice), Glacial Burst (bolt morph, echo, trigger, tidal), Storm Arc (reaction combo) – `test_skill_modifiers.gd` |

### Day 9 – Attributes and passives
| ID | Task | Status | Notes |
|---|---|---|---|
| D09-01 | Attribute system Str/Dex/Int/Vit/Will + derived stats | COMPLETED | `AttributeRules` (single source of formulas), `vit`/`will` stats, class bases; Willpower shortens statuses |
| D09-02 | PassiveNodeData, tree structure, prerequisites | COMPLETED | `PassiveNodeData` typed view (kinds start/attribute/minor/notable/keystone, `more_stats`); name-based keystone hack removed |
| D09-03 | Point allocation, respec basis, class start positions | COMPLETED | existing allocate/refund (connectivity-checked) and class starts; reachability tested for all 6 starts |
| D09-04 | Tests | COMPLETED | `tests/unit/test_attributes_passives.gd` (6) |

### Day 10 – First playable class (Warden)
| ID | Task | Status | Notes |
|---|---|---|---|
| D10-01 | Warden data, start attributes | COMPLETED | `data/classes/warden.tres` (roster core; Str 24 Dex 10 Int 8 Vit 16 Will 12), start node beside the Warrior |
| D10-02 | Class mechanic Combat Focus | COMPLETED | `CombatFocus` (scripts/classes/): gain on melee hits/hits taken/taunts, idle decay, spend; HUD bar |
| D10-03 | Four actives: Shattering Blow, Ironskin, Challenging Shout, Ground Breaker | COMPLETED | shattering_blow, ironskin, challenging_shout (taunt), ground_breaker (brittle) – `spend_bonus` data |
| D10-04 | First class passives, modifiers, test equipment | COMPLETED | class passives = shared tree from start_warden; modifiers apply (families); starting gear sword+shield |
| D10-05 | Integration: full small combat loop | COMPLETED | `tests/integration/test_warden.gd` combat loop; seeded balance run (dps 23.0, reproducible) |

### Day 11 – Enemy AI
| ID | Task | Status | Notes |
|---|---|---|---|
| D11-01 | EnemyData archetypes; state machine as components | COMPLETED | `EnemyBrain` per archetype + `EnemyMotor` + `EnemyLifeBar`; Enemy keeps the shared state machine (boss overrides intact) |
| D11-02 | Melee, ranged (existing), support (new) | COMPLETED | melee/ranged unchanged (regression tests first); support archetype + Ashen Chanter (heal 15 %, Warded) |
| D11-03 | Aggro, target tracking, telegraphs (existing) | COMPLETED | existing aggro/telegraphs kept; taunt lock (Day 10); support target-flee |
| D11-04 | AI update budget + spatial separation | COMPLETED | `enemy_ai_ms` probe + 2 ms budget; staggered separation, resting-body sleep: 2.9 → 1.7 ms |
| D11-05 | Tests | COMPLETED | `tests/regression/test_enemy_ai_regression.gd` (5), `tests/integration/test_enemy_archetypes.gd` (4) |

### Day 12 – Elite and boss
| ID | Task | Status | Notes |
|---|---|---|---|
| D12-01 | Elite modifiers (existing rarity system) | COMPLETED | 5 `EliteModifierData`; magic 1 / rare 2; stats, windup, on-hit status, death explosion, name label |
| D12-02 | Generic BossController + BossPhaseData | COMPLETED | `Boss` + `BossData`/`BossPhaseData`; Hollow King ported with identical numbers (regression test first) |
| D12-03 | Attack patterns, telegraphs, status interactions, rewards, arena | COMPLETED | pattern library cleave/slam/rifts; taunt immunity; loot from BossData; arena seal via CombatEvents |
| D12-04 | Tests | COMPLETED | `test_boss_regression.gd` (3), `test_bosses_elites.gd` (7), data integrity, smoke seal checks |

### Day 13 – Inventory and loot
| ID | Task | Status | Notes |
|---|---|---|---|
| D13-01 | Rarities ×6, Artifact slot, item comparison | COMPLETED | Common…Mythic, `artifact` slot + 3 bases, `ItemCompare` deltas in tooltip (rings fixed), save schema 2 |
| D13-02 | Affix config by item type/rarity/level | COMPLETED | `AFFIX_RULES`, `min_rarity`, 4 new affixes (plan list complete), Epic tier bias |
| D13-03 | Stash UI + trader UI in hub | COMPLETED | `ServicePanel`, hub stash + trader service points, right-click store/sell |
| D13-04 | Tests | COMPLETED | `test_itemization.gd` (9), `test_loot_services.gd` (4), integrity, smoke; `runner.expect_near` fix |
| D13-05 | Legendary effects as data | COMPLETED | Heart of the Last King (`ember_heart`), The Bone Pact (`bone_pact`); DoT kill events |

### Day 14 – Crafting
| ID | Task | Status | Notes |
|---|---|---|---|
| D14-01 | Crafting data, materials (Ash Shards, Rune Dust, Soul Essence, …) | COMPLETED | `CraftingRecipeData` (9 smithy recipes), 6 materials with level-gated drops, salvage |
| D14-02 | Affix modify/add/remove, upgrade, validation | COMPLETED | `CraftingService` check/craft (atomic), Awaken/Ennoble/Exalt, Temper/Grind/Hone/Recall/Reforge, Improve |
| D14-03 | Forge menu | COMPLETED | hub smithy service point, `ServicePanel` mode `smithy`, disabled buttons with reasons |
| D14-04 | Tests | COMPLETED | `test_crafting.gd` (7), crafting integrity, smoke smithy step |

### Day 15 – Meshy asset integration
| ID | Task | Status | Notes |
|---|---|---|---|
| D15-01 | Asset standards + registry + validator | COMPLETED | `ASSET_STANDARDS.md`, `AssetCheck` + `tools/asset_check.gd`, `assets/asset_registry.json` (§46 metadata), `AssetRegistry` with procedural fallback |
| D15-02 | Character, enemy, weapon from Meshy | COMPLETED | Warden HQ (8 clips), Skeleton HQ (5 clips), Ashblade (PBR) – 103 credits, 2 997 left |
| D15-03 | Materials, scale, collisions, rig, animations, LODs | COMPLETED | 1 material each, 1.85/1.80/1.0 m, capsules unchanged, 28-bone rig, clips merged in Blender (root motion stripped), Godot LODs; perf compared |

### Day 16 – VFX and audio
| ID | Task | Status | Notes |
|---|---|---|---|
| D16-01 | Fire/ice/lightning/hit/dodge/skill/boss VFX + pooling | COMPLETED | `FeedbackCue` data (24 cues), `Feedback` autoload, `Vfx` pool (≈ 90 % reuse), streak/pillar shapes; audit in VFX_AND_AUDIO.md |
| D16-02 | Audio events, buses, music | COMPLETED | 7 new sounds, voice limits, `Music` autoload: ambience per area + explore/combat/boss music |
| D16-03 | Quality tiers, performance check | COMPLETED | Low/Medium/High caps (live 32/64/128, particles 250/500/1 000), `fx_<tier>` perf stress all PASS |

### Day 17 – UI and character menus
| ID | Task | Status | Notes |
|---|---|---|---|
| D17-01 | HUD, skill bar, inventory, character, tree (existing) – align | COMPLETED | audit in UI_AND_MENUS.md; shared tooltips, layout pinning |
| D17-02 | Attribute overview, tooltip system, UI scaling, settings menu, gamepad navigation | COMPLETED | `Tooltips`/`TooltipText`, `Settings`/`SettingsPanel`, `UILayout`, `GamepadCursor`, test_ui_menus |

### Day 18 – Save and load
| ID | Task | Status | Notes |
|---|---|---|---|
| D18-01 | Save character, inventory, skills, passives, quests (existing) + world progress | COMPLETED | `GameState.world` (boss kills, visited areas, counters), exact spawn point; round trip for every class |
| D18-02 | Versioning/migration, error handling, tests | COMPLETED | schema v3, fixtures v1/v2, `.bak` fallback, read-back check, id validation with notes, autosave points, test_save_load (SAVE_SYSTEM.md) |

### Day 19 – Vertical arena
| ID | Task | Status | Notes |
|---|---|---|---|
| D19-01 | Test area with packs, elite, boss, loot, crafting, save/load – full loop | COMPLETED | Ember Crucible + Cinder Abbot (data only), loop_driver: 7/7 classes complete the loop (assisted); unassisted balance finding R-33; VERTICAL_ARENA.md |

### Day 20 – Technical spike close
| ID | Task | Status | Notes |
|---|---|---|---|
| D20-01 | All system tests, regression, profiling, memory | COMPLETED | suite 5× 168/168, smoke/input/loop/perf drivers pass, perf 0 warnings in 4 areas, memory flat over 4 area cycles; driver save-slot isolation; perf driver fixed (SPIKE_CLOSE.md §2–4) |
| D20-02 | Technical debt and closing documentation; web export test | COMPLETED | TECH_DEBT.md (P0–P3), architecture review fixes, web export runs in Chromium after the export-bug workaround (R-34); SPIKE_CLOSE.md: GO for the vertical slice |

## Vertical Slice (after Day 20)
| ID | Task | Status |
|---|---|---|
| VS-01 | Region Ashmark (hub, outdoor area, dungeon, elite area, main boss) | COMPLETED |
| VS-01a | Authored area layouts: layout markers with editor preview, porter, hub + crucible ported, tests (AREA_LAYOUT.md) | COMPLETED |
| VS-01b | Static batching (MultiMesh) for repeated props, rendered draw-call measurement (A-06) | COMPLETED |
| VS-01s | Region systems: ground tiles, random packs, waypoints, levers/interact objects, doors with requirements, events (waves), hazards, NPC markers, quest objective types and quest items (REGION_ASHMARK.md §5, REGION_SYSTEMS.md) | COMPLETED |
| VS-01k | Region asset kits (Blender): ground tiles, village, fortress, mine, nature/cliffs; baked flat meshes (REGION_ASHMARK.md §6.1); ground textures + anti-tiling ground shader done in VS-01s; 55 pieces, shared material library, KitCatalog (asset_pipeline/KIT_REFERENCE.md) | COMPLETED |
| VS-01c | Ashmark hub Ashfall Camp rebuilt (vendor, smithy, shrine, quest givers, stash, waypoint, gate); layout composer, soft-edged ground (AREA_LAYOUT §3b) | COMPLETED |
| VS-01d | The Cinder Fields: outdoor area with Hollowbrook, bell event, waypoint, exits | COMPLETED |
| VS-01e | The Smoldering Mines: dungeon with levers, gate, hazards, Slag Overseer, Keep Sigil | COMPLETED |
| VS-01f | The Broken Ramparts: elite area, Ashbound Knights, 3 Knight-Captains, beacon | COMPLETED |
| VS-01g | The Ashen Keep: the Ash King (own model, 3 phases); region loop driver Q1–Q4 | COMPLETED |
| VS-02 | Classes Warden, Arcanist, Shadowblade | COMPLETED (classes agent, merged; Shadowblade tuning and full masteries post-VS) |
| VS-03 | Quests, NPCs, dialogues: Ashmark chain Q1–Q4 and S1 with a decision (NPC fate), dialogue trees, flag greetings, quest log groups (QUESTS_AND_DIALOGUE.md) | COMPLETED |
| VS-04 | Controller support complete: device-aware prompts, focus menus, A presses, rumble and vibration setting, random name (UI_AND_MENUS §6) | COMPLETED |
| VS-05 | Own art direction for the whole UI: style guide, item, skill, support, status and currency icons, UI frames and panels, own font (owner request, 2026-12-11) | COMPLETED (art agent, merged) |
| VS-ACC | Vertical Slice acceptance: dev portals and the Hollow King quest removed, B-04/B-05/B-06 fixed, area ambience, full region run for 3 classes, perf (VS_ACCEPTANCE.md) | COMPLETED (conditions V-1/V-2 for the owner: play-test, GPU) |

#### VS-05 – UI and icon art direction (added on the owner's request)
The master plan only names an `Icon` data field; the owner asked that UI, icons, items – everything –
get its own icons and its own style. Approach (recommendation, see DEVELOPMENT_LOG "VS-05 proposal"):
| ID | Task | Status |
|---|---|---|
| VS-05a | Style guide: palette, materials (ash, ember, tarnished bronze), frame shapes, icon rules (silhouette, 3/4 view, light from top left, one accent colour per damage type), font choice (OFL licence, wide glyph coverage – also fixes B-08) | COMPLETED |
| VS-05b | Item icons rendered from the item 3D models (Blender bpy: fixed camera, light rig, rim light, transparent background, 256 px); items without a model get a model or a generated icon | COMPLETED |
| VS-05c | Skill, support, status and currency icons generated as 2D images (Meshy text-to-image, one fixed style prompt, a master style image, then image-to-image for the rest), graded to the palette and framed by script | COMPLETED |
| VS-05d | UI chrome: panel, slot, button, bar and tooltip frames as 9-slice textures (generated base + scripted clean-up), theme resource replacing the flat UIKit colours | COMPLETED |
| VS-05e | Integration: `icon` texture fields on item/skill/support data with letter-glyph fallback, icon atlas, tests (every data entry has an icon, texture size budget), web check | COMPLETED |

## Full production (after Vertical Slice)
Shadowblade → Arcanist → Summoner → Ranger → Runeknight → Bloodbinder full builds; tree expansion;
regions II–VII; campaign; endgame (Fragment Web); balancing; optimisation. Each region gets its own
production plan.

| ID | Task | Status |
|---|---|---|
| FP-01 | Shadowblade full build: learnable skills (Venom Fan L4, Umbral Cascade L8, `ClassDefinition.learnable_skills`), three exclusive masteries with capstones (Nightstalker: step marks + step reset; Venom Master: venom burst; Phantom + Legion of Shade), mastery exclusivity in tree/UI/tooltip, icons, tests, SHADOWBLADE.md | COMPLETED |
| FP-02 | Arcanist full build: learnable skills (Rime Shards L4, Tempest Sigil L8), Cryomancer (shatter) and Stormcaller (storm bolt) masteries beside Pyromancer, three capstones, mechanic switches hidden from stat lines, icons, tests, ARCANIST.md | COMPLETED |
| FP-03 | Summoner (core roster class 4): Soul Energy mechanic (kills, minion kills, Soul Marks, drain hits; remains of the dead), skills Skeleton Warden / Soul Drain / Bone Explosion / Army of the Dead, `Minions` service (caps, lasting and temporary minions), masteries Necromancer / Soulweaver / Bonecaller with capstones, risen soldier and skeleton warden enemies-as-minions, icons, HQ Meshy character (8 clips), tests, SUMMONER.md | COMPLETED |
| FP-04 | Ranger (core roster class 5, promoted in place per ADR-0002): Hunter's Instinct (hits, long shots ≥ 9 m, crits, Hunter's Marks, quarry kills, sprung traps), skills Piercing Shot / Explosive Arrow (`impact_radius`) / Poison Trap (new `trap` behaviour, `Trap` node, `trap_triggered` event) / Volley (spender), prototype bow skills learnable, masteries Sharpshooter / Trapper / Elemental Hunter with capstones, tree label fixes, icons, HQ Meshy character, tests, RANGER.md | COMPLETED |
| FP-05 | Runeknight (core roster class 6, new per ADR-0002): runes (`Rune` node: Force / Storm / Ward, 2.2 m, 10 s, cap 5), Rune Resonance (etching, links ≤ 6 m, hits in runes, conducted bolts), skills Rune Strike (empowered by runes underfoot) / Lightning Blade (conducts through runes) / Arcane Shield (new Combatant barrier + Ward rune) / Rune Circle (spender, detonates runes, bursts scale with rune count), masteries Runebreaker / Aegis / Stormblade with capstones, tree start at 36°, class screen for 11 classes, icons, HQ Meshy character, rune gallery shot, tests, RUNEKNIGHT.md | COMPLETED |
| FP-06 | Bloodbinder (core roster class 7, new per ADR-0002): Crimson Pact (blood exchange – missing mana paid with life, `ClassMechanic.pay_shortfall`; Vitae from spent and overflowing life; pact kills give life back), skills Life Theft (chain, heals, overflow → Vitae) / Plague Wave (poison line, Vitae spender) / Blood Rite (paid with 8 % life via new `SkillDefinition.life_cost_pct`, mana back) / Sacrificial Pact (curse `pact_bound`, new status kind `dot_taken`, Vitae spender), masteries Blood Mage / Plaguelord (contagion) / Pactbreaker (bursts, spend heals) with capstones, tree start at 96°, class screen for 12 classes, icons, HQ Meshy character, loop driver affordability, tests, BLOODBINDER.md | COMPLETED |
| FP-07 | Passive tree expansion (Master Plan §77 "Talentbaum erweitern", §25–§28): 159 → 202 nodes. Warden masteries Warmaster (War Rhythm, Counter readies the shout) / Earthbreaker (aftershock + Brittle) and the Bastion capstone. Covenant Ring: six sectors with the §26 notables (Elemental Dominance, Red Communion, Arcane Circulation, Glowing Soul, Flame Mastery, Volcanic Heart). §27 keystones Cold Perfection / Undying Pact / Lord of Shadows. Engine: per-type more damage, healing received, % life regen, reaction damage, per-status duration, fire spell area/cost, elemental mana leech. Dead `area_inc` stat fixed on 8 nodes, dead-stat audit test, full respec, label culling, adjacency cache. Tests, PASSIVE_TREE.md | COMPLETED |
| FP-08 | Skill variants for every class skill (Master Plan §77 "Alle Skillvarianten erweitern"): 17 → 53 modifiers. 17 new generic variants (melee/slam/close morphs, frost and umbral infusions, Riposte / Bloodlust / Last Stand / Grave Call triggers, duration, movement, minion, trap, dash-echo and life-cost variants) and 19 signature variants with `required_skills` (five for the Flame Rift, at least two per class). Engine: ground linger/travel/eruption, dash bursts, minion cap and damage, trap rings, duration scaling, defensive trigger events `hit_blocked` / `low_life`. 36 Meshy ability icons, 36 Blender rune-stone item icons, SKILL_MODIFIERS.md, tests | COMPLETED |
| FP-09 | Region II – The Bloodwood (production plan: gameplay/REGION_BLOODWOOD.md) | COMPLETED |
| FP-09a | Region II production plan: areas, enemies, bosses, dungeon, quests, regional mechanics (Blight, Regrowth, Bloodblooms), assets and credit budget, build order | COMPLETED |
| FP-09b | Bloodwood kit (Blender): 22 pieces (trees, giant and hollow tree, thorns, bloom, fungi, bog dressing, boardwalk, lantern, standing stone, Root dungeon set), 14 library materials, 6 ground ids, Bloodwood light preset, catalog colliders, bake, gallery light option | COMPLETED |
| FP-09c | Regional systems: Blight status/hazard, cleansing lantern, heart sac, regrowth, death burst | COMPLETED |
| FP-09d | Enemies: Thornling, Blood Ravager, Sporebloat (Meshy) + Briar Spitter, Rootbound Druid | COMPLETED |
| FP-09e | Areas: Thornwatch, the Bleeding Glade, east road from Ashfall Camp | COMPLETED |
| FP-09f | Areas: the Rotmire (three cleansing lanterns, thorn-walled Mire Matron → Heartwood Ember), the Hollow Root (six chambers, heart sacs, Sphincter, nursery ambush) + Gnarlmaw (Meshy, 2 phases → Thornheart Seed), Glade portals | COMPLETED |
| FP-09g | The Thornheart (thorn gate needs Ember + Seed, beating hero heart, way in from the Hollow Root) + the Mother of the Thornheart (Meshy, 3 phases: volley, blight pools, blight edge) | COMPLETED |
| FP-09h | Quests Q5–Q9, S2, NPC quest lines, uniques; quest gem/recipe rewards, collect objective, unique effects (systems agent); Region II loop driver `REGION=2` with save round trip | COMPLETED |
| FP-10 | Region III – The Sunken Crown (production plan: gameplay/REGION_SUNKEN_CROWN.md) | COMPLETED |
| FP-10a | Region III plan; water hazards (current, whirlpool, Wet, sluice off-flag, maelstrom boss edge); enemies Drowned Courtier, Tidecaller, Reef Stalker (Meshy) + Sunken Crownguard, Brine Bloat, Pearl Archivist (reuses) | COMPLETED |
| FP-10b | Sunken Crown kit (Blender): 23 pieces (columns, arch, walls, slab, stairs, mage-king statues, obelisk, brazier, pearl altar, sluice, vault door, treasure, wreck, kelp, coral, shells, barnacle rock), 13 library materials, Sunken light preset, catalog colliders, bake, gallery | COMPLETED |
| FP-10c | Sluice wheel and rune obelisk switch styles, VAULT door model, ground materials, hub shrine on the brazier | COMPLETED |
| FP-10d | Hub Saltmere Landing, coast road from Thornwatch, Tide-Reader Oriel | COMPLETED |
| FP-10e | Areas: the Drowned Causeway (currents, the Turning Tide event), the Coral Quarter (three sluices, Archivist Thessane → Tide Sigil); ambience | COMPLETED |
| FP-10f | The Tide Archive and the Pearl Vaults (rune locks, whirlpool room) + Corallith (2 phases → Pearl Seal; placeholder model, own Meshy model pending) | COMPLETED |
| FP-10g | The Crown Sanctum + the Drowned Emperor (3 phases: volley, whirlpool pools via `BossPhaseData.pool_kind`, maelstrom edge); Crown Gate (Tide Sigil flag + Pearl Seal), Saltmere's drowned stair (after Corallith), loading art, perf. Placeholder model: the Ash King's HQ rig ×1.3, turquoise tint (own Meshy model pending) | COMPLETED |
| FP-10h | Quests Q10–Q14, S3, NPC lines (Oriel, Seren, Tamsin), uniques (Tidebound Diadem, Undertow, Vaultwarden's Bulwark), Pearlforge recipe — done (tides block). Region loop driver `tests/integration/region3_driver.gd` (`REGION=3`) Thornwatch → the Emperor's hand-in with S3 and a save round trip: 0 failures for warden, arcanist and ranger (region3loop); summoner, bloodbinder and warden again after the quest-xp cut, 0 failures, level 17 | COMPLETED |
| FP-11 | Region IV – The Ember Waste (production plan: gameplay/REGION_EMBER_WASTE.md) | COMPLETED (Meshy model part PENDING: Anvilheart, the Sunswallower and three placeholder enemies still play tinted reuses) |
| FP-11a | Region IV plan; sandstorm hazard (push, Sand-Blinded miss chance, valve off-flag), heat vents (telegraphed eruptions on a beat), boss `edge_kind "sandstorm"` + `pool_kind "heat_vent"`; enemies Cinder Construct, Brass Sentinel, Dune Stalker, Sun Acolyte, Cinder Husk, Forgewright (tinted reuses; own Meshy models pending for three) | COMPLETED |
| FP-11b | Ember Waste kit (Blender): 23 pieces (dune, spire, basalt, obsidian, temple walls/columns, sun gate, stairs, sun pillar, brass wreck, gears, pipes, valve, anvil, furnace, lava channel/pool, heat vent, wyrm ribs/skull), 13 library materials, ground types (dune sand, ash, basalt, lava crust), WASTE light preset, catalog colliders, bake, gallery | COMPLETED |
| FP-11c | Forge-valve switch style on `Waste_Valve`, the Sun Gate, hub shrine on the furnace | COMPLETED |
| FP-11d | Hub Emberrest, salt road from Saltmere, Forge-Speaker Idris, Mirelle | COMPLETED |
| FP-11e | Areas: the Glass Dunes (sandstorms, the Red Wind event), the Brass Graveyard (three wind valves, Foreman Vask → Sun Gear); ambience | COMPLETED |
| FP-11f | The Underforge and the Crucible Deep (heat vents, forge locks) + Anvilheart (2 phases → Heart Ingot); Meshy models for the placeholder enemies | COMPLETED (Meshy part PENDING: Anvilheart and the three placeholder enemies still play tinted reuses) |
| FP-11g | The Sun Temple + the Sunswallower, the Sun-Devourer (Meshy, 3 phases: volley, vent pools, red-wind edge) | COMPLETED (Meshy part PENDING: the Sunswallower plays the Thorn Mother's HQ model, gold-tinted) |
| FP-11h | Quests Q15–Q19, S4, NPC lines, uniques; region driver and save round trip | COMPLETED (5 classes at 0 failures, see REGION_EMBER_WASTE §15) |
| FP-12 | Region V – The City of Echoes (production plan: gameplay/REGION_CITY_OF_ECHOES.md) | COMPLETED (Meshy model part PENDING: Selvane, the Nameless Archivist and three placeholder enemies still play tinted reuses) |
| FP-12a | Region V plan; echoes (death echo: weakened translucent copy for 5 s, no rewards, lightning scatters it; boss echo summons `summon_echo_time`), stilled time (`time_slow` hazard: Time-Slowed status, projectiles at 35 %, bosses unaffected, `off_flag`), boss `edge_kind`/`pool_kind "time_slow"`; enemies Hollow Citizen, Archive Warden, Memory Weaver, Clockwork Hound, Mirror Shade, Echo Scribe (tinted reuses; own Meshy models pending for three) | COMPLETED |
| FP-12b | City of Echoes kit (Blender): 21 pieces (facade and ruin, colonnade, broken column, street arch, stairs, balustrade, bridge, clock tower, clock gears, archive shelf, lectern, statue and fallen statue, street lamp, mirror and shards, memory crystal, fountain, rubble, time rift), 12 library materials, ground types (setts, marble, dust, flagstone), ECHOES light preset, catalog colliders, bake, gallery | COMPLETED |
| FP-12c | Clock and mirror switch styles, the Archive Gate, hub shrine on the fountain | COMPLETED |
| FP-12d | Hub Lampwick Gate, north road from Emberrest, Lamplighter Maren, Pell the bookbinder | COMPLETED |
| FP-12e | Areas: the Hollow Boulevards (the Last Parade event), the Stopped Quarter (Bellwarden Ossory → Hour Key); ambience | COMPLETED |
| FP-12f | The Mirror Galleries and the Hall of Reflections (mirror locks) + Selvane, the Mirrored Duke (→ Silvered Eye); Meshy models for the placeholder enemies | COMPLETED (Meshy part PENDING: Selvane plays on the Ashbound Knight HQ rig, silver and half-translucent; see REGION_CITY_OF_ECHOES §14) |
| FP-12g | The Great Archive + the Nameless Archivist (Meshy, 3 phases: volley, stilled pools and echo summons, still margin) | COMPLETED (Meshy part PENDING: the Archivist plays on the Tidecaller HQ rig ×4.4, pale violet and half-translucent; see REGION_CITY_OF_ECHOES §14) |
| FP-12h | Quests Q20–Q24, S5, NPC lines, uniques; region driver and save round trip | COMPLETED (warden + 2 classes at 0 failures, see REGION_CITY_OF_ECHOES §15) |
| FP-13 | Region VI – The Rift (production plan: gameplay/REGION_THE_RIFT.md) | COMPLETED (Meshy model part PENDING: Vharos, the Void Architect and three placeholder enemies still play tinted reuses) |
| FP-13a | Region VI plan; gravity wells (`gravity_well` hazard: pull toward the eye, chaos crush at the core, projectiles bend, enemies and bosses unmoved, `off_flag`), crumbling ground (`crumble` hazard: solid → warn → open beat; the player falls for 12 % life and returns to the rim, enemies never fall), boss `edge_kind "crumble"` (the Unmaking) and `pool_kind "gravity_well"`/`"crumble"`; enemies Voidspawn, Rift Stalker, Void Seer, Shard Sentinel, Collapsar (leaves a well), Rift Weaver (tinted reuses; own Meshy models pending for three) | COMPLETED |
| FP-13b | Rift kit (Blender): 21 pieces (large and small island, rock, wall, debris, crystal cluster and spire, obelisk, alien spire, tendrils, bridge and broken bridge, impossible arch, stairs, fractured platform, portal, anchor, orrery, beacon, gravity well, column ruin), 11 library materials, ground types (void rock, rift crystal, abyss, flagstone), RIFT light preset, catalog colliders, bake, gallery | COMPLETED |
| FP-13c | Anchor switch style, the Rift Gate, hub shrine on the beacon | COMPLETED |
| FP-13d | Hub Meridian Watch, road from Lampwick Gate, Wayfinder Sabeth, Corwen the chain-wright | COMPLETED |
| FP-13e | Areas: the Shattered Approach (the Unmooring event), the Drifting Isles (three anchors, Kessra the Unmoored → Lodestone); ambience | COMPLETED |
| FP-13f | The Inverted Spire and the Bound Orbit (crumbling floors) + Vharos, the Bound Orbit (→ Star-Chart); Meshy models for the placeholder enemies | COMPLETED (areas, Vharos on a placeholder reuse, the Star-Chart; Meshy models for Vharos and the three placeholder enemies PENDING) |
| FP-13g | The Void Heart + the Void Architect (Meshy, 3 phases: volley, well pools and stalker summons, the Unmaking) | COMPLETED (area, Rift Gate on the Lodestone + Star-Chart, 3-phase fight on a placeholder reuse; Meshy model PENDING) |
| FP-13h | Quests Q25–Q29, S6, NPC lines, uniques; region driver and save round trip | COMPLETED (warden, warrior, runeknight at 0 failures; arcanist, ranger, monk over 3 deaths, see REGION_THE_RIFT §15) |
| FP-14 | Region VII – The Heart Beneath the World (production plan: gameplay/REGION_HEART_BENEATH.md) | IN PROGRESS |
| FP-14a | Region VII plan; heart veins (`heart_vein` hazard: mend everyone on it between beats, swell, the beat burns the player for 2.2 × dps fire and throws them 3 m off, toward `return_point` if set, walls stop the throw; enemies never thrown; `off_flag`), inversions (`inversion` hazard: gather, then fold the player through the centre, wall-safe, and turn projectiles inside back; enemies never folded; `off_flag`), boss `edge_kind "heart_vein"` (the Heartwall) and `pool_kind "heart_vein"`/`"inversion"`; enemies Marrow Crawler, Vein Hound, Ashen Augur, Rib Warden, Ash Clot (bursts into a vein), Inverted Cantor (tinted reuses; own Meshy models pending for all six) | COMPLETED |
| FP-14b | Heart kit (Blender): 20 pieces (rock, wall, chamber wall, rib, rib cage, spine, skull, fossil shell, vein pillar, vein root, vein clamp, ember crystal, ash mound, obelisk, altar, Heart Gate, stairs, inversion ring, pods, the heart), 10 library materials, ground types (ash-vein stone, fossil bed, flagstone), HEARTDEEP light preset, catalog colliders, bake, gallery | COMPLETED |
| FP-14c | Clamp switch style, the Heart Gate, hub shrine on the altar | COMPLETED |
| FP-14d | Hub Hearthdeep, the Root Stair from Meridian Watch, Keeper Yselde, Brannoch the bone-carver | COMPLETED |
| FP-14e | Areas: the Ribwall Descent (the First Beat event), the Unmade Shallows (three vein clamps, Ysolt the Twice-Born → Ember Caul); ambience | COMPLETED |
| FP-14f | The Marrow Vaults and the Cradle of Ash + Hesk the Ribkeeper (→ Marrow Seal); Meshy models for the placeholder enemies | COMPLETED (areas, Hesk on a placeholder reuse, the Marrow Seal; Meshy models for Hesk and the six placeholder enemies PENDING) |
| FP-14g | The Heart Chamber + Kaerunis, Firstborn of the Ash (Meshy, 4 phases: volley; vein pools and hound summons; the Heartwall and inversion pools; the Unbeing) | COMPLETED (area, Heart Gate on the Ember Caul + Marrow Seal, 4-phase fight on a placeholder reuse, portal home and the FP-15/16 epilogue hook; Meshy model PENDING) |
| FP-14h | Quests Q30–Q34, S7, NPC lines, uniques; region driver and save round trip | NOT STARTED |
| FP-15 | Story campaign integration | NOT STARTED |
| FP-16 | Endgame | NOT STARTED |
| FP-17 | Balancing (open: R-33, R-36) | NOT STARTED |
| FP-18 | Optimisation | NOT STARTED |

## Quality pass (QA, runs in parallel with FP-09+)
Player-facing polish raised to release quality (user request after FP-09e): launch, ground telegraphs,
tutorial, QoL, build versioning. Worked by specialist agents beside the region work (PARALLEL_WORK.md).

| ID | Task | Status |
|---|---|---|
| QA-01 | Build versioning: `application/config/version` (0.100010, +0.000001 per pushed batch until v1.0), `GameVersion`, `tools/bump_version.sh`, version label in the main menu, version in DEVELOPMENT_LOG / BUILDS / commit subjects | COMPLETED |
| QA-02 | Launch and startup sequence: boot splash (studio card, engine credit, title card) with fades and skip, shader/material warm-up behind it, loading screen with region art, tips and real progress, fade transitions between all scenes, no black or blank frames, music/ambience fade-in, window/icon/boot settings | COMPLETED (polish agent, merged) |
| QA-03 | Ground attack telegraphs: shader-based circle / ring / cone / line / rectangle decals with soft edges, rim, fill-progress sweep to impact, damage-type colours, readable on every ground set, impact flash, FX-quality aware; all enemy and boss telegraphs migrated | COMPLETED (polish agent, merged) |
| QA-04 | Tutorial: guided first minutes (move, attack, skills, dodge, potions, loot, equip, passives, waypoint, portal), contextual hint popups on first occurrence, skippable and remembered per profile, Help/Codex page | COMPLETED (ux agent, merged) |
| QA-05 | Quality of life: item labels and highlight key, loot filter tiers, auto-pickup gold, compare tooltips, stash/inventory sort, area map and minimap markers, key rebinding, damage-number and screen-shake toggles, confirm dialogs, quick restart at checkpoint | COMPLETED (ux agent, merged) |

## Carried over from the prototype plan (`docs/PLAN.md`)
| ID | Task | Mapped to |
|---|---|---|
| L-01 | Human play-test tuning | after D03/D04, needs owner |
| L-02 | Stash/vendor UI | D13-03 |
| L-03 | Skill unlocks by level | D05-03 (superseded: skills are class-granted; `unlock_level` kept for future skill acquisition, Day 10) |
| L-04 | Settings menu, controller UI | D17-02 |
| L-05 | Further biomes | Full production |
| L-06 | Area modifiers / boss re-runs | Endgame |
| L-07 | Web export test | D20-02 (COMPLETED) |
| L-08 | Music / ambience | D16-02 |
