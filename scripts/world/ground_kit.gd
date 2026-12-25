class_name GroundKit
extends RefCounted
## Materials for large ground patches (AreaBase.ground_patch, LayoutGround), VS-01s; Ashmark textures
## and the anti-tiling ground shader, VS-01k.
##
## Every id uses `shaders/ground.gdshader`: the texture is projected from above in world space (one
## tile = `tile` metres), sampled twice with a rotated copy and varied by a 64 m macro map, so patches
## of any size and rotation tile seamlessly and the 8 m repeat does not show. Textures come from
## `blender/environment/build_ground.py` (assets/environment/ground/T_Ground_<texture>_{C,N[,E]}.png).
##
## The ids are the region's ground vocabulary used by layouts; an id names a look (texture + tint +
## settings), several ids may share one texture. Never rename an id, add a new one instead.

const DIR := "res://assets/environment/ground/"
const SHADER := preload("res://shaders/ground.gdshader")
## VS-01c: the same look with a soft, noisy border (alpha scissor), for patches laid over other ground.
const EDGE_SHADER := preload("res://shaders/ground_edge.gdshader")
const MACRO := "res://assets/environment/ground/T_Ground_macro.png"

## id -> texture (T_Ground_<texture>), tile size in metres, tint, optional normal strength,
## roughness and emission (energy, pulse).
const MATERIALS := {
	# Cinder Fields: grey ash with charcoal, burned grass, ember pits
	"ash": {"texture": "ash", "tile": 8.0, "tint": Color(1, 1, 1)},
	"scorch": {"texture": "scorch", "tile": 8.0, "tint": Color(1, 1, 1)},
	"embers": {"texture": "embers", "tile": 6.0, "tint": Color(1, 1, 1), "emission": 1.6, "pulse": 0.35},
	# roads, paths, the village and the keep yard
	"dirt": {"texture": "dirt", "tile": 8.0, "tint": Color(0.92, 0.88, 0.82)},
	"road": {"texture": "dirt", "tile": 6.0, "tint": Color(0.78, 0.74, 0.7), "normal": 1.2},
	"cobble": {"texture": "cobble", "tile": 8.0, "tint": Color(1, 1, 1), "normal": 1.1, "roughness": 0.88},
	"stone": {"texture": "cobble", "tile": 10.0, "tint": Color(0.86, 0.86, 0.9), "normal": 1.0, "roughness": 0.9},
	# Ashmark Mines
	"gravel": {"texture": "gravel", "tile": 6.0, "tint": Color(1, 1, 1), "normal": 1.1},
	# outskirts: grass that survived the burning (the spike's forest floor id)
	"forest": {"texture": "scorch", "tile": 7.0, "tint": Color(0.95, 1.08, 0.9)},
	# VS-01c, Ashfall Camp: trodden, ash-dulled earth; small setts for a square; chapel flagstones
	"earth": {"texture": "dirt", "tile": 7.0, "tint": Color(0.7, 0.66, 0.68), "normal": 1.1},
	"setts": {"texture": "cobble", "tile": 3.4, "tint": Color(0.8, 0.78, 0.78), "normal": 1.25, "roughness": 0.86},
	"flagstone": {"texture": "cobble", "tile": 5.5, "tint": Color(0.74, 0.72, 0.74), "normal": 1.1, "roughness": 0.9},
	# FP-09b, the Bloodwood (REGION_BLOODWOOD.md §8.1): moss and red litter, blood-soaked earth, bog, sap pools,
	# the Hollow Root's flesh floor; Thornwatch's paths reuse "dirt"/"earth"
	"moss": {"texture": "moss", "tile": 8.0, "tint": Color(1, 1, 1)},
	"bloodsoil": {"texture": "bloodsoil", "tile": 8.0, "tint": Color(1, 1, 1)},
	"bog": {"texture": "bog", "tile": 8.0, "tint": Color(1, 1, 1), "roughness": 0.35, "normal": 0.8},
	"sap": {"texture": "sap", "tile": 6.0, "tint": Color(1, 1, 1), "roughness": 0.2, "emission": 0.3, "pulse": 0.25},
	"flesh": {"texture": "flesh", "tile": 9.0, "tint": Color(1, 1, 1), "roughness": 0.55, "emission": 0.8, "pulse": 0.4},
	"leaf_path": {"texture": "bloodsoil", "tile": 6.0, "tint": Color(0.95, 0.85, 0.8), "normal": 1.2},
	# FP-10c, the Sunken Crown (REGION_SUNKEN_CROWN.md §7): drowned flagstones, tidal sand, stranded kelp, a film
	# of shallow water (glossy, lay it under currents); Saltmere's cliff-top turf and lanes
	"wet_flagstone": {"texture": "wetstone", "tile": 7.0, "tint": Color(1, 1, 1), "roughness": 0.5, "normal": 1.1},
	"tidal_sand": {"texture": "tidesand", "tile": 8.0, "tint": Color(0.7, 0.7, 0.68), "roughness": 0.85},
	"kelp_mat": {"texture": "kelpmat", "tile": 7.0, "tint": Color(1, 1, 1), "roughness": 0.45},
	"shallows": {"texture": "shallows", "tile": 9.0, "tint": Color(1, 1, 1), "roughness": 0.08, "normal": 0.7},
	"cliff_turf": {"texture": "scorch", "tile": 7.0, "tint": Color(0.88, 0.9, 0.84)},
	"salt_lane": {"texture": "dirt", "tile": 6.0, "tint": Color(0.82, 0.84, 0.86), "normal": 1.2},
	# FP-11b, the Ember Waste (REGION_EMBER_WASTE.md §8.1): rippled dune sand, warm volcanic ash, basalt column
	# tops, cracked glowing lava crust; temple flagstones of sun-baked sandstone
	"dune_sand": {"texture": "dunesand", "tile": 9.0, "tint": Color(1, 1, 1), "roughness": 0.92},
	"waste_ash": {"texture": "ash", "tile": 8.0, "tint": Color(0.86, 0.8, 0.76)},
	"basalt": {"texture": "basalt", "tile": 7.0, "tint": Color(1, 1, 1), "roughness": 0.8, "normal": 1.1},
	"lava_crust": {"texture": "lavacrust", "tile": 7.0, "tint": Color(1, 1, 1), "roughness": 0.7, "emission": 1.6, "pulse": 0.3},
	"sun_flagstone": {"texture": "cobble", "tile": 6.0, "tint": Color(1.15, 0.9, 0.68), "normal": 1.1, "roughness": 0.9},
	# FP-12b, the City of Echoes (REGION_CITY_OF_ECHOES.md §8.1): Ostravel's granite street setts, the Archive's
	# veined marble slabs, settled grey dust with lost pages; old courtyard flagstones in a cool grey
	"echo_cobble": {"texture": "citycobble", "tile": 6.0, "tint": Color(1, 1, 1), "normal": 1.1, "roughness": 0.8},
	"echo_marble": {"texture": "marble", "tile": 8.0, "tint": Color(1, 1, 1), "roughness": 0.35, "normal": 0.8},
	"echo_dust": {"texture": "dust", "tile": 8.0, "tint": Color(1, 1, 1), "roughness": 0.95},
	"echo_flagstone": {"texture": "cobble", "tile": 6.0, "tint": Color(0.78, 0.8, 0.92), "normal": 1.1, "roughness": 0.85},
	# FP-13b, the Rift (REGION_THE_RIFT.md §8.1): blue-black void rock with violet-lit fissures, crystal-studded rock,
	# the abyss edge (a starfield that glows on its own: lay it where the ground falls away), and the Meridian
	# observatory's old paving in a cold blue-grey
	"rift_rock": {"texture": "voidrock", "tile": 7.0, "tint": Color(1, 1, 1), "normal": 1.1, "roughness": 0.75, "emission": 0.9, "pulse": 0.25},
	"rift_crystal": {"texture": "riftcrystal", "tile": 6.0, "tint": Color(1, 1, 1), "roughness": 0.35, "emission": 1.3, "pulse": 0.3},
	"rift_abyss": {"texture": "starfield", "tile": 12.0, "tint": Color(0.55, 0.55, 0.68), "roughness": 0.25, "normal": 0.2, "emission": 0.75, "pulse": 0.12},
	"rift_flagstone": {"texture": "cobble", "tile": 6.0, "tint": Color(0.68, 0.7, 0.92), "normal": 1.1, "roughness": 0.85},
	# FP-14b, the Heart Beneath the World (REGION_HEART_BENEATH.md §8.1): primeval stone with ash-blood veins glowing
	# through (a slow heartbeat pulse), the fossil strata of the bone chambers, and the Hearthbound's paving in a
	# warm ash-brown
	"heart_ashvein": {"texture": "ashvein", "tile": 8.0, "tint": Color(1, 1, 1), "normal": 1.1, "roughness": 0.8, "emission": 1.1, "pulse": 0.35},
	"heart_fossil": {"texture": "fossilbed", "tile": 7.0, "tint": Color(1, 1, 1), "normal": 1.0, "roughness": 0.85},
	"heart_flagstone": {"texture": "cobble", "tile": 6.0, "tint": Color(0.86, 0.74, 0.66), "normal": 1.1, "roughness": 0.85},
}

static var _cache: Dictionary = {}
static var _edge_cache: Dictionary = {}


static func has(id: String) -> bool:
	return MATERIALS.has(id)


## Path of one texture map ("C" colour, "N" normal, "E" emission) of ground id `id`.
static func texture_path(id: String, map: String) -> String:
	return DIR + "T_Ground_%s_%s.png" % [MATERIALS[id]["texture"], map]


## The shared material for ground id `id` (an unknown id falls back to "stone" and logs once).
static func material(id: String) -> ShaderMaterial:
	if _cache.has(id):
		return _cache[id]
	var key := id
	if not MATERIALS.has(id):
		Log.warn("world", "unknown ground material '%s', using stone" % id)
		key = "stone"
	var d: Dictionary = MATERIALS[key]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("albedo_tex", load(texture_path(key, "C")))
	m.set_shader_parameter("normal_tex", load(texture_path(key, "N")))
	m.set_shader_parameter("macro_tex", load(MACRO))
	m.set_shader_parameter("tint", d["tint"])
	m.set_shader_parameter("tile", float(d["tile"]))
	m.set_shader_parameter("normal_strength", float(d.get("normal", 1.0)))
	m.set_shader_parameter("roughness", float(d.get("roughness", 0.95)))
	if d.has("emission"):
		m.set_shader_parameter("emission_tex", load(texture_path(key, "E")))
		m.set_shader_parameter("emission_energy", float(d["emission"]))
		m.set_shader_parameter("emission_pulse", float(d.get("pulse", 0.0)))
	_cache[id] = m
	return m


## VS-01c: material for one patch of `size` metres whose border fades out over `edge` metres along a
## noisy line (ground_edge.gdshader). Patches of the same id, size and edge share one material.
## `edge` <= 0 returns the plain shared material.
static func patch_material(id: String, size: Vector2, edge: float) -> ShaderMaterial:
	if edge <= 0.0:
		return material(id)
	var key := "%s|%.2f|%.2f|%.2f" % [id, size.x, size.y, edge]
	if _edge_cache.has(key):
		return _edge_cache[key]
	var m := material(id).duplicate() as ShaderMaterial
	m.shader = EDGE_SHADER
	m.set_shader_parameter("patch_size", size)
	m.set_shader_parameter("edge_width", minf(edge, minf(size.x, size.y) * 0.5))
	_edge_cache[key] = m
	return m
