extends RefCounted
## FP-09g: the Thornheart and the Mother of the Thornheart.
## - the way in from the Hollow Root's Gorging Hall; waypoint, shrine, two approach packs;
## - the thorn gate opens only to the Heartwood Ember AND the Thornheart Seed;
## - the Mother waits beside the beating heart (hero prop, pulsing light), seals the gate, returns home;
## - boss engine (FP-09g): thorn volleys, spreading blight pools, the blight edge of phase 3.

var runner
var _stubs: Array = []


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _cleanup() -> void:
	for s in _stubs:
		if is_instance_valid(s):
			s.queue_free()
	_stubs.clear()
	for id in ["heartwood_ember", "thornheart_seed"]:
		GameState.take_quest_item(id)
	GameState.set_flag("thornheart_defeated", false)
	await _frames(2)


func _layout_of(area_id: String) -> AreaLayout:
	var scene: Node = (load(SceneRouter.AREAS[area_id]["scene"]) as PackedScene).instantiate()
	var lay := scene.get_node("Layout") as AreaLayout
	scene.remove_child(lay)
	scene.free()
	return lay


func _stub(area_id: String) -> StubArea:
	var a := StubArea.new()
	a.area_id = area_id
	a.area_level = SceneRouter.area_level(area_id)
	runner.add_child(a)
	_stubs.append(a)
	a.env = Environment.new()
	a.sun = DirectionalLight3D.new()
	a.add_child(a.sun)
	a.props = Node3D.new()
	a.add_child(a.props)
	a.actors = Node3D.new()
	a.add_child(a.actors)
	var lay := _layout_of(area_id)
	a.add_child(lay)
	a.layout = lay
	return a


func _interactables(a: AreaBase, kind: String) -> Array:
	var out: Array = []
	for c in a.props.get_children():
		if c is Interactable and c.kind == kind:
			out.append(c)
	return out


func test_routing_and_markers() -> void:
	runner.check(SceneRouter.AREAS.has("thornheart") and SceneRouter.area_level("thornheart") == 10, "thornheart, level 10")
	runner.check(SceneRouter.hub_of("thornheart") == "thornwatch" and Music.AMBIENCE.has("thornheart"),
		"respawns at Thornwatch, has an ambience bed")
	var lay := _layout_of("thornheart")
	var bad: Array = []
	var hero := false
	for m in lay.markers():
		if m is LayoutProp:
			if not ResourceLoader.exists(AreaBase.env_path(m.env_name)):
				bad.append(m.env_name)
			hero = hero or m.env_name == "prop:thornheart"
		elif m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and not SceneRouter.AREAS.has(m.target_area):
			bad.append("portal→" + m.target_area)
		elif m is LayoutEncounter:
			for id in m.enemies:
				if DB.enemy(id) == null:
					bad.append(id)
		elif m is LayoutBoss and DB.enemy(m.enemy_id) == null:
			bad.append("boss " + m.enemy_id)
	runner.check(bad.is_empty(), "every marker points at existing content %s" % str(bad))
	runner.check(hero, "the Thornheart hero prop is placed")
	lay.free()
	# the Hollow Root leads on to the Thornheart
	var hr := _layout_of("hollow_root")
	var onward := false
	for m in hr.markers():
		if m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and m.target_area == "thornheart":
			onward = m.target_spawn == "from_hollow_root"
	runner.check(onward, "a root tunnel from the Gorging Hall to the Thornheart")
	hr.free()


func test_gate_needs_both_items_and_mother_waits() -> void:
	GameState.new_character("warden", "Thornheart")
	var a := _stub("thornheart")
	a.layout.apply_spawns(a)
	for sp in ["default", "from_hollow_root", "waypoint"]:
		runner.check(a.spawns.has(sp), "thornheart spawn point " + sp)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	var p: Array = []
	for x in _interactables(a, "portal"):
		p.append([x.target_area, x.target_spawn])
	runner.check(p == [["hollow_root", "from_thornheart"]], "the way back down %s" % str(p))
	runner.check(_interactables(a, "waypoint").size() == 1 and _interactables(a, "shrine").size() == 1,
		"waypoint and shrine")
	var bosses: Array = res["bosses"]
	runner.check(bosses.size() == 1 and (bosses[0] as Enemy).def.enemy_id == "thorn_mother",
		"the Mother of the Thornheart waits")
	var packs := 0
	for id in res["encounters"]:
		packs += (res["encounters"][id] as Array).size()
	runner.check(packs >= 8 and packs <= 16, "two approach packs (%d monsters)" % packs)
	var doors: Array = res.get("doors", [])
	runner.check(doors.size() == 1, "one thorn gate (%d)" % doors.size())
	if doors.size() == 1:
		var gate := doors[0] as Door
		runner.check(gate.required_items() == PackedStringArray(["heartwood_ember", "thornheart_seed"]),
			"the gate asks for the Ember and the Seed")
		runner.check(not gate.is_open, "closed without the items")
		GameState.give_quest_item("heartwood_ember")
		await _frames(2)
		runner.check(not gate.is_open and not gate.conditions_met(), "the Ember alone is not enough")
		GameState.give_quest_item("thornheart_seed")
		await _frames(2)
		runner.check(gate.conditions_met(), "the Ember and the Seed together open the thorns")
	await _cleanup()


func test_heart_beats() -> void:
	var s: GDScript = load("res://scripts/world/thornheart.gd")
	var rest: float = s.call("beat_energy", 0.9)
	var lub: float = s.call("beat_energy", 0.08 * 1.6)
	var dub: float = s.call("beat_energy", 0.28 * 1.6)
	runner.check(lub > dub and dub > rest + 0.5, "lub-dub: strong pulse, weaker echo, rest (%.2f/%.2f/%.2f)" % [lub, dub, rest])
	runner.check(is_equal_approx(s.call("beat_energy", 0.1), s.call("beat_energy", 0.1 + 1.6)), "the beat repeats")
