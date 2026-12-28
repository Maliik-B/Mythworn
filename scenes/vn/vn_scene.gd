extends Control
## Renders a VNData segment: dialogue beats advanced by click/Enter, then an optional
## choice set whose consequence (a RealmConfig) applies before handing off to the next
## scene. Content-agnostic plumbing: the realm-entry VN and the Fable send-off both feed
## it a VNData via RunManager.pending_vn. See VNData.
##
## The layout is in the scene file, the box the choices go into included, empty and hidden. What a
## segment says, and its choices, are set here.

# A new place fades in over the old one in this many seconds.
const HEAD_FADE := 0.35
# An option's trade, set under its label in the summaries' gold, wrapped at this width.
const DETAIL_COLOR := Color(0.9, 0.8, 0.4)
const DETAIL_FONT_SIZE := 16
const DETAIL_WIDTH := 1300.0
# The key that passes the rest of the scene, as the mark at the panel's corner does. Both act on release,
# and neither shows where there is nothing left to pass.
const SKIP_KEY := KEY_TAB

var _vn: VNData
var _next_scene: String = "res://scenes/map/map_scene.tscn"
var _beat_index: int = 0
var _at_choices: bool = false
var _finishing: bool = false

var _skip_key_down := false

## The running head over the dialogue panel, in the card title's face with a fine rule either side. The
## stack it sits in grows upward from the bottom of the screen, so a panel that grows (options with their
## trade set under them) pushes the head up instead of running under it. It is hidden until a segment names
## its place.
@onready var _head: Control = %Head
@onready var _head_label: Label = %HeadLabel
@onready var _speaker_label: Label = %SpeakerLabel
@onready var _text_label: RichTextLabel = %TextLabel
@onready var _prompt_label: Label = %PromptLabel
## The prompt and the skip mark share the panel's bottom row. The mark has a slot of its own, as wide as the
## mark, so the prompt keeps its place whether the mark shows or not. The mark takes no focus, so the accept
## key never presses it, and a press dragged off it passes nothing.
@onready var _skip_slot: Control = %SkipSlot
@onready var _skip_btn: Button = %SkipButton
## Empty and hidden until a segment offers choices.
@onready var _choices_box: VBoxContainer = %ChoicesBox


func _ready() -> void:
	_vn = RunManager.pending_vn
	if RunManager.pending_vn_next != "":
		_next_scene = RunManager.pending_vn_next
	RunManager.pending_vn = null
	if _vn == null or _vn.beats.is_empty():
		_vn = _fallback_vn()  # direct-launch debug so the scene renders standalone
	# The mark names the key that passes the scene, and its slot is as wide as the mark.
	_skip_btn.text = "▸▸  skip scene (%s)" % OS.get_keycode_string(SKIP_KEY)
	_skip_slot.custom_minimum_size = _skip_btn.get_minimum_size()
	_skip_btn.pressed.connect(_skip)
	_show_beat(0)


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
