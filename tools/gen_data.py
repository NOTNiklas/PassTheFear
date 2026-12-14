#!/usr/bin/env python3
"""Bootstrap generator for the game's data resources (.tres in data/).

The generated .tres files are the canonical data afterwards (editable in the Godot editor).
Re-running this script OVERWRITES them – only do that while the data still lives here.
"""
import math
import os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
DATA = os.path.join(ROOT, "data")


# ----------------------------------------------------------------------------- tres writer
def gd(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        return repr(round(v, 4))
    if isinstance(v, str):
        return '"' + v.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'
    if isinstance(v, Color):
        return f"Color({v.r}, {v.g}, {v.b}, {v.a})"
    if isinstance(v, V2):
        return f"Vector2({v.x}, {v.y})"
    if isinstance(v, V2i):
        return f"Vector2i({v.x}, {v.y})"
    if isinstance(v, PSA):
        return "PackedStringArray(" + ", ".join(gd(s) for s in v.items) + ")"
    if isinstance(v, dict):
        return "{" + ", ".join(f"{gd(k)}: {gd(x)}" for k, x in v.items()) + "}"
    if isinstance(v, (list, tuple)):
        return "[" + ", ".join(gd(x) for x in v) + "]"
    raise TypeError(v)


class Color:
    def __init__(self, r, g, b, a=1.0):
        self.r, self.g, self.b, self.a = r, g, b, a


class V2:
    def __init__(self, x, y):
        self.x, self.y = round(x, 1), round(y, 1)


class V2i:
    def __init__(self, x, y):
        self.x, self.y = x, y


class PSA:
    def __init__(self, items):
        self.items = list(items)


def write_res(folder, name, script, cls, fields):
    os.makedirs(os.path.join(DATA, folder), exist_ok=True)
    path = os.path.join(DATA, folder, name + ".tres")
    lines = [f'[gd_resource type="Resource" script_class="{cls}" load_steps=2 format=3]', "",
             f'[ext_resource type="Script" path="res://scripts/{script}" id="1_s"]', "",
             "[resource]", 'script = ExtResource("1_s")']
    for k, v in fields.items():
        if isinstance(v, list) and v and all(isinstance(x, str) for x in v) and k in PSA_FIELDS:
            v = PSA(v)
        lines.append(f"{k} = {gd(v)}")
    with open(path, "w") as f:
        f.write("\n".join(lines) + "\n")


PSA_FIELDS = {"valid_tags", "legendary_effects", "guaranteed_items", "immune_statuses", "patterns", "allowed_behaviors", "consumes", "required_statuses", "trigger_damage_types", "trigger_statuses", "damage_taken_types", "tags", "required_tags", "excluded_tags", "starting_skills", "starting_items", "masteries",
              "allowed_tags", "prerequisites", "reward_items"}


# ----------------------------------------------------------------------------- status effects
def status(sid, name, desc, tags, rule, max_stacks, dur, kind, glyph, col, **kw):
    d = dict(status_id=sid, display_name=name, description=desc, tags=tags, stack_rule=rule,
             max_stacks=max_stacks, default_duration=float(dur), magnitude_kind=kind, icon_glyph=glyph,
             color=col)
    d.update(kw)
    return d


STATUSES = [
    status("burn", "Burning", "Takes fire damage over time.", ["fire"], "strongest", 1, 4.0, "dps", "B",
           Color(1, 0.45, 0.1), dot_type="fire"),
    status("poison", "Poisoned", "Takes chaos damage over time. Stacks independently.", ["chaos", "poison"],
           "independent", 20, 3.0, "dps", "P", Color(0.4, 1, 0.3), dot_type="chaos"),
    status("bleed", "Bleeding", "Takes physical damage over time, ignoring armour.", ["physical", "blood"],
           "strongest", 1, 5.0, "dps", "b", Color(0.8, 0.05, 0.05), dot_type="physical"),
    status("chill", "Chilled", "Moves and acts slower.", ["cold"], "strongest", 1, 2.0, "slow", "C",
           Color(0.5, 0.85, 1), default_magnitude=0.3),
    status("freeze", "Frozen", "Cannot move or act.", ["cold", "control"], "strongest", 1, 1.0, "none", "F",
           Color(0.6, 0.95, 1), disables_actions=True, boss_duration_mult=0.3),
    status("stun", "Stunned", "Cannot move or act.", ["physical", "control"], "strongest", 1, 0.5, "none", "S",
           Color(1, 0.9, 0.4), disables_actions=True, boss_duration_mult=0.3),
    status("shock", "Shocked", "Takes increased damage.", ["lightning"], "strongest", 1, 4.0, "damage_taken",
           "Z", Color(0.85, 0.75, 1), default_magnitude=0.2),
    status("brittle", "Brittle", "Takes increased physical damage.", ["cold"], "strongest", 1, 4.0,
           "damage_taken", "R", Color(0.75, 0.9, 1), default_magnitude=0.15, damage_taken_types=["physical"]),
    status("wet", "Wet", "Soaked: conducts lightning, resists ignition.", ["water"], "strongest", 1, 6.0, "none",
           "W", Color(0.3, 0.5, 1)),
    status("warded", "Warded", "Shielded by an ally: takes 25% less damage.", ["aura"], "strongest", 1, 5.0,
           "damage_taken", "+", Color(0.5, 1.0, 0.6), default_magnitude=-0.25, is_debuff=False),
    status("taunted", "Taunted", "Forced to fight the one who taunted it.", ["control", "warcry"], "strongest", 1,
           4.0, "none", "T", Color(1, 0.55, 0.2)),
    status("mark_shadow", "Shadow Mark", "Marked by shadow: takes 10% increased damage. A critical hit "
           "detonates the mark (Phantom Burst).", ["mark", "shadow"], "strongest", 1, 8.0, "damage_taken",
           "M", Color(0.5, 0.3, 0.8), default_magnitude=0.1),
    status("mark_blood", "Blood Mark", "Marked by blood.", ["mark", "blood"], "strongest", 1, 8.0, "none",
           "M", Color(0.9, 0.1, 0.2)),
    status("mark_soul", "Soul Mark", "Marked for the soul harvest.", ["mark", "soul"], "strongest", 1, 8.0,
           "none", "M", Color(0.4, 0.9, 0.9)),
    status("mark_quarry", "Hunter's Mark", "Marked as the Ranger's quarry: takes 8% increased damage.",
           ["mark"], "strongest", 1, 8.0, "damage_taken", "H", Color(0.95, 0.8, 0.35), default_magnitude=0.08),
    # FP-06: the Bloodbinder's curse (Sacrificial Pact, CrimsonPact). Magnitude = increased damage over time taken.
    status("pact_bound", "Pact-Bound", "Bound by a blood pact: takes increased damage over time. When it dies, its "
           "life flows back to the one who bound it.", ["curse", "blood"], "strongest", 1, 6.0, "dot_taken", "P",
           Color(0.75, 0.05, 0.15), default_magnitude=0.2),
    # FP-09c: the Bloodwood's corruption (spore ground, briar spit, the Mother). Magnitude = increased
    # chaos (poison) damage taken per stack; each stack also costs 2 % maximum life. A stack falls off
    # every 6 s; fire damage you deal burns one away; ten stacks burst into Overgrown.
    status("blight", "Blighted", "Corrupted by the Bloodwood: takes 4% increased poison damage and loses 2% "
           "maximum life per stack. Sheds a stack every 6 seconds; dealing fire damage burns one away. At 10 "
           "stacks the blight bursts and roots you in place.", ["chaos", "poison", "blight"], "stacks", 10, 6.0,
           "damage_taken", "~", Color(0.45, 0.75, 0.2), default_magnitude=0.04, damage_taken_types=["chaos"],
           decay_one_stack=True, max_life_loss_per_stack=0.02, on_max_status="overgrown", cleansed_by_fire=True),
    status("overgrown", "Overgrown", "Roots burst through the skin: cannot move.", ["blight", "control"],
           "strongest", 1, 1.2, "slow", "O", Color(0.55, 0.35, 0.2), default_magnitude=0.9),
]


# ----------------------------------------------------------------------------- reactions
def reaction(rid, name, desc, trigger, col, **kw):
    d = dict(reaction_id=rid, display_name=name, description=desc, trigger=trigger, color=col)
    d.update(kw)
    return d


REACTIONS = [
    reaction("toxic_burn", "Toxic Burn", "Burning poison erupts: chaos damage around the target and poison "
             "spreads to nearby foes.", "status_applied", Color(0.7, 0.9, 0.2),
             trigger_statuses=["burn", "poison"], required_statuses=["burn", "poison"], priority=20,
             effect="burst", damage_type="chaos", damage_mult=1.5, flat_damage=4.0, radius=3.0,
             apply_status="poison", apply_magnitude_mult=0.5, apply_duration=3.0, cooldown=2.0),
    reaction("shatter", "Shatter", "A physical blow shatters a frozen target, hurting foes around it and "
             "leaving them brittle.", "hit", Color(0.75, 0.95, 1.0),
             trigger_damage_types=["physical"], required_statuses=["freeze"], priority=30, consumes=["freeze"],
             effect="burst", damage_type="physical", damage_mult=0.6, flat_damage=6.0, radius=2.5,
             apply_status="brittle", cooldown=1.0),
    reaction("electrified_ground", "Electrified Ground", "Lightning through a soaked target electrifies the ground, "
             "shocking everything that stands in it.", "hit", Color(0.55, 0.7, 1.0),
             trigger_damage_types=["lightning"], required_statuses=["wet"], priority=30, consumes=["wet"],
             effect="zone", damage_type="lightning", damage_mult=0.12, flat_damage=2.0, radius=3.0,
             apply_status="shock", zone_duration=4.0, zone_tick=0.5, cooldown=3.0),
    reaction("steam_burst", "Steam Burst", "Fire boils the water off a soaked target in a scalding cloud.",
             "hit", Color(0.9, 0.9, 0.9), trigger_damage_types=["fire"], required_statuses=["wet"], priority=20,
             consumes=["wet", "burn"], effect="burst", damage_type="fire", damage_mult=0.4, flat_damage=3.0,
             radius=2.5, cooldown=1.5),
    reaction("overload", "Overload", "Shock meets flame: the target discharges a lightning burst.",
             "status_applied", Color(1.0, 0.85, 0.3), trigger_statuses=["shock", "burn"],
             required_statuses=["shock", "burn"], priority=10, consumes=["shock"], effect="burst",
             damage_type="lightning", damage_mult=1.0, flat_damage=8.0, radius=2.0, cooldown=2.5),
    # VS-02 class reactions (Master Plan §22): Shadowblade marks + crits, bleed + fire hybrids
    reaction("phantom_burst", "Phantom Burst", "A critical hit detonates a Shadow Mark: shadow tears the target "
             "and the foes around it.", "critical_hit", Color(0.6, 0.25, 0.95), required_statuses=["mark_shadow"],
             priority=25, consumes=["mark_shadow"], effect="burst", damage_type="chaos", damage_mult=0.6,
             flat_damage=8.0, radius=3.0, cooldown=1.5),
    reaction("blood_blaze", "Blood Blaze", "Fire ignites open wounds: the bleeding target bursts into flame, "
             "burning the foes beside it.", "hit", Color(1.0, 0.3, 0.15), trigger_damage_types=["fire"],
             required_statuses=["bleed"], priority=20, consumes=["bleed"], effect="burst", damage_type="fire",
             damage_mult=0.5, flat_damage=6.0, radius=2.5, apply_status="burn", cooldown=2.0),
]


# ----------------------------------------------------------------------------- skills
def skill(sid, name, desc, tags, behavior, dtype, dmin, dmax, **kw):
    d = dict(skill_id=sid, display_name=name, description=desc, tags=tags, behavior=behavior,
             damage_type=dtype, base_damage_min=float(dmin), base_damage_max=float(dmax))
    d.update(kw)
    return d


C = Color
SKILLS = [
    # Warden (new roster, ADR-0002) – spends Combat Focus
    skill("shattering_blow", "Shattering Blow", "A crushing overhead blow. Spends up to 40 Combat Focus: up to "
          "100% more damage and a much higher stun chance.", ["attack", "melee", "physical"], "melee_arc",
          "physical", 6, 10, weapon_damage_mult=1.6, mana_cost=6.0, cast_time=0.6, skill_range=2.8,
          arc_degrees=100.0, status_effect="stun", status_chance=25.0, animation="Attack2",
          vfx_color=C(1, 0.8, 0.55), icon_glyph="X", class_resource_spend=40.0,
          spend_bonus={"damage_more": 100.0, "status_chance_add": 75.0}),
    skill("ironskin", "Ironskin", "Harden yourself for 6 seconds: +60% armour, +10% to all elemental "
          "resistances and life regeneration. Spends up to 50 Combat Focus to double the effect.",
          ["spell", "buff", "duration"], "buff", "physical", 0, 0, mana_cost=10.0, cooldown=12.0, cast_time=0.35,
          duration=6.0, animation="Cast", vfx_color=C(0.75, 0.75, 0.85), icon_glyph="I",
          buff_stats={"armor_inc": 60.0, "res_all": 10.0, "life_regen": 4.0}, class_resource_spend=50.0,
          spend_bonus={"buff_scale": 1.0}),
    skill("challenging_shout", "Challenging Shout", "A booming challenge: enemies within 6 m are taunted for "
          "4 seconds and must fight you. Each taunted enemy grants Combat Focus.", ["warcry", "area", "duration"],
          "nova", "physical", 0, 0, mana_cost=8.0, cooldown=8.0, cast_time=0.4, area_radius=6.0,
          status_effect="taunted", status_chance=100.0, animation="Cast", vfx_color=C(1, 0.55, 0.2),
          icon_glyph="!"),
    skill("ground_breaker", "Ground Breaker", "Leap and break the ground: area damage that leaves enemies "
          "brittle. Spends up to 30 Combat Focus for a larger, stronger impact.",
          ["attack", "melee", "area", "physical"], "leap_slam", "physical", 10, 16, weapon_damage_mult=1.6,
          mana_cost=12.0, cooldown=4.0, cast_time=0.75, skill_range=6.0, area_radius=3.0,
          status_effect="brittle", status_chance=100.0, animation="Attack2", vfx_color=C(0.85, 0.65, 0.4),
          icon_glyph="B", class_resource_spend=30.0, spend_bonus={"area_inc": 60.0, "damage_more": 30.0}),
    # Arcanist (VS-02, documentation/gameplay/classes/ARCANIST.md) – alternating elements build Arcane Energy
    skill("arcane_missiles", "Arcane Missiles", "Three seeking bolts of storm-charged arcana (lightning). "
          "Chance to shock. A lightning spell for Arcane Resonance.", ["spell", "projectile", "lightning"],
          "projectile", "lightning", 2, 4, mana_cost=4.0, cast_time=0.45, skill_range=20.0, projectile_count=3,
          arc_degrees=14.0, projectile_speed=22.0, projectile_homing=3.0, status_effect="shock",
          status_chance=10.0, animation="Attack", vfx_color=C(0.75, 0.6, 1.0), icon_glyph="A",
          vfx_style="arcane_missiles"),
    skill("flame_rift", "Flame Rift", "Tear open a burning rift in the ground toward the target. Enemies on it "
          "burn for 3 seconds. A fire spell for Arcane Resonance.", ["spell", "area", "fire", "ground", "duration"],
          "ground_target", "fire", 7, 11, mana_cost=10.0, cooldown=2.0, cast_time=0.55, skill_range=10.0,
          area_radius=1.1, ground_shape="line", line_length=7.0, duration=3.0, status_effect="burn",
          status_chance=30.0, animation="Cast", vfx_color=C(1.0, 0.45, 0.12), icon_glyph="R",
          vfx_style="flame_rift"),
    skill("frost_prison", "Frost Prison", "A ring of ice erupts at the target and locks every enemy inside in ice "
          "for 1.6 seconds (bosses briefly). A cold spell for Arcane Resonance.", ["spell", "area", "cold", "duration"],
          "ground_target", "cold", 10, 15, mana_cost=12.0, cooldown=6.0, cast_time=0.5, skill_range=14.0,
          area_radius=2.8, duration=0.45, status_effect="freeze", status_chance=100.0, status_duration=1.6,
          animation="Cast", vfx_color=C(0.55, 0.88, 1.0), icon_glyph="P", vfx_style="frost_prison"),
    skill("arcane_overload", "Arcane Overload", "Discharge your resonance in a blast around you. Spends up to 100 "
          "Arcane Energy for up to 150% more damage and a wider blast. Its damage is split across your resonating "
          "elements and inflicts their ailments.", ["spell", "area", "fire", "cold", "lightning"], "nova",
          "lightning", 12, 18, mana_cost=10.0, cooldown=4.0, cast_time=0.6, area_radius=4.0,
          status_effect="shock", status_chance=50.0, animation="Attack2", vfx_color=C(0.7, 0.5, 1.0),
          icon_glyph="O", vfx_style="arcane_overload", class_resource_spend=100.0,
          spend_bonus={"damage_more": 150.0, "area_inc": 50.0, "status_chance_add": 50.0}),
    # FP-03: Summoner (documentation/gameplay/classes/SUMMONER.md) – kills, Soul Marks and Soul Drain build Soul Energy
    skill("skeleton_warden", "Skeleton Warden", "Raise a skeletal warden with a tower shield and a rusted blade that "
          "guards you until it is destroyed. Up to three stand at once.", ["spell", "minion"], "summon", "physical",
          0, 0, mana_cost=16.0, cooldown=1.0, cast_time=0.6, skill_range=3.0, duration=0.0,
          summon_enemy_id="skeleton_warden", summon_cap=3, animation="Cast", vfx_color=C(0.75, 0.9, 0.85),
          icon_glyph="W", vfx_style="skeleton_warden"),
    skill("soul_drain", "Soul Drain", "Tear a thread of soul from an enemy: chaos damage that brands it with a Soul "
          "Mark. Each hit feeds 3 Soul Energy; a marked enemy that dies gives up 10 more.",
          ["spell", "projectile", "chaos", "soul"], "projectile", "chaos", 5, 9, mana_cost=5.0, cast_time=0.45,
          skill_range=18.0, projectile_speed=20.0, status_effect="mark_soul", status_chance=100.0,
          animation="Attack", vfx_color=C(0.4, 0.9, 0.85), icon_glyph="D", vfx_style="soul_drain"),
    skill("bone_explosion", "Bone Explosion", "Detonate the remains of the dead at the target. With remains within 3 "
          "metres the blast deals 80% more damage over a 50% larger area and feeds 4 Soul Energy; without, a weaker "
          "burst of bone splinters.", ["spell", "area", "physical", "bone"], "ground_target", "physical", 10, 16,
          mana_cost=10.0, cooldown=1.5, cast_time=0.5, skill_range=14.0, area_radius=2.5, status_effect="bleed",
          status_chance=25.0, animation="Cast", vfx_color=C(0.9, 0.85, 0.7), icon_glyph="B",
          vfx_style="bone_explosion"),
    skill("army_of_the_dead", "Army of the Dead", "Call the dead to war. Spends up to 100 Soul Energy: a soul-wave "
          "around you and one risen soldier per 20 Energy, fighting beside you for 10 seconds.",
          ["spell", "area", "chaos", "minion"], "nova", "chaos", 6, 10, mana_cost=12.0, cooldown=6.0, cast_time=0.6,
          area_radius=4.0, animation="Attack2", vfx_color=C(0.35, 0.85, 0.8), icon_glyph="A",
          vfx_style="army_of_the_dead", class_resource_spend=100.0, spend_bonus={"damage_more": 60.0}),
    # FP-04: Ranger (documentation/gameplay/classes/RANGER.md) – precise hits, Hunter's Marks, long shots and
    # sprung traps build Hunter's Instinct; Volley spends it
    skill("piercing_shot", "Piercing Shot", "A heavy arrow that drives through up to three enemies and brands each "
          "with a Hunter's Mark. Hits from 9 metres or more feed more Hunter's Instinct.",
          ["attack", "projectile", "physical", "mark"], "projectile", "physical", 4, 7, weapon_damage_mult=1.3,
          mana_cost=5.0, cast_time=0.5, skill_range=26.0, pierce=3, projectile_speed=36.0,
          status_effect="mark_quarry", status_chance=100.0, animation="Attack", vfx_color=C(0.95, 0.9, 0.7),
          icon_glyph="I", vfx_style="piercing_shot"),
    skill("explosive_arrow", "Explosive Arrow", "An arrow packed with ember-powder that bursts where it strikes, "
          "hitting everything within 2.5 metres. Chance to burn.", ["attack", "projectile", "area", "fire"],
          "projectile", "fire", 5, 8, weapon_damage_mult=0.9, mana_cost=9.0, cooldown=1.0, cast_time=0.55,
          skill_range=22.0, projectile_speed=26.0, impact_radius=2.5, status_effect="burn", status_chance=30.0,
          animation="Attack2", vfx_color=C(1.0, 0.55, 0.2), icon_glyph="X", vfx_style="explosive_arrow"),
    skill("poison_trap", "Poison Trap", "Throw a spring trap. It arms after a moment; when an enemy comes within "
          "1.8 metres it bursts into a poison cloud for 3 seconds. Up to three traps at once.",
          ["trap", "area", "chaos", "poison", "duration"], "trap", "chaos", 3, 5, mana_cost=8.0, cooldown=0.8,
          cast_time=0.4, skill_range=12.0, area_radius=3.0, duration=3.0, summon_cap=3, status_effect="poison",
          status_chance=60.0, animation="Cast", vfx_color=C(0.45, 0.95, 0.35), icon_glyph="T",
          vfx_style="poison_trap"),
    skill("arrow_volley", "Volley", "Loose a wide volley of five arrows. Spends up to 100 Hunter's Instinct: up to five "
          "more arrows and 40% more damage.", ["attack", "projectile", "physical"], "projectile", "physical", 2, 4,
          weapon_damage_mult=0.7, mana_cost=10.0, cooldown=3.0, cast_time=0.6, skill_range=20.0,
          projectile_count=5, arc_degrees=50.0, projectile_speed=28.0, animation="Attack2",
          vfx_color=C(0.9, 0.95, 0.8), icon_glyph="V", vfx_style="arrow_volley", class_resource_spend=100.0,
          spend_bonus={"projectile_add": 5.0, "damage_more": 40.0}),
    # FP-05: Runeknight (documentation/gameplay/classes/RUNEKNIGHT.md) – skills inscribe runes that resonate with
    # each other (RuneResonance); Rune Circle spends Rune Resonance and detonates them.
    skill("rune_strike", "Rune Strike", "A sword blow that etches a Force Rune into the ground before you. Strikes "
          "20% harder for each of your runes already under the target.", ["attack", "melee", "physical", "rune"],
          "melee_arc", "physical", 4, 7, weapon_damage_mult=1.25, mana_cost=4.0, cast_time=0.5, skill_range=2.7,
          arc_degrees=110.0, animation="Attack", vfx_color=C(1.0, 0.8, 0.45), icon_glyph="R",
          vfx_style="rune_strike"),
    skill("lightning_blade", "Lightning Blade", "A crackling sweep that etches a Storm Rune. Lightning leaps from each "
          "of your runes within 8 m to the nearest enemy beside it. Chance to shock.",
          ["attack", "melee", "area", "lightning", "rune"], "melee_arc", "lightning", 6, 11, weapon_damage_mult=0.7,
          mana_cost=8.0, cooldown=1.5, cast_time=0.55, skill_range=3.2, arc_degrees=150.0, status_effect="shock",
          status_chance=20.0, animation="Attack2", vfx_color=C(0.6, 0.75, 1.0), icon_glyph="L",
          vfx_style="lightning_blade"),
    skill("arcane_shield", "Arcane Shield", "Wrap yourself in a barrier that absorbs damage (12% of maximum life + 20) "
          "for 6 seconds and etch a Ward Rune at your feet. While you stand in it you take 25% less damage.",
          ["spell", "buff", "duration", "rune"], "buff", "physical", 0, 0, mana_cost=12.0, cooldown=9.0,
          cast_time=0.4, duration=6.0, animation="Cast", vfx_color=C(0.5, 1.0, 0.75), icon_glyph="A",
          vfx_style="arcane_shield", buff_stats={"armor_inc": 30.0, "res_all": 8.0}),
    skill("rune_circle", "Rune Circle", "A ring of force bursts around you and every rune of yours within 12 m "
          "detonates; each rune bursts 15% harder for every other rune that goes with it. Spends up to 100 Rune "
          "Resonance: up to 60% more damage.", ["spell", "area", "physical", "rune"], "nova", "physical", 7, 12,
          mana_cost=14.0, cooldown=3.0, cast_time=0.6, area_radius=4.0, status_effect="stun", status_chance=15.0,
          animation="Cast", vfx_color=C(0.75, 0.7, 1.0), icon_glyph="O", vfx_style="rune_circle",
          class_resource_spend=100.0, spend_bonus={"damage_more": 60.0, "area_inc": 30.0}),
    # FP-06: Bloodbinder (documentation/gameplay/classes/BLOODBINDER.md) – life and mana trade against each other
    # (CrimsonPact): spent life becomes Vitae; Sacrificial Pact and Plague Wave spend it.
    skill("blood_rite", "Blood Rite", "Spill 8% of your maximum life in a ring of blood around you. Enemies caught "
          "in it can bleed. The spilled life becomes Vitae, and the rite returns 60% of it to you as mana.",
          ["spell", "area", "physical", "blood"], "nova", "physical", 9, 15, mana_cost=0.0, cooldown=0.5,
          cast_time=0.45, area_radius=4.0, status_effect="bleed", status_chance=50.0, animation="Cast",
          vfx_color=C(0.85, 0.08, 0.12), icon_glyph="B", vfx_style="blood_rite", life_cost_pct=8.0),
    skill("plague_wave", "Plague Wave", "Send a rolling wave of pestilence toward the target. Everything it washes "
          "over is poisoned. Spends up to 25 Vitae: up to 100% more damage over time.",
          ["spell", "area", "chaos", "poison", "dot", "ground"], "ground_target", "chaos", 6, 10, mana_cost=10.0,
          cooldown=1.2, cast_time=0.55, skill_range=10.0, area_radius=1.4, ground_shape="line", line_length=8.0,
          duration=0.35, status_effect="poison", status_chance=80.0, animation="Cast", vfx_color=C(0.5, 0.8, 0.2),
          icon_glyph="W", vfx_style="plague_wave", class_resource_spend=25.0, spend_bonus={"dot_more": 100.0}),
    skill("life_theft", "Life Theft", "A thread of blood leaps between up to three enemies and drinks from each: you "
          "heal for 25% of the damage dealt. Life it would heal past your maximum becomes Vitae.",
          ["spell", "chain", "physical", "blood"], "chain", "physical", 6, 11, mana_cost=7.0, cast_time=0.45,
          skill_range=12.0, chain_count=2, animation="Attack", vfx_color=C(0.95, 0.15, 0.25), icon_glyph="T",
          vfx_style="life_theft"),
    skill("sacrificial_pact", "Sacrificial Pact", "Bind every enemy in an area to a blood pact for 6 seconds: they "
          "take 20% increased damage over time, and when one dies its life flows back to you (3% of your maximum "
          "life and 8 Vitae). Spends up to 50 Vitae: up to 30% more, and 4 seconds longer.",
          ["spell", "area", "curse", "chaos", "duration"], "ground_target", "chaos", 2, 4, mana_cost=9.0,
          cooldown=3.0, cast_time=0.45, skill_range=14.0, area_radius=3.4, duration=0.3, animation="Cast",
          vfx_color=C(0.7, 0.05, 0.3), icon_glyph="P", vfx_style="sacrificial_pact", class_resource_spend=50.0,
          spend_bonus={"pact_power": 1.0}),
    # FP-02: Arcanist learnable skills (ClassDefinition.learnable_skills, unlocked by level)
    skill("rime_shards", "Rime Shards", "Hurl four shards of rime in a narrow fan. Each can chill; a chilled "
          "enemy is slowed. A cold spell for Arcane Resonance.", ["spell", "projectile", "cold"], "projectile",
          "cold", 3, 6, mana_cost=5.0, cast_time=0.4, skill_range=16.0, projectile_count=4, arc_degrees=24.0,
          projectile_speed=24.0, status_effect="chill", status_chance=40.0, animation="Attack",
          vfx_color=C(0.6, 0.9, 1.0), icon_glyph="S", unlock_level=4),
    skill("tempest_sigil", "Tempest Sigil", "Inscribe a storm sigil on the ground: for 4 seconds lightning lashes "
          "every enemy standing on it. Chance to shock. A lightning spell for Arcane Resonance.",
          ["spell", "area", "lightning", "ground", "duration"], "ground_target", "lightning", 5, 8, mana_cost=14.0,
          cooldown=8.0, cast_time=0.5, skill_range=14.0, area_radius=3.2, duration=4.0, status_effect="shock",
          status_chance=25.0, animation="Cast", vfx_color=C(0.75, 0.8, 1.0), icon_glyph="T",
          vfx_style="tempest_sigil", unlock_level=8),
    # Shadowblade (VS-02, documentation/gameplay/classes/SHADOWBLADE.md) – crits and marks build Shadow Energy
    skill("shadow_thrust", "Shadow Thrust", "A swift, precise thrust wreathed in shadow. Chance to poison.",
          ["attack", "melee", "physical", "shadow"], "melee_arc", "physical", 2, 4, weapon_damage_mult=1.2,
          cast_time=0.4, skill_range=2.6, arc_degrees=60.0, status_effect="poison", status_chance=20.0,
          animation="Attack", vfx_color=C(0.6, 0.35, 0.9), icon_glyph="/", vfx_style="shadow_thrust"),
    skill("blood_blade", "Blood Blade", "A wide, cruel slash that opens bleeding wounds. Spends up to 40 Shadow "
          "Energy: up to 60% more damage and one shadow copy per 20 Energy that repeats the slash.",
          ["attack", "melee", "area", "physical", "blood"], "melee_arc", "physical", 4, 8, weapon_damage_mult=1.5,
          mana_cost=7.0, cast_time=0.55, skill_range=2.9, arc_degrees=150.0, status_effect="bleed",
          status_chance=60.0, animation="Attack2", vfx_color=C(0.8, 0.1, 0.15), icon_glyph="V",
          vfx_style="blood_blade", class_resource_spend=40.0, spend_bonus={"damage_more": 60.0}),
    skill("phantom_step", "Phantom Step", "Step through the shadows to the target, cutting every enemy you pass. "
          "Invulnerable during the step; each enemy struck grants Shadow Energy.",
          ["attack", "melee", "movement", "physical", "shadow"], "dash", "physical", 3, 6, weapon_damage_mult=0.9,
          mana_cost=6.0, cooldown=3.0, cast_time=0.05, skill_range=7.5, area_radius=1.5, duration=0.2,
          animation="Dodge", vfx_color=C(0.5, 0.25, 0.8), icon_glyph="S", vfx_style="phantom_step"),
    skill("deadly_mark", "Deadly Mark", "Brand enemies in an area with a Shadow Mark for 8 seconds and poison "
          "them. Marked enemies take 10% increased damage; your critical hits detonate the mark (Phantom Burst).",
          ["spell", "mark", "shadow", "chaos", "area", "duration"], "ground_target", "chaos", 4, 7, mana_cost=8.0,
          cooldown=6.0, cast_time=0.35, skill_range=12.0, area_radius=2.6, duration=0.3,
          status_effect="mark_shadow", status_chance=100.0, extra_status="poison", extra_status_chance=100.0,
          animation="Cast", vfx_color=C(0.65, 0.3, 0.95), icon_glyph="M", vfx_style="deadly_mark"),
    # FP-01: Shadowblade skills learned with level (ClassDefinition.learnable_skills)
    skill("venom_fan", "Venom Fan", "Fling a fan of five poisoned throwing knives. Each knife can poison; a knife "
          "that strikes a Shadow-Marked enemy feeds the shadow like any hit.",
          ["attack", "projectile", "physical", "chaos", "shadow"], "projectile", "physical", 2, 5,
          weapon_damage_mult=0.55, mana_cost=6.0, cast_time=0.45, skill_range=11.0, projectile_count=5,
          arc_degrees=40.0, projectile_speed=22.0, status_effect="poison", status_chance=35.0, animation="Attack",
          vfx_color=C(0.45, 0.75, 0.3), icon_glyph="F", unlock_level=4),
    skill("umbral_cascade", "Umbral Cascade", "Release the gathered shadow: a ring of darkness cuts everything "
          "around you. Spends up to 100 Shadow Energy: up to 50% more damage and one shadow copy per 20 Energy, "
          "each appearing beside an enemy within 8 metres to repeat the cut.",
          ["attack", "melee", "area", "physical", "shadow"], "nova", "physical", 4, 8, weapon_damage_mult=0.9,
          mana_cost=10.0, cooldown=5.0, cast_time=0.5, area_radius=3.0, status_effect="bleed", status_chance=40.0,
          animation="Attack2", vfx_color=C(0.5, 0.2, 0.75), icon_glyph="U", vfx_style="umbral_cascade",
          class_resource_spend=100.0, spend_bonus={"damage_more": 50.0}, unlock_level=8),
    # Warrior
    skill("heavy_strike", "Heavy Strike", "A forceful weapon blow. Chance to stun.",
          ["attack", "melee", "physical"], "melee_arc", "physical", 2, 4, weapon_damage_mult=1.3,
          cast_time=0.55, skill_range=2.6, arc_degrees=90.0, status_effect="stun", status_chance=20.0,
          animation="Attack", vfx_color=C(1, 0.9, 0.7), icon_glyph="H"),
    skill("cleave", "Cleave", "A wide sweeping swing that hits all enemies in front of you.",
          ["attack", "melee", "area", "physical"], "melee_arc", "physical", 3, 6,
          weapon_damage_mult=1.0, mana_cost=5.0, cast_time=0.65, skill_range=3.2, arc_degrees=170.0,
          animation="Attack", vfx_color=C(1, 0.85, 0.6), icon_glyph="C"),
    skill("ground_slam", "Ground Slam", "Smash the ground, sending a shockwave forward. Stuns.",
          ["attack", "melee", "area", "physical"], "leap_slam", "physical", 8, 14,
          weapon_damage_mult=1.5, mana_cost=10.0, cooldown=3.0, cast_time=0.75, skill_range=5.5,
          area_radius=2.6, status_effect="stun", status_chance=60.0, animation="Attack2",
          vfx_color=C(0.9, 0.7, 0.4), icon_glyph="S"),
    skill("war_cry", "War Cry", "Let out a cry: +40% armour and +25% damage for 6 seconds.",
          ["spell", "duration"], "buff", "physical", 0, 0, mana_cost=12.0, cooldown=10.0,
          cast_time=0.4, duration=6.0, animation="Cast", vfx_color=C(1, 0.4, 0.2),
          buff_stats={"armor_inc": 40.0, "damage": 25.0}, icon_glyph="W"),
    skill("shield_charge", "Shield Charge", "Charge forward, damaging and stunning enemies in your path.",
          ["attack", "melee", "movement", "physical"], "dash", "physical", 5, 9, weapon_damage_mult=0.8,
          mana_cost=8.0, cooldown=2.5, cast_time=0.1, skill_range=7.0, area_radius=1.4,
          status_effect="stun", status_chance=50.0, duration=0.35, animation="Dodge",
          vfx_color=C(0.8, 0.8, 1), icon_glyph="G"),
    # Ranger
    skill("quick_shot", "Quick Shot", "Fire a fast arrow.", ["attack", "projectile", "physical"],
          "projectile", "physical", 2, 4, weapon_damage_mult=1.0, cast_time=0.45, skill_range=22.0,
          projectile_speed=28.0, animation="Attack", vfx_color=C(0.9, 0.85, 0.7), icon_glyph="A"),
    skill("split_arrow", "Split Arrow", "Fire a fan of five arrows.",
          ["attack", "projectile", "physical"], "projectile", "physical", 1, 3,
          weapon_damage_mult=0.75, mana_cost=6.0, cast_time=0.55, skill_range=20.0, projectile_count=5,
          projectile_speed=26.0, arc_degrees=40.0, animation="Attack", vfx_color=C(0.8, 0.9, 1),
          icon_glyph="V"),
    skill("venom_arrow", "Venom Arrow", "An arrow coated in venom that poisons and pierces.",
          ["attack", "projectile", "chaos", "duration"], "projectile", "chaos", 4, 7,
          weapon_damage_mult=0.9, mana_cost=7.0, cast_time=0.5, skill_range=22.0, pierce=2,
          projectile_speed=26.0, status_effect="poison", status_chance=100.0,
          animation="Attack", vfx_color=C(0.4, 1, 0.3), icon_glyph="P", unlock_level=4),
    skill("arrow_rain", "Arrow Rain", "Call down a hail of arrows on the target area.",
          ["attack", "area", "physical"], "ground_target", "physical", 6, 10, weapon_damage_mult=1.2,
          mana_cost=12.0, cooldown=4.0, cast_time=0.6, skill_range=16.0, area_radius=3.4,
          duration=0.6, animation="Attack", vfx_color=C(1, 0.95, 0.8), icon_glyph="R",
          delivery="sky_fall_many", unlock_level=8),
    skill("rift_step", "Rift Step", "Blink a short distance toward the cursor.",
          ["spell", "movement"], "dash", "physical", 0, 0, mana_cost=6.0, cooldown=2.0, cast_time=0.05,
          skill_range=7.0, duration=0.12, animation="Cast", vfx_color=C(0.6, 0.4, 1), icon_glyph="T"),
    # Sorcerer
    skill("ember_lance", "Ember Lance", "Hurl a lance of fire. Chance to ignite.",
          ["spell", "projectile", "fire"], "projectile", "fire", 6, 10, mana_cost=4.0, cast_time=0.55,
          skill_range=22.0, projectile_speed=22.0, status_effect="burn", status_chance=25.0,
          animation="Attack", vfx_color=C(1, 0.45, 0.1), icon_glyph="F"),
    skill("storm_arc", "Storm Arc", "Lightning that leaps between up to four enemies. Shocks.",
          ["spell", "chain", "lightning"], "chain", "lightning", 3, 15, mana_cost=7.0, cast_time=0.5,
          skill_range=14.0, chain_count=4, status_effect="shock", status_chance=30.0,
          animation="Attack", vfx_color=C(0.8, 0.7, 1), icon_glyph="L"),
    skill("glacial_burst", "Glacial Burst", "An explosion of frost around you. Chills and may freeze.",
          ["spell", "area", "cold"], "nova", "cold", 9, 14, mana_cost=12.0, cooldown=1.5,
          cast_time=0.6, area_radius=4.5, status_effect="freeze", status_chance=30.0,
          animation="Attack2", vfx_color=C(0.5, 0.85, 1), icon_glyph="B"),
    skill("meteor", "Meteor", "Call a burning rock from the sky onto the target area.",
          ["spell", "area", "fire"], "ground_target", "fire", 30, 45, mana_cost=22.0, cooldown=5.0,
          cast_time=0.8, skill_range=16.0, area_radius=3.0, duration=1.0, status_effect="burn",
          status_chance=60.0, animation="Cast", vfx_color=C(1, 0.35, 0.05), icon_glyph="M",
          delivery="sky_fall"),
    # Witch
    skill("chaos_bolt", "Chaos Bolt", "A bolt of corruption that poisons.",
          ["spell", "projectile", "chaos"], "projectile", "chaos", 6, 11, mana_cost=4.0, cast_time=0.5,
          skill_range=20.0, projectile_speed=18.0, status_effect="poison", status_chance=40.0,
          animation="Attack", vfx_color=C(0.5, 1, 0.3), icon_glyph="X"),
    skill("blight_field", "Blight Field", "Corrupt the ground: enemies inside are poisoned over time.",
          ["spell", "area", "chaos", "duration"], "ground_target", "chaos", 3, 5, mana_cost=10.0,
          cooldown=1.0, cast_time=0.55, skill_range=14.0, area_radius=3.0, duration=4.0,
          status_effect="poison", status_chance=100.0, animation="Cast", vfx_color=C(0.35, 0.8, 0.2),
          icon_glyph="Z"),
    skill("bone_sentinel", "Bone Sentinel", "Raise a skeletal guardian that fights for you (max 3).",
          ["spell", "minion", "duration"], "summon", "physical", 0, 0, mana_cost=18.0, cooldown=2.0,
          cast_time=0.7, skill_range=3.0, duration=30.0, summon_enemy_id="bone_sentinel",
          animation="Cast", vfx_color=C(0.6, 0.9, 1), icon_glyph="N"),
    skill("hex_nova", "Hex Nova", "A ring of withering chaos that also slows enemies.",
          ["spell", "area", "chaos"], "nova", "chaos", 7, 12, mana_cost=12.0, cooldown=2.0,
          cast_time=0.6, area_radius=5.0, status_effect="chill", status_chance=100.0,
          animation="Attack2", vfx_color=C(0.6, 0.2, 0.9), icon_glyph="O"),
    # Monk
    skill("palm_strike", "Palm Strike", "A quick strike charged with static. Shocks.",
          ["attack", "melee", "lightning"], "melee_arc", "lightning", 3, 6, weapon_damage_mult=1.0,
          cast_time=0.35, skill_range=2.4, arc_degrees=80.0, status_effect="shock", status_chance=15.0,
          animation="Attack", vfx_color=C(0.7, 0.8, 1), icon_glyph="J"),
    skill("tempest_flurry", "Tempest Flurry", "A spinning kick that releases lightning around you.",
          ["attack", "melee", "area", "lightning"], "melee_arc", "lightning", 5, 10,
          weapon_damage_mult=0.9, mana_cost=6.0, cast_time=0.5, skill_range=3.0, arc_degrees=360.0,
          animation="Attack2", vfx_color=C(0.6, 0.75, 1), icon_glyph="K"),
    skill("quake_stomp", "Quake Stomp", "Stomp the ground, stunning nearby enemies.",
          ["attack", "area", "physical"], "nova", "physical", 8, 12, weapon_damage_mult=1.0,
          mana_cost=10.0, cooldown=3.0, cast_time=0.5, area_radius=3.8, status_effect="stun",
          status_chance=80.0, animation="Attack2", vfx_color=C(0.85, 0.75, 0.5), icon_glyph="Q"),
    skill("flicker_strike", "Flicker Strike", "Dash to the cursor and strike everything you pass.",
          ["attack", "melee", "movement", "lightning"], "dash", "lightning", 6, 10,
          weapon_damage_mult=1.1, mana_cost=8.0, cooldown=1.5, cast_time=0.05, skill_range=8.0,
          area_radius=1.6, duration=0.18, animation="Attack", vfx_color=C(0.7, 0.85, 1),
          icon_glyph="Y"),
    skill("inner_focus", "Inner Focus", "Centre yourself: +30% attack speed and +20% evasion for 6 s.",
          ["spell", "duration"], "buff", "physical", 0, 0, mana_cost=10.0, cooldown=12.0,
          cast_time=0.3, duration=6.0, buff_stats={"attack_speed": 30.0, "evasion_inc": 20.0},
          animation="Cast", vfx_color=C(1, 0.9, 0.4), icon_glyph="U"),
    # Mercenary
    skill("bolt_shot", "Bolt Shot", "Fire a heavy crossbow bolt that pierces.",
          ["attack", "projectile", "physical"], "projectile", "physical", 3, 6, weapon_damage_mult=1.1,
          cast_time=0.55, skill_range=24.0, projectile_speed=32.0, pierce=1, animation="Attack",
          vfx_color=C(0.9, 0.9, 0.8), icon_glyph="D"),
    skill("scatter_shot", "Scatter Shot", "Fire three bolts in a tight spread.",
          ["attack", "projectile", "physical"], "projectile", "physical", 2, 5, weapon_damage_mult=0.85,
          mana_cost=6.0, cast_time=0.6, skill_range=18.0, projectile_count=3, arc_degrees=24.0,
          projectile_speed=30.0, animation="Attack", vfx_color=C(1, 0.9, 0.7), icon_glyph="3"),
    skill("frag_grenade", "Frag Grenade", "Lob a grenade that explodes and ignites the ground.",
          ["attack", "area", "fire"], "ground_target", "fire", 14, 22, weapon_damage_mult=0.6,
          mana_cost=10.0, cooldown=2.5, cast_time=0.5, skill_range=14.0, area_radius=3.0,
          duration=0.7, status_effect="burn", status_chance=50.0, animation="Cast",
          vfx_color=C(1, 0.5, 0.15), icon_glyph="8", delivery="lob"),
    skill("frost_grenade", "Frost Grenade", "Lob a grenade that bursts into freezing shards.",
          ["attack", "area", "cold"], "ground_target", "cold", 10, 16, weapon_damage_mult=0.5,
          mana_cost=10.0, cooldown=4.0, cast_time=0.5, skill_range=14.0, area_radius=3.4,
          duration=0.7, status_effect="freeze", status_chance=50.0, animation="Cast",
          vfx_color=C(0.6, 0.9, 1), icon_glyph="*", delivery="lob"),
    skill("smoke_dash", "Smoke Dash", "Dash backwards out of danger in a cloud of smoke.",
          ["spell", "movement"], "dash", "physical", 0, 0, mana_cost=5.0, cooldown=3.0, cast_time=0.05,
          skill_range=-6.0, duration=0.2, animation="Dodge", vfx_color=C(0.6, 0.6, 0.6),
          icon_glyph="~"),
    # Enemy / minion skills
    skill("minion_strike", "Sentinel Strike", "", ["attack", "melee", "physical", "minion"],
          "melee_arc", "physical", 4, 8, cast_time=0.5, skill_range=2.0, arc_degrees=90.0,
          animation="Attack", icon_glyph="."),
]

HIT = ['melee_arc', 'projectile', 'nova', 'ground_target', 'chain', 'leap_slam']  # behaviours that deal hits
HIT_TRAP = HIT + ['trap']  # FP-08: a sprung trap hits through the ground pipeline, so conversions and life costs work
SUPPORTS = [
    dict(support_id="greater_impact", display_name="Greater Impact",
         description="30% more damage, 30% more mana cost.", modifiers={"damage_more": 30.0, "mana_mult": 1.3}),
    dict(support_id="forking_path", display_name="Forking Path",
         description="Projectiles fork into two after their first hit.", required_tags=["projectile"],
         modifiers={"fork": True, "damage_more": -10.0}),
    dict(support_id="lingering_flame", display_name="Lingering Flame",
         description="Hits leave burning ground for 3 seconds.", required_tags=["fire", "area"],
         modifiers={"lingering_ground": True}),
    dict(support_id="quick_channel", display_name="Quick Channel",
         description="25% faster use, 20% more mana cost.",
         modifiers={"cast_speed_inc": 25.0, "mana_mult": 1.2}),
    dict(support_id="widened_reach", display_name="Widened Reach",
         description="40% increased area and 20% increased range.", required_tags=["area", "melee"],
         modifiers={"area_inc": 40.0, "range_inc": 20.0}),
    dict(support_id="volley", display_name="Volley",
         description="+2 projectiles, 15% less damage.", required_tags=["projectile"],
         modifiers={"projectile_add": 2, "damage_more": -15.0}),
    dict(support_id="chain_reaction", display_name="Chain Reaction",
         description="Chains +2 times, projectiles pierce +1.", required_tags=["chain", "projectile"],
         modifiers={"chain_add": 2, "pierce_add": 1}),
    dict(support_id="festering", display_name="Festering",
         description="+30% chance to apply the skill's ailment, ailments deal more damage.",
         excluded_tags=["movement", "minion"], modifiers={"status_chance_add": 30.0, "dot_more": 25.0}),
    # ---- Day 8: modifier families (morph / element / trigger / echo / sacrifice)
    dict(support_id="nova_conversion", display_name="Nova Conversion", family="morph",
         description="The skill bursts around you instead of flying: a 4 m nova, 20% less damage.",
         allowed_behaviors=["projectile", "chain"], excluded_tags=["minion"], behavior_override="nova",
         morph_radius=4.0, modifiers={"damage_more": -20.0}),
    dict(support_id="focused_bolt", display_name="Focused Bolt", family="morph",
         description="The burst is focused into a fast bolt (16 m), 10% more damage.",
         allowed_behaviors=["nova"], excluded_tags=["minion"], behavior_override="projectile", morph_speed=22.0,
         morph_range=16.0, modifiers={"damage_more": 10.0}),
    dict(support_id="tidal_infusion", display_name="Tidal Infusion", family="element",
         description="Hits soak enemies (Wet), enabling Electrified Ground and Steam Burst. 10% less damage.",
         allowed_behaviors=HIT_TRAP, excluded_tags=["minion"], adds_status="wet", adds_status_chance=100.0,
         modifiers={"damage_more": -10.0}),
    dict(support_id="cinder_infusion", display_name="Cinder Infusion", family="element",
         description="Converts 50% of the damage to fire; hits have a 25% chance to ignite.",
         allowed_behaviors=HIT_TRAP, excluded_tags=["minion"], damage_type_override="fire", convert_fraction=0.5,
         adds_status="burn", adds_status_chance=25.0),
    dict(support_id="storm_infusion", display_name="Storm Infusion", family="element",
         description="Converts 50% of the damage to lightning; hits have a 20% chance to shock.",
         allowed_behaviors=HIT_TRAP, excluded_tags=["minion"], damage_type_override="lightning", convert_fraction=0.5,
         adds_status="shock", adds_status_chance=20.0),
    dict(support_id="twin_echo", display_name="Twin Echo", family="echo",
         description="The skill repeats once after 0.35 s at 60% damage. 40% more mana cost.",
         allowed_behaviors=HIT, excluded_tags=["minion"], echo_count=1, echo_delay=0.35, echo_mult=0.6,
         modifiers={"mana_mult": 1.4}),
    dict(support_id="opportunist", display_name="Opportunist", family="trigger",
         description="Also casts the skill at the target when you land a critical hit (1.5 s cooldown). "
                     "25% less damage.",
         allowed_behaviors=["nova", "projectile", "chain", "ground_target"], excluded_tags=["minion"],
         trigger_event="critical_hit", trigger_cooldown=1.5, modifiers={"damage_more": -25.0}),
    dict(support_id="reapers_call", display_name="Reaper's Call", family="trigger",
         description="Also casts the skill where an enemy you killed fell (2 s cooldown).",
         allowed_behaviors=["nova", "ground_target"], excluded_tags=["minion"], trigger_event="enemy_killed",
         trigger_cooldown=2.0),
    dict(support_id="blood_tithe", display_name="Blood Tithe", family="sacrifice",
         description="Each use costs 6% of your maximum life; 40% more damage.",
         excluded_tags=["minion"], allowed_behaviors=HIT_TRAP, sacrifice_life_pct=6.0, modifiers={"damage_more": 40.0}),
    # ---- FP-08: every family for every kind of skill (melee, slams, ground fields, dashes, buffs, minions, traps)
    dict(support_id="sundering_wave", display_name="Sundering Wave", family="morph",
         description="The swing leaves your weapon as a cutting wave that travels 9 m through enemies. "
                     "25% less damage.", allowed_behaviors=["melee_arc"], excluded_tags=["minion"],
         behavior_override="projectile", morph_speed=18.0, morph_range=9.0,
         modifiers={"damage_more": -25.0, "pierce_add": 3}),
    dict(support_id="grounded_slam", display_name="Grounded Slam", family="morph",
         description="No leap: the blow breaks the ground all around you (3.5 m). 15% more damage.",
         allowed_behaviors=["leap_slam"], excluded_tags=["minion"], behavior_override="nova", morph_radius=3.5,
         modifiers={"damage_more": 15.0}),
    dict(support_id="close_eruption", display_name="Close Eruption", family="morph",
         description="The effect erupts around you instead of at range: one 3.5 m burst, 20% more damage, "
                     "no lasting ground.", allowed_behaviors=["ground_target"], excluded_tags=["minion"],
         behavior_override="nova", morph_radius=3.5, modifiers={"damage_more": 20.0}),
    dict(support_id="frost_infusion", display_name="Frost Infusion", family="element",
         description="Converts 50% of the damage to cold; hits have a 25% chance to chill.",
         allowed_behaviors=HIT_TRAP, excluded_tags=["minion"], damage_type_override="cold", convert_fraction=0.5,
         adds_status="chill", adds_status_chance=25.0),
    dict(support_id="umbral_infusion", display_name="Umbral Infusion", family="element",
         description="Converts 50% of the damage to chaos; hits have a 25% chance to poison.",
         allowed_behaviors=HIT_TRAP, excluded_tags=["minion"], damage_type_override="chaos", convert_fraction=0.5,
         adds_status="poison", adds_status_chance=25.0),
    dict(support_id="riposte", display_name="Riposte", family="trigger",
         description="When you block a hit, also uses the skill against the attacker (1 s cooldown).",
         allowed_behaviors=["melee_arc", "nova", "leap_slam"], excluded_tags=["minion"], trigger_event="hit_blocked",
         trigger_cooldown=1.0),
    dict(support_id="bloodlust", display_name="Bloodlust", family="trigger",
         description="Also uses the skill where an enemy you killed fell (1.5 s cooldown). 20% less damage.",
         allowed_behaviors=["melee_arc", "leap_slam"], excluded_tags=["minion"], trigger_event="enemy_killed",
         trigger_cooldown=1.5, modifiers={"damage_more": -20.0}),
    dict(support_id="last_stand", display_name="Last Stand", family="trigger",
         description="Casts the buff by itself when a hit drops you below 35% life (10 s cooldown).",
         allowed_behaviors=["buff"], trigger_event="low_life", trigger_cooldown=10.0),
    dict(support_id="lasting_resolve", display_name="Lasting Resolve", family="amplify",
         description="Buffs, lasting ground effects, curses and minions last 50% longer. 20% more mana cost.",
         required_tags=["duration"], excluded_tags=["movement"], modifiers={"duration_inc": 50.0, "mana_mult": 1.2}),
    dict(support_id="blood_oath", display_name="Blood Oath", family="sacrifice",
         description="The buff costs 8% of your maximum life and is 50% stronger.", allowed_behaviors=["buff"],
         sacrifice_life_pct=8.0, modifiers={"buff_scale": 0.5}),
    dict(support_id="afterimage", display_name="Afterimage", family="echo",
         description="The place you dashed from bursts 0.3 s later: 2.5 m, 80% of the dash's damage.",
         allowed_behaviors=["dash"], required_tags=["attack"], echo_count=1, echo_delay=0.3, echo_mult=0.8,
         modifiers={"dash_burst": 0.8}),
    dict(support_id="fleet_step", display_name="Fleet Step", family="amplify",
         description="Movement skills travel 30% further and recover 30% faster.", required_tags=["movement"],
         modifiers={"range_inc": 30.0, "cooldown_mult": 0.7}),
    dict(support_id="grave_swarm", display_name="Grave Swarm", family="amplify",
         description="One more of the skill's minions may stand at once; they deal 15% less damage.",
         allowed_behaviors=["summon"], modifiers={"summon_cap_add": 1, "minion_more": -15.0}),
    dict(support_id="feral_bond", display_name="Feral Bond", family="amplify",
         description="The skill's minions deal 35% more damage. 30% more mana cost.", allowed_behaviors=["summon"],
         modifiers={"minion_more": 35.0, "mana_mult": 1.3}),
    dict(support_id="grave_call", display_name="Grave Call", family="trigger",
         description="Also raises the minion when you kill an enemy (3 s cooldown).", allowed_behaviors=["summon"],
         trigger_event="enemy_killed", trigger_cooldown=3.0),
    dict(support_id="blood_effigy", display_name="Blood Effigy", family="sacrifice",
         description="Raising the minion costs 6% of your maximum life; it deals 50% more damage.",
         allowed_behaviors=["summon"], sacrifice_life_pct=6.0, modifiers={"minion_more": 50.0}),
    dict(support_id="cluster_trap", display_name="Cluster Trap", family="amplify",
         description="Throws two more traps in a ring around the point; each deals 30% less damage.",
         allowed_behaviors=["trap"], modifiers={"trap_count_add": 2, "damage_more": -30.0}),
    # ---- FP-08 signature variants (Master Plan §20): one skill each, built only from data keys
    # Flame Rift (§20's own example, all five)
    dict(support_id="volcanic_rift", display_name="Volcanic Rift", family="amplify", required_skills=["flame_rift"],
         description="When the rift closes it erupts along its whole length for 120% of its damage.",
         modifiers={"ground_explode": 1.2}),
    dict(support_id="black_flame", display_name="Black Flame", family="element", required_skills=["flame_rift"],
         description="The rift burns black: 40% of its damage becomes chaos, and it poisons as well as burns.",
         damage_type_override="chaos", convert_fraction=0.4, adds_status="poison", adds_status_chance=40.0),
    dict(support_id="wandering_rift", display_name="Wandering Rift", family="morph", required_skills=["flame_rift"],
         description="The rift crawls toward the target at 3 m per second while it burns.",
         modifiers={"ground_travel": 3.0}),
    dict(support_id="burning_ground", display_name="Burning Ground", family="amplify", required_skills=["flame_rift"],
         description="The rift burns 80% longer.", modifiers={"duration_inc": 80.0}),
    dict(support_id="sacrificial_flame", display_name="Sacrificial Flame", family="sacrifice",
         required_skills=["flame_rift"], description="Each rift costs 8% of your maximum life; 60% more damage.",
         sacrifice_life_pct=8.0, modifiers={"damage_more": 60.0}),
    # Warden
    dict(support_id="tectonic_leap", display_name="Tectonic Leap", family="echo", required_skills=["ground_breaker"],
         description="The ground breaks a second time 0.6 s after you land, 50% damage, 20% wider.",
         echo_count=1, echo_delay=0.6, echo_mult=0.5, modifiers={"area_inc": 20.0}),
    dict(support_id="rallying_shout", display_name="Rallying Shout", family="amplify",
         required_skills=["challenging_shout"], description="The challenge carries 50% further and is ready 25% "
                                                           "sooner.", modifiers={"area_inc": 50.0, "cooldown_mult": 0.75}),
    # Arcanist
    dict(support_id="glacial_tomb", display_name="Glacial Tomb", family="amplify", required_skills=["frost_prison"],
         description="The prison stands 50% longer and freezes more surely (+30% chance).",
         modifiers={"duration_inc": 50.0, "status_chance_add": 30.0}),
    dict(support_id="missile_storm", display_name="Missile Storm", family="amplify", required_skills=["arcane_missiles"],
         description="Two more seeking bolts; each deals 10% less damage.",
         modifiers={"projectile_add": 2, "damage_more": -10.0}),
    # Shadowblade
    dict(support_id="viper_spread", display_name="Viper Spread", family="amplify", required_skills=["venom_fan"],
         description="Two more knives; +20% chance to poison.", modifiers={"projectile_add": 2, "status_chance_add": 20.0}),
    dict(support_id="spreading_mark", display_name="Spreading Mark", family="amplify", required_skills=["deadly_mark"],
         description="The brand covers a 60% larger area.", modifiers={"area_inc": 60.0}),
    # Summoner
    dict(support_id="marrow_burst", display_name="Marrow Burst", family="amplify", required_skills=["bone_explosion"],
         description="A second, wider blast follows the first for 60% of its damage.",
         modifiers={"ground_explode": 0.6}),
    dict(support_id="phalanx", display_name="Phalanx", family="amplify", required_skills=["skeleton_warden"],
         description="One more warden may stand; wardens last 30% longer.",
         modifiers={"summon_cap_add": 1, "duration_inc": 30.0}),
    # Ranger
    dict(support_id="storm_of_shafts", display_name="Storm of Shafts", family="echo", required_skills=["arrow_rain"],
         description="The hail falls twice more, 0.4 s apart, at 50% damage.", echo_count=2, echo_delay=0.4,
         echo_mult=0.5),
    dict(support_id="cluster_charge", display_name="Cluster Charge", family="amplify",
         required_skills=["explosive_arrow"], description="The burst is 40% wider; 10% less damage.",
         modifiers={"area_inc": 40.0, "damage_more": -10.0}),
    # Runeknight
    dict(support_id="widening_circle", display_name="Widening Circle", family="amplify", required_skills=["rune_circle"],
         description="The ring of force reaches 50% further.", modifiers={"area_inc": 50.0}),
    dict(support_id="runic_echo", display_name="Runic Echo", family="echo", required_skills=["rune_strike"],
         description="The etched blow strikes again 0.3 s later at 70% damage.", echo_count=1, echo_delay=0.3,
         echo_mult=0.7),
    # Bloodbinder
    dict(support_id="lingering_miasma", display_name="Lingering Miasma", family="morph", required_skills=["plague_wave"],
         description="The wave does not pass: it hangs as a poison cloud for 3 seconds (35% of its damage every "
                     "half second).", modifiers={"ground_linger": 3.0}),
    dict(support_id="crimson_tide", display_name="Crimson Tide", family="amplify", required_skills=["blood_rite"],
         description="The ring of blood spreads 40% wider.", modifiers={"area_inc": 40.0}),
]

# ----------------------------------------------------------------------------- classes
CLASSES = [
    dict(class_id="warden", display_name="Warden", role="Steadfast frontline guardian", roster="core",
         description="A sworn keeper of the last bastions. Plate, shield and discipline: every blow struck "
                     "and taken sharpens Combat Focus, which the Warden spends on crushing strikes and an "
                     "unbreakable guard.",
         model_path="res://assets/characters/CHR_Warrior.glb", color=C(0.75, 0.55, 0.3),
         base_strength=24, base_dexterity=14, base_intelligence=8, base_vitality=16, base_willpower=12,
         base_life=78.0, base_mana=35.0, life_per_level=13.0, mana_per_level=3.0, base_armor=70.0,
         base_evasion=5.0, class_mechanic="combat_focus", masteries=["Bastion", "Warmaster", "Earthbreaker"],
         mechanic_description="Combat Focus – built by melee hits, hits taken (more for heavy ones), blocks and "
                              "taunts; spent by Shattering Blow, Ground Breaker and Ironskin. A block opens a "
                              "Counter: your next melee attack within 2.5 s deals 50% more damage.",
         starting_skills=["heavy_strike", "shattering_blow", "ground_breaker", "challenging_shout", "ironskin"],
         starting_items=["knight_sword", "round_shield", "life_flask", "life_flask"], move_speed=4.7),
    dict(class_id="arcanist", display_name="Arcanist", role="Elemental battle-mage", roster="core",
         description="A scholar of the ash-storms who binds fire, frost and lightning into one discipline. "
                     "Weaving the elements in turn sets them resonating; the Arcanist stores that resonance "
                     "as Arcane Energy and releases it in a single overwhelming discharge.",
         model_path="res://assets/characters/CHR_Sorcerer.glb", color=C(0.55, 0.4, 1.0),
         base_strength=8, base_dexterity=10, base_intelligence=26, base_vitality=10, base_willpower=14,
         base_life=46.0, base_mana=82.0, life_per_level=8.5, mana_per_level=7.0, base_armor=5.0,
         base_evasion=15.0, class_mechanic="arcane_energy", masteries=["Pyromancer", "Cryomancer", "Stormcaller"],
         mechanic_description="Arcane Energy – a spell of a different element than your last one is Resonant: "
                              "+20 Energy, +3 mana, and its element joins your resonance (up to fire, cold and "
                              "lightning, +8% more spell damage per extra element). Arcane Overload spends the "
                              "Energy and discharges every resonating element at once.",
         starting_skills=["arcane_missiles", "flame_rift", "frost_prison", "arcane_overload", "rift_step"],
         learnable_skills=["rime_shards", "tempest_sigil"],
         starting_items=["resonant_rod", "life_flask", "mana_flask"], move_speed=4.9),
    dict(class_id="summoner", display_name="Summoner", role="Necromancer of souls", roster="core",
         description="A grave-speaker of the drowned crypts who never fights alone. Skeletal wardens hold the "
                     "line while the Summoner drains souls, harvests the fallen and bursts their bones.",
         model_path="res://assets/characters/CHR_Witch.glb", color=C(0.3, 0.8, 0.75),
         base_strength=8, base_dexterity=8, base_intelligence=22, base_vitality=12, base_willpower=20,
         base_life=52.0, base_mana=76.0, life_per_level=9.0, mana_per_level=6.5, base_armor=10.0,
         base_evasion=12.0, class_mechanic="soul_energy", masteries=["Necromancer", "Soulweaver", "Bonecaller"],
         mechanic_description="Soul Energy – enemies slain by you or your minions give up their souls (Soul-Marked "
                              "ones give more), and every Soul Drain hit feeds it. Army of the Dead spends it to "
                              "raise soldiers; Bone Explosion detonates the remains the fallen leave behind.",
         starting_skills=["skeleton_warden", "soul_drain", "bone_explosion", "army_of_the_dead", "rift_step"],
         starting_items=["bone_wand", "skull_focus", "mana_flask"], move_speed=4.9),
    # FP-05 (ADR-0002: Runenritter -> Runeknight, a new class)
    dict(class_id="runeknight", display_name="Runeknight", role="Rune-bound spellblade", roster="core",
         description="A knight of the sunken scriptoria who fights with sword and script alike. Every blow and "
                     "every ward leaves a rune burning in the ground; runes set close together resonate, and the "
                     "Runeknight breaks them all at once in a ring of force.",
         model_path="res://assets/characters/CHR_Warrior.glb", color=C(0.45, 0.65, 1.0),
         base_strength=18, base_dexterity=10, base_intelligence=18, base_vitality=14, base_willpower=14,
         base_life=66.0, base_mana=58.0, life_per_level=11.0, mana_per_level=5.0, base_armor=45.0,
         base_evasion=10.0, class_mechanic="rune_resonance", masteries=["Runebreaker", "Aegis", "Stormblade"],
         mechanic_description="Rune Resonance – Rune Strike, Lightning Blade and Arcane Shield etch runes into the "
                              "ground (at most 5). Each new rune resonates with your runes within 6 m and builds "
                              "Rune Resonance; hits on enemies standing in your runes build more. Rune Circle "
                              "spends it and detonates every rune at once, each burst stronger for every rune "
                              "beside it.",
         starting_skills=["rune_strike", "lightning_blade", "arcane_shield", "rune_circle", "rift_step"],
         learnable_skills=["cleave", "tempest_flurry"],
         starting_items=["knight_sword", "life_flask", "mana_flask"], move_speed=4.9),
    dict(class_id="bloodbinder", display_name="Bloodbinder", role="Blood-pact curse-caster", roster="core",
         description="A heretic of the red cloisters who pays for power in her own blood. She bleeds to cast, "
                     "binds her enemies to pacts that rot them from within, and drinks back what she spent.",
         model_path="res://assets/characters/CHR_Witch.glb", color=C(0.75, 0.08, 0.15),
         base_strength=10, base_dexterity=12, base_intelligence=20, base_vitality=20, base_willpower=12,
         base_life=72.0, base_mana=54.0, life_per_level=12.0, mana_per_level=5.0, base_armor=15.0,
         base_evasion=20.0, class_mechanic="crimson_pact", masteries=["Blood Mage", "Plaguelord", "Pactbreaker"],
         mechanic_description="Crimson Pact – life and mana trade against each other. A skill you cannot afford in "
                              "mana is paid with life instead. All life you spend becomes Vitae, and so does life "
                              "Life Theft drinks past your maximum. Blood Rite turns life into mana; Plague Wave and "
                              "Sacrificial Pact spend Vitae, and Pact-Bound enemies give life back when they die.",
         starting_skills=["life_theft", "plague_wave", "blood_rite", "sacrificial_pact", "rift_step"],
         learnable_skills=["blight_field", "soul_drain"],
         starting_items=["shade_dagger", "life_flask", "life_flask"], move_speed=5.0),
    dict(class_id="shadowblade", display_name="Shadowblade", role="Shadow assassin", roster="core",
         description="A killer of the night courts who walks half in shadow. Precise strikes, poison and open "
                     "wounds; every critical hit feeds the shadow, which answers with copies of the blade.",
         model_path="res://assets/characters/CHR_Monk.glb", color=C(0.45, 0.2, 0.65),
         base_strength=12, base_dexterity=26, base_intelligence=10, base_vitality=12, base_willpower=10,
         base_life=58.0, base_mana=45.0, life_per_level=10.0, mana_per_level=4.5, base_armor=15.0,
         base_evasion=60.0, class_mechanic="shadow_resonance", masteries=["Phantom", "Nightstalker", "Venom Master"],
         mechanic_description="Shadow Resonance – critical hits, hits on Shadow-Marked enemies, kills and enemies "
                              "cut by Phantom Step build Shadow Energy. Blood Blade spends up to 40: more damage and "
                              "one shadow copy per 20 Energy that repeats the slash on nearby enemies.",
         starting_skills=["shadow_thrust", "blood_blade", "phantom_step", "deadly_mark", "smoke_dash"],
         learnable_skills=["venom_fan", "umbral_cascade"],
         starting_items=["shade_dagger", "life_flask", "life_flask"], move_speed=5.5),
    dict(class_id="warrior", display_name="Warrior", role="Resilient melee bruiser",
         description="An oath-breaker knight who survived the fall of the old kingdom. Heavy armour, "
                     "sword and shield, crushing blows that stun.",
         model_path="res://assets/characters/CHR_Warrior.glb", color=C(0.8, 0.25, 0.2),
         base_strength=22, base_dexterity=12, base_intelligence=8, base_vitality=14, base_willpower=8, base_life=76.0, base_mana=35.0,
         life_per_level=12.0, mana_per_level=3.0, base_armor=60.0, base_evasion=10.0,
         starting_skills=["heavy_strike", "cleave", "ground_slam", "war_cry", "shield_charge"],
         starting_items=["knight_sword", "round_shield", "life_flask", "life_flask"], move_speed=4.8),
    # FP-04 (ADR-0002: Waldläufer -> Ranger, the existing class id): promoted to the core roster
    dict(class_id="ranger", display_name="Ranger", role="Hunter of the mist", roster="core",
         description="A forest warden who hunts what crawls out of the mist. Reads the ground, keeps its "
                     "distance, marks its quarry and sets traps where the prey will run.",
         model_path="res://assets/characters/CHR_Ranger.glb", color=C(0.3, 0.7, 0.3),
         base_strength=10, base_dexterity=24, base_intelligence=10, base_vitality=10, base_willpower=10, base_life=55.0, base_mana=45.0,
         life_per_level=9.0, mana_per_level=4.0, base_armor=10.0, base_evasion=70.0,
         class_mechanic="hunters_instinct", masteries=["Sharpshooter", "Trapper", "Elemental Hunter"],
         mechanic_description="Hunter's Instinct – precise hits build it: every hit, more from 9 metres or "
                              "farther, more for critical hits and for hits on a Hunter's Mark; a marked quarry "
                              "that dies and every trap that springs give a surge. Volley spends it for more "
                              "arrows and more damage.",
         starting_skills=["piercing_shot", "explosive_arrow", "poison_trap", "arrow_volley", "rift_step"],
         learnable_skills=["quick_shot", "split_arrow", "venom_arrow", "arrow_rain"],
         starting_items=["hunting_bow", "life_flask", "mana_flask"], move_speed=5.4),
    dict(class_id="sorcerer", display_name="Sorcerer", role="Elemental spellcaster",
         description="A scholar of the three storms – fire, frost and lightning. Fragile, but "
                     "devastating at range.",
         model_path="res://assets/characters/CHR_Sorcerer.glb", color=C(0.3, 0.5, 1.0),
         base_strength=8, base_dexterity=10, base_intelligence=26, base_vitality=8, base_willpower=14, base_life=47.0, base_mana=80.0,
         life_per_level=8.0, mana_per_level=7.0, base_armor=5.0, base_evasion=15.0,
         starting_skills=["ember_lance", "storm_arc", "glacial_burst", "meteor", "rift_step"],
         starting_items=["ash_staff", "mana_flask", "life_flask"], move_speed=4.9),
    dict(class_id="witch", display_name="Witch", role="Summoner and curse-weaver",
         description="She bargained with the bone-dead for power. Commands sentinels and corrodes "
                     "enemies with chaos.",
         model_path="res://assets/characters/CHR_Witch.glb", color=C(0.6, 0.25, 0.8),
         base_strength=8, base_dexterity=12, base_intelligence=24, base_vitality=8, base_willpower=14, base_life=58.0, base_mana=75.0,
         life_per_level=8.0, mana_per_level=6.5, base_armor=5.0, base_evasion=20.0,
         starting_skills=["chaos_bolt", "blight_field", "bone_sentinel", "hex_nova", "rift_step"],
         starting_items=["bone_wand", "skull_focus", "mana_flask"], move_speed=4.9),
    dict(class_id="monk", display_name="Monk", role="Swift martial artist",
         description="A wanderer of the storm temples. Chains blows together, shocks enemies and "
                     "dances out of reach.",
         model_path="res://assets/characters/CHR_Monk.glb", color=C(0.95, 0.65, 0.15),
         base_strength=14, base_dexterity=20, base_intelligence=14, base_vitality=12, base_willpower=12, base_life=60.0, base_mana=45.0,
         life_per_level=10.0, mana_per_level=4.0, base_armor=10.0, base_evasion=60.0,
         starting_skills=["palm_strike", "tempest_flurry", "quake_stomp", "flicker_strike", "inner_focus"],
         starting_items=["iron_knuckles", "life_flask", "life_flask"], move_speed=5.6),
    dict(class_id="mercenary", display_name="Mercenary", role="Tactical gunner",
         description="A sellsword with a heavy crossbow and a bag of alchemical grenades. Bursts down "
                     "groups from a distance.",
         model_path="res://assets/characters/CHR_Mercenary.glb", color=C(0.7, 0.55, 0.35),
         base_strength=16, base_dexterity=18, base_intelligence=10, base_vitality=12, base_willpower=8, base_life=60.0, base_mana=45.0,
         life_per_level=10.0, mana_per_level=4.0, base_armor=30.0, base_evasion=35.0,
         starting_skills=["bolt_shot", "scatter_shot", "frag_grenade", "frost_grenade", "smoke_dash"],
         starting_items=["crude_crossbow", "life_flask", "mana_flask"], move_speed=5.0),
]

# ----------------------------------------------------------------------------- enemies
ENEMIES = [
    dict(enemy_id="skeleton", display_name="Risen Skeleton", model_path="res://assets/enemies/ENM_Skeleton.glb",
         archetype="melee", base_life=30.0, life_per_level=10.0, base_damage=6.0, move_speed=3.4,
         attack_range=1.9, attack_shape="cone", attack_radius=2.3, xp=9.0, armor=15.0,
         resistances={"cold": 30.0, "chaos": 15.0}, loot_chance=0.35),
    dict(enemy_id="skeleton_archer", display_name="Skeleton Bowman", model_path="res://assets/enemies/ENM_Skeleton.glb",
         archetype="ranged", base_life=22.0, life_per_level=8.0, base_damage=5.0, move_speed=3.0,
         attack_range=11.0, attack_shape="projectile", projectile_speed=16.0,
         projectile_color=C(0.9, 0.9, 0.8), attack_windup=0.7, attack_cooldown=1.8, xp=10.0,
         resistances={"cold": 30.0, "chaos": 15.0}, loot_chance=0.35),
    dict(enemy_id="ghoul", display_name="Grave Ghoul", model_path="res://assets/enemies/ENM_Ghoul.glb",
         archetype="melee", base_life=26.0, life_per_level=9.0, base_damage=5.0, move_speed=4.6,
         attack_range=1.7, attack_windup=0.4, attack_recover=0.45, attack_cooldown=0.9,
         attack_shape="cone", attack_radius=2.0, xp=8.0, armor=5.0, status_effect="bleed",
         status_chance=25.0, loot_chance=0.3),
    dict(enemy_id="cultist", display_name="Ash Cultist", model_path="res://assets/enemies/ENM_Cultist.glb",
         archetype="caster", base_life=24.0, life_per_level=8.0, base_damage=9.0, damage_type="fire",
         move_speed=3.0, attack_range=12.0, attack_windup=1.0, attack_recover=0.8, attack_cooldown=2.6,
         attack_shape="circle", attack_radius=2.4, xp=12.0, armor=5.0, resistances={"fire": 40.0},
         status_effect="burn", status_chance=40.0, loot_chance=0.45),
    dict(enemy_id="ashen_chanter", display_name="Ashen Chanter", model_path="res://assets/enemies/ENM_Cultist.glb",
         model_scale=0.95, archetype="support", base_life=28.0, life_per_level=9.0, base_damage=4.0,
         damage_type="fire", move_speed=3.2, attack_range=10.0, attack_shape="projectile", projectile_speed=13.0,
         projectile_color=C(1.0, 0.6, 0.3), attack_windup=0.8, attack_cooldown=2.4, xp=14.0, armor=5.0,
         resistances={"fire": 30.0}, loot_chance=0.45, support_cooldown=5.0, support_heal_pct=15.0,
         support_radius=9.0, support_status="warded"),
    dict(enemy_id="bone_sentinel", display_name="Bone Sentinel", model_path="res://assets/enemies/ENM_Skeleton.glb",
         model_scale=1.05, archetype="melee", base_life=60.0, life_per_level=14.0, base_damage=7.0,
         damage_per_level=2.2, move_speed=5.0, attack_range=1.9, attack_shape="cone", attack_radius=2.2,
         xp=0.0, armor=40.0, loot_chance=0.0),
    dict(enemy_id="skeleton_warden", display_name="Skeleton Warden", model_path="res://assets/enemies/ENM_Skeleton.glb",
         model_scale=1.1, archetype="melee", base_life=80.0, life_per_level=18.0, base_damage=8.0,
         damage_per_level=2.4, move_speed=5.0, attack_range=1.9, attack_shape="cone", attack_radius=2.2,
         xp=0.0, armor=60.0, loot_chance=0.0),
    dict(enemy_id="risen_soldier", display_name="Risen Soldier", model_path="res://assets/enemies/ENM_Skeleton.glb",
         model_scale=0.95, archetype="melee", base_life=40.0, life_per_level=10.0, base_damage=6.0,
         damage_per_level=2.0, move_speed=5.6, attack_range=1.8, attack_shape="cone", attack_radius=2.0,
         xp=0.0, armor=20.0, loot_chance=0.0),
    dict(enemy_id="hollow_king", display_name="The Hollow King", model_path="res://assets/enemies/BOS_HollowKing.glb",
         archetype="boss", base_life=900.0, life_per_level=120.0, base_damage=16.0, damage_per_level=3.0,
         move_speed=3.2, attack_range=4.0, attack_windup=0.9, attack_recover=0.9, attack_cooldown=1.4,
         attack_shape="cone", attack_radius=5.0, xp=400.0, armor=120.0,
         resistances={"fire": 25.0, "cold": 25.0, "lightning": 25.0, "chaos": 40.0}, body_radius=1.0,
         stagger_threshold=0.5, loot_chance=1.0),
]

# ----------------------------------------------------------------------------- feedback cues (Day 16)
def cue(cid, desc, vfx, col, size=1.0, life=0.3, amount=12, height=0.0, sound="", vol=0.0, pv=0.08,
        voices=3, cd=0.0, minq=0, shake=0.0, src=False):
    return dict(cue_id=cid, description=desc, vfx=vfx, color=col, use_source_color=src, size=float(size),
                lifetime=float(life), amount=amount, height=float(height), sound=sound, volume_db=float(vol),
                pitch_variance=float(pv), max_voices=voices, cooldown=float(cd), min_quality=minq,
                shake=float(shake))


FEEDBACK = [
    # impacts on enemies, one per damage type (DamageService "hit")
    cue("impact_physical", "Physical hit on an enemy: dust and splinters.", "sparks", Color(0.9, 0.85, 0.75),
        0.8, 0.3, 8, 1.0, "impact", -6, voices=3, cd=0.03),
    cue("impact_fire", "Fire hit: ember burst.", "burst", Color(1.0, 0.5, 0.15, 0.9), 0.9, 0.35, 10, 1.0,
        "fire", -10, voices=2, cd=0.04),
    cue("impact_cold", "Cold hit: frost shards.", "sparks", Color(0.65, 0.9, 1.0), 0.8, 0.4, 10, 1.0,
        "cold", -10, voices=2, cd=0.04),
    cue("impact_lightning", "Lightning hit: crackling sparks.", "sparks", Color(0.75, 0.85, 1.0), 1.2, 0.25, 12,
        1.0, "lightning", -12, voices=2, cd=0.04),
    cue("impact_chaos", "Chaos hit: sickly burst.", "burst", Color(0.55, 0.9, 0.3, 0.85), 0.8, 0.4, 8, 1.0,
        "chaos", -12, voices=2, cd=0.04),
    cue("hit_taken", "The player is hit: red flash and a short shake.", "flash", Color(1.0, 0.15, 0.1, 0.45),
        0.9, 0.2, 0, 1.0, "impact", -4, voices=2, cd=0.1, shake=0.12),
    cue("crit", "Critical hit: golden burst and a ping.", "burst", Color(1.0, 0.85, 0.3), 1.3, 0.4, 18, 1.2,
        "crit", -4, voices=2, cd=0.05, shake=0.1),
    # statuses (StatusController "status_applied"); status_generic takes the status colour
    cue("status_generic", "A status takes hold: ring in the status colour.", "ring", Color(1, 1, 1), 1.0, 0.4, 0,
        0.2, "status", -12, voices=2, cd=0.08, src=True),
    cue("status_burn", "Burning: rising embers.", "sparks", Color(1.0, 0.45, 0.1), 0.6, 0.7, 10, 0.8,
        "fire", -14, voices=2, cd=0.1),
    cue("status_freeze", "Frozen solid: icy shockwave.", "shockwave", Color(0.7, 0.95, 1.0), 1.6, 0.5, 0, 0.1,
        "cold", -4, voices=2, cd=0.1),
    cue("status_shock", "Shocked: arcing sparks.", "sparks", Color(0.7, 0.8, 1.0), 1.0, 0.3, 10, 1.2,
        "lightning", -14, voices=2, cd=0.1),
    cue("status_stun", "Stunned: dizzy ring over the head.", "ring", Color(1.0, 0.95, 0.5), 0.7, 0.5, 0, 1.9,
        "impact", -8, voices=2, cd=0.1),
    cue("status_poison", "Poisoned: green droplets.", "sparks", Color(0.4, 1.0, 0.3), 0.5, 0.6, 8, 1.0,
        "status", -14, voices=1, cd=0.15, minq=1),
    # kills (DamageService / Combatant "enemy_killed")
    cue("kill", "An enemy dies: bone dust burst.", "burst", Color(0.85, 0.8, 0.7, 0.8), 1.0, 0.5, 14, 0.8,
        "kill", -6, voices=3, cd=0.03),
    cue("kill_elite", "A magic or rare enemy dies: golden shockwave.", "shockwave", Color(1.0, 0.8, 0.3), 2.6,
        0.6, 0, 0.1, "kill", -2, voices=2, shake=0.2),
    cue("boss_defeated", "A boss falls: huge shockwave, boom and a heavy shake.", "shockwave", Color(0.7, 0.3, 1.0),
        8.0, 1.4, 0, 0.1, "boss_down", 0, voices=1, shake=0.9),
    cue("reaction", "Elemental reaction (shapes drawn by ReactionManager): accent sound.", "none", Color(1, 1, 1),
        sound="slam", vol=-8, voices=2, cd=0.1),
    # movement and progression
    cue("dodge", "Dodge roll: fading streak and dust.", "streak", Color(0.75, 0.8, 0.95, 0.5), 2.5, 0.3, 0, 0.6,
        "dodge", -2, voices=2),
    cue("level_up", "Level up: golden pillar and ring.", "pillar", Color(1.0, 0.85, 0.3, 0.8), 4.0, 1.2, 0, 0.0,
        "levelup", 0, voices=1),
    # loot drops by rarity (WorldItem)
    cue("loot_rare", "A rare item drops: yellow light pillar.", "pillar", Color(1.0, 0.9, 0.35, 0.7), 3.0, 0.9, 0,
        0.0, "loot_rare", -8, voices=2, cd=0.05),
    cue("loot_epic", "An epic item drops: violet pillar.", "pillar", Color(0.75, 0.4, 1.0, 0.75), 3.5, 1.0, 0,
        0.0, "loot_rare", -4, voices=2),
    cue("loot_legendary", "A legendary item drops: tall orange pillar and fanfare.", "pillar",
        Color(1.0, 0.55, 0.15, 0.85), 5.0, 1.4, 0, 0.0, "loot_unique", -2, voices=1, shake=0.1),
    cue("loot_mythic", "A mythic item drops: crimson pillar and fanfare.", "pillar", Color(1.0, 0.2, 0.25, 0.9),
        6.0, 1.6, 0, 0.0, "loot_unique", 0, voices=1, shake=0.15),
    cue("loot_material", "A crafting material drops: small teal pillar.", "pillar", Color(0.35, 0.9, 0.85, 0.6),
        2.0, 0.7, 0, 0.0, "pickup", -10, voices=2, cd=0.05, minq=1),
]


# ----------------------------------------------------------------------------- bosses (Day 12)
BOSSES = [
    dict(boss_id="hollow_king", engage_range=15.0, immune_statuses=["taunted"], loot_rolls=6,
         guaranteed_items=["unique_last_king_heart"],
         loot_rarity_bonus=300.0, defeat_message="The Hollow King has fallen."),
]
BOSS_PHASES = [
    dict(phase_id="hollow_king_p1", boss_id="hollow_king", phase_index=1, life_threshold=1.0,
         patterns=["cleave", "slam"], ranged_pattern="rifts", speed_mult=1.0, rift_count=5),
    dict(phase_id="hollow_king_p2", boss_id="hollow_king", phase_index=2, life_threshold=0.66,
         patterns=["cleave", "slam", "rifts"], ranged_pattern="rifts", speed_mult=1.0, gap_close_chance=0.02,
         rift_count=3, cracks_on_slam=True, summon_enemy_id="skeleton", summon_count=3, summon_radius=4.0,
         message="The Hollow King calls the dead!"),
    dict(phase_id="hollow_king_p3", boss_id="hollow_king", phase_index=3, life_threshold=0.33,
         patterns=["cleave", "slam", "rifts"], ranged_pattern="rifts", speed_mult=0.72, gap_close_chance=0.02,
         rift_count=5, cracks_on_slam=True, followup_slam=True, message="The Hollow King rages!"),
]

# ----------------------------------------------------------------------------- elite modifiers (Day 12)
ELITE_MODIFIERS = [
    dict(modifier_id="hasted", display_name="Hasted", description="Moves 35% faster and telegraphs 20% faster.",
         stats={"move_speed": 35.0}, windup_mult=0.8, color=C(1.0, 0.9, 0.4)),
    dict(modifier_id="fortified", display_name="Fortified", description="+60% armour and +20% to all resistances.",
         stats={"armor_inc": 60.0, "res_all": 20.0}, color=C(0.7, 0.7, 0.8)),
    dict(modifier_id="volatile", display_name="Volatile", description="Explodes in flames shortly after death.",
         death_explosion_radius=2.6, death_explosion_delay=0.8, death_explosion_mult=1.5,
         death_explosion_type="fire", color=C(1.0, 0.45, 0.15)),
    dict(modifier_id="frostbound", display_name="Frostbound", description="Hits chill.",
         hit_status="chill", hit_status_chance=100.0, color=C(0.55, 0.85, 1.0)),
    dict(modifier_id="vampiric", display_name="Vampiric", description="Heals for 15% of damage dealt.",
         stats={"life_leech": 15.0}, color=C(0.8, 0.1, 0.2)),
]

# ----------------------------------------------------------------------------- crafting (Day 14)
RECIPES = [
    dict(recipe_id="smith_awaken", display_name="Awaken", sort_order=1, operation="upgrade_rarity",
         description="Common → Magic: adds a property.", inputs={"ash_shard": 2}, min_rarity=0, max_rarity=0),
    dict(recipe_id="smith_ennoble", display_name="Ennoble", sort_order=2, operation="upgrade_rarity",
         description="Magic → Rare: adds properties up to three.", inputs={"ash_shard": 4, "rune_dust": 2},
         min_rarity=1, max_rarity=1),
    dict(recipe_id="smith_exalt", display_name="Exalt", sort_order=3, operation="upgrade_rarity",
         description="Rare → Epic: adds properties up to five.", inputs={"soul_essence": 2, "elemental_core": 1},
         min_rarity=2, max_rarity=2, min_item_level=10),
    dict(recipe_id="smith_temper", display_name="Temper", sort_order=4, operation="add_affix",
         description="Adds a random property.", inputs={"ash_shard": 3}, min_rarity=1, max_rarity=3),
    dict(recipe_id="smith_grind", display_name="Grind", sort_order=5, operation="remove_affix",
         description="Removes a random property.", inputs={"rune_dust": 2}, min_rarity=1, max_rarity=3),
    dict(recipe_id="smith_hone", display_name="Hone", sort_order=6, operation="reroll_values",
         description="Rerolls the values of all properties.", inputs={"ash_shard": 2, "rune_dust": 1},
         min_rarity=1, max_rarity=3),
    dict(recipe_id="smith_recall", display_name="Recall", sort_order=7, operation="reroll_one_affix",
         description="Replaces one random property with a new one.", inputs={"lost_memory": 1},
         min_rarity=1, max_rarity=3),
    dict(recipe_id="smith_reforge", display_name="Reforge", sort_order=8, operation="reroll_affixes",
         description="Replaces all properties.", inputs={"rune_dust": 3}, min_rarity=1, max_rarity=3),
    dict(recipe_id="smith_improve", display_name="Improve", sort_order=9, operation="improve",
         description="+3 item level, then rerolls values (higher tiers become possible).",
         inputs={"primal_fragment": 1, "ash_shard": 2}, min_rarity=0, max_rarity=3, level_step=3),
]

# ----------------------------------------------------------------------------- items
def base(bid, name, iclass, slot, fp, req, tags, glyph, col, **kw):
    d = dict(base_id=bid, display_name=name, item_class=iclass, slot=slot, footprint=V2i(*fp),
             required_level=req, drop_level=max(1, req), tags=tags, icon_glyph=glyph, icon_color=col)
    d.update(kw)
    return d


ITEMS = [
    # weapons
    base("rusted_blade", "Rusted Blade", "weapon_1h", "weapon", (1, 3), 1, ["weapon", "attack_weapon", "melee", "sword"],
         "/", C(0.6, 0.45, 0.35), phys_min=4.0, phys_max=9.0, attack_speed=1.4, crit_chance=5.0),
    base("knight_sword", "Knight Sword", "weapon_1h", "weapon", (1, 3), 1, ["weapon", "attack_weapon", "melee", "sword"],
         "/", C(0.8, 0.8, 0.85), phys_min=6.0, phys_max=12.0, attack_speed=1.35, crit_chance=5.0),
    base("battle_axe", "Battle Axe", "weapon_2h", "weapon", (2, 3), 8, ["weapon", "attack_weapon", "melee", "axe", "two_hand"],
         "P", C(0.7, 0.6, 0.5), phys_min=14.0, phys_max=26.0, attack_speed=1.1, crit_chance=5.0, weapon_range=2.8),
    base("war_maul", "War Maul", "weapon_2h", "weapon", (2, 4), 14, ["weapon", "attack_weapon", "melee", "mace", "two_hand"],
         "T", C(0.5, 0.5, 0.55), phys_min=22.0, phys_max=38.0, attack_speed=1.0, crit_chance=5.0, weapon_range=2.8),
    base("hunting_bow", "Hunting Bow", "bow", "weapon", (2, 3), 1, ["weapon", "attack_weapon", "ranged", "bow", "two_hand"],
         ")", C(0.6, 0.45, 0.25), phys_min=5.0, phys_max=11.0, attack_speed=1.45, crit_chance=6.0),
    base("recurve_bow", "Recurve Bow", "bow", "weapon", (2, 3), 10, ["weapon", "attack_weapon", "ranged", "bow", "two_hand"],
         ")", C(0.45, 0.3, 0.2), phys_min=11.0, phys_max=22.0, attack_speed=1.4, crit_chance=6.5),
    base("ash_staff", "Ash Staff", "staff", "weapon", (1, 4), 1, ["weapon", "caster_weapon", "staff", "two_hand"],
         "|", C(0.5, 0.4, 0.3), phys_min=5.0, phys_max=10.0, attack_speed=1.2, base_stats={"damage_spell": 20.0}),
    base("storm_staff", "Storm Staff", "staff", "weapon", (1, 4), 12, ["weapon", "caster_weapon", "staff", "two_hand"],
         "|", C(0.4, 0.5, 0.8), phys_min=9.0, phys_max=18.0, attack_speed=1.2, base_stats={"damage_spell": 35.0}),
    base("resonant_rod", "Resonant Rod", "wand", "weapon", (1, 2), 1, ["weapon", "caster_weapon", "wand"],
         "!", C(0.6, 0.45, 0.95), phys_min=3.0, phys_max=6.0, attack_speed=1.4,
         base_stats={"damage_spell": 10.0, "damage_elemental": 10.0},
         flavor="Three rune stones turn around its tip, never touching."),
    base("shade_dagger", "Shade Dagger", "dagger", "weapon", (1, 2), 1, ["weapon", "attack_weapon", "melee", "dagger"],
         "/", C(0.4, 0.35, 0.5), phys_min=4.0, phys_max=9.0, attack_speed=1.55, crit_chance=8.0, weapon_range=2.2),
    base("nightglass_dirk", "Nightglass Dirk", "dagger", "weapon", (1, 2), 10,
         ["weapon", "attack_weapon", "melee", "dagger"], "/", C(0.3, 0.25, 0.45), phys_min=9.0, phys_max=17.0,
         attack_speed=1.5, crit_chance=8.5, weapon_range=2.2),
    base("bone_wand", "Bone Wand", "wand", "weapon", (1, 2), 1, ["weapon", "caster_weapon", "wand"],
         "!", C(0.85, 0.8, 0.65), phys_min=3.0, phys_max=7.0, attack_speed=1.5, base_stats={"damage_spell": 12.0}),
    base("crude_crossbow", "Crude Crossbow", "crossbow", "weapon", (2, 3), 1, ["weapon", "attack_weapon", "ranged", "crossbow", "two_hand"],
         "+", C(0.55, 0.4, 0.3), phys_min=8.0, phys_max=14.0, attack_speed=1.2, crit_chance=5.0),
    base("iron_crossbow", "Iron Crossbow", "crossbow", "weapon", (2, 3), 12, ["weapon", "attack_weapon", "ranged", "crossbow", "two_hand"],
         "+", C(0.45, 0.45, 0.5), phys_min=15.0, phys_max=27.0, attack_speed=1.15, crit_chance=5.5),
    base("iron_knuckles", "Iron Knuckles", "claw", "weapon", (1, 2), 1, ["weapon", "attack_weapon", "melee", "fist"],
         "%", C(0.5, 0.5, 0.55), phys_min=4.0, phys_max=8.0, attack_speed=1.7, crit_chance=6.0, weapon_range=2.2),
    base("quarterstaff", "Quarterstaff", "weapon_2h", "weapon", (1, 4), 6, ["weapon", "attack_weapon", "melee", "staff", "two_hand"],
         "|", C(0.55, 0.45, 0.3), phys_min=10.0, phys_max=20.0, attack_speed=1.3, crit_chance=6.0, weapon_range=2.8),
    # off-hands
    base("round_shield", "Round Shield", "shield", "offhand", (2, 2), 1, ["armour", "shield", "str"], "O",
         C(0.55, 0.4, 0.25), base_stats={"armor": 25.0, "block": 20.0}),
    base("kite_shield", "Kite Shield", "shield", "offhand", (2, 3), 10, ["armour", "shield", "str"], "O",
         C(0.6, 0.6, 0.65), base_stats={"armor": 55.0, "block": 24.0}),
    base("skull_focus", "Skull Focus", "focus", "offhand", (2, 2), 1, ["armour", "focus", "int"], "@",
         C(0.85, 0.8, 0.65), base_stats={"mana": 15.0, "damage_spell": 10.0}),
    # armour
    base("iron_cap", "Iron Cap", "helmet", "helmet", (2, 2), 1, ["armour", "helmet", "str"], "n",
         C(0.6, 0.6, 0.62), base_stats={"armor": 18.0}),
    base("leather_hood", "Leather Hood", "helmet", "helmet", (2, 2), 1, ["armour", "helmet", "dex"], "n",
         C(0.45, 0.32, 0.2), base_stats={"evasion": 20.0}),
    base("plate_helm", "Great Helm", "helmet", "helmet", (2, 2), 15, ["armour", "helmet", "str"], "n",
         C(0.7, 0.7, 0.72), base_stats={"armor": 60.0}),
    base("chain_vest", "Chain Vest", "body", "body", (2, 3), 1, ["armour", "body", "str"], "H",
         C(0.55, 0.55, 0.58), base_stats={"armor": 40.0}),
    base("leather_jerkin", "Leather Jerkin", "body", "body", (2, 3), 1, ["armour", "body", "dex"], "H",
         C(0.45, 0.3, 0.18), base_stats={"evasion": 45.0}),
    base("silk_robe", "Silk Robe", "body", "body", (2, 3), 1, ["armour", "body", "int"], "H",
         C(0.3, 0.3, 0.6), base_stats={"mana": 20.0, "mana_regen": 1.0}),
    base("plate_cuirass", "Plate Cuirass", "body", "body", (2, 3), 16, ["armour", "body", "str"], "H",
         C(0.75, 0.75, 0.78), base_stats={"armor": 120.0}),
    base("leather_gloves", "Leather Gloves", "gloves", "gloves", (2, 2), 1, ["armour", "gloves", "dex"], "w",
         C(0.45, 0.3, 0.18), base_stats={"evasion": 12.0}),
    base("iron_gauntlets", "Iron Gauntlets", "gloves", "gloves", (2, 2), 6, ["armour", "gloves", "str"], "w",
         C(0.6, 0.6, 0.62), base_stats={"armor": 20.0}),
    base("leather_boots", "Leather Boots", "boots", "boots", (2, 2), 1, ["armour", "boots", "dex"], "b",
         C(0.45, 0.3, 0.18), base_stats={"evasion": 12.0}),
    base("iron_greaves", "Iron Greaves", "boots", "boots", (2, 2), 6, ["armour", "boots", "str"], "b",
         C(0.6, 0.6, 0.62), base_stats={"armor": 20.0}),
    base("leather_belt", "Leather Belt", "belt", "belt", (2, 1), 1, ["belt"], "=", C(0.45, 0.3, 0.18),
         base_stats={"life": 10.0}),
    base("iron_ring", "Iron Ring", "ring", "ring", (1, 1), 1, ["jewellery", "ring"], "o", C(0.6, 0.6, 0.62),
         base_stats={"added_phys_min": 1.0, "added_phys_max": 3.0}),
    base("gold_ring", "Gold Ring", "ring", "ring", (1, 1), 8, ["jewellery", "ring"], "o", C(0.95, 0.8, 0.3),
         base_stats={"item_rarity": 10.0}),
    base("bone_amulet", "Bone Amulet", "amulet", "amulet", (1, 1), 1, ["jewellery", "amulet"], "v",
         C(0.85, 0.8, 0.65), base_stats={"life_regen": 1.0}),
    # consumables & currency
    # artifacts (Day 13, 11th slot): one implicit, artifact-only affix pool
    base("ashen_idol", "Ashen Idol", "artifact", "artifact", (1, 1), 1, ["artifact"], "i", C(0.6, 0.55, 0.5),
         base_stats={"cooldown_recovery": 6.0}, flavor="A small god, burnt smooth."),
    base("bone_reliquary", "Bone Reliquary", "artifact", "artifact", (1, 1), 4, ["artifact"], "r", C(0.85, 0.8, 0.7),
         base_stats={"minion_life": 15.0}),
    base("ember_sigil", "Ember Sigil", "artifact", "artifact", (1, 1), 8, ["artifact"], "*", C(1.0, 0.5, 0.2),
         base_stats={"status_duration": 12.0}),
    # crafting materials (Day 14, Master Plan §37) – stackable, dropped and salvaged
    base("ash_shard", "Ash Shard", "material", "", (1, 1), 1, ["material"], "a", C(0.75, 0.7, 0.65),
         stack_size=50, flavor="Smithing material. Tempers and awakens items."),
    base("rune_dust", "Rune Dust", "material", "", (1, 1), 1, ["material"], "r", C(0.5, 0.7, 1.0),
         stack_size=50, flavor="Smithing material. Grinds away and reforges properties."),
    base("soul_essence", "Soul Essence", "material", "", (1, 1), 3, ["material"], "e", C(0.7, 0.5, 1.0),
         stack_size=30, flavor="Raises a rare item to epic."),
    base("elemental_core", "Elemental Core", "material", "", (1, 1), 5, ["material"], "c", C(1.0, 0.55, 0.3),
         stack_size=30, flavor="A knot of raw element. Needed for epic smithing."),
    base("lost_memory", "Lost Memory", "material", "", (1, 1), 6, ["material"], "m", C(0.85, 0.85, 0.95),
         stack_size=20, flavor="Recalls one property and replaces it."),
    base("primal_fragment", "Primal Fragment", "material", "", (1, 1), 8, ["material"], "p", C(0.95, 0.3, 0.35),
         stack_size=20, flavor="Improves an item beyond its origin."),
    base("life_flask", "Life Flask", "potion", "", (1, 2), 1, ["flask"], "u", C(0.85, 0.1, 0.1),
         base_stats={"heal": 0.45}, stack_size=10),
    base("mana_flask", "Mana Flask", "potion", "", (1, 2), 1, ["flask"], "u", C(0.15, 0.3, 0.9),
         base_stats={"mana_restore": 0.5}, stack_size=10),
    base("shard_ascension", "Shard of Ascension", "currency", "", (1, 1), 1, ["currency"], "^",
         C(1, 0.85, 0.3), stack_size=20, flavor="Upgrades a normal item to magic, or magic to rare."),
    base("shard_renewal", "Shard of Renewal", "currency", "", (1, 1), 1, ["currency"], "&",
         C(0.4, 0.9, 1.0), stack_size=20, flavor="Rerolls the random properties of a magic or rare item."),
    base("shard_fortune", "Shard of Fortune", "currency", "", (1, 1), 3, ["currency"], "$",
         C(0.9, 0.5, 1.0), stack_size=20, flavor="Adds a random property to a magic or rare item."),
]
for sp in SUPPORTS:
    ITEMS.append(base("support_" + sp["support_id"], sp["display_name"] + " Support", "support", "", (1, 1), 1,
                      ["support"], "s", C(0.4, 0.8, 0.5), flavor=sp["description"]))

UNIQUES = [
    # Day 13 legendaries with effects (Master Plan §35; behaviour in scripts/items/legendary_effects.gd)
    base("unique_last_king_heart", "Heart of the Last King", "amulet", "amulet", (1, 1), 8,
         ["jewellery", "amulet", "unique"], "v", C(1.0, 0.35, 0.1),
         base_stats={"damage_spell": 30.0, "damage_elemental": 20.0, "res_fire": 20.0},
         legendary_effects=["ember_heart"], flavor="The last king's fire did not die with him."),
    base("unique_bone_pact", "The Bone Pact", "focus", "offhand", (2, 2), 6, ["armour", "focus", "int", "unique"],
         "@", C(0.85, 0.8, 0.65), base_stats={"damage_minion": 40.0, "minion_life": 25.0, "mana": 30.0},
         legendary_effects=["bone_pact"], flavor="Signed in marrow. Paid in kind."),
    base("unique_hollow_crown", "The Hollow Crown", "helmet", "helmet", (2, 2), 10, ["armour", "helmet", "unique"],
         "n", C(0.9, 0.6, 0.2), base_stats={"armor": 50.0, "life": 40.0, "res_chaos": 30.0, "damage": 20.0,
                                            "life_leech": 2.0},
         flavor="The king was empty long before he died."),
    base("unique_ember_heart", "Emberheart", "amulet", "amulet", (1, 1), 5, ["jewellery", "amulet", "unique"],
         "v", C(1, 0.4, 0.1), base_stats={"damage_elemental": 30.0, "res_fire": 25.0, "life": 20.0, "status_duration": 15.0},
         flavor="It still beats, slow and hot."),
    base("unique_mistwalker", "Mistwalker Treads", "boots", "boots", (2, 2), 4, ["armour", "boots", "unique"],
         "b", C(0.6, 0.8, 0.7), base_stats={"evasion": 60.0, "move_speed": 25.0, "res_cold": 20.0},
         flavor="They leave no prints in the cursed soil."),
]

AFFIXES = [
    # prefixes
    ("life_flat", "prefix", "life", "+{v} to maximum Life", ["armour", "belt", "jewellery"],
     [[1, 8, 15, 1000], [10, 16, 30, 800], [20, 31, 50, 500]]),
    ("mana_flat", "prefix", "mana", "+{v} to maximum Mana", ["jewellery", "caster_weapon", "focus", "helmet", "gloves"],
     [[1, 8, 15, 900], [12, 16, 30, 600]]),
    ("armor_flat", "prefix", "armor", "+{v} to Armour", ["str", "shield"], [[1, 10, 25, 900], [12, 26, 60, 600]]),
    ("evasion_flat", "prefix", "evasion", "+{v} to Evasion", ["dex"], [[1, 10, 25, 900], [12, 26, 60, 600]]),
    ("armor_inc", "prefix", "armor_inc", "{v}% increased Armour", ["str", "shield"], [[3, 10, 25, 600], [15, 26, 50, 400]]),
    ("added_phys", "prefix", "added_phys", "Adds {v} Physical Damage to Attacks", ["attack_weapon", "ring", "gloves"],
     [[1, 2, 5, 800], [10, 5, 10, 600], [20, 10, 18, 300]]),
    ("added_fire", "prefix", "added_fire", "Adds {v} Fire Damage to Attacks", ["attack_weapon", "ring", "gloves"],
     [[2, 2, 6, 600], [14, 6, 14, 400]]),
    ("added_cold", "prefix", "added_cold", "Adds {v} Cold Damage to Attacks", ["attack_weapon", "ring", "gloves"],
     [[2, 2, 5, 600], [14, 5, 12, 400]]),
    ("added_lightning", "prefix", "added_lightning", "Adds {v} Lightning Damage to Attacks",
     ["attack_weapon", "ring", "gloves"], [[2, 1, 8, 600], [14, 2, 20, 400]]),
    ("phys_inc", "prefix", "damage_physical", "{v}% increased Physical Damage", ["attack_weapon", "amulet"],
     [[1, 15, 30, 800], [12, 31, 60, 500], [22, 61, 90, 200]]),
    ("spell_inc", "prefix", "damage_spell", "{v}% increased Spell Damage", ["caster_weapon", "focus", "amulet"],
     [[1, 12, 25, 800], [12, 26, 50, 500], [22, 51, 75, 200]]),
    ("elemental_inc", "prefix", "damage_elemental", "{v}% increased Elemental Damage", ["jewellery", "caster_weapon"],
     [[4, 8, 18, 500], [16, 19, 32, 300]]),
    ("minion_inc", "prefix", "damage_minion", "Minions deal {v}% increased Damage", ["caster_weapon", "focus", "amulet"],
     [[1, 15, 30, 400], [12, 31, 50, 250]]),
    ("res_all", "prefix", "res_all", "+{v}% to all Elemental Resistances", ["armour", "jewellery", "belt", "artifact"],
     [[6, 4, 8, 500], [18, 9, 14, 300]]),
    ("minion_life", "prefix", "minion_life", "Minions have {v}% increased maximum Life",
     ["caster_weapon", "focus", "amulet", "helmet", "artifact"], [[1, 10, 20, 400], [14, 21, 35, 250]]),
    # suffixes
    ("status_duration", "suffix", "status_duration", "{v}% increased Duration of Statuses you inflict",
     ["weapon", "amulet", "gloves", "artifact"], [[4, 8, 15, 400], [16, 16, 25, 250]]),
    ("cooldown_recovery", "suffix", "cooldown_recovery", "{v}% increased Cooldown Recovery Rate",
     ["amulet", "helmet", "artifact"], [[10, 5, 8, 300], [20, 9, 12, 150]], 3),
    ("res_fire", "suffix", "res_fire", "+{v}% to Fire Resistance", ["armour", "jewellery", "belt"],
     [[1, 6, 12, 1000], [10, 13, 24, 700], [20, 25, 35, 400]]),
    ("res_cold", "suffix", "res_cold", "+{v}% to Cold Resistance", ["armour", "jewellery", "belt"],
     [[1, 6, 12, 1000], [10, 13, 24, 700], [20, 25, 35, 400]]),
    ("res_lightning", "suffix", "res_lightning", "+{v}% to Lightning Resistance", ["armour", "jewellery", "belt"],
     [[1, 6, 12, 1000], [10, 13, 24, 700], [20, 25, 35, 400]]),
    ("res_chaos", "suffix", "res_chaos", "+{v}% to Chaos Resistance", ["armour", "jewellery"],
     [[8, 5, 10, 400], [18, 11, 20, 250]]),
    ("str", "suffix", "str", "+{v} to Strength", ["armour", "jewellery", "belt", "weapon"], [[1, 5, 12, 800], [12, 13, 25, 500]]),
    ("dex", "suffix", "dex", "+{v} to Dexterity", ["armour", "jewellery", "weapon"], [[1, 5, 12, 800], [12, 13, 25, 500]]),
    ("int", "suffix", "int", "+{v} to Intelligence", ["armour", "jewellery", "weapon"], [[1, 5, 12, 800], [12, 13, 25, 500]]),
    ("attack_speed", "suffix", "attack_speed", "{v}% increased Attack Speed", ["attack_weapon", "gloves", "ring"],
     [[1, 5, 9, 700], [14, 10, 16, 400]]),
    ("cast_speed", "suffix", "cast_speed", "{v}% increased Cast Speed", ["caster_weapon", "focus", "amulet", "ring"],
     [[1, 5, 9, 700], [14, 10, 16, 400]]),
    ("crit_chance", "suffix", "crit_chance", "{v}% increased Critical Hit Chance", ["weapon", "amulet", "helmet"],
     [[1, 10, 20, 600], [14, 21, 40, 350]]),
    ("crit_multi", "suffix", "crit_multi", "+{v}% to Critical Damage Bonus", ["weapon", "amulet", "gloves"],
     [[5, 8, 15, 500], [16, 16, 28, 300]]),
    ("move_speed", "suffix", "move_speed", "{v}% increased Movement Speed", ["boots"], [[1, 8, 12, 700], [15, 13, 20, 350]]),
    ("life_regen", "suffix", "life_regen", "Regenerate {v} Life per second", ["armour", "jewellery", "belt"],
     [[1, 1, 3, 600], [12, 3, 7, 350]]),
    ("mana_regen", "suffix", "mana_regen", "Regenerate {v} Mana per second", ["jewellery", "caster_weapon", "focus"],
     [[1, 1, 3, 600], [12, 3, 6, 350]]),
    ("life_leech", "suffix", "life_leech", "{v}% of Damage Leeched as Life", ["attack_weapon", "ring", "amulet", "gloves"],
     [[6, 1, 2, 300], [18, 2, 4, 150]]),
    ("life_on_kill", "suffix", "life_on_kill", "Gain {v} Life per enemy killed", ["weapon", "gloves", "ring"],
     [[1, 3, 8, 500], [12, 9, 18, 300]]),
    ("mana_on_kill", "suffix", "mana_on_kill", "Gain {v} Mana per enemy killed", ["weapon", "gloves", "ring"],
     [[1, 2, 5, 500], [12, 6, 12, 300]]),
    ("block", "suffix", "block", "+{v}% Chance to Block", ["shield"], [[1, 2, 4, 500], [14, 5, 8, 250]]),
    ("area_inc", "suffix", "area", "{v}% increased Area of Effect", ["amulet", "caster_weapon", "two_hand"],
     [[6, 6, 12, 400], [18, 13, 20, 200]]),
    ("projectile_inc", "suffix", "damage_projectile", "{v}% increased Projectile Damage", ["ranged", "ring", "gloves"],
     [[1, 8, 16, 600], [12, 17, 30, 350]]),
]

# ----------------------------------------------------------------------------- passive tree
CLASS_THEME = {
    "warrior": [("life_inc", 6.0, "Vigour", "% increased maximum Life"),
                ("armor_inc", 12.0, "Iron Skin", "% increased Armour"),
                ("damage_melee", 10.0, "Brutality", "% increased Melee Damage"),
                ("str", 10.0, "Might", " to Strength")],
    "ranger": [("damage_projectile", 10.0, "Fletching", "% increased Projectile Damage"),
               ("evasion_inc", 12.0, "Fleet", "% increased Evasion"),
               ("attack_speed", 4.0, "Quickdraw", "% increased Attack Speed"),
               ("dex", 10.0, "Agility", " to Dexterity")],
    "sorcerer": [("damage_elemental", 10.0, "Elementalism", "% increased Elemental Damage"),
                 ("cast_speed", 4.0, "Swift Incantation", "% increased Cast Speed"),
                 ("mana_inc", 8.0, "Deep Reserves", "% increased maximum Mana"),
                 ("int", 10.0, "Intellect", " to Intelligence")],
    "witch": [("damage_chaos", 12.0, "Corruption", "% increased Chaos Damage"),
              ("damage_minion", 12.0, "Dark Pact", "% increased Minion Damage"),
              ("dot_damage", 12.0, "Rot", "% increased Damage over Time"),
              ("int", 10.0, "Intellect", " to Intelligence")],
    "monk": [("attack_speed", 4.0, "Flow", "% increased Attack Speed"),
             ("damage_lightning", 12.0, "Storm Fist", "% increased Lightning Damage"),
             ("evasion_inc", 12.0, "Fleet", "% increased Evasion"),
             ("dex", 10.0, "Agility", " to Dexterity")],
    "mercenary": [("damage_area", 10.0, "Demolition", "% increased Area Damage"),
                  ("damage_projectile", 10.0, "Marksman", "% increased Projectile Damage"),
                  ("crit_chance", 12.0, "Precision", "% increased Critical Hit Chance"),
                  ("str", 10.0, "Might", " to Strength")],
}
NOTABLES = {
    "warrior": ("Unbreakable", {"life_inc": 12.0, "armor_inc": 30.0, "life_regen": 3.0}),
    "ranger": ("Hawk Eye", {"damage_projectile": 25.0, "move_speed": 6.0, "crit_chance": 20.0}),
    "sorcerer": ("Tempest Mind", {"damage_elemental": 25.0, "mana_regen": 3.0, "cast_speed": 8.0}),
    "witch": ("Ossuary Rites", {"damage_minion": 30.0, "minion_life": 30.0, "damage_chaos": 15.0}),
    "monk": ("Thunder Within", {"attack_speed": 10.0, "damage_lightning": 25.0, "evasion_inc": 20.0}),
    "mercenary": ("Powder and Steel", {"damage_area": 25.0, "damage_fire": 15.0, "crit_multi": 20.0}),
}
NOTABLES2 = {
    "warrior": ("Bloodthirst", {"life_leech": 2.0, "damage_physical": 20.0}),
    "ranger": ("Venomcraft", {"damage_chaos": 25.0, "poison_chance": 20.0}),
    "sorcerer": ("Kindled Soul", {"damage_fire": 30.0, "burn_chance": 15.0}),
    "witch": ("Blight Heart", {"dot_damage": 30.0, "res_chaos": 20.0}),
    "monk": ("Iron Palm", {"damage_melee": 25.0, "stun_chance": 15.0}),
    "mercenary": ("Cold Calculus", {"damage_cold": 25.0, "freeze_chance": 15.0}),
}
KEYSTONES = [
    ("ks_blood_magic", "Blood Pact", {"blood_magic": 1.0, "life_inc": 20.0},
     "Skills cost Life instead of Mana. 20% increased maximum Life."),
    ("ks_glass", "Glass Resolve", {},
     "40% more damage, 25% less maximum Life."),
    ("ks_iron_will", "Iron Will", {"armor_inc": 60.0, "move_speed": -10.0, "stun_immune": 1.0},
     "60% increased Armour, cannot be stunned, 10% reduced Movement Speed."),
]
GENERIC = [("life", 8.0, "Life", " to maximum Life"), ("mana", 8.0, "Mana", " to maximum Mana"),
           ("res_all", 6.0, "Warding", "% to all Elemental Resistances"), ("damage", 6.0, "Power", "% increased Damage")]


# VS-02: core class starts (angle in degrees, links into the neighbouring prototype classes) and their class
# nodes. Stats of the class mechanics: focus_gain_inc, focus_on_block (Combat Focus), resonance_more,
# resonance_<element>_energy (Arcane Energy), shadow_copy_damage, shadow_copy_add (Shadow Resonance).
CORE_STARTS = {"warden": (-9, []), "arcanist": (276, ["sorcerer_in", "witch_in"]),
               "shadowblade": (156, ["ranger_in", "monk_in"]), "summoner": (216, ["monk_in", "sorcerer_in"]),
               "runeknight": (36, ["warrior_in", "mercenary_in"]), "bloodbinder": (96, ["mercenary_in", "ranger_in"])}
CORE_BEND = {"warden": -1.0, "arcanist": 1.0, "shadowblade": 1.0, "summoner": 1.0, "runeknight": 1.0,
             "bloodbinder": 1.0}
CLASS_CLUSTERS = {
    "warden": [("c0", "Shieldwall", "small", {"block": 3.0}, ""),
               ("c1", "Tempered Focus", "small", {"focus_gain_inc": 15.0, "armor_inc": 10.0}, ""),
               ("mastery", "Bastion", "notable", {"block": 6.0, "armor_inc": 20.0, "focus_on_block": 4.0},
                "Warden mastery (Bastion): the wall that answers. Blocks grant 4 more Combat Focus.")],
    "arcanist": [("c0", "Attunement", "small", {"damage_elemental": 8.0}, ""),
                 ("c1", "Resonant Mind", "small", {"resonance_more": 2.0, "mana_regen": 1.0}, ""),
                 ("mastery", "Pyromancer", "notable", {"damage_fire": 20.0, "burn_chance": 15.0,
                                                       "resonance_fire_energy": 10.0},
                  "Arcanist mastery (Pyromancer): resonant fire spells grant 10 more Arcane Energy.")],
    "summoner": [("c0", "Grave Whisper", "small", {"minion_life": 10.0, "damage_chaos": 6.0}, ""),
                 ("c1", "Soul Hunger", "small", {"soul_gain": 15.0, "damage_minion": 8.0}, ""),
                 ("mastery", "Necromancer", "notable", {"minion_add": 1.0, "damage_minion": 25.0, "minion_life": 20.0},
                  "Summoner mastery (Necromancer): one more Skeleton Warden may stand at once; minions deal 25% "
                  "more damage and have 20% more life.")],
    "runeknight": [("c0", "Etched Steel", "small", {"damage_melee": 8.0, "damage_spell": 6.0}, ""),
                   ("c1", "Rune Lore", "small", {"resonance_gain": 15.0, "armor_inc": 8.0}, ""),
                   ("mastery", "Runebreaker", "notable", {"rune_break": 1.0, "rune_add": 1.0, "damage_physical": 15.0},
                    "Runeknight mastery (Runebreaker): one more rune may burn at once; Rune Circle's rune bursts deal "
                    "50% more damage and leave what they strike Brittle.")],
    "bloodbinder": [("c0", "Thin Blood", "small", {"damage_chaos": 8.0, "dot_damage": 6.0}, ""),
                    ("c1", "Red Tithe", "small", {"vitae_gain": 15.0, "life": 8.0}, ""),
                    ("mastery", "Blood Mage", "notable", {"blood_mage": 1.0, "damage_spell": 15.0, "life": 10.0},
                     "Bloodbinder mastery (Blood Mage): skills paid with life deal 30% more damage, the blood "
                     "exchange costs 30% less life, and Blood Rite's ring is 40% wider.")],
    "shadowblade": [("c0", "Keen Edge", "small", {"crit_chance": 12.0}, ""),
                    ("c1", "Toxin Edge", "small", {"poison_chance": 10.0, "damage_chaos": 8.0}, ""),
                    ("mastery", "Phantom", "notable", {"shadow_copy_damage": 25.0, "shadow_copy_add": 1.0,
                                                       "crit_multi": 15.0},
                     "Shadowblade mastery (Phantom): a full Blood Blade spend calls one more shadow copy; "
                     "copies deal 25% more damage.")],
}

# FP-01: the Shadowblade's three masteries (Master Plan §10), mutually exclusive. Mechanic stats:
# step_marks (Phantom Step brands what it cuts), marked_kill_resets_step (killing a marked enemy readies Phantom
# Step), venom_burst (a poisoned enemy you kill bursts and poisons its neighbours) – ShadowResonance.
MASTERY_BRANCHES = {
    # FP-07: Warden (Master Plan §9). Bastion was the VS hook; Warmaster and Earthbreaker complete the choice.
    # Mechanic stats: warmaster (War Rhythm: melee attacks at 50+ Focus deal more damage, melee hits feed more
    # Focus, a Counter readies Challenging Shout), earthbreaker (Ground Breaker and Shattering Blow send an
    # aftershock that leaves enemies Brittle) – CombatFocus.
    "warden": [
        dict(root="warden_c1", notable_id="warden_mastery", name="Bastion",
             cap=("warden_bastion_cap", "Unbroken Line", {"block": 6.0, "armor_inc": 25.0, "life": 15.0},
                  "Bastion capstone: the wall does not move."), cap_at=(419, -7.5),
             notable_at=(354, -18.3)),
        dict(root="warden_c1", notable_id="warden_warmaster", name="Warmaster",
             minor=("warden_w0", "Drill", {"damage_melee": 10.0, "attack_speed": 4.0}), minor_at=(414, 1.3),
             notable_at=(527, -3.4),
             stats={"warmaster": 1.0, "damage_melee": 15.0, "focus_gain_inc": 10.0},
             desc="Warden mastery (Warmaster): a melee attack used with 50 or more Combat Focus deals 25% more "
                  "damage (War Rhythm); melee hits grant 3 more Focus; a Counter readies Challenging Shout.",
             cap=("warden_war_cap", "Field Marshal", {"damage_melee": 25.0, "attack_speed": 8.0, "crit_multi": 20.0},
                  "Warmaster capstone: the rhythm of the line becomes the rhythm of the blade."),
             cap_at=(567, -16.2)),
        dict(root="warden_c0", notable_id="warden_earthbreaker", name="Earthbreaker",
             minor=("warden_e0", "Bedrock", {"damage_physical": 10.0, "area": 6.0}), minor_at=(331, -26.5),
             notable_at=(458, -31.0),
             stats={"earthbreaker": 1.0, "damage_physical": 15.0, "area": 10.0},
             desc="Warden mastery (Earthbreaker): the first hit of Ground Breaker or Shattering Blow sends an "
                  "aftershock half a second later – half that hit again as physical damage within 3.5 metres, "
                  "leaving everything it strikes Brittle.",
             cap=("warden_earth_cap", "Faultline", {"damage_physical": 25.0, "area": 15.0, "stun_chance": 10.0},
                  "Earthbreaker capstone: the ground breaks where you point."), cap_at=(434, -39.3)),
    ],
    # FP-02: Arcanist (Master Plan §11). Mechanic stats: shatter (a frozen or chilled enemy you kill shatters
    # and chills its neighbours), storm_bolt (each resonant cast calls a bolt onto the nearest enemy) – ArcaneEnergy.
    "arcanist": [
        dict(root="arcanist_c1", notable_id="arcanist_mastery", name="Pyromancer",
             cap=("arcanist_pyro_cap", "Ashen Crown", {"damage_fire": 25.0, "burn_chance": 10.0, "dot_damage": 15.0},
                  "Pyromancer capstone: what you light stays lit."), cap_at=(474, 11.5),
             notable_at=(394, 8.7)),
        dict(root="arcanist_c1", notable_id="arcanist_cryomancer", name="Cryomancer",
             minor=("arcanist_k0", "Rime", {"damage_cold": 10.0, "chill_chance": 10.0}), minor_at=(377, 1.1),
             notable_at=(512, 3.2),
             stats={"shatter": 1.0, "damage_cold": 15.0, "resonance_cold_energy": 10.0},
             desc="Arcanist mastery (Cryomancer): a frozen or chilled enemy you kill shatters, striking everything "
                  "within 3 metres with cold and chilling it. Resonant cold spells grant 10 more Arcane Energy.",
             cap=("arcanist_cryo_cap", "Winter's Heart", {"damage_cold": 25.0, "freeze_chance": 10.0,
                                                          "status_duration": 20.0},
                  "Cryomancer capstone: the cold holds longer."), cap_at=(622, -3.5)),
        dict(root="arcanist_c1", notable_id="arcanist_stormcaller", name="Stormcaller",
             minor=("arcanist_s0", "Static", {"damage_lightning": 10.0, "shock_chance": 10.0}), minor_at=(299, 15.8),
             notable_at=(400, 18.1),
             stats={"storm_bolt": 1.0, "damage_lightning": 15.0, "resonance_lightning_energy": 10.0},
             desc="Arcanist mastery (Stormcaller): every resonant spell calls a lightning bolt onto the nearest enemy "
                  "within 12 metres, stronger with each resonating element. Resonant lightning spells grant 10 more "
                  "Arcane Energy.",
             cap=("arcanist_storm_cap", "Eye of the Storm", {"damage_lightning": 25.0, "shock_chance": 15.0,
                                                             "cast_speed": 8.0},
                  "Stormcaller capstone: the storm answers faster."), cap_at=(555, 13.4)),
    ],
    # FP-04: Ranger (Master Plan §13), on its prototype spine (angle 120°). Mechanic stats: deadeye (Piercing Shot
    # pays 30 Hunter's Instinct for more damage and pierce), trap_add / trap_snare (one more trap; sprung traps chill
    # and feed more Instinct), elemental_arrows (Volley and Explosive Arrow split into fire, cold and lightning) –
    # HuntersInstinct.
    "ranger": [
        dict(root="ranger_s4", notable_id="ranger_sharpshooter", name="Sharpshooter",
             minor=("ranger_d0", "Steady Aim", {"crit_chance": 12.0, "damage_projectile": 6.0}), minor_at=(581, -8.9),
             notable_at=(692, -13.3),
             stats={"deadeye": 1.0, "crit_chance": 15.0, "damage_projectile": 10.0},
             desc="Ranger mastery (Sharpshooter): a Piercing Shot loosed with 40 or more Hunter's Instinct pays 30 "
                  "of it for 80% more damage and pierces two more enemies.",
             cap=("ranger_sharp_cap", "Eagle Eye", {"crit_multi": 30.0, "damage_projectile": 20.0,
                                                   "projectile_speed": 15.0},
                  "Sharpshooter capstone: nothing escapes the long shot."), cap_at=(756, -8.5)),
        dict(root="ranger_s3", notable_id="ranger_trapper", name="Trapper",
             minor=("ranger_t0", "Snare Wire", {"area": 6.0, "damage_chaos": 8.0}), minor_at=(509, 9.5),
             notable_at=(571, 10.1),
             stats={"trap_add": 1.0, "trap_snare": 1.0, "dot_damage": 15.0},
             desc="Ranger mastery (Trapper): one more trap may wait at once; a sprung trap chills everything in "
                  "its cloud and feeds 6 more Hunter's Instinct.",
             cap=("ranger_trap_cap", "Killing Ground", {"dot_damage": 25.0, "poison_chance": 15.0, "area": 15.0},
                  "Trapper capstone: the ground itself is the hunter."), cap_at=(690, 14.6)),
        dict(root="ranger_s3", notable_id="ranger_elemental", name="Elemental Hunter",
             minor=("ranger_e0", "Tempered Heads", {"damage_elemental": 8.0}), minor_at=(487, -14.5),
             notable_at=(570, -21.1),
             stats={"elemental_arrows": 1.0, "damage_elemental": 15.0},
             desc="Ranger mastery (Elemental Hunter): Volley and Explosive Arrow split their damage evenly into fire, "
                  "cold and lightning, and can burn, chill and shock.",
             cap=("ranger_elem_cap", "Storm of Arrows", {"damage_elemental": 25.0, "burn_chance": 10.0,
                                                         "chill_chance": 10.0, "shock_chance": 10.0},
                  "Elemental Hunter capstone: every arrowhead carries a storm."), cap_at=(651, -20.1)),
    ],
    # FP-03: Summoner (Master Plan §12). Mechanic stats: soul_siphon (Soul Drain hits heal and feed more Energy),
    # soul_ward (spending Soul Energy wards you), bone_chain (a remains blast sets off more remains) – SoulEnergy.
    "summoner": [
        dict(root="summoner_c1", notable_id="summoner_mastery", name="Necromancer",
             cap=("summoner_necro_cap", "Lord of the Grave", {"army_duration": 50.0, "damage_minion": 25.0},
                  "Necromancer capstone: the risen stay half again as long."), cap_at=(563, 5.5),
             notable_at=(457, 8.9)),
        dict(root="summoner_c1", notable_id="summoner_soulweaver", name="Soulweaver",
             minor=("summoner_w0", "Pale Thread", {"soul_gain": 15.0, "damage_chaos": 8.0}), minor_at=(402, 4.6),
             notable_at=(533, -1.7),
             stats={"soul_siphon": 1.0, "soul_ward": 1.0, "damage_chaos": 15.0},
             desc="Summoner mastery (Soulweaver): every Soul Drain hit heals you for 2% of your maximum life and feeds "
                  "2 more Soul Energy; spending Soul Energy wards you (25% less damage taken) for 6 seconds.",
             cap=("summoner_soul_cap", "Weaver of Souls", {"damage_chaos": 25.0, "soul_gain": 25.0, "life_leech": 1.0},
                  "Soulweaver capstone: every soul feeds you."), cap_at=(625, -10.1)),
        dict(root="summoner_c1", notable_id="summoner_bonecaller", name="Bonecaller",
             minor=("summoner_b0", "Marrow", {"damage_physical": 10.0, "area": 5.0}), minor_at=(299, 15.3),
             notable_at=(396, 19.1),
             stats={"bone_chain": 2.0, "damage_physical": 15.0, "area": 10.0},
             desc="Summoner mastery (Bonecaller): a Bone Explosion on remains sets off up to 2 more remains within 5 "
                  "metres, each a full blast of its own.",
             cap=("summoner_bone_cap", "Ossuary King", {"damage_physical": 25.0, "area": 15.0, "bleed_chance": 15.0},
                  "Bonecaller capstone: the dead break wider."), cap_at=(524, 12.8)),
    ],
    # FP-05: Runeknight (Master Plan §14). Mechanic stats: rune_break (rune bursts hit harder and leave Brittle),
    # aegis (every rune you etch adds barrier; every rune of yours wards you), stormblade (runes pulse lightning at the
    # nearest enemy; Lightning Blade's arcs fork) – RuneResonance.
    "runeknight": [
        dict(root="runeknight_c1", notable_id="runeknight_mastery", name="Runebreaker",
             cap=("runeknight_break_cap", "Shatterscript", {"damage_physical": 25.0, "area": 15.0,
                                                           "stun_chance": 10.0},
                  "Runebreaker capstone: the script breaks louder."), cap_at=(462, 10.6),
             notable_at=(399, 5.4)),
        dict(root="runeknight_c1", notable_id="runeknight_aegis", name="Aegis",
             minor=("runeknight_a0", "Warding Script", {"armor_inc": 12.0, "life": 10.0}), minor_at=(365, -0.9),
             notable_at=(499, 4.2),
             stats={"aegis": 1.0, "barrier_inc": 50.0, "armor_inc": 20.0},
             desc="Runeknight mastery (Aegis): every rune you etch adds a barrier of 3% of your maximum life, and "
                  "standing in any of your runes wards you. Arcane Shield's barrier is 50% stronger.",
             cap=("runeknight_aegis_cap", "Bulwark of Script", {"barrier_inc": 30.0, "res_all": 10.0,
                                                               "life_regen": 3.0},
                  "Aegis capstone: the wards hold longer."), cap_at=(567, 2.3)),
        dict(root="runeknight_c1", notable_id="runeknight_stormblade", name="Stormblade",
             minor=("runeknight_s0", "Charged Edge", {"damage_lightning": 10.0, "shock_chance": 8.0}), minor_at=(335, 16.4),
             notable_at=(394, 17.5),
             stats={"stormblade": 1.0, "damage_lightning": 15.0},
             desc="Runeknight mastery (Stormblade): each of your runes lashes the nearest enemy within 4 metres "
                  "with lightning every 1.2 seconds, and Lightning Blade's arcs fork to a second enemy.",
             cap=("runeknight_storm_cap", "Thunder Script", {"damage_lightning": 25.0, "shock_chance": 15.0,
                                                            "attack_speed": 6.0},
                  "Stormblade capstone: the runes never stop singing."), cap_at=(536, 13.5)),
    ],
    # FP-06: Bloodbinder (Master Plan §15). Mechanic stats: blood_mage (life-paid skills hit harder, cheaper
    # exchange, wider Blood Rite), contagion (a poisoned enemy that dies passes its poison on), pact_burst
    # (Pact-Bound enemies burst on death; spending Vitae heals) – CrimsonPact.
    "bloodbinder": [
        dict(root="bloodbinder_c1", notable_id="bloodbinder_mastery", name="Blood Mage",
             cap=("bloodbinder_mage_cap", "Sanguine Font", {"damage_spell": 25.0, "life": 15.0, "vitae_gain": 20.0},
                  "Blood Mage capstone: the more you bleed, the more you hold."), cap_at=(417, 8.4),
             notable_at=(344, 10.7)),
        dict(root="bloodbinder_c1", notable_id="bloodbinder_plaguelord", name="Plaguelord",
             minor=("bloodbinder_p0", "Festering", {"poison_chance": 10.0, "dot_damage": 10.0}), minor_at=(383, -1.4),
             notable_at=(481, -12.8),
             stats={"contagion": 2.0, "damage_chaos": 15.0, "dot_damage": 15.0},
             desc="Bloodbinder mastery (Plaguelord): a poisoned enemy that dies passes its poison on to the 2 nearest "
                  "enemies within 5 metres. Plague Wave always poisons.",
             cap=("bloodbinder_plague_cap", "Pestilent Crown", {"dot_damage": 30.0, "damage_chaos": 20.0,
                                                              "poison_chance": 10.0},
                  "Plaguelord capstone: the rot runs deeper."), cap_at=(569, -22.8)),
        dict(root="bloodbinder_c1", notable_id="bloodbinder_pactbreaker", name="Pactbreaker",
             minor=("bloodbinder_k0", "Binding Oath", {"curse_effect": 10.0, "life": 8.0}), minor_at=(275, 12.2),
             notable_at=(384, 19.5),
             stats={"pact_burst": 1.0, "curse_effect": 20.0, "damage_physical": 10.0},
             desc="Bloodbinder mastery (Pactbreaker): a Pact-Bound enemy bursts when it dies, dealing physical damage "
                  "equal to 15% of its maximum life to everything within 3.5 metres and making it bleed. Spending "
                  "Vitae heals you for 0.2% of your maximum life per point.",
             cap=("bloodbinder_pact_cap", "Oathbreaker", {"curse_effect": 20.0, "damage_physical": 20.0,
                                                         "bleed_chance": 15.0},
                  "Pactbreaker capstone: every broken oath bleeds."), cap_at=(543, 10.6)),
    ],
    "shadowblade": [
        dict(root="shadowblade_c1", notable_id="shadowblade_mastery", name="Phantom",
             cap=("shadowblade_phantom_cap", "Legion of Shade", {"shadow_copy_damage": 25.0, "crit_multi": 20.0},
                  "Phantom capstone: your copies strike harder still."), cap_at=(481, 10.8),
             notable_at=(410, 6.8)),
        dict(root="shadowblade_c1", notable_id="shadowblade_nightstalker", name="Nightstalker",
             minor=("shadowblade_n0", "Silent Step", {"move_speed": 4.0, "evasion_inc": 12.0}), minor_at=(367, 1.1),
             notable_at=(506, 3.0),
             stats={"step_marks": 1.0, "marked_kill_resets_step": 1.0, "move_speed": 6.0},
             desc="Shadowblade mastery (Nightstalker): Phantom Step brands every enemy it cuts with a Shadow Mark, and "
                  "killing a marked enemy readies Phantom Step at once.",
             cap=("shadowblade_nightstalker_cap", "Unseen", {"evasion_inc": 30.0, "crit_chance": 20.0,
                                                             "move_speed": 4.0},
                  "Nightstalker capstone: harder to see, easier to kill with."), cap_at=(605, 5.3)),
        dict(root="shadowblade_c1", notable_id="shadowblade_venom", name="Venom Master",
             minor=("shadowblade_v0", "Black Vial", {"poison_chance": 10.0, "dot_damage": 10.0}), minor_at=(315, 14.7),
             notable_at=(406, 16.9),
             stats={"venom_burst": 1.0, "poison_chance": 15.0, "dot_damage": 20.0},
             desc="Shadowblade mastery (Venom Master): a poisoned enemy you kill bursts, dealing chaos damage and "
                  "poisoning everything within 3 metres.",
             cap=("shadowblade_venom_cap", "Plaguebearer", {"dot_damage": 30.0, "damage_chaos": 20.0,
                                                            "poison_chance": 10.0},
                  "Venom Master capstone: your poisons run deeper."), cap_at=(544, 14.1)),
    ],
}


# FP-07: the Covenant Ring (Master Plan §25–§28). An outer ring joins each prototype class notable (r590) to its
# neighbour's through two small nodes, a ring notable (the §26 notables) and two more small nodes, so a build can
# travel round the tree's rim. Three sectors carry a §27 keystone on a short spur. Sector i lies between
# build_tree's order[i] and order[i+1]. Mechanic stats: reaction_damage (ReactionManager.deliver),
# elemental_mana_leech (DamageService.apply_hit), <status>_duration (StatusController.apply), fire_spell_area /
# fire_spell_cost (SkillExecutor.area_mult / AbilityRunner.cost_of), life_regen_pct, healing_received (Combatant),
# per-type more damage (more_stats damage_<type>, DamageService._scaled).
COVENANT_RING = [
    dict(smalls=[("Kindled Steel", {"damage_elemental": 6.0, "str": 6.0}), ("Charged Edge", {"shock_chance": 6.0}),
                 ("Rimed Edge", {"chill_chance": 6.0}), ("Bound Elements", {"res_all": 6.0, "int": 6.0})],
         notable=("ring0_notable", "Elemental Dominance", {"reaction_damage": 30.0, "damage_elemental": 10.0},
                  "Elemental reactions you cause deal 30% increased damage.")),
    dict(smalls=[("Red Draught", {"life": 10.0}), ("Bitter Root", {"damage_chaos": 8.0}),
                 ("Leeching Cut", {"life_leech": 0.4}), ("Old Blood", {"vit": 8.0, "life": 6.0})],
         notable=("ring1_notable", "Red Communion", {"life_leech": 0.8, "damage_chaos": 12.0, "life": 10.0},
                  "Every wound you open feeds you."),
         spur=("Deathless Vigil", {"life_regen": 2.0, "life": 8.0}),
         keystone=("ks_undying_pact", "Undying Pact", {"life_regen_pct": 2.5}, {"healing_received": -50.0},
                   "Regenerate 2.5% of maximum Life per second. 50% less healing from every other source.")),
    dict(smalls=[("Quick Wits", {"dex": 6.0, "int": 6.0}), ("Flowing Arcana", {"mana_regen": 1.0}),
                 ("Spark Draw", {"damage_lightning": 8.0}), ("Clear Channel", {"mana": 10.0})],
         notable=("ring2_notable", "Arcane Circulation", {"elemental_mana_leech": 2.0, "damage_elemental": 10.0,
                                                          "mana_regen": 1.0},
                  "2% of the elemental damage you deal is returned as mana."),
         spur=("Dusk Blade", {"damage_chaos": 10.0, "crit_chance": 8.0}),
         keystone=("ks_lord_of_shadows", "Lord of Shadows", {"poison_chance": 10.0},
                   {"damage_chaos": 35.0, "damage_fire": -40.0},
                   "35% more chaos damage, 40% less fire damage. Shadow answers you; the flame does not.")),
    dict(smalls=[("Ember Breath", {"damage_fire": 8.0}), ("Smoulder", {"burn_chance": 6.0}),
                 ("Banked Coals", {"dot_damage": 8.0}), ("Hearthkeeper", {"will": 8.0, "mana": 6.0})],
         notable=("ring3_notable", "Glowing Soul", {"burn_duration": 40.0, "burn_chance": 10.0, "damage_fire": 8.0},
                  "Burns you inflict last 40% longer.")),
    dict(smalls=[("Frostbite", {"damage_cold": 8.0}), ("Kindling", {"damage_fire": 8.0}),
                 ("Scholar's Calm", {"int": 8.0}), ("Rime Ward", {"res_cold": 12.0})],
         notable=("ring4_notable", "Flame Mastery", {"damage_fire": 18.0, "burn_chance": 5.0},
                  "18% increased fire damage."),
         spur=("Hoarfrost", {"damage_cold": 10.0, "chill_chance": 6.0}),
         keystone=("ks_cold_perfection", "Cold Perfection", {"chill_chance": 15.0, "freeze_chance": 5.0},
                   {"damage_cold": 30.0, "damage_fire": -30.0, "damage_lightning": -30.0},
                   "30% more cold damage, 30% less fire and lightning damage. The cold is exact.")),
    dict(smalls=[("Magma Vein", {"damage_fire": 8.0, "str": 6.0}), ("Heat Shimmer", {"area": 5.0}),
                 ("Pyre Will", {"will": 8.0}), ("Cinder Skin", {"res_fire": 12.0, "armor_inc": 8.0})],
         notable=("ring5_notable", "Volcanic Heart", {"fire_spell_area": 25.0, "fire_spell_cost": 20.0,
                                                      "damage_fire": 10.0},
                  "Fire spells have 25% increased area of effect but cost 20% more mana.")),
]
# FP-07: optimiser output for the ring (id: (radius, absolute angle in degrees)); others use the default layout.
RING_MOVES = {
    "ring0_a0": (535, 4.8),
    "ring0_a1": (564, 18.0),
    "ring0_notable": (557, 27.6),
    "ring0_b0": (652, 37.1),
    "ring0_b1": (635, 49.4),
    "ring1_a0": (657, 70.3),
    "ring1_a1": (688, 76.6),
    "ring1_notable": (715, 87.4),
    "ring1_b0": (713, 98.3),
    "ring1_b1": (628, 107.5),
    "ring1_k0": (774, 78.9),
    "ks_undying_pact": (862, 77.1),
    "ring3_a0": (673, -170.7),
    "ring3_a1": (738, -160.8),
    "ring3_notable": (717, -150.0),
    "ring3_b0": (648, -141.9),
    "ring3_b1": (617, -131.0),
    "ring4_a0": (617, -109.4),
    "ring4_a1": (708, -100.5),
    "ring4_notable": (702, -90.4),
    "ring4_b0": (663, -80.6),
    "ring4_b1": (660, -68.6),
    "ring4_k0": (764, -84.0),
    "ks_cold_perfection": (840, -83.1),
    "ring5_a0": (586, -51.7),
    "ring5_a1": (578, -46.8),
    "ring5_notable": (571, -35.5),
    "ring5_b0": (625, -24.7),
    "ring5_b1": (588, -12.2),
    "ring2_a0": (752, 123.3),
    "ring2_a1": (765, 133.9),
    "ring2_notable": (700, 143.6),
    "ring2_b0": (659, 155.0),
    "ring2_b1": (626, 167.2),
    "ring2_k0": (770, 141.2),
    "ks_lord_of_shadows": (791, 151.1),
}

NODE_MOVES = {"ranger_keystone": (700, 127.0),  # Blood Pact sat on the Hawk Eye label
              "ranger_bridge": (450, 141.0),  # the bridge sat on the Venomcraft label
              "runeknight_c0": (275, 33.0),
              "bloodbinder_c0": (291, 82.0), "bloodbinder_c1": (336, 96.3)}  # FP-06: clear of the Ranger branches  # FP-05: the first class node sat on the Runeknight label


def build_tree():
    order = ["warrior", "mercenary", "ranger", "monk", "sorcerer", "witch"]  # around the circle
    nodes = []

    def add(nid, name, ntype, x, y, stats, links, desc="", class_id="", more_stats=None):
        n = dict(id=nid, name=name, type=ntype, pos=V2(x, y), stats=stats, links=list(links), desc=desc)
        if class_id:
            n["class_id"] = class_id
        if more_stats:
            n["more_stats"] = more_stats
        nodes.append(n)
        return nid

    def pol(r, a):
        return r * math.cos(a), r * math.sin(a)

    # inner ring hub (connects all classes)
    hub = []
    for i in range(6):
        a = math.radians(i * 60 + 30)
        x, y = pol(90, a)
        st, val, nm, _ = GENERIC[i % 4]
        hub.append(add(f"hub_{i}", nm, "small", x, y, {st: val}, []))
    for i in range(6):
        nodes[i]["links"].append(hub[(i + 1) % 6])
    centre = add("ks_centre_glass", KEYSTONES[1][1], "keystone", 0, 0, KEYSTONES[1][2], [hub[0], hub[3]],
                 KEYSTONES[1][3], more_stats={"damage": 40.0, "life": -25.0})
    for ci, cid in enumerate(order):
        a = math.radians(ci * 60)
        theme = CLASS_THEME[cid]
        sx, sy = pol(230, a)
        start = add(f"start_{cid}", cid.title(), "start", sx, sy, {}, [], class_id=cid)
        if cid == "warrior":
            # Warden (new roster) starts beside the Warrior and shares its neighbourhood
            wx, wy = pol(215, a - math.radians(9))
            add("start_warden", "Warden", "start", wx, wy, {}, [f"{cid}_in", f"{cid}_s0"], class_id="warden")
        # inward link to the hub
        ix, iy = pol(160, a)
        inner = add(f"{cid}_in", GENERIC[ci % 4][2], "small", ix, iy, {GENERIC[ci % 4][0]: GENERIC[ci % 4][1]},
                    [start, hub[ci], hub[(ci + 5) % 6]])
        # outward spine: 5 small nodes, notable, 3 more, notable2, keystone
        prev = start
        for k in range(5):
            st, val, nm, _ = theme[k % 4]
            x, y = pol(290 + k * 55, a + math.radians(6 * math.sin(k * 1.3)))
            prev = add(f"{cid}_s{k}", nm, "small", x, y, {st: val}, [prev])
        x, y = pol(590, a)
        n1 = add(f"{cid}_notable", NOTABLES[cid][0], "notable", x, y, NOTABLES[cid][1], [prev])
        # side branch toward next class
        prev_b = f"{cid}_s1"
        for k in range(3):
            st, val, nm, _ = theme[(k + 2) % 4]
            x, y = pol(345 + k * 30, a + math.radians(10 + k * 8))
            prev_b = add(f"{cid}_b{k}", nm, "small", x, y, {st: val}, [prev_b])
        x, y = pol(440, a + math.radians(34))
        n2 = add(f"{cid}_notable2", NOTABLES2[cid][0], "notable", x, y, NOTABLES2[cid][1], [prev_b])
        # bridge to the next class' side branch end
        nxt = order[(ci + 1) % 6]
        bx, by = pol(470, a + math.radians(30))
        bridge = ("Vitality", {"vit": 10.0}) if ci % 2 == 0 else ("Willpower", {"will": 10.0})
        add(f"{cid}_bridge", bridge[0], "small", bx, by, bridge[1], [n2, f"{nxt}_s2"])
        # keystone at the end of the spine (cycle through the list)
        ks = KEYSTONES[[0, 2, 0, 2, 2, 0][ci]]
        kx, ky = pol(660, a)
        add(f"{cid}_keystone", ks[1], "keystone", kx, ky, ks[2], [n1], ks[3])
    # VS-02: core-roster class areas. Each start sits between two prototype classes and links into both;
    # a short spine of class nodes ends in the class' vertical-slice mastery notable (the mastery hook).
    for cid, (ang, links) in CORE_STARTS.items():
        if cid != "warden":  # the Warden start already exists beside the Warrior
            sx, sy = pol(215, math.radians(ang))
            add(f"start_{cid}", cid.title(), "start", sx, sy, {}, links, class_id=cid)
        prev = f"start_{cid}"
        for k, (suffix, nm, ntype, stats, desc) in enumerate(CLASS_CLUSTERS[cid]):
            x, y = pol(268 + 52 * k, math.radians(ang + (3 + 3.2 * k) * CORE_BEND[cid]))
            prev = add(f"{cid}_{suffix}", nm, ntype, x, y, stats, [prev], desc, class_id=cid)
    # FP-01: full mastery branches. Each branch leaves the class spine at `root`, runs through a minor node to
    # its mastery notable (flag "mastery": a class can hold only one mastery notable) and ends in a capstone.
    # A branch whose notable already exists (the VS hook) only gains the capstone, so old saves stay valid.
    by_id = {n["id"]: n for n in nodes}
    for cid, branches in MASTERY_BRANCHES.items():
        # core starts carry their own angle; a promoted prototype class (FP-04 Ranger) keeps its ring angle
        ang = CORE_STARTS[cid][0] if cid in CORE_STARTS else order.index(cid) * 60
        for b in branches:
            if b["notable_id"] in by_id:
                by_id[b["notable_id"]]["mastery"] = cid
                prev = b["notable_id"]
                if "notable_at" in b:  # FP-01: the VS hook moves out to make room for its siblings
                    r, da = b["notable_at"]
                    by_id[prev]["pos"] = V2(*pol(r, math.radians(ang + da)))
            else:
                r, da = b["minor_at"]
                x, y = pol(r, math.radians(ang + da))
                prev = add(b["minor"][0], b["minor"][1], "small", x, y, b["minor"][2], [b["root"]], class_id=cid)
                r, da = b["notable_at"]
                x, y = pol(r, math.radians(ang + da))
                prev = add(b["notable_id"], b["name"], "notable", x, y, b["stats"], [prev], b["desc"], class_id=cid)
                nodes[-1]["mastery"] = cid
            r, da = b["cap_at"]
            x, y = pol(r, math.radians(ang + da))
            add(b["cap"][0], b["cap"][1], "notable", x, y, b["cap"][2], [prev], b["cap"][3], class_id=cid)
    # FP-04: prototype nodes moved to clear a core class' labels (radius, absolute angle in degrees)
    for nid, (r, deg) in NODE_MOVES.items():
        by_id[nid]["pos"] = V2(*pol(r, math.radians(deg)))
    # FP-07: the Covenant Ring (see COVENANT_RING)
    for i, sec in enumerate(COVENANT_RING):
        a = i * 60
        left, right = f"{order[i]}_notable", f"{order[(i + 1) % 6]}_notable"
        plan = [(700, 12), (770, 20)]
        prev = left
        for k, (nm, st) in enumerate(sec["smalls"][:2]):
            x, y = pol(plan[k][0], math.radians(a + plan[k][1]))
            prev = add(f"ring{i}_a{k}", nm, "small", x, y, st, [prev])
        nid, nm, st, desc = sec["notable"]
        x, y = pol(815, math.radians(a + 30))
        notable = add(nid, nm, "notable", x, y, st, [prev], desc)
        prev = notable
        for k, (nm, st) in enumerate(sec["smalls"][2:]):
            r, da = plan[1 - k]
            x, y = pol(r, math.radians(a + 60 - da))
            prev = add(f"ring{i}_b{k}", nm, "small", x, y, st, [prev])
        by_id_r = {n["id"]: n for n in nodes}
        by_id_r[prev]["links"].append(right)
        if "keystone" in sec:
            x, y = pol(890, math.radians(a + 30))
            spur = add(f"ring{i}_k0", sec["spur"][0], "small", x, y, sec["spur"][1], [notable])
            kid, nm, st, more, desc = sec["keystone"]
            x, y = pol(965, math.radians(a + 30))
            add(kid, nm, "keystone", x, y, st, [spur], desc, more_stats=more)
    by_id = {n["id"]: n for n in nodes}
    for nid, (r, deg) in RING_MOVES.items():
        by_id[nid]["pos"] = V2(*pol(r, math.radians(deg)))
    return nodes


# ----------------------------------------------------------------------------- quests
# Quests and NPCs are authored data since VS-03 (data/quests, data/npcs; QUESTS_AND_DIALOGUE.md). The
# generator no longer writes them, so a run cannot bring back the spike's q_hollow_king or the old q_mist.
QUESTS = []


def main():
    for c in FEEDBACK:
        write_res("feedback", c["cue_id"], "fx/feedback_cue.gd", "FeedbackCue", c)
    for r in RECIPES:
        write_res("crafting", r["recipe_id"], "crafting/crafting_recipe_data.gd", "CraftingRecipeData", r)
    for b in BOSSES:
        write_res("bosses", b["boss_id"], "ai/boss_data.gd", "BossData", b)
    for ph in BOSS_PHASES:
        write_res("boss_phases", ph["phase_id"], "ai/boss_phase_data.gd", "BossPhaseData", ph)
    for em in ELITE_MODIFIERS:
        write_res("elite_modifiers", em["modifier_id"], "ai/elite_modifier_data.gd", "EliteModifierData", em)
    for r in REACTIONS:
        write_res("reactions", r["reaction_id"], "reactions/reaction_data.gd", "ReactionData", r)
    for st in STATUSES:
        write_res("status_effects", st["status_id"], "status/status_effect_data.gd", "StatusEffectData", st)
    for s in SKILLS:
        write_res("skills", s["skill_id"], "abilities/skill_definition.gd", "SkillDefinition", s)
    for i, s in enumerate(SUPPORTS):
        s = dict(s, order=i)
        write_res("supports", s["support_id"], "abilities/support_definition.gd", "SupportDefinition", s)
    for c in CLASSES:
        c = dict(c, passive_start="start_" + c["class_id"])
        write_res("classes", c["class_id"], "progression/class_definition.gd", "ClassDefinition", c)
    for e in ENEMIES:
        write_res("enemies", e["enemy_id"], "ai/enemy_definition.gd", "EnemyDefinition", e)
    for it in ITEMS + UNIQUES:
        write_res("items", it["base_id"], "items/item_base.gd", "ItemBase", it)
    for row in AFFIXES:
        (aid, kind, stat, text, tags, tiers) = row[:6]
        min_rarity = row[6] if len(row) > 6 else 1  # 1 magic … 3 epic (Day 13)
        write_res("affixes", aid, "items/affix_definition.gd", "AffixDefinition",
                  dict(affix_id=aid, kind=kind, stat=stat, text=text, allowed_tags=tags,
                       tiers=[[int(a), float(b), float(c), int(d)] for a, b, c, d in tiers], group=aid,
                       min_rarity=min_rarity))
    write_res("passive_tree", "passive_tree", "progression/passive_tree_data.gd", "PassiveTreeData",
              dict(nodes=build_tree()))
    for q in QUESTS:
        write_res("quests", q["quest_id"], "quests/quest_definition.gd", "QuestDefinition", q)
    print("data written:", len(SKILLS), "skills,", len(ITEMS) + len(UNIQUES), "items,", len(AFFIXES), "affixes")


if __name__ == "__main__":
    main()
