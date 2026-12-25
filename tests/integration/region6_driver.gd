extends "res://tests/integration/region5_driver.gd"
## FP-13h region loop driver for Region VI, the Rift (REGION_THE_RIFT.md, quests Q25–Q29 and the side quest S6),
## per class:
##   Lampwick Gate (Maren: Q25) → the lamplit road → Meridian Watch (Sabeth: Q25 in, Q26; Corwen: S6)
##   → the Shattered Approach: the Unmooring on the central island, its anchor and reward chest; the west ledge's
##     chest (S6's first link) → Meridian Watch (Q26 in, Q27 + Q28)
##   → the Approach's waypoint → the Drifting Isles: the east anchor, the steadied causeway, the north anchor, the
##     next causeway, the north-west ledge's chest (S6), the west anchor, the last causeway, Kessra on the central
##     isle, the Lodestone → Meridian Watch (Q27 in)
##   → the Approach's waypoint → the north isle's stair → the Inverted Spire: round the nave's falling checker, over
##     the two falling slabs to the ledge's chest (S6) and back, the Stairwell Hall, the Orrery Stair → the Bound
##     Orbit: Vharos, the Star-Chart → portal home (Q28, S6 in, Q29)
##   → the Isles' waypoint → the ring (anchored) to the north isle → the hanging ring → the Void Heart: over the
##     bridge's well without stopping, the approach's packs, the Rift Gate (Lodestone + Star-Chart), the Void
##     Architect → portal home (Q29 in)
##   → save/load round trip.
## Crumbling slabs: the bot never walks a causeway before its anchor holds it; the Spire's ledge passage is crossed
## by _cross(), which waits for a beat on which every slab on the way stays whole until the bot is past it. A fall
## (the void returns the player at the rim) is counted (`falls`), not a failure; a death is a death.
## Run: REGION=6 godot --headless --path . res://tests/smoke.tscn
## Options as region_driver.gd (LOOP_CLASSES, LOOP_SPEED, LOOP_SEED, SMOKE_SHOTS); REGION_LEVEL defaults to 25,
## REGION_SLOT to 11. Routes are screen points (the layout scripts' S(): right, up). R4_TRACE=1 traces stalls;
## R6_TRACE=<area id> traces every 2 s in that area; R6_FROM=heart starts at Q29 with the rest of the region set done
## (debugging only: the end-of-run checks then fail on what was skipped).

const R6_LEVEL := 25

# Lampwick Gate (lampwick.gd: Maren (4.2, -8), the south road's gap in the houses, the lamplit road's portal east (9.5, -25))
const LW_ROAD := [Vector2(2.5, -13), Vector2(2, -18), Vector2(2, -22), Vector2(5, -23.5), Vector2(8.5, -25)]
# Meridian Watch (meridian_watch.gd: from_lampwick (-16, -12), the waypoint (-2, -9), the beacon (0, 2), Sabeth at the
# bridge head (~10.8, 5.3), Corwen at the forge (~-15, 4), the anchor bridge to the first isle (23.3, 21.3) and its
# portal (26, 24))
const MW_SABETH := [Vector2(-8, -11), Vector2(2, -8), Vector2(8, -2)]
const MW_CORWEN := [Vector2(2, -8), Vector2(-6, -9), Vector2(-11, -3)]
const MW_BRIDGE := [Vector2(-6, -9), Vector2(2, -8), Vector2(8, 0), Vector2(11, 7), Vector2(15, 12), Vector2(19, 17),
	Vector2(23, 21)]
const MW_FROM_DEFAULT := [Vector2(2, -9), Vector2(8, -2)]
# the Shattered Approach (shattered_approach.gd ISLES: entry (0, -52), central (0, 0) r 17 with the Unmooring, the
# entry bridge's well at (0, -26); west C (-38, 10) and the ledge (-54, 28) with S6's chest (-55, 29.5); east D
# (40, 16) and its well (38, 11.5), the road to the Isles (51.5, 13) → (62, 11); the north isle (0, 44), its well
# (5, 42), two slabs (-5.5, 43) and (-3, 48.5), the stair's portal (0, 50))
const SA_IN := [Vector2(0, -46), Vector2(0, -38), Vector2(0, -30), Vector2(0, -22), Vector2(0, -15)]
const SA_LEDGE := [Vector2(0.5, 0.5), Vector2(-6, 1.6), Vector2(-12, 3.2), Vector2(-18, 4.7), Vector2(-24, 6.3), Vector2(-30, 7.9),
	Vector2(-36, 9.5), Vector2(-40.5, 12.8), Vector2(-43.5, 16.2), Vector2(-46.5, 19.6), Vector2(-49.5, 23), Vector2(-52, 25.9)]
const SA_EAST := [Vector2(0.5, 0.5), Vector2(6, 2.4), Vector2(12, 4.8), Vector2(18, 7.2), Vector2(24, 9.6), Vector2(30, 12), Vector2(35, 15),
	Vector2(41, 17.5), Vector2(46, 15.5), Vector2(51.5, 13), Vector2(56, 12.1)]
const SA_NORTH := [Vector2(0.5, 0.5), Vector2(0, 8), Vector2(0, 18), Vector2(0, 28), Vector2(1, 36), Vector2(1, 44), Vector2(0, 48)]
# the Drifting Isles (drifting_isles.gd: the ring r 40 – S (0, -40), SE (34.6, -20), NE (34.6, 20), N (0, 40),
# NW (-34.6, 20), SW (-34.6, -20) –, the centre (0, 0), the ledge (-52, 30) with S6's chest (-53, 31); bridges S–SE,
# NE–N, NW–SW, S–centre, NW–ledge; causeways SE–NE, N–NW, SW–S, each steadied by the anchor on the isle before it;
# the anchors east (36.8, -21.3), north (0, 42.5), west (-36.8, -21.3); the hanging ring (-3, 45.2))
const DI_S := Vector2(0, -40)
const DI_SE := Vector2(34.64, -20)
const DI_NE := Vector2(34.64, 20)
const DI_N := Vector2(0, 40)
const DI_NW := Vector2(-34.64, 20)
const DI_SW := Vector2(-34.64, -20)
const DI_LEDGE := Vector2(-51.0, 29.4)  # on the bridge's line, short of the chest
const DI_ENTRY := Vector2(0, -38)
const DI_KESSRA := Vector2(0, -9)
const DI_RING := Vector2(-3, 45.2)
# the Inverted Spire (inverted_spire.gd ROOMS: the stair foot (0, 0), the nave (0, 30) 34 × 26 with its checker of
# slabs x ±9.5, y 23.5–36.5, the ledge passage y 30 over two slabs (x -17 → -25), the ledge (-31, 30) and S6's chest
# (-33.5, 31.5), the Stairwell Hall (0, 66) with its well and four slabs, the Orrery Stair (0, 99) and its portal
# (0, 106.5); a well in each stairwell between the floors)
const SP_NAVE := [Vector2(0, 5), Vector2(0, 11), Vector2(0, 15), Vector2(0, 19)]
const SP_MOUTH := [Vector2(-11, 21), Vector2(-14, 27), Vector2(-14, 30)]
const SP_LEDGE_A := Vector2(-16.4, 30)
const SP_LEDGE_B := Vector2(-27.5, 30)
const SP_NORTH := [Vector2(-14, 33), Vector2(-12, 40), Vector2(0, 42), Vector2(0, 46), Vector2(0, 51), Vector2(-4, 57),
	Vector2(-4.5, 66), Vector2(-1.5, 72), Vector2(0, 79), Vector2(0, 84), Vector2(0, 90), Vector2(0, 100), Vector2(0, 104)]
# the Bound Orbit (bound_orbit.gd: from_spire (0, -3.5), the corridor north, the hall (0, 38) r 18, Vharos at (0, 40))
const BO_IN := [Vector2(0, 2), Vector2(0, 8), Vector2(0, 14), Vector2(0, 19)]
const BO_HALL := [Vector2(0, 24)]
# the Void Heart (void_heart.gd ISLES: entry (0, -48), approach (0, -22), the heart (0, 16) r 21; the bridge's well
# (0, -35); the Rift Gate on the heart's south rim (0, -4.4))
const VH_ENTRY := [Vector2(0, -44), Vector2(0, -40.5)]
const VH_WELL := [Vector2(0, -35), Vector2(0, -29)]
const VH_APPROACH := [Vector2(0, -22), Vector2(0, -14), Vector2(0, -9)]
const VH_HEART := [Vector2(0, -1), Vector2(0, 4)]

const R6_FLAGS := ["shattered_approach_unmooring", "shattered_approach_anchor", "shattered_approach_link",
	"drifting_isles_anchor_east", "drifting_isles_anchor_north", "drifting_isles_anchor_west", "drifting_isles_anchored",
	"drifting_isles_kessra_defeated", "drifting_isles_link", "inverted_spire_link", "vharos_defeated",
	"void_architect_defeated"]
const R6_QUESTS := ["q25_where_the_sky_broke", "q26_the_unmooring", "q27_chain_the_isles", "q28_the_upside_down_stair",
	"q29_the_architect", "s6_broken_links"]
const R6_WAYPOINTS := ["meridian_watch", "shattered_approach", "drifting_isles", "inverted_spire", "bound_orbit",
	"void_heart"]


func _play(cid: String) -> void:
	_seed_run(cid)
	GameState.new_character(cid, "Region")
	QuestManager.reset()
	GameState.save_slot = _slot_id()
	var lv := int(OS.get_environment("REGION_LEVEL")) if OS.get_environment("REGION_LEVEL") != "" else R6_LEVEL
	while GameState.level < lv:
		GameState.add_xp(GameState.xp_needed())
	_allocate_passives()
	_carried_kit()
	# five regions are behind the player: their chains done, the Nameless Archivist down
	var done := {}
	for q in ["q1_smoke", "q2_deep", "q3_ramparts", "q4_ash_king", "q5_east_road", "q6_bleeding_glade",
			"q7_rot_and_lantern", "q8_hollow_root", "q9_thornheart"] + Array(R3_QUESTS) + Array(R4_QUESTS) + Array(R5_QUESTS):
		done[q] = {"status": "done", "progress": {}}
	QuestManager.load_dict(done)
	for f in ["fields_bell_rung", "warning_bell", "mines_lever_a", "mines_lever_b", "slag_overseer_defeated",
			"ramparts_captain_1", "ramparts_captain_2", "ramparts_captain_3", "ramparts_beacon_lit", "ash_king_defeated",
			"glade_bloodbloom", "glade_bloodbloom_burned", "rotmire_lantern_west", "rotmire_lantern_east",
			"rotmire_lantern_north", "rotmire_matron_defeated", "hollow_sac_a", "hollow_sac_b", "gnarlmaw_defeated",
			"thornheart_defeated"] + Array(R3_FLAGS) + Array(R4_FLAGS) + Array(R5_FLAGS):
		GameState.set_flag(f)
	for qi in ["tide_sigil", "pearl_seal", "sun_gear", "heart_ingot", "hour_key", "silvered_eye"]:
		GameState.give_quest_item(qi)
	for w in ["hub", "fields", "ramparts", "thornwatch", "glade", "hollow_root"] + Array(R3_WAYPOINTS) + Array(R4_WAYPOINTS) \
			+ Array(R5_WAYPOINTS):
		GameState.discover_waypoint(w)
	var r := {"class": cid, "kills": 0, "deaths": 0, "picked": 0, "equipped": 0, "passives": 0, "crafted": "",
		"route_s": 0.0, "boss_s": 0.0, "total_s": 0.0, "level": GameState.level,
		"casts": 0, "dodges": 0, "boss_life": 1.0, "assists": 0, "bosses": {}, "falls": 0}
	var kill_cb := func(_a, _b, _c, _d): r["kills"] += 1
	var pick_cb := func(_i): r["picked"] += 1
	var fall_cb := func(text: String, _c: Color): if text.begins_with("You fall through the void"): r["falls"] += 1
	EventBus.enemy_killed.connect(kill_cb)
	EventBus.item_picked.connect(pick_cb)
	EventBus.message.connect(fall_cb)
	_r = r
	var t0 := gt
	var ok := true
	if OS.get_environment("R6_FROM") == "heart":
		# debugging: start at Q29 with the rest of the region done (the end-of-run checks then report what was skipped)
		var d := QuestManager.to_dict()
		for q in R6_QUESTS.slice(0, 4) + ["s6_broken_links"]:
			d[q] = {"status": "done", "progress": {}}
		QuestManager.load_dict(d)
		for f in R6_FLAGS.slice(0, R6_FLAGS.size() - 1):
			GameState.set_flag(f)
		for qi in ["lodestone", "star_chart"]:
			GameState.give_quest_item(qi)
		for w in R6_WAYPOINTS.slice(0, 5):
			GameState.discover_waypoint(w)
		ok = await _enter("meridian_watch", "default") != null
		death_area = "meridian_watch"
		death_spawn = "default"
		await _via(MW_FROM_DEFAULT)
	else:
		ok = await _enter("lampwick", "waypoint") != null
		death_area = "lampwick"
		death_spawn = "waypoint"
		# Q25: Maren sends the player east along the lamplit road
		ok = ok and await _accept("maren", "q25_where_the_sky_broke", cid)
		if ok:
			await _via(LW_ROAD)
		ok = ok and await _through_portal("meridian_watch", cid)
		if ok:
			await _via(MW_SABETH)
		ok = ok and await _turn_in("sabeth", "q25_where_the_sky_broke", cid)
		ok = ok and await _accept("sabeth", "q26_the_unmooring", cid)
		if ok:
			await _via(MW_CORWEN)
		ok = ok and await _accept("corwen", "s6_broken_links", cid)
		if ok:
			await _touch_waypoint(cid)
			await _via(MW_BRIDGE)
		# Q26: the Unmooring; S6's first link
		ok = ok and await _through_portal("shattered_approach", cid)
		ok = ok and await _approach(cid, r)
		ok = ok and await _waypoint("meridian_watch", cid)
		if ok:
			await _via(MW_FROM_DEFAULT)
		ok = ok and await _turn_in("sabeth", "q26_the_unmooring", cid)
		ok = ok and await _accept("sabeth", "q27_chain_the_isles", cid)
		ok = ok and await _accept("sabeth", "q28_the_upside_down_stair", cid)
		# Q27: the Drifting Isles
		ok = ok and await _waypoint("shattered_approach", cid)
		if ok:
			await _via(SA_EAST)
		ok = ok and await _through_portal("drifting_isles", cid)
		ok = ok and await _isles(cid, r)
		ok = ok and await _waypoint("meridian_watch", cid)
		if ok:
			await _via(MW_FROM_DEFAULT)
		ok = ok and await _turn_in("sabeth", "q27_chain_the_isles", cid)
		if ok:
			r["passives"] += _allocate_passives()
		# Q28: the Inverted Spire and the Bound Orbit
		ok = ok and await _waypoint("shattered_approach", cid)
		if ok:
			await _via(SA_NORTH)
		ok = ok and await _through_portal("inverted_spire", cid)
		ok = ok and await _spire(cid, r)
		ok = ok and await _through_portal("bound_orbit", cid)
		ok = ok and await _orbit(cid, r)
		if ok:
			await _via(MW_FROM_DEFAULT)
		ok = ok and await _turn_in("sabeth", "q28_the_upside_down_stair", cid)
		if ok:
			await _via(MW_CORWEN)
		ok = ok and await _turn_in("corwen", "s6_broken_links", cid)
		if ok:
			await _collect_loot()
			_check(_has_item(func(it: ItemInstance) -> bool: return it.base_id == "leather_belt" and it.rarity == ItemInstance.Rarity.RARE),
				cid + ": S6's rare belt received")
			_check(CraftingService.recipes("smithy").has(DB.recipe("smith_starcast")), cid + ": Q28 taught the Starcast")
			r["passives"] += _allocate_passives()
			await _via([Vector2(-6, -9), Vector2(2, -8), Vector2(8, -2)])
	# Q29: the Architect
	ok = ok and await _accept("sabeth", "q29_the_architect", cid)
	ok = ok and await _waypoint("drifting_isles", cid)
	if ok:
		await _via(_line([Vector2(-4, -38), DI_S, DI_SE, DI_NE, DI_N, Vector2(-3.5, 41), DI_RING]))
	ok = ok and await _through_portal("void_heart", cid)
	ok = ok and await _heart(cid, r)
	if ok:
		await _via(MW_FROM_DEFAULT)
	ok = ok and await _turn_in("sabeth", "q29_the_architect", cid)
	if ok:
		await _collect_loot()  # a full bag drops the reward at the player's feet
		_check(_has_item(func(it: ItemInstance) -> bool: return it.base_id == "unique_architects_plumb"),
			cid + ": the Architect's reward (the Architect's Plumb) received")
	r["route_s"] = snappedf(gt - t0, 0.1)
	_check(ok and QuestManager.is_done("q29_the_architect"), cid + ": Region VI played through to the Architect's hand-in")
	if ok:
		r["level"] = GameState.level
		_check(GameState.level >= 27 and GameState.level <= 31, "%s: a Region VI run ends near level 30 (level %d)" % [cid, GameState.level])
		_check(SaveManager.save_game(_slot_id()), cid + ": save")
		var before := SaveSnapshot.take()
		GameState.new_character("warrior", "Other")
		_check(SaveManager.load_game(_slot_id()), cid + ": load")
		var diff := SaveSnapshot.diff(before, SaveSnapshot.take())
		_check(diff == "", "%s: loaded state equals saved state %s" % [cid, diff])
		_check(SaveManager.last_notes.is_empty(), "%s: load without repairs %s" % [cid, SaveManager.last_notes])
		for f in R6_FLAGS:
			_check(GameState.has_flag(f), "%s: world flag %s survives save/load" % [cid, f])
		for q in R6_QUESTS:
			_check(QuestManager.is_done(q), "%s: quest %s done after save/load" % [cid, q])
		for w in R6_WAYPOINTS:
			_check(GameState.has_waypoint(w), "%s: waypoint %s survives save/load" % [cid, w])
		for qi in ["lodestone", "star_chart"]:
			_check(GameState.has_quest_item(qi), "%s: quest item %s survives save/load" % [cid, qi])
		_check(_has_item(func(it: ItemInstance) -> bool: return it.base_id == "unique_architects_plumb"),
			cid + ": the Architect's Plumb survives save/load")
		_check(CraftingService.recipes("smithy").has(DB.recipe("smith_starcast")), cid + ": the Starcast survives save/load")
	EventBus.message.disconnect(fall_cb)
	_finish(r, kill_cb, pick_cb, t0)
	print("  %s boss time per boss: %s, falls %d" % [cid, r["bosses"], r["falls"]])


var _r6_trace := OS.get_environment("R6_TRACE")
var _r6_t := 0.0


## R6_TRACE=<area id>: every 2 game seconds in that area, where the bot is and what is near (finding a death).
func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var a := _area()
	if _r6_trace == "" or a == null or a.area_id != _r6_trace or a.player == null or gt - _r6_t < 2.0:
		return
	_r6_t = gt
	var pp := a.player.global_position
	var near := ""
	for n in get_tree().get_nodes_in_group("enemy"):
		var e := n as Enemy
		if e != null and not e.combatant.dead and e.global_position.distance_to(pp) < 14.0:
			near += " %s(%.1f, %.1f)" % [e.def.enemy_id, (e.global_position.x - e.global_position.z) / 1.4142, _screen_y(e.global_position)]
	print("  r6 %.0f screen (%.1f, %.1f) life %.0f falls %d near%s" % [gt, (pp.x - pp.z) / 1.4142, _screen_y(pp),
		a.player.combatant.life, int(_r.get("falls", 0)), near])


## Region VI save slot (REGION_SLOT, default 11).
func _slot_id() -> int:
	var e := OS.get_environment("REGION_SLOT")
	return int(e) if e != "" else 11


## A player reaches Lampwick's east road with what five regions dropped: the best of about forty item-level-24
## rares, the Unwritten Name and a belt of flasks.
func _carried_kit() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(GameState.class_id) ^ 0x6e13
	var inv := GameState.inventory
	inv.add(ItemInstance.create("unique_unwritten_name", 24))
	for i in 40:
		var it := LootGenerator.roll_rare_or_better(24, rng)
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


## Moves toward `dest` at the player's move speed for up to `time` game seconds, as the loop bot does, but stops at
## the void's edge: each frame's step is tested against the world first and cut short where it would enter a rim, a
## causeway wall or a bridge's parapet (other props and monsters stop it no more than before). The loop bot sets the
## position outright, and at LOOP_SPEED=4 a walk or a kite pressed against a rim could come out on its far side, on
## the void, where no route leads back.
func _step_towards(p: Player, dest: Vector3, stop: float, time: float) -> void:
	if is_instance_valid(p) and not p.is_dead() and not _r.is_empty():
		_flasks(p, _r)
	var t := 0.0
	while t < time and is_instance_valid(p) and not p.is_dead():
		var dt := get_physics_process_delta_time()
		var flat := Vector3(dest.x, p.global_position.y, dest.z)
		if p.global_position.distance_to(flat) <= stop:
			break
		p.visual.face(flat - p.global_position, false)
		var step := p.global_position.move_toward(flat, p.move_speed * dt) - p.global_position
		var hit := p.move_and_collide(step, true, 0.02)
		if hit != null and absf(hit.get_normal().y) < 0.7 and _is_rim(hit.get_collider()):
			step = hit.get_travel()  # a rim: up to it, not into it (the next try slides round via the sidestep)
		p.global_position += step
		await get_tree().physics_frame
		t += dt
	if t == 0.0:
		await get_tree().physics_frame


## True for a collider of the layout's rims and causeway walls (built under "Rims", rift_isles.gd) or of a bridge's
## parapets (the `Rift_Bridge` pieces).
static func _is_rim(o: Object) -> bool:
	var n := o as Node
	for k in 6:
		if n == null:
			return false
		if n.name == "Rims" or String(n.name).begins_with("Rift_Bridge"):
			return true
		n = n.get_parent()
	return false


var _back_to := Vector3.INF  # the route point before the one being walked to (_walk_route)


## As the region driver's, but remembers the point before the one it walks to: after a fight the bot can stand
## anywhere on an isle, and a straight line from there to a bridge's mouth runs into the rim beside it.
func _walk_route() -> void:
	_routing = true
	var i := 0
	var tries := 0
	while i < _route.size() and tries < 4:
		var deaths := int(_r.get("deaths", 0))
		_back_to = S(_route[i - 1].x, _route[i - 1].y) if i > 0 else Vector3.INF
		await _fight_to(S(_route[i].x, _route[i].y), 3.0, 90.0)
		if int(_r.get("deaths", 0)) != deaths:
			i = 0
			tries += 1
		else:
			i += 1
	_back_to = Vector3.INF
	_routing = false


## As the region driver's, but when three walks in a row gain nothing it goes back to the route's previous point
## (on the line between the isles) and heads on from there; the next time, to the nearest isle's centre. The bot sets
## its position each frame, and at LOOP_SPEED=4 a fight pressed against a rim can carry it through the rim's collider
## onto the void outside, where every straight line back runs into the rim or a causeway's wall.
func _fight_to(dest: Vector3, stop: float, cap: float = 180.0) -> void:
	var t := gt
	var close := func(e: Enemy) -> bool:
		var a := _area()
		return a != null and a.player != null and e.global_position.distance_to(a.player.global_position) < 8.0
	var idle := 0
	var rescues := 0
	while gt - t < cap:
		await _clear(_r, close, 40.0)
		var p: Player = _area().player
		if int(_r.get("deaths", 0)) > MAX_DEATHS:
			return  # the run is lost: _clear no longer respawns
		if p == null or p.is_dead():
			await _wait(0.5)
			continue
		var before := p.global_position.distance_to(Vector3(dest.x, p.global_position.y, dest.z))
		if before <= stop:
			return
		await _walk_to(dest, stop, 2.0)
		if not is_instance_valid(p) or p.is_dead():
			continue
		idle = idle + 1 if before - p.global_position.distance_to(Vector3(dest.x, p.global_position.y, dest.z)) < 0.5 else 0
		if idle >= 3:
			idle = 0
			rescues += 1
			if rescues % 2 == 1 and _back_to != Vector3.INF:
				await _walk_to(_back_to, 0.8, 10.0)
			else:
				var home := _nearest_isle(p.global_position)
				if home != Vector3.INF:
					await _walk_to(home, 1.5, 15.0)


## Island centres (screen) of the Rift's island areas, for _fight_to's way back onto solid ground.
const ISLE_CENTRES := {
	"shattered_approach": [Vector2(0, -52), Vector2(-30, -30), Vector2(28, -30), Vector2(0, 0), Vector2(-38, 10),
		Vector2(-54, 28), Vector2(40, 16), Vector2(0, 44)],
	"drifting_isles": [Vector2(0, 0), DI_S, DI_SE, DI_NE, DI_N, DI_NW, DI_SW, Vector2(-52, 30)],
	"void_heart": [Vector2(0, -48), Vector2(0, -22), Vector2(0, 16)],
}


func _nearest_isle(at: Vector3) -> Vector3:
	var a := _area()
	var best := Vector3.INF
	for q in ISLE_CENTRES.get(a.area_id if a != null else "", []):
		var w := S((q as Vector2).x, (q as Vector2).y)
		if best == Vector3.INF or Vector2(w.x - at.x, w.z - at.z).length() < Vector2(best.x - at.x, best.z - at.z).length():
			best = w
	return best


## The region driver's walk (straight, a sidestep when a rock pushes back), plus a way out of pockets: the isles are
## ringed by rim debris and dressed with props, and a fight can leave the bot in a corner where both sidesteps fail.
## Every third failed try it backs off 2.5 m from the goal and then sidesteps 4.5 m before heading in again.
func _walk_to(dest: Vector3, stop: float, cap: float = 20.0) -> void:
	var p: Player = _area().player
	var guard := 0
	var side := 1.0
	var stuck := 0
	while is_instance_valid(p) and not p.is_dead() and guard < int(cap / 0.5):
		var flat := Vector3(dest.x, p.global_position.y, dest.z)
		var before := p.global_position.distance_to(flat)
		if before <= stop:
			return
		await _step_towards(p, dest, stop, 0.5)
		guard += 1
		if not is_instance_valid(p) or p.is_dead():
			return
		if before - p.global_position.distance_to(flat) < 0.3 and p.global_position.distance_to(flat) > stop:
			var dir := (flat - p.global_position).normalized()
			stuck += 1
			if stuck % 3 == 0:
				await _step_towards(p, p.global_position - dir * 2.5, 0.4, 0.8)
				side = -side
				await _step_towards(p, p.global_position + Vector3(-dir.z, 0.0, dir.x) * 4.5 * side, 0.4, 1.2)
				guard += 4
			else:
				await _step_towards(p, p.global_position + Vector3(-dir.z, 0.0, dir.x) * 3.0 * side, 0.4, 0.8)
				guard += 1
		else:
			stuck = 0


## Opens the chests within `radius` of `at` and picks up only what lies near them: the isles are islands over a void,
## and loot dropped by a fight on another isle (or flung past a rim) is no straight walk away.
func _open_chests_near(at: Vector3, radius: float) -> int:
	var n := 0
	for it in _interactables("chest"):
		if is_instance_valid(it) and not it.opened and Vector2(it.global_position.x - at.x, it.global_position.z - at.z).length() < radius:
			await _walk_to(it.global_position, 1.5, 30.0)
			if is_instance_valid(it):
				it.interact(_area().player)
				n += 1
	await _wait(0.5)
	for w in _area().find_children("*", "WorldItem", true, false):
		if is_instance_valid(w) and Vector2((w as Node3D).global_position.x - at.x, (w as Node3D).global_position.z - at.z).length() < radius + 5.0:
			await _walk_to((w as Node3D).global_position, 1.0, 10.0)
			if is_instance_valid(w):
				w.interact(_area().player)
	_r["equipped"] += _equip_upgrades()
	return n


## The screen points every `step` metres along the polyline `pts` (its first point left out, its last kept).
static func _line(pts: Array, step: float = 3.0) -> Array:
	var out: Array = []
	for k in range(1, pts.size()):
		var a: Vector2 = pts[k - 1]
		var b: Vector2 = pts[k]
		var n := maxi(1, int(ceil(a.distance_to(b) / step)))
		for j in range(1, n + 1):
			out.append(a.lerp(b, float(j) / float(n)))
	return out


## Crosses crumbling slabs from screen point `a` to `b` in a straight line. It starts on a beat on which every slab
## on the way stays whole until the bot has walked past it (each slab's time to open against the bot's time to its
## far edge, with a margin). A fall puts the player back up beyond the slab's rim: on `b`'s side the crossing is made,
## on `a`'s side it waits for the next beat and tries again. A death (the area resets) returns false.
func _cross(a: Vector2, b: Vector2, cid: String) -> bool:
	var to := S(b.x, b.y)
	var start := S(a.x, a.y)
	for attempt in 6:
		await _walk_to(start, 0.4, 20.0)
		var p: Player = _area().player
		if p == null or p.is_dead():
			return false
		var speed := maxf(p.move_speed, 0.5)
		var length := Vector2(to.x - start.x, to.z - start.z).length()
		var need: Array = []  # [hazard, seconds until the bot is past its far edge]
		for h in _area().layout_result.get("hazards", []):
			var hz := h as Hazard
			if hz == null or hz.kind != "crumble" or not hz.active:
				continue
			var far := -1.0
			var s := 0.0
			while s <= length:
				if hz.covers(start.lerp(Vector3(to.x, start.y, to.z), s / maxf(length, 0.01))):
					far = s
				s += 0.25
			if far >= 0.0:
				need.append([hz, (far + 0.6) / speed + 0.25])
		var t := gt
		while gt - t < 30.0:
			var go := true
			for n in need:
				var hz: Hazard = n[0]
				if hz.active and (hz.is_open() or hz._crumble_t < float(n[1])):
					go = false
			if go or p.is_dead():
				break
			_flasks(p, _r)
			await get_tree().physics_frame
		if p.is_dead():
			return false
		var falls: int = _r.get("falls", 0)
		# straight over, no sidesteps (a sidestep on a slab costs the beat)
		var guard := 0
		while is_instance_valid(p) and not p.is_dead() and int(_r.get("falls", 0)) == falls and guard < 40 \
				and p.global_position.distance_to(Vector3(to.x, p.global_position.y, to.z)) > 0.6:
			await _step_towards(p, to, 0.6, 0.25)
			guard += 1
		if not is_instance_valid(p) or p.is_dead():
			return false
		var fell := int(_r.get("falls", 0)) != falls
		await _wait(0.3)  # a fall onto the next open slab falls again: let the player come up for good
		var pos := p.global_position
		var along := (Vector2(pos.x - start.x, pos.z - start.z)).dot(Vector2(to.x - start.x, to.z - start.z).normalized())
		if along > length * 0.5 and not Hazard.void_at(pos):
			if fell:
				print("  %s: cross %s → %s, attempt %d fell and came up on the far side" % [cid, a, b, attempt + 1])
			await _walk_to(to, 0.6, 6.0)
			return true
		print("  %s: cross %s → %s, attempt %d %s" % [cid, a, b, attempt + 1, "fell back" if fell else "stopped short"])
	_check(false, "%s: crossed %s → %s" % [cid, a, b])
	return false


## Opens a hidden ledge's chest (S6) – its link sets `flag` – and picks up what it dropped.
func _ledge_link(cid: String, r: Dictionary, chest_at: Vector2, flag: String) -> bool:
	var at := S(chest_at.x, chest_at.y)
	await _clear_near(r, at, 9.0)
	await _open_chests_near(at, 3.5)
	await _wait(0.3)
	_check(GameState.has_flag(flag), "%s: the ledge's anchor link recovered (%s)" % [cid, flag])
	return GameState.has_flag(flag)


# ----------------------------------------------------------------- the Shattered Approach: the Unmooring
func _unmooring() -> AreaEvent:
	for e in _area().find_children("*", "AreaEvent", true, false):
		if (e as AreaEvent).event_id == "shattered_approach_unmooring":
			return e
	return null


func _approach(cid: String, r: Dictionary) -> bool:
	await _via(SA_IN)
	var ev := _unmooring()
	_check(ev != null, cid + ": the Unmooring event")
	if ev == null:
		return false
	var t := gt
	var deaths: int = r["deaths"]
	while not GameState.has_flag("shattered_approach_unmooring") and gt - t < SECTION_CAP * 1.5:
		if r["deaths"] != deaths:  # the area reset: the event starts over, and so does its time
			deaths = r["deaths"]
			t = gt
		ev = _unmooring()
		if ev == null:
			await _wait(0.5)
			continue
		var centre := ev.global_position
		if ev.state == "idle":
			_route = SA_IN
			await _fight_to(centre, 4.0)
		var waves := func(e: Enemy) -> bool:
			var cur := _unmooring()
			return (cur != null and e in cur.alive) or e.global_position.distance_to(centre) < 16.0
		await _clear(r, waves, 20.0)
		await _wait(0.5)
	_check(GameState.has_flag("shattered_approach_unmooring"), cid + ": the Unmooring survived (event flag)")
	var anchor := _switch("anchor", "shattered_approach_anchor")
	_check(anchor != null, cid + ": the central island's anchor")
	if anchor == null:
		return false
	await _use(anchor)
	_check(GameState.has_flag("shattered_approach_anchor"), cid + ": the island anchored")
	ev = _unmooring()
	if ev != null:
		await _wait(0.5)
		_check(await _open_chests_near(ev.global_position, 6.0) >= 1, cid + ": the Unmooring's reward chest")
	_check(QuestManager.status("q26_the_unmooring") == "ready", cid + ": Q26 ready")
	await _touch_waypoint(cid)
	await _shot("98_%s_unmooring" % cid)
	# S6: the west ledge, over the bridges by island C
	await _via(SA_LEDGE)
	await _ledge_link(cid, r, Vector2(-55.0, 29.5), "shattered_approach_link")
	return GameState.has_flag("shattered_approach_anchor")


# ----------------------------------------------------------------- the Drifting Isles: three anchors, Kessra
func _isles(cid: String, r: Dictionary) -> bool:
	await _touch_waypoint(cid)
	await _via(_line([DI_ENTRY, DI_S, DI_SE]))
	var ok := await _wake(cid, r, "anchor", "drifting_isles_anchor_east")
	if not ok:
		return false
	await _via(_line([DI_SE, DI_NE]))  # the causeway the east anchor steadied
	await _via(_line([DI_NE, DI_N]))
	ok = await _wake(cid, r, "anchor", "drifting_isles_anchor_north")
	if not ok:
		return false
	await _via(_line([DI_N, DI_NW]))
	# S6: the ledge off the north-west isle
	await _via(_line([DI_NW, DI_LEDGE]))
	await _ledge_link(cid, r, Vector2(-53.0, 31.0), "drifting_isles_link")
	await _via(_line([DI_LEDGE, DI_NW, DI_SW]))
	ok = await _wake(cid, r, "anchor", "drifting_isles_anchor_west")
	if not ok:
		return false
	await _wait(0.5)
	_check(GameState.has_flag("drifting_isles_anchored"), cid + ": the ring is chained still (three anchors)")
	await _via(_line([DI_SW, DI_S]))
	await _via(_line([DI_S, DI_KESSRA]))
	_route = _line([DI_ENTRY, DI_S, DI_KESSRA])  # a death on the central isle: back over the spoke bridge
	_check(await _slay_named(r, "Kessra the Unmoored"), cid + ": Kessra the Unmoored slain")
	_check(GameState.has_flag("drifting_isles_kessra_defeated"), cid + ": drifting_isles_kessra_defeated")
	if not await _pick_quest_item(cid, "lodestone"):
		return false
	_check(QuestManager.status("q27_chain_the_isles") == "ready", cid + ": Q27 ready")
	await _shot("99_%s_kessra" % cid)
	return true


# ----------------------------------------------------------------- the Inverted Spire: the ledge, the floors down
func _spire(cid: String, r: Dictionary) -> bool:
	await _touch_waypoint(cid)
	await _via(SP_NAVE)
	await _via(SP_MOUTH)
	# the ledge's guard comes over the slabs: meet it at the passage's mouth. A death on the crossing (the area resets)
	# walks back in by the nave and tries again.
	_route = SP_NAVE + SP_MOUTH
	for tries in 3:
		await _clear_near(r, S(-14.0, 30.0), 14.0, 90.0)
		var deaths: int = r["deaths"]
		if await _cross(SP_LEDGE_A, SP_LEDGE_B, cid):
			await _ledge_link(cid, r, Vector2(-33.5, 31.5), "inverted_spire_link")
			if await _cross(SP_LEDGE_B, SP_LEDGE_A, cid):
				break
		if _area().player.is_dead():
			await _clear(r, func(_e: Enemy) -> bool: return false, 30.0)  # respawn, then the route back in
		elif r["deaths"] == deaths:
			break
	await _via(SP_NORTH)
	_check(QuestManager.status("s6_broken_links") == "ready", cid + ": S6 ready (three links)")
	return true


# ----------------------------------------------------------------- the Bound Orbit: Vharos
func _orbit(cid: String, r: Dictionary) -> bool:
	await _touch_waypoint(cid)
	await _via(BO_IN)
	await _via(BO_HALL)
	_route = BO_IN + BO_HALL  # a death in the hall: back up the corridor
	if not GameState.has_flag("vharos_defeated") and not await _timed_boss(r, "vharos", cid):
		return false
	_check(GameState.has_flag("vharos_defeated"), cid + ": vharos_defeated")
	if not await _pick_quest_item(cid, "star_chart"):
		return false
	_check(QuestManager.status("q28_the_upside_down_stair") == "ready", cid + ": Q28 ready")
	await _shot("9a_%s_vharos" % cid)
	return await _portal_home("meridian_watch", cid)


# ----------------------------------------------------------------- the Void Heart: the Rift Gate, the Architect
func _rift_gate() -> Door:
	for d in _area().find_children("*", "Door", true, false):
		if (d as Door).required_item.contains("star_chart"):
			return d
	return null


## The way in: over the bridge's gravity well without stopping (a fight held in its pull is a fight at the crushing
## core, and shots bend into it), then the approach isle's packs on solid rock, then to the heart's mouth.
func _heart_way_in(r: Dictionary) -> void:
	await _via(VH_ENTRY)
	for pt in VH_WELL:
		await _walk_to(S(pt.x, pt.y), 0.8, 8.0)
	await _clear_near(r, S(0.0, -22.0), 13.0, 90.0)
	await _via(VH_APPROACH)


func _after_respawn() -> void:
	var a := _area()
	if a != null and a.area_id == "void_heart" and not _routing:
		await _heart_way_in(_r)
		await _via(VH_HEART)
		return
	await super._after_respawn()


func _heart(cid: String, r: Dictionary) -> bool:
	await _touch_waypoint(cid)
	await _heart_way_in(r)
	await _wait(2.5)
	var gate := _rift_gate()
	_check(gate != null and gate.is_open, cid + ": the Rift Gate opens to the Lodestone and the Star-Chart")
	await _via(VH_HEART)
	_route = VH_HEART  # a death in the fight: the way in (_after_respawn), then the heart's mouth
	if not GameState.has_flag("void_architect_defeated") and not await _timed_boss(r, "void_architect", cid):
		return false
	_check(GameState.has_flag("void_architect_defeated"), cid + ": void_architect_defeated")
	_check(QuestManager.status("q29_the_architect") == "ready", cid + ": Q29 ready")
	await _shot("9b_%s_architect" % cid)
	return await _portal_home("meridian_watch", cid)
