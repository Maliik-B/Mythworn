class_name RoomRules
## What a room opens into, apart from how the map shows it: what a node is worth when a player steps
## onto it, the fights it starts and what they pay, the roll that turns a Mystery into another kind,
## and the few numbers around the rooms (a rest's heal, which liaison sees a returning run off). The
## screens ask for each of these here and draw the answer; the same code answers a harness and a
## check with no screen loaded. It sets the run's pending fields as the room needs them and nothing
## else: it never touches a screen or changes scene, since the screen asks for the scene itself once
## open() has answered.

## What a room asks the screen to open. The screen picks the scene for each.
enum Opens { NOTHING, COMBAT, EVENT, REST, SHOP }

## What a fight pays at the room's floor: the base for its kind and the rise for each floor.
const COMBAT_GOLD := 16
const ELITE_GOLD := 34
const BOSS_GOLD := 50
const GOLD_PER_FLOOR := 2

## A Mystery's roll on the event stream: below the first it is a fight, below the second an event,
## below the third a rest, and a shop above.
const MYSTERY_FIGHT_BELOW := 0.4
const MYSTERY_EVENT_BELOW := 0.6
const MYSTERY_REST_BELOW := 0.8

# Folk's weakened elites keep their rewards but fight at a power nerf (reduced stats via a
# lower difficulty mult) and start Weak: a real, felt debuff behind the "weakened" badge.
const WEAKENED_ELITE_POWER := 0.7
const WEAKENED_ELITE_WEAK := 2

## What a rest restores, as a share of max HP. The heal stops at max, so the button and the message
## name what is missing when that is less.
const REST_HEAL_SHARE := 0.3


## Opens the room on `node`, the node the player stands on: sets the run up for a fight, names the
## special event an event node routes to, and answers which scene the room asks for. A Mystery rolls
## first and turns into the kind it rolled, `on_rolled` is called with the node's new type set (the
## screen repaints it), and then that kind opens. A fight with no enemies to field leaves nothing
## pending and answers NOTHING.
static func open(node: MapNode, on_rolled := Callable()) -> Opens:
	# Armed questline payoff: route to the quest's ambush instead of this node's normal type.
	# (The node looked ordinary until a plea/campfire armed it; now it pays off.)
	if is_payoff_armed(node) and not RunManager.is_quest_completed(node.quest_payoff_id):
		RunManager.pending_special_event = ambush_event(node.quest_payoff_id)
		return Opens.EVENT

	# On a realm's own map this is the node's floor; on a far map, how deep into the act it counts.
	var act_floor: int = RunManager.current_map.act_floor(node)
	match node.node_type:
		MapNode.NodeType.COMBAT:
			return start_combat(combat_encounter(act_floor), COMBAT_GOLD + act_floor * GOLD_PER_FLOOR)
		MapNode.NodeType.ELITE:
			return start_combat(elite_encounter(node.weakened), ELITE_GOLD + act_floor * GOLD_PER_FLOOR, true, false)
		MapNode.NodeType.BOSS:
			RunManager.pending_act_complete = true
			return start_combat(boss_encounter(), BOSS_GOLD + act_floor * GOLD_PER_FLOOR, true, true)
		MapNode.NodeType.REST:
			return Opens.REST
		MapNode.NodeType.MYSTERY:
			roll_mystery(node)
			if on_rolled.is_valid():
				on_rolled.call()
			return open(node, on_rolled)
		MapNode.NodeType.SHOP:
			return Opens.SHOP
		MapNode.NodeType.EVENT:
			# A quest-giver event node routes to its plea, a scripted node (the Master of Game) to
			# its own event; ordinary event nodes pull from the random pool.
			if node.quest_giver_id != &"":
				RunManager.pending_special_event = &"raider_plea"
			elif node.scripted_event_id != &"":
				RunManager.pending_special_event = node.scripted_event_id
			elif not EventPool.has_events(RunManager.current_realm_id, RunManager.realm_config.route_id):
				# A route with no events yet: the node is a fight instead of an empty scene.
				return start_combat(combat_encounter(act_floor), COMBAT_GOLD + act_floor * GOLD_PER_FLOOR)
			return Opens.EVENT
		MapNode.NodeType.SWORD_IN_STONE:
			# Excalibur is a one-shot event routed through a special path: the event screen reads
			# the id and renders the Sword-in-the-Stone content instead of pulling from EventPool.
			RunManager.pending_special_event = &"sword_in_stone"
			return Opens.EVENT
	return Opens.NOTHING


## Hands the run its fight: the enemies, what it pays, and whether a relic follows and whether it is
## the act's boss. An empty table has already said so loudly; opening a fight against nobody would
## hide that, so it leaves nothing pending and the act unfinished.
static func start_combat(enemies: Array[EnemyData], gold_reward: int = 0,
		relic_reward: bool = false, is_boss: bool = false) -> Opens:
	if enemies.is_empty():
		RunManager.pending_act_complete = false
		RunManager.room_open = false
		return Opens.NOTHING
	RunManager.pending_enemies.clear()
	for e in enemies:
		RunManager.pending_enemies.append(e)
	RunManager.pending_gold_reward = gold_reward
	RunManager.pending_relic_reward = relic_reward
	RunManager.pending_relic_is_boss = is_boss
	return Opens.COMBAT


## The kind a Mystery's roll gives it.
static func mystery_kind(roll: float) -> MapNode.NodeType:
	if roll < MYSTERY_FIGHT_BELOW:
		return MapNode.NodeType.COMBAT
	elif roll < MYSTERY_EVENT_BELOW:
		return MapNode.NodeType.EVENT
	elif roll < MYSTERY_REST_BELOW:
		return MapNode.NodeType.REST
	return MapNode.NodeType.SHOP


## Rolls a Mystery on the event stream and turns the node into the kind it gave.
static func roll_mystery(node: MapNode) -> void:
	node.node_type = mystery_kind(RngManager.event_rng.randf())


## True if `node` is the payoff for a questline the player has armed. Drives its glyph,
## landmark brightness, and routing. Independent of completion (a done payoff keeps its mark).
static func is_payoff_armed(node: MapNode) -> bool:
	return node.quest_payoff_id != &"" and RunManager.is_quest_active(node.quest_payoff_id)


## The special-event id a questline's payoff node routes to when entered, keyed by quest id.
static func ambush_event(quest_id: StringName) -> StringName:
	match quest_id:
		&"raiders":
			return &"raider_ambush"
		&"campfire":
			return &"campfire_ambush"
	return &""


# ============================================================
# ENCOUNTER GENERATION
# ============================================================

static func combat_encounter(floor_num: int) -> Array[EnemyData]:
	# Camelot's regular roster + encounter pairings live in EnemyPool; the realm-config
	# difficulty knob (set by the realm-entry VN: court vs common folk) scales every
	# encounter this run.
	return EnemyPool.get_combat_encounter(floor_num, RunManager.realm_config.enemy_difficulty_mult)


static func elite_encounter(weakened := false) -> Array[EnemyData]:
	var mult := RunManager.realm_config.enemy_difficulty_mult
	if weakened:
		mult *= WEAKENED_ELITE_POWER
	var enc := EnemyPool.get_elite_encounter(mult)
	if weakened:
		for e in enc:
			e.starting_statuses.append([StatusEffects.WEAK, WEAKENED_ELITE_WEAK])
	return enc


static func boss_encounter() -> Array[EnemyData]:
	# The route's table answers for the boss (Act 1 of Camelot is Sir Caedmon) and refuses loudly if
	# it has none. Camelot's Acts 2-3 are out of demo scope and keep their legacy placeholder bosses
	# until those acts get built; no other realm falls through to them.
	if RunManager.current_act <= 1 or RunManager.current_realm_id != &"camelot":
		return EnemyPool.get_boss(RunManager.realm_config.enemy_difficulty_mult)
	var result: Array[EnemyData] = []
	result.append(_make_boss())
	return result


# ============================================================
# ENEMY TEMPLATES
# ============================================================

static func _make_boss() -> EnemyData:
	# Placeholder bosses for Acts 2-3 (out of demo scope). Act 1 is Sir Caedmon,
	# built in EnemyPool and routed via boss_encounter, so this is never called
	# for act <= 1.
	var act = RunManager.current_act
	var e = EnemyData.new()

	if act == 2:
		e.enemy_name = "Hollow Warden"
		e.max_health = 180
		var m1 = EnemyMove.new()
		m1.move_name = "Soul Rend"
		m1.intent_type = EnemyMove.IntentType.ATTACK
		m1.effects.assign([_fx_damage(12)])
		m1.weight = 2.0
		var m2 = EnemyMove.new()
		m2.move_name = "Dark Barrier"
		m2.intent_type = EnemyMove.IntentType.DEFEND
		m2.effects.assign([_fx_block(18), _fx_self_status(StatusEffects.STRENGTH, 2)])
		m2.weight = 1.0
		var m3 = EnemyMove.new()
		m3.move_name = "Annihilate"
		m3.intent_type = EnemyMove.IntentType.ATTACK
		m3.effects.assign([_fx_damage(30)])
		m3.weight = 0.3
		var m4 = EnemyMove.new()
		m4.move_name = "Wither"
		m4.intent_type = EnemyMove.IntentType.DEBUFF
		m4.effects.assign([_fx_status(StatusEffects.WEAK, 2), _fx_status(StatusEffects.POISON, 4)])
		m4.weight = 0.7
		e.moves.assign([m1, m2, m3, m4])
	else:
		e.enemy_name = "Fable's End"
		e.max_health = 250
		var m1 = EnemyMove.new()
		m1.move_name = "Unravel"
		m1.intent_type = EnemyMove.IntentType.ATTACK
		m1.effects.assign([_fx_damage(15)])
		m1.weight = 2.0
		var m2 = EnemyMove.new()
		m2.move_name = "Rewrite"
		m2.intent_type = EnemyMove.IntentType.DEFEND
		m2.effects.assign([_fx_block(25), _fx_self_status(StatusEffects.STRENGTH, 3)])
		m2.weight = 0.8
		var m3 = EnemyMove.new()
		m3.move_name = "Erase"
		m3.intent_type = EnemyMove.IntentType.ATTACK
		m3.effects.assign([_fx_damage(40)])
		m3.weight = 0.25
		var m4 = EnemyMove.new()
		m4.move_name = "Silence"
		m4.intent_type = EnemyMove.IntentType.DEBUFF
		m4.effects.assign([_fx_status(StatusEffects.WEAK, 3), _fx_status(StatusEffects.VULNERABLE, 2)])
		m4.weight = 0.6
		e.moves.assign([m1, m2, m3, m4])

	return e


# -- Effect factory helpers --

static func _fx_damage(v: int) -> DamageEffect:
	var e = DamageEffect.new()
	e.value = v
	return e

static func _fx_block(v: int) -> BlockEffect:
	var e = BlockEffect.new()
	e.value = v
	return e

static func _fx_status(effect: StatusEffectData, stacks: int) -> StatusApplyEffect:
	var e = StatusApplyEffect.new()
	e.status_effect = effect
	e.value = stacks
	return e

static func _fx_self_status(effect: StatusEffectData, stacks: int) -> StatusApplyEffect:
	var e = StatusApplyEffect.new()
	e.status_effect = effect
	e.value = stacks
	e.apply_to_source = true
	return e


# ============================================================
# AROUND THE ROOMS
# ============================================================

## What a rest's heal asks for: a share of max HP. RunManager.heal stops at max.
static func rest_heal_ask() -> int:
	return int(RunManager.max_hp * REST_HEAL_SHARE)


## What a rest restores: the share of max HP, but no more than is missing, since the heal stops at max.
## The button prints this number and the message reports it, measured after the heal.
static func rest_heal_amount() -> int:
	return mini(rest_heal_ask(), RunManager.max_hp - RunManager.current_hp)


## Which liaison sees a returning run off: one coin on the event stream.
static func send_off_liaison() -> StringName:
	return &"neve" if RngManager.event_rng.randi() % 2 == 0 else &"bram"
