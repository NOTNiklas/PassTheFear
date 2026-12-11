extends RefCounted
## Region I characters: the generated Ashmark enemies, bosses and NPCs resolve through the asset
## registry, carry their clip contracts and weapons, and NPCs play Talk when spoken to (A-10).

var runner

const ENEMY_CLIPS := ["Idle", "Run", "Attack", "Hit", "Death"]
const BOSS_CLIPS := ["Idle", "Run", "Attack", "Attack2", "Cast", "Hit", "Death"]
const NPCS := {"captain_marr": "NPC_CaptainMarr_HQ.glb", "hesk": "NPC_Hesk_HQ.glb",
	"tamsin": "NPC_Tamsin_HQ.glb", "caddoc": "NPC_Caddoc_HQ.glb"}


func _restore() -> void:
	AssetRegistry.enabled = true
	AssetRegistry.reload()


func _visual(target: String, fallback: String) -> CharacterVisual:
	var vis := CharacterVisual.new()
	vis.load_model(fallback, 1.0, target)
	return vis


func _attachments(vis: CharacterVisual) -> int:
	return vis.model.find_children("Attach_*", "BoneAttachment3D", true, false).size()


func test_enemies_and_bosses_resolve_with_weapons() -> void:
	AssetRegistry.reload()
	var cases := [
		["enemy:ashbound_knight", "res://assets/enemies/ENM_Skeleton.glb", "ENM_AshboundKnight_HQ.glb", ENEMY_CLIPS + ["Block", "Charge"], 2],
		["boss:slag_overseer", "res://assets/enemies/BOS_HollowKing.glb", "BOS_SlagOverseer_HQ.glb", BOSS_CLIPS, 1],
		["enemy:slag_overseer", "res://assets/enemies/BOS_HollowKing.glb", "BOS_SlagOverseer_HQ.glb", BOSS_CLIPS, 1],
		["boss:ash_king", "res://assets/enemies/BOS_HollowKing.glb", "BOS_AshKing_HQ.glb", BOSS_CLIPS, 1],
		["enemy:ash_king", "res://assets/enemies/BOS_HollowKing.glb", "BOS_AshKing_HQ.glb", BOSS_CLIPS, 1],
	]
	for c in cases:
		var vis := _visual(str(c[0]), str(c[1]))
		runner.check(vis.model_path.ends_with(str(c[2])), "%s loads %s (%s)" % [c[0], c[2], vis.model_path])
		for clip in c[3]:
			runner.check(vis.has(str(clip)), "%s has %s" % [c[0], clip])
		runner.check(_attachments(vis) == int(c[4]), "%s mounts %d weapon(s)" % [c[0], c[4]])
		vis.free()
	AssetRegistry.enabled = false
	var proc := _visual("boss:ash_king", "res://assets/enemies/BOS_HollowKing.glb")
	runner.check(proc.model_path.ends_with("BOS_HollowKing.glb"), "procedural boss when the registry is off")
	runner.check(_attachments(proc) == 0, "no weapon on the procedural boss")
	proc.free()
	_restore()


func test_npc_assets_meet_npc_standard() -> void:
	AssetRegistry.reload()
	runner.check(AssetCheck.STANDARDS.has("npc"), "AssetCheck knows the npc kind")
	for id in NPCS:
		var e := AssetRegistry.entry_for("npc:" + str(id))
		runner.check(not e.is_empty() and str(e.get("kind", "")) == "npc", "npc:%s registered as npc" % id)
		if e.is_empty():
			continue
		runner.check(str(e["path"]).ends_with(str(NPCS[id])), "npc:%s path" % id)
		var probs := AssetCheck.problems(AssetCheck.inspect(str(e["path"])), "npc")
		runner.check(probs.is_empty(), "npc:%s meets the npc standard %s" % [id, probs])


func _area_npc(area: AreaBase, id: String) -> Interactable:
	var it := area.npc(id, Vector3.ZERO)
	return it


func test_npc_hook_plays_talk_and_falls_back() -> void:
	AssetRegistry.reload()
	var area := AreaBase.new()
	area.props = Node3D.new()
	area.add_child(area.props)
	for id in NPCS:
		var it := _area_npc(area, str(id))
		var vis := it.get_node_or_null("Visual") as CharacterVisual
		runner.check(vis != null, "%s has a visual" % id)
		if vis == null:
			continue
		runner.check(vis.model_path.ends_with(str(NPCS[id])), "%s wears its own model (%s)" % [id, vis.model_path])
		runner.check(vis.current == "Idle", "%s idles by default" % id)
		it.used.emit(null)
		runner.check(vis.current == "Talk", "%s talks when spoken to" % id)
		vis.anim.animation_finished.emit(&"Talk")
		runner.check(vis.current == "Idle", "%s returns to Idle after talking" % id)
	# Without the registry the NPC wears its look_class model and simply keeps idling.
	AssetRegistry.enabled = false
	var plain := _area_npc(area, "tamsin")
	var pvis := plain.get_node_or_null("Visual") as CharacterVisual
	runner.check(pvis != null and pvis.model_path.ends_with("CHR_Witch.glb"), "tamsin falls back to the witch model")
	if pvis != null:
		plain.used.emit(null)
		runner.check(pvis.current != "Talk", "class model without Talk keeps idling")
	area.free()
	_restore()
