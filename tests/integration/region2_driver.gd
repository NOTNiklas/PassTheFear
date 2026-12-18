extends "res://tests/integration/region_driver.gd"
## FP-09h region loop driver for Region II, the Bloodwood (REGION_BLOODWOOD.md, quests Q5–Q9), per class:
##   camp (Marr: Q5) → Thornwatch (Seren: Q5 in, Q6) → Glade: win "The Bloodbloom", burn the pod
##   → Thornwatch (Q6 in, Q7 + Q8) → Glade → Rotmire: three lanterns, the thorn gate, the Mire Matron,
##   the Heartwood Ember → Glade → Hollow Root: two heart sacs, the Sphincter, Gnarlmaw, the Thornheart Seed
##   → portal home to Thornwatch (Q7 + Q8 in, Q9) → back down to the Gorging Hall → the Thornheart: the
##   gate (Ember + Seed), the Mother → portal home (Q9 in) → save/load round trip.
## Run: REGION=2 godot --headless --path . res://tests/smoke.tscn
## Options as region_driver.gd (LOOP_CLASSES, LOOP_SPEED, LOOP_SEED, SMOKE_SHOTS); REGION_LEVEL defaults to 12.

const RM_WALK := [Vector2(30, -54), Vector2(20, -42), Vector2(6, -30)]
const RM_WEST := [Vector2(-10, -26), Vector2(-27, -20)]
const RM_EAST := [Vector2(-10, -26), Vector2(6, -30), Vector2(4, -14), Vector2(18, -4), Vector2(27, 8)]
const RM_NORTH := [Vector2(20, 28), Vector2(4, 38), Vector2(-13, 42)]
const RM_MATRON := [Vector2(4, 38), Vector2(20, 28), Vector2(27, 8), Vector2(18, -4), Vector2(4, -14), Vector2(2, 0),
	Vector2(2, 6)]
const HR_GALLERY := [Vector2(0, 9), Vector2(0, 22), Vector2(0, 30)]
const HR_WELL := [Vector2(15, 32), Vector2(26, 32), Vector2(36, 32)]
const HR_HALL := [Vector2(26, 32), Vector2(15, 32), Vector2(0, 32), Vector2(0, 42), Vector2(0, 52), Vector2(0, 62),
	Vector2(0, 70), Vector2(0, 78)]
const TH_UP := [Vector2(-9, -30), Vector2(7, -16), Vector2(0, -2)]
const TH_IN := [Vector2(0, 8), Vector2(0, 14)]


func _play(cid: String) -> void:
	_seed_run(cid)
	GameState.new_character(cid, "Region")
	QuestManager.reset()
	GameState.save_slot = _slot_id()
	var lv := int(OS.get_environment("REGION_LEVEL")) if OS.get_environment("REGION_LEVEL") != "" else 12
	while GameState.level < lv:
		GameState.add_xp(GameState.xp_needed())
	_allocate_passives()
	_region_one_kit()
	# Ashmark is behind the player: its chain done, the Ash King down
	var done := {}
	for q in ["q1_smoke", "q2_deep", "q3_ramparts", "q4_ash_king"]:
		done[q] = {"status": "done", "progress": {}}
	QuestManager.load_dict(done)
	GameState.set_flag("ash_king_defeated")
	var r := {"class": cid, "kills": 0, "deaths": 0, "picked": 0, "equipped": 0, "passives": 0, "crafted": "",
		"route_s": 0.0, "boss_s": 0.0, "total_s": 0.0, "level": GameState.level,
		"casts": 0, "dodges": 0, "boss_life": 1.0, "assists": 0}
	var kill_cb := func(_a, _b, _c, _d): r["kills"] += 1
	var pick_cb := func(_i): r["picked"] += 1
	EventBus.enemy_killed.connect(kill_cb)
	EventBus.item_picked.connect(pick_cb)
	_r = r
	var t0 := gt
	var ok := await _enter("hub") != null
	ok = ok and await _accept("captain_marr", "q5_east_road", cid)
	ok = ok and await _through_portal("thornwatch", cid)
	ok = ok and await _turn_in("seren", "q5_east_road", cid)
	ok = ok and await _accept("seren", "q6_bleeding_glade", cid)
	ok = ok and await _through_portal("glade", cid)
	ok = ok and await _bloodbloom(cid, r)
	ok = ok and await _back_to_thornwatch(cid)
	ok = ok and await _turn_in("seren", "q6_bleeding_glade", cid)
	ok = ok and await _accept("seren", "q7_rot_and_lantern", cid)
	ok = ok and await _accept("seren", "q8_hollow_root", cid)
	ok = ok and await _to_glade(cid)
	if ok:
		await _via([Vector2(-8, 4), Vector2(-4, 18), Vector2(-14, 34), Vector2(-30, 50), Vector2(-44, 60)])
	ok = ok and await _through_portal("rotmire", cid)
	ok = ok and await _rotmire(cid, r)
	ok = ok and await _through_portal("glade", cid)
	if ok:
		await _via([Vector2(-30, 50), Vector2(-14, 34), Vector2(-4, 18), Vector2(10, 18), Vector2(22, 36),
			Vector2(36, 54), Vector2(43, 59)])
	ok = ok and await _through_portal("hollow_root", cid)
	ok = ok and await _hollow_root(cid, r)
	ok = ok and await _turn_in("seren", "q7_rot_and_lantern", cid)
	ok = ok and await _turn_in("seren", "q8_hollow_root", cid)
	ok = ok and await _accept("seren", "q9_thornheart", cid)
	ok = ok and await _waypoint("hollow_root", cid)
	if ok:
		await _via(HR_GALLERY + HR_HALL.slice(2) + [Vector2(0, 86), Vector2(10, 95)])
	ok = ok and await _through_portal("thornheart", cid)
	ok = ok and await _thornheart(cid, r)
	ok = ok and await _turn_in("seren", "q9_thornheart", cid)
	if ok:
		await _collect_loot()  # a full bag drops the reward at the player's feet
		var robe := GameState.inventory.all_items().any(func(it): return (it as ItemInstance).base_id == "unique_thornmother_embrace") \
			or GameState.stash.all_items().any(func(it): return (it as ItemInstance).base_id == "unique_thornmother_embrace")
		robe = robe or GameState.inventory.all_items().any(func(it): return (it as ItemInstance).base_id == "unique_thornmother_embrace")
		_check(robe, cid + ": the Mother's reward (Thornmother's Embrace) received")
	r["route_s"] = snappedf(gt - t0, 0.1)
	_check(ok and QuestManager.is_done("q9_thornheart"), cid + ": Region II played through to the Mother's hand-in")
	if ok:
		r["level"] = GameState.level
		_check(SaveManager.save_game(_slot_id()), cid + ": save")
		var before := SaveSnapshot.take()
		GameState.new_character("warrior", "Other")
		_check(SaveManager.load_game(_slot_id()), cid + ": load")
		var diff := SaveSnapshot.diff(before, SaveSnapshot.take())
		_check(diff == "", "%s: loaded state equals saved state %s" % [cid, diff])
		for f in ["glade_bloodbloom_burned", "rotmire_lantern_west", "rotmire_lantern_east", "rotmire_lantern_north",
				"rotmire_matron_defeated", "hollow_sac_a", "hollow_sac_b", "gnarlmaw_defeated", "thornheart_defeated"]:
			_check(GameState.has_flag(f), "%s: world flag %s survives save/load" % [cid, f])
		for q in ["q5_east_road", "q6_bleeding_glade", "q7_rot_and_lantern", "q8_hollow_root", "q9_thornheart"]:
			_check(QuestManager.is_done(q), "%s: quest %s done after save/load" % [cid, q])
	_finish(r, kill_cb, pick_cb, t0)


## A player reaches Thornwatch with what Ashmark dropped: the best of a few dozen level-10 rares and a
## belt of flasks. A bare starter kit at level 12 is no character anyone brings to Region II.
func _region_one_kit() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(GameState.class_id) ^ 0x51ab
	var inv := GameState.inventory
	for i in 40:
		var it := LootGenerator.roll_rare_or_better(10, rng)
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


## Region II save slot (REGION_SLOT, default 7).
func _slot_id() -> int:
	var e := OS.get_environment("REGION_SLOT")
	return int(e) if e != "" else 7


func _to_glade(cid: String) -> bool:
	if GameState.has_waypoint("glade"):
		return await _waypoint("glade", cid)
	return await _through_portal("glade", cid)


func _back_to_thornwatch(cid: String) -> bool:
	if GameState.has_waypoint("thornwatch"):
		return await _waypoint("thornwatch", cid)
	await _via([Vector2(-8, -8), Vector2(-20, -26), Vector2(-34, -44), Vector2(-42, -60)])
	return await _through_portal("thornwatch", cid)


func _pick_quest_item(cid: String, item: String) -> bool:
	var t := gt
	while not GameState.has_quest_item(item) and gt - t < 30.0:
		for it in _interactables("quest_item"):
			await _use(it)
		await _wait(0.5)
	_check(GameState.has_quest_item(item), "%s: %s taken" % [cid, item])
	return GameState.has_quest_item(item)


# ----------------------------------------------------------------- the Glade: The Bloodbloom
## The event node of the current Glade (a death reloads the area, so it is looked up every round).
func _bloom_event() -> AreaEvent:
	for e in _area().find_children("*", "AreaEvent", true, false):
		if (e as AreaEvent).event_id == "glade_bloodbloom":
			return e
	return null


func _bloodbloom(cid: String, r: Dictionary) -> bool:
	await _via([Vector2(-34, -44), Vector2(-20, -26), Vector2(-8, -8), Vector2(-3, -2)])
	var ev := _bloom_event()
	_check(ev != null, cid + ": the Bloodbloom event")
	if ev == null:
		return false
	var t := gt
	while not GameState.has_flag("glade_bloodbloom") and gt - t < SECTION_CAP * 1.5:
		ev = _bloom_event()
		if ev == null:
			await _wait(0.5)
			continue
		var pod := ev.global_position
		if ev.state == "idle":
			await _fight_to(pod, 8.0)
		var waves := func(e: Enemy) -> bool:
			var cur := _bloom_event()
			return (cur != null and e in cur.alive) or e.global_position.distance_to(pod) < 22.0
		await _clear(r, waves, 20.0)
		await _wait(0.5)
	_check(GameState.has_flag("glade_bloodbloom"), cid + ": The Bloodbloom won (event flag)")
	var torch := _switch("beacon", "glade_bloodbloom_burned")
	_check(torch != null, cid + ": the pod can be burned")
	if torch == null:
		return false
	await _use(torch)
	_check(GameState.has_flag("glade_bloodbloom_burned"), cid + ": the Bloodbloom burned")
	await _shot("71_%s_bloodbloom" % cid)
	return GameState.has_flag("glade_bloodbloom_burned")


# ----------------------------------------------------------------- the Rotmire
func _lantern(cid: String, r: Dictionary, flag: String) -> bool:
	var l := _switch("lantern", flag)
	_check(l != null, "%s: lantern %s" % [cid, flag])
	if l == null:
		return false
	await _clear_near(r, l.global_position, 12.0)
	await _use(l)
	_check(GameState.has_flag(flag), "%s: %s lit" % [cid, flag])
	return GameState.has_flag(flag)


func _rotmire(cid: String, r: Dictionary) -> bool:
	await _via(RM_WALK + RM_WEST)
	var ok := await _lantern(cid, r, "rotmire_lantern_west")
	await _via(RM_EAST)
	ok = ok and await _lantern(cid, r, "rotmire_lantern_east")
	await _via(RM_NORTH)
	ok = ok and await _lantern(cid, r, "rotmire_lantern_north")
	if not ok:
		return false
	await _wait(1.0)
	var gate_open := true
	for d in _area().find_children("*", "Door", true, false):
		gate_open = gate_open and (d as Door).is_open
	_check(gate_open, cid + ": the thorns around the Matron fall")
	await _via(RM_MATRON)
	_check(await _slay_named(r, "The Mire Matron"), cid + ": the Mire Matron slain")
	_check(GameState.has_flag("rotmire_matron_defeated"), cid + ": rotmire_matron_defeated")
	ok = await _pick_quest_item(cid, "heartwood_ember")
	await _shot("72_%s_matron" % cid)
	await _via([Vector2(2, 0), Vector2(4, -14), Vector2(6, -30), Vector2(20, -42), Vector2(30, -54)])
	return ok


# ----------------------------------------------------------------- the Hollow Root
func _hollow_root(cid: String, r: Dictionary) -> bool:
	await _via(HR_GALLERY)
	var a := _switch("sac", "hollow_sac_a")
	_check(a != null, cid + ": heart sac A")
	if a == null:
		return false
	await _clear_near(r, a.global_position, 14.0)
	await _use(a)
	await _via(HR_WELL)
	var b := _switch("sac", "hollow_sac_b")
	_check(b != null, cid + ": heart sac B")
	if b == null:
		return false
	await _clear_near(r, b.global_position, 12.0)
	await _use(b)
	_check(GameState.has_flag("hollow_sac_a") and GameState.has_flag("hollow_sac_b"), cid + ": both heart sacs burst")
	await _wait(1.0)
	await _via(HR_HALL)
	_route = HR_GALLERY + HR_HALL.slice(2)  # a death in the hall: back from the entrance through the gallery
	# the walk up the hall can already have drawn and killed him (the bot fights whatever comes close)
	if not GameState.has_flag("gnarlmaw_defeated") and not await _boss(r, "gnarlmaw", cid):
		return false
	await _wait(3.8)
	_check(GameState.has_flag("gnarlmaw_defeated"), cid + ": gnarlmaw_defeated")
	if not await _pick_quest_item(cid, "thornheart_seed"):
		return false
	await _shot("73_%s_gnarlmaw" % cid)
	return await _portal_home("thornwatch", cid)


func _portal_home(area_id: String, cid: String) -> bool:
	var home: Interactable = null
	for it in _interactables("portal"):
		if it.target_area == area_id:
			home = it
	_check(home != null, "%s: a portal home to %s" % [cid, area_id])
	if home == null:
		return false
	await _walk_to(home.global_position, 1.2, 60.0)
	home.interact(_area().player)
	await EventBus.area_entered
	await _wait(0.4)
	death_area = area_id
	death_spawn = "default"
	_route = []
	_check(_area().area_id == area_id, "%s: back in %s" % [cid, area_id])
	return _area().area_id == area_id


# ----------------------------------------------------------------- the Thornheart
func _thornheart(cid: String, r: Dictionary) -> bool:
	await _via(TH_UP)
	await _wait(1.0)
	var gate_open := false
	for d in _area().find_children("*", "Door", true, false):
		gate_open = (d as Door).is_open or (d as Door).conditions_met()
	_check(gate_open, cid + ": the thorn gate knows the Ember and the Seed")
	await _via(TH_IN)
	_route = TH_UP + TH_IN
	if not GameState.has_flag("thornheart_defeated") and not await _boss(r, "thorn_mother", cid):
		return false
	await _wait(3.8)
	_check(GameState.has_flag("thornheart_defeated"), cid + ": thornheart_defeated")
	await _shot("74_%s_mother" % cid)
	return await _portal_home("thornwatch", cid)


## Before a hand-in in town the bot sells the spare gear in its bag, as a player would (Region II runs long
## enough to fill the bag, and a full bag drops the quest reward on the floor).
func _turn_in(npc_id: String, qid: String, cid: String) -> bool:
	for it in GameState.inventory.all_items():
		var b := DB.item((it as ItemInstance).base_id)
		if b != null and b.slot != "" and not b.tags.has("unique"):
			GameState.inventory.remove(it)
	return await super._turn_in(npc_id, qid, cid)
