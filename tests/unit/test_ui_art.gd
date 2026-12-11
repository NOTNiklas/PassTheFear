extends RefCounted
## VS-05: icon coverage, icon budgets and import presets, palette source of truth, UI fallbacks.
## Budgets: STYLE_GUIDE.md §6 and §9.

const MAX_SIDE := 512
const MAX_ITEM_KB := 160
const MAX_ITEMS_TOTAL_KB := 4096

var runner


func _file_kb(path: String) -> float:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return -1.0
	var n := f.get_length()
	f.close()
	return n / 1024.0


func _import_ok(path: String) -> bool:
	var txt := FileAccess.get_file_as_string(path + ".import")
	return txt.contains("mipmaps/generate=true") and txt.contains("process/fix_alpha_border=true") \
		and txt.contains("detect_3d/compress_to=0")


func test_every_item_has_an_icon_within_budget() -> void:
	var missing: PackedStringArray = []
	var bad: PackedStringArray = []
	var total_kb := 0.0
	for id in DB.items:
		var b: ItemBase = DB.items[id]
		var tex := IconLibrary.item(b)
		if tex == null:
			missing.append(id)
			continue
		var p := IconLibrary.path_for("items", id) if b.icon == null else b.icon.resource_path
		var kb := _file_kb(p)
		total_kb += kb
		var sz := Vector2i(tex.get_width(), tex.get_height())
		var want := float(b.footprint.x) / float(b.footprint.y)
		if maxi(sz.x, sz.y) > MAX_SIDE or kb > MAX_ITEM_KB or absf(float(sz.x) / sz.y - want) > 0.02 \
				or not _import_ok(p):
			bad.append("%s %s %.0f KB" % [id, str(sz), kb])
	runner.check(missing.is_empty(), "every item base has an icon (missing: %s)" % ", ".join(missing))
	runner.check(bad.is_empty(), "item icons: <= %d px, <= %d KB, footprint aspect, mipmapped import (%s)" % [
		MAX_SIDE, MAX_ITEM_KB, ", ".join(bad)])
	runner.check(total_kb <= MAX_ITEMS_TOTAL_KB, "item icons total %.0f KB <= %d KB" % [total_kb, MAX_ITEMS_TOTAL_KB])


func test_every_skill_support_status_has_an_icon() -> void:
	var missing: PackedStringArray = []
	for id in DB.skills:
		if IconLibrary.skill(DB.skills[id]) == null:
			missing.append("skills/" + id)
	for id in DB.supports:
		if IconLibrary.support(DB.supports[id]) == null:
			missing.append("supports/" + id)
	for id in DB.status_effects:
		if IconLibrary.status(DB.status_effects[id]) == null:
			missing.append("statuses/" + id)
	runner.check(missing.is_empty(), "every skill, support and status has an icon (missing: %s)" % ", ".join(missing))
	var sk := TooltipText.support("volley")
	runner.check(sk.contains("supports/volley.png"), "support tooltip header shows the icon")
	runner.check(FileAccess.file_exists("res://assets/ui/icons/_source/.gdignore"), "generation sources stay out of the import")


func test_ability_icons_within_budget() -> void:
	var bad: PackedStringArray = []
	for kind in ["skills", "supports", "statuses"]:
		var dir: String = IconLibrary.ROOT + kind
		if not DirAccess.dir_exists_absolute(dir):
			continue
		for fn in DirAccess.get_files_at(dir):
			if not fn.ends_with(".png"):
				continue
			var p: String = dir + "/" + fn
			var tex := load(p) as Texture2D
			if tex == null or maxi(tex.get_width(), tex.get_height()) > 256 or _file_kb(p) > 96.0 or not _import_ok(p):
				bad.append(kind + "/" + fn)
	runner.check(bad.is_empty(), "ability icons: <= 256 px, <= 96 KB, mipmapped (%s)" % ", ".join(bad))


func test_resolution_order_and_fallback() -> void:
	runner.check(IconLibrary.resolve("items", "no_such_item_xyz") == null, "unknown id resolves to null (glyph fallback)")
	runner.check(IconLibrary.resolve("items", "") == null, "empty id resolves to null")
	var b: ItemBase = DB.item("iron_ring")
	var other := IconLibrary.resolve("items", "life_flask")
	var copy := b.duplicate() as ItemBase
	copy.icon = other
	runner.check(IconLibrary.item(copy) == other, "explicit icon export overrides the convention path")
	runner.check(IconLibrary.item(b).resource_path == IconLibrary.path_for("items", "iron_ring"), "convention path")
	runner.check(IconLibrary.item(null) == null and IconLibrary.skill(null) == null, "null-safe")


func test_tooltip_and_tile_use_icons() -> void:
	var it := ItemInstance.create("life_flask", 3)
	var txt := TooltipText.item(it)
	runner.check(txt.contains("[img") and txt.contains("items/life_flask.png"), "item tooltip header shows the icon")
	var no_icon := ItemBase.new()
	no_icon.base_id = "no_such_item_xyz"
	runner.check(IconLibrary.bbcode(IconLibrary.item(no_icon), 56) == "", "no icon: no [img] tag")
	# drawing itself is checked in the rendered UI gallery (tools/preview/ui_gallery.tscn)


func test_palette_json_is_the_single_source() -> void:
	var txt := FileAccess.get_file_as_string("res://assets/ui/palette.json")
	var data: Variant = JSON.parse_string(txt)
	runner.check(data is Dictionary, "palette.json parses")
	if not data is Dictionary:
		return
	for group in ["core", "damage", "rarity", "resource", "family"]:
		runner.check((data as Dictionary).has(group), "palette has %s" % group)
	var dmg: Dictionary = data.get("damage", {})
	for t in DamageService.TYPES:
		runner.check(dmg.has(t), "palette has damage colour for %s" % t)


func test_ui_palette_matches_json() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/palette.json"))
	var core: Dictionary = data["core"]
	var bad: PackedStringArray = []
	for k in core:
		if not UIPalette.CORE.has(k) or not (UIPalette.CORE[k] as Color).is_equal_approx(Color(String(core[k]))):
			bad.append(k)
	runner.check(bad.is_empty() and UIPalette.CORE.size() == core.size(), "UIPalette mirrors palette.json (%s)" % ", ".join(bad))
	runner.check(UIKit.GOLD == UIPalette.GOLD_200 and UIKit.TEXT == UIPalette.BONE_200, "UIKit colours come from the palette")


func test_chrome_and_theme() -> void:
	var margins: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/chrome/chrome.json"))
	runner.check(margins.size() == UITheme.MARGINS.size(), "every chrome piece has margins in UITheme")
	for piece in margins:
		var ok: bool = UITheme.MARGINS.has(piece)
		if ok:
			for i in 4:
				ok = ok and int(UITheme.MARGINS[piece][i]) == int(margins[piece][i])
		var tex := load(UITheme.CHROME + String(piece) + ".png") as Texture2D
		ok = ok and tex != null
		if ok:
			var m: Array = margins[piece]
			ok = int(m[0]) + int(m[2]) < tex.get_width() and int(m[1]) + int(m[3]) <= tex.get_height()
		runner.check(ok, "chrome %s: texture loads, margins match chrome.json and fit" % piece)
	var t := UITheme.build()
	runner.check(t.get_stylebox("panel", "PanelContainer") is StyleBoxTexture, "theme panels use the chrome")
	runner.check(t.get_stylebox("focus", "Button") is StyleBoxTexture, "theme has a focus ring for gamepad navigation")
	var body := UITheme.font("body")
	runner.check(body.fallbacks.size() == 2, "body font falls back to symbols and box drawing (B-08)")
	for ch in ["♥", "◆", "✔", "★", "▲", "─", "→", "Ж"]:
		runner.check(_font_chain_has(body, ch), "body font chain draws %s" % ch)
	runner.check(_font_chain_has(UITheme.font("display"), "Ж"), "display font falls back for Cyrillic")


func _font_chain_has(f: Font, ch: String) -> bool:
	var c := ch.unicode_at(0)
	if f is FontVariation:
		var fv := f as FontVariation
		if fv.base_font != null and fv.base_font.has_char(c):
			return true
	elif f.has_char(c):
		return true
	for fb in f.fallbacks:
		if _font_chain_has(fb, ch):
			return true
	return false
