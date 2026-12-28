extends Control
## The demo boundary. Shown after the Act-1 Camelot boss (Sir Caedmon) instead of letting
## the player continue into the stubbed Act 2. The keeper's part in this telling is played
## out: a send-off that reflects their crown choice, a run summary, a call to follow the game
## (the wishlist once a Steam page exists), and a clean Play Again / Return to Title. Act 2+ stays intact behind the gate for post-demo.
##
## Visually a sibling of act_transition_scene (the beat this replaces): golden rising
## particles, the same stat panel, the same procedural chrome.
##
## The layout is in the scene file, the follow block included. The motes, the send-off text, the
## summary rows and, once there is a Steam page, the wishlist block in the follow block's place, are
## made here.

## The Steam store-page URL. Empty = the follow block shows instead of the wishlist block;
## fill this in when the Steam page is live and the wishlist button opens it via OS.shell_open.
const WISHLIST_URL := ""
## Where the follow block sends a player while there is no Steam page to wishlist.
const SITE_URL := "https://mythworn.com"
const DISCORD_URL := "https://discord.gg/cyk9Q74pYn"

## The summary's panel is never wider than the text above it, PANEL_WIDTH; inside its 30 a side, a line's
## label takes LABEL_WIDTH and a 12 gap, and its value what is left.
const PANEL_WIDTH := 900
const LABEL_WIDTH := 100
const VALUE_WIDTH := PANEL_WIDTH - 60 - LABEL_WIDTH - 12

var _particles: Array[ColorRect] = []
var _time := 0.0

@onready var _vignette: ColorRect = %Vignette
@onready var _title: Label = %Title
@onready var _body: Label = %Body
@onready var _rows: VBoxContainer = %Rows
@onready var _left_column: VBoxContainer = %LeftColumn
@onready var _right_column: VBoxContainer = %RightColumn
@onready var _follow_header: Label = %FollowHeader
@onready var _follow_row: HBoxContainer = $Margin/Content/FollowRow
@onready var _site_button: Button = %SiteButton
@onready var _discord_button: Button = %DiscordButton
@onready var _play_again_button: Button = %PlayAgainButton
@onready var _title_button: Button = %TitleButton


func _ready() -> void:
	# A people's champion the crown was never offered to earns the title here. This used to live
	# in act_transition, but the demo gate routes here before that runs, so this scene owns the
	# Act-1 Camelot wrap-up now.
	RunManager.award_uncrowned_title()
	# The demo's end is the run's end: its save goes, so the title offers no Continue.
	RunManager.close_run()
	_spawn_particles()

	# The title starts clear and small, and comes in.
	_title.modulate.a = 0.0
	_title.scale = Vector2(0.6, 0.6)
	_title.pivot_offset = Vector2(960, 29)
	var t = create_tween().set_parallel(true)
	t.tween_property(_title, "modulate:a", 1.0, 0.8)
	t.tween_property(_title, "scale", Vector2.ONE, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	_body.text = _send_off_text()
	_build_summary(_rows)
	if WISHLIST_URL != "":
		_build_wishlist()
	_site_button.pressed.connect(_on_link_pressed.bind(SITE_URL))
	_discord_button.pressed.connect(_on_link_pressed.bind(DISCORD_URL))
	_play_again_button.pressed.connect(_on_play_again)
	_title_button.pressed.connect(_on_return_to_title)
	AudioManager.play_music("victory")


func _process(delta: float) -> void:
	_time += delta
	_update_particles(delta)


## The crown-outcome vignette (reflecting the player's Act-1 Camelot choice) followed by a
## demo-boundary send-off. The vignette logic mirrors act_transition_scene._waystation_text,
## but the tail is the demo's edge, not the between-acts "step back into the realm" interval.
## The prose stays in the world; the literal demo and wishlist words stay in the UI chrome below.
func _send_off_text() -> String:
	var vignette := ""
	var champ := RunManager.is_peoples_champion()
	var had_crown_offer := RunManager.has_excalibur()
	if RunManager.has_abdicated:
		vignette = ("You set the crown down where they could all watch you do it, and walked. "
			+ "No double follows you out; there is no role left to keep warm, only a throne you "
			+ "emptied on your way to the door.")
	elif RunManager.earned_title_ids.has(&"king_of_camelot"):
		if champ:
			vignette = ("You take the crown, and it is the lower town that roars for it, not the "
				+ "court. Down in the market a child is lifted onto someone's shoulders to see you. "
				+ "You find yourself wondering how long a crown the people gave stays the people's.")
		else:
			vignette = ("You leave the coronation to carry itself, down a servants' stair, while "
				+ "behind you a double is already easing into the chamber, into the crown, into the "
				+ "reign. It will wear your face better than you did.")
	elif champ and had_crown_offer:
		vignette = ("You will not take it, and you say so where they can all hear. The court "
			+ "doesn't understand, and the people do. You were never going to be their king. You "
			+ "were only ever going to be theirs, and they line the road out to tell you so.")
	elif champ:
		vignette = ("No one offers you a crown; you never went for the sword. But the lower town "
			+ "knows what you did for it, and the lower town is not the court. They see you to the "
			+ "edge of the fields the way you would see off one of your own.")
	elif RunManager.earned_title_ids.has(&"camelots_champion"):
		vignette = ("You are gone before the court can turn to name a king. Head down, through the "
			+ "market crowd, into the cool shadow of a borough wall, and you wait for the noise to "
			+ "thin.")
	else:
		vignette = ("The realm is quiet behind you. Caedmon is down, whatever moved him has drawn "
			+ "back out of reach for now, and for the first time in a long while Camelot gets to be only "
			+ "itself.")

	var tail := ("Your part in this telling is played out, and the tale does not go on past "
		+ "here. Not yet. F.A.B.L.E. holds the rest of it the way they hold everything, close "
		+ "and out of reach, until there is more to tell.\n\nYou came the whole first stretch of "
		+ "the road. Thank you for that. When the way opens again, I hope you'll want to see "
		+ "where it goes.")
	return vignette + "\n\n" + tail


## The one-line headline of how the run ended, from the earned titles + champion / abdication
## state (same priority order as the send-off vignette).
func _outcome_headline() -> String:
	if RunManager.has_abdicated:
		return "Abdicated the crown"
	if RunManager.earned_title_ids.has(&"king_of_camelot"):
		return "King of Camelot, the people's king" if RunManager.is_peoples_champion() else "King of Camelot"
	if RunManager.is_peoples_champion() and RunManager.has_excalibur():
		return "Refused the crown: the People's Champion"
	if RunManager.is_peoples_champion():
		return "The People's Champion"
	if RunManager.earned_title_ids.has(&"camelots_champion"):
		return "Camelot's Champion"
	return "Champion of Camelot"


## The summary: how the run ended across the top, the short figures in the file's two columns, then the
## relics and the titles, which can run long, across the panel's full width.
func _build_summary(s: VBoxContainer) -> void:
	var outcome := _add_stat_line(s, "Outcome", _outcome_headline(), Color(0.95, 0.85, 0.3))
	s.move_child(outcome, 0)

	_add_stat_line(_left_column, "HP", "%d / %d" % [RunManager.current_hp, RunManager.max_hp], Color(0.9, 0.3, 0.3))
	_add_stat_line(_left_column, "Gold", str(RunManager.gold), Color(0.95, 0.85, 0.3))
	_add_stat_line(_left_column, "Deck", "%d cards" % RunManager.current_deck.size(), Color(0.7, 0.7, 0.7))
	if RunManager.passion:
		var tier = RunManager.get_passion_tier()
		_add_stat_line(_left_column, "Passion",
			"%d (%s)" % [RunManager.passion.current_value, PassionState.tier_name(tier)],
			Color(0.9, 0.5, 0.2))

	_add_stat_line(_right_column, "Enemies", str(RunManager.run_stats.get("enemies_killed", 0)), Color(0.8, 0.5, 0.5))
	_add_stat_line(_right_column, "Cards", str(RunManager.run_stats.get("cards_played", 0)), Color(0.6, 0.7, 0.8))
	_add_stat_line(_right_column, "Damage", str(RunManager.run_stats.get("damage_dealt", 0)), Color(0.85, 0.55, 0.3))
	_add_stat_line(_right_column, "Time", RunManager.get_run_time_string(), Color(0.55, 0.55, 0.55))

	if RunManager.relics.size() > 0:
		_add_stat_line(s, "Relics", ", ".join(RunManager.get_owned_relic_names()), Color(0.7, 0.6, 0.8))

	var title_names: Array[String] = []
	for id in RunManager.earned_title_ids:
		var td = TitlePool.get_title(id)
		if td:
			title_names.append(td.original_name)
	if not title_names.is_empty():
		_add_stat_line(s, "Titles", ", ".join(title_names), Color(0.8, 0.7, 0.45))


func _add_stat_line(parent: VBoxContainer, label: String, value: String, color: Color) -> HBoxContainer:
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
	return hbox


## Shown once there is a Steam page: the heading, the button and the note take the place of the
## follow block in the file, which is hidden, so the column reads as it would with either.
func _build_wishlist() -> void:
	_follow_header.hide()
	_follow_row.hide()
	var content := _follow_header.get_parent()
	var slot := _follow_header.get_index()

	var header = Label.new()
	header.text = "Wishlist Mythworn on Steam"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 24)
	header.add_theme_color_override("font_color", Color(0.95, 0.82, 0.4))
	content.add_child(header)
	content.move_child(header, slot)

	var btn := _make_button("Wishlist on Steam" if WISHLIST_URL != "" else "Wishlist: coming soon",
		Vector2(300, 56))
	if WISHLIST_URL != "":
		btn.pressed.connect(_on_wishlist_pressed)
	else:
		btn.disabled = true
	content.add_child(btn)
	content.move_child(btn, slot + 1)

	if WISHLIST_URL == "":
		var note = Label.new()
		note.text = "Steam page coming soon."
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.add_theme_font_size_override("font_size", 14)
		note.add_theme_color_override("font_color", Color(0.55, 0.53, 0.5))
		content.add_child(note)
		content.move_child(note, slot + 2)


## A button in the style of the scene file's Play Again button, so the wishlist button, which only
## exists once there is a Steam page, matches the rest of the menus without a second copy of the look.
func _make_button(text: String, min_size := Vector2(220, 52)) -> Button:
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.mouse_default_cursor_shape = _play_again_button.mouse_default_cursor_shape
	b.size_flags_horizontal = _play_again_button.size_flags_horizontal
	b.add_theme_font_size_override("font_size", _play_again_button.get_theme_font_size("font_size"))
	for style_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(style_name, _play_again_button.get_theme_stylebox(style_name))
	for color_name in ["font_color", "font_hover_color", "font_disabled_color"]:
		b.add_theme_color_override(color_name, _play_again_button.get_theme_color(color_name))
	return b


## The motes roll from the engine's generator, so they are made here. They sit just above the
## vignette, behind the text.
func _spawn_particles() -> void:
	for i in 28:
		var p = ColorRect.new()
		p.custom_minimum_size = Vector2(2, 2)
		p.size = Vector2(2, 2)
		var brightness = randf_range(0.7, 1.0)
		p.color = Color(brightness, brightness * 0.85, brightness * 0.3, randf_range(0.15, 0.4))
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
		if p.position.y < -10:
			p.position.y = 1090
			p.position.x = randf_range(0, 1920)


func _on_wishlist_pressed() -> void:
	AudioManager.play_sfx("button_click")
	if WISHLIST_URL != "":
		OS.shell_open(WISHLIST_URL)


func _on_link_pressed(url: String) -> void:
	AudioManager.play_sfx("button_click")
	OS.shell_open(url)


func _on_play_again() -> void:
	AudioManager.play_sfx("button_click")
	RunManager.close_run()
	SceneTransition.change_scene("res://scenes/character_select/character_select_scene.tscn")


func _on_return_to_title() -> void:
	AudioManager.play_sfx("button_click")
	RunManager.close_run()
	SceneTransition.change_scene("res://scenes/title/title_screen.tscn")
