extends Control
## Game Over screen shown when the player dies.
## Displays run statistics and offers a "Try Again" button to return to the title screen.
## The layout is in the scene file; the embers, the statistics rows and the title's fade are made here.

var _particles: Array[ColorRect] = []
var _time := 0.0

@onready var _vignette: ColorRect = %Vignette
@onready var _title: Label = %Title
@onready var _rows: VBoxContainer = %Rows
@onready var _try_button: Button = %TryButton


func _ready() -> void:
	# Falling ember particles (behind text)
	_spawn_particles()

	# The title starts clear and small, and comes in.
	_title.modulate.a = 0.0
	_title.scale = Vector2(0.5, 0.5)
	_title.pivot_offset = Vector2(960, 32) # approximate center for scaling
	var t = create_tween().set_parallel(true)
	t.tween_property(_title, "modulate:a", 1.0, 0.6)
	t.tween_property(_title, "scale", Vector2.ONE, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	_add_stat_row(_rows, "Floors Cleared",
		str(RunManager.run_stats.get("floors_cleared", 0)),
		Color(0.7, 0.7, 0.7))
	_add_stat_row(_rows, "Enemies Defeated",
		str(RunManager.run_stats.get("enemies_killed", 0)),
		Color(0.9, 0.5, 0.2))
	_add_stat_row(_rows, "Cards Played",
		str(RunManager.run_stats.get("cards_played", 0)),
		Color(0.5, 0.7, 0.9))
	_add_stat_row(_rows, "Damage Dealt",
		str(RunManager.run_stats.get("damage_dealt", 0)),
		Color(0.95, 0.8, 0.2))
	_add_stat_row(_rows, "Damage Taken",
		str(RunManager.run_stats.get("damage_taken", 0)),
		Color(0.9, 0.3, 0.3))
	_add_stat_row(_rows, "Gold Earned",
		str(RunManager.run_stats.get("gold_earned", 0)),
		Color(0.95, 0.85, 0.3))
	_add_stat_row(_rows, "Time",
		RunManager.get_run_time_string(),
		Color(0.55, 0.55, 0.55))

	_try_button.pressed.connect(_on_try_again)
	AudioManager.stop_music()


func _process(delta: float) -> void:
	_time += delta
	_update_particles(delta)


func _add_stat_row(parent: VBoxContainer, label: String, value: String, color: Color) -> void:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	parent.add_child(row)

	var lbl = Label.new()
	lbl.text = label
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
	lbl.custom_minimum_size.x = 160
	row.add_child(lbl)

	var val_lbl = Label.new()
	val_lbl.text = str(value)
	val_lbl.add_theme_font_size_override("font_size", 20)
	val_lbl.add_theme_color_override("font_color", color)
	val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val_lbl)


## The embers roll from the engine's generator, so they are made here. They sit just above the
## vignette, behind the text.
func _spawn_particles() -> void:
	for i in 22:
		var p = ColorRect.new()
		p.custom_minimum_size = Vector2(3, 3)
		p.size = Vector2(3, 3)
		p.color = Color(
			randf_range(0.6, 0.8),
			randf_range(0.1, 0.3),
			randf_range(0.05, 0.1),
			randf_range(0.2, 0.5))
		p.position = Vector2(randf_range(0, 1920), randf_range(0, 1080))
		p.set_meta("vel_y", randf_range(10, 30))
		p.set_meta("phase", randf_range(0, TAU))
		add_child(p)
		move_child(p, _vignette.get_index() + 1 + i)
		_particles.append(p)


func _update_particles(delta: float) -> void:
	for p in _particles:
		var vy: float = p.get_meta("vel_y")
		var phase: float = p.get_meta("phase")
		p.position.x += sin(_time * 0.4 + phase) * 0.5
		p.position.y += vy * delta
		p.modulate.a = 0.3 + sin(_time * 0.6 + phase) * 0.15
		# Wrap at bottom back to top
		if p.position.y > 1090:
			p.position.y = -10
			p.position.x = randf_range(0, 1920)


func _on_try_again() -> void:
	AudioManager.play_sfx("button_click")
	RunManager.close_run()
	SceneTransition.change_scene("res://scenes/title/title_screen.tscn")
