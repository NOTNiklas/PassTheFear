extends Node
## Ports a code-built area into an authored layout scene (VS-01a).
##   .tools/godot --headless --path . res://tools/layout/port_area.tscn -- <area_id> [out_scene]
## (a scene, not `-s`, so the autoloads exist)
## It loads the area as it is today, lets AreaBase build it, then reads what was built (props, floors,
## lights, ground, bounds, interactables, spawn points, look) and writes the same content as layout
## markers under a "Layout" node. Encounters and bosses cannot be read back from spawned enemies; an
## area script may declare them in PORT_ENCOUNTERS / PORT_BOSS (see crucible.gd before VS-01a).
## The area script keeps its id and any behaviour; its build()/populate() content must be removed by
## hand after the port, or the area is built twice. documentation/architecture/AREA_LAYOUT.md

const ENV_PREFIX := "res://assets/environment/ENV_"
const TEST_SLOT := 95


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("usage: -- <area_id> [out_scene]")
		get_tree().quit(2)
		return
	var area_id: String = args[0]
	var scene_path: String = SceneRouter.AREAS[area_id]["scene"]
	var out_path: String = args[1] if args.size() > 1 else scene_path
	GameState.save_slot = TEST_SLOT
	GameState.new_character("warrior", "Porter")
	for a in SceneRouter.AREAS:
		if not GameState.unlocked_areas.has(a):
			GameState.unlocked_areas.append(a)  # capture every conditional portal
	var area: AreaBase = (load(scene_path) as PackedScene).instantiate()
	get_tree().root.add_child(area)
	var extra: Dictionary = area.get_script().get_script_constant_map()
	var lay := _capture(area, extra)
	# the new scene: same root name and script, plus the layout
	var out := Node3D.new()
	out.name = area.name
	out.set_script(area.get_script())
	out.add_child(lay)
	_own(out, out)
	var ps := PackedScene.new()
	var err := ps.pack(out)
	if err == OK:
		err = ResourceSaver.save(ps, out_path)
	print("PORT %s → %s: %s (%d markers)" % [area_id, out_path, error_string(err), lay.markers().size()])
	for f in ["user://saves/slot_%d.json" % TEST_SLOT, "user://saves/slot_%d.json.bak" % TEST_SLOT]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	get_tree().quit(0 if err == OK else 1)


func _own(n: Node, owner_node: Node) -> void:
	for c in n.get_children():
		c.owner = owner_node
		_own(c, owner_node)


func _group(lay: Node3D, group_name: String) -> Node3D:
	var g := lay.get_node_or_null(group_name) as Node3D
	if g == null:
		g = Node3D.new()
		g.name = group_name
		lay.add_child(g)
	return g


func _env_name(n: Node) -> String:
	var path := n.scene_file_path
	if path.begins_with(ENV_PREFIX):
		return path.trim_prefix(ENV_PREFIX).trim_suffix(".glb")
	return ""


func _capture(area: AreaBase, extra: Dictionary) -> AreaLayout:
	var lay := AreaLayout.new()
	lay.name = "Layout"
	lay.background_color = area.env.background_color
	lay.fog_color = area.env.fog_light_color
	lay.fog_density = area.env.fog_density
	lay.ambient_color = area.env.ambient_light_color
	lay.ambient_energy = area.env.ambient_light_energy
	lay.sun_color = area.sun.light_color
	lay.sun_energy = area.sun.light_energy
	var tiles: Dictionary = {}  # tile name -> {Vector2i: true}
	var bound_bodies: Array = []
	var counts := {}
	for c in area.props.get_children():
		if c is Interactable:
			_point(lay, c as Interactable)
		elif c is OmniLight3D:
			var l := LayoutLight.new()
			l.energy = (c as OmniLight3D).light_energy
			l.light_range = (c as OmniLight3D).omni_range
			_group(lay, "Lights").add_child(l)
			l.position = c.position
			l.name = "Light%d" % _group(lay, "Lights").get_child_count()
		elif c is StaticBody3D:
			if (c as StaticBody3D).collision_layer & (1 << 6):
				var cs := c.get_child(0) as CollisionShape3D
				var bs := cs.shape as BoxShape3D
				lay.ground_size = Vector2(bs.size.x, bs.size.z)
				lay.ground_center = cs.position + Vector3(0, 0.5, 0)
			else:
				bound_bodies.append(c)
		elif _env_name(c) != "":
			var cell := Vector2i(roundi(c.position.x / 4.0), roundi(c.position.z / 4.0))
			var t := _env_name(c)
			if not tiles.has(t):
				tiles[t] = {}
			tiles[t][cell] = true
		elif c.get_child_count() > 0 and _env_name(c.get_child(0)) != "":
			var p := _prop(c as Node3D)
			var grp := "Walls" if p.env_name.begins_with("Wall") else "Props"
			_group(lay, grp).add_child(p)
			counts[p.env_name] = int(counts.get(p.env_name, 0)) + 1
			p.name = "%s%d" % [p.env_name, counts[p.env_name]]
		else:
			printerr("PORT: unknown node ", c.name, " ", c.get_class())
	if bound_bodies.size() == 4:
		var xs: Array = []
		var zs: Array = []
		for b in bound_bodies:
			xs.append(b.position.x)
			zs.append(b.position.z)
		var r := Rect2(xs.min() + 0.5, zs.min() + 0.5, 0, 0)
		r.end = Vector2(xs.max() - 0.5, zs.max() - 0.5)
		lay.bounds = r
	for t in tiles:
		for rect in _merge(tiles[t].keys()):
			var f := LayoutFloor.new()
			f.tile = t
			f.from_cell = rect[0]
			f.to_cell = rect[1]
			_group(lay, "Floors").add_child(f)
			f.name = "%s_%d" % [t, _group(lay, "Floors").get_child_count()]
	for sp in area.spawns:
		var pt := LayoutPoint.new()
		pt.kind = LayoutPoint.Kind.SPAWN
		pt.spawn_name = sp
		_group(lay, "Spawns").add_child(pt)
		pt.position = area.spawns[sp]
		pt.name = "Spawn_" + sp
	for enc in extra.get("PORT_ENCOUNTERS", []):
		var e := LayoutEncounter.new()
		e.encounter_id = enc["id"]
		var ids: Array[String] = []
		for id in enc["enemies"]:
			ids.append(str(id))
		e.enemies = ids
		e.count = int(enc["count"])
		e.rarity = int(enc["rarity"])
		_group(lay, "Encounters").add_child(e)
		e.position = enc["at"]
		e.name = "Encounter_" + str(enc["id"])
	if extra.has("PORT_BOSS"):
		var bd: Dictionary = extra["PORT_BOSS"]
		var b := LayoutBoss.new()
		b.enemy_id = bd["id"]
		b.seal_point = bd["seal_at"]
		b.seal_width = bd["seal_width"]
		b.return_point = bd["return_at"]
		b.return_target = bd["return_target"]
		b.return_spawn = bd["return_spawn"]
		b.return_label = bd["return_label"]
		_group(lay, "Encounters").add_child(b)
		b.position = bd["at"]
		b.rotation.y = float(bd.get("facing", 0.0))
		b.name = "Boss_" + str(bd["id"])
	return lay


func _prop(holder: Node3D) -> LayoutProp:
	var p := LayoutProp.new()
	var m := holder.get_child(0) as Node3D
	p.env_name = _env_name(m)
	p.model_scale = m.scale.x
	p.position = holder.position
	p.rotation.y = holder.rotation.y
	p.occluder = holder.is_in_group("occluder")
	for c in holder.get_children():
		if c is StaticBody3D:
			var cs := c.get_child(0) as CollisionShape3D
			if cs.shape is BoxShape3D:
				p.collider = LayoutProp.Collider.BOX
				p.box_size = (cs.shape as BoxShape3D).size / p.model_scale
				if not is_equal_approx(cs.position.y, (cs.shape as BoxShape3D).size.y * 0.5):
					p.box_y = cs.position.y
			elif cs.shape is CylinderShape3D:
				p.collider = LayoutProp.Collider.CYLINDER
				p.radius = (cs.shape as CylinderShape3D).radius / p.model_scale
				p.height = (cs.shape as CylinderShape3D).height / p.model_scale
	return p


func _point(lay: AreaLayout, it: Interactable) -> void:
	var pt := LayoutPoint.new()
	match it.kind:
		"portal":
			pt.kind = LayoutPoint.Kind.PORTAL
			pt.target_area = it.target_area
			pt.target_spawn = it.target_spawn
			pt.label = it.prompt_text
			# a portal into an area that is locked at the start of the game was conditional
			if not ["hub", "forest", "crucible"].has(it.target_area):
				pt.requires_unlock = it.target_area
		"chest":
			pt.kind = LayoutPoint.Kind.CHEST
		"shrine":
			pt.kind = LayoutPoint.Kind.SHRINE
		"stash":
			pt.kind = LayoutPoint.Kind.STASH
		"trader":
			pt.kind = LayoutPoint.Kind.TRADER
		"smithy":
			pt.kind = LayoutPoint.Kind.SMITHY
	_group(lay, "Points").add_child(pt)
	pt.position = it.position
	pt.rotation.y = it.rotation.y
	pt.name = "%s_%d" % [it.kind.capitalize(), _group(lay, "Points").get_child_count()]


## Greedy merge of tile cells into rectangles: [[from, to], ...].
func _merge(cells: Array) -> Array:
	var left := {}
	for c in cells:
		left[c] = true
	var out: Array = []
	var sorted := cells.duplicate()
	sorted.sort_custom(func(a: Vector2i, b: Vector2i): return a.y < b.y or (a.y == b.y and a.x < b.x))
	for c in sorted:
		if not left.has(c):
			continue
		var x1: int = c.x
		while left.has(Vector2i(x1 + 1, c.y)):
			x1 += 1
		var z1: int = c.y
		while true:
			var row_ok := true
			for x in range(c.x, x1 + 1):
				if not left.has(Vector2i(x, z1 + 1)):
					row_ok = false
					break
			if not row_ok:
				break
			z1 += 1
		for x in range(c.x, x1 + 1):
			for z in range(c.y, z1 + 1):
				left.erase(Vector2i(x, z))
		out.append([c, Vector2i(x1, z1)])
	return out
