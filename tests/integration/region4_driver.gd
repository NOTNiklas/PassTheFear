extends "res://tests/integration/region3_driver.gd"
## FP-11h region loop driver for Region IV, the Ember Waste (REGION_EMBER_WASTE.md, quests Q15–Q19 and the side
## quest S4), per class:
##   Saltmere (Oriel: Q15) → the salt road → Emberrest (Idris: Q15 in, Q16; Mirelle: S4)
##   → the Glass Dunes: the cache's cooling valve (north-east), the Red Wind in the rib bowl, bank the wind-forge,
##     the glass cache (south-west) → Emberrest (Q16 in, Q17 + Q18)
##   → the Brass Graveyard: the south valve, the cache valve, the east and north valves (the yard's storm stills),
##     the glass cache, Foreman Vask and the Sun Gear → Emberrest (Q17 in)
##   → the dunes' basalt stair → the Underforge: the smelter and quench valves (the Ember Gate), the bellows and
##     cache valves, the foundry valve (the Crucible Gate), the glass cache → the Crucible Deep: Anvilheart, the
##     Heart Ingot → portal home (Q18, S4 in, Q19)
##   → the Brass Graveyard's temple road → the Sun Temple: the Sun Gate, the Sunswallower → portal home (Q19 in)
##   → save/load round trip.
## Run: REGION=4 godot --headless --path . res://tests/smoke.tscn
## Options as region_driver.gd (LOOP_CLASSES, LOOP_SPEED, LOOP_SEED, SMOKE_SHOTS); REGION_LEVEL defaults to 17,
## REGION_SLOT to 9. Routes are screen points (the layout scripts' S(): right, up).

const R4_LEVEL := 17

# Saltmere (saltmere.gd: the square's waypoint at (0, 1), the salt road at (-20, -22.5))
const SM_SALT := [Vector2(-6, -6), Vector2(-12, -14), Vector2(-17, -19)]
# the Glass Dunes (glass_dunes.gd: ENTRY (0, 64), the skull's waypoint (-17.5, 39), the bowl (2, 6) r 15,
# the cache valve (44, 50), the cache (-46, -52), the east pass (54.5, -4), the basalt stair (6, -63))
const GD_VALVE := [Vector2(8, 56), Vector2(22, 54), Vector2(34, 52), Vector2(41, 50)]
const GD_BOWL := [Vector2(30, 46), Vector2(14, 42), Vector2(-4, 38), Vector2(-2, 26), Vector2(2, 18), Vector2(2, 12)]
const GD_CACHE := [Vector2(2, -6), Vector2(1, -14), Vector2(-4, -26), Vector2(-14, -42), Vector2(-28, -48),
	Vector2(-38, -46)]
const GD_EAST := [Vector2(2, 14), Vector2(2, 6), Vector2(14, 4), Vector2(22, 2), Vector2(32, 0), Vector2(44, -2),
	Vector2(52, -4)]
const GD_STAIR := [Vector2(2, 14), Vector2(2, 6), Vector2(2, -6), Vector2(1, -14), Vector2(-4, -26), Vector2(-4, -38),
	Vector2(2, -52), Vector2(6, -60)]
const GD_FROM_WP := [Vector2(-14, 36), Vector2(-4, 34), Vector2(-2, 26), Vector2(2, 18)]
# the Brass Graveyard (brass_graveyard.gd: ENTRY (-44, -8), the waypoint (-36, 0), the yard (22, 10) half 10 with
# its gate at (12, 10); valves N (-6, 44), S (-2, -44), E (42, -22); the cache (-40, 46), its valve (40, -50);
# the temple road (40, 54))
const BG_SOUTH := [Vector2(-36, -10), Vector2(-26, -14), Vector2(-14, -26), Vector2(-6, -36), Vector2(-3, -40)]
const BG_CACHE_VALVE := [Vector2(6, -46), Vector2(20, -50), Vector2(32, -52), Vector2(37, -50)]
const BG_EAST := [Vector2(42, -40), Vector2(44, -30), Vector2(42, -25)]
const BG_NORTH := [Vector2(42, -12), Vector2(40, 0), Vector2(40, 14), Vector2(38, 26), Vector2(26, 32), Vector2(10, 34),
	Vector2(-2, 38), Vector2(-5, 41)]
const BG_CACHE := [Vector2(-14, 40), Vector2(-26, 36), Vector2(-32, 38)]
const BG_YARD := [Vector2(-26, 30), Vector2(-14, 22), Vector2(-2, 14), Vector2(4, 10)]
const BG_INSIDE := [Vector2(10, 10), Vector2(13, 10)]
const BG_FROM_WP := [Vector2(-30, 4), Vector2(-20, 8), Vector2(-8, 10), Vector2(4, 10)]
const BG_TEMPLE := [Vector2(-30, 8), Vector2(-24, 20), Vector2(-12, 30), Vector2(4, 32), Vector2(20, 36), Vector2(30, 42),
	Vector2(38, 50)]
# the Underforge (underforge.gd: landing (0, 0), vent hall (0, 32), smelter (-34, 32) valve (-41.5, 33), quench
# (34, 32) valve (41.5, 33), the Ember Gate (0, 58), foundry (0, 72) with its lava across y 73 and the bridge at
# x 0, foundry valve (13.5, 82.5), bellows (-36, 72) valves (-43.5, 79) and the cache's (-44.5, 64.5), the cache
# door (23, 72), the Crucible Gate (0, 96), the stair down (0, 109))
const UF_HALL := [Vector2(0, 6), Vector2(0, 16), Vector2(0, 24), Vector2(0, 32)]
const UF_SMELTER := [Vector2(-12, 32), Vector2(-22, 32), Vector2(-30, 32), Vector2(-36, 33)]
const UF_QUENCH := [Vector2(-22, 32), Vector2(-12, 32), Vector2(0, 32), Vector2(12, 32), Vector2(22, 32), Vector2(30, 32),
	Vector2(36, 33)]
const UF_GATE := [Vector2(22, 32), Vector2(12, 32), Vector2(0, 36), Vector2(0, 46), Vector2(0, 54)]
const UF_BELLOWS := [Vector2(0, 62), Vector2(-8, 65), Vector2(-17, 69), Vector2(-24, 71), Vector2(-32, 72), Vector2(-38, 75)]
const UF_CACHE_VALVE := [Vector2(-38, 70), Vector2(-40, 66)]
const UF_FOUNDRY := [Vector2(-32, 72), Vector2(-24, 71), Vector2(-17, 69), Vector2(-8, 65), Vector2(0, 66), Vector2(0, 72),
	Vector2(0, 78), Vector2(6, 80), Vector2(10, 81)]
const UF_CACHE := [Vector2(14, 78), Vector2(17, 74), Vector2(19, 72)]
const UF_DEEP := [Vector2(14, 78), Vector2(6, 80), Vector2(0, 84), Vector2(0, 90), Vector2(0, 98), Vector2(0, 104)]
const UF_FROM_WP := [Vector2(0, 6), Vector2(0, 20), Vector2(0, 36), Vector2(0, 50), Vector2(0, 62), Vector2(0, 66),
	Vector2(0, 72), Vector2(0, 78), Vector2(0, 86), Vector2(0, 94), Vector2(0, 104)]
# the Crucible Deep (crucible_deep.gd: entry (0, 0), the pit (0, 36) r 17, its mouth at (0, 19))
const CD_IN := [Vector2(0, 5), Vector2(0, 12), Vector2(0, 17)]
const CD_PIT := [Vector2(0, 21)]
# the Sun Temple (sun_temple.gd: ENTRY (0, -44), the waypoint (8.5, -39), the Sun Gate at (0, 5.5), the hall (0, 24))
const ST_IN := [Vector2(0, -38), Vector2(0, -30), Vector2(0, -20), Vector2(0, -10), Vector2(0, -2)]
const ST_HALL := [Vector2(0, 8), Vector2(0, 14)]

const R4_FLAGS := ["glass_dunes_red_wind", "glass_dunes_wind_banked", "glass_dunes_cache", "brass_valve_north",
	"brass_valve_south", "brass_valve_east", "brass_storm_stilled", "brass_vask_defeated", "brass_graveyard_cache",
	"underforge_valve_smelter", "underforge_valve_quench", "underforge_valve_bellows", "underforge_valve_foundry",
	"underforge_lock_ember", "underforge_lock_crucible", "underforge_cache", "anvilheart_defeated",
	"sunswallower_defeated"]
const R4_QUESTS := ["q15_salt_road", "q16_red_wind", "q17_gears_of_the_concord", "q18_heart_ingot", "q19_sun_devourer",
	"s4_glass_remembers"]
const R4_WAYPOINTS := ["emberrest", "glass_dunes", "brass_graveyard", "underforge", "crucible_deep", "sun_temple"]


func _play(cid: String) -> void:
	_seed_run(cid)
	GameState.new_character(cid, "Region")
	QuestManager.reset()
	GameState.save_slot = _slot_id()
	var lv := int(OS.get_environment("REGION_LEVEL")) if OS.get_environment("REGION_LEVEL") != "" else R4_LEVEL
	while GameState.level < lv:
		GameState.add_xp(GameState.xp_needed())
	_allocate_passives()
	_carried_kit()
	# Ashmark, the Bloodwood and the Sunken Crown are behind the player: their chains done, three bosses down
	var done := {}
	for q in ["q1_smoke", "q2_deep", "q3_ramparts", "q4_ash_king", "q5_east_road", "q6_bleeding_glade",
			"q7_rot_and_lantern", "q8_hollow_root", "q9_thornheart"] + Array(R3_QUESTS):
		done[q] = {"status": "done", "progress": {}}
	QuestManager.load_dict(done)
	for f in ["fields_bell_rung", "warning_bell", "mines_lever_a", "mines_lever_b", "slag_overseer_defeated",
			"ramparts_captain_1", "ramparts_captain_2", "ramparts_captain_3", "ramparts_beacon_lit", "ash_king_defeated",
			"glade_bloodbloom", "glade_bloodbloom_burned", "rotmire_lantern_west", "rotmire_lantern_east",
			"rotmire_lantern_north", "rotmire_matron_defeated", "hollow_sac_a", "hollow_sac_b", "gnarlmaw_defeated",
			"thornheart_defeated"] + Array(R3_FLAGS):
		GameState.set_flag(f)
	for qi in ["tide_sigil", "pearl_seal"]:
		GameState.give_quest_item(qi)
	for w in ["hub", "fields", "ramparts", "thornwatch", "glade", "hollow_root"] + Array(R3_WAYPOINTS):
		GameState.discover_waypoint(w)
	var r := {"class": cid, "kills": 0, "deaths": 0, "picked": 0, "equipped": 0, "passives": 0, "crafted": "",
		"route_s": 0.0, "boss_s": 0.0, "total_s": 0.0, "level": GameState.level,
		"casts": 0, "dodges": 0, "boss_life": 1.0, "assists": 0, "bosses": {}}
	var kill_cb := func(_a, _b, _c, _d): r["kills"] += 1
	var pick_cb := func(_i): r["picked"] += 1
	EventBus.enemy_killed.connect(kill_cb)
	EventBus.item_picked.connect(pick_cb)
	_r = r
	var t0 := gt
	var ok := await _enter("saltmere") != null
	death_area = "saltmere"
	# Q15: Oriel sends the player down the salt road to Idris
	ok = ok and await _accept("oriel", "q15_salt_road", cid)
	if ok:
		await _via(SM_SALT)
	ok = ok and await _through_portal("emberrest", cid)
	ok = ok and await _turn_in("idris", "q15_salt_road", cid)
	ok = ok and await _accept("idris", "q16_red_wind", cid)
	ok = ok and await _accept("mirelle", "s4_glass_remembers", cid)
	if ok:
		await _touch_waypoint(cid)
	# Q16: the Red Wind; S4's first cache
	ok = ok and await _through_portal("glass_dunes", cid)
	ok = ok and await _dunes(cid, r)
	ok = ok and await _waypoint("emberrest", cid)
	ok = ok and await _turn_in("idris", "q16_red_wind", cid)
	ok = ok and await _accept("idris", "q17_gears_of_the_concord", cid)
	ok = ok and await _accept("idris", "q18_heart_ingot", cid)
	# Q17: the Brass Graveyard
	ok = ok and await _waypoint("glass_dunes", cid)
	if ok:
		await _via(GD_FROM_WP + GD_EAST)
	ok = ok and await _through_portal("brass_graveyard", cid)
	ok = ok and await _graveyard(cid, r)
	ok = ok and await _waypoint("emberrest", cid)
	ok = ok and await _turn_in("idris", "q17_gears_of_the_concord", cid)
	if ok:
		r["passives"] += _allocate_passives()
	# Q18: the Underforge and the Crucible Deep
	ok = ok and await _waypoint("glass_dunes", cid)
	if ok:
		await _via(GD_FROM_WP + GD_STAIR)
	ok = ok and await _through_portal("underforge", cid)
	ok = ok and await _underforge(cid, r)
	ok = ok and await _through_portal("crucible_deep", cid)
	ok = ok and await _crucible(cid, r)
	ok = ok and await _turn_in("idris", "q18_heart_ingot", cid)
	ok = ok and await _turn_in("mirelle", "s4_glass_remembers", cid)
	if ok:
		await _collect_loot()
		_check(_has_item(func(it: ItemInstance) -> bool: return it.base_id == "bone_amulet" and it.rarity == ItemInstance.Rarity.RARE),
			cid + ": S4's rare amulet received")
		_check(CraftingService.recipes("smithy").has(DB.recipe("smith_sunforge")), cid + ": Q18 taught the Sunforge")
		r["passives"] += _allocate_passives()
	# Q19: the Sun-Devourer
	ok = ok and await _accept("idris", "q19_sun_devourer", cid)
	ok = ok and await _waypoint("brass_graveyard", cid)
	if ok:
		await _via(BG_TEMPLE)
	ok = ok and await _through_portal("sun_temple", cid)
	ok = ok and await _temple(cid, r)
	ok = ok and await _turn_in("idris", "q19_sun_devourer", cid)
	if ok:
		await _collect_loot()  # a full bag drops the reward at the player's feet
		_check(_has_item(func(it: ItemInstance) -> bool: return it.base_id == "unique_crown_devoured_sun"),
			cid + ": the Sunswallower's reward (the Crown of the Devoured Sun) received")
	r["route_s"] = snappedf(gt - t0, 0.1)
	_check(ok and QuestManager.is_done("q19_sun_devourer"), cid + ": Region IV played through to the Sunswallower's hand-in")
	if ok:
		r["level"] = GameState.level
		_check(GameState.level >= 19, "%s: a Region IV run ends near level 20 (level %d)" % [cid, GameState.level])
		_check(SaveManager.save_game(_slot_id()), cid + ": save")
		var before := SaveSnapshot.take()
		GameState.new_character("warrior", "Other")
		_check(SaveManager.load_game(_slot_id()), cid + ": load")
		var diff := SaveSnapshot.diff(before, SaveSnapshot.take())
		_check(diff == "", "%s: loaded state equals saved state %s" % [cid, diff])
		_check(SaveManager.last_notes.is_empty(), "%s: load without repairs %s" % [cid, SaveManager.last_notes])
		for f in R4_FLAGS:
			_check(GameState.has_flag(f), "%s: world flag %s survives save/load" % [cid, f])
		for q in R4_QUESTS:
			_check(QuestManager.is_done(q), "%s: quest %s done after save/load" % [cid, q])
		for w in R4_WAYPOINTS:
			_check(GameState.has_waypoint(w), "%s: waypoint %s survives save/load" % [cid, w])
		for qi in ["sun_gear", "heart_ingot"]:
			_check(GameState.has_quest_item(qi), "%s: quest item %s survives save/load" % [cid, qi])
		_check(_has_item(func(it: ItemInstance) -> bool: return it.base_id == "unique_crown_devoured_sun"),
			cid + ": the Crown survives save/load")
		_check(CraftingService.recipes("smithy").has(DB.recipe("smith_sunforge")), cid + ": the Sunforge survives save/load")
	_finish(r, kill_cb, pick_cb, t0)
	print("  %s boss time per boss: %s" % [cid, r["bosses"]])


var _trace_t := 0.0
var _trace := OS.get_environment("R4_TRACE") != ""


## R4_TRACE=1: every 20 game seconds, where the bot is (finding a stall).
func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not _trace or gt - _trace_t < 20.0:
		return
	_trace_t = gt
	var a := _area()
	if a != null and a.player != null:
		var pp := a.player.global_position
		var near := ""
		for n in get_tree().get_nodes_in_group("enemy"):
			var e := n as Enemy
			if e != null and not e.combatant.dead and e.global_position.distance_to(pp) < 12.0:
				var ep := e.global_position
				near += " %s(%.1f, %.1f y%.1f %s %.0f)" % [e.def.enemy_id, (ep.x - ep.z) / 1.4142, -(ep.x + ep.z) / 1.4142,
					ep.y, e.state, e.combatant.life]
		print("  trace %.0f %s screen (%.1f, %.1f) life %.0f dead %s route %s near%s" % [gt, a.area_id,
			(pp.x - pp.z) / 1.4142, -(pp.x + pp.z) / 1.4142, a.player.combatant.life, a.player.is_dead(), _route, near])


## Region IV save slot (REGION_SLOT, default 9).
func _slot_id() -> int:
	var e := OS.get_environment("REGION_SLOT")
	return int(e) if e != "" else 9


## A player reaches Saltmere's salt road with what three regions dropped: the best of about forty item-level-15
## rares and a belt of flasks.
func _carried_kit() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(GameState.class_id) ^ 0x7e41
	var inv := GameState.inventory
	for i in 40:
		var it := LootGenerator.roll_rare_or_better(15, rng)
		if it != null:
			inv.add(it)
		_equip_upgrades()
		for e in inv.entries.duplicate():
			var x: ItemInstance = e["item"]
			if x.is_equippable():
				inv.remove(x)
	for i in 4:
		inv.add(ItemInstance.create("life_flask"))
		inv.add(ItemInstance.create("mana_flask"))


## Walks up to the current area's waypoint (discovered within 7 m), as a player would on arrival.
func _touch_waypoint(cid: String) -> void:
	var wp: Interactable = null
	for it in _interactables("waypoint"):
		wp = it
	if wp == null:
		return
	await _fight_to(wp.global_position, 3.0, 60.0)
	await _wait(0.3)
	_check(GameState.has_waypoint(_area().area_id), "%s: the %s waypoint discovered" % [cid, _area().area_id])


## Opens a glass-sealed cache (S4): its door opened by `flag`, the chests behind it. The inside is where the
## chests stand, so the walk-in works for any door yaw.
func _loot_cache(cid: String, r: Dictionary, flag: String) -> bool:
	var d := _door_with(flag)
	_check(d != null, "%s: the cache door of %s" % [cid, flag])
	if d == null:
		return false
	await _wait(0.6)
	_check(d.is_open, "%s: the cache %s is open" % [cid, flag])
	var chests: Array = []
	var mid := Vector3.ZERO
	for it in _interactables("chest"):
		if is_instance_valid(it) and it.global_position.distance_to(d.global_position) < 9.0:
			chests.append(it)
			mid += it.global_position
	_check(chests.size() >= 2, "%s: %d chests behind %s" % [cid, chests.size(), flag])
	if chests.is_empty():
		return false
	mid /= float(chests.size())
	var inward := Vector3(mid.x - d.global_position.x, 0, mid.z - d.global_position.z).normalized()
	await _clear_near(r, d.global_position - inward * 5.0, 9.0)
	await _walk_to(d.global_position - inward * 3.0, 1.0, 20.0)
	await _walk_to(d.global_position + inward * 2.5, 1.0, 20.0)
	var opened := await _open_chests_near(mid, 4.0)
	_check(opened >= 2, "%s: %d chests opened in the cache %s" % [cid, opened, flag])
	await _walk_to(d.global_position - inward * 3.0, 1.0, 20.0)
	return d.is_open


# ----------------------------------------------------------------- the Glass Dunes: the Red Wind
func _red_wind() -> AreaEvent:
	for e in _area().find_children("*", "AreaEvent", true, false):
		if (e as AreaEvent).event_id == "glass_dunes_red_wind":
			return e
	return null


func _dunes(cid: String, r: Dictionary) -> bool:
	# S4: the cooling valve hides among the glass in the north-east
	await _touch_waypoint(cid)
	await _via(GD_VALVE)
	await _wake(cid, r, "valve", "glass_dunes_cache")
	await _via(GD_BOWL)
	var ev := _red_wind()
	_check(ev != null, cid + ": the Red Wind event")
	if ev == null:
		return false
	var t := gt
	var deaths: int = r["deaths"]
	while not GameState.has_flag("glass_dunes_red_wind") and gt - t < SECTION_CAP * 1.5:
		if r["deaths"] != deaths:  # the area reset: the event starts over, and so does its time
			deaths = r["deaths"]
			t = gt
		ev = _red_wind()
		if ev == null:
			await _wait(0.5)
			continue
		var bowl := ev.global_position
		if ev.state == "idle":
			_route = GD_FROM_WP
			await _fight_to(bowl, 5.0)
		var waves := func(e: Enemy) -> bool:
			var cur := _red_wind()
			return (cur != null and e in cur.alive) or e.global_position.distance_to(bowl) < 20.0
		await _clear(r, waves, 20.0)
		await _wait(0.5)
	_check(GameState.has_flag("glass_dunes_red_wind"), cid + ": the Red Wind survived (event flag)")
	var valve := _switch("valve", "glass_dunes_wind_banked")
	_check(valve != null, cid + ": the wind-forge valve")
	if valve == null:
		return false
	await _use(valve)
	_check(GameState.has_flag("glass_dunes_wind_banked"), cid + ": the wind-forge banked")
	ev = _red_wind()
	if ev != null:
		await _wait(0.5)
		_check(await _open_chests_near(ev.global_position, 4.0) >= 1, cid + ": the bowl's reward chest")
	_check(QuestManager.status("q16_red_wind") == "ready", cid + ": Q16 ready")
	await _shot("90_%s_red_wind" % cid)
	# S4: the cache in the south-west, behind the glass field
	await _via(GD_CACHE)
	if GameState.has_flag("glass_dunes_cache"):
		await _loot_cache(cid, r, "glass_dunes_cache")
	return GameState.has_flag("glass_dunes_wind_banked")


# ----------------------------------------------------------------- the Brass Graveyard: three valves, Vask
func _graveyard(cid: String, r: Dictionary) -> bool:
	await _touch_waypoint(cid)
	await _via(BG_SOUTH)
	var ok := await _wake(cid, r, "valve", "brass_valve_south")
	await _via(BG_CACHE_VALVE)
	await _wake(cid, r, "valve", "brass_graveyard_cache")
	await _via(BG_EAST)
	ok = await _wake(cid, r, "valve", "brass_valve_east") and ok
	await _via(BG_NORTH)
	ok = await _wake(cid, r, "valve", "brass_valve_north") and ok
	if not ok:
		return false
	await _wait(0.5)
	_check(GameState.has_flag("brass_storm_stilled"), cid + ": the foreman's storm stills with the third valve")
	# S4: the cache in the north-west
	await _via(BG_CACHE)
	if GameState.has_flag("brass_graveyard_cache"):
		await _loot_cache(cid, r, "brass_graveyard_cache")
	await _via(BG_YARD)
	var gate := _door_with("brass_valve_north")
	_check(gate != null and gate.is_open, cid + ": the foreman's gate opens to the three valves")
	var tv := gt  # Vask's time: from the gate (a ranged kit can kill him from the doorway)
	await _via(BG_INSIDE)
	_route = BG_FROM_WP + BG_INSIDE  # a death in the yard: back from the waypoint
	_check(await _slay_named(r, "Foreman Vask"), cid + ": Foreman Vask slain")
	r["bosses"]["foreman_vask"] = snappedf(gt - tv, 0.1)
	_check(GameState.has_flag("brass_vask_defeated"), cid + ": brass_vask_defeated")
	if not await _pick_quest_item(cid, "sun_gear"):
		return false
	_check(QuestManager.status("q17_gears_of_the_concord") == "ready", cid + ": Q17 ready")
	await _shot("91_%s_vask" % cid)
	return true


# ----------------------------------------------------------------- the Underforge: four valves, two locks, the cache
func _underforge(cid: String, r: Dictionary) -> bool:
	await _touch_waypoint(cid)
	await _via(UF_HALL)
	await _via(UF_SMELTER)
	var ok := await _wake(cid, r, "valve", "underforge_valve_smelter")
	await _via(UF_QUENCH)
	ok = await _wake(cid, r, "valve", "underforge_valve_quench") and ok
	_check(GameState.has_flag("underforge_lock_ember"), cid + ": the Ember Gate's lock flag")
	await _via(UF_GATE)
	var ember := _door_with("underforge_valve_smelter")
	_check(ember != null and ember.is_open, cid + ": the Ember Gate opens to its two valves")
	if not ok:
		return false
	await _via(UF_BELLOWS)
	ok = await _wake(cid, r, "valve", "underforge_valve_bellows")
	await _via(UF_CACHE_VALVE)
	await _wake(cid, r, "valve", "underforge_cache")
	await _via(UF_FOUNDRY)
	ok = await _wake(cid, r, "valve", "underforge_valve_foundry") and ok
	_check(GameState.has_flag("underforge_lock_crucible"), cid + ": the Crucible Gate's lock flag")
	if GameState.has_flag("underforge_cache"):
		await _via(UF_CACHE)
		await _loot_cache(cid, r, "underforge_cache")
	await _via(UF_DEEP)
	var deep := _door_with("underforge_valve_bellows")
	_check(deep != null and deep.is_open, cid + ": the Crucible Gate opens to its two valves")
	return ok


# ----------------------------------------------------------------- the Crucible Deep: Anvilheart
func _crucible(cid: String, r: Dictionary) -> bool:
	await _touch_waypoint(cid)
	await _via(CD_IN)
	await _via(CD_PIT)
	_route = CD_IN + CD_PIT  # a death in the pit: back down the furnace stair
	_check(not GameState.has_flag("anvilheart_defeated"), cid + ": Anvilheart waits in the pit (not drawn on the stair)")
	if not GameState.has_flag("anvilheart_defeated") and not await _timed_boss(r, "anvilheart", cid):
		return false
	_check(GameState.has_flag("anvilheart_defeated"), cid + ": anvilheart_defeated")
	if not await _pick_quest_item(cid, "heart_ingot"):
		return false
	_check(QuestManager.status("q18_heart_ingot") == "ready", cid + ": Q18 ready")
	_check(QuestManager.status("s4_glass_remembers") == "ready", cid + ": S4 ready (three caches)")
	await _shot("92_%s_anvilheart" % cid)
	return await _portal_home("emberrest", cid)


# ----------------------------------------------------------------- the Sun Temple: the Sunswallower
func _temple(cid: String, r: Dictionary) -> bool:
	await _touch_waypoint(cid)
	await _via(ST_IN)
	await _wait(2.5)
	var gate := _door_with("brass_vask_defeated")
	_check(gate != null and gate.is_open, cid + ": the Sun Gate opens to the Sun Gear and the Heart Ingot")
	await _via(ST_HALL)
	_route = ST_IN + ST_HALL
	if not GameState.has_flag("sunswallower_defeated") and not await _timed_boss(r, "sunswallower", cid):
		return false
	_check(GameState.has_flag("sunswallower_defeated"), cid + ": sunswallower_defeated")
	_check(QuestManager.status("q19_sun_devourer") == "ready", cid + ": Q19 ready")
	await _shot("93_%s_sunswallower" % cid)
	return await _portal_home("emberrest", cid)
