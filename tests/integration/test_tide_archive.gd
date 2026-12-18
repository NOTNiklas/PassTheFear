extends RefCounted
## FP-10f: the Tide Archive and the Pearl Vaults (REGION_SUNKEN_CROWN §4.4, §4.5) and Corallith.
## - layouts: every marker points at existing content; routing (levels 13/14, hub Saltmere), ambience and
##   loading art;
## - the portal chain Causeway → Archive → Vaults and back, and the Vaults' way home to Saltmere;
## - the Archive: waypoint, whirlpools and aisle currents, the Reading Pool ambush, rune obelisks A and B
##   opening the Sealed Stair (one is not enough), the rune vault (`archive_vault`);
## - Corallith: enemy, boss and phase data per the §4.5 table, the reused HQ model with its tint;
## - the Pearl Vaults: three vault halls (treasure, two Crownguard packs, two bonus chests), Corallith in the
##   Warden's Hall; its defeat sets `corallith_defeated`, drops the Pearl Seal, opens the great vault door
##   and the portal home; the reward chest rolls a guaranteed rare.

const SLOT := 98  # never the player's save slots
const FLAGS := ["archive_obelisk_a", "archive_obelisk_b", "archive_vault", "archive_reading_pool",
	"corallith_defeated"]

var runner
var _stubs: Array = []
var _prev_slot := 0


class StubArea extends AreaBase:
	func _ready() -> void:
		pass


class ArchiveStub extends "res://scripts/world/tide_archive.gd":
	func _ready() -> void:
		pass


class VaultsStub extends "res://scripts/world/pearl_vaults.gd":
	func _ready() -> void:
		pass


func _frames(n: int) -> void:
	for i in n:
		await runner.get_tree().physics_frame


func _begin(name: String) -> void:
	_prev_slot = GameState.save_slot
	GameState.save_slot = SLOT
	GameState.new_character("warden", name)


func _cleanup() -> void:
	for s in _stubs:
		if is_instance_valid(s):
			s.queue_free()
	_stubs.clear()
	for f in FLAGS:
		GameState.set_flag(f, false)
	GameState.save_slot = _prev_slot
	for f in ["user://saves/slot_%d.json" % SLOT, "user://saves/slot_%d.json.bak" % SLOT]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	await _frames(2)


func _layout_of(area_id: String) -> AreaLayout:
	var scene: Node = (load(SceneRouter.AREAS[area_id]["scene"]) as PackedScene).instantiate()
	var lay := scene.get_node("Layout") as AreaLayout
	scene.remove_child(lay)
	scene.free()
	return lay


func _setup(a: AreaBase, area_id: String) -> void:
	a.area_id = area_id
	a.area_level = SceneRouter.area_level(area_id)
	runner.add_child(a)
	_stubs.append(a)
	a.env = Environment.new()
	a.sun = DirectionalLight3D.new()
	a.add_child(a.sun)
	a.props = Node3D.new()
	a.add_child(a.props)
	a.actors = Node3D.new()
	a.add_child(a.actors)
	var lay := _layout_of(area_id)
	a.add_child(lay)
	a.layout = lay


func _build(a: AreaBase) -> Dictionary:
	a.layout.apply_spawns(a)
	a.layout.apply_build(a)
	var res := a.layout.apply_populate(a)
	a.layout_result = res
	a.populate()
	return res


func _interactables(a: AreaBase, kind: String) -> Array:
	var out: Array = []
	for c in a.props.get_children():
		if c is Interactable and c.kind == kind:
			out.append(c)
	return out


func _portals(a: AreaBase) -> Array:
	var out: Array = []
	for p in _interactables(a, "portal"):
		out.append([p.target_area, p.target_spawn])
	return out


func _count_enemies(res: Dictionary) -> int:
	var n := 0
	for id in res["encounters"]:
		n += (res["encounters"][id] as Array).size()
	return n


# ----------------------------------------------------------------- layouts and routing
func test_markers_routing_and_loading_art() -> void:
	for area_id in ["tide_archive", "pearl_vaults"]:
		var lay := _layout_of(area_id)
		var bad: Array = []
		var n := 0
		var lights := 0
		for m in lay.markers():
			n += 1
			if m is LayoutLight:
				lights += 1
			if m is LayoutProp and not ResourceLoader.exists(AreaBase.env_path(m.env_name)):
				bad.append(m.env_name)
			elif m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and not SceneRouter.AREAS.has(m.target_area):
				bad.append("portal→" + m.target_area)
			elif m is LayoutGround and not GroundKit.has(m.ground):
				bad.append("ground " + m.ground)
			elif m is LayoutBoss:
				if DB.enemy(m.enemy_id) == null or DB.boss(m.enemy_id) == null:
					bad.append("boss " + m.enemy_id)
				if m.drop_quest_item != "" and DB.quest_item(m.drop_quest_item) == null:
					bad.append("item " + m.drop_quest_item)
				if not SceneRouter.AREAS.has(m.return_target):
					bad.append("return→" + m.return_target)
			elif m is LayoutEncounter:
				for id in m.enemies:
					if DB.enemy(id) == null:
						bad.append(id)
		runner.check(n > 100, "%s: layout has markers (%d)" % [area_id, n])
		runner.check(bad.is_empty(), "%s: every marker points at existing content %s" % [area_id, str(bad)])
		runner.check(lay.ground_size.x > 0 and lay.bounds.has_area(), "%s: ground and bounds set" % area_id)
		runner.check(lights <= 12, "%s: at most twelve dynamic lights (%d)" % [area_id, lights])
		lay.free()
		runner.check(SceneRouter.hub_of(area_id) == "saltmere", "%s belongs to Saltmere" % area_id)
		runner.check(ResourceLoader.exists("res://assets/ui/loading/%s.jpg" % area_id) and LoadingScreen.art_for(area_id) != null,
			"%s has its own loading art" % area_id)
	runner.check(SceneRouter.area_level("tide_archive") == 13 and SceneRouter.area_level("pearl_vaults") == 14, "levels 13 and 14")
	runner.check(Music.AMBIENCE.get("tide_archive") == "archive" and Music.AMBIENCE.get("pearl_vaults") == "vault",
		"the archive and vault ambience beds")


func test_portal_chain() -> void:
	var cw := _layout_of("causeway")
	var to_archive := false
	var signs := 0
	for m in cw.markers():
		if m is LayoutPoint and m.kind == LayoutPoint.Kind.PORTAL and m.target_area == "tide_archive":
			to_archive = m.target_spawn == "from_causeway"
		if m is LayoutPoint and m.kind == LayoutPoint.Kind.SIGN and String(m.text).contains("too deep to pass"):
			signs += 1
	runner.check(to_archive, "the Causeway's portico stair leads into the Tide Archive")
	runner.check(signs == 0, "the \"too deep to pass\" sign is gone")
	cw.free()
	await _begin("Chain")
	var cws := StubArea.new()
	_setup(cws, "causeway")
	cws.layout.apply_spawns(cws)
	runner.check(cws.spawns.has("from_archive"), "the Causeway lands returning players at the portico")
	var a := ArchiveStub.new()
	_setup(a, "tide_archive")
	_build(a)
	for sp in ["default", "from_causeway", "from_vaults", "waypoint"]:
		runner.check(a.spawns.has(sp), "tide archive spawn point " + sp)
	var ap := _portals(a)
	runner.check(ap.has(["causeway", "from_archive"]) and ap.has(["pearl_vaults", "from_archive"]),
		"the archive: up to the Causeway, down to the Vaults %s" % str(ap))
	var v := VaultsStub.new()
	_setup(v, "pearl_vaults")
	_build(v)
	for sp in ["default", "from_archive", "waypoint"]:
		runner.check(v.spawns.has(sp), "pearl vaults spawn point " + sp)
	runner.check(_portals(v) == [["tide_archive", "from_vaults"]], "the vaults: back up the Sealed Stair %s" % str(_portals(v)))
	await _cleanup()


# ----------------------------------------------------------------- the Tide Archive
func test_archive_obelisks_open_the_sealed_stair() -> void:
	await _begin("Archive")
	var a := ArchiveStub.new()
	_setup(a, "tide_archive")
	var res := _build(a)
	runner.check(_interactables(a, "waypoint").size() == 1, "the portico waypoint")
	var whirls := 0
	var currents := 0
	for h: Hazard in res["hazards"]:
		if h.kind == "whirlpool":
			whirls += 1
		elif h.kind == "current":
			currents += 1
	runner.check(whirls == 3, "the Reading Pool's three whirlpools (%d)" % whirls)
	runner.check(currents == 2, "currents along the scriptorium's aisles (%d)" % currents)
	runner.check(whirls + currents <= 12, "at most twelve water hazards")
	var ev: AreaEvent = res["events"].get("archive_reading_pool")
	runner.check(ev != null and ev.waves.size() == 2 and ev.reward_chest, "the Reading Pool ambush: two waves and a chest")
	if ev != null:
		var ids: Array = []
		for w in ev.waves:
			ids.append_array(Array((w as LayoutEncounter).enemies))
		runner.check(ids.has("brine_bloat") and ids.has("reef_stalker"), "brine bloats and reef stalkers %s" % str(ids))
	var n := _count_enemies(res)
	runner.check(n >= 18 and n <= 60, "packs in the chambers (%d)" % n)
	runner.check(_interactables(a, "chest").size() >= 3, "the scriptorium's chest and the vault's two")
	var obelisks := {}
	var vault_ob: Interactable = null
	for s in _interactables(a, "switch"):
		if s.flag in ["archive_obelisk_a", "archive_obelisk_b"]:
			obelisks[s.flag] = s
			runner.check(s.style == "rune", "%s is a rune obelisk" % s.flag)
		elif s.flag == "archive_vault":
			vault_ob = s
	runner.check(obelisks.size() == 2, "rune obelisks A and B")
	var stair: Door = null
	var vault: Door = null
	for d: Door in res.get("doors", []):
		if Array(d.flags) == ["archive_obelisk_a", "archive_obelisk_b"]:
			stair = d
		elif Array(d.flags) == ["archive_vault"]:
			vault = d
	runner.check(stair != null and stair._disc != null and not stair.is_open, "the Sealed Stair: a shut VAULT door with two rune locks")
	if stair != null and obelisks.size() == 2:
		(obelisks["archive_obelisk_a"] as Interactable).interact(null)
		await _frames(2)
		runner.check(GameState.has_flag("archive_obelisk_a") and not stair.is_open, "one obelisk is not enough")
		runner.check(a.woken_obelisks() == 1, "one rune lock woken")
		(obelisks["archive_obelisk_b"] as Interactable).interact(null)
		await _frames(2)
		runner.check(stair.is_open and stair.link.enabled, "both obelisks open the Sealed Stair")
	runner.check(vault != null and vault._disc != null and not vault.is_open, "the rune vault behind the reading pool")
	runner.check(vault_ob != null and vault_ob.style == "rune", "its hidden obelisk")
	if vault != null and vault_ob != null:
		vault_ob.interact(null)
		await _frames(2)
		runner.check(GameState.has_flag("archive_vault") and vault.is_open, "the hidden obelisk opens the rune vault")
	await _cleanup()


# ----------------------------------------------------------------- Corallith
func test_corallith_data_and_phases() -> void:
	var d := DB.enemy("corallith")
	runner.check(d != null and d.archetype == "boss", "corallith is a boss")
	if d == null:
		return
	runner.check(d.display_name.contains("Vault Warden"), "Corallith, the Vault Warden")
	runner.check(d.base_life > DB.enemy("gnarlmaw").base_life, "tougher than Region II's mini-boss")
	runner.check(d.model_tint != Color(1, 1, 1) and d.model_tint.r > d.model_tint.b, "a coral tint")
	var path := AssetRegistry.resolve("enemy:corallith", d.model_path)
	runner.check(path.ends_with("BOS_SlagOverseer_HQ.glb"), "reuses a rigged HQ model until its own (%s)" % path)
	runner.check(d.model_scale * 2.6 > 3.0, "stands over three metres")
	var b := DB.boss("corallith")
	runner.check(b != null and b.guaranteed_rare >= 1 and b.immune_statuses.has("taunted"), "boss data: a guaranteed rare, no taunt")
	var ph := DB.phases_of("corallith")
	runner.check(ph.size() == 2, "two phases (%d)" % ph.size())
	if ph.size() == 2:
		ph.sort_custom(func(x: BossPhaseData, y: BossPhaseData) -> bool: return x.phase_index < y.phase_index)
		var p1 := ph[0] as BossPhaseData
		var p2 := ph[1] as BossPhaseData
		runner.check(is_equal_approx(p1.life_threshold, 1.0) and p1.patterns.has("cleave") and p1.patterns.has("slam"),
			"phase 1: cleave and slam")
		runner.check(p1.cracks_on_slam and p1.ranged_pattern == "rifts" and p1.rift_count == 3, "phase 1: coral cracks, three rifts at range")
		runner.check(is_equal_approx(p2.life_threshold, 0.5) and p2.ranged_pattern == "leap", "phase 2 below half: leaps at range")
		runner.check(p2.summon_enemy_id == "crownguard" and p2.summon_count == 2, "phase 2 summons two Crownguards")
		runner.check(is_equal_approx(p2.nova_interval, 10.0) and is_equal_approx(p2.nova_radius, 6.0), "the vault-lock pulses every 10 s (r 6)")
		runner.check(is_equal_approx(p2.speed_mult, 0.85), "and fights faster")
	var seal := DB.quest_item("pearl_seal")
	runner.check(seal != null and seal.display_name == "Pearl Seal", "the Pearl Seal quest item")


# ----------------------------------------------------------------- the Pearl Vaults
func test_pearl_vaults_corallith_and_the_great_door() -> void:
	await _begin("Vaults")
	var v := VaultsStub.new()
	_setup(v, "pearl_vaults")
	var res := _build(v)
	runner.check(_interactables(v, "waypoint").size() == 1, "the landing's waypoint")
	var heaps := 0
	for m in v.layout.markers():
		if m is LayoutProp and m.env_name == "Sunk_Treasure":
			heaps += 1
	runner.check(heaps >= 8, "treasure heaped through the halls (%d)" % heaps)
	var guards := 0
	for id in res["encounters"]:
		if String(id).begins_with("crownguard_"):
			guards += 1
			var g: Array = res["encounters"][id]
			runner.check(g.any(func(e: Enemy) -> bool: return e.def.enemy_id == "crownguard"), "%s holds Crownguards" % id)
	runner.check(guards == 2, "two Crownguard packs (%d)" % guards)
	var chests := _interactables(v, "chest")
	runner.check(chests.size() == 3, "two bonus chests and the reward chest (%d)" % chests.size())
	runner.check(v.reward_chest != null and v.reward_chest.guaranteed_rare == 1, "the reward chest guarantees a rare")
	var rare := LootGenerator.roll_rare_or_better(14, GameState.rng, 60.0)
	runner.check(rare != null and rare.rarity >= ItemInstance.Rarity.RARE, "a guaranteed roll is rare or better")
	var bosses: Array = res["bosses"]
	runner.check(bosses.size() == 1 and (bosses[0] as Enemy).def.enemy_id == "corallith", "Corallith waits in the Warden's Hall")
	var door: Door = null
	for d: Door in res.get("doors", []):
		if Array(d.flags) == ["corallith_defeated"]:
			door = d
	runner.check(door != null and door._disc != null and not door.is_open, "the great vault door is shut")
	if door != null:
		runner.check(door.global_position.distance_to(v.reward_chest.global_position) < 12.0, "the reward room lies behind it")
	if bosses.size() == 1:
		var boss := bosses[0] as Enemy
		runner.check(boss.area_level == 15, "Corallith fights at level 15 (%d)" % boss.area_level)
		boss.defeated.emit(boss)
		await _frames(2)
		runner.check(GameState.has_flag("corallith_defeated"), "its defeat is remembered")
		var items := _interactables(v, "quest_item")
		runner.check(items.size() == 1 and items[0].item_id == "pearl_seal", "it leaves the Pearl Seal")
		runner.check(door != null and door.is_open, "the great vault door rolls aside")
		await runner.get_tree().create_timer(3.3).timeout
		runner.check(_portals(v).has(["saltmere", "default"]), "the portal home to Saltmere opens %s" % str(_portals(v)))
	await _cleanup()
