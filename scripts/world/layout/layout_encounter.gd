@tool
class_name LayoutEncounter
extends LayoutNode
## A group of enemies.
## FIXED: each one spawns at the node position plus a random offset inside ±spread (a single enemy
##   stands exactly on the node); ids cycle through `enemies`; all have `rarity`.
## PACK (VS-01s): a random pack like AreaBase.pack: ids picked at random, the first may be rare
##   (`rare_chance`), one may be magic (`magic_chance`), and `min_magic` are always magic (elite areas).
## Inside a LayoutEvent an encounter is one wave and spawns only when the event calls it.

enum Mode { FIXED, PACK }

@export var mode: Mode = Mode.FIXED:
	set(v):
		mode = v
		refresh_preview()
@export var encounter_id := "pack":
	set(v):
		encounter_id = v
		refresh_preview()
@export var enemies: Array[String] = ["skeleton"]:
	set(v):
		enemies = v
		refresh_preview()
@export var count := 3:
	set(v):
		count = v
		refresh_preview()
## Enemy.Rarity: 0 normal, 1 magic, 2 rare.
@export_range(0, 2) var rarity := 0:
	set(v):
		rarity = v
		refresh_preview()
@export var spread := Vector2(2.5, 2.0):
	set(v):
		spread = v
		refresh_preview()
@export_group("Named (VS-01f)")
## Shown instead of the generated elite name (e.g. a Knight-Captain); "" = none.
@export var unique_name := ""
## Elite modifiers on top of the rarity's count.
@export_range(0, 3) var extra_modifiers := 0
## World flag set when every monster of this group has died ("" = none).
@export var defeat_flag := ""
## FP-09f: quest item dropped where the last enemy of the group falls ("" = none), e.g. the Mire Matron's
## Heartwood Ember.
@export var drop_quest_item := ""
@export_group("Pack")
@export_range(0.0, 1.0) var rare_chance := 0.08
@export_range(0.0, 1.0) var magic_chance := 0.35
@export var min_magic := 0


## Spawns the group and returns the enemies.
func apply(area: AreaBase) -> Array:
	var out: Array = []
	if enemies.is_empty():
		return out
	var at := area.to_local(global_position)
	if mode == Mode.PACK:
		out = area.pack(at, enemies, count, maxf(spread.x, spread.y), rare_chance, magic_chance, min_magic)
	else:
		for i in count:
			var off := Vector3.ZERO if count == 1 else Vector3(area.rng.randf_range(-spread.x, spread.x), 0,
				area.rng.randf_range(-spread.y, spread.y))
			var e := area.spawn_enemy(enemies[i % enemies.size()], at + off, area.area_level, rarity,
				{"unique_name": unique_name, "extra_modifiers": extra_modifiers})
			if e != null:
				out.append(e)
	if defeat_flag != "" or drop_quest_item != "":
		_watch_defeat(out, area)
	return out


## Sets defeat_flag once every enemy of the group has died.
func _watch_defeat(group: Array, area: AreaBase) -> void:
	if group.is_empty():
		return
	var left := {"n": group.size()}
	var flag := defeat_flag
	var item := drop_quest_item
	for e: Enemy in group:
		e.defeated.connect(func(dead: Enemy):
			left.n -= 1
			if left.n == 0:
				if flag != "":
					GameState.set_flag(flag)
				if item != "" and area.is_inside_tree():
					var at := area.to_local(dead.global_position)
					at.y = 0.0
					area.quest_item_drop(item, at))


func _build_preview(root: Node3D) -> void:
	var col: Color = [Color(1, 0.3, 0.3, 0.35), Color(0.4, 0.5, 1, 0.35), Color(1, 0.85, 0.2, 0.4)][rarity]
	LayoutNode.preview_disc(root, maxf(0.8, maxf(spread.x, spread.y)), col)
	var text := "%s: %d× %s" % [encounter_id, count, ", ".join(enemies)]
	if unique_name != "":
		text = unique_name + " – " + text
	if mode == Mode.PACK:
		text = "pack " + text + (" (>=%d magic)" % min_magic if min_magic > 0 else "")
	LayoutNode.preview_label(root, text, Color(col, 1.0), 2.0)
