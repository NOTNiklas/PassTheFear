extends "res://tests/integration/loop_driver.gd"
## VS-01g region loop driver: plays Region Ashmark end to end with the loop bot, per class, through the
## real portals and objectives (REGION_ASHMARK.md §3, the Q1–Q4 objective chain):
##   camp → Cinder Fields: ring the warning bell, win "The Warning Bell"
##   → Smoldering Mines: pull both levers, the gate opens, defeat the Slag Overseer, take the Keep Sigil
##   → back through the fields → Broken Ramparts: slay the three Knight-Captains, light the beacon,
##     the inner gate opens (beacon + sigil) → Ashen Keep: defeat the Ash King → portal home → save/load.
## Run: REGION=1 godot --headless --path . res://tests/smoke.tscn
## Options: LOOP_CLASSES=a,b, LOOP_SPEED=n (default 3), LOOP_SEED=n, REGION_LEVEL=n (starting level,
## default 8: the bot skips the side areas a player would level in), SMOKE_SHOTS=dir.
## Like the loop driver the bot steps its position (no wall collision); it follows the areas' routes
## through their gates, so the objectives, triggers, doors and portals are the real ones.

const SECTION_CAP := 240.0

var _r: Dictionary = {}
var _hits: Array = []
var _was_dead := false
var _route: Array = []  # corridor route (screen points) back to the current fight after a respawn
var _routing := false


## Own save slot (REGION_SLOT, default 8), so a region run never shares a file with the loop driver or
## another region run.
func _slot_id() -> int:
	var e := OS.get_environment("REGION_SLOT")
	return int(e) if e != "" else 8


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var a := _area()
	var p: Player = a.player if a != null else null
	var dead := p != null and p.is_dead()
	if dead and not _was_dead:
		print("    last hits before death: ", _hits, " max life %.0f level %d" % [p.combatant.max_life(), GameState.level])
	_was_dead = dead


func _ready() -> void:
	shots = OS.get_environment("SMOKE_SHOTS")
	var sp := OS.get_environment("LOOP_SPEED")
	Engine.time_scale = float(sp) if sp != "" else 3.0
	EventBus.damage_number.connect(func(pos: Vector3, amount: float, _crit: bool, kind: String, on_player: bool):
		if on_player:
			_hits.append("%s %.0f @%.0f,%.0f" % [kind, amount, pos.x, pos.z])
			if _hits.size() > 8:
				_hits.pop_front())
	await get_tree().process_frame
	await _run()


func _play(cid: String) -> void:
	_seed_run(cid)
	GameState.new_character(cid, "Region")
	QuestManager.reset()
	GameState.save_slot = _slot_id()
	var lv := int(OS.get_environment("REGION_LEVEL")) if OS.get_environment("REGION_LEVEL") != "" else 8
	while GameState.level < lv:
		GameState.add_xp(GameState.xp_needed())
	_allocate_passives()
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
	# VS-03: the story through its NPCs – Marr sends the player to Hollowbrook
	ok = ok and await _accept("captain_marr", "q1_smoke", cid)
	ok = ok and await _through_portal("fields", cid)
	ok = ok and await _fields_bell(cid, r)
	ok = ok and await _through_portal("hub", cid)
	ok = ok and await _turn_in("captain_marr", "q1_smoke", cid)
	ok = ok and await _accept("hesk", "q2_deep", cid)
	ok = ok and await _accept("captain_marr", "q3_ramparts", cid)
	ok = ok and await _through_portal("fields", cid)
	ok = ok and await _through_portal("mines", cid)
	ok = ok and await _mines(cid, r)
	ok = ok and await _through_portal("fields", cid)
	ok = ok and await _through_portal("ramparts", cid)
	ok = ok and await _ramparts(cid, r)
	# home by waypoint to report, then back to the ramparts and through the inner gate
	ok = ok and await _waypoint("hub", cid)
	ok = ok and await _turn_in("hesk", "q2_deep", cid)
	ok = ok and await _turn_in("captain_marr", "q3_ramparts", cid)
	ok = ok and await _accept("captain_marr", "q4_ash_king", cid)
	ok = ok and await _waypoint("ramparts", cid)
	if ok:
		await _via([Vector2(0, 30), Vector2(0, 42), Vector2(0, 66), Vector2(0, 78), Vector2(0, 98)])
	ok = ok and await _through_portal("keep", cid)
	ok = ok and await _keep(cid, r)
	ok = ok and await _turn_in("captain_marr", "q4_ash_king", cid)
	if ok:
		var heart := GameState.inventory.all_items().any(func(it): return (it as ItemInstance).base_id == "unique_ember_heart")
		_check(heart, cid + ": the Ash King's reward (Emberheart) received")
	r["route_s"] = snappedf(gt - t0, 0.1)
	if ok:
		r["level"] = GameState.level
		_check(SaveManager.save_game(_slot_id()), cid + ": save")
		var before := SaveSnapshot.take()
		GameState.new_character("warrior", "Other")
		_check(SaveManager.load_game(_slot_id()), cid + ": load")
		var diff := SaveSnapshot.diff(before, SaveSnapshot.take())
		_check(diff == "", "%s: loaded state equals saved state %s" % [cid, diff])
		for f in ["fields_bell_rung", "mines_lever_a", "mines_lever_b", "slag_overseer_defeated",
				"ramparts_beacon_lit", "ash_king_defeated"]:
			_check(GameState.has_flag(f), "%s: world flag %s survives save/load" % [cid, f])
		for q in ["q1_smoke", "q2_deep", "q3_ramparts", "q4_ash_king"]:
			_check(QuestManager.is_done(q), "%s: quest %s done after save/load" % [cid, q])
	_finish(r, kill_cb, pick_cb, t0)


# ----------------------------------------------------------------- helpers
## Walking between objectives is assisted like fighting (the route runs past packs).
func _step_towards(p: Player, dest: Vector3, stop: float, time: float) -> void:
	if is_instance_valid(p) and not p.is_dead() and not _r.is_empty():
		_flasks(p, _r)
	await super._step_towards(p, dest, stop, time)


## Walks to `dest` fighting whatever comes within 8 m on the way (a player clears the path rather than
## dragging every pack along). A death is handled by _clear (respawn at the area entrance) and the walk
## resumes from there.
func _fight_to(dest: Vector3, stop: float, cap: float = 180.0) -> void:
	var t := gt
	var close := func(e: Enemy) -> bool:
		var a := _area()
		return a != null and a.player != null and e.global_position.distance_to(a.player.global_position) < 8.0
	while gt - t < cap:
		await _clear(_r, close, 40.0)
		var p: Player = _area().player
		if p == null or p.is_dead():
			continue
		if p.global_position.distance_to(Vector3(dest.x, p.global_position.y, dest.z)) <= stop:
			return
		await _walk_to(dest, stop, 2.0)


## Resting is assisted too: regeneration is slow at the region's level, and a player would drink.
## Walks like the loop bot, but steps round an obstacle: when a half-second step gains less than
## 0.3 m (pushed back by a rock or a wall corner), it sidesteps 3 m at right angles and heads for the
## goal again; it keeps to one side while that works and swaps sides after three failed tries. The bot
## moves in straight lines, and the region's open fields are full of rocks and dead trees.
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
			var aside := p.global_position + Vector3(-dir.z, 0.0, dir.x) * 3.0 * side
			await _step_towards(p, aside, 0.4, 0.8)
			guard += 1
			stuck += 1
			if stuck % 3 == 0:
				side = -side
		else:
			stuck = 0


func _rest() -> void:
	await super._rest()
	var a := _area()
	if a != null and a.player != null and not a.player.is_dead() and not _r.is_empty() \
			and a.player.combatant.life < a.player.combatant.max_life() * 0.8:
		a.player.combatant.life = a.player.combatant.max_life()
		_r["assists"] += 1


# ----------------------------------------------------------------- VS-03 quests through the NPCs
## Walks to an NPC in the current area and talks to it (the dialogue opens, talk objectives count).
func _talk(npc_id: String, cid: String) -> bool:
	var who: Interactable = null
	for it in _interactables("npc"):
		if it.npc_id == npc_id:
			who = it
	_check(who != null, "%s: %s is in %s" % [cid, npc_id, _area().area_id])
	if who == null:
		return false
	await _walk_to(who.global_position, 1.8, 60.0)
	who.interact(_area().player)
	await _wait(0.3)
	for d in get_tree().root.find_children("*", "DialoguePanel", true, false):
		_check((d as DialoguePanel).visible and (d as DialoguePanel).npc_id == npc_id, "%s: talking to %s" % [cid, npc_id])
		(d as DialoguePanel).close()
	return true


func _accept(npc_id: String, qid: String, cid: String) -> bool:
	if not await _talk(npc_id, cid):
		return false
	_check(QuestManager.npc_topics(npc_id).has({"quest": qid, "role": "offer"}), "%s: %s offers %s" % [cid, npc_id, qid])
	_check(QuestManager.accept(qid), "%s: %s accepted" % [cid, qid])
	return QuestManager.status(qid) in ["active", "ready"]


func _turn_in(npc_id: String, qid: String, cid: String) -> bool:
	if not await _talk(npc_id, cid):
		return false
	_check(QuestManager.status(qid) == "ready", "%s: %s ready to hand in (%s %s)" % [cid, qid, QuestManager.status(qid),
		QuestManager.objective_text(qid)])
	_check(QuestManager.turn_in(qid), "%s: %s handed in to %s" % [cid, qid, npc_id])
	return QuestManager.is_done(qid)


## Travels by waypoint, as the waypoint panel does.
func _waypoint(area_id: String, cid: String) -> bool:
	_check(GameState.has_waypoint(area_id), "%s: waypoint %s discovered" % [cid, area_id])
	if not GameState.has_waypoint(area_id):
		return false
	SceneRouter.go_to_area(area_id, "waypoint")
	await EventBus.area_entered
	await _wait(0.4)
	death_area = area_id
	death_spawn = "waypoint"
	_route = []
	return _area().area_id == area_id


## Screen-frame point (the layout scripts' S(): north = up on screen) to world.
static func _screen_y(p: Vector3) -> float:
	return -(p.x + p.z) / 1.4142


static func S(sx: float, sy: float) -> Vector3:
	return Vector3((sx - sy) * 0.7071, 0.0, (-sx - sy) * 0.7071)


## Follows a corridor route (screen points), fighting on the way: rooms joined by corridors cannot be
## crossed in a straight line, and the player's body is pushed back out of the rock.
func _via(route: Array) -> void:
	_route = route
	await _walk_route()


## Walks `_route` from its start; a death on the way (respawn at the entrance) starts it over.
func _walk_route() -> void:
	_routing = true
	var i := 0
	var tries := 0
	while i < _route.size() and tries < 4:
		var deaths := int(_r.get("deaths", 0))
		await _fight_to(S(_route[i].x, _route[i].y), 3.0, 90.0)
		if int(_r.get("deaths", 0)) != deaths:
			i = 0
			tries += 1
		else:
			i += 1
	_routing = false


func _after_respawn() -> void:
	if _routing or _route.is_empty():
		return  # a death during _walk_route: it starts over by itself
	await _walk_route()


func _interactables(kind: String) -> Array:
	var out: Array = []
	for it in get_tree().get_nodes_in_group("interactable"):
		if it is Interactable and it.kind == kind:
			out.append(it)
	return out


## Walks to the portal to `area_id` and takes it.
func _through_portal(area_id: String, cid: String) -> bool:
	var from := _area().area_id
	var portal: Interactable = null
	for it in _interactables("portal"):
		if it.target_area == area_id:
			portal = it
	_check(portal != null, "%s: %s has a portal to %s" % [cid, from, area_id])
	if portal == null:
		return false
	await _fight_to(portal.global_position, 1.2)
	if not portal.requirement_met():
		_check(false, "%s: portal %s → %s is locked" % [cid, from, area_id])
		return false
	portal.interact(_area().player)
	await EventBus.area_entered
	await _wait(0.4)
	_check(_area().area_id == area_id, "%s: %s → %s" % [cid, from, area_id])
	death_area = area_id
	_route = []
	death_spawn = GameState.spawn_point if GameState.spawn_point != "" else "default"
	await _shot("60_%s_%s" % [cid, area_id])
	return _area().area_id == area_id


## Fights everything within `radius` of `at` (screen of the bot), then walks there.
func _clear_near(r: Dictionary, at: Vector3, radius: float, cap: float = SECTION_CAP) -> bool:
	await _fight_to(at, 6.0)
	var near := func(e: Enemy) -> bool: return Vector2(e.global_position.x - at.x, e.global_position.z - at.z).length() < radius
	return await _clear(r, near, cap)


## Hunts a named elite (re-found every round: it charges about, and a death resets the area) and its escort.
func _slay_named(r: Dictionary, uname: String) -> bool:
	var t := gt
	while gt - t < SECTION_CAP:
		var cap: Enemy = null
		for n in get_tree().get_nodes_in_group("enemy"):
			if n is Enemy and (n as Enemy).unique_name == uname and not (n as Enemy).combatant.dead:
				cap = n
		if cap == null:
			return true
		var at := cap.global_position
		await _fight_to(at, 6.0, 60.0)
		var near := func(e: Enemy) -> bool: return e == cap or (is_instance_valid(cap) and e.global_position.distance_to(cap.global_position) < 9.0)
		await _clear(r, near, 30.0)
	return false


func _use(it: Interactable) -> void:
	await _fight_to(it.global_position, 2.5)
	await _walk_to(it.global_position, 1.5, 60.0)
	var far := _area().player.global_position.distance_to(it.global_position)
	if far > 3.0:
		print("  use: %s at %s from %.1f m, player at %s (screen %.1f, %.1f)" % [it.name, it.global_position, far,
			_area().player.global_position, (_area().player.global_position.x - _area().player.global_position.z) / 1.4142,
			_screen_y(_area().player.global_position)])
	it.interact(_area().player)
	await _wait(0.3)


func _switch(style: String, flag: String = "") -> Interactable:
	for it in _interactables("switch"):
		if it.style == style and (flag == "" or it.flag == flag):
			return it
	return null


## Fights the area's boss (and its summons) after walking into the arena.
func _boss(r: Dictionary, boss_id: String, cid: String) -> bool:
	var boss: Enemy = null
	for b in get_tree().get_nodes_in_group("boss"):
		if (b as Enemy).def.enemy_id == boss_id:
			boss = b
	_check(boss != null, "%s: %s is in the arena" % [cid, boss_id])
	if boss == null:
		return false
	var dead := [false]
	var on_def := func(id: String): if id == boss_id: dead[0] = true
	EventBus.boss_defeated.connect(on_def)
	var t := gt
	await _rest()
	var p := _area().player
	if p.combatant.life < p.combatant.max_life() * 0.9:  # assisted: start the boss fight at full life
		p.combatant.life = p.combatant.max_life()
		r["assists"] += 1
	var boss_at := boss.global_position
	await _fight_to(boss_at, 12.0)
	var in_arena := func(e: Enemy) -> bool: return e.global_position.distance_to(boss_at) < 30.0
	var won := await _clear(r, in_arena, SECTION_CAP * 1.5, true)
	won = won and dead[0]
	r["boss_life"] = 0.0 if won else snappedf(boss.combatant.life / boss.combatant.max_life(), 0.01) if is_instance_valid(boss) else 1.0
	if not won:
		var p2 := _area().player
		for n in get_tree().get_nodes_in_group("enemy"):
			var e := n as Enemy
			if e != null and not e.combatant.dead and in_arena.call(e):
				print("    left: %s at %s state %s life %.0f/%.0f dist %.1f" % [e.def.enemy_id, e.global_position.snapped(Vector3.ONE * 0.1),
					e.state, e.combatant.life, e.combatant.max_life(), e.global_position.distance_to(p2.global_position)])
		print("    player at %s" % p2.global_position.snapped(Vector3.ONE * 0.1))
	EventBus.boss_defeated.disconnect(on_def)
	r["boss_s"] = float(r["boss_s"]) + snappedf(gt - t, 0.1)
	_check(won, "%s: %s defeated (deaths %d)" % [cid, boss_id, r["deaths"]])
	await _wait(3.8)  # the return portal opens after the defeat
	await _collect_loot()
	r["equipped"] += _equip_upgrades()
	r["passives"] += _allocate_passives()
	return won


## The Cinder Fields' roads into Hollowbrook (screen points, fields.gd ROAD / NORTH / NE / WEST, each
## ending at the square). The bot joins the road nearest to it and follows it in, as a player would.
const FIELD_ROADS := [
	[Vector2(0, -76), Vector2(-4, -50), Vector2(3, -24), Vector2(0, -6)],
	[Vector2(-34, 66), Vector2(-14, 48), Vector2(-3, 30), Vector2(0, 14)],
	[Vector2(36, 66), Vector2(14, 46), Vector2(-3, 30), Vector2(0, 14)],
	[Vector2(-56, 8), Vector2(-32, 10), Vector2(-12, 4)],
]


func _road_to_square() -> void:
	var at := _area().player.global_position
	var best: Array = []
	var best_d := INF
	for road in FIELD_ROADS:
		for i in road.size():
			var d := at.distance_to(S(road[i].x, road[i].y))
			if d < best_d:
				best_d = d
				best = road.slice(i)
	if at.distance_to(S(0, 4)) > 12.0:
		await _via(best + [Vector2(0, 4)])


# ----------------------------------------------------------------- the areas
func _fields_bell(cid: String, r: Dictionary) -> bool:
	var bell := _switch("bell", "fields_bell_rung")
	_check(bell != null, cid + ": the warning bell")
	if bell == null:
		return false
	await _clear_near(r, bell.global_position, 14.0)
	await _road_to_square()  # chasing a pack can end far up a road, behind rocks
	bell = _switch("bell", "fields_bell_rung")
	await _use(bell)
	_check(GameState.has_flag("fields_bell_rung"), cid + ": the bell is rung")
	var bell_at := bell.global_position
	# the event starts only with the player in the square: step in if the walk to the bell fell short
	for ev in _area().find_children("*", "AreaEvent", true, false):
		var aev := ev as AreaEvent
		if aev.event_id == "warning_bell" and aev.state == "idle":
			await _fight_to(aev.global_position, 4.0)
			if aev.state == "idle":
				print("  bell event idle, player at %s, square %s" % [_area().player.global_position, aev.global_position])
	var t := gt
	# the event's own wave members, wherever they stand (chanters keep their distance), plus the bell yard
	var near_bell := func(e: Enemy) -> bool:
		for ev in _area().find_children("*", "AreaEvent", true, false):
			if e in ev.alive:
				return true
		return e.global_position.distance_to(bell_at) < 24.0
	while not GameState.has_flag("warning_bell") and gt - t < SECTION_CAP:
		await _clear(r, near_bell, 20.0)
		await _wait(0.5)
	if not GameState.has_flag("warning_bell"):
		for ev in _area().find_children("*", "AreaEvent", true, false):
			var alive_at: Array = []
			for e in ev.alive:
				if is_instance_valid(e):
					alive_at.append("%s %.0f m dead=%s" % [e.def.enemy_id, e.global_position.distance_to(bell_at), e.combatant.dead])
			print("  event %s state %s wave %d/%d alive %s" % [ev.event_id, ev.state, ev.wave, ev.waves.size(), alive_at])
	_check(GameState.has_flag("warning_bell"), cid + ": The Warning Bell won (event flag)")
	await _shot("61_%s_bell" % cid)
	return GameState.has_flag("warning_bell")


func _mines(cid: String, r: Dictionary) -> bool:
	for flag in ["mines_lever_a", "mines_lever_b"]:
		var lever := _switch("lever", flag)
		_check(lever != null, "%s: lever %s" % [cid, flag])
		if lever == null:
			return false
		await _clear_near(r, lever.global_position, 11.0)
		lever = _switch("lever", flag)
		await _use(lever)
		_check(GameState.has_flag(flag), "%s: %s pulled" % [cid, flag])
	await _wait(1.0)
	var gate := _area().find_children("*", "Door", true, false)
	_check(gate.size() == 1 and (gate[0] as Door).is_open, cid + ": both levers open the flooded gate")
	# from the ember pit back through the gallery, north through the gate into the forge (mines.gd rooms)
	await _via([Vector2(37, 32), Vector2(0, 32), Vector2(0, 49), Vector2(0, 61), Vector2(0, 70)])
	if not await _boss(r, "slag_overseer", cid):
		return false
	_check(GameState.has_flag("slag_overseer_defeated"), cid + ": slag_overseer_defeated")
	# a death in the fight respawns at the entrance (or a chase ends in the gallery): walk back to the forge
	var pp := _area().player.global_position
	if _screen_y(pp) < 74.0:
		var back: Array = [Vector2(0, 32), Vector2(0, 49), Vector2(0, 61), Vector2(0, 70), Vector2(0, 80)]
		var sx := (pp.x - pp.z) / 1.4142
		if absf(sx) > 18.0:  # in the ember pit or the shaft: out through its corridor mouth first
			back.push_front(Vector2(signf(sx) * 22.0, 32))
			back.push_front(Vector2(signf(sx) * 30.0, 32))
		await _via(back)
	for it in _interactables("quest_item"):
		await _use(it)
	_check(GameState.has_quest_item("keep_sigil"), cid + ": the Keep Sigil taken")
	return GameState.has_quest_item("keep_sigil")


func _ramparts(cid: String, r: Dictionary) -> bool:
	var beacon := _switch("beacon")
	_check(beacon != null and not beacon.requirement_met(), cid + ": the beacon is sealed at first")
	if beacon == null:
		return false
	# the three courts are joined only through the gatehouses at screen x 0 (ramparts.gd LINES 0/36/72/106):
	# hunt the captains court by court (sorted by screen y), routing through each gate passage
	var caps: Array = []
	for n in get_tree().get_nodes_in_group("enemy"):
		if n is Enemy and (n as Enemy).unique_name != "":
			caps.append([_screen_y((n as Enemy).global_position), (n as Enemy).unique_name])
	caps.sort()
	_check(caps.size() == 3, "%s: three Knight-Captains (%s)" % [cid, caps])
	for c in caps:
		var court := floori(c[0] / 36.0)
		var route: Array = [Vector2(0, 30)]
		for k in court:
			route.append(Vector2(0, 36.0 * (k + 1) - 6.0))
			route.append(Vector2(0, 36.0 * (k + 1) + 6.0))
		await _via(route)
		_check(await _slay_named(r, c[1]), "%s: Knight-Captain %s slain" % [cid, c[1]])
	for i in 3:
		_check(GameState.has_flag("ramparts_captain_%d" % (i + 1)), "%s: ramparts_captain_%d" % [cid, i + 1])
	await _via([Vector2(0, 66), Vector2(0, 78), Vector2(0, 90)])
	beacon = _switch("beacon")
	await _use(beacon)
	_check(GameState.has_flag("ramparts_beacon_lit"), cid + ": the beacon is lit")
	await _wait(1.0)
	var gate := _area().find_children("*", "Door", true, false)
	_check(gate.size() == 1 and (gate[0] as Door).is_open, cid + ": beacon + Keep Sigil open the inner gate")
	await _shot("62_%s_beacon" % cid)
	# back down through the gatehouses to the waypoint at the outer gate
	await _via([Vector2(0, 78), Vector2(0, 66), Vector2(0, 42), Vector2(0, 30), Vector2(6, 7)])
	return GameState.has_flag("ramparts_beacon_lit")


func _keep(cid: String, r: Dictionary) -> bool:
	var hall := Vector3.ZERO
	for b in get_tree().get_nodes_in_group("boss"):
		hall = (b as Node3D).global_position
	# the King's guard in the approach hall first
	var guard := func(e: Enemy) -> bool: return not e.combatant.is_boss and e.global_position.distance_to(hall) > 16.0
	await _via([Vector2(0, 6), Vector2(0, 14)])  # through the court's north gatehouse into the hall
	await _clear(r, guard, SECTION_CAP)
	# up the hall's axis and through the throne hall's gatehouse (keep.gd rooms; a straight line from the
	# hall's sides runs into the gatehouse walls)
	await _via([Vector2(0, 6), Vector2(0, 14), Vector2(0, 30), Vector2(0, 38), Vector2(0, 46)])
	if not await _boss(r, "ash_king", cid):
		return false
	_check(GameState.has_flag("ash_king_defeated"), cid + ": ash_king_defeated")
	_check(_area().seal == null, cid + ": the throne hall unsealed")  # _area(): a death re-enters a new keep
	var home: Interactable = null
	for it in _interactables("portal"):
		if it.target_area == "hub":
			home = it
	_check(home != null, cid + ": a portal home after the King")
	if home == null:
		return false
	await _walk_to(home.global_position, 1.2, 60.0)
	home.interact(_area().player)
	await EventBus.area_entered
	await _wait(0.4)
	_check(_area().area_id == "hub", cid + ": back in Ashfall Camp")
	return _area().area_id == "hub"
