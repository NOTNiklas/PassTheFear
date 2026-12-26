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
## Ambience per area id (unknown areas use "wind"). VS acceptance: every Ashmark area has its own bed.
const AMBIENCE := {"hub": "embers", "forest": "wind", "throne": "crypt", "crucible": "embers",
	"fields": "ashwind", "mines": "mine", "ramparts": "heights", "keep": "keep",
	"thornwatch": "canopy", "glade": "canopy", "rotmire": "canopy", "hollow_root": "mine", "thornheart": "canopy",
	# Region III, the Sunken Crown (FP-10e): surf and gulls above, dripping stone below
	"saltmere": "tide", "causeway": "tide", "coral_quarter": "tide", "tide_archive": "archive", "pearl_vaults": "vault",
	"crown_sanctum": "sanctum",
	# Region IV, the Ember Waste (FP-11e): wind-driven sand over the dunes, the machine yard's hiss and clank
	"emberrest": "dunes", "glass_dunes": "dunes", "brass_graveyard": "forge",
	"underforge": "forge", "crucible_deep": "forge", "sun_temple": "forge",
	# Region V, the City of Echoes (FP-12e): wind in empty streets and a far bell; the clockmakers' stopped ticking
	"lampwick": "city", "hollow_boulevards": "city", "stopped_quarter": "clocks",
	# FP-12f/g: glass that hums and rings in the galleries; the Great Archive's paper hush under a vast slow clock
	"mirror_galleries": "mirrors", "hall_of_reflections": "mirrors", "great_archive": "stacks",
	# Region VI, the Rift (FP-13e): no wind at all over the starless deep, a sub-drone, crystal chimes, a far groan of
	# drifting stone; on the camp's cliff the same hush under the Wayfinders' chains
	"meridian_watch": "void", "shattered_approach": "void", "drifting_isles": "void",
	# FP-13f/g: the tower, the orrery hall and the crater hum with the same deep
	"inverted_spire": "void", "bound_orbit": "void", "void_heart": "void",
	# Region VII, the Heart Beneath the World (FP-14e): a hollow under the world, a slow far heartbeat through the stone,
	# a warm low rumble, embers ticking, a creak of old bone; the vigil's hollow has the same bed
	"hearthdeep": "hollow", "ribwall_descent": "hollow", "unmade_shallows": "hollow",
	# FP-14f/g: the vaults in the god's spine have the same bed; in the Heart Chamber the heart itself beats, close and
	# slow, four times a loop, under a deep warm drone
	"marrow_vaults": "hollow", "cradle_of_ash": "hollow", "heart_chamber": "heartbeat"}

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
## QA-02: scene-change fade of music and ambience (linear 0..1), applied through an Amplify effect on the
## Music and Ambience buses so it never fights the crossfades or the volume settings.
var duck := 1.0
var _duck_fx: Array[AudioEffectAmplify] = []
var _duck_tween: Tween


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
	for bus in ["Music", "Ambience"]:
		var idx := AudioServer.get_bus_index(bus)
		if idx >= 0:
			var fx := AudioEffectAmplify.new()
			AudioServer.add_bus_effect(idx, fx)
			_duck_fx.append(fx)


## Fades music and ambience out over `time` seconds (scene changes).
func fade_out(time: float) -> void:
	_tween_duck(0.0, time)


## Fades music and ambience back in over `time` seconds.
func fade_in(time: float) -> void:
	_tween_duck(1.0, time)


func set_duck(v: float) -> void:
	duck = clampf(v, 0.0, 1.0)
	for fx in _duck_fx:
		fx.volume_db = maxf(-80.0, linear_to_db(maxf(duck, 0.0001)))


func _tween_duck(to: float, time: float) -> void:
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	if time <= 0.0:
		set_duck(to)
		return
	_duck_tween = create_tween()
	_duck_tween.tween_method(set_duck, duck, to, time)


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
	if involves_player and not SceneRouter.is_hub(area):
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
			"amb_ashwind":  # the Cinder Fields: low wind over burnt ground, ash hiss, a far crow twice a loop
				var gust2 := 0.5 - 0.5 * cos(TAU * 2.0 * k)
				lp += lerpf(0.008, 0.03, gust2) * (noise - lp)
				lp2 += 0.25 * (noise - lp2)
				var cw := fmod(k * 2.0 + 0.3, 1.0) * LOOP_SECONDS * 0.5  # seconds since this half's crow
				var crow := 0.0
				for n in 2:  # two hoarse caws, 0.35 s apart
					var ct := cw - 0.35 * n
					if ct > 0.0 and ct < 0.22:
						crow += sin(TAU * (620.0 - 500.0 * ct) * ct) * sin(PI * ct / 0.22) * (0.5 + 0.5 * noise) * 0.12
				v = lp * (1.0 + 1.6 * gust2) + lp2 * 0.05 * gust2 + crow
			"amb_mine":  # the Smoldering Mines: deep rock rumble, magma bubbles, drips, a far pick strike
				lp += 0.003 * (noise - lp)
				var rumble := (sin(TAU * 33.0 * t) * 0.6 + sin(TAU * 49.5 * t) * 0.3) * (0.7 + 0.3 * sin(TAU * k))
				var bub := fmod(t * 1.25, 1.0)
				var bubble := sin(TAU * lerpf(90.0, 180.0, bub) * bub) * pow(1.0 - bub, 8.0) * (0.15 if int(t * 1.25) % 3 != 1 else 0.0)
				var drip2 := sin(TAU * 1800.0 * t) * pow(1.0 - fmod(t * 0.5 + 0.2, 1.0), 60.0) * 0.22
				var pk := fmod(t / 4.0 + 0.6, 1.0) * 4.0  # one pick strike every 4 s
				var pick := (sin(TAU * 2300.0 * t) + sin(TAU * 3170.0 * t) * 0.6) * exp(-pk * 40.0) * 0.08
				v = rumble * 0.2 + lp * 3.5 + bubble + drip2 + pick
			"amb_heights":  # the Broken Ramparts: strong high gusts, whistle through the crenels, banner flap
				var gust3 := pow(0.5 - 0.5 * cos(TAU * 4.0 * k), 1.5)
				lp += lerpf(0.02, 0.09, gust3) * (noise - lp)
				lp2 += 0.004 * (noise - lp2)
				var whistle := sin(TAU * 880.0 * t + sin(TAU * 0.5 * t) * 3.0) * gust3 * 0.025
				var flap := lp * 1.4 * (0.5 + 0.5 * signf(sin(TAU * 7.0 * t))) * gust3
				v = lp * (0.6 + 1.1 * gust3) + lp2 * 1.5 + whistle + flap * 0.25
			"amb_keep":  # the Ashen Keep: a slow beating drone under the vaults, brazier crackle, a far toll
				lp2 += 0.004 * (noise - lp2)
				lp += 0.06 * (noise - lp)
				var crackle2 := noise * 0.5 if _rng.randf() < 0.003 else 0.0
				var tl := fmod(k * 2.0, 1.0) * LOOP_SECONDS * 0.5  # a bell toll every 4 s
				var toll := (sin(TAU * 98.0 * t) + sin(TAU * 196.0 * t) * 0.5 + sin(TAU * 293.7 * t) * 0.25) * exp(-tl * 1.1) * 0.12
				v = (sin(TAU * 36.75 * t) + sin(TAU * 37.25 * t)) * 0.16 + lp2 * 2.5 + lp * 0.15 + crackle2 + toll
			"amb_canopy":  # the Bloodwood (FP-09e): leaves in a soft wind, creaking trunks, insects, a slow sap drip
				var sway := 0.5 - 0.5 * cos(TAU * 2.0 * k)
				lp += lerpf(0.01, 0.035, sway) * (noise - lp)
				lp2 += 0.3 * (noise - lp2)
				var ck := fmod(k * 2.0 + 0.15, 1.0) * LOOP_SECONDS * 0.5  # a trunk creaks twice per loop
				var creak := sin(TAU * (140.0 + 40.0 * sin(TAU * 3.0 * ck)) * ck) * sin(PI * clampf(ck / 0.9, 0.0, 1.0)) * 0.07 if ck < 0.9 else 0.0
				var bugs := sin(TAU * 4200.0 * t) * (0.5 + 0.5 * sin(TAU * 32.0 * k)) * 0.012
				var drip3 := sin(TAU * 950.0 * t) * pow(1.0 - fmod(t * 0.625 + 0.4, 1.0), 50.0) * 0.18
				v = lp * (1.2 + 1.4 * sway) + lp2 * 0.04 * sway + creak + bugs + drip3
			"amb_tide":  # the Sunken Crown (FP-10e): far surf breathing twice per loop, sea wind, gulls, drips off wet stone
				var swell := pow(0.5 - 0.5 * cos(TAU * 2.0 * k), 2.0)
				lp += lerpf(0.006, 0.05, swell) * (noise - lp)
				lp2 += 0.012 * (noise - lp2)
				var gt := fmod(k * 2.0 + 0.62, 1.0) * LOOP_SECONDS * 0.5  # a gull every 4 s
				var gull := 0.0
				for n in 2:  # two falling cries
					var g := gt - 0.45 * n
					if g > 0.0 and g < 0.32:
						gull += sin(TAU * (1500.0 - 900.0 * g) * g) * sin(PI * g / 0.32) * 0.05
				var drip4 := sin(TAU * 1250.0 * t) * pow(1.0 - fmod(t * 0.75 + 0.1, 1.0), 45.0) * 0.12
				v = lp * (0.8 + 2.6 * swell) + lp2 * 1.4 + gull + drip4
			"amb_archive":  # the Tide Archive: water-filled hush, a slow two-voice hum through stone, drips and bubbles
				lp2 += 0.004 * (noise - lp2)
				lp += 0.02 * (noise - lp)
				var hum := (sin(TAU * 55.0 * t) + sin(TAU * 55.5 * t) * 0.8 + sin(TAU * 82.5 * t) * 0.3) * 0.11
				var drip5 := sin(TAU * 1600.0 * t) * pow(1.0 - fmod(t * 0.625 + 0.3, 1.0), 55.0) * 0.2
				var bb := fmod(t * 1.5, 1.0)
				var bubble2 := sin(TAU * lerpf(220.0, 420.0, bb) * bb) * pow(1.0 - bb, 10.0) * (0.08 if int(t * 1.5) % 4 == 2 else 0.0)
				v = hum + lp2 * 2.6 + lp * 0.4 + drip5 + bubble2
			"amb_vault":  # the Pearl Vaults: a resonant metal hum, settling coins, a far chime
				lp2 += 0.005 * (noise - lp2)
				var ring := (sin(TAU * 98.0 * t) + sin(TAU * 147.0 * t) * 0.5 + sin(TAU * 196.5 * t) * 0.25) * 0.08
				var ch := fmod(k * 2.0 + 0.25, 1.0) * LOOP_SECONDS * 0.5
				var chime := (sin(TAU * 1318.5 * t) + sin(TAU * 1975.5 * t) * 0.5) * exp(-ch * 2.5) * 0.06
				var coin := noise * 0.4 if _rng.randf() < 0.0008 else 0.0
				v = ring * (0.8 + 0.2 * sin(TAU * k)) + lp2 * 2.2 + chime + coin
			"amb_sanctum":  # the Crown Sanctum: water streaming down the walls over a deep, slow tidal drone
				lp += 0.08 * (noise - lp)
				lp2 += 0.003 * (noise - lp2)
				var tide2 := 0.5 - 0.5 * cos(TAU * k)
				var drone := (sin(TAU * 36.75 * t) + sin(TAU * 55.125 * t) * 0.6 + sin(TAU * 37.0 * t) * 0.8) * (0.12 + 0.06 * tide2)
				v = drone + lp * (0.35 + 0.25 * tide2) + lp2 * 2.4
			"amb_dunes":  # the Ember Waste (FP-11e): a dry hissing wind in long gusts, sand ticking, a far glass chime
				var gust4 := pow(0.5 - 0.5 * cos(TAU * 3.0 * k), 1.4)
				lp += lerpf(0.012, 0.06, gust4) * (noise - lp)
				lp2 += 0.35 * (noise - lp2)
				var tick := noise * 0.25 if _rng.randf() < 0.004 * (0.3 + gust4) else 0.0
				var gc := fmod(k * 2.0 + 0.4, 1.0) * LOOP_SECONDS * 0.5  # a far singing dune every 4 s
				var chime2 := sin(TAU * 1760.0 * t + sin(TAU * 3.0 * t) * 1.5) * exp(-gc * 1.6) * 0.025
				v = lp * (0.7 + 2.2 * gust4) + lp2 * 0.06 * gust4 + tick + chime2
			"amb_forge":  # the Brass Graveyard (FP-11e): a low furnace roar, steam hiss on a beat, a far hammer and clank
				lp += 0.03 * (noise - lp)
				lp2 += 0.004 * (noise - lp2)
				var roar := (sin(TAU * 41.0 * t) + sin(TAU * 61.5 * t) * 0.5) * (0.1 + 0.04 * sin(TAU * 2.0 * k))
				var st := fmod(t / 2.0 + 0.3, 1.0) * 2.0  # a steam vent every 2 s
				var steam := noise * (exp(-st * 3.0) * 0.18 if st < 1.2 else 0.0)
				var hm := fmod(t / 1.6, 1.0) * 1.6  # a hammer every 1.6 s
				var hammer := (sin(TAU * 1180.0 * t) + sin(TAU * 1730.0 * t) * 0.6) * exp(-hm * 30.0) * 0.07
				v = roar + lp * 0.4 + lp2 * 2.2 + steam + hammer
			"amb_city":  # the City of Echoes (FP-12e): a hollow wind down empty avenues, murmured voices that never resolve,
				# a far bell that tolls the same hour twice a loop
				var gust5 := 0.5 - 0.5 * cos(TAU * 2.0 * k)
				lp += lerpf(0.008, 0.035, gust5) * (noise - lp)
				lp2 += 0.12 * (noise - lp2)
				var murmur := lp2 * (0.04 + 0.03 * sin(TAU * 3.7 * t) * sin(TAU * 0.9 * t))
				var bt := fmod(k * 2.0 + 0.15, 1.0) * LOOP_SECONDS * 0.5
				var toll := (sin(TAU * 196.0 * t) + sin(TAU * 293.7 * t) * 0.45 + sin(TAU * 523.0 * t) * 0.2) * exp(-bt * 0.9) * 0.06
				v = lp * (1.4 + 2.0 * gust5) + murmur + toll
			"amb_clocks":  # the Stopped Quarter (FP-12e): stilled air, a slow uneven ticking that drags, a deep bell drone
				lp2 += 0.004 * (noise - lp2)
				var tk := fmod(t * 1.25, 1.0)
				var tick2 := (sin(TAU * 2400.0 * t) + sin(TAU * 3100.0 * t) * 0.5) * exp(-tk * 60.0) * 0.07
				var tk2 := fmod(t * 0.85 + 0.4, 1.0)
				var tock := sin(TAU * 900.0 * t) * exp(-tk2 * 45.0) * 0.05
				var drone2 := (sin(TAU * 49.0 * t) + sin(TAU * 73.5 * t) * 0.5 + sin(TAU * 98.3 * t) * 0.25) * (0.09 + 0.03 * sin(TAU * k))
				v = drone2 + lp2 * 2.4 + tick2 + tock
			"amb_mirrors":  # the Mirror Galleries (FP-12f): a glassy two-voice shimmer that beats slowly, a far crack of
				# glass, the hush of a long hall
				lp2 += 0.006 * (noise - lp2)
				var shim := (sin(TAU * 660.0 * t) + sin(TAU * 662.5 * t) + sin(TAU * 990.0 * t) * 0.4) * (0.012 + 0.01 * sin(TAU * 2.0 * k))
				var hum2 := (sin(TAU * 82.4 * t) + sin(TAU * 123.6 * t) * 0.4) * 0.07
				var cr := fmod(k + 0.55, 1.0) * LOOP_SECONDS  # one crack of glass per loop
				var crack := (sin(TAU * 3300.0 * t) + sin(TAU * 4700.0 * t) * 0.7) * exp(-cr * 18.0) * 0.06 * (0.6 + 0.4 * noise)
				v = shim + hum2 + lp2 * 2.0 + crack
			"amb_stacks":  # the Great Archive (FP-12g): a deep slow clock under the dome, pages turning, a choir-like drone
				lp += 0.05 * (noise - lp)
				lp2 += 0.003 * (noise - lp2)
				var tk3 := fmod(t * 0.5, 1.0)
				var clock := sin(TAU * 420.0 * t) * exp(-tk3 * 25.0) * 0.07
				var pg := fmod(k * 3.0 + 0.2, 1.0) * LOOP_SECONDS / 3.0  # a page turns three times a loop
				var page := lp * (exp(-pg * 6.0) * 0.6 if pg < 0.6 else 0.0)
				var choir := (sin(TAU * 110.0 * t) + sin(TAU * 164.8 * t) * 0.6 + sin(TAU * 220.4 * t) * 0.3) * (0.05 + 0.03 * sin(TAU * k))
				v = choir + clock + page + lp2 * 2.2
			"amb_void":  # the Rift (FP-13e): an airless hush, a beating sub-drone, glassy crystal chimes, a far groan of stone
				lp2 += 0.002 * (noise - lp2)
				var sub := (sin(TAU * 41.2 * t) + sin(TAU * 41.9 * t) + sin(TAU * 61.8 * t) * 0.4) * (0.07 + 0.03 * sin(TAU * k))
				var ch := fmod(k * 5.0 + 0.1, 1.0) * LOOP_SECONDS / 5.0  # five chimes a loop
				var chime := (sin(TAU * 1567.0 * t) + sin(TAU * 2349.0 * t) * 0.5 + sin(TAU * 3136.0 * t) * 0.25) * exp(-ch * 2.5) * 0.025
				var gr := fmod(k + 0.35, 1.0) * LOOP_SECONDS  # one groan of drifting stone a loop
				var groan := sin(TAU * (70.0 - gr * 6.0) * t) * exp(-gr * 0.8) * 0.06 * (0.7 + 0.3 * lp2 * 20.0)
				v = sub + chime + groan + lp2 * 2.6
			"amb_hollow":  # the Heart Beneath (FP-14e): a slow lub-dub through the stone twice a loop, a warm low rumble,
				# embers ticking, one creak of old bone
				lp += 0.004 * (noise - lp)
				lp2 += 0.04 * (noise - lp2)
				var hb := fmod(k * 2.0, 1.0) * LOOP_SECONDS / 2.0  # seconds since this loop half's beat
				var lub := sin(TAU * 46.0 * t) * exp(-hb * 9.0) * 0.32
				var hb2 := hb - 0.34
				var dub := sin(TAU * 58.0 * t) * exp(-hb2 * 11.0) * 0.22 if hb2 > 0.0 else 0.0
				var rumble := (sin(TAU * 32.5 * t) + sin(TAU * 49.0 * t) * 0.5) * (0.05 + 0.02 * sin(TAU * k)) + lp * 2.4
				var tick := lp2 * (0.5 if fmod(t * 7.3, 1.0) < 0.012 else 0.0)
				var cr := fmod(k + 0.6, 1.0) * LOOP_SECONDS  # one creak a loop
				var creak := sin(TAU * (210.0 + 30.0 * sin(TAU * 9.0 * cr)) * t) * exp(-cr * 2.2) * 0.03
				v = lub + dub + rumble + tick + creak
			"amb_heartbeat":  # the Heart Chamber (FP-14g): the god's heart close by, a deep lub-dub four times a loop
				# over a warm drone that swells after each beat, a wet hiss of blood through the arteries
				lp += 0.003 * (noise - lp)
				lp2 += 0.03 * (noise - lp2)
				var hb3 := fmod(k * 4.0, 1.0) * LOOP_SECONDS / 4.0  # seconds since this quarter's beat
				var lub2 := (sin(TAU * 38.0 * t) + sin(TAU * 76.0 * t) * 0.25) * exp(-hb3 * 7.0) * 0.42
				var hb4 := hb3 - 0.3
				var dub2 := sin(TAU * 52.0 * t) * exp(-hb4 * 9.0) * 0.3 if hb4 > 0.0 else 0.0
				var swell := (sin(TAU * 29.0 * t) + sin(TAU * 43.5 * t) * 0.6) * (0.04 + 0.05 * exp(-hb3 * 2.0))
				var hiss := lp2 * (0.6 + 0.4 * exp(-hb3 * 3.0)) * 0.8
				v = lub2 + dub2 + swell + hiss + lp * 2.0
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
