extends Control
## Title screen: continue / new character (class select with a live 3D preview) / quit.

var preview_vp: SubViewport
var preview_vis: CharacterVisual
var _sway := 0.0
var preview_pivot: Node3D
var class_box: VBoxContainer
var info: RichTextLabel
var name_edit: LineEdit
var selected := ""
var menu: VBoxContainer
var select_root: Control
var settings: SettingsPanel
var _view := Vector2.ZERO


var _foot: Label

func _ready() -> void:
	get_tree().paused = false
	Settings.suspend_ui_scale(true)  # the title screen keeps its full-size layout
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.025, 0.03)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_build_preview()
	var title := UIKit.label("ASHEN COVENANT", 72, UIKit.GOLD)
	UILayout.pin(title, Vector2(80, 70), Vector2(0, 0))
	add_child(title)
	var sub := UIKit.label("A dark-fantasy action RPG", 20, UIKit.DIM)
	UILayout.pin(sub, Vector2(86, 160), Vector2(0, 0))
	add_child(sub)
	menu = VBoxContainer.new()
	UILayout.pin(menu, Vector2(86, 260), Vector2(0, 0))
	menu.custom_minimum_size = Vector2(320, 0)
	menu.add_theme_constant_override("separation", 12)
	add_child(menu)
	if SaveManager.has_save(0):
		menu.add_child(UIKit.button("Continue  —  " + SaveManager.summary(0), _continue, 20))
	menu.add_child(UIKit.button("New Character", _show_select, 20))
	menu.add_child(UIKit.button("Settings", _show_settings, 20))
	menu.add_child(UIKit.button("Quit", func(): get_tree().quit(), 20))
	var foot := UIKit.label(controls_line(InputDevice.pad), 14, UIKit.DIM)
	UILayout.pin(foot, Vector2(86, 850), Vector2(0, 1))
	add_child(foot)
	var ver := UIKit.label("Ashen Covenant  " + GameVersion.label(), 14, UIKit.DIM)
	ver.name = "VersionLabel"
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UILayout.pin(ver, Vector2(1514, 850), Vector2(1, 1))
	add_child(ver)
	_foot = foot
	InputDevice.changed.connect(_on_input_device_changed)
	_build_select()
	settings = SettingsPanel.new()
	settings.visible = false
	settings.set_anchors_preset(Control.PRESET_CENTER)
	settings.position = Vector2(-260, -220)
	add_child(settings)
	settings.closed.connect(func():
		menu.visible = true
		GameUI._focus_first(menu))
	preview(title_class())
	UIKit.focusable(self)
	GameUI._focus_first(menu)


## The class on the title screen: the saved character's, else the first core class (the Warden).
## (It used to be the legacy "warrior", whose primitive placeholder model greeted every player.)
static func title_class() -> String:
	var saved := SaveManager.saved_class(0) if SaveManager.has_save(0) else ""
	if saved != "" and DB.class_def(saved) != null:
		return saved
	return str(DB.class_order()[0])


func _show_settings() -> void:
	menu.visible = false
	settings.visible = true


## The title scene (playable-build pass): a full-screen 3D dusk – the chosen class on a stone
## platform among the ruins of Ashmark, braziers, dead trees, ember sky, fog and drifting embers. The
## left side darkens behind the menu so the buttons stay readable. (It used to be a black screen with
## a model on a disc.)
func _build_preview() -> void:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	preview_vp = SubViewport.new()
	preview_vp.own_world_3d = true
	preview_vp.msaa_3d = Viewport.MSAA_2X
	svc.add_child(preview_vp)
	var world := Node3D.new()
	world.name = "TitleWorld"
	preview_vp.add_child(world)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.025, 0.025, 0.04)
	sm.sky_horizon_color = Color(0.42, 0.14, 0.05)
	sm.sky_curve = 0.09
	sm.ground_bottom_color = Color(0.02, 0.015, 0.015)
	sm.ground_horizon_color = Color(0.3, 0.1, 0.04)
	sm.sun_angle_max = 0.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.42, 0.42)
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.2, 0.09, 0.05)
	env.fog_density = 0.035
	env.fog_sky_affect = 0.35
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	we.environment = env
	world.add_child(we)
	var cam := Camera3D.new()
	cam.position = Vector3(-3.3, 1.75, 7.2)
	cam.fov = 36
	cam.far = 200.0
	world.add_child(cam)
	cam.look_at(Vector3(-1.75, 1.3, 0))
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-28, 40, 0)
	key.light_energy = 0.5
	key.light_color = Color(1.0, 0.72, 0.5)
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 40.0
	world.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-1.2, 2.6, -1.8)
	rim.light_color = Color(0.45, 0.55, 1.0)
	rim.light_energy = 2.2
	rim.omni_range = 6
	world.add_child(rim)
	# ground: ash, with the stone platform the character stands on
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	ground.mesh = pm
	ground.material_override = GroundKit.material("ash")
	world.add_child(ground)
	var floor_mi := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.35
	disc.bottom_radius = 1.5
	disc.height = 0.22
	disc.radial_segments = 10
	floor_mi.mesh = disc
	floor_mi.material_override = GroundKit.material("cobble")
	floor_mi.position.y = 0.0
	world.add_child(floor_mi)
	# the ruins around it (position, yaw, scale)
	var props := [
		["Fort_Wall_Breach", Vector3(-6.0, 0, -12), 0.15, 1.0],
		["Fort_Tower", Vector3(9.0, 0, -20), -0.4, 1.0],
		["Pillar_Broken", Vector3(-4.6, 0, -5.5), 0.6, 0.8],
		["Nature_Tree_Charred_A", Vector3(7.5, 0, -6.0), 1.2, 1.0],
		["Tree_Dead_A", Vector3(-8.5, 0, -8.0), 0.3, 1.1],
		["Gravestone", Vector3(-1.2, 0, -2.6), -0.3, 0.8],
		["Bones", Vector3(1.5, 0, 1.3), 0.4, 0.6],
		["Nature_Cliff_A", Vector3(-18, 0, -30), 0.2, 1.8],
		["Nature_Cliff_B", Vector3(20, 0, -34), -0.5, 1.8],
		["Village_House_Burned", Vector3(-13, 0, -18), 0.7, 1.0],
		["Nature_Shrub_Dead", Vector3(3.6, 0, -1.6), 0.0, 0.8],
	]
	for pr in props:
		var path := AreaBase.env_path(str(pr[0]))
		if not ResourceLoader.exists(path):
			continue
		var m := (load(path) as PackedScene).instantiate() as Node3D
		m.position = pr[1]
		m.rotation.y = float(pr[2])
		m.scale = Vector3.ONE * float(pr[3])
		world.add_child(m)
	for bp in [Vector3(1.55, 0, -1.1), Vector3(-1.5, 0, -1.3)]:
		_title_brazier(world, bp)
	# ash and embers drifting up through the scene
	var embers := CPUParticles3D.new()
	embers.amount = Vfx.amount(90)
	embers.lifetime = 7.0
	embers.preprocess = 7.0
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(9, 0.5, 6)
	embers.position = Vector3(0, 0.2, -2)
	embers.direction = Vector3(0.3, 1, 0)
	embers.spread = 25.0
	embers.gravity = Vector3(0.15, 0.25, 0)
	embers.initial_velocity_min = 0.3
	embers.initial_velocity_max = 0.9
	var qm := QuadMesh.new()
	qm.size = Vector2(0.07, 0.07)
	var em := Vfx.mat(Color(1.0, 0.5, 0.15)).duplicate() as StandardMaterial3D
	em.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	em.albedo_texture = _soft_dot()
	qm.material = em
	embers.mesh = qm
	world.add_child(embers)
	preview_pivot = Node3D.new()
	preview_pivot.position.y = 0.11
	world.add_child(preview_pivot)
	# a dark veil on the left behind the menu
	var veil := TextureRect.new()
	var gt := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.02, 0.015, 0.02, 0.92))
	g.set_color(1, Color(0.02, 0.015, 0.02, 0.0))
	g.add_point(0.42, Color(0.02, 0.015, 0.02, 0.7))
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0.62, 0)
	gt.width = 256
	gt.height = 4
	veil.texture = gt
	veil.stretch_mode = TextureRect.STRETCH_SCALE
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)


func _title_brazier(world: Node3D, at: Vector3) -> void:
	var path := AreaBase.env_path("Brazier")
	if ResourceLoader.exists(path):
		var b := (load(path) as PackedScene).instantiate() as Node3D
		b.position = at
		world.add_child(b)
	var l := OmniLight3D.new()
	l.position = at + Vector3(0, 1.3, 0)
	l.light_color = Color(1.0, 0.5, 0.18)
	l.light_energy = 2.4
	l.omni_range = 6.0
	world.add_child(l)
	var tw := l.create_tween().set_loops()
	tw.tween_property(l, "light_energy", 1.9, 0.23)
	tw.tween_property(l, "light_energy", 2.6, 0.31)
	var fire := CPUParticles3D.new()
	fire.amount = Vfx.amount(24)
	fire.lifetime = 0.7
	fire.position = at + Vector3(0, 1.05, 0)
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = 0.15
	fire.direction = Vector3.UP
	fire.spread = 12.0
	fire.gravity = Vector3(0, 1.2, 0)
	fire.initial_velocity_min = 0.4
	fire.initial_velocity_max = 0.9
	var qm := QuadMesh.new()
	qm.size = Vector2(0.22, 0.22)
	var fm := Vfx.mat(Color(1.0, 0.45, 0.12)).duplicate() as StandardMaterial3D
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fm.albedo_texture = _soft_dot()
	fm.vertex_color_use_as_albedo = true
	qm.material = fm
	fire.mesh = qm
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.8, 0.4, 1.0))
	ramp.set_color(1, Color(0.8, 0.15, 0.02, 0.0))
	fire.color_ramp = ramp
	world.add_child(fire)


static var _dot: GradientTexture2D


## A round, soft sprite for fire and embers (flat quads read as squares).
static func _soft_dot() -> GradientTexture2D:
	if _dot == null:
		_dot = GradientTexture2D.new()
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_dot.gradient = g
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(0.5, 0.0)
		_dot.width = 32
		_dot.height = 32
	return _dot


func _exit_tree() -> void:
	Settings.suspend_ui_scale(false)


func _process(delta: float) -> void:
	if preview_pivot != null:
		# a slow sway that keeps the character facing the camera (it used to spin and show its back)
		_sway += delta
		preview_pivot.rotation.y = -0.35 + sin(_sway * 0.45) * 0.45
	var v := get_viewport_rect().size
	if v != _view:
		_view = v
		UILayout.relayout(self, v)


func preview(cid: String) -> void:
	selected = cid
	var cdef := DB.class_def(cid)
	if cdef == null:
		return
	if preview_vis != null:
		preview_vis.queue_free()
	preview_vis = CharacterVisual.new()
	preview_pivot.add_child(preview_vis)
	preview_vis.load_model(cdef.model_path, 1.0, "class:" + cdef.class_id)
	preview_vis.turn_speed = 0.0
	if info != null:
		var s := "[font_size=28][color=#%s]%s[/color][/font_size]\n[color=#a09a90]%s[/color]\n\n%s\n\n" % [
			cdef.color.lightened(0.3).to_html(false), cdef.display_name, cdef.role, cdef.description]
		s += "[color=#dcb36b]Starting skills[/color]\n"
		for sid in cdef.starting_skills:
			var sk := DB.skill(sid)
			if sk != null:
				s += "• %s — [color=#a09a90]%s[/color]\n" % [sk.display_name, sk.description]
		s += "\nStr %d · Dex %d · Int %d · Vit %d · Will %d" % [cdef.base_strength, cdef.base_dexterity,
			cdef.base_intelligence, cdef.base_vitality, cdef.base_willpower]
		if cdef.mechanic_description != "":
			s += "\n[color=#dcb36b]Class mechanic:[/color] " + cdef.mechanic_description
		if cdef.roster == "legacy":
			s += "\n[color=#7a746c](legacy class)[/color]"
		info.text = s


func _build_select() -> void:
	select_root = Control.new()
	select_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	select_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	select_root.visible = false
	add_child(select_root)
	class_box = VBoxContainer.new()
	UILayout.pin(class_box, Vector2(86, 205), Vector2(0, 0))
	class_box.add_theme_constant_override("separation", 2)
	select_root.add_child(class_box)
	# FP-03/FP-05/FP-06: twelve classes – compact buttons from just under the subtitle, a small gap between the core roster and the legacy classes
	var last_roster := ""
	for cid in DB.class_order():
		var cdef := DB.class_def(cid)
		if last_roster == "core" and cdef.roster != "core":
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(0, 8)
			class_box.add_child(gap)
		last_roster = cdef.roster
		var b := UIKit.button(cdef.display_name, func(): preview(cid), 17)
		b.custom_minimum_size = Vector2(220, 34)
		b.focus_entered.connect(func(): preview(cid))  # gamepad browsing shows each class
		class_box.add_child(b)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.panel_style())
	UILayout.pin(panel, Vector2(330, 230), Vector2(0, 0))
	panel.custom_minimum_size = Vector2(470, 470)
	select_root.add_child(panel)
	info = RichTextLabel.new()
	info.bbcode_enabled = true
	info.custom_minimum_size = Vector2(450, 450)
	info.add_theme_font_size_override("normal_font_size", 15)
	panel.add_child(info)
	var row := HBoxContainer.new()
	UILayout.pin(row, Vector2(86, 782), Vector2(0, 1))  # FP-03: below the class buttons
	row.add_theme_constant_override("separation", 10)
	select_root.add_child(row)
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Character name"
	name_edit.text = "Wanderer"
	name_edit.custom_minimum_size = Vector2(240, 44)
	name_edit.max_length = 20
	row.add_child(name_edit)
	# VS-04: a name without a keyboard – rolls one from Ashmark's naming (the field still edits by keys)
	var roll := UIKit.button("Random name", func(): name_edit.text = random_name(), 20)
	UIKit.tip(roll, "Roll a name from Ashmark's old families (no keyboard needed).")
	row.add_child(roll)
	row.add_child(UIKit.button("Begin", _start_new, 20))
	row.add_child(UIKit.button("Back", func():
		select_root.visible = false
		menu.visible = true
		GameUI._focus_first(menu), 20))


func _show_select() -> void:
	menu.visible = false
	select_root.visible = true
	preview(selected if selected != "" else title_class())
	GameUI._focus_first(class_box)


func _start_new() -> void:
	var nm := name_edit.text.strip_edges()
	GameState.new_character(selected, nm if nm != "" else "Wanderer")
	QuestManager.reset()
	SaveManager.save_game(0)
	SceneRouter.go_to_area("hub", "default")


func _continue() -> void:
	if SaveManager.load_game(0):
		if not SaveManager.last_notes.is_empty():
			var notes: Array = SaveManager.last_notes.duplicate()
			EventBus.area_entered.connect(func(_a: String) -> void:
				EventBus.message.emit("Save repaired: %d issue(s) fixed (see log)" % notes.size(),
					Color(1.0, 0.75, 0.3)), CONNECT_ONE_SHOT)
		SceneRouter.go_to_area(GameState.current_area, GameState.spawn_point)
	else:
		menu.add_child(UIKit.label("Could not load save: " + SaveManager.last_error, 14, Color(1, 0.4, 0.3)))


## VS-04: the controls line for keyboard/mouse or gamepad, read from the input map.
static func controls_line(pad: bool) -> String:
	var skills: Array = []
	for a in HUD.SLOT_ACTIONS:
		skills.append(InputDevice.label(a, pad))
	var fl := InputDevice.label("potion_life", pad)
	var fm := InputDevice.label("potion_mana", pad)
	var flasks := "%s/%s" % [fl, fm.trim_prefix("D-pad ") if fl.begins_with("D-pad") else fm]
	return "%s move · %s aim · %s skills · %s dodge · %s flasks · %s interact" % [
		"Left stick" if pad else "WASD", "Right stick" if pad else "Mouse", "/".join(skills),
		InputDevice.label("dodge", pad), flasks, InputDevice.label("interact", pad)]


const NAME_FIRST := ["Aldis", "Bren", "Cael", "Dara", "Edrin", "Fen", "Garrow", "Hale", "Isolde", "Jory",
	"Kestrel", "Lira", "Maren", "Nyle", "Orla", "Perrin", "Quill", "Rhosyn", "Soren", "Tamsa", "Ulric",
	"Vesna", "Wren", "Yara"]
const NAME_LAST := ["Ashborn", "Cinderfell", "Greywater", "Hollowmere", "Emberly", "Thornwick", "Coldmarch",
	"Ravenscar", "Duskvale", "Marrow", "Stonehelm", "Blackbriar"]


## VS-04: "First Last" from Ashmark's naming lists, at most 20 characters (the name field's limit).
static func random_name(rng: RandomNumberGenerator = null) -> String:
	var r := rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	var n := "%s %s" % [NAME_FIRST[r.randi() % NAME_FIRST.size()], NAME_LAST[r.randi() % NAME_LAST.size()]]
	return n.substr(0, 20)


## Bound method (not a lambda), so the connection dies with the menu.
func _on_input_device_changed(pad: bool) -> void:
	if is_instance_valid(_foot):
		_foot.text = controls_line(pad)
