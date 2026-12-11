class_name ClassArena
extends RefCounted
## Shared test arena for the class tests (VS-02): a floor, a player of one class and target dummies.
## Usage: var a := ClassArena.new(runner); var p := a.player("arcanist"); var e := a.enemy(pos) … a.cleanup()

var runner
var root: Node3D


func _init(p_runner) -> void:
	runner = p_runner


func frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func wait(sec: float) -> void:
	await runner.get_tree().create_timer(sec).timeout


func player(class_id: String) -> Player:
	GameState.new_character(class_id, class_id.capitalize())
	root = Node3D.new()
	runner.add_child(root)
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	cs.shape = box
	cs.position.y = -0.5
	floor_body.add_child(cs)
	root.add_child(floor_body)
	var p := Player.new()
	root.add_child(p)
	p.global_position = Vector3.ZERO
	p.visual.face(Vector3(0, 0, 1), true)
	return p


## A stationary, never-evading skeleton with a lot of life (no physics process: it never acts).
func enemy(pos: Vector3, life: float = 20000.0) -> Enemy:
	var e := Enemy.create(DB.enemy("skeleton"), 1)
	root.add_child(e)
	e.global_position = pos
	e.set_physics_process(false)
	e.combatant.stats.set_source("test", {"evasion": -100000.0, "life": life})
	e.combatant.reset_full()
	return e


## Executes the skill of a bar slot directly (no costs, no cooldown, no class mechanic hook).
func cast(p: Player, slot: int, point: Vector3, mods: Dictionary = {}) -> void:
	var m := GameState.activation_mods(slot)
	m.merge(mods, true)
	SkillExecutor.execute(GameState.skill_in_slot(slot), m, p, point)


## Activates a bar slot through the real AbilityRunner (costs, mechanic hooks) and waits for the effect.
func activate(p: Player, slot: int, point: Vector3) -> float:
	p.runner.cooldowns.clear()
	p.combatant.restore_mana(1000.0)
	var ut := p.runner.activate(slot, point)
	if ut >= 0.0:
		await wait(ut + 0.05)
	return ut


## A critical hit from `src` onto `tgt` through the real damage pipeline (fires "critical_hit").
static func crit_hit(src: Combatant, tgt: Combatant, amount: float, dtype: String = "physical") -> float:
	var h := HitData.new()
	h.source = src
	h.damage = {dtype: amount}
	h.is_crit = true
	h.is_attack = true
	h.tags = PackedStringArray(["attack", "melee"])
	h.can_be_evaded = false
	return tgt.take_hit(h)


func cleanup() -> void:
	if root != null and is_instance_valid(root):
		root.queue_free()
	await frames(2)
