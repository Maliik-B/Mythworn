class_name RunSave
## The run save: one file beside the profile, written each time the player arrives on the map and
## again as they step onto a node, and erased when the run ends. A continued run is the same run:
## the random streams and the encounter memory are saved with it, so it rolls what it would have
## rolled. Quitting inside a room loses only that room, which opens again from its start.
##
## The file is a ConfigFile (the profile's format), which keeps the streams' 64-bit states exact.
## Everything in it is a plain value: cards, relics, titles and the rest are saved by name and
## rebuilt from the game's own registries, so the file never holds an object. RunManager gathers
## and applies its own fields (save_state / restore_state); this script owns the file, the version,
## the map and config codecs, and the check that refuses a bad file whole before any of it is used.

const VERSION := 1
const DEFAULT_PATH := "user://run.cfg"
const SECTION := "save"
## The only keeper so far. CharacterData gets an id of its own when a second one lands.
const CHARACTER_ID := "emo_hybrid"

enum Status { NONE, OK, CORRUPT, OTHER_VERSION }

## Where the save lives. The roster test points it at a file of its own.
static var path := DEFAULT_PATH

## Every top-level field of a saved run and the type it must have. A float field also takes an int.
const FIELDS := {
	"character": TYPE_STRING,
	"deck": TYPE_ARRAY,
	"relics": TYPE_ARRAY,
	"consumables": TYPE_ARRAY,
	"pet": TYPE_STRING,
	"gold": TYPE_INT,
	"act": TYPE_INT,
	"hp": TYPE_INT,
	"max_hp": TYPE_INT,
	"passion": TYPE_INT,
	"map": TYPE_DICTIONARY,
	"room_open": TYPE_BOOL,
	"realm": TYPE_STRING,
	"visited": TYPE_ARRAY,
	"config": TYPE_DICTIONARY,
	"home": TYPE_DICTIONARY,
	"last_crossing": TYPE_DICTIONARY,
	"realm_memory": TYPE_DICTIONARY,
	"ordinary_event_count": TYPE_INT,
	"scripted_event_schedule": TYPE_DICTIONARY,
	"pending_map_boon": TYPE_STRING,
	"pending_combat_boon": TYPE_STRING,
	"pending_skip_node": TYPE_BOOL,
	"elapsed": TYPE_INT,
	"stats": TYPE_DICTIONARY,
	"titles": TYPE_DICTIONARY,
	"excalibur_mode": TYPE_INT,
	"thurible_mode": TYPE_INT,
	"philosophy_id": TYPE_STRING,
	"philosophy_strength_tier": TYPE_INT,
	"together_subchoice": TYPE_STRING,
	"kings_reputation": TYPE_FLOAT,
	"last_btk_score": TYPE_FLOAT,
	"last_btk_tier": TYPE_INT,
	"has_abdicated": TYPE_BOOL,
	"standing": TYPE_DICTIONARY,
	"quests": TYPE_DICTIONARY,
	"rng": TYPE_DICTIONARY,
	"encounters": TYPE_DICTIONARY,
}

const NODE_FIELDS := {
	"floor": TYPE_INT, "column": TYPE_INT, "type": TYPE_INT, "next": TYPE_ARRAY, "visited": TYPE_BOOL,
	"weakened": TYPE_BOOL, "giver": TYPE_STRING, "payoff": TYPE_STRING, "scripted": TYPE_STRING,
	"crossing": TYPE_STRING, "jx": TYPE_FLOAT, "jy": TYPE_FLOAT,
}

const CONFIG_FIELDS := {
	"route_id": TYPE_STRING, "enemy_difficulty_mult": TYPE_FLOAT, "shop_price_mult": TYPE_FLOAT,
	"elite_frequency_mult": TYPE_FLOAT, "elite_weaken": TYPE_BOOL, "reward_rarity_mult": TYPE_FLOAT,
	"map_boon": TYPE_STRING, "passion_shift": TYPE_INT, "standing_init": TYPE_INT,
}

const RNG_FIELDS := ["run_seed", "deck_state", "enemy_state", "loot_state", "event_state", "map_state"]


static func exists() -> bool:
	_finish_interrupted_write()
	return FileAccess.file_exists(path)


## Writes the run as it stands. The file is written whole beside the save, and only then does it take
## the save's place, so a close in the middle of a write leaves the last good save (or, closed in the
## instant between the two, the new one waiting beside it, which the next read takes up). Returns false
## if nothing was written. A headless run of the game's tools never writes the player's own save.
static func write() -> bool:
	if writes_held():
		return false
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "version", VERSION)
	cfg.set_value(SECTION, "run", RunManager.save_state())
	var temp := path + ".tmp"
	if cfg.save(temp) != OK:
		push_warning("RunSave: could not write %s" % temp)
		return false
	if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
		push_warning("RunSave: could not replace %s" % path)
		return false
	if DirAccess.rename_absolute(temp, path) != OK:
		push_warning("RunSave: could not move %s into place" % temp)
		return false
	return true


## True in a headless run of the game's tools, which never write the player's own save.
static func writes_held() -> bool:
	return path == DEFAULT_PATH and DisplayServer.get_name() == "headless"


static func erase() -> void:
	for p in [path, path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


## A write cut off after the old save was removed leaves the new one, whole, under its temporary name.
static func _finish_interrupted_write() -> void:
	var temp := path + ".tmp"
	if not FileAccess.file_exists(path) and FileAccess.file_exists(temp):
		DirAccess.rename_absolute(temp, path)


## Reads the save without touching the running game: {"status": Status, "reason": why it was
## refused, "run": the saved run when it can be continued}. Any fault in the file is a refusal,
## never an error: a file that will not parse, a version this build does not write, a field
## missing or of the wrong type, or a name the game no longer has.
static func read() -> Dictionary:
	if not exists():
		return {"status": Status.NONE, "reason": "", "run": {}}
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return _refused(Status.CORRUPT, "the file does not parse")
	if not cfg.has_section_key(SECTION, "version") or not cfg.has_section_key(SECTION, "run"):
		return _refused(Status.CORRUPT, "the file has no version or no run")
	var version = cfg.get_value(SECTION, "version")
	if typeof(version) != TYPE_INT:
		return _refused(Status.CORRUPT, "the file has no version")
	if version != VERSION:
		return _refused(Status.OTHER_VERSION, "the file is version %d, and this build reads %d" % [version, VERSION])
	var run = cfg.get_value(SECTION, "run")
	if typeof(run) != TYPE_DICTIONARY:
		return _refused(Status.CORRUPT, "the file holds no run")
	var why := check(run)
	if why != "":
		return _refused(Status.CORRUPT, why)
	return {"status": Status.OK, "reason": "", "run": run}


static func _refused(status: Status, reason: String) -> Dictionary:
	return {"status": status, "reason": reason, "run": {}}


# ============================================================
# The check
# ============================================================

## Why a saved run cannot be used, or "" if it can. Every field's type and every name in it is
## checked before anything is applied, so a bad file is refused whole and the running game is
## never left half loaded.
static func check(run: Dictionary) -> String:
	var why := _fields(run, FIELDS, "")
	if why != "":
		return why
	if run["character"] != CHARACTER_ID:
		return "no keeper is called %s" % run["character"]
	if run["hp"] < 1 or run["max_hp"] < 1 or run["hp"] > run["max_hp"]:
		return "the HP is out of range"
	if run["act"] < 1:
		return "the act is out of range"
	if not RealmRegistry.has_realm(StringName(run["realm"])):
		return "no realm is called %s" % run["realm"]
	why = _check_deck(run["deck"])
	if why != "":
		return why
	for relic_name in run["relics"]:
		if typeof(relic_name) != TYPE_STRING or RelicPool.get_relic_by_name(relic_name) == null:
			return "no relic is called %s" % str(relic_name)
	if run["consumables"].size() > RunManager.CONSUMABLE_SLOTS:
		return "more consumables than slots"
	for id in run["consumables"]:
		if typeof(id) != TYPE_STRING or ConsumablePool.get_consumable(StringName(id)) == null:
			return "no consumable is called %s" % str(id)
	if run["pet"] != "" and PetPool.get_pet(StringName(run["pet"])) == null:
		return "no companion is called %s" % run["pet"]
	if not _strings(run["visited"]):
		return "the visited realms are not names"
	why = check_map(run["map"], false)
	if why != "":
		return "map: " + why
	why = _fields(run["config"], CONFIG_FIELDS, "config.")
	if why != "":
		return why
	why = _check_home(run["home"])
	if why != "":
		return why
	why = _check_titles(run["titles"])
	if why != "":
		return why
	if not _dict_of(run["standing"], TYPE_STRING, TYPE_INT):
		return "the standing is not realm and number"
	if not _dict_of(run["realm_memory"], TYPE_STRING, TYPE_STRING):
		return "the realm memory is not realm and name"
	if not _dict_of(run["scripted_event_schedule"], TYPE_INT, TYPE_STRING):
		return "the event schedule is not number and name"
	if not _dict_of(run["stats"], TYPE_STRING, TYPE_INT):
		return "the stats are not name and number"
	for quest_id in run["quests"]:
		var q = run["quests"][quest_id]
		if typeof(quest_id) != TYPE_STRING or typeof(q) != TYPE_DICTIONARY \
				or typeof(q.get("revealed")) != TYPE_BOOL or typeof(q.get("completed")) != TYPE_BOOL:
			return "a quest is not saved whole"
	if not run["last_crossing"].is_empty():
		why = _fields(run["last_crossing"], {"from": TYPE_STRING, "to": TYPE_STRING, "node_id": TYPE_INT,
			"floor": TYPE_INT, "nodes_walked": TYPE_INT}, "last_crossing.")
		if why != "":
			return why
	for key in RNG_FIELDS:
		if typeof(run["rng"].get(key)) != TYPE_INT:
			return "rng.%s is missing" % key
	var enc: Dictionary = run["encounters"]
	if not _dict_of(enc.get("last_keys"), TYPE_STRING, TYPE_STRING):
		return "the encounter memory is not route and key"
	if not _dict_of(enc.get("elite_bags"), TYPE_STRING, TYPE_ARRAY):
		return "the elite bags are not route and list"
	for route in enc["elite_bags"]:
		if not _strings(enc["elite_bags"][route]):
			return "an elite bag is not a list of names"
	return ""


static func _check_deck(deck: Array) -> String:
	if deck.is_empty():
		return "the deck is empty"
	var index := CardPool.build_card_index(CharacterPool.build_emo_hybrid())
	for entry in deck:
		if typeof(entry) != TYPE_DICTIONARY or typeof(entry.get("name")) != TYPE_STRING \
				or typeof(entry.get("upgraded")) != TYPE_BOOL:
			return "a card is not saved whole"
		if not index.has(entry["name"]):
			return "no card is called %s" % entry["name"]
	return ""


static func _check_titles(titles: Dictionary) -> String:
	var why := _fields(titles, {"earned": TYPE_ARRAY, "slots": TYPE_ARRAY, "left": TYPE_DICTIONARY,
		"returned": TYPE_DICTIONARY, "reclaimed": TYPE_DICTIONARY, "hp_bonus": TYPE_INT,
		"charges": TYPE_DICTIONARY}, "titles.")
	if why != "":
		return why
	if not _strings(titles["earned"]) or not _strings(titles["slots"]):
		return "the titles are not names"
	for id in titles["earned"]:
		if TitlePool.get_title(StringName(id)) == null:
			return "no title is called %s" % id
	if titles["slots"].size() != RunManager.TITLE_SLOT_COUNT:
		return "the title slots are the wrong count"
	for id in titles["slots"]:
		if id != "" and not titles["earned"].has(id):
			return "a worn title was never earned"
	for key in ["left", "returned", "reclaimed"]:
		if not _dict_of(titles[key], TYPE_STRING, TYPE_BOOL):
			return "titles.%s is not name and flag" % key
	if not _dict_of(titles["charges"], TYPE_STRING, TYPE_INT):
		return "titles.charges is not name and number"
	return ""


static func _check_home(home: Dictionary) -> String:
	if home.is_empty():
		return ""
	var why := _fields(home, {"realm": TYPE_STRING, "map": TYPE_DICTIONARY, "config": TYPE_DICTIONARY}, "home.")
	if why != "":
		return why
	if not RealmRegistry.has_realm(StringName(home["realm"])):
		return "no realm is called %s" % home["realm"]
	why = check_map(home["map"], true)
	if why != "":
		return "home map: " + why
	return _fields(home["config"], CONFIG_FIELDS, "home.config.")


## Why a saved map cannot be used, or "". The run's map is empty only before the first map has been
## drawn, which no save point reaches, so an empty map is refused unless it may be.
static func check_map(m: Dictionary, required: bool) -> String:
	if m.is_empty():
		return "it is empty" if required else ""
	var why := _fields(m, {"nodes": TYPE_DICTIONARY, "floors": TYPE_INT, "at": TYPE_INT, "starts": TYPE_ARRAY,
		"pledge": TYPE_DICTIONARY, "floor_base": TYPE_INT}, "")
	if why != "":
		return why
	var nodes: Dictionary = m["nodes"]
	if nodes.is_empty():
		return "it has no nodes"
	for id in nodes:
		if typeof(id) != TYPE_INT or typeof(nodes[id]) != TYPE_DICTIONARY:
			return "a node is not saved whole"
		why = _fields(nodes[id], NODE_FIELDS, "node %d." % id)
		if why != "":
			return why
		var t: int = nodes[id]["type"]
		if t < 0 or t >= MapNode.NodeType.size():
			return "node %d has no such kind" % id
		for next_id in nodes[id]["next"]:
			if typeof(next_id) != TYPE_INT or not nodes.has(next_id):
				return "node %d leads nowhere" % id
	if m["at"] != -1 and not nodes.has(m["at"]):
		return "the player stands on no node"
	for id in m["starts"]:
		if typeof(id) != TYPE_INT or not nodes.has(id):
			return "a starting node is missing"
	if not _dict_of(m["pledge"], TYPE_INT, TYPE_STRING):
		return "the pledge's changes are not node and kind"
	return ""


static func _fields(d: Dictionary, fields: Dictionary, prefix: String) -> String:
	for key in fields:
		if not d.has(key):
			return "%s%s is missing" % [prefix, key]
		if not _is_type(d[key], fields[key]):
			return "%s%s has the wrong type" % [prefix, key]
	return ""


static func _is_type(value, type: int) -> bool:
	if type == TYPE_FLOAT:
		return typeof(value) == TYPE_FLOAT or typeof(value) == TYPE_INT
	if type == TYPE_STRING:
		return typeof(value) == TYPE_STRING or typeof(value) == TYPE_STRING_NAME
	return typeof(value) == type


static func _strings(values) -> bool:
	if typeof(values) != TYPE_ARRAY:
		return false
	for v in values:
		if not _is_type(v, TYPE_STRING):
			return false
	return true


static func _dict_of(d, key_type: int, value_type: int) -> bool:
	if typeof(d) != TYPE_DICTIONARY:
		return false
	for k in d:
		if not _is_type(k, key_type) or not _is_type(d[k], value_type):
			return false
	return true


# ============================================================
# Codecs
# ============================================================

static func map_to_dict(map: MapData) -> Dictionary:
	if map == null:
		return {}
	var nodes := {}
	for id in map.nodes:
		var n: MapNode = map.nodes[id]
		var next: Array = []
		next.append_array(n.next_nodes)
		nodes[id] = {"floor": n.floor_num, "column": n.column, "type": int(n.node_type), "next": next,
			"visited": n.visited, "weakened": n.weakened, "giver": String(n.quest_giver_id),
			"payoff": String(n.quest_payoff_id), "scripted": String(n.scripted_event_id),
			"crossing": String(n.crossing_to), "jx": n.x_jitter, "jy": n.y_jitter}
	var starts: Array = []
	starts.append_array(map.starting_node_ids)
	var pledge := {}
	for id in map.pledge_changes:
		pledge[id] = String(map.pledge_changes[id])
	return {"nodes": nodes, "floors": map.floor_count, "at": map.current_node_id, "starts": starts,
		"pledge": pledge, "floor_base": map.floor_base}


## The map a checked dictionary describes, or null for an empty one.
static func map_from_dict(m: Dictionary) -> MapData:
	if m.is_empty():
		return null
	var map := MapData.new()
	for id in m["nodes"]:
		var d: Dictionary = m["nodes"][id]
		var n := MapNode.new()
		n.id = id
		n.floor_num = d["floor"]
		n.column = d["column"]
		n.node_type = d["type"] as MapNode.NodeType
		n.next_nodes.assign(d["next"])
		n.visited = d["visited"]
		n.weakened = d["weakened"]
		n.quest_giver_id = StringName(d["giver"])
		n.quest_payoff_id = StringName(d["payoff"])
		n.scripted_event_id = StringName(d["scripted"])
		n.crossing_to = StringName(d["crossing"])
		n.x_jitter = float(d["jx"])
		n.y_jitter = float(d["jy"])
		map.nodes[id] = n
	map.floor_count = m["floors"]
	map.current_node_id = m["at"]
	map.starting_node_ids.assign(m["starts"])
	for id in m["pledge"]:
		map.pledge_changes[id] = StringName(m["pledge"][id])
	map.floor_base = m["floor_base"]
	return map


static func config_to_dict(config: RealmConfig) -> Dictionary:
	if config == null:
		return {}
	return {"route_id": String(config.route_id), "enemy_difficulty_mult": config.enemy_difficulty_mult,
		"shop_price_mult": config.shop_price_mult, "elite_frequency_mult": config.elite_frequency_mult,
		"elite_weaken": config.elite_weaken, "reward_rarity_mult": config.reward_rarity_mult,
		"map_boon": String(config.map_boon), "passion_shift": config.passion_shift,
		"standing_init": config.standing_init}


static func config_from_dict(d: Dictionary) -> RealmConfig:
	var config := RealmConfig.new()
	config.route_id = StringName(d["route_id"])
	config.enemy_difficulty_mult = float(d["enemy_difficulty_mult"])
	config.shop_price_mult = float(d["shop_price_mult"])
	config.elite_frequency_mult = float(d["elite_frequency_mult"])
	config.elite_weaken = d["elite_weaken"]
	config.reward_rarity_mult = float(d["reward_rarity_mult"])
	config.map_boon = StringName(d["map_boon"])
	config.passion_shift = d["passion_shift"]
	config.standing_init = d["standing_init"]
	return config


## A deck card as a saved entry: the card's own name, and whether it was upgraded (an upgrade adds
## "+" to the name and raises its numbers, which rebuilding the card and upgrading it again repeats).
static func card_to_dict(card: CardData) -> Dictionary:
	return {"name": card.card_name.trim_suffix("+") if card.upgraded else card.card_name,
		"upgraded": card.upgraded}


## A checked deck's cards, each a fresh instance built from the game's own card.
static func deck_from_list(deck: Array, character: CharacterData) -> Array[CardData]:
	var index := CardPool.build_card_index(character)
	var cards: Array[CardData] = []
	for entry in deck:
		var card: CardData = index[entry["name"]].duplicate_card()
		if entry["upgraded"]:
			card.upgrade_card()
		cards.append(card)
	return cards


## Names as StringNames, for the typed arrays RunManager holds.
static func names(values: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for v in values:
		out.append(StringName(v))
	return out


static func strings(values: Array) -> Array:
	var out: Array = []
	for v in values:
		out.append(String(v))
	return out


## A dictionary with its keys turned to Strings (or back to StringNames), for the realm- and
## title-keyed dictionaries RunManager holds.
static func string_keys(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[String(k)] = d[k]
	return out


static func name_keys(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[StringName(k)] = d[k]
	return out


## Where a saved run stands, for the title: {"realm": the realm's name, "realm_id", "act", "floor" (0
## before the first step), "hp", "max_hp", "gold", "deck" and "relics" (how many), "elapsed" (seconds
## played)}. Read off a checked run.
static func describe(run: Dictionary) -> Dictionary:
	var realm_id := StringName(run["realm"])
	var m: Dictionary = run["map"]
	if not run["home"].is_empty():
		realm_id = StringName(run["home"]["realm"])
		m = run["home"]["map"]
	var realm := RealmRegistry.get_realm(realm_id)
	var floor_num := 0
	if not m.is_empty() and m["at"] != -1:
		floor_num = int(m["nodes"][m["at"]]["floor"]) + 1
	return {"realm": realm.display_name if realm else String(realm_id), "realm_id": String(realm_id),
		"act": run["act"], "floor": floor_num, "hp": run["hp"], "max_hp": run["max_hp"], "gold": run["gold"],
		"deck": run["deck"].size(), "relics": run["relics"].size(), "elapsed": int(run["elapsed"])}
