class_name DamageNumbers
extends Node3D
## Floating combat text driven by EventBus.damage_number.

const TYPE_COLORS := {
	"physical": Color(0.95, 0.92, 0.85), "fire": Color(1.0, 0.55, 0.2), "cold": Color(0.55, 0.8, 1.0),
	"lightning": Color(1.0, 0.95, 0.4), "chaos": Color(0.8, 0.4, 1.0),
}
var _count := 0


func _ready() -> void:
	EventBus.damage_number.connect(_on_number)
	EventBus.reaction_triggered.connect(_on_reaction)


## Reaction name popup: larger, in the reaction colour.
func _on_reaction(pos: Vector3, text: String, color: Color) -> void:
	_on_number(pos, -1.0, true, text, false)
	var l := get_child(get_child_count() - 1) as Label3D
	if l != null and l.text == text:
		l.modulate = color


func _on_number(pos: Vector3, amount: float, is_crit: bool, dtype: String, to_player: bool) -> void:
	if _count > 40:
		return
	if amount >= 0.0 and not Settings.flag("damage_numbers"):
		return  # QA-05: the Damage numbers setting (reaction names still show)
	var l := Label3D.new()
	if amount < 0.0:
		l.text = dtype
		l.modulate = Color(0.8, 0.8, 0.8)
	else:
		l.text = str(int(round(amount))) + ("!" if is_crit else "")
		l.modulate = Color(1.0, 0.25, 0.2) if to_player else TYPE_COLORS.get(dtype, Color.WHITE)
	l.font_size = 40 if is_crit else 30
	l.pixel_size = 0.006
	l.outline_size = 10
	l.outline_modulate = Color(0, 0, 0, 0.85)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 5
	add_child(l)
	_count += 1
	l.global_position = pos + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position:y", l.global_position.y + 1.3, 0.8).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.35)
	if is_crit:
		l.scale = Vector3.ONE * 1.6
		tw.tween_property(l, "scale", Vector3.ONE, 0.2)
	tw.chain().tween_callback(func():
		_count -= 1
		l.queue_free())
