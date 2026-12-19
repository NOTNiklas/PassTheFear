extends "res://tests/integration/region2_driver.gd"
## FP-10h region loop driver for Region III, the Sunken Crown (REGION_SUNKEN_CROWN.md, quests Q10–Q14 and
## the side quest S3), per class:
##   Thornwatch (Seren: Q10) → the coast road → Saltmere (Oriel: Q10 in, Q11; Tamsin: S3)
##   → the Causeway: win the Turning Tide, seal the culverts; wake the colossus vault's obelisk, open the vault
##   → Saltmere (Q11 in, Q12 + Q13) → the Coral Quarter: the vault obelisk and vault, three sluices, Archivist
##   Thessane, the Tide Sigil → the Causeway → the Tide Archive: obelisks A and B, the hidden vault obelisk and
##   the vault behind the Reading Pool, the Sealed Stair → the Pearl Vaults: Corallith, the Pearl Seal, the
##   reward room → portal home (Q12, Q13, S3 in, Q14) → the drowned stair → the Crown Sanctum: the Crown
##   Gate, the Drowned Emperor → portal home (Q14 in) → save/load round trip.
## Run: REGION=3 godot --headless --path . res://tests/smoke.tscn
## Options as region_driver.gd (LOOP_CLASSES, LOOP_SPEED, LOOP_SEED, SMOKE_SHOTS); REGION_LEVEL defaults to 13,
## REGION_SLOT to 8. Routes are screen points (the layout scripts' S(): right, up).

const REGION_LEVEL := 13

# the Causeway (causeway.gd: ENTRY (0, -63), the plaza at the origin, the waypoint at P(292°, 20.5))
const CW_ROAD := [Vector2(0, -55), Vector2(0, -44), Vector2(0, -30), Vector2(4, -20), Vector2(6, -17)]
const CW_RUNE := [Vector2(-11, 11), Vector2(-22, 20), Vector2(-34, 24)]
const CW_VAULT := [Vector2(-36, 14), Vector2(-30, 0), Vector2(-26, -10)]
# the Coral Quarter (coral_quarter.gd: ENTRY (0, -54), the reading hall at (0, 22), canals at y 22 and x 0)
const CQ_IN := [Vector2(-6, -47), Vector2(-8, -45)]
const CQ_RUNE := [Vector2(12, -48), Vector2(30, -50), Vector2(38, -45)]
const CQ_VAULT := [Vector2(20, -50), Vector2(0, -46), Vector2(-14, -36), Vector2(-30, -28)]
const CQ_WEST := [Vector2(-40, -8), Vector2(-42, 6), Vector2(-40, 15)]
const CQ_NORTH := [Vector2(-36, 34), Vector2(-24, 42), Vector2(-10, 50)]
const CQ_EAST := [Vector2(14, 48), Vector2(24, 40), Vector2(38, 30)]
const CQ_HALL := [Vector2(38, 8), Vector2(20, 5), Vector2(4, 5), Vector2(0, 9)]
const CQ_INSIDE := [Vector2(0, 14), Vector2(0, 18)]
const CQ_FROM_ENTRY := [Vector2(0, -40), Vector2(0, -20), Vector2(0, 0), Vector2(0, 9)]
const CQ_OUT := [Vector2(0, 9), Vector2(0, 0), Vector2(0, -20), Vector2(0, -40), Vector2(0, -50)]
# the Causeway from the coral arch to the archive portico (ROAD_NW back to the plaza, ROAD_NE out)
const CW_TO_ARCHIVE := [Vector2(-22, 34), Vector2(-11, 11), Vector2(0, 14), Vector2(11, 11), Vector2(22, 36),
	Vector2(30, 52)]
# the Tide Archive (tide_archive.gd: portico (0, 0), stacks (0, 32), pool (-36, 32), scriptorium (36, 32),
# the niche (42, 48), the Sealed Stair (0, 63))
const TA_IN := [Vector2(-4, -3), Vector2(0, 4), Vector2(0, 14), Vector2(0, 24)]
const TA_OB_A := [Vector2(0, 30), Vector2(-8, 36)]
const TA_SCRIPT := [Vector2(0, 32), Vector2(12, 32), Vector2(24, 32), Vector2(36, 30), Vector2(40, 26)]
const TA_NICHE := [Vector2(36, 32), Vector2(42, 40), Vector2(42, 46)]
const TA_POOL := [Vector2(42, 40), Vector2(36, 32), Vector2(24, 32), Vector2(12, 32), Vector2(0, 32),
	Vector2(-12, 32), Vector2(-24, 32), Vector2(-34, 32)]
const TA_STAIR := [Vector2(-34, 32), Vector2(-24, 32), Vector2(-12, 32), Vector2(0, 34), Vector2(0, 42),
	Vector2(0, 50)]
const TA_DOWN := [Vector2(0, 58), Vector2(0, 64)]
# the Pearl Vaults (pearl_vaults.gd: landing (0, 0), centre hall (0, 26), Warden's Hall (0, 62), reward room (0, 86))
const PV_IN := [Vector2(-3, 0), Vector2(0, 6), Vector2(0, 14), Vector2(0, 22), Vector2(0, 32), Vector2(0, 40),
	Vector2(0, 50)]
const PV_REWARD := [Vector2(0, 70), Vector2(0, 76), Vector2(0, 82)]
# Saltmere to the drowned stair (saltmere.gd SANCTUM (-13.5, 18.8), round the lighthouse at (-3, 14))
const SM_STAIR := [Vector2(0, 6), Vector2(-8, 8), Vector2(-12, 13)]
# the Crown Sanctum (crown_sanctum.gd: ENTRY (0, -44), the Crown Gate at (0, 5.5), the hall at (0, 24))
const CS_IN := [Vector2(5, -39), Vector2(0, -32), Vector2(0, -20), Vector2(0, -8), Vector2(0, 1)]
const CS_HALL := [Vector2(0, 8), Vector2(0, 14)]

const R3_FLAGS := ["causeway_turning_tide", "causeway_culverts_sealed", "causeway_vault", "coral_vault",
	"coral_sluice_west", "coral_sluice_north", "coral_sluice_east", "coral_thessane_defeated",
	"archive_obelisk_a", "archive_obelisk_b", "archive_vault", "corallith_defeated", "drowned_emperor_defeated"]
const R3_QUESTS := ["q10_coast_road", "q11_turning_tide", "q12_sluice_and_sigil", "q13_pearl_vaults",
	"q14_drowned_emperor", "s3_what_the_sea_kept"]
const R3_WAYPOINTS := ["saltmere", "causeway", "coral_quarter", "tide_archive", "pearl_vaults", "crown_sanctum"]


func _play(cid: String) -> void:
	_seed_run(cid)
	GameState.new_character(cid, "Region")
	QuestManager.reset()
	GameState.save_slot = _slot_id()
	var lv := int(OS.get_environment("REGION_LEVEL")) if OS.get_environment("REGION_LEVEL") != "" else REGION_LEVEL
	while GameState.level < lv:
		GameState.add_xp(GameState.xp_needed())
	_allocate_passives()
	_earlier_regions_kit()
	# Ashmark and the Bloodwood are behind the player: both chains done, the Ash King and the Mother down
	var done := {}
	for q in ["q1_smoke", "q2_deep", "q3_ramparts", "q4_ash_king", "q5_east_road", "q6_bleeding_glade",
			"q7_rot_and_lantern", "q8_hollow_root", "q9_thornheart"]:
		done[q] = {"status": "done", "progress": {}}
	QuestManager.load_dict(done)
	for f in ["fields_bell_rung", "warning_bell", "mines_lever_a", "mines_lever_b", "slag_overseer_defeated",
			"ramparts_captain_1", "ramparts_captain_2", "ramparts_captain_3", "ramparts_beacon_lit", "ash_king_defeated",
			"glade_bloodbloom", "glade_bloodbloom_burned", "rotmire_lantern_west", "rotmire_lantern_east",
			"rotmire_lantern_north", "rotmire_matron_defeated", "hollow_sac_a", "hollow_sac_b", "gnarlmaw_defeated",
			"thornheart_defeated"]:
		GameState.set_flag(f)
	for w in ["hub", "fields", "ramparts", "thornwatch", "glade", "hollow_root"]:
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
	var ok := await _enter("thornwatch") != null
	death_area = "thornwatch"
	# Q10: Seren sends the player up the coast road to Oriel
	ok = ok and await _accept("seren", "q10_coast_road", cid)
	ok = ok and await _through_portal("saltmere", cid)
	ok = ok and await _turn_in("oriel", "q10_coast_road", cid)
	ok = ok and await _accept("oriel", "q11_turning_tide", cid)
	ok = ok and await _accept("tamsin", "s3_what_the_sea_kept", cid)
	# Q11: the Turning Tide; S3's first vault
	ok = ok and await _through_portal("causeway", cid)
	ok = ok and await _causeway(cid, r)
	ok = ok and await _waypoint("saltmere", cid)
	ok = ok and await _turn_in("oriel", "q11_turning_tide", cid)
	ok = ok and await _accept("oriel", "q12_sluice_and_sigil", cid)
	ok = ok and await _accept("oriel", "q13_pearl_vaults", cid)
	# Q12: the Coral Quarter
	ok = ok and await _waypoint("causeway", cid)
	if ok:
		await _via([Vector2(0, 14), Vector2(-11, 11), Vector2(-22, 34), Vector2(-30, 52)])
	ok = ok and await _through_portal("coral_quarter", cid)
	ok = ok and await _coral(cid, r)
	ok = ok and await _through_portal("causeway", cid)
	# Q13: the Tide Archive and the Pearl Vaults
	if ok:
		await _via(CW_TO_ARCHIVE)
	ok = ok and await _through_portal("tide_archive", cid)
	ok = ok and await _archive(cid, r)
	ok = ok and await _through_portal("pearl_vaults", cid)
	ok = ok and await _vaults(cid, r)
	ok = ok and await _turn_in("oriel", "q12_sluice_and_sigil", cid)
	ok = ok and await _turn_in("oriel", "q13_pearl_vaults", cid)
	ok = ok and await _turn_in("tamsin", "s3_what_the_sea_kept", cid)
	if ok:
		await _collect_loot()
		_check(_has_item(func(it: ItemInstance) -> bool: return it.base_id == "gold_ring" and it.rarity == ItemInstance.Rarity.RARE),
			cid + ": S3's rare Gold Ring received")
		r["passives"] += _allocate_passives()
	# Q14: the Drowned Emperor
	ok = ok and await _accept("oriel", "q14_drowned_emperor", cid)
	if ok:
		await _via(SM_STAIR)
	ok = ok and await _through_portal("crown_sanctum", cid)
	ok = ok and await _sanctum(cid, r)
	ok = ok and await _turn_in("oriel", "q14_drowned_emperor", cid)
	if ok:
		await _collect_loot()  # a full bag drops the reward at the player's feet
		_check(_has_item(func(it: ItemInstance) -> bool: return it.base_id == "unique_tidebound_diadem"),
			cid + ": the Emperor's reward (the Tidebound Diadem) received")
	r["route_s"] = snappedf(gt - t0, 0.1)
	_check(ok and QuestManager.is_done("q14_drowned_emperor"), cid + ": Region III played through to the Emperor's hand-in")
	if ok:
		r["level"] = GameState.level
		_check(SaveManager.save_game(_slot_id()), cid + ": save")
		var before := SaveSnapshot.take()
		GameState.new_character("warrior", "Other")
		_check(SaveManager.load_game(_slot_id()), cid + ": load")
		var diff := SaveSnapshot.diff(before, SaveSnapshot.take())
		_check(diff == "", "%s: loaded state equals saved state %s" % [cid, diff])
		_check(SaveManager.last_notes.is_empty(), "%s: load without repairs %s" % [cid, SaveManager.last_notes])
		for f in R3_FLAGS:
			_check(GameState.has_flag(f), "%s: world flag %s survives save/load" % [cid, f])
		for q in R3_QUESTS:
			_check(QuestManager.is_done(q), "%s: quest %s done after save/load" % [cid, q])
		for w in R3_WAYPOINTS:
			_check(GameState.has_waypoint(w), "%s: waypoint %s survives save/load" % [cid, w])
		for qi in ["tide_sigil", "pearl_seal"]:
			_check(GameState.has_quest_item(qi), "%s: quest item %s survives save/load" % [cid, qi])
	_finish(r, kill_cb, pick_cb, t0)
	print("  %s boss time per boss: %s" % [cid, r["bosses"]])


## Region III save slot (REGION_SLOT, default 8).
func _slot_id() -> int:
	var e := OS.get_environment("REGION_SLOT")
	return int(e) if e != "" else 8


## A player reaches Saltmere with what the first two regions dropped: the best of about forty item-level-12
## rares and a belt of flasks.
func _earlier_regions_kit() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(GameState.class_id) ^ 0x5c3a
	var inv := GameState.inventory
	for i in 40:
		var it := LootGenerator.roll_rare_or_better(12, rng)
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


func _has_item(pred: Callable) -> bool:
	for it in GameState.inventory.all_items() + GameState.stash.all_items():
		if pred.call(it):
			return true
	for slot in GameState.inventory.equipment:
		var it = GameState.inventory.equipment[slot]
		if it != null and pred.call(it):
			return true
	return false


## The boss fight with its time logged per boss (balance signal).
func _timed_boss(r: Dictionary, boss_id: String, cid: String) -> bool:
	var before := float(r["boss_s"])
	var won := await _boss(r, boss_id, cid)
	r["bosses"][boss_id] = snappedf(float(r["boss_s"]) - before, 0.1)
	return won


## Wakes the rune obelisk / turns the wheel that sets `flag` (fighting its guard first).
func _wake(cid: String, r: Dictionary, style: String, flag: String) -> bool:
	if GameState.has_flag(flag):
		return true
	var s := _switch(style, flag)
	_check(s != null, "%s: switch %s" % [cid, flag])
	if s == null:
		return false
	await _clear_near(r, s.global_position, 10.0)
	s = _switch(style, flag)  # a death reloads the area
	if s == null:
		return false
	await _use(s)
	_check(GameState.has_flag(flag), "%s: %s set" % [cid, flag])
	return GameState.has_flag(flag)


func _door_with(flag: String) -> Door:
	for d in _area().find_children("*", "Door", true, false):
		if (d as Door).flags.has(flag):
			return d
	return null


## Opens the chests within `radius` of `at`, then picks up what they dropped.
func _open_chests_near(at: Vector3, radius: float) -> int:
	var n := 0
	for it in _interactables("chest"):
		if is_instance_valid(it) and not it.opened and Vector2(it.global_position.x - at.x, it.global_position.z - at.z).length() < radius:
			await _walk_to(it.global_position, 1.5, 30.0)
			if is_instance_valid(it):
				it.interact(_area().player)
				n += 1
	await _wait(0.5)
	await _collect_loot()
	_r["equipped"] += _equip_upgrades()
	return n


## Walks in front of the rune vault opened by `flag`, through its door and opens its chests (S3).
func _loot_vault(cid: String, r: Dictionary, flag: String) -> bool:
	var d := _door_with(flag)
	_check(d != null, "%s: the vault door of %s" % [cid, flag])
	if d == null:
		return false
	await _wait(0.6)
	_check(d.is_open, "%s: the vault %s is open" % [cid, flag])
	var front := d.global_basis.z.normalized()
	await _clear_near(r, d.global_position + front * 5.0, 9.0)
	await _walk_to(d.global_position + front * 3.0, 1.0, 20.0)
	await _walk_to(d.global_position - front * 3.5, 1.0, 20.0)
	var opened := await _open_chests_near(d.global_position - front * 4.0, 5.0)
	_check(opened >= 2, "%s: %d chests in the vault %s" % [cid, opened, flag])
	await _walk_to(d.global_position + front * 4.0, 1.0, 20.0)
	return d.is_open


# ----------------------------------------------------------------- the Drowned Causeway: the Turning Tide
func _tide_event() -> AreaEvent:
	for e in _area().find_children("*", "AreaEvent", true, false):
		if (e as AreaEvent).event_id == "causeway_turning_tide":
			return e
	return null


func _causeway(cid: String, r: Dictionary) -> bool:
	await _via(CW_ROAD)
	_check(GameState.has_waypoint("causeway"), cid + ": the plaza waypoint discovered")
	var ev := _tide_event()
	_check(ev != null, cid + ": the Turning Tide event")
	if ev == null:
		return false
	var t := gt
	while not GameState.has_flag("causeway_turning_tide") and gt - t < SECTION_CAP * 1.5:
		ev = _tide_event()
		if ev == null:
			await _wait(0.5)
			continue
		var plaza := ev.global_position
		if ev.state == "idle":
			_route = CW_ROAD
			await _fight_to(plaza, 6.0)
		var waves := func(e: Enemy) -> bool:
			var cur := _tide_event()
			return (cur != null and e in cur.alive) or e.global_position.distance_to(plaza) < 20.0
		await _clear(r, waves, 20.0)
		await _wait(0.5)
	_check(GameState.has_flag("causeway_turning_tide"), cid + ": The Turning Tide won (event flag)")
	var wheel := _switch("sluice", "causeway_culverts_sealed")
	_check(wheel != null, cid + ": the culvert sluice")
	if wheel == null:
		return false
	await _use(wheel)
	_check(GameState.has_flag("causeway_culverts_sealed"), cid + ": the culverts sealed")
	ev = _tide_event()
	if ev != null:
		_check(await _open_chests_near(ev.global_position, 4.0) >= 1, cid + ": the plaza's reward chest")
	_check(QuestManager.status("q11_turning_tide") == "ready", cid + ": Q11 ready")
	await _shot("80_%s_tide" % cid)
	# S3: the obelisk among the western wrecks, then the vault behind the colossus
	await _via(CW_RUNE)
	var ok := await _wake(cid, r, "rune", "causeway_vault")
	if ok:
		await _via(CW_VAULT)
		ok = await _loot_vault(cid, r, "causeway_vault")
	return GameState.has_flag("causeway_culverts_sealed")


# ----------------------------------------------------------------- the Coral Quarter
func _coral(cid: String, r: Dictionary) -> bool:
	await _via(CQ_IN)
	_check(GameState.has_waypoint("coral_quarter"), cid + ": the coral waypoint discovered")
	# S3: the obelisk in the south-east ruins, the vault in the south-west
	await _via(CQ_RUNE)
	if await _wake(cid, r, "rune", "coral_vault"):
		await _via(CQ_VAULT)
		await _loot_vault(cid, r, "coral_vault")
	# the three sluices
	await _via(CQ_WEST)
	var ok := await _wake(cid, r, "sluice", "coral_sluice_west")
	await _via(CQ_NORTH)
	ok = await _wake(cid, r, "sluice", "coral_sluice_north") and ok
	await _via(CQ_EAST)
	ok = await _wake(cid, r, "sluice", "coral_sluice_east") and ok
	if not ok:
		return false
	await _via(CQ_HALL)
	var gate := _door_with("coral_sluice_west")
	_check(gate != null and gate.is_open, cid + ": the reading hall's water-gate opens to the three sluices")
	await _via(CQ_INSIDE)
	_route = CQ_FROM_ENTRY + CQ_INSIDE
	_check(await _slay_named(r, "Archivist Thessane"), cid + ": Archivist Thessane slain")
	_check(GameState.has_flag("coral_thessane_defeated"), cid + ": coral_thessane_defeated")
	if not await _pick_quest_item(cid, "tide_sigil"):
		return false
	_check(QuestManager.status("q12_sluice_and_sigil") == "ready", cid + ": Q12 ready")
	await _shot("81_%s_thessane" % cid)
	await _via(CQ_OUT)
	return true


# ----------------------------------------------------------------- the Tide Archive
func _archive(cid: String, r: Dictionary) -> bool:
	await _via(TA_IN)
	_check(GameState.has_waypoint("tide_archive"), cid + ": the archive waypoint discovered")
	await _via(TA_OB_A)
	var ok := await _wake(cid, r, "rune", "archive_obelisk_a")
	await _via(TA_SCRIPT)
	ok = await _wake(cid, r, "rune", "archive_obelisk_b") and ok
	if not ok:
		return false
	# S3: the hidden obelisk in the niche, the vault behind the Reading Pool (and its ambush)
	await _via(TA_NICHE)
	if await _wake(cid, r, "rune", "archive_vault"):
		await _via(TA_POOL)
		await _clear_near(r, _area().player.global_position, 14.0)
		await _loot_vault(cid, r, "archive_vault")
	await _via(TA_STAIR)
	var gate := _door_with("archive_obelisk_a")
	_check(gate != null and gate.is_open, cid + ": the Sealed Stair opens to both obelisks")
	await _clear_near(r, gate.global_position if gate != null else _area().player.global_position, 10.0)
	await _via(TA_DOWN)
	return true


# ----------------------------------------------------------------- the Pearl Vaults: Corallith
func _vaults(cid: String, r: Dictionary) -> bool:
	await _via(PV_IN)
	_check(GameState.has_waypoint("pearl_vaults"), cid + ": the vaults waypoint discovered")
	_route = PV_IN  # a death in the Warden's Hall: back from the landing
	if not GameState.has_flag("corallith_defeated") and not await _timed_boss(r, "corallith", cid):
		return false
	_check(GameState.has_flag("corallith_defeated"), cid + ": corallith_defeated")
	if not await _pick_quest_item(cid, "pearl_seal"):
		return false
	var door := _door_with("corallith_defeated")
	_check(door != null and door.is_open, cid + ": the great vault door rolls aside")
	await _via(PV_REWARD)
	var rc := _area().get("reward_chest") as Interactable
	_check(rc != null, cid + ": the reward room's chest")
	if rc != null:
		var n := await _open_chests_near(rc.global_position, 2.0)
		if n == 0:
			print("  reward chest at %s opened=%s, player at %s" % [rc.global_position, rc.opened, _area().player.global_position])
		_check(n >= 1, cid + ": the reward room's chest opened")
	_check(QuestManager.status("q13_pearl_vaults") == "ready", cid + ": Q13 ready")
	await _shot("82_%s_corallith" % cid)
	return await _portal_home("saltmere", cid)


# ----------------------------------------------------------------- the Crown Sanctum: the Drowned Emperor
func _sanctum(cid: String, r: Dictionary) -> bool:
	await _via(CS_IN)
	_check(GameState.has_waypoint("crown_sanctum"), cid + ": the sanctum waypoint discovered")
	await _wait(1.0)
	var gate := _door_with("coral_thessane_defeated")
	_check(gate != null and gate.is_open, cid + ": the Crown Gate opens to the Tide Sigil and the Pearl Seal")
	await _via(CS_HALL)
	_route = CS_IN + CS_HALL
	if not GameState.has_flag("drowned_emperor_defeated") and not await _timed_boss(r, "drowned_emperor", cid):
		return false
	_check(GameState.has_flag("drowned_emperor_defeated"), cid + ": drowned_emperor_defeated")
	_check(QuestManager.status("q14_drowned_emperor") == "ready", cid + ": Q14 ready")
	await _shot("83_%s_emperor" % cid)
	return await _portal_home("saltmere", cid)
