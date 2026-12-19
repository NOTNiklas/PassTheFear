@tool
class_name LayoutDoor
extends LayoutNode
## VS-01s: a gate (Door) across a 4 m passage. It opens when every flag in `flags` is set and
## `required_item` is held, swinging away from its front (+Z). Built before the navigation bake, so a
## shut gate blocks paths until it opens (a navigation link opens with it).

enum Model { WOOD, IRON, SPHINCTER, THORN, VAULT, SUN }
## FP-09c SPHINCTER: the Hollow Root's organic gate – its flesh petals shrink back into the root ring.
## FP-09f THORN: a living thorn wall (the Mire Matron's island, the Thornheart); it withers like the
## sphincter's petals.
## FP-10c VAULT: the Sunken Crown's round treasure-vault door (rune locks, the Crown Gate); the disc rolls
## aside into the frame.
## FP-11c SUN: the Ember Waste's sun gate (Waste_Gate_Arch); a brass portcullis between the pylons sinks into
## the sand and the sun-wheel on the lintel flares.
const MODELS := ["Gate", "Gate_Iron", "Root_Sphincter", "Blood_Thorn_Wall", "Sunk_Vault_Door", "Waste_Gate_Arch"]

@export var model: Model = Model.WOOD:
	set(v):
		model = v
		refresh_preview()
@export var flags: Array[String] = []:
	set(v):
		flags = v
		refresh_preview()
@export var required_item := ""
## Shown when the player examines the shut gate.
@export_multiline var locked_text := "The gate is shut."
## Shown when it opens ("" = nothing).
@export var open_text := ""


func apply(area: AreaBase) -> Door:
	return area.door(MODELS[model], area.to_local(global_position), rotation.y, flags, required_item, locked_text,
		open_text)


func _build_preview(root: Node3D) -> void:
	var g := LayoutNode.env_model(MODELS[model])
	if g != null:
		root.add_child(g)
	var need := ", ".join(flags)
	if required_item != "":
		need += (" + " if need != "" else "") + required_item
	LayoutNode.preview_label(root, "gate: " + (need if need != "" else "always open"), Color(1.0, 0.7, 0.4), 5.6)
