class_name LayoutComposer
extends RefCounted
## VS-01c: builds an authored area layout (AreaLayout + layout markers) from code, for areas too big to
## place by hand: the Ashmark region (camp, fields, mines, ramparts, keep). An area's composition is a
## script in tools/layout/areas/<area_id>.gd with `static func compose(c: LayoutComposer)`; the runner
## writes the area scene:
##   .tools/godot --headless --path . res://tools/layout/compose.tscn -- <area_id> [--fresh]
##
## What the composer writes lives under "Layout/Composed" and is replaced on every run. Markers placed by
## hand in the editor anywhere else under "Layout" (e.g. a group "Manual") are kept, so a designer can
## add to a composed area without the next run wiping the additions. --fresh starts from an empty scene.
##
## Helpers (positions in metres, angles in degrees, all randomness from one seeded RNG so a run is
## reproducible):
##   prop / kit       one model (kit pieces get their KitCatalog collider and camera fade)
##   line / ring      models along a line or a circle arc; chain_ring() for palisade-like walls
##   scatter          random models in a rectangle or ring, keeping out of occupied ground
##   point / spawn / npc / light / ground / door / marker   the other layout markers
##   at()             a point relative to a placed building (offsets given in the building's frame)
## documentation/architecture/AREA_LAYOUT.md "Layout composer"

const ENV := "res://assets/environment/ENV_%s.glb"

var root: Node3D
var layout: AreaLayout
var composed: Node3D
var group: Node3D
var rng := RandomNumberGenerator.new()
## Keep-out circles (x, radius, z) registered by solid props; scatter() avoids them.
var occupied: Array[Vector3] = []
var _names: Dictionary = {}
var _sizes: Dictionary = {}  # env name -> AABB of the model (cached)


## `scene_root` is the area root (the scene's top node with the area script); its "Layout" child is
## reused or created, and "Layout/Composed" is cleared.
func _init(scene_root: Node3D, rng_seed: int = 1) -> void:
	root = scene_root
	rng.seed = rng_seed
	layout = root.get_node_or_null("Layout") as AreaLayout
	if layout == null:
		layout = AreaLayout.new()
		layout.name = "Layout"
		root.add_child(layout)
	var old := layout.get_node_or_null("Composed")
	if old != null:
		layout.remove_child(old)
		old.free()
	composed = Node3D.new()
	composed.name = "Composed"
	layout.add_child(composed)
	group = composed


# ----------------------------------------------------------------- structure
## Sets AreaLayout exports by name (look, ground size, bounds).
func look(values: Dictionary) -> void:
	for k: String in values:
		layout.set(k, values[k])


## Starts (or continues) a named group under Composed; later markers go there.
func begin(group_name: String) -> Node3D:
	var g := composed.get_node_or_null(group_name) as Node3D
	if g == null:
		g = Node3D.new()
		g.name = group_name
		composed.add_child(g)
	group = g
	return g


func _add(n: Node3D, base_name: String, pos: Vector3, rot_deg: float) -> void:
	var k: int = _names.get(base_name, 0) + 1
	_names[base_name] = k
	n.name = "%s_%d" % [base_name, k]
	group.add_child(n)
	n.position = pos
	n.rotation.y = deg_to_rad(rot_deg)


## A point given in the frame of a building at `origin` turned by `rot_deg` (the building's own axes:
## +Z is its front). at(smithy_pos, -90, Vector3(0.25, 0, 2.6)) is 2.6 m in front of the smithy anvil.
static func at(origin: Vector3, rot_deg: float, offset: Vector3) -> Vector3:
	return origin + offset.rotated(Vector3.UP, deg_to_rad(rot_deg))


## Yaw in degrees that turns a marker's front (+Z) towards `target` from `from`.
static func face(from: Vector3, target: Vector3) -> float:
	var d := target - from
	return rad_to_deg(atan2(d.x, d.z))


## The model's bounds (cached), used for keep-out radii.
func size_of(env_name: String) -> AABB:
	if _sizes.has(env_name):
		return _sizes[env_name]
	var box := AABB()
	if ResourceLoader.exists(AreaBase.env_path(env_name)):
		var inst := (load(AreaBase.env_path(env_name)) as PackedScene).instantiate() as Node3D
		var first := true
		var stack: Array = [[inst, Transform3D.IDENTITY]]
		while not stack.is_empty():
			var it: Array = stack.pop_back()
			var n: Node = it[0]
			var xf: Transform3D = it[1]
			if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
				var b: AABB = xf * (n as MeshInstance3D).mesh.get_aabb()
				box = b if first else box.merge(b)
				first = false
			for c in n.get_children():
				if c is Node3D:
					stack.append([c, xf * (c as Node3D).transform])
		inst.free()
	_sizes[env_name] = box
	return box


## Keep-out radius of a model (its footprint), scaled.
func footprint(env_name: String, scl: float = 1.0) -> float:
	var b := size_of(env_name)
	var r := 0.0
	for v in [b.position.x, b.end.x, b.position.z, b.end.z]:
		r = maxf(r, absf(float(v)))
	return r * scl


## Marks ground as taken (scatter() keeps out of it).
func occupy(pos: Vector3, radius: float) -> void:
	occupied.append(Vector3(pos.x, radius, pos.z))


func is_free(pos: Vector3, radius: float) -> bool:
	for o in occupied:
		if Vector2(pos.x, pos.z).distance_to(Vector2(o.x, o.z)) < o.y + radius:
			return false
	return true


# ----------------------------------------------------------------- props
## One model. `col`: {} = the kit collider (AUTO) for KitCatalog pieces and none otherwise;
## {"r", "h"} cylinder; {"box": size, "y": centre, "at": Vector2 offset} box; {"none": true} no collider.
## A solid prop occupies its footprint (scale `keep` × the model radius; 0 = do not occupy).
func prop(env_name: String, pos: Vector3, rot_deg: float = 0.0, scl: float = 1.0, col: Dictionary = {},
		keep: float = 0.8) -> LayoutProp:
	var p := LayoutProp.new()
	p.env_name = env_name
	p.model_scale = scl
	_add(p, env_name, pos, rot_deg)
	if col.has("none"):
		p.collider = LayoutProp.Collider.NONE
	elif col.has("r"):
		p.collider = LayoutProp.Collider.CYLINDER
		p.radius = float(col["r"])
		p.height = float(col.get("h", 2.0))
	elif col.has("box"):
		p.collider = LayoutProp.Collider.BOX
		p.box_size = col["box"]
		p.box_y = float(col.get("y", -1.0))
		p.box_offset = col.get("at", Vector2.ZERO)
	elif KitCatalog.has(env_name):
		p.collider = LayoutProp.Collider.AUTO
	if col.get("fade", false):
		p.occluder = true
	var solid := p.collider != LayoutProp.Collider.NONE or footprint(env_name, scl) > 1.5
	if keep > 0.0 and solid:
		occupy(pos, footprint(env_name, scl) * keep)
	return p


## Models along a line from `a` to `b`, one every `step` metres. opts: "jitter" (m, sideways and along),
## "turn" (random yaw ±deg), "rot" (base yaw; default: along the line), "scale" (Vector2 range),
## "skip" (chance 0..1 to leave a gap), "names" (several models picked at random), "col".
func line(env_name: String, a: Vector3, b: Vector3, step: float, opts: Dictionary = {}) -> Array[LayoutProp]:
	var out: Array[LayoutProp] = []
	var dir := b - a
	var n := maxi(1, int(round(dir.length() / step)))
	var base_rot: float = opts.get("rot", rad_to_deg(atan2(dir.x, dir.z)) + 90.0)
	var side := Vector3(-dir.z, 0, dir.x).normalized()
	for i in n + 1:
		if rng.randf() < float(opts.get("skip", 0.0)):
			continue
		var t := float(i) / float(n)
		var j: float = opts.get("jitter", 0.0)
		var p := a.lerp(b, t) + side * rng.randf_range(-j, j) + dir.normalized() * rng.randf_range(-j, j) * 0.5
		var names: Array = opts.get("names", [env_name])
		var sr: Vector2 = opts.get("scale", Vector2.ONE)
		var turn: float = opts.get("turn", 0.0)
		out.append(prop(names[rng.randi() % names.size()], p, base_rot + rng.randf_range(-turn, turn),
			rng.randf_range(sr.x, sr.y), opts.get("col", {})))
	return out


## Models on a circle arc (degrees, 0 = +X, counter-clockwise seen from above = towards -Z), facing the
## centre (their +Z points inward) unless opts "outward"; spacing `step` metres along the arc. Same opts as line().
func ring(env_name: String, center: Vector3, radius: float, from_deg: float, to_deg: float, step: float,
		opts: Dictionary = {}) -> Array[LayoutProp]:
	var out: Array[LayoutProp] = []
	var span := deg_to_rad(to_deg - from_deg)
	var n := maxi(1, int(round(absf(span) * radius / step)))
	for i in n + 1:
		if rng.randf() < float(opts.get("skip", 0.0)):
			continue
		var ang := deg_to_rad(from_deg) + span * float(i) / float(n)
		var j: float = opts.get("jitter", 0.0)
		var r := radius + rng.randf_range(-j, j)
		var p := center + Vector3(cos(ang), 0, -sin(ang)) * r
		var yaw := face(p, center) + (180.0 if opts.get("outward", false) else 0.0)
		var names: Array = opts.get("names", [env_name])
		var sr: Vector2 = opts.get("scale", Vector2.ONE)
		var turn: float = opts.get("turn", 0.0)
		out.append(prop(names[rng.randi() % names.size()], p, yaw + rng.randf_range(-turn, turn),
			rng.randf_range(sr.x, sr.y), opts.get("col", {})))
	return out


## A closed wall of straight modules (each `module` metres long, e.g. Village_Palisade 4.1 m) on a circle,
## from angle `from_deg` to `to_deg` (degrees, as ring()). The modules are chords of the circle, so their
## ends meet; the count is rounded up, so neighbours overlap slightly instead of leaving gaps. Each module's
## front (+Z) faces the centre. Returns the modules.
func chain_ring(env_name: String, center: Vector3, radius: float, from_deg: float, to_deg: float,
		module: float, opts: Dictionary = {}) -> Array[LayoutProp]:
	var out: Array[LayoutProp] = []
	var span := deg_to_rad(to_deg - from_deg)
	var n := maxi(1, int(ceil(absf(span) * radius / module)))
	var stepa := span / float(n)
	var names: Array = opts.get("names", [env_name])
	var weights: Array = opts.get("weights", [])
	for i in n:
		var a0 := deg_to_rad(from_deg) + stepa * float(i)
		var a1 := a0 + stepa
		var p0 := center + Vector3(cos(a0), 0, -sin(a0)) * radius
		var p1 := center + Vector3(cos(a1), 0, -sin(a1)) * radius
		var mid := (p0 + p1) * 0.5
		var name: String = names[_pick(weights, names.size())]
		var turn: float = opts.get("turn", 0.0)
		out.append(prop(name, mid, face(mid, center) + rng.randf_range(-turn, turn), 1.0, opts.get("col", {}), 0.0))
	return out


func _pick(weights: Array, n: int) -> int:
	if weights.size() != n:
		return rng.randi() % n
	var total := 0.0
	for w in weights:
		total += float(w)
	var r := rng.randf() * total
	for i in n:
		r -= float(weights[i])
		if r <= 0.0:
			return i
	return n - 1


## Scatters `count` models from `names` in `region`: a Rect2 (x, z) or a Vector4 ring
## (centre x, centre z, inner radius, outer radius). Keeps `min_d` metres between them and out of
## occupied ground. opts: "scale" (Vector2), "col", "keep" (footprint factor; 0 = do not occupy),
## "avoid" (extra Vector3(x, r, z) circles), "weights". Returns how many were placed.
func scatter(names: Array, count: int, region: Variant, min_d: float = 3.0, opts: Dictionary = {}) -> int:
	var placed: Array[Vector3] = []
	var tries := 0
	var avoid: Array = opts.get("avoid", [])
	var weights: Array = opts.get("weights", [])
	while placed.size() < count and tries < count * 40:
		tries += 1
		var p := Vector3.ZERO
		if region is Rect2:
			var r: Rect2 = region
			p = Vector3(rng.randf_range(r.position.x, r.end.x), 0, rng.randf_range(r.position.y, r.end.y))
		else:
			var v: Vector4 = region
			var ang := rng.randf() * TAU
			var rad := sqrt(rng.randf_range(v.z * v.z, v.w * v.w))  # uniform over the ring's area
			p = Vector3(v.x + cos(ang) * rad, 0, v.y + sin(ang) * rad)
		var name: String = names[_pick(weights, names.size())]
		var sr: Vector2 = opts.get("scale", Vector2(0.85, 1.15))
		var scl := rng.randf_range(sr.x, sr.y)
		var rad_self := footprint(name, scl) * 0.6
		var ok := is_free(p, rad_self)
		for q in placed:
			if ok and Vector2(p.x, p.z).distance_to(Vector2(q.x, q.z)) < min_d:
				ok = false
		for a in avoid:
			var av: Vector3 = a
			if ok and Vector2(p.x, p.z).distance_to(Vector2(av.x, av.z)) < av.y:
				ok = false
		if not ok:
			continue
		prop(name, p, rng.randf() * 360.0, scl, opts.get("col", {}), float(opts.get("keep", 0.8)))
		placed.append(p)
	return placed.size()


# ----------------------------------------------------------------- other markers
## A LayoutPoint of `kind` with exports set from `values` ({"target_area": "fields", "model": "none"}).
func point(kind: LayoutPoint.Kind, pos: Vector3, rot_deg: float = 0.0, values: Dictionary = {}) -> LayoutPoint:
	var p := LayoutPoint.new()
	p.kind = kind
	for k: String in values:
		p.set(k, values[k])
	var base: String = LayoutPoint.Kind.keys()[kind].capitalize().replace(" ", "")
	if kind == LayoutPoint.Kind.SPAWN:
		base = "Spawn_" + p.spawn_name
	_add(p, base, pos, rot_deg)
	return p


func spawn(spawn_name: String, pos: Vector3, rot_deg: float = 0.0) -> LayoutPoint:
	return point(LayoutPoint.Kind.SPAWN, pos, rot_deg, {"spawn_name": spawn_name})


func npc(npc_id: String, pos: Vector3, rot_deg: float = 0.0) -> LayoutNPC:
	var n := LayoutNPC.new()
	n.npc_id = npc_id
	_add(n, "NPC_" + npc_id, pos, rot_deg)
	occupy(pos, 0.8)
	return n


func light(pos: Vector3, energy: float = 2.0, light_range: float = 7.0, color: Color = Color(1.0, 0.6, 0.25),
		flicker: bool = true) -> LayoutLight:
	var l := LayoutLight.new()
	l.energy = energy
	l.light_range = light_range
	l.color = color
	l.flicker = flicker
	_add(l, "Light", pos, 0.0)
	return l


## A ground patch (`size` in metres, turned by `rot_deg`); `edge` > 0 gives it a soft, noisy border.
func ground(ground_id: String, center: Vector3, size: Vector2, rot_deg: float = 0.0, layer: int = 0,
		edge: float = 0.0) -> LayoutGround:
	var g := LayoutGround.new()
	g.ground = ground_id
	g.size = size
	g.layer = layer
	g.edge = edge
	_add(g, "Ground_" + ground_id, center, rot_deg)
	return g


## A strip of ground from `a` to `b` (a road or path), `width` metres wide.
func path(ground_id: String, a: Vector3, b: Vector3, width: float, layer: int = 1, edge: float = 1.2) -> LayoutGround:
	var d := b - a
	return ground(ground_id, (a + b) * 0.5, Vector2(width, d.length() + width * 0.5), rad_to_deg(atan2(d.x, d.z)),
		layer, edge)


func door(model: LayoutDoor.Model, pos: Vector3, rot_deg: float, flags: Array[String], locked_text: String,
		open_text: String = "", required_item: String = "") -> LayoutDoor:
	var d := LayoutDoor.new()
	d.model = model
	d.flags = flags
	d.locked_text = locked_text
	d.open_text = open_text
	d.required_item = required_item
	_add(d, "Door", pos, rot_deg)
	return d


## Any other layout marker (LayoutEncounter, LayoutBoss, LayoutEvent, LayoutHazard, ...) with exports
## set from `values`.
func marker(m: LayoutNode, base_name: String, pos: Vector3, rot_deg: float = 0.0, values: Dictionary = {}) -> LayoutNode:
	for k: String in values:
		m.set(k, values[k])
	_add(m, base_name, pos, rot_deg)
	return m


## An event wave (VS-01d): a LayoutEncounter under the event `ev`, at world position `pos`. Waves spawn in
## child order when the event reaches them.
func wave(ev: LayoutEvent, pos: Vector3, values: Dictionary) -> LayoutEncounter:
	var e := LayoutEncounter.new()
	for k: String in values:
		e.set(k, values[k])
	var k: int = _names.get("Wave", 0) + 1
	_names["Wave"] = k
	e.name = "Wave_%d" % k
	ev.add_child(e)
	e.position = pos - ev.position
	return e


## A pack of monsters (LayoutEncounter PACK) at `pos`.
func pack(encounter_id: String, pos: Vector3, enemies: Array[String], count: int, spread: float = 3.0,
		values: Dictionary = {}) -> LayoutEncounter:
	var e := LayoutEncounter.new()
	e.mode = LayoutEncounter.Mode.PACK
	e.encounter_id = encounter_id
	e.enemies = enemies
	e.count = count
	e.spread = Vector2(spread, spread)
	for k: String in values:
		e.set(k, values[k])
	_add(e, "Pack_" + encounter_id, pos, 0.0)
	return e


# ----------------------------------------------------------------- output
## Owns every node to the scene root and saves the scene. Returns the error code.
func save(path: String) -> Error:
	_own(root, root)
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err == OK:
		err = ResourceSaver.save(ps, path)
	return err


func _own(n: Node, owner_node: Node) -> void:
	for c in n.get_children():
		c.owner = owner_node
		if c.scene_file_path == "":
			_own(c, owner_node)


## Number of markers the composer wrote.
func count() -> int:
	var n := 0
	for m in layout.markers():
		if composed.is_ancestor_of(m):
			n += 1
	return n
