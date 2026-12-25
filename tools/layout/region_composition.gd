class_name RegionComposition
extends RefCounted
## VS-01d: shared helpers for the Ashmark area compositions (tools/layout/areas/*.gd).
## Directions are screen directions (the camera looks at yaw 45°): S(right, up) turns screen metres into
## world space, so "north" is up the screen. Yaws turn a marker's front (+Z) to a screen direction.

const DOWN := 45.0
const RIGHT := 135.0
const UP := 225.0
const LEFT := -45.0
const WARM := Color(1.0, 0.62, 0.3)
const LANTERN := Color(1.0, 0.72, 0.42)
## The Ashmark look (KIT_REFERENCE.md §3).
const ASHMARK := {
	"background_color": Color(0.05, 0.04, 0.035),
	"fog_color": Color(0.16, 0.12, 0.1),
	"fog_density": 0.012,
	"ambient_color": Color(0.36, 0.33, 0.38),
	"ambient_energy": 0.5,
	"sun_color": Color(1.0, 0.8, 0.62),
	"sun_energy": 1.0,
	"sun_rotation": Vector3(-38, -50, 0),
}
## FP-09b, the Bloodwood look (REGION_BLOODWOOD.md §8): light filtered through a red canopy, a cold green
## fill from the fungi and the bog, dense low fog. The sun comes from the same side as the Ashmark's so the
## kits read the same, but higher and dimmer.
const BLOODWOOD := {
	"background_color": Color(0.03, 0.025, 0.025),
	"fog_color": Color(0.1, 0.11, 0.085),
	"fog_density": 0.02,
	"ambient_color": Color(0.32, 0.38, 0.33),
	"ambient_energy": 0.55,
	"sun_color": Color(1.0, 0.72, 0.66),
	"sun_energy": 0.9,
	"sun_rotation": Vector3(-46, -50, 0),
}
## Glowing fungus light colour.
const FUNGUS := Color(0.35, 1.0, 0.65)
## FP-10b, the Sunken Crown look (REGION_SUNKEN_CROWN.md §7): a raised sea floor under a grey sky; pale
## cold sun from the same side as the other regions, teal ambient from the wet stone, thin sea-mist.
const SUNKEN := {
	"background_color": Color(0.025, 0.04, 0.05),
	"fog_color": Color(0.08, 0.13, 0.15),
	"fog_density": 0.016,
	"ambient_color": Color(0.3, 0.4, 0.45),
	"ambient_energy": 0.55,
	"sun_color": Color(0.78, 0.9, 1.0),
	"sun_energy": 0.95,
	"sun_rotation": Vector3(-48, -50, 0),
}
## Rune and brazier light colour (the tide-mages' turquoise).
const TIDE := Color(0.3, 0.95, 0.9)
## FP-11b, the Ember Waste look (REGION_EMBER_WASTE.md §7): a hard low afternoon sun through a haze of dust,
## warm sand-bounce ambient, thin ochre dust in the air; the same sun side as the other regions.
const WASTE := {
	"background_color": Color(0.06, 0.035, 0.02),
	"fog_color": Color(0.16, 0.1, 0.06),
	"fog_density": 0.014,
	"ambient_color": Color(0.4, 0.32, 0.28),
	"ambient_energy": 0.42,
	"sun_color": Color(1.0, 0.8, 0.58),
	"sun_energy": 1.0,
	"sun_rotation": Vector3(-44, -50, 0),
}
## Forge fire, lava and the sun-temple's gold: the waste's light colour.
const FORGEFIRE := Color(1.0, 0.5, 0.16)
## FP-12b, the City of Echoes look (REGION_CITY_OF_ECHOES.md §8.1): a cool dusk that never ends over pale
## marble, a low blue-white sun from the same side as the other regions, violet-grey ambient (memory light
## off the stone), thin grey dust in the air.
const ECHOES := {
	"background_color": Color(0.03, 0.03, 0.05),
	"fog_color": Color(0.1, 0.1, 0.15),
	"fog_density": 0.014,
	"ambient_color": Color(0.34, 0.34, 0.42),
	"ambient_energy": 0.5,
	"sun_color": Color(0.84, 0.86, 0.96),
	"sun_energy": 0.85,
	"sun_rotation": Vector3(-40, -50, 0),
}
## Memory crystals, echoes and stilled time: the city's violet light colour.
const MEMORY := Color(0.62, 0.45, 1.0)
## The lamplighters' cool white street lamps.
const LAMPLIGHT := Color(0.78, 0.84, 1.0)
## FP-13b, the Rift look (REGION_THE_RIFT.md §8.1): a foreign sky of deep blue-black, a pale blue-violet light
## from no sun at all (it comes from the same side as the other regions, a little higher), blue-violet ambient off
## the void, a thin indigo haze. Magenta and ice-blue crystal light do the rest.
const RIFT := {
	"background_color": Color(0.015, 0.015, 0.04),
	"fog_color": Color(0.05, 0.04, 0.11),
	"fog_density": 0.012,
	"ambient_color": Color(0.28, 0.28, 0.4),
	"ambient_energy": 0.42,
	"sun_color": Color(0.78, 0.78, 1.0),
	"sun_energy": 0.8,
	"sun_rotation": Vector3(-46, -50, 0),
}
## Crystals, wells, runes and the void: the Rift's magenta light colour.
const VOIDLIGHT := Color(0.92, 0.32, 1.0)
## Ice-blue crystal, anchors and the Wayfinders' beacons.
const RIFTBLUE := Color(0.38, 0.6, 1.0)
## FP-14b, the Heart look (REGION_HEART_BENEATH.md §8.1; HEARTDEEP because `HEART` is an area's enum value): the
## hollow under the world has no sky; a near-black, warm
## dark behind everything, a dim ember-coloured key light from the usual side (the glow of the veins far off, a
## little lower than a sun), a warm low ambient off the ash and a thin red-brown haze. The veins, embers and the
## heart's own light do the rest.
const HEARTDEEP := {
	"background_color": Color(0.03, 0.012, 0.008),
	"fog_color": Color(0.12, 0.05, 0.035),
	"fog_density": 0.014,
	"ambient_color": Color(0.4, 0.29, 0.25),
	"ambient_energy": 0.42,
	"sun_color": Color(1.0, 0.66, 0.46),
	"sun_energy": 0.72,
	"sun_rotation": Vector3(-42, -50, 0),
}
## Veins, embers and the heart: the ash-blood light colour.
const HEARTGLOW := Color(1.0, 0.36, 0.12)
## Inversions and the Hearthbound's gilt: the pale fold light.
const FOLDLIGHT := Color(1.0, 0.9, 0.68)

var c: LayoutComposer


## Screen metres (right, up) → world position.
static func S(sx: float, sy: float) -> Vector3:
	return Vector3((sx - sy) * 0.70710678, 0.0, (-sx - sy) * 0.70710678)


## Screen polar position (angle in degrees, 0 = right, 90 = up; radius) around screen point `o`.
static func P(screen_deg: float, radius: float, o: Vector2 = Vector2.ZERO) -> Vector3:
	var a := deg_to_rad(screen_deg)
	return S(o.x + cos(a) * radius, o.y + sin(a) * radius)


## A screen rectangle (Rect2 in screen metres) as the layout's ground box and bounds, turned into world space.
func screen_bounds(rect: Rect2, margin: float = 0.0) -> Dictionary:
	var c2 := rect.get_center()
	var centre := S(c2.x, c2.y)
	var half := rect.size * 0.5
	return {
		"ground_size": rect.size + Vector2.ONE * margin * 2.0, "ground_center": centre, "ground_yaw": 45.0,
		"bounds": Rect2(Vector2(centre.x, centre.z) - half, rect.size), "bounds_yaw": 45.0,
	}


## A campfire with its light and `seats` logs round it.
func campfire(pos: Vector3, seats: int, scl: float = 1.0) -> void:
	c.prop("Village_Campfire", pos, c.rng.randf() * 360.0, scl)
	c.light(pos + Vector3(0, 1.0, 0), 2.6 * scl, 9.0 * scl)
	for i in seats:
		var ang := TAU * float(i) / float(seats) + c.rng.randf_range(-0.3, 0.3)
		var p := pos + Vector3(cos(ang), 0, sin(ang)) * 2.1 * scl
		c.prop("Nature_Log", p, rad_to_deg(-ang) + 90.0, 0.7, {"box": Vector3(3.2, 0.6, 0.6), "y": 0.3})


## A dense, blocking border along the screen polyline `pts`: cliffs or charred trees every `step` metres,
## pushed `out` metres outward (screen direction) so the walkable edge looks natural.
## `depth`: random sideways offset (± metres) so the edge does not read as a ruled line.
func border(pts: Array, step: float, names: Array, fade: bool = true, depth: float = 0.0) -> void:
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n := maxi(1, int(round(a.distance_to(b) / step)))
		for k in n:
			var p := a.lerp(b, (float(k) + c.rng.randf_range(0.2, 0.8)) / float(n))
			p += (b - a).normalized().orthogonal() * c.rng.randf_range(-depth, depth)
			var name: String = names[c.rng.randi() % names.size()]
			var w := S(b.x - a.x, b.y - a.y)  # the line's direction in world space; the piece's +X runs along it
			var yaw := rad_to_deg(atan2(-w.z, w.x)) + c.rng.randf_range(-12.0, 12.0) + (180.0 if c.rng.randf() < 0.5 else 0.0)
			var col := {"fade": true} if fade else {}
			c.prop(name, S(p.x, p.y), yaw, c.rng.randf_range(0.95, 1.25), col)


## Fort_Wall pieces (8 m) along the screen segment a → b, facing `yaw` (a screen yaw constant); camera fade
## on. `breach`: chance per piece of a Fort_Wall_Breach (a narrow gap in the middle). VS-01f/g.
func fort_wall(a: Vector2, b: Vector2, yaw: float, breach: float = 0.0, step: float = 7.8) -> void:
	var length := a.distance_to(b)
	var n := maxi(1, int(ceil(length / step)))
	for i in n:
		var p := a.lerp(b, (float(i) + 0.5) / float(n))
		var name := "Fort_Wall_Breach" if c.rng.randf() < breach else "Fort_Wall"
		c.prop(name, S(p.x, p.y), yaw + (180.0 if c.rng.randf() < 0.5 and name == "Fort_Wall" else 0.0), 1.0,
			{"fade": true})
