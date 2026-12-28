extends Node
## What a few fixed seeds generate, printed as text, so two commits can be compared line by line and
## a change that was meant to move nothing is shown to have moved nothing.
## Run: godot --headless --path . res://tools/seed_catalogue.tscn --quit-after 400000 > out.txt
## (not --quiet, which silences the prints). Compare two runs with git diff --no-index a.txt b.txt.
## Arguments after `--`: --seeds=N (the first N seeds; a prefix of a longer run), --walk-only,
## --events-only. About a minute for the full run.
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

const MAP := "res://scenes/map/map_scene.tscn"
const COMBAT := "res://scenes/combat/combat_scene.tscn"
const EVENT := "res://scenes/event/event_scene.tscn"
const SHOP := "res://scenes/shop/shop_scene.tscn"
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


func _ready() -> void:
	AudioManager.enabled = false
	Engine.time_scale = TIME_SCALE
	Engine.max_fps = MAX_FPS
	var seeds := SEEDS
	var walk := true
	var events := true
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="):
			seeds = int(arg.substr(8))
		elif arg == "--walk-only":
			events = false
		elif arg == "--events-only":
			walk = false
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
