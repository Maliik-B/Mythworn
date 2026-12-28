extends Node
## Picture proof: draws every screen on one fixed run and counts the pixels that differ between two
## sets of pictures, so a layout moved into its scene file can be shown not to have moved.
##
## Draw (windowed; a headless run draws nothing). Every picture is a SubViewport of its own size,
## taken from a borderless, unfocusable host window that opens off the desktop (`--onscreen` keeps it
## on) and is made the picture's size first, since the engine rasterises text at the root window's
## scale and a smaller window would blur every letter. `--fixed-fps 60` is required: the engine then
## steps every frame by the same 1/60 s, so a tween, a shader's TIME and every `_process` land on the
## same frame each run (the tool measures the step and stops if it is not fixed). A run takes about
## two minutes and ends with the line `== SCREEN PROOF: N pictures in <folder> ==`; one that ends
## without it was cut short, and its folder is not a set to compare.
##   godot --path . --fixed-fps 60 --log-file <log> res://tools/screen_proof.tscn --quit-after 60000 -- --out=<folder>
## `--only=splash,title` draws just those pictures (every state of a screen is named
## `<screen>[_<state>]`, so `--only=map` takes every map state, `--only=map_court` one).
## `--quick` draws each picture as soon as the one before it is done, instead of waiting for the
## picture's own frame slot (see below), so two pictures take seconds, not minutes. Use it to look at
## a screen while it is being moved. A picture whose shader moves (the map's water, the shaft) reads
## the engine's frame count, which is then not the full run's, so it may differ from a full run's by
## a few pixels; so may a picture of the story scene (`vn_scene` and its states), where the place
## named over the panel fades in; every other picture is the same. A comparison that must read
## exactly 0 is a full run against a full run. The run prints one line saying it was quick.
## Each picture is written twice, as `<name>_1920x1080.png` and `<name>_1280x720.png`. The game lays
## out in a virtual 1920x1080 stretched to its window (project.godot: 1920x1080, canvas_items), so the
## 1280x720 picture is a SubViewport of 1280x720 whose `size_2d_override` is 1920x1080 with
## `size_2d_override_stretch`: the same layout, drawn smaller, as a small window would draw it.
##
## Diff (needs no window, runs headless):
##   godot --headless --path . res://tools/screen_proof.tscn --quit-after 600 -- --diff=<folder a> --with=<folder b>
## prints, per picture, the pixels that differ and the largest channel difference, then one verdict
## line, and exits 1 on any difference. A picture in one folder and not the other is a difference.
##
## What makes a picture repeat. The engine's own generator is seeded before each screen (seven
## screens roll their motes from it) and the run's seed is fixed. Each screen is drawn on a fixed
## frame after it enters the tree. The wall clock is read by the run's timer (RunManager.run_start_time,
## shown on the game over, demo end, act transition and title screens), which is held at a fixed
## elapsed time every frame, and by the sound manager, which is turned off. A shader's TIME (the map's
## water, the shaft) counts frames from the start of the engine, so each picture starts on a frame slot
## of its own, fixed by its group and its place in SHOTS (see GROUP_STARTS), so a picture drawn alone with `--only` matches a full run's
## (measured: all but one pixel, by one level of one channel, on each of three pictures at 1280x720
## with the map behind them). Compare full runs with full runs when the answer must be exactly 0.
## A screen that changes scene by itself (the splash, after about 1.4 s) is drawn before it does.
## The pause menu and the title popup are autoloads in the root window, which a picture does not
## include, so each is moved into the picture's viewport for its picture and put back after; they
## are drawn over the map.
## Nothing is read from the player's save or profile: both are pointed at files of their own in the
## run's dev folder and removed at the end.
## tools/layout_pack.gd borrows this script (`--state=<picture id>`): it makes one of these and calls
## `lend` before adding it to the tree, then puts the run in a picture's state with `_reset_world`
## and `_prepare` and finishes the screen with `_use`, so a screen is packed in the state it is drawn in.
## It also calls `_host_window`, so a screen it writes or checks is built in the window the pictures are.

## The screens drawn: id (`<screen>[_<state>]`), scene, how many frames to hold after the screen
## enters the tree, and what the picture is of. `kind` "screen" is a scene drawn whole; "overlay" is
## an autoload's layer drawn over the scene named in `behind`. Every `.tscn` under scenes/ has at
## least one entry (tools/roster_test.gd holds the list to that). The state each one is drawn in is
## set by `_prepare`.
const SHOTS := [
	{"id": "splash", "scene": "res://scenes/splash/splash_scene.tscn", "hold": 66},
	{"id": "title", "scene": "res://scenes/title/title_screen.tscn", "hold": 120},
	{"id": "title_continue", "scene": "res://scenes/title/title_screen.tscn", "hold": 120},
	{"id": "character_select", "scene": "res://scenes/character_select/character_select_scene.tscn", "hold": 180},
	{"id": "settings", "scene": "res://scenes/settings/settings_scene.tscn", "hold": 60},
	{"id": "vn_scene", "scene": "res://scenes/vn/vn_scene.tscn", "hold": 180},
	{"id": "vn_scene_choice", "scene": "res://scenes/vn/vn_scene.tscn", "hold": 120},
	{"id": "map_neutral", "scene": "res://scenes/map/map_scene.tscn", "hold": 120},
	{"id": "map_court", "scene": "res://scenes/map/map_scene.tscn", "hold": 120},
	{"id": "combat_pair", "scene": "res://scenes/combat/combat_scene.tscn", "hold": 180},
	{"id": "combat_caedmon", "scene": "res://scenes/combat/combat_scene.tscn", "hold": 180},
	{"id": "event_pool", "scene": "res://scenes/event/event_scene.tscn", "hold": 180},
	{"id": "event_special", "scene": "res://scenes/event/event_scene.tscn", "hold": 180},
	{"id": "rest", "scene": "res://scenes/rest/rest_scene.tscn", "hold": 120},
	{"id": "shop", "scene": "res://scenes/shop/shop_scene.tscn", "hold": 120},
	{"id": "card_reward", "scene": "res://scenes/reward/card_reward_scene.tscn", "hold": 120},
	{"id": "relic_reward", "scene": "res://scenes/reward/relic_reward_scene.tscn", "hold": 120},
	{"id": "crown_decision", "scene": "res://scenes/camelot/crown_decision_scene.tscn", "hold": 120},
	{"id": "act_transition", "scene": "res://scenes/act/act_transition_scene.tscn", "hold": 180},
	{"id": "act_transition_final", "scene": "res://scenes/act/act_transition_scene.tscn", "hold": 180},
	{"id": "demo_end", "scene": "res://scenes/demo/demo_end_scene.tscn", "hold": 180},
	{"id": "game_over", "scene": "res://scenes/game_over/game_over_scene.tscn", "hold": 180},
	{"id": "pause_menu_main", "kind": "overlay", "behind": "res://scenes/map/map_scene.tscn", "hold": 90},
	{"id": "pause_menu_settings", "kind": "overlay", "behind": "res://scenes/map/map_scene.tscn", "hold": 90},
	{"id": "pause_menu_save_failed", "kind": "overlay", "behind": "res://scenes/map/map_scene.tscn", "hold": 90},
	{"id": "title_earned_popup", "kind": "overlay", "behind": "res://scenes/map/map_scene.tscn", "hold": 90},
	# A second group, drawn after the first: the end screens in each state that changes what they
	# build or how long a line of it runs.
	{"id": "game_over_short", "scene": "res://scenes/game_over/game_over_scene.tscn", "hold": 180},
	{"id": "game_over_long", "scene": "res://scenes/game_over/game_over_scene.tscn", "hold": 180},
	{"id": "game_over_wide", "scene": "res://scenes/game_over/game_over_scene.tscn", "hold": 180},
	{"id": "act_transition_bare", "scene": "res://scenes/act/act_transition_scene.tscn", "hold": 180},
	{"id": "act_transition_relics", "scene": "res://scenes/act/act_transition_scene.tscn", "hold": 180},
	{"id": "act_transition_realm", "scene": "res://scenes/act/act_transition_scene.tscn", "hold": 180},
	{"id": "act_transition_final_relics", "scene": "res://scenes/act/act_transition_scene.tscn", "hold": 180},
	{"id": "act_transition_demo", "scene": "res://scenes/act/act_transition_scene.tscn", "hold": 90},
	{"id": "demo_end_bare", "scene": "res://scenes/demo/demo_end_scene.tscn", "hold": 180},
	{"id": "demo_end_king", "scene": "res://scenes/demo/demo_end_scene.tscn", "hold": 180},
	{"id": "demo_end_king_people", "scene": "res://scenes/demo/demo_end_scene.tscn", "hold": 180},
	{"id": "demo_end_refused", "scene": "res://scenes/demo/demo_end_scene.tscn", "hold": 180},
	{"id": "demo_end_champion", "scene": "res://scenes/demo/demo_end_scene.tscn", "hold": 180},
	{"id": "demo_end_camelots_champion", "scene": "res://scenes/demo/demo_end_scene.tscn", "hold": 180},
	{"id": "demo_end_abdicated", "scene": "res://scenes/demo/demo_end_scene.tscn", "hold": 180},
	{"id": "demo_end_relics", "scene": "res://scenes/demo/demo_end_scene.tscn", "hold": 180},
	{"id": "demo_end_relics_few", "scene": "res://scenes/demo/demo_end_scene.tscn", "hold": 180},
	{"id": "card_reward_bare", "scene": "res://scenes/reward/card_reward_scene.tscn", "hold": 120},
	{"id": "card_reward_boss", "scene": "res://scenes/reward/card_reward_scene.tscn", "hold": 120},
	{"id": "card_reward_four", "scene": "res://scenes/reward/card_reward_scene.tscn", "hold": 120},
	{"id": "relic_reward_bare", "scene": "res://scenes/reward/relic_reward_scene.tscn", "hold": 120},
	{"id": "relic_reward_long", "scene": "res://scenes/reward/relic_reward_scene.tscn", "hold": 120},
	{"id": "relic_reward_boss", "scene": "res://scenes/reward/relic_reward_scene.tscn", "hold": 120},
	{"id": "relic_reward_none", "scene": "res://scenes/reward/relic_reward_scene.tscn", "hold": 120},
	{"id": "crown_decision_champion", "scene": "res://scenes/camelot/crown_decision_scene.tscn", "hold": 120},
	{"id": "title_unreadable", "scene": "res://scenes/title/title_screen.tscn", "hold": 120},
	{"id": "title_other_version", "scene": "res://scenes/title/title_screen.tscn", "hold": 120},
	{"id": "title_confirm", "scene": "res://scenes/title/title_screen.tscn", "hold": 120},
	{"id": "title_continue_first", "scene": "res://scenes/title/title_screen.tscn", "hold": 120},
	{"id": "vn_scene_sendoff", "scene": "res://scenes/vn/vn_scene.tscn", "hold": 180},
	{"id": "vn_scene_sendoff_end", "scene": "res://scenes/vn/vn_scene.tscn", "hold": 180},
	{"id": "vn_scene_outcome", "scene": "res://scenes/vn/vn_scene.tscn", "hold": 120},
	{"id": "vn_scene_fallback", "scene": "res://scenes/vn/vn_scene.tscn", "hold": 180},
	{"id": "pause_menu_confirm", "kind": "overlay", "behind": "res://scenes/map/map_scene.tscn", "hold": 90},
	{"id": "pause_menu_unsaved", "kind": "overlay", "behind": "res://scenes/map/map_scene.tscn", "hold": 90},
	{"id": "title_earned_popup_kept", "kind": "overlay", "behind": "res://scenes/map/map_scene.tscn", "hold": 90},
	{"id": "title_earned_popup_hover", "kind": "overlay", "behind": "res://scenes/map/map_scene.tscn", "hold": 90},
]

## Where each group of SHOTS starts. A picture's frame slot follows from its group, size and place in
## it, and the groups are drawn in order, so a picture added to the end never moves the slot of one
## drawn before it (and a shader's TIME, which counts frames, reads the same in an old picture).
const GROUP_STARTS := [0, 26]

## The two sizes every screen is drawn at.
const SIZES := [Vector2i(1920, 1080), Vector2i(1280, 720)]
## The game's own layout size, which every picture is laid out in.
const VIRTUAL := Vector2i(1920, 1080)
const RUN_SEED := 4242
const GLOBAL_SEED := 20261227
## Frames from one picture's slot to the next: a picture starts when the engine's frame count reaches
## its slot, so a shader's TIME is the same wherever the picture sits in a run.
const SLOT_FRAMES := 300
## How many seconds into its run the timer on the end screens reads.
const RUN_ELAPSED_MS := 754000
const OUT_DEFAULT := "user://screen_proof"

var _out := OUT_DEFAULT
var _only: PackedStringArray = []
var _slot := 0
var _elapsed_ms := RUN_ELAPSED_MS
var _bad_step := 0
var _held_files: Array[String] = []
var _character: CharacterData
var _quick := false
var _lent := false  # borrowed by another tool: it draws and diffs nothing


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _lent:
		return
	var diff_a := ""
	var diff_b := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--diff="):
			diff_a = arg.substr(7)
		elif arg.begins_with("--with="):
			diff_b = arg.substr(7)
		elif arg.begins_with("--out="):
			_out = arg.substr(6)
		elif arg.begins_with("--only="):
			_only = arg.substr(7).split(",", false)
		elif arg == "--quick":
			_quick = true
	if diff_a != "" or diff_b != "":
		var same := _diff_folders(diff_a, diff_b)
		get_tree().quit(0 if same else 1)
		return
	_run.call_deferred()


func _process(delta: float) -> void:
	# The run's clock is held at one elapsed time, and the step is checked to be the fixed one.
	RunManager.run_start_time = Time.get_ticks_msec() - _elapsed_ms
	if absf(delta - 1.0 / 60.0) > 0.0001:
		_bad_step += 1


# ============================================================
# DIFF
# ============================================================

## How two pictures differ: {"pixels": how many pixels differ in any channel, "max": the largest
## difference of one channel (0 to 255), "size": true when their sizes differ}. Equal pictures answer
## 0, 0, false. A picture is compared as it is stored, so one is read back from its file before
## it is compared with another read the same way.
static func diff_images(a: Image, b: Image) -> Dictionary:
	if a.get_size() != b.get_size():
		return {"pixels": maxi(a.get_width() * a.get_height(), b.get_width() * b.get_height()),
			"max": 255, "size": true}
	var ca := a.duplicate() as Image
	var cb := b.duplicate() as Image
	ca.convert(Image.FORMAT_RGBA8)
	cb.convert(Image.FORMAT_RGBA8)
	var da := ca.get_data()
	var db := cb.get_data()
	if da == db:
		return {"pixels": 0, "max": 0, "size": false}
	var pixels := 0
	var biggest := 0
	var i := 0
	var n := da.size()
	while i < n:
		var worst := 0
		for c in 4:
			var d := absi(int(da[i + c]) - int(db[i + c]))
			if d > worst:
				worst = d
		if worst > 0:
			pixels += 1
			if worst > biggest:
				biggest = worst
		i += 4
	return {"pixels": pixels, "max": biggest, "size": false}


## Prints the comparison of two folders of pictures and returns true when every picture matches.
func _diff_folders(folder_a: String, folder_b: String) -> bool:
	print("== Screen proof diff ==")
	print("a: %s" % folder_a)
	print("b: %s" % folder_b)
	var names_a := _pictures_in(folder_a)
	var names_b := _pictures_in(folder_b)
	if names_a.is_empty() and names_b.is_empty():
		print("== NO PICTURES in either folder ==")
		return false
	var all_names := {}
	for n in names_a:
		all_names[n] = true
	for n in names_b:
		all_names[n] = true
	var sorted := all_names.keys()
	sorted.sort()
	var differing := 0
	var pixels_total := 0
	for n in sorted:
		if not names_a.has(n):
			print("%-44s only in b" % n)
			differing += 1
			continue
		if not names_b.has(n):
			print("%-44s only in a" % n)
			differing += 1
			continue
		var ia := Image.load_from_file(folder_a.path_join(n))
		var ib := Image.load_from_file(folder_b.path_join(n))
		if ia == null or ib == null:
			print("%-44s unreadable" % n)
			differing += 1
			continue
		var d := diff_images(ia, ib)
		var note := "  (sizes differ)" if d["size"] else ""
		print("%-44s %8d px differ   max channel %3d%s" % [n, d["pixels"], d["max"], note])
		if d["pixels"] > 0:
			differing += 1
			pixels_total += d["pixels"]
	if differing == 0:
		print("== SAME: %d pictures, 0 pixels differ ==" % sorted.size())
	else:
		print("== DIFFERENT: %d of %d pictures differ, %d pixels in all ==" % [differing, sorted.size(), pixels_total])
	return differing == 0


func _pictures_in(folder: String) -> PackedStringArray:
	var found := PackedStringArray()
	for f in DirAccess.get_files_at(folder):
		if f.ends_with(".png"):
			found.append(f)
	return found


# ============================================================
# DRAW
# ============================================================

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("SCREEN PROOF: a headless run draws nothing; run it windowed (see the header).")
		get_tree().quit(1)
		return
	# The engine does not list its own `--fixed-fps` among the arguments, so the step is measured.
	_bad_step = 0
	for i in 8:
		await get_tree().process_frame
	if _bad_step > 4:
		print("SCREEN PROOF: run it with `--fixed-fps 60` (see the header), or its pictures will not repeat.")
		get_tree().quit(1)
		return
	_bad_step = 0
	if not _own_files():
		print("SCREEN PROOF: this run would use the player's own save and profile; run it from a worktree or as a scene of its own.")
		get_tree().quit(1)
		return
	if _quick:
		print("SCREEN PROOF: a quick run, each picture drawn as soon as the one before is done; a moving shader may differ from a full run's (see the header).")
	_host_window()
	_out = _out if _out.begins_with("user://") else ProjectSettings.globalize_path(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	# The glyph measuring the cards and the map wait on runs once, before anything is drawn.
	NodeFace.prime_for_map()
	for i in 4:
		await get_tree().process_frame
	if not NodeFace.is_settled():
		await NodeFace.settled()
	for i in 4:
		await get_tree().process_frame

	var taken := 0
	# One group and one size at a time, so the window is resized once for each; a picture's slot is
	# fixed by its group, size and place in the group, whichever of them `--only` leaves out.
	var slot := 0
	for g in GROUP_STARTS.size():
		var first: int = GROUP_STARTS[g]
		var last: int = GROUP_STARTS[g + 1] if g + 1 < GROUP_STARTS.size() else SHOTS.size()
		for size_index in SIZES.size():
			for i in range(first, last):
				var shot: Dictionary = SHOTS[i]
				_slot = slot + i - first
				if _wanted(shot["id"]):
					await _draw(shot, SIZES[size_index])
					taken += 1
			slot += last - first
	_clear_held_files()
	print("== SCREEN PROOF: %d pictures in %s ==" % [taken, _out])
	if _bad_step > 0:
		print("SCREEN PROOF WARNING: %d frames did not step by 1/60 s; the pictures may not repeat." % _bad_step)
	get_tree().quit(0)


## Points the save and the profile at files of the run's own, so the player's are never read or
## written, and readies what every picture needs: sound off, the keeper the runs start with. False
## when the run has no folder of its own to keep them in and `fallback` (a folder) is not given.
func _own_files(fallback := "") -> bool:
	var dev := RunSave.runtime_dev_dir()
	if dev == "":
		dev = fallback
	if dev == "":
		return false
	DirAccess.make_dir_recursive_absolute(dev)
	RunSave.path = dev + "/screen_proof_run.cfg"
	ProfileManager.path = dev + "/screen_proof_profile.cfg"
	_held_files = [RunSave.path, RunSave.path + ".tmp", ProfileManager.path]
	_clear_held_files()
	AudioManager.enabled = false
	AudioManager.stop_music()
	_character = CharacterPool.build_emo_hybrid()
	return true


## For a tool that borrows this script: call it before adding the node to the tree, so it neither
## draws nor diffs. It readies the files and the keeper as a run does, keeping the files in `fallback`
## when the run has no dev folder (a headless run has none); false when it cannot.
func lend(fallback: String) -> bool:
	_lent = true
	return _own_files(fallback)


## Whether `--only` asks for this picture: its whole id, or a screen's name before a state.
func _wanted(id: String) -> bool:
	if _only.is_empty():
		return true
	for want in _only:
		if id == want or id.begins_with(want + "_"):
			return true
	return false


## The host window is a borderless, unfocusable one off the desktop; the pictures are SubViewports.
## Its size is each picture's size: the engine rasterises text at the root window's scale, so a
## window smaller than the picture would draw every letter blurred.
func _host_window(size: Vector2i = SIZES[0]) -> void:
	var w := get_window()
	w.mode = Window.MODE_WINDOWED
	w.borderless = true
	w.unfocusable = true
	w.size = size
	if not "--onscreen" in OS.get_cmdline_args():
		w.position = Vector2i(-(size.x + 700), 200)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)


func _clear_held_files() -> void:
	for p in _held_files:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


## Draws one picture at one size and writes it.
func _draw(shot: Dictionary, size: Vector2i) -> void:
	var id: String = shot["id"]
	# Its slot: the frame the picture starts on, the same however many pictures come before it.
	var start := (_slot + 1) * SLOT_FRAMES
	while not _quick and Engine.get_process_frames() < start:
		await get_tree().process_frame
	if get_window().size != size:
		_host_window(size)
		for i in 3:
			await get_tree().process_frame
	_reset_world()
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.size_2d_override = VIRTUAL
	viewport.size_2d_override_stretch = true
	viewport.disable_3d = true
	viewport.gui_disable_input = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var overlay: Node = null
	var screen: Node = null
	var is_overlay: bool = shot.get("kind", "screen") == "overlay"
	_prepare(id)
	screen = (load(shot["behind"] if is_overlay else shot["scene"]) as PackedScene).instantiate()
	viewport.add_child(screen)
	await _use(id, screen)
	if is_overlay:
		for i in 30:
			await get_tree().process_frame
		overlay = await _raise_overlay(id, viewport)
	for i in int(shot["hold"]):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	var file := "%s_%dx%d.png" % [id, size.x, size.y]
	var err := image.save_png(_out.path_join(file))
	print("%s %s (%d frames)" % [file, "ok" if err == OK else "NOT WRITTEN", shot["hold"]])
	_lower_overlay(overlay, viewport)
	viewport.remove_child(screen)
	screen.free()
	viewport.free()
	# Anything the screen left on the tree's root (its own timers, a held pause) is let go.
	get_tree().paused = false
	await get_tree().process_frame


## What every picture starts from: the generator seeded, the profile and the save as a fresh player's.
func _reset_world() -> void:
	seed(GLOBAL_SEED)
	_elapsed_ms = RUN_ELAPSED_MS
	_clear_held_files()
	ProfileManager.music_volume = 100.0
	ProfileManager.sfx_volume = 100.0
	ProfileManager.fullscreen = false
	ProfileManager.screen_shake = true
	ProfileManager.muted = false
	ProfileManager.always_show_intro = false
	ProfileManager._seen_cutscenes.clear()
	RunManager.close_run()
	RunManager.pending_enemies.clear()
	RunManager.pending_special_event = &""
	RunManager.pending_vn = null
	RunManager.pending_vn_queue.clear()
	RunManager.pending_act_complete = false
	RunManager.pending_relic_is_boss = false
	RunManager.pending_gold_reward = 0
	RunManager.current_map = null
	RunManager.event_story = {}
	RunManager.pending_event_combat = false
	RunManager.current_realm_id = &"camelot"
	RunManager.realm_config = RealmConfig.new()
	StageSkin.active = StageSkin.PAGE


## Puts an autoload's layer into the picture's viewport. The pause menu and the title popup are
## children of the root window, which the picture does not include.
func _raise_overlay(id: String, viewport: SubViewport) -> Node:
	var layer: Node = TitleEarnedPopup if id.begins_with("title_earned_popup") else PauseMenu
	layer.get_parent().remove_child(layer)
	viewport.add_child(layer)
	for i in 3:
		await get_tree().process_frame
	match id:
		"pause_menu_main":
			PauseMenu._show_menu()
		"pause_menu_settings":
			PauseMenu._show_menu()
			PauseMenu._show_settings()
		"pause_menu_save_failed":
			PauseMenu._show_menu()
			# A save the folder refuses: the menu says so, with the way out.
			RunSave.path = ProfileManager.path.get_base_dir() + "/no_such_folder/run.cfg"
			PauseMenu._on_save_and_quit()
			RunSave.path = ProfileManager.path.get_base_dir() + "/screen_proof_run.cfg"
		"pause_menu_confirm":
			PauseMenu._show_menu()
			PauseMenu._show_confirm()
		"pause_menu_unsaved":
			# The map behind saves the run as it opens, so the run is put back to before its first save here.
			RunManager.has_save = false
			PauseMenu._show_menu()
		"title_earned_popup", "title_earned_popup_kept":
			RunManager.award_title(&"swords_bearer")
		"title_earned_popup_hover":
			RunManager.award_title(&"swords_bearer")
			# The pointer over the card: the description opens and the hint changes its words.
			TitleEarnedPopup._live_card.mouse_entered.emit()
	return layer


func _lower_overlay(layer: Node, viewport: SubViewport) -> void:
	if layer == null:
		return
	PauseMenu._hide_menu()
	if layer.get_parent() == viewport:
		viewport.remove_child(layer)
	if layer == TitleEarnedPopup:
		TitleEarnedPopup._queue.clear()
		TitleEarnedPopup._showing = false
		TitleEarnedPopup._live_card = null
		for c in TitleEarnedPopup._root.get_children():
			c.free()
	get_tree().root.add_child(layer)


# ============================================================
# THE STATE EACH PICTURE IS DRAWN IN
# ============================================================

## A fresh run, a little way in: a purse, some wear, a relic.
func _midrun() -> void:
	RunManager.start_run(_character, RUN_SEED)
	RunManager.gold = 137
	RunManager.current_hp = RunManager.max_hp - 17
	RunManager.add_relic(RelicPool.get_relic_by_name("Crimson Ink"))
	# The timer is held at one reading from the first frame, so what a screen builds from it is fixed.
	RunManager.run_start_time = Time.get_ticks_msec() - _elapsed_ms
	RunManager.run_stats = {"cards_played": 37, "damage_dealt": 412, "damage_taken": 96,
		"enemies_killed": 9, "gold_earned": 188, "floors_cleared": 6}


## A map of the current realm and act as the map screen builds it, walked three floors up.
func _midrun_map() -> void:
	var cfg := RunManager.realm_config
	var map := MapGenerator.generate(RngManager.map_rng, RunManager.current_realm_id,
		RunManager.current_act, cfg.elite_frequency_mult, cfg.elite_weaken)
	RunManager.current_map = map
	var id: int = map.starting_node_ids[0]
	for step in 3:
		map.move_to(id)
		if map.get_node(id).next_nodes.is_empty():
			break
		id = map.get_node(id).next_nodes[0]


## Sets how far into its run the end screens read, now and on every frame after.
func _elapse(ms: int) -> void:
	_elapsed_ms = ms
	RunManager.run_start_time = Time.get_ticks_msec() - ms


## The run with nothing carried and no passion: the rows an end screen shows only for them are left out.
func _bare() -> void:
	RunManager.relics.clear()
	RunManager.passion = null


## Relics besides the one a run carries (eleven, or the first `count`), so a line that lists them runs long.
func _many_relics(count := 11) -> void:
	for relic_name in ["The Oath-Ring", "Barrow-Warden's Mail", "Annotated Bestiary", "Writ of Precedence",
			"The Long Ledger", "Steadfast Binding", "Scattered Pages", "Gilded Bookmark", "Prologue Scroll",
			"Sanguine Tome", "Wellspring of Resolve"].slice(0, count):
		var relic := RelicPool.get_relic_by_name(relic_name)
		if relic != null:
			RunManager.add_relic(relic)


## The first `count` relics of the reward pool, so a line that lists what is carried runs past the
## screen's width and wraps. The run's own relic is left as it is.
func _pool_relics(count: int) -> void:
	var taken := 0
	for relic in RelicPool._build_pool():
		if taken >= count:
			break
		if relic.relic_name != "Crimson Ink":
			RunManager.add_relic(relic)
			taken += 1


## Sets the run state a picture is drawn in, before its screen is made. A screen that needs none
## (the splash, the settings, the character select, the plain title) gets a run that is not on.
func _prepare(id: String) -> void:
	match id:
		"splash", "title", "character_select", "settings":
			pass
		"title_continue", "title_confirm":
			# A run saved on the map, which the title offers to continue and says where it stands.
			_midrun()
			_midrun_map()
			RunManager.save_run()
			RunManager.leave_run()
		"vn_scene", "vn_scene_choice", "vn_scene_outcome":
			RunManager.start_run(_character, RUN_SEED)
			RunManager.pending_vn = VNPool.build_camelot_entry()
		"map_neutral", "event_pool", "rest", "shop", "title_earned_popup", "title_earned_popup_hover":
			_midrun()
			_midrun_map()
		"map_court":
			_midrun()
			RunManager.apply_realm_config(VNPool.build_camelot_entry().choices[0].config)
			_midrun_map()
		"combat_pair":
			_midrun()
			var enemies: Array[EnemyData] = [EnemyPool.man_at_arms(), EnemyPool.corrupted_squire()]
			RunManager.pending_enemies.assign(enemies)
		"combat_caedmon":
			_midrun()
			RunManager.pending_relic_is_boss = true
			RunManager.pending_enemies.assign(EnemyPool.get_boss())
		"event_special":
			_midrun()
			_midrun_map()
			RunManager.pending_special_event = &"room_that_isnt"
		"card_reward":
			_midrun()
			RunManager.pending_gold_reward = 31
		"relic_reward", "crown_decision", "demo_end", "game_over":
			_midrun()
		"act_transition":
			_midrun()
			RunManager.current_act = 2
		"act_transition_final":
			_midrun()
			RunManager.current_act = RunManager.MAX_ACTS
		"pause_menu_main", "pause_menu_settings", "pause_menu_save_failed", "pause_menu_confirm":
			_midrun()
			_midrun_map()
			RunManager.has_save = true
		"pause_menu_unsaved":
			# Before the run's first save the menu offers no Save and Quit (`_raise_overlay` says so to the run).
			_midrun()
			_midrun_map()
		"title_earned_popup_kept":
			# Both slots worn already, so the title earned is known and not put on.
			_midrun()
			_midrun_map()
			RunManager.earned_title_ids.assign([&"the_gracious", &"the_merciful"])
			RunManager.equip_title(0, &"the_gracious")
			RunManager.equip_title(1, &"the_merciful")
		"game_over_short":
			# A run lost on its first floor: every figure at its least.
			_midrun()
			_elapse(4000)
			RunManager.run_stats = {"cards_played": 0, "damage_dealt": 0, "damage_taken": 0,
				"enemies_killed": 0, "gold_earned": 0, "floors_cleared": 0}
		"game_over_long":
			_midrun()
			_elapse(7634000)
			RunManager.run_stats = {"cards_played": 98765, "damage_dealt": 1234567, "damage_taken": 345678,
				"enemies_killed": 1234, "gold_earned": 98765, "floors_cleared": 148}
		"game_over_wide":
			# Figures long enough to set the statistics panel's width.
			_midrun()
			_elapse(7634000)
			RunManager.run_stats = {"cards_played": 9876543210987654, "damage_dealt": 1234567890123456789,
				"damage_taken": 3456789012345678, "enemies_killed": 123456789012, "gold_earned": 98765432109876,
				"floors_cleared": 148}
		"act_transition_bare":
			# Act 2 done with nothing carried and no passion to report.
			_midrun()
			_bare()
			RunManager.current_act = 2
		"act_transition_relics":
			_midrun()
			_many_relics()
			RunManager.current_act = 2
		"act_transition_realm":
			# Act 1 done in a realm that is not Camelot, which goes on to Act 2 and has no crown to tell.
			_midrun()
			RunManager.current_realm_id = &"yggdrasil"
			RunManager.current_act = 1
		"act_transition_final_relics":
			_midrun()
			_many_relics()
			RunManager.current_act = RunManager.MAX_ACTS
		"act_transition_demo":
			# Act 1 in Camelot: the screen hands on to the demo's end and shows nothing meanwhile.
			_midrun()
			RunManager.current_act = 1
		"demo_end_bare":
			_midrun()
			_bare()
		"demo_end_king":
			_midrun()
			RunManager.earned_title_ids.assign([&"king_of_camelot"])
		"demo_end_king_people":
			_midrun()
			RunManager.earned_title_ids.assign([&"king_of_camelot", &"peoples_champion"])
			RunManager.set_realm_standing(&"camelot", RunManager.PEOPLES_CHAMPION_THRESHOLD + 5)
		"demo_end_refused":
			_midrun()
			RunManager.add_relic(RelicPool.get_relic_by_name("Excalibur"))
			RunManager.set_realm_standing(&"camelot", RunManager.PEOPLES_CHAMPION_THRESHOLD + 5)
		"demo_end_champion":
			# The title this earns is awarded as the screen opens.
			_midrun()
			RunManager.set_realm_standing(&"camelot", RunManager.PEOPLES_CHAMPION_THRESHOLD + 5)
		"demo_end_camelots_champion":
			_midrun()
			RunManager.earned_title_ids.assign([&"camelots_champion"])
		"demo_end_abdicated":
			_midrun()
			RunManager.has_abdicated = true
		"demo_end_relics":
			# Every row there is, with a relic list and a title list long enough to set the panel's width.
			_midrun()
			_many_relics()
			RunManager.earned_title_ids.assign([&"king_of_camelot", &"camelots_champion", &"peoples_champion",
				&"swords_bearer"])
		"demo_end_relics_few":
			# A relic list long enough to widen the panel and short enough to fit the screen.
			_midrun()
			_many_relics(3)
		"card_reward_bare":
			# A fight that paid nothing: the gold line is left out.
			_midrun()
		"card_reward_boss":
			# A boss's offer, which asks for a rare and sends the run on to the crown or the act's end.
			_midrun()
			RunManager.pending_act_complete = true
			RunManager.pending_gold_reward = 120
		"card_reward_four":
			# The Gracious worn: a fourth card in the row.
			_midrun()
			RunManager.pending_gold_reward = 31
			RunManager.earned_title_ids.assign([&"the_gracious"])
			RunManager.equip_title(0, &"the_gracious")
		"relic_reward_bare":
			# Nothing carried: the line that lists what is owned is left out.
			_midrun()
			RunManager.relics.clear()
		"relic_reward_long":
			# More carried than a line holds: the list wraps.
			_midrun()
			_pool_relics(19)
		"relic_reward_boss":
			_midrun()
			RunManager.pending_relic_is_boss = true
		"relic_reward_none":
			# Every boss relic carried, so there is nothing to offer and the subtitle says so.
			_midrun()
			RunManager.pending_relic_is_boss = true
			for relic_name in ["Sanguine Tome", "The Index", "Rubric", "Flourish"]:
				RunManager.add_relic(RelicPool.get_relic_by_name(relic_name))
		"crown_decision_champion":
			# The people got to the player first: the crown's longer text and its other refusal.
			_midrun()
			RunManager.set_realm_standing(&"camelot", RunManager.PEOPLES_CHAMPION_THRESHOLD + 5)
		"title_unreadable":
			# A file the save reader cannot parse.
			var file := FileAccess.open(RunSave.path, FileAccess.WRITE)
			file.store_string("this is not a saved run")
			file.close()
		"title_other_version":
			# A save a later (or earlier) build wrote.
			var cfg := ConfigFile.new()
			cfg.set_value(RunSave.SECTION, "version", RunSave.VERSION + 1)
			cfg.set_value(RunSave.SECTION, "run", {})
			cfg.save(RunSave.path)
		"title_continue_first":
			# A run saved before its first step: no map yet, so the report says where Act 1 starts.
			_midrun()
			RunManager.save_run()
			RunManager.leave_run()
		"vn_scene_sendoff", "vn_scene_sendoff_end":
			# The first-run send-off: a place named over the panel, then lines with and without a speaker.
			RunManager.start_run(_character, RUN_SEED)
			RunManager.pending_vn = VNPool.build_sendoff(_character)
		"vn_scene_fallback":
			# Nothing is pending, so the scene shows its own two lines.
			pass
		_:
			push_error("SCREEN PROOF: no state is set for %s" % id)


## What a screen is put through once it is in the tree, where its state is reached by using it:
## the pledge scene shows its choices through its own skip.
func _use(id: String, screen: Node) -> void:
	if id == "vn_scene_choice" or id == "vn_scene_sendoff_end":
		screen._skip()
	elif id == "vn_scene_outcome":
		# The court's pledge taken: the scene shows the closing line that choice leaves.
		screen._skip()
		screen._on_choice(screen._vn.choices[0])
	elif id == "title_confirm":
		screen._on_start()
	elif id == "act_transition_demo":
		# The screen has asked for the scene change that follows it; the fade is stopped after its
		# first step, so the change never comes and the picture is of the screen as it waits.
		for i in 3:
			await get_tree().process_frame
			for t in get_tree().get_processed_tweens():
				t.kill()
		SceneTransition._overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
