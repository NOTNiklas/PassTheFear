class_name CovenantCrest
extends Control
## QA-02: the Ashen Covenant crest, drawn in code so it stays sharp at any size (boot card, loading
## screen, window icon via tools/preview/launch_shots.gd MODE=icon). An original mark: a double oath ring with
## seven notches (the seven who swore the covenant), a downward blade through it and an ember flame
## held where blade and ring meet. `glow` (0..1) brightens the ember; `flicker` animates it.

@export var glow := 1.0
@export var flicker := true
## Dark disc inside the ring (the window icon needs it on light task bars).
@export var backdrop := false
@export var ring_color := Color("#dfb56c")
@export var metal_color := Color("#b8915a")
@export var dark_color := Color("#3e2c19")
@export var ember_hot := Color("#ffe2a8")
@export var ember_mid := Color("#ff8a3a")
@export var ember_deep := Color("#b8321a")
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(flicker)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 * 0.94
	var w := maxf(1.0, r / 48.0)
	var f := 1.0
	if flicker:
		f = 1.0 + 0.035 * sin(_time * 7.3) + 0.02 * sin(_time * 12.9 + 1.7)
	if backdrop:
		draw_circle(c, r * 0.86, Color("#14110e"))
	# soft ember halo
	for i in 12:
		draw_circle(c + Vector2(0, r * 0.05), r * (0.7 - 0.05 * i) * f, Color(ember_mid, 0.03 * glow))
	# oath ring: outer and inner circle, seven notches
	draw_arc(c, r * 0.86, 0.0, TAU, 128, ring_color, w * 2.2, true)
	draw_arc(c, r * 0.75, 0.0, TAU, 128, metal_color, w, true)
	for i in 7:
		var a := -PI * 0.5 + TAU * (i + 0.5) / 7.0
		var dir := Vector2(cos(a), sin(a))
		var p := c + dir * r * 0.805
		var n := Vector2(-dir.y, dir.x) * r * 0.03
		var d := dir * r * 0.045
		draw_colored_polygon(PackedVector2Array([p - d, p + n, p + d, p - n]), ring_color)
	# the blade, point down, piercing the ring
	var gy := -r * 0.46
	var bw := r * 0.085
	var blade := PackedVector2Array([c + Vector2(-bw, gy), c + Vector2(bw, gy), c + Vector2(bw * 0.78, r * 0.62),
		c + Vector2(0, r * 1.04), c + Vector2(-bw * 0.78, r * 0.62)])
	draw_colored_polygon(blade, dark_color)
	draw_polyline(_closed(blade), metal_color, w, true)
	draw_line(c + Vector2(0, gy + r * 0.06), c + Vector2(0, r * 0.8), Color(ring_color, 0.6), maxf(1.0, w * 0.7), true)
	# grip and pommel
	var grip := PackedVector2Array([c + Vector2(-bw * 0.45, gy), c + Vector2(bw * 0.45, gy),
		c + Vector2(bw * 0.4, -r * 0.8), c + Vector2(-bw * 0.4, -r * 0.8)])
	draw_colored_polygon(grip, dark_color)
	draw_polyline(_closed(grip), metal_color, w, true)
	var pm := c + Vector2(0, -r * 0.88)
	var pd := r * 0.07
	var pommel := PackedVector2Array([pm + Vector2(0, -pd), pm + Vector2(pd * 0.8, 0), pm + Vector2(0, pd),
		pm + Vector2(-pd * 0.8, 0)])
	draw_colored_polygon(pommel, ring_color)
	# guard: down-swept wings
	var guard := PackedVector2Array([c + Vector2(-r * 0.4, gy + r * 0.1), c + Vector2(-r * 0.3, gy - r * 0.05),
		c + Vector2(0, gy - r * 0.08), c + Vector2(r * 0.3, gy - r * 0.05), c + Vector2(r * 0.4, gy + r * 0.1),
		c + Vector2(r * 0.26, gy + r * 0.035), c + Vector2(0, gy + r * 0.05), c + Vector2(-r * 0.26, gy + r * 0.035)])
	draw_colored_polygon(guard, dark_color)
	draw_polyline(_closed(guard), ring_color, w * 1.2, true)
	# ember flame held on the blade
	var base := c + Vector2(0, r * 0.36)
	_flame(base, r * 0.62 * f, r * 0.36, ember_deep, 1.0)
	_flame(base + Vector2(0, -r * 0.01), r * 0.46 * f, r * 0.27, ember_mid, 1.0)
	_flame(base + Vector2(0, -r * 0.02), r * 0.27 * f, r * 0.16, ember_hot, clampf(glow, 0.3, 1.0))


## A teardrop flame: pointed top, round bottom resting on `base`, `h` tall and `wd` wide.
func _flame(base: Vector2, h: float, wd: float, col: Color, alpha: float) -> void:
	var pts := PackedVector2Array()
	var steps := 40
	for i in steps:
		var a := TAU * float(i) / steps
		var x := sin(a) * pow(absf(sin(a * 0.5)), 1.3)
		var y := -cos(a)  # -1 top (point) .. 1 bottom (round)
		var sway := 0.08 * (1.0 - y) * sin(_time * 3.1) if flicker else 0.0
		pts.append(base + Vector2((x * 0.5 + sway * 0.3) * wd * 2.0, (y - 1.0) * 0.5 * h))
	draw_colored_polygon(pts, Color(col, alpha))


static func _closed(p: PackedVector2Array) -> PackedVector2Array:
	var out := p.duplicate()
	out.append(p[0])
	return out
