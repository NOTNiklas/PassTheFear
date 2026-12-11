# GLOSSARY – Master Plan (DE) ↔ in-game (EN)

ADR-0004: code, UI and docs are English. This table is the single source for names taken from
the German Master Plan. Ids are `snake_case` of the English name unless noted.

## Classes, mechanics, masteries
| Master Plan (DE) | In-game (EN) | id | Mechanic (EN) | Masteries (EN) |
|---|---|---|---|---|
| Wächter | Warden | `warden` | Combat Focus (Kampffokus) | Warmaster, Bastion, Earthbreaker |
| Schattenklingenmeister | Shadowblade | `shadowblade` | Shadow Resonance (Schattenresonanz) | Nightstalker, Venom Master, Phantom |
| Arkanist | Arcanist | `arcanist` | Arcane Energy (Arkanenergie) | Pyromancer, Cryomancer, Stormcaller |
| Beschwörer | Summoner | `summoner` | Soul Energy (Seelenenergie) | Necromancer, Soulweaver, Bonecaller |
| Waldläufer | Ranger | `ranger` | Hunter's Instinct (Jagdinstinkt) | Sharpshooter, Trapper, Elemental Hunter |
| Runenritter | Runeknight | `runeknight` | Rune Resonance (Runenresonanz) | Runebreaker, Aegis, Stormblade |
| Blutpaktist | Bloodbinder | `bloodbinder` | Blood Pact (Blutpakt) | Blood Mage, Plaguelord, Pactbreaker |

## Class skills (Master Plan starting actives)
| Class | DE | EN | id |
|---|---|---|---|
| Warden | Zerschmetternder Hieb · Eisenhaut · Herausforderungsruf · Bodenbruch | Shattering Blow · Ironskin · Challenging Shout · Ground Breaker | `shattering_blow` `ironskin` `challenging_shout` `ground_breaker` |
| Shadowblade | Schattenstoß · Blutklinge · Phantomschritt · Tödliche Markierung | Shadow Thrust · Blood Blade · Phantom Step · Deadly Mark | `shadow_thrust` `blood_blade` `phantom_step` `deadly_mark` |
| Arcanist | Arkane Geschosse · Flammenriss · Frostgefängnis · Arkane Überladung | Arcane Missiles · Flame Rift · Frost Prison · Arcane Overload | `arcane_missiles` `flame_rift` `frost_prison` `arcane_overload` |
| Summoner | Skelettwächter · Seelenentzug · Knochenexplosion · Totenheer | Skeletal Guardian · Soul Drain · Bone Burst · Army of the Dead | `skeletal_guardian` `soul_drain` `bone_burst` `army_of_the_dead` |
| Ranger | Durchschlagender Schuss · Explosivpfeil · Giftfalle · Salve | Piercing Shot · Explosive Arrow · Poison Trap · Barrage | `piercing_shot` `explosive_arrow` `poison_trap` `barrage` |
| Runeknight | Runenschlag · Arkaner Schild · Blitzklinge · Runenkreis | Rune Strike · Arcane Shield · Lightning Blade · Rune Circle | `rune_strike` `arcane_shield` `lightning_blade` `rune_circle` |
| Bloodbinder | Blutritual · Seuchenwelle · Lebensraub · Opferpakt | Blood Ritual · Plague Wave · Life Drain · Sacrificial Pact | `blood_ritual` `plague_wave` `life_drain` `sacrificial_pact` |

Flame Rift modifiers (§20): Vulkanischer Riss → Volcanic Rift · Schwarze Flamme → Black Flame ·
Wandernder Riss → Wandering Rift · Brennender Boden → Burning Ground · Opferflamme → Sacrificial Flame.

## Attributes, skill engine
Stärke → Strength (`str`) · Geschicklichkeit → Dexterity (`dex`) · Intelligenz → Intelligence (`int`) ·
Vitalität → Vitality (`vit`) · Wille → Will (`wil`).
Modifier families: Morph, Element, Trigger, Echo, Sacrifice (same in EN).

## Statuses and reactions
| DE | EN | id |
|---|---|---|
| Verbrennung | Burn | `burn` |
| Vergiftung | Poison | `poison` |
| Verlangsamung | Slow / Chill | `chill` (existing id), `slow` (generic) |
| Einfrieren | Freeze | `freeze` |
| Zerbrechlichkeit | Brittle | `brittle` |
| Elektrifizierung | Electrified (Shock) | `shock` (existing id) |
| Blutung | Bleed | `bleed` |
| Nass | Wet | `wet` |
| Blindheit | Blind | `blind` |
| Markierung / Schatten- / Blut- / Seelenmarkierung | Mark / Shadow Mark / Blood Mark / Soul Mark | `mark_shadow`, `mark_blood`, `mark_soul` |
| Toxische Verbrennung | Toxic Burn | reaction `toxic_burn` |
| Zerschmettern | Shatter | reaction `shatter` |
| Elektrische Fläche | Electrified Ground | reaction `electrified_ground` |
| Dampfstoß | Steam Burst | reaction `steam_burst` |
| Überladung | Overload | reaction `overload` |
| Blutbrand | Blood Blaze | reaction `blood_blaze` |
| Phantomexplosion | Phantom Burst | reaction `phantom_burst` |
| Kontrollbruch | Control Break | reaction `control_break` |
| Seelenentladung | Soul Discharge | reaction `soul_discharge` |

## Items, rarities, crafting
Rarities: Gewöhnlich → Normal · Magisch → Magic · Selten → Rare · Episch → Epic · Legendär → Legendary ·
Mythisch → Mythic. Slots: Helm, Body, Gloves, Boots, Belt, Amulet, Ring 1/2, Main hand, Off-hand, Artifact.
Legendaries: Herz des letzten Königs → Heart of the Last King · Klinge der Erinnerung → Blade of Memory ·
Der Knochenvertrag → The Bone Covenant · Krone des Nullpunkts → Crown of the Null Point.
Materials: Aschensplitter → Ash Shards · Runenstaub → Rune Dust · Seelenessenz → Soul Essence ·
Elementarkerne → Elemental Cores · Verlorene Erinnerungen → Lost Memories · Urfragmente → Primal Fragments.
Workshops: Schmiede → Forge · Runenmeister → Runemaster · Seelenbinder → Soulbinder ·
Alchemist → Alchemist · Artefaktforscher → Artificer.

## World
Regions: I Die Aschenmark → The Ashmark · II Der Blutwald → The Bloodwood · III Die Versunkene Krone →
The Sunken Crown · IV Die Glutwüste → The Ember Waste · V Die Stadt der Echos → The City of Echoes ·
VI Der Riss → The Rift · VII Das Herz unter der Welt → The Heart Beneath the World.
Endgame: Das Netz der Fragmente → The Fragment Web · Fragmentrisse → Fragment Rifts · Verlorene
Expeditionen → Lost Expeditions · Seelenjagd → Soul Hunt · Verfluchte Festungen → Cursed Fortresses ·
Urzeitliche Prüfungen → Primal Trials · Das endlose Archiv → The Endless Archive.

## Prototype content (existing, kept as Ashmark content)
Ashfall Camp (hub), The Cursed Forest, The Hollow Throne, Hollow King (boss), Skeleton, Skeleton
Archer, Ghoul, Cultist, Bone Sentinel (minion).

## Elites and bosses (Day 12)
| Master Plan (DE) | In-game (EN) | Id |
|---|---|---|
| Elitegegner | Elite (magic/rare monster with modifiers) | `data/elite_modifiers/*` |
| Bosscontroller | Boss controller | `Boss` (`scripts/ai/boss.gd`) |
| Bossphase | Boss phase | `BossPhaseData` |
| Bossarena | Arena seal | `ArenaSeal` (`AreaBase.seal_boss_arena`, Throne and Crucible) |
| Hohler König | The Hollow King | `hollow_king` |
| Vertikale Spielarena (Tag 19) | The Ember Crucible | `crucible` |
| – (Tag 19 Arenaboss) | The Cinder Abbot | `cinder_abbot` |
