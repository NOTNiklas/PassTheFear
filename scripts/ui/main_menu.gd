extends Control
## Title screen: continue / new character (class select with a live 3D preview) / quit.

var preview_vp: SubViewport
var preview_vis: CharacterVisual
var preview_pivot: Node3D
var class_box: VBoxContainer
var info: RichTextLabel
var name_edit: LineEdit
var selected := ""
var menu: VBoxContainer
var select_root: Control
var settings: SettingsPanel
var _view := Vector2.ZERO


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
	InputDevice.changed.connect(func(pad: bool):
		if is_instance_valid(foot):
			foot.text = controls_line(pad))
	_build_select()
	settings = SettingsPanel.new()
	settings.visible = false
	settings.set_anchors_preset(Control.PRESET_CENTER)
	settings.position = Vector2(-260, -220)
	add_child(settings)
	settings.closed.connect(func():
		menu.visible = true
		GameUI._focus_first(menu))
	preview("warrior")
	UIKit.focusable(self)
	GameUI._focus_first(menu)


func _show_settings() -> void:
	menu.visible = false
	settings.visible = true


func _build_preview() -> void:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	UILayout.pin(svc, Vector2(820, 60), Vector2(1, 0.5))
	svc.size = Vector2(720, 780)
	add_child(svc)
	preview_vp = SubViewport.new()
	preview_vp.size = Vector2i(720, 780)
	preview_vp.own_world_3d = true
	preview_vp.transparent_bg = true
	svc.add_child(preview_vp)
	var world := Node3D.new()
	preview_vp.add_child(world)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.42, 0.45)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	world.add_child(we)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.35, 4.2)
	cam.fov = 35
	world.add_child(cam)
	cam.look_at(Vector3(0, 1.0, 0))
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 30, 0)
	key.light_energy = 1.1
	key.light_color = Color(1.0, 0.9, 0.8)
	key.shadow_enabled = true
	world.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-1.5, 2.2, -1.5)
	rim.light_color = Color(0.5, 0.6, 1.0)
	rim.light_energy = 2.5
	rim.omni_range = 6
	world.add_child(rim)
	var fire := OmniLight3D.new()
	fire.position = Vector3(1.6, 0.6, 1.2)
	fire.light_color = Color(1.0, 0.55, 0.2)
	fire.light_energy = 1.6
	fire.omni_range = 5
	world.add_child(fire)
	var floor_mi := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.2
	disc.bottom_radius = 1.3
	disc.height = 0.1
	floor_mi.mesh = disc
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.12, 0.11, 0.1)
	floor_mi.material_override = fm
	floor_mi.position.y = -0.05
	world.add_child(floor_mi)
	preview_pivot = Node3D.new()
	world.add_child(preview_pivot)


func _exit_tree() -> void:
	Settings.suspend_ui_scale(false)


func _process(delta: float) -> void:
	if preview_pivot != null:
		preview_pivot.rotation.y += delta * 0.35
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
	preview(selected if selected != "" else "warrior")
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
