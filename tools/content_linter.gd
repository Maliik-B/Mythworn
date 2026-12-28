extends Node
## Content linter: walks every registry and every cross-reference and fails loudly.
## Run: godot --headless --path . res://tools/content_linter.tscn --quit-after 600
##
## It runs beside roster_test at the close of every part. It is two steps. GATHER reads the
## registries (and the source text, for references that only exist as literals) into one plain
## "world" dictionary. The RULES are pure functions of that world, each returning the findings it
## sees. Because a rule never touches the engine, the SELF-TEST can hand each one a copy of the
## world with one seeded bug and demand that it notices: a class of bug the linter has found gets
## a test here, and a rule that goes quiet is itself a failure.
##
## Exit code is the number of findings plus self-test failures, so a clean run is 0.

const SCAN_DIRS: Array[String] = ["res://scripts", "res://scenes"]
## Files whose literals are the definition of an id, not a use of it.
const DEFINITION_FILES: Array[String] = [
	"res://scripts/core/relic_pool.gd", "res://scripts/core/consumable_pool.gd",
	"res://scripts/core/pet_pool.gd", "res://scripts/core/title_pool.gd",
]
const EVENT_RESOLVER := "res://scripts/core/event_resolver.gd"
const SPECIAL_EVENTS := "res://scripts/core/special_events.gd"
const EVENT_POOL := "res://scripts/core/event_pool.gd"
const COMBAT_ENGINE := "res://scripts/core/combat_engine.gd"
const RNG_MANAGER := "res://scripts/autoloads/rng_manager.gd"
const COMBAT_SCENE := "res://scenes/combat/combat_scene.gd"
const DocFacts := preload("res://tools/doc_facts.gd")
const ENEMY_POOL := "res://scripts/core/enemy_pool.gd"
const MAP_SEEDS := 60
## What the gather must have found, so a gather that found nothing (a renamed function, a moved
## file) fails loudly instead of passing every rule over empty lists. Each list the rules read:
## its plain name, and one or two ids that exist in the game today. An anchor that is renamed or
## removed on purpose is changed here in the same commit.
const ANCHORS := {
	"titles": ["titles", ["king_of_camelot", "peoples_champion"]],
	"events": ["events (the pool, the special builders and the record sites)",
		["special:sword_in_stone", "special:reliquary_struck"]],
	"special_ids": ["special event ids in SpecialEvents.build", ["sword_in_stone", "master_of_game"]],
	"special_refs": ["special event references written as literals", ["reliquary_struck", "room_that_isnt"]],
	"wake_options": ["dormant relics at the record sites", ["A Plain Shield"]],
	"pool_event_funcs": ["event builders in the event pool", ["_scriptorium", "_the_tourney"]],
	"pool_event_appended": ["events appended to the pool", ["_scriptorium", "_reliquary"]],
	"pool_event_scene_calls": ["event builders the special events call", ["_reliquary"]],
	"combat_keys_known": ["event fight keys in EventResolver", ["sword_guardian", "barrow_warden"]],
	"fight_follow_up_keys": ["event fights with a follow-up beat", ["sword_guardian", "barrow_warden"]],
	"boons_known": ["combat boons the engine applies", ["wandering_vigor"]],
	"relics": ["relics", ["Excalibur", "The Oath-Ring"]],
	"consumables": ["consumables", ["traveller_salve", "poisoned_chalice"]],
	"consumable_arms": ["consumable arms in get_consumable", ["traveller_salve", "poisoned_chalice"]],
	"consumable_literals": ["consumables named in code", ["traveller_salve", "writ"]],
	"shop_consumables": ["consumables a shop may stock", ["traveller_salve"]],
	"pets": ["pets", ["hound", "ferret"]],
	"card_names": ["cards in the pools", ["Tidal Strike", "Inner Fire"]],
	"memory_ids": ["memory cards", ["house_that_was"]],
	"memory_arms": ["memory card arms in get_memory_card", ["house_that_was"]],
	"curse_arms": ["curse arms in get_curse_card", ["clinging_grief"]],
	"card_build_arms": ["card arms in build_card", ["inner_fire"]],
	"add_effects": ["add-a-card effects on cards and enemy moves", ["card:Inner Fire"]],
	"quests_completed": ["quests completed in code", ["raiders", "campfire"]],
	"quests_armed_literal": ["quests armed in code", ["campfire"]],
	"title_awards_literal": ["titles awarded in code", ["peoples_champion"]],
	"enemy_names": ["enemies linted", ["Sir Caedmon", "The Beast at the Stone"]],
	"compose_arms": ["encounter arms in _compose", ["knight_solo"]],
	"elite_keys": ["elite keys the tables name", ["prophet", "prelate"]],
	"elite_arms": ["elite arms in _elite", ["prophet", "prelate"]],
	"boss_keys": ["boss keys the tables name", ["caedmon"]],
	"boss_arms": ["boss arms in _boss", ["caedmon"]],
	"node_looks": ["map node looks", ["Combat"]],
	"strings": ["authored strings", []],
	"engine_names_found": ["content the combat engine names", ["Excalibur", "The Oath-Ring"]],
}

## Findings the linter reports and records here. Key = "<rule>: <finding>", value = why it
## stands. The two memory cards are authored but their sources, boss
## fights and a shop relic, are not built (memory-cards design: never the normal reward pool).
const KNOWN := {
	"memory cards have a source and card ids resolve: memory card 'everything_i_carried_out' is granted by no event choice":
		"authored, source not built yet",
	"memory cards have a source and card ids resolve: memory card 'name_i_gave_myself' is granted by no event choice":
		"authored, source not built yet",
}

## The content the combat engine names, each with what it does for it. A relic, item, power or
## event boon whose effect does not fit the generic triggers is a field and a branch in the engine
## (and again in the planner's copy), which is kept readable and small by making each one a choice
## somebody wrote down here: the rule fails on a name the engine holds that is not listed, and on
## a listed name the engine no longer holds. A name is "held" when it stands as a string literal, or
## inside an identifier (a field, a function, an enum member), in the engine's code with its
## comments left out. A name that is only a coincidence is listed with that said.
## Each entry is the name as a registry holds it, then [marker, what the engine does for it]. The marker
## is what proves the engine still holds it: the name itself when it stands as a string, or a piece of
## the identifier that carries it.
## What the scan cannot see, so whoever writes such a branch adds its line by hand: a card, enemy,
## event, realm or boon named by an identifier alone; a relic, item, power, companion or title whose
## name comes to fewer than six letters ("loaf", "writ"); and content whose field or effect type is
## called something else (A Champion's Favour, held as `_favour_ward`). The titles the engine serves
## through a general effect type (a mend, a flat bonus to a hit) are not content it names: The
## Unfading is here because its field carries its name.
const ENGINE_NAMES := {
	"Excalibur": ["has_excalibur", "relic: in Sword mode its card joins the draw pile for the fight, and holding it arms Camelot's own scoring (has_excalibur, ExcaliburMode, build_excalibur_card)"],
	"Blooded Edge": ["Blooded Edge", "relic: its value is added to the first hit of the fight"],
	"Momentum": ["Momentum", "relic: each hit this turn adds its value to the next, and the ramp resets each turn"],
	"The Thurible": ["The Thurible", "relic: swings Passion toward the pole chosen on the map at each turn start (ThuribleMode)"],
	"The Green Girdle": ["The Green Girdle", "relic: a felled player stands again once a fight, at the HP the relic holds"],
	"Excalibur's Scabbard": ["Excalibur's Scabbard", "relic: takes its second value off every blow an enemy lands on the player, never off a cost the player pays"],
	"The Oath-Ring": ["The Oath-Ring", "relic: the first Block of a fight cannot be stripped"],
	"blade_oil": ["_blade_oil_pending", "pack item: its value is added to the next hit (the string is a key of snapshot)"],
	"champions_favour": ["_favour_ward", "pack item: arms a ward that turns the next blow (found by no scan, listed by hand)"],
	"wandering_vigor": ["wandering_vigor", "event boon: opens the next fight with 2 Strength"],
	"camelot": ["camelot", "realm id: Camelot's own scoring is armed only in that realm (_arm_be_the_king)"],
	"whiplash": ["_on_passion_tier_changed_whiplash", "power: draws cards when Passion crosses a tier, on its own handler"],
	"detachment": ["Powers.DETACHMENT", "power: cools Passion and adds Strength each turn, in _process_powers"],
	"conviction": ["Powers.CONVICTION", "power: adds energy each turn at a committed pole, in _process_powers"],
	"grounded": ["Powers.GROUNDED", "power: adds Block each turn while Hollow, in _process_powers"],
	"The Unfading": ["_unfading_pending", "title: its effect type is read into a field named for it, an echo of the first card"],
}

var _findings: Array[String] = []
var _self_fails := 0


func _ready() -> void:
	AudioManager.enabled = false
	print("\n== Content linter ==")
	_setup_run_state()
	var world := _gather()
	print("-- gather: what was found --")
	for line in _gather_summary(world):
		print("  " + line)
	var results := _run_rules(world)
	for rule in results:
		var found: Array = results[rule]
		print("  %s %s%s" % ["FAIL" if not found.is_empty() else "PASS", rule,
			"" if found.is_empty() else " (%d)" % found.size()])
		for f in found:
			print("      - %s" % f)
			_findings.append("%s: %s" % [rule, f])
	print("-- self-test: each rule must see its seeded bug --")
	_self_test(world)
	# Known findings: real, recorded in KNOWN, and not the linter's to fix. They print, they do
	# not fail the run, and one that stops occurring fails it as stale so the list cannot rot.
	var live: Array[String] = []
	var known_seen := {}
	for f in _findings:
		if KNOWN.has(f):
			known_seen[f] = true
			print("  KNOWN %s\n        (%s)" % [f, KNOWN[f]])
		else:
			live.append(f)
	var stale := 0
	for k in KNOWN:
		if not known_seen.has(k):
			print("  FAIL stale known finding, it no longer occurs: %s" % k)
			stale += 1
	var total := live.size() + stale + _self_fails
	print("== %s ==\n" % ("LINT CLEAN (%d known)" % known_seen.size() if total == 0 \
		else "%d FINDING(S)" % total))
	get_tree().quit(mini(total, 125))


func _setup_run_state() -> void:
	var ch := CharacterData.new()
	ch.character_name = "Lint"
	ch.max_health = 80
	ch.passion_volatility = 1.0
	ch.passion_thresholds.assign([50, 18, -18, -50])
	ch.primary_personality = "Water"
	ch.secondary_personality = "Physical"
	RunManager.current_character = ch
	RunManager.current_act = 1
	RunManager.passion = PassionState.new()
	RunManager.passion.current_value = 0
	RunManager.relics.clear()


# ============================================================
# GATHER
# ============================================================

func _gather() -> Dictionary:
	var w := {}
	var texts := _read_sources()
	w["texts"] = texts

	# --- titles ---
	var title_ids: Array = []
	for t in TitlePool.get_all_titles():
		title_ids.append(String(t.title_id))
	w["titles"] = title_ids

	# --- events: the pool, the special builders, and the record sites with a relic carried ---
	var events: Array = []
	for e in EventPool._build_pool():
		events.append(_event_record("pool:" + e.event_name, e))
	var special_text: String = texts.get(SPECIAL_EVENTS, "")
	var special_ids := _special_event_ids(special_text)
	w["special_ids"] = special_ids
	for id in special_ids:
		var ev: EventData = SpecialEvents.build(StringName(id))
		events.append(_event_record("special:" + id, ev))
	# Record sites build one waking option per dormant relic CARRIED, so carry each in turn.
	var wake_options: Dictionary = {}  # dormant name -> [site names that offered a wake option]
	for name in RelicPool.dormant_names():
		RunManager.relics.clear()
		var dormant := RelicPool.get_relic_by_name(name)
		RunManager.relics.append(dormant)
		var sites: Array = []
		# The Reliquary wakes at its close: the chapel stage, reached by the chain.
		var chapel: EventData = SpecialEvents.build(&"reliquary_struck")
		for pair in [["scriptorium", EventPool._scriptorium()], ["tourney", EventPool._the_tourney()],
				["reliquary", chapel]]:
			for c in pair[1].choices:
				if String(c.wakes_relic) == name:
					sites.append(pair[0])
		wake_options[name] = sites
		var woke := RunManager.wake_relic_by_name(name)
		wake_options[name + "|woke"] = woke.relic_name if woke else ""
	RunManager.relics.clear()
	w["events"] = events
	w["wake_options"] = wake_options
	w["pool_event_funcs"] = _regex_all(texts.get(EVENT_POOL, ""),
		"static func (_\\w+)\\(\\) -> EventData", 1)
	w["pool_event_appended"] = _regex_all(texts.get(EVENT_POOL, ""), "pool\\.append\\((_\\w+)\\(\\)\\)", 1)
	var resolver_text: String = texts.get(EVENT_RESOLVER, "")
	w["pool_event_scene_calls"] = _regex_all(special_text, "EventPool\\.(_\\w+)\\(", 1)

	# --- references to special event ids written as literals ---
	var refs: Array = []  # [kind, id, where]
	for path in texts:
		var t: String = texts[path]
		for kind in ["pending_special_event = ", "next_event_id = ", "scripted_event_id = ",
				"MASTER_OF_GAME_ID := "]:
			for id in _regex_all(t, kind.replace("(", "\\(") + "&\"(\\w+)\"", 1):
				refs.append([kind.strip_edges(), id, path])
		for id in _regex_all(t, "scripted_event_schedule\\[\\w+\\] = &\"(\\w+)\"", 1):
			refs.append(["scripted_event_schedule", id, path])
		if path == EVENT_RESOLVER:
			for id in _regex_all(t, "&\"\\w+\":\\s*&\"(\\w+)\"", 1):
				refs.append(["FIGHT_FOLLOW_UP", id, path])
		for id in _regex_all(t, "RECORD_SITE_IDS[^=]*= \\[([^\\]]*)\\]", 1):
			for m in _regex_all(id, "&\"(\\w+)\"", 1):
				refs.append(["RECORD_SITE_IDS", m, path])
	w["special_refs"] = refs
	# Every special id's literal uses outside the match arm that builds it.
	var uses: Dictionary = {}
	for id in special_ids:
		uses[id] = 0
	for path in texts:
		var t2: String = texts[path]
		if path == SPECIAL_EVENTS:
			t2 = _without_span(t2, "func build(")
		for id in special_ids:
			uses[id] += t2.count("&\"%s\"" % id)
	w["special_uses"] = uses

	# --- combat keys and boons ---
	w["combat_keys_known"] = _match_arms(resolver_text, "func fight_enemies(")
	w["boons_known"] = _match_arms(texts.get("res://scripts/core/combat_engine.gd", ""),
		"func _apply_pending_combat_boon(")

	# --- relics ---
	var relics: Array = []
	for r in RelicPool._build_pool():
		relics.append(_relic_record(r, "reward"))
	for r in RelicPool._build_quest_pool():
		relics.append(_relic_record(r, "quest"))
	for r in RelicPool._build_bram_pool():
		relics.append(_relic_record(r, "bram"))
	for r in RelicPool._build_neve_pool():
		relics.append(_relic_record(r, "neve"))
	for r in RelicPool._build_woken_pool():
		relics.append(_relic_record(r, "woken"))
	w["relics"] = relics

	# --- consumables ---
	var cons: Dictionary = {}
	for id in ConsumablePool.all_ids():
		var c := ConsumablePool.get_consumable(id)
		if c != null:
			cons[String(id)] = {"price": c.price, "quest_id": String(c.quest_id),
				"id_matches": c.id == id, "text": [c.display_name, c.description, c.flavor]}
		else:
			cons[String(id)] = {"missing": true}
	w["consumables"] = cons
	w["consumable_arms"] = _match_arms(texts.get("res://scripts/core/consumable_pool.gd", ""),
		"static func get_consumable(")
	w["consumable_literals"] = _consumable_literals(texts)
	var shop_ids: Array = []
	for realm in [&"camelot", &"yggdrasil", &"journey_to_the_west"]:
		for id in ConsumablePool.shop_candidates(realm):
			if not shop_ids.has(String(id)):
				shop_ids.append(String(id))
	w["shop_consumables"] = shop_ids

	# --- pets ---
	var pets: Dictionary = {}
	for id in PetPool.all_ids():
		var p := PetPool.get_pet(id)
		var deck := PetPool.build_cards(id)
		var all_trick := true
		for c in deck:
			if not c.trick:
				all_trick = false
		pets[String(id)] = {"found": p != null, "deck": deck.size(), "all_trick": all_trick}
	w["pets"] = pets

	# --- cards ---
	var pools: Dictionary = {
		"generic": CardPool._build_generic_pool(),
		"emo_primary": CardPool.build_emo_primary_pool(),
		"emo_secondary": CardPool.build_emo_secondary_pool(),
		"memory": CardPool.build_memory_cards(),
		"hound": CardPool.build_hound_cards(),
		"hawk": CardPool.build_hawk_cards(),
		"ferret": CardPool.build_ferret_cards(),
	}
	var card_names: Dictionary = {}
	for pool_name in pools:
		var names: Array = []
		for c in pools[pool_name]:
			names.append(c.card_name)
		card_names[pool_name] = names
	w["card_names"] = card_names
	var memory_ids: Array = []
	for id in [&"house_that_was", &"everything_i_carried_out", &"name_i_gave_myself"]:
		memory_ids.append(String(id))
	w["memory_ids"] = memory_ids
	w["memory_arms"] = _match_arms(texts.get("res://scripts/core/card_pool.gd", ""),
		"static func get_memory_card(")
	w["curse_arms"] = _match_arms(texts.get("res://scripts/core/card_pool.gd", ""),
		"static func get_curse_card(")
	w["card_build_arms"] = _match_arms(texts.get("res://scripts/core/card_pool.gd", ""),
		"static func build_card(")
	# Every AddCardEffect on every card and every enemy move must name a card that exists.
	var add_effects: Array = []
	for pool_name in pools:
		for c in pools[pool_name]:
			for e in c.get_active_effects():
				if e is AddCardEffect:
					add_effects.append(_add_effect_record("card:" + c.card_name, e))
	var pool_text: String = texts.get(ENEMY_POOL, "")
	var fights := _all_enemies(w["combat_keys_known"], pool_text)
	for en in fights["enemies"]:
		var moves: Array = en.moves.duplicate()
		for ms in en.phase_movesets:
			moves.append_array(ms)
		for m in moves:
			for e in m.effects:
				if e is AddCardEffect:
					add_effects.append(_add_effect_record("enemy:%s/%s" % [en.enemy_name, m.move_name], e))
	w["add_effects"] = add_effects
	var linted_names: Array = []
	for en in fights["enemies"]:
		linted_names.append(en.enemy_name)
	w["enemy_names"] = linted_names
	var camelot_names: Array = []
	var multi_bar := 0
	for en in fights["camelot"]:
		camelot_names.append(en.enemy_name)
		if en.phase_hps.size() > 1:
			multi_bar += 1
	w["camelot_enemy_names"] = camelot_names
	w["camelot_multi_bar"] = multi_bar
	w["enemy_names_defined"] = _regex_all(pool_text, "_enemy\\(\"([^\"]+)\"", 1)
	w["encounter_keys"] = fights["encounter_keys"]
	w["compose_arms"] = _match_arms(pool_text, "static func _compose(", "")
	w["elite_keys"] = fights["elite_keys"]
	w["elite_arms"] = _match_arms(pool_text, "static func _elite(", "")
	w["boss_keys"] = fights["boss_keys"]
	w["boss_arms"] = _match_arms(pool_text, "static func _boss(", "")
	w["event_fights_unbuilt"] = fights["unbuilt"]
	var follow_up_keys: Array = []
	for key in EventResolver.FIGHT_FOLLOW_UP:
		follow_up_keys.append(String(key))
	w["fight_follow_up_keys"] = follow_up_keys

	# --- quests ---
	w["quests_completed"] = _regex_all_texts(texts, "complete_quest\\(&\"(\\w+)\"\\)")
	w["quests_armed_literal"] = _regex_all_texts(texts, "arm_quest\\(&\"(\\w+)\"\\)")
	w["title_awards_literal"] = _regex_all_texts(texts, "award_title\\(&\"(\\w+)\"\\)")

	# --- maps ---
	w["maps"] = _map_survey()
	w["node_looks"] = _node_looks(w["maps"])

	# --- authored text (em dashes) ---
	w["strings"] = _authored_strings(events, relics, cons, pets)

	# --- the content the combat engine names, read from its source with the comments left out ---
	var engine := _strip_source(texts.get(COMBAT_ENGINE, ""))
	w["engine_code"] = engine["code"]
	w["engine_names_found"] = _engine_names_found(engine, _content_names(w))
	w["engine_names_listed"] = ENGINE_NAMES.duplicate(true)

	# --- the figures the README and the architecture notes state, and what they are held to ---
	w["doc_facts"] = _doc_facts_world(w)

	# --- what the registries themselves hold, read apart from the loops above, for the gather proof ---
	w["registry_sizes"] = {
		"pool events": EventPool._build_pool().size(),
		"titles": TitlePool.get_all_titles().size(),
		"consumables": ConsumablePool.all_ids().size(),
		"pets": PetPool.all_ids().size(),
		"relics": RelicPool._build_pool().size() + RelicPool._build_quest_pool().size() \
			+ RelicPool._build_bram_pool().size() + RelicPool._build_neve_pool().size() \
			+ RelicPool._build_woken_pool().size(),
	}
	return w


func _read_sources() -> Dictionary:
	var out := {}
	for dir in SCAN_DIRS:
		_read_dir(dir, out)
	return out


func _read_dir(dir: String, out: Dictionary) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out[dir + "/" + f] = FileAccess.get_file_as_string(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		_read_dir(dir + "/" + d, out)


static func _regex_all(text: String, pattern: String, group: int) -> Array:
	var re := RegEx.new()
	re.compile(pattern)
	var out: Array = []
	for m in re.search_all(text):
		out.append(m.get_string(group))
	return out


func _regex_all_texts(texts: Dictionary, pattern: String) -> Array:
	var out: Array = []
	for path in texts:
		for id in _regex_all(texts[path], pattern, 1):
			if not out.has(id):
				out.append(id)
	return out


## Where the function whose text begins before `from` ends: the next line that starts at column 0
## with `func`, `static func` or an annotation (a blank line or a comment above it does not
## matter), or the end of the source. How a body is indented never ends it.
static func _func_end(source: String, from: int) -> int:
	var re := RegEx.new()
	re.compile("(?m)^(?:static[ \\t]+func|func|@)")
	var m := re.search(source, from)
	return m.get_start() if m != null else source.length()


## The text of source with the span from `start` to the next top-level func removed.
func _without_span(source: String, start: String) -> String:
	var i := source.find(start)
	if i < 0:
		return source
	var j := _func_end(source, i + start.length())
	return source.substr(0, i) + source.substr(j)


## The ids on the arms of the first match statement in the named function: `&"x":` lines (or
## `"x":` lines for a match on a String, with `prefix` empty), indented with tabs or spaces.
static func _match_arms(source: String, func_start: String, prefix := "&") -> Array:
	var i := source.find(func_start)
	if i < 0:
		return []
	var body := source.substr(i, _func_end(source, i + func_start.length()) - i)
	var out: Array = []
	for id in _regex_all(body, "(?m)^[ \\t]+" + prefix + "\"(\\w+)\":", 1):
		out.append(id)
	return out


func _special_event_ids(special_text: String) -> Array:
	return _match_arms(special_text, "func build(")


func _consumable_literals(texts: Dictionary) -> Array:
	var out: Array = []
	for path in texts:
		if path in DEFINITION_FILES:
			continue
		for id in _regex_all(texts[path], "get_consumable\\(&\"(\\w+)\"\\)", 1):
			out.append(id)
		for id in _regex_all(texts[path], "(?:grants|requires|spends)_consumable = &\"(\\w+)\"", 1):
			out.append(id)
	return out


func _event_record(source: String, e: EventData) -> Dictionary:
	var choices: Array = []
	for c in e.choices:
		choices.append({
			"text": c.text, "result": c.result_text,
			"title": String(c.awarded_title_id), "relic": String(c.granted_relic_id),
			"card": String(c.granted_card_id), "curse": String(c.grants_curse),
			"cons_grant": String(c.grants_consumable), "cons_need": String(c.requires_consumable),
			"cons_spend": String(c.spends_consumable), "pet": String(c.grants_pet),
			"next": String(c.next_event_id), "quest": String(c.arms_quest),
			"combat": String(c.starts_combat), "boon": String(c.grants_combat_boon),
			"wakes": String(c.wakes_relic), "needs_relic": String(c.requires_relic),
			"favor": String(c.requires_favor), "school": String(c.card_reward_school),
			"liaison": String(c.grants_liaison_relic),
			"win": c.gamble_win_text, "lose": c.gamble_lose_text,
		})
	return {"source": source, "name": e.event_name, "description": e.description, "choices": choices}


func _relic_record(r: RelicData, pool: String) -> Dictionary:
	return {"name": r.relic_name, "pool": pool, "wakes_into": String(r.wakes_into),
		"woken_from": String(r.woken_from), "text": [r.description, r.wake_line]}


func _add_effect_record(where: String, e: AddCardEffect) -> Dictionary:
	var resolves := false
	if e.card_id != &"":
		resolves = CardPool.build_card(e.card_id) != null
	else:
		resolves = e.card_to_add != null
	return {"where": where, "resolves": resolves}


## Every enemy the game can field, each once by name: every encounter the tables name (the
## openers and regular rows, the elites, the bosses), every composition `_compose` holds an arm for
## (so a fight built and not yet seated is met too), and every fight an event can start, given as
## EventResolver's fight keys. Nothing is drawn, so no random stream moves. Returns
## "enemies", "camelot" (the ones of those that Camelot's route table and its event fights field,
## leaving out Yggdrasil's table, its event fights and the compositions held for its edge),
## "encounter_keys" (the table's regular keys) and "unbuilt" (event fight keys this function builds no
## enemies for).
func _all_enemies(event_fight_keys: Array, pool_text: String) -> Dictionary:
	var keys := EnemyPool.table_keys()
	var groups: Array = []
	# The groups Camelot fields: what its own route's table names, and the event fights whose follow-up
	# beat is not one of Yggdrasil's (those carry the realm's name in their id).
	var camelot_row := EnemyPool.table_for(&"camelot", RealmRoutes.BASE)
	var camelot_combat: Array = [camelot_row.get("opener", "")]
	for entry in camelot_row.get("combat", []):
		camelot_combat.append(entry[0])
	var fielded: Array = []
	for key in keys["combat"]:
		groups.append(EnemyPool._compose(key, 1.0))
		if camelot_combat.has(key):
			fielded.append(groups.size() - 1)
	for key in keys["elites"]:
		groups.append([EnemyPool._elite(key, 1.0)])
		if camelot_row.get("elites", []).has(key):
			fielded.append(groups.size() - 1)
	for key in keys["bosses"]:
		groups.append(EnemyPool._boss(key, 1.0))
		if camelot_row.get("boss", "") == key:
			fielded.append(groups.size() - 1)
	for key in _match_arms(pool_text, "static func _compose(", ""):
		if not keys["combat"].has(key):
			groups.append(EnemyPool._compose(key, 1.0))
	var unbuilt: Array = []
	for key in event_fight_keys:
		var fight := event_fight(key)
		if fight.is_empty():
			unbuilt.append(key)
		groups.append(fight)
		if not String(EventResolver.FIGHT_FOLLOW_UP.get(StringName(key), "")).begins_with("ygg_"):
			fielded.append(groups.size() - 1)
	var enemies: Array = []
	var camelot: Array = []
	var seen := {}
	for g in groups.size():
		for en in groups[g]:
			if not seen.has(en.enemy_name):
				seen[en.enemy_name] = true
				enemies.append(en)
			if fielded.has(g) and not camelot.has(en):
				var known := false
				for c in camelot:
					known = known or c.enemy_name == en.enemy_name
				if not known:
					camelot.append(en)
	return {"enemies": enemies, "camelot": camelot, "encounter_keys": keys["combat"], "elite_keys": keys["elites"],
		"boss_keys": keys["bosses"], "unbuilt": unbuilt}


## The enemies an event fight key starts, as the combat is handed them (the act is the run's, 1 for
## the linter, and the poisoned band's dose is the one a chalice carries). Empty for a key the
## fights do not know. Static, so the gamebreak hunt meets the same fights the linter checks.
static func event_fight(key: String) -> Array:
	return EventResolver.fight_enemies(StringName(key))


## The event fight keys EventResolver.fight_enemies knows, gathered from its own text the way the
## linter gathers them, so a key added there reaches the hunt with no second list. A scan that finds
## none is an error, not an empty list: a renamed function or a moved file would otherwise hand the
## hunt nothing to meet.
static func event_fight_keys() -> Array:
	var keys := _match_arms(FileAccess.get_file_as_string(EVENT_RESOLVER), "func fight_enemies(")
	if keys.is_empty():
		push_error("The scan of %s for the arms of fight_enemies() found no event fight keys" % EVENT_RESOLVER)
	return keys


## The special event ids SpecialEvents.build builds, gathered from its own text, so an id added
## there reaches the seed catalogue with no second list. A scan that finds none is an error, not an
## empty list: a renamed function or a moved file would otherwise hand every caller nothing.
static func special_event_ids() -> Array:
	var ids := _match_arms(FileAccess.get_file_as_string(SPECIAL_EVENTS), "func build(")
	if ids.is_empty():
		push_error("The scan of %s for the arms of build() found no special event ids" % SPECIAL_EVENTS)
	return ids


## Generates act-1 Camelot maps and records where the seated nodes landed. The crossing is switched
## off in the game; the survey turns it on, so the seat is still held to its rule for when it is on.
func _map_survey() -> Dictionary:
	var survey := {"count": 0, "raider_pairs_ok": 0, "huntsman_ok": 0, "record_ok": 0, "crossing_ok": 0,
		"seated_ids": [], "doubled": 0, "bad": []}
	var switch_was: bool = MapGenerator.crossing_enabled
	MapGenerator.crossing_enabled = true
	for s in MAP_SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1000 + s
		var map := MapGenerator.generate(rng, &"camelot", 1)
		survey["count"] += 1
		var giver := -1
		var payoff := -1
		var hunt := -1
		var rec := -1
		var crossings: Array[MapNode] = []
		for id in map.nodes:
			var n: MapNode = map.nodes[id]
			if n.crossing_to != &"":
				crossings.append(n)
			if n.quest_giver_id == MapGenerator.QUEST_ID:
				giver = id
			if n.quest_payoff_id == MapGenerator.QUEST_ID:
				payoff = id
			if n.scripted_event_id != &"":
				if not survey["seated_ids"].has(String(n.scripted_event_id)):
					survey["seated_ids"].append(String(n.scripted_event_id))
				if n.scripted_event_id == MapGenerator.MASTER_OF_GAME_ID:
					hunt = id
				elif n.scripted_event_id in MapGenerator.RECORD_SITE_IDS:
					rec = id
				var roles := 0
				if n.quest_giver_id != &"": roles += 1
				if n.quest_payoff_id != &"": roles += 1
				if roles > 0:
					survey["doubled"] += 1
		if giver >= 0 and payoff >= 0 and MapGenerator._reachable_from(map, giver).has(payoff):
			survey["raider_pairs_ok"] += 1
		else:
			survey["bad"].append("seed %d: no reachable raider giver and payoff" % (1000 + s))
		if hunt >= 0 and map.nodes[hunt].floor_num >= MapGenerator.HUNTSMAN_MIN_FLOOR \
				and map.nodes[hunt].floor_num <= MapGenerator.HUNTSMAN_MAX_FLOOR:
			survey["huntsman_ok"] += 1
		else:
			survey["bad"].append("seed %d: the huntsman is not seated mid-act" % (1000 + s))
		if rec >= 0 and map.nodes[rec].floor_num >= MapGenerator.RECORD_SITE_MIN_FLOOR \
				and map.nodes[rec].floor_num <= MapGenerator.RECORD_SITE_MAX_FLOOR:
			survey["record_ok"] += 1
		else:
			survey["bad"].append("seed %d: no record site seated late" % (1000 + s))
		if crossings.size() == 1 and crossings[0].floor_num >= MapGenerator.CROSSING_MIN_FLOOR \
				and crossings[0].floor_num <= MapGenerator.CROSSING_MAX_FLOOR \
				and crossings[0].quest_giver_id == &"" and crossings[0].quest_payoff_id == &"" \
				and crossings[0].scripted_event_id == &"":
			survey["crossing_ok"] += 1
		else:
			survey["bad"].append("seed %d: not exactly one crossing, on its floors, on a free node" % (1000 + s))
	MapGenerator.crossing_enabled = switch_was
	return survey


## What the map shows for every node kind: each type, and each scripted event a map can seat. A
## scripted id with no look of its own reads as nameless here, though the map would paint it as a
## plain event, because that is the failure this catches.
func _node_looks(survey: Dictionary) -> Array:
	var out: Array = []
	for t in MapNode.NodeType.values():
		out.append(_look_record("type %s" % MapNode.NodeType.keys()[t], MapNode.TYPE_LOOKS.get(t, {})))
	var scripted: Array = [String(MapGenerator.MASTER_OF_GAME_ID)]
	for id in MapGenerator.RECORD_SITE_IDS:
		scripted.append(String(id))
	for id in survey["seated_ids"]:
		if not scripted.has(id):
			scripted.append(id)
	for id in scripted:
		out.append(_look_record("scripted %s" % id, MapNode.SCRIPTED_LOOKS.get(StringName(id), {})))
	# Each realm a crossing opens on, and the realm its way back leads home to.
	var crossing_ends: Array = RealmRoutes.CROSSING_CONFIGS.keys()
	crossing_ends.append(&"camelot")
	for id in crossing_ends:
		out.append(_look_record("crossing to %s" % id, MapNode.CROSSING_LOOKS.get(id, {})))
	out.append(_look_record("weakened elite", MapNode.WEAKENED_ELITE_LOOK))
	out.append(_look_record("quest mark", MapNode.QUEST_MARK_LOOK))
	return out


func _look_record(key: String, look: Dictionary) -> Dictionary:
	return {"key": key, "name": String(look.get("name", "")), "glyph": String(look.get("glyph", "")),
		"has_order": look.has("order"), "has_color": look.has("color"), "unnamed": look.get("unnamed", false)}


## The source with its comments gone and the body of every string taken out ("code": each string
## stands as an empty pair of quotes, so an identifier never runs into one), and the strings
## themselves ("literals", in the order they stand). A quote is read the way the engine reads it:
## an escaped quote or backslash does not end a string, a triple-quoted string runs to the next
## triple, and a hash inside a string is not a comment.
static func _strip_source(source: String) -> Dictionary:
	var bs := String.chr(92)
	var parts: Array = []
	var literals: Array = []
	var n := source.length()
	var i := 0
	var seg := 0
	while i < n:
		var ch := source[i]
		if ch == "#":
			parts.append(source.substr(seg, i - seg))
			while i < n and source[i] != "\n":
				i += 1
			seg = i
			continue
		if ch == "\"" or ch == "'":
			parts.append(source.substr(seg, i - seg))
			var triple := source.substr(i, 3) == ch.repeat(3)
			var width := 3 if triple else 1
			i += width
			var body := ""
			while i < n:
				var c := source[i]
				if c == bs and i + 1 < n:
					var nx := source[i + 1]
					body += nx if (nx == "\"" or nx == "'" or nx == bs) else c + nx
					i += 2
					continue
				if c == ch and (not triple or source.substr(i, 3) == ch.repeat(3)):
					i += width
					break
				body += c
				i += 1
			literals.append(body)
			parts.append("\"\"")
			seg = i
			continue
		i += 1
	parts.append(source.substr(seg))
	return {"code": "".join(parts), "literals": literals}


## A name as it is looked for inside an identifier: lower case, letters and digits only, with a
## leading "The" and a possessive "'s" dropped ("The Green Girdle" is "greengirdle").
static func _fold_name(name: String) -> String:
	var s := name.to_lower().replace("'s", "")
	if s.begins_with("the "):
		s = s.substr(4)
	return _fold_token(s)


static func _fold_token(token: String) -> String:
	var out := ""
	for ch in token.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
	return out


## Every name some registry holds, with the kind of thing it is: relics, titles (id and name),
## consumables, cards, companions, enemies, realms, combat boons, events and powers.
func _content_names(w: Dictionary) -> Dictionary:
	var names := {}
	var add := func(n, kind: String) -> void:
		var s := String(n)
		if s != "" and not names.has(s):
			names[s] = kind
	for r in w["relics"]:
		add.call(r["name"], "relic")
	for id in w["titles"]:
		add.call(id, "title")
	for t in TitlePool.get_all_titles():
		add.call(t.original_name, "title")
	for id in w["consumables"]:
		add.call(id, "consumable")
	for pool_name in w["card_names"]:
		for n in w["card_names"][pool_name]:
			add.call(n, "card")
	add.call(CardPool.build_excalibur_card().card_name, "card")
	for key in ["memory_ids", "memory_arms", "curse_arms", "card_build_arms"]:
		for id in w[key]:
			add.call(id, "card")
	for id in w["pets"]:
		add.call(id, "pet")
	for n in w["enemy_names"]:
		add.call(n, "enemy")
	for realm in RealmRegistry.get_all_realms():
		add.call(realm.realm_id, "realm")
	for id in w["boons_known"]:
		add.call(id, "combat boon")
	for e in w["events"]:
		add.call(e["name"], "event")
		for c in e["choices"]:
			add.call(c["boon"], "combat boon")
	for id in w["special_ids"]:
		add.call(id, "event")
	for p in Powers.ALL:
		add.call(String(p.id), "power")
	return names


## Which of those names the engine's code holds: as a string literal, and, for the kinds a
## code path is written for, inside an identifier (`has_excalibur`, `ThuribleMode`, `_blade_oil_pending`)
## once both are folded and the name comes to six letters or more, since a shorter one turns up inside
## words that have nothing to do with it. Each is {"kind", "literal", "idents"}. What this misses is
## said above ENGINE_NAMES.
func _engine_names_found(engine: Dictionary, names: Dictionary) -> Dictionary:
	var found := {}
	for lit in engine["literals"]:
		if names.has(lit):
			found[lit] = {"kind": names[lit], "literal": true, "idents": []}
	var forms := {}  # folded name -> the names that fold to it
	for name in names:
		if names[name] in ["relic", "consumable", "power", "pet", "title"]:
			var f := _fold_name(name)
			if f.length() >= 6:
				if not forms.has(f):
					forms[f] = []
				forms[f].append(name)
	var tokens := {}
	for tok in _regex_all(engine["code"], "[A-Za-z_][A-Za-z0-9_]*", 0):
		tokens[tok] = true
	for tok in tokens:
		var ft := _fold_token(tok)
		for f in forms:
			if not ft.contains(f):
				continue
			for name in forms[f]:
				if not found.has(name):
					found[name] = {"kind": names[name], "literal": false, "idents": []}
				if not found[name]["idents"].has(tok):
					found[name]["idents"].append(tok)
	return found


## What the README and the architecture notes state and what each figure is held to, as plain data, so
## a rule reads only this and the self-test can plant a changed number, a reworded sentence, a link
## to a missing file or a different count of scene files. Every truth is worked out here from the
## game or the tool that owns it; none is typed in.
func _doc_facts_world(w: Dictionary) -> Dictionary:
	var texts: Dictionary = w["texts"]
	var docs := DocFacts.read_docs()
	var t := {}
	# The run's random streams: those the save keeps (one for each `_state` key of RngManager), and
	# the forks of a stream the switched-off crossing derives for itself (a seed made from a hash).
	var streams: Array = []
	for key in RngManager.get_save_state():
		if String(key).ends_with("_state"):
			streams.append(String(key).trim_suffix("_state"))
	t["streams"] = streams.size()
	t["stream_names"] = streams
	t["rng_lines"] = _line_count(FileAccess.get_file_as_string(RNG_MANAGER))
	var forks := 0
	for path in texts:
		if path != RNG_MANAGER:
			forks += String(texts[path]).count(".seed = hash(str(")
	t["crossing_streams"] = forks
	# The route proof's seeds, and its configurations: the neutral one and each pledge the
	# realm-entry scene offers.
	t["route_seeds"] = int(_script_const("res://tools/realm_route_proof.gd", "SEEDS"))
	t["pledges"] = VNPool.build_camelot_entry().choices.size()
	t["route_configs"] = 1 + int(t["pledges"])
	t["rules"] = _rules().size()
	# Passion: the damage rule and the reward rule, each read off the function the game calls.
	var zone := _zone_figures()
	t["zone_lean"] = zone["lean"]
	t["zone_extreme"] = zone["extreme"]
	var split := _split_figures()
	t["split_extreme"] = split["extreme"]
	t["split_lean"] = split["lean"]
	t["split_steady"] = split["steady"]
	t["split_total"] = split["total"]
	var tier_names: Array = []
	for key in PassionState.Tier:
		tier_names.append(String(key).capitalize())
	t["tiers"] = tier_names.size()
	t["tier_names"] = tier_names
	t["energy"] = CombatEngine.MAX_ENERGY
	t["hand"] = CombatEngine.HAND_SIZE
	# The content: every card a run can hold (the deck index, the companions' decks, the sword's card),
	# every relic of every pool, the enemies Camelot fields, and the registries' own sizes.
	var cards := {}
	for n in CardPool.build_card_index(CharacterPool.build_emo_hybrid()):
		cards[n] = true
	for id in PetPool.all_ids():
		for c in PetPool.build_cards(id):
			cards[c.card_name] = true
	cards[CardPool.build_excalibur_card().card_name] = true
	t["cards"] = cards.size()
	t["relics"] = w["relics"].size()
	t["enemies"] = w["camelot_enemy_names"].size()
	t["titles"] = w["titles"].size()
	t["consumables"] = w["consumables"].size()
	t["companions"] = w["pets"].size()
	t["events"] = EventPool._build_pool().size()
	t["title_slots"] = RunManager.TITLE_SLOT_COUNT
	# Engineering: the share of the code that is the tools, the combat scene's length, the planner's
	# budget, the hunt's lines, the bars and the signals nothing listens to, the known findings.
	t["tools_share"] = float(_gd_lines("res://tools")) / float(_gd_lines("res://"))
	t["combat_scene_lines"] = _line_count(texts.get(COMBAT_SCENE, "")) if _longest_screen(texts) == COMBAT_SCENE else -1
	t["plans"] = HarnessCombat.PLAN_NODE_BUDGET
	t["verify_sets"] = _script_const("res://tools/combat_harness.gd", "VERIFY_SETS").size()
	t["hunt_hp"] = int(_script_const("res://tools/gamebreak_hunt.gd", "WALL_HP"))
	t["hunt_cards"] = int(_script_const("res://tools/gamebreak_hunt.gd", "LOOP_CARDS"))
	t["hunt_energy"] = int(_script_const("res://tools/gamebreak_hunt.gd", "ENERGY_HOARD"))
	t["multi_bar"] = w["camelot_multi_bar"]
	t["signals_unheard"] = _signals_unheard(texts)
	t["known_findings"] = KNOWN.size()
	var autoloads: Array = []
	for prop in ProjectSettings.get_property_list():
		var key := String(prop["name"])
		if key.begins_with("autoload/") \
				and String(ProjectSettings.get_setting(key)).trim_prefix("*").begins_with("res://scripts/autoloads/"):
			autoloads.append(key.trim_prefix("autoload/"))
	var listing := {}
	for dir in DocFacts.link_dirs(docs):
		listing[dir] = {"files": Array(DirAccess.get_files_at("res://" + dir)),
			"dirs": Array(DirAccess.get_directories_at("res://" + dir))}
	return {"docs": docs, "truths": t, "scene_nodes": _scene_nodes(), "autoloads": autoloads, "listing": listing}


## A constant of a script that is loaded when it is asked for, not at parse time (a tool that names
## this linter would otherwise name it back); -1 when the script has no such constant.
static func _script_const(path: String, const_name: String):
	var script: Script = load(path)
	return script.get_script_constant_map().get(const_name, -1)


## How many lines a file has: its line breaks, and one more when the last line has no break after it.
static func _line_count(text: String) -> int:
	var n := text.count("\n")
	return n + (0 if text == "" or text.ends_with("\n") else 1)


## The longest script under scenes/, since the notes call the combat screen's the largest as well as
## giving its length: when another passes it, its length is not the figure the sentence means.
static func _longest_screen(texts: Dictionary) -> String:
	var longest := ""
	var most := 0
	for path in texts:
		if String(path).begins_with("res://scenes/") and _line_count(texts[path]) > most:
			most = _line_count(texts[path])
			longest = path
	return longest


## The lines of every .gd file under a folder, folders that start with a dot left out.
static func _gd_lines(dir: String) -> int:
	var total := 0
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			total += _line_count(FileAccess.get_file_as_string(dir.path_join(f)))
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with("."):
			total += _gd_lines(dir.path_join(d))
	return total


## Each scene file under scenes/ and how many nodes it holds.
static func _scene_nodes() -> Dictionary:
	var out := {}
	_scene_nodes_in("res://scenes", out)
	return out


static func _scene_nodes_in(dir: String, out: Dictionary) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tscn"):
			var text := FileAccess.get_file_as_string(dir.path_join(f)).replace("\r\n", "\n")
			out[dir.path_join(f)] = text.count("\n[node ") + (1 if text.begins_with("[node ") else 0)
	for d in DirAccess.get_directories_at(dir):
		_scene_nodes_in(dir.path_join(d), out)


## The damage rule as the game applies it: the percent an attack gains from the self you lean into and
## loses from the other self, at a leaning tier and at an extreme, read off CombatEngine.zone_multiplier
## with Passion put at each tier. -1 for a pair that is not one number (the loss is not the gain).
func _zone_figures() -> Dictionary:
	var passion: PassionState = RunManager.passion
	var was := passion.current_value
	var seen := {"lean": [], "extreme": []}
	var primary := CardData.PersonalityType.PRIMARY
	var secondary := CardData.PersonalityType.SECONDARY
	for spec in [["lean", 30], ["lean", -30], ["extreme", 55], ["extreme", -55]]:
		passion.current_value = spec[1]
		var favoured := primary if spec[1] > 0 else secondary
		var other := secondary if spec[1] > 0 else primary
		seen[spec[0]].append(roundi((CombatEngine.zone_multiplier(favoured) - 1.0) * 100.0))
		seen[spec[0]].append(roundi((1.0 - CombatEngine.zone_multiplier(other)) * 100.0))
	passion.current_value = was
	var out := {}
	for k in seen:
		var agree := true
		for v in seen[k]:
			agree = agree and v == seen[k][0]
		out[k] = seen[k][0] if agree else -1
	return out


## The reward rule as the game applies it: how many of the offered cards come from the self the keeper
## leans into at an extreme, at a leaning tier and at Steady, and how many are offered in all, read off
## CardPool._get_tier_split for each tier. -1 where the two poles disagree or the offers differ in size.
func _split_figures() -> Dictionary:
	var by_tier := {}
	for tier in PassionState.Tier.values():
		var s: Array = CardPool._get_tier_split(tier)
		by_tier[tier] = [maxi(s[0], s[1]), s[0] + s[1] + s[2]]
	var T = PassionState.Tier
	var out := {"extreme": by_tier[T.BLAZING][0], "lean": by_tier[T.INSPIRED][0],
		"steady": by_tier[T.STEADY][0], "total": by_tier[T.STEADY][1]}
	if by_tier[T.HOLLOW][0] != out["extreme"]:
		out["extreme"] = -1
	if by_tier[T.WAVERING][0] != out["lean"]:
		out["lean"] = -1
	for tier in by_tier:
		if by_tier[tier][1] != out["total"]:
			out["total"] = -1
	return out


## The share of the declared signals that are emitted and heard by nothing: a signal is heard when a
## script under scripts/ or scenes/ names it as anything but an emit, a disconnect or a test of
## whether it is connected (a connect, alone or in a list, or an await). A name in a comment or a
## string is nobody listening.
static func _signals_unheard(texts: Dictionary) -> float:
	var events_path := "res://scripts/autoloads/events.gd"
	var declared := _regex_all(texts.get(events_path, ""), "(?m)^signal (\\w+)", 1)
	if declared.is_empty():
		return -1.0
	var emitted := {}
	var heard := {}
	var re := RegEx.new()
	re.compile("Events\\.(\\w+)(?:\\.(\\w+))?")
	for path in texts:
		if path == events_path:
			continue
		if not String(texts[path]).contains("Events."):
			continue
		for m in re.search_all(_strip_source(texts[path])["code"]):
			var sig := m.get_string(1)
			var member := m.get_string(2)
			if not declared.has(sig):
				continue
			if member == "emit":
				emitted[sig] = true
			elif member != "disconnect" and member != "is_connected":
				heard[sig] = true
	var unheard := 0
	for sig in declared:
		if emitted.has(sig) and not heard.has(sig):
			unheard += 1
	return float(unheard) / float(declared.size())


func _authored_strings(events: Array, relics: Array, cons: Dictionary, pets: Dictionary) -> Array:
	var out: Array = []  # [where, text]
	for e in events:
		out.append([e["source"] + " description", e["description"]])
		for c in e["choices"]:
			out.append([e["source"] + " choice", c["text"]])
			out.append([e["source"] + " result", c["result"]])
			out.append([e["source"] + " gamble", c["win"] + c["lose"]])
	for r in relics:
		for t in r["text"]:
			out.append(["relic " + r["name"], t])
	for id in cons:
		if cons[id].has("text"):
			for t in cons[id]["text"]:
				out.append(["consumable " + id, t])
	for t in TitlePool.get_all_titles():
		out.append(["title " + String(t.title_id), "%s %s %s %s %s %s" % [t.original_name,
			t.original_description, t.degraded_name, t.degraded_description, t.returning_name,
			t.returning_description]])
	for id in pets:
		var p := PetPool.get_pet(StringName(id))
		if p:
			out.append(["pet " + id, p.display_name + " " + p.description])
	for pool in [CardPool._build_generic_pool(), CardPool.build_emo_primary_pool(),
			CardPool.build_emo_secondary_pool(), CardPool.build_memory_cards(),
			CardPool.build_hound_cards(), CardPool.build_hawk_cards(), CardPool.build_ferret_cards()]:
		for c in pool:
			out.append(["card " + c.card_name, c.card_name + " " + c.description + " " + c.flavor_text])
	return out


# ============================================================
# RULES (pure functions of the world)
# ============================================================

## Every rule, by the name it prints under and the function that finds its findings, in the order they
## run. The count of rules the documents state is this list's size.
func _rules() -> Array:
	return [
		["titles are awarded by some code path", _rule_titles_awarded],
		["every title id an event names exists", _rule_title_ids_exist],
		["every relic id an event names exists", _rule_event_relics_exist],
		["quest-only relics have a grant", _rule_quest_relics_granted],
		["liaison relic pools are reachable", _rule_liaison_pools],
		["wakes_into and woken_from name each other", _rule_wake_links],
		["every dormant relic can be woken at every record site", _rule_wake_sites],
		["event choices name cards, curses, consumables, pets that exist", _rule_choice_ids],
		["event choices name combats, boons, quests, gates that exist", _rule_choice_keys],
		["every pool event is rollable", _rule_pool_events_rollable],
		["every special event is reachable", _rule_special_reachable],
		["special event references name a real event", _rule_special_refs_resolve],
		["seated map nodes name a real event and stay in place", _rule_map_seating],
		["every map node kind has a name, glyph and colour for the legend", _rule_node_looks],
		["consumables resolve and have a grant site", _rule_consumables],
		["quest ids have a payoff", _rule_quests],
		["pets resolve, have a deck of tricks and a grant site", _rule_pets],
		["memory cards have a source and card ids resolve", _rule_cards],
		["card names are unique across the pools that share a name space", _rule_card_names],
		["authored text has no em dash", _rule_em_dash],
		["the linter meets every enemy the pool defines and the game can field", _rule_enemies_met],
		["the content the combat engine names is on the list", _rule_engine_names],
		["the figures the README and the architecture notes state hold to the code", _rule_doc_figures],
		["the gather found the game's content", _rule_gather_proof],
	]


func _run_rules(w: Dictionary) -> Dictionary:
	var out := {}
	for rule in _rules():
		out[rule[0]] = rule[1].call(w)
	return out


## The combat engine and the list of the content it names (ENGINE_NAMES) agree: every name the
## engine holds is listed, and every listed name is still held, by the marker its entry gives (the
## name itself as a string, or a piece of an identifier).
func _rule_engine_names(w: Dictionary) -> Array:
	var out: Array = []
	var found: Dictionary = w["engine_names_found"]
	var listed: Dictionary = w["engine_names_listed"]
	for name in found:
		if not listed.has(name):
			var how := "as a string" if found[name]["literal"] else "in " + ", ".join(found[name]["idents"])
			out.append("the combat engine names the %s '%s' (%s) and the list of content it names does not hold it" % [found[name]["kind"], name, how])
	for name in listed:
		var marker: String = listed[name][0]
		var held := false
		if marker == name:
			held = found.has(name) and found[name]["literal"]
		else:
			held = String(w["engine_code"]).contains(marker)
		if not held:
			out.append("the list says the combat engine names '%s' (by '%s') and the engine no longer holds it" % [name, marker])
	return out


## The figures the README and the architecture notes state, held to the code they describe (the rows
## are in tools/doc_facts.gd, the truths are worked out in the gather), and the links, images and
## anchors of both documents.
func _rule_doc_figures(w: Dictionary) -> Array:
	var out: Array = []
	out.append_array(DocFacts.check(w["doc_facts"], DocFacts.LINTER))
	return out


func _granted_titles(w: Dictionary) -> Array:
	var got: Array = w["title_awards_literal"].duplicate()
	for e in w["events"]:
		for c in e["choices"]:
			if c["title"] != "" and not got.has(c["title"]):
				got.append(c["title"])
	return got


func _rule_titles_awarded(w: Dictionary) -> Array:
	var out: Array = []
	var got := _granted_titles(w)
	for id in w["titles"]:
		if not got.has(id):
			out.append("title '%s' is awarded by no event and no award_title call" % id)
	return out


func _rule_title_ids_exist(w: Dictionary) -> Array:
	var out: Array = []
	for id in _granted_titles(w):
		if not w["titles"].has(id):
			out.append("an event or award_title names the unknown title '%s'" % id)
	return out


func _relic_names(w: Dictionary) -> Array:
	var names: Array = []
	for r in w["relics"]:
		names.append(r["name"])
	return names


func _rule_event_relics_exist(w: Dictionary) -> Array:
	var out: Array = []
	var names := _relic_names(w)
	for e in w["events"]:
		for c in e["choices"]:
			for k in ["relic", "needs_relic", "wakes"]:
				if c[k] != "" and not names.has(c[k]):
					out.append("%s names the unknown relic '%s' (%s)" % [e["source"], c[k], k])
	return out


func _rule_quest_relics_granted(w: Dictionary) -> Array:
	var out: Array = []
	for r in w["relics"]:
		if r["pool"] != "quest":
			continue
		var found := false
		for e in w["events"]:
			for c in e["choices"]:
				if c["relic"] == r["name"]:
					found = true
		if not found:
			for path in w["texts"]:
				if path in DEFINITION_FILES:
					continue
				var t: String = w["texts"][path]
				if t.contains("\"%s\"" % r["name"]) or t.contains("&\"%s\"" % r["name"]):
					found = true
					break
		if not found:
			out.append("quest relic '%s' is granted by no event and named by no script" % r["name"])
	return out


func _rule_liaison_pools(w: Dictionary) -> Array:
	var out: Array = []
	for liaison in ["bram", "neve"]:
		var pooled := 0
		for r in w["relics"]:
			if r["pool"] == liaison:
				pooled += 1
		var granted := false
		for e in w["events"]:
			for c in e["choices"]:
				if c["liaison"] == liaison:
					granted = true
		if pooled > 0 and not granted:
			out.append("the %s relic pool has %d relics and no event grants from it" % [liaison, pooled])
		if pooled == 0 and granted:
			out.append("an event grants from the empty %s pool" % liaison)
	return out


func _rule_wake_links(w: Dictionary) -> Array:
	var out: Array = []
	var by_name := {}
	for r in w["relics"]:
		by_name[r["name"]] = r
	for r in w["relics"]:
		if r["wakes_into"] != "":
			var other = by_name.get(r["wakes_into"])
			if other == null:
				out.append("'%s' wakes into '%s', which does not exist" % [r["name"], r["wakes_into"]])
			elif other["woken_from"] != r["name"]:
				out.append("'%s' wakes into '%s', which says it came from '%s'" % [
					r["name"], r["wakes_into"], other["woken_from"]])
			elif other["pool"] != "woken":
				out.append("'%s' is the woken form of '%s' but sits in the %s pool" % [
					other["name"], r["name"], other["pool"]])
			if r["pool"] != "reward":
				out.append("dormant '%s' is not in the reward pool, so it cannot be offered" % r["name"])
		if r["woken_from"] != "":
			var dormant = by_name.get(r["woken_from"])
			if dormant == null:
				out.append("'%s' is woken from '%s', which does not exist" % [r["name"], r["woken_from"]])
			elif dormant["wakes_into"] != r["name"]:
				out.append("'%s' says it woke from '%s', which wakes into '%s'" % [
					r["name"], r["woken_from"], dormant["wakes_into"]])
	return out


func _rule_wake_sites(w: Dictionary) -> Array:
	var out: Array = []
	for name in w["wake_options"]:
		if name.ends_with("|woke"):
			continue
		var sites: Array = w["wake_options"][name]
		for site in ["scriptorium", "tourney", "reliquary"]:
			if not sites.has(site):
				out.append("carrying '%s' the %s offers no waking option" % [name, site])
		var woke: String = w["wake_options"].get(name + "|woke", "")
		if woke == "":
			out.append("RunManager.wake_relic_by_name('%s') returns nothing" % name)
	return out


func _rule_choice_ids(w: Dictionary) -> Array:
	var out: Array = []
	for e in w["events"]:
		for c in e["choices"]:
			if c["card"] != "" and not w["memory_arms"].has(c["card"]):
				out.append("%s grants the unknown memory card '%s'" % [e["source"], c["card"]])
			if c["curse"] != "" and not w["curse_arms"].has(c["curse"]):
				out.append("%s grants the unknown curse '%s'" % [e["source"], c["curse"]])
			for k in ["cons_grant", "cons_need", "cons_spend"]:
				if c[k] != "" and not w["consumables"].has(c[k]):
					out.append("%s names the unknown consumable '%s' (%s)" % [e["source"], c[k], k])
			if c["pet"] != "" and not w["pets"].has(c["pet"]):
				out.append("%s grants the unknown pet '%s'" % [e["source"], c["pet"]])
	return out


func _rule_choice_keys(w: Dictionary) -> Array:
	var out: Array = []
	for e in w["events"]:
		for c in e["choices"]:
			if c["combat"] != "" and not w["combat_keys_known"].has(c["combat"]):
				out.append("%s starts the unknown combat '%s'" % [e["source"], c["combat"]])
			if c["boon"] != "" and not w["boons_known"].has(c["boon"]):
				out.append("%s grants the combat boon '%s', which the engine does not apply" % [
					e["source"], c["boon"]])
			if c["next"] != "" and not w["special_ids"].has(c["next"]):
				out.append("%s chains to the unknown event '%s'" % [e["source"], c["next"]])
			if c["quest"] != "" and not w["quests_completed"].has(c["quest"]):
				out.append("%s arms the quest '%s', which nothing completes" % [e["source"], c["quest"]])
			if c["favor"] != "" and not (c["favor"] in ["folk", "court"]):
				out.append("%s gates on the unknown favor '%s'" % [e["source"], c["favor"]])
			if c["school"] != "" and not (c["school"] in ["primary", "secondary"]):
				out.append("%s rewards the unknown school '%s'" % [e["source"], c["school"]])
			if c["liaison"] != "" and not (c["liaison"] in ["bram", "neve"]):
				out.append("%s grants from the unknown liaison '%s'" % [e["source"], c["liaison"]])
		if e["choices"].is_empty():
			out.append("%s has no choices" % e["source"])
		for c in e["choices"]:
			if String(c["text"]).strip_edges() == "":
				out.append("%s has a choice with no text" % e["source"])
	return out


func _rule_pool_events_rollable(w: Dictionary) -> Array:
	var out: Array = []
	for f in w["pool_event_funcs"]:
		if not w["pool_event_appended"].has(f) and not w["pool_event_scene_calls"].has(f):
			out.append("%s builds an event that the pool never appends and no special event calls" % f)
	return out


func _rule_special_reachable(w: Dictionary) -> Array:
	var out: Array = []
	var seated: Array = w["maps"]["seated_ids"]
	for id in w["special_ids"]:
		if w["special_uses"].get(id, 0) <= 0 and not seated.has(id):
			out.append("special event '%s' is built but nothing routes to it" % id)
	return out


func _rule_special_refs_resolve(w: Dictionary) -> Array:
	var out: Array = []
	for ref in w["special_refs"]:
		if not w["special_ids"].has(ref[1]):
			out.append("%s names '%s' in %s, which SpecialEvents.build does not build" % [
				ref[0], ref[1], String(ref[2]).get_file()])
	return out


func _rule_map_seating(w: Dictionary) -> Array:
	var out: Array = []
	var m: Dictionary = w["maps"]
	for b in m["bad"]:
		out.append(b)
	for id in m["seated_ids"]:
		if not w["special_ids"].has(id):
			out.append("a map seats '%s', which SpecialEvents.build does not build" % id)
	if m["doubled"] > 0:
		out.append("%d seated scripted nodes also carry a quest role" % m["doubled"])
	if m["count"] == 0:
		out.append("no maps were generated")
	return out


func _rule_node_looks(w: Dictionary) -> Array:
	var out: Array = []
	var seen := {}
	for r in w["node_looks"]:
		# Only a kind that says so may go without a name (a crossing); it still needs its glyph.
		if r["name"].strip_edges() == "":
			if not r.get("unnamed", false):
				out.append("%s has no name" % r["key"])
		elif seen.has(r["name"]):
			out.append("%s shares the name '%s' with %s, and the legend would merge them" % [r["key"], r["name"], seen[r["name"]]])
		else:
			seen[r["name"]] = r["key"]
		if r["glyph"].strip_edges() == "":
			out.append("%s has no glyph" % r["key"])
		if not r["has_color"] or not r["has_order"]:
			out.append("%s has no colour or legend order" % r["key"])
	return out


func _rule_consumables(w: Dictionary) -> Array:
	var out: Array = []
	var cons: Dictionary = w["consumables"]
	for id in cons:
		if cons[id].has("missing"):
			out.append("all_ids lists '%s' but get_consumable builds nothing for it" % id)
			continue
		if not cons[id]["id_matches"]:
			out.append("get_consumable('%s') builds an item with a different id" % id)
		if not w["consumable_arms"].has(id):
			out.append("'%s' has no arm in get_consumable" % id)
		var granted: bool = w["shop_consumables"].has(id) or w["consumable_literals"].has(id)
		for e in w["events"]:
			for c in e["choices"]:
				if c["cons_grant"] == id:
					granted = true
		if not granted:
			out.append("consumable '%s' is granted by no event, sold by no shop and named by no script" % id)
	for id in w["consumable_arms"]:
		if not cons.has(id):
			out.append("get_consumable builds '%s' but all_ids does not list it" % id)
	for id in w["consumable_literals"]:
		if not cons.has(id):
			out.append("a script names the unknown consumable '%s'" % id)
	return out


func _rule_quests(w: Dictionary) -> Array:
	var out: Array = []
	var armed: Array = w["quests_armed_literal"].duplicate()
	for e in w["events"]:
		for c in e["choices"]:
			if c["quest"] != "" and not armed.has(c["quest"]):
				armed.append(c["quest"])
	for q in armed:
		if not w["quests_completed"].has(q):
			out.append("quest '%s' is armed and nothing completes it" % q)
	for id in w["consumables"]:
		var qid: String = w["consumables"][id].get("quest_id", "")
		if qid != "" and not armed.has(qid):
			out.append("consumable '%s' belongs to the quest '%s', which no event arms" % [id, qid])
		if qid != "" and not w["quests_completed"].has(qid):
			out.append("consumable '%s' belongs to the quest '%s', which nothing completes" % [id, qid])
	return out


func _rule_pets(w: Dictionary) -> Array:
	var out: Array = []
	for id in w["pets"]:
		var p: Dictionary = w["pets"][id]
		if not p["found"]:
			out.append("pet '%s' is listed but get_pet builds nothing" % id)
		if p["deck"] == 0:
			out.append("pet '%s' has an empty deck" % id)
		if not p["all_trick"]:
			out.append("pet '%s' has a card that is not a Trick" % id)
		var granted := false
		for e in w["events"]:
			for c in e["choices"]:
				if c["pet"] == id:
					granted = true
		if not granted:
			out.append("pet '%s' is granted by no event choice" % id)
	return out


func _rule_cards(w: Dictionary) -> Array:
	var out: Array = []
	for id in w["memory_ids"]:
		if not w["memory_arms"].has(id):
			out.append("memory card '%s' has no arm in get_memory_card" % id)
		var granted := false
		for e in w["events"]:
			for c in e["choices"]:
				if c["card"] == id:
					granted = true
		if not granted:
			out.append("memory card '%s' is granted by no event choice" % id)
	for a in w["memory_arms"]:
		if not w["memory_ids"].has(a):
			out.append("get_memory_card builds '%s', which build_memory_cards does not list" % a)
	for fx in w["add_effects"]:
		if not fx["resolves"]:
			out.append("%s adds a card that does not exist" % fx["where"])
	return out


func _rule_card_names(w: Dictionary) -> Array:
	var out: Array = []
	var seen := {}
	for pool_name in w["card_names"]:
		var names: Array = w["card_names"][pool_name]
		var within := {}
		for n in names:
			if within.has(n):
				out.append("'%s' appears twice in the %s pool" % [n, pool_name])
			within[n] = true
			# Pet decks are their own space; the shared one is the draftable pools plus memory.
			if pool_name in ["generic", "emo_primary", "emo_secondary", "memory"]:
				if seen.has(n) and seen[n] != pool_name:
					out.append("'%s' is in both the %s and %s pools" % [n, seen[n], pool_name])
				seen[n] = pool_name
	return out


func _rule_enemies_met(w: Dictionary) -> Array:
	var out: Array = []
	for n in w["enemy_names_defined"]:
		if not w["enemy_names"].has(n):
			out.append("the pool defines the enemy '%s' and the linter never met it" % n)
	for key in w["encounter_keys"]:
		if not w["compose_arms"].has(key):
			out.append("a table names the encounter '%s' but _compose has no arm for it, so it fields a lone knight" % key)
	for key in w["elite_keys"]:
		if not w["elite_arms"].has(key):
			out.append("a table names the elite '%s' but _elite has no arm for it, so it fields the Champion" % key)
	for key in w["boss_keys"]:
		if not w["boss_arms"].has(key):
			out.append("a table names the boss '%s' but _boss has no arm for it, so it fields no boss" % key)
	for key in w["event_fights_unbuilt"]:
		out.append("the event fights include '%s' and the linter builds no enemies for it" % key)
	for key in w["combat_keys_known"]:
		if not w["fight_follow_up_keys"].has(key):
			out.append("fight_enemies builds the event fight '%s' and FIGHT_FOLLOW_UP names no beat after it" % key)
	for key in w["fight_follow_up_keys"]:
		if not w["combat_keys_known"].has(key):
			out.append("FIGHT_FOLLOW_UP names the event fight '%s' and fight_enemies has no arm for it" % key)
	return out


## The names a gathered list holds, for the gather proof: an array's strings, a record's source,
## name, key or place, a pair's second item, a dictionary's keys, or every card name in the pools.
func _members(w: Dictionary, key: String) -> Array:
	var v = w.get(key, [])
	var out: Array = []
	if key == "card_names":
		for pool_name in v:
			out.append_array(v[pool_name])
	elif v is Dictionary:
		for k in v:
			out.append(String(k))
	elif v is Array:
		for x in v:
			if x is Dictionary:
				out.append(String(x.get("source", x.get("name", x.get("key", x.get("where", ""))))))
			elif x is Array:
				out.append(str(x[1]) if x.size() > 1 else "")
			else:
				out.append(str(x))
	return out


## The gather's own proof: every list the rules read holds something, holds its anchors, and agrees
## with the count the registry gives for it, so a gather that found nothing is a finding.
func _rule_gather_proof(w: Dictionary) -> Array:
	var out: Array = []
	for key in ANCHORS:
		var label: String = ANCHORS[key][0]
		var have := _members(w, key)
		if have.is_empty():
			out.append("the gather found no %s" % label)
			continue
		for anchor in ANCHORS[key][1]:
			if not have.has(anchor):
				out.append("the gather did not find '%s' among the %s" % [anchor, label])
	for pool_name in w["card_names"]:
		if w["card_names"][pool_name].is_empty():
			out.append("the gather found no cards in the %s pool" % pool_name)
	var sizes: Dictionary = w["registry_sizes"]
	var pool_events := 0
	var special_events := 0
	for e in w["events"]:
		if String(e["source"]).begins_with("pool:"):
			pool_events += 1
		elif String(e["source"]).begins_with("special:"):
			special_events += 1
	var counts: Array = [
		["pool events", pool_events, sizes["pool events"]],
		["event builders appended to the pool", w["pool_event_appended"].size(), sizes["pool events"]],
		["special events built, one for each id in SpecialEvents.build", special_events, w["special_ids"].size()],
		["titles", w["titles"].size(), sizes["titles"]],
		["consumables", w["consumables"].size(), sizes["consumables"]],
		["consumable arms in get_consumable", w["consumable_arms"].size(), sizes["consumables"]],
		["pets", w["pets"].size(), sizes["pets"]],
		["relics", w["relics"].size(), sizes["relics"]],
		["maps generated", w["maps"].get("count", 0), MAP_SEEDS],
	]
	for c in counts:
		if c[1] != c[2]:
			out.append("the gather found %d %s, and the game has %d" % [c[1], c[0], c[2]])
	if not w["maps"].get("seated_ids", []).has("master_of_game"):
		out.append("the map survey seated no huntsman, 'master_of_game'")
	return out


## One line for each list the gather found, with its count, for the log.
func _gather_summary(w: Dictionary) -> Array:
	var out: Array = []
	for key in ANCHORS:
		out.append("%s: %d" % [ANCHORS[key][0], _members(w, key).size()])
	out.append("maps generated: %d (the survey's seated nodes: %d kinds)" % [
		w["maps"].get("count", 0), w["maps"].get("seated_ids", []).size()])
	out.append("registry sizes: %s" % str(w["registry_sizes"]))
	out.append("figures in the README and the architecture notes that no row holds: %d (information; %d others are listed as not worth holding)" % [
		DocFacts.untracked_digits(w["doc_facts"]).size(), DocFacts.NOT_HELD.size()])
	return out


func _rule_em_dash(w: Dictionary) -> Array:
	var out: Array = []
	for pair in w["strings"]:
		if String(pair[1]).contains(String.chr(0x2014)):
			out.append("%s carries an em dash" % pair[0])
	return out


# ============================================================
# SELF-TEST: one seeded bug per rule
# ============================================================

func _self_test(w: Dictionary) -> void:
	var baseline := _run_rules(w)
	var cases: Array = [
		["titles are awarded by some code path", func(x):
			x["titles"].append("never_awarded")],
		["every title id an event names exists", func(x):
			x["title_awards_literal"].append("no_such_title")],
		["every relic id an event names exists", func(x):
			x["events"].append({"source": "seed", "name": "s", "description": "", "choices": [
				_blank_choice({"relic": "No Such Relic"})]})],
		["quest-only relics have a grant", func(x):
			x["relics"].append({"name": "Zzz Unmentioned Relic", "pool": "quest",
				"wakes_into": "", "woken_from": "", "text": []})],
		["liaison relic pools are reachable", func(x):
			for e in x["events"]:
				for c in e["choices"]:
					if c["liaison"] == "bram":
						c["liaison"] = ""],
		["wakes_into and woken_from name each other", func(x):
			for r in x["relics"]:
				if r["woken_from"] != "":
					r["woken_from"] = "Somebody Else"
					break],
		["every dormant relic can be woken at every record site", func(x):
			for k in x["wake_options"]:
				if not k.ends_with("|woke"):
					x["wake_options"][k] = []
					break],
		["event choices name cards, curses, consumables, pets that exist", func(x):
			x["events"].append({"source": "seed", "name": "s", "description": "", "choices": [
				_blank_choice({"pet": "unicorn"})]})],
		["event choices name combats, boons, quests, gates that exist", func(x):
			x["events"].append({"source": "seed", "name": "s", "description": "", "choices": [
				_blank_choice({"combat": "no_such_fight"})]})],
		["every pool event is rollable", func(x):
			x["pool_event_funcs"].append("_orphan_event")],
		["every special event is reachable", func(x):
			x["special_ids"].append("orphan_beat")
			x["special_uses"]["orphan_beat"] = 0],
		["special event references name a real event", func(x):
			x["special_refs"].append(["pending_special_event", "typo_beat", "res://x.gd"])],
		["seated map nodes name a real event and stay in place", func(x):
			x["maps"]["bad"].append("seeded")],
		["every map node kind has a name, glyph and colour for the legend", func(x):
			x["node_looks"].append({"key": "seed", "name": "", "glyph": "?", "has_order": true, "has_color": true})],
		["consumables resolve and have a grant site", func(x):
			x["consumables"]["orphan_tonic"] = {"price": 0, "quest_id": "", "id_matches": true, "text": []}
			x["consumable_arms"].append("orphan_tonic")],
		["quest ids have a payoff", func(x):
			x["quests_armed_literal"].append("never_completed")],
		["pets resolve, have a deck of tricks and a grant site", func(x):
			x["pets"]["ghost"] = {"found": true, "deck": 3, "all_trick": true}],
		["memory cards have a source and card ids resolve", func(x):
			x["add_effects"].append({"where": "seed", "resolves": false})],
		["card names are unique across the pools that share a name space", func(x):
			x["card_names"]["generic"].append(x["card_names"]["emo_primary"][0])],
		["authored text has no em dash", func(x):
			x["strings"].append(["seed", "a line %s with a dash" % String.chr(0x2014)])],
		["the linter meets every enemy the pool defines and the game can field", func(x):
			x["enemy_names_defined"].append("An Enemy Nothing Builds")],
		["the linter meets every enemy the pool defines and the game can field", func(x):
			x["encounter_keys"].append("a_pairing_with_no_arm")],
		["the linter meets every enemy the pool defines and the game can field", func(x):
			x["event_fights_unbuilt"].append("a_fight_with_no_builder")],
		["the linter meets every enemy the pool defines and the game can field", func(x):
			x["combat_keys_known"].append("a_fight_with_no_follow_up")],
		["the linter meets every enemy the pool defines and the game can field", func(x):
			x["fight_follow_up_keys"].append("a_follow_up_with_no_fight")],
		["the linter meets every enemy the pool defines and the game can field", func(x):
			x["elite_keys"].append("an_elite_with_no_arm")],
		["the linter meets every enemy the pool defines and the game can field", func(x):
			x["boss_keys"].append("a_boss_with_no_arm")],
		["the content the combat engine names is on the list", func(x):
			x["engine_names_found"]["A Relic Nobody Listed"] = {"kind": "relic", "literal": true, "idents": []}],
		["the content the combat engine names is on the list", func(x):
			x["engine_names_found"]["An Item Nobody Listed"] = {"kind": "consumable", "literal": false, "idents": ["_item_pending"]}],
		["the content the combat engine names is on the list", func(x):
			x["engine_names_listed"]["A Relic The Engine Dropped"] = ["A Relic The Engine Dropped", "relic: seeded"]],
		["the content the combat engine names is on the list", func(x):
			x["engine_names_listed"]["Excalibur"][0] = "has_a_sword_nobody_wrote"],
		[DOC_RULE, func(x):
			_plant_doc(x, "README.md", "For 40 seeds", "For 41 seeds")],
		[DOC_RULE, func(x):
			_plant_doc(x, "README.md", "three realm configurations", "four realm configurations")],
		[DOC_RULE, func(x):
			_plant_doc(x, "docs/ARCHITECTURE.md", "More than 1,300 checks", "More than 1,200 checks")],
		[DOC_RULE, func(x):
			x["doc_facts"]["truths"]["relics"] = 40],
		[DOC_RULE, func(x):
			x["doc_facts"]["truths"]["cards"] = 100],
		[DOC_RULE, func(x):
			_plant_doc(x, "README.md", "automated tests", "tests of their own")],
		[DOC_RULE, func(x):
			_plant_doc(x, "README.md", "## Design", "[a](screenshots/nope.png)\n\n## Design")],
		[DOC_RULE, func(x):
			_plant_doc(x, "README.md", "## Design", "[a](screenshots/Turn.gif)\n\n## Design")],
		[DOC_RULE, func(x):
			_plant_doc(x, "README.md", "## Design", "[a](#no-such-heading)\n\n## Design")],
	]
	for case in cases:
		var rule: String = case[0]
		if not baseline.has(rule):
			print("  FAIL self-test names no such rule: %s" % rule)
			_self_fails += 1
			continue
		var mutated := _deep(w)
		case[1].call(mutated)
		var found: Array = _run_rules(mutated)[rule]
		var base_count: int = baseline[rule].size()
		var ok: bool = found.size() > base_count
		print("  %s sees its seeded bug: %s" % ["PASS" if ok else "FAIL", rule])
		if not ok:
			_self_fails += 1
	_self_test_scans()
	_self_test_engine_scan()
	_self_test_doc_screens(w)
	_self_test_gather(w)


## The gather proof sees a gather that found nothing: each list emptied in turn, each anchor
## removed in turn, a registry count that disagrees, and no maps.
func _self_test_gather(w: Dictionary) -> void:
	var base := _rule_gather_proof(w).size()
	var emptied := 0
	var anchored := 0
	for key in ANCHORS:
		var x := _deep(w)
		x[key].clear()
		if _rule_gather_proof(x).size() > base:
			emptied += 1
		else:
			print("  FAIL the gather proof does not see an empty list: %s" % ANCHORS[key][0])
			_self_fails += 1
		for anchor in ANCHORS[key][1]:
			var y := _deep(w)
			_drop_member(y, key, anchor)
			if _rule_gather_proof(y).size() > base:
				anchored += 1
			else:
				print("  FAIL the gather proof does not see '%s' missing from the %s" % [anchor, ANCHORS[key][0]])
				_self_fails += 1
	print("  PASS the gather proof sees an emptied list, for each of %d lists" % emptied)
	print("  PASS the gather proof sees a missing anchor, for each of %d anchors" % anchored)
	var cases: Array = [
		["a registry holding more titles than the gather found", func(x): x["registry_sizes"]["titles"] += 1],
		["a registry holding more pool events than the source names", func(x): x["registry_sizes"]["pool events"] += 1],
		["a registry holding more relics than the gather found", func(x): x["registry_sizes"]["relics"] += 1],
		["a map survey that generated no maps", func(x): x["maps"]["count"] = 0],
	]
	for c in cases:
		var z := _deep(w)
		c[1].call(z)
		var ok := _rule_gather_proof(z).size() > base
		print("  %s the gather proof sees %s" % ["PASS" if ok else "FAIL", c[0]])
		if not ok:
			_self_fails += 1


## Removes one name from a gathered list in a world copy, as the lists hold their names.
func _drop_member(w: Dictionary, key: String, name: String) -> void:
	var v = w[key]
	if key == "card_names":
		for pool_name in v:
			v[pool_name] = v[pool_name].filter(func(n): return n != name)
	elif v is Dictionary:
		v.erase(name)
	else:
		w[key] = v.filter(func(x): return not _members({key: [x]}, key).has(name))


## A small source with two arms in `pick`, a function with an arm after a blank line and a static
## one, then a function behind an annotation, its body indented with `pad`.
func _scan_sample(pad: String) -> String:
	var rows: Array[String] = [
		"func first(x):", pad + "match x:", pad + pad + "&\"alpha\":", pad + pad + pad + "pass",
		pad + pad + "&\"beta\":", pad + pad + pad + "pass",
		"", "static func second(x):", pad + "match x:", pad + pad + "&\"gamma\":", pad + pad + pad + "pass",
		"", "@warning_ignore(\"unused_parameter\")", "func third(x):", pad + "match x:",
		pad + pad + "&\"delta\":", pad + pad + pad + "pass", ""]
	return "\n".join(rows)


## The source scans read a function's arms the same whether its lines are indented with tabs or
## spaces, and stop at the next function however that one is written.
func _self_test_scans() -> void:
	for pad in ["\t", "    "]:
		var kind := "tabs" if pad == "\t" else "spaces"
		var src := _scan_sample(pad)
		var cases: Array = [
			["arms of a function before a static function", _match_arms(src, "func first("), ["alpha", "beta"]],
			["arms of a static function", _match_arms(src, "static func second("), ["gamma"]],
			["arms of a function behind an annotation", _match_arms(src, "func third("), ["delta"]],
		]
		for c in cases:
			var ok: bool = c[1] == c[2]
			print("  %s the source scans read %s: %s" % ["PASS" if ok else "FAIL", kind, c[0]])
			if not ok:
				_self_fails += 1
		var cut := _without_span(src, "func first(")
		var cut_ok: bool = not cut.contains("alpha") and cut.contains("gamma") and cut.contains("delta")
		print("  %s the source scans read %s: a span ends at the next function" % ["PASS" if cut_ok else "FAIL", kind])
		if not cut_ok:
			_self_fails += 1


## The reading of the engine's source and the finding of content names in it, on a made-up source: a
## name in a comment is not held, a name in a string is, a hash inside a string starts no comment, an
## escaped quote and an escaped backslash stay inside their string, a triple-quoted string is one
## literal, and a name inside an identifier is held with no string beside it.
func _self_test_engine_scan() -> void:
	var bs := String.chr(92)
	var rows: Array[String] = [
		"# \"Gone Relic\" in a comment",
		"var a := get_relic(\"Momentum\")  # \"Gone Relic\" again",
		"var b := \"keeps # and \\\" and \\\\ here\"",
		"var c := has_wonder_blade()",
		"var d := \"\"\"The Triple Name\"\"\"",
		"",
	]
	var scanned := _strip_source("\n".join(rows))
	var names := {"Momentum": "relic", "Gone Relic": "relic", "Wonder Blade": "relic",
		"The Triple Name": "relic", "keeps": "relic"}
	var found := _engine_names_found(scanned, names)
	var keys := found.keys()
	keys.sort()
	var cases: Array = [
		["the strings are read whole", scanned["literals"],
			["Momentum", "keeps # and \" and " + bs + " here", "The Triple Name"]],
		["a comment is left out and an identifier is kept", [scanned["code"].contains("Gone Relic"),
			scanned["code"].contains("has_wonder_blade")], [false, true]],
		["the names found are the ones a string or an identifier holds", keys,
			["Momentum", "The Triple Name", "Wonder Blade"]],
		["a name found only in an identifier says which", found["Wonder Blade"]["idents"], ["has_wonder_blade"]],
	]
	for c in cases:
		var ok: bool = c[1] == c[2]
		print("  %s the engine scan reads: %s" % ["PASS" if ok else "FAIL", c[0]])
		if not ok:
			_self_fails += 1


const DOC_RULE := "the figures the README and the architecture notes state hold to the code"


## Puts a different text in a document of a world copy.
static func _plant_doc(x: Dictionary, doc: String, from: String, to: String) -> void:
	x["doc_facts"]["docs"][doc] = String(x["doc_facts"]["docs"][doc]).replace(from, to)


## The screens' figures read the scene files and the sentence, never a number of their own: a world of
## sixteen scene files of which five hold one node and the sentence changed to say so has nothing
## wrong in it, and the same world with the sentence left saying another number has.
func _self_test_doc_screens(w: Dictionary) -> void:
	var sentence := _compile_once("In (\\w+) of the (\\w+) screens the layout")
	var others := _compile_once("as the other (\\w+) do")
	var cases: Array = [["a sentence that matches the files", "In 5 of the 16 screens the layout", "as the other eleven do", 0],
		["a sentence that does not", "In 8 of the 16 screens the layout", "as the other eight do", 3]]
	for c in cases:
		var x := _deep(w)
		var nodes := {}
		for i in 16:
			nodes["res://scenes/planted/screen_%d.tscn" % i] = 1 if i < 5 else 4
		x["doc_facts"]["scene_nodes"] = nodes
		var text: String = x["doc_facts"]["docs"]["docs/ARCHITECTURE.md"]
		text = sentence.sub(text, c[1])
		text = others.sub(text, c[2])
		x["doc_facts"]["docs"]["docs/ARCHITECTURE.md"] = text
		var wrong := 0
		for f in DocFacts.check(x["doc_facts"], DocFacts.LINTER):
			if f.contains("architecture screens"):
				wrong += 1
		var ok: bool = (wrong == 0) if c[3] == 0 else (wrong > 0)
		print("  %s the screens' figures are read from the scene files: %s (%d wrong)" % ["PASS" if ok else "FAIL", c[0], wrong])
		if not ok:
			_self_fails += 1


static func _compile_once(pattern: String) -> RegEx:
	var re := RegEx.new()
	re.compile(pattern)
	return re


func _blank_choice(over: Dictionary) -> Dictionary:
	var c := {"text": "x", "result": "", "title": "", "relic": "", "card": "", "curse": "",
		"cons_grant": "", "cons_need": "", "cons_spend": "", "pet": "", "next": "", "quest": "",
		"combat": "", "boon": "", "wakes": "", "needs_relic": "", "favor": "", "school": "",
		"liaison": "", "win": "", "lose": ""}
	for k in over:
		c[k] = over[k]
	return c


## A deep copy of the world, minus the source texts (large, and no rule's seeded bug needs them
## copied: they are shared by reference).
func _deep(w: Dictionary) -> Dictionary:
	var texts = w["texts"]
	var c := {}
	for k in w:
		if k == "texts":
			continue
		c[k] = _deep_value(w[k])
	c["texts"] = texts
	return c


func _deep_value(v):
	if v is Dictionary:
		var d := {}
		for k in v:
			d[k] = _deep_value(v[k])
		return d
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(_deep_value(x))
		return a
	return v
