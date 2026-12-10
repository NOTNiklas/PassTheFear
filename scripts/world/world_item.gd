class_name WorldItem
extends Node3D
## An item lying on the ground: rarity-coloured beam + label. Click or walk + F to pick up.

var item: ItemInstance
var _label: Label3D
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
	var cls := item.base().item_class if item.base() != null else ""
	if item.rarity >= ItemInstance.Rarity.RARE and cls not in ["currency", "material"]:
		Feedback.play("loot_" + item.rarity_name().to_lower(), global_position)
	elif cls == "material":
		Feedback.play("loot_material", global_position)
	else:
		Sfx.play("pickup", global_position, -14.0)


func _process(delta: float) -> void:
	_t += delta
	_label.visible = Input.is_action_pressed("show_loot") or item.rarity >= ItemInstance.Rarity.MAGIC or \
		(item.base() != null and item.base().item_class == "material") or _near_player()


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
