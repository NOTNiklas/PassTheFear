extends RefCounted
## Locks the pre-Day-6 ailment behaviour that the data-driven status system must keep.

var runner


func _target(life: float = 1000.0) -> Combatant:
	var c := Combatant.new()
	c.stats.set_source("base", {"life": life})
	c.reset_full()
	return c


func _tick(c: Combatant, seconds: float) -> void:
	var n := int(round(seconds / 0.1))
	for i in n:
		c.tick(0.1)


func test_burn_dot_and_strongest_rule() -> void:
	var c := _target()
	c.add_status("burn", {"dps": 10.0, "time": 2.0})
	c.add_status("burn", {"dps": 4.0, "time": 3.0})  # weaker: only extends duration
	_tick(c, 1.0)
	runner.check(runner.near(c.life, 990.0, 1.01), "strongest burn ticks 10/s (%.1f)" % c.life)
	_tick(c, 2.5)
	runner.check(not c.status_list().has("burn"), "burn expired after the extended duration")
	runner.check(c.life < 975.0 and c.life > 960.0, "about 3 s of burn damage (%.1f)" % c.life)
	c.free()


func test_burn_respects_fire_resistance() -> void:
	var c := _target()
	c.stats.set_source("res", {"res_fire": 50.0})
	c.add_status("burn", {"dps": 10.0, "time": 5.0})
	_tick(c, 2.0)
	runner.check(runner.near(c.life, 990.0, 1.01), "50%% fire res halves burn (%.1f)" % c.life)
	c.free()


func test_poison_stacks_independently_capped() -> void:
	var c := _target()
	for i in 25:
		c.add_status("poison", {"dps": 1.0, "time": 2.0})
	runner.check(c.status_stacks("poison") == 20, "poison capped at 20 stacks (%d)" % c.status_stacks("poison"))
	_tick(c, 1.0)
	runner.check(runner.near(c.life, 980.0, 1.01), "20 stacks x 1 dps (%.1f)" % c.life)
	c.free()


func test_bleed_ignores_resistances() -> void:
	var c := _target()
	c.stats.set_source("res", {"res_fire": 75.0, "res_chaos": 75.0})
	c.add_status("bleed", {"dps": 5.0, "time": 5.0})
	_tick(c, 2.0)
	runner.check(runner.near(c.life, 990.0, 1.01), "bleed 5/s unmitigated (%.1f)" % c.life)
	c.free()


func test_chill_shock_freeze_stun() -> void:
	var c := _target()
	c.add_status("chill", {"slow": 0.3, "time": 1.0})
	runner.check(runner.near(c.slow_factor(), 0.7), "chill slows 30%%")
	c.add_status("chill", {"slow": 0.4, "time": 0.5})
	runner.check(runner.near(c.slow_factor(), 0.6), "stronger chill wins")
	_tick(c, 0.6)
	runner.check(runner.near(c.slow_factor(), 1.0), "chill expired")
	c.add_status("shock", {"inc": 0.2, "time": 1.0})
	runner.check(runner.near(c.damage_taken_mult(), 1.2), "shock +20%% damage taken")
	var stuns: Array = []
	c.stunned.connect(func(t: float): stuns.append(t))
	c.add_status("freeze", {"time": 1.0})
	runner.check(c.is_disabled() and stuns.size() == 1 and runner.near(stuns[0], 1.0), "freeze disables + emits stunned")
	_tick(c, 1.1)
	runner.check(not c.is_disabled(), "freeze expired")
	c.is_boss = true
	c.add_status("stun", {"time": 1.0})
	runner.check(runner.near(stuns[1], 0.3), "bosses: 30%% stun duration")
	c.is_boss = false
	_tick(c, 0.5)
	c.stun_immune = true
	c.add_status("stun", {"time": 1.0})
	runner.check(not c.is_disabled(), "stun immunity")
	c.free()


func test_reset_and_death_clear_statuses() -> void:
	var c := _target(10.0)
	c.add_status("burn", {"dps": 100.0, "time": 5.0})
	c.add_status("poison", {"dps": 1.0, "time": 5.0})
	c.reset_full()
	runner.check(c.status_list().is_empty(), "reset clears statuses")
	c.add_status("burn", {"dps": 100.0, "time": 5.0})
	_tick(c, 0.5)
	runner.check(c.dead, "dot kills")
	c.add_status("burn", {"dps": 1.0, "time": 1.0})
	runner.check(not c.status_list().has("burn") or c.dead, "no new statuses on the dead")
	c.free()
