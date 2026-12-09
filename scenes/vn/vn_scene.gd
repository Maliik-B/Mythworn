extends Control
## Renders a VNData segment: dialogue beats advanced by click/Enter, then an optional
## choice set whose consequence (a RealmConfig) applies before handing off to the next
## scene. Content-agnostic plumbing: the realm-entry VN and the Fable send-off both feed
## it a VNData via RunManager.pending_vn. See VNData.

# The running head: a setting beat's place and time, set above the panel in the card title's face.
const HEAD_FONT_SIZE := 40
const HEAD_COLOR := Color(0.88, 0.76, 0.48)
const HEAD_RULE_LENGTH := 150.0
const HEAD_FADE := 0.35
const PANEL_HEIGHT := 260.0
# An option's trade, set under its label in the summaries' gold, wrapped at this width.
const DETAIL_COLOR := Color(0.9, 0.8, 0.4)
const DETAIL_FONT_SIZE := 16
const DETAIL_WIDTH := 1300.0
# The mark that passes the rest of the scene, set in the click prompt's ink at the panel's corner, and
# the key that does the same. Both act on release, and neither shows where there is nothing left to pass.
const SKIP_KEY := KEY_TAB
const SKIP_INK := Color(1, 1, 1, 0.5)
const SKIP_INK_HOVER := Color(1, 1, 1, 0.85)

var _vn: VNData
var _next_scene: String = "res://scenes/map/map_scene.tscn"
var _beat_index: int = 0
var _at_choices: bool = false
var _finishing: bool = false

var _speaker_label: Label
var _text_label: RichTextLabel
var _prompt_label: Label
var _skip_btn: Button
var _skip_key_down := false
var _choices_box: VBoxContainer
var _head: Control
var _head_label: Label


func _ready() -> void:
	_vn = RunManager.pending_vn
	if RunManager.pending_vn_next != "":
		_next_scene = RunManager.pending_vn_next
	RunManager.pending_vn = null
	if _vn == null or _vn.beats.is_empty():
		_vn = _fallback_vn()  # direct-launch debug so the scene renders standalone
	_build_ui()
	_show_beat(0)


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.03, 0.06, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# The running head over the dialogue panel, stacked up from the bottom of the screen, so a panel
	# that grows (options with their trade set under them) pushes the head up instead of running under
	# it. The head sits centred with a fine rule either side, hidden until a segment names its place.
	var stack := VBoxContainer.new()
	stack.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	stack.offset_left = 120
	stack.offset_right = -120
	stack.offset_top = -80
	stack.offset_bottom = -80
	stack.grow_vertical = Control.GROW_DIRECTION_BEGIN
	stack.add_theme_constant_override("separation", 14)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stack)
	_head = CenterContainer.new()
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.visible = false
	stack.add_child(_head)
	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 28)
	head_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.add_child(head_row)
	head_row.add_child(_head_rule())
	_head_label = Label.new()
	_head_label.add_theme_font_override("font", load(CardFace.TITLE_FONT_PATH))
	_head_label.add_theme_font_size_override("font_size", HEAD_FONT_SIZE)
	_head_label.add_theme_color_override("font_color", HEAD_COLOR)
	head_row.add_child(_head_label)
	head_row.add_child(_head_rule())

	# Dialogue panel across the lower third.
	var panel := PanelContainer.new()
	panel.custom_minimum_size.y = PANEL_HEIGHT
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.09, 0.14, 0.96)
	style.set_border_width_all(2)
	style.border_color = Color(0.85, 0.72, 0.35, 0.8)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", style)
	stack.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	_speaker_label = Label.new()
	_speaker_label.add_theme_font_size_override("font_size", 24)
	vbox.add_child(_speaker_label)

	_text_label = RichTextLabel.new()
	_text_label.bbcode_enabled = true
	_text_label.fit_content = true
	_text_label.scroll_active = false
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text_label.custom_minimum_size = Vector2(0, 110)
	_text_label.add_theme_font_size_override("normal_font_size", 20)
	vbox.add_child(_text_label)

	# The prompt and the skip mark share the panel's bottom row. The mark has a slot of its own, so the
	# prompt keeps its place whether the mark shows or not.
	var prompt_row := HBoxContainer.new()
	prompt_row.add_theme_constant_override("separation", 24)
	vbox.add_child(prompt_row)
	_prompt_label = Label.new()
	_prompt_label.text = "▸  click to continue"
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_prompt_label.modulate = Color(1, 1, 1, 0.5)
	_prompt_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prompt_row.add_child(_prompt_label)
	prompt_row.add_child(_build_skip_mark())

	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 8)
	_choices_box.visible = false
	vbox.add_child(_choices_box)


## The skip mark: a flat button in the prompt's ink, in a slot as wide as the mark, so hiding it moves nothing.
## It takes no focus, so the accept key never presses it, and a press dragged off it passes nothing.
func _build_skip_mark() -> Control:
	_skip_btn = Button.new()
	_skip_btn.text = "▸▸  skip scene (%s)" % OS.get_keycode_string(SKIP_KEY)
	_skip_btn.flat = true
	_skip_btn.focus_mode = Control.FOCUS_NONE
	_skip_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_skip_btn.add_theme_color_override("font_color", SKIP_INK)
	_skip_btn.add_theme_color_override("font_hover_color", SKIP_INK_HOVER)
	_skip_btn.add_theme_color_override("font_pressed_color", SKIP_INK_HOVER)
	_skip_btn.add_theme_color_override("font_focus_color", SKIP_INK)
	_skip_btn.pressed.connect(_skip)
	var slot := Control.new()
	slot.custom_minimum_size = _skip_btn.get_minimum_size()
	slot.add_child(_skip_btn)
	_skip_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return slot


func _head_rule() -> ColorRect:
	var rule := ColorRect.new()
	rule.color = Color(HEAD_COLOR, 0.55)
	rule.custom_minimum_size = Vector2(HEAD_RULE_LENGTH, 1.5)
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule


## A new place fades in over the old one; the same place named again changes nothing.
func _set_head(text: String) -> void:
	if _head.visible and _head_label.text == text:
		return
	_head_label.text = text
	_head.visible = true
	_head.modulate.a = 0.0
	create_tween().tween_property(_head, "modulate:a", 1.0, HEAD_FADE)


func _show_beat(idx: int) -> void:
	# Setting beats are read as the head, not as lines: each one passed over replaces the head, and the
	# panel shows the first ordinary beat after them, so a setting costs no click.
	while idx < _vn.beats.size() and _vn.beats[idx].setting:
		_set_head(_vn.beats[idx].text)
		idx += 1
	if idx >= _vn.beats.size():
		# A segment that ends on a setting line has nothing under it; the next click moves on.
		_beat_index = _vn.beats.size() - 1
		_speaker_label.visible = false
		_text_label.text = ""
		_prompt_label.visible = _vn.choices.is_empty()
		_refresh_skip()
		return
	_beat_index = idx
	var beat: VNData.VNBeat = _vn.beats[idx]
	_speaker_label.text = beat.speaker
	_speaker_label.modulate = beat.speaker_color
	_speaker_label.visible = beat.speaker != ""
	_text_label.text = beat.text
	var last := idx >= _vn.beats.size() - 1
	# Hide the "click to continue" prompt only when the next input is a choice, not a click.
	_prompt_label.visible = not (last and not _vn.choices.is_empty())
	_refresh_skip()


## The last beat that is a line, not a setting: where a skip lands. -1 for a scene of settings only.
func _last_ordinary_beat() -> int:
	for i in range(_vn.beats.size() - 1, -1, -1):
		if not _vn.beats[i].setting:
			return i
	return -1


## True while there is a beat ahead of the one shown to pass: not at the choices, not finishing, not on
## the last line (the closing line a choice's outcome makes is that, too).
func _can_skip() -> bool:
	return not _at_choices and not _finishing and _last_ordinary_beat() > _beat_index


func _refresh_skip() -> void:
	_skip_btn.visible = _can_skip()


## Passes the rest of the scene to its last line. The running head ends on the last setting line passed,
## as if each had been read. A scene with choices shows them at once, with that last line; nothing is
## chosen and no realm configuration is applied. A scene without choices waits on the click that ends it.
func _skip() -> void:
	if not _can_skip():
		return
	var last := _last_ordinary_beat()
	var place := -1
	for i in range(_beat_index + 1, last):
		if _vn.beats[i].setting:
			place = i
	if place >= 0:
		_set_head(_vn.beats[place].text)
	_show_beat(last)
	if last == _vn.beats.size() - 1 and not _vn.choices.is_empty():
		_show_choices()


func _input(event: InputEvent) -> void:
	if _at_choices or _finishing:
		return
	# The key acts on release; a release is taken only if its press was seen here, so a key held down
	# through a scene change passes nothing.
	if event is InputEventKey and event.keycode == SKIP_KEY and not event.echo:
		if event.pressed:
			_skip_key_down = true
		elif _skip_key_down:
			_skip_key_down = false
			_skip()
		return
	var advance := false
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		# A press on the skip mark is the mark's own, never also a click that turns the page.
		if _skip_btn.visible and _skip_btn.get_global_rect().has_point(event.position):
			return
		advance = true
	elif event.is_action_pressed("ui_accept"):
		advance = true
	if advance:
		_advance()


func _advance() -> void:
	if _beat_index < _vn.beats.size() - 1:
		_show_beat(_beat_index + 1)
	elif _vn.choices.is_empty():
		_finish()
	else:
		_show_choices()


func _show_choices() -> void:
	_at_choices = true
	_prompt_label.visible = false
	_refresh_skip()
	for c in _vn.choices:
		var btn := Button.new()
		btn.add_theme_font_size_override("font_size", 20)
		btn.pressed.connect(_on_choice.bind(c))
		if c.detail == "":
			btn.text = c.label
		else:
			_set_choice_detail(btn, c)
		_choices_box.add_child(btn)
	_choices_box.visible = true


## An option that says what it will change: its label, and the trade under it in the summaries'
## gold. The button keeps the height of the two, however the trade wraps.
func _set_choice_detail(btn: Button, c: VNData.VNChoice) -> void:
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(col)
	var label := Label.new()
	label.text = c.label
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	col.add_child(label)
	var detail := Label.new()
	detail.text = c.detail
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.custom_minimum_size.x = DETAIL_WIDTH
	detail.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	detail.add_theme_font_size_override("font_size", DETAIL_FONT_SIZE)
	detail.add_theme_color_override("font_color", DETAIL_COLOR)
	col.add_child(detail)
	var fit := func(): btn.custom_minimum_size.y = col.get_combined_minimum_size().y + 20.0
	col.minimum_size_changed.connect(fit)
	fit.call()


func _on_choice(choice: VNData.VNChoice) -> void:
	# Apply the realm-shape consequence (if any); this is how the realm-entry VN sets the
	# run's realm state before the map opens. apply_realm_config also queues the map_boon,
	# applies any passion_shift, and emits realm_configured.
	if choice.config != null:
		RunManager.apply_realm_config(choice.config)
	_choices_box.visible = false
	for ch in _choices_box.get_children():
		ch.queue_free()
	if choice.result_text != "":
		# Show the outcome as a closing narration beat; the next click finishes. Clearing
		# choices makes _advance route to _finish.
		_vn.choices.clear()
		_vn.beats.append(VNData.VNBeat.new("", choice.result_text, Color(0.75, 0.78, 0.85)))
		_at_choices = false
		_show_beat(_vn.beats.size() - 1)
	else:
		_finish()


func _finish() -> void:
	if _finishing:
		return
	_finishing = true
	_refresh_skip()
	# Chain to the next queued VN segment (send-off -> realm-entry), if any; otherwise
	# hand off to the final destination captured at _ready (the map by default).
	if not RunManager.pending_vn_queue.is_empty():
		RunManager.pending_vn = RunManager.pending_vn_queue.pop_front()
		SceneTransition.change_scene("res://scenes/vn/vn_scene.tscn")
	else:
		SceneTransition.change_scene(_next_scene)


func _fallback_vn() -> VNData:
	var vn := VNData.new()
	vn.add_beat("Bram", "Filled it with everything we still have on Camelot. Lore never sticks around more than a couple days.")
	vn.add_beat("Neve", "Go on. Come back in one piece. You're bad at that.")
	return vn
