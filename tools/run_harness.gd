extends Node
## Run-layer balance harness: the whole-run companion to combat_harness.
##
## Walks Act 1 with the REAL systems: the game's own map from MapGenerator (built under a pledge, as
## the realm-entry scene applies it), a route up it drawn from a generator of the harness's own, and
## each room opened by the rules the screens ask (RoomRules, RewardOffers): the shared HarnessCombat
## policy over the real CombatEngine, EventPool and SpecialEvents' own builders, ConsumablePool shop
## stock, and RunManager state (HP / gold / Passion / deck / pack / companion / titles) PERSISTING
## across nodes exactly as in a real run. Events and shops are resolved by decision policies
## operating on the real pools, not by clicking UI.
##
## `--fixed` keeps the earlier walk: a representative Act-1 sequence of 16 nodes in a fixed order.
## It carries the two seated nodes of the shipped Camelot act-1 map: the huntsman mid-act
## (the Master of Game, a companion at 75 gold) and a record site late (the Scriptorium, the Tourney
## or the Reliquary, drawn per run), so a forgotten relic found early is woken before the boss.
##
## It answers the questions the playtest raised: does a demo run traverse the Passion tiers, arrive
## at the boss committed and at a sane HP, and actually spend its gold? And now: what does a pet, a
## forgotten relic or a title add to a run, measured as the difference against the SAME seeds.
##
## Run headless (arguments after `--`):
##   godot --headless --path . res://tools/run_harness.tscn --quit-after 100000
##   --daily            seeds from today's UTC date (YYYYMMDD x 1000): the same for everyone that day
##   --seed=N           base seed by hand (default 0, comparable with the snapshots)
##   --runs=N           runs per batch (default 100)
##   --pet=PET          none | auto (default, buys at the huntsman) | hound | hawk | ferret (from floor 1)
##   --prefer=a,b,c     the order `auto` reaches for at the huntsman (default hound,hawk,ferret)
##   --relic=NAME       carry this relic from floor 1 (a dormant or a woken form)
##   --title=ID         wear this title from floor 1
##   --sweep=pets|forgotten|titles   a paired batch per variant on the same seeds, as differences
##   --flow             add a PASSION FLOW section to the report: the floor each pole is first reached,
##                      tier crossings, the time spent in each tier, and the card offers by pool and tier
##                      (a read of the bot, adds no draw; the runs and the rest of the report are unchanged)
##   --pledge=neutral|court|folk   the realm-entry choice the map is built under (default neutral, no
##                      pledge; a player always pledges, so the court and folk numbers are the ones to read)
##   --route=random     how the route is picked up the map (the only policy; one function, pick_next)
##   --fixed            the earlier 16-node fixed layout, with its own text (no map, no pledge, no route,
##                      no liaison's gift)
##
## A run on the game's maps opens as a returning player's does: one liaison sees it off, chosen by the
## event stream's coin, and it carries that liaison's gift.
##
## The route is drawn from a generator seeded by the run's seed alone, so it costs no draw from any
## game stream and a seed walks the same route in every variant of a sweep.
##
## MODEL of a Water-committing player (the shared planning policy); sets bands; playtest finalizes.

const MAX_TURNS := 60
const COMMIT_TARGET := 50

## A plausible Act-1 layout (StS-shaped): hallway fights, 2 elites, 2 events, 2 rests, 1 shop, the
## Sword-in-the-Stone guardian at centre, the huntsman mid-act, a record site late, 1 boss.
## Floor = index + 1 (drives encounter scaling + the curated lone-Knight opener on floor 1).
const LAYOUT := [
	"combat", "combat", "event", "combat", "elite",
	"rest", "sword", "shop", "huntsman", "event", "combat",
	"elite", "record", "rest", "combat", "boss",
]

## Titles, best first, for the two slots: the harness wears the best it has earned.
const TITLE_PREFERENCE: Array[StringName] = [
	&"swords_bearer", &"the_unfading", &"the_compassionate", &"the_merciful", &"camelots_champion",
	&"king_of_camelot", &"peoples_champion", &"the_gracious", &"the_calculating",
	&"outlander_of_camelot",
]

var _cbt := HarnessCombat.new()
var _character: CharacterData
var _aborted := false  # set when a combat passes the memory ceiling

var _runs := 100
var _seed_base := 0
var _daily_seed := 0
var _pet_mode := "auto"
var _prefer: Array = ["hound", "hawk", "ferret"]
var _force_relic := ""
var _force_title: StringName = &""
var _sweep := ""
var _flow := false  # --flow: add the PASSION FLOW section (a read: it draws from no stream)
var _fixed := false  # --fixed: the earlier 16-node layout and its text
var _pledge := "neutral"  # --pledge=: neutral | court | folk
var _route := "random"  # --route=: the route policy (random is the only one)
var _bad_arg := false  # a value the harness does not know: say so and stop

# The pools a card reward draws from, by card name, for the flow's offer counts. Filled in _ready.
var _pool_of := {}
var _starter_names := {}  # the names of the keeper's starting deck, for the deck-at-the-boss count

# Per-run scratch, reset in _walk_run.
var _flow_offers: Array = []  # per card reward: {tier, offered: [pool, ...], picked: pool}
var _flow_cards: Array = []  # per card reward or shop stock: {src, floor, offered: [rarity], taken: [rarity]}
var _flow_floor := 0  # the node number being walked, for the rarity counts
var _flow_boss_deck := {}  # the deck as the boss fight opens: school -> [count by rarity]
var _hp_lost_total := 0
var _consumables_used := 0
var _fights: Array = []   # per combat: {node, won, turns, lost, passion}
var _run_log: Array = []
var _st := {}  # the walk in hand: Passion samples, the boss arrival, the death, the rooms met


func _ready() -> void:
	# No sound: every play() here would be kept until the run ends (see AudioManager.enabled).
	AudioManager.enabled = false
	_read_args()
	if _bad_arg:
		get_tree().quit(1)
		return
	print("\n===============================================================")
	if _fixed:
		print(" Mythworn RUN harness: %d runs, real Act-1 walk (%d nodes)" % [_runs, LAYOUT.size()])
		print(" realm config: shipped   seeds: %d..%d%s   companion: %s%s%s" % [
			_seed_base, _seed_base + _runs - 1,
			"   (daily seed %d)" % _daily_seed if _daily_seed > 0 else "", _pet_mode,
			"   relic: %s" % _force_relic if _force_relic != "" else "",
			"   title: %s" % _force_title if _force_title != &"" else ""])
		if _pledge != "neutral":
			print(" (--pledge=%s is ignored: the fixed layout has no map and takes no pledge)" % _pledge)
	else:
		print(" Mythworn RUN harness: %d runs, Act 1 on the game's own maps (%d floors), a seeded %s route" % [
			_runs, MapGenerator.FLOOR_COUNT, _route])
		print(" realm config: pledge %s   seeds: %d..%d%s   companion: %s%s%s" % [
			_pledge, _seed_base, _seed_base + _runs - 1,
			"   (daily seed %d)" % _daily_seed if _daily_seed > 0 else "", _pet_mode,
			"   relic: %s" % _force_relic if _force_relic != "" else "",
			"   title: %s" % _force_title if _force_title != &"" else ""])
		print(" A player always pledges at the realm's gate: the court and folk numbers are the ones to read;")
		print(" neutral takes no pledge. Each run opens as a returning player's does, with one liaison's gift.")
		print(" --fixed is the old walk, with neither.")
	print("===============================================================")
	_character = _build_emo_hybrid()
	if _flow:
		_index_pools()

	if _sweep != "":
		_run_sweep()
	else:
		var agg := _batch(_pet_mode, _force_relic, _force_title)
		if not _aborted:
			_report(agg)
			if _flow:
				_report_flow(agg)
	if _aborted:
		print("\n== run harness ABORTED at the memory ceiling; no report ==\n")
		return
	print("\n  %s" % _cbt.memory_summary())
	print("\n== run harness done ==\n")
	get_tree().quit()


func _read_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--daily":
			_daily_seed = HarnessCombat.daily_seed()
			_seed_base = _daily_seed * 1000
		elif a.begins_with("--seed="):
			_seed_base = int(a.substr(7))
		elif a.begins_with("--runs="):
			_runs = maxi(1, int(a.substr(7)))
		elif a.begins_with("--pet="):
			_pet_mode = a.substr(6)
		elif a.begins_with("--prefer="):
			_prefer = Array(a.substr(9).split(",", false))
		elif a.begins_with("--relic="):
			_force_relic = a.substr(8).replace("_", " ")
		elif a.begins_with("--title="):
			_force_title = StringName(a.substr(8))
		elif a.begins_with("--sweep="):
			_sweep = a.substr(8)
		elif a == "--flow":
			_flow = true
		elif a == "--fixed":
			_fixed = true
		elif a.begins_with("--pledge="):
			_pledge = a.substr(9)
			if not _pledge in ["neutral", "court", "folk"]:
				print("unknown pledge '%s' (neutral | court | folk)" % _pledge)
				_bad_arg = true
		elif a.begins_with("--route="):
			_route = a.substr(8)
			if _route != "random":
				print("unknown route '%s' (random)" % _route)
				_bad_arg = true


# ============================================================
# BATCHES AND SWEEPS
# ============================================================

## One batch of runs off the seed list with this setup. Returns the aggregate.
func _batch(pet_mode: String, relic: String, title: StringName) -> Dictionary:
	var agg := _fresh_agg()
	for r in _runs:
		_walk_run(_seed_base + r, agg, pet_mode, relic, title)
		if _aborted:
			return agg
	return agg


## A paired batch per variant, every one off the same seeds, shown as the difference from the
## variant-free batch. Pets are carried from floor 1; forgotten relics in both forms; titles worn
## from floor 1. A run that carried the thing all along, not one that happened to find it.
func _run_sweep() -> void:
	var variants: Array = []  # [label, pet_mode, relic, title]
	match _sweep:
		"pets":
			for id in PetPool.all_ids():
				variants.append([PetPool.get_pet(id).display_name, String(id), "", &""])
		"forgotten":
			for name in RelicPool.dormant_names():
				var d := RelicPool.get_relic_by_name(name)
				variants.append(["dormant: " + name, "none", name, &""])
				variants.append(["woken:   " + String(d.wakes_into), "none", String(d.wakes_into), &""])
		"titles":
			for t in TitlePool.get_all_titles():
				variants.append([String(t.title_id), "none", "", t.title_id])
		_:
			print("unknown sweep '%s' (pets | forgotten | titles)" % _sweep)
			return
	var base := _batch("none", "", &"")
	if _aborted:
		return
	print("\nSWEEP %s (same %d seeds; delta = with minus without; no companion in the baseline)" % [
		_sweep, _runs])
	print("  %-34s clear %5.1f%%  HP lost/run %5.1f  boss arrival HP %4.1f  end HP %4.1f  gold left %4.0f" % [
		"baseline (without)", _clear(base), _per(base, "hp_lost"), _boss_hp(base),
		_per(base, "end_hp"), _per(base, "gold_end")])
	for v in variants:
		var a := _batch(v[1], v[2], v[3])
		if _aborted:
			return
		print("  %-34s clear %+6.1f   HP lost/run %+6.1f  boss arrival HP %+5.1f  end HP %+5.1f  gold left %+5.0f" % [
			v[0], _clear(a) - _clear(base), _per(a, "hp_lost") - _per(base, "hp_lost"),
			_boss_hp(a) - _boss_hp(base), _per(a, "end_hp") - _per(base, "end_hp"),
			_per(a, "gold_end") - _per(base, "gold_end")])


func _clear(a: Dictionary) -> float:
	return 100.0 * a["wins"] / maxf(1.0, a["runs"])


func _per(a: Dictionary, key: String) -> float:
	return float(a[key]) / maxf(1.0, a["runs"])


func _boss_hp(a: Dictionary) -> float:
	return float(a["boss_hp_sum"]) / maxf(1.0, a["boss_hp_n"])


# ============================================================
# ONE RUN
# ============================================================

func _walk_run(seed_val: int, agg: Dictionary, pet_mode: String, relic: String, title: StringName) -> void:
	if _fixed:
		RunManager.start_run(_character, seed_val)
	else:
		open_run(_character, seed_val, _pledge)
	_hp_lost_total = 0
	_consumables_used = 0
	_fights = []
	_flow_offers = []
	_flow_cards = []
	_flow_boss_deck = {}
	if pet_mode in ["hound", "hawk", "ferret"]:
		RunManager.set_pet(StringName(pet_mode))
	if relic != "":
		var forced := RelicPool.get_relic_by_name(relic)
		if forced:
			RunManager.add_relic(forced)
	if title != &"":
		RunManager.award_title(title)
		RunManager.equip_title(0, title)

	var passion_by_node: Array[int] = []
	var tier_by_node: Array[int] = []
	_st = {"tiers_seen": {}, "min_p": 0, "max_p": 0, "died_floor": -1, "died_kind": "",
		"boss_start_hp": -1, "gold_spent": 0, "passion_by_node": passion_by_node,
		"tier_by_node": tier_by_node, "pet_at_boss": "", "forgotten_at_boss": 0,
		"woken_at_boss": 0, "rooms": {}}

	if _fixed:
		_walk_layout()
	else:
		# The map screen's own opening: the map from the generator under the pledge, then the realm's boon.
		walk_route(make_map(), seed_val, _visit_node)

	var tiers_seen: Dictionary = _st["tiers_seen"]
	var min_p: int = _st["min_p"]
	var max_p: int = _st["max_p"]
	var died_floor: int = _st["died_floor"]
	var boss_start_hp: int = _st["boss_start_hp"]
	var gold_spent: int = _st["gold_spent"]
	var pet_at_boss: String = _st["pet_at_boss"]
	var forgotten_at_boss: int = _st["forgotten_at_boss"]
	var woken_at_boss: int = _st["woken_at_boss"]

	# Fold this run into the aggregate.
	var reached_boss := died_floor < 0
	agg["runs"] += 1
	agg["wins"] += 1 if reached_boss else 0
	if died_floor >= 0:
		agg["deaths"].append(died_floor)
		agg["death_kinds"].append(_st["died_kind"])
	for kind in _st["rooms"]:
		agg["rooms"][kind] = agg["rooms"].get(kind, 0) + _st["rooms"][kind]
	agg["end_hp"] += RunManager.current_hp
	agg["hp_lost"] += _hp_lost_total
	agg["min_p"] += min_p
	agg["max_p"] += max_p
	agg["tiers"] += tiers_seen.size()
	agg["end_tier"][RunManager.get_passion_tier()] += 1
	if boss_start_hp >= 0:
		agg["boss_hp_sum"] += boss_start_hp
		agg["boss_hp_n"] += 1
		agg["boss_passion_sum"] += RunManager.passion.current_value
		if pet_at_boss != "":
			agg["pet_at_boss"][pet_at_boss] = agg["pet_at_boss"].get(pet_at_boss, 0) + 1
		agg["forgotten_at_boss"] += forgotten_at_boss
		agg["woken_at_boss"] += woken_at_boss
	agg["gold_earned"] += RunManager.run_stats.get("gold_earned", 0)
	agg["gold_spent"] += gold_spent
	agg["gold_end"] += RunManager.gold
	agg["deck_size"] += RunManager.current_deck.size()
	agg["consumables_used"] += _consumables_used
	if _flow:
		_fold_flow(agg, tier_by_node)
	for i in passion_by_node.size():
		if agg["passion_node"].size() <= i:
			agg["passion_node"].append(0.0)
			agg["passion_node_n"].append(0)
		agg["passion_node"][i] += passion_by_node[i]
		agg["passion_node_n"][i] += 1
	for f in _fights:
		var key = f["index"]  # the layout's index, or the map's "floor kind" label
		if not agg["fights"].has(key):
			agg["fights"][key] = {"n": 0, "wins": 0, "turns": 0, "lost": [], "passion": 0}
		var fs: Dictionary = agg["fights"][key]
		fs["n"] += 1
		fs["wins"] += 1 if f["won"] else 0
		fs["turns"] += f["turns"]
		fs["lost"].append(f["lost"])
		fs["passion"] += f["passion"]


# ============================================================
# THE WALKS: the fixed layout, and the game's own map
# ============================================================

## The earlier walk: 16 nodes in a fixed order, each resolved by the harness's own code.
func _walk_layout() -> void:
	for i in LAYOUT.size():
		var node: String = LAYOUT[i]
		var floor_num := i + 1
		_flow_floor = floor_num
		match node:
			"combat", "elite", "boss":
				if node == "boss":
					_note_boss_arrival()
				var enemies := _encounter(node, floor_num)
				var res := _run_combat(enemies, i)
				if not res["won"]:
					_st["died_floor"] = floor_num
				else:
					_award_gold(node, floor_num)
					if node == "elite" or node == "boss":
						_award_relic(node == "boss")  # StS: a relic per elite + boss
					if node != "boss":
						_draft_reward()
			"sword":
				# Sword-in-the-Stone: the event itself, through its own builder, taking the fight
				# (the guardian, then Excalibur and The Sword's Bearer in the follow-up beat).
				if not _resolve_event(SpecialEvents.build(&"sword_in_stone"), i, true):
					_st["died_floor"] = floor_num
			"rest":
				_rest_action()
			"shop":
				_st["gold_spent"] += _shop_action()
			"event":
				if not _resolve_event(EventPool.get_random_event(RngManager.event_rng), i, false):
					_st["died_floor"] = floor_num
			"huntsman":
				if not _resolve_event(SpecialEvents.build(&"master_of_game"), i, false):
					_st["died_floor"] = floor_num
			"record":
				var ids := MapGenerator.RECORD_SITE_IDS
				var site: StringName = ids[RngManager.event_rng.randi_range(0, ids.size() - 1)]
				if not _resolve_event(SpecialEvents.build(site), i, false):
					_st["died_floor"] = floor_num
		if _after_node():
			break


## What the bot does after every node of either walk: wear its best titles, use a restorative if it
## is hurt, sample Passion. Returns true when the run is over (a death, or the memory ceiling).
func _after_node() -> bool:
	_equip_best_titles()
	_use_map_heals()

	# Sample Passion after every node.
	var p := RunManager.passion.current_value
	_st["passion_by_node"].append(p)
	_st["min_p"] = mini(_st["min_p"], p)
	_st["max_p"] = maxi(_st["max_p"], p)
	_st["tiers_seen"][RunManager.get_passion_tier()] = true
	_st["tier_by_node"].append(RunManager.get_passion_tier())
	return _st["died_floor"] >= 0 or _aborted


## What is true as the boss fight opens: the HP, the deck's make-up, the companion and the forgotten
## relics, read for the report.
func _note_boss_arrival() -> void:
	_st["boss_start_hp"] = RunManager.current_hp
	if _flow:
		_flow_boss_deck = _deck_by_school()
	_st["pet_at_boss"] = String(RunManager.pet_id)
	for rel in RunManager.relics:
		if rel.is_dormant():
			_st["forgotten_at_boss"] += 1
		elif rel.is_woken():
			_st["woken_at_boss"] += 1


## The generated walk's step onto one node, as the map's step does it: the floor count, a queued skip
## that passes the room over, then the room. Returns false when the run is over.
func _visit_node(node: MapNode) -> bool:
	var floor_num := node.floor_num + 1  # the number the map shows; its own floors start at 0
	_flow_floor = floor_num
	RunManager.run_stats["floors_cleared"] = RunManager.run_stats.get("floors_cleared", 0) + 1
	if RunManager.pending_skip_node and node.node_type != MapNode.NodeType.BOSS:
		RunManager.pending_skip_node = false
		_count_room("skipped")
	else:
		RunManager.room_open = true
		_play_room(node, floor_num)
		RunManager.room_open = false
	return not _after_node()


## Opens the room through the rules the map screen asks, then plays what it opened. The scene the
## screen would change to is the room's kind here: no screen is loaded.
func _play_room(node: MapNode, floor_num: int) -> void:
	match RoomRules.open(node):
		RoomRules.Opens.COMBAT:
			_play_fight(node, floor_num)
		RoomRules.Opens.EVENT:
			_play_event(floor_num)
		RoomRules.Opens.REST:
			_count_room("rest")
			_rest_action()
		RoomRules.Opens.SHOP:
			_count_room("shop")
			_st["gold_spent"] += _shop_action()
		_:
			_count_room("nothing")


## A fight the rules set up: the enemies they left pending (taken as the combat screen takes them),
## the fight, then what the screens after a win do.
func _play_fight(node: MapNode, floor_num: int) -> void:
	var kind := "combat"
	if node.node_type == MapNode.NodeType.ELITE:
		kind = "elite"
	elif node.node_type == MapNode.NodeType.BOSS:
		kind = "boss"
	_count_room(kind)
	if kind == "boss":
		_note_boss_arrival()
	var enemies: Array[EnemyData] = RunManager.pending_enemies.duplicate()
	RunManager.pending_enemies.clear()
	var res := _run_combat(enemies, _room_key(floor_num, kind))
	if not res["won"]:
		_st["died_floor"] = floor_num
		_st["died_kind"] = kind
		return
	_fight_rewards()


## What a won fight leads to, in the game's order. The fight screen asks whether a relic exists, which
## spends a draw on the loot stream, and a relic reward comes first; then the card screen pays the
## gold the room said and offers cards. The boss's card offer is not drawn or taken: the run ends
## there, so the flag the boss's room set is cleared here and nothing carries on.
func _fight_rewards() -> void:
	if RunManager.pending_relic_reward:
		var is_boss := RunManager.pending_relic_is_boss
		var has_relics := RewardOffers.has_relic_offer(is_boss)
		RunManager.pending_relic_reward = false
		if has_relics:
			RunManager.pending_relic_is_boss = false
			_take_relic(RewardOffers.relic_choices(is_boss))
	RunManager.add_gold(RunManager.pending_gold_reward)
	RunManager.pending_gold_reward = 0
	if RunManager.pending_act_complete:
		RunManager.pending_act_complete = false
		return
	_take_card(RewardOffers.card_choices(false))


## An event room. The rules left a special event pending for the huntsman, a record site, the plea or
## the stone, or none for an ordinary event; the event screen's visit would clear the id as it builds
## the page, so the walk clears it here. Ordinary events keep the harness's own draw from the pool
## (unrecorded, no scripted beat, no quest armed), and the page is resolved by the harness's policy.
func _play_event(floor_num: int) -> void:
	var special := RunManager.pending_special_event
	RunManager.pending_special_event = &""
	var kind := "event"
	var ev: EventData
	if special == &"":
		ev = EventPool.get_random_event(RngManager.event_rng)
	else:
		kind = _special_kind(special)
		ev = SpecialEvents.build(special)
	_count_room(kind)
	if not _resolve_event(ev, _room_key(floor_num, kind), special == &"sword_in_stone"):
		_st["died_floor"] = floor_num
		_st["died_kind"] = kind


## The kind of room a special event stands for in the report.
func _special_kind(special: StringName) -> String:
	if special == &"master_of_game":
		return "huntsman"
	if special == &"sword_in_stone":
		return "sword"
	if special == &"raider_plea":
		return "plea"
	if special in MapGenerator.RECORD_SITE_IDS:
		return "record"
	return String(special)


func _count_room(kind: String) -> void:
	_st["rooms"][kind] = _st["rooms"].get(kind, 0) + 1


## The key a fight is filed under in the generated walk's per-fight table: the floor, then the kind.
func _room_key(floor_num: int, kind: String) -> String:
	return "%02d %s" % [floor_num, kind]


# --- The run's opening, the map and the route (static: a check builds them with no harness) ---

## A run as a returning player's opens: the start, the send-off by one liaison (a coin on the event
## stream) with that liaison's gift, then the pledge. A first play is seen off by both and carries both
## gifts, which this does not model.
static func open_run(character: CharacterData, seed_val: int, pledge: String) -> void:
	RunManager.start_run(character, seed_val)
	RunManager.apply_liaison_gift(RoomRules.send_off_liaison())
	RunManager.apply_realm_config(pledge_config(pledge))


## The configuration a pledge applies, as the realm-entry scene's two choices carry them. Neutral is
## no pledge: the run's own default.
static func pledge_config(pledge: String) -> RealmConfig:
	var entry := VNPool.build_camelot_entry()
	match pledge:
		"court":
			return entry.choices[0].config
		"folk":
			return entry.choices[1].config
	return null


## The act's map as the map screen builds it for a run in this realm and act under the realm's
## configuration, held on the run, with the realm's boon taken as the screen takes it on opening.
static func make_map() -> MapData:
	var config := RunManager.realm_config
	var map := MapGenerator.generate(RngManager.map_rng, RunManager.current_realm_id,
		RunManager.current_act, config.elite_frequency_mult, config.elite_weaken)
	RunManager.current_map = map
	RunManager.consume_map_boon()
	return map


## The route's own generator: seeded by the run's seed alone, so the route costs no draw from any
## game stream and a seed walks the same route in every variant of a sweep.
static func route_rng(run_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|route" % run_seed)
	return rng


## The route policy: the next node of the map out of the ones the map offers. Random is the only one;
## a later policy replaces this function and nothing else.
static func pick_next(options: Array[int], rng: RandomNumberGenerator) -> int:
	return options[rng.randi_range(0, options.size() - 1)]


## Walks the map along the route: the map's own edges only, from the opening row to a node with no way
## on (the boss). Each step moves the player onto the node and calls `visit` with it; `visit` answers
## false to stop the walk.
static func walk_route(map: MapData, run_seed: int, visit: Callable) -> void:
	var rng := route_rng(run_seed)
	while true:
		var options := map.get_available_next_ids()
		if options.is_empty():
			return
		var id := pick_next(options, rng)
		map.move_to(id)
		if not visit.call(map.get_node(id)):
			return


## Drives one combat with the shared policy over the real engine. Persists the post-fight HP;
## Passion is mutated live on RunManager by the played cards. Returns the fight's numbers.
func _run_combat(enemies: Array[EnemyData], node_index: Variant = -1) -> Dictionary:
	var eng := CombatEngine.new()
	eng.instant = true
	add_child(eng)
	var deck: Array[CardData] = []
	for c in RunManager.current_deck:
		deck.append(c.duplicate_card())
	var hp_before := RunManager.current_hp
	var pack_before := RunManager.consumables.size()
	eng.start_combat(deck, RunManager.current_hp, RunManager.max_hp, enemies)

	var guard := 0
	while eng.phase == CombatEngine.Phase.PLAYER_TURN and eng.turn_number < MAX_TURNS:
		guard += 1
		if guard > 400:
			break
		_cbt.play_turn(eng, true, COMMIT_TARGET)  # commit=true: a Water-pole player
		if eng.phase != CombatEngine.Phase.PLAYER_TURN:
			break
		eng.end_player_turn()

	var won := eng.phase == CombatEngine.Phase.BATTLE_WON
	if not won:  # a win has already carried its HP and combat-end relics into the run
		RunManager.current_hp = maxi(0, eng.player_stats.current_hp)
	var turns := eng.turn_number
	eng.free()
	if not _cbt.within_memory_ceiling("run %d, after a combat" % RngManager.run_seed):
		_aborted = true
		get_tree().quit(1)
	var lost := maxi(0, hp_before - RunManager.current_hp)
	_hp_lost_total += lost
	_consumables_used += maxi(0, pack_before - RunManager.consumables.size())
	var res := {"won": won, "turns": turns, "lost": lost,
		"passion": RunManager.passion.current_value, "index": node_index}
	if typeof(node_index) == TYPE_STRING or node_index >= 0:
		_fights.append(res)
	return res


func _encounter(node: String, floor_num: int) -> Array[EnemyData]:
	match node:
		"elite":
			return EnemyPool.get_elite_encounter()
		"boss":
			return EnemyPool.get_boss()
		_:
			return EnemyPool.get_combat_encounter(floor_num)


## The scripted event fights, as the game sets them up (EventResolver.fight_enemies).
func _event_enemies(key: StringName) -> Array[EnemyData]:
	return EventResolver.fight_enemies(key)


## A relic reward after an elite/boss (the real reward flow offers 3; we take the
## first offered = average luck, not best-case, so sustain isn't over-modelled),
## skipping only a relic that would fight the modeled build's pole (see below).
func _award_relic(is_boss: bool) -> void:
	var owned := RunManager.get_owned_relic_names()
	var choices: Array[RelicData]
	if is_boss:
		choices = RelicPool.get_boss_reward_choices(RngManager.loot_rng, owned)
	else:
		choices = RelicPool.get_reward_choices(RngManager.loot_rng, 3, owned)
	_take_relic(choices)


## Takes the relic the bot would from an offer: the first, unless it fights the modeled build.
func _take_relic(choices: Array[RelicData]) -> void:
	for c in choices:
		if not _relic_against_commit(c):
			RunManager.add_relic(c)
			return
	if choices.size() > 0:
		RunManager.add_relic(choices[0])


## True if a relic swings Passion the WRONG way for the modeled Water-commit build (an
## ON_TURN_START −Passion relic like Leaden Vow). A real Water player would never draft
## it, so the model shouldn't either; otherwise the swing gear pollutes the passion arc.
func _relic_against_commit(r: RelicData) -> bool:
	return r.trigger == RelicData.RelicTrigger.ON_TURN_START \
		and r.effect == RelicData.RelicEffect.GAIN_PASSION \
		and signi(r.value) != signi(COMMIT_TARGET)


## Post-combat gold, mirroring map_scene's scaling.
func _award_gold(node: String, floor_num: int) -> void:
	var g := 16 + floor_num * 2
	if node == "elite":
		g = 34 + floor_num * 2
	elif node == "boss":
		g = 50 + floor_num * 2
	RunManager.add_gold(g)


# ============================================================
# NON-COMBAT NODE POLICIES
# ============================================================

## Draft the strongest offered card for a Water build (prefer the water pole,
## then rarity). A demo player almost always takes a card, so we never skip.
func _draft_reward() -> void:
	_take_card(CardPool.get_reward_choices(RngManager.loot_rng))


## Takes the card the bot would from an offer, noting the offer for the flow report.
func _take_card(choices: Array[CardData]) -> void:
	var best := _best_card(choices)
	if _flow:
		_note_offer(choices, best)
		_note_rarity("reward", choices, [best] if best != null else [])
	if best != null:
		RunManager.add_card_to_deck(best)


## Rest: heal if wounded, otherwise upgrade the costliest un-upgraded card.
func _rest_action() -> void:
	if RunManager.current_hp < int(0.6 * RunManager.max_hp):
		RunManager.heal(RoomRules.rest_heal_ask())
		return
	var best: CardData = null
	for c in RunManager.current_deck:
		if c.upgraded:
			continue
		if best == null or c.energy_cost > best.energy_cost:
			best = c
	if best != null:
		best.upgrade_card()
	else:
		RunManager.heal(RoomRules.rest_heal_ask())


## A restorative from the pack when the player is hurt between nodes: a Cold Supper (map only)
## first, since it has no other use, then whatever else mends. Below half health, no more than
## the missing HP is wasted by a quarter.
func _use_map_heals() -> void:
	for item in RunManager.consumables.duplicate():
		if RunManager.current_hp >= int(0.5 * RunManager.max_hp):
			return
		if item.kind != ConsumableData.Kind.RESTORATIVE:
			continue
		if item.usable_on_map and not item.usable_in_combat \
				and RunManager.use_consumable_on_map(item):
			_consumables_used += 1
	for item in RunManager.consumables.duplicate():
		if RunManager.current_hp >= int(0.4 * RunManager.max_hp):
			return
		if item.kind == ConsumableData.Kind.RESTORATIVE and item.usable_on_map \
				and RunManager.use_consumable_on_map(item):
			_consumables_used += 1


## Wear the best two titles earned, in the order of TITLE_PREFERENCE.
func _equip_best_titles() -> void:
	var slot := 0
	for id in TITLE_PREFERENCE:
		if slot >= RunManager.TITLE_SLOT_COUNT:
			return
		if RunManager.earned_title_ids.has(id):
			if RunManager.active_title_slots[slot] != id:
				RunManager.equip_title(slot, id)
			slot += 1


## Shop: buy the best affordable relic first (the high-value purchase), then the pack's stock
## (two items at random from every priced one, as the shop shows), then up to two cards. Uses the
## REAL shop_scene prices: cards 40/60/90, relics 100/150/200 by rarity, consumables their own.
## Returns gold spent.
func _shop_action() -> int:
	var spent := 0
	var owned := RunManager.get_owned_relic_names()
	for r in RelicPool.get_reward_choices(RngManager.loot_rng, 2, owned):
		if _relic_against_commit(r):
			continue
		var rp := _relic_price(r)
		if RunManager.gold >= rp:
			RunManager.gold -= rp
			spent += rp
			RunManager.add_relic(r)
			break  # one relic per shop is plenty
	for item in ConsumablePool.get_shop_stock(RngManager.loot_rng, &"camelot", 2):
		if item.kind == ConsumableData.Kind.STANDING or item.kind == ConsumableData.Kind.QUEST:
			continue  # the bot plays to no side's standing and no quest, so these would serve nothing
		if RunManager.has_consumable_room() and RunManager.gold >= item.price:
			RunManager.gold -= item.price
			spent += item.price
			RunManager.add_consumable(item)
	var wares := CardPool.get_reward_choices(RngManager.loot_rng, 3)
	wares.sort_custom(func(a, b): return _card_score(a) > _card_score(b))
	var bought := 0
	var taken: Array[CardData] = []
	for w in wares:
		if bought >= 2:
			break
		var price := _card_price(w)
		if RunManager.gold >= price:
			RunManager.gold -= price
			spent += price
			RunManager.add_card_to_deck(w)
			bought += 1
			taken.append(w)
	if _flow:
		_note_rarity("shop", wares, taken)
	return spent


func _relic_price(r: RelicData) -> int:
	match r.rarity:
		RelicData.RelicRarity.RARE: return 200
		RelicData.RelicRarity.UNCOMMON: return 150
		_: return 100


# ============================================================
# EVENTS: the real builders, resolved by a value heuristic
# ============================================================

## Resolves an event the way a decent player would: pick the best-scoring choice that can be taken,
## apply it through RunManager, run the fight it starts and its follow-up beat, follow a chain.
## `take_fight` forces the choice that starts a fight (the Sword in the Stone). Returns false only
## if the player died in a fight the event started.
func _resolve_event(ev: EventData, node_index: Variant, take_fight: bool, depth: int = 0) -> bool:
	if ev == null or depth > 6:
		return true
	var best: EventData.EventChoice = null
	var best_score := -999999
	for choice in ev.choices:
		var s := _event_score(choice)
		if take_fight and choice.starts_combat != &"":
			s += 100000
		if s > best_score:
			best_score = s
			best = choice
	if best == null or best_score <= -99999:
		return true
	_apply_choice(best)
	if best.starts_combat != &"":
		var enemies := _event_enemies(best.starts_combat)
		if enemies.is_empty():
			return true
		var res := _run_combat(enemies, node_index)
		if not res["won"]:
			return false
		var follow: StringName = EventResolver.FIGHT_FOLLOW_UP.get(best.starts_combat, &"")
		if follow != &"":
			return _resolve_event(SpecialEvents.build(follow), node_index, false, depth + 1)
		return true
	if best.next_event_id != &"":
		return _resolve_event(SpecialEvents.build(best.next_event_id), node_index, false,
			depth + 1)
	return true


## The effects of a taken choice, in EventResolver.apply_effects' order where it matters. HP is
## applied directly (events bypass block), clamped; gold, Passion, standing and the grants go
## through the normal paths. Quest arming is not modelled in either walk.
func _apply_choice(c: EventData.EventChoice) -> void:
	if c.max_hp_change != 0:
		RunManager.max_hp += c.max_hp_change
	RunManager.current_hp = clampi(RunManager.current_hp + c.hp_change, 0, RunManager.max_hp)
	var gold := c.gold_change
	if c.gamble_win_gold != 0 or c.gamble_lose_gold != 0:
		gold = c.gamble_win_gold if RngManager.event_rng.randf() < c.gamble_chance else c.gamble_lose_gold
	if gold > 0:
		RunManager.add_gold(gold)
	elif gold < 0:
		RunManager.gold = maxi(0, RunManager.gold + gold)
	if c.passion_change != 0:
		RunManager.change_passion(c.passion_change)
	if c.standing_change != 0:
		RunManager.change_realm_standing(RunManager.current_realm_id, c.standing_change)
	if c.card_reward:
		_draft_reward()
	if c.remove_card and RunManager.current_deck.size() > 1:
		RunManager.remove_card_from_deck(_worst_card_index())
	if c.awarded_title_id != &"":
		RunManager.award_title(c.awarded_title_id)
	if c.granted_relic_id != &"":
		var rel := RelicPool.get_relic_by_name(String(c.granted_relic_id))
		if rel and not RunManager.has_relic(rel.relic_name):
			RunManager.add_relic(rel)
	if c.grants_random_relic:
		var picks := RelicPool.get_reward_choices(RngManager.loot_rng, 3,
			RunManager.get_owned_relic_names())
		if not picks.is_empty():
			RunManager.add_relic(picks[0])
	if c.grants_liaison_relic != &"":
		var lp := RelicPool.get_liaison_relic_choices(c.grants_liaison_relic, RngManager.loot_rng, 1,
			RunManager.get_owned_relic_names())
		if not lp.is_empty():
			RunManager.add_relic(lp[0])
	if c.granted_card_id != &"":
		var mem := CardPool.get_memory_card(c.granted_card_id)
		if mem:
			RunManager.add_card_to_deck(mem)
	if c.grants_curse != &"":
		var curse := CardPool.get_curse_card(c.grants_curse)
		if curse:
			RunManager.add_card_to_deck(curse)
	if c.grants_consumable != &"":
		var item := ConsumablePool.get_consumable(c.grants_consumable)
		if item and item.kind != ConsumableData.Kind.STANDING and item.kind != ConsumableData.Kind.QUEST:
			RunManager.add_consumable(item)  # a full pack leaves it behind
	if c.grants_pet != &"":
		RunManager.set_pet(c.grants_pet)
	if c.wakes_relic != &"":
		RunManager.wake_relic_by_name(String(c.wakes_relic))
	if c.grants_combat_boon != &"":
		RunManager.pending_combat_boon = c.grants_combat_boon


func _event_score(c: EventData.EventChoice) -> int:
	# Gates the player cannot meet, an unaffordable cost, a lethal HP hit: a hard no.
	if c.requires_favor == &"folk" and not RunManager.has_folk_favor():
		return -999999
	if c.requires_favor == &"court" and not RunManager.has_court_favor():
		return -999999
	if c.requires_consumable != &"" and not RunManager.has_consumable(c.requires_consumable):
		return -999999
	if c.requires_relic != &"" and not RunManager.has_relic(String(c.requires_relic)):
		return -999999
	if c.gold_change < 0 and RunManager.gold < -c.gold_change:
		return -999998
	if RunManager.current_hp + c.hp_change <= 0:
		return -999997
	# A quest is not played in either walk, and the bot plays to no side's standing.
	if c.arms_quest != &"":
		return -99999
	var hp_frac := float(RunManager.current_hp) / maxf(1.0, RunManager.max_hp)
	var s := 0
	s += 50 if c.card_reward else 0
	s += 15 if c.remove_card else 0
	s += c.gold_change
	if c.gamble_win_gold != 0 or c.gamble_lose_gold != 0:
		s += int(c.gamble_chance * c.gamble_win_gold + (1.0 - c.gamble_chance) * c.gamble_lose_gold)
	s += c.max_hp_change * 3
	s += c.hp_change                 # negative HP hurts
	s += c.passion_change            # a Water build likes + Passion
	# Grants. A title is worth a slot; a relic a good share of a shop's price; an animal what it
	# brings if the player has none (and nothing to swap it for if they do); waking is the whole
	# point of carrying a forgotten relic; a fight is a cost unless the player is healthy.
	if c.awarded_title_id != &"" and not RunManager.earned_title_ids.has(c.awarded_title_id):
		s += 60
	if c.granted_relic_id != &"" or c.grants_random_relic or c.grants_liaison_relic != &"":
		s += 80
	if c.granted_card_id != &"":
		s += 40
	if c.grants_curse != &"":
		s -= 40
	if c.grants_consumable != &"":
		var item := ConsumablePool.get_consumable(c.grants_consumable)
		if item and item.kind in [ConsumableData.Kind.RESTORATIVE, ConsumableData.Kind.COMBAT_BOON] \
				and RunManager.has_consumable_room():
			s += 25
	if c.grants_pet != &"":
		if RunManager.pet_id == &"" and _pet_mode == "auto":
			s += 60 - 5 * maxi(0, _prefer.find(String(c.grants_pet)))
		else:
			s -= 100000  # already travelling with one, or the batch forbids it: leave them with him
	if c.wakes_relic != &"":
		s += 90
	if c.grants_combat_boon != &"":
		s += 20
	if c.starts_combat != &"":
		s += 70 if hp_frac >= 0.6 else -200
	return s


# ============================================================
# CARD SCORING (Water-build draft heuristic)
# ============================================================

func _best_card(choices: Array[CardData]) -> CardData:
	var best: CardData = null
	for c in choices:
		if best == null or _card_score(c) > _card_score(best):
			best = c
	return best


func _card_score(c: CardData) -> int:
	var s := int(c.rarity) * 10
	if c.personality == CardData.PersonalityType.PRIMARY:
		s += 100    # commit to Water
	elif c.personality == CardData.PersonalityType.SECONDARY:
		s -= 40     # off-pole
	elif _grants_block(c):
		s += 55     # glass Water still values a little neutral defense to survive
	return s


## True if a card grants any Block, the survival floor a committed Water drafter still
## reaches for (Shield Wall / Phantom Guard / Bracing Blow), since the Water pole itself
## no longer carries block.
func _grants_block(c: CardData) -> bool:
	for e in c.get_active_effects():
		if e is BlockEffect:
			return true
	return false


func _card_price(c: CardData) -> int:
	match c.rarity:
		CardData.CardRarity.RARE: return 90
		CardData.CardRarity.UNCOMMON: return 60
		_: return 40


## Index of the least-wanted deck card to remove (a basic Strike/Defend first).
func _worst_card_index() -> int:
	for i in RunManager.current_deck.size():
		var n: String = RunManager.current_deck[i].card_name
		if n == "Strike" or n == "Defend":
			return i
	return 0


# ============================================================
# AGGREGATION + REPORT
# ============================================================

func _fresh_agg() -> Dictionary:
	return {
		"runs": 0, "wins": 0, "deaths": [], "end_hp": 0, "hp_lost": 0, "min_p": 0, "max_p": 0,
		"tiers": 0,
		"end_tier": [0, 0, 0, 0, 0],  # HOLLOW..BLAZING
		"boss_hp_sum": 0, "boss_hp_n": 0, "boss_passion_sum": 0,
		"gold_earned": 0, "gold_spent": 0, "gold_end": 0, "deck_size": 0,
		"consumables_used": 0, "pet_at_boss": {}, "forgotten_at_boss": 0, "woken_at_boss": 0,
		"passion_node": [], "passion_node_n": [], "fights": {}, "death_kinds": [], "rooms": {},
	}


func _report(a: Dictionary) -> void:
	var n := float(a["runs"])
	print("\nCLEAR RATE (reached + beat the Act-1 boss): %.0f%% (%d/%d)" % [
		100.0 * a["wins"] / n, a["wins"], a["runs"]])
	if a["deaths"].size() > 0:
		var hist := {}
		for i in a["deaths"].size():
			var f: int = a["deaths"][i]
			# The fixed layout names a floor's room; a map's floor can hold any kind, so the walk names
			# the kind each run met there.
			var where: String = LAYOUT[f - 1] if _fixed else a["death_kinds"][i]
			var key := "%02d %s" % [f, where]
			hist[key] = hist.get(key, 0) + 1
		var keys: Array = hist.keys()
		keys.sort()
		var parts: PackedStringArray = []
		for key in keys:
			parts.append("f%d (%s): %d" % [int(key.substr(0, 2)), key.substr(3), hist[key]])
		print("  deaths by floor: %s" % ", ".join(parts))

	print("\nPER FIGHT (win rate, turns, HP lost average and p90, Passion at the end of the fight):")
	var keys: Array = a["fights"].keys()
	keys.sort()
	for k in keys:
		var fs: Dictionary = a["fights"][k]
		var lost: Array = fs["lost"]
		lost.sort()
		var tot := 0
		for v in lost:
			tot += v
		# A fixed layout's rows are its indexes; a map's are "floor kind", since a floor holds any kind.
		var floor_num: int = k + 1 if _fixed else int(k.substr(0, 2))
		var kind: String = LAYOUT[k] if _fixed else k.substr(3)
		print("  f%-2d %-9s n %3d  win %5.1f%%  turns %4.1f  HP lost avg %4.1f p90 %3d  Passion %+5.1f" % [
			floor_num, kind, fs["n"], 100.0 * fs["wins"] / fs["n"], float(fs["turns"]) / fs["n"],
			float(tot) / maxf(1.0, lost.size()), lost[mini(lost.size() - 1, int(0.9 * lost.size()))],
			float(fs["passion"]) / fs["n"]])

	if not _fixed:
		_report_rooms(a)

	print("\nPASSION ARC (the playtest's main gripe: did it move?):")
	print("  distinct tiers visited / run: %.1f of 5" % (float(a["tiers"]) / n))
	print("  swing per run: avg low %.0f  ->  avg high %.0f" % [
		float(a["min_p"]) / n, float(a["max_p"]) / n])
	var traj: PackedStringArray = []
	for i in a["passion_node"].size():
		traj.append("%+.0f" % (a["passion_node"][i] / maxf(1.0, a["passion_node_n"][i])))
	print("  trajectory after each node: %s" % " ".join(traj))
	if a["boss_hp_n"] > 0:
		print("  Passion at the boss: avg %.0f (%s)" % [
			float(a["boss_passion_sum"]) / a["boss_hp_n"],
			_tier_name(int(round(float(a["boss_passion_sum"]) / a["boss_hp_n"])))])
	var tnames := ["Hollow", "Wavering", "Steady", "Inspired", "Blazing"]
	var parts: PackedStringArray = []
	for t in 5:
		parts.append("%s %d%%" % [tnames[t], int(round(100.0 * a["end_tier"][t] / n))])
	print("  end-of-run tier mix: %s" % ", ".join(parts))

	print("\nHP / SURVIVAL:")
	if a["boss_hp_n"] > 0:
		print("  HP arriving at the boss: avg %.0f / 80" % (float(a["boss_hp_sum"]) / a["boss_hp_n"]))
	print("  HP lost across a run's fights: avg %.1f" % (float(a["hp_lost"]) / n))
	print("  HP at run end (winners incl.): avg %.0f / 80" % (float(a["end_hp"]) / n))

	print("\nECONOMY (playtest: 'no gold spent'):")
	print("  gold earned/run %.0f  ·  spent %.0f  ·  leftover at end %.0f" % [
		float(a["gold_earned"]) / n, float(a["gold_spent"]) / n, float(a["gold_end"]) / n])
	print("  final deck size: avg %.1f cards (started 9)" % (float(a["deck_size"]) / n))
	print("  pack items used per run: avg %.2f" % (float(a["consumables_used"]) / n))

	print("\nTHE NEW LAYERS (at the boss, of the runs that reached it):")
	var reached := maxf(1.0, a["boss_hp_n"])
	var pets: PackedStringArray = []
	for id in a["pet_at_boss"]:
		pets.append("%s %d%%" % [id, int(round(100.0 * a["pet_at_boss"][id] / reached))])
	print("  companion held: %s" % (", ".join(pets) if not pets.is_empty() else "none"))
	print("  forgotten relics still dormant: avg %.2f   woken: avg %.2f" % [
		float(a["forgotten_at_boss"]) / reached, float(a["woken_at_boss"]) / reached])


# ============================================================
# PASSION FLOW (--flow): how Passion moves through the bot's runs
# ============================================================

const POOL_NAMES := ["primary", "secondary", "generic", "other"]
const TIER_NAMES := ["Hollow", "Wavering", "Steady", "Inspired", "Blazing"]
const BAND_NAMES := ["floors 1-5", "floors 6-10", "floors 11+"]


## Which pool each card name belongs to: the keeper's two schools, then the generic pool.
func _index_pools() -> void:
	_pool_of = {}
	_starter_names = {}
	for c in _character.starting_deck:
		_starter_names[c.card_name] = true
	for c in CardPool._build_generic_pool():
		_pool_of[c.card_name] = "generic"
	for c in _character.secondary_cards:
		_pool_of[c.card_name] = "secondary"
	for c in _character.primary_cards:
		_pool_of[c.card_name] = "primary"


func _pool_name(c: CardData) -> String:
	return _pool_of.get(c.card_name, "other")


## One card reward as it was shown: the tier it was shown at, the pool of every card offered, and
## the pool of the pick. Counted by name after the cards are drawn; it draws nothing.
func _note_offer(choices: Array[CardData], picked: CardData) -> void:
	var offered: Array = []
	for c in choices:
		offered.append(_pool_name(c))
	_flow_offers.append({"tier": RunManager.get_passion_tier(), "offered": offered,
		"picked": _pool_name(picked) if picked != null else ""})


## One card reward or shop stock as it was shown: the rarity of every card offered and of every card
## taken. Read off cards already drawn; it draws nothing.
func _note_rarity(src: String, offered: Array, taken: Array) -> void:
	var o: Array = []
	for c in offered:
		o.append(int(c.rarity))
	var t: Array = []
	for c in taken:
		t.append(int(c.rarity))
	_flow_cards.append({"src": src, "floor": _flow_floor, "offered": o, "taken": t})


## The deck as it stands, counted by school (the starting deck's cards by name, the rest by the pool
## they come from) and then by rarity.
func _deck_by_school() -> Dictionary:
	var out := {}
	for c in RunManager.current_deck:
		var school := "starter" if _starter_names.has(c.card_name) else _pool_name(c)
		if not out.has(school):
			out[school] = [0, 0, 0, 0]
		out[school][int(c.rarity)] += 1
	return out


## The floor band a node number falls in: 0 for floors 1 to 5, 1 for 6 to 10, 2 for 11 onward.
func _band(floor_num: int) -> int:
	return 0 if floor_num <= 5 else (1 if floor_num <= 10 else 2)


## Folds one run's rarity counts into the batch's.
func _fold_rarity(fl: Dictionary) -> void:
	if not fl.has("rarity"):
		fl["rarity"] = {"rare_off": [], "rare_taken": [], "first_off": [], "first_taken": [],
			"count": {}, "deck": {}, "deck_n": 0}
	var rr: Dictionary = fl["rarity"]
	var rare := int(CardData.CardRarity.RARE)
	var offered_rares := 0
	var taken_rares := 0
	var first_off := 0
	var first_taken := 0
	for e in _flow_cards:
		var key := "%s|%d" % [e["src"], _band(e["floor"])]
		if not rr["count"].has(key):
			rr["count"][key] = {"events": 0, "offered": [0, 0, 0, 0], "taken": [0, 0, 0, 0]}
		var cnt: Dictionary = rr["count"][key]
		cnt["events"] += 1
		for r in e["offered"]:
			cnt["offered"][r] += 1
			if r == rare:
				offered_rares += 1
				if first_off == 0:
					first_off = e["floor"]
		for r in e["taken"]:
			cnt["taken"][r] += 1
			if r == rare:
				taken_rares += 1
				if first_taken == 0:
					first_taken = e["floor"]
	rr["rare_off"].append(offered_rares)
	rr["rare_taken"].append(taken_rares)
	if first_off > 0:
		rr["first_off"].append(first_off)
	if first_taken > 0:
		rr["first_taken"].append(first_taken)
	if not _flow_boss_deck.is_empty():
		rr["deck_n"] += 1
		for school in _flow_boss_deck:
			if not rr["deck"].has(school):
				rr["deck"][school] = [0, 0, 0, 0]
			for r in 4:
				rr["deck"][school][r] += _flow_boss_deck[school][r]


## Folds one run's tier samples and card rewards into the batch's flow numbers.
func _fold_flow(agg: Dictionary, tier_by_node: Array[int]) -> void:
	if not agg.has("flow"):
		var offered: Array = []
		var picked: Array = []
		for t in 5:
			offered.append({})
			picked.append({})
		agg["flow"] = {"first": {PassionState.Tier.HOLLOW: [], PassionState.Tier.BLAZING: []},
			"crossings": [], "samples": [0, 0, 0, 0, 0], "offers_n": [0, 0, 0, 0, 0],
			"offered": offered, "picked": picked}
	var fl: Dictionary = agg["flow"]
	_fold_rarity(fl)
	for pole in fl["first"]:
		for k in tier_by_node.size():
			if tier_by_node[k] == pole:
				fl["first"][pole].append(k + 1)  # the floor: the sample after node k + 1
				break
	var crossed := 0
	for k in tier_by_node.size():
		fl["samples"][tier_by_node[k]] += 1
		if k > 0 and tier_by_node[k] != tier_by_node[k - 1]:
			crossed += 1
	fl["crossings"].append(crossed)
	for o in _flow_offers:
		var t: int = o["tier"]
		fl["offers_n"][t] += 1
		for p in o["offered"]:
			fl["offered"][t][p] = fl["offered"][t].get(p, 0) + 1
		if o["picked"] != "":
			fl["picked"][t][o["picked"]] = fl["picked"][t].get(o["picked"], 0) + 1


## Nearest-rank percentile of a sorted array of numbers (p in 0..1).
func _pct(sorted: Array, p: float) -> float:
	return float(sorted[clampi(ceili(p * sorted.size()) - 1, 0, sorted.size() - 1)])


## The middle of a sorted array (the mean of the two middle values when the count is even).
func _median(sorted: Array) -> float:
	var n := sorted.size()
	if n % 2 == 1:
		return float(sorted[n / 2])
	return 0.5 * (float(sorted[n / 2 - 1]) + float(sorted[n / 2]))


func _report_flow(a: Dictionary) -> void:
	var n := int(a["runs"])
	var fl: Dictionary = a.get("flow", {})
	print("\nPASSION FLOW: this measures a Water-committing bot (COMMIT_TARGET %d, the shared planning" % COMMIT_TARGET)
	print("  policy, picks by rarity and Water first), not players. Companion mode: %s. %d runs." % [
		_pet_mode, n])
	if fl.is_empty():
		print("  (no runs)")
		return
	print("  Passion is sampled once after each node, so a crossing inside a fight that comes back")
	if _fixed:
		print("  before the fight ends is not seen. Floors are the node numbers of the layout (1..%d)." % LAYOUT.size())
	else:
		print("  before the fight ends is not seen. Floors are the map's floors (1..%d), one room each." % MapGenerator.FLOOR_COUNT)

	print("\n  First floor at a pole tier (of all %d runs; floors among the runs that got there):" % n)
	for pole in [PassionState.Tier.BLAZING, PassionState.Tier.HOLLOW]:
		var floors: Array = fl["first"][pole]
		floors.sort()
		if floors.is_empty():
			print("    %-8s reached in 0%% of runs (0/%d)" % [TIER_NAMES[pole], n])
		else:
			print("    %-8s reached in %.1f%% of runs (%d/%d)   floor: median %.1f  p10 %.0f  p90 %.0f" % [
				TIER_NAMES[pole], 100.0 * floors.size() / n, floors.size(), n, _median(floors),
				_pct(floors, 0.1), _pct(floors, 0.9)])

	var cross: Array = fl["crossings"]
	cross.sort()
	var csum := 0
	for c in cross:
		csum += c
	print("\n  Tier crossings per run (a change of tier between two consecutive samples):")
	print("    mean %.2f   median %.1f   p90 %.0f   max %d" % [
		float(csum) / n, _median(cross), _pct(cross, 0.9), cross[cross.size() - 1]])

	var total := 0
	for t in 5:
		total += fl["samples"][t]
	var parts: PackedStringArray = []
	for t in 5:
		parts.append("%s %.1f%%" % [TIER_NAMES[t], 100.0 * fl["samples"][t] / maxf(1.0, total)])
	print("\n  Share of samples in each tier (%d samples, %.1f a run): %s" % [
		total, float(total) / n, ", ".join(parts)])

	var school_name := {"primary": "%s (primary)" % _character.primary_personality,
		"secondary": "%s (secondary)" % _character.secondary_personality,
		"generic": "generic", "other": "other"}
	for kind in ["offered", "picked"]:
		var heading := "Cards shown in a card reward" if kind == "offered" else "Cards the bot picked"
		print("\n  %s, by pool; overall, then by the tier at the moment of the offer:" % heading)
		print("    %-18s %9s  %s" % ["", "overall", " ".join(PackedStringArray(TIER_NAMES.map(func(s): return "%8s" % s)))])
		var tier_total: Array = [0, 0, 0, 0, 0]
		var all_total := 0
		for t in 5:
			for p in fl[kind][t]:
				tier_total[t] += fl[kind][t][p]
			all_total += tier_total[t]
		for p in POOL_NAMES:
			var overall := 0
			var cells: PackedStringArray = []
			for t in 5:
				var cnt: int = fl[kind][t].get(p, 0)
				overall += cnt
				cells.append("%7.1f%%" % (100.0 * cnt / tier_total[t]) if tier_total[t] > 0 else "       -")
			if p == "other" and overall == 0:
				continue
			print("    %-18s %8.1f%%  %s" % [school_name[p], 100.0 * overall / maxf(1.0, all_total),
				" ".join(cells)])
		var tcells: PackedStringArray = []
		for t in 5:
			tcells.append("%8d" % tier_total[t])
		print("    %-18s %9d  %s" % ["count", all_total, " ".join(tcells)])
	var rewards := 0
	for t in 5:
		rewards += fl["offers_n"][t]
	print("  (%d card rewards, %.1f a run; the shop's wares are counted under RARITY below)" % [rewards, float(rewards) / n])
	_report_rarity(fl, n)


## The rarity read: what the bot is offered and takes, by source and floor band, and the deck at the boss.
func _report_rarity(fl: Dictionary, n: int) -> void:
	var rr: Dictionary = fl.get("rarity", {})
	if rr.is_empty():
		return
	var mult := RunManager.realm_config.reward_rarity_mult if RunManager.realm_config else 1.0
	print("\nRARITY: the same Water-committing bot on %s, not players. A card is offered when it" % (
		"the fixed layout" if _fixed else "the game's own maps"))
	print("  is shown in a card reward or the shop's three card wares, and taken when the bot picks or buys it.")
	print("  The boss gives this walk a relic and no card. The roll is 60% common, 30% uncommon, 10% rare")
	print("  before the realm's multiplier (%.2f here). Floors: 1-5, 6-10, 11 onward." % mult)
	var rare := int(CardData.CardRarity.RARE)
	for kind in ["rare_off", "rare_taken"]:
		var vals: Array = rr[kind]
		vals.sort()
		var sum := 0
		for v in vals:
			sum += v
		print("  Rares %s a run: mean %.2f  median %.1f  p10 %.0f  p90 %.0f" % [
			"offered" if kind == "rare_off" else "taken", float(sum) / n, _median(vals),
			_pct(vals, 0.1), _pct(vals, 0.9)])
	for kind in ["first_off", "first_taken"]:
		var floors: Array = rr[kind]
		floors.sort()
		var label := "offered" if kind == "first_off" else "taken"
		if floors.is_empty():
			print("  First rare %s: in 0 of %d runs" % [label, n])
		else:
			print("  First rare %s: in %d of %d runs, floor median %.1f  p10 %.0f  p90 %.0f" % [
				label, floors.size(), n, _median(floors), _pct(floors, 0.1), _pct(floors, 0.9)])
	print("\n  Share of each rarity, offered then taken, by source and floor band:")
	print("    %-14s %6s | %5s  %9s %6s %6s | %5s  %9s %6s %6s" % ["", "offers", "cards", "common", "unc.", "rare",
		"taken", "common", "unc.", "rare"])
	for src in ["reward", "shop"]:
		var rows: Array = []
		for b in 3:
			rows.append([BAND_NAMES[b], rr["count"].get("%s|%d" % [src, b], null)])
		var all := {"events": 0, "offered": [0, 0, 0, 0], "taken": [0, 0, 0, 0]}
		for row in rows:
			if row[1] != null:
				all["events"] += row[1]["events"]
				for r in 4:
					all["offered"][r] += row[1]["offered"][r]
					all["taken"][r] += row[1]["taken"][r]
		rows.append(["all floors", all])
		for row in rows:
			var c = row[1]
			var label := "%s %s" % [src, row[0]]
			if c == null or c["events"] == 0:
				print("    %-14s %6d |" % [label, 0])
				continue
			var off: Array = c["offered"]
			var tak: Array = c["taken"]
			var off_n: int = off[1] + off[2] + off[3]
			var tak_n: int = tak[1] + tak[2] + tak[3]
			print("    %-14s %6d | %5d  %8.1f%% %5.1f%% %5.1f%% | %5d  %8.1f%% %5.1f%% %5.1f%%" % [
				label, c["events"], off_n, 100.0 * off[1] / maxf(1.0, off_n), 100.0 * off[2] / maxf(1.0, off_n),
				100.0 * off[rare] / maxf(1.0, off_n), tak_n, 100.0 * tak[1] / maxf(1.0, tak_n),
				100.0 * tak[2] / maxf(1.0, tak_n), 100.0 * tak[rare] / maxf(1.0, tak_n)])
	var deck_n: int = rr["deck_n"]
	if deck_n == 0:
		print("\n  Deck as the boss opens: no run reached the boss")
		return
	print("\n  Deck as the boss opens, cards a run by school and rarity (%d runs that reached it):" % deck_n)
	print("    %-22s %8s %7s %9s %6s %7s" % ["", "starter", "common", "uncommon", "rare", "total"])
	var school_name := {"starter": "starter", "primary": "%s (primary)" % _character.primary_personality,
		"secondary": "%s (secondary)" % _character.secondary_personality, "generic": "generic", "other": "other"}
	var tot := [0, 0, 0, 0]
	for school in ["starter", "primary", "secondary", "generic", "other"]:
		var d: Array = rr["deck"].get(school, [0, 0, 0, 0])
		var row_total: int = d[0] + d[1] + d[2] + d[3]
		if school == "other" and row_total == 0:
			continue
		for r in 4:
			tot[r] += d[r]
		print("    %-22s %8.2f %7.2f %9.2f %6.2f %7.2f" % [school_name[school], float(d[0]) / deck_n,
			float(d[1]) / deck_n, float(d[2]) / deck_n, float(d[3]) / deck_n, float(row_total) / deck_n])
	print("    %-22s %8.2f %7.2f %9.2f %6.2f %7.2f" % ["deck", float(tot[0]) / deck_n, float(tot[1]) / deck_n,
		float(tot[2]) / deck_n, float(tot[3]) / deck_n, float(tot[0] + tot[1] + tot[2] + tot[3]) / deck_n])


## The generated walk's rooms: how many of each kind a run met on average, counting every run (a run
## that died stops where it fell). A Mystery counts as the kind it rolled; a fight an event started
## is counted under the event, not here.
func _report_rooms(a: Dictionary) -> void:
	var n := maxf(1.0, a["runs"])
	var order := ["combat", "elite", "boss", "event", "plea", "huntsman", "record", "sword", "rest",
		"shop", "skipped", "nothing"]
	var parts: PackedStringArray = []
	var total := 0
	for kind in order:
		var count: int = a["rooms"].get(kind, 0)
		total += count
		if count > 0 or kind in ["combat", "elite", "boss", "event", "rest", "shop"]:
			parts.append("%s %.2f" % [kind, count / n])
	print("\nROOMS A RUN (the route's rooms by kind, average over all %d runs; %.2f rooms a run):" % [
		a["runs"], total / n])
	print("  %s" % ", ".join(parts))


func _tier_name(v: int) -> String:
	return PassionState.tier_name(RunManager.get_passion_tier_for_value(v))


# ============================================================
# CHARACTER (mirrors the real Emo Hybrid; shares CardPool pools)
# ============================================================

func _build_emo_hybrid() -> CharacterData:
	return CharacterPool.build_emo_hybrid()
