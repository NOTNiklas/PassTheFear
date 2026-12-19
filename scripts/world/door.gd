class_name Door
extends Node3D
## VS-01s: a gate across a passage. It stays shut until every flag in `flags` is set and, if
## `required_item` is given, the quest item is held; then it swings open (leaves DoorL/DoorR of the
## ENV_Gate models turn 90° away from the gate's front, +Z).
##
## Navigation: a gate that is shut while the area is built blocks the navigation bake, and a
## NavigationLink3D across it is switched on when it opens, so enemies path through afterwards.
## A gate that is already open at build time adds no blocking collider before the bake.
## While shut, a "sign" Interactable at its centre explains what it needs (`locked_text`).

const OPEN_ANGLE := PI * 0.5

var flags: Array[String] = []
var required_item := ""
var locked_text := "The gate is shut."
var open_text := ""
var is_open := false
var width := 4.0
var block: StaticBody3D
var link: NavigationLink3D
var notice: Interactable
var _leaves: Array[Node3D] = []
## FP-09c: an organic gate (ENV_Root_Sphincter) has no leaves; its flesh petals shrink back into the
## root ring instead, each towards its own point on the rim. {"node", "pivot"}
var _petals: Array[Dictionary] = []
## FP-10c: a vault door (ENV_Sunk_Vault_Door) has a round disc instead of leaves: its pieces sit under
## this pivot on the disc's centre, which rolls VAULT_ROLL metres aside into the frame.
var _disc: Node3D
const VAULT_PARTS := ["SVaultDoor", "SVaultBolt", "SVaultSpoke", "SVaultLock", "SVaultPearl"]
const VAULT_CENTRE := Vector3(0, 2.2, 0.2)
const VAULT_RADIUS := 1.8
const VAULT_ROLL := 3.5
## FP-11c: the sun gate (ENV_Waste_Gate_Arch) has no leaves either: a brass portcullis between its pylons
## (built here, SUN_BARS bars across SUN_WIDTH m) sinks SUN_SINK metres into the sand, and the sun-wheel on the
## lintel flares (a gold light). The pylons get their kit colliders.
var _grille: Node3D
var _sun_light: OmniLight3D
const SUN_MODEL := "Waste_Gate_Arch"
const SUN_WIDTH := 5.0
const SUN_HEIGHT := 4.9
const SUN_BARS := 9
const SUN_SINK := 5.1
const SUN_GOLD := Color(1.0, 0.78, 0.38)


## Builds the gate from `model_name` (an ENV model with DoorL/DoorR). Call while the area is built
## (before the navigation bake); `area` places it under area.props.
func setup(area: AreaBase, model_name: String) -> void:
	var m := area.model(model_name)
	if model_name == "Sunk_Vault_Door":
		_collect_disc(m)  # before the model enters the tree
	add_child(m)
	for n in ["DoorL", "DoorR"]:
		var leaf := m.find_child(n, true, false) as Node3D
		if leaf != null:
			_leaves.append(leaf)
	if model_name == SUN_MODEL:
		_build_grille(area)
	elif _leaves.is_empty() and _disc == null:
		_collect_petals(m)
	# the stone frame always blocks (two jambs)
	var frame := StaticBody3D.new()
	frame.name = "Frame"
	frame.collision_layer = 1
	frame.collision_mask = 0
	for x in [-2.55, 2.55]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.0, 4.8, 1.2)
		cs.shape = bs
		cs.position = Vector3(x, 2.4, 0)
		frame.add_child(cs)
	add_child(frame)
	link = NavigationLink3D.new()
	link.name = "NavLink"
	link.start_position = Vector3(0, 0, 2.2)
	link.end_position = Vector3(0, 0, -2.2)
	link.bidirectional = true
	add_child(link)
	is_open = conditions_met()
	if is_open:
		_set_leaves(1.0)
		link.enabled = false  # the bake already runs through the open gate
	else:
		block = StaticBody3D.new()
		block.name = "Block"
		block.collision_layer = 1
		block.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(width, 3.6, 0.6)
		cs.shape = bs
		cs.position.y = 1.8
		block.add_child(cs)
		add_child(block)
		link.enabled = false
		notice = Interactable.new()
		notice.kind = "sign"
		notice.prompt_text = "Examine the gate"
		notice.use_text = locked_text
		add_child(notice)
		notice.position = Vector3(0, 0, 0.9)
	EventBus.world_flag_changed.connect(_on_world_changed)
	EventBus.quest_item_changed.connect(_on_item_changed)


func conditions_met() -> bool:
	for f in flags:
		if not GameState.has_flag(f):
			return false
	for item in required_items():
		if not GameState.has_quest_item(item):
			return false
	return true


## `required_item` may name several quest items, comma-separated ("heartwood_ember,thornheart_seed").
func required_items() -> PackedStringArray:
	return required_item.split(",", false) if required_item != "" else PackedStringArray()


## Opens the gate (no-op if open). `instant` skips the swing.
func open(instant: bool = false) -> void:
	if is_open:
		return
	is_open = true
	if block != null:
		block.queue_free()
		block = null
	if notice != null:
		notice.queue_free()
		notice = null
	link.enabled = true
	if instant:
		_set_leaves(1.0)
		return
	if not _petals.is_empty():
		Sfx.play("death", global_position, 2.0, 0.0)
		Vfx.sparks(self, global_position + Vector3(0, 2.4, 0), Color(0.55, 0.03, 0.05), 40, 4.0, 1.0)
	elif _grille != null:
		Sfx.play("gate", global_position, 3.0, 0.0)
		Sfx.play("waypoint", global_position, -2.0)
		Vfx.sparks(self, global_position + Vector3(0, 0.4, 0), Color(0.85, 0.65, 0.4), 60, 5.0, 1.3)
		Vfx.pillar(self, global_position + Vector3(0, 0, 0.5), 6.5, SUN_GOLD, 1.2)
		Vfx.ring(self, global_position + Vector3(0, 0.2, 0.8), 5.0, SUN_GOLD, 0.9)
	elif _disc != null:
		Sfx.play("gate", global_position, 2.0, 0.0)
		Sfx.play("waypoint", global_position, -2.0)
		Vfx.ring(self, global_position + Vector3(0, 0.2, 0.8), 4.0, Color(0.3, 0.95, 0.9), 0.9)
		Vfx.sparks(self, global_position + VAULT_CENTRE + Vector3(0, 0, 0.4), Color(0.4, 1.0, 0.95), 30, 3.0, 1.0)
	else:
		Sfx.play("gate", global_position)
	if open_text != "":
		EventBus.message.emit(open_text, Color(1.0, 0.8, 0.45))
	var tw := create_tween().set_parallel(true)
	if not _petals.is_empty() or _disc != null or _grille != null:
		tw.tween_method(_set_leaves, 0.0, 1.0, 2.2 if _petals.is_empty() else 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for leaf in _leaves:
		var target := OPEN_ANGLE * (1.0 if leaf.name == "DoorL" else -1.0)
		tw.tween_property(leaf, "rotation:y", target, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _set_leaves(t: float) -> void:
	for leaf in _leaves:
		leaf.rotation.y = OPEN_ANGLE * t * (1.0 if leaf.name == "DoorL" else -1.0)
	for p in _petals:
		var n: Node3D = p["node"]
		var s := maxf(0.04, 1.0 - t)
		n.scale = Vector3.ONE * s
		n.position = (p["pivot"] as Vector3) * (1.0 - s)
		n.visible = t < 0.98
	if _grille != null:  # sinks into the sand; the sun-wheel flares as it goes
		_grille.position.y = -SUN_SINK * t
		_grille.visible = t < 0.999
		_sun_light.light_energy = lerpf(0.15, 2.4, t)
	if _disc != null:  # rolls to its right (+X) without slipping: turn = distance / radius
		_disc.position = VAULT_CENTRE + Vector3(VAULT_ROLL * t, 0, 0)
		_disc.rotation.z = -VAULT_ROLL * t / VAULT_RADIUS


## The vault door's disc: every piece of the round door gathered under one pivot on its centre.
func _collect_disc(m: Node3D) -> void:
	_disc = Node3D.new()
	_disc.name = "Disc"
	_disc.position = VAULT_CENTRE
	var parts: Array[Node] = []
	for pre in VAULT_PARTS:
		parts.append_array(m.find_children(pre + "*", "MeshInstance3D", true, false))
	m.add_child(_disc)
	for n in parts:
		var mi := n as Node3D
		var xf := Interactable._model_xf(m, mi)
		mi.owner = null  # the model's scene root no longer owns it once moved under the pivot (no engine warning)
		mi.get_parent().remove_child(mi)
		_disc.add_child(mi)
		mi.transform = _disc.transform.affine_inverse() * xf


## The sun gate's brass portcullis (bars, cross-bands and a sun disc at its heart) and the lintel's light.
func _build_grille(area: AreaBase) -> void:
	add_child(area._prop_body(KitCatalog.collider(SUN_MODEL)))
	_grille = Node3D.new()
	_grille.name = "Grille"
	add_child(_grille)
	var brass: Material = load("res://assets/environment/materials/AM_BrassWorn.tres")
	var iron: Material = load("res://assets/environment/materials/AM_SootIron.tres")
	for i in SUN_BARS:
		var x := lerpf(-SUN_WIDTH * 0.5 + 0.2, SUN_WIDTH * 0.5 - 0.2, float(i) / float(SUN_BARS - 1))
		_grille.add_child(_bar("Bar", Vector3(0.12, SUN_HEIGHT, 0.12), Vector3(x, SUN_HEIGHT * 0.5, 0), brass))
	for y in [0.5, 2.0, 3.6, 4.7]:
		_grille.add_child(_bar("Band", Vector3(SUN_WIDTH, 0.16, 0.18), Vector3(0, y, 0), iron))
	var disc := MeshInstance3D.new()
	disc.name = "SunDisc"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.75
	cyl.bottom_radius = 0.75
	cyl.height = 0.1
	cyl.radial_segments = 16
	disc.mesh = cyl
	disc.material_override = brass
	disc.rotation.x = PI * 0.5
	disc.position = Vector3(0, 2.8, 0.08)
	_grille.add_child(disc)
	_sun_light = OmniLight3D.new()
	_sun_light.name = "SunLight"
	_sun_light.light_color = SUN_GOLD
	_sun_light.light_energy = 0.15
	_sun_light.omni_range = 9.0
	_sun_light.position = Vector3(0, 5.6, 1.8)
	add_child(_sun_light)


static func _bar(n: String, sz: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = m
	mi.position = at
	return mi


## The sphincter's flesh: every mesh but the root ring. Pivot = a point beyond the petal's centre,
## out towards the ring (the opening is centred 2.4 m up).
func _collect_petals(m: Node3D) -> void:
	var centre := Vector3(0, 2.4, 0)
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.name.contains("Ring") or mi.mesh == null:
			continue
		var c := mi.get_aabb().get_center()
		var out := Vector3(c.x, c.y, 0) - centre
		out.z = 0.0
		var pivot := centre + (out.normalized() * 2.7 if out.length() > 0.05 else Vector3.ZERO)
		pivot.z = c.z
		_petals.append({"node": mi, "pivot": pivot})


func _on_world_changed(_flag: String, _on: bool) -> void:
	if not is_open and conditions_met():
		open()


func _on_item_changed(_id: String, _have: bool) -> void:
	if not is_open and conditions_met():
		open()
