extends Node
## Feedback (Day 16): turns gameplay events into audiovisual cues (data/feedback/*.tres).
##
## Listens to CombatEvents (hit, critical_hit, status_applied, enemy_killed, elemental_reaction,
## boss_defeated) and is called directly for actions without an event (dodge, loot drop). Each
## cue names a Vfx shape and an Sfx sound; cooldowns and voice limits stop AoE spam. Skills, bosses
## and reactions keep drawing their own shapes (SkillExecutor, Boss, ReactionManager); this layer
## adds the impact, crit, status, kill, dodge and loot feedback that was missing (Day 16 audit,
## documentation/gameplay/VFX_AND_AUDIO.md).

const DIR := "res://data/feedback"

var cues: Dictionary = {}   # cue_id -> FeedbackCue
var counts: Dictionary = {}  # cue_id -> plays (tests, smoke)
var throttled := 0
var _last: Dictionary = {}   # cue_id -> time (s) of the last play
var _clock := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()
	CombatEvents.subscribe("hit", _on_hit, -10)
	CombatEvents.subscribe("critical_hit", _on_crit, -10)
	CombatEvents.subscribe("status_applied", _on_status, -10)
	CombatEvents.subscribe("enemy_killed", _on_killed, -10)
	CombatEvents.subscribe("elemental_reaction", _on_reaction, -10)
	CombatEvents.subscribe("boss_defeated", _on_boss_defeated, -10)
	# VS-04: controller rumble for what the player feels (InputDevice.rumble does nothing without a pad)
	EventBus.boss_phase_changed.connect(func(_p: int): InputDevice.rumble(0.4, 0.7, 0.45))
	EventBus.player_died.connect(func(): InputDevice.rumble(0.6, 1.0, 0.7))
	EventBus.level_up.connect(func(_l: int): InputDevice.rumble(0.35, 0.0, 0.25))


func _exit_tree() -> void:
	Vfx.clear_pool()


func _process(delta: float) -> void:
	_clock += delta


func _load() -> void:
	cues.clear()
	var dir := DirAccess.open(DIR)
	if dir == null:
		push_error("Feedback: no %s" % DIR)
		return
	for f in dir.get_files():
		var file := f.trim_suffix(".remap")
		if not file.ends_with(".tres"):
			continue
		var cue := load(DIR.path_join(file)) as FeedbackCue
		if cue != null and cue.cue_id != "":
			cues[cue.cue_id] = cue


func has_cue(id: String) -> bool:
	return cues.has(id)


func reset_stats() -> void:
	counts.clear()
	throttled = 0
	_last.clear()


## Plays cue `id` at `pos`. `dir` orients directional shapes (streak); `tint` replaces the cue
## colour when the cue asks for the source colour. Returns false if unknown or throttled.
func play(id: String, pos: Vector3, dir: Vector3 = Vector3.ZERO, tint: Variant = null) -> bool:
	var cue: FeedbackCue = cues.get(id)
	if cue == null:
		return false
	if cue.cooldown > 0.0 and _last.has(id) and _clock - float(_last[id]) < cue.cooldown:
		throttled += 1
		return false
	_last[id] = _clock
	counts[id] = int(counts.get(id, 0)) + 1
	var col: Color = tint if (cue.use_source_color and tint is Color) else cue.color
	if cue.vfx != "none" and Vfx.quality >= cue.min_quality:
		_draw(cue, pos + Vector3(0, cue.height, 0), dir, col)
	if cue.sound != "":
		Sfx.play(cue.sound, pos, cue.volume_db, cue.pitch_variance, cue.max_voices)
	if cue.shake > 0.0:
		_shake(pos, cue.shake)
	return true


func _draw(cue: FeedbackCue, p: Vector3, dir: Vector3, col: Color) -> void:
	var host := _host()
	if host == null:
		return
	match cue.vfx:
		"flash":
			Vfx.flash(host, p, cue.size, col, cue.lifetime)
		"ring":
			Vfx.ring(host, p, cue.size, col, cue.lifetime)
		"sparks":
			Vfx.sparks(host, p, col, cue.amount, 3.0 + cue.size * 2.0, cue.lifetime)
		"burst":
			Vfx.flash(host, p, cue.size * 0.6, Color(col, col.a * 0.7), cue.lifetime * 0.6)
			Vfx.sparks(host, p, col, cue.amount, 3.0 + cue.size * 2.5, cue.lifetime)
		"shockwave":
			Vfx.ring(host, p, cue.size, col, cue.lifetime, 0.5)
			Vfx.flash(host, p + Vector3(0, 0.5, 0), cue.size * 0.4, Color(col, col.a * 0.6), cue.lifetime * 0.5)
		"pillar":
			Vfx.pillar(host, p, cue.size, col, cue.lifetime)
		"streak":
			var d := dir if dir.length_squared() > 0.0001 else Vector3.FORWARD
			Vfx.streak(host, p, p + d.normalized() * cue.size, col, 0.45, cue.lifetime)


func _host() -> Node:
	var scene := get_tree().current_scene
	return scene if scene != null and scene.is_inside_tree() else null


func _shake(pos: Vector3, amount: float) -> void:
	var rig = get_tree().get_first_node_in_group("camera_rig")
	var player = get_tree().get_first_node_in_group("player")
	if rig == null:
		return
	if player is Node3D and (player as Node3D).global_position.distance_to(pos) > 14.0:
		return
	rig.add_shake(amount)


static func _pos_of(c: Variant) -> Variant:
	if c is Node and is_instance_valid(c):
		var p := (c as Node).get_parent()
		if p is Node3D:
			return (p as Node3D).global_position
	return null


# --------------------------------------------------------------------------- event handlers
func _on_hit(ctx: Dictionary) -> void:
	var target = ctx.get("target")
	var pos = _pos_of(target)
	if pos == null:
		return
	var hit := ctx.get("hit") as HitData
	if (target as Combatant).team == "player":
		play("hit_taken", pos)
		_rumble_hit(target as Combatant, hit)
		return
	var dtype := hit.dominant_type() if hit != null else "physical"
	if not play("impact_" + dtype, pos):
		play("impact_physical", pos)


## VS-04: a hit on the player rumbles by its share of max life: a scratch barely, a quarter of the
## life bar hard. At most one rumble per RUMBLE_GAP so a swarm does not buzz constantly.
const RUMBLE_GAP := 0.12
var _rumble_at := -1.0


func _rumble_hit(c: Combatant, hit: HitData) -> void:
	if hit == null or _clock - _rumble_at < RUMBLE_GAP:
		return
	var share := clampf(hit.total() / maxf(c.max_life(), 1.0), 0.0, 0.5)
	if share < 0.01:
		return
	_rumble_at = _clock
	InputDevice.rumble(clampf(0.2 + share * 2.0, 0.0, 1.0), clampf(share * 3.0, 0.0, 1.0), 0.12 + share * 0.5)


func _on_crit(ctx: Dictionary) -> void:
	var pos = _pos_of(ctx.get("target"))
	if pos != null:
		play("crit", pos)


func _on_status(ctx: Dictionary) -> void:
	var pos = _pos_of(ctx.get("target"))
	if pos == null:
		return
	var sid := str(ctx.get("status", ""))
	var data: Variant = DB.status_effects.get(sid)
	var col: Color = data.color if data != null else Color.WHITE
	if not play("status_" + sid, pos, Vector3.ZERO, col):
		play("status_generic", pos, Vector3.ZERO, col)


func _on_killed(ctx: Dictionary) -> void:
	var target = ctx.get("target")
	var pos = _pos_of(target)
	if pos == null:
		return
	var actor = (target as Node).get_parent()
	if (target as Combatant).is_boss:
		return  # boss_defeated has its own cue
	if actor != null and "rarity" in actor and int(actor.rarity) > 0:
		play("kill_elite", pos)
	else:
		play("kill", pos)


func _on_reaction(ctx: Dictionary) -> void:
	var pos = _pos_of(ctx.get("target"))
	if pos != null:
		play("reaction", pos)


func _on_boss_defeated(ctx: Dictionary) -> void:
	var pos = _pos_of(ctx.get("target"))
	if pos == null:
		var b = ctx.get("boss")
		pos = (b as Node3D).global_position if b is Node3D else null
	if pos != null:
		play("boss_defeated", pos)
	InputDevice.rumble(0.5, 0.9, 0.9)
