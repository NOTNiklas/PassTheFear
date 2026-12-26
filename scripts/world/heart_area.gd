class_name HeartArea
extends AreaBase
## FP-14e: shared runtime for the areas of Region VII (the Ribwall Descent, the Unmade Shallows; FP-14f/g may use it).
## The hollows under the world are walled caverns: no falls, but heart veins and inversions (FP-14a) on their beats.
## A vein that lies across a road must never throw the player into the cavern wall beside it, so every vein of the
## layout can be aimed (`aim_beats`): its `return_point` becomes the nearest of a list of road points, and a beat throws
## the player along the road instead. Events raise temporary veins and folds with `heart_hazard`.


## Screen metres (right, up) → area space (the camera looks at yaw 45°, as RegionComposition.S).
static func screen(q: Vector2) -> Vector3:
	return Vector3((q.x - q.y) * 0.70710678, 0.0, (-q.x - q.y) * 0.70710678)


## Points every heart vein of the layout within `reach` metres of one of `points` (screen points on the roads) at the
## nearest of them. Returns how many veins were aimed.
func aim_beats(points: Array, reach: float = 14.0) -> int:
	var n := 0
	for h in layout_result.get("hazards", []):
		var hz := h as Hazard
		if hz == null or hz.kind != "heart_vein":
			continue
		var best := Vector3.INF
		for q in points:
			var w := to_global(screen(q))
			if w.distance_to(hz.global_position) > reach or w.distance_to(hz.global_position) < 0.5:
				continue
			if best == Vector3.INF or hz.global_position.distance_to(w) < hz.global_position.distance_to(best):
				best = w
		if best != Vector3.INF:
			hz.return_point = best
			n += 1
	return n


## The layout's heart veins and inversions (live or out).
func heart_hazards(kind: String = "") -> Array[Hazard]:
	var out: Array[Hazard] = []
	for h in layout_result.get("hazards", []):
		var hz := h as Hazard
		if hz != null and hz.kind in ["heart_vein", "inversion"] and (kind == "" or hz.kind == kind):
			out.append(hz)
	return out


## A temporary heart vein or inversion raised by the area's script (an event, a named rare), at area-space `pos`.
## Its first beat or fold comes right after its swell or gathering (`first` s more), then every `period` s.
func heart_hazard(kind: String, pos: Vector3, diameter: float, off_flag: String, period: float,
		first: float = 0.0) -> Hazard:
	var h := hazard(pos, Vector2(diameter, diameter), true, off_flag, 0.0, kind)
	h.period = period
	if kind == "heart_vein":
		h._beat_t = Hazard.VEIN_WARN + first
	elif kind == "inversion":
		h._fold_t = Hazard.FOLD_WARN + first
	return h


## How many of `flags` are set.
static func count_flags(flags: Array) -> int:
	var n := 0
	for f in flags:
		if GameState.has_flag(str(f)):
			n += 1
	return n
