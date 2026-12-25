extends Node
## Legendary item effects (Day 13, Master Plan §35). Autoload "LegendaryEffects".
## Item bases list effect ids in `ItemBase.legendary_effects`; an effect is active while an item
## carrying it is equipped by the player (GameState.inventory). Behaviour hooks into CombatEvents,
## so effects never touch the combat code paths directly.
##
##   ember_heart – killing a burning enemy spreads Burn to enemies within SPREAD_RADIUS and leaves
##                 burning ground (a ReactionZone) for 3 s.
##   bone_pact   – the player's minions' hits heal the player for BONE_PACT_LEECH of the damage dealt.
##   thorn_bloom – (FP-09h, Thornmother's Embrace) each kill by the player grants the "thorns" buff for
##                 THORNS_TIME s: melee hits taken return THORNS_REFLECT of the damage dealt to the attacker
##                 as physical damage (a hit that cannot be evaded or blocked).
##   root_splitter – (FP-09h, Rootsplitter) the player's hits deal ROOTSPLITTER_MORE more damage to
##                 enemies that are rooted (Overgrown) or poisoned (Poison, Blight). DamageService.apply_hit
##                 asks hit_more() before mitigation.
##   tidebound   – (FP-10h, The Tidebound Diadem) a kill by the player while Wet (standing in water soaks)
##                 grants "tide_surge" for TIDE_SURGE_TIME s: skills cost no mana (AbilityRunner.cost_of).
##                 Water cannot carry the wearer (Hazard.carry_all asks stands_fast()); it still soaks.
##   undertow    – (FP-10h, Undertow) the player's hits on a Wet enemy chain UNDERTOW_CHAIN of the damage dealt,
##                 as lightning, to the nearest other Wet enemy within UNDERTOW_RADIUS m (a chain never chains).
##   coral_ward  – (FP-10h, Vaultwarden's Bulwark) blocking a hit grows a coral ward for CORAL_WARD_TIME s:
##                 +CORAL_WARD_ARMOR armour (DamageService.apply_hit adds extra_armor()).
##   devoured_sun – (FP-11h, Crown of the Devoured Sun) a kill by the player while Burning restores
##                 DEVOURED_SUN_HEAL of maximum life; the wearer cannot be Sand-Blinded (StatusController.apply
##                 asks blocks_status()).
##   dawnbreaker – (FP-11h, Dawnbreaker) every DAWN_EVERY-th attack hit by the player erupts like a heat vent
##                 under the target: DAWN_MULT of the hit's damage as fire, with a Burn, to enemies within
##                 DAWN_RADIUS m (an eruption never counts or erupts itself).
##   tyrant_anvil – (FP-11h, The Tyrant's Anvil) blocking a hit heats the anvil ("anvil_heat" for
##                 ANVIL_HEAT_TIME s): the player's next attack hit deals ANVIL_HEAT_BASE + ANVIL_HEAT_PER_LEVEL ×
##                 level added fire damage (DamageService.apply_hit asks anvil_heat(), which spends it).
##   unwritten_name – (FP-12h, The Unwritten Name) the wearer cannot be Time-Slowed (blocks_status()); once every
##                 NAME_EVERY s of game time a kill by the player raises the slain (not a boss, echo or minion) as an
##                 allied echo for NAME_ECHO_TIME s (a temporary minion, Enemy.become_echo).
##   last_page   – (FP-12h, Last Page) every PAGE_EVERY-th spell hit by the player is written again: the target takes
##                 PAGE_MULT of the hit's damage once more as cold (an echo never counts or echoes itself).
##   dukes_reflection – (FP-12h, The Duke's Reflection) blocking a hit sends its reflection back: the attacker takes
##                 DUKE_REFLECT of the blocked hit's damage as physical, and enemies within DUKE_RADIUS m are Taunted
##                 onto the player for DUKE_TAUNT_TIME s.
##   architects_plumb – (FP-13h, The Architect's Plumb) gravity wells cannot pull the wearer (Hazard.carry_all asks
##                 well_fast(); their crushing core still bites); once every PLUMB_EVERY s of game time a hit the wearer
##                 takes opens a small void well (a ReactionZone, chaos) at the attacker's feet that hurts enemies only.
##   meridian    – (FP-13h, Meridian) the player's projectiles curve towards the nearest enemy within MERIDIAN_RANGE m
##                 as if it were a gravity well (Projectile asks meridian_bend()).
##   orbit_shards – (FP-13h, Bound Orbit) ORBIT_COUNT shards circle the wearer at ORBIT_R m; an enemy a shard touches
##                 takes ORBIT_BASE + ORBIT_PER_LEVEL × level physical damage (once per ORBIT_REHIT s per enemy).

const EFFECTS := {
	"ember_heart": "Killing a Burning enemy spreads Burn to enemies within 4 m and leaves burning ground for 3 seconds.",
	"bone_pact": "Your minions' hits heal you for 8% of the damage they deal.",
	"thorn_bloom": "Each kill grows a thorn: for 3 seconds, melee hits against you return 40% of their damage to the attacker.",
	"root_splitter": "Deals 40% more damage to Rooted or Poisoned enemies.",
	"tidebound": "While you stand in water, a kill makes your skills cost no mana for 2 seconds. Currents and whirlpools cannot carry you.",
	"undertow": "Hits on Wet enemies chain 60% of their damage as lightning to another Wet enemy within 6 m.",
	"coral_ward": "Blocking a hit grows a coral ward: +300 armour for 3 seconds.",
	"devoured_sun": "Kills while you are Burning restore 3% of your maximum Life. You cannot be Sand-Blinded.",
	"dawnbreaker": "Every fifth hit erupts like a heat vent under the target: 150% of the hit's damage as fire to enemies within 2.5 m, and they Burn.",
	"tyrant_anvil": "Blocking a hit heats the anvil: your next attack within 4 seconds deals added fire damage (20 + 4 per level).",
	"unwritten_name": "You cannot be Time-Slowed. Once every 6 seconds, a kill raises the slain as an echo that fights for you for 4 seconds.",
	"last_page": "Every fourth spell hit is written again: the target takes 50% of the hit's damage once more as cold.",
	"dukes_reflection": "Blocking a hit shows the attacker its reflection: it takes the blocked blow back as physical damage, and enemies within 4 m are Taunted for 2 seconds.",
	"architects_plumb": "Gravity wells cannot pull you. Once every 8 seconds, a hit you take opens a small void well at the attacker's feet that deals chaos damage to enemies.",
	"meridian": "Your projectiles curve towards the nearest enemy within 8 m, as if it were a gravity well.",
	"orbit_shards": "Three shards circle you and strike enemies they touch for physical damage (12 + 3 per level).",
}
const SPREAD_RADIUS := 4.0
const BONE_PACT_LEECH := 0.08
const THORNS_STATUS := "thorns"
const THORNS_TIME := 3.0
const THORNS_REFLECT := 0.4
const ROOTSPLITTER_MORE := 0.4
## Statuses that count as rooted or poisoned for root_splitter.
const ROOTSPLITTER_STATUSES := ["overgrown", "poison", "blight"]
const TIDE_SURGE_STATUS := "tide_surge"
const TIDE_SURGE_TIME := 2.0
const UNDERTOW_CHAIN := 0.6
const UNDERTOW_RADIUS := 6.0
const CORAL_WARD_STATUS := "coral_ward"
const CORAL_WARD_ARMOR := 300.0
const CORAL_WARD_TIME := 3.0
const DEVOURED_SUN_HEAL := 0.03
const DAWN_EVERY := 5
const DAWN_MULT := 1.5
const DAWN_RADIUS := 2.5
const ANVIL_HEAT_STATUS := "anvil_heat"
const ANVIL_HEAT_TIME := 4.0
const ANVIL_HEAT_BASE := 20.0
const ANVIL_HEAT_PER_LEVEL := 4.0
const NAME_EVERY := 6.0
const NAME_ECHO_TIME := 4.0
const PAGE_EVERY := 4
const PAGE_MULT := 0.5
const DUKE_REFLECT := 1.0
const DUKE_RADIUS := 4.0
const DUKE_TAUNT_TIME := 2.0
const PLUMB_EVERY := 8.0
const PLUMB_RADIUS := 2.2
const PLUMB_TIME := 3.0
const MERIDIAN_RANGE := 8.0
## Turn towards the nearest enemy (m/s² of sideways pull, as Hazard.PROJECTILE_BEND × flow).
const MERIDIAN_PULL := 26.0
const ORBIT_COUNT := 3
const ORBIT_R := 2.0
const ORBIT_HIT_R := 0.9
const ORBIT_SPEED := 3.2  # radians per second
const ORBIT_REHIT := 0.6
const ORBIT_BASE := 12.0
const ORBIT_PER_LEVEL := 3.0
## How often the cached "is it worn" answers for the per-frame effects (meridian, orbit_shards) are refreshed.
const WORN_REFRESH := 0.25

var spread_count := 0
var zones_spawned := 0
var pact_healed := 0.0
var thorns_reflected := 0.0
var undertow_chains := 0
var wards_grown := 0
var sun_feasts := 0
var dawn_hits := 0
var dawn_eruptions := 0
var anvil_heats := 0
var anvil_spent := 0.0
var name_echoes := 0
## unwritten_name: game time (s) at which the next kill may raise an echo.
var name_ready_at := 0.0
var page_hits := 0
var page_echoes := 0
var reflections := 0
var plumb_wells := 0
## architects_plumb: game time (s) at which the next hit taken may open a well.
var plumb_ready_at := 0.0
var meridian_bends := 0
var orbit_strikes := 0
## orbit_shards: the shards' angle (radians) and when each enemy (instance id) may be struck again.
var orbit_angle := 0.0
var _orbit_next: Dictionary = {}
var _orbit_view: Node3D
var _meridian_on := false
var _orbit_on := false
var _worn_t := 0.0
var _clock := 0.0
var _fire_ground: ReactionData
var _void_well: ReactionData


func _process(delta: float) -> void:
	_clock += delta
	_worn_t -= delta
	if _worn_t <= 0.0:
		refresh_worn()


func _physics_process(delta: float) -> void:
	if _orbit_on:
		orbit_step(delta)
	elif _orbit_view != null:
		_drop_orbit_view()


## Re-reads whether Meridian and Bound Orbit are worn (cached: projectiles and the orbit ask every frame).
func refresh_worn() -> void:
	_worn_t = WORN_REFRESH
	_meridian_on = active("meridian")
	_orbit_on = active("orbit_shards")


func _ready() -> void:
	CombatEvents.subscribe("enemy_killed", _on_enemy_killed)
	CombatEvents.subscribe("hit", _on_hit)
	CombatEvents.subscribe("hit_blocked", _on_blocked)
	_fire_ground = ReactionData.new()
	_fire_ground.reaction_id = "ember_heart_ground"
	_fire_ground.display_name = "Last King's Embers"
	_fire_ground.effect = "zone"
	_fire_ground.damage_type = "fire"
	_fire_ground.flat_damage = 4.0
	_fire_ground.radius = 2.5
	_fire_ground.apply_status = "burn"
	_fire_ground.zone_duration = 3.0
	_fire_ground.zone_tick = 0.5
	_fire_ground.cooldown = 0.0
	_fire_ground.color = Color(1.0, 0.45, 0.1)
	_void_well = ReactionData.new()
	_void_well.reaction_id = "architects_plumb_well"
	_void_well.display_name = "The Architect's Plumb"
	_void_well.effect = "zone"
	_void_well.damage_type = "chaos"
	_void_well.flat_damage = 7.0
	_void_well.radius = PLUMB_RADIUS
	_void_well.zone_duration = PLUMB_TIME
	_void_well.zone_tick = 0.5
	_void_well.cooldown = 0.0
	_void_well.color = Color(0.8, 0.3, 1.0)


static func describe(effect_id: String) -> String:
	return EFFECTS.get(effect_id, effect_id)


## True while any equipped player item carries `effect_id`.
func active(effect_id: String) -> bool:
	var inv: Inventory = GameState.inventory
	if inv == null:
		return false
	for slot in inv.equipment:
		var b: ItemBase = inv.equipment[slot].base()
		if b != null and b.legendary_effects.has(effect_id):
			return true
	return false


func _on_enemy_killed(ctx: Dictionary) -> void:
	var src = ctx.get("source")
	var target = ctx.get("target")
	if src == null or not is_instance_valid(src) or src.team != "player" or target == null:
		return
	if target.has_status("burn") and active("ember_heart"):
		_ember_heart(src, target)
	if not src.is_minion and not src.dead and active("thorn_bloom"):
		src.apply_status(THORNS_STATUS, THORNS_REFLECT, THORNS_TIME, src)
	if not src.is_minion and not src.dead and src.has_status("wet") and active("tidebound"):
		src.apply_status(TIDE_SURGE_STATUS, 1.0, TIDE_SURGE_TIME, src)
	if not src.is_minion and not src.dead and src.has_status("burn") and active("devoured_sun"):
		src.heal(src.max_life() * DEVOURED_SUN_HEAL)
		sun_feasts += 1
	if not src.is_minion and not src.dead and active("unwritten_name"):
		_unwritten_name(src, target)


## unwritten_name: the slain rises as an allied echo (once every NAME_EVERY s).
func _unwritten_name(src: Combatant, target: Combatant) -> void:
	if _clock < name_ready_at or target.is_boss:
		return
	var e := target.actor() as Enemy
	var me := src.actor()
	if e == null or me == null or e.is_echo or e.is_minion or not e.is_inside_tree() or not me.is_inside_tree():
		return
	var echo := Minions.raise(me, e.def.enemy_id, e.global_position, NAME_ECHO_TIME, 0, true)
	if echo == null:
		return
	echo.become_echo(NAME_ECHO_TIME)
	name_ready_at = _clock + NAME_EVERY
	name_echoes += 1


func _ember_heart(src: Combatant, target: Combatant) -> void:
	var actor := target.actor()
	if actor == null or not actor.is_inside_tree():
		return
	var pos := actor.global_position
	var mag := target.status.magnitude("burn")
	for hb in HitQuery.hurtboxes_in_radius(actor, pos, SPREAD_RADIUS, Hurtbox.layer_for("enemy")):
		var c: Combatant = hb.actor.get("combatant")
		if c != null and c != target and not c.dead and c.apply_status("burn", mag, -1.0, src):
			spread_count += 1
	var zone := ReactionZone.new()
	zone.setup(_fire_ground, src, target, 0.0, Hurtbox.layer_for("enemy"))
	Vfx._world(actor).add_child(zone)
	zone.global_position = pos
	Vfx.ground_decal(actor, pos, _fire_ground.radius, Color(_fire_ground.color, 0.35), _fire_ground.zone_duration)
	zones_spawned += 1


func _on_hit(ctx: Dictionary) -> void:
	_thorns(ctx)
	_undertow(ctx)
	_dawnbreaker(ctx)
	_last_page(ctx)
	_plumb(ctx)
	var src = ctx.get("source")
	if src == null or not is_instance_valid(src) or not src.is_minion or src.team != "player":
		return
	if not active("bone_pact"):
		return
	var total := 0.0
	for v in (ctx.get("dealt", {}) as Dictionary).values():
		total += float(v)
	var p := get_tree().get_first_node_in_group("player")
	if p != null and total > 0.0:
		var pc: Combatant = p.get("combatant")
		if pc != null and not pc.dead:
			pc.heal(total * BONE_PACT_LEECH)
			pact_healed += total * BONE_PACT_LEECH


## thorn_bloom: a melee hit on a player who carries the thorns buff returns part of its damage.
func _thorns(ctx: Dictionary) -> void:
	var target = ctx.get("target")
	var src = ctx.get("source")
	if target == null or not is_instance_valid(target) or target.team != "player" or target.is_minion:
		return
	if src == null or not is_instance_valid(src) or src.team == "player" or src.dead:
		return
	var hit: HitData = ctx.get("hit")
	if hit == null or not hit.tags.has("melee") or not target.has_status(THORNS_STATUS):
		return
	var total := 0.0
	for v in (ctx.get("dealt", {}) as Dictionary).values():
		total += float(v)
	var back: float = total * float(target.status.magnitude(THORNS_STATUS))
	if back <= 0.0:
		return
	var h := HitData.new()
	h.source = target
	h.skill_id = "thorns"
	h.tags = PackedStringArray(["thorns", "physical"])
	h.damage = {"physical": back}
	h.can_be_evaded = false
	h.attacker_level = target.level
	thorns_reflected += DamageService.apply_hit(h, src)


## root_splitter: the damage multiplier of a hit from `src` on `target` (1.0 = no bonus).
func hit_more(src: Combatant, target: Combatant) -> float:
	if src == null or target == null or src.team != "player" or src.is_minion:
		return 1.0
	var afflicted := false
	for sid in ROOTSPLITTER_STATUSES:
		afflicted = afflicted or target.has_status(sid)
	if afflicted and active("root_splitter"):
		return 1.0 + ROOTSPLITTER_MORE
	return 1.0


## tidebound: true when water cannot carry `c` (the player wearing the Tidebound Diadem).
func stands_fast(c: Combatant) -> bool:
	return c != null and c.team == "player" and not c.is_minion and active("tidebound")


## tidebound: true while `c`'s skills cost no mana (the tide surge after a kill in the water).
static func free_casts(c: Combatant) -> bool:
	return c != null and c.has_status(TIDE_SURGE_STATUS)


## undertow: a player hit on a Wet enemy chains part of its damage as lightning to another Wet enemy nearby.
func _undertow(ctx: Dictionary) -> void:
	var src = ctx.get("source")
	var target = ctx.get("target")
	if src == null or not is_instance_valid(src) or src.team != "player" or src.is_minion:
		return
	if target == null or not is_instance_valid(target) or target.team == "player" or not target.has_status("wet"):
		return
	var hit: HitData = ctx.get("hit")
	if hit == null or hit.tags.has("undertow") or not active("undertow"):
		return
	var actor: Node3D = target.actor()
	if actor == null or not actor.is_inside_tree():
		return
	var total := 0.0
	for v in (ctx.get("dealt", {}) as Dictionary).values():
		total += float(v)
	if total <= 0.0:
		return
	var best: Combatant = null
	var best_d := INF
	for hb in HitQuery.hurtboxes_in_radius(actor, actor.global_position, UNDERTOW_RADIUS, Hurtbox.layer_for("enemy")):
		var c: Combatant = hb.actor.get("combatant")
		if c == null or c == target or c.dead or not c.has_status("wet"):
			continue
		var d: float = (hb.actor as Node3D).global_position.distance_to(actor.global_position)
		if d < best_d:
			best_d = d
			best = c
	if best == null:
		return
	var h := HitData.new()
	h.source = src
	h.skill_id = "undertow"
	h.tags = PackedStringArray(["undertow", "lightning"])
	h.damage = {"lightning": total * UNDERTOW_CHAIN}
	h.can_be_evaded = false
	h.attacker_level = src.level
	undertow_chains += 1
	var other := best.actor()
	if other != null and other.is_inside_tree():
		Vfx.sparks(other, other.global_position + Vector3(0, 1.2, 0), Color(0.5, 0.85, 1.0), 12, 2.5, 0.4)
	DamageService.apply_hit(h, best)


## coral_ward: a block by the player grows the ward.
func _on_blocked(ctx: Dictionary) -> void:
	var target = ctx.get("target")
	if target == null or not is_instance_valid(target) or target.team != "player" or target.is_minion or target.dead:
		return
	if active("coral_ward") and target.apply_status(CORAL_WARD_STATUS, CORAL_WARD_ARMOR, CORAL_WARD_TIME, target):
		wards_grown += 1
	if active("dukes_reflection"):
		_reflect(target, ctx.get("source"), ctx.get("hit"))
	if active("tyrant_anvil"):
		var heat := ANVIL_HEAT_BASE + ANVIL_HEAT_PER_LEVEL * float(target.level)
		if target.apply_status(ANVIL_HEAT_STATUS, heat, ANVIL_HEAT_TIME, target):
			anvil_heats += 1


## coral_ward: armour added to `c` while the ward lasts (DamageService.apply_hit).
static func extra_armor(c: Combatant) -> float:
	if c == null or not c.has_status(CORAL_WARD_STATUS):
		return 0.0
	return float(c.status.magnitude(CORAL_WARD_STATUS))


## devoured_sun: true when `status_id` cannot take hold on `c` (the Crown's wearer is never Sand-Blinded).
## unwritten_name: nor Time-Slowed while wearing the Unwritten Name.
func blocks_status(c: Combatant, status_id: String) -> bool:
	if c == null or c.team != "player" or c.is_minion:
		return false
	return (status_id == "sandblind" and active("devoured_sun")) or (status_id == "timeslow" and active("unwritten_name"))


## dawnbreaker: every DAWN_EVERY-th attack hit by the player erupts under its target.
func _dawnbreaker(ctx: Dictionary) -> void:
	var src = ctx.get("source")
	var target = ctx.get("target")
	if src == null or not is_instance_valid(src) or src.team != "player" or src.is_minion:
		return
	if target == null or not is_instance_valid(target) or target.team == "player":
		return
	var hit: HitData = ctx.get("hit")
	if hit == null or not hit.is_attack or hit.tags.has("dawnbreaker") or not active("dawnbreaker"):
		return
	var total := 0.0
	for v in (ctx.get("dealt", {}) as Dictionary).values():
		total += float(v)
	if total <= 0.0:
		return
	dawn_hits += 1
	if dawn_hits % DAWN_EVERY != 0:
		return
	var actor: Node3D = target.actor()
	if actor == null or not actor.is_inside_tree():
		return
	var pos := actor.global_position
	dawn_eruptions += 1
	Vfx.sparks(actor, pos + Vector3(0, 0.4, 0), Color(1.0, 0.6, 0.2), 18, 4.0, 0.5)
	Vfx.ground_decal(actor, pos, DAWN_RADIUS, Color(1.0, 0.5, 0.15, 0.4), 0.6)
	for hb in HitQuery.hurtboxes_in_radius(actor, pos, DAWN_RADIUS, Hurtbox.layer_for("enemy")):
		var c: Combatant = hb.actor.get("combatant")
		if c == null or c.dead:
			continue
		var h := HitData.new()
		h.source = src
		h.skill_id = "dawnbreaker"
		h.tags = PackedStringArray(["dawnbreaker", "fire"])
		h.damage = {"fire": total * DAWN_MULT}
		h.can_be_evaded = false
		h.status_effect = "burn"
		h.status_chance = 100.0
		h.attacker_level = src.level
		DamageService.apply_hit(h, c)


## tyrant_anvil: the added fire damage of `hit` (the player's next attack after a block); spends the heat.
func anvil_heat(hit: HitData) -> float:
	if hit == null or not hit.is_attack or not is_instance_valid(hit.source):
		return 0.0
	var src: Combatant = hit.source
	if src.team != "player" or src.is_minion or not src.has_status(ANVIL_HEAT_STATUS):
		return 0.0
	var heat := float(src.status.magnitude(ANVIL_HEAT_STATUS))
	src.status.remove(ANVIL_HEAT_STATUS)
	src.status_changed.emit()
	anvil_spent += heat
	return heat


## last_page: every PAGE_EVERY-th spell hit by the player repeats as a cold echo on its target.
func _last_page(ctx: Dictionary) -> void:
	var src = ctx.get("source")
	var target = ctx.get("target")
	if src == null or not is_instance_valid(src) or src.team != "player" or src.is_minion:
		return
	if target == null or not is_instance_valid(target) or target.team == "player" or target.dead:
		return
	var hit: HitData = ctx.get("hit")
	if hit == null or not hit.is_spell or hit.tags.has("last_page") or not active("last_page"):
		return
	var total := 0.0
	for v in (ctx.get("dealt", {}) as Dictionary).values():
		total += float(v)
	if total <= 0.0:
		return
	page_hits += 1
	if page_hits % PAGE_EVERY != 0:
		return
	page_echoes += 1
	var actor: Node3D = target.actor()
	if actor != null and actor.is_inside_tree():
		Vfx.sparks(actor, actor.global_position + Vector3(0, 1.2, 0), Color(0.7, 0.8, 1.0), 12, 2.5, 0.4)
	var h := HitData.new()
	h.source = src
	h.skill_id = "last_page"
	h.tags = PackedStringArray(["last_page", "cold"])
	h.damage = {"cold": total * PAGE_MULT}
	h.can_be_evaded = false
	h.attacker_level = src.level
	DamageService.apply_hit(h, target)


## dukes_reflection: the blocked blow goes back to its attacker, and the enemies near the player are Taunted.
func _reflect(target: Combatant, src, hit: HitData) -> void:
	reflections += 1
	if src != null and is_instance_valid(src) and src is Combatant and not src.dead and src.team != "player" and hit != null:
		var total := 0.0
		for v in hit.damage.values():
			total += float(v)
		if total > 0.0:
			var h := HitData.new()
			h.source = target
			h.skill_id = "dukes_reflection"
			h.tags = PackedStringArray(["dukes_reflection", "physical"])
			h.damage = {"physical": total * DUKE_REFLECT}
			h.can_be_evaded = false
			h.attacker_level = target.level
			DamageService.apply_hit(h, src)
	var me := target.actor()
	if me == null or not me.is_inside_tree():
		return
	Vfx.flash(me, me.global_position + Vector3(0, 1.0, 0), 1.2, Color(0.85, 0.88, 1.0, 0.5), 0.25)
	for hb in HitQuery.hurtboxes_in_radius(me, me.global_position, DUKE_RADIUS, Hurtbox.layer_for("enemy")):
		var c: Combatant = hb.actor.get("combatant")
		if c != null and not c.dead:
			c.apply_status("taunted", 1.0, DUKE_TAUNT_TIME, target)


# ----------------------------------------------------------------- FP-13h: the Rift's uniques
## architects_plumb: true when gravity wells cannot pull `c` (the player wearing the Architect's Plumb).
func well_fast(c: Combatant) -> bool:
	return c != null and c.team == "player" and not c.is_minion and active("architects_plumb")


## architects_plumb: a hit on the wearer opens a void well at the attacker's feet (once every PLUMB_EVERY s).
func _plumb(ctx: Dictionary) -> void:
	var target = ctx.get("target")
	var src = ctx.get("source")
	if target == null or not is_instance_valid(target) or target.team != "player" or target.is_minion or target.dead:
		return
	if src == null or not is_instance_valid(src) or src.team == "player" or src.dead or _clock < plumb_ready_at:
		return
	if not active("architects_plumb"):
		return
	var foe: Node3D = src.actor()
	if foe == null or not foe.is_inside_tree():
		return
	plumb_ready_at = _clock + PLUMB_EVERY
	plumb_wells += 1
	var pos := foe.global_position
	var zone := ReactionZone.new()
	zone.setup(_void_well, target, src, 0.0, Hurtbox.layer_for("enemy"))
	Vfx._world(foe).add_child(zone)
	zone.global_position = pos
	Vfx.ground_decal(foe, pos, PLUMB_RADIUS, Color(0.55, 0.15, 0.8, 0.45), PLUMB_TIME)
	Vfx.ring(foe, pos + Vector3(0, 0.15, 0), PLUMB_RADIUS, Color(0.85, 0.35, 1.0), 0.5)


## meridian: a player projectile's new direction after `delta` s at `pos` flying `dir` at `speed`: pulled towards
## the nearest enemy within MERIDIAN_RANGE m, harder the nearer it is (as a gravity well bends it).
func meridian_bend(from: Node3D, dir: Vector3, speed: float, delta: float) -> Vector3:
	if not _meridian_on or speed <= 0.0 or from == null or not from.is_inside_tree():
		return dir
	var pos := from.global_position
	var best: Node3D = null
	var bd := MERIDIAN_RANGE
	for hb in HitQuery.hurtboxes_in_radius(from, pos, MERIDIAN_RANGE, Hurtbox.layer_for("enemy")):
		var a := hb.actor
		if a == null or not is_instance_valid(a):
			continue
		var d := Vector2(a.global_position.x - pos.x, a.global_position.z - pos.z).length()
		if d < bd and d > 0.2:
			bd = d
			best = a
	if best == null:
		return dir
	var inward := best.global_position - pos
	inward.y = 0.0
	var strength := lerpf(1.5, 0.5, clampf(bd / MERIDIAN_RANGE, 0.0, 1.0))
	var v := dir * speed + inward.normalized() * MERIDIAN_PULL * strength * delta
	meridian_bends += 1
	return v.normalized() if v.length() > 0.001 else dir


## orbit_shards: where shard `i` circles the player now (global).
func orbit_point(p: Node3D, i: int) -> Vector3:
	var a := orbit_angle + TAU * float(i) / float(ORBIT_COUNT)
	return p.global_position + Vector3(cos(a) * ORBIT_R, 1.0, sin(a) * ORBIT_R)


## orbit_shards: one physics step of the shards: they turn round the player and strike the enemies they touch.
## Returns how many enemies were struck (tests).
func orbit_step(delta: float) -> int:
	var p := get_tree().get_first_node_in_group("player") as Node3D
	var pc: Combatant = p.get("combatant") if p != null else null
	if p == null or not p.is_inside_tree() or pc == null or pc.dead:
		_drop_orbit_view()
		return 0
	orbit_angle = fposmod(orbit_angle + ORBIT_SPEED * delta, TAU)
	_show_orbit(p)
	var n := 0
	for i in ORBIT_COUNT:
		var at := orbit_point(p, i)
		for hb in HitQuery.hurtboxes_in_radius(p, at, ORBIT_HIT_R, Hurtbox.layer_for("enemy")):
			var c: Combatant = hb.actor.get("combatant") if hb.actor != null else null
			if c == null or c.dead:
				continue
			var key := c.get_instance_id()
			if _clock < float(_orbit_next.get(key, 0.0)):
				continue
			_orbit_next[key] = _clock + ORBIT_REHIT
			var h := HitData.new()
			h.source = pc
			h.skill_id = "orbit_shards"
			h.tags = PackedStringArray(["orbit_shards", "physical"])
			h.damage = {"physical": ORBIT_BASE + ORBIT_PER_LEVEL * float(pc.level)}
			h.can_be_evaded = false
			h.attacker_level = pc.level
			DamageService.apply_hit(h, c)
			Vfx.sparks(p, at, Color(0.6, 0.75, 1.0), 6, 2.5, 0.25)
			orbit_strikes += 1
			n += 1
	if _orbit_next.size() > 64:
		for k in _orbit_next.keys():
			if float(_orbit_next[k]) < _clock:
				_orbit_next.erase(k)
	return n


func _show_orbit(p: Node3D) -> void:
	if _orbit_view == null or not is_instance_valid(_orbit_view) or _orbit_view.get_parent() != p:
		_drop_orbit_view()
		_orbit_view = Node3D.new()
		_orbit_view.name = "OrbitShards"
		var m := Vfx.mat(Color(0.55, 0.7, 1.0, 0.9), true)
		for i in ORBIT_COUNT:
			var mi := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.18, 0.42, 0.18)
			mi.mesh = pm
			mi.material_override = m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_orbit_view.add_child(mi)
		p.add_child(_orbit_view)
	for i in ORBIT_COUNT:
		var mi := _orbit_view.get_child(i) as Node3D
		mi.global_position = orbit_point(p, i)
		mi.rotation.y = orbit_angle * 2.0 + float(i)


func _drop_orbit_view() -> void:
	if _orbit_view != null and is_instance_valid(_orbit_view):
		_orbit_view.queue_free()
	_orbit_view = null
