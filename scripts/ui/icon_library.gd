class_name IconLibrary
extends RefCounted
## Resolves the icon texture of items, skills, supports and statuses (VS-05, STYLE_GUIDE.md §6).
##
## Order: the resource's own `icon` export (an explicit override) → the convention path
## `res://assets/ui/icons/<kind>/<id>.png` → null. Callers draw the letter glyph when this
## returns null, so data without art keeps working. Results are cached per kind/id.

const ROOT := "res://assets/ui/icons/"
const KINDS := ["items", "skills", "supports", "statuses"]

static var _cache: Dictionary = {}


static func path_for(kind: String, id: String) -> String:
	return "%s%s/%s.png" % [ROOT, kind, id]


static func resolve(kind: String, id: String, override: Texture2D = null) -> Texture2D:
	if override != null:
		return override
	if id == "":
		return null
	var key := kind + "/" + id
	if _cache.has(key):
		return _cache[key]
	var p := path_for(kind, id)
	var tex: Texture2D = load(p) as Texture2D if ResourceLoader.exists(p) else null
	_cache[key] = tex
	return tex


static func item(b: ItemBase) -> Texture2D:
	return null if b == null else resolve("items", b.base_id, b.icon)


static func skill(sk: SkillDefinition) -> Texture2D:
	return null if sk == null else resolve("skills", sk.skill_id, sk.icon)


static func support(sp: SupportDefinition) -> Texture2D:
	return null if sp == null else resolve("supports", sp.support_id, sp.icon)


static func status(st: StatusEffectData) -> Texture2D:
	return null if st == null else resolve("statuses", st.status_id, st.icon)


## Path usable in a RichTextLabel [img] tag, or "" when the texture has no file.
static func bbcode(tex: Texture2D, height: int) -> String:
	if tex == null or tex.resource_path == "":
		return ""
	return "[img height=%d]%s[/img]" % [height, tex.resource_path]


## Draws `tex` into `r` keeping its aspect ratio, centred. The canvas item should use
## TEXTURE_FILTER_LINEAR_WITH_MIPMAPS so 512 px sources stay clean at 34–64 px cells.
static func draw_fit(ci: CanvasItem, tex: Texture2D, r: Rect2, modulate: Color = Color.WHITE) -> void:
	var ts := tex.get_size()
	if ts.x <= 0.0 or ts.y <= 0.0:
		return
	var s := minf(r.size.x / ts.x, r.size.y / ts.y)
	var sz := ts * s
	ci.draw_texture_rect(tex, Rect2(r.position + (r.size - sz) * 0.5, sz), false, modulate)


## Item tile used by inventory, equipment and stash: rarity wash, icon (or glyph fallback),
## rarity edge, stack count. Unmet requirements are drawn by the caller.
static func draw_item_tile(ci: CanvasItem, it: ItemInstance, r: Rect2, alpha: float = 1.0) -> void:
	var b := it.base()
	var rc := it.color()
	var inner := r.grow(-2)
	ci.draw_rect(inner, Color(0.055, 0.047, 0.042, 0.96 * alpha))
	# soft rarity wash from the bottom: reads the tier without hiding the icon
	var steps := 6
	for i in steps:
		var h := inner.size.y * (i + 1) / float(steps)
		ci.draw_rect(Rect2(inner.position.x, inner.end.y - h, inner.size.x, inner.size.y / float(steps)),
			Color(rc, (0.13 - 0.02 * i) * alpha * (0.55 if it.rarity == ItemInstance.Rarity.NORMAL else 1.0)))
	var tex := item(b)
	if tex != null:
		draw_fit(ci, tex, inner.grow(-maxf(1.0, inner.size.x * 0.04)), Color(1, 1, 1, alpha))
	else:
		var ic := b.icon_color if b != null else Color.GRAY
		var f := _font(ci)
		var g := b.icon_glyph if b != null else "?"
		var fs := int(minf(r.size.x, r.size.y) * 0.5)
		var w := f.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at := r.get_center() + Vector2(-w * 0.5, fs * 0.35)
		ci.draw_rect(Rect2(r.position + r.size * 0.2, r.size * 0.6), Color(ic.darkened(0.3), 0.8 * alpha))
		ci.draw_string_outline(f, at, g, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, alpha))
		ci.draw_string(f, at, g, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(ic.lightened(0.4), alpha))
	ci.draw_rect(inner, Color(rc, 0.8 * alpha), false, 1.5)
	if it.quantity > 1:
		var f2 := _font(ci)
		var q := str(it.quantity)
		var fs2 := 13 if r.size.y >= 40 else 11
		var qp := Vector2(inner.end.x - 3 - f2.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x, inner.end.y - 3)
		ci.draw_string_outline(f2, qp, q, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, 4, Color(0, 0, 0, alpha))
		ci.draw_string(f2, qp, q, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Color(0.96, 0.92, 0.84, alpha))


static func _font(ci: CanvasItem) -> Font:
	var c := ci as Control
	return c.get_theme_default_font() if c != null else ThemeDB.fallback_font
