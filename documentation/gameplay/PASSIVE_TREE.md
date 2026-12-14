# PASSIVE TREE

FP-07 (Master Plan §25–§28) took the passive tree from 159 to 202 nodes. It completed the Warden's mastery
choice, added the outer Covenant Ring with the plan's example notables and keystones, and gave the
engine the stats behind them. It also added a full respec, a dead-stat audit and an adjacency cache, and
stopped node labels overlapping. Attributes and the basic allocation rules are in
[ATTRIBUTES_AND_PASSIVES.md](ATTRIBUTES_AND_PASSIVES.md). Each class's own area is in `classes/*.md`.

![Passive tree, Warden view](img/passive_tree_fp07.png)

## Layout

| Layer | Radius | Content |
|---|---|---|
| Centre | 0–90 | Glass Resolve keystone and the six-node hub ring (Life, Mana, Warding, Power) |
| Prototype spokes | 160–660 | six prototype classes at 0°, 60° … 300°: inner node, five-node spine, notable (r590), side branch with a second notable, bridge (Vitality / Willpower), keystone (r660) |
| Core class areas | 215–760 | the seven core classes sit between the spokes (Warden −9°, Runeknight 36°, Bloodbinder 96°, Shadowblade 156°, Summoner 216°, Arcanist 276°); Ranger is a promoted prototype at 120°. Each has two class nodes and three mutually exclusive mastery branches (minor → mastery notable → capstone). |
| Covenant Ring | 535–790 | six sectors, one between each pair of prototype notables: two small nodes → ring notable → two small nodes; three sectors also have a spur leading to a keystone |

Counts: 120 small, 60 notable, 12 start, 10 keystone.

The §25 node categories map to tree types as follows:
- small attribute nodes: the Vitality / Willpower bridges and the ring's attribute smalls;
- normal nodes: `small`;
- large nodes: `notable`;
- specialisation nodes: the class nodes behind each core start, which are class-locked because a
  character owns only its own start;
- mastery nodes: notables with the `mastery` flag, one per class;
- keystones: `keystone`.

## Covenant Ring (§26 notables, §27 keystones)

| Sector | Between | Ring notable | Effect | Keystone |
|---|---|---|---|---|
| 0 | Warrior → Mercenary | Elemental Dominance | +30 % reaction damage (`reaction_damage`), +10 % elemental | – |
| 1 | Mercenary → Ranger | Red Communion | 0.8 % life leech, +12 % chaos, +10 life | **Undying Pact**: regenerate 2.5 % of maximum life per second (`life_regen_pct`); 50 % *less* healing from every other source (`more_stats.healing_received −50`) |
| 2 | Ranger → Monk | Arcane Circulation | 2 % of elemental damage dealt returns as mana (`elemental_mana_leech`), +10 % elemental, +1 mana regen | **Lord of Shadows**: 35 % more chaos, 40 % less fire damage, +10 % poison chance |
| 3 | Monk → Sorcerer | Glowing Soul | burns last 40 % longer (`burn_duration`), +10 % burn chance, +8 % fire | – |
| 4 | Sorcerer → Witch | Flame Mastery | +18 % fire, +5 % burn chance | **Cold Perfection**: 30 % more cold, 30 % less fire and lightning damage, +15 % chill and +5 % freeze chance |
| 5 | Witch → Warrior | Volcanic Heart | fire spells +25 % area (`fire_spell_area`) but cost 20 % more mana (`fire_spell_cost`), +10 % fire | – |

The plan's other two keystones already existed: Glaskanone is Glass Resolve (centre) and Blut ist Macht is
Blood Pact (prototype spokes).

## Warden masteries (§9)

Bastion was the vertical-slice hook. Warmaster and Earthbreaker complete the three-way choice.

| Mastery | Path | Effect | Capstone |
|---|---|---|---|
| Bastion | `warden_c1` → Bastion | +6 % block, +20 % armour, +4 Focus per block | Unbroken Line: +6 % block, +25 % armour, +15 life |
| Warmaster | `warden_c1` → Drill → Warmaster | **War Rhythm**: a melee attack used with 50+ Combat Focus deals 25 % more damage. Focus is read *before* the skill's own spend, so a Shattering Blow at 70 Focus still counts. Melee hits grant 3 more Focus. A Counter readies Challenging Shout. | Field Marshal: +25 % melee, +8 % attack speed, +20 % crit multiplier |
| Earthbreaker | `warden_c0` → Bedrock → Earthbreaker | **Aftershock**: the first hit of Ground Breaker or Shattering Blow triggers a second blow 0.5 s later. It deals 50 % of that hit as physical damage within 3.5 m and leaves everything it strikes Brittle. | Faultline: +25 % physical, +15 % area, +10 % stun chance |

The code is in `scripts/classes/combat_focus.gd`. It counts `rhythms`, `shout_resets`, `aftershocks` and
`aftershock_damage`.

## Engine hooks added

| Stat | Read in | Meaning |
|---|---|---|
| `more_stats.damage_<type>` | `DamageService._scaled` | per-damage-type "more"/"less" multiplier (tooltips and real hits alike) |
| `healing_received` (raw and more) | `Combatant.heal` / `healing_mult()` | direct heals (flasks, leech, skills) scale; regeneration calls `heal(x, true)` and is never reduced |
| `life_regen_pct` | `Combatant.life_regen_rate()` | % of maximum life regenerated per second, added to flat `life_regen`; the character sheet shows the sum |
| `reaction_damage` | `ReactionManager.deliver` | % increased damage of reactions the source causes |
| `<status>_duration` | `StatusController.apply` | per-status duration on debuffs the source inflicts, added to `status_duration` |
| `fire_spell_area`, `fire_spell_cost` | `SkillExecutor.area_mult`, `AbilityRunner.cost_of` | fire spells only |
| `elemental_mana_leech` | `DamageService.apply_hit` | % of the fire / cold / lightning damage dealt returned as mana |
| `area` | `SkillExecutor.area_mult` | the area stat. Before FP-07, eight nodes granted `area_inc`, which nothing read. The Ranger's Snare Wire / Killing Ground, the Summoner's Marrow / Bonecaller / Ossuary King and the Runeknight's Shatterscript now grant `area`. |

## Respec (§28)

- **Single refund:** right-click (gamepad X) refunds a node if every other allocated node stays connected
  to the start (`PassiveTreeData.can_refund`).
- **Full respec:** the passive screen's *Refund all points* button calls `GameState.respec_all()`. The
  first press arms the button for 3 s and the second confirms. All points come back and only the class
  start stays allocated. Respec is free. Gold or Orb costs belong to the economy pass (FP-17).

## Readability and performance (§28)

- **Labels:** labels are drawn after every node, most important first: hovered, then start / allocated,
  then keystone, then mastery, then notable. A label that would overlap one already drawn is skipped. The
  tooltip still names the node, and zooming in brings the label back (`labels_drawn` / `labels_hidden`).
- **Layout:** layout comes from the optimiser script (scratch `opt3.py`). It minimises node/node and
  label/node overlaps, link crossings and link length. Positions land in `MASTERY_BRANCHES` (relative)
  and `RING_MOVES` / `NODE_MOVES` (absolute).
- **Adjacency cache:** `PassiveTreeData.neighbours` now builds the two-way adjacency once, in the same
  order as before, so the loop bot's choices are unchanged. A full `can_allocate` sweep over all 202
  nodes, as a redraw does, takes about 0.05 ms. Reachability from all twelve starts takes about 3 ms.

## Tests

`tests/integration/test_passive_expansion.gd` (9 tests):
- **Tree shape:** at least 200 nodes, 10 keystones and 60 notables. Each ring sector joins its two
  prototype notables through ring nodes only. Every keystone has a more/less trade-off. No two nodes
  are closer than 20 units.
- **Dead-stat audit:** every passive stat must be read through the Stats API (`get_stat` / `stat` /
  `more` / `raw`) or belong to a known dynamic family. The test also proves that it catches `area_inc`.
- **Warden masteries:**
  - exclusivity and capstones;
  - Warmaster: War Rhythm below and above the threshold, the pre-spend read, the +8 hit gain, and the
    Counter readying Challenging Shout;
  - Earthbreaker: one aftershock that strikes a second enemy and leaves both Brittle; Heavy Strike sends
    none.
- **Keystones:** Cold Perfection and Lord of Shadows per-type multipliers on real damage ranges. Undying
  Pact: half healing, regeneration of at least 2.5 %, regeneration not reduced, normal healing restored
  after a refund.
- **Ring hooks:** fire cost and area, other spells unchanged, burn duration but not chill, elemental-only
  mana leech, reaction damage +50 %.
- **Respec:** `respec_all` and the two-press button.
- **Performance:** the timings above.
