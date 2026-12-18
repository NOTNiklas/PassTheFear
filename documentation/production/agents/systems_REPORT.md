# Systems agent report: FP-09h system gaps

Branch: `worktree-agent-a7f648844383e222e`, based on `claude/bold-knuth-ehkjew` (v0.100014). No version bump.

## Done
1. **Quest rewards**
   - `QuestDefinition.reward_gems`: support ids, granted as `support_<id>` items on hand-in. Skills are not
     items (they come with the class), so supports are the only gems.
   - `QuestDefinition.reward_recipes` + `CraftingRecipeData.locked`: a quest can teach a locked smithy
     recipe. The unlock is the world flag `recipe_<id>`, saved with the world, so the save schema does not
     change. `CraftingService.recipes()` lists only known recipes. `check()` refuses a locked one.
   - New recipe **Rootgraft** (`smith_rootgraft`): +6 item level and reroll values, 1 Primal Fragment +
     2 Soul Essence. Q8 now pays XP + Rootgraft, as the region table asks.
   - `QuestManager.reward_lines()`: the quest log shows "Reward: …" under each running quest. The dialogue
     shows it on the offer and hand-in pages.
   - **Gold was not added.** The game has no gold counter by design. Shards are the currency (QOL.md,
     SAVE_SYSTEM.md "there is no separate gold counter"), and gold would have nothing to spend it on. S2
     pays a Shard of Ascension + 2 Shards of Renewal in place of gold, plus the **Festering** support gem.
     Adding a gold wallet is an economy decision (FP-17).
2. **Collect objective**
   - Objective fields: `{type: "collect", target, count, from, chance, area}`.
   - The target is a `QuestItemDefinition` with `collectible = true`.
   - Call chain: `Enemy._drop_collectible` → `QuestManager.collect_drop` (active objective only, listed
     enemy, matching area, chance, counting clusters already on the ground) → `AreaBase.collectible_drop`.
   - `collectible_drop` builds the pickup with the shared `_floating_pickup` helper, the same look as a
     quest item at 60 % size, and adds a minimap diamond.
   - Picking it up (`Interactable` kind `collectible`) calls `notify_collect` and shows "Gathered: … (n/N)".
   - S2: 5 bloodsap clusters, 50 % chance, from sporebloats, thornlings, briar spitters and rootbound
     druids, in the Rotmire only. Tamsin's lines are updated.
   - Save compatibility: S2 keeps the objective id `sap`, so old progress carries over.
3. **Unique effects** (existing `LegendaryEffects` mechanism)
   - `thorn_bloom` (Thornmother's Embrace):
     - A kill grants the new buff status `thorns` for 3 s. It has an icon, framed by `tools/art/frame_icons.py`
       from a scripted source.
     - While the buff lasts, melee hits taken return 40 % of the damage dealt to the attacker.
     - Enemy hits now carry the tags `melee` or `projectile` (`roll_enemy_hit`).
   - New stat `res_poison` (poison is a distinct status):
     - It reduces the DoT of statuses tagged `poison`, on top of chaos resistance, capped at 75 %.
     - The Embrace has 50 % poison resistance and 15 % chaos resistance (before: 35 % chaos).
     - The UI shows the stat name and its tooltip. The character sheet shows the row only when the value
       is not 0.
   - `root_splitter` (Rootsplitter): 40 % more damage against `overgrown`, `poison` or `blight` targets. It
     is applied in `DamageService.apply_hit` through `LegendaryEffects.hit_more()`.
4. **Docs:**
   - REGION_BLOODWOOD.md §6 "As built": the fixed deviations are removed. Only gold→shards remains.
   - QUESTS_AND_DIALOGUE.md: collect objective and reward fields.
   - ITEMS_AND_LOOT.md: the effects, poison resistance and the melee tag.
   - CRAFTING.md: locked recipes.

## Tests
- `test_bloodwood_quests.gd` (6 tests):
  - S2 rewritten for collect.
  - `test_collect_drop_rules`: chance, plants, beasts and areas excluded, no surplus while a cluster lies
    on the ground.
  - `test_collect_pickup_from_a_kill`: a real sporebloat killed in a stub Rotmire drops a pickup;
    using it counts 1/5.
  - `test_q8_teaches_rootgraft`.
- `test_loot_services.gd`: three new tests for thorns, poison resistance and Rootsplitter.
- Results:
  - Full suite: 358 passed, 0 failed.
  - Smoke: 0 failures. INPUT_TEST smoke: "INPUT RESULT: 0 failures". It also logs one existing "Lambda capture was freed" error from `input_device.gd`, a file this change does not touch.

## Known issues
- No gold (see above).
- The thorns reflect is a hit from the player, so the player's life leech also applies to it.
- The bloodsap pickup reuses the `Mine_Crystal` model with a red light. It has no model of its own.
