extends Control
## Settings screen: adjust audio, display, and gameplay options. All four options
## read from and write through ProfileManager, so they persist across launches and the
## screen-shake toggle actually gates combat's shake (previously it only print()'d).

@onready var _music_slider: HSlider = %MusicSlider
@onready var _sfx_slider: HSlider = %SfxSlider
@onready var _mute_label: Label = %MuteLabel
@onready var _mute_check: CheckButton = %MuteCheck
@onready var _fullscreen_check: CheckButton = %FullscreenCheck
@onready var _shake_check: CheckButton = %ShakeCheck
@onready var _intro_check: CheckButton = %IntroCheck
@onready var _back_button: Button = %BackButton


## The layout is in the scene file. What is read here is the profile's values, set before anything
## is connected so that opening the screen writes nothing, and the mute row's label, which names
## the key the pause menu uses.
func _ready() -> void:
	_music_slider.value = ProfileManager.music_volume
	_sfx_slider.value = ProfileManager.sfx_volume
	_mute_label.text = PauseMenu.mute_label()
	_mute_check.button_pressed = ProfileManager.muted
	_fullscreen_check.button_pressed = ProfileManager.fullscreen
	_shake_check.button_pressed = ProfileManager.screen_shake
	_intro_check.button_pressed = ProfileManager.always_show_intro

	_music_slider.value_changed.connect(_on_music_volume_changed)
	_sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	# Mute: all sound at once, the sliders above keeping their values. The key (PauseMenu.MUTE_KEY)
	# works here too, and the toggle follows it.
	_mute_check.toggled.connect(_on_mute_toggled)
	ProfileManager.muted_changed.connect(_on_muted_changed)
	_fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	_shake_check.toggled.connect(_on_shake_toggled)
	# Always Show Intro: the Fable send-off introduction plays once per save by
	# default, then a single liaison per run. On keeps the full two-liaison intro every run.
	_intro_check.toggled.connect(_on_intro_toggled)
	_back_button.pressed.connect(_on_back)


# ============================================================
# Signal callbacks: all route through ProfileManager (apply live + persist)
# ============================================================

func _on_music_volume_changed(value: float) -> void:
	ProfileManager.set_music_volume(value)


func _on_sfx_volume_changed(value: float) -> void:
	ProfileManager.set_sfx_volume(value)


func _on_mute_toggled(toggled_on: bool) -> void:
	ProfileManager.set_muted(toggled_on)


func _on_muted_changed(is_muted: bool) -> void:
	_mute_check.set_pressed_no_signal(is_muted)


func _on_fullscreen_toggled(toggled_on: bool) -> void:
	AudioManager.play_sfx("button_click")
	ProfileManager.set_fullscreen(toggled_on)


func _on_shake_toggled(toggled_on: bool) -> void:
	AudioManager.play_sfx("button_click")
	ProfileManager.set_screen_shake(toggled_on)


func _on_intro_toggled(toggled_on: bool) -> void:
	AudioManager.play_sfx("button_click")
	ProfileManager.set_always_show_intro(toggled_on)


func _on_back() -> void:
	AudioManager.play_sfx("button_click")
	SceneTransition.change_scene("res://scenes/title/title_screen.tscn")
