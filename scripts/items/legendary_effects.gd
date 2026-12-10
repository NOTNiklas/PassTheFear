extends Node
## Legendary item effects (Day 13, Master Plan §35). Autoload "LegendaryEffects".
## Item bases list effect ids in `ItemBase.legendary_effects`; an effect is active while an item
## carrying it is equipped by the player (GameState.inventory). Behaviour hooks into CombatEvents,
## so effects never touch the combat code paths directly.
##
##   ember_heart – killing a burning enemy spreads Burn to enemies within SPREAD_RADIUS and leaves
##                 burning ground (a ReactionZone) for 3 s.
##   bone_pact   – the player's minions' hits heal the player for BONE_PACT_LEECH of the damage dealt.

const EFFECTS := {
	"ember_heart": "Killing a Burning enemy spreads Burn to enemies within 4 m and leaves burning ground for 3 seconds.",
	"bone_pact": "Your minions' hits heal you for 8% of the damage they deal.",
}
const SPREAD_RADIUS := 4.0
const BONE_PACT_LEECH := 0.08

var spread_count := 0
var zones_spawned := 0
var pact_healed := 0.0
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
