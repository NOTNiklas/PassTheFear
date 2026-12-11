class_name SkillSlot
extends Control
## One skill-bar button: glyph, key hint, cooldown sweep, mana warning.

var key_text := ""
var glyph := ""
## Drawn instead of the glyph when set (IconLibrary).
var icon: Texture2D
var color := Color(0.5, 0.5, 0.5)
var cd_ratio := 0.0
var cd_left := 0.0
var no_mana := false
var count := -1
var empty := true


func _init() -> void:
	custom_minimum_size = Vector2(64, 64)
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0.05, 0.045, 0.045, 0.95))
	if not empty:
		var f := get_theme_default_font()
		if icon != null:
			draw_rect(r.grow(-4), Color(0.06, 0.05, 0.045))
			IconLibrary.draw_fit(self, icon, r.grow(-5))
		else:
			draw_rect(r.grow(-4), color.darkened(0.55))
			var fs := 30
			var w := f.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string_outline(f, Vector2((size.x - w) * 0.5, size.y * 0.5 + 11), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
				5, Color(0, 0, 0, 0.8))
			draw_string(f, Vector2((size.x - w) * 0.5, size.y * 0.5 + 11), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
				color.lightened(0.45))
		if cd_ratio > 0.0:
			var pts := PackedVector2Array([size * 0.5])
			var steps := 24
			for i in steps + 1:
				var a := -PI * 0.5 + TAU * cd_ratio * i / steps
				pts.append(size * 0.5 + Vector2(cos(a), sin(a)) * size.x * 0.75)
			draw_colored_polygon(_clip(pts), Color(0, 0, 0, 0.65))
			var t := "%.1f" % cd_left
			var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			draw_string_outline(f, Vector2((size.x - tw) * 0.5, size.y * 0.5 + 6), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
				4, Color.BLACK)
			draw_string(f, Vector2((size.x - tw) * 0.5, size.y * 0.5 + 6), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
		if no_mana:
			draw_rect(r.grow(-4), Color(0.1, 0.2, 0.8, 0.35))
		if count >= 0:
			var ct := str(count)
			draw_string_outline(f, Vector2(size.x - 18, size.y - 6), ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color.BLACK)
			draw_string(f, Vector2(size.x - 18, size.y - 6), ct, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	draw_rect(r, UIKit.EDGE, false, 2.0)
	var kf := get_theme_default_font()
	draw_string_outline(kf, Vector2(4, 15), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color.BLACK)
	draw_string(kf, Vector2(4, 15), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UIKit.GOLD)


func _clip(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(Vector2(clamp(p.x, 4, size.x - 4), clamp(p.y, 4, size.y - 4)))
	return out
