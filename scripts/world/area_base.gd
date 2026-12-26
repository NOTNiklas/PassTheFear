class_name AreaBase
extends Node3D
## Base for every playable area. Sets up lighting, fog, navigation, player, camera and UI,
## and offers level-building helpers. Subclasses override build() and populate().

const ENV := "res://assets/environment/ENV_%s.glb"

var area_id := "hub"
var area_level := 1
var nav: NavigationRegion3D
var props: Node3D
var actors: Node3D
var player: Player
var rig: IsoCameraRig
var ui: Node
var spawns: Dictionary = {"default": Vector3.ZERO}
var _cache: Dictionary = {}
var env: Environment
var sun: DirectionalLight3D
var rng := RandomNumberGenerator.new()
## VS-01a: authored layout (child named "Layout"), built before build()/populate(); see AREA_LAYOUT.md.
var layout: AreaLayout
## What the layout spawned: {"encounters": {id: [Enemy]}, "bosses": [Enemy], "points": [Node3D]}.
var layout_result: Dictionary = {}
## Arena seal (Day 12, shared since Day 19): a barrier across a boss arena entrance while the fight
## runs, driven by CombatEvents boss_engaged / boss_defeated (seal_boss_arena).
var seal: StaticBody3D
var _seal_boss: Enemy
var _seal_at := Vector3.ZERO
var _seal_width := 12.0
var _seal_yaw := 0.0
var _on_seal_engage := func(ctx: Dictionary): if ctx.get("boss") == _seal_boss: set_sealed(true)
var _on_seal_defeat := func(ctx: Dictionary): if ctx.get("boss") == _seal_boss: set_sealed(false)


func _ready() -> void:
	area_level = SceneRouter.area_level(area_id)
	GameState.current_area = area_id
	rng.seed = hash(area_id) + 7
	_setup_environment()
	nav = NavigationRegion3D.new()
	nav.name = "Navigation"
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.agent_radius = 0.5
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.25
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nav.navigation_mesh = nm
	add_child(nav)
	props = Node3D.new()
	props.name = "Props"
	nav.add_child(props)
	actors = Node3D.new()
	actors.name = "Actors"
	add_child(actors)
	add_child(DamageNumbers.new())
	layout = get_node_or_null("Layout") as AreaLayout
	if layout != null:
		layout.apply_spawns(self)
		layout.apply_build(self)
	build()
	nav.bake_navigation_mesh(false)
	StaticBatcher.batch(self)  # VS-01b: merge kit pieces and instance repeated props (STATIC_BATCH=0 disables)
	_spawn_player()
	ui = GameUI.new()
	ui.name = "UI"
	add_child(ui)
	if layout != null:
		layout_result = layout.apply_populate(self)
	populate()
	EventBus.player_died.connect(_on_player_died)
	await get_tree().process_frame
	EventBus.message.emit(SceneRouter.area_name(area_id), Color(0.95, 0.85, 0.6))


## Override: lay out floor, walls and props.
func build() -> void:
	pass


## Override: spawn monsters, chests, portals.
func populate() -> void:
	pass


func _setup_environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.035, 0.045)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.45, 0.55)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.12, 0.13, 0.16)
	env.fog_density = 0.012
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.4
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 35, 0)
	sun.light_color = Color(0.75, 0.78, 0.9)
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)


func _spawn_player() -> void:
	var sp: Vector3 = spawns.get(GameState.spawn_point, spawns["default"])
	player = Player.new()
	player.name = "Player"
	actors.add_child(player)
	player.global_position = sp + Vector3(0, 0.1, 0)
	rig = IsoCameraRig.new()
	rig.name = "CameraRig"
	rig.add_to_group("camera_rig")
	add_child(rig)
	rig.target = player
	player.rig = rig
	rig.snap()


func _on_player_died() -> void:
	await get_tree().create_timer(1.6).timeout
	if ui != null and ui.has_method("show_death"):
		ui.show_death()


## Called by the death screen.
func respawn_player() -> void:
	player.revive()
	GameState.spawn_point = "default"
	SceneRouter.go_to_area(SceneRouter.hub_of(area_id))


## QA-05 (death screen "Resurrect at checkpoint"): the area is entered again at its waypoint when it has
## been attuned, otherwise where the player last came in. Areas reset on entry, like any return.
func respawn_at_checkpoint() -> void:
	player.revive()
	var sp := checkpoint_spawn()
	GameState.spawn_point = sp
	SceneRouter.go_to_area(area_id, sp)


func checkpoint_spawn() -> String:
	if spawns.has("waypoint") and GameState.has_waypoint(area_id):
		return "waypoint"
	return GameState.spawn_point if spawns.has(GameState.spawn_point) else "default"


# ----------------------------------------------------------------- building helpers
## The model file of a kit piece or a registry hero prop ("prop:<id>").
static func env_path(env_name: String) -> String:
	if env_name.begins_with("prop:"):
		return AssetRegistry.resolve(env_name, "")
	return ENV % env_name


## `env_name`: a kit piece (ENV_<name>.glb) or, VS-01g, a registry hero prop target ("prop:ash_king_statue").
func model(env_name: String) -> Node3D:
	if not _cache.has(env_name):
		_cache[env_name] = load(env_path(env_name))
	var ps: PackedScene = _cache[env_name]
	return ps.instantiate() as Node3D


## Places an environment model. `col` describes its collider:
## {} = none, {"r": radius, "h": height} cylinder, {"box": Vector3 size, "y": centre height}.
func prop(env_name: String, pos: Vector3, rot_y: float = 0.0, scl: float = 1.0, col: Dictionary = {},
		occluder: bool = false) -> Node3D:
	var holder := Node3D.new()
	holder.name = env_name.replace(":", "_")
	props.add_child(holder)
	holder.position = pos
	holder.rotation.y = rot_y
	var m := model(env_name)
	m.scale = Vector3.ONE * scl
	holder.add_child(m)
	if occluder:
		holder.add_to_group("occluder")
	if not col.is_empty():
		holder.add_child(_prop_body(col, scl))
	return holder


## The static body of a prop collider (`col` as in prop()). VS-01k: "shapes" holds several boxes/cylinders
## (a gatehouse blocks at its towers only).
func _prop_body(col: Dictionary, scl: float = 1.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	for sh: Dictionary in col.get("shapes", [col]):
		body.add_child(_prop_shape(sh, scl))
	return body


## A kit piece with its KitCatalog collider and camera fade (VS-01k), for code-built areas.
func kit_prop(piece: String, pos: Vector3, rot_y: float = 0.0, scl: float = 1.0) -> Node3D:
	return prop(piece, pos, rot_y, scl, KitCatalog.collider(piece), KitCatalog.occluder(piece))


## One collision shape of a prop: {"box": size, "y": centre height} or {"r", "h"}; "at" (VS-01k)
## places the shape's centre relative to the prop (x and z also scaled; y is the centre height);
## "ry" turns the shape about Y (radians, VS-01c: the chapel apse).
func _prop_shape(sh: Dictionary, scl: float) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	if sh.has("box"):
		var bs := BoxShape3D.new()
		bs.size = (sh["box"] as Vector3) * scl
		cs.shape = bs
		cs.position.y = float(sh.get("y", bs.size.y * 0.5))
	else:
		var cyl := CylinderShape3D.new()
		cyl.radius = float(sh.get("r", 0.5)) * scl
		cyl.height = float(sh.get("h", 2.0)) * scl
		cs.shape = cyl
		cs.position.y = cyl.height * 0.5
	if sh.has("at"):
		var at: Vector3 = sh["at"]
		cs.position = Vector3(at.x * scl, at.y * scl, at.z * scl)
	cs.rotation.y = float(sh.get("ry", 0.0))
	return cs


## Walkable ground box (VS-01d: `yaw` in radians turns it about `center`).
func ground(size: Vector2, center: Vector3 = Vector3.ZERO, yaw: float = 0.0) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1 | (1 << 6)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(size.x, 1.0, size.y)
	cs.shape = bs
	cs.position = center + Vector3(0, -0.5, 0)
	cs.rotation.y = yaw
	body.add_child(cs)
	props.add_child(body)


## Invisible walls around a rectangle (x/z in metres). VS-01d: `yaw` (radians) turns the rectangle about
## its centre (region areas laid out in screen directions).
func bounds(rect: Rect2, yaw: float = 0.0) -> void:
	var c := rect.get_center()
	var sides := [
		[Vector3(c.x, 2, rect.position.y - 0.5), Vector3(rect.size.x + 2, 4, 1)],
		[Vector3(c.x, 2, rect.end.y + 0.5), Vector3(rect.size.x + 2, 4, 1)],
		[Vector3(rect.position.x - 0.5, 2, c.y), Vector3(1, 4, rect.size.y + 2)],
		[Vector3(rect.end.x + 0.5, 2, c.y), Vector3(1, 4, rect.size.y + 2)],
	]
	for sd in sides:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sd[1]
		cs.shape = bs
		body.add_child(cs)
		props.add_child(body)
		var local: Vector3 = sd[0] - Vector3(c.x, 0, c.y)
		body.position = Vector3(c.x, 0, c.y) + local.rotated(Vector3.UP, yaw)
		body.rotation.y = yaw


## Fills a rectangle with 4 m floor tiles (visual only; pair with ground()).
func floor_tiles(tile: String, from: Vector2i, to: Vector2i) -> void:
	for x in range(from.x, to.x + 1):
		for z in range(from.y, to.y + 1):
			var t := model(tile)
			props.add_child(t)
			t.position = Vector3(x * 4.0, 0.0, z * 4.0)
			t.rotation.y = PI * 0.5 * ((x * 7 + z * 13) % 4)


## Builds a wall from a to b out of 4 m segments with colliders.
func wall_line(a: Vector3, b: Vector3, broken_every: int = 0, h: float = 1.0) -> void:
	var d := b - a
	var n := int(ceil(d.length() / 4.0))
	var dir := d.normalized()
	var rot := atan2(-dir.z, dir.x)
	for i in n:
		var p := a + dir * (4.0 * i + 2.0)
		var broken := broken_every > 0 and i % broken_every == broken_every - 1
		prop("Wall_Broken" if broken else "Wall", p, rot, 1.0, {"box": Vector3(4.0, 3.0 * h, 0.7)}, true)


## A random pack around `center`: `count` enemies picked from `ids`. The first may be rare
## (`rare_chance`); up to one is magic with `magic_chance` (35 %); `min_magic` guarantees that many
## magic ones (elite areas). Returns the spawned enemies.
func pack(center: Vector3, ids: Array, count: int, spread: float = 3.0, rare_chance: float = 0.08,
		magic_chance: float = 0.35, min_magic: int = 0) -> Array:
	var out: Array = []
	var magic_left := maxi(min_magic, 1 if rng.randf() < magic_chance else 0)
	var forced := min_magic
	for i in count:
		var id: String = ids[rng.randi() % ids.size()]
		var off := Vector3(rng.randf_range(-spread, spread), 0, rng.randf_range(-spread, spread))
		var r := 0
		if i == 0 and rng.randf() < rare_chance:
			r = Enemy.Rarity.RARE
		elif magic_left > 0 and (forced > 0 or rng.randf() < 0.5):
			r = Enemy.Rarity.MAGIC
			magic_left -= 1
			forced -= 1
		var e := spawn_enemy(id, center + off, area_level, r)
		if e != null:
			out.append(e)
	return out


## `named` (VS-01f): {"unique_name": shown name, "extra_modifiers": elite modifiers on top of the rarity's}.
func spawn_enemy(id: String, pos: Vector3, lvl: int, rarity: int = 0, named: Dictionary = {}) -> Enemy:
	var d := DB.enemy(id)
	if d == null:
		push_error("unknown enemy " + id)
		return null
	var e: Enemy
	if id == "hollow_king":
		e = BossHollowKing.new()
		e.def = d
		e.area_level = lvl
		e.rarity = 0
	elif DB.boss(id) != null:
		e = Boss.new()
		e.def = d
		e.area_level = lvl
		e.rarity = 0
	else:
		e = Enemy.create(d, lvl, rarity)
		e.unique_name = str(named.get("unique_name", ""))
		e.extra_modifiers = int(named.get("extra_modifiers", 0))
	actors.add_child(e)
	e.global_position = pos + Vector3(0, 0.1, 0)
	e.rotation.y = 0.0
	e.visual.face(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)), true)
	return e


## Raises a player minion into this area's actor layer (Minions.spawn has the rules).
func spawn_minion(id: String, pos: Vector3, owner_actor: Node3D, duration: float, cap: int = 3,
		temporary: bool = false) -> Enemy:
	return Minions.spawn(actors, id, pos, owner_actor, duration, cap, temporary)


func drop_item(item: ItemInstance, pos: Vector3) -> void:
	var p := pos
	p.y = 0.02
	WorldItem.spawn(actors, item, p)


## A portal to another area. VS-01d: `look` "none" makes a road exit (no arch, glow or light; only the
## floating name), e.g. outside the camp gate or at the end of a road.
func portal(pos: Vector3, target: String, label: String, spawn: String = "default", look: String = "") -> Interactable:
	var it := Interactable.new()
	it.kind = "portal"
	it.target_area = target
	it.target_spawn = spawn
	it.prompt_text = label
	props.add_child(it)
	it.position = pos
	if look == "none":
		var tag := Label3D.new()
		tag.text = label
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.pixel_size = 0.008
		tag.font_size = 28
		tag.outline_size = 8
		tag.position.y = 2.6
		tag.modulate = Color(0.95, 0.85, 0.6)
		it.add_child(tag)
		return it
	var arch := model("Arch")
	it.add_child(arch)
	var glow := MeshInstance3D.new()
	glow.name = "Glow"
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.8)
	glow.mesh = q
	glow.material_override = Vfx.mat(Color(0.35, 0.55, 1.0, 0.45))
	glow.position.y = 1.5
	it.add_child(glow)
	var light := OmniLight3D.new()
	light.name = "PortalLight"
	light.light_color = Color(0.4, 0.6, 1.0)
	light.light_energy = 1.4
	light.omni_range = 6.0
	light.position.y = 1.6
	it.add_child(light)
	var lbl := Label3D.new()
	lbl.text = label
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.pixel_size = 0.008
	lbl.font_size = 28
	lbl.outline_size = 8
	lbl.position.y = 3.8
	lbl.modulate = Color(0.7, 0.85, 1.0)
	it.add_child(lbl)
	return it


func chest(pos: Vector3, rot_y: float = 0.0, look: String = "") -> Interactable:
	var it := Interactable.new()
	it.kind = "chest"
	it.prompt_text = "Open chest"
	it.area_level = area_level
	props.add_child(it)
	it.position = pos
	it.rotation.y = rot_y
	if not _custom_look(it, look):
		it.add_child(model("Chest"))
	return it


## VS-01c: the look of a chest, shrine or service point chosen by the layout (LayoutPoint.model):
## "" = the default look (returns false), "none" = no model (a kit piece placed in the layout is the
## look, e.g. the smithy building), or an ENV model name (with its KitCatalog collider).
func _custom_look(it: Node3D, look: String) -> bool:
	if look == "":
		return false
	if look != "none":
		it.add_child(model(look))
		var col := KitCatalog.collider(look)
		if not col.is_empty():
			it.add_child(_prop_body(col))
	return true


## Hub service point: "stash" (chest), "trader" (crate and banner), "smithy" (forge brazier and barrel).
## `look` (VS-01c): see _custom_look(); the smithy keeps its forge glow unless the look is "none".
func service_point(kind: String, pos: Vector3, rot_y: float = 0.0, look: String = "") -> Interactable:
	var it := Interactable.new()
	it.kind = kind
	it.prompt_text = {"stash": "Open stash", "trader": "Trade", "smithy": "Use the smithy"}.get(kind, kind)
	props.add_child(it)
	it.position = pos
	it.rotation.y = rot_y
	if _custom_look(it, look):
		pass
	elif kind == "stash":
		var m := model("Chest")
		m.scale = Vector3.ONE * 1.3
		it.add_child(m)
	elif kind == "smithy":
		var forge := model("Brazier")
		forge.scale = Vector3.ONE * 1.4
		it.add_child(forge)
		var barrel := model("Barrel")
		barrel.position = Vector3(1.0, 0, 0.3)
		it.add_child(barrel)
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.55, 0.2)
		glow.light_energy = 1.4
		glow.omni_range = 4.0
		glow.position.y = 1.6
		it.add_child(glow)
	else:
		it.add_child(model("Crate"))
		var b := model("Banner")
		b.position = Vector3(0.9, 0, -0.4)
		it.add_child(b)
	return it


## FP-12c: the lamplighters' warm flame (the hub fountain's lamp, a lit street-lamp switch) against the City of
## Echoes' violet memory light.
const ECHO_LAMP_WARM := Color(1.0, 0.74, 0.46)
## FP-13c: the Wayfinders' ice-blue (the beacon shrine, a driven anchor's lodestone) against the Rift's magenta.
const RIFT_BLUE := Color(0.38, 0.6, 1.0)
const RIFT_MAGENTA := Color(0.92, 0.32, 1.0)
## FP-14c: the god's ash-blood (veins, the Heart Gate's seam, the vigil altar's embers) and the Hearthbound's pale gilt
## (a clamped vein's ring, the folds); the same colours as RegionComposition.HEARTGLOW and FOLDLIGHT.
const HEART_GLOW := Color(1.0, 0.36, 0.12)
const HEART_GILT := Color(1.0, 0.9, 0.68)


## The save shrine. `look` (VS-01c): see _custom_look(); the Ashmark altar (Village_Shrine_Altar) gets a
## warm ember glow instead of the cold grave light.
func shrine(pos: Vector3, look: String = "") -> Interactable:
	var it := Interactable.new()
	it.kind = "shrine"
	it.prompt_text = "Pray at the shrine"
	props.add_child(it)
	it.position = pos
	if not _custom_look(it, look):
		var m := model("Gravestone")
		m.scale = Vector3.ONE * 1.8
		it.add_child(m)
	var warm := look.begins_with("Village_")
	var light := OmniLight3D.new()
	light.name = "ShrineLight"
	light.light_color = Color(1.0, 0.62, 0.3) if warm else Color(0.5, 0.8, 1.0)
	light.light_energy = 1.6 if warm else 1.5
	light.omni_range = 6.0 if warm else 5.0
	light.position = Vector3(0, 1.7, 0.6) if warm else Vector3(0, 2.0, 0)
	if look.begins_with("Sunk_"):  # FP-10c: the Sunken Crown's cold brazier burns turquoise and breathes
		light.light_color = Color(0.3, 0.95, 0.9)
		light.light_energy = 1.8
		light.omni_range = 7.0
		light.position = Vector3(0, 2.1, 0)
		var tw := light.create_tween().set_loops()
		tw.tween_property(light, "light_energy", 1.4, 1.3).set_trans(Tween.TRANS_SINE)
		tw.tween_property(light, "light_energy", 1.9, 1.5).set_trans(Tween.TRANS_SINE)
	elif look.begins_with("Waste_"):  # FP-11c: the Ember Waste's forge furnace glows from its mouth (front, +Z)
		light.light_color = Color(1.0, 0.5, 0.16)
		light.light_energy = 2.0
		light.omni_range = 7.5
		light.position = Vector3(0, 0.9, 1.7)
		var tw2 := light.create_tween().set_loops()
		tw2.tween_property(light, "light_energy", 1.5, 0.9).set_trans(Tween.TRANS_SINE)
		tw2.tween_property(light, "light_energy", 2.2, 1.2).set_trans(Tween.TRANS_SINE)
	elif look.begins_with("Echo_"):  # FP-12c: the dry fountain's Recorder holds up a lamp that the lamplighters keep lit
		light.light_color = ECHO_LAMP_WARM
		light.light_energy = 1.9
		light.omni_range = 8.5
		light.position = Vector3(0.24, 3.95, 0.2)
		var tw3 := light.create_tween().set_loops()
		tw3.tween_property(light, "light_energy", 1.6, 1.1).set_trans(Tween.TRANS_SINE)
		tw3.tween_property(light, "light_energy", 2.0, 1.4).set_trans(Tween.TRANS_SINE)
	elif look.begins_with("Rift_"):  # FP-13c: the Wayfinders' beacon burns ice-blue in its cage atop the mast
		light.light_color = RIFT_BLUE
		light.light_energy = 2.2
		light.omni_range = 9.0
		light.position = Vector3(0, 3.3, 0)
		var tw4 := light.create_tween().set_loops()
		tw4.tween_property(light, "light_energy", 1.8, 1.6).set_trans(Tween.TRANS_SINE)
		tw4.tween_property(light, "light_energy", 2.4, 1.3).set_trans(Tween.TRANS_SINE)
	elif look.begins_with("Heart_"):  # FP-14c: the vigil altar's embers in their gilt bowl; they never go out
		light.light_color = HEART_GLOW
		light.light_energy = 2.0
		light.omni_range = 9.0
		light.position = Vector3(0, 2.1, 0)
		var tw5 := light.create_tween().set_loops()
		tw5.tween_property(light, "light_energy", 2.5, 0.25).set_trans(Tween.TRANS_SINE)
		tw5.tween_property(light, "light_energy", 1.7, 0.9).set_trans(Tween.TRANS_SINE)
		tw5.tween_interval(0.5)
	it.add_child(light)
	return it


## A point light, by default a flickering fire. VS-01c: `color` and `flicker` (a lantern, an altar).
func fire_light(pos: Vector3, energy: float = 2.0, rng_m: float = 7.0, color: Color = Color(1.0, 0.6, 0.25),
		flicker: bool = true) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng_m
	l.shadow_enabled = false
	props.add_child(l)
	l.position = pos
	if flicker:
		var tw := l.create_tween().set_loops()
		tw.tween_property(l, "light_energy", energy * 0.8, 0.18)
		tw.tween_property(l, "light_energy", energy * 1.05, 0.23)
	return l


## Scatters props in a rectangle. `avoid` holds Vector3(x, radius, z) keep-out circles.
func scatter(names: Array, count: int, area: Rect2, avoid: Array, col: Dictionary = {}, occluder := false,
		min_d: float = 3.0) -> void:
	var placed: Array[Vector2] = []
	var tries := 0
	while placed.size() < count and tries < count * 25:
		tries += 1
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		var ok := true
		for a in avoid:
			var av: Vector3 = a
			if p.distance_to(Vector2(av.x, av.z)) < av.y:
				ok = false
				break
		for q in placed:
			if p.distance_to(q) < min_d:
				ok = false
				break
		if not ok:
			continue
		var n: String = names[rng.randi() % names.size()]
		prop(n, Vector3(p.x, 0, p.y), rng.randf() * TAU, rng.randf_range(0.85, 1.2), col, occluder)
		placed.append(p)


## Seals the arena entrance at `at` (a `width` m wide barrier) while `boss` is engaged.
func seal_boss_arena(boss_enemy: Enemy, at: Vector3, width: float, yaw: float = 0.0) -> void:
	_seal_boss = boss_enemy
	_seal_at = at
	_seal_width = width
	_seal_yaw = yaw
	CombatEvents.subscribe("boss_engaged", _on_seal_engage)
	CombatEvents.subscribe("boss_defeated", _on_seal_defeat)
	tree_exiting.connect(func():
		CombatEvents.unsubscribe("boss_engaged", _on_seal_engage)
		CombatEvents.unsubscribe("boss_defeated", _on_seal_defeat))


func set_sealed(on: bool) -> void:
	if on and seal == null:
		seal = StaticBody3D.new()
		seal.name = "ArenaSeal"
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(_seal_width, 3.0, 0.6)
		cs.shape = box
		cs.position.y = 1.5
		seal.add_child(cs)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = box.size
		mi.mesh = bm
		mi.position.y = 1.5
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.6, 0.2, 1.0, 0.25)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		seal.add_child(mi)
		add_child(seal)
		seal.global_position = _seal_at
		seal.rotation.y = _seal_yaw
		EventBus.message.emit("The way back is sealed.", Color(0.8, 0.6, 1.0))
	elif not on and seal != null:
		seal.queue_free()
		seal = null


# ----------------------------------------------------------------- VS-01s region helpers
## Ground cover: one flat quad (2 triangles) of `size` metres with a ground material (GroundKit),
## for large outdoor areas instead of many 4 m floor tiles. `layer` lifts it by 1 cm per step so
## overlapping patches (road over ash) do not flicker. Visual only (the walkable ground is ground()).
## `edge` (VS-01c) fades the border out over that many metres along a noisy line (GroundKit.patch_material).
func ground_patch(material_id: String, rect: Rect2, layer: int = 0, rot_y: float = 0.0, edge: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Ground_" + material_id
	var pm := PlaneMesh.new()
	pm.size = rect.size
	mi.mesh = pm
	mi.material_override = GroundKit.patch_material(material_id, rect.size, edge)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	props.add_child(mi)
	mi.position = Vector3(rect.get_center().x, 0.005 + 0.01 * layer, rect.get_center().y)
	mi.rotation.y = rot_y
	return mi


## The area's waypoint (travel menu). Discovered when the player comes within 7 m; the layout
## registers the spawn point "waypoint" in front of it.
func waypoint(pos: Vector3, rot_y: float = 0.0) -> Interactable:
	var it := Interactable.new()
	it.kind = "waypoint"
	it.prompt_text = "Use the waypoint"
	it.target_area = area_id
	props.add_child(it)
	it.position = pos
	it.rotation.y = rot_y
	var m := model("Waypoint")
	it.add_child(m)
	var runes := m.find_child("Runes", true, false) as Node3D
	if runes != null:
		runes.visible = false
	_solid(it, {"r": 0.45, "h": 2.6})
	if GameState.has_waypoint(area_id):
		it.show_discovered(true)
	Interactable.player_trigger(it, it.global_position, 7.0, it.discover)
	return it


## A one-shot switch: style "lever", "bell" or "beacon". Using it sets world flag `flag`; if the flag
## is already set the switch is built in its used state.
## Model per switch style. FP-09c: "lantern" (a Bloodwood cleansing lantern – lit, it withers the
## spore ground that shares its flag) and "sac" (a heart sac in the Hollow Root – burst, it opens
## the sphincter gate that waits on its flag).
## FP-10c: "sluice" (the Sunken Crown's sluice wheel – turned, it stills the currents that share its flag)
## and "rune" (a rune obelisk – woken, its glyphs light up; rune-locked doors wait on its flag).
## FP-11c: "valve" (the Ember Waste's forge valve – closed, it stills the sandstorms and seals the heat vents
## that share its flag).
## FP-12c: "clock" (the City of Echoes' great clockwork – restarted, its wheels turn and the stilled time that
## shares its flag runs on), "mirror" (a gallery mirror – turned upright to catch the lamplight, it throws a beam)
## and "lamp" (a lamplighters' street lamp – lit, its warm flame drives the stilled time back).
## FP-13c: "anchor" (a Wayfinders' iron anchor – driven, its slack chains draw taut and its lodestone burns blue; the
## gravity wells and crumbling ground that share its flag collapse and steady).
## FP-14c: "clamp" (a Hearthbound vein clamp – screwed shut, its wheel turns down, its jaws bite and its vein goes
## dark; the heart veins and inversions that share its flag go out and close).
const SWITCH_MODELS := {"lever": "Lever", "bell": "Bell", "beacon": "Beacon", "lantern": "Blood_Lantern",
	"sac": "Root_Heart_Sac", "sluice": "Sunk_Sluice", "rune": "Sunk_Obelisk", "valve": "Waste_Valve",
	"clock": "Echo_Clock_Gears", "mirror": "Echo_Mirror", "lamp": "Echo_Street_Lamp", "anchor": "Rift_Anchor",
	"clamp": "Heart_Vein_Clamp"}


func switch(style: String, flag: String, pos: Vector3, rot_y: float = 0.0, label: String = "") -> Interactable:
	var it := Interactable.new()
	it.kind = "switch"
	it.style = style
	it.flag = flag
	it.prompt_text = label if label != "" else {"lever": "Pull the lever", "bell": "Ring the bell",
		"beacon": "Light the beacon", "lantern": "Light the lantern", "sac": "Burst the heart sac",
		"sluice": "Turn the sluice wheel", "rune": "Wake the rune obelisk",
		"valve": "Close the forge valve", "clock": "Restart the clockwork", "mirror": "Turn the mirror to the light",
		"lamp": "Light the street lamp", "anchor": "Drive the anchor",
		"clamp": "Clamp the vein"}.get(style, "Use")
	props.add_child(it)
	it.position = pos
	it.rotation.y = rot_y
	var m := model(SWITCH_MODELS.get(style, "Lever"))
	m.name = "Model"
	if style == "sluice":
		Interactable.rig_sluice(m)
	elif style == "valve":
		Interactable.rig_valve(m)
	elif style == "clock":
		Interactable.rig_clock(m)
	elif style == "mirror":
		Interactable.rig_mirror(m)
	elif style == "clamp":
		Interactable.rig_clamp(m)
	it.add_child(m)
	match style:
		"lever":
			var h := m.find_child("Handle", true, false) as Node3D
			if h != null:
				h.rotation.x = -0.6
			_solid(it, {"box": Vector3(0.9, 0.6, 0.6)})
		"bell":
			_solid(it, {"box": Vector3(2.2, 1.0, 1.4)})
		"beacon":
			var f := m.find_child("Fire", true, false) as Node3D
			if f != null:
				f.visible = false
			_solid(it, {"r": 0.75, "h": 2.4})
		"lantern":
			_solid(it, {"r": 0.35, "h": 2.6})
		"sac":
			_solid(it, {"r": 1.1, "h": 2.0})
		"sluice":
			it.prepare_sluice()
			it.add_child(_prop_body(KitCatalog.collider("Sunk_Sluice")))
		"rune":
			it.prepare_runes()
			_solid(it, {"box": Vector3(1.5, 4.6, 1.5)})
		"valve":
			it.prepare_valve()
			it.add_child(_prop_body(KitCatalog.collider("Waste_Valve")))
		"clock":
			it.prepare_clock()
			it.add_child(_prop_body(KitCatalog.collider("Echo_Clock_Gears")))
		"mirror":
			it.prepare_mirror()
			it.add_child(_prop_body(KitCatalog.collider("Echo_Mirror")))
		"lamp":
			it.prepare_lamp()
			it.add_child(_prop_body(KitCatalog.collider("Echo_Street_Lamp")))
		"anchor":
			it.prepare_anchor()
			it.add_child(_prop_body(KitCatalog.collider("Rift_Anchor")))
		"clamp":
			it.prepare_clamp()
			it.add_child(_prop_body(KitCatalog.collider("Heart_Vein_Clamp")))
	if GameState.has_flag(flag):
		it.show_switched(true)
	return it


## A talking NPC (NpcDefinition): character model, name plate, quest marker ("!" / "?").
func npc(npc_id: String, pos: Vector3, rot_y: float = 0.0) -> Interactable:
	var d := DB.npc(npc_id)
	if d != null and d.is_absent():
		return null  # VS-03: the NPC's fate took it away (a quest choice)
	var it := Interactable.new()
	it.kind = "npc"
	it.npc_id = npc_id
	it.prompt_text = "Talk to " + (d.display_name if d != null else npc_id)
	props.add_child(it)
	it.position = pos
	it.rotation.y = rot_y
	if d != null:
		# A-10: an NPC wears its own registered model ("npc:<id>", Idle + Talk) and falls back to
		# the model of its look_class.
		var cdef := DB.class_def(d.look_class)
		var own := not AssetRegistry.entry_for("npc:" + npc_id).is_empty()
		if own or cdef != null:
			var vis := CharacterVisual.new()
			vis.name = "Visual"
			it.add_child(vis)
			var fallback := cdef.model_path if cdef != null else ""
			vis.load_model(fallback, 1.0, ("npc:" + npc_id) if own else ("class:" + d.look_class))
			it.used.connect(func(by: Node) -> void: npc_talk(it, vis, by))
			if vis.anim != null:
				vis.anim.animation_finished.connect(func(clip: StringName) -> void:
					if clip == &"Talk":
						vis.play("Idle", 1.0, 0.3))
	var plate := Label3D.new()
	plate.name = "NamePlate"
	plate.text = (d.display_name if d != null else npc_id) + ("\n" + d.title if d != null and d.title != "" else "")
	plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	plate.pixel_size = 0.006
	plate.font_size = 30
	plate.outline_size = 8
	plate.modulate = d.plate_color if d != null else Color(0.95, 0.85, 0.6)
	plate.position.y = 2.35
	it.add_child(plate)
	var mark := Label3D.new()
	mark.name = "QuestMark"
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.pixel_size = 0.012
	mark.font_size = 48
	mark.outline_size = 12
	mark.modulate = Color(1.0, 0.82, 0.25)
	mark.position.y = 2.95
	it.add_child(mark)
	_solid(it, {"r": 0.4, "h": 1.8})
	it.refresh_npc_marker()
	EventBus.quest_updated.connect(it.refresh_npc_marker)
	return it


## A-10: when the player talks to an NPC it turns to the speaker and plays its Talk clip (models
## without one keep idling); the clip returns to Idle when it ends.
static func npc_talk(it: Node3D, vis: CharacterVisual, by: Node) -> void:
	if by is Node3D and it.is_inside_tree() and (by as Node3D).is_inside_tree():
		var to := (by as Node3D).global_position - it.global_position
		vis.face(it.global_transform.basis.inverse() * Vector3(to.x, 0.0, to.z))
	if vis.has("Talk"):
		vis.play("Talk", 1.0, 0.2, true)


## A quest item lying in the world (it floats and turns). Nothing is placed if the player holds it.
func quest_item_drop(item_id: String, pos: Vector3) -> Interactable:
	var d := DB.quest_item(item_id)
	if d == null or GameState.has_quest_item(item_id):
		return null
	var it := _floating_pickup(d, pos, 1.0)
	it.kind = "quest_item"
	it.prompt_text = "Take the " + d.display_name
	return it


## FP-09h: a quest collectible dropped by an enemy for a `collect` objective (QuestManager.collect_drop).
## It looks like a smaller quest item; picking it up counts it, it never enters the quest bag.
func collectible_drop(item_id: String, pos: Vector3) -> Interactable:
	var d := DB.quest_item(item_id)
	if d == null:
		return null
	var it := _floating_pickup(d, pos, 0.6)
	it.kind = "collectible"
	it.prompt_text = "Gather the " + d.display_name
	it.add_to_group("quest_collectible")
	return it


func _floating_pickup(d: QuestItemDefinition, pos: Vector3, scale_: float) -> Interactable:
	var it := Interactable.new()
	it.item_id = d.item_id
	props.add_child(it)
	it.position = pos
	var holder := Node3D.new()
	holder.name = "Float"
	holder.position.y = 1.0
	holder.scale = Vector3.ONE * scale_
	it.add_child(holder)
	if ResourceLoader.exists(ENV % d.model):
		holder.add_child(model(d.model))
	var light := OmniLight3D.new()
	light.light_color = d.color
	light.light_energy = 1.5
	light.omni_range = 4.0 * scale_
	holder.add_child(light)
	var tw := holder.create_tween().set_loops()
	tw.tween_property(holder, "position:y", 1.25, 1.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(holder, "position:y", 1.0, 1.2).set_trans(Tween.TRANS_SINE)
	var spin := holder.create_tween().set_loops()
	spin.tween_property(holder, "rotation:y", TAU, 4.0).from(0.0)
	Vfx.pillar(it, it.global_position, 2.5 * scale_, d.color, 1.0)
	return it


## A gate (Door) that blocks the passage until its flags are set and its item is held. Build it in the
## build pass (before the navigation bake).
func door(model_name: String, pos: Vector3, rot_y: float, flags: Array[String], required_item: String = "",
		locked_text: String = "", open_text: String = "") -> Door:
	var d := Door.new()
	d.name = "Door_" + model_name
	d.flags = flags
	d.required_item = required_item
	if locked_text != "":
		d.locked_text = locked_text
	d.open_text = open_text
	props.add_child(d)
	d.position = pos
	d.rotation.y = rot_y
	d.setup(self, model_name)
	return d


## Burning ground (Hazard), round (`size.x` = diameter) or rectangular; `off_flag` puts it out.
## FP-10: water kinds ("current", "whirlpool") take `flow` m/s (NAN = the kind's default speed; a negative
## whirlpool flow throws bodies out).
func hazard(pos: Vector3, size: Vector2, circle: bool = true, off_flag: String = "", rot_y: float = 0.0,
		kind: String = "burn", flow: float = NAN) -> Hazard:
	var h := Hazard.new()
	h.name = "Hazard"
	h.kind = kind
	h.flow = float(Hazard.DEFAULT_FLOW.get(kind, 3.0)) if is_nan(flow) else flow
	h.size = size
	h.circle = circle
	h.off_flag = off_flag
	h.dps = Hazard.dps_for_level(area_level)
	h.area = self
	props.add_child(h)
	h.position = pos
	h.rotation.y = rot_y
	h.build()
	return h


## Collider for an interactable object (same `col` format as prop()).
func _solid(parent: Node3D, col: Dictionary) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	if col.has("box"):
		var bs := BoxShape3D.new()
		bs.size = col["box"]
		cs.shape = bs
		cs.position.y = bs.size.y * 0.5
	else:
		var cyl := CylinderShape3D.new()
		cyl.radius = float(col.get("r", 0.5))
		cyl.height = float(col.get("h", 2.0))
		cs.shape = cyl
		cs.position.y = cyl.height * 0.5
	body.add_child(cs)
	parent.add_child(body)
	return body
