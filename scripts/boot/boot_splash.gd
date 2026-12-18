class_name BootSplash
extends Control
## QA-02: the first scene the game runs (application/run/main_scene). A studio card – the Ashen Covenant
## crest and wordmark with a "Made with Godot Engine" credit – fades in over drifting embers, holds and
## fades out, then SceneRouter cross-fades into the main menu. Any key, click or pad button skips to the
## fade-out. Behind the card a hidden 3D rig draws every common combat effect once (telegraph shapes,
## Vfx kinds, lit and unlit) so their shaders compile here rather than in the first fight, and the main
## menu loads on a loader thread meanwhile. See documentation/production/LAUNCH.md.

signal finished

const NEXT := "res://scenes/ui/main_menu.tscn"
const DELAY := 0.35
const FADE_IN := 1.0
const HOLD := 1.9
const FADE_OUT := 0.75
const SKIP_FADE := 0.3
## Frames the warm-up rig must have been drawn before the card may leave.
const WARM_FRAMES := 6

## False in tests: emit `finished` but do not change the scene.
var hand_off := true
var state := "intro"  # intro -> out -> done
var skipped := false
var warm_frames := 0
var warm_kinds: Array[String] = []
var _card: Control
var _crest: CovenantCrest
var _warm: Node3D
var _tween: Tween


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	Settings.suspend_ui_scale(true)
	_build_warmup()
	_build_card()
	ResourceLoader.load_threaded_request(NEXT, "PackedScene")
	_card.modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_interval(DELAY)
	_tween.tween_property(_card, "modulate:a", 1.0, FADE_IN).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_tween.tween_interval(HOLD)
	_tween.tween_callback(_leave.bind(FADE_OUT))


func _process(_delta: float) -> void:
	if _warm != null:
		warm_frames += 1


func _input(event: InputEvent) -> void:
	if state != "intro":
		return
	var pressed := (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo) \
		or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) \
		or (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed)
	if pressed:
		get_viewport().set_input_as_handled()
		skip()


## Jumps to the fade-out (any key / click / pad button).
func skip() -> void:
	if state != "intro":
		return
	skipped = true
	_leave(SKIP_FADE)


func _leave(fade: float) -> void:
	if state != "intro":
		return
	state = "out"
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_card, "modulate:a", 0.0, fade * _card.modulate.a).set_ease(Tween.EASE_IN)
	await _tween.finished
	_card.visible = false
	for i in 2:  # the hand-off reads back the last drawn frame: make sure it shows the bare backdrop
		await get_tree().process_frame
	while warm_frames < WARM_FRAMES:
		await get_tree().process_frame
	_clear_warmup()
	state = "done"
	finished.emit()
	if hand_off:
		SceneRouter.go_to(NEXT)


# --- card ---------------------------------------------------------------------------------------------

func _build_card() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.025, 0.03)  # the main menu's backdrop colour: the cross-fade stays dark
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_card = Control.new()
	_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	var glow := TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([Color(0.55, 0.22, 0.08, 0.32), Color(0, 0, 0, 0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 256
	gt.height = 256
	glow.texture = gt
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin(glow, Vector2(0.5, 0.5), Vector2(1100, 760), Vector2(0, -40))
	_card.add_child(glow)
	_card.add_child(_embers())
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(col)
	_crest = CovenantCrest.new()
	_crest.custom_minimum_size = Vector2(250, 250)
	_crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(_crest)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 18)
	col.add_child(gap)
	var word := Label.new()
	word.text = "ASHEN COVENANT"
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var f := UITheme.font("display").duplicate() as FontVariation
	f.spacing_glyph = 10
	word.add_theme_font_override("font", f)
	word.add_theme_font_size_override("font_size", 64)
	word.add_theme_color_override("font_color", UIPalette.GOLD_200)
	word.add_theme_color_override("font_shadow_color", Color(0.9, 0.35, 0.08, 0.35))
	word.add_theme_constant_override("shadow_offset_x", 0)
	word.add_theme_constant_override("shadow_offset_y", 0)
	word.add_theme_constant_override("shadow_outline_size", 14)
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(word)
	col.add_child(_rule())
	col.reset_size()
	_pin(col, Vector2(0.5, 0.5), col.get_combined_minimum_size(), Vector2(0, -20))
	var credit := Label.new()
	credit.text = "Made with Godot Engine"
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.add_theme_font_override("font", UITheme.font("body"))
	credit.add_theme_font_size_override("font_size", 16)
	credit.add_theme_color_override("font_color", Color(UIPalette.ASH_300, 0.8))
	_pin(credit, Vector2(0.5, 1.0), Vector2(400, 24), Vector2(0, -68))
	credit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(credit)


## Anchors `c` at `anchor` (fractions of the card) with its centre offset by `off` pixels.
static func _pin(c: Control, anchor: Vector2, sz: Vector2, off: Vector2) -> void:
	c.anchor_left = anchor.x
	c.anchor_right = anchor.x
	c.anchor_top = anchor.y
	c.anchor_bottom = anchor.y
	c.offset_left = off.x - sz.x * 0.5
	c.offset_right = off.x + sz.x * 0.5
	c.offset_top = off.y - sz.y * 0.5
	c.offset_bottom = off.y + sz.y * 0.5


## A thin bronze rule with a centre diamond under the wordmark.
func _rule() -> Control:
	var r := _Rule.new()
	r.custom_minimum_size = Vector2(520, 22)
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _embers() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 46
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.position = Vector2(800, 960)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(820, 20)
	p.direction = Vector2(0, -1)
	p.spread = 18.0
	p.gravity = Vector2(0, -6)
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 110.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.6
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(1, 0.6, 0.25, 0), Color(1, 0.62, 0.28, 0.8),
		Color(0.95, 0.35, 0.12, 0.45), Color(0.6, 0.15, 0.05, 0)])
	p.color_ramp = ramp
	return p


# --- shader warm-up -----------------------------------------------------------------------------------

## A camera and light only this scene uses, with one of every common effect in front of it. The card's
## opaque backdrop covers it; the GPU still draws (and so compiles) every material once.
func _build_warmup() -> void:
	_warm = Node3D.new()
	_warm.name = "Warmup"
	add_child(_warm)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 7, 9)
	_warm.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3.ZERO)
	cam.current = true
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	_warm.add_child(sun)
	var specs := [["circle", "fire"], ["ring", "cold"], ["cone", "chaos"], ["line", "lightning"],
		["circle", "physical"]]
	for i in specs.size():
		var s: Array = specs[i]
		var t := Telegraph.spawn(_warm, Vector3(-4.0 + 2.0 * i, 0, 0), Vector3.FORWARD, str(s[0]), 3600.0,
			{"radius": 1.0, "length": 2.0, "width": 1.0, "damage_type": str(s[1])})
		t._t = 1800.0  # mid-sweep: every branch of the shader is live
		warm_kinds.append("telegraph_" + str(s[0]))
	var lit := MeshInstance3D.new()
	lit.mesh = BoxMesh.new()
	lit.position = Vector3(0, 0.5, -2)
	_warm.add_child(lit)
	warm_kinds.append("lit")
	# pooled combat effects: only when this is the running scene (Vfx spawns into the current scene)
	if get_tree().current_scene == self:
		var c := Color(1.0, 0.5, 0.2)
		Vfx.flash(self, Vector3(-3, 0.5, 1), 0.6, c, 0.6)
		Vfx.ring(self, Vector3(-1, 0.1, 1), 0.8, c, 0.6)
		Vfx.sparks(self, Vector3(1, 0.5, 1), c, 8)
		Vfx.arc(self, Vector3(3, 0.2, 1), Vector3.FORWARD, 1.2, 120.0, c)
		Vfx.beam(self, Vector3(-3, 0.5, 2), Vector3(3, 0.5, 2), c, 0.12, 0.6)
		Vfx.streak(self, Vector3(-3, 0.3, 3), Vector3(3, 0.3, 3), c, 0.5, 0.6)
		Vfx.pillar(self, Vector3(0, 0, 1), 2.0, c, 0.6)
		Vfx.lightning(self, Vector3(-2, 1, 0), Vector3(2, 1, 0), Color(1, 0.9, 0.4))
		Vfx.ground_decal(self, Vector3(2, 0, -1), 0.8, c, 0.6)
		warm_kinds.append_array(["flash", "ring", "sparks", "arc", "beam", "streak", "pillar", "lightning", "decal"])


func _clear_warmup() -> void:
	if _warm != null:
		_warm.queue_free()
		_warm = null


class _Rule extends Control:
	func _draw() -> void:
		var y := size.y * 0.5
		var cx := size.x * 0.5
		var gold := Color(UIPalette.GOLD_200, 0.75)
		var bronze := Color(UIPalette.BRONZE_500, 0.0)
		var steps := 16
		for side in [-1.0, 1.0]:
			for i in steps:
				var a := float(i) / steps
				var b := float(i + 1) / steps
				var x0: float = cx + side * (14.0 + (cx - 14.0) * a)
				var x1: float = cx + side * (14.0 + (cx - 14.0) * b)
				draw_line(Vector2(x0, y), Vector2(x1, y), gold.lerp(bronze, a), 1.0, true)
		var d := 6.0
		draw_colored_polygon(PackedVector2Array([Vector2(cx, y - d), Vector2(cx + d, y), Vector2(cx, y + d),
			Vector2(cx - d, y)]), UIPalette.EMBER_300)
