extends "res://tools/layout/forge_dungeon.gd"
## FP-12f/g: shared helpers for the City of Echoes' interiors (the Mirror Galleries, the Hall of Reflections, the
## Great Archive). Rooms and corridors come from forge_dungeon.gd, walled here with the Recorders' marble fronts
## (`Echo_Facade`, their tall windows facing into the room, camera fade) and broken columns at the joints. Mirrors
## line the walls; stilled time lies in the galleries; the lamplighters' warm lamps and the violet memory light
## carry the rooms.

## The lamplighters' flame (warm) against the violet memory light.
const FLAME := AreaBase.ECHO_LAMP_WARM


func _init() -> void:
	wall_piece = "Echo_Facade"
	corner_piece = "Echo_Column_Broken"


## Yaw that turns a model's +X (a street lamp's arm) towards `target` from `from`.
static func arm_towards(from: Vector3, target: Vector3) -> float:
	var d := target - from
	return rad_to_deg(atan2(-d.z, d.x))


## A street lamp at `p` with its arm over `towards`; `lit` adds a warm light at its glass.
func lamp(p: Vector3, towards: Vector3, lit: bool = false, scl: float = 1.0, energy: float = 2.0, reach: float = 9.0) -> void:
	c.prop("Echo_Street_Lamp", p, arm_towards(p, towards), scl)
	if lit:
		c.light(p + Vector3(0, 3.2 * scl, 0) + (towards - p).normalized() * 0.62 * scl, energy, reach, FLAME, true)
	c.occupy(p, 0.9)


## A round field of stilled time (FP-12a) on a cracked paving ring; `off_flag` ("" = never) lets time run on.
func stilled(name: String, q: Vector2, diameter: float, off_flag: String = "") -> LayoutHazard:
	var p := S(q.x, q.y)
	c.prop("Echo_Time_Rift", p, c.rng.randf() * 360.0, minf(diameter / 4.4, 1.8), {"none": true}, 0.0)
	c.ground("echo_dust", p, Vector2(diameter + 2.0, diameter + 2.0), c.rng.randf() * 90.0, 3, 2.0)
	return c.marker(LayoutHazard.new(), "Hazard_" + name, p, 0.0, {"circle": true, "size": Vector2(diameter, diameter),
		"kind": "time_slow", "off_flag": off_flag}) as LayoutHazard


## A decorative mirror against a wall (no switch), facing `face_to`.
func wall_mirror(at: Vector2, face_to: Vector2, scl: float = 1.0) -> void:
	var p := S(at.x, at.y)
	c.prop("Echo_Mirror", p, LayoutComposer.face(p, S(face_to.x, face_to.y)), scl)


## A mirror switch (FP-12c MIRROR style on Echo_Mirror) that sets `flag`, turned towards `face_to`.
func mirror_switch(at: Vector2, face_to: Vector2, flag: String, text: String, label: String = "Turn the mirror to the light") -> void:
	var p := S(at.x, at.y)
	c.point(LayoutPoint.Kind.SWITCH, p, LayoutComposer.face(p, S(face_to.x, face_to.y)), {"style": LayoutPoint.SwitchStyle.MIRROR,
		"flag": flag, "label": label, "text": text})
	c.occupy(p, 2.4)
