@tool
class_name LayoutPoint
extends LayoutNode
## A named spot: player spawn, portal, chest, shrine or a service (stash, trader, smithy).
## VS-01s adds the region kinds: WAYPOINT (travel; registers the spawn point "waypoint" 3 m in front),
## SWITCH (lever, bell or beacon that sets `flag`), QUEST_ITEM (`item_id` lying in the world) and
## SIGN (a plaque that shows `text`). Portals can need a world flag and/or a quest item.
## Position and Y rotation come from the node. New kinds are appended, so saved scenes keep their values.

enum Kind { SPAWN, PORTAL, CHEST, SHRINE, STASH, TRADER, SMITHY, WAYPOINT, SWITCH, QUEST_ITEM, SIGN }
## FP-10c: SLUICE (the Sunken Crown's sluice wheel – turned, it stills the currents that share its flag) and
## RUNE (a rune obelisk of the tide-mages – woken, its glyphs light; the rune locks of doors wait on it).
## FP-11c: VALVE (the Ember Waste's forge valve on Waste_Valve – closed, it stills the sandstorms and seals the
## heat vents that share its flag).
## FP-12c: CLOCK (the City of Echoes' great clockwork on Echo_Clock_Gears – restarted, its wheels turn and the
## stilled time that shares its flag runs on), MIRROR (a gallery mirror on Echo_Mirror – turned to catch the
## lamplight, it throws a beam ahead; the mirror locks of doors wait on it) and LAMP (a lamplighters' street lamp
## on Echo_Street_Lamp – lit, its warm flame drives the stilled time back).
## FP-13c: ANCHOR (a Wayfinders' iron anchor on Rift_Anchor – driven, its slack chains draw taut and its lodestone
## burns blue; the gravity wells and crumbling ground that share its flag collapse and steady).
## FP-14c: CLAMP (a Hearthbound vein clamp on Heart_Vein_Clamp – screwed shut, its wheel turns down, its jaws bite
## and its vein goes dark; the heart veins and inversions that share its flag go out and close).
enum SwitchStyle { LEVER, BELL, BEACON, LANTERN, SAC, SLUICE, RUNE, VALVE, CLOCK, MIRROR, LAMP, ANCHOR, CLAMP }
const SERVICE := {Kind.STASH: "stash", Kind.TRADER: "trader", Kind.SMITHY: "smithy"}
const STYLES := ["lever", "bell", "beacon", "lantern", "sac", "sluice", "rune", "valve", "clock", "mirror", "lamp",
	"anchor", "clamp"]
const COLORS := [Color(0.4, 1.0, 0.5), Color(0.5, 0.7, 1.0), Color(1.0, 0.85, 0.3), Color(0.6, 0.9, 1.0),
	Color(0.9, 0.8, 0.6), Color(0.9, 0.8, 0.6), Color(1.0, 0.6, 0.3), Color(0.45, 0.7, 1.0),
	Color(1.0, 0.75, 0.4), Color(1.0, 0.75, 0.3), Color(0.85, 0.8, 0.7)]
## Distance of the waypoint's spawn point in front of the stone (node +Z).
const WAYPOINT_SPAWN := 3.0

@export var kind: Kind = Kind.SPAWN:
	set(v):
		kind = v
		refresh_preview()
## SPAWN: the spawn point name ("default", "from_forest", ...).
@export var spawn_name := "default":
	set(v):
		spawn_name = v
		refresh_preview()
## PORTAL: target area id, the spawn point there and the label shown above the arch.
@export var target_area := "hub":
	set(v):
		target_area = v
		refresh_preview()
@export var target_spawn := "default"
@export var label := "":
	set(v):
		label = v
		refresh_preview()
## PORTAL: only built once this area id is in GameState.unlocked_areas ("" = always).
@export var requires_unlock := ""
@export_group("Region (VS-01s)")
## SWITCH: its look and the world flag it sets.
@export var style: SwitchStyle = SwitchStyle.LEVER:
	set(v):
		style = v
		refresh_preview()
@export var flag := "":
	set(v):
		flag = v
		refresh_preview()
## QUEST_ITEM: the QuestItemDefinition id.
@export var item_id := "":
	set(v):
		item_id = v
		refresh_preview()
## SIGN: the text shown; SWITCH: the line shown when used ("" = default per style).
@export_multiline var text := ""
## PORTAL: needs this world flag and/or quest item; until then it glows red and shows `locked_text`.
@export var requires_flag := ""
@export var requires_item := ""
@export var locked_text := ""
@export_group("Look (VS-01c)")
## PORTAL (VS-01d): "none" = a road exit without the arch. CHEST, SHRINE, STASH, TRADER, SMITHY: "" = the default look, "none" = no model (a kit piece placed
## in the layout is the look, e.g. the smithy building around the anvil), or an ENV model name such as
## "Village_Shrine_Altar" (a kit piece brings its KitCatalog collider).
@export var model := "":
	set(v):
		model = v
		refresh_preview()


func spawn_position(area: AreaBase) -> Vector3:
	if kind == Kind.WAYPOINT:
		return area.to_local(global_position + global_basis.z.normalized() * WAYPOINT_SPAWN)
	return area.to_local(global_position)


## The spawn point name this marker registers ("" = none).
func spawn_key() -> String:
	match kind:
		Kind.SPAWN:
			return spawn_name
		Kind.WAYPOINT:
			return "waypoint"
	return ""


func apply(area: AreaBase) -> Node3D:
	var pos := area.to_local(global_position)
	match kind:
		Kind.PORTAL:
			if requires_unlock != "" and not GameState.unlocked_areas.has(requires_unlock):
				return null
			var p := area.portal(pos, target_area, label if label != "" else SceneRouter.area_name(target_area), target_spawn,
				model)
			p.rotation.y = rotation.y
			if requires_flag != "" or requires_item != "":
				p.required_flag = requires_flag
				p.required_item = requires_item
				p.locked_text = locked_text
				p.refresh_lock_look()
				EventBus.world_flag_changed.connect(p.refresh_lock_look)
				EventBus.quest_item_changed.connect(p.refresh_lock_look)
			return p
		Kind.CHEST:
			return area.chest(pos, rotation.y, model)
		Kind.SHRINE:
			var s := area.shrine(pos, model)
			s.rotation.y = rotation.y
			return s
		Kind.STASH, Kind.TRADER, Kind.SMITHY:
			return area.service_point(SERVICE[kind], pos, rotation.y, model)
		Kind.WAYPOINT:
			return area.waypoint(pos, rotation.y)
		Kind.SWITCH:
			var sw := area.switch(STYLES[style], flag, pos, rotation.y, label)
			sw.use_text = text
			if requires_flag != "" or requires_item != "":
				sw.required_flag = requires_flag
				sw.required_item = requires_item
				sw.locked_text = locked_text
			return sw
		Kind.QUEST_ITEM:
			return area.quest_item_drop(item_id, pos)
		Kind.SIGN:
			var sg := Interactable.new()
			sg.kind = "sign"
			sg.prompt_text = label if label != "" else "Read"
			sg.use_text = text
			area.props.add_child(sg)
			sg.position = pos
			sg.rotation.y = rotation.y
			var g := area.model("Gravestone")
			sg.add_child(g)
			return sg
	return null


func _build_preview(root: Node3D) -> void:
	var caption: String = Kind.keys()[kind].to_lower()
	if model != "" and kind in [Kind.CHEST, Kind.SHRINE, Kind.STASH, Kind.TRADER, Kind.SMITHY]:
		if model != "none":
			var mm := LayoutNode.env_model(model)
			if mm != null:
				root.add_child(mm)
		else:
			LayoutNode.preview_disc(root, 0.5, Color(COLORS[kind], 0.5))
		LayoutNode.preview_label(root, caption, COLORS[kind], 3.2)
		return
	match kind:
		Kind.SPAWN:
			caption = "spawn: " + spawn_name
			LayoutNode.preview_disc(root, 0.6, Color(0.4, 1.0, 0.5, 0.5))
		Kind.PORTAL:
			caption = "portal → %s (%s)" % [target_area, label]
			var arch := LayoutNode.env_model("Arch")
			if arch != null:
				root.add_child(arch)
		Kind.CHEST, Kind.STASH:
			var c := LayoutNode.env_model("Chest")
			if c != null:
				root.add_child(c)
		Kind.SHRINE:
			var g := LayoutNode.env_model("Gravestone")
			if g != null:
				g.scale = Vector3.ONE * 1.8
				root.add_child(g)
		Kind.TRADER:
			var cr := LayoutNode.env_model("Crate")
			if cr != null:
				root.add_child(cr)
		Kind.SMITHY:
			var b := LayoutNode.env_model("Brazier")
			if b != null:
				b.scale = Vector3.ONE * 1.4
				root.add_child(b)
		Kind.WAYPOINT:
			var w := LayoutNode.env_model("Waypoint")
			if w != null:
				root.add_child(w)
			caption = "waypoint"
		Kind.SWITCH:
			var sm := LayoutNode.env_model(AreaBase.SWITCH_MODELS[STYLES[style]])
			if sm != null:
				root.add_child(sm)
			caption = "%s → %s" % [STYLES[style], flag]
		Kind.QUEST_ITEM:
			LayoutNode.preview_disc(root, 0.5, Color(1.0, 0.75, 0.3, 0.5))
			caption = "quest item: " + item_id
		Kind.SIGN:
			var gs := LayoutNode.env_model("Gravestone")
			if gs != null:
				root.add_child(gs)
	LayoutNode.preview_label(root, caption, COLORS[kind], 3.2)
