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
			"dodge", "slam", "arrow", "telegraph", "potion", "boss_roar"]:
		_streams[n] = _make(n)
	for i in 12:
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


func play(sound: String, at = null, volume_db: float = 0.0) -> void:
	var s: AudioStream = _streams.get(sound)
	if s == null:
		return
	if at is Vector3:
		var p := _pool3d[_next3d]
		_next3d = (_next3d + 1) % _pool3d.size()
		p.stream = s
		p.global_position = at
		p.volume_db = volume_db
		p.pitch_scale = randf_range(0.92, 1.08)
		p.play()
	else:
		var q := _pool2d[_next2d]
		_next2d = (_next2d + 1) % _pool2d.size()
		q.stream = s
		q.volume_db = volume_db
		q.play()


func element_sound(dtype: String) -> String:
	match dtype:
		"fire", "cold", "lightning", "chaos":
			return dtype
	return "hit"


func _make(n: String) -> AudioStreamWAV:
	var durations: Dictionary = {"swing": 0.2, "hit": 0.18, "cast": 0.35, "fire": 0.45, "cold": 0.4, "lightning": 0.3,
		"chaos": 0.45, "death": 0.7, "pickup": 0.25, "levelup": 0.9, "ui": 0.05, "dodge": 0.28, "slam": 0.8,
		"arrow": 0.14, "telegraph": 0.5, "potion": 0.4, "boss_roar": 1.4}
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
