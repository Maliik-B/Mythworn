extends Control
## Title screen: first thing the player sees. With a run saved it offers Continue, says where that run
## stands, and asks before Begin starts a new run over it. A save it cannot use is named in Continue's
## place, and in a browser that will not keep saved data the title says so.
##
## The layout is in the scene file, the nodes that come and go included: Continue, the report under it,
## the refusal line and the browser's line are there hidden, and are shown (and filled) when they apply.
## The motes are made here.

const REFUSED_CORRUPT := "Your saved run could not be read, so it cannot be continued."
const REFUSED_VERSION := "Your saved run is from another version of the game, so it cannot be continued."
const BROWSER_KEEPS_NOTHING := "This browser is not keeping saved data here, so a run will not keep once you close the page."

var _particles: Array[ColorRect] = []
var _time := 0.0
## What RunSave.read found when the title opened.
var _saved: Dictionary = {}
## Each is null until the title offers it, then the node itself: a check reads them for "not offered".
var _continue_btn: Button = null
## The report under Continue: a framed panel of where the saved run stands.
var _stand_panel: Control = null
var _notice_label: Label = null
var _storage_label: Label = null

@onready var _vignette: ColorRect = %Vignette
@onready var _title: Label = %Title
@onready var _subtitle: Label = %Subtitle
@onready var _tagline: Label = %Tagline
## Continue, the report, the refusal and the browser's line are in the file hidden, and a hidden child
## of a box takes no room and no separation, so Begin and Settings stand where they would if the ones
## that are not offered were never made.
@onready var _begin_btn: Button = %BeginButton
@onready var _settings_btn: Button = %SettingsButton
@onready var _sigil: TextureRect = %Sigil
@onready var _realm_label: Label = %RealmLabel
@onready var _place_label: Label = %PlaceLabel
## HP and gold are set in the colours the map's bottom bar draws them in, so the report reads the same.
@onready var _hp_label: Label = %HpLabel
@onready var _gold_label: Label = %GoldLabel
@onready var _run_label: Label = %RunLabel
## The question Begin asks over a saved run: a dimmed screen with the line and two buttons, drawn
## under the version label.
@onready var _confirm: Control = %Confirm
@onready var _confirm_begin: Button = %ConfirmBegin
@onready var _confirm_back: Button = %ConfirmBack


func _ready() -> void:
	NodeFace.prime_for_map()
	_saved = RunSave.read()
	_spawn_particles()
	_title.modulate.a = 0.0
	_subtitle.modulate.a = 0.0
	_tagline.modulate.a = 0.0

	# A saved run: Continue first, with where the run stands under it. A save that cannot be used is
	# named in Continue's place.
	var fades: Array[Control] = []
	if _saved["status"] == RunSave.Status.OK:
		_continue_btn = %ContinueButton
		_continue_btn.visible = true
		_continue_btn.pressed.connect(_on_continue)
		_stand_panel = %StandPanel
		_stand_panel.visible = true
		_fill_stand_panel(RunSave.describe(_saved["run"]))
		fades.append_array([_continue_btn, _stand_panel])
	elif refusal_line(_saved["status"]) != "":
		_notice_label = %NoticeLabel
		_notice_label.text = refusal_line(_saved["status"])
		_notice_label.visible = true
		fades.append(_notice_label)

	_begin_btn.pressed.connect(_on_start)
	fades.append(_begin_btn)
	_settings_btn.pressed.connect(_on_settings)
	fades.append(_settings_btn)

	var storage := storage_line(OS.has_feature("web"), OS.is_userfs_persistent())
	if storage != "":
		_storage_label = %StorageLabel
		_storage_label.text = storage
		_storage_label.visible = true
		fades.append(_storage_label)

	_confirm_begin.pressed.connect(_on_confirm_begin)
	_confirm_back.pressed.connect(_on_confirm_back)

	# Animate entrance
	for node in fades:
		node.modulate.a = 0.0
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(_title, "modulate:a", 1.0, 0.8).set_delay(0.1)
	tween.tween_property(_subtitle, "modulate:a", 1.0, 0.7).set_delay(0.25)
	tween.tween_property(_tagline, "modulate:a", 1.0, 0.7).set_delay(0.4)
	for i in fades.size():
		tween.tween_property(fades[i], "modulate:a", 1.0, 0.5).set_delay(0.6 + 0.1 * i)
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


## The report under Continue: the realm's sigil beside its name, the place, the keeper's state, and
## the run so far. A realm with no sigil leaves its place out.
func _fill_stand_panel(where: Dictionary) -> void:
	var words := stand_labels(where)
	var realm := RealmRegistry.get_realm(StringName(where["realm_id"]))
	if realm and realm.sigil_path != "" and ResourceLoader.exists(realm.sigil_path):
		_sigil.texture = load(realm.sigil_path)
	else:
		_sigil.visible = false
	_realm_label.text = words["realm"]
	_place_label.text = words["place"]
	_hp_label.text = words["hp"]
	_gold_label.text = words["gold"]
	_run_label.text = words["run"]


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
		move_child(p, _vignette.get_index() + 1 + i)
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
