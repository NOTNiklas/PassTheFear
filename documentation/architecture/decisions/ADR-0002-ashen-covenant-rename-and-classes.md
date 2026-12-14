# ADR-0002: Rename to ASHEN COVENANT and migrate the class roster

Date: 2026-12-10 · Status: ACCEPTED (provisional) – awaiting owner review

## Context
The prototype is titled "Dark Ascension" and ships six classes: Warrior, Ranger, Sorcerer, Witch,
Monk, Mercenary. The Master Plan specifies ASHEN COVENANT with seven classes: Wächter, Schatten-
klingenmeister, Arkanist, Beschwörer, Waldläufer, Runenritter, Blutpaktist, plus Vitality and Will
attributes, six rarities and an Artifact slot.

## Decision
- Project name becomes **Ashen Covenant** (window title, menu, README) on Day 2. Save files move to a
  new folder name only through `SaveManager.migrate`, so existing saves keep loading.
- English in-game names (ADR-0004), German names stay as design names in the glossary:

| Master Plan | In-game (EN) | id | Existing class reused |
|---|---|---|---|
| Wächter | Warden | `warden` | Warrior (`warrior`) – kit and model reused |
| Schattenklingenmeister | Shadowblade | `shadowblade` | new (Monk's dash/strike kit is the closest base) |
| Arkanist | Arcanist | `arcanist` | Sorcerer (`sorcerer`) |
| Beschwörer | Summoner | `summoner` | Witch (`witch`) |
| Waldläufer | Ranger | `ranger` | Ranger (`ranger`) |
| Runenritter | Runeknight | `runeknight` | new |
| Blutpaktist | Bloodbinder | `bloodbinder` | new |

- Monk and Mercenary stay playable as **legacy classes** until the Vertical Slice gate, then are
  removed or folded into Shadowblade / Ranger. They receive no new content.
- Ids are migrated with an alias table (`warrior → warden`, …) in `DB` and `SaveManager`, so data,
  saves and tests keep working during the transition.
- Rarities extend to Normal, Magic, Rare, Epic, Legendary, Mythic (Day 13); Artifact slot added (Day 13).
- No names, texts, icons, tree layouts or art from any existing commercial game are used.

## Consequences
+ The playable prototype stays intact while the roster converges.
− Temporary roster of up to 9 classes during transition; balance tests must cover all of them.
− Owner may prefer different English names; changing them later is a data/alias edit only.

## Amendment – Day 10 (2026-12-10)
The Warden was implemented as its **own class** (`warden`, `roster = core`) next to the legacy Warrior
instead of renaming `warrior`: old saves keep loading unchanged and the legacy class remains a balance
reference. The id alias table is introduced only when a legacy class is removed (Vertical Slice gate).
`ClassDefinition.roster` (`core` / `legacy`) drives the class-select labels; `DB.class_order()` lists the
core roster first.

## Amendment – FP-04 (2026-12-12)
- The Ranger is the one class whose Master Plan name maps onto a prototype class of the same English name.
  It was **promoted in place**: `ranger` gets `roster = core`, the Hunter's Instinct mechanic, the four plan
  skills and three masteries.
- Its prototype bow skills (Quick Shot, Split Arrow, Venom Arrow, Arrow Rain) became learnable skills.
- The passive start, spine and node ids stay, so old Ranger saves load unchanged.
- An old skill bar keeps its skills, because they remain in the database.
- No id alias was needed. This is unlike the Warden, Arcanist, Shadowblade and Summoner, which stand next
  to their legacy counterparts.

## Amendment – FP-05 (2026-12-12)
- The Runeknight (`runeknight`) is added as planned: a **new** core class with no prototype counterpart.
  - Its passive start sits at 36°, between the Warrior and the Mercenary, and links into both.
  - Until its HQ character loads, it falls back to the Warrior model.
- The class screen now lists eleven classes, with compact buttons that start under the subtitle.
- The twelfth class, the Bloodbinder (FP-06), will need the layout revisited: either two columns or the legacy
  classes folded away.

## Amendment – FP-06 (2026-12-12)
- The Bloodbinder (`bloodbinder`, design name *Blutpaktist*) is added as planned: a **new** core class with no
  prototype counterpart. The Witch stays a legacy class.
  - Its passive start sits at 96°, between the Mercenary and the Ranger, and links into both.
  - Until its HQ character loads, it falls back to the Witch model.
- The mechanic is named **Crimson Pact**, not "Blood Pact", because the `ks_blood_magic` keystone already
  carries that name.
- The class screen lists twelve classes in one column: the buttons shrink to 34 px and the gaps to 2 px, which
  keeps the name row clear at the default UI scale. A thirteenth class needs two columns or a folded legacy
  group.
