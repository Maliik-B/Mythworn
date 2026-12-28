extends Control
## Shows gold reward and 3 card choices after combat victory. Player picks one or skips.
## The layout is in the scene file; the card faces, the lines the run fills in and the entrance tweens
## are made here.

# Card art icons live in CardVisuals (single source, shared with combat + the
# deck / Passion full-card renders).

var card_choices: Array[CardData] = []
var card_panels: Dictionary = {} # CardData -> PanelContainer
var gold_earned: int = 0
var _inspect: Control

@onready var _title: Label = %Title
@onready var _gold_line: Label = %GoldLine
@onready var _subtitle: Label = %Subtitle
@onready var _card_row: HBoxContainer = %CardRow
@onready var _skip_button: Button = %SkipButton
@onready var _deck_label: Label = %DeckLabel
@onready var _hp_label: Label = %HpLabel
@onready var _gold_total_label: Label = %GoldTotalLabel


func _ready() -> void:
	# Award gold immediately
	gold_earned = RunManager.pending_gold_reward
	RunManager.add_gold(gold_earned)
	RunManager.pending_gold_reward = 0

	# Boss rewards (pending_act_complete is set on boss nodes) get the richer offer:
	# a guaranteed rare + uncommon-or-better, instead of the tier-split hallway reward.
	# The Gracious widens either offer by one card; the row is an HBox, so it just gets wider.
	card_choices = RewardOffers.card_choices(RunManager.pending_act_complete)
	_fill_ui()


# ============================================================
# UI
# ============================================================

func _fill_ui() -> void:
	# Header with entrance animation
	_title.modulate.a = 0.0
	_title.scale = Vector2(0.5, 0.5)
	_title.pivot_offset = Vector2(960, 24)

	var title_tween = create_tween().set_parallel(true)
	title_tween.tween_property(_title, "modulate:a", 1.0, 0.5)
	title_tween.tween_property(_title, "scale", Vector2.ONE, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	# Gold reward: a line for gold that was paid, and none otherwise.
	_gold_line.visible = gold_earned > 0
	if gold_earned > 0:
		_gold_line.text = "+%d Gold (Total: %d)" % [gold_earned, RunManager.gold]

	# Subtitle with passion value + tier (the value drives which pole the reward split
	# favors, so surface the number, not just the tier name).
	var tier = RunManager.get_passion_tier()
	var tier_name = PassionState.tier_name(tier)
	var passion_value := RunManager.passion.current_value if RunManager.passion else 0
	_subtitle.text = "Choose a card. Passion: %d (%s)" % [passion_value, tier_name]

	# Card choices
	var delay := 0.0
	for card in card_choices:
		var panel = _create_card_panel(card)
		panel.modulate.a = 0.0
		panel.position.y = 40
		_card_row.add_child(panel)
		card_panels[card] = panel
		var t = create_tween().set_parallel(true)
		t.tween_property(panel, "modulate:a", 1.0, 0.24).set_delay(delay + 0.1)
		t.tween_property(panel, "position:y", 0, 0.24).set_delay(delay + 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		delay += 0.08

	_skip_button.pressed.connect(_on_skip)

	# Bottom info
	_deck_label.text = "Deck: %d cards" % RunManager.current_deck.size()
	_hp_label.text = "HP: %d / %d" % [RunManager.current_hp, RunManager.max_hp]
	_gold_total_label.text = "Gold: %d" % RunManager.gold


# ============================================================
# CARD PANEL
# ============================================================

func _create_card_panel(card: CardData) -> PanelContainer:
	var panel := CardFace.build(card, null, CardSigil.build(card))

	# Make all children pass clicks through to the panel
	_ignore_mouse_recursive(panel.get_child(0))

	# Click handler: a left click takes the card, a right click opens it enlarged.
	panel.gui_input.connect(_on_card_input.bind(card))
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	# Hover animation
	panel.mouse_entered.connect(func():
		var t = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		t.tween_property(panel, "scale", Vector2(1.06, 1.06), 0.12)
	)
	panel.mouse_exited.connect(func():
		var t = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		t.tween_property(panel, "scale", Vector2.ONE, 0.12)
	)

	return panel



func _ignore_mouse_recursive(control: Control) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in control.get_children():
		if child is Control:
			_ignore_mouse_recursive(child)


func _on_card_input(event: InputEvent, card: CardData) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		_open_inspect(card)
	elif event.button_index == MOUSE_BUTTON_LEFT:
		_pick_card(card)


## The card enlarged, with its rarity, flavor and keyword reminders; any click closes it.
func _open_inspect(card: CardData) -> void:
	_close_inspect()
	_inspect = CardInspect.build(card, CardFace.build(card, null, CardSigil.build(card)), _close_inspect)
	add_child(_inspect)


func _close_inspect() -> void:
	if is_instance_valid(_inspect):
		_inspect.queue_free()
	_inspect = null


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and is_instance_valid(_inspect):
		_close_inspect()
		get_viewport().set_input_as_handled()


func _pick_card(card: CardData) -> void:
	AudioManager.play_sfx("button_click")
	RunManager.add_card_to_deck(card)
	_return_to_map()


func _on_skip() -> void:
	AudioManager.play_sfx("button_click")
	_return_to_map()


func _return_to_map() -> void:
	if RunManager.pending_act_complete:
		# The run's rules say whether the crown is offered before the act's end; this screen
		# only picks the scene that follows.
		if RunManager.crown_is_offered():
			SceneTransition.change_scene("res://scenes/camelot/crown_decision_scene.tscn")
		else:
			SceneTransition.change_scene("res://scenes/act/act_transition_scene.tscn")
	else:
		SceneTransition.change_scene("res://scenes/map/map_scene.tscn")
