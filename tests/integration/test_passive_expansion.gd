extends RefCounted
## FP-07: passive tree expansion – Warden masteries (Warmaster, Earthbreaker, Bastion capstone), the Covenant
## Ring with its notables and the §27 keystones (Cold Perfection, Undying Pact, Lord of Shadows), the engine
## hooks behind them, full respec, the dead-stat audit and tree performance.

var runner
var _root: Node3D

const STRIKE := 0     # heavy_strike
const SHATTER := 1    # shattering_blow
const BREAKER := 2    # ground_breaker
const SHOUT := 3      # challenging_shout

const FIRE_SPELL := "ember_lance"
const RING_KEYSTONES := ["ks_undying_pact", "ks_lord_of_shadows", "ks_cold_perfection"]


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _arena(cid := "warden") -> Player:
	GameState.new_character(cid, "Tree")
	_root = Node3D.new()
	runner.add_child(_root)
	var floor := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	cs.shape = box
	cs.position.y = -0.5
	floor.add_child(cs)
	_root.add_child(floor)
	var p := Player.new()
	_root.add_child(p)
	p.global_position = Vector3.ZERO
	p.visual.face(Vector3(0, 0, 1), true)
	p.combatant.stats.remove_source("test")  # other suites leave a "test" source behind
	return p


func _enemy(pos: Vector3, life := 20000.0) -> Enemy:
	var e := Enemy.create(DB.enemy("skeleton"), 1)
	_root.add_child(e)
	e.global_position = pos
	e.set_physics_process(false)
	e.combatant.stats.set_source("test", {"evasion": -100000.0, "life": life, "armor": -100000.0})
	e.combatant.reset_full()
	return e


func _alloc(ids: Array) -> void:
	for id in ids:
		if not GameState.allocated.has(id):
			GameState.allocated.append(id)
	GameState.rebuild_stats()


func _cleanup() -> void:
	if _root != null:
		_root.queue_free()
		_root = null
	await _frames(2)


func test_tree_size_ring_and_keystones() -> void:
	var t := DB.passive_tree
	var kinds := {}
	for n in t.nodes:
		kinds[n["type"]] = int(kinds.get(n["type"], 0)) + 1
	runner.check(t.nodes.size() >= 200, "the expanded tree has at least 200 nodes (%d)" % t.nodes.size())
	runner.check(int(kinds.get("keystone", 0)) >= 10, "ten keystones")
	runner.check(int(kinds.get("notable", 0)) >= 60, "sixty notables")
	for id in RING_KEYSTONES:
		var k := t.node(id)
		runner.check(k != null and k.kind == "keystone" and k.description != "", "%s is a described keystone" % id)
		runner.check(k != null and not k.more_stats.is_empty(), "%s has a more/less trade-off" % id)
	# the ring joins each prototype notable to the next through ring nodes only
	var order := ["warrior", "mercenary", "ranger", "monk", "sorcerer", "witch"]
	for i in 6:
		var a: String = order[i] + "_notable"
		var b: String = order[(i + 1) % 6] + "_notable"
		var seen := {a: true}
		var stack := [a]
		while not stack.is_empty():
			var cur: String = stack.pop_back()
			for nb in t.neighbours(cur):
				if not seen.has(nb) and (nb == b or str(nb).begins_with("ring%d_" % i)):
					seen[nb] = true
					stack.append(nb)
		runner.check(seen.has(b), "ring sector %d joins %s to %s" % [i, a, b])
		runner.check(t.node("ring%d_notable" % i) != null, "ring sector %d has its notable" % i)
	# a keystone hangs on a spur off its ring notable
	runner.check(t.neighbours("ks_cold_perfection").has("ring4_k0") and t.neighbours("ring4_k0").has("ring4_notable"),
		"Cold Perfection sits on the sorcerer-witch ring spur")
	# every node's position is unique enough not to stack on another (layout sanity)
	var close := 0
	for i in t.nodes.size():
		for j in range(i + 1, t.nodes.size()):
			if (t.nodes[i]["pos"] as Vector2).distance_to(t.nodes[j]["pos"]) < 20.0:
				close += 1
	runner.check(close == 0, "no two nodes closer than 20 units (%d pairs)" % close)


## Every stat a passive grants must be read somewhere in the game code (FP-07 found `area_inc` on eight nodes,
## which nothing read: the stat is `area`). Dynamic families are accepted by pattern.
func test_every_passive_stat_is_read() -> void:
	var source := _all_source("res://scripts")
	var statuses := {}
	for id in DB.status_effects:
		statuses[id] = true
	var dead: Array = []
	for n in DB.passive_tree.nodes:
		var keys: Array = (n["stats"] as Dictionary).keys() + (n.get("more_stats", {}) as Dictionary).keys()
		for k in keys:
			if not _stat_read(str(k), source, statuses) and not dead.has(k):
				dead.append(k)
	runner.check(dead.is_empty(), "every passive stat is read by the game: dead %s" % str(dead))
	runner.check(not _stat_read("area_inc", source, statuses), "the audit catches a dead stat (area_inc)")
	runner.check(_stat_read("burn_duration", source, statuses), "status families pass")


func _stat_read(k: String, source: String, statuses: Dictionary) -> bool:
	if k in AttributeRules.ATTRIBUTES:
		return true
	# read through the Stats API (get_stat / stat / more / raw), not just any string with that name:
	# "area_inc" is an activation-mods key, so a passive granting it did nothing
	for fn in ["get_stat(", "stat(", "more(", "raw("]:
		if source.contains("%s\"%s\")" % [fn, k]):
			return true
	for prefix in ["damage_", "res_", "added_"]:
		if k.begins_with(prefix):
			return true
	for suffix in ["_chance", "_duration"]:
		if k.ends_with(suffix) and statuses.has(k.trim_suffix(suffix)):
			return true
	if k.begins_with("resonance_") and k.ends_with("_energy"):
		return true
	# Stats.get_stat folds "<stat>_inc" into "<stat>", which only matters for stats with a flat base value
	if k.ends_with("_inc"):
		return k.trim_suffix("_inc") in ["life", "mana", "armor", "evasion"]
	return false


func _all_source(dir: String) -> String:
	var out := ""
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out += FileAccess.get_file_as_string(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out += _all_source(dir.path_join(d))
	return out


func test_warden_masteries_are_exclusive() -> void:
	var c := DB.class_def("warden")
	runner.check(Array(c.masteries) == ["Bastion", "Warmaster", "Earthbreaker"], "three Warden masteries")
	var t := DB.passive_tree
	for id in ["warden_mastery", "warden_warmaster", "warden_earthbreaker"]:
		runner.check(t.node(id) != null and t.node(id).mastery == "warden", "%s is a Warden mastery" % id)
	for id in ["warden_bastion_cap", "warden_war_cap", "warden_earth_cap"]:
		runner.check(t.node(id) != null and t.node(id).kind == "notable", "%s capstone exists" % id)
	var spine := ["start_warden", "warden_c0", "warden_c1"]
	var war := spine + ["warden_w0", "warden_warmaster"]
	runner.check(t.can_allocate("warden_w0", spine), "Warmaster leaves the spine")
	runner.check(t.can_allocate("warden_war_cap", war), "Field Marshal follows Warmaster")
	runner.check(not t.can_allocate("warden_mastery", war), "Bastion closes after Warmaster")
	runner.check(t.can_allocate("warden_e0", spine), "Earthbreaker leaves the first class node")
	runner.check(not t.can_allocate("warden_earthbreaker", war + ["warden_e0"]), "one mastery only")
	runner.check(t.can_allocate("warden_bastion_cap", spine + ["warden_mastery"]), "Bastion gained its capstone")


## Warmaster: War Rhythm at 50+ Focus (read before the skill's own spend), +3 Focus per melee hit, and a Counter
## readies Challenging Shout.
func test_warmaster_rhythm_and_counter_reset() -> void:
	var p := _arena()
	var e := _enemy(Vector3(0, 0, 1.6))
	await _frames(3)
	var f: CombatFocus = p.class_resource
	var mods := {}
	f.value = 40.0
	f.modify_activation(DB.skill("heavy_strike"), mods)
	runner.check(not mods.has("war_rhythm"), "no War Rhythm without the mastery")
	_alloc(["warden_c0", "warden_c1", "warden_w0", "warden_warmaster"])
	runner.expect_near(f.stat("warmaster"), 1.0, 0.001, "Warmaster switch is on")
	mods = {}
	f.value = 40.0
	f.modify_activation(DB.skill("heavy_strike"), mods)
	runner.check(not mods.has("war_rhythm"), "no War Rhythm below 50 Focus")
	f.value = 60.0
	f.modify_activation(DB.skill("heavy_strike"), mods)
	runner.check(mods.get("war_rhythm", false), "War Rhythm at 60 Focus")
	runner.expect_near(float(mods.get("damage_more", 0.0)), CombatFocus.RHYTHM_MORE, 0.001, "25% more")
	# Shattering Blow pays up to 40 first: 70 → 30 left, but it was used at 70
	mods = {"resource_ratio": 1.0}
	f.value = 30.0
	f.modify_activation(DB.skill("shattering_blow"), mods)
	runner.check(mods.get("war_rhythm", false), "War Rhythm reads Focus before the spend")
	# melee hit gain: 5 + 3, scaled by Warmaster's +10% focus gain and the class node's +15%
	f.value = 0.0
	var h := HitData.new()
	h.source = p.combatant
	h.damage = {"physical": 5.0}
	h.is_attack = true
	h.tags = PackedStringArray(["attack", "melee"])
	h.can_be_evaded = false
	DamageService.apply_hit(h, e.combatant)
	runner.expect_near(f.value, 8.0 * (1.0 + p.combatant.stats.get_stat("focus_gain_inc") / 100.0), 0.01,
		"melee hit grants 8 Focus (before gain scaling)")
	# Counter readies the shout
	p.runner.cooldowns["challenging_shout"] = 6.0
	f.counter_window = 2.0
	mods = {}
	f.modify_activation(DB.skill("heavy_strike"), mods)
	runner.check(mods.get("counter", false), "the attack is a Counter")
	runner.check(p.runner.cooldown_left("challenging_shout") <= 0.0, "the Counter readied Challenging Shout")
	runner.check(f.shout_resets == 1, "one shout reset counted")
	await _cleanup()


## Earthbreaker: Ground Breaker's first hit sends an aftershock half a second later that strikes the area again
## and leaves Brittle.
func test_earthbreaker_aftershock() -> void:
	var p := _arena()
	var e := _enemy(Vector3(0, 0, 2.0))
	var e2 := _enemy(Vector3(1.2, 0, 2.6))
	await _frames(3)
	var f: CombatFocus = p.class_resource
	_alloc(["warden_c0", "warden_e0", "warden_earthbreaker"])
	runner.check(f.stat("earthbreaker") > 0.0, "Earthbreaker switch is on")
	p.combatant.restore_mana(100.0)
	var ut: float = p.runner.activate(BREAKER, e.global_position)
	runner.check(ut > 0.0, "Ground Breaker used")
	await runner.get_tree().create_timer(ut + 0.1).timeout
	var life_after_slam := e2.combatant.life
	e.combatant.remove_status("brittle")
	e2.combatant.remove_status("brittle")
	await runner.get_tree().create_timer(CombatFocus.AFTERSHOCK_DELAY + 0.2).timeout
	runner.check(f.aftershocks == 1, "one aftershock (%d)" % f.aftershocks)
	runner.check(f.aftershock_damage > 0.0, "the aftershock dealt damage")
	runner.check(e2.combatant.life < life_after_slam, "the aftershock struck the second enemy too")
	runner.check(e.combatant.has_status("brittle") and e2.combatant.has_status("brittle"), "aftershock leaves Brittle")
	# a plain strike arms nothing
	p.runner.cooldowns.clear()
	ut = p.runner.activate(STRIKE, e.global_position)
	await runner.get_tree().create_timer(ut + CombatFocus.AFTERSHOCK_DELAY + 0.3).timeout
	runner.check(f.aftershocks == 1, "Heavy Strike sends no aftershock")
	await _cleanup()


func test_keystones_per_type_more_and_healing() -> void:
	GameState.new_character("sorcerer", "Keys")
	var cold := DB.skill("frost_prison") if DB.skill("frost_prison") != null else DB.skill("rime_shards")
	var fire := DB.skill(FIRE_SPELL)
	var p := _arena("sorcerer")
	await _frames(2)
	var before_c: Vector2 = DamageService.skill_damage_range(p.combatant, cold, {}).get("cold", Vector2.ZERO)
	var before_f: Vector2 = DamageService.skill_damage_range(p.combatant, fire, {}).get("fire", Vector2.ZERO)
	_alloc(["ks_cold_perfection"])
	runner.expect_near(GameState.stats.more("damage_cold"), 1.3, 0.001, "30% more cold")
	runner.expect_near(GameState.stats.more("damage_fire"), 0.7, 0.001, "30% less fire")
	var after_c: Vector2 = DamageService.skill_damage_range(p.combatant, cold, {}).get("cold", Vector2.ZERO)
	var after_f: Vector2 = DamageService.skill_damage_range(p.combatant, fire, {}).get("fire", Vector2.ZERO)
	runner.check(before_c.y > 0.0 and before_f.y > 0.0, "both skills deal their element")
	runner.expect_near(after_c.y / before_c.y, 1.3, 0.01, "cold hits 30% harder")
	runner.expect_near(after_f.y / before_f.y, 0.7, 0.01, "fire hits 30% softer")
	GameState.allocated.erase("ks_cold_perfection")
	_alloc(["ks_lord_of_shadows"])
	runner.expect_near(GameState.stats.more("damage_chaos"), 1.35, 0.001, "Lord of Shadows: 35% more chaos")
	runner.expect_near(GameState.stats.more("damage_fire"), 0.6, 0.001, "Lord of Shadows: 40% less fire")
	GameState.allocated.erase("ks_lord_of_shadows")
	# Undying Pact: regen 2.5% of life per second, half healing from everything else
	_alloc(["ks_undying_pact"])
	var c := p.combatant
	runner.expect_near(c.healing_mult(), 0.5, 0.001, "50% less healing")
	c.life = c.max_life() * 0.5
	var l0 := c.life
	c.heal(20.0)
	runner.expect_near(c.life - l0, 10.0, 0.01, "a 20 heal restores 10")
	var rate := c.life_regen_rate()
	runner.check(rate >= c.max_life() * 0.025 - 0.01, "regen is at least 2.5%% of life per second (%.2f)" % rate)
	var l1 := c.life
	c.heal(4.0, true)
	runner.expect_near(c.life - l1, 4.0, 0.01, "regeneration is not reduced")
	GameState.allocated.erase("ks_undying_pact")
	GameState.rebuild_stats()
	runner.expect_near(c.healing_mult(), 1.0, 0.001, "healing back to normal after refund")
	await _cleanup()


## The ring notables' hooks: reaction damage, burn duration, fire spell area and cost, elemental mana leech.
func test_ring_notable_hooks() -> void:
	var p := _arena("sorcerer")
	var e := _enemy(Vector3(0, 0, 3.0))
	await _frames(2)
	var c := p.combatant
	var fire := DB.skill(FIRE_SPELL)
	var cost0: float = p.runner.cost_of(fire, {})
	var area0 := SkillExecutor.area_mult(fire, {}, c)
	c.stats.set_source("fp07", {"fire_spell_area": 25.0, "fire_spell_cost": 20.0, "burn_duration": 40.0,
		"elemental_mana_leech": 10.0, "reaction_damage": 50.0})
	runner.expect_near(p.runner.cost_of(fire, {}), cost0 * 1.2, 0.01, "Volcanic Heart: fire spells cost 20% more")
	runner.expect_near(SkillExecutor.area_mult(fire, {}, c), sqrt(area0 * area0 + 0.25), 0.001,
		"Volcanic Heart: fire spell area +25%")
	var cold := DB.skill("frost_prison") if DB.skill("frost_prison") != null else DB.skill("rime_shards")
	runner.expect_near(SkillExecutor.area_mult(cold, {}, c), area0, 0.001, "other spells keep their area")
	# burn duration
	e.combatant.apply_status("burn", 1.0, 4.0, c)
	runner.check(e.combatant.status.remaining("burn") > 5.5, "Glowing Soul: burn lasts 40% longer")
	e.combatant.apply_status("chill", -1.0, 2.0, c)
	runner.check(e.combatant.status.remaining("chill") < 2.2, "other statuses keep their duration")
	# elemental mana leech
	c.mana = 0.0
	var h := HitData.new()
	h.source = c
	h.damage = {"fire": 50.0, "physical": 50.0}
	h.can_be_evaded = false
	var dealt := DamageService.apply_hit(h, e.combatant)
	runner.check(dealt > 0.0 and c.mana > 0.0, "Arcane Circulation: elemental damage restores mana")
	runner.check(c.mana <= dealt * 0.1 + 0.01, "only the elemental share leeches")
	# reaction damage
	var r: ReactionData = null
	for rr in ReactionManager.reactions_for("hit"):
		if (rr as ReactionData).flat_damage > 0.0 or (rr as ReactionData).damage_mult > 0.0:
			r = rr
			break
	if r == null:
		for id in ["steam_burst", "overload", "shatter"]:
			r = DB.reaction(id) if DB.has_method("reaction") else null
			if r != null:
				break
	runner.check(r != null, "a damaging reaction exists")
	if r != null:
		e.combatant.reset_full()
		var lb := e.combatant.life
		c.stats.set_source("fp07", {"reaction_damage": 0.0})
		ReactionManager.deliver(r, c, e.combatant, 20.0)
		var plain := lb - e.combatant.life
		e.combatant.reset_full()
		c.stats.set_source("fp07", {"reaction_damage": 50.0})
		ReactionManager.deliver(r, c, e.combatant, 20.0)
		var strong := e.combatant.life
		runner.check(plain > 0.0, "the reaction dealt damage")
		runner.expect_near((lb - strong) / plain, 1.5, 0.05, "Elemental Dominance: reactions 50% stronger")
	c.stats.remove_source("fp07")
	await _cleanup()


func test_respec_all_refunds_everything() -> void:
	GameState.new_character("warden", "Respec")
	GameState.passive_points = 5
	for id in ["warden_c0", "warden_c1", "warden_w0", "warden_warmaster"]:
		runner.check(GameState.allocate_passive(id), "allocate %s" % id)
	runner.check(GameState.passive_points == 1, "four points spent")
	runner.check(GameState.stats.get_stat("warmaster") > 0.0, "Warmaster active")
	runner.check(GameState.respec_all() == 4, "four points refunded")
	runner.check(GameState.passive_points == 5 and GameState.allocated == ["start_warden"], "back to the start")
	runner.check(GameState.stats.get_stat("warmaster") == 0.0, "Warmaster gone")
	runner.check(GameState.respec_all() == 0, "nothing more to refund")
	runner.check(GameState.allocate_passive("warden_c0") and GameState.allocate_passive("warden_e0"),
		"a fresh path after the respec")
	# the UI button arms first, confirms second
	var ui := PassiveTreeUI.new()
	runner.add_child(ui)
	ui.press_reset()
	runner.check(GameState.allocated.size() == 3, "first press only arms")
	ui.press_reset()
	runner.check(GameState.allocated == ["start_warden"], "second press resets")
	ui.queue_free()


## §28: the large tree stays fast – a full can_allocate sweep over every node, as a passive screen redraw does,
## and reachability from every class start.
func test_tree_performance() -> void:
	GameState.new_character("warden", "Perf")
	var t := DB.passive_tree
	var t0 := Time.get_ticks_usec()
	for i in 20:
		for n in t.nodes:
			GameState.can_allocate(n["id"])
	var sweep := (Time.get_ticks_usec() - t0) / 20.0 / 1000.0
	t0 = Time.get_ticks_usec()
	for cid in DB.classes:
		t.reachable_from(t.start_for_class(cid))
	var reach := (Time.get_ticks_usec() - t0) / 1000.0
	runner.check(sweep < 8.0, "one redraw's can_allocate sweep takes %.2f ms (< 8)" % sweep)
	runner.check(reach < 50.0, "reachability from all starts %.1f ms (< 50)" % reach)
	print("  tree perf: sweep %.2f ms, reachability %.1f ms, %d nodes" % [sweep, reach, t.nodes.size()])
