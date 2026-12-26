class_name LoadingScreen
extends Control
## QA-02: the area loading screen SceneRouter shows over the outgoing scene while the next area loads
## (ResourceLoader threaded) and draws its first frames. Full-bleed region art with a slow push-in,
## the area name and region, a rotating gameplay tip and a real progress bar (target from the loader,
## eased on screen). See documentation/production/LAUNCH.md.

const ART_DIR := "res://assets/ui/loading/"
const TIP_SECONDS := 6.5
const REGIONS := {"hub": "Region I  ·  The Ashmark", "thornwatch": "Region II  ·  The Bloodwood",
	"saltmere": "Region III  ·  The Sunken Crown", "emberrest": "Region IV  ·  The Ember Waste",
	"lampwick": "Region V  ·  The City of Echoes", "meridian_watch": "Region VI  ·  The Rift",
	"hearthdeep": "Region VII  ·  The Heart Beneath the World"}
const MARGIN := 96.0

var area_id := ""
var target := 0.0  # 0..1 from the loader
var shown := 0.0  # eased value the bar draws
var tip_index := -1
var _art: TextureRect
var _title: Label
var _region: Label
var _tip: Label
var _tip_head: Label
var _pct: Label
var _bar: _Bar
var _tip_t := 0.0
var _zoom_t := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP  # swallow clicks while loading
	_rng.randomize()
	var bg := ColorRect.new()
	bg.color = UIPalette.SOOT_900
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_art = TextureRect.new()
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.modulate = Color(0.78, 0.74, 0.7)
	add_child(_art)
	add_child(_gradient(true))
	add_child(_gradient(false))
	_title = UIKit.label("", 64, UIKit.GOLD)
	_region = UIKit.label("", 20, UIPalette.BONE_200)
	_tip_head = UIKit.label("TIP", 15, UIPalette.EMBER_300)
	_tip = UIKit.label("", 20, UIPalette.BONE_200)
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pct = UIKit.label("", 15, UIKit.DIM)
	_pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for l in [_title, _region, _tip_head, _tip, _pct]:
		(l as Label).mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
	_title.add_theme_constant_override("outline_size", 10)
	_title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	_tip_head.add_theme_font_override("font", UITheme.font("body"))
	_bar = _Bar.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar)
	resized.connect(_layout)
	_layout()


## Fills the screen for `id` (an area id of SceneRouter.AREAS) and resets the bar.
func setup(id: String) -> void:
	area_id = id
	_title.text = SceneRouter.area_name(id)
	var region: String = REGIONS.get(SceneRouter.hub_of(id), "")
	var lvl := "Area level %d" % SceneRouter.area_level(id)
	_region.text = lvl if region == "" else "%s      %s" % [region, lvl]
	_art.texture = art_for(id)
	_art.visible = _art.texture != null
	_zoom_t = 0.0
	target = 0.0
	shown = 0.0
	_next_tip()
	_layout()
	_apply()


## The backdrop of an area: assets/ui/loading/<id>.jpg, else its region hub's, else null.
static func art_for(id: String) -> Texture2D:
	for cand in [id, SceneRouter.hub_of(id)]:
		var p := ART_DIR + str(cand) + ".jpg"
		if ResourceLoader.exists(p):
			return load(p) as Texture2D
	return null


func set_progress(p: float) -> void:
	target = maxf(target, clampf(p, 0.0, 1.0))


## True once the bar on screen has caught up with a finished load.
func bar_full() -> bool:
	return shown >= 0.995


func _process(delta: float) -> void:
	# ease towards the loader's value; never stall completely so the bar always feels alive
	var speed := 2.4 if target >= 1.0 else 1.6
	shown = minf(target, shown + maxf((target - shown) * speed * delta * 3.0, 0.12 * delta))
	if target >= 1.0 and shown > 0.98:
		shown = 1.0
	_tip_t += delta
	if _tip_t >= TIP_SECONDS:
		_tip_t = 0.0
		var tw := create_tween()
		tw.tween_property(_tip, "modulate:a", 0.0, 0.3)
		tw.tween_callback(_next_tip)
		tw.tween_property(_tip, "modulate:a", 1.0, 0.4)
	_zoom_t += delta
	var z := 1.0 + 0.05 * clampf(_zoom_t / 14.0, 0.0, 1.0)
	_art.pivot_offset = _art.size * 0.5
	_art.scale = Vector2(z, z)
	_apply()


func _apply() -> void:
	_bar.value = shown
	_bar.queue_redraw()
	_pct.text = "%d%%" % int(round(shown * 100.0))


func _next_tip() -> void:
	tip_index = LoadingTips.pick(_rng, tip_index)
	_tip.text = LoadingTips.TIPS[tip_index]


func _layout() -> void:
	var s := size if size.x > 1.0 else Vector2(1600, 900)
	var bottom := s.y
	_bar.position = Vector2(MARGIN, bottom - 58.0)
	_bar.size = Vector2(s.x - MARGIN * 2.0, 10.0)
	_pct.position = Vector2(s.x - MARGIN - 120.0, bottom - 90.0)
	_pct.size = Vector2(120, 24)
	_tip_head.position = Vector2(MARGIN, bottom - 168.0)
	_tip.position = Vector2(MARGIN, bottom - 146.0)
	_tip.size = Vector2(minf(980.0, s.x - MARGIN * 2.0 - 160.0), 60)
	_title.position = Vector2(MARGIN - 4.0, bottom - 300.0)
	_region.position = Vector2(MARGIN, bottom - 214.0)


## Darkening layers: a bottom gradient for the text and a soft vignette.
static func _gradient(bottom: bool) -> TextureRect:
	var g := Gradient.new()
	var tex := GradientTexture2D.new()
	tex.width = 256
	tex.height = 256
	if bottom:
		g.offsets = PackedFloat32Array([0.0, 0.42, 0.72, 1.0])
		g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.02, 0.015, 0.01, 0.05),
			Color(0.02, 0.015, 0.01, 0.72), Color(0.02, 0.015, 0.01, 0.95)])
		tex.fill_from = Vector2(0.5, 0.0)
		tex.fill_to = Vector2(0.5, 1.0)
	else:
		g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.12), Color(0, 0, 0, 0.7)])
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.45)
		tex.fill_to = Vector2(1.15, 1.05)
	tex.gradient = g
	var r := TextureRect.new()
	r.texture = tex
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Thin progress bar: dark track with a bronze hairline, ember fill with a bright moving head.
class _Bar extends Control:
	var value := 0.0

	func _draw() -> void:
		var h := 4.0
		var y := (size.y - h) * 0.5
		draw_rect(Rect2(0, y - 1.0, size.x, h + 2.0), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(0, y, size.x, h), Color(UIPalette.SOOT_600, 0.9))
		draw_line(Vector2(0, y + h + 1.5), Vector2(size.x, y + h + 1.5), Color(UIPalette.BRONZE_500, 0.45), 1.0)
		var w := size.x * clampf(value, 0.0, 1.0)
		if w <= 0.5:
			return
		var steps := 24
		for i in steps:
			var a := float(i) / steps
			var b := float(i + 1) / steps
			var col := UIPalette.EMBER_500.lerp(UIPalette.EMBER_300, a * a)
			draw_rect(Rect2(w * a, y, w * (b - a) + 0.5, h), col)
		var head := Vector2(w, y + h * 0.5)
		for i in 6:
			draw_circle(head, 3.0 + i * 2.2, Color(UIPalette.EMBER_300, 0.09))
		draw_circle(head, 2.6, Color(1.0, 0.93, 0.78))
