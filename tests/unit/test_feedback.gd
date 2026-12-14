extends RefCounted
## Day 16: feedback cues, VFX pooling and quality tiers, sound voice limits, music states.

var runner

const DAMAGE_TYPES := ["physical", "fire", "cold", "lightning", "chaos"]


func test_cue_data_is_complete() -> void:
	runner.check(Feedback.cues.size() >= 20, "cues loaded (%d)" % Feedback.cues.size())
	for id in Feedback.cues:
		var c := Feedback.cues[id] as FeedbackCue
		runner.check(c.vfx in FeedbackCue.VFX_KINDS, "%s: vfx kind %s" % [id, c.vfx])
		runner.check(c.sound == "" or Sfx.has_sound(c.sound), "%s: sound %s exists" % [id, c.sound])
		runner.check(c.vfx != "none" or c.sound != "", "%s: shows or plays something" % id)
		runner.check(c.min_quality >= 0 and c.min_quality <= 2, "%s: quality tier" % id)
	for d in DAMAGE_TYPES:
		runner.check(Feedback.has_cue("impact_" + d), "impact cue for %s" % d)
	for r in ["rare", "epic", "legendary", "mythic"]:
		runner.check(Feedback.has_cue("loot_" + r), "loot cue for %s" % r)
	for id in ["hit_taken", "crit", "status_generic", "kill", "kill_elite", "boss_defeated", "dodge", "level_up", "reaction"]:
		runner.check(Feedback.has_cue(id), "core action cue %s" % id)
	for id in Feedback.cues:
		if str(id).begins_with("status_") and id != "status_generic":
			runner.check(DB.status_effects.has(str(id).trim_prefix("status_")), "%s names a real status" % id)


func _release_all() -> void:
	for n in runner.get_tree().get_nodes_in_group(Vfx.LIVE_GROUP):
		Vfx._release(n)


func test_vfx_pool_reuse_cap_and_quality() -> void:
	var old_q := Vfx.quality
	_release_all()
	Vfx.reset_stats()
	Vfx.set_quality(2)
	Vfx.flash(runner, Vector3.ZERO, 1.0, Color.WHITE)
	runner.check(Vfx.live(runner) == 1, "one live effect")
	_release_all()
	runner.check(Vfx.live(runner) == 0 and Vfx.pooled() >= 1, "released into the pool")
	Vfx.flash(runner, Vector3.ZERO, 1.0, Color.RED)
	runner.check(Vfx.reused >= 1, "second flash reuses the pooled node")
	_release_all()
	Vfx.set_quality(0)
	for i in 50:
		Vfx.ring(runner, Vector3.ZERO, 1.0, Color.WHITE)
	runner.check(Vfx.live(runner) == Vfx.MAX_LIVE[0], "live effects capped at %d (got %d)" % [Vfx.MAX_LIVE[0], Vfx.live(runner)])
	runner.check(Vfx.dropped == 50 - Vfx.MAX_LIVE[0], "excess effects dropped and counted (%d)" % Vfx.dropped)
	_release_all()
	runner.check(Vfx.amount(20) == 7 and Vfx.amount(1) == 1, "Low tier scales particle amounts (%d)" % Vfx.amount(20))
	for i in 10:
		Vfx.sparks(runner, Vector3.ZERO, Color.WHITE, 100)
	runner.check(Vfx.live_particles(runner) <= Vfx.MAX_PARTICLES[0], "particle cap on Low (%d)" % Vfx.live_particles(runner))
	_release_all()
	Vfx.set_quality(2)
	runner.check(Vfx.amount(20) == 20, "High tier keeps amounts")
	Vfx.sparks(runner, Vector3.ZERO, Color.WHITE, 30)
	runner.check(Vfx.live_particles(runner) == 30, "particle counter (%d)" % Vfx.live_particles(runner))
	_release_all()
	runner.check(Vfx.pooled() <= Vfx.POOL_KEEP * 6, "pool stays bounded")
	Vfx.set_quality(old_q)


func test_sound_voice_limit() -> void:
	var before := Sfx.limited
	var a: bool = Sfx.play("crit", Vector3.ZERO, -80.0, 0.0, 1)
	var b: bool = Sfx.play("crit", Vector3.ZERO, -80.0, 0.0, 1)
	runner.check(a, "first voice plays")
	if Sfx.voices("crit") >= 1:
		runner.check(not b and Sfx.limited == before + 1, "second voice refused by the limit")
	runner.check(not Sfx.play("no_such_sound"), "unknown sound refused")


func _dummy_target(team: String) -> Combatant:
	var body := Node3D.new()
	runner.add_child(body)
	var c := Combatant.new()
	c.team = team
	body.add_child(c)
	return c


func test_feedback_reacts_to_events() -> void:
	Feedback.reset_stats()
	var enemy := _dummy_target("enemy")
	var hit := HitData.new()
	hit.damage = {"fire": 10.0}
	Feedback._on_hit({"target": enemy, "hit": hit})
	runner.check(int(Feedback.counts.get("impact_fire", 0)) == 1, "fire hit → impact_fire")
	Feedback._on_hit({"target": enemy, "hit": hit})
	runner.check(int(Feedback.counts.get("impact_fire", 0)) == 1 and Feedback.throttled >= 1, "AoE spam throttled by the cue cooldown")
	Feedback._on_crit({"target": enemy})
	Feedback._on_status({"target": enemy, "status": "freeze"})
	Feedback._on_status({"target": enemy, "status": "bleed"})
	Feedback._on_killed({"target": enemy})
	var player := _dummy_target("player")
	Feedback._on_hit({"target": player, "hit": hit})
	for id in ["crit", "status_freeze", "status_generic", "kill", "hit_taken"]:
		runner.check(int(Feedback.counts.get(id, 0)) == 1, "%s played" % id)
	runner.check(not Feedback.play("no_such_cue", Vector3.ZERO), "unknown cue refused")
	enemy.get_parent().queue_free()
	player.get_parent().queue_free()
	_release_all()


## VS acceptance: each Ashmark area has its own ambience bed, and every bed synthesises to a loop
## that is audible, not clipped, and seamless (its ends meet).
func test_ashmark_ambience_beds() -> void:
	var beds: Array = []
	for a in ["hub", "fields", "mines", "ramparts", "keep"]:
		Music.enter_area(a)
		beds.append(Music.ambience)
	var unique := {}
	for b in beds:
		unique[b] = true
	runner.check(unique.size() == 5, "five Ashmark areas, five ambience beds %s" % [beds])
	for b in unique:
		var w: AudioStreamWAV = Music._make("amb_" + b)
		var peak := 0
		var sum := 0.0
		var n := w.data.size() / 2
		for i in range(0, n, 7):
			var v := absi(w.data.decode_s16(i * 2))
			peak = maxi(peak, v)
			sum += v
		var mean := sum / float(n / 7)
		runner.check(peak > 1500 and peak < 24000, "%s: peak %d is audible and below the clip limit" % [b, peak])
		runner.check(mean > 150.0, "%s: not near-silent (mean %.0f)" % [b, mean])
		runner.check(w.loop_mode == AudioStreamWAV.LOOP_FORWARD and w.loop_end == n, "%s loops over the whole buffer" % b)


func test_music_states() -> void:
	var player := _dummy_target("player")
	var enemy := _dummy_target("enemy")
	Music.enter_area("forest")
	runner.check(Music.state == "explore" and Music.ambience == "wind", "forest: explore + wind")
	Music._on_hit({"source": enemy, "target": player})
	Music._update_state()
	runner.check(Music.state == "combat", "a hit on the player starts combat music")
	Music._combat_timer = 0.0
	Music._update_state()
	runner.check(Music.state == "explore", "combat music ends after the hold time")
	Music._set_boss(true)
	runner.check(Music.state == "boss", "boss engaged → boss music")
	Music._set_boss(false)
	runner.check(Music.state == "explore", "boss defeated → explore")
	Music.enter_area("hub")
	Music._on_hit({"source": player, "target": enemy})
	Music._update_state()
	runner.check(Music.state == "explore" and Music.ambience == "embers", "hub stays calm")
	var w: AudioStreamWAV = Music._make("music_combat")
	runner.check(w.loop_mode == AudioStreamWAV.LOOP_FORWARD and w.data.size() == int(Music.RATE * Music.LOOP_SECONDS) * 2,
		"music loops are seamless 8 s loops")
	player.get_parent().queue_free()
	enemy.get_parent().queue_free()


func test_music_loop_synthesis_cost() -> void:
	# Loops are synthesised once per id on first use (cached); keep each under a frame-hitch budget.
	for id in ["music_explore", "music_combat", "music_boss", "amb_wind", "amb_embers", "amb_crypt"]:
		var t := Time.get_ticks_usec()
		var w: AudioStreamWAV = Music._make(id)
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		print("  loop %s: %.0f ms" % [id, ms])
		runner.check(w.loop_end == int(Music.RATE * Music.LOOP_SECONDS), id + ": full loop length")
		runner.check(ms < 1500.0, "%s synthesised in %.0f ms" % [id, ms])
