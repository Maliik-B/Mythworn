extends Control
## Splash screen: brief branding display before the title screen.

var _particles: Array[ColorRect] = []
var _time := 0.0
var _leaving := false

@onready var _background: ColorRect = %Background
@onready var _fade_overlay: ColorRect = %FadeOverlay


func _ready() -> void:
	NodeFace.prime_for_map()
	_spawn_particles()
	_run_sequence()


## Any click or key skips the splash.
func _input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventKey) and event.pressed:
		_leave()


func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	SceneTransition.change_scene("res://scenes/title/title_screen.tscn")


func _process(delta: float) -> void:
	_time += delta
	_update_particles(delta)


## The motes roll from the engine's generator, so they are made here; the rest of the screen is in
## the scene file. They sit just above the background, behind the text and the fade.
func _spawn_particles() -> void:
	for i in 12:
		var p = ColorRect.new()
		p.custom_minimum_size = Vector2(2, 2)
		p.size = Vector2(2, 2)
		var brightness = randf_range(0.1, 0.25)
		p.color = Color(brightness * 1.2, brightness * 0.9, brightness * 0.5, randf_range(0.08, 0.25))
		p.position = Vector2(randf_range(0, 1920), randf_range(0, 1080))
		p.set_meta("vel_x", randf_range(-6, 6))
		p.set_meta("vel_y", randf_range(-15, -4))
		p.set_meta("phase", randf_range(0, TAU))
		add_child(p)
		move_child(p, _background.get_index() + 1 + i)
		_particles.append(p)


func _update_particles(delta: float) -> void:
	for p in _particles:
		var vx: float = p.get_meta("vel_x")
		var vy: float = p.get_meta("vel_y")
		var phase: float = p.get_meta("phase")
		p.position.x += vx * delta + sin(_time * 0.5 + phase) * 0.3
		p.position.y += vy * delta
		p.modulate.a = 0.2 + sin(_time * 0.8 + phase) * 0.1
		# Wrap when off-screen
		if p.position.y < -10:
			p.position.y = 1090
			p.position.x = randf_range(0, 1920)


func _run_sequence() -> void:
	# Fade in from black (0.8s)
	var fade_in = create_tween()
	fade_in.tween_property(_fade_overlay, "modulate:a", 0.0, 0.8)
	await fade_in.finished

	# Hold (0.6s)
	await get_tree().create_timer(0.6).timeout
	if _leaving:
		return

	# Fade out to black (0.5s)
	var fade_out = create_tween()
	fade_out.tween_property(_fade_overlay, "modulate:a", 1.0, 0.5)
	await fade_out.finished

	# Transition to title screen
	_leave()
