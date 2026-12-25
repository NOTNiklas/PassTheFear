extends "res://tests/integration/region4_driver.gd"
## FP-12h region loop driver for Region V, the City of Echoes (REGION_CITY_OF_ECHOES.md, quests Q20–Q24 and the
## side quest S5), per class:
##   Emberrest (Idris: Q20) → the north road → Lampwick Gate (Maren: Q20 in, Q21; Pell: S5)
##   → the Hollow Boulevards: the Last Parade on the plaza, the parade lamp; the alcove's mirror and its two chests
##     → Lampwick (Q21 in, Q22 + Q23)
##   → the Boulevards' waypoint → the Stopped Quarter: the west, south and east tower clocks, the hidden workshop's
##     clockwork and chests, the bell court: Bellwarden Ossory and the Hour Key → Lampwick (Q22 in)
##   → the Boulevards' waypoint → the Mirror Galleries: the west and east mirrors (the Portrait Door), the
##     reflecting gallery's and the scriptorium's mirrors (the Glass Door), the hidden mirror and the reliquary
##     → the Hall of Reflections: Selvane, the Silvered Eye → portal home (Q23, S5 in, Q24)
##   → the Boulevards' waypoint → the Stopped Quarter → the archive road → the Great Archive: the Archive Gate, the
##     Nameless Archivist → portal home (Q24 in)
##   → save/load round trip.
## Run: REGION=5 godot --headless --path . res://tests/smoke.tscn
## Options as region_driver.gd (LOOP_CLASSES, LOOP_SPEED, LOOP_SEED, SMOKE_SHOTS); REGION_LEVEL defaults to 21,
## REGION_SLOT to 10. Routes are screen points (the layout scripts' S(): right, up). R4_TRACE=1 traces stalls.

const R5_LEVEL := 21

# Emberrest (emberrest.gd: the salt road's gap at (-8.5, 17.5), the north road portal at (-4.8, 24.2))
const ER_NORTH := [Vector2(-3, 4), Vector2(-6, 11), Vector2(-8, 17), Vector2(-6, 21)]
# Lampwick Gate (lampwick.gd: the fountain (0, 3) in a ring of lamps r 9.5, Maren (4.2, -8), Pell (-16.2, 2.5),
# the waypoint (-4.5, -8.5), the lamplit gate's portal (0, 24))
const LW_PELL := [Vector2(-6, -12), Vector2(-12, -6)]
const LW_GATE := [Vector2(-13, 9), Vector2(-6, 14), Vector2(0, 18)]
# the Hollow Boulevards (hollow_boulevards.gd: ENTRY (0, -60), the plaza (0, 0) with the statue ring r 12.5 open at
# the avenues, the waypoint (-5, -13.6), the parade lamp (-9.2, -11.8), the river (y 18–26) and its bridge at x 0,
# the ring road (offset 33–41), the alcove's mirror (-24, 33.8) and gate (-24, 41.6), the galleries' stair (0, 58.5),
# the quarter road (60.5, 0))
const BV_IN := [Vector2(0, -50), Vector2(0, -40), Vector2(0, -30), Vector2(0, -20)]
const BV_ALCOVE := [Vector2(-7, -3), Vector2(-6, 5), Vector2(-2, 12), Vector2(0, 17), Vector2(0, 22), Vector2(0, 29),
	Vector2(-6, 36), Vector2(-14, 37), Vector2(-21, 36)]
const BV_NORTH := [Vector2(0, -14), Vector2(-1, -8), Vector2(-7, -3), Vector2(-6, 5), Vector2(-2, 12), Vector2(0, 17),
	Vector2(0, 22), Vector2(0, 30), Vector2(0, 40), Vector2(0, 50), Vector2(0, 55)]
const BV_EAST := [Vector2(0, -14), Vector2(1, -8), Vector2(7, -4), Vector2(15, 0), Vector2(26, 0), Vector2(38, 0),
	Vector2(50, 0), Vector2(56, 0)]
# the Stopped Quarter (stopped_quarter.gd: ENTRY (-52, 0), the street y ±6, the lanes x ±6 (south) and ±4.4 (north);
# hands west (-30, 11.6), south (11.6, -34), east (36, -11.6); the workshop's clockwork (0, -53) and shutter
# (-6.6, -41); the archive gate (0, 21), the bell court (0, 35) and Ossory (0, 39); the archive road (0, 53))
const SQ_WEST := [Vector2(-42, 0), Vector2(-32, 0), Vector2(-30, 5)]
const SQ_SOUTH := [Vector2(-30, 1), Vector2(-18, 0), Vector2(-4, 0), Vector2(0, -10), Vector2(0, -22), Vector2(0, -32),
	Vector2(6, -34)]
const SQ_CLOCKWORK := [Vector2(1, -40), Vector2(0, -48)]
const SQ_EAST := [Vector2(0, -30), Vector2(0, -16), Vector2(0, -2), Vector2(12, 0), Vector2(24, 0), Vector2(35, -1),
	Vector2(36, -6)]
const SQ_COURT := [Vector2(35, 0), Vector2(22, 0), Vector2(8, 1), Vector2(0, 6), Vector2(0, 13), Vector2(0, 18)]
const SQ_INSIDE := [Vector2(0, 25), Vector2(0, 30)]
const SQ_FROM_ENTRY := [Vector2(-42, 0), Vector2(-28, 0), Vector2(-14, 0), Vector2(0, 2), Vector2(0, 12), Vector2(0, 18)]
const SQ_ROAD := [Vector2(0, 26), Vector2(0, 36), Vector2(2, 44), Vector2(0, 50)]
# the Mirror Galleries (mirror_galleries.gd: the stair foot (0, 0), the portrait hall (0, 32), the west and east
# galleries (∓34, 32) with their mirrors at (∓41.5, 32), the Portrait Door (0, 58), the reflecting gallery (0, 72)
# and its mirror (14, 81.5), the scriptorium (-36, 72), its mirror (-44, 72) and the hidden one (-41, 80.2), the
# reliquary's door (23, 72), the Glass Door (0, 96), the glass stair's portal (0, 109))
const MG_WEST := [Vector2(0, 6), Vector2(0, 14), Vector2(0, 24), Vector2(-9, 32), Vector2(-19, 32), Vector2(-28, 32),
	Vector2(-37, 32)]
const MG_EAST := [Vector2(-28, 32), Vector2(-19, 32), Vector2(-8, 32), Vector2(8, 32), Vector2(19, 32), Vector2(28, 32),
	Vector2(37, 32)]
const MG_PORTRAIT := [Vector2(28, 32), Vector2(19, 32), Vector2(6, 36), Vector2(0, 44), Vector2(0, 52), Vector2(0, 56)]
const MG_REFLECT := [Vector2(0, 62), Vector2(6, 70), Vector2(11, 78)]
const MG_SCRIPT := [Vector2(6, 72), Vector2(-6, 72), Vector2(-15, 72), Vector2(-21, 72), Vector2(-30, 72), Vector2(-39, 72)]
const MG_HIDDEN := [Vector2(-38, 76)]
const MG_RELIQUARY := [Vector2(-30, 72), Vector2(-21, 72), Vector2(-10, 72), Vector2(6, 72), Vector2(14, 72),
	Vector2(18, 72)]
const MG_STAIR := [Vector2(12, 72), Vector2(4, 78), Vector2(0, 84), Vector2(0, 90), Vector2(0, 94)]
const MG_DOWN := [Vector2(0, 100), Vector2(0, 105)]
const MG_FROM_WP := [Vector2(0, 6), Vector2(0, 14), Vector2(0, 24), Vector2(0, 34), Vector2(0, 44), Vector2(0, 52),
	Vector2(0, 62), Vector2(0, 72), Vector2(0, 84), Vector2(0, 94)]
# the Hall of Reflections (hall_of_reflections.gd: the entry room (0, 0), the corridor north, the round hall (0, 36)
# r 17.5, Selvane at (0, 38))
const HR_CORRIDOR := [Vector2(0, 4), Vector2(0, 10), Vector2(0, 16)]
const HR_ROUND := [Vector2(0, 21)]
# the Great Archive (great_archive.gd: ENTRY (0, -44), the stacks, the Archive Gate at (0, 6), the hall (0, 26) r 20)
const GA_IN := [Vector2(0, -36), Vector2(0, -28), Vector2(0, -18), Vector2(0, -8), Vector2(0, 0)]
const GA_HALL := [Vector2(0, 9), Vector2(0, 14)]

const R5_FLAGS := ["hollow_boulevards_last_parade", "hollow_boulevards_parade_lamp", "hollow_boulevards_alcove",
	"stopped_quarter_hand_west", "stopped_quarter_hand_south", "stopped_quarter_hand_east",
	"stopped_quarter_time_restarted", "stopped_quarter_alcove", "stopped_quarter_ossory_defeated",
	"mirror_galleries_mirror_west", "mirror_galleries_mirror_east", "mirror_galleries_mirror_scriptorium",
	"mirror_galleries_mirror_north", "mirror_galleries_lock_portrait", "mirror_galleries_lock_glass",
	"mirror_galleries_alcove", "selvane_defeated", "nameless_archivist_defeated"]
const R5_QUESTS := ["q20_remembering_city", "q21_last_parade", "q22_stopped_hours", "q23_through_the_glass",
	"q24_the_nameless", "s5_what_was_forgotten"]
const R5_WAYPOINTS := ["lampwick", "hollow_boulevards", "mirror_galleries", "hall_of_reflections", "great_archive"]


func _play(cid: String) -> void:
	_seed_run(cid)
	GameState.new_character(cid, "Region")
	QuestManager.reset()
	GameState.save_slot = _slot_id()
	var lv := int(OS.get_environment("REGION_LEVEL")) if OS.get_environment("REGION_LEVEL") != "" else R5_LEVEL
	while GameState.level < lv:
		GameState.add_xp(GameState.xp_needed())
	_allocate_passives()
	_carried_kit()
	# four regions are behind the player: their chains done, the Sunswallower down
	var done := {}
	for q in ["q1_smoke", "q2_deep", "q3_ramparts", "q4_ash_king", "q5_east_road", "q6_bleeding_glade",
			"q7_rot_and_lantern", "q8_hollow_root", "q9_thornheart"] + Array(R3_QUESTS) + Array(R4_QUESTS):
		done[q] = {"status": "done", "progress": {}}
	QuestManager.load_dict(done)
	for f in ["fields_bell_rung", "warning_bell", "mines_lever_a", "mines_lever_b", "slag_overseer_defeated",
			"ramparts_captain_1", "ramparts_captain_2", "ramparts_captain_3", "ramparts_beacon_lit", "ash_king_defeated",
			"glade_bloodbloom", "glade_bloodbloom_burned", "rotmire_lantern_west", "rotmire_lantern_east",
			"rotmire_lantern_north", "rotmire_matron_defeated", "hollow_sac_a", "hollow_sac_b", "gnarlmaw_defeated",
			"thornheart_defeated"] + Array(R3_FLAGS) + Array(R4_FLAGS):
		GameState.set_flag(f)
	for qi in ["tide_sigil", "pearl_seal", "sun_gear", "heart_ingot"]:
		GameState.give_quest_item(qi)
	for w in ["hub", "fields", "ramparts", "thornwatch", "glade", "hollow_root"] + Array(R3_WAYPOINTS) + Array(R4_WAYPOINTS):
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
	var ok := await _enter("emberrest") != null
	death_area = "emberrest"
	# Q20: Idris sends the player up the north road to the lamp in the grey
	ok = ok and await _accept("idris", "q20_remembering_city", cid)
	if ok:
		await _via(ER_NORTH)
	ok = ok and await _through_portal("lampwick", cid)
	ok = ok and await _turn_in("maren", "q20_remembering_city", cid)
	ok = ok and await _accept("maren", "q21_last_parade", cid)
	if ok:
		await _touch_waypoint(cid)
		await _via(LW_PELL)
	ok = ok and await _accept("pell", "s5_what_was_forgotten", cid)
	if ok:
		await _via(LW_GATE)
	# Q21: the Last Parade; S5's first memory
	ok = ok and await _through_portal("hollow_boulevards", cid)
	ok = ok and await _boulevards(cid, r)
	ok = ok and await _waypoint("lampwick", cid)
	ok = ok and await _turn_in("maren", "q21_last_parade", cid)
	ok = ok and await _accept("maren", "q22_stopped_hours", cid)
	ok = ok and await _accept("maren", "q23_through_the_glass", cid)
	# Q22: the Stopped Quarter
	ok = ok and await _waypoint("hollow_boulevards", cid)
	if ok:
		await _via(BV_EAST)
	ok = ok and await _through_portal("stopped_quarter", cid)
	ok = ok and await _quarter(cid, r)
	ok = ok and await _waypoint("lampwick", cid)
	ok = ok and await _turn_in("maren", "q22_stopped_hours", cid)
	if ok:
		r["passives"] += _allocate_passives()
	# Q23: the Mirror Galleries and the Hall of Reflections
	ok = ok and await _waypoint("hollow_boulevards", cid)
	if ok:
		await _via(BV_NORTH)
	ok = ok and await _through_portal("mirror_galleries", cid)
	ok = ok and await _galleries(cid, r)
	ok = ok and await _through_portal("hall_of_reflections", cid)
	ok = ok and await _hall(cid, r)
	ok = ok and await _turn_in("maren", "q23_through_the_glass", cid)
	ok = ok and await _turn_in("pell", "s5_what_was_forgotten", cid)
	if ok:
		await _collect_loot()
		_check(_has_item(func(it: ItemInstance) -> bool: return it.base_id == "iron_ring" and it.rarity == ItemInstance.Rarity.RARE),
			cid + ": S5's rare ring received")
		_check(CraftingService.recipes("smithy").has(DB.recipe("smith_mirrorcast")), cid + ": Q23 taught the Mirrorcast")
		r["passives"] += _allocate_passives()
	# Q24: the Nameless
	ok = ok and await _accept("maren", "q24_the_nameless", cid)
	ok = ok and await _waypoint("hollow_boulevards", cid)
	if ok:
		await _via(BV_EAST)
	ok = ok and await _through_portal("stopped_quarter", cid)
	if ok:
		await _via(SQ_FROM_ENTRY + SQ_ROAD)
	ok = ok and await _through_portal("great_archive", cid)
	ok = ok and await _archive_hall(cid, r)
	ok = ok and await _turn_in("maren", "q24_the_nameless", cid)
	if ok:
		await _collect_loot()  # a full bag drops the reward at the player's feet
		_check(_has_item(func(it: ItemInstance) -> bool: return it.base_id == "unique_unwritten_name"),
			cid + ": the Archivist's reward (the Unwritten Name) received")
	r["route_s"] = snappedf(gt - t0, 0.1)
	_check(ok and QuestManager.is_done("q24_the_nameless"), cid + ": Region V played through to the Archivist's hand-in")
	if ok:
		r["level"] = GameState.level
		_check(GameState.level >= 23 and GameState.level <= 27, "%s: a Region V run ends near level 25 (level %d)" % [cid, GameState.level])
		_check(SaveManager.save_game(_slot_id()), cid + ": save")
		var before := SaveSnapshot.take()
		GameState.new_character("warrior", "Other")
		_check(SaveManager.load_game(_slot_id()), cid + ": load")
		var diff := SaveSnapshot.diff(before, SaveSnapshot.take())
		_check(diff == "", "%s: loaded state equals saved state %s" % [cid, diff])
		_check(SaveManager.last_notes.is_empty(), "%s: load without repairs %s" % [cid, SaveManager.last_notes])
		for f in R5_FLAGS:
			_check(GameState.has_flag(f), "%s: world flag %s survives save/load" % [cid, f])
		for q in R5_QUESTS:
			_check(QuestManager.is_done(q), "%s: quest %s done after save/load" % [cid, q])
		for w in R5_WAYPOINTS:
			_check(GameState.has_waypoint(w), "%s: waypoint %s survives save/load" % [cid, w])
		for qi in ["hour_key", "silvered_eye"]:
			_check(GameState.has_quest_item(qi), "%s: quest item %s survives save/load" % [cid, qi])
		_check(_has_item(func(it: ItemInstance) -> bool: return it.base_id == "unique_unwritten_name"),
			cid + ": the Unwritten Name survives save/load")
		_check(CraftingService.recipes("smithy").has(DB.recipe("smith_mirrorcast")), cid + ": the Mirrorcast survives save/load")
	_finish(r, kill_cb, pick_cb, t0)
	print("  %s boss time per boss: %s" % [cid, r["bosses"]])


## Region V save slot (REGION_SLOT, default 10).
func _slot_id() -> int:
	var e := OS.get_environment("REGION_SLOT")
	return int(e) if e != "" else 10


## A player reaches Emberrest's north road with what four regions dropped: the best of about forty item-level-19
## rares, the Crown of the Devoured Sun and a belt of flasks.
func _carried_kit() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(GameState.class_id) ^ 0x5e12
	var inv := GameState.inventory
	inv.add(ItemInstance.create("unique_crown_devoured_sun", 20))
	for i in 40:
		var it := LootGenerator.roll_rare_or_better(19, rng)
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


## A hidden room (S5): its door opened by `flag`, the chests behind it (the shutter's chests stand up to 11 m in).
func _loot_memory(cid: String, r: Dictionary, flag: String) -> bool:
	var d := _door_with(flag)
	_check(d != null, "%s: the door of %s" % [cid, flag])
	if d == null:
		return false
	await _wait(0.6)
	_check(d.is_open, "%s: the door of %s is open" % [cid, flag])
	var chests: Array = []
	var mid := Vector3.ZERO
	for it in _interactables("chest"):
		if is_instance_valid(it) and it.global_position.distance_to(d.global_position) < 11.0:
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
	var opened := 0
	for it in chests:
		if is_instance_valid(it) and not it.opened:
			await _walk_to(it.global_position, 1.5, 20.0)
			if is_instance_valid(it):
				it.interact(_area().player)
				opened += 1
	await _wait(0.5)
	# only what the chests dropped: loot left elsewhere lies behind walls a straight walk cannot cross
	for n in _area().find_children("*", "WorldItem", true, false):
		if is_instance_valid(n) and (n as Node3D).global_position.distance_to(mid) < 6.0:
			await _walk_to((n as Node3D).global_position, 1.0, 10.0)
			if is_instance_valid(n):
				n.interact(_area().player)
	_r["equipped"] += _equip_upgrades()
	_check(opened >= 2, "%s: %d chests opened behind %s" % [cid, opened, flag])
	await _walk_to(d.global_position - inward * 3.0, 1.0, 20.0)
	return d.is_open


# ----------------------------------------------------------------- the Hollow Boulevards: the Last Parade
func _parade() -> AreaEvent:
	for e in _area().find_children("*", "AreaEvent", true, false):
		if (e as AreaEvent).event_id == "hollow_boulevards_last_parade":
			return e
	return null


func _boulevards(cid: String, r: Dictionary) -> bool:
	await _via(BV_IN)
	await _touch_waypoint(cid)
	var ev := _parade()
	_check(ev != null, cid + ": the Last Parade event")
	if ev == null:
		return false
	var t := gt
	var deaths: int = r["deaths"]
	while not GameState.has_flag("hollow_boulevards_last_parade") and gt - t < SECTION_CAP * 1.5:
		if r["deaths"] != deaths:  # the area reset: the event starts over, and so does its time
			deaths = r["deaths"]
			t = gt
		ev = _parade()
		if ev == null:
			await _wait(0.5)
			continue
		var plaza := ev.global_position
		if ev.state == "idle":
			_route = BV_NORTH.slice(0, 3)
			await _fight_to(plaza, 5.0)
		var waves := func(e: Enemy) -> bool:
			var cur := _parade()
			return (cur != null and e in cur.alive) or e.global_position.distance_to(plaza) < 20.0
		await _clear(r, waves, 20.0)
		await _wait(0.5)
	_check(GameState.has_flag("hollow_boulevards_last_parade"), cid + ": the Last Parade broken (event flag)")
	var lamp := _switch("lamp", "hollow_boulevards_parade_lamp")
	_check(lamp != null, cid + ": the parade lamp")
	if lamp == null:
		return false
	await _use(lamp)
	_check(GameState.has_flag("hollow_boulevards_parade_lamp"), cid + ": the parade lamp lit")
	ev = _parade()
	if ev != null:
		await _wait(0.5)
		_check(await _open_chests_near(ev.global_position, 6.0) >= 1, cid + ": the plaza's reward chest")
	_check(QuestManager.status("q21_last_parade") == "ready", cid + ": Q21 ready")
	await _shot("94_%s_parade" % cid)
	# S5: the alcove off the north-west ring road, opened by the mirror across the street
	await _via(BV_ALCOVE)
	if await _wake(cid, r, "mirror", "hollow_boulevards_alcove"):
		await _loot_memory(cid, r, "hollow_boulevards_alcove")
	return GameState.has_flag("hollow_boulevards_parade_lamp")


# ----------------------------------------------------------------- the Stopped Quarter: three clocks, Ossory
func _quarter(cid: String, r: Dictionary) -> bool:
	await _via(SQ_WEST)
	var ok := await _wake(cid, r, "clock", "stopped_quarter_hand_west")
	await _via(SQ_SOUTH)
	ok = await _wake(cid, r, "clock", "stopped_quarter_hand_south") and ok
	# S5: the workshop's clockwork at the south lane's end, then its shutter
	await _via(SQ_CLOCKWORK)
	if await _wake(cid, r, "clock", "stopped_quarter_alcove"):
		await _loot_memory(cid, r, "stopped_quarter_alcove")
	await _via(SQ_EAST)
	ok = await _wake(cid, r, "clock", "stopped_quarter_hand_east") and ok
	if not ok:
		return false
	await _wait(0.5)
	_check(GameState.has_flag("stopped_quarter_time_restarted"), cid + ": the quarter's time restarts with the third clock")
	await _via(SQ_COURT)
	var gate := _door_with("stopped_quarter_hand_west")
	_check(gate != null and gate.is_open, cid + ": the archive gate opens to the three clocks")
	var to := gt
	await _via(SQ_INSIDE)
	_route = SQ_FROM_ENTRY + SQ_INSIDE  # a death in the court: back from the entry
	_check(await _slay_named(r, "Bellwarden Ossory"), cid + ": Bellwarden Ossory slain")
	r["bosses"]["bellwarden_ossory"] = snappedf(gt - to, 0.1)
	_check(GameState.has_flag("stopped_quarter_ossory_defeated"), cid + ": stopped_quarter_ossory_defeated")
	if not await _pick_quest_item(cid, "hour_key"):
		return false
	_check(QuestManager.status("q22_stopped_hours") == "ready", cid + ": Q22 ready")
	await _shot("95_%s_ossory" % cid)
	return true


# ----------------------------------------------------------------- the Mirror Galleries: four mirrors, two locks
func _galleries(cid: String, r: Dictionary) -> bool:
	await _touch_waypoint(cid)
	await _via(MG_WEST)
	var ok := await _wake(cid, r, "mirror", "mirror_galleries_mirror_west")
	await _via(MG_EAST)
	ok = await _wake(cid, r, "mirror", "mirror_galleries_mirror_east") and ok
	await _wait(0.5)
	_check(GameState.has_flag("mirror_galleries_lock_portrait"), cid + ": the Portrait Door's lock flag")
	await _via(MG_PORTRAIT)
	var portrait := _door_with("mirror_galleries_mirror_west")
	_check(portrait != null and portrait.is_open, cid + ": the Portrait Door opens to its two mirrors")
	if not ok:
		return false
	await _via(MG_REFLECT)
	ok = await _wake(cid, r, "mirror", "mirror_galleries_mirror_north")
	await _via(MG_SCRIPT)
	ok = await _wake(cid, r, "mirror", "mirror_galleries_mirror_scriptorium") and ok
	await _wait(0.5)
	_check(GameState.has_flag("mirror_galleries_lock_glass"), cid + ": the Glass Door's lock flag")
	# S5: the small mirror in the scriptorium's shelves opens the reliquary across the galleries
	await _via(MG_HIDDEN)
	if await _wake(cid, r, "mirror", "mirror_galleries_alcove"):
		await _via(MG_RELIQUARY)
		await _loot_memory(cid, r, "mirror_galleries_alcove")
	await _via(MG_STAIR)
	var glass := _door_with("mirror_galleries_mirror_north")
	_check(glass != null and glass.is_open, cid + ": the Glass Door opens to its two mirrors")
	await _via(MG_DOWN)
	_check(QuestManager.status("s5_what_was_forgotten") == "ready", cid + ": S5 ready (three memories)")
	return ok


# ----------------------------------------------------------------- the Hall of Reflections: Selvane
func _hall(cid: String, r: Dictionary) -> bool:
	await _touch_waypoint(cid)
	await _via(HR_CORRIDOR)
	await _via(HR_ROUND)
	_route = HR_CORRIDOR + HR_ROUND  # a death in the hall: back up the corridor
	if not GameState.has_flag("selvane_defeated") and not await _timed_boss(r, "selvane", cid):
		return false
	_check(GameState.has_flag("selvane_defeated"), cid + ": selvane_defeated")
	if not await _pick_quest_item(cid, "silvered_eye"):
		return false
	_check(QuestManager.status("q23_through_the_glass") == "ready", cid + ": Q23 ready")
	await _shot("96_%s_selvane" % cid)
	return await _portal_home("lampwick", cid)


# ----------------------------------------------------------------- the Great Archive: the Nameless Archivist
func _archive_gate() -> Door:
	for d in _area().find_children("*", "Door", true, false):
		if (d as Door).required_item.contains("silvered_eye"):
			return d
	return null


func _archive_hall(cid: String, r: Dictionary) -> bool:
	await _touch_waypoint(cid)
	await _via(GA_IN)
	await _wait(2.5)
	var gate := _archive_gate()
	_check(gate != null and gate.is_open, cid + ": the Archive Gate opens to the Hour Key and the Silvered Eye")
	await _via(GA_HALL)
	_route = GA_IN + GA_HALL
	if not GameState.has_flag("nameless_archivist_defeated") and not await _timed_boss(r, "nameless_archivist", cid):
		return false
	_check(GameState.has_flag("nameless_archivist_defeated"), cid + ": nameless_archivist_defeated")
	_check(QuestManager.status("q24_the_nameless") == "ready", cid + ": Q24 ready")
	await _shot("97_%s_archivist" % cid)
	return await _portal_home("lampwick", cid)
