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


## Builds the gate from `model_name` (an ENV model with DoorL/DoorR). Call while the area is built
## (before the navigation bake); `area` places it under area.props.
func setup(area: AreaBase, model_name: String) -> void:
	var m := area.model(model_name)
	add_child(m)
	for n in ["DoorL", "DoorR"]:
		var leaf := m.find_child(n, true, false) as Node3D
		if leaf != null:
			_leaves.append(leaf)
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
	return required_item == "" or GameState.has_quest_item(required_item)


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
	Sfx.play("gate", global_position)
	if open_text != "":
		EventBus.message.emit(open_text, Color(1.0, 0.8, 0.45))
	var tw := create_tween().set_parallel(true)
	for leaf in _leaves:
		var target := OPEN_ANGLE * (1.0 if leaf.name == "DoorL" else -1.0)
		tw.tween_property(leaf, "rotation:y", target, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _set_leaves(t: float) -> void:
	for leaf in _leaves:
		leaf.rotation.y = OPEN_ANGLE * t * (1.0 if leaf.name == "DoorL" else -1.0)


func _on_world_changed(_flag: String, _on: bool) -> void:
	if not is_open and conditions_met():
		open()


func _on_item_changed(_id: String, _have: bool) -> void:
	if not is_open and conditions_met():
		open()
