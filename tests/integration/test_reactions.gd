extends RefCounted
## Elemental reaction engine: data, matching, priorities, cooldown, chain/loop protection and the
## three acceptance reactions through the real hit pipeline.

var runner


func _dummy(life := 1000.0) -> Combatant:
	var c := Combatant.new()
	c.stats.set_source("base", {"life": life})
	runner.add_child(c)
	c.reset_full()
	return c


func _hit(src: Combatant, tgt: Combatant, dtype: String, amount: float) -> float:
	var h := HitData.new()
	h.source = src
	h.damage = {dtype: amount}
	h.can_be_evaded = false
	return tgt.take_hit(h)


func _fired(id: String) -> int:
	return int(ReactionManager.fired.get(id, 0))


func test_reaction_data_loaded() -> void:
	for id in ["toxic_burn", "shatter", "electrified_ground", "steam_burst", "overload"]:
		runner.check(DB.reactions.has(id), "reaction %s loaded" % id)
	runner.check(ReactionManager.reactions_for("hit").size() >= 3, "hit reactions registered")
	runner.check(ReactionManager.reactions_for("status_applied").size() >= 2, "status reactions registered")


func test_toxic_burn_fire_plus_poison() -> void:
	ReactionManager.reset_state()
	var src := _dummy()
	var tgt := _dummy()
	tgt.apply_status("burn", 10.0, 4.0, src)
	runner.check(_fired("toxic_burn") == 0, "burn alone does not react")
	var life_before := tgt.life
	tgt.apply_status("poison", 6.0, 3.0, src)
	runner.check(_fired("toxic_burn") == 1, "burn + poison → toxic burn")
	# chaos damage = 1.5 × (10 + 6) + 4 flat (level 1) = 28
	runner.expect_near(life_before - tgt.life, 28.0, 0.5)
	runner.check(tgt.status_stacks("poison") == 2, "toxic burn added a poison instance")
	src.queue_free()
	tgt.queue_free()


func test_ice_shatter_consumes_freeze() -> void:
	ReactionManager.reset_state()
	var src := _dummy()
	var tgt := _dummy()
	tgt.apply_status("freeze", -1.0, 2.0, src)
	var before := tgt.life
	var dealt := _hit(src, tgt, "physical", 50.0)
	runner.check(_fired("shatter") == 1, "physical hit on frozen target → shatter")
	runner.check(not tgt.has_status("freeze"), "shatter consumed freeze")
	runner.check(tgt.has_status("brittle"), "shatter left the target brittle")
	# shatter burst = 0.6 × dealt + 6
	runner.expect_near(before - tgt.life, dealt + 0.6 * dealt + 6.0, 1.0)
	_hit(src, tgt, "physical", 50.0)
	runner.check(_fired("shatter") == 1, "no second shatter without a new freeze")
	src.queue_free()
	tgt.queue_free()


func test_electric_field_water_plus_lightning() -> void:
	ReactionManager.reset_state()
	var src := _dummy()
	var tgt := _dummy()
	tgt.apply_status("wet", -1.0, 6.0, src)
	_hit(src, tgt, "lightning", 40.0)
	runner.check(_fired("electrified_ground") == 1, "lightning on wet target → electrified ground")
	runner.check(not tgt.has_status("wet"), "electrified ground consumed wet")
	var zone := ReactionManager.last_zone
	runner.check(zone != null, "zone created")
	var before := tgt.life
	var alive := true
	var steps := 0
	while alive and steps < 100:
		alive = zone.step(0.1)
		steps += 1
	runner.check(not alive, "zone expired")
	runner.check(zone.ticks == 8, "4 s zone at 0.5 s ticks → 8 ticks (got %d)" % zone.ticks)
	runner.check(before - tgt.life > 0.0, "zone dealt damage")
	runner.check(tgt.has_status("shock"), "zone shocked the target")
	src.queue_free()
	tgt.queue_free()


func test_steam_and_overload() -> void:
	ReactionManager.reset_state()
	var src := _dummy()
	var tgt := _dummy()
	tgt.apply_status("wet")
	_hit(src, tgt, "fire", 20.0)
	runner.check(_fired("steam_burst") == 1, "fire on wet target → steam burst")
	runner.check(not tgt.has_status("wet"), "steam consumed wet")
	tgt.apply_status("burn", 5.0, 4.0, src)
	tgt.apply_status("shock", 0.2, 4.0, src)
	runner.check(_fired("overload") == 1, "shock + burn → overload")
	runner.check(not tgt.has_status("shock"), "overload consumed shock")
	src.queue_free()
	tgt.queue_free()


func test_priority_picks_one_reaction() -> void:
	ReactionManager.reset_state()
	var low := ReactionData.new()
	low.reaction_id = "test_low"
	low.trigger = "hit"
	low.trigger_damage_types = PackedStringArray(["cold"])
	low.required_statuses = PackedStringArray(["mark_soul"])
	low.priority = 1
	var high: ReactionData = low.duplicate()
	high.reaction_id = "test_high"
	high.priority = 99
	ReactionManager.register(low)
	ReactionManager.register(high)
	var src := _dummy()
	var tgt := _dummy()
	tgt.apply_status("mark_soul")
	_hit(src, tgt, "cold", 5.0)
	ReactionManager.unregister("test_low")
	ReactionManager.unregister("test_high")
	runner.check(_fired("test_high") == 1 and _fired("test_low") == 0, "only the higher priority reaction fired")
	src.queue_free()
	tgt.queue_free()


func test_cooldown_blocks_repeat() -> void:
	ReactionManager.reset_state()
	var src := _dummy()
	var tgt := _dummy()
	tgt.apply_status("burn", 10.0, 4.0, src)
	tgt.apply_status("poison", 1.0, 3.0, src)
	tgt.apply_status("poison", 1.0, 3.0, src)
	runner.check(_fired("toxic_burn") == 1, "second trigger within cooldown is blocked")
	runner.check(ReactionManager.blocked_by_cooldown >= 1, "cooldown block counted")
	src.queue_free()
	tgt.queue_free()


func test_cyclic_reactions_terminate() -> void:
	ReactionManager.reset_state()
	CombatEvents.reset_stats()
	# A: wet applied → apply mark_blood; B: mark_blood applied → apply wet. No cooldown.
	var a := ReactionData.new()
	a.reaction_id = "test_cycle_a"
	a.trigger = "status_applied"
	a.trigger_statuses = PackedStringArray(["wet"])
	a.required_statuses = PackedStringArray(["wet"])
	a.apply_status = "mark_blood"
	a.cooldown = 0.0
	a.max_chain_depth = 99
	var b: ReactionData = a.duplicate()
	b.reaction_id = "test_cycle_b"
	b.trigger_statuses = PackedStringArray(["mark_blood"])
	b.required_statuses = PackedStringArray(["mark_blood"])
	b.apply_status = "wet"
	ReactionManager.register(a)
	ReactionManager.register(b)
	var tgt := _dummy()
	var echo := Log.echo
	Log.echo = false
	tgt.apply_status("wet")
	Log.echo = echo
	ReactionManager.unregister("test_cycle_a")
	ReactionManager.unregister("test_cycle_b")
	var total := _fired("test_cycle_a") + _fired("test_cycle_b")
	runner.check(total > 0 and total <= CombatEvents.MAX_DEPTH, "cycle stopped after %d reactions" % total)
	runner.check(CombatEvents.dropped >= 1, "event depth guard dropped the runaway chain")
	runner.check(CombatEvents.depth == 0, "event depth unwound")
	tgt.queue_free()


func test_chain_depth_limit() -> void:
	ReactionManager.reset_state()
	var r: ReactionData = DB.reaction("shatter").duplicate()
	r.reaction_id = "test_shallow"
	r.priority = 99  # evaluated before the real shatter
	r.max_chain_depth = 0
	ReactionManager.register(r)
	var src := _dummy()
	var tgt := _dummy()
	tgt.apply_status("freeze", -1.0, 2.0)
	_hit(src, tgt, "physical", 10.0)
	ReactionManager.unregister("test_shallow")
	runner.check(_fired("test_shallow") == 0 and _fired("shatter") == 1, "too-deep reaction skipped, next match fired")
	runner.check(ReactionManager.blocked_by_depth >= 1, "depth block counted")
	src.queue_free()
	tgt.queue_free()
