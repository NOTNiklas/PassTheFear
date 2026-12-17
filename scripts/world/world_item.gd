class_name WorldItem
extends Node3D
## An item lying on the ground: rarity-coloured beam + label. Walk close + F, or click its label, to pick up.
## QA-05: the label highlights under the mouse (GameUI shows the item's tooltip compared with the gear
## worn); the loot filter hides the label and beam of low equipment; shards and materials are picked
## up by walking over them (Auto-pickup setting).

## Click-to-pickup reach in metres (the label must be on screen and this close).
const PICKUP_REACH := 7.0
const AUTO_PICKUP_RANGE := 1.4

var item: ItemInstance
var _label: Label3D
var _icon: Sprite3D
var _beam: MeshInstance3D
var _t := 0.0
var prompt_text := ""
## True while the mouse is over the label (GameUI sets it).
var hovered := false:
	set(v):
		if v != hovered:
			hovered = v
			if _label != null:
				_label.outline_modulate = Color(UIPalette.GOLD_200, 0.95) if v else Color(0, 0, 0, 0.9)
				_label.modulate = item.color().lightened(0.35) if v else item.color()
				var f := HOVER_SCALE if v else 1.0
				_label.pixel_size = LABEL_PIXEL * f
				if _icon != null:
					_icon.pixel_size = _icon_pixel * f
const LABEL_PIXEL := 0.0072  # QA-05: ground names a size larger than before (0.006), easier to read and click
const HOVER_SCALE := 1.2
var _icon_pixel := 0.0
var _label_w := 0.0  # label + icon width in label pixels
var _auto_t := 0.0


static func spawn(parent: Node, p_item: ItemInstance, pos: Vector3) -> WorldItem:
	var w := WorldItem.new()
	w.item = p_item
	parent.add_child(w)
	w.global_position = pos
	return w


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("world_item")
	var col := item.color()
	prompt_text = "Pick up " + item.display_name()
	var gem := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var fp := item.footprint()
	bm.size = Vector3(0.18 * fp.x + 0.1, 0.12, 0.18 * fp.y + 0.1)
	gem.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = item.base().icon_color if item.base() != null else col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 0.6
	gem.material_override = m
	gem.position.y = 0.08
	add_child(gem)
	if item.rarity >= ItemInstance.Rarity.RARE or item.base() != null and item.base().item_class in ["currency", "material"]:
		_beam = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.04
		cm.bottom_radius = 0.12
		cm.height = 3.0
		_beam.mesh = cm
		_beam.material_override = Vfx.mat(Color(col, 0.35))
		_beam.position.y = 1.5
		add_child(_beam)
	_label = Label3D.new()
	_label.text = item.display_name() + (" x%d" % item.quantity if item.quantity > 1 else "")
	_label.modulate = col
	_label.outline_modulate = Color(0, 0, 0, 0.9)
	_label.outline_size = 8
	_label.font_size = 26
	_label.pixel_size = LABEL_PIXEL
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.render_priority = 2  # drawn over the item's own light beam
	_label.position.y = 0.55
	add_child(_label)
	_add_label_icon()
	var cls := item.base().item_class if item.base() != null else ""
	if item.rarity >= ItemInstance.Rarity.RARE and cls not in ["currency", "material"]:
		Feedback.play("loot_" + item.rarity_name().to_lower(), global_position)
	elif cls == "material":
		Feedback.play("loot_material", global_position)
	else:
		Sfx.play("pickup", global_position, -14.0)


## Item icon to the left of the name (VS-05): both quads billboard around the same origin and are
## shifted with `offset`, so the pair stays centred and aligned from any camera angle.
func _add_label_icon() -> void:
	var tex := IconLibrary.item(item.base())
	if tex == null:
		return
	var font: Font = _label.font if _label.font != null else ThemeDB.fallback_font
	var text_w := font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _label.font_size).x
	_label_w = text_w
	var fit := float(_label.font_size) * 1.5 / float(maxi(tex.get_width(), tex.get_height()))  # label px per texel
	var icon_w := tex.get_width() * fit
	_icon = Sprite3D.new()
	_icon.texture = tex
	_icon.pixel_size = _label.pixel_size * fit
	_icon_pixel = _icon.pixel_size
	_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_icon.no_depth_test = true
	_icon.render_priority = _label.render_priority
	_icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_icon.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	_icon.shaded = false
	_icon.position = _label.position
	var gap := 6.0
	_label.offset.x = (icon_w + gap) * 0.5
	_icon.offset.x = -(text_w + gap) * 0.5 * _label.pixel_size / _icon.pixel_size
	_label_w = text_w + icon_w + gap
	add_child(_icon)


func _process(delta: float) -> void:
	_t += delta
	var filtered := is_filtered()
	_label.visible = Input.is_action_pressed("show_loot") or Settings.flag("always_show_labels") or hovered or \
		not filtered and (item.rarity >= ItemInstance.Rarity.MAGIC or _cls() == "material" or _near_player())
	if _icon != null:
		_icon.visible = _label.visible
	if _beam != null:
		_beam.visible = not filtered
	_auto_t -= delta
	if _auto_t <= 0.0:
		_auto_t = 0.15
		_try_auto_pickup()


func _cls() -> String:
	return item.base().item_class if item.base() != null else ""


## QA-05 loot filter: tier 1 hides normal equipment, tier 2 normal and magic equipment. Flasks, shards,
## materials and anything rare or better always show.
func is_filtered() -> bool:
	var tier := int(Settings.get_value("loot_filter"))
	return tier > 0 and item.is_equippable() and item.rarity < mini(tier, 2)


## Shards and crafting materials go straight into the bags when walked over (Auto-pickup setting).
func _try_auto_pickup() -> void:
	if not Settings.flag("auto_pickup") or _cls() not in ["currency", "material"]:
		return
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p == null or p.global_position.distance_to(global_position) > AUTO_PICKUP_RANGE:
		return
	if p.has_method("is_dead") and p.call("is_dead"):
		return
	if GameState.inventory.find_free_spot(item).x >= 0:
		interact(p)


## The label's rectangle on screen for `cam` (empty when the label is hidden or behind the camera).
func screen_rect(cam: Camera3D) -> Rect2:
	if cam == null or _label == null or not _label.visible:
		return Rect2()
	var c := _label.global_position
	if cam.is_position_behind(c):
		return Rect2()
	var right := cam.global_transform.basis.x.normalized()
	var up := cam.global_transform.basis.y.normalized()
	var half_w := maxf(_label_w, 60.0) * 0.5 * _label.pixel_size + 0.05
	var half_h := _label.font_size * 0.65 * _label.pixel_size + 0.03
	var a := cam.unproject_position(c - right * half_w + up * half_h)
	var b := cam.unproject_position(c + right * half_w - up * half_h)
	return Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs())


## The ground item whose label is under `screen_pos` (nearest to the camera wins), or null.
static func label_at(tree: SceneTree, cam: Camera3D, screen_pos: Vector2) -> WorldItem:
	var best: WorldItem = null
	var best_d := INF
	for n in tree.get_nodes_in_group("world_item"):
		var w := n as WorldItem
		if w == null or w.is_queued_for_deletion():
			continue
		if w.screen_rect(cam).has_point(screen_pos):
			var d := cam.global_position.distance_to(w.global_position)
			if d < best_d:
				best_d = d
				best = w
	return best


func _near_player() -> bool:
	var p := get_tree().get_first_node_in_group("player") as Node3D
	return p != null and p.global_position.distance_to(global_position) < 6.0


func interact(_by: Node) -> void:
	if GameState.inventory.add(item):
		EventBus.item_picked.emit(item)
		EventBus.message.emit("Picked up " + item.display_name(), item.color())
		Sfx.play("pickup")
		queue_free()
	else:
		EventBus.message.emit("Inventory full", Color(1, 0.4, 0.3))
		EventBus.inventory_full.emit()
