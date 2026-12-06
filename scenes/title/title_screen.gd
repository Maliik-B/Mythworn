extends Control
## Title screen: first thing the player sees. With a run saved it offers Continue, says where that run
## stands, and asks before Begin starts a new run over it. A save it cannot use is named in Continue's
## place, and in a browser that will not keep saved data the title says so.

## The colours the map's bottom bar draws HP and gold in, so the report reads the same.
const HP_COLOUR := Color(0.9, 0.3, 0.3)
const GOLD_COLOUR := Color(0.95, 0.85, 0.3)
const FRAME_GOLD := Color(0.8, 0.6, 0.25)
const INK_GOLD := Color(0.9, 0.8, 0.5)
const INK_MUTED := Color(0.65, 0.6, 0.5)
const REFUSED_CORRUPT := "Your saved run could not be read, so it cannot be continued."
const REFUSED_VERSION := "Your saved run is from another version of the game, so it cannot be continued."
const CONFIRM_NEW_RUN := "Begin a new run? The run you saved will be deleted."
const BROWSER_KEEPS_NOTHING := "This browser is not keeping saved data here, so a run will not keep once you close the page."

var _particles: Array[ColorRect] = []
var _time := 0.0
## What RunSave.read found when the title opened.
var _saved: Dictionary = {}
var _continue_btn: Button = null
## The report under Continue: a framed panel of where the saved run stands.
var _stand_panel: Control = null
var _notice_label: Label = null
var _storage_label: Label = null
var _confirm: Control = null


func _ready() -> void:
	NodeFace.prime_for_map()
	_saved = RunSave.read()
	_build_ui()
	AudioManager.play_music("map")


func _unhandled_input(event: InputEvent) -> void:
	if _confirm and _confirm.visible and event.is_action_pressed("ui_cancel"):
		_on_confirm_back()
		get_viewport().set_input_as_handled()


## The plain labels the report under Continue is made of, from RunSave.describe.
static func stand_labels(where: Dictionary) -> Dictionary:
	var place := "Start of Act %d" % where["act"]
	if where["floor"] > 0:
		place = "Act %d · Floor %d" % [where["act"], where["floor"]]
	return {
		"realm": where["realm"],
		"place": place,
		"hp": "HP %d / %d" % [where["hp"], where["max_hp"]],
		"gold": "Gold %d" % where["gold"],
		"run": "Deck %d · Relics %d · Played %s" % [where["deck"], where["relics"], played(where["elapsed"])],
	}


## Time played, as the map's clock shows it: minutes and seconds, with hours once there are any.
static func played(seconds: int) -> String:
	if seconds >= 3600:
		return "%d:%02d:%02d" % [seconds / 3600, (seconds / 60) % 60, seconds % 60]
	return "%d:%02d" % [seconds / 60, seconds % 60]


## The line said in Continue's place for a save that cannot be used, or "" for one that can (or none).
static func refusal_line(status: RunSave.Status) -> String:
	match status:
		RunSave.Status.CORRUPT:
			return REFUSED_CORRUPT
		RunSave.Status.OTHER_VERSION:
			return REFUSED_VERSION
	return ""


## The browser's line: said only on the web, when user:// lives in memory and goes with the page.
static func storage_line(on_web: bool, persistent: bool) -> String:
	return BROWSER_KEEPS_NOTHING if on_web and not persistent else ""


func _process(delta: float) -> void:
	_time += delta
	_update_particles(delta)


func _build_ui() -> void:
	# Background
	var bg = ColorRect.new()
	bg.color = Color(0.08, 0.06, 0.15)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Vignette overlay
	_add_vignette()

	# Floating particle layer (behind text)
	_spawn_particles()

	# Center content
	var wrapper = CenterContainer.new()
	wrapper.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(wrapper)

	var center = VBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.custom_minimum_size = Vector2(800, 500)
	center.add_theme_constant_override("separation", 12)
	wrapper.add_child(center)

	# Title
	var title = Label.new()
	title.text = "MYTHWORN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 96)
	title.add_theme_color_override("font_color", Color(0.95, 0.82, 0.4))
	title.modulate.a = 0.0
	center.add_child(title)

	# Subtitle
	var subtitle = Label.new()
	subtitle.text = "A Narrative Roguelike Deckbuilder"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 24)
	subtitle.add_theme_color_override("font_color", Color(0.65, 0.6, 0.5))
	subtitle.modulate.a = 0.0
	center.add_child(subtitle)

	# Spacer
	var spacer = Control.new()
	spacer.custom_minimum_size.y = 60
	center.add_child(spacer)

	# Tagline
	var tagline = Label.new()
	tagline.text = "A realm being forgotten. Preserve what is left."
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", 16)
	tagline.add_theme_color_override("font_color", Color(0.5, 0.48, 0.42))
	tagline.modulate.a = 0.0
	center.add_child(tagline)

	# Spacer
	var spacer2 = Control.new()
	spacer2.custom_minimum_size.y = 40
	center.add_child(spacer2)

	# A saved run: Continue first, with where the run stands under it. A save that cannot be used is
	# named in Continue's place.
	var fades: Array[Control] = []
	if _saved["status"] == RunSave.Status.OK:
		_continue_btn = _make_button("Continue", Vector2(320, 70), 24, 12, Vector2(20, 12))
		_continue_btn.pressed.connect(_on_continue)
		center.add_child(_continue_btn)
		_stand_panel = _build_stand_panel(RunSave.describe(_saved["run"]))
		center.add_child(_stand_panel)
		fades.append_array([_continue_btn, _stand_panel])
	elif refusal_line(_saved["status"]) != "":
		_notice_label = _make_note(refusal_line(_saved["status"]), Color(0.85, 0.55, 0.45))
		center.add_child(_notice_label)
		fades.append(_notice_label)

	var start_btn := _make_button("Begin", Vector2(320, 70), 24, 12, Vector2(20, 12))
	start_btn.pressed.connect(_on_start)
	center.add_child(start_btn)
	fades.append(start_btn)

	var settings_btn := _make_button("Settings", Vector2(220, 50), 18, 10, Vector2(16, 8))
	settings_btn.pressed.connect(_on_settings)
	center.add_child(settings_btn)
	fades.append(settings_btn)

	var storage := storage_line(OS.has_feature("web"), OS.is_userfs_persistent())
	if storage != "":
		_storage_label = _make_note(storage, Color(0.6, 0.55, 0.5))
		center.add_child(_storage_label)
		fades.append(_storage_label)

	_build_confirm()

	# Version / credit
	var version_lbl = Label.new()
	version_lbl.text = "The Camelot Demo · Early build · v0.1"
	version_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version_lbl.add_theme_font_size_override("font_size", 13)
	version_lbl.add_theme_color_override("font_color", Color(0.35, 0.3, 0.45))
	version_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	version_lbl.offset_top = -30
	add_child(version_lbl)

	# Animate entrance
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(title, "modulate:a", 1.0, 0.8).set_delay(0.1)
	tween.tween_property(subtitle, "modulate:a", 1.0, 0.7).set_delay(0.25)
	tween.tween_property(tagline, "modulate:a", 1.0, 0.7).set_delay(0.4)
	for i in fades.size():
		tween.tween_property(fades[i], "modulate:a", 1.0, 0.5).set_delay(0.6 + 0.1 * i)


## A title button: the gold-edged plum box every button here wears, faded out until the entrance.
func _make_button(text: String, min_size: Vector2, font_size: int, radius: int, margin: Vector2) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = min_size
	btn.add_theme_font_size_override("font_size", font_size)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.modulate.a = 0.0

	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(radius)
	style.set_border_width_all(2)
	style.bg_color = Color(0.18, 0.13, 0.26)
	style.border_color = Color(0.8, 0.6, 0.25)
	style.content_margin_left = margin.x
	style.content_margin_right = margin.x
	style.content_margin_top = margin.y
	style.content_margin_bottom = margin.y
	btn.add_theme_stylebox_override("normal", style)

	var hover: StyleBoxFlat = style.duplicate()
	hover.bg_color = Color(0.26, 0.2, 0.36)
	hover.border_color = Color(1.0, 0.78, 0.3)
	btn.add_theme_stylebox_override("hover", hover)

	var pressed: StyleBoxFlat = style.duplicate()
	pressed.bg_color = Color(0.12, 0.09, 0.18)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", Color(0.9, 0.8, 0.5))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.9, 0.6))
	return btn


## The report under Continue: the title's dark panel and gold frame around the realm's sigil and name,
## the act and the floor, HP and gold in the colours the map draws them in, and the deck, the relics
## and the time played.
func _build_stand_panel(where: Dictionary) -> Control:
	var words := stand_labels(where)
	var holder := CenterContainer.new()
	holder.modulate.a = 0.0
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.08, 0.16, 0.92)
	style.border_color = FRAME_GOLD
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	holder.add_child(panel)

	# The realm's sigil beside its name, the place, the keeper's state, and the run so far.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var realm := RealmRegistry.get_realm(StringName(where["realm_id"]))
	if realm and realm.sigil_path != "" and ResourceLoader.exists(realm.sigil_path):
		var sigil := TextureRect.new()
		sigil.texture = load(realm.sigil_path)
		sigil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sigil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sigil.custom_minimum_size = Vector2(64, 64)
		row.add_child(sigil)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 2)
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(lines)
	lines.add_child(_word(words["realm"], 22, INK_GOLD))
	lines.add_child(_word(words["place"], 16, INK_MUTED))
	var state := HBoxContainer.new()
	state.add_theme_constant_override("separation", 14)
	state.add_child(_word(words["hp"], 16, HP_COLOUR))
	state.add_child(_word(words["gold"], 16, GOLD_COLOUR))
	lines.add_child(state)
	lines.add_child(_word(words["run"], 14, INK_MUTED))
	return holder


func _word(text: String, font_size: int, colour: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", colour)
	return lbl


func _make_note(text: String, colour: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size.x = 760
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", colour)
	lbl.modulate.a = 0.0
	return lbl


## The question Begin asks over a saved run: a dimmed screen with the line and two buttons.
func _build_confirm() -> void:
	_confirm = Control.new()
	_confirm.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm.visible = false
	add_child(_confirm)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm.add_child(dim)

	var wrap := CenterContainer.new()
	wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm.add_child(wrap)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.08, 0.16)
	style.border_color = Color(0.8, 0.6, 0.25)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	wrap.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	panel.add_child(box)

	var line := Label.new()
	line.text = CONFIRM_NEW_RUN
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size", 20)
	line.add_theme_color_override("font_color", Color(0.9, 0.82, 0.62))
	box.add_child(line)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var begin := _make_button("Begin", Vector2(180, 54), 20, 10, Vector2(16, 8))
	begin.modulate.a = 1.0
	begin.pressed.connect(_on_confirm_begin)
	row.add_child(begin)
	var back := _make_button("Back", Vector2(180, 54), 20, 10, Vector2(16, 8))
	back.modulate.a = 1.0
	back.pressed.connect(_on_confirm_back)
	row.add_child(back)


func _add_vignette() -> void:
	# Dark gradient overlay for depth
	var vignette = ColorRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.color = Color(0, 0, 0, 0.4)
	# Use shader for radial vignette
	var mat = ShaderMaterial.new()
	var shader = Shader.new()
	shader.code = """
shader_type canvas_item;
void fragment() {
	vec2 uv = UV - 0.5;
	float dist = length(uv) * 1.5;
	float vig = smoothstep(0.2, 1.0, dist);
	COLOR = vec4(0.0, 0.0, 0.0, vig * 0.7);
}
"""
	mat.shader = shader
	vignette.material = mat
	add_child(vignette)


func _spawn_particles() -> void:
	for i in 30:
		var p = ColorRect.new()
		p.custom_minimum_size = Vector2(2, 2)
		p.size = Vector2(2, 2)
		var brightness = randf_range(0.15, 0.4)
		p.color = Color(brightness * 1.2, brightness * 0.9, brightness * 0.5, randf_range(0.1, 0.4))
		p.position = Vector2(randf_range(0, 1920), randf_range(0, 1080))
		p.set_meta("vel_x", randf_range(-8, 8))
		p.set_meta("vel_y", randf_range(-20, -5))
		p.set_meta("phase", randf_range(0, TAU))
		add_child(p)
		_particles.append(p)


func _update_particles(delta: float) -> void:
	for p in _particles:
		var vx: float = p.get_meta("vel_x")
		var vy: float = p.get_meta("vel_y")
		var phase: float = p.get_meta("phase")
		p.position.x += vx * delta + sin(_time * 0.5 + phase) * 0.3
		p.position.y += vy * delta
		p.modulate.a = 0.3 + sin(_time * 0.8 + phase) * 0.15
		# Wrap
		if p.position.y < -10:
			p.position.y = 1090
			p.position.x = randf_range(0, 1920)


## Begin over a saved run asks first. A save that cannot be used is replaced without asking: the
## title has already said it cannot be continued.
func _on_start() -> void:
	AudioManager.play_sfx("button_click")
	if _saved["status"] == RunSave.Status.OK:
		_confirm.visible = true
		return
	_begin_new_run()


func _on_confirm_begin() -> void:
	AudioManager.play_sfx("button_click")
	_begin_new_run()


func _on_confirm_back() -> void:
	AudioManager.play_sfx("button_click")
	_confirm.visible = false


func _begin_new_run() -> void:
	RunSave.erase()
	_saved = {"status": RunSave.Status.NONE, "reason": "", "run": {}}
	SceneTransition.change_scene("res://scenes/character_select/character_select_scene.tscn")


## Puts the saved run back and opens the map; a save taken on the step onto a node opens that room.
func _on_continue() -> void:
	AudioManager.play_sfx("button_click")
	if _saved["status"] != RunSave.Status.OK:
		return
	RunManager.restore_state(_saved["run"])
	SceneTransition.change_scene("res://scenes/map/map_scene.tscn")


func _on_settings() -> void:
	AudioManager.play_sfx("button_click")
	SceneTransition.change_scene("res://scenes/settings/settings_scene.tscn")
