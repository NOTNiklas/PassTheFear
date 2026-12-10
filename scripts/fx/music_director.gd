extends Node
## Music and ambience (Day 16). Procedural loops, no audio files: an ambience bed per area on the
## Ambience bus and a music state (explore → combat → boss) on the Music bus, cross-faded.
##
## State rules: any hit involving the player switches to `combat`; 6 s without one falls back to
## `explore`; `boss_engaged` forces `boss` until `boss_defeated` or the area changes. The hub is
## always `explore`. Loops are synthesised lazily on first use and cached; headless runs (tests,
## smoke) skip synthesis but keep the state machine, so it stays testable.

const RATE := 11025
const LOOP_SECONDS := 8.0
const COMBAT_HOLD := 6.0
const FADE := 1.5
const STATES := ["explore", "combat", "boss"]
## Ambience per area id (unknown areas use "wind").
const AMBIENCE := {"hub": "embers", "forest": "wind", "throne": "crypt"}

var state := "explore"
var area := ""
var ambience := ""
var transitions := 0
var synthesize: bool = DisplayServer.get_name() != "headless"
var _combat_timer := 0.0
var _boss := false
var _loops: Dictionary = {}
var _music: Array[AudioStreamPlayer] = []
var _active := 0
var _amb: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 77
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = -80.0
		add_child(p)
		_music.append(p)
	_amb = AudioStreamPlayer.new()
	_amb.bus = "Ambience"
	_amb.volume_db = -14.0
	add_child(_amb)
	CombatEvents.subscribe("hit", _on_hit, -20)
	CombatEvents.subscribe("boss_engaged", func(_c): _set_boss(true), -20)
	CombatEvents.subscribe("boss_defeated", func(_c): _set_boss(false), -20)
	EventBus.area_entered.connect(enter_area)


func _process(delta: float) -> void:
	if _combat_timer > 0.0:
		_combat_timer -= delta
	_update_state()


## Called on area change: picks the ambience bed and resets combat/boss.
func enter_area(area_id: String) -> void:
	area = area_id
	_boss = false
	_combat_timer = 0.0
	var amb: String = AMBIENCE.get(area_id, "wind")
	if amb != ambience:
		ambience = amb
		if synthesize:
			_amb.stream = _loop("amb_" + amb)
			_amb.play()
	_update_state()


func _on_hit(ctx: Dictionary) -> void:
	var src = ctx.get("source")
	var tgt = ctx.get("target")
	var involves_player := (src is Combatant and (src as Combatant).team == "player") \
		or (tgt is Combatant and (tgt as Combatant).team == "player")
	if involves_player and area != "hub":
		_combat_timer = COMBAT_HOLD


func _set_boss(on: bool) -> void:
	_boss = on
	if not on:
		_combat_timer = 0.0
	_update_state()


func _update_state() -> void:
	var want := "explore"
	if _boss:
		want = "boss"
	elif _combat_timer > 0.0:
		want = "combat"
	if want != state:
		state = want
		transitions += 1
		_crossfade("music_" + state)


func _crossfade(loop_id: String) -> void:
	if not synthesize:
		return
	var old := _music[_active]
	_active = 1 - _active
	var nxt := _music[_active]
	nxt.stream = _loop(loop_id)
	nxt.volume_db = -40.0
	nxt.play()
	var t := create_tween().set_parallel(true)
	t.tween_property(nxt, "volume_db", -12.0 if state == "explore" else -8.0, FADE)
	t.tween_property(old, "volume_db", -80.0, FADE)
	t.chain().tween_callback(old.stop)


func _loop(id: String) -> AudioStreamWAV:
	if not _loops.has(id):
		_loops[id] = _make(id)
	return _loops[id]


## Synthesises an 8-second seamless loop (every component completes whole cycles in the loop).
func _make(id: String) -> AudioStreamWAV:
	var count := int(RATE * LOOP_SECONDS)
	var data := PackedByteArray()
	data.resize(count * 2)
	var lp := 0.0
	var lp2 := 0.0
	for i in count:
		var t := float(i) / RATE
		var k := t / LOOP_SECONDS  # 0..1 over the loop
		var noise := _rng.randf_range(-1.0, 1.0)
		var v := 0.0
		match id:
			"music_explore":  # slow minor pad: A2 + C3 + E3, gentle swell twice per loop
				var sw := 0.5 - 0.5 * cos(TAU * 2.0 * k)
				v = (sin(TAU * 110.0 * t) + sin(TAU * 130.81 * t) * 0.6 + sin(TAU * 164.81 * t) * 0.5) \
					* (0.18 + 0.12 * sw)
			"music_combat":  # 120 bpm low pulse with a drum hit on each beat
				var beat := fmod(t * 2.0, 1.0)
				var drum := sin(TAU * lerpf(90.0, 45.0, beat) * beat * 0.5) * pow(1.0 - beat, 6.0)
				var pulse := sin(TAU * 55.0 * t) * (0.5 + 0.5 * sin(TAU * 4.0 * k * 8.0)) * 0.25
				v = drum * 0.8 + pulse + sin(TAU * 110.0 * t) * 0.08
			"music_boss":  # 150 bpm drums, dissonant tritone drone
				var beat2 := fmod(t * 2.5, 1.0)
				var drum2 := sin(TAU * lerpf(80.0, 40.0, beat2) * beat2 * 0.5) * pow(1.0 - beat2, 5.0)
				lp += 0.2 * (noise - lp)
				var snare := lp * pow(1.0 - fmod(t * 2.5 + 0.5, 1.0), 10.0) * 1.5
				v = drum2 * 0.9 + snare + (sin(TAU * 55.0 * t) + sin(TAU * 77.78 * t) * 0.7) * 0.18
			"amb_wind":  # filtered noise with slow gusts
				var gust := 0.5 - 0.5 * cos(TAU * 3.0 * k)
				lp += lerpf(0.01, 0.05, gust) * (noise - lp)
				v = lp * (2.0 + 3.0 * gust)
			"amb_embers":  # warm low hum with crackles
				lp += 0.02 * (noise - lp)
				var crackle := noise if _rng.randf() < 0.0015 else 0.0
				v = sin(TAU * 60.0 * t) * 0.08 + lp * 1.5 + crackle * 0.6
			"amb_crypt":  # deep drone with a slow beating second voice and drips
				lp2 += 0.005 * (noise - lp2)
				var drip := sin(TAU * 1400.0 * t) * pow(1.0 - fmod(t * 0.75, 1.0), 40.0) * 0.3
				v = (sin(TAU * 41.0 * t) + sin(TAU * 41.625 * t)) * 0.18 + lp2 * 3.0 + drip
		data.encode_s16(i * 2, int(clamp(v, -1.0, 1.0) * 24000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = count
	return w
