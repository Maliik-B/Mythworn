extends Node
## What a few fixed seeds generate, printed as text, so two commits can be compared line by line and
## a change that was meant to move nothing is shown to have moved nothing.
## Run: godot --headless --path . res://tools/seed_catalogue.tscn --quit-after 400000 > out.txt
## (not --quiet, which silences the prints). Compare two runs with git diff --no-index a.txt b.txt.
## Arguments after `--`: --seeds=N (the first N seeds; a prefix of a longer run), --walk-only,
## --events-only, --rules-only. About two minutes for the full run.
##
## NO FIGHT IS PLAYED. A fight room is opened, read, and passed as won with HP untouched.
##
## Every result is read off the game's own screens and never worked out here: the map is built by the
## map screen and each room is opened by its click handler; a fight is read off the combat screen, the
## offers off the reward screens, a shop's stock off the shop screen, and an event's choice is taken by
## its own button on the event screen. The tool holds no copy of any choice, shop or reward rule.
##
## Part one walks one fixed route up each map (the first row by seed, then the onward node the seed
## picks, the route proof's rule). At each event, every choice is taken once from the same starting
## state (the run as the step onto the node left it, put back with RunManager's save and restore), then
## the state is put back and the walk goes on with the first choice that is open and starts no fight.
## Part two takes every event of the pool and every special event once, on one fixed run state.
## Part three takes the rules the walk's route does not reach, one state at a time, each read off the
## screen that applies it: a rest's heal, an event page's card offer, the liaison a returning run meets,
## a Mystery by its roll, each armed payoff, the Sword, a route with no events and one with no table,
## the later acts' bosses, hallway, elite and boss rewards with and without The Gracious and with the
## relic pool run dry, each shop under each pledge with a discount title worn, a far map's fights, and
## the five gates an event's choice can be shut behind, each blocked and open.
## It prints after part two and before the closing line, so a run's earlier lines are the same with or
## without it. --rules-only runs it alone.

const MAP := "res://scenes/map/map_scene.tscn"
const COMBAT := "res://scenes/combat/combat_scene.tscn"
const EVENT := "res://scenes/event/event_scene.tscn"
const SHOP := "res://scenes/shop/shop_scene.tscn"
const REST := "res://scenes/rest/rest_scene.tscn"
const CHARACTER_SELECT := "res://scenes/character_select/character_select_scene.tscn"
const CARD_REWARD := "res://scenes/reward/card_reward_scene.tscn"
const RELIC_REWARD := "res://scenes/reward/relic_reward_scene.tscn"
const ContentLinter := preload("res://tools/content_linter.gd")

const SEEDS := 3
const FIRST_SEED := 7000
const EVENT_SEED := 9001
const BASE_GOLD := 300
## The record sites build one waking option per dormant relic carried, so each is met carrying each.
const WAKING_SITES: Array[StringName] = [&"scriptorium", &"tourney", &"reliquary", &"reliquary_struck"]
## Pages that read differently, or choices that land differently, in a state the fixed run is not in:
## the mound names a carried relic as a gift and the huntsman a companion already held, a wound before
## a fight stops at 1 HP and one outside it can end the run, a full pack asks what to leave behind,
## and the wager has two ends (this loot seed rolls the one the fixed run does not).
const OTHER_STATES := [
	[&"ygg_mound", {"relic": "Crimson Ink"}],
	[&"master_of_game", {"pet": &"hound"}],
	[&"reliquary_struck", {"hp": 3}],
	[&"tourney", {"hp": 3}],
	[&"tourney", {"full_pack": true}],
	[&"tourney", {"loot_seed": 1}],
]
const TIME_SCALE := 8.0
const MAX_FPS := 120
const PATIENCE_MS := 60000

var _s1: Dictionary = {}  # the run as the last step onto a room left it
var _over := false  # the walk ends here: a boss's rewards were read, or the run ended
var _open_diff: Array[String] = []  # what building the page changed in the run
var _glance_events := false  # part three: an event room is named, not played through its choices


func _ready() -> void:
	AudioManager.enabled = false
	Engine.time_scale = TIME_SCALE
	Engine.max_fps = MAX_FPS
	var seeds := SEEDS
	var walk := true
	var events := true
	var rules := true
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="):
			seeds = int(arg.substr(8))
		elif arg == "--walk-only":
			events = false
			rules = false
		elif arg == "--events-only":
			walk = false
			rules = false
		elif arg == "--rules-only":
			walk = false
			events = false
	await get_tree().process_frame
	# Out from under change_scene, which would otherwise free this node with the first scene change.
	get_tree().current_scene = null
	print("== Seed catalogue ==")
	print("No fight is played: a fight room is passed as won with HP untouched.")
	print("A save holds no room hand-off (pending fights, rewards, event id, held page): the tool puts back the")
	print("event id and the held page, clears the rest as the map does, and prints DRIFT if anything else differs.")
	if walk:
		var entry := VNPool.build_camelot_entry()
		var pledges := [["neutral", null], ["court", entry.choices[0].config], ["folk", entry.choices[1].config]]
		for s in seeds:
			for pledge in pledges:
				await _walk(FIRST_SEED + s * 13, pledge)
	if events:
		await _every_event()
	if rules:
		await _rules()
	print("== done ==")
	Engine.time_scale = 1.0
	get_tree().quit()


# --- THE WALK ---

func _walk(run_seed: int, pledge: Array) -> void:
	_over = false
	RunManager.start_run(CharacterPool.build_emo_hybrid(), run_seed)
	RunManager.apply_realm_config(pledge[1])
	print("# seed %d pledge %s" % [run_seed, pledge[0]])
	var old := get_tree().current_scene
	get_tree().change_scene_to_file(MAP)
	var scene := await _next_scene(old)
	await _map_ready(scene)
	var map: MapData = RunManager.current_map
	for id in map.nodes:
		var n: MapNode = map.nodes[id]
		print("N %d f%d c%d %s next%s w%d g[%s] p[%s] s[%s] j%.4f,%.4f" % [id, n.floor_num, n.column,
			MapNode.NodeType.keys()[n.node_type], str(n.next_nodes), int(n.weakened), n.quest_giver_id,
			n.quest_payoff_id, n.scripted_event_id, n.x_jitter, n.y_jitter])
	for id in map.pledge_changes:
		print("P %d %s" % [id, map.pledge_changes[id]])
	print("S %s" % _streams())
	var current: int = map.starting_node_ids[run_seed % map.starting_node_ids.size()]
	while not _over:
		scene = await _room(scene, current)
		var node: MapNode = RunManager.current_map.get_node(current)
		if _over or node.next_nodes.is_empty():
			break
		current = node.next_nodes[(run_seed + node.floor_num) % node.next_nodes.size()]
	print("END %s" % _state_words())


## Clicks a node on the map screen and plays out the room it opens, until the map is back.
func _room(scene: Node, id: int) -> Node:
	var node: MapNode = RunManager.current_map.get_node(id)
	var kind: String = MapNode.NodeType.keys()[node.node_type]
	var skipping := RunManager.pending_skip_node and node.node_type != MapNode.NodeType.BOSS
	await _map_ready(scene)
	scene._on_node_clicked(node)
	_s1 = _snapshot()
	var became: String = MapNode.NodeType.keys()[node.node_type]
	print("W f%d %s%s" % [node.floor_num, kind, "" if became == kind else " became " + became])
	if skipping:
		print("  skipped by the shortcut")
	else:
		scene = await _play(await _next_scene(scene))
	print("S %s" % _streams())
	print("STATE %s" % _state_words())
	return scene


## Whatever scene the room opened, until the map is back.
func _play(scene: Node) -> Node:
	while scene.scene_file_path != MAP and not _over:
		match scene.scene_file_path:
			COMBAT:
				scene = await _fight(scene)
			EVENT:
				if _glance_events:
					print("  EVENT %s%s" % [scene.event.event_name,
						"" if _s1["special"] == &"" else " (id %s)" % _s1["special"]])
					scene = await _leave(scene)
				else:
					scene = await _event_room(scene)
			SHOP:
				_print_shop(scene)
				scene = await _leave(scene)
			CARD_REWARD:
				scene = await _card_reward(scene)
			RELIC_REWARD:
				scene = await _relic_reward(scene)
			_:
				print("  opened %s" % scene.scene_file_path.get_file().get_basename())
				scene = await _leave(scene)
	return scene


func _leave(scene: Node) -> Node:
	SceneTransition.change_scene(MAP)
	return await _next_scene(scene)


## A fight read off the combat screen, then won by force: every enemy to 0 and the screen's own
## Continue handler. A boss with phases is struck until the screen says the battle is won.
func _fight(scene: Node) -> Node:
	var parts: PackedStringArray = []
	for e in scene.combat_engine.enemies:
		parts.append(_enemy_words(e.enemy_data))
	print("  FIGHT %s" % ", ".join(parts))
	print("  PAYS %d gold, relic %s (boss relic %s), act ends %s, from an event %s" % [
		RunManager.pending_gold_reward, RunManager.pending_relic_reward, RunManager.pending_relic_is_boss,
		RunManager.pending_act_complete, RunManager.pending_event_combat])
	for tries in 4:
		for e in scene.combat_engine.enemies:
			e.stats.current_hp = 0
		scene.combat_engine.check_battle_end()
		await get_tree().process_frame
		if scene.combat_engine.phase == CombatEngine.Phase.BATTLE_WON:
			break
	scene._on_continue_pressed()
	_s1 = _snapshot()
	return await _next_scene(scene)


## An enemy as a fight is handed it: its name, its HP and what it starts the fight with.
func _enemy_words(d: EnemyData) -> String:
	var words := "%s:%d" % [d.enemy_name, d.max_health]
	for pair in d.starting_statuses:
		words += " +%s %d" % [pair[0].effect_name, pair[1]]
	return words


func _print_shop(scene: Node) -> void:
	for card in scene.shop_cards:
		print("  SHOP card %s | %s | %s | %d gold" % [card.card_name, CardData.CardRarity.keys()[card.rarity],
			CardData.PersonalityType.keys()[card.school], scene.card_prices[card]])
	for relic in scene.shop_relics:
		print("  SHOP relic %s | %s | %d gold" % [relic.relic_name, RelicData.RelicRarity.keys()[relic.rarity],
			scene.relic_prices[relic]])
	for item in scene.shop_consumables:
		print("  SHOP provision %s | %d gold" % [item.id, scene.consumable_prices[item]])
	print("  SHOP removal %d gold" % scene._effective_remove_cost())


func _card_reward(scene: Node) -> Node:
	print("  REWARD gold +%d" % scene.gold_earned)
	for card in scene.card_choices:
		print("  REWARD card %s | %s | %s" % [card.card_name, CardData.CardRarity.keys()[card.rarity],
			CardData.PersonalityType.keys()[card.school]])
	print("  REWARD taken: none, the offer is left")
	if RunManager.pending_act_complete:
		_over = true
		return scene
	scene._on_skip()
	return await _next_scene(scene)


func _relic_reward(scene: Node) -> Node:
	for relic in scene.relic_choices:
		print("  REWARD relic %s | %s" % [relic.relic_name, RelicData.RelicRarity.keys()[relic.rarity]])
	print("  REWARD taken: none, the offer is left")
	scene._on_skip()
	return await _next_scene(scene)


## An event the walk met: every choice from the same state, then the walk goes on with one.
func _event_room(live: Node) -> Node:
	var snap := _s1
	print("  EVENT %s%s" % [live.event.event_name, "" if snap["special"] == &"" else " (id %s)" % snap["special"]])
	get_tree().current_scene = null
	live.queue_free()
	await get_tree().process_frame
	await _explore(snap, {}, false)
	var scene := await _open_event(snap, {})
	get_tree().current_scene = scene
	var picked := _rule_choice(scene)
	print("  RULE choice %d goes on" % picked)
	await _drive(scene, picked)
	if _over:
		return scene
	return await _next_scene(scene)


## The first choice that is open and starts no fight, else the first that is open, else -1.
func _rule_choice(scene: Node) -> int:
	var first_open := -1
	for i in scene.choice_container.get_child_count():
		if scene.choice_container.get_child(i).disabled:
			continue
		if first_open < 0:
			first_open = i
		if scene.event.choices[i].starts_combat == &"":
			return i
	return first_open


## Takes the rule's choice and plays the page to its end: a swap left, a card offer skipped, then the
## page's own Continue, which starts the real transition. Stops at a fight, which the transition opens.
func _drive(scene: Node, first: int) -> void:
	var pick := first
	for step in 8:
		if pick >= 0:
			scene.choice_container.get_child(pick).pressed.emit()
			await _frames(2)
			await _leave_swap(scene)
			pick = -1
		await _frames(3)
		if RunManager.pending_event_combat:
			return
		var button := _find_button(scene._story, "Continue")
		if button != null:
			button.pressed.emit()
			return
		var skip := _find_button(scene.follow_up_container, "Skip")
		if skip != null and scene.follow_up_container.visible:
			skip.pressed.emit()
		elif scene.choice_container.visible and _rule_choice(scene) >= 0:
			pick = _rule_choice(scene)
		elif _find_button(scene._story, "Game Over") != null:
			_over = true
			return


# --- EVERY EVENT, ONCE ---

func _every_event() -> void:
	print("# every event, once each, on one fixed state: seed %d, gold %d, HP 30 under full, no pledge" % [EVENT_SEED, BASE_GOLD])
	RunManager.start_run(CharacterPool.build_emo_hybrid(), EVENT_SEED)
	RunManager.scripted_event_schedule = {}
	RunManager.gold = BASE_GOLD
	RunManager.current_hp = RunManager.max_hp - 30  # below full, so a heal shows
	RunManager.current_map = MapGenerator.generate(RngManager.map_rng, RunManager.current_realm_id, RunManager.current_act)
	for id in RunManager.current_map.nodes:
		if MapGenerator.has_treasure_payoff(RunManager.current_map, id):
			RunManager.current_map.move_to(id)
			break
	var base := _snapshot()
	var pool: Array[EventData] = EventPool._build_pool()
	var specials := ContentLinter.special_event_ids()
	print("POOL %d events, SPECIAL %d ids: %s" % [pool.size(), specials.size(), ", ".join(PackedStringArray(specials))])
	_hold(true)
	for e in pool:
		print("# pool event %s" % e.event_name)
		await _explore(base, {"only": e.event_name}, true)
	for id in specials:
		print("# special event %s" % id)
		var snap := base.duplicate()
		snap["special"] = StringName(id)
		await _explore(snap, {}, true)
	for relic in RelicPool.dormant_names():
		for id in WAKING_SITES:
			print("# special event %s, carrying %s" % [id, relic])
			var snap := base.duplicate()
			snap["special"] = id
			await _explore(snap, {"relic": relic}, true)
	for state in OTHER_STATES:
		print("# special event %s, with %s" % [state[0], str(state[1])])
		var snap := base.duplicate()
		snap["special"] = state[0]
		await _explore(snap, state[1], true)
	_hold(false)


## Every choice of the page `snap` opens, each from that same state. `full` prints the page whole and
## puts a choice's requirement in the state it is taken in; the walk takes the state as it stands.
func _explore(snap: Dictionary, adjust: Dictionary, full: bool) -> void:
	_hold(true)
	var first := await _open_event(snap, adjust)
	var ev: EventData = first.event
	if full:
		_print_page(first)
	var count := ev.choices.size()
	first.queue_free()
	await get_tree().process_frame
	for i in count:
		var needs := adjust.duplicate()
		if full:
			needs.merge(_needs(ev.choices[i]), true)
		var scene := await _open_event(snap, needs)
		var shown := "  CHOICE %d" % i
		var carried: PackedStringArray = []
		for key in needs:
			if not adjust.has(key):
				carried.append("%s %s" % [key, str(needs[key])])
		if not carried.is_empty():
			shown += " [taken with %s]" % ", ".join(carried)
		print(shown + ": " + ev.choices[i].text.c_escape())
		await _take(scene, i)
		scene.queue_free()
		await get_tree().process_frame
	if not full:
		_hold(false)


## What a choice's own gates ask of the state, so it can be taken where it is open.
func _needs(choice: EventData.EventChoice) -> Dictionary:
	var needs := {}
	if -choice.gold_change > BASE_GOLD:
		needs["gold"] = -choice.gold_change
	if choice.requires_favor != &"":
		needs["standing"] = 30 if choice.requires_favor == &"folk" else -30
	if choice.requires_consumable != &"":
		needs["consumable"] = choice.requires_consumable
	if choice.requires_relic != &"":
		needs["relic"] = String(choice.requires_relic)
	return needs


## The run put back to `snap`, the page's event opened on the real event screen, and the screen's own
## first frames let go by. `adjust` names what to carry and, for a pool event, which one to meet.
func _open_event(snap: Dictionary, adjust: Dictionary) -> Node:
	_restore(snap)
	if adjust.has("only"):
		var seen: Array[String] = []
		for e in EventPool._build_pool():
			if e.event_name != adjust["only"]:
				seen.append(e.event_name)
		RunManager.events_seen = seen
	if adjust.has("gold"):
		RunManager.gold = maxi(RunManager.gold, adjust["gold"])
	if adjust.has("standing"):
		RunManager.realm_standing[RunManager.current_realm_id] = adjust["standing"]
	if adjust.has("consumable"):
		RunManager.consumables.append(ConsumablePool.get_consumable(adjust["consumable"]))
	if adjust.has("relic"):
		RunManager.relics.append(RelicPool.get_relic_by_name(adjust["relic"]))
	if adjust.has("pet"):
		RunManager.set_pet(adjust["pet"])
	if adjust.has("hp"):
		RunManager.current_hp = adjust["hp"]
	if adjust.has("full_pack"):
		while RunManager.has_consumable_room():
			RunManager.consumables.append(ConsumablePool.get_consumable(&"traveller_salve"))
	if adjust.has("loot_seed"):
		RngManager.loot_rng.seed = adjust["loot_seed"]
	var before := _facts(false)
	var scene: Node = load(EVENT).instantiate()
	get_tree().root.add_child(scene)
	await _frames(2)
	_open_diff = _diff_lines(before, _facts(false), "  OPEN")
	if adjust.has("only") and scene.event.event_name != adjust["only"]:
		print("  MISSED: the screen opened %s" % scene.event.event_name)
	return scene


## The event screen's own words and fields, everything not at its default, then its buttons as they
## read in this state.
func _print_page(scene: Node) -> void:
	var ev: EventData = scene.event
	print("  PAGE name %s" % ev.event_name.c_escape())
	print("  PAGE description %s" % ev.description.c_escape())
	for line in _non_default(ev, EventData.new()):
		print("  PAGE %s" % line)
	for line in _open_diff:
		print(line)
	for i in ev.choices.size():
		var c: EventData.EventChoice = ev.choices[i]
		print("  CH %d text %s" % [i, c.text.c_escape()])
		print("  CH %d result %s" % [i, c.result_text.c_escape()])
		for line in _non_default(c, EventData.EventChoice.new()):
			if not line.begins_with("text ") and not line.begins_with("result_text "):
				print("  CH %d %s" % [i, line])
		var button: Button = scene.choice_container.get_child(i)
		print("  CH %d button %s%s" % [i, button.text.c_escape(), " (locked)" if button.disabled else ""])


## Each script variable of `thing` whose value is not the one a fresh instance holds.
func _non_default(thing: Object, fresh: Object) -> PackedStringArray:
	var out := PackedStringArray()
	for prop in thing.get_property_list():
		if not (prop["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var key: String = prop["name"]
		if key == "choices" or key == "event_name" or key == "description":
			continue
		var value = thing.get(key)
		if value != fresh.get(key):
			out.append("%s %s" % [key, str(value).c_escape()])
	return out


## Takes the choice by its own button on the screen, leaves a full pack's swap by leaving the new
## thing, reads what the page said, and then the run's changes, the fight it started and the streams.
func _take(scene: Node, index: int) -> void:
	var ev: EventData = scene.event
	var button: Button = scene.choice_container.get_child(index)
	if button.disabled:
		print("    LOCKED %s" % button.text.c_escape())
		return
	var before := _facts(true)
	var said: int = scene._parts.size()
	button.pressed.emit()
	await _frames(2)
	await _leave_swap(scene)
	await _frames(3)
	for i in range(said, scene._parts.size()):
		print("    SAID %s %s" % [scene._parts[i]["kind"], str(scene._parts[i].get("text", "")).c_escape()])
	if scene.event != ev:
		print("    NEXT BEAT %s" % scene.event.event_name)
	for line in _diff_lines(before, _facts(true), "    O"):
		print(line)
	await _follow_up(scene)
	print("    S %s" % _streams())


## The card offer or the removal a choice opens: what it shows, then its first panel taken.
func _follow_up(scene: Node) -> void:
	var holder: Control = scene.follow_up_container
	if not holder.visible:
		return
	var panels: Array[Node] = []
	for panel in holder.find_children("*", "PanelContainer", true, false):
		if panel.mouse_filter == Control.MOUSE_FILTER_STOP and not panel.is_queued_for_deletion():
			panels.append(panel)
	if panels.is_empty():
		return
	for panel in panels.slice(0, 6):
		var words: PackedStringArray = []
		for label in panel.find_children("*", "Label", true, false):
			words.append(label.text)
		print("    OFFER %s" % " | ".join(words).c_escape())
	print("    OFFER %d panels in all, the first is taken" % panels.size())
	var before := _facts(true)
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	panels[0].gui_input.emit(click)
	await _frames(2)
	for line in _diff_lines(before, _facts(true), "    O then"):
		print(line)


func _leave_swap(scene: Node) -> void:
	for child in scene.get_children():
		if child is ConsumableSwap:
			print("    PACK FULL: the new thing is left behind")
			child._on_leave_new()
			await _frames(2)


# --- THE RULES, STATE BY STATE ---

const RULES_SEED := 7777
## Each is [max HP, HP walking in]: wounded, the rest's cap met exactly, nearly whole, whole.
const REST_STATES := [[80, 40], [80, 56], [80, 70], [80, 76], [80, 80], [75, 30], [75, 60], [75, 74], [75, 75]]
const OFFER_LOOT_SEEDS := [3, 4]
const LIAISON_SEEDS := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]
const MYSTERY_TRIES := 40
const SHOP_LOOT_SEED := 21
const FLOOR_FOR_GOLD := 4  # a room deep enough that what it pays shows its floor


func _rules() -> void:
	print("# the rules a walk's route does not reach, state by state, each read off the screen that applies it")
	_glance_events = true
	await _clear_scene()
	if _wants("rest"):
		await _rest_states()
	if _wants("offers"):
		await _offer_states()
	if _wants("liaison"):
		await _liaison_states()
	if _wants("mystery"):
		await _mystery_states()
	if _wants("payoff"):
		await _payoff_states()
	if _wants("stone"):
		await _stone_state()
	if _wants("empty"):
		await _no_events_states()
	if _wants("acts"):
		await _act_boss_states()
	if _wants("rewards"):
		await _reward_states()
	if _wants("shops"):
		await _shop_states()
	if _wants("far"):
		await _far_map_state()
	if _wants("gates"):
		await _gate_states()
	_glance_events = false
	await _clear_scene()


## Part three runs whole unless --states=a,b names some of it (rest, offers, liaison, mystery, payoff,
## stone, empty, acts, rewards, shops, far, gates), which is for working on one state at a time.
func _wants(state: String) -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--states="):
			return state in arg.substr(9).split(",")
	return true


func _pledges() -> Array:
	var entry := VNPool.build_camelot_entry()
	return [["neutral", null], ["court", entry.choices[0].config], ["folk", entry.choices[1].config]]


## Lets go of whatever scene is up, so the next one starts from an empty tree.
func _clear_scene() -> void:
	var current := get_tree().current_scene
	get_tree().current_scene = null
	if current != null and is_instance_valid(current):
		current.queue_free()
	await get_tree().process_frame


## A run started and its map screen up. `opts` may name the realm, the act, titles to wear and
## whether every relic is already carried; each is set before the map screen loads.
func _map_state(run_seed: int, pledge: Array, opts := {}) -> Node:
	_over = false
	await _clear_scene()
	RunManager.start_run(CharacterPool.build_emo_hybrid(), run_seed, opts.get("realm", &"camelot"))
	RunManager.apply_realm_config(pledge[1])
	RunManager.current_act = opts.get("act", 1)
	for title in opts.get("titles", []):
		RunManager.award_title(title)
	if opts.get("all_relics", false):
		for relic in RelicPool._build_pool():
			RunManager.relics.append(relic)
	get_tree().change_scene_to_file(MAP)
	var scene := await _next_scene(null)
	await _map_ready(scene)
	return scene


## The first node of a kind, from a floor down, in the map's own order; -1 if there is none.
func _first_node(kind: int, from_floor := 0) -> int:
	for id in RunManager.current_map.nodes:
		var n: MapNode = RunManager.current_map.nodes[id]
		if n.node_type == kind and n.floor_num >= from_floor:
			return id
	return -1


func _node_on_floor(floor_num: int) -> int:
	for id in RunManager.current_map.nodes:
		if RunManager.current_map.nodes[id].floor_num == floor_num:
			return id
	return -1


## Puts the player on a node that leads to `id`, as a walk would have. Nothing to do on the opening row.
func _stand_before(id: int) -> void:
	var map: MapData = RunManager.current_map
	if map.starting_node_ids.has(id):
		return
	for other in map.nodes:
		if map.nodes[other].next_nodes.has(id):
			map.move_to(other)
			return


func _dispose(scene: Node) -> void:
	if scene != null and is_instance_valid(scene):
		scene.queue_free()
	await get_tree().process_frame


## A rest site opened at a given HP: the heal's words on its button, then the heal taken.
func _rest_states() -> void:
	print("# a rest site: the button's words and the HP before and after, wounded, nearly whole and whole")
	for state in REST_STATES:
		RunManager.start_run(CharacterPool.build_emo_hybrid(), RULES_SEED)
		RunManager.max_hp = state[0]
		RunManager.current_hp = state[1]
		var scene: Control = load(REST).instantiate()
		get_tree().root.add_child(scene)
		await _frames(2)
		print("REST max %d hp %d: button %s" % [state[0], state[1], scene.heal_btn.text.c_escape()])
		print("  REST says %s" % scene.info_label.text.c_escape())
		scene._on_heal()
		print("  REST healed: hp %d, says %s" % [RunManager.current_hp, scene.info_label.text.c_escape()])
		await _dispose(scene)


## The cards an event page offers, by school and with or without The Gracious, on two loot streams.
func _offer_states() -> void:
	print("# an event page's card offer, by school, with and without The Gracious")
	for worn in [false, true]:
		for school in [&"", &"primary", &"secondary"]:
			for loot_seed in OFFER_LOOT_SEEDS:
				RunManager.start_run(CharacterPool.build_emo_hybrid(), RULES_SEED)
				if worn:
					RunManager.award_title(&"the_gracious")
				_hold(true)
				var scene := await _open_event(_snapshot(), {})
				RngManager.loot_rng.seed = loot_seed
				scene._show_card_reward(school)
				print("OFFER school '%s' %s loot seed %d" % [school, "with The Gracious" if worn else "without", loot_seed])
				var panels: Array[Node] = []
				for panel in scene.follow_up_container.find_children("*", "PanelContainer", true, false):
					if panel.mouse_filter == Control.MOUSE_FILTER_STOP and not panel.is_queued_for_deletion():
						panels.append(panel)
				for panel in panels:
					var words: PackedStringArray = []
					for label in panel.find_children("*", "Label", true, false):
						words.append(label.text)
					print("  OFFER card %s" % " | ".join(words).c_escape())
				print("  OFFER %d cards, S %s" % [panels.size(), _streams()])
				await _dispose(scene)
				_hold(false)


## Which liaison sees a returning run off, on several seeds through the character select's own code,
## and the first play's two gifts once.
func _liaison_states() -> void:
	print("# the send-off: a returning run meets one liaison by the event stream's coin, a first play both")
	var character := CharacterPool.build_emo_hybrid()
	var scene: Control = load(CHARACTER_SELECT).instantiate()
	get_tree().root.add_child(scene)
	await _frames(2)
	var kept_always: bool = ProfileManager.always_show_intro
	for first_play in [false, true]:
		ProfileManager.always_show_intro = first_play
		if not first_play:
			ProfileManager.mark_seen(ProfileManager.CUTSCENE_INTRO)
		for run_seed in (LIAISON_SEEDS if not first_play else [LIAISON_SEEDS[0]]):
			RunManager.start_run(character, run_seed)
			var before := _facts(false)
			_hold(true)
			scene._begin_run_intro(character)
			_hold(false)
			print("SENDOFF seed %d %s: %s" % [run_seed, "first play" if first_play else "returning",
				RunManager.pending_vn.title.c_escape()])
			for line in _diff_lines(before, _facts(false), "  GIFT"):
				print(line)
			print("  SENDOFF queued %d, S %s" % [RunManager.pending_vn_queue.size(), _streams()])
	ProfileManager.always_show_intro = kept_always
	await _dispose(scene)


## A Mystery by its roll: the event stream is seeded, the node forced to a Mystery, and the click says
## what it became. Seeds are tried in order until each of the four kinds has been met; the first
## seed for each kind is then played out.
func _mystery_states() -> void:
	print("# a Mystery by its roll, the event stream seeded, the node forced to a Mystery on floor %d" % FLOOR_FOR_GOLD)
	var pledge: Array = _pledges()[0]
	var found := {}
	for k in range(1, MYSTERY_TRIES + 1):
		var scene := await _map_state(RULES_SEED, pledge)
		var id := _node_on_floor(FLOOR_FOR_GOLD)
		var node: MapNode = RunManager.current_map.get_node(id)
		node.node_type = MapNode.NodeType.MYSTERY
		node.quest_giver_id = &""
		node.scripted_event_id = &""
		_stand_before(id)
		RngManager.event_rng.seed = k
		_hold(true)
		scene._on_node_clicked(node)
		await _frames(2)
		var became: String = MapNode.NodeType.keys()[node.node_type]
		_hold(false)
		print("MYSTERY event seed %d becomes %s" % [k, became])
		if not found.has(became):
			found[became] = k
		if found.size() == 4:
			break
	for kind in found:
		print("# a Mystery that becomes %s, event seed %d, played" % [kind, found[kind]])
		var scene := await _map_state(RULES_SEED, pledge)
		var id := _node_on_floor(FLOOR_FOR_GOLD)
		var node: MapNode = RunManager.current_map.get_node(id)
		node.node_type = MapNode.NodeType.MYSTERY
		node.quest_giver_id = &""
		node.scripted_event_id = &""
		_stand_before(id)
		RngManager.event_rng.seed = found[kind]
		scene = await _room(scene, id)
		print("S %s" % _streams())


## Each questline's payoff, armed and entered, and the raiders' once it is done.
func _payoff_states() -> void:
	for quest in [&"raiders", &"campfire", &"raiders done"]:
		print("# the %s payoff, armed and entered" % quest)
		var scene := await _map_state(RULES_SEED, _pledges()[0])
		var map: MapData = RunManager.current_map
		var quest_id: StringName = StringName(String(quest).get_slice(" ", 0))
		if quest_id == &"campfire":
			for id in map.nodes:
				if MapGenerator.has_treasure_payoff(map, id):
					map.move_to(id)
					break
			EventResolver._arm_campfire_treasure()
		else:
			RunManager.arm_quest(quest_id)
			if quest != quest_id:
				RunManager.complete_quest(quest_id)
		var payoff := -1
		for id in map.nodes:
			if map.nodes[id].quest_payoff_id == quest_id:
				payoff = id
				break
		if payoff == -1:
			print("  no payoff node was seated")
			continue
		var n: MapNode = map.get_node(payoff)
		print("  PAYOFF node %d f%d %s, armed %s, done %s" % [payoff, n.floor_num, MapNode.NodeType.keys()[n.node_type],
			scene._is_quest_payoff_armed(n), RunManager.is_quest_completed(quest_id)])
		_stand_before(payoff)
		scene = await _room(scene, payoff)
		print("S %s" % _streams())


func _stone_state() -> void:
	print("# the Sword in the Stone, entered")
	var scene := await _map_state(RULES_SEED, _pledges()[0])
	var stone := _first_node(MapNode.NodeType.SWORD_IN_STONE)
	if stone == -1:
		print("  no Sword on this map")
		return
	_stand_before(stone)
	scene = await _room(scene, stone)
	print("S %s" % _streams())


## Routes with no events, and one with no table either: an event node there becomes a fight if the
## route has fights, and a room whose table is empty opens nothing.
func _no_events_states() -> void:
	var pledge: Array = _pledges()[0]
	for realm in [&"yggdrasil", &"journey_to_the_west"]:
		print("# the %s route: an event node, then a fight, an elite and the boss" % realm)
		for kind in [MapNode.NodeType.EVENT, MapNode.NodeType.COMBAT, MapNode.NodeType.ELITE, MapNode.NodeType.BOSS]:
			var scene := await _map_state(RULES_SEED, pledge, {"realm": realm})
			if kind == MapNode.NodeType.EVENT:
				print("  MAP %d nodes, %d event nodes" % [RunManager.current_map.nodes.size(), _count_kind(kind)])
			var id := _first_node(kind, 2)
			if id == -1:
				id = _node_on_floor(FLOOR_FOR_GOLD)
				RunManager.current_map.get_node(id).node_type = kind
			var node: MapNode = RunManager.current_map.get_node(id)
			node.quest_giver_id = &""
			node.scripted_event_id = &""
			_stand_before(id)
			scene = await _try_room(scene, id)
			print("S %s" % _streams())


func _count_kind(kind: int) -> int:
	var n := 0
	for id in RunManager.current_map.nodes:
		if RunManager.current_map.nodes[id].node_type == kind:
			n += 1
	return n


## A room clicked and given a moment: played as `_room` plays it if it opened a scene, else said to have
## opened nothing, with what the run holds for a fight.
func _try_room(scene: Node, id: int) -> Node:
	var node: MapNode = RunManager.current_map.get_node(id)
	var kind: String = MapNode.NodeType.keys()[node.node_type]
	await _map_ready(scene)
	scene._on_node_clicked(node)
	_s1 = _snapshot()
	var deadline := Time.get_ticks_msec() + 1500
	while Time.get_ticks_msec() < deadline and get_tree().current_scene == scene:
		await get_tree().process_frame
	var became: String = MapNode.NodeType.keys()[node.node_type]
	print("W f%d %s%s" % [node.floor_num, kind, "" if became == kind else " became " + became])
	if get_tree().current_scene == scene:
		print("  OPENED nothing: act ends %s, room open %s, enemies %d, pays %d, relic %s (boss %s)" % [
			RunManager.pending_act_complete, RunManager.room_open, RunManager.pending_enemies.size(),
			RunManager.pending_gold_reward, RunManager.pending_relic_reward, RunManager.pending_relic_is_boss])
		return scene
	return await _play(await _next_scene(scene))


## The later acts' boss, which the map screen builds itself: Camelot's act 2 and act 3.
func _act_boss_states() -> void:
	for act in [2, 3]:
		print("# Camelot's act %d boss, entered" % act)
		var scene := await _map_state(RULES_SEED, _pledges()[0], {"act": act})
		var boss := _first_node(MapNode.NodeType.BOSS)
		_stand_before(boss)
		scene = await _room(scene, boss)
		print("S %s" % _streams())


## Hallway, elite and boss rewards, with and without The Gracious, and with every relic carried.
func _reward_states() -> void:
	var rooms := {MapNode.NodeType.COMBAT: "a hallway fight", MapNode.NodeType.ELITE: "an elite", MapNode.NodeType.BOSS: "the boss"}
	for worn in [false, true]:
		for kind in rooms:
			print("# %s, paid %s" % [rooms[kind], "with The Gracious" if worn else "without it"])
			var scene := await _map_state(RULES_SEED, _pledges()[0], {"titles": [&"the_gracious"] if worn else []})
			var id := _first_node(kind, FLOOR_FOR_GOLD if kind != MapNode.NodeType.BOSS else 0)
			_stand_before(id)
			scene = await _room(scene, id)
			print("S %s" % _streams())
	for weakened in [false, true]:
		print("# the same elite under the folk pledge, %s" % ("weakened" if weakened else "not weakened"))
		var scene := await _map_state(RULES_SEED, _pledges()[2])
		var id := _first_node(MapNode.NodeType.ELITE, FLOOR_FOR_GOLD)
		RunManager.current_map.get_node(id).weakened = weakened
		_stand_before(id)
		scene = await _room(scene, id)
		print("S %s" % _streams())
	for kind in [MapNode.NodeType.ELITE, MapNode.NodeType.BOSS]:
		print("# %s with every relic already carried" % ("an elite" if kind == MapNode.NodeType.ELITE else "the boss"))
		var scene := await _map_state(RULES_SEED, _pledges()[0], {"all_relics": true})
		var id := _first_node(kind, FLOOR_FOR_GOLD if kind != MapNode.NodeType.BOSS else 0)
		_stand_before(id)
		scene = await _room(scene, id)
		print("S %s" % _streams())


## The shop under each pledge's prices, a discount title worn or not, then carrying relics and
## provisions, then in another realm.
func _shop_states() -> void:
	for pledge in _pledges():
		for worn in [false, true]:
			print("# a shop under the %s pledge, %s" % [pledge[0], "King of Camelot worn" if worn else "no discount title"])
			await _shop_state(pledge, worn, {})
	print("# a shop carrying relics and provisions already")
	await _shop_state(_pledges()[0], false, {"carry": true})
	print("# a shop in Yggdrasil")
	await _shop_state(_pledges()[0], false, {"realm": &"yggdrasil"})


func _shop_state(pledge: Array, worn: bool, opts: Dictionary) -> void:
	RunManager.start_run(CharacterPool.build_emo_hybrid(), RULES_SEED, opts.get("realm", &"camelot"))
	RunManager.apply_realm_config(pledge[1])
	if worn:
		RunManager.award_title(&"king_of_camelot")
	if opts.get("carry", false):
		for name in ["Bram's Briefing", "Neve's Kit", "An Unpicked Banner", "A Rubbed Brass"]:
			var relic := RelicPool.get_relic_by_name(name)
			if relic != null:
				RunManager.relics.append(relic)
		RunManager.consumables.append(ConsumablePool.get_consumable(&"traveller_salve"))
		RunManager.consumables.append(ConsumablePool.get_consumable(&"relic_water"))
	RngManager.loot_rng.seed = SHOP_LOOT_SEED
	var scene: Control = load(SHOP).instantiate()
	get_tree().root.add_child(scene)
	await _frames(2)
	_print_shop(scene)
	var note := scene.find_child("Discount", true, false)
	print("  SHOP discount note %s" % ("none" if note == null else note.text.c_escape()))
	print("  SHOP greeting %s" % scene.find_child("Greeting", true, false).text.c_escape())
	print("  S %s" % _streams())
	await _dispose(scene)


## A far map, switched on for this one state: the crossing stepped through, then the far side's rooms.
func _far_map_state() -> void:
	print("# a far map: a crossing stepped through, then fights on the far side")
	MapGenerator.crossing_enabled = true
	var scene := await _map_state(RULES_SEED, _pledges()[0])
	var seat := -1
	for id in RunManager.current_map.nodes:
		if RunManager.current_map.nodes[id].crossing_to != &"":
			seat = id
			break
	if seat == -1:
		print("  no crossing on this map")
	else:
		_stand_before(seat)
		scene = await _room(scene, seat)
		var far: MapData = RunManager.current_map
		print("  FAR %d nodes, floor base %d, abroad %s" % [far.nodes.size(), far.floor_base, RunManager.is_abroad()])
		var at: int = far.starting_node_ids[0]
		for step in 3:
			scene = await _room(scene, at)
			var here: MapNode = RunManager.current_map.get_node(at)
			if _over or here.next_nodes.is_empty():
				break
			at = here.next_nodes[0]
		print("S %s" % _streams())
	MapGenerator.crossing_enabled = false


## The five gates a choice can be shut behind, as the event screen shows each: the button's words, its
## lock and the cursor over it. Each gate is met blocked and open (on the edge where it has one: a cost
## of 30 gold, the favor's threshold either way), then a choice behind several gates, which shows the
## first of them in the order the page checks and the next once that one is met. The page is the real
## screen's own, handed a built event and asked to lay its choices out again.
func _gate_states() -> void:
	print("# an event page's gates: gold, the people's favor, the court's, an item in the pack and a relic, each blocked and open")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), RULES_SEED)
	_hold(true)
	var scene: Control = load(EVENT).instantiate()
	get_tree().root.add_child(scene)
	await _frames(2)
	var ev := EventData.new()
	ev.event_name = "The Gates"
	ev.description = "Each way on is shut behind something."
	var toll := EventData.EventChoice.new()
	toll.text = "Pay the toll."
	toll.gold_change = -30
	var folk := EventData.EventChoice.new()
	folk.text = "Speak for the village."
	folk.requires_favor = &"folk"
	var court := EventData.EventChoice.new()
	court.text = "Speak for the crown."
	court.requires_favor = &"court"
	var salve := EventData.EventChoice.new()
	salve.text = "Offer the salve."
	salve.requires_consumable = &"traveller_salve"
	var ink := EventData.EventChoice.new()
	ink.text = "Show the ink."
	ink.requires_relic = &"Crimson Ink"
	var many := EventData.EventChoice.new()
	many.text = "Pay, speak for the village, offer the salve and show the ink."
	many.gold_change = -30
	many.requires_favor = &"folk"
	many.requires_consumable = &"traveller_salve"
	many.requires_relic = &"Crimson Ink"
	var crown_many := EventData.EventChoice.new()
	crown_many.text = "Speak for the crown, offer the salve and show the ink."
	crown_many.requires_favor = &"court"
	crown_many.requires_consumable = &"traveller_salve"
	crown_many.requires_relic = &"Crimson Ink"
	ev.choices.assign([toll, folk, court, salve, ink, many, crown_many])
	scene.event = ev
	# [what the state says, gold, standing, the salve held, the ink held]
	var states := [
		["nothing held", 0, 0, false, false],
		["gold 29", 29, 0, false, false],
		["gold 30", 30, 0, false, false],
		["the people's standing 19", 0, 19, false, false],
		["the people's standing 20", 0, 20, false, false],
		["the court's standing -19", 0, -19, false, false],
		["the court's standing -20", 0, -20, false, false],
		["the salve held", 0, 0, true, false],
		["the ink held", 0, 0, false, true],
		["gold 30 and the people's standing 20", 30, 20, false, false],
		["gold 30, the people's standing 20 and the salve", 30, 20, true, false],
		["gold 30, the people's standing 20, the salve and the ink", 30, 20, true, true],
		["gold 30, the salve and the ink", 30, 0, true, true],
		["the court's standing -20 and the salve", 0, -20, true, false],
		["the court's standing -20, the salve and the ink", 0, -20, true, true],
	]
	for state in states:
		RunManager.gold = state[1]
		RunManager.realm_standing[RunManager.current_realm_id] = state[2]
		RunManager.consumables.clear()
		if state[3]:
			RunManager.consumables.append(ConsumablePool.get_consumable(&"traveller_salve"))
		RunManager.relics.clear()
		if state[4]:
			RunManager.relics.append(RelicPool.get_relic_by_name("Crimson Ink"))
		for button in scene.choice_container.get_children():
			scene.choice_container.remove_child(button)
			button.free()
		scene._show_choices()
		print("GATES with %s" % state[0])
		for button in scene.choice_container.get_children():
			print("  GATE button %s%s, cursor %s" % [button.text.c_escape(), " (locked)" if button.disabled else "",
				"arrow" if button.mouse_default_cursor_shape == Control.CURSOR_ARROW else "hand"])
	await _dispose(scene)
	_hold(false)


# --- THE RUN, AS PLAIN VALUES ---

## The run as RunManager saves it, plus the two hand-offs an event page reads, which a save leaves out.
func _snapshot() -> Dictionary:
	return {"run": RunManager.save_state().duplicate(true), "special": RunManager.pending_special_event,
		"story": RunManager.event_story.duplicate(true), "facts": _facts(false)}


## Puts the run back. A save holds nothing between rooms, so the pending fights and rewards are empty
## after it, as the map leaves them for an event; the special event id and a held page are carried.
func _restore(snap: Dictionary) -> void:
	RunManager.restore_state(snap["run"].duplicate(true))
	RunManager.resume_room = false
	RunManager.pending_special_event = snap["special"]
	RunManager.event_story = snap["story"].duplicate(true)
	for line in _diff_lines(snap["facts"], _facts(false), "DRIFT"):
		print(line)


## The run's values in a fixed order. With `pending`, the room hand-offs too.
func _facts(pending: bool) -> Dictionary:
	var f := {}
	f["hp"] = "%d/%d" % [RunManager.current_hp, RunManager.max_hp]
	f["gold"] = str(RunManager.gold)
	f["passion"] = str(RunManager.passion.current_value)
	var deck := PackedStringArray()
	for c in RunManager.current_deck:
		deck.append(c.card_name + ("+" if c.upgraded else ""))
	deck.sort()
	f["deck"] = deck
	f["relics"] = RunManager.get_owned_relic_names()
	var titles := PackedStringArray()
	for t in RunManager.earned_title_ids:
		var charges: int = RunManager.get_title_active_charges(t)
		titles.append(String(t) + (" (%d charges)" % charges if charges > 0 else ""))
	f["titles"] = titles
	f["slots"] = str(RunManager.active_title_slots)
	var pack := PackedStringArray()
	for c in RunManager.consumables:
		pack.append(String(c.id))
	f["pack"] = pack
	f["pet"] = String(RunManager.pet_id)
	f["standing"] = str(RunManager.realm_standing)
	f["quests"] = str(RunManager.active_quests)
	f["memory"] = str(RunManager.realm_memory)
	f["boon"] = String(RunManager.pending_combat_boon)
	f["skip"] = str(RunManager.pending_skip_node)
	f["map boon"] = String(RunManager.pending_map_boon)
	var seats := PackedStringArray()
	if RunManager.current_map != null:
		for id in RunManager.current_map.nodes:
			var n: MapNode = RunManager.current_map.nodes[id]
			if n.quest_payoff_id != &"":
				seats.append("%d:%s" % [id, n.quest_payoff_id])
		f["at"] = str(RunManager.current_map.current_node_id)
	f["payoff seats"] = seats
	f["events seen"] = PackedStringArray(RunManager.events_seen)
	f["event count"] = str(RunManager.ordinary_event_count)
	f["run active"] = str(RunManager.run_active)
	if pending:
		f["pending event"] = String(RunManager.pending_special_event)
		f["pending event fight"] = str(RunManager.pending_event_combat)
		var enemies := PackedStringArray()
		for e in RunManager.pending_enemies:
			enemies.append(_enemy_words(e))
		f["pending enemies"] = enemies
		f["pending gold"] = str(RunManager.pending_gold_reward)
		f["pending relic"] = "%s, boss %s" % [RunManager.pending_relic_reward, RunManager.pending_relic_is_boss]
		f["held page"] = "%s %d parts" % [RunManager.event_story.get("resume", ""),
			RunManager.event_story.get("parts", []).size()]
	return f


func _diff_lines(before: Dictionary, after: Dictionary, tag: String) -> Array[String]:
	var out: Array[String] = []
	for key in after:
		var a = before.get(key, PackedStringArray() if after[key] is PackedStringArray else "")
		var b = after[key]
		if a == b:
			continue
		if b is PackedStringArray:
			var counts := {}
			for name in a:
				counts[name] = counts.get(name, 0) - 1
			for name in b:
				counts[name] = counts.get(name, 0) + 1
			for name in counts:
				if counts[name] != 0:
					out.append("%s %s: %s%s x%d" % [tag, key, "+" if counts[name] > 0 else "-", name, absi(counts[name])])
		else:
			out.append("%s %s: %s -> %s" % [tag, key, str(a).c_escape(), str(b).c_escape()])
	return out


func _state_words() -> String:
	return "hp %d/%d gold %d passion %d deck %d relics %s pack %s" % [RunManager.current_hp, RunManager.max_hp,
		RunManager.gold, RunManager.passion.current_value, RunManager.current_deck.size(),
		str(RunManager.get_owned_relic_names()), str(RunManager.consumables.map(func(c): return c.id))]


func _streams() -> String:
	return "deck %d enemy %d event %d loot %d map %d" % [RngManager.deck_rng.state, RngManager.enemy_rng.state,
		RngManager.event_rng.state, RngManager.loot_rng.state, RngManager.map_rng.state]


# --- WAITING ---

## While held, the fades a screen asks for do not run, so a choice that starts a fight changes no
## scene. Letting go drops the fades that were asked for meanwhile.
func _hold(on: bool) -> void:
	if on:
		SceneTransition.process_mode = Node.PROCESS_MODE_DISABLED
		return
	for tween in get_tree().get_processed_tweens():
		tween.kill()
	SceneTransition.process_mode = Node.PROCESS_MODE_INHERIT


func _find_button(root: Node, text: String) -> Button:
	for button in root.find_children("*", "Button", true, false):
		if button.text == text and not button.is_queued_for_deletion():
			return button
	return null


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## Waits for the tree's current scene to stop being `old`, and for the new one to be up.
func _next_scene(old) -> Node:
	var deadline := Time.get_ticks_msec() + PATIENCE_MS
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		var current := get_tree().current_scene
		if current != null and current != old and is_instance_valid(current) and current.is_node_ready():
			await _frames(2)
			return current
	push_error("seed_catalogue: the scene never changed")
	get_tree().quit(99)
	return old


## Waits for a map screen to have its nodes, and its reveal flourish to finish, since it refuses
## clicks while one plays.
func _map_ready(scene: Node) -> void:
	var deadline := Time.get_ticks_msec() + PATIENCE_MS
	while Time.get_ticks_msec() < deadline:
		if not scene.node_buttons.is_empty() and not scene._pledge_anim_active:
			return
		await get_tree().process_frame
	push_error("seed_catalogue: the map never settled")
