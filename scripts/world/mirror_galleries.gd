extends AreaBase
## The Mirror Galleries (FP-12f): the Recorders' hall of portraits under the Hollow Boulevards, level 23. Every
## portrait is a mirror; stilled time hangs in the galleries. Two mirror locks (REGION_CITY_OF_ECHOES §3.3) bar the
## way down to the Hall of Reflections: the Portrait Door opens when the west and east galleries' mirrors are turned
## to the lamplight, the Glass Door when the scriptorium's and the reflecting gallery's are. Each turned mirror also
## lets the stilled time that guards it run on. When a lock's two mirrors are turned the area sets the lock's flag
## (`mirror_galleries_lock_portrait`, `mirror_galleries_lock_glass`: Q23 "open both mirror locks"). A hidden
## mirror in the scriptorium opens the reliquary (S5, `mirror_galleries_alcove`).
## Authored in scenes/world/mirror_galleries.tscn, composed by tools/layout/areas/mirror_galleries.gd.
## documentation/gameplay/REGION_CITY_OF_ECHOES.md §4.4

## Mirrors: the Portrait Door's two (west, east), then the Glass Door's two (scriptorium, reflecting gallery).
const MIRRORS: Array[String] = ["mirror_galleries_mirror_west", "mirror_galleries_mirror_east",
	"mirror_galleries_mirror_scriptorium", "mirror_galleries_mirror_north"]
## Lock flag → the mirror flags that open it.
const LOCKS := {
	"mirror_galleries_lock_portrait": ["mirror_galleries_mirror_west", "mirror_galleries_mirror_east"],
	"mirror_galleries_lock_glass": ["mirror_galleries_mirror_scriptorium", "mirror_galleries_mirror_north"],
}
const ALCOVE_FLAG := "mirror_galleries_alcove"
const LOCK_NAMES := {"mirror_galleries_lock_portrait": "the Portrait Door", "mirror_galleries_lock_glass": "the Glass Door"}
const GLINT := Color(0.85, 0.82, 1.0)


func _init() -> void:
	area_id = "mirror_galleries"


func populate() -> void:
	for lock: String in LOCKS:
		if lock_ready(lock) and not GameState.has_flag(lock):
			GameState.set_flag(lock)
	EventBus.world_flag_changed.connect(_on_flag)


## True when every mirror of `lock` is turned.
static func lock_ready(lock: String) -> bool:
	for f: String in LOCKS.get(lock, []):
		if not GameState.has_flag(f):
			return false
	return true


## Mirror locks opened (0–2).
static func open_locks() -> int:
	var n := 0
	for lock: String in LOCKS:
		if GameState.has_flag(lock):
			n += 1
	return n


func _on_flag(flag: String, on: bool) -> void:
	if not on or not MIRRORS.has(flag) or not is_inside_tree():
		return
	for lock: String in LOCKS:
		if not (LOCKS[lock] as Array).has(flag):
			continue
		if lock_ready(lock):
			if not GameState.has_flag(lock):
				GameState.set_flag(lock)
			EventBus.message.emit("Both beams strike the lock: %s opens. Mirror locks open: %d / 2" % [LOCK_NAMES[lock], open_locks()],
				GLINT)
		else:
			EventBus.message.emit("A beam of lamplight strikes %s. One mirror still looks away." % String(LOCK_NAMES[lock]),
				GLINT)
