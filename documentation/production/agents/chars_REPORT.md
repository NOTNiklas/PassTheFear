# Character Artist (chars) – Region I characters package

Branch `worktree-agent-chars` (based on `claude/bold-knuth-ehkjew` at d4ae5af). Meshy budget 420
credits, reserve 500 kept at all times (lowest balance seen: about 2 530).

## Work steps

1. **Tools.** `blender/meshy/render_glb_sheet.py` (Cycles multi-view sheets for judging drafts),
   `tools/preview/clip_sheet.gd` (Xvfb Godot contact sheets of several clips of one registered
   visual, weapons included). `merge_meshy_clips.py` gained `--emissive` (ember emission map from
   the bright saturated orange pixels of the base colour) and an orphan purge; `prepare_meshy_weapon.py`
   gained `--grip top|bottom|centre`, `--offset`, `--length`, `--flip`, `--emissive`.
2. **Characters.** For each figure: an original reference picture (`text_to_image`) → `image_to_3d`
   (`meshy-t2.5` smart topology, t-pose) → `texture_model` (`meshy-n1` from the picture) → drafts
   judged on rendered sheets → `check_rigging` → `rig_model` (biped, target height) →
   `animate_model` per clip (+ free rig running/walking) → merge → AssetCheck → registry → contact
   sheet checked by eye. `meshy-7.1` was not needed: the `t2.5` Ash King keeps crown, ribs and cape.
3. **Weapons.** The t-pose strips held weapons, so the knight's sword and shield, the Overseer's
   sledgehammer and the Ash King's greatsword are separate `text_to_3d` props (`meshy-t2` + PBR
   refine) mounted as registry `attachments` (BoneAttachment3D). Two drafts were rejected (round
   shield on legs, two-headed hammer). Shield orientation chosen from four renders (strapped to the
   left forearm, rotation 0/-90/0).
4. **NPCs (A-10).** New AssetCheck kind `npc` (≤ 15 000 tris, ≤ 8 materials, 2048 px, 1.4–2.2 m,
   skeleton, clips Idle + Talk). `AreaBase.npc()` uses an approved `npc:<npc_id>` model when one is
   registered, else the `look_class` model as before; on `Interactable.used` the NPC turns to the
   speaker and plays `Talk`, and `animation_finished` returns it to `Idle`. Hesk's first idle
   ("Idle 2", a big stretch) read badly as a loop and was replaced by "Idle 3".
5. **Hero props (CH-5).** Ash King statue and funeral pyre (`meshy-t2` + PBR refine), environment
   standard, static, in `assets/environment/meshy/` (both done and registered; static, placed by the layout owner).

## Assets

| Registry id | Targets | Height | Tris | Mat | Tex | Clips | AssetCheck | Credits |
|---|---|---|---|---|---|---|---|---|
| enm_ashbound_knight_hq | enemy:ashbound_knight | 2.10 | 10 967 | 1 | 1024 + emission | Idle, Run, Walk, Attack, Hit, Death, Block, Charge | enemy, 0 failing | 48 |
| bos_slag_overseer_hq | boss:slag_overseer, enemy:slag_overseer | 2.60 | 25 222 | 1 | 2048 + emission | Idle, Run, Walk, Attack, Attack2, Cast, Hit, Death | boss, 0 failing | 48 |
| bos_ash_king_hq | boss:ash_king, enemy:ash_king | 2.80 | 24 948 | 1 | 2048 + emission | same as Overseer | boss, 0 failing | 48 |
| npc_captain_marr_hq | npc:captain_marr | 1.76 | 12 174 | 1 | 1024 | Idle, Talk | npc, 0 failing | 36 |
| npc_hesk_hq | npc:hesk | 1.84 | 12 623 | 1 | 1024 | Idle, Talk | npc, 0 failing | 39 |
| npc_tamsin_hq | npc:tamsin | 1.62 | 12 681 | 1 | 1024 | Idle, Talk | npc, 0 failing | 36 |
| npc_caddoc_hq | npc:caddoc | 1.76 | 12 221 | 1 | 1024 | Idle, Talk | npc, 0 failing | 36 |
| wpn_ashbound_sword_hq | knight right hand | 1.15 | 2 662 | 1 | 1024 PBR | – | weapon, 0 failing | 15 |
| wpn_ashbound_shield_hq | knight left forearm | 0.95 | 2 086 | 1 | 1024 PBR | – | weapon, 0 failing | 20 |
| wpn_slag_hammer_hq | Overseer right hand | 1.70 | 2 744 | 1 | 1024 PBR | – | weapon, 0 failing | 20 |
| wpn_ash_king_greatsword_hq | Ash King right hand | 1.80 | 2 716 | 1 | 1024 PBR | – | weapon, 0 failing | 15 |
| env_ash_king_statue_hq | prop:ash_king_statue | 3.20 | 4 625 | 1 | 1024 PBR + emission | – | environment, 0 failing | 15 |
| env_funeral_pyre_hq | prop:funeral_pyre | 1.30 | 4 663 | 1 | 1024 PBR + emission | – | environment, 0 failing | 15 |

Contact sheets: `documentation/asset_pipeline/img/chars_*.png` (linked from ASSET_STANDARDS §5).

# DEVELOPMENT REPORT

## Day/block
Region I – The Ashmark, characters package (CH-1 … CH-5), one agent block over three sessions
(two usage-limit pauses).

## Goal
Generated AAA-quality Ashmark enemies, bosses, NPCs and hero props, validated against the asset
standards, registered behind procedural fallbacks, with NPC models hooked into the game.

## Implemented features
- Ashbound Knight (enemy) with sword + shield, Slag Overseer and Ash King (bosses) with weapons,
  ember emission maps.
- Four NPC models with Idle/Talk; NPCs turn to the player and talk when spoken to.
- `npc` asset kind in AssetCheck; boss entries register both `boss:` and `enemy:` targets.
- Draft sheet renderer and Godot clip contact-sheet tool.
- Hero props: Ash King statue and funeral pyre (static, environment standard).

## Changed/new files
- New assets: `assets/enemies/meshy/{ENM_AshboundKnight_HQ,BOS_SlagOverseer_HQ,BOS_AshKing_HQ}*`,
  `assets/characters/meshy/NPC_*_HQ*`, `assets/weapons/meshy/{WPN_AshboundSword_HQ,WPN_AshboundShield_HQ,WPN_SlagHammer_HQ,WPN_AshKingGreatsword_HQ}*`,
  `assets/environment/meshy/{PROP_AshKingStatue_HQ,PROP_FuneralPyre_HQ}*`
- `assets/asset_registry.json` (new entries).
- `scripts/world/area_base.gd` (NPC model hook, `npc_talk`), `scripts/assets/asset_check.gd`
  (`npc` kind), `scripts/quests/npc_definition.gd` (doc comment), `tools/asset_check.gd` (usage).
- `blender/meshy/merge_meshy_clips.py`, `blender/meshy/prepare_meshy_weapon.py`,
  `blender/meshy/render_glb_sheet.py` (new), `tools/preview/clip_sheet.gd` (new).
- `tests/integration/test_region_characters.gd` (new).
- `documentation/asset_pipeline/ASSET_STANDARDS.md`, `documentation/asset_pipeline/img/chars_*.png`,
  this report.

## Successful tests
- `tools/run_tests.sh`: RESULT: 191 passed, 0 failed (188 before the block; +3 in the new test file).
- `tools/asset_check.gd`: 0 failing for every new asset (enemy, boss, npc, weapon, environment).
- New `test_region_characters`: targets resolve to the HQ models with full clip sets and the right
  number of weapons; procedural model without weapons when the registry is off; NPC entries meet the
  `npc` standard; the NPC hook idles, talks on `used`, returns to Idle, and falls back to the class
  model (no Talk) without the registry.

## Failed tests
None at the end of the block. (The two "Parse JSON failed" lines in the suite output come from an
existing negative test and are present on the base branch.)

## Fixed bugs
- Merge processed orphan clip materials → orphan purge and `users == 0` skip.
- Emission mask lit bronze trim and cloth → tightened hue/saturation/value ramps.
- clip_sheet framing too wide, labels under the floor → labels above the models, real viewport aspect.

## Open problems
- `enemy:ashbound_knight`, `slag_overseer` and `ash_king` have no `EnemyDefinition` in `data/`
  yet; the models appear as soon as the gameplay agents add those ids (targets are ready).
- Knight extras `Block` and `Charge` are in the GLB but no AI state plays them yet.
- Hesk's Talk clip is about 20 s long; it keeps playing after a short dialogue (harmless, but a
  shorter clip or stopping Talk on `dialogue_closed` would be tidier).
- Captain Marr's hip sword is modelled without a scabbard (from the texture pass).
- TECH_DEBT A-10 can be marked resolved by the lead (file not edited here, lead-owned).

## Technical risks
- Weapon offsets are hand-tuned for these rigs; a re-rig needs a new look at the contact sheets.
- Boss models are near 25 k tris each (budget 40 k); two on screen at once has not been profiled.

## Architecture changes
- AssetRegistry target namespace `npc:<npc_id>`; NPC visuals now go through the registry first.
- AssetCheck `STANDARDS["npc"]`.

## Performance
Per-asset budgets met (table above); all models one material and one texture (bosses 2048 px,
others 1024 px), Godot-generated LODs. No runtime profiling in this block.

## Next block
Hook the knight's Block/Charge into an AI state; profile a boss fight with the HQ boss; optional
shorter Talk for Hesk; place the hero props in the Ashmark layouts (lead/art).

## Acceptance status
CH-1, CH-2, CH-3, CH-4 accepted (assets, registry, tests, contact sheets). CH-5 accepted (both props registered, not yet placed in a layout).
Credits spent by this package: 391 of 420 (knight 48, Overseer 48, Ash King 48, NPCs 147, weapons 70, props 30); last balance 2 522 before the final checks, reserve 500 kept.
