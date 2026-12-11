extends Node
## Procedurally synthesised sound effects (no audio files needed yet).
## Buses: Master > SFX / Music / Ambience are created at startup.

const RATE := 22050

var _streams: Dictionary = {}
var _pool3d: Array[AudioStreamPlayer3D] = []
var _pool2d: Array[AudioStreamPlayer] = []
var _next3d := 0
var _next2d := 0
var _rng := RandomNumberGenerator.new()
## Plays per sound id (Day 16, for tests and the smoke run) and plays refused by a voice limit.
var counts: Dictionary = {}
var limited := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["SFX", "Music", "Ambience"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")
	_rng.seed = 1234
	for n in ["swing", "hit", "cast", "fire", "cold", "lightning", "chaos", "death", "pickup", "levelup", "ui",
			"dodge", "slam", "arrow", "telegraph", "potion", "boss_roar",
			"crit", "kill", "status", "impact", "loot_rare", "loot_unique", "boss_down",
			"bell", "lever", "gate", "waypoint", "beacon", "arcane", "shadow"]:
		_streams[n] = _make(n)
	for i in 16:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.unit_size = 12.0
		p.max_distance = 60.0
		add_child(p)
		_pool3d.append(p)
	for i in 6:
		var q := AudioStreamPlayer.new()
		q.bus = "SFX"
		add_child(q)
		_pool2d.append(q)


## Plays a sound at `at` (Vector3, positional) or as UI/2D sound (null). `max_voices` > 0 refuses
## the play while that many copies of the sound are already playing (Day 16 voice limit), so an
## AoE that hits 20 enemies does not stack 20 identical impacts. Returns false if not played.
func play(sound: String, at = null, volume_db: float = 0.0, pitch_variance: float = 0.08,
		max_voices: int = 0) -> bool:
	var s: AudioStream = _streams.get(sound)
	if s == null:
		return false
	if max_voices > 0 and voices(sound) >= max_voices:
		limited += 1
		return false
	counts[sound] = int(counts.get(sound, 0)) + 1
	if at is Vector3:
		var p := _pool3d[_next3d]
		_next3d = (_next3d + 1) % _pool3d.size()
		p.stream = s
		p.global_position = at
		p.volume_db = volume_db
		p.pitch_scale = 1.0 + randf_range(-pitch_variance, pitch_variance)
		p.play()
	else:
		var q := _pool2d[_next2d]
		_next2d = (_next2d + 1) % _pool2d.size()
		q.stream = s
		q.volume_db = volume_db
		q.pitch_scale = 1.0 + randf_range(-pitch_variance, pitch_variance) * 0.5
		q.play()
	return true


## Copies of `sound` currently playing (positional and 2D pools).
func voices(sound: String) -> int:
	var s: AudioStream = _streams.get(sound)
	var n := 0
	for p in _pool3d:
		if p.playing and p.stream == s:
			n += 1
	for q in _pool2d:
		if q.playing and q.stream == s:
			n += 1
	return n


func has_sound(sound: String) -> bool:
	return _streams.has(sound)


func element_sound(dtype: String) -> String:
	match dtype:
		"fire", "cold", "lightning", "chaos":
			return dtype
	return "hit"


func _make(n: String) -> AudioStreamWAV:
	var durations: Dictionary = {"swing": 0.2, "hit": 0.18, "cast": 0.35, "fire": 0.45, "cold": 0.4, "lightning": 0.3,
		"chaos": 0.45, "death": 0.7, "pickup": 0.25, "levelup": 0.9, "ui": 0.05, "dodge": 0.28, "slam": 0.8,
		"arrow": 0.14, "telegraph": 0.5, "potion": 0.4, "boss_roar": 1.4,
		"crit": 0.32, "kill": 0.45, "status": 0.3, "impact": 0.16, "loot_rare": 0.6, "loot_unique": 1.1,
		"boss_down": 2.2, "bell": 2.6, "lever": 0.45, "gate": 1.6, "waypoint": 1.2, "beacon": 1.3,
		"arcane": 0.55, "shadow": 0.4}
	var dur: float = durations[n]
	var count := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var lp := 0.0
	var phase := 0.0
	for i in count:
		var t := float(i) / RATE
		var k := t / dur
		var env := pow(1.0 - k, 2.0)
		var noise := _rng.randf_range(-1.0, 1.0)
		var v := 0.0
		match n:
			"swing", "dodge", "arrow":
				var cut := lerpf(0.5, 0.05, k)
				lp += cut * (noise - lp)
				v = lp * sin(PI * k) * 1.6
			"hit":
				phase += TAU * lerpf(140.0, 50.0, k) / RATE
				v = sin(phase) * env + noise * env * env * 0.5
			"slam":
				phase += TAU * lerpf(90.0, 30.0, k) / RATE
				lp += 0.08 * (noise - lp)
				v = (sin(phase) * 0.9 + lp * 1.5) * env
			"cast":
				phase += TAU * lerpf(300.0, 900.0, k) * (1.0 + 0.02 * sin(t * 40.0)) / RATE
				v = sin(phase) * sin(PI * k) * 0.6
			"fire":
				lp += 0.15 * (noise - lp)
				v = lp * env * (1.0 + (0.6 if _rng.randf() < 0.01 else 0.0)) * 1.4
			"cold":
				v = (sin(TAU * 1400.0 * t) + sin(TAU * 1870.0 * t) * 0.6 + noise * 0.3) * env * 0.4
			"lightning":
				v = noise * env * (1.0 if fmod(t * 37.0, 1.0) < 0.45 else 0.2)
			"chaos":
				phase += TAU * 70.0 / RATE
				v = (fmod(phase, TAU) / TAU * 2.0 - 1.0) * 0.5 * sin(PI * k) + sin(TAU * 73.0 * t) * 0.3 * env
			"death":
				phase += TAU * lerpf(220.0, 60.0, k) / RATE
				lp += 0.1 * (noise - lp)
				v = (sin(phase) * 0.6 + lp) * env
			"pickup":
				var f := 880.0 if k < 0.45 else 1320.0
				v = sin(TAU * f * t) * pow(1.0 - fmod(k, 0.45) / 0.45, 2.0) * 0.5
			"levelup":
				var notes: Array = [523.0, 659.0, 784.0, 1046.0]
				var idx: int = mini(int(k * 4.0), 3)
				v = sin(TAU * float(notes[idx]) * t) * (1.0 - fmod(k * 4.0, 1.0)) * 0.45
			"ui":
				v = sin(TAU * 1200.0 * t) * env * 0.4
			"telegraph":
				phase += TAU * lerpf(200.0, 420.0, k) / RATE
				v = sin(phase) * 0.35 * sin(PI * k)
			"potion":
				v = sin(TAU * (500.0 + 300.0 * sin(t * 30.0)) * t) * env * 0.4
			"crit":  # bright metallic ping over a short crack
				v = (sin(TAU * 1760.0 * t) * 0.5 + sin(TAU * 2637.0 * t) * 0.3) * pow(1.0 - k, 3.0) \
					+ noise * pow(1.0 - k, 8.0) * 0.8
			"kill":  # low thump with a bony crunch
				phase += TAU * lerpf(120.0, 40.0, k) / RATE
				lp += 0.3 * (noise - lp)
				v = sin(phase) * env * 0.9 + lp * pow(1.0 - k, 4.0) * 0.9
			"status":  # soft rising whoosh
				lp += lerpf(0.02, 0.2, k) * (noise - lp)
				v = lp * sin(PI * k) * 1.8
			"impact":  # short meaty hit
				phase += TAU * lerpf(180.0, 70.0, k) / RATE
				v = sin(phase) * pow(1.0 - k, 3.0) + noise * pow(1.0 - k, 6.0) * 0.6
			"loot_rare":  # two-note chime
				var f2 := 988.0 if k < 0.35 else 1319.0
				v = (sin(TAU * f2 * t) + sin(TAU * f2 * 2.0 * t) * 0.25) * pow(1.0 - fmod(k, 0.35) / 0.35, 2.0) * 0.45
			"loot_unique":  # rising arpeggio with shimmer
				var arp: Array = [659.0, 784.0, 988.0, 1319.0, 1568.0]
				var ai: int = mini(int(k * 5.0), 4)
				v = (sin(TAU * float(arp[ai]) * t) + sin(TAU * float(arp[ai]) * 1.5 * t) * 0.2) \
					* (1.0 - fmod(k * 5.0, 1.0)) * 0.42 * (1.0 - k * 0.5)
			"boss_down":  # long descending boom with rumble
				phase += TAU * lerpf(90.0, 25.0, k) / RATE
				lp += 0.03 * (noise - lp)
				v = (sin(phase) * 0.7 + lp * 2.5) * pow(1.0 - k, 1.5)
			"bell":  # VS-01s: struck bronze bell, inharmonic partials with long decay
				var partials: Array = [[0.5, 0.5, 1.2], [1.0, 1.0, 2.0], [1.183, 0.45, 3.0], [1.506, 0.35, 3.5],
					[2.0, 0.3, 4.5], [2.514, 0.2, 6.0], [2.662, 0.15, 7.0]]
				for pa in partials:
					v += sin(TAU * 196.0 * float(pa[0]) * t) * float(pa[1]) * exp(-t * float(pa[2]))
				v = v * 0.32 + noise * exp(-t * 60.0) * 0.4
			"lever":  # VS-01s: iron ratchet clicks, then a heavy clunk
				if k < 0.5:
					v = noise * (1.0 if fmod(t * 28.0, 1.0) < 0.12 else 0.0) * 0.5
				else:
					phase += TAU * lerpf(110.0, 45.0, (k - 0.5) * 2.0) / RATE
					v = sin(phase) * pow(1.0 - (k - 0.5) * 2.0, 2.0) * 0.9 + noise * pow(1.0 - (k - 0.5) * 2.0, 8.0) * 0.5
			"gate":  # VS-01s: heavy hinges creak over a low rumble
				lp += 0.04 * (noise - lp)
				phase += TAU * (180.0 + 60.0 * sin(t * 9.0) + 40.0 * sin(t * 23.0)) / RATE
				v = lp * 2.2 * sin(PI * k) + (fmod(phase, TAU) / TAU * 2.0 - 1.0) * 0.18 * sin(PI * k) * (0.6 + 0.4 * sin(t * 31.0))
			"waypoint":  # VS-01s: rising chord swell with shimmer
				for f3 in [392.0, 494.0, 587.0, 784.0]:
					v += sin(TAU * f3 * t + sin(t * 6.0) * 0.4) * 0.16
				v *= sin(PI * k) * (0.7 + 0.3 * sin(t * 18.0))
			"beacon":  # VS-01s: whoosh of catching fire
				lp += lerpf(0.05, 0.25, minf(k * 3.0, 1.0)) * (noise - lp)
				v = lp * 1.8 * sin(PI * minf(k * 2.5, 1.0)) * pow(1.0 - k, 0.8)
			"arcane":  # VS-02: resonant shimmer, two detuned bells over a rising sweep
				phase += TAU * lerpf(520.0, 1040.0, k) / RATE
				v = (sin(phase) * 0.35 + sin(TAU * 1567.0 * t) * 0.18 + sin(TAU * 1583.0 * t) * 0.18) \
					* sin(PI * minf(k * 4.0, 1.0)) * pow(1.0 - k, 1.4)
			"shadow":  # VS-02: breathy whisper-whoosh with a low hollow tone
				lp += lerpf(0.25, 0.04, k) * (noise - lp)
				phase += TAU * lerpf(160.0, 90.0, k) / RATE
				v = (lp * 1.4 + sin(phase) * 0.25) * sin(PI * k)
			"boss_roar":
				phase += TAU * lerpf(110.0, 55.0, k) / RATE
				lp += 0.05 * (noise - lp)
				v = (sin(phase) * 0.5 + sin(phase * 1.5) * 0.3 + lp * 2.0) * sin(PI * min(k * 3.0, 1.0)) * env
		var s := int(clamp(v, -1.0, 1.0) * 26000.0)
		data.encode_s16(i * 2, s)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w
