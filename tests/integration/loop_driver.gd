extends Node
## Day 19 full-loop driver: plays the Ember Crucible once per class with a simple bot and checks the
## whole gameplay loop: new character → packs → elite + chest → loot pickup → equip an upgrade →
## allocate passives → boss (arena seal) → boss loot → portal home → craft at the smithy → save →
## load → identical snapshot. documentation/gameplay/VERTICAL_ARENA.md
## Run: LOOP=1 godot --headless --path . res://tests/smoke.tscn
## Options: LOOP_CLASSES=a,b (subset), LOOP_SPEED=n (Engine.time_scale, default 2), SMOKE_SHOTS=dir,
## LOOP_UNASSISTED=1 (no life/mana refills: a balance run where deaths count, see VERTICAL_ARENA.md §5),
## LOOP_SEED=n (VS-01k: seed every class run with n; otherwise each run draws a seed and prints it as
## "LOOP SEED <class> <n>", so a failing run can be replayed with LOOP_CLASSES=<class> LOOP_SEED=<n>).
##
## The bot moves the player along the route by stepping its position at move speed (no wall
## collision: the route is an open lane) and casts its skill bar in order at the nearest enemy.
## It drinks flasks below 45 % life / 25 % mana. Real input is covered by input_driver.gd.

const SLOT := 9
const STANDOFF_MAX := 7.0
const ROUTE_CAP := 300.0  # game seconds to clear the packs and the elite
const BOSS_CAP := 300.0
const MAX_DEATHS := 3

var shots := ""
var failures: Array = []
var gt := 0.0  # game time (scaled)
var results: Array = []
var _slot := 0
var _strafe := 1.0
## LOOP_UNASSISTED=1: no refills, deaths count (balance run). Default: assisted (systems run).
var unassisted := false
## Where a death in _clear re-enters (the region driver changes it per area).
var death_area := "crucible"
var death_spawn := "default"


func _ready() -> void:
	shots = OS.get_environment("SMOKE_SHOTS")
	var sp := OS.get_environment("LOOP_SPEED")
	Engine.time_scale = float(sp) if sp != "" else 2.0
	unassisted = OS.get_environment("LOOP_UNASSISTED") != ""
	await get_tree().process_frame
	await _run()


func _physics_process(delta: float) -> void:
	gt += delta


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, true, false).timeout


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		print("LOOP FAIL: ", msg)


func _shot(name: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join(name + ".png"))
	print("shot ", name)


func _area() -> AreaBase:
	return get_tree().current_scene as AreaBase


func _enter(area_id: String, spawn: String = "default") -> AreaBase:
	SceneRouter.go_to_area(area_id, spawn)
	await EventBus.area_entered
	await _wait(0.3)
	return _area()


func _run() -> void:
	var only := OS.get_environment("LOOP_CLASSES")
	for cid in DB.class_order():
		if only != "" and not (cid in only.split(",")):
			continue
		await _play(cid)
	for f in [SaveManager.slot_path(SLOT), SaveManager.backup_path(SLOT)]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	Engine.time_scale = 1.0
	print("LOOP SUMMARY")
	for r in results:
		print("  ", r)
	print("LOOP RESULT: %d failures" % failures.size())
	get_tree().quit(1 if failures.size() > 0 else 0)


## Seeds the global, GameState and combatant random streams for one class run (LOOP_SEED or a fresh,
## printed seed). Area streams are already seeded by area id; physics timing still varies a little, so a
## replay reproduces the loot and combat rolls, not every frame.
func _seed_run(cid: String) -> void:
	var fixed := OS.get_environment("LOOP_SEED")
	var s := int(fixed) if fixed != "" else (randi() % 1000000) + 1
	seed(s)
	GameState.rng.seed = s
	Combatant.seed_base = s
	Combatant._seed_seq = 0
	print("LOOP SEED %s %d" % [cid, s])


func _play(cid: String) -> void:
	_seed_run(cid)
	GameState.new_character(cid, "Loop")
	QuestManager.reset()
	GameState.save_slot = SLOT
	var r := {"class": cid, "kills": 0, "deaths": 0, "picked": 0, "equipped": 0, "passives": 0, "crafted": "",
		"route_s": 0.0, "boss_s": 0.0, "total_s": 0.0, "level": 1,
		"casts": 0, "dodges": 0, "boss_life": 1.0, "assists": 0}
	var kill_cb := func(_a, _b, _c, _d): r["kills"] += 1
	var pick_cb := func(_i): r["picked"] += 1
	EventBus.enemy_killed.connect(kill_cb)
	EventBus.item_picked.connect(pick_cb)
	var t0 := gt
	var area := await _enter("crucible")
	_check(area != null and area.area_id == "crucible", cid + ": crucible loads")
	if area == null:
		return
	# 1. packs and elite (the lane and the courtyard: everything north of the arena seal)
	var t_route := gt
	var cleared := await _clear(r, func(e: Enemy) -> bool: return e.global_position.z > 8.0, ROUTE_CAP)
	await _rest()
	cleared = cleared and await _clear(r, func(e: Enemy) -> bool: return e.global_position.z > -8.0, ROUTE_CAP)
	area = _area()
	r["route_s"] = snappedf(gt - t_route, 0.1)
	_check(cleared, "%s: packs and elite cleared (deaths %d)" % [cid, r["deaths"]])
	await _shot("50_%s_route" % cid)
	# 2. chest, loot, upgrades, passives
	for it in get_tree().get_nodes_in_group("interactable"):
		if it is Interactable and it.kind == "chest":
			await _walk_to(it.global_position, 1.5)
			it.interact(area.player)
	await _wait(0.6)
	await _collect_loot()
	r["equipped"] += _equip_upgrades()
	r["passives"] += _allocate_passives()
	# 3. boss
	var t_boss := gt
	var sealed := [false]
	var on_seal := func(_ctx: Dictionary): sealed[0] = true
	CombatEvents.subscribe("boss_engaged", on_seal)
	var boss_dead := [false]
	var on_def := func(id: String): if id == "cinder_abbot": boss_dead[0] = true
	EventBus.boss_defeated.connect(on_def)
	await _rest()
	await _walk_to(Vector3(0, 0, -12), 1.0)
	await _wait(0.4)
	var area_now := _area()
	_check(area_now.seal != null or boss_dead[0], cid + ": arena sealed on engage")
	await _shot("51_%s_boss" % cid)
	var won := await _clear(r, func(e: Enemy) -> bool: return true, BOSS_CAP, true)
	won = won and boss_dead[0]
	for b in get_tree().get_nodes_in_group("boss"):
		r["boss_life"] = snappedf((b as Enemy).combatant.life / (b as Enemy).combatant.max_life(), 0.01)
	CombatEvents.unsubscribe("boss_engaged", on_seal)
	EventBus.boss_defeated.disconnect(on_def)
	r["boss_s"] = snappedf(gt - t_boss, 0.1)
	_check(won, "%s: Cinder Abbot defeated (deaths %d)" % [cid, r["deaths"]])
	_check(sealed[0], cid + ": boss engage event")
	if not won:
		_finish(r, kill_cb, pick_cb, t0)
		return
	await _wait(3.6)  # return portal appears 3 s after the defeat
	_check(_area().seal == null, cid + ": arena seal lifted")
	_check(GameState.boss_kills("cinder_abbot") == 1, cid + ": boss kill recorded in world progress")
	await _collect_loot()
	r["equipped"] += _equip_upgrades()
	r["passives"] += _allocate_passives()
	# 4. portal home and the smithy
	var home: Interactable = null
	for it in get_tree().get_nodes_in_group("interactable"):
		if it is Interactable and it.kind == "portal" and it.target_area == "hub" and it.global_position.z < 0.0:
			home = it
	_check(home != null, cid + ": return portal after the boss")
	if home != null:
		await _walk_to(home.global_position, 1.2)
		home.interact(_area().player)
		await EventBus.area_entered
		await _wait(0.4)
	_check(_area().area_id == "hub", cid + ": back in the camp")
	r["crafted"] = await _craft_once()
	_check(r["crafted"] != "", cid + ": crafted an item at the smithy")
	# 5. save → load → same snapshot
	r["level"] = GameState.level
	_check(SaveManager.save_game(SLOT), cid + ": save")
	var before := SaveSnapshot.take()
	GameState.new_character("warrior", "Other")
	_check(SaveManager.load_game(SLOT), cid + ": load")
	var diff := SaveSnapshot.diff(before, SaveSnapshot.take())
	_check(diff == "", "%s: loaded state equals saved state %s" % [cid, diff])
	_check(SaveManager.last_notes.is_empty(), "%s: load without repairs %s" % [cid, SaveManager.last_notes])
	_check(int(r["equipped"]) >= 1, cid + ": at least one item upgrade equipped")
	_check(int(r["passives"]) >= 1, cid + ": at least one passive allocated")
	_finish(r, kill_cb, pick_cb, t0)


func _finish(r: Dictionary, kill_cb: Callable, pick_cb: Callable, t0: float) -> void:
	EventBus.enemy_killed.disconnect(kill_cb)
	EventBus.item_picked.disconnect(pick_cb)
	r["total_s"] = snappedf(gt - t0, 0.1)
	r["level"] = GameState.level
	results.append(r)
	print("%s: kills %d deaths %d level %d picked %d equipped %d passives %d crafted '%s' route %.0fs boss %.0fs total %.0fs casts %d dodges %d assists %d boss life left %.2f fps %d" % [
		r["class"], r["kills"], r["deaths"], r["level"], r["picked"], r["equipped"], r["passives"], r["crafted"],
		r["route_s"], r["boss_s"], r["total_s"], r["casts"], r["dodges"], r["assists"], r["boss_life"], Engine.get_frames_per_second()])


## Fights every living enemy matching `pick` until none is left or `cap` game seconds pass.
## A death respawns in the camp and re-enters the crucible (the area resets), up to MAX_DEATHS.
func _clear(r: Dictionary, pick: Callable, cap: float, boss_fight: bool = false) -> bool:
	var start := gt
	if r.get("aborted", false):
		# past MAX_DEATHS the run has failed: let game time pass so the callers' own caps end their loops
		# instead of spinning inside one frame and printing "died at" without end
		await _wait(minf(cap, 5.0))
		return false
	while gt - start < cap:
		var area := _area()
		var p: Player = area.player if area != null else null
		if p == null:
			await _wait(0.2)
			continue
		if p.is_dead():
			r["deaths"] += 1
			var bl := ""
			for b in get_tree().get_nodes_in_group("boss"):
				bl = " boss life %d%%" % int(100.0 * (b as Enemy).combatant.life / (b as Enemy).combatant.max_life())
			print("  %s died at z %.0f (game %.0fs, level %d, flasks %d)%s" % [GameState.class_id, p.global_position.z,
				gt - start, GameState.level, GameState.inventory.count_of("life_flask"), bl])
			if r["deaths"] > MAX_DEATHS:
				r["aborted"] = true
				return false
			await _wait(2.0)
			area.respawn_player()
			await EventBus.area_entered
			await _enter(death_area, death_spawn)
			await _after_respawn()
			continue  # the area reset: clear from the start again (nearest enemy first)
		var target: Enemy = null
		for n in get_tree().get_nodes_in_group("enemy"):
			var e := n as Enemy
			if e == null or e.state == "dead" or e.combatant.dead or not pick.call(e):
				continue
			if target == null or e.global_position.distance_to(p.global_position) < target.global_position.distance_to(p.global_position):
				target = e
		if target == null:
			return true
		_flasks(p, r)
		if target.combatant.is_boss and not target.get("engaged") and p.combatant.life < p.combatant.max_life() * 0.8:
			await _rest()
			continue
		if OS.get_environment("LOOP_DEBUG") != "" and int(gt * 2.0) % 10 == 0 and target.combatant.is_boss:
			print("    dbg t %.1f dist %.1f boss %s life %.0f/%.0f phase %d player life %.0f mana %.0f slot %d" % [gt,
				target.global_position.distance_to(p.global_position), target.state, target.combatant.life,
				target.combatant.max_life(), target.get("phase"), p.combatant.life, p.combatant.mana, _next_slot(p)])
		var to := target.global_position - p.global_position
		to.y = 0.0
		if to.length() < 0.05:
			to = Vector3(0.05, 0.0, 0.0)  # an enemy right on the player: any direction backs off from it
		var s := _next_slot(p)
		var reach := 2.0
		if s >= 0:
			var sk_range := GameState.skill_in_slot(s).skill_range
			# a negative range is a backward escape (Smoke Dash): usable at any distance, never approach for it
			reach = STANDOFF_MAX if sk_range < 0.0 else clampf(sk_range * 0.8, 1.5, STANDOFF_MAX)
		if target.state == "windup" and target.combatant.is_boss and to.length() < target.def.attack_radius + 0.8 \
				and p.motor.can_dodge() and p.combatant.life < p.combatant.max_life() * 0.6:
			# roll out of the telegraph (i-frames), then keep moving, as a player would
			var away := (-to.normalized() + Vector3(to.z, 0, -to.x).normalized() * 0.6).normalized()
			p.visual.face(away, true)
			p.call("_try_dodge")
			r["dodges"] += 1
			await _wait(PlayerMotor.DODGE_TIME)
		elif target.state == "windup" and target.combatant.is_boss and to.length() > target.def.attack_range + 1.5:
			# ranged pattern (rifts land where the player stands): strafe out of the circles
			_strafe = -_strafe if randf() < 0.3 else _strafe
			var side := Vector3(to.z, 0, -to.x).normalized() * _strafe
			await _step_towards(p, p.global_position + side * 3.5, 0.2, 0.7)
		elif reach >= 4.0 and to.length() < 2.5 and _ranged_kit():
			# ranged kit: back off before casting, as a player kites (a melee kit casts its ranged
			# skills point-blank instead: the Shadowblade's mark and step backed off for minutes)
			await _step_towards(p, p.global_position - to.normalized() * 3.0, 0.2, 0.35)
		elif to.length() > reach + 0.3:
			await _step_towards(p, target.global_position, reach, 0.3)
		else:
			p.visual.face(to, true)
			if s >= 0 and p.runner.activate(s, target.global_position) >= 0.0:
				_slot = s + 1
				r["casts"] += 1
			await _wait(0.35)
	return false


## Hook for drivers whose areas need a route back to the fight after a respawn (region driver).
func _after_respawn() -> void:
	pass


## Waits (up to 25 game seconds) until life is back to 80 %, as a player would before a hard fight.
func _rest() -> void:
	var t := 0.0
	var p: Player = _area().player
	while t < 25.0 and is_instance_valid(p) and not p.is_dead() and p.combatant.life < p.combatant.max_life() * 0.8:
		await _wait(0.5)
		t += 0.5


## Next bar slot (round robin) whose skill is off cooldown and affordable; -1 when none is.
## A kit kites when its main skill (slot 0) is ranged (Arcanist); melee kits stand and fight.
func _ranged_kit() -> bool:
	var main := GameState.skill_in_slot(0)
	return main != null and main.skill_range >= 4.0


func _next_slot(p: Player) -> int:
	for i in 5:
		var s := (_slot + i) % 5
		var sk := GameState.skill_in_slot(s)
		if sk == null or p.runner.cooldown_left(sk.skill_id) > 0.0:
			continue
		var mods := GameState.activation_mods(s)
		if not p.runner.can_afford(sk, mods):
			continue
		# FP-06: life-paid skills (Blood Rite, the Bloodbinder's blood exchange) only while life is high, as a
		# player would not bleed themselves to death
		var low := p.combatant.life < p.combatant.max_life() * 0.55
		if low and (sk.life_cost_pct > 0.0 or p.runner.cost_of(sk, mods) > p.combatant.mana):
			continue
		return s
	return -1


func _flasks(p: Player, r: Dictionary) -> void:
	if p.combatant.life < p.combatant.max_life() * 0.45:
		p.call("_use_flask", "life")
	if p.combatant.mana < p.combatant.max_mana() * 0.25:
		p.call("_use_flask", "mana")
	if unassisted:
		return
	# assisted mode: the bot is no player – refill instead of dying, and count it (balance signal)
	if p.combatant.life < p.combatant.max_life() * 0.3:
		p.combatant.life = p.combatant.max_life()
		r["assists"] += 1
	if p.combatant.mana < p.combatant.max_mana() * 0.15:
		p.combatant.mana = p.combatant.max_mana()
		r["assists"] += 1


## Moves toward `dest` at the player's move speed for up to `time` game seconds.
## Always takes at least one physics frame: callers loop on it, and a step that returned at once (already
## there, e.g. backing off from an enemy standing exactly on the player) spun them forever in one frame.
func _step_towards(p: Player, dest: Vector3, stop: float, time: float) -> void:
	var t := 0.0
	while t < time and is_instance_valid(p) and not p.is_dead():
		var dt := get_physics_process_delta_time()
		var flat := Vector3(dest.x, p.global_position.y, dest.z)
		if p.global_position.distance_to(flat) <= stop:
			break
		p.visual.face(flat - p.global_position, false)
		p.global_position = p.global_position.move_toward(flat, p.move_speed * dt)
		await get_tree().physics_frame
		t += dt
	if t == 0.0:
		await get_tree().physics_frame


## Walks to `dest`; gives up after `cap` game seconds (an item can land where the lane bot cannot go).
func _walk_to(dest: Vector3, stop: float, cap: float = 20.0) -> void:
	var p: Player = _area().player
	var guard := 0
	while is_instance_valid(p) and not p.is_dead() and p.global_position.distance_to(Vector3(dest.x, p.global_position.y, dest.z)) > stop and guard < int(cap / 0.5):
		await _step_towards(p, dest, stop, 0.5)
		guard += 1


func _collect_loot() -> void:
	for n in _area().find_children("*", "WorldItem", true, false):
		if not is_instance_valid(n):
			continue
		await _walk_to((n as Node3D).global_position, 1.0)
		if is_instance_valid(n):
			n.interact(_area().player)
	await _wait(0.2)


## Equips every armour/jewellery upgrade and weapons of the same item class (keeps the skills valid).
func _equip_upgrades() -> int:
	var inv := GameState.inventory
	var n := 0
	for e in inv.entries.duplicate():
		var it: ItemInstance = e["item"]
		if not it.is_equippable() or not inv.meets_requirements(it):
			continue
		var cur := inv.compare_target(it)
		var slot := it.base().slot
		if slot in ["weapon", "offhand"] and (cur == null or cur.base().item_class != it.base().item_class):
			continue
		if ItemCompare.is_upgrade(it, cur) and inv.equip(it):
			n += 1
	if n > 0:
		GameState.rebuild_stats()
	return n


func _allocate_passives() -> int:
	var n := 0
	var guard := 0
	while GameState.passive_points > 0 and guard < 20:
		guard += 1
		var picked := ""
		for a in GameState.allocated:
			for nb in DB.passive_tree.neighbours(a):
				if picked == "" and GameState.can_allocate(nb):
					picked = nb
		if picked == "" or not GameState.allocate_passive(picked):
			break
		n += 1
	return n


## Opens the hub smithy and runs the first recipe the materials allow on an equipped item.
func _craft_once() -> String:
	var smithy: Interactable = null
	for it in get_tree().get_nodes_in_group("interactable"):
		if it is Interactable and it.kind == "smithy":
			smithy = it
	if smithy == null:
		return ""
	await _walk_to(smithy.global_position, 1.5)
	smithy.interact(_area().player)
	await _wait(0.2)
	var gui := _area().find_children("*", "GameUI", true, false)
	if gui.is_empty():
		return ""
	var svc: ServicePanel = gui[0].service
	var done := ""
	for slot in GameState.inventory.equipment.keys():
		var it: ItemInstance = GameState.inventory.equipment[slot]
		for rcp in CraftingService.recipes("smithy"):
			if done == "" and CraftingService.check(rcp, it, GameState.inventory) == "":
				svc.select(it)
				if svc.craft(rcp.recipe_id):
					done = "%s on %s" % [rcp.recipe_id, slot]
	await _shot("52_craft")
	gui[0].call("_close_all")
	return done
