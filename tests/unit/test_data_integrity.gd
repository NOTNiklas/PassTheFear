extends RefCounted
## Validates every data resource: id conventions, uniqueness and cross-references.
## Rules are documented in documentation/conventions/NAMING.md.

var runner

const ID_PATTERN := "^[a-z][a-z0-9_]*$"
const BEHAVIORS := ["melee_arc", "projectile", "nova", "ground_target", "chain", "dash",
	"leap_slam", "summon", "buff"]
const STATUSES := ["", "burn", "poison", "bleed", "shock", "freeze", "chill", "stun"]
const DAMAGE_TYPES := ["physical", "fire", "cold", "lightning", "chaos"]
const KINDS := {
	"classes": "class_id", "skills": "skill_id", "supports": "support_id", "items": "base_id",
	"affixes": "affix_id", "enemies": "enemy_id", "quests": "quest_id",
}


func _id_ok(id: String) -> bool:
	var re := RegEx.create_from_string(ID_PATTERN)
	return re.search(id) != null


func test_ids_match_files_and_are_unique() -> void:
	for kind in KINDS:
		var field: String = KINDS[kind]
		var seen := {}
		var dir := DirAccess.open("res://data/" + kind)
		runner.check(dir != null, "data folder %s exists" % kind)
		if dir == null:
			continue
		for file in dir.get_files():
			var f := file.trim_suffix(".remap")
			if not f.ends_with(".tres"):
				continue
			var res: Resource = load("res://data/%s/%s" % [kind, f])
			var id := str(res.get(field))
			runner.check(_id_ok(id), "%s/%s: id '%s' is snake_case" % [kind, f, id])
			runner.check(id == f.get_basename(), "%s/%s: id '%s' equals file name" % [kind, f, id])
			runner.check(not seen.has(id), "%s: duplicate id '%s'" % [kind, id])
			seen[id] = true
		runner.check(seen.size() > 0, "%s has entries" % kind)


func test_class_references() -> void:
	for cid in DB.classes:
		var c: ClassDefinition = DB.classes[cid]
		for sid in c.starting_skills:
			runner.check(DB.skills.has(sid), "class %s: skill %s exists" % [cid, sid])
		for iid in c.starting_items:
			runner.check(DB.items.has(iid), "class %s: item %s exists" % [cid, iid])
		runner.check(not DB.passive_tree.get_node_data(c.passive_start).is_empty(),
			"class %s: passive start %s exists" % [cid, c.passive_start])
		runner.check(ResourceLoader.exists(c.model_path), "class %s: model exists" % cid)
	for cid in DB.class_order():
		runner.check(DB.classes.has(cid), "class order entry %s exists" % cid)


func test_skill_references() -> void:
	for sid in DB.skills:
		var s: SkillDefinition = DB.skills[sid]
		runner.check(s.behavior in BEHAVIORS, "skill %s: behaviour %s known" % [sid, s.behavior])
		runner.check(s.status_effect in STATUSES, "skill %s: status %s known" % [sid, s.status_effect])
		runner.check(s.damage_type in DAMAGE_TYPES, "skill %s: damage type %s known" % [sid, s.damage_type])
		for t in s.tags:
			runner.check(t in SkillDefinition.KNOWN_TAGS, "skill %s: tag %s known" % [sid, t])
		runner.check(s.delivery in ["", "sky_fall", "sky_fall_many", "lob"], "skill %s: delivery known" % sid)
		runner.check(s.impact_fraction > 0.0 and s.impact_fraction + s.active_fraction <= 1.0, "skill %s: phases fit" % sid)
		runner.check(s.modifier_slots >= 0 and s.max_level >= 1, "skill %s: slots/levels valid" % sid)
		if s.summon_enemy_id != "":
			runner.check(DB.enemies.has(s.summon_enemy_id), "skill %s: summon %s exists" % [sid, s.summon_enemy_id])
		runner.check(s.display_name != "", "skill %s has a name" % sid)


func test_item_and_affix_references() -> void:
	var item_tags := {}
	for iid in DB.items:
		var it: ItemBase = DB.items[iid]
		for t in it.tags:
			item_tags[t] = true
		if it.item_class == "support":
			runner.check(DB.supports.has(iid.trim_prefix("support_")), "support item %s has a support" % iid)
	for sid in DB.supports:
		runner.check(DB.items.has("support_" + sid), "support %s has an item" % sid)
	for aid in DB.affixes:
		var a: AffixDefinition = DB.affixes[aid]
		runner.check(a.kind in ["prefix", "suffix"], "affix %s: kind" % aid)
		runner.check(a.tiers.size() > 0, "affix %s: has tiers" % aid)
		var any := false
		for t in a.allowed_tags:
			if item_tags.has(t):
				any = true
		runner.check(any, "affix %s: can roll on at least one item" % aid)


func test_enemy_and_quest_references() -> void:
	for eid in DB.enemies:
		var e: EnemyDefinition = DB.enemies[eid]
		runner.check(ResourceLoader.exists(e.model_path), "enemy %s: model exists" % eid)
		runner.check(e.status_effect in STATUSES, "enemy %s: status known" % eid)
		runner.check(e.damage_type in DAMAGE_TYPES, "enemy %s: damage type known" % eid)
	for qid in DB.quests:
		var q: QuestDefinition = DB.quests[qid]
		for p in q.prerequisites:
			runner.check(DB.quests.has(p), "quest %s: prerequisite %s exists" % [qid, p])
		for iid in q.reward_items:
			runner.check(DB.items.has(iid), "quest %s: reward %s exists" % [qid, iid])
		for o in q.objectives:
			var t := str(o.get("target", ""))
			if str(o.get("type")) in ["kill", "kill_boss"] and t != "any":
				runner.check(DB.enemies.has(t), "quest %s: target %s exists" % [qid, t])


func test_passive_tree_links() -> void:
	var ids := {}
	for n in DB.passive_tree.nodes:
		var id := str(n["id"])
		runner.check(not ids.has(id), "passive id %s unique" % id)
		ids[id] = true
	for n in DB.passive_tree.nodes:
		for l in n.get("links", []):
			runner.check(ids.has(str(l)), "passive %s: link %s resolves" % [n["id"], l])
