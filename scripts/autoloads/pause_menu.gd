extends CanvasLayer
## Pause menu autoload: ESC to toggle from any gameplay scene.
## Includes inline settings (volume sliders, mute, fullscreen, screen shake). M mutes and unmutes
## all sound from any scene.
## Process mode is ALWAYS so it works while the tree is paused. Its layout is pause_menu.tscn, which
## the project loads as the autoload; its layer, 99, sits below SceneTransition (100) and above
## everything else.

# Scenes where ESC should NOT open the pause menu
const EXCLUDED_SCENES: PackedStringArray = [
	"TitleScreen", "title_screen",
	"CharacterSelectScene", "character_select_scene",
	"SettingsScene", "settings_scene",
	"SplashScene", "splash_scene",
	"GameOverScene", "game_over_scene",
]

## The key that mutes and unmutes all sound, acting on its release. The menus name it beside their toggle.
const MUTE_KEY := KEY_M

## Said when Save and Quit's own save fails. The last save on disk still stands.
const SAVE_FAILED_LINE := "Your run could not be saved. If you quit now, Continue will start from your last save."

var _visible := false
## The dark veil over the game. It stops clicks, so nothing underneath is pressed while the menu is up.
@onready var _overlay: ColorRect = %Overlay
## Centred by the container around it. Its pivot is set in `_ready` (about its middle), which the scale
## animation grows it from.
@onready var _panel: PanelContainer = %Panel
@onready var _resume_btn: Button = %ResumeButton
@onready var _settings_btn: Button = %SettingsButton
@onready var _abandon_btn: Button = %AbandonButton
@onready var _save_quit_btn: Button = %SaveQuitButton
## A page in a browser has no desktop to quit to, and quit() there does nothing, so it has no button.
@onready var _quit_btn: Button = %QuitButton
@onready var _confirm_msg: Label = %ConfirmMessage
@onready var _confirm_abandon_btn: Button = %ConfirmAbandonButton
@onready var _confirm_cancel_btn: Button = %ConfirmCancelButton
## Shown in place of the buttons when Save and Quit's own save fails: quit anyway, or go back.
@onready var _save_failed_container: VBoxContainer = %SaveFailedBox
## What happened, then why, then what quitting means: the reason sits under the first sentence.
@onready var _save_failed_msg: Label = %SaveFailedMessage
@onready var _save_failed_reason: Label = %SaveFailedReason
@onready var _save_failed_after: Label = %SaveFailedAfter
@onready var _quit_anyway_btn: Button = %QuitAnywayButton
@onready var _save_failed_back_btn: Button = %SaveFailedBackButton
@onready var _confirm_container: VBoxContainer = %ConfirmBox
@onready var _settings_container: VBoxContainer = %SettingsBox
@onready var _main_buttons_container: VBoxContainer = %MainButtons
@onready var _music_slider: HSlider = %MusicSlider
@onready var _sfx_slider: HSlider = %SfxSlider
@onready var _mute_label: Label = %MuteLabel
## Mutes all sound at once, the sliders above it keeping their values.
@onready var _mute_check: CheckButton = %MuteCheck
@onready var _fullscreen_check: CheckButton = %FullscreenCheck
@onready var _shake_check: CheckButton = %ShakeCheck
@onready var _settings_back_btn: Button = %SettingsBackButton
var _showing_settings := false
var _showing_confirm := false


func _ready() -> void:
	_panel.pivot_offset = Vector2(230, 200)
	if OS.has_feature("web"):
		_quit_btn.visible = false
	# The words the file holds as a screen build gives them: the failed save's three lines, split at its
	# first sentence, and the mute's label, which names its key. The reason is said when a save fails.
	var said := SAVE_FAILED_LINE.split(". ", true, 1)
	_save_failed_msg.text = said[0] + "."
	_save_failed_after.text = said[1]
	_mute_label.text = mute_label()
	# The four controls start from the profile; it may not be read yet at this point, and
	# _show_settings refreshes them each time the panel opens. They are set before anything is
	# connected, and with no signal, so nothing is written on startup.
	_music_slider.set_value_no_signal(ProfileManager.music_volume)
	_sfx_slider.set_value_no_signal(ProfileManager.sfx_volume)
	_mute_check.set_pressed_no_signal(ProfileManager.muted)
	_fullscreen_check.set_pressed_no_signal(ProfileManager.fullscreen)
	_shake_check.set_pressed_no_signal(ProfileManager.screen_shake)
	_resume_btn.pressed.connect(_on_resume)
	_settings_btn.pressed.connect(_on_settings)
	_save_quit_btn.pressed.connect(_on_save_and_quit)
	_abandon_btn.pressed.connect(_on_abandon)
	_quit_btn.pressed.connect(_on_quit)
	_confirm_abandon_btn.pressed.connect(_on_confirm_abandon)
	_confirm_cancel_btn.pressed.connect(_on_cancel_abandon)
	_quit_anyway_btn.pressed.connect(_on_quit_anyway)
	_save_failed_back_btn.pressed.connect(_on_save_failed_back)
	_music_slider.value_changed.connect(_on_music_volume_changed)
	_sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	_mute_check.toggled.connect(_on_mute_toggled)
	ProfileManager.muted_changed.connect(_on_muted_changed)
	_fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	_shake_check.toggled.connect(_on_shake_toggled)
	_settings_back_btn.pressed.connect(_hide_settings)
	_hide_menu()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == MUTE_KEY and not event.pressed and not event.echo:
		ProfileManager.toggle_muted()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		if _showing_confirm:
			_hide_confirm()
			get_viewport().set_input_as_handled()
		elif _save_failed_container.visible:
			_hide_save_failed()
			get_viewport().set_input_as_handled()
		elif _showing_settings:
			_hide_settings()
			get_viewport().set_input_as_handled()
		elif _visible:
			_hide_menu()
			get_viewport().set_input_as_handled()
		else:
			if _should_allow_pause():
				_show_menu()
				get_viewport().set_input_as_handled()


# ============================================================
# Scene check
# ============================================================

func _should_allow_pause() -> bool:
	var current_scene = get_tree().current_scene
	if not current_scene:
		return false
	var scene_name: String = current_scene.name
	# Also check the script/scene filename
	var scene_file: String = current_scene.scene_file_path.get_file().get_basename() if current_scene.scene_file_path else ""
	for excluded in EXCLUDED_SCENES:
		if scene_name == excluded or scene_file == excluded:
			return false
	return true


# ============================================================
# Show / Hide
# ============================================================

func _show_menu() -> void:
	_visible = true
	_overlay.visible = true
	_panel.visible = true
	get_tree().paused = true

	# Update abandon button visibility. Save and Quit needs a save to keep: before the first map (the
	# send-off and the pledge) a run has none.
	_abandon_btn.visible = RunManager.run_active
	_save_quit_btn.visible = RunManager.run_active and RunManager.has_save

	# Reset sub-panels
	_showing_confirm = false
	_showing_settings = false
	_confirm_container.visible = false
	_settings_container.visible = false
	_save_failed_container.visible = false
	_main_buttons_container.visible = true

	# Animate in
	_overlay.modulate.a = 0.0
	_panel.modulate.a = 0.0
	_panel.scale = Vector2(0.9, 0.9)
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(_overlay, "modulate:a", 1.0, 0.15)
	tween.tween_property(_panel, "modulate:a", 1.0, 0.2)
	tween.tween_property(_panel, "scale", Vector2.ONE, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _hide_menu() -> void:
	_visible = false
	_showing_confirm = false
	_showing_settings = false
	get_tree().paused = false
	_overlay.visible = false
	_panel.visible = false


## The mute toggle's label in both settings screens, naming its key.
static func mute_label() -> String:
	return "Mute All Sound (%s)" % OS.get_keycode_string(MUTE_KEY)


# ============================================================
# Signal callbacks: main buttons
# ============================================================

func _on_resume() -> void:
	AudioManager.play_sfx("button_click")
	_hide_menu()


func _on_settings() -> void:
	AudioManager.play_sfx("button_click")
	_show_settings()


func _on_abandon() -> void:
	AudioManager.play_sfx("button_click")
	_show_confirm()


## Back to the title with the run kept for Continue. On the map the run is saved as it stands; inside a
## room the save from the step onto its node stands, so Continue opens that room from its start. A save
## that fails holds the menu where it is and says so, with the choice to quit anyway or go back.
func _on_save_and_quit() -> void:
	AudioManager.play_sfx("button_click")
	if not RunManager.room_open and not RunManager.save_run():
		_save_failed_reason.text = RunSave.fault_line(RunSave.last_fault)
		_main_buttons_container.visible = false
		_save_failed_container.visible = true
		return
	_leave_to_title()


func _on_quit_anyway() -> void:
	AudioManager.play_sfx("button_click")
	_leave_to_title()


func _on_save_failed_back() -> void:
	AudioManager.play_sfx("button_click")
	_hide_save_failed()


func _hide_save_failed() -> void:
	_save_failed_container.visible = false
	_main_buttons_container.visible = true


func _leave_to_title() -> void:
	RunManager.leave_run()
	_hide_menu()
	SceneTransition.change_scene("res://scenes/title/title_screen.tscn")


func _on_quit() -> void:
	AudioManager.play_sfx("button_click")
	get_tree().quit()


# ============================================================
# Confirm abandon sub-panel
# ============================================================

func _show_confirm() -> void:
	_showing_confirm = true
	_main_buttons_container.visible = false
	_confirm_container.visible = true


func _hide_confirm() -> void:
	_showing_confirm = false
	_confirm_container.visible = false
	_main_buttons_container.visible = true


func _on_confirm_abandon() -> void:
	AudioManager.play_sfx("button_click")
	RunManager.close_run()
	_hide_menu()
	SceneTransition.change_scene("res://scenes/title/title_screen.tscn")


func _on_cancel_abandon() -> void:
	AudioManager.play_sfx("button_click")
	_hide_confirm()


# ============================================================
# Inline settings sub-panel
# ============================================================

func _show_settings() -> void:
	_showing_settings = true
	_main_buttons_container.visible = false
	_settings_container.visible = true
	# Refresh the controls to the profile's values, without sending them back as a change
	_music_slider.set_value_no_signal(ProfileManager.music_volume)
	_sfx_slider.set_value_no_signal(ProfileManager.sfx_volume)
	_mute_check.set_pressed_no_signal(ProfileManager.muted)
	_fullscreen_check.set_pressed_no_signal(ProfileManager.fullscreen)
	_shake_check.set_pressed_no_signal(ProfileManager.screen_shake)


func _hide_settings() -> void:
	AudioManager.play_sfx("button_click")
	_showing_settings = false
	_settings_container.visible = false
	_main_buttons_container.visible = true


# ============================================================
# Signal callbacks: settings, all through ProfileManager (apply live + persist), as the title's settings screen does
# ============================================================

func _on_music_volume_changed(value: float) -> void:
	ProfileManager.set_music_volume(value)


func _on_sfx_volume_changed(value: float) -> void:
	ProfileManager.set_sfx_volume(value)


func _on_mute_toggled(toggled_on: bool) -> void:
	ProfileManager.set_muted(toggled_on)


## The mute changed (here, on the title's settings screen, or by the key): the toggle shows it at once.
func _on_muted_changed(is_muted: bool) -> void:
	_mute_check.set_pressed_no_signal(is_muted)


func _on_fullscreen_toggled(toggled_on: bool) -> void:
	AudioManager.play_sfx("button_click")
	ProfileManager.set_fullscreen(toggled_on)


func _on_shake_toggled(toggled_on: bool) -> void:
	AudioManager.play_sfx("button_click")
	ProfileManager.set_screen_shake(toggled_on)
