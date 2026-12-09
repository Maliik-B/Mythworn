class_name HoverNote
extends CanvasLayer
## The one panel that says what a thing on the screen is: a status, a power, an item in the pack.
## Hovering a marked control shows it once the pointer has rested there for SHOW_DELAY_SEC (a pointer
## sweeping across the screen says nothing), and at once when a note is already up or lingering, so
## moving from one marked thing to the next reads without a wait. A click on a control marked to pin
## shows its note at once and keeps it up, where it is, until a click anywhere else. It replaces the
## engine tooltip on those controls, so there is only ever one panel and it reads on the page:
## parchment, ink and the card faces' type.
##
## A note can carry linked entries: each is its own box beside the note's, one level only (a linked
## box never opens another), each once. An entry is a term {name, text}, or a CardData, drawn as a
## small card face (a card or a move that gives a card shows the card it gives). A note marked with
## `link_body` also shows a box for every glossary term its body names, so a sentence that says
## "Poison" or "Block" never leaves the word unexplained.
##
## A host adds one (`add_child(HoverNote.new())`) and marks controls with `HoverNote.mark`, or with
## `HoverNote.mark_live` when the words depend on the moment (an intent's numbers, the Passion tier).
## Sources are found by hit-testing a group rather than by hover signals, since the hosts rebuild
## their chips on every refresh and a chip freed under the cursor never says the mouse left it.

const GROUP := &"hover_note"
const WIDTH := 320.0
const PAD := 14.0
const GAP := 8.0  # between the panel and the thing it describes
const EDGE := 10.0  # the closest the panel comes to the screen's edge
const TITLE_SIZE := 22
const BODY_SIZE := 18
const ASIDE_SIZE := 17
## How long the pointer rests on a marked control before its note shows.
const SHOW_DELAY_SEC := 0.5
## How long a note stays up after the pointer leaves the control it describes, so it can be read
## while the pointer drifts off.
const LINGER_SEC := 2.0
## A linked card face is drawn at this fraction of the hand card's size.
const CARD_SCALE := 0.8

## Returns true while the host wants no panel at all (a card being dragged, a view open over the
## scene). Optional.
var blocked: Callable = Callable()

var _panel: PanelContainer = null  # the note's own box
var _linked: Array[Control] = []  # the boxes (or card faces) of its linked entries, beside it
var _shown_key := ""
var _pinned := false
var _left_msec := -1  # when the pointer left the control the panel describes; -1 while it is on one
var _resting_on: Control = null  # the marked control the pointer is waiting on for its delay
var _resting_msec := 0


## Marks `control` as described by the panel. `kind` is a short line under the title (a status's
## kind, an item's use); `aside` is set dim at the foot (a flavor line, how a status fades). With
## `pins`, a click on it keeps the panel up and is used up, so it cannot also land on what is behind;
## leave it off for a button, whose click must still press it. With `below`, the panel sits under the
## control (above it only when there is no room), for a card that is read from its top. `linked` is
## a list of entries shown in boxes beside the note; with `link_body`, the glossary terms the body
## names are linked too.
static func mark(control: Control, title: String, body: String, kind := "", aside := "",
		pins := false, below := false, linked: Array = [], link_body := false) -> void:
	control.tooltip_text = ""
	control.add_to_group(GROUP)
	control.set_meta("note", {"title": title, "kind": kind, "body": body, "aside": aside,
		"linked": linked, "link_body": link_body})
	control.set_meta("note_pins", pins)
	control.set_meta("note_below", below)
	if control.has_meta("note_fn"):
		control.remove_meta("note_fn")


## Marks `control` with a note made when it is hovered: `provider` returns the note as a Dictionary
## (title, kind, body, aside, linked, link_body, enemy_block, right), or an empty one for no note now.
static func mark_live(control: Control, provider: Callable, pins := false, below := false) -> void:
	control.tooltip_text = ""
	control.add_to_group(GROUP)
	control.set_meta("note_fn", provider)
	control.set_meta("note_pins", pins)
	control.set_meta("note_below", below)


func _init() -> void:
	layer = 98  # over the scene and its effects, under the pause menu (99) and the fade (100)
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	if _is_blocked():
		_close()
		_resting_on = null
		return
	if _pinned:
		return
	tick(_source_at(get_viewport().get_mouse_position()), Time.get_ticks_msec())


## One step of the hover: the marked control under the pointer (or null) at `now_msec`. A note shows
## when the pointer has rested on its control for SHOW_DELAY_SEC, or at once while a note is up.
func tick(source: Control, now_msec: int) -> void:
	if source != null:
		_left_msec = -1
		if _panel != null:
			_resting_on = null
			_show_for(source)
			return
		if source != _resting_on:
			_resting_on = source
			_resting_msec = now_msec
		if show_delay_done(float(now_msec - _resting_msec) / 1000.0):
			_show_for(source)
	else:
		_resting_on = null
		if _panel != null:
			if _left_msec < 0:
				_left_msec = now_msec
			if not linger_holds(float(now_msec - _left_msec) / 1000.0):
				_close()


func _input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if _is_blocked():
		return
	var source := _source_at(event.position)
	if source != null and source.get_meta("note_pins", false):
		_pinned = false
		_show_for(source)
		_pinned = true
		get_viewport().set_input_as_handled()
	elif _pinned:
		_pinned = false
		_close()
	elif source == null:
		_close()  # a click anywhere else ends a lingering note at once


## Whether a note whose pointer left `seconds` ago is still up. Pure, so a test can read the rule.
static func linger_holds(seconds: float) -> bool:
	return seconds < LINGER_SEC


## Whether a pointer that has rested on a marked control for `seconds` has waited long enough.
static func show_delay_done(seconds: float) -> bool:
	return seconds >= SHOW_DELAY_SEC


## True while the panel is pinned. For the host's own clicks and for tests.
func is_pinned() -> bool:
	return _pinned


## The panel's words, or "" with none up. For tests.
func shown_title() -> String:
	return _panel.get_meta("title", "") if _panel != null else ""


## The names of the linked entries up beside the panel, in order. For tests.
func linked_titles() -> PackedStringArray:
	var out: PackedStringArray = []
	for box in _linked:
		out.append(box.get_meta("title", ""))
	return out


## The linked boxes themselves, in order. For tests.
func linked_boxes() -> Array[Control]:
	return _linked


## The screen rectangle of every box up (the note's own, then the linked ones). For tests.
func box_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for box in all_boxes():
		out.append(Rect2(box.position, box.size))
	return out


func all_boxes() -> Array[Control]:
	var out: Array[Control] = []
	if _panel != null:
		out.append(_panel)
	out.append_array(_linked)
	return out


## Takes the panel down, pinned or not. Hosts call this when they open something over the scene.
func dismiss() -> void:
	_pinned = false
	_close()


func _is_blocked() -> bool:
	if get_tree().paused:
		return true
	return blocked.is_valid() and blocked.call()


## A marked control's note: the one it was marked with, or the one its provider makes now.
static func note_of(source: Control) -> Dictionary:
	if source.has_meta("note_fn"):
		var made: Variant = source.get_meta("note_fn").call()
		return made if made is Dictionary else {}
	return source.get_meta("note", {})


## The topmost visible marked control under `pos` that has a note now, or null.
func _source_at(pos: Vector2) -> Control:
	var best: Control = null
	for node in get_tree().get_nodes_in_group(GROUP):
		if node is Control and node.is_visible_in_tree() and not node.is_queued_for_deletion() \
				and node.get_global_rect().has_point(pos) and (best == null or _above(node, best)) \
				and not note_of(node).is_empty():
			best = node
	return best


## Whether `a` is drawn over `b`: a higher z first, then the later in the tree.
static func _above(a: Control, b: Control) -> bool:
	if a.z_index != b.z_index:
		return a.z_index > b.z_index
	return a.is_greater_than(b)


## The entries a note links: its own list, then each glossary term its body names (when it asks),
## each once and never the note's own title. A note from an enemy (`enemy_block`) links the
## enemy's Block, not yours.
static func linked_terms(note: Dictionary) -> Array:
	var out: Array = []
	var seen := {String(note.get("title", "")).to_lower(): true}
	var candidates: Array = note.get("linked", []).duplicate()
	if note.get("link_body", false):
		candidates.append_array(Glossary.in_text(String(note.get("body", "")),
			Glossary.linkable(note.get("enemy_block", false)), true))
	for entry in candidates:
		var key: String = (entry.card_name if entry is CardData else String(entry["name"])).to_lower()
		if not seen.has(key):
			seen[key] = true
			out.append(entry)
	return out


func _show_for(source: Control) -> void:
	var note := note_of(source)
	var linked := linked_terms(note)
	var names: Array = []
	for entry in linked:
		names.append(entry.card_name if entry is CardData else entry["name"])
	var key := "%s|%s|%s|%s|%s" % [note.get("title", ""), note.get("kind", ""), note.get("body", ""),
		note.get("aside", ""), names]
	if key != _shown_key or _panel == null:
		_close()
		_shown_key = key
		_panel = _build(note)
		add_child(_panel)
		for entry in linked:
			var box: Control = _card_face(entry) if entry is CardData \
				else _build({"title": entry["name"], "kind": "", "body": entry["text"], "aside": ""})
			add_child(box)
			_linked.append(box)
	_place(source.get_global_rect(), source.get_meta("note_below", false), note)


func _close() -> void:
	_left_msec = -1
	_resting_on = null
	for box in all_boxes():
		remove_child(box)
		box.queue_free()
	_panel = null
	_linked.clear()
	_shown_key = ""


func _box_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = StageSkin.c("note_bg")
	style.border_color = StageSkin.c("note_edge")
	style.set_border_width_all(2)
	style.set_corner_radius_all(0 if StageSkin.is_page() else 8)
	style.set_content_margin_all(PAD)
	return style


func _build(note: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_meta("title", note.get("title", ""))
	panel.add_theme_stylebox_override("panel", _box_style())

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)
	column.add_child(_label(note.get("title", ""), CardFace.TITLE_FONT_PATH, TITLE_SIZE, StageSkin.c("note_ink")))
	if note.get("kind", "") != "":
		column.add_child(_label(note.get("kind", ""), CardFace.RULES_FONT_PATH, ASIDE_SIZE, StageSkin.c("note_dim")))
	if note.get("body", "") != "":
		column.add_child(_label(note.get("body", ""), CardFace.RULES_FONT_PATH, BODY_SIZE, StageSkin.c("note_ink")))
	if note.get("aside", "") != "":
		var rule := ColorRect.new()
		rule.color = StageSkin.c("note_dim")
		rule.custom_minimum_size = Vector2(0, 1)
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(rule)
		column.add_child(_label(note.get("aside", ""), CardFace.RULES_FONT_PATH, ASIDE_SIZE, StageSkin.c("note_dim")))
	return panel


## A card as a linked entry: its face, drawn small, with no links of its own.
static func card_face_box(card: CardData) -> Control:
	var face := CardFace.build(card, null, CardSigil.build(card))
	var size := CardFace.SIZE * CARD_SCALE
	var holder := Control.new()
	holder.custom_minimum_size = size
	holder.size = size
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.set_meta("title", card.card_name)
	face.pivot_offset = Vector2.ZERO
	face.scale = Vector2(CARD_SCALE, CARD_SCALE)
	face.position = Vector2.ZERO
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(face)
	return holder


func _card_face(card: CardData) -> Control:
	return card_face_box(card)


func _label(text: String, font_path: String, font_size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = WIDTH - PAD * 2.0
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", load(font_path))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	return label


## Above the thing it describes, its left edges lined up; below it when there is no room above. A
## note to the right of a tall thing (`right`, a gap from its right edge) sits level with the pointer. Linked boxes go in
## columns beside the note: to its right, or to its left when there is no room.
func _place(around: Rect2, below := false, note := {}) -> void:
	var screen := get_viewport().get_visible_rect().size
	var whole := Rect2(EDGE, EDGE, screen.x - 2.0 * EDGE, screen.y - 2.0 * EDGE)
	var size := _panel.get_combined_minimum_size()
	_panel.size = size
	var y := around.end.y + GAP if below else around.position.y - size.y - GAP
	if below and y + size.y > screen.y - EDGE:
		y = around.position.y - size.y - GAP  # no room underneath
	elif y < EDGE:
		y = around.end.y + GAP
	var x := clampf(around.position.x, EDGE, screen.x - size.x - EDGE)
	_panel.position = Vector2(x, minf(y, screen.y - size.y - EDGE))
	if note.get("right", 0.0) > 0.0:
		var x_right := minf(around.end.x + float(note["right"]), screen.x - size.x - EDGE)
		var y_at := clampf(get_viewport().get_mouse_position().y - size.y / 2.0, EDGE, screen.y - size.y - EDGE)
		_panel.position = Vector2(x_right, y_at)
	if not _linked.is_empty():
		_flow_beside(_linked, Rect2(_panel.position, _panel.size), _panel.position.y, whole)


## Lays `boxes` in columns starting at `top`, each as tall as `band` allows, to the right of `around`
## or, when the columns do not fit there, to its left.
func _flow_beside(boxes: Array, around: Rect2, top: float, band: Rect2) -> void:
	var columns: Array = []
	var column: Array = []
	var y := top
	for box in boxes:
		box.size = box.get_combined_minimum_size()
		if not column.is_empty() and y + box.size.y > band.end.y:
			columns.append(column)
			column = []
			y = top
		column.append(box)
		y += box.size.y + GAP
	if not column.is_empty():
		columns.append(column)
	var step := WIDTH + GAP
	var count := columns.size()
	var fit_right := maxi(0, int((band.end.x - (around.end.x + GAP) + GAP) / step))
	var fit_left := maxi(0, int((around.position.x - GAP - band.position.x + GAP) / step))
	# All the columns go on the side that holds them; when neither does, the side with more room
	# takes what it can and the rest go on the other, so no two boxes ever overlap.
	var right_first := count <= fit_right or (count > fit_left and fit_right >= fit_left)
	var on_first := clampi(fit_right if right_first else fit_left, 1, count)
	for i in count:
		var first := i < on_first
		var on_right := first == right_first
		var slot := i if first else i - on_first
		if not right_first and on_first == count:
			slot = count - 1 - i  # all on the left: in reading order, the last next to the control
		var x := around.end.x + GAP + slot * step if on_right \
				else around.position.x - GAP - WIDTH - slot * step
		x = clampf(x, band.position.x, maxf(band.position.x, band.end.x - WIDTH))
		var cy := top
		for box in columns[i]:
			box.position = Vector2(x, cy)
			cy += box.size.y + GAP
