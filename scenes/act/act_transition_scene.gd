extends Control
## Shown after a boss is defeated.
## If more acts remain, advances to the next act. Otherwise shows run victory.
## The layout is in the scene file, one body for an act done and one for the run won, and the one
## that does not apply is hidden; the motes and the summary rows are made here.

## The summary's panel is never wider than the text above it, PANEL_WIDTH; inside its 30 a side, a line's
## label takes LABEL_WIDTH and a 12 gap, and its value what is left.
const PANEL_WIDTH := 900
const LABEL_WIDTH := 88
const VALUE_WIDTH := PANEL_WIDTH - 60 - LABEL_WIDTH - 12

var is_final_act: bool
var _particles: Array[ColorRect] = []
var _time := 0.0

@onready var _vignette: ColorRect = %Vignette
@onready var _act_body: VBoxContainer = $Margin/ActBody
@onready var _act_title: Label = %ActTitle
@onready var _act_text: Label = %ActText
@onready var _act_rows: VBoxContainer = %ActRows
@onready var _act_left: VBoxContainer = %ActLeft
@onready var _act_right: VBoxContainer = %ActRight
@onready var _next_act_button: Button = %NextActButton
@onready var _victory_body: VBoxContainer = $Margin/VictoryBody
@onready var _victory_title: Label = %VictoryTitle
@onready var _victory_rows: VBoxContainer = %VictoryRows
@onready var _victory_left: VBoxContainer = %VictoryLeft
@onready var _victory_right: VBoxContainer = %VictoryRight
@onready var _new_run_button: Button = %NewRunButton


func _ready() -> void:
	# Demo boundary: Camelot Act 1 is the whole demo. Beating Caedmon routes here instead of
	# into the stubbed Act 2 (the enemy pool has no Act-2 content). Reaching act_transition
	# already means a boss was beaten (pending_act_complete) and the crown decision is
	# resolved, so the outcome is final. The demo-end scene owns the Act-1 Camelot wrap-up
	# (including the people's-champion award below). Acts 2-3 + the final-victory path are
	# untouched; they need current_act >= 2 / >= MAX_ACTS, which never matches this guard.
	if RunManager.current_act == 1 and RunManager.current_realm_id == &"camelot":
		# Nothing of the layout shows while the fade to the demo's end runs.
		hide()
		SceneTransition.change_scene("res://scenes/demo/demo_end_scene.tscn")
		return
	is_final_act = RunManager.current_act >= RunManager.MAX_ACTS
	# (The Act-1 Camelot people's-champion award moved to demo_end_scene, which now owns that
	# wrap-up; the demo gate above returns before this point for Act-1 Camelot.)

	# Rising golden particles (behind text)
	_spawn_particles()

	_act_body.visible = not is_final_act
	_victory_body.visible = is_final_act
	if is_final_act:
		_build_victory()
		AudioManager.play_music("victory")
	else:
		_build_act_complete()
		AudioManager.stop_music()


func _process(delta: float) -> void:
	_time += delta
	_update_particles(delta)


## The between-acts beat. A keeper's place in a realm is a loan: when the work is done,
## a double steps into your outline and F.A.B.L.E. holds you at the Waystation boundary,
## an interval it can't control, which is why the realm has moved on when you return. The
## opening vignette reflects the Act-1 Camelot crown outcome (took / refused / abdicated),
## keyed off the earned title since philosophy_id isn't set until Reign Phase 2. Later
## acts (and other realms) get the shared frame alone. Abdication exists but is out of
## demo scope.
func _waystation_text() -> String:
	var tail := ("You make your report: the work in the realm is done. This is how it ends "
		+ "for a keeper, every time. Your place was only ever a loan, and a double steps into "
		+ "your outline to keep the story warm once your part is played.\n\n"
		+ "F.A.B.L.E. holds the boundary here at the Waystation. They do not hold the time. "
		+ "Whatever passes while you wait, they cannot account for it. When the way opens, you "
		+ "step back into a realm that has gone on without you.")

	var vignette := ""
	if RunManager.current_act == 1 and RunManager.current_realm_id == &"camelot":
		var champ := RunManager.is_peoples_champion()
		var had_crown_offer := RunManager.has_excalibur()  # gated the crown decision
		if RunManager.has_abdicated:
			vignette = ("You set the crown down where they could all watch you do it, and "
				+ "walked. No double follows you out; there is no role left to keep warm, only a "
				+ "throne you emptied on your way to the door. You feel the realm's regard cool "
				+ "at your back.")
		elif RunManager.earned_title_ids.has(&"king_of_camelot"):
			if champ:
				vignette = ("You take the crown, and it is the lower town that roars for it, not "
					+ "the court. The courtiers clap a half-beat late, having wanted a different "
					+ "king and been handed yours. Down in the market a child is lifted onto "
					+ "someone's shoulders to see you. You find yourself wondering how long a crown "
					+ "the people gave stays the people's.")
			else:
				vignette = ("You leave the coronation to carry itself. Out of the royal apartments, "
					+ "out of the king's mantle, down a servants' stair, and behind you your double "
					+ "is already easing into the chamber, into the crown, into the reign. It will "
					+ "wear your face better than you did.")
		elif champ and had_crown_offer:
			# Refused the crown having held the people's line: their champion, not their king.
			vignette = ("You will not take it, and you say so where they can all hear. For a "
				+ "moment the court doesn't understand, and the people do. You were never going to "
				+ "be their king. You were only ever going to be theirs, and they line the road out "
				+ "of the lower town to tell you so, quietly and all at once. Behind you the court "
				+ "is already closing ranks over a crown that will have to find another head.")
		elif champ:
			# Held the people's line but never pulled Excalibur, so no crown was ever offered.
			vignette = ("No one offers you a crown. You never went for the sword, and a kingdom "
				+ "does not hand itself to a stranger who did not reach for it. But the lower town "
				+ "knows what you did for it, and the lower town is not the court. They see you to "
				+ "the edge of the fields the way you would see off one of your own. It is worth "
				+ "more than a coronation, and you both know it.")
		elif RunManager.earned_title_ids.has(&"camelots_champion"):
			vignette = ("You are gone before the court can turn to name a king. Head down, "
				+ "through the market crowd, into the cool shadow of a borough wall, and you wait "
				+ "for the noise to thin. When you look up, the street is not there. The "
				+ "Waystation is.")

	return tail if vignette == "" else vignette + "\n\n" + tail


func _build_act_complete() -> void:
	_act_title.text = "Act %d Complete" % RunManager.current_act
	_act_text.text = _waystation_text()
	_build_stats_summary(_act_rows, _act_left, _act_right)
	_next_act_button.text = "Enter Act %d" % (RunManager.current_act + 1)
	_next_act_button.pressed.connect(_on_next_act)


func _build_victory() -> void:
	_victory_title.modulate.a = 0.0
	_victory_title.scale = Vector2(0.5, 0.5)
	_victory_title.pivot_offset = Vector2(960, 29)

	var t = create_tween().set_parallel(true)
	t.tween_property(_victory_title, "modulate:a", 1.0, 0.8)
	t.tween_property(_victory_title, "scale", Vector2.ONE, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	_build_stats_summary(_victory_rows, _victory_left, _victory_right)
	_new_run_button.pressed.connect(_on_new_run)


## The summary: the short figures in the body's two columns, then the relics, which can run long, across
## the panel's full width.
func _build_stats_summary(rows: VBoxContainer, left: VBoxContainer, right: VBoxContainer) -> void:
	_add_stat_line(left, "HP", "%d / %d" % [RunManager.current_hp, RunManager.max_hp],
		Color(0.9, 0.3, 0.3))
	_add_stat_line(left, "Gold", str(RunManager.gold),
		Color(0.95, 0.85, 0.3))
	_add_stat_line(left, "Deck", "%d cards" % RunManager.current_deck.size(),
		Color(0.7, 0.7, 0.7))

	if RunManager.passion:
		var tier = RunManager.get_passion_tier()
		_add_stat_line(right, "Passion",
			"%d (%s)" % [RunManager.passion.current_value, PassionState.tier_name(tier)],
			Color(0.9, 0.5, 0.2))
	_add_stat_line(right, "Time", RunManager.get_run_time_string(),
		Color(0.55, 0.55, 0.55))

	if RunManager.relics.size() > 0:
		_add_stat_line(rows, "Relics",
			", ".join(RunManager.get_owned_relic_names()),
			Color(0.7, 0.6, 0.8))


func _add_stat_line(parent: VBoxContainer, label: String, value: String,
		color: Color) -> void:
	var hbox = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	parent.add_child(hbox)

	var lbl = Label.new()
	lbl.text = label + ":"
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	lbl.custom_minimum_size.x = LABEL_WIDTH
	lbl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN  # level with a wrapped value's first line
	hbox.add_child(lbl)

	var val = Label.new()
	val.text = value
	val.add_theme_font_size_override("font_size", 20)
	val.add_theme_color_override("font_color", color)
	hbox.add_child(val)
	# A list too long for the panel wraps, each line starting under the first.
	if val.get_minimum_size().x > VALUE_WIDTH:
		val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		val.custom_minimum_size.x = VALUE_WIDTH


## The motes roll from the engine's generator, so they are made here. They sit just above the
## vignette, behind the text.
func _spawn_particles() -> void:
	for i in 28:
		var p = ColorRect.new()
		p.custom_minimum_size = Vector2(2, 2)
		p.size = Vector2(2, 2)
		var brightness = randf_range(0.7, 1.0)
		p.color = Color(
			brightness,
			brightness * 0.85,
			brightness * 0.3,
			randf_range(0.15, 0.4))
		p.position = Vector2(randf_range(0, 1920), randf_range(0, 1080))
		p.set_meta("vel_y", randf_range(-15, -5))
		p.set_meta("phase", randf_range(0, TAU))
		add_child(p)
		move_child(p, _vignette.get_index() + 1 + i)
		_particles.append(p)


func _update_particles(delta: float) -> void:
	for p in _particles:
		var vy: float = p.get_meta("vel_y")
		var phase: float = p.get_meta("phase")
		p.position.x += sin(_time * 0.4 + phase) * 0.4
		p.position.y += vy * delta
		p.modulate.a = 0.3 + sin(_time * 0.7 + phase) * 0.15
		# Wrap at top back to bottom
		if p.position.y < -10:
			p.position.y = 1090
			p.position.x = randf_range(0, 1920)


func _on_next_act() -> void:
	AudioManager.play_sfx("button_click")
	RunManager.advance_act()
	SceneTransition.change_scene("res://scenes/map/map_scene.tscn")


func _on_new_run() -> void:
	AudioManager.play_sfx("button_click")
	RunManager.close_run()
	SceneTransition.change_scene("res://scenes/map/map_scene.tscn")
