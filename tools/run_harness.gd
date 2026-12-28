extends Node
## Run-layer balance harness: the whole-run companion to combat_harness.
##
## Walks Act 1 with the REAL systems: the game's own map from MapGenerator (built under a pledge, as
## the realm-entry scene applies it), a route up it drawn from a generator of the harness's own, and
## each room opened by the rules the screens ask: RoomRules for the room, EventResolver and
## SpecialEvents for an event page and the fight it starts, ShopStock for a stall, RewardOffers for the
## offers, the shared HarnessCombat policy over the real CombatEngine for a fight, and RunManager
## state (HP / gold / Passion / deck / pack / companion / titles) PERSISTING across nodes exactly as in
## a real run. What is left here is one player's choices (which door, which choice of a page, which
## ware, which card) and the reports; a rule of the game is asked of the game, never copied.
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
##
## A run on the game's maps opens as a returning player's does: one liaison sees it off, chosen by the
## event stream's coin, and it carries that liaison's gift.
##
## The route is drawn from a generator seeded by the run's seed alone, so it costs no draw from any
## game stream and a seed walks the same route in every variant of a sweep. It does not seek anything:
## a questline's payoff is met only when the seeded route passes it.
##
## MODEL of a Water-committing player (the shared planning policy); sets bands; playtest finalizes.

const MAX_TURNS := 60
const COMMIT_TARGET := 50

## What the keeper does with a quest plea when a page offers it: accepts, at a relic's worth like the
## other grants.
const QUEST_WORTH := 80
## What the keeper thinks of leaving the village's cup where the raiders will find it, over drawing
## on them without it: the fight opens with Poison on every raider.
const CUP_WORTH := 15

## The shop screen's own script, read for the one thing a stall does that is not the stock: its
## keeper's greeting is drawn from the loot stream (see visit_shop).
const SHOP_SCREEN := preload("res://scenes/shop/shop_scene.gd")

## Titles, best first, for the two slots: the harness wears the best it has earned.
const TITLE_PREFERENCE: Array[StringName] = [
	&"swords_bearer", &"the_unfading", &"the_compassionate", &"the_merciful", &"camelots_champion",
	&"king_of_camelot", &"peoples_champion", &"the_gracious", &"the_calculating",
	&"outlander_of_camelot",
]

var _cbt := HarnessCombat.new()
var _character: CharacterData
var _aborted := false  # set when a combat passes the memory ceiling

## A tool that walks runs itself (combat_harness --verify) hands over its planner and sets this before
## the harness enters the tree: _ready then reads no argument, prints nothing and quits nothing, and the
## tool calls walk_sampled for each run it wants. The planner is the tool's own, so the fights it checks
## are counted where the tool reads them.
var driven := false

## Whose choices a driven walk makes: "water" (the harness's own player, committed to Water at +50),
## "physical" (committed to Physical at -50, drafting that school) or "random" (committed to nothing,
## taking offers and relics at random from a generator of the walk's own). Only a driven walk changes it.
var _player := "water"
var _sampler_rng: RandomNumberGenerator = null  # the "random" player's choices; no game stream

var _runs := 100
var _seed_base := 0
var _daily_seed := 0
var _pet_mode := "auto"
var _prefer: Array = ["hound", "hawk", "ferret"]
var _force_relic := ""
var _force_title: StringName = &""
var _sweep := ""
var _flow := false  # --flow: add the PASSION FLOW section (a read: it draws from no stream)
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
	if driven:
		_character = _build_emo_hybrid()
		return
	_read_args()
	if _bad_arg:
		get_tree().quit(1)
		return
	print("\n===============================================================")
	print(" Mythworn RUN harness: %d runs, Act 1 on the game's own maps (%d floors), a seeded %s route" % [
		_runs, MapGenerator.FLOOR_COUNT, _route])
	print(" realm config: pledge %s   seeds: %d..%d%s   companion: %s%s%s" % [
		_pledge, _seed_base, _seed_base + _runs - 1,
		"   (daily seed %d)" % _daily_seed if _daily_seed > 0 else "", _pet_mode,
		"   relic: %s" % _force_relic if _force_relic != "" else "",
		"   title: %s" % _force_title if _force_title != &"" else ""])
	print(" A player always pledges at the realm's gate: the court and folk numbers are the ones to read;")
	print(" neutral takes no pledge. Each run opens as a returning player's does, with one liaison's gift.")
	print(" Events, the fights they start, shops and quests are the game's own rules (EventResolver,")
	print(" SpecialEvents, ShopStock, RewardOffers); the keeper's choices are the bot's. The route does not")
	print(" seek a questline's payoff, so a quest pays off only when the seeded route passes it.")
	print(" The keeper takes whatever item a page hands over, buys no provision it cannot use, and drops a")
	print(" standing item from the pack only to make room for one it wants. Titles change at a rest only.")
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
		elif a.begins_with("--fixed"):
			print("unknown argument '%s' (the fixed layout is gone: the harness walks the game's own maps)" % a)
			_bad_arg = true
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
# DRIVEN BY ANOTHER TOOL
# ============================================================

## Hands the harness the planner a driving tool reads its counts from, and marks it driven. Called
## before the harness enters the tree, since _ready is what a driven harness skips.
func drive_with(planner: HarnessCombat) -> void:
	_cbt = planner
	driven = true


## One run for a tool that drives the walk: the walk a batch takes, under this pledge, played by this
## player ("water", "physical" or "random"), each fight checked by the planner it was handed. Returns
## false once a combat has passed the memory ceiling.
func walk_sampled(seed_val: int, pledge: String, player: String) -> bool:
	_pledge = pledge
	_player = player
	_sampler_rng = RandomNumberGenerator.new()
	_sampler_rng.seed = hash("%d|sampler" % seed_val)
	_walk_run(seed_val, _fresh_agg(), "auto", "", &"")
	return not _aborted


## The Passion the player holds toward: Water's +50, Physical's -50, nothing for the random player.
func _target() -> int:
	match _player:
		"physical":
			return -COMMIT_TARGET
		"random":
			return 0
	return COMMIT_TARGET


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
		"woken_at_boss": 0, "rooms": {}, "quests_met": {},
		"bought": {"relics": 0, "provisions": 0, "cards": 0}}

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
	# Each questline the run armed: whether its payoff room was met, and whether the beat after the
	# fight was reached (the quest is marked complete where that beat is built).
	for quest in RunManager.active_quests:
		if not agg["quests"].has(quest):
			agg["quests"][quest] = {"armed": 0, "met": 0, "won": 0}
		agg["quests"][quest]["armed"] += 1
		agg["quests"][quest]["met"] += 1 if _st["quests_met"].has(quest) else 0
		agg["quests"][quest]["won"] += 1 if RunManager.is_quest_completed(quest) else 0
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
	for ware in _st["bought"]:
		agg["bought"][ware] += _st["bought"][ware]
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
		var key = f["index"]  # the "floor kind" label (_room_key)
		if not agg["fights"].has(key):
			agg["fights"][key] = {"n": 0, "wins": 0, "turns": 0, "lost": [], "passion": 0}
		var fs: Dictionary = agg["fights"][key]
		fs["n"] += 1
		fs["wins"] += 1 if f["won"] else 0
		fs["turns"] += f["turns"]
		fs["lost"].append(f["lost"])
		fs["passion"] += f["passion"]


# ============================================================
# THE WALK: the game's own map
# ============================================================

## What the bot does after every node: use a restorative if it is hurt, sample Passion. Returns true
## when the run is over (a death, or the memory ceiling).
func _after_node() -> bool:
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


## An event room, as the event screen's visit goes: the rules say which event the room opens (the
## pending special one, a beat pinned to this visit, or a filtered draw that is recorded), and the page
## is played to its end. A payoff room of an armed questline is noted as met.
func _play_event(floor_num: int) -> void:
	var visit := EventResolver.for_visit()
	var special: StringName = visit["special"]
	var kind := "event" if special == &"" else _special_kind(special)
	_count_room(kind)
	for quest in RunManager.active_quests:
		if special != &"" and RoomRules.ambush_event(quest) == special:
			_st["quests_met"][quest] = true
	if not _play_page(visit["event"], special == &"sword_in_stone", _room_key(floor_num, kind)):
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
	if special == RoomRules.ambush_event(&"raiders"):
		return "lair"
	if special == RoomRules.ambush_event(&"campfire"):
		return "cache"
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
	var hp_before := RunManager.current_hp
	if _cbt.verify_on:
		_cbt.verify_where = "%s player, %s pledge, run seed %d, %s" % [_player, _pledge,
			RngManager.run_seed, str(node_index)]
	var pack_before := RunManager.consumables.size()
	# The run's own cards, as the fight screen hands them over, not copies: The Name I Gave Myself
	# draws one fewer each time it is played, and it forgets on the deck's own card.
	eng.start_combat(RunManager.current_deck, RunManager.current_hp, RunManager.max_hp, enemies)

	var guard := 0
	while eng.phase == CombatEngine.Phase.PLAYER_TURN and eng.turn_number < MAX_TURNS:
		guard += 1
		if guard > 400:
			break
		_cbt.play_turn(eng, _player != "random", _target())  # a pole player; the random one commits to nothing
		if eng.phase != CombatEngine.Phase.PLAYER_TURN:
			break
		var predicted := {}
		if _cbt.verify_on:
			predicted = _cbt.verify_enemy_turn_before(eng, _player != "random", _target())
		eng.end_player_turn()
		if _cbt.verify_on:
			_cbt.verify_enemy_turn_after(eng, predicted)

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


## Takes the relic the bot would from an offer: the first, unless it fights the modeled build.
func _take_relic(choices: Array[RelicData]) -> void:
	if _player == "random" and not choices.is_empty():
		RunManager.add_relic(choices[_sampler_rng.randi_range(0, choices.size() - 1)])
		return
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
	if _player == "random":
		return false  # it commits to no pole, so no relic works against one
	return r.trigger == RelicData.RelicTrigger.ON_TURN_START \
		and r.effect == RelicData.RelicEffect.GAIN_PASSION \
		and signi(r.value) != signi(_target())


# ============================================================
# NON-COMBAT NODE POLICIES
# ============================================================

## Takes the card the bot would from an offer, noting the offer for the flow report.
func _take_card(choices: Array[CardData]) -> void:
	var best := _best_card(choices)
	if _flow:
		_note_offer(choices, best)
		_note_rarity("reward", choices, [best] if best != null else [])
	if best != null:
		RunManager.add_card_to_deck(best)


## Rest: the keeper wears the best titles it has earned (a rest site is where the game lets them be
## changed), then heals if wounded, otherwise upgrades the costliest un-upgraded card. The People's
## Champion gets both from one rest, if it was worn on the way in: the rest screen reads it as it opens.
func _rest_action() -> void:
	var takes_both := RunManager.get_title_passive_total(TitleData.EffectType.REST_TAKES_BOTH) > 0
	_equip_best_titles()
	if takes_both or RunManager.current_hp < int(0.6 * RunManager.max_hp):
		RunManager.heal(RoomRules.rest_heal_ask())
		if not takes_both:
			return
	var best: CardData = null
	for c in RunManager.current_deck:
		if c.upgraded:
			continue
		if best == null or c.energy_cost > best.energy_cost:
			best = c
	if best != null:
		best.upgrade_card()
	elif not takes_both:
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


## A stall as the shop screen opens it: the stock the rules roll (the cards, artifacts and provisions
## with each one's price, the discount of the worn titles in them), and then the keeper's greeting,
## which the screen draws from the loot stream to pick one of its lines. The draw is spent here as the
## screen spends it, off the screen's own list, so what the loot stream gives after a shop is what
## the game gives; the line itself is not read.
static func visit_shop() -> ShopStock.Stock:
	var stock := ShopStock.roll()
	RngManager.loot_rng.randi_range(0, SHOP_SCREEN.SHOPKEEPER_GREETINGS.size() - 1)
	return stock


## Shop: buy the best affordable relic first (the high-value purchase), then the provisions it can
## use, then up to two cards, each at the price the stall asks. Returns gold spent.
func _shop_action() -> int:
	var stock := visit_shop()
	var spent := 0
	for relic in stock.relics:
		if _relic_against_commit(relic):
			continue
		var price: int = stock.relic_prices[relic]
		if RunManager.gold >= price:
			RunManager.add_gold(-price)
			spent += price
			RunManager.add_relic(relic)
			_st["bought"]["relics"] += 1
			break  # one relic per shop is plenty
	for item in stock.consumables:
		if not _usable(item):
			continue  # the bot plays to no side's standing and no quest, so these would serve nothing
		var price: int = stock.consumable_prices[item]
		if RunManager.gold >= price and _make_room_for(item):
			RunManager.add_gold(-price)
			spent += price
			RunManager.add_consumable(item)
			_st["bought"]["provisions"] += 1
	var wares := stock.cards.duplicate()
	if _player == "random":
		RngManager.shuffle(wares, _sampler_rng)
	else:
		wares.sort_custom(func(a, b): return _card_score(a) > _card_score(b))
	var bought := 0
	var taken: Array[CardData] = []
	for ware in wares:
		if bought >= 2:
			break
		var price: int = stock.card_prices[ware]
		if RunManager.gold >= price:
			RunManager.add_gold(-price)
			spent += price
			RunManager.add_card_to_deck(ware)
			bought += 1
			_st["bought"]["cards"] += 1
			taken.append(ware)
	if _flow:
		_note_rarity("shop", wares, taken)
	return spent


## True for an item the bot can use: a restorative or a boon for a fight. A standing shift serves a
## side the bot does not play to, and a quest item only the quest that asked for it.
func _usable(item: ConsumableData) -> bool:
	return item != null and item.kind in [ConsumableData.Kind.RESTORATIVE, ConsumableData.Kind.COMBAT_BOON]


## The standing item in the pack, if there is one: the one thing the bot throws away.
func _spare_item() -> ConsumableData:
	for held in RunManager.consumables:
		if held.kind == ConsumableData.Kind.STANDING:
			return held
	return null


## Whether a pack slot is free for an item, throwing away a standing item to free one as a player may.
## Answers false and changes nothing when there is no room to be had.
func _make_room_for(item: ConsumableData) -> bool:
	if RunManager.has_consumable_room():
		return true
	var spare := _spare_item()
	return spare != null and _usable(item) and RunManager.discard_consumable(spare)


# ============================================================
# EVENTS: the game's pages, played by a value heuristic
# ============================================================

## The page the keeper turns over once no choice is left to take (a page's own chain is short; this
## only keeps a malformed one from looping).
const PAGE_LIMIT := 12


## One event page played to its end, in the order the event screen plays it. The keeper picks a choice
## from the ones the rules leave open. A choice that starts a fight pays what it costs first, the fight
## is fought from what the rules left pending, and the page it returns to is asked of the rules again.
## Any other choice is rolled (a wager, a relic found), the item it hands over goes in the pack, its
## effects are applied, and then one follow-up: a card offer, else a card removal, else the next beat
## of the page. `take_fight` sends the keeper to the choice that starts a fight (the stone's guardian).
## Returns false when the keeper has fallen, in a fight or of what a choice cost.
func _play_page(ev: EventData, take_fight: bool, key: String) -> bool:
	var pages := 0
	while ev != null and pages < PAGE_LIMIT:
		pages += 1
		var choice := _pick_choice(ev, take_fight)
		take_fight = false
		if choice == null:
			return true
		if choice.starts_combat != &"":
			EventResolver.pay_fight_costs(choice)
			if not EventResolver.start_fight(choice.starts_combat):
				return true
			var enemies: Array[EnemyData] = RunManager.pending_enemies.duplicate()
			RunManager.pending_enemies.clear()
			if not _run_combat(enemies, key)["won"]:
				return false
			RunManager.pending_event_combat = false
			ev = EventResolver.for_visit()["event"]
			continue
		EventResolver.roll_choice(choice)
		if choice.grants_consumable != &"":
			_take_item(ConsumablePool.get_consumable(choice.grants_consumable))
		EventResolver.apply_effects(choice)
		if RunManager.current_hp <= 0:
			return false
		if choice.card_reward:
			_take_card(RewardOffers.school_card_choices(choice.card_reward_school))
			return true
		if choice.remove_card:
			if RunManager.current_deck.size() > 1:
				RunManager.remove_card_from_deck(_worst_card_index())
			return true
		ev = SpecialEvents.build(choice.next_event_id) if choice.next_event_id != &"" else null
	return true


## The best-scoring choice of a page among the ones the rules leave open, the first of equals; null
## when none is open.
func _pick_choice(ev: EventData, take_fight: bool) -> EventData.EventChoice:
	var best: EventData.EventChoice = null
	var best_score := 0
	for choice in ev.choices:
		if EventResolver.missing_for(choice) != &"":
			continue
		var s := _event_score(choice)
		if take_fight and choice.starts_combat != &"":
			s += 100000
		if best == null or s > best_score:
			best_score = s
			best = choice
	return best


## What an item a page hands over becomes: it goes in the pack, whatever its kind. A full pack leaves
## the new thing behind (the keeper's answer to the swap prompt) unless it is one the keeper can use
## and the pack holds a standing item to throw away for it.
func _take_item(item: ConsumableData) -> void:
	if item != null and _make_room_for(item):
		RunManager.add_consumable(item)


func _event_score(c: EventData.EventChoice) -> int:
	# A lethal HP hit, when a fight does not clamp it (a wound before a fight leaves 1 HP): a hard no.
	if c.starts_combat == &"" and RunManager.current_hp + c.hp_change <= 0:
		return -999997
	var hp_frac := float(RunManager.current_hp) / maxf(1.0, RunManager.max_hp)
	var s := 0
	s += 50 if c.card_reward else 0
	s += 15 if c.remove_card else 0
	s += c.gold_change
	if c.gamble_win_gold != 0 or c.gamble_lose_gold != 0:
		s += int(c.gamble_chance * c.gamble_win_gold + (1.0 - c.gamble_chance) * c.gamble_lose_gold)
	s += c.max_hp_change * 3
	s += c.hp_change                 # negative HP hurts
	s += c.passion_change * signi(_target())  # a Water build likes + Passion, a Physical one - Passion
	# Grants. A title is worth a slot; a relic a good share of a shop's price; an animal what it
	# brings if the player has none (and nothing to swap it for if they do); waking is the whole
	# point of carrying a forgotten relic; a fight is a cost unless the player is healthy; a quest
	# is taken up at a relic's worth.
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
		if _usable(item) and (RunManager.has_consumable_room() or _spare_item() != null):
			s += 25
	if c.arms_quest != &"":
		s += QUEST_WORTH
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
		if c.spends_consumable != &"":
			s += CUP_WORTH  # the village's cup left for the raiders: they open the fight poisoned
	return s


# ============================================================
# CARD SCORING (Water-build draft heuristic)
# ============================================================

func _best_card(choices: Array[CardData]) -> CardData:
	if _player == "random" and not choices.is_empty():
		return choices[_sampler_rng.randi_range(0, choices.size() - 1)]
	var best: CardData = null
	for c in choices:
		if best == null or _card_score(c) > _card_score(best):
			best = c
	return best


func _card_score(c: CardData) -> int:
	var s := int(c.rarity) * 10
	var own := CardData.PersonalityType.PRIMARY if _target() >= 0 else CardData.PersonalityType.SECONDARY
	if c.personality == own:
		s += 100    # commit to the pole: Water, or Physical for the driven Physical player
	elif c.personality == CardData.PersonalityType.PRIMARY or c.personality == CardData.PersonalityType.SECONDARY:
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
		"quests": {}, "bought": {"relics": 0, "provisions": 0, "cards": 0},
	}


func _report(a: Dictionary) -> void:
	var n := float(a["runs"])
	print("\nCLEAR RATE (reached + beat the Act-1 boss): %.0f%% (%d/%d)" % [
		100.0 * a["wins"] / n, a["wins"], a["runs"]])
	if a["deaths"].size() > 0:
		var hist := {}
		for i in a["deaths"].size():
			var f: int = a["deaths"][i]
			# A map's floor can hold any kind of room, so the report names the kind each run met there.
			var key := "%02d %s" % [f, a["death_kinds"][i]]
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
		# The rows are "floor kind", since a floor holds any kind of room.
		var floor_num: int = int(k.substr(0, 2))
		var kind: String = k.substr(3)
		print("  f%-2d %-9s n %3d  win %5.1f%%  turns %4.1f  HP lost avg %4.1f p90 %3d  Passion %+5.1f" % [
			floor_num, kind, fs["n"], 100.0 * fs["wins"] / fs["n"], float(fs["turns"]) / fs["n"],
			float(tot) / maxf(1.0, lost.size()), lost[mini(lost.size() - 1, int(0.9 * lost.size()))],
			float(fs["passion"]) / fs["n"]])

	_report_rooms(a)
	_report_quests(a)

	print("\nPASSION ARC (the playtest's main gripe: did it move?):")
	print("  distinct tiers visited / run: %.1f of %d" % [float(a["tiers"]) / n, PassionState.Tier.size()])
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
		print("  HP arriving at the boss: avg %.0f / %d" % [
			float(a["boss_hp_sum"]) / a["boss_hp_n"], _character.max_health])
	print("  HP lost across a run's fights: avg %.1f" % (float(a["hp_lost"]) / n))
	print("  HP at run end (winners incl.): avg %.0f / %d" % [
		float(a["end_hp"]) / n, _character.max_health])

	print("\nECONOMY (playtest: 'no gold spent'):")
	print("  gold earned/run %.0f  ·  spent %.0f  ·  leftover at end %.0f" % [
		float(a["gold_earned"]) / n, float(a["gold_spent"]) / n, float(a["gold_end"]) / n])
	print("  bought in shops a run: relics %.2f, provisions %.2f, cards %.2f" % [
		float(a["bought"]["relics"]) / n, float(a["bought"]["provisions"]) / n,
		float(a["bought"]["cards"]) / n])
	print("  final deck size: avg %.1f cards (started %d)" % [
		float(a["deck_size"]) / n, _character.starting_deck.size()])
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
	print("\nRARITY: the same Water-committing bot on the game's own maps, not players. A card is offered when it")
	print("  is shown in a card reward or the shop's %d card wares, and taken when the bot picks or buys it." % ShopStock.CARD_COUNT)
	print("  The boss gives this walk a relic and no card. The roll is the card pool's, scaled by the")
	print("  realm's multiplier (%.2f here). Floors: 1-5, 6-10, 11 onward." % mult)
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
		"shop", "lair", "cache", "skipped", "nothing"]
	# A questline's payoff room, or any other special event the rules route to, is listed after them.
	var others: Array = a["rooms"].keys().filter(func(kind): return not order.has(kind))
	others.sort()
	order.append_array(others)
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


## The questlines the runs armed: how many runs armed each, how many met its payoff room (the route
## does not seek it, so only a route that passes it does) and how many won the fight and reached the
## beat after it.
func _report_quests(a: Dictionary) -> void:
	print("\nQUESTS (the keeper accepts a plea at a relic's worth; the route does not seek the payoff):")
	if a["quests"].is_empty():
		print("  no run armed one")
		return
	var ids: Array = a["quests"].keys()
	ids.sort()
	for quest in ids:
		var q: Dictionary = a["quests"][quest]
		print("  %-9s armed in %3d of %d runs, met in %3d, won in %3d" % [
			quest, q["armed"], a["runs"], q["met"], q["won"]])


func _tier_name(v: int) -> String:
	return PassionState.tier_name(RunManager.get_passion_tier_for_value(v))


# ============================================================
# CHARACTER (mirrors the real Emo Hybrid; shares CardPool pools)
# ============================================================

func _build_emo_hybrid() -> CharacterData:
	return CharacterPool.build_emo_hybrid()
