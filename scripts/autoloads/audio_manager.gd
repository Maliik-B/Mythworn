extends Node
## Manages all game audio: SFX and music playback.
## Connects to Events signals and plays appropriate sounds.
## Audio files go in res://audio/sfx/ and res://audio/music/; any that are missing play nothing.

# -- Music player --
var music_player: AudioStreamPlayer

# -- SFX pool (multiple players for overlapping sounds) --
const SFX_POOL_SIZE := 8
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_index: int = 0

# -- Preloaded sound streams --
# Populated in _ready() from whichever audio files exist.
# Keys are sound names, values are AudioStream resources.
var sounds: Dictionary = {}

# -- Music tracks --
## Loaded streams by file path, filled the first time a track is played.
var music_tracks: Dictionary = {}
## The file path now playing, or "" when nothing is.
var current_music: String = ""
## The slot the playing track was asked for under.
var current_slot: String = ""
## The file each slot played last, so a slot with a list never plays one twice in a row.
var last_pick: Dictionary = {}
## Picks between a slot's entries. It is this node's own generator, so choosing music never
## draws from RngManager and a run rolls the same with the music on or off.
var music_rng := RandomNumberGenerator.new()

## False makes play_sfx and play_music do nothing. The headless batch tools (combat_harness,
## run_harness, roster_test) turn it off before they start. They run thousands of combats
## inside one synchronous _ready, and every play() creates an AudioStreamPlayback, holding
## a ~20 KB QOA decode buffer, that the AudioServer only lets go of once the main loop runs
## again. No frame runs until the tool is finished, so every sound of every trial was kept:
## about 6.9 GB resident on a full combat_harness run.
var enabled := true


func _ready() -> void:
	# Create music player
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	add_child(music_player)

	# Create SFX player pool
	for i in SFX_POOL_SIZE:
		var player = AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		sfx_players.append(player)

	music_player.finished.connect(_on_music_finished)
	music_rng.randomize()

	_load_sounds()
	_connect_signals()


## The sound effects, by name. A name with no file in res://audio/sfx/ simply plays nothing, and a
## file of that name added later plays with no code change.
const SOUND_NAMES: Array[String] = [
	"card_play", "card_draw", "hit", "block", "enemy_die", "player_hurt", "combat_win",
	"combat_lose", "button_click", "gold_gain", "relic_acquire", "heal", "status_apply",
	"passion_shift", "tier_change", "card_exhaust", "card_upgrade", "shop_buy",
]

## The music slots the scenes ask for by name with play_music. What a slot plays is in MUSIC_TABLE.
const MUSIC_NAMES: Array[String] = ["map", "combat", "boss", "shop", "rest", "victory"]

## What each slot plays. A slot maps a realm to its entries, and an entry is a file in MUSIC_DIR
## (without .ogg) and the volume_db it plays at. A realm with no entry for a slot plays Camelot's.
## The levels bring each file to what the default -6 dB gives one mastered at -16 LUFS
## (volume_db = -6 - (I + 16), I being the file's integrated loudness), so a quiet file is raised
## and the Music bus stays put. The intro is the exception: it sits 4 dB under that, by ear,
## since it carries from the title into the first map.
##   intro: the title, character select, and a realm's map until the act's first step
##   map: the realm's map from the act's first step on
##   combat: ordinary fights
##   elite: elite nodes, and the elite-weight fights an event launches (ELITE_EVENT_FIGHTS)
##   boss: per act (an act with no entry plays Act 1's)
##   shop, rest (also events and the crown scene), victory (plays once)
## A slot with more than one entry plays one at random each time, never the one it played last.
const MUSIC_TABLE := {
	"intro": {
		"camelot": [{"file": "medieval_exploration", "db": -10.0}],
	},
	"map": {
		"camelot": [{"file": "pippin_the_hunchback", "db": -6.0}],
	},
	"combat": {
		"camelot": [
			{"file": "angevin_b", "db": -6.0},
			{"file": "lord_of_the_land", "db": 1.3},
		],
	},
	"elite": {
		"camelot": [{"file": "a_knights_challenge", "db": -6.0}],
	},
	"boss": {
		"camelot": {
			1: [{"file": "laments_of_the_war", "db": -6.0}],
		},
	},
	"shop": {
		"camelot": [
			{"file": "minstrel_guild", "db": -6.0},
			{"file": "medieval_rondo", "db": -6.0},
		],
	},
	"rest": {
		"camelot": [{"file": "teller_of_the_tales", "db": -0.9}],
	},
	"victory": {
		"camelot": [{"file": "medieval_victory_theme", "db": -5.9}],
	},
}
const MUSIC_DIR := "res://audio/music/"
const MUSIC_FALLBACK_REALM := "camelot"
## The events whose fight is an elite-weight one: the Barrow-Warden (the Campfire's treasure) and
## the Beast at the Stone. RunManager.pending_special_event names the beat such a fight returns to.
const ELITE_EVENT_FIGHTS: Array[StringName] = [&"campfire_victory", &"sword_guardian_won"]


func _load_sounds() -> void:
	for sound_name in SOUND_NAMES:
		var stream := _load_stream("res://audio/sfx/%s.wav" % sound_name)
		if stream != null:
			sounds[sound_name] = stream


## Loads an audio file if it exists, else returns null without a word, so a missing file is
## not an error.
func _load_stream(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as AudioStream


func _connect_signals() -> void:
	# Card events
	Events.card_played.connect(_on_card_played)
	Events.card_drawn.connect(_on_card_drawn)
	Events.card_exhausted.connect(_on_card_exhausted)

	# Combat events
	Events.combat_started.connect(_on_combat_started)
	Events.combat_won.connect(_on_combat_won)
	Events.combat_lost.connect(_on_combat_lost)

	# Damage / defense
	Events.player_damaged.connect(_on_player_damaged)
	Events.enemy_damaged.connect(_on_enemy_damaged)
	Events.enemy_died.connect(_on_enemy_died)
	Events.block_gained.connect(_on_block_gained)

	# Status
	Events.status_applied.connect(_on_status_applied)

	# Passion
	Events.passion_changed.connect(_on_passion_changed)
	Events.passion_tier_changed.connect(_on_passion_tier_changed)

	# Items
	Events.relic_acquired.connect(_on_relic_acquired)


# ============================================================
# SFX PLAYBACK
# ============================================================

## Play a named sound effect. Silently skips if sound not loaded.
func play_sfx(sound_name: String, volume_db: float = 0.0) -> void:
	if not enabled or sound_name not in sounds:
		return
	var player = sfx_players[sfx_index]
	player.stream = sounds[sound_name]
	player.volume_db = volume_db
	player.play()
	sfx_index = (sfx_index + 1) % SFX_POOL_SIZE


## Play a named sound effect after a delay in seconds. Nothing is scheduled while audio is
## off or the sound is not loaded, and play_sfx checks again when the timer fires. The timer
## belongs to this autoload, which lives for the whole game, so it outlasts any scene.
func play_sfx_after(delay: float, sound_name: String, volume_db: float = 0.0) -> void:
	if not enabled or sound_name not in sounds:
		return
	if delay <= 0.0:
		play_sfx(sound_name, volume_db)
		return
	get_tree().create_timer(delay).timeout.connect(play_sfx.bind(sound_name, volume_db))


## A hand is dealt as five card_drawn signals in one frame, which would play as one stacked
## sound. Each draw sound starts DRAW_SPACING after the last one's slot, and a burst plays at
## most MAX_DRAWS_PER_BURST so a large draw does not trail on.
const DRAW_SPACING := 0.08
const MAX_DRAWS_PER_BURST := 6

## The relic chime's level: the loudest of the effects, lowered by ear.
const RELIC_CHIME_DB := -6.0
## The process frame the chime last played in, so relics acquired in one frame (the two liaison gifts
## a first play starts with) chime once. The two below are for the roster test: how many chimes were
## asked for, and the level of the last, counted whether or not audio is on.
var _last_relic_chime_frame := -1
var relic_chimes_asked := 0
var last_relic_chime_db := 0.0
## The enemy_die sound follows the blow that killed, instead of landing on it.
const DEATH_DELAY := 0.15
## The card_exhaust sound follows the card_play of the card it burns, which fires in the same
## call, instead of landing on it. The shop's card removal plays it at once.
const EXHAUST_DELAY := 0.175

## The time (seconds) the last draw sound was set to start; a long way back so the first
## draw plays at once.
var _last_draw_slot := -10.0


## How long from `now` the next draw sound should wait, given the slot of the previous one,
## or -1.0 if this draw is past the burst limit and is skipped.
static func draw_delay(now: float, last_slot: float) -> float:
	var delay := maxf(now, last_slot + DRAW_SPACING) - now
	if delay > DRAW_SPACING * (MAX_DRAWS_PER_BURST - 1) + 0.001:
		return -1.0
	return delay


# ============================================================
# MUSIC PLAYBACK
# ============================================================

## Play what a music slot has for the run now (see MUSIC_TABLE). A file already playing carries on
## where it is. A missing file plays nothing.
func play_music(slot: String) -> void:
	if not enabled:
		return
	var entry := _music_entry(slot)
	if entry.is_empty():
		return
	var path: String = MUSIC_DIR + entry["file"] + ".ogg"
	if path == current_music:
		return
	var stream := _music_stream(path)
	if stream == null:
		return
	current_music = path
	current_slot = slot
	music_player.stream = stream
	music_player.volume_db = entry["db"]
	music_player.play()


## The table entry a slot plays now: the slot's entries for the run, then one of them. If the file
## playing is one of them it stays; else a list picks at random, never the file the slot played last.
func _music_entry(slot: String) -> Dictionary:
	var key := slot
	if slot == "map" and not _act_begun():
		key = "intro"
	elif slot == "combat" and _is_elite_fight():
		key = "elite"
	var entries := _music_entries(key)
	if entries.is_empty():
		return {}
	for entry in entries:
		if MUSIC_DIR + entry["file"] + ".ogg" == current_music:
			last_pick[key] = current_music
			return entry
	var options: Array = entries
	if entries.size() > 1:
		options = entries.filter(func(e): return MUSIC_DIR + e["file"] + ".ogg" != last_pick.get(key, ""))
	var pick: Dictionary = options[music_rng.randi() % options.size()]
	last_pick[key] = MUSIC_DIR + pick["file"] + ".ogg"
	return pick


## A slot's entries for the realm the run is in (Camelot's if the realm has none), and for the boss
## the act's (Act 1's if the act has none).
func _music_entries(key: String) -> Array:
	var by_realm: Dictionary = MUSIC_TABLE.get(key, {})
	var realm := String(RunManager.current_realm_id)
	var found = by_realm.get(realm, by_realm.get(MUSIC_FALLBACK_REALM, []))
	if found is Dictionary:
		found = found.get(RunManager.current_act, found.get(1, []))
	return found


## True once the run is past the act's first step. Before it, and with no run, the map slot plays
## the intro. The act's first step is read off the home map, so a crossing's far map does not
## start the intro over.
func _act_begun() -> bool:
	if not RunManager.run_active:
		return false
	var home := RunManager.home_map()
	return home != null and home.current_node_id != -1


## True when the fight starting is an elite node or one of the elite-weight fights an event launches.
func _is_elite_fight() -> bool:
	if RunManager.pending_event_combat and RunManager.pending_special_event in ELITE_EVENT_FIGHTS:
		return true
	var map := RunManager.current_map
	if map == null:
		return false
	var node := map.get_node(map.current_node_id)
	return node != null and node.node_type == MapNode.NodeType.ELITE


## The stream at a path, loaded the first time it is asked for. Null if the file is missing.
func _music_stream(path: String) -> AudioStream:
	if not music_tracks.has(path):
		var stream := _load_stream(path)
		if stream == null:
			return null
		music_tracks[path] = stream
	return music_tracks[path]


## A track imported as a loop never reaches here. One that ends is played again, except the victory
## theme, which plays once and leaves silence.
func _on_music_finished() -> void:
	if current_slot == "victory":
		current_music = ""
		current_slot = ""
	elif current_music != "":
		music_player.play()


func stop_music() -> void:
	music_player.stop()
	current_music = ""
	current_slot = ""


# ============================================================
# SIGNAL HANDLERS
# ============================================================

func _on_card_played(_card: CardData, _target) -> void:
	play_sfx("card_play")

func _on_card_drawn(_card: CardData) -> void:
	if not enabled:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var delay := draw_delay(now, _last_draw_slot)
	if delay < 0.0:
		return
	_last_draw_slot = now + delay
	play_sfx_after(delay, "card_draw", -4.0)

func _on_card_exhausted(_card: CardData) -> void:
	play_sfx_after(EXHAUST_DELAY, "card_exhaust")

func _on_combat_started() -> void:
	if not enabled:
		return
	if RunManager.pending_act_complete:
		play_music("boss")
	else:
		play_music("combat")

func _on_combat_won() -> void:
	play_sfx("combat_win")

func _on_combat_lost() -> void:
	play_sfx("combat_lose")
	stop_music()

func _on_player_damaged(_amount: int, _new_hp: int) -> void:
	play_sfx("player_hurt")

func _on_enemy_damaged(_enemy, _amount: int, _new_hp: int) -> void:
	play_sfx("hit")

func _on_enemy_died(_enemy) -> void:
	play_sfx_after(DEATH_DELAY, "enemy_die")

func _on_block_gained(_target, amount: int) -> void:
	# A negative amount is Block being taken away, which is not a gain.
	if amount <= 0:
		return
	play_sfx("block")

func _on_status_applied(_target, _effect: StatusEffectData, _stacks: int) -> void:
	play_sfx("status_apply", -3.0)

func _on_passion_changed(_old_value: int, _new_value: int) -> void:
	play_sfx("passion_shift", -3.0)

func _on_passion_tier_changed(_old_tier: int, _new_tier: int) -> void:
	play_sfx("tier_change")

func _on_relic_acquired(_relic: RelicData) -> void:
	var frame := Engine.get_process_frames()
	if frame == _last_relic_chime_frame:
		return
	_last_relic_chime_frame = frame
	relic_chimes_asked += 1
	last_relic_chime_db = RELIC_CHIME_DB
	play_sfx("relic_acquire", RELIC_CHIME_DB)
