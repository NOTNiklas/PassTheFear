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
## FP-12c: the Archive Gate (ENV_Echo_Arch) – two bronze lattice leaves, each with a clock rosette, close the 4.4 m
## passage before a veil of stilled memory. Opening, the leaves slide ARCHIVE_SLIDE metres back into the piers, the
## veil fades, the arch's stopped clock hands run on (ARCHIVE_TURNS) and its medallion lights. The piers get
## their kit colliders.
var _archive_leaves: Array[Node3D] = []
var _veil: MeshInstance3D
var _clock_hands: Node3D
var _archive_light: OmniLight3D
const ARCHIVE_MODEL := "Echo_Arch"
const ARCHIVE_LEAF := Vector2(2.2, 4.0)
const ARCHIVE_SLIDE := 2.1
const ARCHIVE_TURNS := 3.0
const ARCHIVE_CLOCK := Vector3(0, 8.32, 1.1)
const ARCHIVE_VIOLET := Color(0.62, 0.45, 1.0)
## FP-13c: the Rift Gate (ENV_Rift_Portal) – an oval of void membrane in a ring of hanging stones. Sealed, a dark
## ward lies over the membrane (RIFT_WARD, translucent near-black with a magenta rim light, dim) and the swirl is
## still. Opening, the ward fades, the membrane's swirl and eye (RPSwirl*, RPEye) start to turn about the oval's
## centre (RIFT_CENTRE) and keep turning, and the gate lights magenta. The side stones get their kit colliders.
var _ward: MeshInstance3D
var _swirl: Node3D
var _rift_light: OmniLight3D
const RIFT_MODEL := "Rift_Portal"
const RIFT_CENTRE := Vector3(0, 2.6, 0)
const RIFT_OVAL := Vector2(1.45, 2.1)
const RIFT_SPIN := 0.18
const RIFT_WARD := Color(0.04, 0.02, 0.08, 0.88)
## FP-14c: the Heart Gate (ENV_Heart_Gate) – two great fossil ribs leaning into a pointed arch, a sinew membrane
## stretched between them. Sealed, the membrane hangs shut over the passage and its seam (HGSeam) is dark, a dim
## ember glow behind it. Opening, the seam flares ember-red and the membrane (HGMembrane*, under one pivot at the
## arch's point, HEART_APEX) draws up into the point of the arch and is gone; the arch keeps glowing. The piers get
## their kit colliders. It opens on the Ember Caul and the Marrow Seal (`required_item`, FP-14g).
var _membrane: Node3D
var _seam: Array[MeshInstance3D] = []
var _heart_light: OmniLight3D
const HEART_MODEL := "Heart_Gate"
const HEART_APEX := Vector3(0, 6.2, -0.3)
const HEART_SEAM_DARK := Color(0.16, 0.05, 0.04)


## Builds the gate from `model_name` (an ENV model with DoorL/DoorR). Call while the area is built
## (before the navigation bake); `area` places it under area.props.
func setup(area: AreaBase, model_name: String) -> void:
	var m := area.model(model_name)
	if model_name == "Sunk_Vault_Door":
		_collect_disc(m)  # before the model enters the tree
	elif model_name == ARCHIVE_MODEL:
		_collect_clock_hands(m)
	elif model_name == RIFT_MODEL:
		_collect_swirl(m)
	elif model_name == HEART_MODEL:
		_collect_membrane(m)
	add_child(m)
	for n in ["DoorL", "DoorR"]:
		var leaf := m.find_child(n, true, false) as Node3D
		if leaf != null:
			_leaves.append(leaf)
	if model_name == SUN_MODEL:
		_build_grille(area)
	elif model_name == ARCHIVE_MODEL:
		_build_archive(area)
	elif model_name == RIFT_MODEL:
		_build_rift(area)
	elif model_name == HEART_MODEL:
		_build_heart(area)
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
	elif _veil != null:
		Sfx.play("gate", global_position, 2.0, 0.0)
		Sfx.play("bell", global_position, -4.0)
		Vfx.ring(self, global_position + Vector3(0, 0.2, 0.6), 5.0, ARCHIVE_VIOLET, 1.0)
		Vfx.sparks(self, global_position + Vector3(0, 2.4, 0.2), Color(0.8, 0.72, 1.0), 50, 3.5, 1.4)
		Vfx.sparks(self, global_position + ARCHIVE_CLOCK, AreaBase.ECHO_LAMP_WARM, 24, 2.0, 1.0)
	elif _ward != null:
		Sfx.play("gate", global_position, 2.0, 0.0)
		Sfx.play("waypoint", global_position, -2.0)
		Vfx.ring(self, global_position + Vector3(0, 0.2, 0.6), 5.0, AreaBase.RIFT_MAGENTA, 1.0)
		Vfx.sparks(self, to_global(RIFT_CENTRE + Vector3(0, 0, 0.3)), AreaBase.RIFT_MAGENTA, 50, 3.5, 1.4)
		Vfx.sparks(self, to_global(RIFT_CENTRE + Vector3(0, 0, 0.3)), AreaBase.RIFT_BLUE, 24, 2.0, 1.0)
	elif _membrane != null:
		Sfx.play("death", global_position, 2.0, 0.0)
		Sfx.play("gate", global_position, -2.0)
		Vfx.ring(self, global_position + Vector3(0, 0.2, 0.6), 5.0, AreaBase.HEART_GLOW, 1.0)
		Vfx.sparks(self, to_global(Vector3(0, 3.0, 0.2)), AreaBase.HEART_GLOW, 50, 3.5, 1.4)
		Vfx.sparks(self, to_global(HEART_APEX), AreaBase.HEART_GILT, 24, 2.0, 1.0)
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
	if not _petals.is_empty() or _disc != null or _grille != null or _veil != null or _ward != null \
			or _membrane != null:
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
	if _veil != null:  # the leaves slide into the piers, the veil fades, the clock runs on and its medallion lights
		for leaf in _archive_leaves:
			var side := signf(leaf.get_meta("side", 1.0))
			leaf.position.x = side * (ARCHIVE_LEAF.x * 0.5 + ARCHIVE_SLIDE * t)
		_veil.transparency = t
		_veil.visible = t < 0.999
		if _clock_hands != null:
			_clock_hands.rotation.z = -TAU * ARCHIVE_TURNS * t
		_archive_light.light_energy = lerpf(0.2, 2.2, t)
	if _ward != null:  # the ward fades off the membrane and the gate lights; once open the swirl turns for good
		_ward.transparency = t
		_ward.visible = t < 0.999
		_rift_light.light_energy = lerpf(0.25, 2.4, t)
		if t >= 0.999:
			_spin_swirl()
	if _membrane != null:  # the membrane draws up into the arch's point; the seam flares and the arch glows
		var k := maxf(0.02, 1.0 - t)
		_membrane.scale = Vector3(k, k, 1.0)
		_membrane.visible = t < 0.999
		_heart_light.light_energy = lerpf(0.3, 2.4, t)
		var hot := Vfx.mat(HEART_SEAM_DARK.lerp(AreaBase.HEART_GLOW, t), false)
		for sm in _seam:
			sm.material_override = hot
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


## The Archive Gate: the arch's two clock hands under one pivot on the medallion's centre (before the model
## enters the tree).
func _collect_clock_hands(m: Node3D) -> void:
	_clock_hands = Node3D.new()
	_clock_hands.name = "ClockHands"
	_clock_hands.position = ARCHIVE_CLOCK
	var parts: Array[Node] = m.find_children("EArchClockHand*", "MeshInstance3D", true, false)
	m.add_child(_clock_hands)
	for n in parts:
		var mi := n as Node3D
		var xf := Interactable._model_xf(m, mi)
		mi.owner = null  # the model's scene root no longer owns it once moved under the pivot (no engine warning)
		mi.get_parent().remove_child(mi)
		_clock_hands.add_child(mi)
		mi.transform = _clock_hands.transform.affine_inverse() * xf


## The Archive Gate's seal: two bronze lattice leaves (stiles, rails, bars and a clock rosette each) before a
## translucent violet veil, and the medallion's light (dim while sealed).
func _build_archive(area: AreaBase) -> void:
	add_child(area._prop_body(KitCatalog.collider(ARCHIVE_MODEL)))
	var bronze: Material = load("res://assets/environment/materials/AM_EchoBronze.tres")
	var iron: Material = load("res://assets/environment/materials/AM_EchoIron.tres")
	var w := ARCHIVE_LEAF.x
	var h := ARCHIVE_LEAF.y
	for side in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.name = "LeafL" if side < 0.0 else "LeafR"
		leaf.set_meta("side", side)
		leaf.position = Vector3(side * w * 0.5, 0, 0.3)
		add_child(leaf)
		_archive_leaves.append(leaf)
		for x in [-w * 0.5 + 0.08, w * 0.5 - 0.08]:
			leaf.add_child(_bar("Stile", Vector3(0.16, h, 0.14), Vector3(x, h * 0.5, 0), bronze))
		for y in [0.12, h * 0.5, h - 0.1]:
			leaf.add_child(_bar("Rail", Vector3(w, 0.14, 0.14), Vector3(0, y, 0), bronze))
		for k in 4:
			var x := lerpf(-w * 0.5 + 0.5, w * 0.5 - 0.5, float(k) / 3.0)
			leaf.add_child(_bar("Bar", Vector3(0.07, h - 0.2, 0.07), Vector3(x, h * 0.5, -0.02), iron))
		var rose := MeshInstance3D.new()
		rose.name = "Rosette"
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.52
		cyl.bottom_radius = 0.52
		cyl.height = 0.08
		cyl.radial_segments = 16
		rose.mesh = cyl
		rose.material_override = bronze
		rose.rotation.x = PI * 0.5
		rose.position = Vector3(-side * 0.25, h * 0.62, 0.06)
		leaf.add_child(rose)
		var hand := _bar("RosetteHand", Vector3(0.06, 0.42, 0.04), Vector3(-side * 0.25, h * 0.62 + 0.16, 0.12), iron)
		hand.rotation.z = side * 0.6
		leaf.add_child(hand)
	_veil = MeshInstance3D.new()
	_veil.name = "Veil"
	var vm := BoxMesh.new()
	vm.size = Vector3(4.4, 6.4, 0.04)
	_veil.mesh = vm
	_veil.material_override = Vfx.mat(Color(ARCHIVE_VIOLET, 0.22))
	_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_veil.position = Vector3(0, 3.2, 0.05)
	add_child(_veil)
	_archive_light = OmniLight3D.new()
	_archive_light.name = "ArchiveLight"
	_archive_light.light_color = ARCHIVE_VIOLET.lerp(AreaBase.ECHO_LAMP_WARM, 0.5)
	_archive_light.light_energy = 0.2
	_archive_light.omni_range = 9.0
	_archive_light.position = ARCHIVE_CLOCK + Vector3(0, -0.6, 1.4)
	add_child(_archive_light)


## The Rift Gate: the membrane's swirl arms and dark eye under one pivot on the oval's centre (before the model
## enters the tree), so they can turn once the gate opens.
func _collect_swirl(m: Node3D) -> void:
	_swirl = Node3D.new()
	_swirl.name = "Swirl"
	_swirl.position = RIFT_CENTRE
	var parts: Array[Node] = []
	for pre in ["RPSwirl", "RPEye"]:
		parts.append_array(m.find_children(pre + "*", "MeshInstance3D", true, false))
	m.add_child(_swirl)
	for n in parts:
		var mi := n as Node3D
		var xf := Interactable._model_xf(m, mi)
		mi.owner = null
		mi.get_parent().remove_child(mi)
		_swirl.add_child(mi)
		mi.transform = _swirl.transform.affine_inverse() * xf


## The Rift Gate's seal: a dark oval ward over the membrane and the gate's light (dim magenta while sealed).
func _build_rift(area: AreaBase) -> void:
	add_child(area._prop_body(KitCatalog.collider(RIFT_MODEL)))
	_ward = MeshInstance3D.new()
	_ward.name = "Ward"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 0.05
	cyl.radial_segments = 28
	_ward.mesh = cyl
	_ward.material_override = Vfx.mat(RIFT_WARD)
	_ward.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ward.rotation.x = PI * 0.5
	_ward.scale = Vector3(RIFT_OVAL.x, 1.0, RIFT_OVAL.y)
	_ward.position = RIFT_CENTRE + Vector3(0, 0, 0.12)
	add_child(_ward)
	_rift_light = OmniLight3D.new()
	_rift_light.name = "RiftLight"
	_rift_light.light_color = AreaBase.RIFT_MAGENTA
	_rift_light.light_energy = 0.25
	_rift_light.omni_range = 9.0
	_rift_light.position = RIFT_CENTRE + Vector3(0, 0, 1.2)
	add_child(_rift_light)


## The Heart Gate: the membrane's two faces under one pivot at the arch's point (before the model enters the tree),
## and the seam meshes.
func _collect_membrane(m: Node3D) -> void:
	_membrane = Node3D.new()
	_membrane.name = "Membrane"
	_membrane.position = HEART_APEX
	var parts := m.find_children("HGMembrane*", "MeshInstance3D", true, false)
	for n in m.find_children("HGSeam*", "MeshInstance3D", true, false):
		_seam.append(n as MeshInstance3D)
	m.add_child(_membrane)
	for n in parts:
		var mi := n as Node3D
		var xf := Interactable._model_xf(m, mi)
		mi.owner = null
		mi.get_parent().remove_child(mi)
		_membrane.add_child(mi)
		mi.transform = _membrane.transform.affine_inverse() * xf


## The Heart Gate's seal: the seam dark, a dim ember glow behind the membrane.
func _build_heart(area: AreaBase) -> void:
	add_child(area._prop_body(KitCatalog.collider(HEART_MODEL)))
	var dark := Vfx.mat(HEART_SEAM_DARK, false)
	for sm in _seam:
		sm.material_override = dark
	_heart_light = OmniLight3D.new()
	_heart_light.name = "HeartLight"
	_heart_light.light_color = AreaBase.HEART_GLOW
	_heart_light.light_energy = 0.3
	_heart_light.omni_range = 9.0
	_heart_light.position = Vector3(0, 3.0, 1.2)
	add_child(_heart_light)


## True once the Heart Gate's membrane has drawn up into the arch.
func heart_parted() -> bool:
	return _membrane != null and not _membrane.visible


## True while the open Rift Gate's swirl turns.
func rift_spinning() -> bool:
	return _swirl != null and _swirl.has_meta("spinning")


func _spin_swirl() -> void:
	if _swirl == null or _swirl.has_meta("spinning"):
		return
	_swirl.set_meta("spinning", true)
	var tw := _swirl.create_tween().set_loops()
	tw.tween_property(_swirl, "rotation:z", -TAU, 1.0 / RIFT_SPIN).as_relative()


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
