class_name Hurtbox
extends Area3D
## The damageable volume of an actor (player, enemy, minion). Attacks find targets by querying
## hurtboxes through the physics broadphase (see HitQuery) instead of scanning node groups.
## Layers: 8 = hurtbox_player_team (player + minions), 9 = hurtbox_enemy.

const LAYER_PLAYER_TEAM := 1 << 7
const LAYER_ENEMY := 1 << 8
const HEIGHT := 1.8

var actor: Node3D
var radius := 0.45
var team_group := "enemy"


static func layer_for(group: String) -> int:
	return LAYER_PLAYER_TEAM if group == "player_team" else LAYER_ENEMY


## Creates a cylinder hurtbox under `p_actor`. `group` is the actor's team group.
static func attach(p_actor: Node3D, group: String, p_radius: float, height: float = HEIGHT) -> Hurtbox:
	var hb := Hurtbox.new()
	hb.name = "Hurtbox"
	hb.actor = p_actor
	hb.radius = p_radius
	hb.team_group = group
	hb.monitoring = false
	hb.monitorable = true
	hb.collision_mask = 0
	hb.collision_layer = layer_for(group)
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = p_radius
	cyl.height = height
	cs.shape = cyl
	cs.position.y = height * 0.5
	hb.add_child(cs)
	p_actor.add_child(hb)
	return hb


func combatant() -> Combatant:
	return actor.get("combatant") as Combatant if is_instance_valid(actor) else null


func is_alive() -> bool:
	var c := combatant()
	return c != null and not c.dead


## Stops the hurtbox from being found (death, despawn).
func disable() -> void:
	collision_layer = 0
	set_deferred("monitorable", false)
