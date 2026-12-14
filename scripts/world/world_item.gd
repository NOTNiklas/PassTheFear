class_name WorldItem
extends Node3D
## An item lying on the ground: rarity-coloured beam + label. Click or walk + F to pick up.

var item: ItemInstance
var _label: Label3D
var _icon: Sprite3D
var _beam: MeshInstance3D
var _t := 0.0
var prompt_text := ""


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
	_label.pixel_size = 0.006
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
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
	var fit := float(_label.font_size) * 1.5 / float(maxi(tex.get_width(), tex.get_height()))  # label px per texel
	var icon_w := tex.get_width() * fit
	_icon = Sprite3D.new()
	_icon.texture = tex
	_icon.pixel_size = _label.pixel_size * fit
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
	add_child(_icon)


func _process(delta: float) -> void:
	_t += delta
	_label.visible = Input.is_action_pressed("show_loot") or item.rarity >= ItemInstance.Rarity.MAGIC or \
		(item.base() != null and item.base().item_class == "material") or _near_player()
	if _icon != null:
		_icon.visible = _label.visible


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
