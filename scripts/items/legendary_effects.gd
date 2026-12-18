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

const EFFECTS := {
	"ember_heart": "Killing a Burning enemy spreads Burn to enemies within 4 m and leaves burning ground for 3 seconds.",
	"bone_pact": "Your minions' hits heal you for 8% of the damage they deal.",
	"thorn_bloom": "Each kill grows a thorn: for 3 seconds, melee hits against you return 40% of their damage to the attacker.",
	"root_splitter": "Deals 40% more damage to Rooted or Poisoned enemies.",
}
const SPREAD_RADIUS := 4.0
const BONE_PACT_LEECH := 0.08
const THORNS_STATUS := "thorns"
const THORNS_TIME := 3.0
const THORNS_REFLECT := 0.4
const ROOTSPLITTER_MORE := 0.4
## Statuses that count as rooted or poisoned for root_splitter.
const ROOTSPLITTER_STATUSES := ["overgrown", "poison", "blight"]

var spread_count := 0
var zones_spawned := 0
var pact_healed := 0.0
var thorns_reflected := 0.0
var _fire_ground: ReactionData


func _ready() -> void:
	CombatEvents.subscribe("enemy_killed", _on_enemy_killed)
	CombatEvents.subscribe("hit", _on_hit)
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
