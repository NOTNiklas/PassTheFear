extends RefCounted
## Validates every data resource: id conventions, uniqueness and cross-references.
## Rules are documented in documentation/conventions/NAMING.md.

var runner

const ID_PATTERN := "^[a-z][a-z0-9_]*$"
const BEHAVIORS := ["melee_arc", "projectile", "nova", "ground_target", "chain", "dash",
	"leap_slam", "summon", "buff", "trap"]
const STACK_RULES := ["strongest", "independent", "stacks"]
const MAGNITUDE_KINDS := ["none", "dps", "slow", "damage_taken", "dot_taken"]
const DAMAGE_TYPES := ["physical", "fire", "cold", "lightning", "chaos"]
const KINDS := {
	"classes": "class_id", "skills": "skill_id", "supports": "support_id", "items": "base_id",
	"affixes": "affix_id", "enemies": "enemy_id", "quests": "quest_id", "status_effects": "status_id",
	"reactions": "reaction_id",
}


func _status_ok(id: String) -> bool:
	return id == "" or DB.status_effects.has(id)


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
		runner.check(c.class_mechanic == "" or c.class_mechanic in ClassMechanic.IDS,
			"class %s: mechanic '%s' known" % [cid, c.class_mechanic])
		if c.roster == "core":
			runner.check(c.class_mechanic != "", "core class %s has a class mechanic" % cid)
			runner.check(c.mechanic_description != "", "core class %s describes its mechanic" % cid)
	for cid in DB.class_order():
		runner.check(DB.classes.has(cid), "class order entry %s exists" % cid)


func test_skill_references() -> void:
	for sid in DB.skills:
		var s: SkillDefinition = DB.skills[sid]
		runner.check(s.behavior in BEHAVIORS, "skill %s: behaviour %s known" % [sid, s.behavior])
		runner.check(_status_ok(s.status_effect), "skill %s: status %s known" % [sid, s.status_effect])
		runner.check(_status_ok(s.extra_status), "skill %s: extra status %s known" % [sid, s.extra_status])
		runner.check(s.vfx_style in SkillVfx.STYLES, "skill %s: vfx style %s known" % [sid, s.vfx_style])
		runner.check(s.ground_shape in ["circle", "line"], "skill %s: ground shape" % sid)
		runner.check(s.ground_shape != "line" or s.line_length > 0.0, "skill %s: line length" % sid)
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
		runner.check(_status_ok(e.status_effect), "enemy %s: status known" % eid)
		runner.check(e.archetype in ["melee", "ranged", "caster", "support", "knight", "ravager", "boss"], "enemy %s: archetype" % eid)
		runner.check(_status_ok(e.support_status), "enemy %s: support status known" % eid)
		runner.check(e.archetype != "support" or e.support_heal_pct > 0.0, "enemy %s: support heals" % eid)
		runner.check(e.damage_type in DAMAGE_TYPES, "enemy %s: damage type known" % eid)
	for qid in DB.quests:
		var q: QuestDefinition = DB.quests[qid]
		for p in q.prerequisites:
			runner.check(DB.quests.has(p), "quest %s: prerequisite %s exists" % [qid, p])
		for iid in q.reward_items:
			runner.check(DB.items.has(iid), "quest %s: reward %s exists" % [qid, iid])
		for iid in q.reward_rare_items:
			runner.check(DB.items.has(iid) and DB.item(iid).slot != "", "quest %s: rare reward %s is equipment" % [qid, iid])
		for o in q.objectives:
			var t := str(o.get("target", ""))
			if PENDING.has(t) and not DB.quest_items.has(t) and not SceneRouter.AREAS.has(t):
				continue  # FP-10f content built in a parallel block (see PENDING)
			if str(o.get("type")) in ["kill", "kill_boss"] and t != "any":
				runner.check(DB.enemies.has(t), "quest %s: target %s exists" % [qid, t])
			runner.check(str(o.get("type")) in OBJECTIVE_TYPES, "quest %s: objective type %s known" % [qid, o.get("type")])
			if str(o.get("type")) == "enter":
				runner.check(SceneRouter.AREAS.has(t), "quest %s: area %s exists" % [qid, t])
			if str(o.get("type")) == "item":
				runner.check(DB.quest_item(t) != null, "quest %s: quest item %s exists" % [qid, t])
		runner.check(q.kind in ["main", "side"], "quest %s: kind" % qid)
		runner.check(q.giver == "" or DB.npc(q.giver) != null, "quest %s: giver %s exists" % [qid, q.giver])
		runner.check(q.turn_in == "" or DB.npc(q.turn_in) != null, "quest %s: turn-in %s exists" % [qid, q.turn_in])
		var choice_ids := {}
		for c in q.choices:
			runner.check(str(c.get("id", "")) != "" and not choice_ids.has(c["id"]), "quest %s: choice id unique" % qid)
			choice_ids[str(c.get("id", ""))] = true
			runner.check(str(c.get("flag", "")) != "" and str(c.get("text", "")) != "", "quest %s: choice %s has flag and text" % [qid, c.get("id")])
			for iid in c.get("reward_items", []):
				runner.check(DB.items.has(iid), "quest %s: choice reward %s exists" % [qid, iid])
	# VS-03: NPC dialogue trees resolve (topics → nodes, options → nodes)
	for nid in ["captain_marr", "hesk", "caddoc", "tamsin", "seren", "oriel"]:
		var d := DB.npc(nid)
		runner.check(d != null, "npc %s defined" % nid)
		if d == null:
			continue
		for t in d.topics:
			runner.check(d.dialogue.has(str(t.get("node", ""))), "npc %s: topic node %s exists" % [nid, t.get("node")])
		for node_id in d.dialogue:
			for o in d.dialogue[node_id].get("options", []):
				var nx := str(o.get("next", ""))
				runner.check(nx == "" or d.dialogue.has(nx), "npc %s: option %s → %s exists" % [nid, node_id, nx])
		for qid in d.quest_lines:
			runner.check(DB.quests.has(qid), "npc %s: quest line for %s exists" % [nid, qid])


const OBJECTIVE_TYPES := ["kill", "kill_boss", "reach", "collect", "talk", "interact", "event", "item", "enter"]
## FP-10g/h: quest targets owned by the parallel FP-10f block (the Tide Archive, the Pearl Vaults, Corallith).
## Q13 names them before they exist on this branch; once they exist they are checked like every other target.
const PENDING := ["tide_archive", "pearl_seal"]


func test_passive_tree_links() -> void:
	var ids := {}
	for n in DB.passive_tree.nodes:
		var id := str(n["id"])
		runner.check(not ids.has(id), "passive id %s unique" % id)
		ids[id] = true
	for n in DB.passive_tree.nodes:
		for l in n.get("links", []):
			runner.check(ids.has(str(l)), "passive %s: link %s resolves" % [n["id"], l])


func test_status_effect_definitions() -> void:
	runner.check(DB.status_effects.size() >= 12, "at least 12 status effects defined")
	for id in ["burn", "poison", "bleed", "chill", "freeze", "stun", "shock", "mark_shadow", "mark_blood",
			"mark_soul"]:
		runner.check(DB.status_effects.has(id), "status %s defined" % id)
	for id in DB.status_effects:
		var sd: StatusEffectData = DB.status_effects[id]
		runner.check(sd.stack_rule in STACK_RULES, "status %s: stack rule %s" % [id, sd.stack_rule])
		runner.check(sd.magnitude_kind in MAGNITUDE_KINDS, "status %s: magnitude kind" % id)
		runner.check(sd.max_stacks >= 1, "status %s: max_stacks >= 1" % id)
		runner.check(sd.default_duration > 0.0, "status %s: positive duration" % id)
		runner.check(sd.dot_type == "" or sd.dot_type in DAMAGE_TYPES, "status %s: dot type" % id)
		runner.check(sd.dot_type == "" or sd.magnitude_kind == "dps", "status %s: DoT needs dps" % id)
		runner.check(not sd.tags.is_empty(), "status %s: has tags" % id)
		runner.check(sd.display_name != "", "status %s: display name" % id)


func test_reaction_definitions() -> void:
	runner.check(DB.reactions.size() >= 3, "at least three reactions (acceptance)")
	for id in DB.reactions:
		var r: ReactionData = DB.reactions[id]
		runner.check(r.trigger in ["hit", "status_applied", "critical_hit"], "reaction %s: trigger %s" % [id, r.trigger])
		runner.check(r.effect in ["burst", "zone"], "reaction %s: effect" % id)
		runner.check(r.damage_type in DAMAGE_TYPES, "reaction %s: damage type" % id)
		runner.check(not r.required_statuses.is_empty(), "reaction %s: needs required statuses" % id)
		if r.trigger == "hit":
			runner.check(not r.trigger_damage_types.is_empty(), "reaction %s: hit trigger types" % id)
			for t in r.trigger_damage_types:
				runner.check(t in DAMAGE_TYPES, "reaction %s: trigger type %s" % [id, t])
		elif r.trigger == "status_applied":
			runner.check(not r.trigger_statuses.is_empty(), "reaction %s: trigger statuses" % id)
		for sid in r.required_statuses + r.trigger_statuses + r.consumes:
			runner.check(DB.status_effects.has(sid), "reaction %s: status %s exists" % [id, sid])
		runner.check(_status_ok(r.apply_status), "reaction %s: applied status exists" % id)
		runner.check(r.effect != "zone" or (r.zone_duration > 0.0 and r.zone_tick > 0.0), "reaction %s: zone timing" % id)
		runner.check(r.cooldown > 0.0, "reaction %s: positive cooldown (loop safety)" % id)
		runner.check(r.max_chain_depth <= CombatEvents.MAX_DEPTH, "reaction %s: chain depth within guard" % id)


func test_skill_modifier_definitions() -> void:
	var families := {}
	for id in DB.supports:
		var sp: SupportDefinition = DB.supports[id]
		runner.check(sp.family in SupportDefinition.FAMILIES, "modifier %s: family %s" % [id, sp.family])
		families[sp.family] = true
		for b in sp.allowed_behaviors:
			runner.check(b in BEHAVIORS, "modifier %s: behaviour %s" % [id, b])
		match sp.family:
			"morph":
				# FP-08: a morph either changes the behaviour or reshapes the delivery (a field that walks / lingers)
				var reshapes: bool = sp.modifiers.has("ground_travel") or sp.modifiers.has("ground_linger")
				runner.check(sp.behavior_override in BEHAVIORS or (sp.behavior_override == "" and reshapes),
					"modifier %s: morph target" % id)
				runner.check(not sp.allowed_behaviors.has(sp.behavior_override), "modifier %s: morph changes behaviour" % id)
				runner.check(sp.behavior_override != "nova" or sp.morph_radius > 0.0, "modifier %s: nova radius" % id)
				runner.check(sp.behavior_override != "projectile" or (sp.morph_speed > 0.0 and sp.morph_range > 0.0),
					"modifier %s: projectile speed/range" % id)
			"element":
				runner.check(sp.damage_type_override == "" or sp.damage_type_override in DAMAGE_TYPES,
					"modifier %s: element type" % id)
				runner.check(_status_ok(sp.adds_status), "modifier %s: added status exists" % id)
				runner.check(sp.damage_type_override != "" or sp.adds_status != "", "modifier %s: does something" % id)
			"trigger":
				runner.check(sp.trigger_event in SupportDefinition.TRIGGER_EVENTS, "modifier %s: trigger event" % id)
				runner.check(sp.trigger_cooldown >= 0.5, "modifier %s: trigger cooldown >= 0.5 s" % id)
			"echo":
				runner.check(sp.echo_count >= 1 and sp.echo_count <= 3, "modifier %s: echo count 1-3" % id)
				runner.check(sp.echo_mult > 0.0 and sp.echo_mult <= 1.0, "modifier %s: echo damage" % id)
			"sacrifice":
				runner.check(sp.sacrifice_life_pct > 0.0 and sp.sacrifice_life_pct < 50.0, "modifier %s: life cost" % id)
		runner.check(DB.items.has("support_" + id), "modifier %s: has a gem item" % id)
		for sid in sp.required_skills:
			runner.check(DB.skill(sid) != null, "modifier %s: signature skill %s exists" % [id, sid])
			runner.check(sp.incompatibility(DB.skill(sid)) == "", "modifier %s fits its own skill %s" % [id, sid])
	for f in SupportDefinition.FAMILIES:
		runner.check(families.has(f), "family %s has at least one modifier" % f)


const BOSS_PATTERNS := ["cleave", "slam", "rifts", "leap", "volley"]


func test_boss_and_elite_definitions() -> void:
	runner.check(DB.bosses.size() >= 1, "at least one boss definition")
	for id in DB.bosses:
		var b: BossData = DB.bosses[id]
		var ed := DB.enemy(id)
		runner.check(ed != null and ed.archetype == "boss", "boss %s: enemy with archetype boss" % id)
		runner.check(b.engage_range > 0.0, "boss %s: engage range" % id)
		for sid in b.immune_statuses:
			runner.check(DB.status_effects.has(sid), "boss %s: immune status %s exists" % [id, sid])
		for iid in b.guaranteed_items:
			runner.check(DB.items.has(iid), "boss %s: guaranteed item %s exists" % [id, iid])
		var phases := DB.phases_of(id)
		runner.check(phases.size() >= 1 and phases[0].phase_index == 1, "boss %s: has phase 1" % id)
		var last := 1.01
		for i in phases.size():
			var ph: BossPhaseData = phases[i]
			runner.check(ph.phase_index == i + 1, "boss %s: phases numbered 1..n" % id)
			runner.check(ph.life_threshold < last, "boss %s: thresholds strictly decreasing" % id)
			last = ph.life_threshold
			runner.check(not ph.patterns.is_empty(), "phase %s: has patterns" % ph.phase_id)
			for pat in ph.patterns:
				runner.check(pat in BOSS_PATTERNS, "phase %s: pattern %s known" % [ph.phase_id, pat])
			runner.check(ph.ranged_pattern == "" or ph.ranged_pattern in BOSS_PATTERNS, "phase %s: ranged pattern" % ph.phase_id)
			runner.check(ph.speed_mult > 0.3 and ph.speed_mult <= 1.5, "phase %s: speed mult" % ph.phase_id)
			runner.check(ph.summon_count == 0 or DB.enemies.has(ph.summon_enemy_id), "phase %s: summon exists" % ph.phase_id)
	for pid in DB.boss_phases:
		runner.check(DB.bosses.has(DB.boss_phases[pid].boss_id), "phase %s belongs to a boss" % pid)
	runner.check(DB.elite_modifiers.size() >= 4, "at least four elite modifiers")
	for id in DB.elite_modifiers:
		var m: EliteModifierData = DB.elite_modifiers[id]
		runner.check(m.display_name != "" and m.description != "", "elite %s: name/description" % id)
		runner.check(m.windup_mult >= 0.6 and m.windup_mult <= 1.2, "elite %s: windup mult fair" % id)
		runner.check(_status_ok(m.hit_status), "elite %s: hit status exists" % id)
		runner.check(m.death_explosion_radius <= 0.0 or m.death_explosion_delay >= 0.5,
			"elite %s: death explosion telegraphed >= 0.5 s" % id)
		runner.check(m.death_explosion_type == "" or m.death_explosion_type in DAMAGE_TYPES, "elite %s: type" % id)
		var does := not m.stats.is_empty() or m.windup_mult != 1.0 or m.hit_status != "" or m.death_explosion_radius > 0.0
		runner.check(does, "elite %s: does something" % id)


## Master Plan §34 affix list (stat ids) and Day 13 item data rules.
const PLAN_PREFIX_STATS := ["life", "damage_spell", "damage_physical", "minion_life", "armor", "res_all"]
const PLAN_SUFFIX_STATS := ["attack_speed", "crit_chance", "move_speed", "mana_regen", "status_duration", "cooldown_recovery"]


func test_itemization_definitions() -> void:
	var by_kind := {"prefix": {}, "suffix": {}}
	for id in DB.affixes:
		var a: AffixDefinition = DB.affixes[id]
		by_kind[a.kind][a.stat] = true
		runner.check(a.min_rarity >= 1 and a.min_rarity <= ItemInstance.Rarity.EPIC, "affix %s: min rarity 1..3" % id)
	for st in PLAN_PREFIX_STATS:
		runner.check(by_kind["prefix"].has(st), "plan prefix %s exists" % st)
	for st in PLAN_SUFFIX_STATS:
		runner.check(by_kind["suffix"].has(st), "plan suffix %s exists" % st)
	var artifacts := 0
	var legendaries := 0
	for id in DB.items:
		var b: ItemBase = DB.items[id]
		if b.slot == "artifact":
			artifacts += 1
			runner.check(b.item_class == "artifact" and b.tags.has("artifact"), "artifact %s: class and tag" % id)
		if b.slot != "":
			runner.check(b.slot in Inventory.SLOTS or b.slot == "ring", "item %s: slot %s exists" % [id, b.slot])
		for eid in b.legendary_effects:
			runner.check(LegendaryEffects.EFFECTS.has(eid), "item %s: effect %s known" % [id, eid])
			runner.check(b.tags.has("unique"), "item %s: legendary effects only on legendary bases" % id)
		if not b.legendary_effects.is_empty():
			legendaries += 1
	runner.check(artifacts >= 3, "at least three artifact bases")
	runner.check(legendaries >= 2, "at least two legendaries with effects")
	var any_artifact_affix := false
	for id in DB.affixes:
		any_artifact_affix = any_artifact_affix or DB.affixes[id].allowed_tags.has("artifact")
	runner.check(any_artifact_affix, "artifacts can roll affixes")


func test_crafting_definitions() -> void:
	runner.check(DB.recipes.size() >= 6, "at least six recipes")
	var used := {}
	for id in DB.recipes:
		var r: CraftingRecipeData = DB.recipes[id]
		runner.check(r.operation in CraftingRecipeData.OPERATIONS, "recipe %s: operation %s" % [id, r.operation])
		runner.check(r.workshop in CraftingRecipeData.WORKSHOPS, "recipe %s: workshop" % id)
		runner.check(r.min_rarity <= r.max_rarity and r.max_rarity <= ItemInstance.Rarity.EPIC, "recipe %s: rarity range" % id)
		runner.check(not r.inputs.is_empty(), "recipe %s: costs something" % id)
		for mid in r.inputs:
			var b := DB.item(mid)
			runner.check(b != null and b.item_class == "material", "recipe %s: input %s is a material" % [id, mid])
			runner.check(int(r.inputs[mid]) > 0, "recipe %s: positive quantity" % id)
			used[mid] = true
	for row in CraftingService.SALVAGE:
		for mid in row:
			runner.check(DB.items.has(mid), "salvage material %s exists" % mid)
	for mid in LootGenerator.MATERIAL_WEIGHTS:
		runner.check(DB.items.has(mid), "material %s exists" % mid)
		runner.check(used.has(mid), "material %s is used by a recipe" % mid)
