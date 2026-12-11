class_name UILayout
extends RefCounted
## Keeps the code-built UI on screen at any interface scale and aspect ratio.
## Every HUD element and panel is designed at a position in the 1600x900 layout. `pin` remembers
## that position; `relayout` moves each pinned control so it keeps its distance to the nearest
## screen edge (left/centre/right by thirds, same for top/middle/bottom) in the current visible
## canvas, then clamps it fully on screen. The visible canvas shrinks when `Settings.ui_scale`
## grows (root content_scale_factor) and widens on ultrawide windows, so nothing drifts off.

const DESIGN := Vector2(1600, 900)
const META := "ui_design_pos"
const META_ANCHOR := "ui_anchor"
const AUTO := Vector2(-1, -1)


## Registers `c` at `design_pos` (layout coordinates) and places it for the current canvas.
## `anchor` (0 = left/top, 0.5 = centre, 1 = right/bottom per axis) is worked out from the
## element's centre when left at AUTO; give it for labels whose size changes with their text.
static func pin(c: Control, design_pos: Vector2, anchor: Vector2 = AUTO) -> void:
	c.set_meta(META, design_pos)
	c.set_meta(META_ANCHOR, anchor)
	c.position = design_pos
	if c.is_inside_tree():
		c.position = place(design_pos, size_of(c), c.get_viewport_rect().size, anchor)


static func size_of(c: Control) -> Vector2:
	var s := c.size
	var m := c.get_combined_minimum_size()
	return Vector2(maxf(s.x, m.x), maxf(s.y, m.y))


## Position for an element of `elem_size` designed at `design_pos`, in a canvas of `view`.
static func place(design_pos: Vector2, elem_size: Vector2, view: Vector2, anchor: Vector2 = AUTO) -> Vector2:
	var a := anchor
	if a.x < 0.0:
		var centre := design_pos + elem_size * 0.5
		a = Vector2(_axis(centre.x, DESIGN.x), _axis(centre.y, DESIGN.y))
	var p := design_pos + (view - DESIGN) * a
	p.x = clampf(p.x, 0.0, maxf(0.0, view.x - elem_size.x))
	p.y = clampf(p.y, 0.0, maxf(0.0, view.y - elem_size.y))
	return p


static func _axis(v: float, full: float) -> float:
	if v < full / 3.0:
		return 0.0
	if v > full * 2.0 / 3.0:
		return 1.0
	return 0.5


## Re-places every pinned control under `root` for a canvas of `view`.
static func relayout(root: Node, view: Vector2) -> void:
	for c in pinned(root):
		var ctl := c as Control
		ctl.position = place(ctl.get_meta(META), size_of(ctl), view, ctl.get_meta(META_ANCHOR, AUTO))


static func pinned(root: Node) -> Array:
	var out: Array = []
	if root is Control and (root as Control).has_meta(META):
		out.append(root)
	for ch in root.get_children():
		out.append_array(pinned(ch))
	return out
