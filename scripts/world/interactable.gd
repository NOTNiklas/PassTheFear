class_name Interactable
extends Node3D
## Generic interactable. Behaviour is picked by `kind`:
##   portal, chest, shrine, stash, trader, smithy (Day 6–13)
##   waypoint, switch, npc, quest_item (VS-01s region systems)
##   collectible (FP-09h: a quest collectible an enemy dropped; picking it up counts a collect objective)
## Any kind can carry a requirement (a world flag and/or a quest item); until it is met, using it only
## shows `locked_text`.

signal used(by: Node)

var kind := "portal"
var prompt_text := "Interact"
var target_area := ""
var target_spawn := "default"
var reach_id := ""
var opened := false
var area_level := 1
var radius := 2.6
## FP-10f chest: equipment drops rolled at rare rarity or better, on top of the usual 2–4 (the Pearl
## Vaults' reward chest).
var guaranteed_rare := 0
## VS-01s. switch: the world flag it sets and its look ("lever", "bell", "beacon").
var flag := ""
var style := "lever"
## Text shown when a switch is used (empty = a default line per style).
var use_text := ""
## npc: NpcDefinition id. quest_item: QuestItemDefinition id.
var npc_id := ""
var item_id := ""
## Requirement: world flag(s) and/or quest item that must be held before this can be used.
## `required_flag` may list several flags separated by commas (all must be set; VS-01f).
var required_flag := ""
var required_item := ""
var locked_text := ""


func _ready() -> void:
	add_to_group("interactable")


func requirement_met() -> bool:
	for f in required_flag.split(",", false):
		if not GameState.has_flag(f.strip_edges()):
			return false
	return required_item == "" or GameState.has_quest_item(required_item)


func interact(by: Node) -> void:
	if not requirement_met():
		Sfx.play("ui", global_position, -4.0)
		var need := locked_text
		if need == "":
			var qi: QuestItemDefinition = DB.quest_item(required_item) if required_item != "" else null
			need = "It needs the %s." % qi.display_name if qi != null else "It will not open yet."
		EventBus.message.emit(need, Color(1.0, 0.55, 0.4))
		return
	match kind:
		"portal":
			if target_area != "" and not SceneRouter.busy:
				Sfx.play("ui")
				SceneRouter.go_to_area(target_area, target_spawn)
		"chest":
			if opened:
				return
			opened = true
			prompt_text = ""
			remove_from_group("interactable")
			Sfx.play("pickup", global_position)
			var scene := get_tree().current_scene
			if scene.has_method("drop_item"):
				for i in 2 + GameState.rng.randi_range(0, 2):
					var it := LootGenerator.roll_drop(area_level, GameState.rng, 60.0)
					if it != null:
						scene.drop_item(it, global_position + Vector3(GameState.rng.randf_range(-1.2, 1.2), 0,
							GameState.rng.randf_range(0.6, 1.6)).rotated(Vector3.UP, rotation.y))
				for i in guaranteed_rare:
					var rare := LootGenerator.roll_rare_or_better(area_level, GameState.rng, 60.0)
					if rare != null:
						scene.drop_item(rare, global_position + Vector3(0, 0, 1.2).rotated(Vector3.UP, rotation.y))
			var lid := find_child("*Lid*", true, false) as Node3D
			if lid != null:
				var tw := create_tween()
				tw.tween_property(lid, "rotation:x", lid.rotation.x - 1.2, 0.4)
		"shrine":
			var p := by as Node3D
			var c = by.get("combatant")
			if c != null:
				c.reset_full()
			Vfx.ring(self, global_position, 3.0, Color(0.5, 0.8, 1.0), 0.7)
			Vfx.sparks(self, global_position + Vector3(0, 1, 0), Color(0.6, 0.9, 1.0), 30, 3.0, 1.0)
			Sfx.play("levelup", global_position)
			EventBus.message.emit("You feel renewed.", Color(0.6, 0.9, 1.0))
			if p != null:
				SaveManager.save_game()
		"stash", "trader", "smithy":
			EventBus.service_opened.emit(kind)
		"waypoint":
			discover()
			Sfx.play("ui")
			EventBus.service_opened.emit("waypoint")
		"switch":
			if GameState.has_flag(flag):
				return
			GameState.set_flag(flag)
			show_switched(false)
			var line: String = use_text if use_text != "" else {"bell": "The bell tolls across the fields.",
				"beacon": "The beacon blazes up.", "lever": "Somewhere, chains rattle.",
				"lantern": "The lantern's pale flame drives the spores back.",
				"sac": "The heart sac bursts. Somewhere deeper, the root shudders.",
				"sluice": "The wheel grinds round. Somewhere a sluice gate slams shut, and the water stills.",
				"rune": "The runes wake one by one in the tide-mages' cold light.",
				"valve": "The wheel screams round. Deep below, a forge valve slams shut and the hot wind dies.",
				"clock": "The wheels shudder, catch and turn. For the first time in an age, the clock ticks.",
				"mirror": "The mirror swings upright and catches the lamplight. A pale beam runs out across the floor.",
				"lamp": "The wick takes the flame. Warm light spills over the stones, and the stilled air stirs.",
				"anchor": "The anchor bites. Its chains draw taut with a crack like ice, and the ground round it stops drifting.",
				"clamp": "The wheel grinds down. The gilt jaws bite into the vein, and the ash-blood under the stone goes dark and still."}.get(style, "Done.")
			EventBus.message.emit(line, Color(1.0, 0.8, 0.45))
			SaveManager.save_game()
		"sign":  # a gate that explains what it needs, a lore plaque
			Sfx.play("ui", global_position, -6.0)
			EventBus.message.emit(use_text if use_text != "" else "Nothing happens.", Color(0.9, 0.85, 0.7))
		"npc":
			QuestManager.notify_talk(npc_id)
			EventBus.dialogue_opened.emit(npc_id)
		"quest_item":
			if opened:
				return
			opened = true
			remove_from_group("interactable")
			if GameState.give_quest_item(item_id):
				var qi := DB.quest_item(item_id)
				EventBus.message.emit("Obtained: " + (qi.display_name if qi != null else item_id), Color(1.0, 0.75, 0.3))
				Sfx.play("loot_unique", global_position)
				SaveManager.save_game()
			queue_free()
		"collectible":
			if opened:
				return
			opened = true
			remove_from_group("interactable")
			remove_from_group("quest_collectible")
			QuestManager.notify_collect(item_id)
			var cd := DB.quest_item(item_id)
			var prog := QuestManager.collect_progress(item_id)
			var txt := "Gathered: " + (cd.display_name if cd != null else item_id)
			if prog.y > 0:
				txt += " (%d/%d)" % [prog.x, prog.y]
			EventBus.message.emit(txt, Color(1.0, 0.75, 0.3))
			Sfx.play("pickup", global_position)
			queue_free()
	used.emit(by)


# ----------------------------------------------------------------- VS-01s NPC marker and portal lock
## npc: shows "?" (a quest to hand in) or "!" (a quest to offer) above the head. Bound to
## EventBus.quest_updated by AreaBase.npc.
func refresh_npc_marker(_quest_id: String = "") -> void:
	var mark := get_node_or_null("QuestMark") as Label3D
	if mark == null:
		return
	var txt := ""
	for t in QuestManager.npc_topics(npc_id):
		if t["role"] == "turn_in":
			txt = "?"
			break
		if t["role"] == "offer":
			txt = "!"
	mark.text = txt
	mark.visible = txt != ""


## portal: a portal whose requirement is not met yet glows dim red. Bound to the world-state signals
## by AreaBase.portal when the portal has a requirement.
func refresh_lock_look(_a = null, _b = null) -> void:
	if kind != "portal":
		return
	var ok := requirement_met()
	var glow := get_node_or_null("Glow") as MeshInstance3D
	if glow != null:
		glow.material_override = Vfx.mat(Color(0.35, 0.55, 1.0, 0.45) if ok else Color(0.6, 0.15, 0.1, 0.3))
	var l := get_node_or_null("PortalLight") as OmniLight3D
	if l != null:
		l.light_color = Color(0.4, 0.6, 1.0) if ok else Color(0.8, 0.25, 0.15)
		l.light_energy = 1.4 if ok else 0.5


# ----------------------------------------------------------------- VS-01s switches (lever, bell, beacon)
## Shows the used state of a switch. `instant` when the area is built with the flag already set.
func show_switched(instant: bool) -> void:
	prompt_text = ""
	remove_from_group("interactable")
	match style:
		"lever":
			var h := find_child("Handle", true, false) as Node3D
			if h != null:
				if instant:
					h.rotation.x = 0.6
				else:
					create_tween().tween_property(h, "rotation:x", 0.6, 0.35).set_trans(Tween.TRANS_BACK)
			if not instant:
				Sfx.play("lever", global_position)
		"bell":
			var b := find_child("Bell", true, false) as Node3D
			if b != null and not instant:
				var tw := create_tween()
				for a in [0.55, -0.45, 0.35, -0.25, 0.15, -0.08, 0.0]:
					tw.tween_property(b, "rotation:x", a, 0.32).set_trans(Tween.TRANS_SINE)
			if not instant:
				Sfx.play("bell", global_position, 2.0, 0.0)
		"beacon":
			_light_beacon(instant)
		"lantern":
			_light_lantern(instant)
		"sac":
			_burst_sac(instant)
		"sluice":
			_turn_sluice(instant)
		"rune":
			_wake_runes(instant)
		"valve":
			_close_valve(instant)
		"clock":
			_restart_clock(instant)
		"mirror":
			_turn_mirror(instant)
		"lamp":
			_light_lamp(instant)
		"anchor":
			_drive_anchor(instant)
		"clamp":
			_shut_clamp(instant)


## FP-09c: a cleansing lantern – a pale, cold flame behind the glass and a steady light.
func _light_lantern(instant: bool) -> void:
	var l := OmniLight3D.new()
	l.name = "LanternLight"
	l.light_color = Color(1.0, 0.92, 0.7)
	l.light_energy = 2.2
	l.omni_range = 9.0
	l.position.y = 2.6
	add_child(l)
	var flame := MeshInstance3D.new()
	flame.name = "Flame"
	var sm := SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.3
	flame.mesh = sm
	flame.material_override = Vfx.mat(Color(1.0, 0.95, 0.75))
	flame.position.y = 2.55
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flame)
	var tw := l.create_tween().set_loops()
	tw.tween_property(l, "light_energy", 1.8, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(l, "light_energy", 2.3, 0.6).set_trans(Tween.TRANS_SINE)
	if not instant:
		Sfx.play("beacon", global_position, -4.0)
		Vfx.ring(self, global_position + Vector3(0, 0.3, 0), 6.0, Color(1.0, 0.9, 0.6), 0.9)


## FP-09c: a heart sac – bursts in a spray of sap and sags into a deflated husk.
func _burst_sac(instant: bool) -> void:
	var m := get_node_or_null("Model") as Node3D
	if m != null:
		var flat := Vector3(1.15, 0.35, 1.15)
		if instant:
			m.scale = flat
		else:
			var tw := create_tween()
			tw.tween_property(m, "scale", Vector3(1.2, 1.2, 1.2), 0.15).set_trans(Tween.TRANS_SINE)
			tw.tween_property(m, "scale", flat, 0.4).set_trans(Tween.TRANS_BACK)
	if not instant:
		Sfx.play("death", global_position, 0.0)
		Vfx.sparks(self, global_position + Vector3(0, 1.2, 0), Color(0.6, 0.03, 0.05), 50, 5.0, 1.0)
		Vfx.flash(self, global_position + Vector3(0, 1.0, 0), 2.5, Color(0.8, 0.05, 0.08, 0.7), 0.35)


# ----------------------------------------------------------------- FP-10c the Sunken Crown's switches
## The rune glyphs of the obelisk and the sluice housing are hidden (plain stone) until the switch is used;
## then they appear in their own glowing material.
const TIDE_LIGHT := Color(0.3, 0.95, 0.9)


static func _light_glyph(g: MeshInstance3D) -> void:
	g.visible = true


static func glyph_lit(g: MeshInstance3D) -> bool:
	return g.visible


## The glyph meshes of the switch model whose names start with `prefix`.
func _glyphs(prefix: String) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var m := get_node_or_null("Model")
	if m == null:
		return out
	for n in m.find_children(prefix + "*", "MeshInstance3D", true, false):
		out.append(n as MeshInstance3D)
	out.sort_custom(func(x: MeshInstance3D, y: MeshInstance3D) -> bool: return String(x.name) < String(y.name))  # built bottom-up
	return out


## Sluice wheel (ENV_Sunk_Sluice): gathers the wheel's rim, teeth, spokes and axle of model `m` under a
## pivot "Wheel" on the axle (1.7 m up, 0.42 m in front) so the wheel can turn. Call before `m` enters the
## tree (reparenting meshes inside the tree costs a material refresh per mesh).
static func rig_sluice(m: Node3D) -> void:
	if m == null or m.get_node_or_null("Wheel") != null:
		return
	var pivot := Node3D.new()
	pivot.name = "Wheel"
	pivot.position = Vector3(0, 1.7, 0.42)
	var parts: Array[Node] = []
	for pre in ["SSluiceWheel", "SSluiceTooth", "SSluiceSpoke", "SSluiceAxle"]:
		parts.append_array(m.find_children(pre + "*", "MeshInstance3D", true, false))
	m.add_child(pivot)
	for n in parts:
		var mi := n as Node3D
		var xf := _model_xf(m, mi)
		mi.owner = null  # the model's scene root no longer owns it once moved under the pivot (no engine warning)
		mi.get_parent().remove_child(mi)
		pivot.add_child(mi)
		mi.transform = pivot.transform.affine_inverse() * xf


## The sluice's housing rune stays dark (hidden) until the wheel is turned.
func prepare_sluice() -> void:
	for g in _glyphs("SSluiceRune"):
		g.visible = false


## The transform of `n` relative to its ancestor `root` (out of the tree).
static func _model_xf(root: Node3D, n: Node3D) -> Transform3D:
	var xf := n.transform
	var p := n.get_parent() as Node3D
	while p != null and p != root:
		xf = p.transform * xf
		p = p.get_parent() as Node3D
	return xf


## The wheel turns two full turns, the rune lights, spray at the gate.
func _turn_sluice(instant: bool) -> void:
	var w := find_child("Wheel", true, false) as Node3D
	for g in _glyphs("SSluiceRune"):
		_light_glyph(g)
	var l := OmniLight3D.new()
	l.name = "SluiceLight"
	l.light_color = TIDE_LIGHT
	l.light_energy = 0.9
	l.omni_range = 4.5
	l.position = Vector3(0, 1.2, 0.8)
	add_child(l)
	if instant:
		if w != null:
			w.rotation.z = -TAU * 2.0
		return
	if w != null:
		create_tween().tween_property(w, "rotation:z", -TAU * 2.0, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	Sfx.play("lever", global_position, 0.0, 0.0)
	Sfx.play("gate", global_position, -6.0)
	Vfx.sparks(self, global_position + Vector3(0, 0.4, 1.0), Color(0.7, 0.95, 1.0), 40, 4.0, 1.0)
	Vfx.ring(self, global_position + Vector3(0, 0.2, 0), 5.0, Color(0.4, 0.9, 1.0), 0.8)


# ----------------------------------------------------------------- FP-11c the Ember Waste's forge valve
## Valve (ENV_Waste_Valve): the hand-wheel lies flat on the spindle top (VALVE_HUB metres up). rig_valve
## gathers the wheel's rim, spokes, hub and the spindle under a pivot "Wheel" so it can spin about Y. Call
## before `m` enters the tree.
const VALVE_HUB := 1.92
const VALVE_TURN := TAU * 3.0
const VALVE_HOT := Color(1.0, 0.62, 0.18)
const VALVE_COLD := Color(0.16, 0.13, 0.11)


static func rig_valve(m: Node3D) -> void:
	if m == null or m.get_node_or_null("Wheel") != null:
		return
	var pivot := Node3D.new()
	pivot.name = "Wheel"
	pivot.position = Vector3(0, VALVE_HUB, 0)
	var parts: Array[Node] = []
	for pre in ["WValveWheel", "WValveSpindle"]:
		parts.append_array(m.find_children(pre + "*", "MeshInstance3D", true, false))
	m.add_child(pivot)
	for n in parts:
		var mi := n as Node3D
		var xf := _model_xf(m, mi)
		mi.owner = null  # the glTF scene owns its meshes; the pivot is ours
		mi.get_parent().remove_child(mi)
		pivot.add_child(mi)
		mi.transform = pivot.transform.affine_inverse() * xf


## The pressure glass of an open valve burns hot (a small glow light); closed, it goes cold and dark.
func prepare_valve() -> void:
	var l := OmniLight3D.new()
	l.name = "PressureLight"
	l.light_color = VALVE_HOT
	l.light_energy = 0.8
	l.omni_range = 3.0
	l.position = Vector3(0, 1.1, 0.6)
	add_child(l)
	var tw := l.create_tween().set_loops()
	tw.tween_property(l, "light_energy", 0.45, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(l, "light_energy", 0.9, 0.45).set_trans(Tween.TRANS_SINE)


## True while the valve's pressure glass still glows (open valve).
func valve_hot() -> bool:
	return get_node_or_null("PressureLight") != null


## The wheel spins three turns, steam bursts from the standpipe, the pressure glass goes cold.
func _close_valve(instant: bool) -> void:
	var w := find_child("Wheel", true, false) as Node3D
	var pl := get_node_or_null("PressureLight")
	if pl != null:
		remove_child(pl)
		pl.queue_free()
	var m := get_node_or_null("Model")
	if m != null:
		var cold := Vfx.mat(VALVE_COLD, false)
		for g in m.find_children("WValveGlass*", "MeshInstance3D", true, false):
			(g as MeshInstance3D).material_override = cold
	if instant:
		if w != null:
			w.rotation.y = VALVE_TURN
		return
	if w != null:
		create_tween().tween_property(w, "rotation:y", VALVE_TURN, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	Sfx.play("lever", global_position, 0.0, 0.0)
	Sfx.play("gate", global_position, -6.0)
	Vfx.sparks(self, global_position + Vector3(0, 1.8, 0), Color(0.85, 0.82, 0.78), 50, 3.5, 1.4)
	Vfx.sparks(self, global_position + Vector3(0, 1.1, 0.4), Color(1.0, 0.6, 0.2), 20, 3.0, 0.6)
	Vfx.ring(self, global_position + Vector3(0, 0.2, 0), 6.0, Color(1.0, 0.7, 0.4), 0.8)


# ----------------------------------------------------------------- FP-12c the City of Echoes' switches
## Clockwork (ENV_Echo_Clock_Gears): three meshed bronze wheels on arbors running front to back (+Z), stopped
## at the moment the fragment fell. rig_clock gathers each wheel's rim, spokes and hub under a pivot
## "Wheel<k>" on its arbor, and the pendulum's rod and bob under "Pendulum" at its hanger. Restarted, the
## wheels turn for good (each at its own rate, meshed wheels in turn against each other) and the pendulum swings.
## CLOCK_WHEELS: [centre (model space), turns per second (sign = direction)].
const CLOCK_WHEELS := [[Vector3(-0.7, 1.55, 0.05), 0.08], [Vector3(0.62, 1.35, -0.07), -0.12],
	[Vector3(0.75, 2.27, 0.05), 0.192]]
const CLOCK_HANGER := Vector3(0.75, 2.55, 0.32)
const CLOCK_SWING := 0.26
const CLOCK_STILL := Color(0.62, 0.45, 1.0)
const CLOCK_RUN := Color(1.0, 0.78, 0.5)


static func rig_clock(m: Node3D) -> void:
	if m == null or m.get_node_or_null("Wheel0") != null:
		return
	var pivots: Array[Node3D] = []
	for k in CLOCK_WHEELS.size():
		var p := Node3D.new()
		p.name = "Wheel%d" % k
		p.position = CLOCK_WHEELS[k][0]
		pivots.append(p)
	var pend := Node3D.new()
	pend.name = "Pendulum"
	pend.position = CLOCK_HANGER
	var parts: Array[Node] = m.find_children("EGearWheel*", "MeshInstance3D", true, false)
	var swing: Array[Node] = []
	for pre in ["EGearRod", "EGearBob"]:
		swing.append_array(m.find_children(pre + "*", "MeshInstance3D", true, false))
	for p in pivots:
		m.add_child(p)
	m.add_child(pend)
	for n in parts:
		var mi := n as MeshInstance3D
		var xf := _model_xf(m, mi)
		var c := xf * mi.get_aabb().get_center()
		# the wheel whose rim the part lies within, relative to its size (spokes of the small wheel stay its own)
		var best := 0
		var best_d := INF
		for k in CLOCK_WHEELS.size():
			var d := Vector2(c.x, c.y).distance_to(Vector2(CLOCK_WHEELS[k][0].x, CLOCK_WHEELS[k][0].y))
			if d < best_d:
				best_d = d
				best = k
		_reparent_keep(m, mi, pivots[best], xf)
	for n in swing:
		var mi := n as Node3D
		_reparent_keep(m, mi, pend, _model_xf(m, mi))


## Moves mesh `mi` of model `m` (out of the tree) under `pivot`, keeping its model-space transform `xf`.
static func _reparent_keep(_m: Node3D, mi: Node3D, pivot: Node3D, xf: Transform3D) -> void:
	mi.owner = null  # the glTF scene owns its meshes; the pivot is ours
	mi.get_parent().remove_child(mi)
	pivot.add_child(mi)
	mi.transform = pivot.transform.affine_inverse() * xf


## A stopped clock: a dim violet glow of stilled time behind the wheels.
func prepare_clock() -> void:
	var l := OmniLight3D.new()
	l.name = "ClockLight"
	l.light_color = CLOCK_STILL
	l.light_energy = 0.5
	l.omni_range = 4.0
	l.position = Vector3(0, 1.8, 0.9)
	add_child(l)


## True once the clockwork has been restarted (its glow turns warm).
func clock_running() -> bool:
	var l := get_node_or_null("ClockLight") as OmniLight3D
	return l != null and l.light_color == CLOCK_RUN


## The wheels start to turn (and keep turning), the pendulum swings, the violet glow warms to brass.
func _restart_clock(instant: bool) -> void:
	var l := get_node_or_null("ClockLight") as OmniLight3D
	if l != null:
		l.light_color = CLOCK_RUN
		l.light_energy = 0.8
	for k in CLOCK_WHEELS.size():
		var w := find_child("Wheel%d" % k, true, false) as Node3D
		if w == null:
			continue
		var rate: float = CLOCK_WHEELS[k][1]
		var tw := w.create_tween().set_loops()
		tw.tween_property(w, "rotation:z", TAU * signf(rate), 1.0 / absf(rate)).as_relative()
	var pend := find_child("Pendulum", true, false) as Node3D
	if pend != null:
		pend.rotation.z = CLOCK_SWING * 0.5
		var tw2 := pend.create_tween().set_loops()
		tw2.tween_property(pend, "rotation:z", -CLOCK_SWING, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw2.tween_property(pend, "rotation:z", CLOCK_SWING, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if instant:
		return
	Sfx.play("lever", global_position, 0.0, 0.0)
	Sfx.play("bell", global_position, -8.0)
	Vfx.sparks(self, global_position + Vector3(0, 1.8, 0.4), Color(1.0, 0.8, 0.5), 30, 3.0, 0.8)
	Vfx.ring(self, global_position + Vector3(0, 0.2, 0), 6.0, Color(0.8, 0.75, 1.0), 0.9)


## Mirror (ENV_Echo_Mirror): the arch-topped frame, its backing and its glass turn on the pivot between the
## posts (MIRROR_PIVOT, about X). rig_mirror gathers them under "Glass". Unturned, the mirror leans forward and
## stares at the floor (MIRROR_TILT); turned, it swings upright and throws a beam of lamplight ahead (+Z,
## MIRROR_BEAM metres) – the mirror locks of FP-12f wait on its flag.
const MIRROR_PIVOT := Vector3(0, 1.75, 0)
const MIRROR_TILT := 0.42
const MIRROR_BEAM := 7.0
const MIRROR_LIGHT := Color(1.0, 0.88, 0.66)


static func rig_mirror(m: Node3D) -> void:
	if m == null or m.get_node_or_null("Glass") != null:
		return
	var pivot := Node3D.new()
	pivot.name = "Glass"
	pivot.position = MIRROR_PIVOT
	var parts: Array[Node] = []
	for pre in ["EMirFrame", "EMirBack", "EMirShard", "EMirCrack"]:
		parts.append_array(m.find_children(pre + "*", "MeshInstance3D", true, false))
	m.add_child(pivot)
	for n in parts:
		var mi := n as Node3D
		_reparent_keep(m, mi, pivot, _model_xf(m, mi))


func prepare_mirror() -> void:
	var g := find_child("Glass", true, false) as Node3D
	if g != null:
		g.rotation.x = MIRROR_TILT


## True once the mirror has been turned to the light (its beam is out).
func mirror_lit() -> bool:
	return get_node_or_null("Beam") != null


## The glass swings upright, a beam of lamplight runs out ahead of it, the crack at its heart flares.
func _turn_mirror(instant: bool) -> void:
	var g := find_child("Glass", true, false) as Node3D
	var beam := MeshInstance3D.new()
	beam.name = "Beam"
	var bm := BoxMesh.new()
	bm.size = Vector3(0.28, 0.28, MIRROR_BEAM)
	beam.mesh = bm
	beam.material_override = Vfx.mat(Color(MIRROR_LIGHT, 0.35))
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position = Vector3(0, 1.6, 0.2 + MIRROR_BEAM * 0.5)
	add_child(beam)
	var l := OmniLight3D.new()
	l.name = "MirrorLight"
	l.light_color = MIRROR_LIGHT
	l.light_energy = 1.2
	l.omni_range = 5.0
	l.position = Vector3(0, 1.6, 1.0)
	add_child(l)
	if instant:
		if g != null:
			g.rotation.x = 0.0
		return
	if g != null:
		create_tween().tween_property(g, "rotation:x", 0.0, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	beam.scale = Vector3(1, 1, 0.02)
	beam.position.z = 0.2
	var tw := create_tween().set_parallel(true)
	tw.tween_property(beam, "scale:z", 1.0, 0.6).set_delay(0.8)
	tw.tween_property(beam, "position:z", 0.2 + MIRROR_BEAM * 0.5, 0.6).set_delay(0.8)
	Sfx.play("lever", global_position, -2.0, 0.0)
	Sfx.play("waypoint", global_position, -4.0)
	Vfx.sparks(self, global_position + Vector3(0.2, 1.6, 0.3), MIRROR_LIGHT, 30, 3.0, 0.8)


## Street lamp (ENV_Echo_Street_Lamp): its glass hangs dark until a lamplighter's flame is put to it; lit, it
## burns warm (AreaBase.ECHO_LAMP_WARM) with a gentle flicker.
const LAMP_GLASS := Vector3(0.62, 3.19, 0.0)
const LAMP_DARK := Color(0.12, 0.11, 0.14)


func prepare_lamp() -> void:
	var dark := Vfx.mat(LAMP_DARK, false)
	var m := get_node_or_null("Model")
	if m != null:
		for g in m.find_children("ELampGlass*", "MeshInstance3D", true, false):
			(g as MeshInstance3D).material_override = dark


## True once the lamp burns.
func lamp_lit() -> bool:
	return get_node_or_null("LampLight") != null


func _light_lamp(instant: bool) -> void:
	var warm := Vfx.mat(AreaBase.ECHO_LAMP_WARM, false)
	var m := get_node_or_null("Model")
	if m != null:
		for g in m.find_children("ELampGlass*", "MeshInstance3D", true, false):
			(g as MeshInstance3D).material_override = warm
	var l := OmniLight3D.new()
	l.name = "LampLight"
	l.light_color = AreaBase.ECHO_LAMP_WARM
	l.light_energy = 2.4
	l.omni_range = 10.0
	l.position = LAMP_GLASS
	add_child(l)
	var tw := l.create_tween().set_loops()
	tw.tween_property(l, "light_energy", 2.0, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(l, "light_energy", 2.5, 0.8).set_trans(Tween.TRANS_SINE)
	if instant:
		return
	Sfx.play("beacon", global_position, -4.0)
	Vfx.sparks(self, global_position + LAMP_GLASS, AreaBase.ECHO_LAMP_WARM, 30, 3.0, 0.9)
	Vfx.ring(self, global_position + Vector3(0, 0.2, 0), 8.0, AreaBase.ECHO_LAMP_WARM, 1.0)


# ----------------------------------------------------------------- FP-13c the Rift's anchor
## Wayfinder anchor (ENV_Rift_Anchor): four chains run from stakes in the ground up to the cage posts, one mesh per
## link (RAnChain*). Unmoored, the chains hang slack (each link sags by ANCHOR_SAG × sin(π·t), t = its place
## along the chain from stake to post) and the lodestone in the cage is dark, a faint magenta flicker of the void
## round it. Driven, the links draw taut, the lodestone (RAnStone*) burns ice-blue and a steady blue light comes up.
const ANCHOR_SAG := 0.55
const ANCHOR_LOW := 0.43
const ANCHOR_HIGH := 2.14
const ANCHOR_DARK := Color(0.06, 0.07, 0.12)
const ANCHOR_LIGHT_Y := 1.9


func _anchor_links() -> Array[Node]:
	var m := get_node_or_null("Model")
	if m == null:
		return []
	return m.find_children("RAnChain*", "MeshInstance3D", true, false)


## The sag of a link whose centre is at height `y` (model space).
static func anchor_sag(y: float) -> float:
	var t := clampf((y - ANCHOR_LOW) / (ANCHOR_HIGH - ANCHOR_LOW), 0.0, 1.0)
	return ANCHOR_SAG * sin(PI * t)


func prepare_anchor() -> void:
	for n in _anchor_links():
		var mi := n as MeshInstance3D
		mi.position.y = -anchor_sag(mi.get_aabb().get_center().y)
	var m := get_node_or_null("Model")
	if m != null:
		var dark := Vfx.mat(ANCHOR_DARK, false)
		for g in m.find_children("RAnStone*", "MeshInstance3D", true, false):
			(g as MeshInstance3D).material_override = dark
	var l := OmniLight3D.new()
	l.name = "AnchorLight"
	l.light_color = AreaBase.RIFT_MAGENTA
	l.light_energy = 0.35
	l.omni_range = 4.0
	l.position = Vector3(0, ANCHOR_LIGHT_Y, 0)
	add_child(l)
	var tw := l.create_tween().set_loops()
	tw.tween_property(l, "light_energy", 0.15, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(l, "light_energy", 0.4, 0.9).set_trans(Tween.TRANS_SINE)


## True once the anchor has been driven (its light burns blue).
func anchor_driven() -> bool:
	var l := get_node_or_null("AnchorLight") as OmniLight3D
	return l != null and l.light_color == AreaBase.RIFT_BLUE


## The chains draw taut, the lodestone lights ice-blue, the void's flicker gives way to a steady blue light.
func _drive_anchor(instant: bool) -> void:
	var m := get_node_or_null("Model")
	if m != null:
		var blue := Vfx.mat(AreaBase.RIFT_BLUE, false)
		for g in m.find_children("RAnStone*", "MeshInstance3D", true, false):
			(g as MeshInstance3D).material_override = blue
	var old := get_node_or_null("AnchorLight") as OmniLight3D
	if old != null:
		old.name = "AnchorLightOld"
		old.queue_free()
	var l := OmniLight3D.new()
	l.name = "AnchorLight"
	l.light_color = AreaBase.RIFT_BLUE
	l.light_energy = 1.6
	l.omni_range = 7.0
	l.position = Vector3(0, ANCHOR_LIGHT_Y, 0)
	add_child(l)
	var links := _anchor_links()
	if instant:
		for n in links:
			(n as Node3D).position.y = 0.0
		return
	var tw := create_tween().set_parallel(true)
	for n in links:
		tw.tween_property(n, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play("lever", global_position, 0.0, 0.0)
	Sfx.play("gate", global_position, -6.0)
	Vfx.sparks(self, global_position + Vector3(0, ANCHOR_LIGHT_Y, 0), AreaBase.RIFT_BLUE, 34, 3.0, 0.9)
	Vfx.ring(self, global_position + Vector3(0, 0.2, 0), 7.0, AreaBase.RIFT_BLUE, 1.0)


# ----------------------------------------------------------------- FP-14c the Hearthbound's vein clamp
## Vein clamp (ENV_Heart_Vein_Clamp): a vein arches out of the ground through a gilt clamp ring with a screw wheel on
## top. rig_clamp gathers the screw, the wheel and its spokes (HVCScrew, HVCWheel, HVCSpoke*) under a pivot "Screw"
## on the screw's axis, and each jaw (HVCJaw*) under its own pivot. Open, the screw stands CLAMP_LIFT metres proud,
## the jaws gape CLAMP_GAPE metres, the vein's crest (HVCVeinGlow) burns and an ember light beats over it. Clamped,
## the wheel turns CLAMP_TURNS turns down onto the ring, the jaws bite, the crest goes dark and a pale gilt light
## comes up.
const CLAMP_LIFT := 0.32
const CLAMP_GAPE := 0.14
const CLAMP_TURNS := 2.0
const CLAMP_DARK := Color(0.14, 0.06, 0.05)
const CLAMP_LIGHT_Y := 1.6


static func rig_clamp(m: Node3D) -> void:
	if m == null or m.get_node_or_null("Screw") != null:
		return
	var pivot := Node3D.new()
	pivot.name = "Screw"
	var parts: Array[Node] = []
	for pre in ["HVCScrew", "HVCWheel", "HVCSpoke"]:
		parts.append_array(m.find_children(pre + "*", "MeshInstance3D", true, false))
	var jaws := m.find_children("HVCJaw*", "MeshInstance3D", true, false)
	m.add_child(pivot)
	for n in parts:
		_repivot(m, n as Node3D, pivot)
	for k in jaws.size():
		var jp := Node3D.new()
		jp.name = "Jaw%d" % k
		m.add_child(jp)
		var mi := jaws[k] as MeshInstance3D
		var side := signf((_model_xf(m, mi) * mi.get_aabb().get_center()).z)
		jp.set_meta("side", side if side != 0.0 else 1.0)
		_repivot(m, mi, jp)


static func _repivot(m: Node3D, mi: Node3D, pivot: Node3D) -> void:
	var xf := _model_xf(m, mi)
	mi.owner = null  # the glTF scene owns its meshes; the pivot is ours
	mi.get_parent().remove_child(mi)
	pivot.add_child(mi)
	mi.transform = pivot.transform.affine_inverse() * xf


func _clamp_jaws() -> Array[Node3D]:
	var out: Array[Node3D] = []
	var m := get_node_or_null("Model")
	if m == null:
		return out
	for c in m.get_children():
		if c is Node3D and str(c.name).begins_with("Jaw"):
			out.append(c as Node3D)
	return out


func prepare_clamp() -> void:
	var m := get_node_or_null("Model")
	var sc := m.get_node_or_null("Screw") as Node3D if m != null else null
	if sc != null:
		sc.position.y = CLAMP_LIFT
	for j in _clamp_jaws():
		j.position.z = float(j.get_meta("side", 1.0)) * CLAMP_GAPE
	var l := OmniLight3D.new()
	l.name = "ClampLight"
	l.light_color = AreaBase.HEART_GLOW
	l.light_energy = 0.7
	l.omni_range = 4.5
	l.position = Vector3(0, CLAMP_LIGHT_Y, 0)
	add_child(l)
	var tw := l.create_tween().set_loops()  # the vein beats under the open clamp
	tw.tween_property(l, "light_energy", 1.2, 0.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(l, "light_energy", 0.5, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.6)


## True once the clamp has been screwed shut (its light turns gilt).
func clamp_shut() -> bool:
	var l := get_node_or_null("ClampLight") as OmniLight3D
	return l != null and l.light_color == AreaBase.HEART_GILT


## The wheel turns down onto the ring, the jaws bite, the vein's crest goes dark; a steady gilt light.
func _shut_clamp(instant: bool) -> void:
	var m := get_node_or_null("Model")
	if m != null:
		var dark := Vfx.mat(CLAMP_DARK, false)
		for g in m.find_children("HVCVeinGlow*", "MeshInstance3D", true, false):
			(g as MeshInstance3D).material_override = dark
	var old := get_node_or_null("ClampLight") as OmniLight3D
	if old != null:
		old.name = "ClampLightOld"
		old.queue_free()
	var l := OmniLight3D.new()
	l.name = "ClampLight"
	l.light_color = AreaBase.HEART_GILT
	l.light_energy = 0.9
	l.omni_range = 5.0
	l.position = Vector3(0, CLAMP_LIGHT_Y + 0.6, 0)
	add_child(l)
	var sc := m.get_node_or_null("Screw") as Node3D if m != null else null
	var jaws := _clamp_jaws()
	if instant:
		if sc != null:
			sc.position.y = 0.0
			sc.rotation.y = TAU * CLAMP_TURNS
		for j in jaws:
			j.position.z = 0.0
		return
	var tw := create_tween().set_parallel(true)
	if sc != null:
		tw.tween_property(sc, "position:y", 0.0, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(sc, "rotation:y", TAU * CLAMP_TURNS, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	for j in jaws:
		tw.tween_property(j, "position:z", 0.0, 0.35).set_delay(1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	Sfx.play("lever", global_position, 0.0, 0.0)
	Sfx.play("gate", global_position, -6.0)
	Vfx.sparks(self, global_position + Vector3(0, 1.4, 0), AreaBase.HEART_GILT, 30, 3.0, 0.9)
	Vfx.sparks(self, global_position + Vector3(0, 0.6, 0), AreaBase.HEART_GLOW, 20, 2.0, 0.6)
	Vfx.ring(self, global_position + Vector3(0, 0.2, 0), 7.0, AreaBase.HEART_GILT, 1.0)


## Rune obelisk (ENV_Sunk_Obelisk): the glyph columns start dark (hidden: plain stone).
func prepare_runes() -> void:
	for g in _glyphs("SObRune"):
		g.visible = false


## The glyphs wake from the bottom up and a cold light rises round the obelisk.
func _wake_runes(instant: bool) -> void:
	var glyphs := _glyphs("SObRune")
	var l := OmniLight3D.new()
	l.name = "RuneLight"
	l.light_color = TIDE_LIGHT
	l.light_energy = 1.6 if instant else 0.0
	l.omni_range = 7.0
	l.position = Vector3(0, 2.6, 0.6)
	add_child(l)
	if instant:
		for g in glyphs:
			_light_glyph(g)
		return
	var tw := create_tween()
	for g in glyphs:
		tw.tween_callback(_light_glyph.bind(g))
		tw.tween_interval(0.18)
	create_tween().tween_property(l, "light_energy", 1.6, 1.2).set_trans(Tween.TRANS_SINE)
	Sfx.play("waypoint", global_position, 0.0)
	Vfx.pillar(self, global_position, 4.6, Color(0.3, 0.95, 0.9), 0.9)
	Vfx.ring(self, global_position + Vector3(0, 0.2, 0), 4.0, Color(0.3, 0.95, 0.9), 0.8)


func _light_beacon(instant: bool) -> void:
	var fire := find_child("Fire", true, false) as Node3D
	if fire != null:
		fire.visible = true
		if not instant:
			fire.scale = Vector3.ONE * 0.1
			create_tween().tween_property(fire, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK)
	var l := OmniLight3D.new()
	l.name = "BeaconLight"
	l.light_color = Color(1.0, 0.55, 0.2)
	l.light_energy = 3.0
	l.omni_range = 12.0
	l.position.y = 3.0
	add_child(l)
	var tw := l.create_tween().set_loops()
	tw.tween_property(l, "light_energy", 2.4, 0.2)
	tw.tween_property(l, "light_energy", 3.1, 0.27)
	if not instant:
		Sfx.play("beacon", global_position)
		Vfx.sparks(self, global_position + Vector3(0, 2.8, 0), Color(1.0, 0.6, 0.2), 40, 4.0, 1.2)


# ----------------------------------------------------------------- VS-01s waypoints
## Marks this area's waypoint as discovered (lights the runes). Returns true when it was new.
func discover() -> bool:
	if kind != "waypoint":
		return false
	var fresh := GameState.discover_waypoint(target_area)
	show_discovered(not fresh)
	if fresh:
		EventBus.message.emit("Waypoint discovered", Color(0.6, 0.85, 1.0))
		Sfx.play("waypoint", global_position)
		Vfx.ring(self, global_position + Vector3(0, 0.3, 0), 3.5, Color(0.4, 0.7, 1.0), 0.8)
		SaveManager.save_game()
	return fresh


func show_discovered(instant: bool) -> void:
	var runes := find_child("Runes", true, false) as Node3D
	if runes != null:
		runes.visible = true
	if get_node_or_null("WaypointLight") == null:
		var l := OmniLight3D.new()
		l.name = "WaypointLight"
		l.light_color = Color(0.45, 0.7, 1.0)
		l.light_energy = 0.4 if not instant else 1.6
		l.omni_range = 7.0
		l.position.y = 2.0
		add_child(l)
		if not instant:
			create_tween().tween_property(l, "light_energy", 1.6, 0.8)


## Invisible trigger that reports "reach" objectives once the player walks in.
static func reach_trigger(parent: Node, pos: Vector3, id: String, r: float = 4.0) -> Area3D:
	return player_trigger(parent, pos, r, func(): QuestManager.notify_reach(id))


## Invisible sphere that calls `on_enter` when the player walks in (waypoints, events, reach goals).
static func player_trigger(parent: Node, pos: Vector3, r: float, on_enter: Callable) -> Area3D:
	var a := Area3D.new()
	a.collision_layer = 0
	a.collision_mask = 1 << 1
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = r
	cs.shape = sp
	a.add_child(cs)
	parent.add_child(a)
	a.global_position = pos
	a.body_entered.connect(func(b: Node3D):
		if b.is_in_group("player"):
			on_enter.call())
	return a
