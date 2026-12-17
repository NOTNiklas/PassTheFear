extends AreaBase
## The Rotmire (FP-09f): a poison bog north-west of the Bleeding Glade. Three cleansing lanterns wither the
## blight mires around them and thin the bog's fog; the third opens the thorn wall around the Mire Matron.
## Authored in scenes/world/rotmire.tscn, composed by tools/layout/areas/rotmire.gd.
## documentation/gameplay/REGION_BLOODWOOD.md §4.3

const LANTERNS: Array[String] = ["rotmire_lantern_west", "rotmire_lantern_east", "rotmire_lantern_north"]
## Fog density left per lit lantern (the authored density × this): 0 lit = 1.0 … 3 lit = 0.4.
const FOG_PER_LANTERN := 0.2

var _base_fog := 0.0


func _init() -> void:
	area_id = "rotmire"


func populate() -> void:
	_base_fog = env.fog_density
	env.fog_density = fog_for(lit_lanterns())
	EventBus.world_flag_changed.connect(_on_flag)


static func lit_lanterns() -> int:
	var n := 0
	for f in LANTERNS:
		if GameState.has_flag(f):
			n += 1
	return n


func fog_for(lit: int) -> float:
	return _base_fog * (1.0 - FOG_PER_LANTERN * float(lit))


func _on_flag(flag: String, on: bool) -> void:
	if not on or not LANTERNS.has(flag) or not is_inside_tree():
		return
	var n := lit_lanterns()
	create_tween().tween_property(env, "fog_density", fog_for(n), 3.0).set_trans(Tween.TRANS_SINE)
	if n == LANTERNS.size():
		EventBus.message.emit("The last lantern catches. Across the bog the thorns around the Matron's island wither.",
			Color(1.0, 0.9, 0.6))
	else:
		EventBus.message.emit("Cleansing lanterns lit: %d / %d" % [n, LANTERNS.size()], Color(1.0, 0.9, 0.6))
