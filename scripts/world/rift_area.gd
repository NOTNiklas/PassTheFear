class_name RiftArea
extends AreaBase
## FP-13e: shared runtime for the Rift's island areas (the Shattered Approach, the Drifting Isles; FP-13f/g may use it).
## Islands float on the abyss; crumbling slabs on causeways between them must never drop a falling player beside the
## causeway (onto its walls or the void beyond), so every crumbling slab of the layout gets a `return_point`: the centre
## of the island nearest to it. A fall then puts the player back on the slab's edge towards that island.


## Screen metres (right, up) → area space (the camera looks at yaw 45°, as RegionComposition.S).
static func screen(q: Vector2) -> Vector3:
	return Vector3((q.x - q.y) * 0.70710678, 0.0, (-q.x - q.y) * 0.70710678)


## Points every crumbling slab of the layout at the nearest of `centres` (screen points; the islands' centres).
func steady_falls(centres: Array) -> int:
	var n := 0
	for h in layout_result.get("hazards", []):
		var hz := h as Hazard
		if hz == null or hz.kind != "crumble":
			continue
		var best := Vector3.INF
		for q in centres:
			var w := to_global(screen(q))
			if best == Vector3.INF or hz.global_position.distance_to(w) < hz.global_position.distance_to(best):
				best = w
		hz.return_point = best
		n += 1
	return n


## A temporary crumbling slab or gravity well raised by the area's script (an event), at area-space `pos`.
func rift_hazard(kind: String, pos: Vector3, diameter: float, off_flag: String, rtn: Vector3 = Vector3.INF) -> Hazard:
	var h := hazard(pos, Vector2(diameter, diameter), true, off_flag, 0.0, kind)
	if kind == "crumble":
		h.return_point = to_global(rtn) if rtn != Vector3.INF else Vector3.INF
	return h
