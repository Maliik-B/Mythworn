extends Control
## Crown decision after defeating a Camelot act boss while holding Excalibur.
##
## Phase 1 (current): Two-button shell. Both routes lead back to standard act
## transition flow. Take Crown awards King of Camelot title; Refuse Crown
## awards Camelot's Champion. Emits Events.crown_decided(took_crown: bool) so
## Phase 2 can hook governing philosophy modifiers off the same signal without
## restructuring this scene.
##
## Triggered from card_reward_scene._return_to_map when the act is complete
## (RunManager.pending_act_complete) and RunManager.crown_is_offered(): Camelot,
## with Excalibur in hand.
##
## The layout is in the scene file; the two texts a people's champion reads differently are set here.

@onready var _description: Label = %Description
@onready var _take_panel: PanelContainer = %TakePanel
@onready var _refuse_panel: PanelContainer = %RefusePanel
@onready var _refuse_text: Label = %RefuseText


func _ready() -> void:
	_fill_ui()
	AudioManager.play_music("rest")


func _fill_ui() -> void:
	if RunManager.is_peoples_champion():
		# The people got to you first; the crown is still offered, but not only by the court.
		_description.text = ("Caedmon is fallen, and Camelot kneels. But the court is not first to "
			+ "reach you. The common folk come up from the lower town in a slow tide, calling "
			+ "your name with a word in front of it the courtiers would never have chosen. The "
			+ "crown is still held out to you. It is only that now two different hands are holding "
			+ "it, and they do not want the same thing from the one who takes it.\n\nDo you take it?")
		_refuse_text.text = "Stay what they made you. Their champion, not their king."

	_take_panel.gui_input.connect(_on_choice_input.bind(_on_take_crown))
	_refuse_panel.gui_input.connect(_on_choice_input.bind(_on_refuse_crown))


func _on_choice_input(event: InputEvent, callback: Callable) -> void:
	if event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		callback.call()


func _on_take_crown() -> void:
	AudioManager.play_sfx("button_click")
	RunManager.award_crown_title(true)
	Events.crown_decided.emit(true)
	_proceed()


func _on_refuse_crown() -> void:
	AudioManager.play_sfx("button_click")
	RunManager.award_crown_title(false)
	Events.crown_decided.emit(false)
	_proceed()


func _proceed() -> void:
	# Whatever the player chose, the run advances to the act transition.
	# Phase 2 will inject governing philosophy + sub-options before this point.
	SceneTransition.change_scene("res://scenes/act/act_transition_scene.tscn")
