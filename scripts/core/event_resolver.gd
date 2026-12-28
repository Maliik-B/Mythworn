class_name EventResolver
## What an event does apart from how it looks: which event a visit opens, the fight a choice starts,
## what a choice rolls when it is taken, and what it changes in the run. The event screen draws the
## page and asks for each of these here, so the same code answers a run played, a harness and a
## check with no screen loaded. Nothing in this file touches a screen or changes scene: the screen
## asks for the combat scene itself once start_fight() has set the fight up.

## Which special event follows each scripted event fight, once it is won. The keys are the fights an
## event choice can start (EventData.EventChoice.starts_combat); fight_enemies() builds the same set.
const FIGHT_FOLLOW_UP := {
	&"sword_guardian": &"sword_guardian_won",
	&"raider_band": &"raider_victory",
	&"raider_band_poisoned": &"raider_victory",
	&"chapel_beast": &"reliquary_won",
	&"haugbui_force": &"ygg_mound_broken",
	&"haugbui_gift": &"ygg_mound_given",
	&"barrow_warden": &"campfire_victory",
}


## The event a visit to an event node opens. Returns {"event": EventData, "special": StringName};
## `special` is the id of the special event that was pending (&"" for a scripted beat or a draw from
## the pool), which the screen needs to know to tell whether a page carried across a fight is its own.
static func for_visit() -> Dictionary:
	# Realm-signature events are hand-authored and route through the event screen via
	# RunManager.pending_special_event. The flag is consumed here so that subsequent regular event
	# nodes pull from the normal pool again.
	var special := RunManager.pending_special_event
	var event: EventData
	if special != &"":
		event = SpecialEvents.build(special)
		RunManager.pending_special_event = &""
		# A record site is an event the pool draws too: once shown here, it is not drawn again.
		if special in MapGenerator.RECORD_SITE_IDS:
			RunManager.note_event_seen(event)
	else:
		# Ordinary event node. A scripted beat may be pinned to this visit's ordinal (e.g.
		# Cass's intro as the guaranteed 2nd event); otherwise draw from the random pool.
		var scripted := RunManager.next_ordinary_event_script()
		if scripted != &"":
			event = SpecialEvents.build(scripted)
		else:
			# Gate out the Campfire's cache-reveal when there's nowhere downstream to seat it
			# (see EventData.requires_treasure_payoff) so "follow the map" is never a dead choice.
			var map = RunManager.current_map
			var treasure_ok := map != null \
				and MapGenerator.has_treasure_payoff(map, map.current_node_id)
			event = EventPool.get_random_event_filtered(RngManager.event_rng, treasure_ok)
			RunManager.note_event_seen(event)
	return {"event": event, "special": special}


## What stands between a player and a choice, as the run stands: the first thing the choice asks for
## that the run lacks, in the order the page checks. &"gold" when it costs more than the purse holds,
## &"folk" or &"court" for a favor the run has not won, &"consumable" for an item not in the pack,
## &"relic" for a relic not carried, and &"" when the choice can be taken. The screen shuts the choice
## and says what it lacks; a harness leaves it alone.
static func missing_for(choice: EventData.EventChoice) -> StringName:
	if choice.gold_change < 0 and RunManager.gold < -choice.gold_change:
		return &"gold"
	if choice.requires_favor == &"folk" and not RunManager.has_folk_favor():
		return &"folk"
	if choice.requires_favor == &"court" and not RunManager.has_court_favor():
		return &"court"
	if choice.requires_consumable != &"" and not RunManager.has_consumable(choice.requires_consumable):
		return &"consumable"
	if choice.requires_relic != &"" and not RunManager.has_relic(String(choice.requires_relic)):
		return &"relic"
	return &""


## The enemies a scripted event fight starts, as the combat is handed them. Empty for a key the
## fights do not know. The sword's guardian is the Beast at the Stone (a champion who went to face
## Caedmon and came back hollowed); the poisoned band opens the fight with the chalice's Poison, its
## value read from the consumable's own data so the number lives in one place.
static func fight_enemies(key: StringName) -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	match key:
		&"sword_guardian":
			out.assign(EnemyPool.get_sword_guardian())
		&"raider_band":
			out.assign(EnemyPool.get_raider_band())
		&"raider_band_poisoned":
			var chalice := ConsumablePool.get_consumable(&"poisoned_chalice")
			out.assign(EnemyPool.get_raider_band_poisoned(chalice.value if chalice else 4))
		&"chapel_beast":
			out.append(EnemyPool.the_shattered_choir())
		&"haugbui_force":
			out.assign(EnemyPool.get_haugbui(false))
		&"haugbui_gift":
			out.assign(EnemyPool.get_haugbui(true))
		&"barrow_warden":
			out.assign(EnemyPool.get_barrow_warden())
	return out


## Sets a scripted event fight up on the run: its enemies, no reward of its own (the follow-up beat
## pays, Excalibur for the stone's guardian), and the special event its victory returns to. Combat
## victory routes back to that beat through pending_event_combat + pending_special_event. Returns
## false, with a warning and nothing pending, for a key it does not know. It never changes scene:
## the screen asks for the combat scene when this answers true.
static func start_fight(key: StringName) -> bool:
	if not FIGHT_FOLLOW_UP.has(key):
		push_warning("Unknown event combat key: %s" % key)
		return false
	RunManager.pending_enemies.clear()
	for enemy in fight_enemies(key):
		RunManager.pending_enemies.append(enemy)
	RunManager.pending_gold_reward = 0
	RunManager.pending_relic_reward = false
	RunManager.pending_relic_is_boss = false
	RunManager.pending_event_combat = true
	RunManager.pending_special_event = FIGHT_FOLLOW_UP[key]
	return true


## What a choice that starts a fight costs, paid before the fight since the launch skips
## apply_effects. A pre-fight HP cost (The Reliquary: staying in contact wounds you before the
## beast reforms) is clamped to leave 1 HP; the fight is the real threat, not the reach.
static func pay_fight_costs(choice: EventData.EventChoice) -> void:
	if choice.hp_change < 0:
		RunManager.current_hp = maxi(1, RunManager.current_hp + choice.hp_change)
	# A quest item delivered at the fight (the chalice left for the raiders) is spent
	# here for the same reason: the launch skips apply_effects.
	if choice.spends_consumable != &"":
		RunManager.spend_consumable_by_id(choice.spends_consumable)
	# So is a gift left before a fight, and what the realm remembers of it.
	if choice.gold_change < 0:
		RunManager.gold = maxi(0, RunManager.gold + choice.gold_change)
	if choice.spends_relic != &"":
		RunManager.remove_relic(choice.spends_relic)
	if choice.remembered != &"":
		RunManager.remember_in_realm(choice.remembered)


## What a choice rolls the moment it is taken, before anything is applied or shown. The wager's
## outcome overrides the choice's gold and result text; a relic find or a liaison's grant rolls a
## relic into granted_relic_id, so the grant and the summary reuse the normal relic path. All three
## draw from the loot stream, in this order.
static func roll_choice(choice: EventData.EventChoice) -> void:
	# A wager rolls once on selection: the win/loss overrides the gold and the result text
	# before anything is applied or shown. Other effects on the choice still land either way.
	if choice.gamble_win_gold != 0 or choice.gamble_lose_gold != 0:
		var won: bool = RngManager.loot_rng.randf() < choice.gamble_chance
		choice.gold_change = choice.gamble_win_gold if won else choice.gamble_lose_gold
		choice.result_text = choice.gamble_win_text if won else choice.gamble_lose_text

	# A relic find rolls one random reward-pool relic the player doesn't own and routes it
	# through granted_relic_id, so the grant and the summary reuse the normal relic path.
	if choice.grants_random_relic and choice.granted_relic_id == &"":
		var picks := RelicPool.get_reward_choices(
			RngManager.loot_rng, 1, RunManager.get_owned_relic_names())
		if picks.size() > 0:
			choice.granted_relic_id = picks[0].relic_name

	# A liaison relic grant rolls one unowned relic from the named liaison's dedicated pool
	# (Bram = Records, Neve = Dispatch) and routes it through granted_relic_id, the same way
	# the generic find does, so the grant and the summary reuse the normal relic path.
	if choice.grants_liaison_relic != &"" and choice.granted_relic_id == &"":
		var liaison_picks := RelicPool.get_liaison_relic_choices(
			choice.grants_liaison_relic, RngManager.loot_rng, 1,
			RunManager.get_owned_relic_names())
		if liaison_picks.size() > 0:
			choice.granted_relic_id = liaison_picks[0].relic_name


## What a taken choice changes in the run, in this order. Damage is dealt directly, without ending
## the run: the screen sees to a death itself.
static func apply_effects(choice: EventData.EventChoice) -> void:
	if choice.hp_change != 0:
		if choice.hp_change > 0:
			RunManager.heal(choice.hp_change)
		else:
			# Apply damage directly without triggering run end; we handle death in the UI
			RunManager.current_hp = max(0, RunManager.current_hp - (-choice.hp_change))

	if choice.max_hp_change != 0:
		RunManager.max_hp += choice.max_hp_change
		if choice.max_hp_change > 0:
			RunManager.current_hp += choice.max_hp_change

	# A gain goes through add_gold so the run's count of gold earned holds it; a loss only
	# lowers the purse, floored at nothing, and is not counted.
	if choice.gold_change > 0:
		RunManager.add_gold(choice.gold_change)
	elif choice.gold_change < 0:
		RunManager.gold = max(0, RunManager.gold + choice.gold_change)

	if choice.passion_change != 0:
		RunManager.change_passion(choice.passion_change)

	if choice.awarded_title_id != &"":
		RunManager.award_title(choice.awarded_title_id)

	if choice.granted_relic_id != &"":
		var relic = RelicPool.get_relic_by_name(String(choice.granted_relic_id))
		if relic and not RunManager.has_relic(relic.relic_name):
			RunManager.add_relic(relic)

	# A memory ("remembrance") card granted straight to the deck: the one-off reward from
	# a memory event. add_card_to_deck duplicates it, so the deck owns a fresh instance.
	if choice.granted_card_id != &"":
		var mem = CardPool.get_memory_card(choice.granted_card_id)
		if mem:
			RunManager.add_card_to_deck(mem)

	# Accepting a plea arms a cross-map questline: the payoff node reveals on the next return
	# to the map (map_scene plays the arm flourish + objective toast). The raider payoff is
	# already seated at gen; the Campfire cache has no pre-placed node, so arming it first
	# picks + tags a node downstream of where the player stands (the event-selection gate
	# guaranteed one exists). A failed pick (shouldn't happen) just leaves the quest unarmed.
	if choice.arms_quest != &"":
		if choice.arms_quest == &"campfire":
			_arm_campfire_treasure()
		else:
			RunManager.arm_quest(choice.arms_quest)

	# Faction-aligned acts shift the realm's court<->folk standing.
	if choice.standing_change != 0:
		RunManager.change_realm_standing(RunManager.current_realm_id, choice.standing_change)

	# Queue a one-shot boon for the next combat (the Shade at the Cross's lent courage).
	if choice.grants_combat_boon != &"":
		RunManager.pending_combat_boon = choice.grants_combat_boon

	# Queue a skip of the next map node (the Tourney's walk-on shortcut).
	if choice.skips_next_node:
		RunManager.pending_skip_node = true

	# A quest item delivered by this choice leaves the pack; a companion joins it.
	if choice.spends_consumable != &"":
		RunManager.spend_consumable_by_id(choice.spends_consumable)
	if choice.grants_pet != &"":
		RunManager.set_pet(choice.grants_pet)

	if choice.remembered != &"":
		RunManager.remember_in_realm(choice.remembered)

	# A forgotten relic woken at a record site: the one it had takes the dormant form's place.
	if choice.wakes_relic != &"":
		RunManager.wake_relic_by_name(String(choice.wakes_relic))

	# A refusal's curse (the higher tier of consequence): a permanent unplayable card wedged
	# into the run deck: the spurned party's parting gift, dead weight for the rest of the run.
	if choice.grants_curse != &"":
		var curse = CardPool.get_curse_card(choice.grants_curse)
		if curse:
			RunManager.add_card_to_deck(curse)


## Seats the Campfire treasure at a node downstream of the player, then arms the quest so the
## payoff reveals on the next return to the map. The event-selection gate already confirmed a
## candidate exists, so the pick normally succeeds; if it fails anyway the quest is left unarmed
## rather than marking a node that can't be reached. event_rng keeps the pick run-seed-stable.
static func _arm_campfire_treasure() -> void:
	var map = RunManager.current_map
	if map == null:
		return
	var payoff_id := MapGenerator.pick_treasure_payoff(map, map.current_node_id, RngManager.event_rng)
	if payoff_id == -1:
		return
	map.nodes[payoff_id].quest_payoff_id = &"campfire"
	RunManager.arm_quest(&"campfire")
