extends RefCounted
## StatusController + StatusEffectData rules and the CombatEvents dispatcher.

var runner


func _dummy() -> Combatant:
	var c := Combatant.new()
	c.stats.set_source("base", {"life": 1000.0})
	runner.add_child(c)
	c.reset_full()
	return c


func test_stacking_rule_stacks_grows_and_caps() -> void:
	var c := _dummy()
	var sd: StatusEffectData = DB.status("mark_blood").duplicate()
	sd.stack_rule = "stacks"
	sd.max_stacks = 3
	DB.status_effects["test_stacks"] = sd
	for i in 5:
		c.apply_status("test_stacks", 1.0, 2.0)
	runner.check(c.status_stacks("test_stacks") == 3, "stacks capped at 3 (got %d)" % c.status_stacks("test_stacks"))
	DB.status_effects.erase("test_stacks")
	c.status.clear()
	c.queue_free()


func test_defaults_and_magnitudes() -> void:
	var c := _dummy()
	runner.check(c.apply_status("chill"), "chill applies with defaults")
	runner.expect_near(c.slow_factor(), 0.7, 0.001)
	runner.check(c.apply_status("brittle"), "brittle applies")
	runner.expect_near(c.damage_taken_mult("physical"), 1.15, 0.001)
	runner.expect_near(c.damage_taken_mult("fire"), 1.0, 0.001)
	c.apply_status("shock")
	runner.expect_near(c.damage_taken_mult("physical"), 1.35, 0.001)
	var echo := Log.echo
	Log.echo = false
	runner.check(not c.apply_status("not_a_status"), "unknown status is rejected")
	Log.echo = echo
	c.queue_free()


func test_marks_have_no_side_effects_and_expire() -> void:
	var c := _dummy()
	c.apply_status("mark_blood", -1.0, 0.3)
	runner.check(c.has_status("mark_blood"), "mark applied")
	runner.expect_near(c.slow_factor(), 1.0, 0.001)
	runner.expect_near(c.damage_taken_mult(), 1.0, 0.001)
	runner.check(not c.is_disabled(), "mark does not disable")
	# VS-02: the Shadowblade's Shadow Mark is the one mark with an effect: +10 % damage taken
	c.apply_status("mark_shadow", -1.0, 0.3)
	runner.expect_near(c.damage_taken_mult(), 1.1, 0.001, "Shadow Mark: 10 % increased damage taken")
	runner.expect_near(c.slow_factor(), 1.0, 0.001)
	for i in 5:
		c.tick(0.1)
	runner.check(not c.has_status("mark_blood") and not c.has_status("mark_shadow"), "marks expired")
	runner.expect_near(c.life, 1000.0, 0.001)
	c.queue_free()


func test_remove_status() -> void:
	var c := _dummy()
	c.apply_status("wet")
	c.remove_status("wet")
	runner.check(not c.has_status("wet"), "wet removed")
	c.queue_free()


func test_skill_hit_applies_data_status() -> void:
	var src := _dummy()
	var tgt := _dummy()
	var hit := HitData.new()
	hit.source = src
	hit.damage = {"physical": 1.0}
	hit.can_be_evaded = false
	hit.status_effect = "mark_soul"
	hit.status_chance = 100.0
	tgt.take_hit(hit)
	runner.check(tgt.has_status("mark_soul"), "hit applied a data-defined mark")
	src.queue_free()
	tgt.queue_free()


func test_events_emitted_for_status_and_hits() -> void:
	var got: Array = []
	var cb := func(ctx: Dictionary): got.append(ctx["event"])
	CombatEvents.subscribe("status_applied", cb)
	CombatEvents.subscribe("status_expired", cb)
	CombatEvents.subscribe("hit", cb)
	var c := _dummy()
	c.apply_status("wet", -1.0, 0.1)
	c.tick(0.2)
	var hit := HitData.new()
	hit.damage = {"fire": 5.0}
	hit.can_be_evaded = false
	c.take_hit(hit)
	CombatEvents.unsubscribe("status_applied", cb)
	CombatEvents.unsubscribe("status_expired", cb)
	CombatEvents.unsubscribe("hit", cb)
	runner.check(got.has("status_applied"), "status_applied emitted")
	runner.check(got.has("status_expired"), "status_expired emitted")
	runner.check(got.has("hit"), "hit emitted")
	c.queue_free()


func test_event_priority_order() -> void:
	var order: Array = []
	var low := func(_ctx): order.append("low")
	var high := func(_ctx): order.append("high")
	CombatEvents.subscribe("area_entered", low, 0)
	CombatEvents.subscribe("area_entered", high, 10)
	CombatEvents.emit_event("area_entered", {"area_id": "test"})
	CombatEvents.unsubscribe("area_entered", low)
	CombatEvents.unsubscribe("area_entered", high)
	runner.check(order == ["high", "low"], "higher priority runs first (%s)" % str(order))


func test_event_recursion_guard() -> void:
	var calls := [0]
	var loop_cb: Callable
	loop_cb = func(_ctx):
		calls[0] += 1
		CombatEvents.emit_event("elemental_reaction", {})
	CombatEvents.subscribe("elemental_reaction", loop_cb)
	var dropped_before := CombatEvents.dropped
	var echo := Log.echo
	Log.echo = false
	CombatEvents.emit_event("elemental_reaction", {})
	Log.echo = echo
	CombatEvents.unsubscribe("elemental_reaction", loop_cb)
	runner.check(calls[0] == CombatEvents.MAX_DEPTH, "self-triggering listener stopped at depth %d (calls %d)" %
		[CombatEvents.MAX_DEPTH, calls[0]])
	runner.check(CombatEvents.dropped == dropped_before + 1, "one dispatch dropped")
	runner.check(CombatEvents.depth == 0, "depth unwound")
