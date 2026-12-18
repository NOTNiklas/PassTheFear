class_name EnemyLifeBar
extends Node3D
## Billboarded life bar with status pips above an Enemy (split from enemy.gd, Day 11).
## Visible while recently damaged / afflicted, always for magic/rare enemies and minions.

const MAX_PIPS := 6

var enemy: Enemy
var always_visible := false
var timer := 0.0
var name_label: Label3D
var _fill: MeshInstance3D
var _pips: Array[MeshInstance3D] = []


func build(e: Enemy) -> void:
	enemy = e
	var top := e.visual.model_height() if e.visual != null else 0.0
	# a little above the head; the old size formula only for models without mesh bounds
	position.y = top + 0.35 if top > 0.5 else max(2.2, e.body_radius * 4.4) * e.def.model_scale
	var w := 1.1 if e.rarity == Enemy.Rarity.NORMAL else 1.5
	_quad(Vector2(w + 0.06, 0.14), Color(0, 0, 0, 0.75), 0)
	var col := Color(0.85, 0.15, 0.12)
	if e.is_minion:
		col = Color(0.3, 0.9, 0.4)
	elif e.rarity == Enemy.Rarity.MAGIC:
		col = Color(0.35, 0.5, 1.0)
	elif e.rarity == Enemy.Rarity.RARE:
		col = Color(1.0, 0.75, 0.15)
	_fill = _quad(Vector2(w, 0.09), col, 1)
	for i in MAX_PIPS:
		var pip := _quad(Vector2(0.1, 0.1), Color.WHITE, 2)
		pip.position = Vector3(-w * 0.5 + 0.05 + i * 0.13, 0.15, 0.01)
		pip.visible = false
		_pips.append(pip)
	always_visible = e.rarity != Enemy.Rarity.NORMAL or e.is_minion
	if not e.elite_mods.is_empty():
		name_label = Label3D.new()
		name_label.text = e.elite_name()
		name_label.font_size = 28
		name_label.pixel_size = 0.006
		name_label.outline_size = 6
		name_label.no_depth_test = true
		name_label.render_priority = 3
		name_label.modulate = col.lightened(0.3)
		name_label.position = Vector3(0, 0.22, 0.01)
		add_child(name_label)
	e.combatant.status_changed.connect(refresh_pips)
	e.combatant.damaged.connect(func(_a, _t, _c): timer = 4.0)
	visible = false


func _quad(size: Vector2, col: Color, prio: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true
	m.render_priority = prio
	m.albedo_color = col
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func step(delta: float) -> void:
	timer = maxf(0.0, timer - delta)
	visible = (timer > 0.0 or always_visible) and not enemy.combatant.dead
	if not visible:
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		# face the camera manually so the fill can be left-aligned in local space
		global_basis = cam.global_basis
	var r := clampf(enemy.combatant.life_ratio(), 0.0, 1.0)
	var full := (_fill.mesh as QuadMesh).size.x
	_fill.scale.x = maxf(0.001, r)
	_fill.position = Vector3(-full * 0.5 * (1.0 - r), 0.0, 0.005)


## One coloured pip per active status (colour from StatusEffectData).
func refresh_pips() -> void:
	var ids: Array = enemy.combatant.status_list()
	for i in _pips.size():
		var pip := _pips[i]
		pip.visible = i < ids.size()
		if pip.visible:
			var sd := DB.status(ids[i])
			(pip.material_override as StandardMaterial3D).albedo_color = sd.color if sd != null else Color.WHITE
	if not ids.is_empty():
		timer = maxf(timer, 1.0)
