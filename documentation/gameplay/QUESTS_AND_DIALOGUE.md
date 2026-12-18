# QUESTS AND DIALOGUE (VS-03)

Region Ashmark tells its story through four NPCs in Ashfall Camp, a main chain of four quests (Q1–Q4)
and one side quest with a decision (S1). The quest state machine came in VS-01s (REGION_SYSTEMS.md);
VS-03 adds the region's quests, branching dialogue, quest decisions with lasting consequences, and the
quest log and tracker layout.

![Captain Marr after the bell: topics and quests on her first page](img/dialogue_marr.jpg)

## 1. The quest chain

| Quest | Giver → turn-in | Objectives (type) | Reward |
|---|---|---|---|
| **Q1 Smoke over Hollowbrook** (`q1_smoke`) | Captain Marr | travel to the Cinder Fields (enter); ring the warning bell (interact `fields_bell_rung`); hold the square (event `warning_bell`) | 350 XP, life flask, ash shard |
| **Q2 The Smoldering Deep** (`q2_deep`, after Q1) | Hesk | enter the mines (enter); both chain levers (interact); the Slag Overseer (kill_boss); the Keep Sigil (item) | 700 XP, 3 ash shards, rune dust |
| **Q3 Ramparts of the Fallen** (`q3_ramparts`, after Q1) | Captain Marr | slay Ser Varrick, Dame Halsa, Ser Odric (event `ramparts_captain_1..3`); light the beacon (interact) | 900 XP, Shard of Fortune, **1 passive point** |
| **Q4 The Ash King** (`q4_ash_king`, after Q2 + Q3) | Captain Marr | enter the Ashen Keep (enter); defeat the Ash King (kill_boss) | 1 800 XP, **Emberheart** (unique amulet), **1 passive point** |
| **S1 Echoes in the Pines** (`q_mist`, side) | Brother Caddoc | lay 20 risen pilgrims to rest (kill); reach the old shrine (reach) | 250 XP + the decision's reward |

The world objects are the region's own (REGION_ASHMARK.md §3): the bell and its wave event in
Hollowbrook, the mine levers and the flooded gate, the Knight-Captains and the beacon, the inner gate
that needs the beacon and the Sigil, the Ash King's throne hall.

### No soft locks
Every objective that reads the world counts what the player has already done when the quest starts:

| Type | Counts when the quest starts if … |
|---|---|
| `interact`, `event` | the world flag is set |
| `item` | the quest item is in the quest bag |
| `enter` (new) | the area is in `world.areas_visited` |
| `kill_boss` | `world.bosses_defeated` has the boss |

A player who runs ahead of the story (clears the mines before talking to Hesk) gets the quest straight to
"ready" when accepting it. Only `kill` counts, `reach` triggers and `talk` need the quest to be running.

### Collect objectives (FP-09h)
`{type: "collect", target: <collectible id>, count, from: [enemy ids or "any"], chance, area}`. The target is a
`QuestItemDefinition` with `collectible = true` (it is counted, never kept in the quest bag). While a quest
with the objective is **active** and still short, an enemy from `from` killed in `area` ("" = anywhere)
rolls `chance` (default 1) and drops the collectible as a world pickup (`Enemy._drop_collectible` →
`QuestManager.collect_drop` → `AreaBase.collectible_drop`). The pickup uses the quest-item look (floating
model, light, pillar) at 60 % size and a diamond on the minimap; using it calls
`QuestManager.notify_collect` and shows "Gathered: … (n/N)". Clusters already lying in the world count
against what is still needed, so nothing drops in surplus, and nothing drops for an inactive or finished
objective. Example: S2 (`s2_sap_caravan`) — 5 bloodsap clusters, 50 % from sporebloats, thornlings, briar
spitters and rootbound druids in the Rotmire.

### Rewards
`reward_xp`, `reward_items`, `reward_passive_points`, and since FP-09h:
- `reward_gems`: support ids ("festering" or "support_festering"), granted as support-gem items. The game
  has no skill-gem items (skills come with the class), so gems are supports.
- `reward_recipes`: smithy recipes with `locked = true` that the hand-in teaches. The unlock is the world
  flag `recipe_<id>` (saved with the world, no schema change); `CraftingService.recipes()` lists only known
  recipes and `check()` refuses a locked one. Q8 teaches **Rootgraft** (`smith_rootgraft`: +6 item level
  and reroll values, 1 Primal Fragment + 2 Soul Essence, Magic to Epic).
- **No gold:** the game has no gold counter by design (shards are the currency, SAVE_SYSTEM.md, QOL.md).
  Where a design table says "gold" (S2), the quest pays shards.

`QuestManager.reward_lines(qid)` lists the rewards; the quest log shows them under each running quest and
the dialogue shows "Reward: …" under the NPC's line on the offer and hand-in pages.

## 2. Decisions and NPC fates
A quest can end in a choice (`QuestDefinition.choices`). The hand-in page then shows one button per
choice instead of "Complete". Each choice:
- sets a **world flag** (saved with the world, so it persists like every other story fact);
- adds its own XP and items to the quest's rewards;
- has an answer line the NPC speaks before anything else.

`QuestManager.turn_in(qid, choice_id)` refuses a quest with choices without a known choice id;
`QuestManager.choice_made(qid)` reads the decision back from its flag. The quest log lists it next to the
completed quest.

**S1, the pilgrims' relic:**

| Choice | Flag | Reward | Consequence |
|---|---|---|---|
| Give the relic to Caddoc for the shrine | `s1_relic_returned` | +150 XP, Shard of Ascension | Caddoc stays; his greeting and topics change ("slept through the night") |
| Keep the relic | `s1_relic_kept` | Mistwalker Treads (unique boots) | **Caddoc leaves the camp** (`NpcDefinition.absent_flag`): the camp no longer builds him; Old Tamsin remarks on it |

![The S1 decision on the hand-in page](img/dialogue_choice.jpg)

## 3. Dialogue
`NpcDefinition` (data/npcs) holds everything an NPC says:

| Field | Use |
|---|---|
| `greeting` | the first page's text |
| `greetings` | `[{flag, text}]`: replaces the greeting once a flag is set; the last set flag wins, so the camp reacts to the story (the bell, the beacon, the Ash King's fall) |
| `quest_lines` | per quest: `offer`, `accepted`, `active`, `turn_in`, `done` |
| `topics` | conversation topics on the first page ("Ask: …"), with `requires_flag` (comma list, all needed) and `hide_flag` |
| `dialogue` | nodes `{text, options: [{text, next, set_flag, requires_flag, close}]}`; an option leads to another node, back to the first page (`next` empty), sets a world flag or closes the panel |
| `absent_flag` | the NPC is gone from the world once this flag is set |

The **dialogue panel** (`scripts/ui/dialogue_panel.gd`) shows, in order: the NPC's quest topics (`[!]`
offer, `[?]` hand-in, running and finished quests), the conversation topics, and Farewell. It closes when
the player walks more than 4 m away.

**The camp's NPCs:**
- **Captain Ysolde Marr** – gives Q1, Q3 and Q4; topics: Ashfall Camp (why the camp holds), the Ash King
  (after the bell: Aldric the Last, who burned his kingdom rather than lose it), after the victory.
- **Hesk the Smith** – gives Q2; topics: the forge (crafting help), the mines (hidden once the Overseer
  falls).
- **Brother Caddoc** – gives S1; topics: the quiet god, the shrine.
- **Old Tamsin** – the trader; topics: wares, rumours (the knights remember their oaths; Hesk was in the
  mines). Her greeting reacts to Caddoc's fate and the Ash King's fall.

## 4. Quest log and tracker
- **Quest log (J):** running main-story quests first (gold), then side quests, then offered quests with
  their giver ("speak to …"), then a compact list of completed quests with the decision taken. The log
  scrolls.
- **HUD tracker:** at most three quests, main story first, and only the objectives still open (a ready
  quest shows "Return to …"). Rebuilding it removes the old lines at once, so it never grows over the
  minimap for a frame.

![Quest log: main story, side quests, completed](img/quest_log.jpg)

## 5. Tests
- `tests/integration/test_quests_dialogue.gd` (5):
  - the main chain Q1→Q4 through the givers, with every objective type and the rewards (two passive
    points, Emberheart) and a save round trip;
  - progress made before accepting counts (the whole region first, then every quest is ready at once);
  - S1 both ways: the choice is required, flags, rewards, Caddoc stays or leaves (the camp no longer
    builds him), greetings follow;
  - dialogue: topics follow flags, nodes and options, flag-setting options, Back and close, greetings in
    story order, topics that hide.
- `tests/unit/test_data_integrity.gd`: objective types known, `enter` areas and `item` quest items exist,
  givers and turn-ins exist, choices have ids, flags, text and valid rewards, every dialogue topic and
  option resolves, every quest line belongs to a quest.
- Region loop driver (`REGION=1`): the bot takes Q1 from Marr, hands it in after the bell and takes Q2
  from Hesk and Q3 from Marr, travels home by waypoint after the beacon to hand them in and take Q4, and
  hands Q4 in after the Ash King. It checks Emberheart and every quest's state after save/load.
