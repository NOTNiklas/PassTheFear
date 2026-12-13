"""Prompt table for the generated ability icon sources (VS-05c, STYLE_GUIDE.md §6.2).

Pipeline: one style master per family of looks was made with Meshy text_to_image (nano-banana-2, MASTER_PROMPT
with the subject filled in); every other icon is an image_to_image edit of the frost master (MASTER_URL_NOTE)
with EDIT_PROMPT (nano-banana-2-lite). The grey background is keyed out by tools/art/frame_icons.py, which then
grades the subject to the palette and frames it. Sources live in assets/ui/icons/_source/<kind>/<id>.png.

    python3 tools/art/ability_icon_prompts.py <kind> <id>    # prints the prompt that was used
"""
import sys

MASTER_PROMPT = (
    "Square ability icon for a dark fantasy action RPG, painted digital illustration. Subject: {subject}. One bold "
    "central silhouette that reads clearly at 48 pixels. Dramatic chiaroscuro lighting, near-black warm brown "
    "background with subtle smoky texture, desaturated tarnished bronze and ash tones, the only saturated colour is "
    "a glowing {accent} accent. Painterly brush strokes, gritty, grim, handcrafted. No text, no letters, no border, "
    "no frame, no UI, centered composition with empty margins."
)
EDIT_PROMPT = (
    "A new ability icon in exactly the same painted style, lighting, line work and flat plain grey background as "
    "this picture. Subject: {subject}. The only saturated colour is a glowing {accent} accent; everything else dark "
    "tarnished bronze and ash. One bold centered silhouette with empty margins. No text, no frame, no figure."
)
MASTER_URL_NOTE = "frost master = skills/glacial_burst (text_to_image), ember master = skills/ember_lance"

ACCENT = {
    "physical": "warm bone-white steel", "fire": "orange fire", "cold": "pale ice-blue", "lightning":
    "pale yellow lightning", "chaos": "sickly violet", "amplify": "amber gold", "morph": "pale teal",
    "trigger": "blood red", "echo": "pale ghostly blue", "sacrifice": "deep crimson blood", "buff": "amber gold", "soul": "pale teal soul-fire",
    "blight": "sickly yellow-green",
}

# id: (accent key, subject)
SKILLS = {
    # VS-02 classes (added by the lead after the merge, same pipeline)
    "arcane_missiles": ("lightning", "three small glowing arcane bolts curving forward on seeking trails"),
    "arcane_overload": ("lightning", "a crackling sphere of arcane energy bursting outward in a shockwave ring"),
    "blood_blade": ("sacrifice", "a curved dagger slashing a wide arc that sprays drops of blood"),
    "deadly_mark": ("chaos", "a glowing brand sigil shaped like a slit eye, burning on a dark surface, smoke around it"),
    "flame_rift": ("fire", "a jagged burning crack tearing open in the ground, flames rising from it"),
    "frost_prison": ("cold", "a ring of tall jagged ice pillars rising in a circle like a cage"),
    "phantom_step": ("echo", "three ghostly blade afterimages streaking forward through a trail of dark smoke"),
    "shadow_thrust": ("chaos", "a thin dagger thrusting straight forward wreathed in dark smoke"),
    # FP-01 (image_to_image edits of skills/shadow_thrust, accent text given in full in the prompt)
    "venom_fan": ("chaos", "five slim throwing knives fanned out in a spread, flying forward, dripping glowing poison "
                  "[accent: sickly green poison]"),
    "umbral_cascade": ("chaos", "a ring of dark shadow blades bursting outward in a circle from a central point, smoky "
                       "shadow tendrils, ghostly dagger silhouettes around the ring"),
    # FP-02 (image_to_image edits of skills/shadow_thrust, same pipeline)
    "rime_shards": ("cold", "four long jagged shards of rime ice flying forward in a narrow fan, frost trails"),
    "tempest_sigil": ("lightning", "a glowing circular rune sigil on dark ground struck from above by forked "
                      "lightning bolts"),
    # FP-03 Summoner (same pipeline; "soul" accent)
    "skeleton_warden": ("soul", "a skeletal warrior with a tall tower shield and a rusted sword rising from a cracked grave"),
    "soul_drain": ("soul", "a pale glowing wisp of soul being torn from a dark silhouette and drawn into an open hand"),
    "bone_explosion": ("soul", "a burst of jagged bone splinters exploding outward from a pile of remains on the ground"),
    "army_of_the_dead": ("soul", "a row of skeletal soldiers with spears rising from the ground under a glowing soul-wave"),
    "arrow_rain": ("physical", "a dense volley of arrows falling steeply from above into the ground"),
    "blight_field": ("chaos", "a patch of cracked ground exhaling poisonous violet fumes and bubbling rot"),
    "bolt_shot": ("physical", "a heavy crossbow bolt flying straight forward with a motion trail"),
    "bone_sentinel": ("physical", "a hulking guardian built of stacked bones and a rusted helm, seen from the front"),
    "challenging_shout": ("physical", "a roaring horned iron helm with shockwave rings bursting from its mouth"),
    "chaos_bolt": ("chaos", "a swirling orb of violet chaos energy with writhing tendrils, flying forward"),
    "cleave": ("physical", "a broad axe blade sweeping in a wide crescent arc with a slash trail"),
    "ember_lance": ("fire", "a burning spear of molten ember flying diagonally from lower left to upper right, trailing sparks"),
    "flicker_strike": ("lightning", "a sword blade appearing in three flickering afterimages joined by lightning"),
    "frag_grenade": ("fire", "a round iron bomb with a lit fuse bursting into shrapnel and flame"),
    "frost_grenade": ("cold", "a round iron flask bomb cracking open with frost and ice shards"),
    "glacial_burst": ("cold", "a burst of jagged ice shards exploding outward from a central point in a ring"),
    "ground_breaker": ("physical", "a massive war hammer smashing down, cracking the ground into flying rock slabs"),
    "ground_slam": ("physical", "an armoured fist punching into the earth, ground cracking outward in a ring"),
    "heavy_strike": ("physical", "a heavy two-handed sword striking downward with a bright impact spark"),
    "hex_nova": ("chaos", "a ring of violet hex runes expanding outward around a cursed sigil"),
    "inner_focus": ("buff", "a calm closed eye inside a glowing mandala of concentric circles"),
    "ironskin": ("buff", "a forearm covered in riveted iron plates, braced, glinting"),
    "meteor": ("fire", "a flaming rock falling from the sky at a steep angle with a fire trail"),
    "minion_strike": ("physical", "a skeletal bony fist punching forward with dust"),
    "palm_strike": ("lightning", "an open palm thrusting forward, crackling with lightning"),
    "quake_stomp": ("physical", "a heavy armoured boot stomping down, shockwave rings and dust around it"),
    "quick_shot": ("physical", "a single arrow loosed from a bowstring at great speed, motion streaks"),
    "rift_step": ("physical", "a torn vertical rift in the air with footsteps vanishing into it"),
    "scatter_shot": ("physical", "five arrows spreading outward in a fan"),
    "shattering_blow": ("physical", "a mace crushing a stone block into flying shards"),
    "shield_charge": ("physical", "a kite shield rushing forward with speed lines and dust"),
    "smoke_dash": ("physical", "a cloaked silhouette dissolving into a swirling plume of smoke, moving sideways"),
    "split_arrow": ("physical", "a single arrow splitting into three arrows mid flight"),
    "storm_arc": ("lightning", "a forked lightning bolt arcing between three points, crackling"),
    "tempest_flurry": ("lightning", "three rapid sword slashes in a flurry, crossed by lightning"),
    "venom_arrow": ("chaos", "an arrow with a dripping poisoned violet-green head"),
    # FP-04 Ranger
    "piercing_shot": ("physical", "a long heavy arrow punching straight through three wooden shields in a row, splinters flying"),
    "explosive_arrow": ("fire", "an arrow with a bound clay powder charge at its head bursting into a fiery explosion"),
    "poison_trap": ("chaos", "an open iron spring trap with jagged jaws on the ground, green venom gas boiling up from it"),
    "arrow_volley": ("physical", "a wide fan of many arrows flying upward together against the sky"),
    "rune_strike": ("physical", "a longsword blade striking the ground and leaving a glowing carved rune sigil in the stone"),
    "lightning_blade": ("lightning", "a sword sweeping in a wide arc trailing forked lightning that leaps to a glowing rune on the ground"),
    "arcane_shield": ("buff", "a translucent hexagonal rune-etched barrier dome around a raised kite shield"),
    "rune_circle": ("physical", "a ring of glowing carved runes on the ground bursting upward in a circular blast of force"),
    "war_cry": ("buff", "a curved war horn blasting golden sound waves"),
    "blood_rite": ("sacrifice", "an open palm cut across, blood pouring down and spreading into a ring of blood on stone"),
    "plague_wave": ("chaos", "a rolling wave of sickly green pestilent mist carrying spores and buzzing flies"),
    "life_theft": ("sacrifice", "a thread of blood streaming from a pale heart into a clawed open hand"),
    "sacrificial_pact": ("sacrifice", "a blood-red binding circle of chains and a ritual dagger driven into its centre"),
}
SUPPORTS = {
    "blood_tithe": ("sacrifice", "a dagger cutting an open palm, drops of blood falling into a bowl"),
    "chain_reaction": ("amplify", "three linked iron chain rings with sparks jumping between them"),
    "cinder_infusion": ("fire", "a glowing coal ember held in an iron cage"),
    "festering": ("chaos", "a rotting sore of violet blight spreading in cracked veins on stone"),
    "focused_bolt": ("morph", "a beam of energy narrowing through a ring lens into a single point"),
    "forking_path": ("amplify", "a single path splitting into two forking branches, carved in stone"),
    "greater_impact": ("amplify", "a hammer head hitting an anvil with a large shockwave"),
    "lingering_flame": ("fire", "a pool of slow fire burning on the ground, lingering"),
    "nova_conversion": ("morph", "an arrow bending into a circle that bursts outward in a ring"),
    "opportunist": ("trigger", "a cracked skull with a dagger poised above it"),
    "quick_channel": ("amplify", "an hourglass with sand pouring very fast, motion lines"),
    "reapers_call": ("trigger", "a reaper's scythe blade crossed over a skull"),
    "storm_infusion": ("lightning", "a crackling ball of lightning held in an iron cage"),
    "tidal_infusion": ("cold", "a curling wave of icy water inside an iron cage"),
    "twin_echo": ("echo", "a sword blade with a translucent ghostly copy echoing behind it"),
    "volley": ("amplify", "a row of arrows nocked side by side"),
    "widened_reach": ("amplify", "two hands pulling a circle wider, arrows pointing outward"),
    # FP-08 skill variants
    "sundering_wave": ("morph", "a sword swing releasing a crescent-shaped cutting wave of force flying forward"),
    "grounded_slam": ("morph", "a heavy hammer striking the ground, a ring of cracked stone bursting outward all around"),
    "close_eruption": ("morph", "a column of energy erupting from the ground in a tight ring around a pair of boots"),
    "frost_infusion": ("cold", "a shard of blue ice held in an iron cage, frost creeping over the bars"),
    "umbral_infusion": ("chaos", "a swirl of violet shadow smoke held in an iron cage"),
    "riposte": ("trigger", "a round shield deflecting a blade, a counter-thrusting sword darting past it"),
    "bloodlust": ("trigger", "a blood-red axe blade over a fallen helm, drops of blood"),
    "last_stand": ("trigger", "a cracked shield planted upright, a glowing heart behind it"),
    "lasting_resolve": ("amplify", "an hourglass wrapped in a golden band, sand falling very slowly"),
    "blood_oath": ("sacrifice", "a hand clasped around a blade, blood running down into a glowing sigil"),
    "afterimage": ("echo", "a running figure leaving a ghostly blue afterimage that bursts apart"),
    "fleet_step": ("amplify", "a winged boot with motion streaks"),
    "grave_swarm": ("amplify", "three small skeletal hands rising from a grave mound"),
    "feral_bond": ("amplify", "a skeletal hand clasping a living hand, a golden thread binding them"),
    "cluster_trap": ("amplify", "three small spiked iron traps in a ring around a centre point"),
    "grave_call": ("trigger", "a skull with a glowing rune rising from a cracked tombstone"),
    "blood_effigy": ("sacrifice", "a small bone effigy dripping blood on an altar stone"),
    "volcanic_rift": ("fire", "a long crack in the ground exploding upward in a line of fire and molten rock"),
    "black_flame": ("chaos", "a crack in the ground burning with black and violet flames"),
    "wandering_rift": ("fire", "a burning crack in the ground snaking forward along a curved path, footprints of fire"),
    "burning_ground": ("fire", "a wide patch of ground smouldering with low persistent flames and embers"),
    "sacrificial_flame": ("sacrifice", "a burning crack in the ground fed by drops of blood from a cut palm"),
    "tectonic_leap": ("physical", "a stone slab breaking twice, a second shockwave ring following the first"),
    "rallying_shout": ("trigger", "an open-mouthed war horn blasting wide sound rings outward"),
    "glacial_tomb": ("cold", "a frozen figure sealed inside a tall block of ice"),
    "missile_storm": ("lightning", "five small arcane bolts spiralling forward on seeking trails"),
    "viper_spread": ("chaos", "seven throwing knives fanned wide, green venom dripping from their tips"),
    "spreading_mark": ("chaos", "a slit-eye brand sigil whose glow spreads outward in widening rings"),
    "marrow_burst": ("physical", "a pile of bones bursting twice, the second blast wider"),
    "phalanx": ("physical", "two skeletal tower shields standing side by side in a shield wall"),
    "storm_of_shafts": ("physical", "three waves of arrows falling from the sky in a dense hail"),
    "cluster_charge": ("fire", "an arrowhead packed with a cluster of glowing powder charges"),
    "widening_circle": ("physical", "a ring of glowing runes spreading wider in concentric circles"),
    "runic_echo": ("echo", "a rune-etched sword with a ghostly copy striking again behind it"),
    "lingering_miasma": ("chaos", "a hanging cloud of green-violet plague mist over cracked ground"),
    "crimson_tide": ("sacrifice", "a wide ring of blood rippling outward across stone"),
}
STATUSES = {
    "bleed": ("sacrifice", "blood drops dripping from a jagged cut"),
    "brittle": ("cold", "a cracked frozen plate about to shatter"),
    "burn": ("fire", "licking flames rising from embers"),
    "chill": ("cold", "a frosted snowflake with cold mist"),
    "freeze": ("cold", "a solid block of ice with a frozen silhouette inside"),
    "mark_blood": ("sacrifice", "a blood-red brand mark burned into skin, a circle with a drop"),
    "mark_shadow": ("chaos", "a shadowy eye brand mark, smoke around it"),
    "mark_soul": ("echo", "a glowing ghostly wisp brand mark inside a circle"),
    "mark_quarry": ("trigger", "a hunter's crosshair brand mark of an arrowhead inside a circle, burned in gold"),
    "poison": ("chaos", "a dripping vial of violet-green poison with a skull bubble"),
    "shock": ("lightning", "a jagged lightning spark jumping between two points"),
    "stun": ("physical", "a dented helm with stars and impact lines circling it"),
    "taunted": ("trigger", "an angry red eye with furrowed brow, staring"),
    "warded": ("buff", "a glowing rune shield circle protecting"),
    "wet": ("cold", "large water droplets falling, dripping wet"),
    "pact_bound": ("sacrifice", "a heart bound tight in crimson chains, a blood seal on the lock"),
    # FP-09c Bloodwood
    "blight": ("blight", "a cluster of swollen spore pods bursting from cracked bark, drifting spores"),
    "overgrown": ("blight", "thorny roots coiling tightly around a boot, pinning it to the ground"),
}
TABLES = {"skills": SKILLS, "supports": SUPPORTS, "statuses": STATUSES}


def prompt(kind, icon_id, master=False):
    accent, subject = TABLES[kind][icon_id]
    return (MASTER_PROMPT if master else EDIT_PROMPT).format(subject=subject, accent=ACCENT[accent])


if __name__ == "__main__":
    print(prompt(sys.argv[1], sys.argv[2]))
