class_name Orb
extends Control
## Life/mana globe drawn procedurally.

var fill := 1.0
var color := Color(0.75, 0.08, 0.08)
var text := ""
var reserved_text := ""


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5
	var c := size * 0.5
	draw_circle(c, r + 6, UIPalette.SOOT_900)
	draw_circle(c, r + 5, UIPalette.BRONZE_700)
	draw_circle(c, r, Color(0.04, 0.03, 0.03))
	# liquid: horizontal slices clipped to the circle
	var top := c.y + r - 2.0 * r * clampf(fill, 0.0, 1.0)
	var y := top
	while y < c.y + r:
		var dy := y - c.y
		var half := sqrt(maxf(0.0, r * r - dy * dy))
		var k := (y - (c.y - r)) / (2.0 * r)
		draw_line(Vector2(c.x - half, y), Vector2(c.x + half, y), color.darkened(0.35 * k).lerp(color.lightened(0.15), 0.0), 1.5)
		y += 1.0
	draw_arc(c, r + 2.5, PI * 0.75, PI * 1.75, 48, UIPalette.BRONZE_300, 2.0, true)  # lit top-left rim
	draw_arc(c, r + 2.5, PI * 1.75, PI * 2.75, 48, UIPalette.BRONZE_500, 2.0, true)
	draw_arc(c, r, 0, TAU, 64, UIPalette.SOOT_900, 1.5, true)
	draw_arc(c + Vector2(-r * 0.25, -r * 0.3), r * 0.45, PI * 1.1, PI * 1.6, 16, Color(1, 1, 1, 0.18), 3.0, true)
	if text != "":
		var f := get_theme_default_font()
		var fs := 16
		var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(f, Vector2(c.x - w * 0.5, c.y + 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color.BLACK)
		draw_string(f, Vector2(c.x - w * 0.5, c.y + 6), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


func set_values(cur: float, maxv: float) -> void:
	fill = cur / maxf(maxv, 1.0)
	text = "%d/%d" % [int(cur), int(maxv)]
	queue_redraw()
