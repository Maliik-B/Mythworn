extends CanvasLayer
## Global popup that fires whenever a title is earned (Events.title_earned).
## Pops in from the top of the screen with the title's flavor and accent color,
## holds while the player reads, dismisses on click or after a timeout.
##
## Stays out of the way of gameplay: sits on a high layer above scene content
## but below SceneTransition's fade. Multiple titles earned in quick succession
## queue up rather than overlapping.

const HOLD_TIMEOUT := 4.0  # seconds before auto-dismiss
const ANIMATE_IN_DURATION := 0.4
const ANIMATE_OUT_DURATION := 0.25
## The card's layout; `_present_card` makes one per title and fills in what the title decides.
const CARD_SCENE := preload("res://scripts/autoloads/title_earned_card.tscn")
const CARD_W := 340.0       # fixed width, in the card's scene file; the card grows downward on hover only
const MARGIN := 24.0        # inset from the top-right corner
## Shown under the title's name when it was earned with both slots full, so the player knows it was
## kept and not put on. A title earned into a free slot is worn at once and gets no line. The card's
## scene file holds the same words.
const KEPT_LINE := "It is known, not worn, because you already hold two titles. Swap them at a rest site."

var _root: Control
var _queue: Array[StringName] = []
var _showing: bool = false
var _current_dismiss_timer: SceneTreeTimer = null
## Track the live card here so the auto-dismiss timer doesn't have to capture
## a reference that may be freed before it fires. The timer reads this and
## no-ops if it's already null.
var _live_card: PanelContainer = null
## While true, earned titles queue without showing. A staged moment holds the toast so nothing
## cheers over it; the scene that held it lets it go on the way out (see `release`).
var _held: bool = false


func _ready() -> void:
	layer = 90  # below SceneTransition (100) but above scene content
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	Events.title_earned.connect(_on_title_earned)


func _on_title_earned(title_id: StringName) -> void:
	_queue.append(title_id)
	if not _showing and not _held:
		_show_next()


## Queue titles instead of showing them until `release`.
func hold() -> void:
	_held = true


## Shows anything held back. Safe to call when nothing is held.
func release() -> void:
	if not _held:
		return
	_held = false
	if not _showing:
		_show_next()


func _show_next() -> void:
	if _queue.is_empty():
		_showing = false
		return
	_showing = true
	var id: StringName = _queue.pop_front()
	_present_card(id)


func _present_card(title_id: StringName) -> void:
	var data: TitleData = TitlePool.get_title(title_id)
	if not data:
		_show_next()
		return

	# Compact card tucked into the TOP-RIGHT corner so it never overlaps event or
	# combat content. Collapsed by default; the full description appears only while
	# the player hovers (at their discretion), and it grows downward, never over the
	# text they might be reading.
	# One card is made for each title, from its scene file: two can be alive at once (one on its way
	# out and the next in), and the border takes the title's own colour, so the card's style is its own.
	var card: PanelContainer = CARD_SCENE.instantiate()
	var style := card.get_theme_stylebox("panel") as StyleBoxFlat
	style.border_color = data.accent_color

	# Badge: "TITLE EARNED" in accent color
	var badge: Label = card.get_node("%Badge")
	badge.add_theme_color_override("font_color", data.accent_color)

	# Title name (Original tier name: players see the title's "true" name when earning)
	var name_lbl: Label = card.get_node("%NameLabel")
	name_lbl.text = data.original_name

	# Only a title that was not put on says so: always visible, not a hover detail. The file holds
	# the line; a title worn at once has none, so it is freed before the card enters the tree.
	if RunManager.active_title_slots.has(title_id):
		card.get_node("%KeptLine").free()

	# Description (Original tier flavor), hidden until hover.
	var desc_lbl: Label = card.get_node("%Description")
	desc_lbl.text = data.original_description

	var hint: Label = card.get_node("%Hint")

	_root.add_child(card)
	_live_card = card
	card.gui_input.connect(_on_card_input.bind(card))

	# Hover expands the details (grows the card downward), at the player's discretion.
	card.mouse_entered.connect(func():
		desc_lbl.visible = true
		hint.text = "click to dismiss"
	)
	card.mouse_exited.connect(func():
		desc_lbl.visible = false
		hint.text = "hover for details · click to dismiss"
	)

	# Slide in from off the right edge into the corner.
	var target_x := _root.size.x - CARD_W - MARGIN
	card.position = Vector2(_root.size.x + 20.0, MARGIN)
	var tween = create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.set_trans(Tween.TRANS_BACK)
	tween.tween_property(card, "position:x", target_x, ANIMATE_IN_DURATION)

	# Auto-dismiss timer reads `_live_card` instead of capturing `card`. When
	# the player manually dismisses, `_live_card` is cleared, so the timer
	# safely no-ops on fire, avoiding Godot's "freed lambda capture" warning
	# and the older bind-typed-arg conversion error.
	_current_dismiss_timer = get_tree().create_timer(HOLD_TIMEOUT)
	_current_dismiss_timer.timeout.connect(_on_auto_dismiss_timeout)


func _on_auto_dismiss_timeout() -> void:
	if is_instance_valid(_live_card):
		_dismiss_card(_live_card)


func _on_card_input(event: InputEvent, card: Control) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_dismiss_card(card)


func _dismiss_card(card: Control) -> void:
	if not is_instance_valid(card):
		# Already gone (e.g. from rapid double-dismiss)
		_live_card = null
		_show_next()
		return
	# Clear the live ref immediately so a pending auto-dismiss timer firing
	# after this point will see null and no-op cleanly.
	if _live_card == card:
		_live_card = null
	# Disable input on the card so a second click doesn't queue another dismiss
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween = create_tween()
	tween.set_ease(Tween.EASE_IN)
	tween.set_parallel(true)
	tween.tween_property(card, "position:x", _root.size.x + 20.0, ANIMATE_OUT_DURATION)
	tween.tween_property(card, "modulate:a", 0.0, ANIMATE_OUT_DURATION)
	tween.chain().tween_callback(func():
		if is_instance_valid(card):
			card.queue_free()
		_show_next()
	)
