extends Node
## Headless behavior check for the Camelot roster + Passion system.
## Run: godot --headless res://tools/roster_test.tscn
## Constructs the real EnemyPool enemies and asserts phase-gating, the encounter
## selectors, and the Passion pull actually behave. Prints PASS/FAIL and quits.

var _fails := 0

## The longest any wait below may run on the wall clock. It only stops a hang: every wait ends on the
## thing it waits for, so a slow machine takes longer and still passes.
const WAIT_CAP_MSEC := 10000
const DocFacts := preload("res://tools/doc_facts.gd")
const CombatHarness := preload("res://tools/combat_harness.gd")

## How many checks have passed so far, for the last check of the suite, which holds the figure the
## documents state for it.
var _passes := 0


func _check(label: String, ok: bool) -> void:
	print(("  PASS " if ok else "  FAIL ") + label)
	if not ok:
		_fails += 1
	else:
		_passes += 1


func _ready() -> void:
	# No sound: every play() here would be kept until the test ends (see AudioManager.enabled).
	AudioManager.enabled = false
	print("\n== Camelot roster behavior check ==")
	var players_files := _players_files()
	_setup_run_state()
	_test_opener()
	_test_elite_and_boss_identity()
	_test_elite_rotation()
	_test_conspirator_rally()
	_test_caedmon_phase_gate()
	_test_caedmon_transition()
	_test_passion_pull()
	_test_cooldown()
	_test_curse()
	_test_water_rework()
	_test_multihit_wave()
	_test_control_heal()
	_test_new_regulars()
	_test_content_enemies()
	_test_sword_guardian()
	_test_xcost_maelstrom()
	_test_swing_relics()
	_test_prophet_escalation()
	_test_starter_deck()
	_test_map_planarity()
	_test_realm_config()
	_test_realm_routes()
	_test_unknown_elite_key()
	_test_event_scheduling()
	_test_scheduled_room()
	_test_memory_cards()
	_test_new_events()
	_test_reliquary()
	_test_title_relic_reworks()
	_test_swords_bearer_curve()
	_test_thurible()
	_test_event_reworks()
	_test_consumables()
	_test_consumable_ui()
	_test_hover_note()
	_test_glossary()
	await _test_one_card_look()
	_test_pets()
	_test_hand_limit()
	_test_hand_limit_notes()
	_test_rest_heal()
	_test_event_gold_counts()
	_test_event_missing_for()
	_test_energy_refill()
	_test_master_of_game()
	_test_act_one_seats_swept()
	_test_map_node_looks()
	_test_card_face_words()
	_test_end_screen_follow()
	_test_title_says_early_build()
	_test_every_drawn_symbol_has_a_font()
	_test_crossing_switch()
	# The crossing is off in the game until the door's design says how it shows; its tests turn it on.
	MapGenerator.crossing_enabled = true
	_test_crossing()
	_test_yggdrasil_edge()
	_test_title_round_trip()
	MapGenerator.crossing_enabled = false
	_test_forgotten_relics()
	_test_relic_names()
	_test_liaison_relics()
	_test_refusals()
	_test_title_split()
	_test_the_unfading()
	_test_outlander_home()
	await _test_set_pieces()
	_test_king_abroad()
	_test_vn_data()
	_test_profile_intro()
	_test_tools_keep_off_the_players_files()
	_test_dev_runs_save_apart()
	_test_scene_argument_forms()
	_test_pause_menu_settings()
	_test_pause_menu_in_scene_file()
	_test_title_earned_card_in_scene_file()
	await _test_mute()
	await _test_vn_setting_lines()
	await _test_character_select_deck_count()
	await _test_character_select_fills_its_row()
	await _test_entry_trade()
	await _test_vn_skip()
	await _test_vn_scene_fills_its_file()
	_test_boss_reward()
	await _test_frozen_skips()
	await _test_chilled_freeze()
	await _test_combat_lost_once()
	await _test_combat_won_once()
	await _test_enemy_died_once()
	_test_draw_sound_spacing()
	await _test_draw_pile_popup()
	await _test_relic_chime()
	_test_card_number_counts_flat_bonuses()
	_test_inner_fire_copies_itself()
	_test_combat_retains_nothing()
	_test_whole_and_hollow()
	_test_every_sheet_is_baked()
	_test_rewards_follow_the_run_seed()
	_test_harness_copy_matches_engine()
	_test_harness_copy_card_rules()
	_test_harness_copy_new_rules()
	_test_engine_snapshot()
	_test_harness_foretells_the_opening()
	_test_harness_foretells_the_enemy_moves()
	_test_strip_keeps_the_first_block()
	_test_foretelling_does_not_move_the_plan()
	_test_registry_set_is_built_from_the_registries()
	_test_a_name_no_fight_met_fails()
	_test_planner_reads_no_private_field()
	_test_area_passion_counts_every_enemy_struck()
	_test_harness_policy_decides()
	await _test_map_flourish()
	await _test_map_backdrop()
	await _test_restage_holds()
	await _test_r5b_fixes()
	await _test_map_key()
	await _test_crossing_stage()
	await _test_event_page()
	await _test_master_of_game_peek()
	await _test_catalogue_special_ids()
	_test_event_resolver()
	_test_room_rules()
	_test_shop_stock()
	_test_reward_offers()
	_test_room_numbers()
	_test_harness_route()
	_test_harness_pages()
	_test_harness_rest_and_deck()
	await _test_harness_shop()
	await _test_shop_stall()
	await _test_mystery_steps_once()
	_test_events_seen_draws()
	_test_title_earned_is_worn()
	await _test_run_save()
	_test_music()
	await _test_combat_notes()
	await _test_coverage()
	_test_scene_scripts_compile()
	_test_screen_proof()
	await _test_layout_in_scene_files()
	_test_act_transition_bodies()
	_test_end_screen_pieces()
	_test_end_screen_long_lists()
	_test_act_one_titles()
	_test_crown_is_offered()
	_test_card_reward_fills_its_file()
	_test_relic_reward_fills_its_file()
	_test_crown_fills_its_file()
	_test_layout_pack_compare()
	_test_layout_pack_matches_by_name()
	_test_layout_pack_escapes_line_breaks()
	_test_scenes_hold_no_raw_line_break()
	_test_layout_pack_states_are_the_proofs()
	_test_sampled_walk_repeats()
	_test_verify_reads_the_end()
	_test_doc_facts_reading()
	_test_doc_facts_links()
	_test_harness_holds_its_figures()
	_check("the suite leaves the player's own save and profile as it found them",
		_players_files() == players_files)
	_test_documents_state_the_checks()
	print("== %s ==\n" % ("ALL PASS" if _fails == 0 else "%d FAILURE(S)" % _fails))
	get_tree().quit(_fails)


func _setup_run_state() -> void:
	var ch := CharacterData.new()
	ch.character_name = "Test"
	ch.max_health = 80
	ch.passion_volatility = 1.0
	ch.passion_thresholds.assign([50, 18, -18, -50])
	ch.primary_personality = "Water"
	ch.secondary_personality = "Physical"
	RunManager.current_character = ch
	RunManager.current_act = 1
	RunManager.passion = PassionState.new()
	RunManager.passion.current_value = 0


func _names_over_rolls(data: EnemyData, hp: int, rolls: int) -> Dictionary:
	# Roll a fresh combat state many times at a fixed HP, tally the move names chosen.
	var seen := {}
	for i in rolls:
		var st := EnemyCombatState.new(data)
		st.stats.current_hp = hp
		st.select_intent()
		var n: String = st.current_intent.move_name
		seen[n] = seen.get(n, 0) + 1
	return seen


func _test_opener() -> void:
	var enc := EnemyPool.get_combat_encounter(0)
	_check("combat opener is a lone Unmarked Knight",
		enc.size() == 1 and enc[0].enemy_name == "Unmarked Knight")


func _test_elite_and_boss_identity() -> void:
	var elite_names := ["Champion of the Usurper", "The False Prophet", "The Iron Verdict",
		"The Hollow Prelate"]
	var elite := EnemyPool.get_elite_encounter()
	_check("elite is one of the four Camelot elites",
		elite.size() == 1 and elite[0].enemy_name in elite_names)
	var boss := EnemyPool.get_boss()
	_check("act-1 boss is Sir Caedmon",
		boss.size() == 1 and boss[0].enemy_name == "Sir Caedmon")


## The shuffle-bag guarantees a run sees three of the four elites before any repeat (a path
## can hold up to 3 elite nodes). Iron Verdict is armed with Enraged from turn 1.
func _test_elite_rotation() -> void:
	EnemyPool.reset_encounter_state()
	var seen := {}
	for i in 3:
		var e := EnemyPool.get_elite_encounter()
		seen[e[0].enemy_name] = seen.get(e[0].enemy_name, 0) + 1
	_check("3 elite draws are all distinct (no same-run repeat)", seen.size() == 3)

	var verdict := EnemyPool.iron_verdict()
	var armed := false
	for pair in verdict.starting_statuses:
		if pair[0] == StatusEffects.ENRAGED and pair[1] >= 1:
			armed = true
	_check("Iron Verdict starts armed with Enraged", armed)

	# End-to-end: start_combat applies starting_statuses, so the elite retaliates from
	# the first hit rather than needing a setup turn.
	var eng := CombatEngine.new()
	add_child(eng)
	eng.start_combat([], 60, 60, [EnemyPool.iron_verdict()])
	var live_enraged: int = eng.enemies[0].stats.get_status_stacks(StatusEffects.ENRAGED)
	var hp_before := eng.player_stats.current_hp
	eng.deal_damage(eng.enemies[0].stats, 5, eng.player_stats)
	_check("Iron Verdict is Enraged in combat and lashes back on the first hit",
		live_enraged >= 1 and eng.player_stats.current_hp == hp_before - live_enraged)
	eng.free()


func _test_caedmon_phase_gate() -> void:
	var caedmon := EnemyPool.sir_caedmon()
	var phase1 := ["Vanguard Strike", "Oathbound Guard", "Rallying Blow"]
	var phase2 := ["Compelled Onslaught", "Hollowing Gaze", "Puppet's Fervor"]
	_check("Caedmon is multi-phase (2 bars)",
		caedmon.is_multiphase() and caedmon.phase_hps.size() == 2)
	_check("Caedmon has a death-beat line", caedmon.death_line != "")

	# Phase 1: only disciplined moves (phases are separate bars now, not HP gates).
	var st := EnemyCombatState.new(caedmon)
	var p1_ok := true
	for i in 300:
		st.select_intent()
		if st.current_intent.move_name not in phase1:
			p1_ok = false
	_check("Caedmon phase 1 uses only disciplined moves", p1_ok)

	# Transition: refills to the phase-2 bar, swaps moveset, speaks a line.
	var line := st.advance_phase()
	_check("advance_phase refills HP + swaps to phase 2 + speaks",
		st.phase_index == 1 and st.stats.current_hp == caedmon.phase_hps[1] and line != "")
	_check("Caedmon has no third phase", not st.can_advance_phase())
	var p2_ok := true
	for i in 300:
		st.select_intent()
		if st.current_intent.move_name not in phase2:
			p2_ok = false
	_check("Caedmon phase 2 uses only compelled moves", p2_ok)


## The Court Conspirator rallies the group: a BUFF that hands Strength to every living
## enemy (self + allies) via the new StatusApplyEffect.apply_to_allies path.
func _test_conspirator_rally() -> void:
	var consp := EnemyPool.court_conspirator()
	var has_rally := false
	for m in consp.moves:
		if m.move_name == "Rally the Court":
			has_rally = true
	_check("Court Conspirator has a Rally the Court move", has_rally)

	var eng := CombatEngine.new()
	add_child(eng)
	eng.start_combat([], 50, 50, [EnemyPool.court_conspirator(), _dummy_attacker()])
	EnemyPool._ally_status(StatusEffects.STRENGTH, 1).apply(eng.enemies[0].stats, eng.player_stats, eng)
	_check("Rally buffs all allies (both enemies gain Strength)",
		eng.enemies[0].stats.get_status_stacks(StatusEffects.STRENGTH) == 1
		and eng.enemies[1].stats.get_status_stacks(StatusEffects.STRENGTH) == 1)
	eng.free()


## End-to-end: the engine transitions (not kills) when a non-final phase is depleted,
## and overkill does not carry into the next bar.
func _test_caedmon_transition() -> void:
	var eng := CombatEngine.new()
	add_child(eng)
	eng.start_combat([], 80, 80, [EnemyPool.sir_caedmon()])
	var caed: EnemyCombatState = eng.enemies[0]
	var bar1: int = caed.stats.max_hp
	eng.deal_damage(caed.stats, bar1 + 999, eng.player_stats)  # massive overkill
	_check("depleting phase 1 transitions instead of killing",
		caed.phase_index == 1 and not caed.stats.is_dead())
	_check("overkill does not carry into phase 2 (refilled to full bar)",
		caed.stats.current_hp == caed.enemy_data.phase_hps[1])
	eng.deal_damage(caed.stats, caed.stats.current_hp, eng.player_stats)
	_check("depleting the final phase kills", caed.stats.is_dead())
	eng.free()


func _test_passion_pull() -> void:
	_check("passion_center is 0 for [50,18,-18,-50]", RunManager.passion_center() == 0)
	# Multiplicative pull toward 0 keeps (1 - strength) of the value.
	RunManager.passion.current_value = 80
	RunManager.pull_passion_to_center(0.25)
	_check("pull-to-center 0.25 from 80 -> 60", RunManager.passion.current_value == 60)
	# Symmetric from the secondary pole.
	RunManager.passion.current_value = -80
	RunManager.pull_passion_to_center(0.25)
	_check("pull-to-center 0.25 from -80 -> -60 (symmetric)", RunManager.passion.current_value == -60)
	# Can never overshoot 0.
	RunManager.passion.current_value = 4
	RunManager.pull_passion_to_center(0.9)
	_check("pull-to-center never overshoots 0", RunManager.passion.current_value == 0)
	# Additive change_passion is directional: + toward primary, - toward secondary.
	RunManager.passion.current_value = 0
	RunManager.change_passion(10)
	_check("change_passion +10 from 0 -> +10", RunManager.passion.current_value == 10)
	RunManager.change_passion(-30)
	_check("change_passion -30 -> -20", RunManager.passion.current_value == -20)
	# Tier mapping on the signed axis.
	RunManager.passion.current_value = 60
	_check("+60 is Blazing", RunManager.get_passion_tier() == PassionState.Tier.BLAZING)
	RunManager.passion.current_value = -80
	_check("-80 is Hollow", RunManager.get_passion_tier() == PassionState.Tier.HOLLOW)
	RunManager.passion.current_value = 0
	_check("0 is Steady", RunManager.get_passion_tier() == PassionState.Tier.STEADY)
	# Passion caps at ±60 now (tight band so mechanics can bite).
	RunManager.passion.current_value = 0
	RunManager.change_passion(200)
	_check("passion caps at +60", RunManager.passion.current_value == 60)
	RunManager.change_passion(-400)
	_check("passion caps at -60", RunManager.passion.current_value == -60)
	RunManager.passion.current_value = 0


func _test_curse() -> void:
	var curse := EnemyPool._corruption_curse()
	_check("Unwritten is unplayable + NEGATIVE",
		curse.unplayable and curse.personality == CardData.PersonalityType.NEGATIVE)
	_check("duplicate_card preserves unplayable", curse.duplicate_card().unplayable)
	var shade := EnemyPool.realm_shade()
	var has_corrupt := false
	for m in shade.moves:
		if m.move_name == "Unwrite":
			has_corrupt = true
	_check("Realm Shade has an Unwrite move", has_corrupt)
	# The full chain: AddCardEffect -> engine.add_card_to_pile -> draw pile.
	var eng := CombatEngine.new()
	eng.piles = PileManager.new()
	eng.piles.setup([])
	var eff = EnemyPool._add_curse()
	eff.apply(null, null, eng)
	_check("Unwrite shuffles one unplayable card into the draw pile",
		eng.piles.draw_pile.size() == 1 and eng.piles.draw_pile[0].unplayable)
	eng.free()


## Sum a card's Passion shift across its effects (direction check for the rework).
func _sum_passion(card: CardData) -> int:
	var total := 0
	for e in card.effects:
		if e is PassionEffect:
			total += e.value
	return total


## The Water rework's affinity discipline: every primary (Water) card pushes Passion
## toward the primary pole (+); every secondary (Physical) card pushes toward the
## secondary pole (−). Also checks the new Frozen status wiring on Deep Freeze.
func _test_water_rework() -> void:
	# Water pool = 9 attack/skill + the Overflow POWER (10 after content pass #2 added
	# Cascade). Every card still pushes Passion toward the primary pole and is tagged
	# PRIMARY (Overflow carries a +Passion nudge toward Blazing, where it pays off).
	var prim := CardPool.build_emo_primary_pool()
	var prim_ok := prim.size() == 10
	for c in prim:
		if _sum_passion(c) <= 0 or c.personality != CardData.PersonalityType.PRIMARY:
			prim_ok = false
	_check("all 10 Water cards push Passion + and are PRIMARY", prim_ok)

	# Physical pool = 10 + the Grounded POWER (11 after content pass #2 added Twin Strike
	# + Whetstone), all pushing Passion − and SECONDARY.
	var sec := CardPool.build_emo_secondary_pool()
	var sec_ok := sec.size() == 11
	for c in sec:
		if _sum_passion(c) >= 0 or c.personality != CardData.PersonalityType.SECONDARY:
			sec_ok = false
	_check("all 11 Physical cards push Passion - and are SECONDARY", sec_ok)

	_check("Frozen status is registered", StatusEffects.STUN != null)

	# Frozen uses DURATION stacking, so a second Freeze in one turn refreshes to 1
	# rather than compounding into a multi-turn lock.
	var dummy := CombatantStats.new(30, 30)
	dummy.apply_status(StatusEffects.STUN, 1)
	dummy.apply_status(StatusEffects.STUN, 1)
	_check("Frozen does not stack past 1 (DURATION)",
		dummy.get_status_stacks(StatusEffects.STUN) == 1)

	# Deep Freeze applies both Frozen and Weak (content pass #2 swapped its old Vulnerable
	# rider → Weak so Vulnerable stays Physical-only), and reads as a big + shift.
	var freeze: CardData = null
	for c in prim:
		if c.card_name == "Deep Freeze":
			freeze = c
	var freeze_ok := freeze != null
	if freeze_ok:
		var has_stun := false
		var has_weak := false
		for e in freeze.effects:
			if e is StatusApplyEffect and e.status_effect == StatusEffects.STUN:
				has_stun = true
			if e is StatusApplyEffect and e.status_effect == StatusEffects.WEAK:
				has_weak = true
		freeze_ok = has_stun and has_weak and _sum_passion(freeze) > 0
	_check("Deep Freeze applies Frozen + Weak and pushes Passion +", freeze_ok)

	# Orthogonality guard: Water is glass CONTROL, so NO Water card may apply Vulnerable
	# to an enemy (Vulnerable is exclusively Physical's big-hit enabler now). Buff-self
	# statuses don't count: this only bans debuffing the target with Vulnerable.
	var water_vuln := false
	for c in prim:
		for e in c.effects:
			if e is StatusApplyEffect and e.status_effect == StatusEffects.VULNERABLE \
					and not e.apply_to_source:
				water_vuln = true
	_check("no Water card applies Vulnerable (Vuln is Physical's alone)", not water_vuln)


## Content pass #2: the pole multi-hit wave. Verifies the two new multi-hit identities
## stay ORTHOGONAL: Water's Cascade is a high-count (y≥3) multi that rides Overflow, never
## Strength; Physical's Twin Strike is a low-count (2-hit) multi that RIDES Strength; and
## Whetstone is the pool Strength engine that feeds it.
func _test_multihit_wave() -> void:
	var prim := CardPool.build_emo_primary_pool()
	var sec := CardPool.build_emo_secondary_pool()

	# Cascade: Water's y≥3 single-target multi (PRIMARY).
	var cascade := _card_by_name(prim, "Cascade")
	var cascade_hits := 0
	if cascade:
		for e in cascade.effects:
			if e is DamageEffect:
				cascade_hits = e.hits
	_check("Cascade is a Water y≥3 multi-hit (PRIMARY, hits >= 3)",
		cascade != null and cascade.personality == CardData.PersonalityType.PRIMARY
		and cascade_hits >= 3)

	# Twin Strike: Physical's 2-hit (SECONDARY).
	var twin := _card_by_name(sec, "Twin Strike")
	var twin_hits := 0
	if twin:
		for e in twin.effects:
			if e is DamageEffect:
				twin_hits = e.hits
	_check("Twin Strike is a Physical 2-hit (SECONDARY, hits == 2)",
		twin != null and twin.personality == CardData.PersonalityType.SECONDARY
		and twin_hits == 2)

	# Whetstone: the pool's Strength engine (self-Strength, SECONDARY).
	var whet := _card_by_name(sec, "Whetstone")
	var whet_str := false
	if whet:
		for e in whet.effects:
			if e is StatusApplyEffect and e.status_effect == StatusEffects.STRENGTH \
					and e.apply_to_source and e.value >= 2:
				whet_str = true
	_check("Whetstone builds Strength (self +2, SECONDARY)",
		whet != null and whet_str and whet.personality == CardData.PersonalityType.SECONDARY)

	# End-to-end: Twin Strike RIDES Strength. Strength is added per hit, so at +3 Strength a
	# 6×2 attack lands for 2×(6+3)=18. Passion pinned to Steady so the zone modifier is flat.
	var eng := CombatEngine.new()
	add_child(eng)
	eng.start_combat([], 50, 50, [_dummy_attacker()])  # 100-HP dummy, 0 block
	RunManager.passion.current_value = 0
	eng.player_stats.apply_status(StatusEffects.STRENGTH, 3)
	var shot := twin.duplicate_card()
	eng.piles.hand.append(shot)
	eng.energy = 3
	var hp_before := eng.enemies[0].stats.current_hp
	eng.play_card(shot, eng.enemies[0].stats)
	_check("Twin Strike rides Strength (2×(6+3) = 18 at +3 Strength)",
		eng.enemies[0].stats.current_hp == hp_before - 18)
	eng.free()
	RunManager.passion.current_value = 0


## The Emo Hybrid's innate control-heal passive (the Water attrition answer): landing Weak
## or Frozen on an ENEMY mends the player by CharacterData.control_heal; enemy-applied CC
## and applications at full HP do not. Auto-gated to Water's control statuses so a Physical
## build never triggers it.
func _test_control_heal() -> void:
	var ch := CharacterPool.build_emo_hybrid()
	_check("Emo Hybrid has a control-heal passive", ch.control_heal > 0)
	RunManager.current_character = ch
	var eng := CombatEngine.new()
	add_child(eng)
	eng.start_combat([], 50, 80, [_dummy_attacker()])  # wounded (50/80) so there's room to heal
	var hp0 := eng.player_stats.current_hp
	eng.apply_status_effect(eng.enemies[0].stats, StatusEffects.WEAK, 1)
	_check("landing Weak on an enemy heals the player by control_heal",
		eng.player_stats.current_hp == hp0 + ch.control_heal)
	var hp1 := eng.player_stats.current_hp
	eng.apply_status_effect(eng.enemies[0].stats, StatusEffects.STUN, 1)
	_check("landing Frozen on an enemy also heals",
		eng.player_stats.current_hp == hp1 + ch.control_heal)
	# Enemy-applied Weak on the PLAYER must never heal (gated to enemy targets).
	var hp2 := eng.player_stats.current_hp
	eng.apply_status_effect(eng.player_stats, StatusEffects.WEAK, 1)
	_check("enemy CC on the player does NOT heal", eng.player_stats.current_hp == hp2)
	eng.free()
	_setup_run_state()  # restore the baseline test character + passion for later tests


## The three new Sep-2026 regulars (#18 roster thickening): each exists with its
## signature move, and the two debuff signatures actually apply to the PLAYER (Squire's
## Vulnerable, Acolyte's Weak), the new "throttle you" threats.
func _test_new_regulars() -> void:
	var maa := EnemyPool.man_at_arms()
	_check("Man-at-Arms exists with Overhead Chop",
		maa.enemy_name == "Man-at-Arms" and _has_move(maa, "Overhead Chop"))

	var squire := EnemyPool.corrupted_squire()
	_check("Masterless Squire exists with Expose Weakness",
		squire.enemy_name == "Masterless Squire" and _has_move(squire, "Expose Weakness"))

	var acolyte := EnemyPool.prophets_acolyte()
	_check("Prophet's Acolyte exists with Sap Will",
		acolyte.enemy_name == "Prophet's Acolyte" and _has_move(acolyte, "Sap Will"))

	# End-to-end: the two debuffs land on the player (not self), via the real engine.
	var eng := CombatEngine.new()
	add_child(eng)
	eng.start_combat([], 50, 50, [EnemyPool.corrupted_squire()])
	_move_by_name(squire, "Expose Weakness").effects[0].apply(
		eng.enemies[0].stats, eng.player_stats, eng)
	_check("Squire's Expose Weakness puts Vulnerable on the player",
		eng.player_stats.has_status(StatusEffects.VULNERABLE))
	_move_by_name(acolyte, "Sap Will").effects[0].apply(
		eng.enemies[0].stats, eng.player_stats, eng)
	_check("Acolyte's Sap Will puts Weak on the player",
		eng.player_stats.get_status_stacks(StatusEffects.WEAK) == 2)
	eng.free()


## The Oct-2026 content-furnishing enemies: the reach-pierce Pikeman, the escalation
## Hollow Herald, the Poison-stacking Wasting Knight, and the self-healing Hollow Prelate
## elite. Each is checked for its signature mechanic end-to-end through the real engine.
func _test_content_enemies() -> void:
	# Pikeman: the Pike Thrust carries pierce, and a piercing hit bypasses part of block.
	var cross := EnemyPool.corrupted_pikeman()
	var bolt := _move_by_name(cross, "Pike Thrust")
	var bolt_pierce := 0
	if bolt:
		for e in bolt.effects:
			if e is DamageEffect:
				bolt_pierce = e.pierce
	_check("Pikeman's Pike Thrust pierces block", bolt != null and bolt_pierce > 0)

	var eng := CombatEngine.new()
	add_child(eng)
	eng.start_combat([], 50, 50, [EnemyPool.corrupted_pikeman()])
	eng.player_stats.gain_block(10)
	# 11 dmg, pierce 5: 5 bypasses block straight to HP, the other 6 soaks block (10 -> 4).
	bolt.effects[0].apply(eng.enemies[0].stats, eng.player_stats, eng)
	_check("a piercing thrust bypasses part of block (HP -5, block 10 -> 4)",
		eng.player_stats.current_hp == 45 and eng.player_stats.block == 4)
	# Pierce can't deal more than the hit: 4 dmg / pierce 10 into no block = 4 HP, not 10.
	eng.player_stats.current_hp = 50
	eng.player_stats.reset_block()
	eng.deal_damage(eng.player_stats, 4, eng.enemies[0].stats, 10)
	_check("pierce is capped at the hit (4 dmg / pierce 10 -> HP -4)",
		eng.player_stats.current_hp == 46)
	eng.free()

	# Hollow Herald: the banner buffs ALL allies' Strength and compounds each turn it fires.
	var herald := EnemyPool.hollow_herald()
	var standard := _move_by_name(herald, "Blank Standard")
	var is_banner := false
	if standard:
		for e in standard.effects:
			if e is StatusApplyEffect and e.apply_to_allies \
					and e.status_effect == StatusEffects.STRENGTH:
				is_banner = true
	_check("Herald's Blank Standard buffs all allies' Strength", standard != null and is_banner)

	var heng := CombatEngine.new()
	add_child(heng)
	heng.start_combat([], 50, 50, [EnemyPool.hollow_herald(), _dummy_attacker()])
	standard.effects[0].apply(heng.enemies[0].stats, heng.player_stats, heng)
	standard.effects[0].apply(heng.enemies[0].stats, heng.player_stats, heng)
	_check("the banner ramps the group's Strength each turn (+1 -> +2 on the ally)",
		heng.enemies[1].stats.get_status_stacks(StatusEffects.STRENGTH) == 2
		and heng.enemies[0].stats.get_status_stacks(StatusEffects.STRENGTH) == 2)
	heng.free()

	# Wasting Knight: the Waste stacks Poison on the player, which then bleeds through on tick.
	var rot := EnemyPool.rotting_knight()
	_check("Wasting Knight exists with Wasting Cut + The Waste",
		rot.enemy_name == "Wasting Knight"
		and _has_move(rot, "Wasting Cut") and _has_move(rot, "The Waste"))
	var reng := CombatEngine.new()
	add_child(reng)
	reng.start_combat([], 50, 50, [EnemyPool.rotting_knight()])
	_move_by_name(rot, "The Waste").effects[0].apply(
		reng.enemies[0].stats, reng.player_stats, reng)
	_check("The Waste puts 5 Poison on the player (front-loaded rework)",
		reng.player_stats.get_status_stacks(StatusEffects.POISON) == 5)
	reng.tick_start_of_turn(reng.player_stats)
	_check("Poison bleeds through on tick (HP -5, Poison 5 -> 4)",
		reng.player_stats.current_hp == 45
		and reng.player_stats.get_status_stacks(StatusEffects.POISON) == 4)
	reng.free()

	# Hollow Prelate: the self-heal mends it (clamped to max) and fires enemy_healed; a heal
	# at full HP does nothing (so it only bites once you've chipped it).
	var prelate := EnemyPool.the_hollow_prelate()
	var font := _move_by_name(prelate, "Draw on the Font")
	var self_heals := false
	if font:
		for e in font.effects:
			if e is HealEffect and e.apply_to_source:
				self_heals = true
	_check("Prelate's Draw on the Font is a self-heal", font != null and self_heals)

	var peng := CombatEngine.new()
	add_child(peng)
	peng.start_combat([], 50, 50, [EnemyPool.the_hollow_prelate()])
	var healed_fired := [false]
	var on_heal := func(_en, _amt, _hp): healed_fired[0] = true
	Events.enemy_healed.connect(on_heal)
	var pstats: CombatantStats = peng.enemies[0].stats
	pstats.current_hp = pstats.max_hp - 15  # wounded, so a 14 heal has room
	font.effects[0].apply(pstats, peng.player_stats, peng)
	_check("the Prelate self-heal mends it and fires enemy_healed",
		pstats.current_hp == pstats.max_hp - 1 and healed_fired[0])
	pstats.current_hp = pstats.max_hp
	font.effects[0].apply(pstats, peng.player_stats, peng)
	_check("a self-heal at full HP does nothing", pstats.current_hp == pstats.max_hp)
	Events.enemy_healed.disconnect(on_heal)
	peng.free()


## Maelstrom is the X-cost torrent (#21): x_cost card carrying an x_scaled DamageEffect,
## and end-to-end it strikes once per energy spent (5 x 3 = 15 at full energy, zeroing it).
func _test_xcost_maelstrom() -> void:
	var mael: CardData = null
	for c in CardPool.build_emo_primary_pool():
		if c.card_name == "Maelstrom":
			mael = c
	var flagged := mael != null and mael.x_cost
	var x_eff := false
	if mael:
		for e in mael.effects:
			if e is DamageEffect and e.x_scaled:
				x_eff = true
	_check("Maelstrom is an x_cost card with an x_scaled DamageEffect", flagged and x_eff)

	var eng := CombatEngine.new()
	add_child(eng)
	eng.start_combat([], 50, 50, [_dummy_attacker()])  # 100-HP dummy, 0 block
	var shot := mael.duplicate_card()
	eng.piles.hand.append(shot)
	eng.energy = 3  # X = 3
	var hp_before := eng.enemies[0].stats.current_hp
	eng.play_card(shot, eng.enemies[0].stats)
	_check("Maelstrom spends all energy and strikes 5x3=15 at X=3",
		eng.enemies[0].stats.current_hp == hp_before - 15 and eng.energy == 0)
	eng.free()


## The swing gear: Wellspring surges Passion + each turn (uncommon after the rarity
## nerf), Leaden Vow settles it − each turn, one relic per pole so a build-around
## player can commit fast in either direction.
func _test_swing_relics() -> void:
	var well := RelicPool.get_relic_by_name("Wellspring of Resolve")
	_check("Wellspring is Uncommon and +2 Passion/turn (toward Blazing)",
		well != null and well.rarity == RelicData.RelicRarity.UNCOMMON
		and well.trigger == RelicData.RelicTrigger.ON_TURN_START
		and well.effect == RelicData.RelicEffect.GAIN_PASSION and well.value == 2)
	var vow := RelicPool.get_relic_by_name("Leaden Vow")
	_check("Leaden Vow is −2 Passion/turn (toward Hollow)",
		vow != null and vow.trigger == RelicData.RelicTrigger.ON_TURN_START
		and vow.effect == RelicData.RelicEffect.GAIN_PASSION and vow.value == -2)


## The False Prophet's escalating pull (design pass Sep 2026): it builds Zealotry each
## sermon, and PassionCenterEffect multiplies its pull by the source's Zealotry, so a
## longer fight strips your pole harder (race to silence it).
func _test_prophet_escalation() -> void:
	var prophet := EnemyPool.false_prophet()
	var builds := false
	for m in prophet.moves:
		for e in m.effects:
			if e is StatusApplyEffect and e.apply_to_source \
					and e.status_effect == StatusEffects.ZEALOTRY:
				builds = true
	_check("Prophet builds Zealotry each sermon", builds)

	# The pull escalates with the source's Zealotry: same base strength pulls HARDER with
	# stacks (leaves you closer to center).
	var eff = load("res://scripts/core/effects/passion_center_effect.gd").new()
	eff.strength = 0.2
	var src := CombatantStats.new(100, 100)
	RunManager.passion.current_value = 60
	eff.apply(src, null, null)                    # 0 Zealotry → mild pull
	var base_after: int = RunManager.passion.current_value
	RunManager.passion.current_value = 60
	src.apply_status(StatusEffects.ZEALOTRY, 5)
	eff.apply(src, null, null)                    # 5 Zealotry → stronger pull
	_check("Prophet pull escalates with Zealotry (stronger with stacks)",
		RunManager.passion.current_value < base_after)
	RunManager.passion.current_value = 0


## The 10-card self-scaling starter (design pass Sep 2026): leaned neutrals (Strike −1 /
## Defend +1, both NEUTRAL so no zone penalty), Water's Ebb applies Weak (its control/early
## defense), Physical's Tempered Strike gains Strength (the ramp / damage buff).
func _test_starter_deck() -> void:
	var deck := CharacterPool.emo_starting_deck()
	_check("starter deck is 11 cards", deck.size() == 11)
	var by_name := {}
	for c in deck:
		by_name[c.card_name] = c

	# The strongest single-target base attack must be Physical (big singles = Physical lane).
	var strongest: CardData = null
	var strongest_dmg := -1
	for c in deck:
		for e in c.effects:
			if e is DamageEffect and e.hits == 1 and e.value > strongest_dmg:
				strongest_dmg = e.value
				strongest = c
	_check("strongest single-target starter attack is Physical",
		strongest != null and strongest.personality == CardData.PersonalityType.SECONDARY)

	# Physical Vulnerable enabler (Sunder): the big-hit setup.
	var sunder: CardData = by_name.get("Sunder")
	var sunder_vuln := false
	if sunder:
		for e in sunder.effects:
			if e is StatusApplyEffect and e.status_effect == StatusEffects.VULNERABLE \
					and not e.apply_to_source:
				sunder_vuln = true
	_check("Sunder is a Physical Vulnerable enabler (SECONDARY)",
		sunder != null and sunder_vuln and sunder.personality == CardData.PersonalityType.SECONDARY)
	var strike: CardData = by_name.get("Strike")
	var defend: CardData = by_name.get("Defend")
	_check("Strike is NEUTRAL with a −1 Passion lean (toward Physical)",
		strike != null and strike.personality == CardData.PersonalityType.NEUTRAL
		and _sum_passion(strike) == -1)
	_check("Defend is NEUTRAL with a +1 Passion lean (toward Water)",
		defend != null and defend.personality == CardData.PersonalityType.NEUTRAL
		and _sum_passion(defend) == 1)
	var ebb: CardData = by_name.get("Ebb")
	var ebb_weak := false
	if ebb:
		for e in ebb.effects:
			if e is StatusApplyEffect and e.status_effect == StatusEffects.WEAK \
					and not e.apply_to_source:
				ebb_weak = true
	_check("Ebb (Water seed) applies Weak and is PRIMARY",
		ebb != null and ebb_weak and ebb.personality == CardData.PersonalityType.PRIMARY)
	var temp: CardData = by_name.get("Tempered Strike")
	var temp_str := false
	if temp:
		for e in temp.effects:
			if e is StatusApplyEffect and e.status_effect == StatusEffects.STRENGTH \
					and e.apply_to_source:
				temp_str = true
	_check("Tempered Strike (Physical ramp) gains Strength and is SECONDARY",
		temp != null and temp_str and temp.personality == CardData.PersonalityType.SECONDARY)


## Map readability: the generated graph must be planar (no two edges cross) after the
## _remove_edge_crossings straightening pass. Checks grid columns over many seeds: the
## cosmetic jitter is too small to reorder columns, so grid-planarity == drawn-planarity.
func _test_map_planarity() -> void:
	var crossed := 0
	for s in range(30):
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var map := MapGenerator.generate(rng, &"camelot", 1)
		if _map_has_crossing(map):
			crossed += 1
	_check("map is planar: no crossing edges over 30 seeds", crossed == 0)


## True if any two edges on a floor-pair cross. Edges (c1→c2) and (c3→c4) cross iff their
## column orders disagree at start vs end, i.e. (c1−c3)·(c2−c4) < 0. Shared endpoints
## (fan-in/out, incl. the boss merge) give a 0 product, correctly not a crossing.
func _map_has_crossing(map: MapData) -> bool:
	for f in range(0, map.floor_count - 1):
		var edges := []
		for node in map.get_nodes_on_floor(f):
			for nid in node.next_nodes:
				var t: MapNode = map.nodes[nid]
				if t.floor_num == f + 1:
					edges.append([node.column, t.column])
		for i in range(edges.size()):
			for j in range(i + 1, edges.size()):
				if (edges[i][0] - edges[j][0]) * (edges[i][1] - edges[j][1]) < 0:
					return true
	return false


## Content is looked up by (realm, config). Camelot's row serves what it always has. A row with
## nothing in it refuses loudly and serves nothing, never Camelot's. A realm marked implemented with
## an empty row fails here, so the flag cannot go up before the content does.
func _test_realm_routes() -> void:
	print("-- Realm routes --")
	_check("a fresh config sits on the realm's first route", RealmConfig.new().route_id == RealmRoutes.BASE)
	_check("Camelot's route has its regulars and all 11 pool events",
		EnemyPool.has_encounters(&"camelot", RealmRoutes.BASE)
		and EventPool.pool_for(&"camelot", RealmRoutes.BASE).size() == 11)
	_check("Camelot's route serves Sir Caedmon and names its bosses",
		EnemyPool.get_boss()[0].enemy_name == "Sir Caedmon" and EnemyPool.boss_name(1) == "Sir Caedmon")

	var saved_realm := RunManager.current_realm_id
	var saved_config := RunManager.realm_config
	RunManager.current_realm_id = &"journey_to_the_west"
	RunManager.realm_config = RealmConfig.new()
	print("  (the ERROR lines that follow are empty tables refusing, on purpose)")
	_check("an empty realm serves no regular fight, Camelot's or anyone's",
		EnemyPool.get_combat_encounter(4).is_empty())
	_check("nor an elite", EnemyPool.get_elite_encounter().is_empty())
	_check("nor a boss, and it names none", EnemyPool.get_boss().is_empty() and EnemyPool.boss_name(1) == "")
	_check("nor an event", EventPool._build_pool().is_empty()
		and EventPool.get_random_event(RngManager.event_rng) == null
		and EventPool.get_random_event_filtered(RngManager.event_rng, true) == null)
	RunManager.current_realm_id = saved_realm
	RunManager.realm_config = saved_config

	# Purple is forbidden on a frame, so no realm's aurora may sit in the purple hues at any act.
	var purple_bands := 0
	for realm in RealmRegistry.get_all_realms():
		for band: Color in realm.aurora_lower_by_act + realm.aurora_upper_by_act:
			if band.s > 0.2 and band.h > 0.69 and band.h < 0.92:
				purple_bands += 1
	_check("no aurora band is purple, at any act", purple_bands == 0)

	# Loud on every run until the picks land, and a failure the moment a realm claims it is ready.
	for realm in RealmRegistry.get_all_realms():
		var ready_to_ship: bool = EnemyPool.has_encounters(realm.realm_id, RealmRoutes.BASE) \
			and not EnemyPool.table_for(realm.realm_id, RealmRoutes.BASE).get("elites", []).is_empty() \
			and EnemyPool.table_for(realm.realm_id, RealmRoutes.BASE).has("boss") \
			and EventPool.has_events(realm.realm_id, RealmRoutes.BASE)
		if realm.implemented:
			_check("implemented realm %s has regulars, elites, a boss and events" % realm.realm_id, ready_to_ship)
		elif not ready_to_ship:
			print("  PENDING %s is not a whole realm yet: its table is empty or only an edge" % realm.realm_id)


## An elite key no arm of `_elite` knows is named as an error, and the Champion still takes the
## fight, so a mistyped key never leaves a floor without one.
func _test_unknown_elite_key() -> void:
	print("  (one ERROR line follows, on purpose: the route names the unknown elite 'no_such_elite')")
	var fielded: EnemyData = EnemyPool._elite("no_such_elite", 1.0)
	_check("an unknown elite key still fields the Champion",
		fielded != null and fielded.enemy_name == EnemyPool.champion_of_the_usurper(1.0).enemy_name)


## The realm-config system: neutral by default, and the knobs flow through: enemy difficulty
## scales encounter HP, and elite frequency biases the map's elite count (without breaking
## planarity).
func _test_realm_config() -> void:
	var cfg := RealmConfig.new()
	_check("RealmConfig defaults are neutral",
		cfg.enemy_difficulty_mult == 1.0 and cfg.shop_price_mult == 1.0
		and cfg.elite_frequency_mult == 1.0 and cfg.reward_rarity_mult == 1.0
		and cfg.map_boon == &"")

	# Difficulty knob: a 2x multiplier scales the opener enemy's HP.
	var base_hp: int = EnemyPool.get_combat_encounter(0, 1.0)[0].max_health
	var hard_hp: int = EnemyPool.get_combat_encounter(0, 2.0)[0].max_health
	_check("difficulty knob scales encounter HP (2x > 1x)", hard_hp > base_hp)

	# Elite-frequency knob: over many seeds, a high multiplier yields more elite nodes than
	# the neutral map (the min-floor gate + no-two-in-a-row + elite cap still bound it).
	var elites_neutral := 0
	var elites_dense := 0
	for s in range(40):
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		elites_neutral += _count_elites(MapGenerator.generate(rng, &"camelot", 1, 1.0))
		rng.seed = s
		elites_dense += _count_elites(MapGenerator.generate(rng, &"camelot", 1, 4.0))
	_check("elite-frequency knob raises the elite count (4x > 1x over 40 seeds)",
		elites_dense > elites_neutral)

	# A raised elite frequency must not break map planarity.
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 7
	_check("map stays planar with a raised elite frequency",
		not _map_has_crossing(MapGenerator.generate(rng2, &"camelot", 1, 4.0)))

	# Pledge transform: Court (elite_frequency > 1) upgrades combats to NEW elites + records
	# them; Folk (weaken) flags the existing elites weakened. Both go on map.pledge_changes;
	# a neutral map records nothing.
	var ptrng := RandomNumberGenerator.new()
	ptrng.seed = 11
	var court_map := MapGenerator.generate(ptrng, &"camelot", 1, 1.4, false)
	var added := 0
	var added_are_elites := true
	for cid in court_map.pledge_changes:
		if court_map.pledge_changes[cid] == &"elite_added":
			added += 1
			if court_map.nodes[cid].node_type != MapNode.NodeType.ELITE:
				added_are_elites = false
	_check("Court pledge adds recorded new elites", added > 0 and added_are_elites)

	ptrng.seed = 11
	var folk_map := MapGenerator.generate(ptrng, &"camelot", 1, 1.0, true)
	var elite_ct := 0
	for fid in folk_map.nodes:
		if folk_map.nodes[fid].node_type == MapNode.NodeType.ELITE:
			elite_ct += 1
	var weak_records := 0
	var weak_flagged := true
	for fid in folk_map.pledge_changes:
		if folk_map.pledge_changes[fid] == &"weakened":
			weak_records += 1
			if not folk_map.nodes[fid].weakened:
				weak_flagged = false
	_check("Folk pledge weakens all existing elites (flagged + recorded)",
		elite_ct > 0 and weak_records == elite_ct and weak_flagged)

	_check("a neutral map records no pledge changes",
		MapGenerator.generate(RandomNumberGenerator.new(), &"camelot", 1, 1.0, false).pledge_changes.is_empty())

	# Raider questline placement: a camelot act-1 map seats a giver (an event node) and a
	# payoff that is DOWNSTREAM of and FORWARD-REACHABLE FROM it, so an accepted quest can
	# never be stranded. Checked across seeds; placement should essentially always succeed.
	var q_placed := 0
	var q_payoff_ok := true
	var q_giver_is_event := true
	for s in range(40):
		var qrng := RandomNumberGenerator.new()
		qrng.seed = 200 + s
		var qmap := MapGenerator.generate(qrng, &"camelot", 1, 1.0, false)
		var giver_id := -1
		var payoff_id := -1
		for id in qmap.nodes:
			if qmap.nodes[id].quest_giver_id == &"raiders":
				giver_id = id
			if qmap.nodes[id].quest_payoff_id == &"raiders":
				payoff_id = id
		if giver_id == -1 or payoff_id == -1:
			continue
		q_placed += 1
		if qmap.nodes[giver_id].node_type != MapNode.NodeType.EVENT:
			q_giver_is_event = false
		var reach := _forward_reachable(qmap, giver_id)
		if not reach.has(payoff_id) \
				or qmap.nodes[payoff_id].floor_num <= qmap.nodes[giver_id].floor_num:
			q_payoff_ok = false
	_check("raider questline places a giver + payoff on most seeds", q_placed >= 36)
	_check("quest giver is an event node", q_giver_is_event)
	_check("quest payoff is downstream + forward-reachable from the giver", q_payoff_ok)

	# The payoff fight composes The Boar + two Weald Raiders (pledge-agnostic by construction).
	var band := EnemyPool.get_raider_band()
	var band_names := PackedStringArray()
	for e in band:
		band_names.append(e.enemy_name)
	_check("raider band is The Boar + two Weald Raiders",
		band.size() == 3 and band_names.count("The Boar") == 1
		and band_names.count("Weald Raider") == 2)

	# Campfire treasure: a random fire exposes a cache node downstream of the player. Over
	# seeds, standing at an early-interior node finds a valid payoff (so the selection gate
	# rarely has to swap the Campfire out), and any picked payoff is a COMBAT node strictly
	# downstream, forward-reachable, and not already reserved (never the raider payoff).
	var t_available := 0
	var t_pick_ok := true
	for s in range(40):
		var trng := RandomNumberGenerator.new()
		trng.seed = 500 + s
		var tmap := MapGenerator.generate(trng, &"camelot", 1, 1.0, false)
		var from_id := -1
		for id in tmap.nodes:
			if tmap.nodes[id].floor_num == 3:
				from_id = id
				break
		if from_id == -1:
			continue
		if not MapGenerator.has_treasure_payoff(tmap, from_id):
			continue
		t_available += 1
		var pid := MapGenerator.pick_treasure_payoff(tmap, from_id, trng)
		if pid == -1:
			t_pick_ok = false
			continue
		var pn: MapNode = tmap.nodes[pid]
		if pn.node_type != MapNode.NodeType.COMBAT \
				or pn.floor_num <= tmap.nodes[from_id].floor_num \
				or pn.quest_payoff_id != &"" \
				or not _forward_reachable(tmap, from_id).has(pid):
			t_pick_ok = false
	_check("campfire treasure finds a downstream payoff from an early node on most seeds",
		t_available >= 30)
	_check("campfire treasure pick is a downstream, forward-reachable, unreserved combat node",
		t_pick_ok)

	# The barrow-warden treasure fight is a solo, elite-weight body; its relic is quest-only.
	var warden := EnemyPool.get_barrow_warden()
	_check("barrow-warden is a solo fight (The Barrow-Warden)",
		warden.size() == 1 and warden[0].enemy_name == "The Barrow-Warden")
	_check("Barrow-Warden's Mail exists in the quest pool",
		RelicPool.get_relic_by_name("Barrow-Warden's Mail") != null)

	# The selection gate: treasure-reveal events are dropped when no payoff is allowed, and
	# reachable when it is. (The Campfire is the only such event.)
	var gate_rng := RandomNumberGenerator.new()
	gate_rng.seed = 77
	var saw_campfire_when_blocked := false
	for i in 200:
		if EventPool.get_random_event_filtered(gate_rng, false).requires_treasure_payoff:
			saw_campfire_when_blocked = true
			break
	_check("treasure-reveal events are excluded when no payoff is available",
		not saw_campfire_when_blocked)
	var saw_campfire_when_allowed := false
	for i in 400:
		if EventPool.get_random_event_filtered(gate_rng, true).requires_treasure_payoff:
			saw_campfire_when_allowed = true
			break
	_check("treasure-reveal events can appear when a payoff is available",
		saw_campfire_when_allowed)

	# The Campfire event carries the cache-reveal option (arms_quest = campfire) + the gate flag.
	var campfire_ev: EventData = null
	for ev in EventPool._build_pool():
		if ev.requires_treasure_payoff:
			campfire_ev = ev
			break
	var campfire_has_arm := false
	if campfire_ev:
		for ch in campfire_ev.choices:
			if ch.arms_quest == &"campfire":
				campfire_has_arm = true
	_check("the Campfire event gates on a payoff and offers the cache-reveal option",
		campfire_ev != null and campfire_has_arm)

	# Multi-quest state: two questlines can be armed + tracked independently.
	RunManager.active_quests = {}
	RunManager.arm_quest(&"raiders")
	RunManager.arm_quest(&"campfire")
	_check("two questlines can be armed at once",
		RunManager.is_quest_active(&"raiders") and RunManager.is_quest_active(&"campfire"))
	RunManager.complete_quest(&"raiders")
	_check("completing one questline leaves the other active + incomplete",
		RunManager.is_quest_completed(&"raiders")
		and not RunManager.is_quest_completed(&"campfire")
		and RunManager.is_quest_active(&"campfire"))
	RunManager.mark_quest_revealed(&"raiders")
	_check("first_unrevealed_quest returns the still-unrevealed questline",
		RunManager.first_unrevealed_quest() == &"campfire")
	RunManager.active_quests = {}  # restore

	# Reward-rarity knob: a > 1 mult biases card rarity rolls toward RARE.
	RunManager.realm_config = RealmConfig.new()
	var rr_rng := RandomNumberGenerator.new()
	rr_rng.seed = 123
	var rare_neutral := 0
	for i in 3000:
		if CardPool._roll_rarity(rr_rng) == CardData.CardRarity.RARE:
			rare_neutral += 1
	RunManager.realm_config.reward_rarity_mult = 1.8
	rr_rng.seed = 123
	var rare_rich := 0
	for i in 3000:
		if CardPool._roll_rarity(rr_rng) == CardData.CardRarity.RARE:
			rare_rich += 1
	_check("reward_rarity_mult biases card rolls toward RARE", rare_rich > rare_neutral)
	RunManager.realm_config = RealmConfig.new()  # restore neutral

	# The liaison + boon + quest relics exist (quest pool) and never leak into reward rolls.
	_check("liaison + boon + quest relics exist in the quest pool",
		RelicPool.get_relic_by_name("Bram's Briefing") != null
		and RelicPool.get_relic_by_name("Neve's Kit") != null
		and RelicPool.get_relic_by_name("The People's Line") != null
		and RelicPool.get_relic_by_name("Blooded Edge") != null
		and RelicPool.get_relic_by_name("Barrow-Warden's Mail") != null)
	var reward_names := PackedStringArray()
	var boon_rng := RandomNumberGenerator.new()
	boon_rng.seed = 5
	for i in 30:
		for r in RelicPool.get_reward_choices(boon_rng, 3):
			reward_names.append(r.relic_name)
	_check("boon + quest relics stay out of reward rolls",
		"Bram's Briefing" not in reward_names
		and "Neve's Kit" not in reward_names
		and "The People's Line" not in reward_names
		and "Blooded Edge" not in reward_names
		and "Barrow-Warden's Mail" not in reward_names)

	# Liaison gifts grant the two send-off relics.
	RunManager.relics.clear()
	RunManager.apply_liaison_gift(&"bram")
	RunManager.apply_liaison_gift(&"neve")
	_check("liaison gifts grant Bram's Briefing + Neve's Kit",
		RunManager.has_relic("Bram's Briefing") and RunManager.has_relic("Neve's Kit"))
	RunManager.relics.clear()

	# apply_realm_config is the single install path: sets config, applies passion_shift
	# once, queues the map_boon, and emits realm_configured.
	RunManager.passion.current_value = 0
	var pcfg := RealmConfig.new()
	pcfg.passion_shift = 6
	pcfg.map_boon = &"militia"
	var emitted := [false]
	var on_cfg := func(_r): emitted[0] = true
	Events.realm_configured.connect(on_cfg)
	RunManager.apply_realm_config(pcfg)
	_check("apply_realm_config installs the config", RunManager.realm_config == pcfg)
	_check("apply_realm_config applies passion_shift once", RunManager.passion.current_value == 6)
	_check("apply_realm_config queues the map_boon", RunManager.pending_map_boon == &"militia")
	_check("apply_realm_config emits realm_configured", emitted[0])
	Events.realm_configured.disconnect(on_cfg)

	# consume_map_boon grants the militia relic exactly once (map reloads re-run _ready).
	RunManager.relics.clear()
	RunManager.consume_map_boon()
	_check("consume_map_boon grants the militia relic", RunManager.has_relic("The People's Line"))
	RunManager.consume_map_boon()
	var militia_count := 0
	for r in RunManager.relics:
		if r.relic_name == "The People's Line":
			militia_count += 1
	_check("consume_map_boon is one-shot", militia_count == 1)

	# Restore neutral state for the tests that follow.
	RunManager.relics.clear()
	RunManager.realm_config = RealmConfig.new()
	RunManager.pending_map_boon = &""
	RunManager.passion.current_value = 0


## The Oct-2026 faction/liaison events: Scriptorium (Bram, folk-gated), Tourney (court-
## gated), Last Cart Out (Neve). Each must be in the random pool, with its gated option
## wired to the right faction so the pledge opens one side and locks the other.
func _test_new_events() -> void:
	var by_name := {}
	for ev in EventPool._build_pool():
		by_name[ev.event_name] = ev
	_check("The Scriptorium, The Tourney, and The Last Cart Out are in the pool",
		by_name.has("The Scriptorium") and by_name.has("The Tourney")
		and by_name.has("The Last Cart Out"))

	var scriptorium: EventData = by_name.get("The Scriptorium")
	var has_folk_gate := false
	if scriptorium:
		for ch in scriptorium.choices:
			if ch.requires_favor == &"folk":
				has_folk_gate = true
	_check("The Scriptorium has a folk-gated option", has_folk_gate)

	var tourney: EventData = by_name.get("The Tourney")
	var has_court_gate := false
	if tourney:
		for ch in tourney.choices:
			if ch.requires_favor == &"court":
				has_court_gate = true
	_check("The Tourney has a court-gated option", has_court_gate)

	var cart: EventData = by_name.get("The Last Cart Out")
	_check("The Last Cart Out offers a spread of choices",
		cart != null and cart.choices.size() >= 3)


## The Room That Isn't (Cass's intro) is scheduled as the guaranteed 2nd event of a Camelot
## run, and its step-in grants the "house_that_was" memory card. Verifies the end-to-end
## wiring: start_run registration -> the scheduling ordinal -> a resolvable grant id.
func _test_scheduled_room() -> void:
	RunManager.start_run(CharacterPool.build_emo_hybrid())  # defaults to camelot
	_check("a Camelot run schedules The Room as the 2nd event",
		RunManager.scripted_event_schedule.get(2, &"") == &"room_that_isnt")
	RunManager.ordinary_event_count = 0
	RunManager.next_ordinary_event_script()                 # 1st event: random
	_check("the 2nd ordinary event resolves to The Room",
		RunManager.next_ordinary_event_script() == &"room_that_isnt")
	_check("The Room's granted memory card resolves",
		CardPool.get_memory_card(&"house_that_was") != null)
	# start_run reset the run; restore the suite's baseline character + passion + encounter bag.
	_setup_run_state()
	EnemyPool.reset_encounter_state()


## Memory ("Remembrance") cards (Oct 2026): the three Emo/Cairn memory cards and their
## new mechanics: a player heal that shows in combat, Passion-distance-scaled damage with
## an on-kill energy refund, and a run-persistent decaying draw. Each is flagged is_memory,
## RARE, and kept out of the normal reward pools by construction.
func _test_memory_cards() -> void:
	var house := CardPool.get_memory_card(&"house_that_was")
	var carried := CardPool.get_memory_card(&"everything_i_carried_out")
	var name_card := CardPool.get_memory_card(&"name_i_gave_myself")
	_check("all three memory cards build by id",
		house != null and carried != null and name_card != null)
	_check("memory cards are flagged is_memory + RARE",
		house.is_memory and carried.is_memory and name_card.is_memory
		and house.rarity == CardData.CardRarity.RARE)
	_check("get_memory_card returns null for an unknown id",
		CardPool.get_memory_card(&"nope") == null)
	_check("build_memory_cards returns all three", CardPool.build_memory_cards().size() == 3)
	_check("duplicate_card preserves is_memory", house.duplicate_card().is_memory)

	# Memory cards never leak into the normal card pools (gated by construction).
	var leaked := false
	for c in CardPool.build_emo_primary_pool() + CardPool.build_emo_secondary_pool():
		if c.is_memory:
			leaked = true
	_check("no memory card appears in the normal Emo pools", not leaked)

	# Card 1 (The House That Was): its heal routes through the live player_stats so it
	# actually shows in combat (not RunManager, which would be clobbered on win). Play it
	# wounded and the combat HP goes up, block lands, and Intangible is applied.
	var eng := CombatEngine.new()
	add_child(eng)
	eng.start_combat([], 50, 80, [_dummy_attacker()])  # wounded 50/80
	RunManager.passion.current_value = 0
	var healed_fired := [false]
	var on_heal := func(_amt, _hp): healed_fired[0] = true
	Events.player_healed.connect(on_heal)
	var h := house.duplicate_card()
	eng.piles.hand.append(h)
	eng.energy = 3
	eng.play_card(h, eng.player_stats)
	_check("House That Was heals the live combat HP (+6) and fires player_healed",
		eng.player_stats.current_hp == 56 and healed_fired[0])
	_check("House That Was lands block + Intangible",
		eng.player_stats.block == 15 and eng.player_stats.has_status(StatusEffects.INTANGIBLE))
	Events.player_healed.disconnect(on_heal)
	eng.free()

	# Card 2 (Everything I Carried Out): damage scales with Passion distance from center,
	# and felling the target refunds energy. At Passion 12 (Steady, zone flat), distance 12
	# / divisor 4 = +3, so 8 -> 11 before the self-Strength (which applies after the hit).
	var eng2 := CombatEngine.new()
	add_child(eng2)
	eng2.start_combat([], 50, 50, [_dummy_attacker()])  # 100-HP dummy, 0 block
	RunManager.passion.current_value = 12
	var carried_hit := carried.duplicate_card()
	eng2.piles.hand.append(carried_hit)
	eng2.energy = 3
	var hp_before := eng2.enemies[0].stats.current_hp
	eng2.play_card(carried_hit, eng2.enemies[0].stats)
	_check("Everything I Carried Out scales with Passion distance (8 +12/4 = 11 at dist 12)",
		eng2.enemies[0].stats.current_hp == hp_before - 11)
	_check("Everything I Carried Out grants self-Strength",
		eng2.player_stats.get_status_stacks(StatusEffects.STRENGTH) == 3)
	eng2.free()

	# On-kill energy refund: a low-HP target felled by the burst gives 2 energy back.
	var eng3 := CombatEngine.new()
	add_child(eng3)
	eng3.start_combat([], 50, 50, [_dummy_attacker()])
	RunManager.passion.current_value = 0
	eng3.enemies[0].stats.current_hp = 5  # the 8 base will fell it
	var finisher := carried.duplicate_card()
	eng3.piles.hand.append(finisher)
	eng3.energy = 3  # pays 2 -> 1, then +2 on kill -> 3
	eng3.play_card(finisher, eng3.enemies[0].stats)
	_check("Everything I Carried Out refunds 2 energy on a kill",
		eng3.enemies[0].stats.is_dead() and eng3.energy == 3)
	eng3.free()
	RunManager.passion.current_value = 0

	# Card 3 (The Name I Gave Myself): the draw decays by 1 each play and persists on the
	# instance (run-persistent). A fresh instance starts at 4.
	var nc := name_card.duplicate_card()
	var draw_eff: DrawEffect = null
	for e in nc.effects:
		if e is DrawEffect:
			draw_eff = e
	_check("Name I Gave Myself has a decaying draw starting at 4",
		draw_eff != null and draw_eff.value == 4 and draw_eff.decay_per_play == 1)
	var deng := CombatEngine.new()
	add_child(deng)
	deng.start_combat([], 50, 50, [_dummy_attacker()])
	draw_eff.apply(null, null, deng)
	var after1 := draw_eff.value
	draw_eff.apply(null, null, deng)
	var after2 := draw_eff.value
	_check("the draw forgets itself across plays (4 -> 3 -> 2)", after1 == 3 and after2 == 2)
	_check("duplicate_card preserves the decay state (a copy keeps the current count)",
		nc.duplicate_card().effects.any(func(e): return e is DrawEffect and e.value == 2))
	deng.free()


## The Reliquary (multi-stage memory event): the entry is in the random pool and chains into
## the struck beat with an HP cost; the chapel-beast mini-boss builds; and The Compassionate
## title is distinct from The Merciful. The payoff relic (now The Thurible, which retired the
## old Vigil Candle) is covered in _test_thurible. The struck/won prose beats live in
## event_scene (verified by compile + live).
func _test_reliquary() -> void:
	var reliq: EventData = null
	for ev in EventPool._build_pool():
		if ev.event_name == "The Reliquary":
			reliq = ev
	var chains := false
	var costs_hp := false
	if reliq:
		for ch in reliq.choices:
			if ch.next_event_id == &"reliquary_struck":
				chains = true
				if ch.hp_change < 0:
					costs_hp = true
	_check("The Reliquary entry is in the pool and chains to the struck beat with an HP cost",
		reliq != null and chains and costs_hp)

	# The chapel beast mini-boss: a multi-hit torrent + a self-heal reform (the "off the walls").
	var choir := EnemyPool.the_shattered_choir()
	var has_glass := false
	var has_reform_heal := false
	for m in choir.moves:
		if m.move_name == "Raining Glass":
			for e in m.effects:
				if e is DamageEffect and e.hits >= 3:
					has_glass = true
		if m.move_name == "Reform":
			for e in m.effects:
				if e is HealEffect and e.apply_to_source:
					has_reform_heal = true
	_check("The Shattered Choir has a multi-hit torrent + a self-heal reform",
		choir.enemy_name == "The Shattered Choir" and has_glass and has_reform_heal)

	# The Compassionate: a clutch-heal personality title (value 8), mechanically distinct from
	# The Merciful's post-combat heal.
	var comp := TitlePool.get_title(&"the_compassionate")
	var merc := TitlePool.get_title(&"the_merciful")
	_check("The Compassionate is a CLUTCH_HEAL personality title (8), distinct from The Merciful",
		comp != null and comp.category == TitleData.Category.PERSONALITY
		and comp.passive_effect == TitleData.EffectType.CLUTCH_HEAL and comp.original_value == 8
		and merc != null and merc.passive_effect != comp.passive_effect)
	_check("The Merciful heals per enemy death (3), off the post-combat lane",
		merc != null and merc.passive_effect == TitleData.EffectType.HEAL_ON_ENEMY_DEATH
		and merc.original_value == 3)

	# End-to-end: two bodies, two deaths, two mends, while the fight is still running.
	RunManager.award_title(&"the_merciful")
	RunManager.equip_title(0, &"the_merciful")
	var keng := CombatEngine.new()
	add_child(keng)
	keng.start_combat([], 50, 50, [_dummy_attacker(), _dummy_attacker()])
	keng.player_stats.current_hp = 20
	keng.deal_damage(keng.enemies[0].stats, 999, keng.player_stats)
	var after_one := keng.player_stats.current_hp
	keng.deal_damage(keng.enemies[1].stats, 999, keng.player_stats)
	var after_two := keng.player_stats.current_hp
	_check("The Merciful mends on each death during the fight (20 -> 23 -> 26)",
		after_one == 23 and after_two == 26)
	keng.free()
	# Freeing the engine must leave none of ITS handlers on the global death signal. The
	# signal itself keeps listeners for the life of the game (AudioManager is an autoload),
	# so the check is for the engine's own callable rather than for an empty list.
	var mercy_dangling := false
	for conn in Events.enemy_died.get_connections():
		var cb: Callable = conn["callable"]
		if cb.get_method() == &"_on_enemy_died_mercy":
			mercy_dangling = true
	_check("a freed engine leaves no dangling enemy_died connection", not mercy_dangling)
	RunManager.equip_title(0, &"")
	RunManager.earned_title_ids.erase(&"the_merciful")


## The Oct-2026 title/relic reworks, end-to-end through the real engine:
##  - The Compassionate (CLUTCH_HEAL): the first hit that drops the player below half HP mends
##    them once; it resolves before the lethal check, so a killing blow leaves them standing at
##    8 HP (death-save), and a second drop that combat does not re-trigger it.
##  - Momentum (relic): each player hit on an enemy raises attack damage by 1 for the rest of
##    the turn (first hit +0, second +1), and the ramp resets at the start of the next turn.
func _test_title_relic_reworks() -> void:
	# --- The Compassionate clutch heal ---
	RunManager.award_title(&"the_compassionate")
	RunManager.equip_title(0, &"the_compassionate")
	var ceng := CombatEngine.new()
	add_child(ceng)
	ceng.start_combat([], 50, 50, [_dummy_attacker()])  # full 50/50, half = 25
	# Drop below half: 50 -> 20, which is under 25, so the clutch mend fires once (+8 -> 28).
	ceng.deal_damage(ceng.player_stats, 30, ceng.enemies[0].stats)
	_check("The Compassionate mends once on the first drop below half HP (20 -> 28)",
		ceng.player_stats.current_hp == 28)
	# A second drop below half the same combat does NOT re-trigger (28 -> 23, no heal).
	ceng.deal_damage(ceng.player_stats, 5, ceng.enemies[0].stats)
	_check("the clutch heal fires only once per combat (28 -> 23, no re-heal)",
		ceng.player_stats.current_hp == 23)
	ceng.free()

	# A fight begun under half: a blow Block takes whole costs no HP and leaves the mend armed, and the
	# first blow that does cost HP is mended (20 -> 20, then 20 -> 15 -> 23).
	var hurt := CombatEngine.new()
	add_child(hurt)
	hurt.start_combat([], 20, 50, [_dummy_attacker()])
	hurt.player_stats.block = 30
	hurt.deal_damage(hurt.player_stats, 10, hurt.enemies[0].stats)
	var after_block: int = hurt.player_stats.current_hp
	hurt.player_stats.block = 0
	hurt.deal_damage(hurt.player_stats, 5, hurt.enemies[0].stats)
	_check("The Compassionate waits for a blow that costs HP when a fight begins under half (%d, then %d)" % [
		after_block, hurt.player_stats.current_hp], after_block == 20 and hurt.player_stats.current_hp == 23)
	hurt.free()

	# Death-save: resolved before the lethal check, an otherwise-killing first blow (HP floors
	# at 0) leaves the player alive at the heal value (8) rather than dead.
	var deng := CombatEngine.new()
	add_child(deng)
	deng.start_combat([], 50, 50, [_dummy_attacker()])
	deng.deal_damage(deng.player_stats, 80, deng.enemies[0].stats)  # lethal: 50 -> 0 -> mend to 8
	_check("The Compassionate catches a killing blow (survives at 8, not dead)",
		deng.player_stats.current_hp == 8 and deng.phase != CombatEngine.Phase.BATTLE_LOST)
	deng.free()
	RunManager.equip_title(0, &"")
	RunManager.earned_title_ids.erase(&"the_compassionate")

	# --- Momentum relic ramp ---
	var mom := RelicPool.get_relic_by_name("Momentum")
	_check("Momentum is a RARE relic (value 1)",
		mom != null and mom.rarity == RelicData.RelicRarity.RARE and mom.value == 1)
	RunManager.relics.clear()
	RunManager.add_relic(mom)
	var meng := CombatEngine.new()
	add_child(meng)
	meng.start_combat([], 50, 50, [_dummy_attacker()])  # 100-HP dummy, 0 block
	var dummy := meng.enemies[0].stats
	var hp_before := dummy.current_hp
	meng.deal_damage(dummy, 5, meng.player_stats)  # 1st hit: +0 momentum -> 5
	var after_first := dummy.current_hp
	meng.deal_damage(dummy, 5, meng.player_stats)  # 2nd hit: +1 momentum -> 6
	var after_second := dummy.current_hp
	_check("Momentum's 2nd hit deals 1 more than the 1st (5 then 6)",
		hp_before - after_first == 5 and after_first - after_second == 6)
	# The ramp resets at the start of the next player turn (back to a 5-damage first hit).
	meng.start_player_turn()
	var hp_turn2 := dummy.current_hp
	meng.deal_damage(dummy, 5, meng.player_stats)
	_check("Momentum resets each turn (first hit of the new turn deals 5 again)",
		hp_turn2 - dummy.current_hp == 5)
	meng.free()
	RunManager.relics.clear()


## The Thurible (the Reliquary censer toggle relic): it exists as a quest-only RARE read
## directly by the engine (NONE effect, swing 3 at turn-start); never leaks into reward rolls;
## the old Vigil Candle it replaced is retired; the mode toggles both ways and defaults Blazing;
## and end-to-end the turn-start swing pushes Passion +3 in Blazing mode / -3 in Hollow mode.
func _test_thurible() -> void:
	var thur := RelicPool.get_relic_by_name("The Thurible")
	_check("The Thurible exists (quest-only RARE, NONE effect read directly, swing 3 at turn start)",
		thur != null and thur.rarity == RelicData.RelicRarity.RARE
		and thur.effect == RelicData.RelicEffect.NONE and thur.value == 3
		and thur.trigger == RelicData.RelicTrigger.ON_TURN_START)
	# Quest-only: never leaks into post-combat reward rolls (like Excalibur / the other quest relics).
	var names := PackedStringArray()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 30:
		for r in RelicPool.get_reward_choices(rng, 3):
			names.append(r.relic_name)
	_check("The Thurible stays out of reward rolls", "The Thurible" not in names)
	# The old Vigil Candle it replaced is fully retired from both relic pools.
	_check("Vigil Candle is retired (superseded by The Thurible)",
		RelicPool.get_relic_by_name("Vigil Candle") == null)

	# The per-fight mode toggles both directions; a fresh run defaults it to Blazing.
	RunManager.thurible_mode = RunManager.ThuribleMode.BLAZING
	RunManager.toggle_thurible_mode()
	_check("toggle_thurible_mode swings Blazing -> Hollow",
		RunManager.thurible_mode == RunManager.ThuribleMode.HOLLOW)
	RunManager.toggle_thurible_mode()
	_check("toggle_thurible_mode swings back Hollow -> Blazing",
		RunManager.thurible_mode == RunManager.ThuribleMode.BLAZING)

	# End-to-end through the real engine: with The Thurible held, each player turn-start swings
	# Passion by the mode's sign (test character volatility is 1.0, so +/-3 exactly).
	RunManager.relics.clear()
	RunManager.add_relic(thur)
	RunManager.thurible_mode = RunManager.ThuribleMode.BLAZING
	RunManager.passion.current_value = 0
	var beng := CombatEngine.new()
	add_child(beng)
	beng.start_combat([], 50, 50, [_dummy_attacker()])  # turn 1 start swings +3
	_check("The Thurible (Blazing) swings Passion +3 on turn 1",
		RunManager.passion.current_value == 3)
	beng.start_player_turn()  # next turn swings +3 again
	_check("The Thurible (Blazing) swings +3 again next turn (3 -> 6)",
		RunManager.passion.current_value == 6)
	beng.free()
	# Hollow mode pushes the other way.
	RunManager.thurible_mode = RunManager.ThuribleMode.HOLLOW
	RunManager.passion.current_value = 0
	var heng := CombatEngine.new()
	add_child(heng)
	heng.start_combat([], 50, 50, [_dummy_attacker()])  # turn 1 start swings -3
	_check("The Thurible (Hollow) swings Passion -3 on turn 1",
		RunManager.passion.current_value == -3)
	heng.free()
	RunManager.relics.clear()
	RunManager.thurible_mode = RunManager.ThuribleMode.BLAZING


## Event restructures (Oct 2026): the Tourney wager is a real win/lose gamble; its court ride
## costs HP; and the Shade at the Cross's power option is a one-shot next-combat boon that opens the
## next fight with +2 Strength and then clears.
func _test_event_reworks() -> void:
	var tourney: EventData = null
	var spirit: EventData = null
	for ev in EventPool._build_pool():
		if ev.event_name == "The Tourney":
			tourney = ev
		elif ev.event_name == "The Shade at the Cross":
			spirit = ev
	# The wager is a bet now (win/lose gold, both outcomes written), not a flat payout.
	var wager: EventData.EventChoice = tourney.choices[0] if tourney else null
	_check("The Tourney wager is a gamble (win > 0, lose < 0, both outcomes written, no flat gold)",
		wager != null and wager.gamble_win_gold > 0 and wager.gamble_lose_gold < 0
		and wager.gamble_win_text != "" and wager.gamble_lose_text != "" and wager.gold_change == 0)
	# The court ride now costs HP (jousting hurts) and stays court-gated with a card reward.
	var ride: EventData.EventChoice = null
	if tourney:
		for ch in tourney.choices:
			if ch.requires_favor == &"court":
				ride = ch
	_check("The Tourney court ride costs HP and is court-gated with a card reward",
		ride != null and ride.hp_change < 0 and ride.card_reward)
	# The Shade at the Cross's power option used to spend its courage for the player at the start of
	# the next fight (a queued boon). It is now a HELD consumable, Unspent Courage, that the
	# player spends: the same +2 Strength, with the moment chosen. See _test_consumables.
	var lend: EventData.EventChoice = null
	if spirit:
		for ch in spirit.choices:
			if ch.grants_consumable != &"":
				lend = ch
	_check("The Shade at the Cross grants the held Unspent Courage, not a queued boon",
		lend != null and lend.grants_consumable == &"unspent_courage"
		and lend.grants_combat_boon == &"" and lend.max_hp_change == 0)

	# The queued-boon primitive itself stays (no shipped event uses it now, but the mechanism and
	# its one-shot contract are still covered): a queued boon opens the next fight with +2 Strength,
	# then clears.
	RunManager.pending_combat_boon = &"wandering_vigor"
	var beng := CombatEngine.new()
	add_child(beng)
	beng.start_combat([], 50, 50, [_dummy_attacker()])
	_check("wandering_vigor opens the next combat with +2 Strength",
		beng.player_stats.get_status_stacks(StatusEffects.STRENGTH) == 2)
	_check("the next-combat boon is one-shot (cleared once it applies)",
		RunManager.pending_combat_boon == &"")
	beng.free()
	# A second combat with nothing queued does not re-grant it.
	var beng2 := CombatEngine.new()
	add_child(beng2)
	beng2.start_combat([], 50, 50, [_dummy_attacker()])
	_check("no boon carries into a later fight (0 Strength when none queued)",
		beng2.player_stats.get_status_stacks(StatusEffects.STRENGTH) == 0)
	beng2.free()

	# --- Forgotten Library: school-biased tomes + a relic find; Tourney walk-on skip ---
	var lib: EventData = null
	var tourney2: EventData = null
	for ev in EventPool._build_pool():
		if ev.event_name == "Forgotten Library":
			lib = ev
		elif ev.event_name == "The Tourney":
			tourney2 = ev
	var has_primary := false
	var has_secondary := false
	var has_relic_find := false
	if lib:
		for ch in lib.choices:
			if ch.card_reward and ch.card_reward_school == &"primary":
				has_primary = true
			if ch.card_reward and ch.card_reward_school == &"secondary":
				has_secondary = true
			# The search now pulls from Bram's Records pool (retro-upgraded off the old generic
			# grants_random_relic), so the ruined archive pays a scholarly relic, not a stat-stick.
			if ch.grants_liaison_relic == &"bram" and ch.hp_change < 0:
				has_relic_find = true
	# Down to four after the untitled book was cut: it offered an unschooled card beside two
	# schooled ones, so it was strictly less informative than either neighbour.
	_check("Forgotten Library offers 4 options incl. Water/Physical tomes + a costed Bram Records relic find",
		lib != null and lib.choices.size() == 4 and has_primary and has_secondary and has_relic_find)
	var lib_unschooled := false
	if lib:
		for ch in lib.choices:
			if ch.card_reward and ch.card_reward_school == &"":
				lib_unschooled = true
	_check("Forgotten Library no longer offers an unschooled card", not lib_unschooled)
	var skip_found := false
	if tourney2:
		for ch in tourney2.choices:
			if ch.skips_next_node:
				skip_found = true
	_check("The Tourney walk-on skips the next map node", skip_found)

	# A tome's reward draws from the matching school pool (needs real character card pools).
	var saved_char = RunManager.current_character
	RunManager.current_character = CharacterPool.build_emo_hybrid()
	var prim := CardPool.get_school_reward_choices(
		RngManager.loot_rng, CardData.PersonalityType.PRIMARY, 3)
	var sec := CardPool.get_school_reward_choices(
		RngManager.loot_rng, CardData.PersonalityType.SECONDARY, 3)
	var prim_ok := prim.size() == 3
	for c in prim:
		if c.personality != CardData.PersonalityType.PRIMARY:
			prim_ok = false
	var sec_ok := sec.size() == 3
	for c in sec:
		if c.personality != CardData.PersonalityType.SECONDARY:
			sec_ok = false
	_check("school-biased tome reward draws from the matching pool (Water=PRIMARY, Physical=SECONDARY)",
		prim_ok and sec_ok)
	RunManager.current_character = saved_char


## Per-liaison relic pools (Oct 2026): Bram's Records set + Neve's Dispatch set. Each is a
## dedicated quest-only pool (never in shops/reward rolls), resolvable by name so a grant lands,
## and the roller excludes owned relics. The folk liaison events + the Forgotten Library route
## their rewards through these pools (folk events pay in relics, per the §D faction principle).
func _test_liaison_relics() -> void:
	var bram := RelicPool._build_bram_pool()
	var neve := RelicPool._build_neve_pool()
	_check("Bram (Records) + Neve (Dispatch) pools build with 4+ relics each",
		bram.size() >= 4 and neve.size() >= 4)

	# Neve's pool is the reworked survival kit: Iron Rations is now per-turn regen (not a flat
	# Max-HP sponge), Hobnails (once Marching Tonic) is a Poise burst (not a Strength clone), and the duplicate
	# Broken-In Boots is cut so one Poise relic owns the lane.
	var neve_by := {}
	for r in neve:
		neve_by[r.relic_name] = r
	var rations: RelicData = neve_by.get("Iron Rations")
	var tonic: RelicData = neve_by.get("Hobnails")
	_check("Iron Rations is per-turn regen (HEAL 2 at turn start, not Max HP)",
		rations != null and rations.effect == RelicData.RelicEffect.HEAL
		and rations.trigger == RelicData.RelicTrigger.ON_TURN_START and rations.value == 2)
	_check("Hobnails is a Poise burst (+2 Dexterity/Poise at combat start, not Strength)",
		tonic != null and tonic.effect == RelicData.RelicEffect.GAIN_DEXTERITY and tonic.value == 2)
	_check("Broken-In Boots is cut (one Poise relic owns the lane)",
		not neve_by.has("Broken-In Boots"))

	# A granted liaison relic routes through granted_relic_id, so get_relic_by_name MUST resolve
	# every relic in both pools (else the grant + summary would silently find nothing).
	var all_resolve := true
	for r in bram + neve:
		if RelicPool.get_relic_by_name(r.relic_name) == null:
			all_resolve = false
	_check("every liaison relic resolves via get_relic_by_name", all_resolve)

	# Quest-only: none of the liaison relics may leak into post-combat reward rolls.
	var reward_names := PackedStringArray()
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for i in 40:
		for r in RelicPool.get_reward_choices(rng, 3):
			reward_names.append(r.relic_name)
	var leaked := false
	for r in bram + neve:
		if r.relic_name in reward_names:
			leaked = true
	_check("liaison relics stay out of reward rolls", not leaked)

	# The roller draws only from the named pool and honors the owned-exclusion list.
	var lrng := RandomNumberGenerator.new()
	lrng.seed = 3
	var bram_names := PackedStringArray()
	for r in bram:
		bram_names.append(r.relic_name)
	var picks := RelicPool.get_liaison_relic_choices(&"bram", lrng, 1)
	_check("get_liaison_relic_choices(bram) returns a Bram-pool relic",
		picks.size() == 1 and picks[0].relic_name in bram_names)
	# Exclude all but one: the roll must return exactly the remaining unowned relic.
	var owned := PackedStringArray()
	for i in range(bram.size() - 1):
		owned.append(bram[i].relic_name)
	var last := RelicPool.get_liaison_relic_choices(&"bram", lrng, 1, owned)
	_check("the roller skips owned relics (returns only the unowned one)",
		last.size() == 1 and last[0].relic_name == bram[bram.size() - 1].relic_name)
	# Owning the whole pool yields nothing (the grant simply no-ops).
	var all_owned := PackedStringArray()
	for r in bram:
		all_owned.append(r.relic_name)
	_check("a fully-owned pool rolls nothing",
		RelicPool.get_liaison_relic_choices(&"bram", lrng, 1, all_owned).is_empty())
	# An unknown liaison id is empty, not a crash.
	_check("unknown liaison id rolls nothing",
		RelicPool.get_liaison_relic_choices(&"nobody", lrng, 1).is_empty())

	# End-to-end grant: rolling a liaison relic and running it through the normal grant path
	# (resolve by name -> add_relic) actually equips it, the way event_scene does on selection.
	var saved_max := RunManager.max_hp
	var saved_cur := RunManager.current_hp
	RunManager.relics.clear()
	var grant := RelicPool.get_liaison_relic_choices(
		&"neve", lrng, 1, RunManager.get_owned_relic_names())
	var granted_name := grant[0].relic_name if grant.size() > 0 else ""
	var resolved := RelicPool.get_relic_by_name(granted_name)
	if resolved:
		RunManager.add_relic(resolved)
	_check("a rolled Neve relic resolves by name and equips via the normal grant path",
		granted_name != "" and RunManager.has_relic(granted_name))
	RunManager.relics.clear()
	RunManager.max_hp = saved_max  # restore HP in case a pickup-effect relic bumped it
	RunManager.current_hp = saved_cur

	# Event wiring: the folk liaison rewards + the library find route to the right pools.
	var by_name := {}
	for ev in EventPool._build_pool():
		by_name[ev.event_name] = ev
	var lib_bram := false
	for ch in by_name["Forgotten Library"].choices:
		if ch.grants_liaison_relic == &"bram":
			lib_bram = true
	var scriptorium_bram := false
	for ch in by_name["The Scriptorium"].choices:
		if ch.requires_favor == &"folk" and ch.grants_liaison_relic == &"bram":
			scriptorium_bram = true
	var cart_neve := false
	for ch in by_name["The Last Cart Out"].choices:
		if ch.grants_liaison_relic == &"neve":
			cart_neve = true
	_check("Forgotten Library + Scriptorium folk option grant Bram relics; Last Cart Out grants a Neve relic",
		lib_bram and scriptorium_bram and cart_neve)


## Refusals with teeth (Oct 2026): walking away / refusing now carries a cost. Tier 1: the
## folk/liaison walk-aways lose standing (or Passion for the factionless Man Off the Field);
## Tier 2: scattering the Shade at the Cross wedges a permanent unplayable curse into the deck.
func _test_refusals() -> void:
	var by_name := {}
	for ev in EventPool._build_pool():
		by_name[ev.event_name] = ev

	# Tier 1: the pure walk-aways that used to cost nothing now bite.
	var wounded_walk := _choice_by_text(by_name["The Man Off the Field"], "Keep walking")
	_check("The Man Off the Field's keep-walking costs Passion",
		wounded_walk != null and wounded_walk.passion_change < 0)
	var plea_walk := _choice_by_text(by_name["The Peasant's Plea"], "Walk on")
	_check("Peasant's Plea walk-on costs the people's favor",
		plea_walk != null and plea_walk.standing_change < 0)
	var cart_walk := _choice_by_text(by_name["The Last Cart Out"], "Move on")
	_check("Last Cart Out's move-on costs the people's favor",
		cart_walk != null and cart_walk.standing_change < 0)
	var scrip_leave := _choice_by_text(by_name["The Scriptorium"], "Leave")
	_check("Scriptorium's leave costs the people's favor",
		scrip_leave != null and scrip_leave.standing_change < 0)

	# Tier 2: the banish is a lingering curse now.
	var banish := _choice_by_text(by_name["The Shade at the Cross"], "Scatter him")
	_check("The Shade at the Cross's scattering wedges a curse into the deck",
		banish != null and banish.grants_curse == &"clinging_grief")

	# The curse card builds unplayable + NEGATIVE; an unknown id is null.
	var curse := CardPool.get_curse_card(&"clinging_grief")
	_check("Clinging Grief is an unplayable NEGATIVE curse card",
		curse != null and curse.unplayable
		and curse.personality == CardData.PersonalityType.NEGATIVE)
	_check("get_curse_card returns null for an unknown id",
		CardPool.get_curse_card(&"nope") == null)

	# End-to-end: granting the curse adds a permanent unplayable card to the run deck.
	var saved_deck := RunManager.current_deck.duplicate()
	RunManager.current_deck.clear()
	RunManager.add_card_to_deck(curse)
	_check("granting the curse adds an unplayable card to the run deck",
		RunManager.current_deck.size() == 1 and RunManager.current_deck[0].unplayable)
	RunManager.current_deck = saved_deck


## The Merciful split (Oct 2026): a second kindness title, The Gracious, so a run's repeat
## good-acts aren't wasted on a title already held. Distinct passive from the mercy-heal lane,
## and the kindness grants are spread across both titles in the event pool.
func _test_title_split() -> void:
	var grace := TitlePool.get_title(&"the_gracious")
	var merc := TitlePool.get_title(&"the_merciful")
	_check("The Gracious widens card rewards by 1 (personality), distinct from The Merciful's heal",
		grace != null and grace.category == TitleData.Category.PERSONALITY
		and grace.passive_effect == TitleData.EffectType.CARD_REWARD_CHOICES
		and grace.original_value == 1
		and merc != null and grace.passive_effect != merc.passive_effect)
	# Equipped, it reads through the one accessor every reward site uses.
	var saved_slots := RunManager.active_title_slots.duplicate()
	var had_grace := RunManager.earned_title_ids.has(&"the_gracious")
	RunManager.award_title(&"the_gracious")
	RunManager.equip_title(0, &"the_gracious")
	var bonus_worn := RunManager.get_card_reward_bonus()
	RunManager.equip_title(0, &"")
	var bonus_bare := RunManager.get_card_reward_bonus()
	_check("The Gracious adds a reward option only while worn",
		bonus_worn == 1 and bonus_bare == 0)
	# A widened reward really does offer the extra card rather than silently capping at 3.
	var wide := CardPool.get_reward_choices(RngManager.loot_rng, 4)
	_check("a widened card reward offers 4 distinct cards", wide.size() == 4)
	# The Emo Hybrid has school pools, where the count used to be ignored: at every tier a
	# wider reward keeps the split's three exactly and adds a distinct fourth, and a plain one
	# is still three.
	var kept_character = RunManager.current_character
	var kept_passion = RunManager.passion
	RunManager.current_character = CharacterPool.build_emo_hybrid()
	RunManager.passion = PassionState.new()
	for tier_value in [60, 30, 0, -30, -60]:
		RunManager.passion.current_value = tier_value
		var tier_label := PassionState.tier_name(RunManager.get_passion_tier())
		var plain3 := CardPool.get_reward_choices(_seeded(4100 + tier_value), 3)
		var wide4 := CardPool.get_reward_choices(_seeded(4100 + tier_value), 4)
		var wide_names := {}
		for wc in wide4:
			wide_names[wc.card_name] = true
		var plain_names := {}
		for pc in plain3:
			plain_names[pc.card_name] = true
		var same_three := plain3.size() == 3 and wide4.size() == 4
		if same_three:
			for i in 3:
				if plain3[i].card_name != wide4[i].card_name:
					same_three = false
		_check("at %s a widened reward is the plain three plus a distinct fourth" % tier_label,
			same_three and wide_names.size() == 4)
		_check("at %s a reward with no bonus is three distinct cards" % tier_label,
			plain3.size() == 3 and plain_names.size() == 3)
	RunManager.current_character = kept_character
	RunManager.passion = kept_passion
	RunManager.active_title_slots = saved_slots
	if not had_grace:
		RunManager.earned_title_ids.erase(&"the_gracious")
	# The Shade at the Cross must not pay max HP on the same option that grants the title.
	var shade_grant: EventData.EventChoice = null
	for ev in EventPool._build_pool():
		if ev.event_name != "The Shade at the Cross":
			continue
		for ch in ev.choices:
			if ch.awarded_title_id == &"the_gracious":
				shade_grant = ch
	_check("The Shade at the Cross no longer pays max HP alongside The Gracious",
		shade_grant != null and shade_grant.max_hp_change == 0)
	var grants_gracious := 0
	var grants_merciful := 0
	for ev in EventPool._build_pool():
		for ch in ev.choices:
			if ch.awarded_title_id == &"the_gracious":
				grants_gracious += 1
			elif ch.awarded_title_id == &"the_merciful":
				grants_merciful += 1
	_check("kindness grants are spread across events (both The Gracious and The Merciful appear)",
		grants_gracious >= 1 and grants_merciful >= 1)

	# The Compassionate's home moved out of the Reliquary and onto the route: the Last Cart
	# Out's wholehearted help, which was one of The Merciful's three redundant grant sites.
	var cart_grant: EventData.EventChoice = null
	for ev in EventPool._build_pool():
		if ev.event_name != "The Last Cart Out":
			continue
		for ch in ev.choices:
			if ch.awarded_title_id == &"the_compassionate":
				cart_grant = ch
	_check("The Last Cart Out's lift pays The Compassionate (re-homed off the Reliquary)",
		cart_grant != null and cart_grant.standing_change > 0)


## The Unfading, through the real engine: the first card played
## each combat comes back to the hand with its energy still spent; only the first card echoes,
## and each combat arms it anew; a spent first card (it exhausts, it is a Power, it is a Trick
## card) does not come back and uses the echo up; unworn, nothing echoes. And the Reliquary's
## won beat grants it, which leaves The Compassionate to the Last Cart Out alone.
func _test_the_unfading() -> void:
	var unf := TitlePool.get_title(&"the_unfading")
	_check("The Unfading is a personality title on its own effect, and its text says Exhaust wins",
		unf != null and unf.category == TitleData.Category.PERSONALITY
		and unf.passive_effect == TitleData.EffectType.FIRST_CARD_RETURNS
		and unf.original_description.contains("exhausts"))
	var saved_slots := RunManager.active_title_slots.duplicate()
	var had_unfading := RunManager.earned_title_ids.has(&"the_unfading")
	# No relic bonus on the hits and no companion card arriving in the hand.
	var saved_relics := RunManager.relics.duplicate()
	var saved_pet := RunManager.pet_id
	RunManager.relics.clear()
	RunManager.pet_id = &""
	RunManager.award_title(&"the_unfading")
	RunManager.equip_title(0, &"the_unfading")

	# The return, and only the first card's.
	var eng := CombatEngine.new()
	add_child(eng)
	eng.start_combat([], 50, 50, [_dummy_attacker()])
	var first := _neutral_attack("Echo Strike", 1, 6)
	var second := _neutral_attack("Plain Strike", 1, 6)
	eng.piles.hand.append(first)
	eng.piles.hand.append(second)
	eng.energy = 3
	var dummy := eng.enemies[0].stats
	var hp0 := dummy.current_hp
	eng.play_card(first, dummy)
	_check("the first card played comes back to the hand, its 6 dealt and its energy spent (3 -> 2)",
		first in eng.piles.hand and first not in eng.piles.discard_pile
		and dummy.current_hp == hp0 - 6 and eng.energy == 2)
	eng.play_card(second, dummy)
	eng.play_card(first, dummy)
	_check("only the first card echoes: the second, and the echoed card played again, are discarded",
		second in eng.piles.discard_pile and first in eng.piles.discard_pile
		and eng.piles.hand.is_empty() and eng.energy == 0)
	# A new combat arms it again.
	eng.start_combat([], 50, 50, [_dummy_attacker()])
	var next_fight := _neutral_attack("Next Fight", 1, 6)
	eng.piles.hand.append(next_fight)
	eng.energy = 3
	eng.play_card(next_fight, eng.enemies[0].stats)
	_check("each combat arms the echo anew", next_fight in eng.piles.hand)
	eng.free()

	# Spent things stay spent, and a spent first card still uses the echo up.
	var spent_cases: Array[CardData] = []
	var exhausting := _neutral_attack("Spent Strike", 1, 6)
	exhausting.exhaust = true
	spent_cases.append(exhausting)
	var power := CardData.new()
	power.card_name = "Test Power"
	power.energy_cost = 1
	power.card_type = CardData.CardType.POWER
	power.target_type = CardData.TargetType.SELF
	spent_cases.append(power)
	var trick := _neutral_attack("Test Trick", 0, 3)
	trick.trick = true
	spent_cases.append(trick)
	var spent_ok := true
	for spent in spent_cases:
		var seng := CombatEngine.new()
		add_child(seng)
		seng.start_combat([], 50, 50, [_dummy_attacker()])
		var after := _neutral_attack("After Strike", 1, 6)
		seng.piles.hand.append(spent)
		seng.piles.hand.append(after)
		seng.energy = 3
		var tgt := seng.enemies[0].stats
		seng.play_card(spent, tgt if spent.target_type == CardData.TargetType.SINGLE_ENEMY else seng.player_stats)
		seng.play_card(after, tgt)
		if spent in seng.piles.hand or after in seng.piles.hand or after not in seng.piles.discard_pile:
			spent_ok = false
		seng.free()
	_check("a first card that exhausts, a Power or a Trick card is spent, and the echo goes with it",
		spent_ok and exhausting.exhaust and power.card_type == CardData.CardType.POWER)

	# Unworn, the first card is discarded like any other.
	RunManager.equip_title(0, &"")
	var ueng := CombatEngine.new()
	add_child(ueng)
	ueng.start_combat([], 50, 50, [_dummy_attacker()])
	var plain := _neutral_attack("Unworn Strike", 1, 6)
	ueng.piles.hand.append(plain)
	ueng.energy = 3
	ueng.play_card(plain, ueng.enemies[0].stats)
	_check("unworn, the first card goes to the discard pile",
		plain in ueng.piles.discard_pile and plain not in ueng.piles.hand)
	ueng.free()
	RunManager.active_title_slots = saved_slots
	RunManager.relics = saved_relics
	RunManager.pet_id = saved_pet
	if not had_unfading:
		RunManager.earned_title_ids.erase(&"the_unfading")

	# The grant: the Reliquary's won beat pays The Unfading; The Compassionate has one site left.
	var won: EventData = SpecialEvents._build_reliquary_won_event()
	var reliquary_pays := &""
	for ch in won.choices:
		if ch.awarded_title_id != &"":
			reliquary_pays = ch.awarded_title_id
	var compassion_sites := 0
	for ev in EventPool._build_pool():
		for ch in ev.choices:
			if ch.awarded_title_id == &"the_compassionate":
				compassion_sites += 1
	_check("the Reliquary's won beat grants The Unfading; The Compassionate is the Last Cart Out's alone",
		reliquary_pays == &"the_unfading" and compassion_sites == 1)


## The staged moments are presentation over the event's own words. Each answer at the stone names its
## stage, each stage's line is still a whole sentence of the prose it quotes (so a rewrite of the event
## fails here instead of leaving the stage quoting something the game no longer says), each stage
## runs to its end without a player, and a held toast waits and then shows.
func _test_set_pieces() -> void:
	var stone: EventData = SpecialEvents._build_sword_in_stone_event()
	var won: EventData = SpecialEvents._build_sword_guardian_won_event()
	var walk: EventData.EventChoice = null
	for ch in stone.choices:
		if ch.set_piece == &"excalibur_leave":
			walk = ch
	var take: EventData.EventChoice = won.choices[0]
	_check("taking Excalibur and leaving it each name a stage; facing the beast does not",
		take.set_piece == &"excalibur_take" and walk != null
		and _stone_fight_is_unstaged(stone))
	var taken_line := ExcaliburPiece.take_line(take)
	var left_line := ExcaliburPiece.leave_line(walk)
	_check("the stage's lines are whole sentences of the event's own prose",
		taken_line.ends_with("impossibly light.") and take.result_text.contains(taken_line)
		and left_line.begins_with("The choice not to reach") and left_line.ends_with(".")
		and walk.result_text.contains(left_line))
	_check("the words the refusal stamps and the take names still resolve",
		TitlePool.get_title(walk.awarded_title_id) != null
		and RelicPool.get_relic_by_name(String(take.granted_relic_id)) != null)
	var altar_ready := true
	for dormant_name in RelicPool.dormant_names():
		var relic := RelicPool.get_relic_by_name(dormant_name)
		var woken := RelicPool.get_relic_by_name(String(relic.wakes_into))
		if woken == null or relic.wake_line == "":
			altar_ready = false
	_check("every forgotten relic gives the altar a woken name and a line", altar_ready)
	var slots_ready := AltarPiece.figures_for(AltarPiece.HERO_RELIC).size() == 2 \
		and AltarPiece.figures_for("A Bone Comb").is_empty() \
		and ResourceLoader.exists(ExcaliburPiece.SWORD["path"]) \
		and ResourceLoader.exists(ExcaliburPiece.CHAMPION["path"])
	for dormant_name in AltarPiece.FIGURES:
		if not RelicPool.dormant_names().has(dormant_name):
			slots_ready = false
	_check("every art slot on the stages resolves, and a slot names a real forgotten relic", slots_ready)

	var host := Node.new()
	add_child(host)
	var ran := 0
	var take_piece := ExcaliburPiece.play_take(host, take, true)
	take_piece.hurry()
	await take_piece.finished
	ran += 1
	var leave_piece := ExcaliburPiece.play_leave(host, stone.event_name, walk)
	leave_piece.hurry()
	await leave_piece.finished
	ran += 1
	var altar_piece := AltarPiece.play(host, AltarPiece.HERO_RELIC)
	altar_piece.hurry()
	await altar_piece.finished
	ran += 1
	# The figureless path: a relic with no drawing yet stands on its name alone.
	var bare_piece := AltarPiece.play(host, "A Bone Comb")
	bare_piece.hurry()
	await bare_piece.finished
	ran += 1
	_check("the take, the refusal and the altar with and without a figure all run to their end", ran == 4)
	host.queue_free()

	var waiting_before: int = TitleEarnedPopup._queue.size()
	var live_before = TitleEarnedPopup._live_card
	TitleEarnedPopup.hold()
	Events.title_earned.emit(&"outlander_of_camelot")
	_check("a held toast waits in the queue and shows nothing",
		TitleEarnedPopup._queue.size() == waiting_before + 1 and TitleEarnedPopup._live_card == live_before)
	TitleEarnedPopup.release()
	_check("letting it go leaves nothing held", not TitleEarnedPopup._held)


func _stone_fight_is_unstaged(stone: EventData) -> bool:
	for ch in stone.choices:
		if ch.starts_combat != &"" and ch.set_piece != &"":
			return false
	return true


## Outlander had no award path at all. Its home is the Sword in the Stone's
## walk-away: leaving the sword grants it, facing the beast does not, and worn
## it pays its 5 gold when a combat is won.
func _test_outlander_home() -> void:
	var stone: EventData = SpecialEvents._build_sword_in_stone_event()
	var walk_grants := &""
	var fight_grants := &""
	for ch in stone.choices:
		if ch.starts_combat == &"sword_guardian":
			fight_grants = ch.awarded_title_id
		else:
			walk_grants = ch.awarded_title_id
	_check("leaving the sword in its stone grants Outlander; facing the beast does not",
		walk_grants == &"outlander_of_camelot" and fight_grants == &"")

	var saved_slots := RunManager.active_title_slots.duplicate()
	var had_outlander := RunManager.earned_title_ids.has(&"outlander_of_camelot")
	var saved_active := RunManager.run_active
	var gold0 := RunManager.gold
	RunManager.award_title(&"outlander_of_camelot")
	RunManager.equip_title(0, &"outlander_of_camelot")
	RunManager.equip_title(1, &"")
	RunManager.run_active = true
	RunManager._on_combat_won()
	_check("worn, Outlander pays 5 gold when a combat is won", RunManager.gold == gold0 + 5)
	RunManager.gold = gold0
	RunManager.run_active = saved_active
	RunManager.active_title_slots = saved_slots
	if not had_outlander:
		RunManager.earned_title_ids.erase(&"outlander_of_camelot")


## King of Camelot away from Camelot : the degraded tier is A King
## Abroad, still a crown at a smaller discount, and pairs with the returning tier's Former King.
func _test_king_abroad() -> void:
	var king := TitlePool.get_title(&"king_of_camelot")
	_check("King of Camelot degrades to A King Abroad (-12%), returning as Former King (-20%)",
		king != null
		and king.get_name_for_tier(TitleData.Tier.DEGRADED) == "A King Abroad"
		and king.get_value_for_tier(TitleData.Tier.DEGRADED) == 12
		and king.get_name_for_tier(TitleData.Tier.RETURNING) == "Former King")


## Event scheduling (Step 2 tech): a scripted beat can be pinned to the player's Nth
## ordinary event while the rest stay random. The ordinal advances once per ordinary event,
## and only the scheduled ordinal returns an id (everything else draws from the pool).
func _test_event_scheduling() -> void:
	var saved_schedule = RunManager.scripted_event_schedule
	var saved_count := RunManager.ordinary_event_count
	RunManager.scripted_event_schedule = {2: &"test_beat"}
	RunManager.ordinary_event_count = 0
	var first := RunManager.next_ordinary_event_script()
	var second := RunManager.next_ordinary_event_script()
	var third := RunManager.next_ordinary_event_script()
	_check("1st ordinary event draws random (no scripted id)", first == &"")
	_check("2nd ordinary event serves the scheduled beat", second == &"test_beat")
	_check("3rd ordinary event draws random again", third == &"")
	_check("the ordinal advances once per ordinary event", RunManager.ordinary_event_count == 3)
	RunManager.scripted_event_schedule = saved_schedule
	RunManager.ordinary_event_count = saved_count


## The VN plumbing: VNData builds with chainable beats + choices, and a choice's
## RealmConfig is what vn_scene applies to the run: the realm-entry consequence.
func _test_vn_data() -> void:
	var cfg := RealmConfig.new()
	cfg.enemy_difficulty_mult = 1.3
	var vn := VNData.new()
	vn.add_beat("Bram", "test line").add_beat("Neve", "another").add_choice("Court", cfg, "outcome")
	_check("VNData builds beats + choices (chainable)",
		vn.beats.size() == 2 and vn.choices.size() == 1
		and vn.beats[0].speaker == "Bram" and vn.choices[0].config == cfg
		and vn.choices[0].result_text == "outcome")
	# The realm-entry consequence vn_scene performs on choose: choice.config → realm_config.
	RunManager.realm_config = vn.choices[0].config
	_check("a VN choice's config becomes the run's realm_config",
		RunManager.realm_config.enemy_difficulty_mult == 1.3)
	RunManager.realm_config = RealmConfig.new()  # restore neutral for later tests

	# Authored content (VNPool): the send-off is dialogue-only; the Camelot entry
	# offers the Court/Folk choice with asymmetric configs.
	var sendoff := VNPool.build_sendoff(RunManager.current_character)
	_check("send-off VN has beats and no terminal choice",
		sendoff.beats.size() > 0 and sendoff.choices.is_empty())
	var entry := VNPool.build_camelot_entry()
	_check("Camelot entry offers Court + Folk choices with configs",
		entry.choices.size() == 2
		and entry.choices[0].config != null and entry.choices[1].config != null)
	_check("Court adds elites + richer loot; Folk weakens elites + carries the militia boon",
		entry.choices[0].config.elite_frequency_mult > 1.0
		and entry.choices[0].config.reward_rarity_mult > 1.0
		and entry.choices[1].config.elite_weaken
		and entry.choices[1].config.map_boon == &"militia")
	# The common-folk pledge shoves Passion to tier-1 Physical (Wavering) from the Steady
	# start; Court leaves it alone.
	var folk_cfg := entry.choices[1].config
	_check("folk pledge shifts Passion toward Physical, landing tier-1 (Wavering)",
		folk_cfg.passion_shift < 0
		and RunManager.get_passion_tier_for_value(folk_cfg.passion_shift) == PassionState.Tier.WAVERING)
	_check("court pledge leaves Passion unmoved", entry.choices[0].config.passion_shift == 0)

	# Favor axis: the pledge plants court<->folk standing past the favor threshold so the
	# aligned side's gated options unlock at once and the opposed side's do not.
	_check("Court pledge plants court favor; Folk pledge plants the people's favor",
		entry.choices[0].config.standing_init <= -RunManager.FAVOR_THRESHOLD
		and entry.choices[1].config.standing_init >= RunManager.FAVOR_THRESHOLD)
	RunManager.set_realm_standing(&"camelot", entry.choices[0].config.standing_init)
	var court_ok := RunManager.has_court_favor(&"camelot") and not RunManager.has_folk_favor(&"camelot")
	RunManager.set_realm_standing(&"camelot", entry.choices[1].config.standing_init)
	var folk_ok := RunManager.has_folk_favor(&"camelot") and not RunManager.has_court_favor(&"camelot")
	_check("standing resolves to the right faction's favor", court_ok and folk_ok)
	# A swing out of the pledged band drops that favor before the other side's is earned.
	RunManager.set_realm_standing(&"camelot", 25)
	RunManager.change_realm_standing(&"camelot", -30)  # 25 -> -5
	_check("a standing swing drops you out of the pledged favor",
		not RunManager.has_folk_favor(&"camelot") and not RunManager.has_court_favor(&"camelot"))
	RunManager.realm_standing.clear()

	# The tithe exposes both a folk-gated and a court-gated option (the pledge opens one,
	# locks the other) plus standing nudges on the plain choices.
	var tithe: EventData = null
	for ev in EventPool._build_pool():
		if ev.event_name == "The Peasant's Plea":
			tithe = ev
			break
	var has_folk_gate := false
	var has_court_gate := false
	var moves_standing := false
	if tithe:
		for ch in tithe.choices:
			if ch.requires_favor == &"folk":
				has_folk_gate = true
			if ch.requires_favor == &"court":
				has_court_gate = true
			if ch.standing_change != 0:
				moves_standing = true
	_check("the tithe gates a folk and a court option and moves standing",
		has_folk_gate and has_court_gate and moves_standing)

	# People's champion: the bar sits above the Folk pledge alone, so it takes the pledge
	# plus at least one pro-folk act (e.g. the tithe's folk option, +12) to clear it.
	var folk_init: int = entry.choices[1].config.standing_init
	_check("people's-champion bar sits above the folk pledge alone",
		RunManager.PEOPLES_CHAMPION_THRESHOLD > folk_init)
	var held_pc_before := RunManager.earned_title_ids.has(&"peoples_champion")
	RunManager.set_realm_standing(&"camelot", folk_init + 12)
	var champ_reached := RunManager.is_peoples_champion(&"camelot")
	RunManager.set_realm_standing(&"camelot", folk_init)
	var champ_not_from_pledge := not RunManager.is_peoples_champion(&"camelot")
	_check("pledge + one pro-folk act makes a people's champion; the pledge alone does not",
		champ_reached and champ_not_from_pledge)
	RunManager.realm_standing.clear()
	# Crossing the bar above now grants the title as a side effect; keep the fixture clean.
	if not held_pc_before:
		RunManager.earned_title_ids.erase(&"peoples_champion")

	# The People's Champion is a route title now (a rest grants both choices), not a third
	# post-combat heal, and it is handed over the moment standing crosses the bar rather than
	# after the boss; in a one-act demo the post-boss award arrived with no nodes left.
	var pc := TitlePool.get_title(&"peoples_champion")
	_check("The People's Champion is a route title (a rest grants both choices)",
		pc != null and pc.category == TitleData.Category.PERSONALITY
		and pc.original_name == "The People's Champion"
		and pc.passive_effect == TitleData.EffectType.REST_TAKES_BOTH)
	var had_pc := RunManager.earned_title_ids.has(&"peoples_champion")
	RunManager.earned_title_ids.erase(&"peoples_champion")
	RunManager.realm_standing.clear()
	RunManager.change_realm_standing(&"camelot", RunManager.PEOPLES_CHAMPION_THRESHOLD - 1)
	var not_yet := not RunManager.earned_title_ids.has(&"peoples_champion")
	RunManager.change_realm_standing(&"camelot", 1)
	var awarded_on_cross := RunManager.earned_title_ids.has(&"peoples_champion")
	_check("The People's Champion is awarded on the standing crossing, not after the boss",
		not_yet and awarded_on_cross)
	RunManager.realm_standing.clear()
	if not had_pc:
		RunManager.earned_title_ids.erase(&"peoples_champion")

	# Run-start queue: send-off -> entry -> map (what vn_scene._finish walks).
	RunManager.pending_vn = sendoff
	RunManager.pending_vn_queue.clear()
	RunManager.pending_vn_queue.append(entry)
	_check("queue advances send-off -> realm-entry",
		RunManager.pending_vn_queue.pop_front() == entry
		and RunManager.pending_vn_queue.is_empty())
	RunManager.pending_vn = null


const PROFILE_TEST_PATH := "user://profile_test.cfg"


## Intro gating (ProfileManager): the full two-liaison introduction shows the first time
## on a save, then a single liaison per run, and the settings toggle forces it back on.
## Leaves the profile at fresh defaults so a later real play still gets the intro.
func _test_profile_intro() -> void:
	ProfileManager.path = PROFILE_TEST_PATH
	ProfileManager.set_always_show_intro(false)
	ProfileManager.reset_seen_cutscenes()
	_check("fresh profile shows the full intro", ProfileManager.should_show_full_intro())
	ProfileManager.mark_seen(ProfileManager.CUTSCENE_INTRO)
	_check("intro id is recorded as seen", ProfileManager.has_seen(ProfileManager.CUTSCENE_INTRO))
	_check("after seeing it, the full intro is suppressed",
		not ProfileManager.should_show_full_intro())
	ProfileManager.set_always_show_intro(true)
	_check("always-show toggle forces the full intro back on",
		ProfileManager.should_show_full_intro())
	ProfileManager.set_always_show_intro(false)

	# The single-liaison send-off builds for either liaison and is shorter than the full one.
	var full := VNPool.build_sendoff(RunManager.current_character)
	var bram := VNPool.build_sendoff_single(RunManager.current_character, &"bram")
	var neve := VNPool.build_sendoff_single(RunManager.current_character, &"neve")
	_check("single-liaison send-off builds for Bram + Neve, shorter than the full intro",
		bram.beats.size() > 0 and neve.beats.size() > 0
		and bram.beats.size() < full.beats.size() and neve.beats.size() < full.beats.size())
	# R2: the keeper's lines are labelled with their work-name, never "You".
	var speakers := {}
	var cairn := CharacterPool.build_emo_hybrid()
	for vn in [VNPool.build_sendoff(cairn), VNPool.build_sendoff_single(cairn, &"bram"),
			VNPool.build_sendoff_single(cairn, &"neve")]:
		for beat in vn.beats:
			speakers[beat.speaker] = true
	_check("the send-off labels the keeper's lines Cairn, and nothing says You",
		speakers.has("Cairn") and not speakers.has("You"))

	# Restore fresh defaults so running this suite doesn't consume the player's intro.
	ProfileManager.reset_seen_cutscenes()
	ProfileManager.path = ProfileManager.SAVE_PATH
	DirAccess.remove_absolute(PROFILE_TEST_PATH)


## The suite runs on files of its own: a headless run holds the writes to the player's run save and
## profile on their real paths, and the hold lets a path of the test's own through.
func _test_tools_keep_off_the_players_files() -> void:
	_check("a headless run holds the writes to the player's own run save and profile",
		RunSave.writes_held() and ProfileManager.writes_held())
	var test_save := "user://run_hold_test.cfg"
	RunSave.path = test_save
	var f := FileAccess.open(test_save, FileAccess.WRITE)
	f.store_string("x")
	f.close()
	f = FileAccess.open(test_save + ".tmp", FileAccess.WRITE)
	f.store_string("x")
	f.close()
	var not_held := not RunSave.writes_held()
	RunSave.erase()
	_check("a test path's run save is not held, and erasing it removes the file and its temporary file",
		not_held and not FileAccess.file_exists(test_save) and not FileAccess.file_exists(test_save + ".tmp"))
	RunSave.path = RunSave.DEFAULT_PATH
	ProfileManager.path = PROFILE_TEST_PATH
	var profile_not_held := not ProfileManager.writes_held()
	ProfileManager.reset_seen_cutscenes()
	var written := FileAccess.file_exists(PROFILE_TEST_PATH)
	ProfileManager.path = ProfileManager.SAVE_PATH
	DirAccess.remove_absolute(PROFILE_TEST_PATH)
	_check("a test path's profile is not held, and a setter writes it", profile_not_held and written)


## A windowed run that is not the player's own game keeps its run save and profile apart: the one
## decision, over every case, without launching anything.
func _test_dev_runs_save_apart() -> void:
	var main := "res://scenes/splash/splash_scene.tscn"
	var tool := "res://tools/shot_scene.tscn"
	var apart := "user://dev/Fable-f9c"
	_check("an exported build keeps the player's own files, whatever scene it opens",
		RunSave.dev_dir_for(tool, main, true, false, false, "Fable-f9c") == "")
	_check("the main checkout's full game keeps the player's own files",
		RunSave.dev_dir_for("", main, false, false, true, "Fable") == "")
	_check("the main checkout's full game opened by its main scene's path keeps the player's own files",
		RunSave.dev_dir_for(main, main, false, false, true, "Fable") == "")
	_check("a tool scene in the main checkout keeps its files apart, under the checkout's folder name",
		RunSave.dev_dir_for(tool, main, false, false, true, "Fable") == "user://dev/Fable")
	_check("the editor's run of a scene other than the main scene keeps its files apart",
		RunSave.dev_dir_for("res://scenes/map/map_scene.tscn", main, false, false, true, "Fable") == "user://dev/Fable")
	_check("a linked worktree's full game keeps its files apart",
		RunSave.dev_dir_for("", main, true, false, true, "Fable-f9c") == apart)
	_check("a linked worktree's tool scene keeps its files apart",
		RunSave.dev_dir_for(tool, main, true, false, true, "Fable-f9c") == apart)
	_check("a headless run keeps to the hold on the player's paths in the main checkout and in a worktree",
		RunSave.dev_dir_for(tool, main, false, true, true, "Fable") == ""
		and RunSave.dev_dir_for("", main, true, true, true, "Fable-f9c") == "")
	_check("the suite's own headless run is on the player's paths under the hold",
		RunSave.path == RunSave.DEFAULT_PATH and ProfileManager.SAVE_PATH == "user://profile.cfg"
		and RunSave.runtime_dev_dir() == "")


## A scene argument reaches the run as a uid, a res:// path, a path relative to the project folder or a
## full path on disk, depending on whether the editor or a shell passed it. Each form names the same
## scene as a res:// path, and a uid the project does not know is left as it came.
func _test_scene_argument_forms() -> void:
	var main := "res://scenes/splash/splash_scene.tscn"
	var with_uid := "res://scenes/combat/combat_scene.tscn"
	var uid_text := ResourceUID.id_to_text(ResourceLoader.get_resource_uid(with_uid))
	_check("a scene argument that is empty stays empty", RunSave._scene_path("") == "")
	_check("a scene argument that is a res:// path is returned as it is", RunSave._scene_path(main) == main)
	_check("a scene argument that is a scene's uid becomes its res:// path",
		uid_text.begins_with("uid://") and RunSave._scene_path(uid_text) == with_uid)
	_check("a scene argument that is a uid the project does not know is returned as it is",
		RunSave._scene_path("uid://notaknownuid") == "uid://notaknownuid")
	_check("a scene argument that is the scene's full path on disk becomes its res:// path",
		RunSave._scene_path(ProjectSettings.globalize_path(main)) == main)
	_check("a scene argument that is a path relative to the project folder becomes its res:// path",
		RunSave._scene_path("scenes/splash/splash_scene.tscn") == main)


## The pause menu's layout is its scene file. Made and not yet in the tree, the file already holds the
## named nodes; entering the tree adds none, shows the first page and hides the other three; each of its
## buttons has a handler once it is in; and its start values are set with no signal, so a menu made
## on a profile writes nothing.
func _test_pause_menu_in_scene_file() -> void:
	var path := "res://scripts/autoloads/pause_menu.tscn"
	var menu: CanvasLayer = load(path).instantiate()
	var held: Array[String] = ["Overlay", "Center", "Center/Panel", "Center/Panel/Rows", "Center/Panel/Rows/Title",
		"Center/Panel/Rows/MainButtons", "Center/Panel/Rows/MainButtons/ResumeButton",
		"Center/Panel/Rows/MainButtons/SettingsButton", "Center/Panel/Rows/MainButtons/SaveQuitButton",
		"Center/Panel/Rows/MainButtons/AbandonButton", "Center/Panel/Rows/MainButtons/QuitButton",
		"Center/Panel/Rows/ConfirmBox/ConfirmMessage", "Center/Panel/Rows/ConfirmBox/ConfirmRow/ConfirmAbandonButton",
		"Center/Panel/Rows/ConfirmBox/ConfirmRow/ConfirmCancelButton",
		"Center/Panel/Rows/SaveFailedBox/SaveFailedMessage", "Center/Panel/Rows/SaveFailedBox/SaveFailedReason",
		"Center/Panel/Rows/SaveFailedBox/SaveFailedAfter",
		"Center/Panel/Rows/SaveFailedBox/SaveFailedRow/QuitAnywayButton",
		"Center/Panel/Rows/SaveFailedBox/SaveFailedRow/SaveFailedBackButton",
		"Center/Panel/Rows/SettingsBox/MusicRow/MusicSlider", "Center/Panel/Rows/SettingsBox/SfxRow/SfxSlider",
		"Center/Panel/Rows/SettingsBox/MuteRow/MuteLabel", "Center/Panel/Rows/SettingsBox/MuteRow/MuteCheck",
		"Center/Panel/Rows/SettingsBox/FullscreenRow/FullscreenCheck",
		"Center/Panel/Rows/SettingsBox/ShakeRow/ShakeCheck", "Center/Panel/Rows/SettingsBox/SettingsBackButton"]
	var absent: Array[String] = []
	for node_path in held:
		if menu.get_node_or_null(node_path) == null:
			absent.append(node_path)
	_check("the pause menu's scene file holds its named nodes before it enters the tree (missing: %s)" % str(absent),
		absent.is_empty())
	var rows := "Center/Panel/Rows/"
	var in_file := {"main": menu.get_node(rows + "MainButtons").visible, "confirm": menu.get_node(rows + "ConfirmBox").visible,
		"failed": menu.get_node(rows + "SaveFailedBox").visible, "settings": menu.get_node(rows + "SettingsBox").visible,
		"overlay": menu.get_node("Overlay").visible, "panel": menu.get_node("Center/Panel").visible}
	_check("the file shows the menu and its first page, and hides the question, the failed save and the settings",
		in_file["main"] and in_file["overlay"] and in_file["panel"]
		and not in_file["confirm"] and not in_file["failed"] and not in_file["settings"])
	_check("the file holds the menu on layer 99 and always processing, and a quit button a page in a browser hides",
		menu.layer == 99 and menu.process_mode == Node.PROCESS_MODE_ALWAYS
		and menu.get_node(rows + "MainButtons/QuitButton").visible)
	var count_before := menu.find_children("*", "", true, false).size()
	var old_path := ProfileManager.path
	ProfileManager.path = PROFILE_TEST_PATH
	DirAccess.remove_absolute(PROFILE_TEST_PATH)
	get_tree().root.add_child(menu)
	var written := FileAccess.file_exists(PROFILE_TEST_PATH)
	ProfileManager.path = old_path
	_check("entering the tree adds no node to the pause menu and writes nothing to the profile",
		menu.find_children("*", "", true, false).size() == count_before and not written)
	_check("a pause menu that has entered the tree is hidden, on its first page",
		not menu._overlay.visible and not menu._panel.visible and menu._main_buttons_container.visible
		and not menu._confirm_container.visible and not menu._save_failed_container.visible
		and not menu._settings_container.visible)
	var unhandled: Array[String] = []
	for node in menu.find_children("*", "BaseButton", true, false):
		var button: BaseButton = node
		var handled := button.toggled.get_connections().size() if button is CheckButton else button.pressed.get_connections().size()
		if handled == 0:
			unhandled.append(String(button.name))
	for node in menu.find_children("*", "Range", true, false):
		if node.value_changed.get_connections().is_empty():
			unhandled.append(String(node.name))
	_check("every button, toggle and slider in the pause menu has a handler once it is in the tree (without: %s)" % str(unhandled),
		unhandled.is_empty())
	_check("the pause menu says its failed save in the three lines it always did, and its mute with the key",
		menu._save_failed_msg.text + " " + menu._save_failed_after.text == PauseMenu.SAVE_FAILED_LINE
		and menu._save_failed_reason.text == "" and menu._mute_label.text == PauseMenu.mute_label())
	_check("the pause menu's panel scales from about its middle",
		menu._panel.pivot_offset == Vector2(230, 200))
	get_tree().root.remove_child(menu)
	menu.free()
	DirAccess.remove_absolute(PROFILE_TEST_PATH)


## The title popup's card is a scene file made once for each title. The file holds the card's five labels,
## the kept line shown and the description hidden; two cards made one after the other keep the border
## colour of their own title; a card for a title worn at once has no kept line and one for a title kept
## has it, in the file's place.
func _test_title_earned_card_in_scene_file() -> void:
	var file := load("res://scripts/autoloads/title_earned_card.tscn") as PackedScene
	var made: PanelContainer = file.instantiate()
	var labels := made.find_children("*", "Label", true, false)
	var names: Array[String] = []
	for label in labels:
		names.append(String(label.name))
	_check("the title card's scene file holds its five labels (%s)" % str(names),
		names == ["Badge", "NameLabel", "KeptLine", "Description", "Hint"])
	_check("the file shows the kept line, in the third place and with the words the popup names, and hides the description",
		made.get_node("%KeptLine").visible and made.get_node("%KeptLine").get_index() == 2
		and made.get_node("%KeptLine").text == TitleEarnedPopup.KEPT_LINE and not made.get_node("%Description").visible
		and made.custom_minimum_size.x == TitleEarnedPopup.CARD_W)
	var second: PanelContainer = file.instantiate()
	_check("each card made from the file has a border style of its own",
		made.get_theme_stylebox("panel") != second.get_theme_stylebox("panel"))
	made.free()
	second.free()

	RunManager.start_run(CharacterPool.build_emo_hybrid(), 4261)
	var live_before = TitleEarnedPopup._live_card
	var showing_before: bool = TitleEarnedPopup._showing
	TitleEarnedPopup.hold()
	RunManager.award_title(&"swords_bearer")
	RunManager.award_title(&"the_gracious")
	RunManager.award_title(&"the_merciful")
	var cards: Array = []
	for id in [&"swords_bearer", &"the_gracious", &"the_merciful"]:
		TitleEarnedPopup._present_card(id)
		cards.append(TitleEarnedPopup._live_card)
	var accents: Array[Color] = []
	for id in [&"swords_bearer", &"the_gracious"]:
		accents.append(TitlePool.get_title(id).accent_color)
	_check("two cards made one after the other keep the border colour of their own title",
		accents[0] != accents[1]
		and (cards[0].get_theme_stylebox("panel") as StyleBoxFlat).border_color == accents[0]
		and (cards[1].get_theme_stylebox("panel") as StyleBoxFlat).border_color == accents[1]
		and cards[0].get_theme_stylebox("panel") != cards[1].get_theme_stylebox("panel"))
	_check("a card for a title worn at once has four labels and no kept line, and one for a title kept has five",
		cards[0].find_children("*", "Label", true, false).size() == 4 and cards[0].find_child("KeptLine", true, false) == null
		and cards[2].find_children("*", "Label", true, false).size() == 5 and cards[2].find_child("KeptLine", true, false) != null)
	_check("a card names its title, in its badge's colour, and holds its description hidden until the pointer is over it",
		(cards[0].get_node("%NameLabel") as Label).text == TitlePool.get_title(&"swords_bearer").original_name
		and (cards[0].get_node("%Badge") as Label).get_theme_color("font_color") == accents[0]
		and (cards[0].get_node("%Description") as Label).text == TitlePool.get_title(&"swords_bearer").original_description
		and not cards[0].get_node("%Description").visible)
	cards[0].mouse_entered.emit()
	_check("the pointer over a card opens its description and changes the hint, and leaving closes both",
		cards[0].get_node("%Description").visible and cards[0].get_node("%Hint").text == "click to dismiss")
	cards[0].mouse_exited.emit()
	_check("the card's hint and description return as they were once the pointer leaves",
		not cards[0].get_node("%Description").visible and cards[0].get_node("%Hint").text == "hover for details \u00b7 click to dismiss")
	for card in cards:
		card.queue_free()
	TitleEarnedPopup._queue.clear()
	TitleEarnedPopup._held = false
	TitleEarnedPopup._live_card = live_before
	TitleEarnedPopup._showing = showing_before
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 4260)


## The pause menu's four settings controls are the game's settings: each handler changes the profile's value
## (saved, to a file of the test's own here), and the panel opens showing the profile's values.
func _test_pause_menu_settings() -> void:
	var old_path := ProfileManager.path
	var old := [ProfileManager.music_volume, ProfileManager.sfx_volume, ProfileManager.fullscreen,
		ProfileManager.screen_shake]
	ProfileManager.path = PROFILE_TEST_PATH
	PauseMenu._on_music_volume_changed(35.0)
	PauseMenu._on_sfx_volume_changed(45.0)
	PauseMenu._on_fullscreen_toggled(not old[2])
	PauseMenu._on_shake_toggled(not old[3])
	_check("the pause menu's volume sliders move the profile's music and SFX volumes",
		ProfileManager.music_volume == 35.0 and ProfileManager.sfx_volume == 45.0)
	_check("the pause menu's Fullscreen and Screen Shake toggles move the profile's",
		ProfileManager.fullscreen == (not old[2]) and ProfileManager.screen_shake == (not old[3]))
	var saved := ConfigFile.new()
	saved.load(PROFILE_TEST_PATH)
	_check("a change made in the pause menu is saved in the profile",
		float(saved.get_value(ProfileManager.SECTION_SETTINGS, "music_volume", -1.0)) == 35.0
		and bool(saved.get_value(ProfileManager.SECTION_SETTINGS, "screen_shake", old[3])) == (not old[3]))

	ProfileManager.set_music_volume(20.0)
	ProfileManager.set_sfx_volume(60.0)
	ProfileManager.set_fullscreen(false)
	ProfileManager.set_screen_shake(false)
	DirAccess.remove_absolute(PROFILE_TEST_PATH)
	PauseMenu._show_settings()
	_check("the pause menu's settings panel opens showing the profile's volumes and toggles, Screen Shake included",
		PauseMenu._music_slider.value == 20.0 and PauseMenu._sfx_slider.value == 60.0
		and not PauseMenu._fullscreen_check.button_pressed and not PauseMenu._shake_check.button_pressed)
	_check("opening the settings panel changes and saves nothing",
		ProfileManager.music_volume == 20.0 and not ProfileManager.screen_shake
		and not FileAccess.file_exists(PROFILE_TEST_PATH))
	PauseMenu._showing_settings = false
	PauseMenu._settings_container.visible = false
	PauseMenu._main_buttons_container.visible = true

	ProfileManager.set_music_volume(old[0])
	ProfileManager.set_sfx_volume(old[1])
	ProfileManager.set_fullscreen(old[2])
	ProfileManager.set_screen_shake(old[3])
	ProfileManager.path = old_path
	DirAccess.remove_absolute(PROFILE_TEST_PATH)


## What the player's own run save, its temporary file and profile hold right now: whether each exists and
## its bytes. Two of these taken apart are equal when the files were left as they were.
func _players_files() -> Dictionary:
	var held := {}
	for p in [RunSave.DEFAULT_PATH, RunSave.DEFAULT_PATH + ".tmp", ProfileManager.SAVE_PATH]:
		held[p] = FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else null
	return held


## R1: a place-and-time line is a setting beat, set as the running head above the panel. It takes no
## click of its own and a later one replaces it; it carries no full stop, and the narration after it
## no longer repeats the place.
func _test_vn_setting_lines() -> void:
	var cairn := CharacterPool.build_emo_hybrid()
	var settings := []
	for vn in [VNPool.build_sendoff(cairn), VNPool.build_sendoff_single(cairn, &"bram"),
			VNPool.build_sendoff_single(cairn, &"neve")]:
		for beat in vn.beats:
			if beat.setting:
				settings.append(beat.text)
	_check("the send-offs name their places as setting beats",
		settings == ["The Fable office, before deployment", "Dispatch", "The Records desk", "Dispatch"])
	var stops := false
	for s in settings:
		stops = stops or s.ends_with(".")
	_check("a setting line carries no full stop", not stops)

	RunManager.pending_vn = VNPool.build_sendoff(cairn)
	var scene: Control = load("res://scenes/vn/vn_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	_check("the first setting is the head and costs no click",
		scene._head.visible and scene._head_label.text == "The Fable office, before deployment"
		and scene._beat_index == 1 and scene._text_label.text.begins_with("Two desks"))
	# Click through to Neve's part, stopping short of the last beat so nothing changes scene.
	while scene._head_label.text != "Dispatch" and scene._beat_index < scene._vn.beats.size() - 1:
		scene._advance()
	_check("a later setting replaces the head as the scene moves",
		scene._head_label.text == "Dispatch" and scene._text_label.text.begins_with("Neve holds the kit"))
	scene.queue_free()
	await get_tree().process_frame
	RunManager.pending_vn = null


## The character select counts the starting deck it shows from the character the run is built
## with, so the number on the card is the number the run deals.
func _test_character_select_deck_count() -> void:
	var scene: Control = load("res://scenes/character_select/character_select_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	var shown: Array[String] = []
	var pending: Array[Node] = [scene]
	while not pending.is_empty():
		var node: Node = pending.pop_front()
		if node is Label and (node as Label).text.begins_with("Starting Deck:"):
			shown.append((node as Label).text)
		pending.append_array(node.get_children())
	var dealt := CharacterPool.build_emo_hybrid().starting_deck.size()
	_check("the character select shows the starting deck the Emo Hybrid is dealt",
		not shown.is_empty() and shown[0] == "Starting Deck: %d cards" % dealt)
	scene.queue_free()
	await get_tree().process_frame


## The character select's file holds the row its cards stand in empty and its text at full strength; the
## script makes the two cards into it, one a Select button and one marked coming soon, and begins the
## entrance with the text clear.
func _test_character_select_fills_its_row() -> void:
	var row_path := "Margin/Column/CardCenter/CardRow"
	var file: Control = load("res://scenes/character_select/character_select_scene.tscn").instantiate()
	_check("the character select's file holds its card row empty and its text at full strength",
		file.get_node(row_path).get_child_count() == 0 and file.get_node("Margin/Column/Title").modulate.a == 1.0
		and file.get_node("Margin/Column/BackButton").modulate.a == 1.0)
	file.free()
	var scene: Control = load("res://scenes/character_select/character_select_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	var row: Node = scene.get_node(row_path)
	var selects := 0
	var soon := 0
	for label in row.find_children("*", "Label", true, false):
		soon += 1 if label.text == "Coming Soon" else 0
	for btn in row.find_children("*", "Button", true, false):
		selects += 1 if btn.text == "Select" else 0
	_check("the character select makes two cards into its row, one to select and one coming soon, and starts its text clear",
		row.get_child_count() == 2 and scene._card_panels.size() == 2 and row.get_child(0) == scene._card_panels[0]
		and selects == 1 and soon == 1 and scene._title.modulate.a == 0.0 and scene._back_btn.modulate.a == 0.0)
	scene.queue_free()
	await get_tree().process_frame


## R4: each pledge says what it will change under its option, in the approved words, with
## the numbers read from its config: two more elites and 10% for the court; 8 Block, 5%, 20% and the
## tier it lands in for the common folk. The scene sets each trade under its option.
func _test_entry_trade() -> void:
	var saved := RunManager.passion.current_value
	RunManager.passion.current_value = 0
	var entry := VNPool.build_camelot_entry()
	var court: String = entry.choices[0].detail
	var folk: String = entry.choices[1].detail
	_check("the court's option says its trade",
		court == "A harder road that pays better. Two more elites wait on it, and every enemy gets 10% stronger. In return, the court is in your favor, and the cards and relics you find are more often rare.")
	_check("the common folk's option says its trade",
		folk == "A gentler road with a price. The people are in your favor, the road's elites are weakened, you start every fight with 8 Block, and every enemy gets 5% weaker. In return, the shops charge 20% more, and the cards and relics you find are more often common. Your Passion also falls to Wavering.")
	_check("the trades carry no em dash", not (court + folk).contains(String.chr(0x2014)))
	_check("the court's elite count is the map's own",
		MapGenerator.elites_added_for(entry.choices[0].config.elite_frequency_mult) == 2)
	RunManager.pending_vn = entry
	var scene: Control = load("res://scenes/vn/vn_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	scene._show_beat(scene._vn.beats.size() - 1)
	scene._show_choices()
	await get_tree().process_frame
	var shown := 0
	for btn in scene._choices_box.get_children():
		for label in btn.find_children("*", "Label", true, false):
			if label.text == court or label.text == folk:
				shown += 1
	_check("each option shows its trade under it", shown == 2)
	scene.queue_free()
	await get_tree().process_frame
	RunManager.pending_vn = null
	RunManager.passion.current_value = saved


## The page turns: a skip passes the rest of a scene to its last line, the running head ends on the
## last setting line passed, a scene with choices shows them at once with nothing chosen, and the mark
## shows only while there is something to pass. The key acts on release.
func _test_vn_skip() -> void:
	var cairn := CharacterPool.build_emo_hybrid()
	var sendoff := VNPool.build_sendoff(cairn)
	var last_line := -1
	for i in sendoff.beats.size():
		if not sendoff.beats[i].setting:
			last_line = i
	var last_place := ""
	for i in last_line:
		if sendoff.beats[i].setting:
			last_place = sendoff.beats[i].text
	RunManager.pending_vn = sendoff
	var scene: Control = load("res://scenes/vn/vn_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	_check("the skip mark shows on a scene's first line",
		scene._skip_btn.visible and scene._beat_index == 1)
	var press := InputEventKey.new()
	press.keycode = scene.SKIP_KEY
	press.pressed = true
	scene._input(press)
	_check("the skip key passes nothing on its press", scene._beat_index == 1)
	var release := InputEventKey.new()
	release.keycode = scene.SKIP_KEY
	release.pressed = false
	scene._input(release)
	_check("the skip key passes the scene on its release, to the last line, the head set to the last place passed",
		scene._beat_index == last_line and scene._head_label.text == last_place
		and scene._text_label.text == sendoff.beats[last_line].text)
	_check("a scene without choices waits on the click that ends it after a skip",
		scene._prompt_label.visible and not scene._at_choices and not scene._finishing
		and sendoff.choices.is_empty())
	_check("the skip mark is hidden on the last line", not scene._skip_btn.visible)
	var held: int = scene._beat_index
	scene._skip()
	scene._input(release)
	_check("a skip on the last line passes nothing", scene._beat_index == held)
	scene.queue_free()
	await get_tree().process_frame

	# A release whose press was never seen here (a key held through a scene change) passes nothing.
	RunManager.pending_vn = VNPool.build_sendoff(cairn)
	scene = load("res://scenes/vn/vn_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	scene._input(release)
	_check("a key released without its press seen passes nothing", scene._beat_index == 1)
	# The mark acts as a button on release, and its press is not also a click that turns the page.
	await get_tree().process_frame
	var on_mark := InputEventMouseButton.new()
	on_mark.button_index = MOUSE_BUTTON_LEFT
	on_mark.pressed = true
	on_mark.position = scene._skip_btn.get_global_rect().get_center()
	scene._input(on_mark)
	_check("a press on the skip mark does not turn the page", scene._beat_index == 1)
	scene._skip_btn.pressed.emit()
	_check("the skip mark passes the scene", scene._beat_index == last_line)
	scene.queue_free()
	await get_tree().process_frame

	# A scene with choices: the choices show at once with the last line, and nothing is chosen.
	var entry := VNPool.build_camelot_entry()
	var config_before := RunSave.config_to_dict(RunManager.realm_config)
	var config_object: RealmConfig = RunManager.realm_config
	RunManager.pending_vn = entry
	scene = load("res://scenes/vn/vn_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	var shown: bool = scene._skip_btn.visible
	scene._skip()
	await get_tree().process_frame
	_check("a skip on a scene with choices shows the choices with the last line, and the mark is gone",
		shown and scene._at_choices and scene._choices_box.visible
		and scene._choices_box.get_child_count() == entry.choices.size()
		and scene._text_label.text == entry.beats[entry.beats.size() - 1].text
		and not scene._skip_btn.visible and not scene._prompt_label.visible)
	_check("a skip on a scene with choices applies no realm configuration",
		RunManager.realm_config == config_object
		and RunSave.config_to_dict(RunManager.realm_config) == config_before
		and not scene._finishing)
	scene.queue_free()
	await get_tree().process_frame
	RunManager.pending_vn = null


## The story scene's file holds its choices box empty and hidden and its head hidden, and its mark and its
## slot as the script sets them. A segment that names a place shows the head; one that does not leaves it
## hidden; offering choices fills the box and shows it; and a scene with nothing pending shows its own lines.
func _test_vn_scene_fills_its_file() -> void:
	var stack := "Stack/"
	var box := stack + "Panel/PanelBox/"
	var file: Control = load("res://scenes/vn/vn_scene.tscn").instantiate()
	_check("the story scene's file holds its choices box empty and hidden, its head hidden, and its head at full strength",
		file.get_node(box + "ChoicesBox").get_child_count() == 0 and not file.get_node(box + "ChoicesBox").visible
		and not file.get_node(stack + "Head").visible and file.get_node(stack + "Head").modulate.a == 1.0)
	file.free()

	RunManager.pending_vn = VNPool.build_camelot_entry()
	var scene: Control = load("res://scenes/vn/vn_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	_check("a segment that names no place leaves the head hidden, and opens on its first line with the choices box empty",
		not scene._head.visible and not scene._choices_box.visible and scene._choices_box.get_child_count() == 0
		and scene._text_label.text.begins_with("Camelot rises ahead") and not scene._speaker_label.visible
		and scene._skip_btn.text == "▸▸  skip scene (%s)" % OS.get_keycode_string(scene.SKIP_KEY)
		and scene._skip_btn.get_parent().custom_minimum_size == scene._skip_btn.get_minimum_size())
	scene._skip()
	await get_tree().process_frame
	_check("the choices fill the box and show it", scene._choices_box.visible
		and scene._choices_box.get_child_count() == 2)
	scene.queue_free()
	await get_tree().process_frame

	RunManager.pending_vn = VNPool.build_sendoff(CharacterPool.build_emo_hybrid())
	scene = load("res://scenes/vn/vn_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	_check("a segment that names its place shows the head, clear at first and fading in",
		scene._head.visible and scene._head_label.text == "The Fable office, before deployment"
		and scene._head.modulate.a < 1.0 and not scene._choices_box.visible)
	scene.queue_free()
	await get_tree().process_frame

	RunManager.pending_vn = null
	scene = load("res://scenes/vn/vn_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	_check("a scene with nothing pending shows its own first line, with its speaker",
		scene._speaker_label.visible and scene._speaker_label.text == "Bram" and not scene._head.visible
		and scene._text_label.text.begins_with("Filled it with everything"))
	scene.queue_free()
	await get_tree().process_frame


## The master mute: it is a saved setting, it silences the master bus and leaves the Music and SFX
## volumes as they were, unmuting restores them, and the key toggles it from any scene. Both settings
## screens start from it and follow it.
func _test_mute() -> void:
	var old_path := ProfileManager.path
	var old_muted := ProfileManager.muted
	var old_volumes := [ProfileManager.music_volume, ProfileManager.sfx_volume]
	ProfileManager.path = PROFILE_TEST_PATH
	ProfileManager.set_muted(false)
	ProfileManager.set_music_volume(35.0)
	ProfileManager.set_sfx_volume(45.0)
	var master := AudioServer.get_bus_index("Master")
	var music := AudioServer.get_bus_index("Music")
	var music_db := AudioServer.get_bus_volume_db(music)
	_check("the master bus is not muted before the mute is set", master >= 0 and not AudioServer.is_bus_mute(master))
	ProfileManager.set_muted(true)
	_check("muting silences the master bus and leaves the volume sliders' values as they were",
		AudioServer.is_bus_mute(master) and ProfileManager.music_volume == 35.0
		and ProfileManager.sfx_volume == 45.0 and AudioServer.get_bus_volume_db(music) == music_db)
	var saved := ConfigFile.new()
	saved.load(PROFILE_TEST_PATH)
	_check("the mute is saved in the profile",
		bool(saved.get_value(ProfileManager.SECTION_SETTINGS, "muted", false)))
	ProfileManager.muted = false
	AudioServer.set_bus_mute(master, false)
	ProfileManager.load_profile()
	ProfileManager.apply_audio_settings()
	_check("a saved mute is read back and applied at launch",
		ProfileManager.muted and AudioServer.is_bus_mute(master))
	ProfileManager.set_muted(false)
	_check("unmuting restores what the sliders say",
		not AudioServer.is_bus_mute(master) and ProfileManager.music_volume == 35.0
		and ProfileManager.sfx_volume == 45.0 and AudioServer.get_bus_volume_db(music) == music_db)

	# The key toggles it on release only, and the pause menu's toggle follows.
	var key := InputEventKey.new()
	key.keycode = PauseMenu.MUTE_KEY
	key.pressed = true
	PauseMenu._unhandled_input(key)
	_check("the mute key does nothing on its press", not ProfileManager.muted)
	key = InputEventKey.new()
	key.keycode = PauseMenu.MUTE_KEY
	key.pressed = false
	PauseMenu._unhandled_input(key)
	_check("the mute key toggles the mute on its release, and the pause menu's toggle shows it",
		ProfileManager.muted and AudioServer.is_bus_mute(master) and PauseMenu._mute_check.button_pressed)
	PauseMenu._unhandled_input(key)
	_check("the mute key toggles it back, and the pause menu's toggle follows",
		not ProfileManager.muted and not AudioServer.is_bus_mute(master) and not PauseMenu._mute_check.button_pressed)
	PauseMenu._on_mute_toggled(true)
	PauseMenu._show_settings()
	_check("the pause menu's toggle sets the mute, and the panel opens showing it",
		ProfileManager.muted and PauseMenu._mute_check.button_pressed)
	PauseMenu._showing_settings = false
	PauseMenu._settings_container.visible = false
	PauseMenu._main_buttons_container.visible = true

	# The title's settings screen starts from the profile, follows the key, and sets the mute.
	var scene: Control = load("res://scenes/settings/settings_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	_check("the title's settings screen opens showing the mute", scene._mute_check.button_pressed)
	PauseMenu._unhandled_input(key)
	_check("the title's settings screen follows the mute key", not scene._mute_check.button_pressed)
	scene._on_mute_toggled(true)
	_check("the title's settings toggle sets the mute", ProfileManager.muted and AudioServer.is_bus_mute(master))
	scene.queue_free()
	await get_tree().process_frame

	ProfileManager.set_muted(old_muted)
	ProfileManager.set_music_volume(old_volumes[0])
	ProfileManager.set_sfx_volume(old_volumes[1])
	ProfileManager.path = old_path
	ProfileManager.apply_audio_settings()
	DirAccess.remove_absolute(PROFILE_TEST_PATH)


func _count_elites(map: MapData) -> int:
	var n := 0
	for id in map.nodes:
		if map.nodes[id].node_type == MapNode.NodeType.ELITE:
			n += 1
	return n


## Node ids reachable by walking forward (next_nodes) from start_id, excluding start.
## Mirrors MapGenerator._reachable_from so the questline reachability guarantee is tested.
func _forward_reachable(map: MapData, start_id: int) -> Dictionary:
	var seen := {}
	var stack: Array[int] = [start_id]
	while not stack.is_empty():
		var id: int = stack.pop_back()
		for nxt in map.nodes[id].next_nodes:
			if not seen.has(nxt):
				seen[nxt] = true
				stack.append(nxt)
	return seen


## Boss card reward: must offer a full 3, include at least one RARE, and never a
## common/starter (uncommon-or-better): the "3 commons off a boss" fix.
func _test_boss_reward() -> void:
	var ch := RunManager.current_character
	ch.primary_cards = CardPool.build_emo_primary_pool()
	ch.secondary_cards = CardPool.build_emo_secondary_pool()
	var choices := CardPool.get_boss_reward_choices(RngManager.loot_rng)
	var has_rare := false
	var all_uncommon_plus := true
	var unique := {}
	for c in choices:
		unique[c.card_name] = true
		if c.rarity == CardData.CardRarity.RARE:
			has_rare = true
		if c.rarity == CardData.CardRarity.COMMON or c.rarity == CardData.CardRarity.STARTER:
			all_uncommon_plus = false
	_check("boss reward offers 3 distinct cards", choices.size() == 3 and unique.size() == 3)
	_check("boss reward guarantees a rare", has_rare)
	_check("boss reward is all uncommon-or-better", all_uncommon_plus)


## End-to-end: a Frozen enemy forfeits its action for one turn, then thaws. Drives
## the real CombatEngine enemy-turn coroutine rather than asserting on internals.
func _test_frozen_skips() -> void:
	var eng := CombatEngine.new()
	add_child(eng)
	eng.start_combat([], 50, 50, [_dummy_attacker()])
	var enemy_state: EnemyCombatState = eng.enemies[0]
	eng.apply_status_effect(enemy_state.stats, StatusEffects.STUN, 1)
	var hp_before := eng.player_stats.current_hp
	await eng.start_enemy_turn()
	_check("Frozen enemy skips its turn (no player damage, then thaws)",
		eng.player_stats.current_hp == hp_before
		and not enemy_state.stats.has_status(StatusEffects.STUN))
	eng.free()


## Chilled (Cairn's signature Water DoT): a freeze-gauge DoT that resolves at the afflicted's
## turn-END: flat chip + either a melt (below threshold) or a convert-to-Frozen (at threshold,
## spending all the chill). Enemy turns run with instant=true so the pacing timers are skipped.
func _test_chilled_freeze() -> void:
	_check("Chilled status is registered", StatusEffects.CHILLED != null)
	_check("Chilled and Poison are distinct effects (the two DoTs stay orthogonal)",
		StatusEffects.CHILLED != StatusEffects.POISON)

	# Creeping Tide is now the Chilled SEED (was Poison); Poisoned Fang stays the generic
	# Poison card so the two DoTs live on different cards.
	var prim := CardPool.build_emo_primary_pool()
	var creeping := _card_by_name(prim, "Creeping Tide")
	var creeping_chills := false
	if creeping:
		for e in creeping.effects:
			if e is StatusApplyEffect and e.status_effect == StatusEffects.CHILLED:
				creeping_chills = true
	_check("Creeping Tide seeds Chilled (no longer Poison)", creeping != null and creeping_chills)
	var gen := CardPool._build_generic_pool()
	var fang := _card_by_name(gen, "Poisoned Fang")
	var fang_poisons := false
	if fang:
		for e in fang.effects:
			if e is StatusApplyEffect and e.status_effect == StatusEffects.POISON:
				fang_poisons = true
	_check("Poisoned Fang still applies Poison (Chilled didn't swallow Poison)",
		fang != null and fang_poisons)

	# Below threshold: the chip lands flat and the gauge melts by 1.
	var meng := CombatEngine.new()
	add_child(meng)
	meng.instant = true
	meng.start_combat([], 50, 50, [_dummy_attacker()])
	var men := meng.enemies[0]
	meng.apply_status_effect(men.stats, StatusEffects.CHILLED, 5)
	var ehp := men.stats.current_hp
	await meng.start_enemy_turn()
	_check("below threshold: Chilled chips a flat %d and melts 1 (5 -> 4)" % CombatEngine.CHILL_CHIP,
		men.stats.current_hp == ehp - CombatEngine.CHILL_CHIP
		and men.stats.get_status_stacks(StatusEffects.CHILLED) == 4)
	meng.free()

	# At threshold: the chill converts to Frozen, clears to 0, and the enemy skips its NEXT turn.
	var feng := CombatEngine.new()
	add_child(feng)
	feng.instant = true
	feng.start_combat([], 50, 50, [_dummy_attacker()])
	var fen := feng.enemies[0]
	feng.apply_status_effect(fen.stats, StatusEffects.CHILLED, CombatEngine.CHILL_FREEZE_THRESHOLD)
	await feng.start_enemy_turn()  # enemy acts, then the chill converts at its turn-end
	_check("at threshold: Chilled converts to Frozen and clears the chill",
		fen.stats.has_status(StatusEffects.STUN)
		and not fen.stats.has_status(StatusEffects.CHILLED))
	var php := feng.player_stats.current_hp
	await feng.start_enemy_turn()  # now Frozen -> the enemy forfeits its action
	_check("the frozen-by-chill enemy skips its next turn (no player damage) then thaws",
		feng.player_stats.current_hp == php
		and not fen.stats.has_status(StatusEffects.STUN))
	feng.free()

	# Poison still ticks in its own lane (start-of-turn), independent of Chilled; a combatant
	# can carry both at once. (The HP-per-tick bleed itself is covered in _test_content_enemies.)
	var peng := CombatEngine.new()
	add_child(peng)
	peng.start_combat([], 50, 50, [_dummy_attacker()])
	peng.player_stats.apply_status(StatusEffects.POISON, 3)
	peng.player_stats.apply_status(StatusEffects.CHILLED, 2)
	peng.tick_start_of_turn(peng.player_stats)
	_check("Poison ticks at start-of-turn while Chilled (Poison 3 -> 2, Chilled untouched)",
		peng.player_stats.get_status_stacks(StatusEffects.POISON) == 2
		and peng.player_stats.get_status_stacks(StatusEffects.CHILLED) == 2)
	peng.free()


## A minimal enemy whose only move is a guaranteed 20-damage attack, so a skipped
## turn is unambiguous (any hit would show as lost player HP).
## The Beast at the Stone: two bars; the drill in phase 1; phase 2 converting down its own
## bar (the combo sheds a hit per band and is gone at the bottom); Breaking Blow costs him.
func _test_sword_guardian() -> void:
	var g := EnemyPool.sword_guardian()
	_check("the Beast at the Stone fights in two bars",
		g.is_multiphase() and g.phase_hps.size() == 2 and g.enemy_name == "The Beast at the Stone")
	var p1: Array = g.phase_movesets[0]
	var p2: Array = g.phase_movesets[1]
	var guard := false
	var combo := false
	for m in p1:
		if m.move_name == "Practiced Guard" and m.intent_type == EnemyMove.IntentType.DEFEND:
			guard = true
		if m.move_name == "Drilled Combo":
			combo = true
	_check("phase 1 keeps the drill (Practiced Guard + Drilled Combo)", guard and combo)
	# The combo loses its hits down the second bar: 3 above 66%, 2 in the middle, none under 33%.
	var combo_hits := {}
	for m in p2:
		for e in m.effects:
			if e is DamageEffect and e.hits > 1 and not e.apply_to_source:
				combo_hits[m.min_hp_percent] = e.hits
	_check("the combo sheds a hit per band (3 -> 2 -> gone)",
		combo_hits.get(0.66, 0) == 3 and combo_hits.get(0.33, 0) == 2 and not combo_hits.has(0.0))
	# Rolling at the bottom of the second bar never produces a combo, and does produce the blows.
	var seen := {}
	for i in 200:
		var st := EnemyCombatState.new(g)
		st.advance_phase()
		st.stats.current_hp = 10
		st.select_intent()
		seen[st.current_intent.move_name] = true
	_check("under a third of the second bar: Reckless Abandon and Breaking Blow, no combo",
		seen.has("Reckless Abandon") and seen.has("Breaking Blow")
		and not seen.has("Drilled Combo") and not seen.has("Unlearned Combo"))
	# Breaking Blow through the engine: 22 to the player, 8 off his own bar, flat.
	var blow: EnemyMove = null
	for m in p2:
		if m.move_name == "Breaking Blow":
			blow = m
	var eng := CombatEngine.new()
	add_child(eng)
	eng.start_combat([], 50, 50, [EnemyPool.sword_guardian()])
	var gs: EnemyCombatState = eng.enemies[0]
	gs.advance_phase()
	var his_hp: int = gs.stats.current_hp
	var my_hp: int = eng.player_stats.current_hp
	for e in blow.effects:
		e.apply(gs.stats, eng.player_stats, eng)
	_check("Breaking Blow hits the player for 22 and costs him 8",
		eng.player_stats.current_hp == my_hp - 22 and gs.stats.current_hp == his_hp - 8)
	# The self-cost is flat: Vulnerable on him does not scale it, and his block does not soak it.
	eng.apply_status_effect(gs.stats, StatusEffects.VULNERABLE, 1)
	gs.stats.gain_block(20)
	his_hp = gs.stats.current_hp
	for e in blow.effects:
		if e is DamageEffect and e.apply_to_source:
			e.apply(gs.stats, eng.player_stats, eng)
	_check("the self-cost ignores his block and his Vulnerable (flat 8)",
		gs.stats.current_hp == his_hp - 8 and gs.stats.block == 20)
	# Emptying his last bar with his own blow kills him the normal way.
	gs.stats.current_hp = 5
	for e in blow.effects:
		if e is DamageEffect and e.apply_to_source:
			e.apply(gs.stats, eng.player_stats, eng)
	_check("a Breaking Blow that empties his last bar kills him", gs.stats.is_dead())
	eng.free()
	# The harness copy resolves the blow the way the engine does: 22 to me, 8 off him.
	var policy := HarnessCombat.new()
	var saved_relics := RunManager.relics.duplicate()
	var saved_titles := RunManager.active_title_slots.duplicate()
	RunManager.relics.clear()
	RunManager.active_title_slots.assign([&"", &""])
	var peng := _policy_fight([], 80, [EnemyPool.sword_guardian()])
	var pen: EnemyCombatState = peng.enemies[0]
	pen.advance_phase()
	pen.stats.current_hp = 12
	pen.current_intent = blow
	pen.next_intent = blow
	var pline := policy._line_copy(peng)
	policy._sim_enemy_turn(peng, policy._context(peng, false, 0), pline)
	peng.end_player_turn()
	var pf: Dictionary = pline["foes"][0]
	_check("copy vs engine: Breaking Blow (copy %d / his %d, engine %d / %d)" % [
			pline["php"], pf["hp"], peng.player_stats.current_hp, pen.stats.current_hp],
		pline["php"] == peng.player_stats.current_hp and pf["hp"] == pen.stats.current_hp)
	peng.free()
	RunManager.relics.assign(saved_relics)
	RunManager.active_title_slots.assign(saved_titles)


func _dummy_attacker() -> EnemyData:
	var e := EnemyData.new()
	e.enemy_name = "Test Dummy"
	e.max_health = 100
	var move := EnemyMove.new()
	move.move_name = "Smash"
	move.intent_type = EnemyMove.IntentType.ATTACK
	var dmg := DamageEffect.new()
	dmg.value = 20
	move.effects.append(dmg)
	e.moves.append(move)
	return e


func _card_by_name(pool: Array[CardData], card_name: String) -> CardData:
	for c in pool:
		if c.card_name == card_name:
			return c
	return null


## First choice in an event whose text contains `needle` (a substring, so a full option
## sentence can be matched by its distinctive verb). Null if none / the event is missing.
func _choice_by_text(ev: EventData, needle: String) -> EventData.EventChoice:
	if ev == null:
		return null
	for ch in ev.choices:
		if ch.text.find(needle) != -1:
			return ch
	return null


func _has_move(data: EnemyData, move_name: String) -> bool:
	return _move_by_name(data, move_name) != null


func _move_by_name(data: EnemyData, move_name: String) -> EnemyMove:
	for m in data.moves:
		if m.move_name == move_name:
			return m
	return null


func _test_scene_scripts_compile() -> void:
	# Scene scripts only compile when their scene runs, so the project-load check
	# never touches them. load() here (autoloads present) forces a full compile,
	# catching errors in the resonance-sigil edits and the encounter wiring.
	# load() alone is too lenient: a cached GDScript resource still returns non-null even
	# when it has a parse error (this missed an event_scene.gd error once), so reload() the
	# script and require OK: that re-runs the compiler and reports parse failures as an Error.
	for path in ["res://scenes/combat/combat_scene.gd", "res://scenes/map/map_scene.gd",
			"res://scenes/reward/card_reward_scene.gd", "res://scenes/event/event_scene.gd",
			"res://scenes/character_select/character_select_scene.gd",
			"res://scenes/shop/shop_scene.gd",
			"res://scenes/act/act_transition_scene.gd",
			"res://scenes/settings/settings_scene.gd",
			"res://scenes/demo/demo_end_scene.gd",
			"res://scenes/vn/vn_scene.gd",
			"res://scenes/rest/rest_scene.gd",
			"res://scenes/camelot/crown_decision_scene.gd",
			"res://scenes/reward/relic_reward_scene.gd",
			"res://scenes/game_over/game_over_scene.gd",
			"res://scenes/title/title_screen.gd",
			"res://scenes/splash/splash_scene.gd",
			"res://scripts/ui/set_piece.gd", "res://scripts/ui/excalibur_piece.gd",
			"res://scripts/ui/altar_piece.gd"]:
		var scr = load(path)
		var compiled: bool = scr != null and scr is GDScript and scr.reload() == OK
		_check("compiles: %s" % path, compiled)


## The picture proof (tools/screen_proof.gd) draws every screen: each scene file under scenes/ has a
## picture of its own in its list, and its diff finds one
## changed pixel between two small pictures and none between equal ones. No window opens here.
func _test_screen_proof() -> void:
	var proof: GDScript = load("res://tools/screen_proof.gd")
	_check("the picture proof compiles", proof != null)
	if proof == null:
		return
	var shots: Array = proof.get_script_constant_map()["SHOTS"]
	var drawn := {}
	var ids := {}
	for shot in shots:
		ids[shot["id"]] = true
		if shot.get("kind", "screen") == "screen":
			drawn[shot["scene"]] = true
	_check("every entry of the picture proof has an id of its own", ids.size() == shots.size())
	var missing: Array[String] = []
	var scenes: Array[String] = []
	_scene_files("res://scenes", scenes)
	for path in scenes:
		if not drawn.has(path):
			missing.append(path)
	_check("the picture proof has a picture of every scene under scenes/ (missing: %s)" % str(missing),
		not scenes.is_empty() and missing.is_empty())
	_check("the picture proof draws the pause menu and the title popup",
		ids.has("pause_menu_main") and ids.has("pause_menu_settings") and ids.has("pause_menu_save_failed") and ids.has("title_earned_popup"))

	var a := Image.create(8, 6, false, Image.FORMAT_RGBA8)
	a.fill(Color8(51, 102, 153))
	var b := a.duplicate() as Image
	var same: Dictionary = proof.diff_images(a, b)
	_check("the proof's diff finds nothing between two equal pictures",
		same["pixels"] == 0 and same["max"] == 0 and not same["size"])
	b.set_pixel(3, 2, Color8(51, 102, 157))
	var one: Dictionary = proof.diff_images(a, b)
	_check("the proof's diff finds one changed pixel, and how far its channel moved",
		one["pixels"] == 1 and one["max"] == 4)
	b.set_pixel(0, 0, Color8(255, 102, 153))
	var two: Dictionary = proof.diff_images(a, b)
	_check("the proof's diff counts each changed pixel once, and reports the largest change",
		two["pixels"] == 2 and two["max"] > 100)
	var small := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	_check("the proof's diff calls two pictures of different sizes different",
		proof.diff_images(a, small)["size"])


## Screens whose layout is in their scene file. Each entry names the nodes the file must hold, as a
## path from the root, and what the script adds when the scene enters the tree: how many nodes, and
## between which two named nodes they sit. An entry with "rows" names the holder the script fills
## with one row per figure of the run, which the file leaves empty, and how few rows it holds at least.
## A later screen joins this list when its layout moves.
const LAYOUT_IN_SCENE := [
	{"scene": "res://scenes/splash/splash_scene.tscn", "added": 12, "after": "Background", "before": "Center",
		"named": ["Background", "Center", "Center/Content", "Center/Content/Title", "Center/Content/Subtitle",
		"FadeOverlay"]},
	{"scene": "res://scenes/settings/settings_scene.tscn", "added": 0, "after": "", "before": "",
		"named": ["Background", "Vignette", "Center", "Center/Content", "Center/Content/Title",
		"Center/Content/Panel", "Center/Content/Panel/Rows", "Center/Content/Panel/Rows/MusicRow/MusicSlider",
		"Center/Content/Panel/Rows/SfxRow/SfxSlider", "Center/Content/Panel/Rows/MuteRow/MuteLabel",
		"Center/Content/Panel/Rows/MuteRow/MuteCheck", "Center/Content/Panel/Rows/FullscreenRow/FullscreenCheck",
		"Center/Content/Panel/Rows/ShakeRow/ShakeCheck", "Center/Content/Panel/Rows/IntroRow/IntroCheck",
		"Center/Content/BackButton"]},
	{"scene": "res://scenes/game_over/game_over_scene.tscn", "added": 22, "after": "Vignette", "before": "Center",
		"rows": [{"holder": "Center/Content/Panel/Rows", "least": 7}],
		"named": ["Background", "Vignette", "Center", "Center/Content", "Center/Content/Title",
		"Center/Content/Flavor", "Center/Content/FlavorGap", "Center/Content/Panel", "Center/Content/Panel/Rows",
		"Center/Content/ButtonGap", "Center/Content/TryButton"]},
	{"scene": "res://scenes/act/act_transition_scene.tscn", "added": 28, "after": "Vignette", "before": "Margin", "act": 2,
		"rows": [{"holder": "Margin/ActBody/ActPanel/ActRows/ActColumns/ActLeft", "least": 3},
		{"holder": "Margin/ActBody/ActPanel/ActRows/ActColumns/ActRight", "least": 1}],
		"named": ["Background", "Vignette", "Margin", "Margin/ActBody", "Margin/ActBody/ActTitle",
		"Margin/ActBody/ActText", "Margin/ActBody/ActPanel", "Margin/ActBody/ActPanel/ActRows",
		"Margin/ActBody/NextActButton", "Margin/VictoryBody", "Margin/VictoryBody/VictoryTitle",
		"Margin/VictoryBody/VictoryText", "Margin/VictoryBody/VictoryPanel",
		"Margin/VictoryBody/VictoryPanel/VictoryRows", "Margin/VictoryBody/NewRunButton"]},
	{"scene": "res://scenes/demo/demo_end_scene.tscn", "added": 28, "after": "Vignette", "before": "Margin",
		"rows": [{"holder": "Margin/Content/Summary/Rows/Columns/LeftColumn", "least": 3},
		{"holder": "Margin/Content/Summary/Rows/Columns/RightColumn", "least": 4}],
		"named": ["Background", "Vignette", "Margin", "Margin/Content", "Margin/Content/Title", "Margin/Content/Body",
		"Margin/Content/Summary", "Margin/Content/Summary/Rows", "Margin/Content/FollowHeader",
		"Margin/Content/FollowRow", "Margin/Content/FollowRow/SiteButton", "Margin/Content/FollowRow/DiscordButton",
		"Margin/Content/NavRow", "Margin/Content/NavRow/PlayAgainButton", "Margin/Content/NavRow/TitleButton"]},
	{"scene": "res://scenes/reward/card_reward_scene.tscn", "added": 0, "after": "", "before": "",
		"named": ["Background", "Vignette", "Margin", "Margin/Column", "Margin/Column/Title",
		"Margin/Column/GoldLine", "Margin/Column/Subtitle", "Margin/Column/CardRow", "Margin/Column/SkipButton",
		"Margin/Column/Foot", "Margin/Column/Foot/DeckLabel", "Margin/Column/Foot/HpLabel",
		"Margin/Column/Foot/GoldTotalLabel"]},
	{"scene": "res://scenes/reward/relic_reward_scene.tscn", "added": 0, "after": "", "before": "",
		"named": ["Background", "Vignette", "HoverNote", "Margin", "Margin/Column", "Margin/Column/Title",
		"Margin/Column/Subtitle", "Margin/Column/RelicRow", "Margin/Column/SkipButton",
		"Margin/Column/OwnedLabel"]},
	{"scene": "res://scenes/camelot/crown_decision_scene.tscn", "added": 0, "after": "", "before": "",
		"named": ["Background", "Vignette", "Margin", "Margin/Column", "Margin/Column/Title",
		"Margin/Column/Description", "Margin/Column/Spacer", "Margin/Column/ButtonRow",
		"Margin/Column/ButtonRow/TakePanel", "Margin/Column/ButtonRow/TakePanel/TakeBox",
		"Margin/Column/ButtonRow/TakePanel/TakeBox/TakeTitle", "Margin/Column/ButtonRow/TakePanel/TakeBox/TakeText",
		"Margin/Column/ButtonRow/RefusePanel", "Margin/Column/ButtonRow/RefusePanel/RefuseBox",
		"Margin/Column/ButtonRow/RefusePanel/RefuseBox/RefuseTitle",
		"Margin/Column/ButtonRow/RefusePanel/RefuseBox/RefuseText"]},
	{"scene": "res://scenes/title/title_screen.tscn", "added": 30, "after": "Vignette", "before": "Center",
		"named": ["Background", "Vignette", "Center", "Center/Content", "Center/Content/Title",
		"Center/Content/Subtitle", "Center/Content/SubtitleGap", "Center/Content/Tagline",
		"Center/Content/ButtonGap", "Center/Content/ContinueButton", "Center/Content/StandPanel",
		"Center/Content/StandPanel/StandFrame/StandRow/Sigil",
		"Center/Content/StandPanel/StandFrame/StandRow/StandLines/RealmLabel",
		"Center/Content/StandPanel/StandFrame/StandRow/StandLines/PlaceLabel",
		"Center/Content/StandPanel/StandFrame/StandRow/StandLines/StandState/HpLabel",
		"Center/Content/StandPanel/StandFrame/StandRow/StandLines/StandState/GoldLabel",
		"Center/Content/StandPanel/StandFrame/StandRow/StandLines/RunLabel", "Center/Content/NoticeLabel",
		"Center/Content/BeginButton", "Center/Content/SettingsButton", "Center/Content/StorageLabel",
		"Confirm", "Confirm/Dim", "Confirm/ConfirmCenter/ConfirmFrame/ConfirmBox/ConfirmLine",
		"Confirm/ConfirmCenter/ConfirmFrame/ConfirmBox/ConfirmRow/ConfirmBegin",
		"Confirm/ConfirmCenter/ConfirmFrame/ConfirmBox/ConfirmRow/ConfirmBack", "VersionLabel"]},
	{"scene": "res://scenes/character_select/character_select_scene.tscn", "added": 25, "after": "Vignette",
		"before": "Margin",
		"named": ["Background", "Vignette", "Margin", "Margin/Column", "Margin/Column/Title",
		"Margin/Column/Subtitle", "Margin/Column/TitleGap", "Margin/Column/CardCenter",
		"Margin/Column/CardCenter/CardRow", "Margin/Column/ButtonGap", "Margin/Column/BackButton"]},
	{"scene": "res://scenes/vn/vn_scene.tscn", "added": 0, "after": "", "before": "",
		"named": ["Background", "Stack", "Stack/Head", "Stack/Head/HeadRow/HeadLabel", "Stack/Panel",
		"Stack/Panel/PanelBox/SpeakerLabel", "Stack/Panel/PanelBox/TextLabel",
		"Stack/Panel/PanelBox/PromptRow/PromptLabel", "Stack/Panel/PanelBox/PromptRow/SkipSlot",
		"Stack/Panel/PanelBox/PromptRow/SkipSlot/SkipButton", "Stack/Panel/PanelBox/ChoicesBox"]},
]


## For each screen on LAYOUT_IN_SCENE: the scene file, instantiated and not yet in the tree, already
## holds its named nodes; entering the tree adds only what the list says stays code, between the two
## nodes it names, and replaces no named node. The settings screen is then opened on a profile of
## its own: it shows the profile's values and writes nothing, while a toggle writes it.
func _test_layout_in_scene_files() -> void:
	for entry in LAYOUT_IN_SCENE:
		var path: String = entry["scene"]
		var scene: Control = load(path).instantiate()
		var held := {}
		var absent: Array[String] = []
		for node_path in entry["named"]:
			var node := scene.get_node_or_null(node_path)
			if node == null:
				absent.append(node_path)
			else:
				held[node_path] = node
		_check("%s holds its named nodes before it enters the tree (missing: %s)" % [path, str(absent)],
			absent.is_empty())
		var saved_act := RunManager.current_act
		var saved_titles := RunManager.earned_title_ids.duplicate()
		if entry.has("act"):
			RunManager.current_act = entry["act"]
		var count_before := scene.get_child_count()
		var rows_before: Array[int] = []
		for held_rows in entry.get("rows", []):
			rows_before.append(scene.get_node(held_rows["holder"]).get_child_count())
		get_tree().root.add_child(scene)
		var replaced: Array[String] = []
		for node_path in held:
			if scene.get_node_or_null(node_path) != held[node_path]:
				replaced.append(node_path)
		var placed := true
		if entry["added"] > 0:
			var first: int = held[entry["after"]].get_index() + 1
			placed = scene.get_child(first + entry["added"]) == held[entry["before"]]
		_check("%s adds %d node(s) on entering the tree, where it says, and replaces none (replaced: %s)"
			% [path, entry["added"], str(replaced)],
			scene.get_child_count() - count_before == entry["added"] and replaced.is_empty() and placed)
		for i in rows_before.size():
			var held_rows: Dictionary = entry["rows"][i]
			var rows_holder: Node = scene.get_node(held_rows["holder"])
			var rows_made: int = rows_holder.get_child_count() - rows_before[i]
			var all_rows := true
			for row in rows_holder.get_children():
				all_rows = all_rows and row is HBoxContainer and row.get_child_count() == 2
			_check("%s holds nothing in %s and the script adds its rows there (%d)" % [path, held_rows["holder"], rows_made],
				rows_before[i] == 0 and rows_made >= held_rows["least"] and all_rows)
		get_tree().root.remove_child(scene)
		scene.free()
		RunManager.current_act = saved_act
		RunManager.earned_title_ids.assign(saved_titles)

	var old_path := ProfileManager.path
	var old_shake := ProfileManager.screen_shake
	ProfileManager.path = PROFILE_TEST_PATH
	DirAccess.remove_absolute(PROFILE_TEST_PATH)
	var settings: Control = load("res://scenes/settings/settings_scene.tscn").instantiate()
	get_tree().root.add_child(settings)
	await get_tree().process_frame
	var written := FileAccess.file_exists(PROFILE_TEST_PATH)
	var shows: bool = settings._music_slider.value == ProfileManager.music_volume \
		and settings._sfx_slider.value == ProfileManager.sfx_volume \
		and settings._mute_check.button_pressed == ProfileManager.muted \
		and settings._fullscreen_check.button_pressed == ProfileManager.fullscreen \
		and settings._shake_check.button_pressed == ProfileManager.screen_shake \
		and settings._intro_check.button_pressed == ProfileManager.always_show_intro \
		and settings._mute_label.text == PauseMenu.mute_label()
	settings._shake_check.button_pressed = not settings._shake_check.button_pressed
	var written_on_change := FileAccess.file_exists(PROFILE_TEST_PATH)
	settings.queue_free()
	await get_tree().process_frame
	ProfileManager.set_screen_shake(old_shake)
	ProfileManager.path = old_path
	DirAccess.remove_absolute(PROFILE_TEST_PATH)
	_check("the settings screen opens showing the profile and writes nothing, and a toggle writes it",
		shows and not written and written_on_change)


## The act transition has two bodies in its scene file, an act done and the run won, and shows the one
## that applies. In the first act of Camelot it shows neither: it asks for the demo's end and builds
## nothing, so the layout the file holds stays hidden while the fade runs.
func _test_act_transition_bodies() -> void:
	var saved_act := RunManager.current_act
	var saved_realm := RunManager.current_realm_id
	RunManager.current_realm_id = &"camelot"
	var path := "res://scenes/act/act_transition_scene.tscn"
	RunManager.current_act = 2
	var done: Control = load(path).instantiate()
	get_tree().root.add_child(done)
	_check("an act done shows its own body, its title and its button, and not the victory",
		done._act_body.visible and not done._victory_body.visible and done._act_title.text == "Act 2 Complete"
		and done._next_act_button.text == "Enter Act 3" and done._act_left.get_child_count() + done._act_right.get_child_count() >= 4
		and done._victory_left.get_child_count() + done._victory_right.get_child_count() == 0
		and done._victory_rows.get_child_count() == 1)
	done.free()
	RunManager.current_act = RunManager.MAX_ACTS
	var won: Control = load(path).instantiate()
	get_tree().root.add_child(won)
	_check("the last act shows the victory body, its title clear as it begins to fade in, and not the act's",
		won._victory_body.visible and not won._act_body.visible and won._victory_title.modulate.a == 0.0
		and won._victory_left.get_child_count() + won._victory_right.get_child_count() >= 4
		and won._act_left.get_child_count() + won._act_right.get_child_count() == 0
		and won._act_rows.get_child_count() == 1)
	won.free()
	_hold_scene_change()
	RunManager.current_act = 1
	var first: Control = load(path).instantiate()
	var parts := first.get_child_count()
	get_tree().root.add_child(first)
	var shown := first.visible
	for node in first.find_children("*", "CanvasItem", true, false):
		shown = shown or node.is_visible_in_tree()
	_check("in the first act of Camelot the screen shows nothing and builds nothing while it hands on to the demo's end",
		not shown and first.get_child_count() == parts)
	_hold_scene_change()
	first.free()
	RunManager.current_act = saved_act
	RunManager.current_realm_id = saved_realm


## What the demo's end and the game over keep in code beside their scene files. Each title starts
## clear and small, as it did when the screen built it, and fades in. The demo's end builds the wishlist
## block, which is not in the file, in the follow block's place and hides that block, and the wishlist
## button is made in the look of the Play Again button the file holds, whatever the file says.
func _test_end_screen_pieces() -> void:
	var saved_titles := RunManager.earned_title_ids.duplicate()
	var over: Control = load("res://scenes/game_over/game_over_scene.tscn").instantiate()
	get_tree().root.add_child(over)
	_check("the game over's title starts clear and at half size",
		over._title.modulate.a == 0.0 and over._title.scale == Vector2(0.5, 0.5))
	over.free()
	var scene: Control = load("res://scenes/demo/demo_end_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	_check("the demo's end title starts clear and at 0.6 size",
		scene._title.modulate.a == 0.0 and scene._title.scale == Vector2(0.6, 0.6))
	var content: Control = scene._follow_header.get_parent()
	var count := content.get_child_count()
	scene._build_wishlist()
	var shown: Array[String] = []
	for child in content.get_children():
		if child.visible and (child is Label or child is Button):
			shown.append(child.text)
	var follow_hidden: bool = not scene._follow_header.visible and not scene._follow_row.visible
	var at_header: int = content.get_children().find(scene._follow_header)
	var made_before: bool = content.get_child(at_header - 1) is Label and content.get_child(at_header - 2) is Button \
		and content.get_child(at_header - 3) is Label and content.get_child(at_header - 4).name == &"Summary"
	_check("the wishlist block is built in the follow block's place and the follow block is hidden (%s)" % str(shown),
		content.get_child_count() == count + 3 and follow_hidden and made_before
		and shown.has("Wishlist Mythworn on Steam") and not shown.has("Follow Mythworn as it grows"))
	var button: Button = scene._make_button("Wishlist on Steam", Vector2(300, 56))
	var same := true
	for style_name in ["normal", "hover", "pressed", "disabled", "focus"]:
		same = same and button.get_theme_stylebox(style_name) == scene._play_again_button.get_theme_stylebox(style_name)
	for color_name in ["font_color", "font_hover_color", "font_disabled_color"]:
		same = same and button.get_theme_color(color_name) == scene._play_again_button.get_theme_color(color_name)
	same = same and button.get_theme_font_size("font_size") == scene._play_again_button.get_theme_font_size("font_size")
	same = same and button.get_theme_stylebox("normal") is StyleBoxFlat
	_check("a button made for the wishlist block has the styles, colours and size of the file's Play Again button", same)
	button.free()
	scene.free()
	RunManager.earned_title_ids.assign(saved_titles)


## A run can end carrying more relics and titles than fit on one line. The summary's panel stays within
## the width of the text above it, whatever is carried: the long lists wrap, with every name in them and
## the label level with the first line. Its file holds the two columns of short figures and nothing else;
## the script puts how the run ended above them, at the demo's end, and the lists beneath.
func _test_end_screen_long_lists() -> void:
	print("-- The end screens' long lists --")
	var saved_act := RunManager.current_act
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 20261228)
	for relic_name in ["The Oath-Ring", "Barrow-Warden's Mail", "Annotated Bestiary", "Writ of Precedence",
			"The Long Ledger", "Steadfast Binding", "Scattered Pages", "Gilded Bookmark", "Prologue Scroll",
			"Sanguine Tome", "Wellspring of Resolve"]:
		RunManager.add_relic(RelicPool.get_relic_by_name(relic_name))
	RunManager.earned_title_ids.assign([&"king_of_camelot", &"camelots_champion", &"peoples_champion",
		&"swords_bearer"])
	var titles: Array[String] = []
	for id in RunManager.earned_title_ids:
		titles.append(TitlePool.get_title(id).original_name)
	var relic_list := ", ".join(RunManager.get_owned_relic_names())
	for case in [["res://scenes/demo/demo_end_scene.tscn", 1, "Margin/Content/Summary",
				["Outcome:", "Columns", "Relics:", "Titles:"], [relic_list, ", ".join(titles)]],
			["res://scenes/act/act_transition_scene.tscn", 2, "Margin/ActBody/ActPanel",
				["ActColumns", "Relics:"], [relic_list]],
			["res://scenes/act/act_transition_scene.tscn", RunManager.MAX_ACTS, "Margin/VictoryBody/VictoryPanel",
				["VictoryColumns", "Relics:"], [relic_list]]]:
		RunManager.current_act = case[1]
		var scene: Control = load(case[0]).instantiate()
		var panel: Control = scene.get_node(case[2])
		var in_file := panel.get_child(0).get_child_count()
		get_tree().root.add_child(scene)
		var wrapped: Array = []
		var order: Array = []
		var level := true
		for row in panel.get_child(0).get_children():
			var label: Label = row.get_child(0) as Label
			order.append(label.text if label != null else String(row.name))
			var value: Label = row.get_child(1) as Label
			if value != null and value.autowrap_mode != TextServer.AUTOWRAP_OFF:
				wrapped.append(value.text)
				level = level and label.size_flags_vertical == Control.SIZE_SHRINK_BEGIN
		_check("%s keeps its panel within %d with %d relics carried (%d), every name in a wrapped list" % [
			case[2], scene.PANEL_WIDTH, RunManager.relics.size(), panel.get_combined_minimum_size().x],
			panel.get_combined_minimum_size().x <= scene.PANEL_WIDTH and level and wrapped == case[4])
		_check("%s holds its columns in the file and the script puts the wide rows around them (%s)" % [case[2], str(order)],
			in_file == 1 and order == case[3])
		scene.free()
	RunManager.relics.clear()
	RunManager.earned_title_ids.clear()
	RunManager.current_act = saved_act


## The title Act 1's end earns, read off the two screens that hand it over. The crown taken makes the
## King of Camelot; refused, it makes the people's champion of a player who held their line and
## Camelot's of any other. With no crown on offer the demo's end makes the people's champion, unless the
## player holds Excalibur (the crown screen has answered for them) or has abdicated.
func _test_act_one_titles() -> void:
	print("-- The titles of Act 1's end --")
	var answers: Array = []
	var note := func(took: bool) -> void: answers.append(took)
	Events.crown_decided.connect(note)
	var crown_holds := true
	var seen: Array[String] = []
	for case in [[false, true, &"king_of_camelot"], [true, true, &"king_of_camelot"],
			[false, false, &"camelots_champion"], [true, false, &"peoples_champion"]]:
		_open_act_one_end(case[0])
		var crown: Control = load("res://scenes/camelot/crown_decision_scene.tscn").instantiate()
		get_tree().root.add_child(crown)
		answers.clear()
		if case[1]:
			crown._on_take_crown()
		else:
			crown._on_refuse_crown()
		_hold_scene_change()
		crown.free()
		seen.append(str(RunManager.earned_title_ids))
		crown_holds = crown_holds and RunManager.earned_title_ids.size() == 1 \
			and RunManager.earned_title_ids[0] == case[2] and answers == [case[1]]
	Events.crown_decided.disconnect(note)
	_check("the crown taken makes the King of Camelot; refused, the people's champion or Camelot's (%s)" % ", ".join(seen),
		crown_holds)

	var end_holds := true
	seen.clear()
	for case in [[true, false, false, true], [false, false, false, false], [true, true, false, false],
			[true, false, true, false]]:
		_open_act_one_end(case[0])
		if case[1]:
			RunManager.add_relic(RelicPool.get_relic_by_name("Excalibur"))
		RunManager.has_abdicated = case[2]
		var end: Control = load("res://scenes/demo/demo_end_scene.tscn").instantiate()
		get_tree().root.add_child(end)
		end.free()
		seen.append(str(RunManager.earned_title_ids))
		end_holds = end_holds and RunManager.earned_title_ids.has(&"peoples_champion") == case[3] \
			and RunManager.earned_title_ids.size() == (1 if case[3] else 0)
	RunManager.has_abdicated = false
	RunManager.realm_standing.clear()
	RunManager.earned_title_ids.clear()
	_check("the demo's end makes a people's champion of one with no Excalibur and no throne left, and of no one else (%s)" % ", ".join(seen),
		end_holds)


## Whether the crown is offered at an act's end is the run's rule, answered with no screen loaded:
## in Camelot for a player holding Excalibur, and not without the sword or in another realm.
func _test_crown_is_offered() -> void:
	print("-- The crown's offer --")
	var saved_realm := RunManager.current_realm_id
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 18719)
	RunManager.current_realm_id = &"camelot"
	var camelot_bare := RunManager.crown_is_offered()
	RunManager.add_relic(RelicPool.get_relic_by_name("Excalibur"))
	var camelot_sword := RunManager.crown_is_offered()
	RunManager.current_realm_id = &"yggdrasil"
	var other_sword := RunManager.crown_is_offered()
	RunManager.relics.clear()
	var other_bare := RunManager.crown_is_offered()
	RunManager.current_realm_id = saved_realm
	_check("the crown is offered in Camelot with Excalibur in hand, not without it, and not in another realm",
		camelot_sword and not camelot_bare and not other_sword and not other_bare)


## The card reward keeps its layout in its scene file and fills in only what the run decides: the card
## row is empty in the file and holds one face per card offered once the screen is open, and the gold
## line, which exists only when gold was paid, is in the file and shown only then.
func _test_card_reward_fills_its_file() -> void:
	print("-- The card reward --")
	var card_path := "res://scenes/reward/card_reward_scene.tscn"
	var card_file: Control = load(card_path).instantiate()
	_check("the card row is empty in the card reward's scene file",
		card_file.get_node("Margin/Column/CardRow").get_child_count() == 0)
	card_file.free()

	RunManager.start_run(CharacterPool.build_emo_hybrid(), 20261228)
	RunManager.pending_gold_reward = 0
	var paid_none: Control = load(card_path).instantiate()
	get_tree().root.add_child(paid_none)
	var none_row: Node = paid_none.get_node("Margin/Column/CardRow")
	var none_line: Label = paid_none.get_node("Margin/Column/GoldLine")
	var none_ok: bool = none_row.get_child_count() == 3 and not none_line.visible
	paid_none.free()
	RunManager.pending_gold_reward = 25
	var paid: Control = load(card_path).instantiate()
	get_tree().root.add_child(paid)
	var paid_line: Label = paid.get_node("Margin/Column/GoldLine")
	var paid_ok: bool = paid_line.visible and paid_line.text == "+25 Gold (Total: %d)" % RunManager.gold \
		and paid.get_node("Margin/Column/Foot/GoldTotalLabel").text == "Gold: %d" % RunManager.gold \
		and paid.get_node("Margin/Column/Foot/DeckLabel").text == "Deck: %d cards" % RunManager.current_deck.size() \
		and paid.get_node("Margin/Column/CardRow").get_child_count() == paid.card_choices.size()
	paid.free()
	_check("the card reward shows its gold line only when gold was paid, and a face for each card offered",
		none_ok and paid_ok)


## The relic reward keeps its layout in its scene file: the relic row is empty in the file and holds a
## panel per relic offered once the screen is open, the line listing what is carried is in the file
## and shown only when a relic is, and with nothing left to offer the subtitle says so in its other
## colour.
func _test_relic_reward_fills_its_file() -> void:
	print("-- The relic reward --")
	var relic_path := "res://scenes/reward/relic_reward_scene.tscn"
	var relic_file: Control = load(relic_path).instantiate()
	_check("the relic row is empty in the relic reward's scene file",
		relic_file.get_node("Margin/Column/RelicRow").get_child_count() == 0)
	relic_file.free()

	RunManager.start_run(CharacterPool.build_emo_hybrid(), 20261228)
	RunManager.relics.clear()
	var bare: Control = load(relic_path).instantiate()
	get_tree().root.add_child(bare)
	var bare_ok: bool = not bare.get_node("Margin/Column/OwnedLabel").visible \
		and bare.get_node("Margin/Column/RelicRow").get_child_count() == bare.relic_choices.size() \
		and bare.get_node("Margin/Column/RelicRow").get_child_count() == 3
	bare.free()
	RunManager.add_relic(RelicPool.get_relic_by_name("Crimson Ink"))
	var held: Control = load(relic_path).instantiate()
	get_tree().root.add_child(held)
	var owned: Label = held.get_node("Margin/Column/OwnedLabel")
	var held_ok: bool = owned.visible and owned.text == "Owned: Crimson Ink"
	# The hover note comes from the file too: a pointer resting on a marked panel raises it.
	var note: HoverNote = held.get_node("HoverNote")
	var marked: Control = held.get_node("Margin/Column/RelicRow").get_child(0)
	HoverNote.mark(marked, "Block", "Stops damage.")
	note.tick(marked, 0)
	var waiting: bool = note._panel == null
	note.tick(marked, int(HoverNote.SHOW_DELAY_SEC * 1000.0))
	var note_ok: bool = waiting and note._panel != null and note._panel.is_inside_tree() and note._panel.visible \
		and note.layer == 98 and note.process_mode == Node.PROCESS_MODE_ALWAYS
	held.free()
	_check("the relic reward lists what is carried only when a relic is, and a panel for each relic offered",
		bare_ok and held_ok)
	_check("the hover note in the relic reward's scene file opens on a relic the pointer rests on", note_ok)

	for relic_name in ["Sanguine Tome", "The Index", "Rubric", "Flourish"]:
		RunManager.add_relic(RelicPool.get_relic_by_name(relic_name))
	RunManager.pending_relic_is_boss = true
	var spent: Control = load(relic_path).instantiate()
	get_tree().root.add_child(spent)
	var spent_subtitle: Label = spent.get_node("Margin/Column/Subtitle")
	var spent_ok: bool = spent.get_node("Margin/Column/RelicRow").get_child_count() == 0 \
		and spent_subtitle.text == "You've collected all available relics!" \
		and spent_subtitle.get_theme_color("font_color") == Color(0.95, 0.7, 0.2)
	spent.free()
	_check("the relic reward with nothing left to offer says so, in its other colour, with no panel", spent_ok)


## The crown keeps its layout and its words in its scene file. Its description and its refusal read the
## file's own words, with no carriage return in them, until the people's line is held, and then the
## longer text and the other refusal are set in their place.
func _test_crown_fills_its_file() -> void:
	print("-- The crown --")
	var crown_path := "res://scenes/camelot/crown_decision_scene.tscn"
	var crown_file: Control = load(crown_path).instantiate()
	var plain_text: String = crown_file.get_node("Margin/Column/Description").text
	var plain_refusal: String = crown_file.get_node("Margin/Column/ButtonRow/RefusePanel/RefuseBox/RefuseText").text
	crown_file.free()
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 20261228)
	RunManager.realm_standing[&"camelot"] = 0
	var plain: Control = load(crown_path).instantiate()
	get_tree().root.add_child(plain)
	var plain_ok: bool = not plain_text.contains(String.chr(13)) \
		and plain.get_node("Margin/Column/Description").text == plain_text \
		and plain.get_node("Margin/Column/ButtonRow/RefusePanel/RefuseBox/RefuseText").text == plain_refusal
	plain.free()
	RunManager.realm_standing[&"camelot"] = RunManager.PEOPLES_CHAMPION_THRESHOLD
	var champion: Control = load(crown_path).instantiate()
	get_tree().root.add_child(champion)
	var champion_text: String = champion.get_node("Margin/Column/Description").text
	var champion_ok: bool = champion_text != plain_text and champion_text.begins_with("Caedmon is fallen, and Camelot kneels.") \
		and champion_text.ends_with("Do you take it?") \
		and champion.get_node("Margin/Column/ButtonRow/RefusePanel/RefuseBox/RefuseText").text \
			== "Stay what they made you. Their champion, not their king."
	champion.free()
	RunManager.realm_standing.clear()
	RunManager.earned_title_ids.clear()
	_check("the crown reads the file's words, and the people's champion's longer text and refusal once that line is held",
		plain_ok and champion_ok)


## A run at the end of Camelot's first act with no title earned. The standing is written straight in,
## since moving it the usual way hands the people's champion over on its own.
func _open_act_one_end(peoples_line: bool) -> void:
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 18718)
	RunManager.earned_title_ids.clear()
	RunManager.realm_standing[&"camelot"] = RunManager.PEOPLES_CHAMPION_THRESHOLD if peoples_line else 0


## A small tree the packing helper's comparison is tried on: a root, a label with a font size override
## and, if asked for, an outline override, a metadata entry and a group, each named so the helper
## reads it as kept (owned by the root).
func _pack_tree(outline: bool, note: bool, group: bool) -> Control:
	var root := Control.new()
	root.name = "Screen"
	var label := Label.new()
	label.name = "Title"
	label.text = "Title"
	label.add_theme_font_size_override("font_size", 40)
	if outline:
		label.add_theme_constant_override("outline_size", 3)
	if note:
		label.set_meta("note", "held")
	if group:
		label.add_to_group("pack_test_group")
	root.add_child(label)
	label.owner = root
	return root


## The packing helper's comparison reads both sides: equal trees differ nowhere, and a theme override,
## a metadata entry or a group on either side alone is named, whichever side holds it.
func _test_layout_pack_compare() -> void:
	var pack: GDScript = load("res://tools/layout_pack.gd")
	var cases := [
		["equal trees", false, false, false, false, false, false, ""],
		["an override only the file sets", false, false, false, true, false, false, "Screen/Title.theme_override_constants/outline_size"],
		["an override only the screen sets", true, false, false, false, false, false, "Screen/Title.theme_override_constants/outline_size"],
		["a metadata entry only the file holds", false, false, false, false, true, false, "Screen/Title.metadata/note"],
		["a metadata entry only the screen holds", false, true, false, false, false, false, "Screen/Title.metadata/note"],
		["a group only the file holds", false, false, false, false, false, true, "Screen/Title: groups"],
	]
	for c in cases:
		var built := _pack_tree(c[1], c[2], c[3])
		var loaded := _pack_tree(c[4], c[5], c[6])
		var diffs: Array[String] = []
		pack.compare(built, loaded, "Screen", built, diffs)
		var named := diffs.size() == 1 and diffs[0].begins_with(c[7]) if c[7] != "" else diffs.is_empty()
		_check("the packing helper's comparison on %s: %s" % [c[0], "no difference" if c[7] == "" else "names it once (" + str(diffs) + ")"], named)
		built.free()
		loaded.free()
	# A control's place follows from its anchors and offsets, so only another kind of node's is read.
	var placed := Node2D.new()
	var moved := Node2D.new()
	moved.position = Vector2(4, 0)
	var place: Array[String] = []
	pack.compare(placed, moved, "Screen/Piece", placed, place)
	_check("the packing helper's comparison reads where a node that is no control stands (%s)" % str(place),
		place.size() == 1 and place[0].begins_with("Screen/Piece.position"))
	placed.free()
	moved.free()


## A small tree of labels for the comparison by name: each path is a node (`Center/Content/Notice`
## makes its parents as plain controls), a label's text is its name unless `texts` gives another, and
## a path in `hidden` is not visible. Every node is owned by the root, so the helper reads it as kept.
func _name_tree(paths: Array, texts := {}, hidden := []) -> Control:
	var root := Control.new()
	root.name = "Screen"
	for path in paths:
		var parent: Node = root
		var parts := String(path).split("/")
		for i in parts.size():
			var part := parts[i]
			var next := parent.get_node_or_null(part)
			if next == null:
				next = Label.new() if i == parts.size() - 1 else Control.new()
				next.name = part
				parent.add_child(next)
				next.owner = root
				if next is Label:
					next.text = texts.get(path, part)
			parent = next
		if path in hidden:
			parent.visible = false
	return root


## The helper's comparison matches a node's children by name: a difference below a sibling that comes
## after a missing one is still reported, a node only one side holds is named by its path, the nodes
## both hold must keep one order, and a line in the names file passes over a node only the file holds
## when the file hides it, and is itself a difference when it would hide a fault or has gone stale.
func _test_layout_pack_matches_by_name() -> void:
	var pack: GDScript = load("res://tools/layout_pack.gd")
	var built := _name_tree(["A", "B", "C"])
	var loaded := _name_tree(["A", "C"], {"A": "changed", "C": "other"})
	var diffs: Array[String] = []
	pack.compare(built, loaded, "Screen", built, diffs)
	_check("a missing child does not hide the differences of the siblings after it (%s)" % str(diffs),
		diffs.size() == 3 and diffs[0].begins_with("Screen/B:") and diffs[1].begins_with("Screen/A.text")
		and diffs[2].begins_with("Screen/C.text"))
	built.free()
	loaded.free()

	built = _name_tree(["A"])
	loaded = _name_tree(["A", "B"])
	diffs = []
	pack.compare(built, loaded, "Screen", built, diffs)
	_check("a child only the file holds is named by its path (%s)" % str(diffs),
		diffs.size() == 1 and diffs[0].begins_with("Screen/B:"))
	built.free()
	loaded.free()

	built = _name_tree(["A", "B"])
	loaded = _name_tree(["B", "A"])
	diffs = []
	pack.compare(built, loaded, "Screen", built, diffs)
	_check("the same children in another order is a difference (%s)" % str(diffs),
		diffs.size() == 1 and "order" in diffs[0])
	built.free()
	loaded.free()

	# Passed over: the node the file holds and the run does not build.
	var passed := {"Center/Content/Notice": 0}
	built = _name_tree(["Center/Content/Title"])
	loaded = _name_tree(["Center/Content/Title", "Center/Content/Notice"], {}, ["Center/Content/Notice"])
	diffs = []
	pack.compare(built, loaded, "Screen", built, diffs, passed)
	diffs.append_array(pack.unmet_passes(passed))
	_check("a node the file hides and the names file passes over leaves no difference (%s)" % str(diffs),
		diffs.is_empty() and passed["Center/Content/Notice"] == 1)
	built.free()
	loaded.free()

	passed = {"Center/Content/Notice": 0}
	built = _name_tree(["Center/Content/Title"])
	loaded = _name_tree(["Center/Content/Title", "Center/Content/Notice"])
	diffs = []
	pack.compare(built, loaded, "Screen", built, diffs, passed)
	diffs.append_array(pack.unmet_passes(passed))
	_check("a passed-over node the file shows is a difference (%s)" % str(diffs),
		diffs.size() == 1 and "shown" in diffs[0] and diffs[0].begins_with("Screen/Center/Content/Notice:"))
	built.free()
	loaded.free()

	passed = {"Center/Content/Gone": 0}
	built = _name_tree(["Center/Content/Title"])
	loaded = _name_tree(["Center/Content/Title"])
	diffs = []
	pack.compare(built, loaded, "Screen", built, diffs, passed)
	diffs.append_array(pack.unmet_passes(passed))
	_check("a passed-over path the file has no node for is a difference (%s)" % str(diffs),
		diffs.size() == 1 and diffs[0].begins_with("only in file Center/Content/Gone"))
	built.free()
	loaded.free()

	passed = {"Center/Content/Title": 0}
	built = _name_tree(["Center/Content/Title"])
	loaded = _name_tree(["Center/Content/Title"])
	diffs = []
	pack.compare(built, loaded, "Screen", built, diffs, passed)
	diffs.append_array(pack.unmet_passes(passed))
	_check("a passed-over node the screen built is a difference (%s)" % str(diffs),
		diffs.size() == 1 and "built it" in diffs[0])
	built.free()
	loaded.free()

	# A node the screen built and the names file leaves to the code has no owner, and still counts as built.
	passed = {"Center/Notice": 0}
	built = _name_tree(["Center/Title", "Center/Notice"])
	built.get_node("Center/Notice").owner = null
	loaded = _name_tree(["Center/Title", "Center/Notice"], {}, ["Center/Notice"])
	diffs = []
	pack.compare(built, loaded, "Screen", built, diffs, passed)
	diffs.append_array(pack.unmet_passes(passed))
	_check("a passed-over node the screen built and left to the code is a difference (%s)" % str(diffs),
		diffs.size() == 1 and "built it" in diffs[0])
	built.free()
	loaded.free()

	# Everything under a passed-over node is passed over with it, and a node the screen did not build
	# that the names file does not pass over is named even when it is hidden.
	passed = {"Center/Notice": 0}
	built = _name_tree(["Center/Title"])
	loaded = _name_tree(["Center/Title", "Center/Notice", "Center/Notice/Inner", "Center/Other"], {}, ["Center/Notice", "Center/Other"])
	diffs = []
	pack.compare(built, loaded, "Screen", built, diffs, passed)
	diffs.append_array(pack.unmet_passes(passed))
	_check("what lies under a passed-over node is passed over, and a hidden node not named is a difference (%s)" % str(diffs),
		diffs.size() == 1 and diffs[0].begins_with("Screen/Center/Other:"))
	built.free()
	loaded.free()

	_check("a node's path from the root is read off the path the comparison carries",
		pack.relative_path("Screen") == "" and pack.relative_path("Screen/A/B") == "A/B")

	# The names file's line is not a child-index path, and is kept apart from the names.
	var names_path := "user://layout_pack_names_test.txt"
	var names_file := FileAccess.open(names_path, FileAccess.WRITE)
	names_file.store_string("0 = Background\nonly in file = Center/Content/NoticeLabel  # hidden in the file\n1-3 = skip\n")
	names_file.close()
	var helper: Node = pack.new()
	var read: bool = helper._read_names(names_path)
	DirAccess.remove_absolute(names_path)
	_check("a names-file line `only in file` is read as a passed-over path, not as a node's name or a skip",
		read and helper._passed == {"Center/Content/NoticeLabel": 0} and helper._names == {"0": "Background"}
		and helper._skips == [["", 1, 3]])
	helper.free()


## A scene text with one node whose text holds a line break, an escaped quote and an escaped
## backslash (written as the engine writes a string: the break itself, the others escaped), and a
## shader whose code holds line breaks of its own.
func _escape_text_scene(value: String) -> String:
	var body := value.replace("\\", "\\\\").replace("\"", "\\\"")
	return "[gd_scene load_steps=2 format=3]\n\n[sub_resource type=\"Shader\" id=\"Shader_a\"]\ncode = \"shader_type canvas_item;\nvoid fragment() {\n\tCOLOR = vec4(1.0);\n}\n\"\n\n[node name=\"Root\" type=\"Label\"]\ntext = \"%s\"\n\n[node name=\"Inner\" type=\"Label\" parent=\".\"]\ntext = \"after\"\n" % body


## The packing helper writes a line break inside a node's string as the escape `\n`: the string loads
## back the same (with its quote and backslash), a shader's code keeps its breaks, a scene with none is
## left as it is, and a line that begins with a bracket inside a string is not taken for a block.
func _test_layout_pack_escapes_line_breaks() -> void:
	var pack: GDScript = load("res://tools/layout_pack.gd")
	var value := "First line.\nSecond \"quoted\" line, a back\\slash.\nThird line ends with one\\\n[node name=\"Not\"]\nlast"
	var raw := _escape_text_scene(value)
	var names: Array[String] = pack.raw_line_breaks(raw)
	_check("the packing helper finds the node whose string holds a raw line break (%s)" % str(names), names == ["Root"])
	var escaped: String = pack.escape_line_breaks(raw)
	_check("the escaped scene holds no raw line break in a node's string", pack.raw_line_breaks(escaped).is_empty())
	_check("the escape is written as backslash n, and the shader's code keeps its breaks",
		escaped.contains("First line.\\nSecond") and escaped.contains("canvas_item;\nvoid fragment() {\n"))
	_check("escaping a scene twice changes nothing more", pack.escape_line_breaks(escaped) == escaped)
	var plain := "[gd_scene format=3]\n\n[node name=\"Root\" type=\"Label\"]\ntext = \"One line\"\n"
	_check("a scene with no line break in a string is left exactly as it is",
		pack.escape_line_breaks(plain) == plain and pack.raw_line_breaks(plain).is_empty())
	var crlf: String = pack.escape_line_breaks(raw.replace("\n", "\r\n"))
	_check("a text checked out with CRLF line ends is escaped to the same string",
		pack.raw_line_breaks(crlf).is_empty() and crlf.contains("First line.\\nSecond") and not crlf.contains("line.\r"))
	var path := "user://layout_pack_escape_test.tscn"
	var loaded_text := ""
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(escaped)
	file.close()
	var packed := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	DirAccess.remove_absolute(path)
	_check("the escaped scene loads", packed != null)
	if packed != null:
		var node := packed.instantiate()
		loaded_text = node.get("text")
		node.free()
		_check("the escaped text loads back as the string it was written from", loaded_text == value)


## No scene file in the project holds a raw line break inside a node's string, which a Windows checkout
## would turn into CRLF; the scan is the helper's own, and it names a planted scene's node.
func _test_scenes_hold_no_raw_line_break() -> void:
	var pack: GDScript = load("res://tools/layout_pack.gd")
	var planted: Array[String] = pack.raw_line_breaks(_escape_text_scene("a\nb"))
	_check("the scan for a raw line break in a node's string can fail (planted: %s)" % str(planted), planted == ["Root"])
	var files: Array[String] = []
	_scene_files_everywhere("res://", files)
	var bad: Array[String] = []
	for f in files:
		for name in pack.raw_line_breaks(FileAccess.get_file_as_string(f)):
			bad.append("%s: %s" % [f, name])
	_check("no scene file holds a raw line break in a node's string (%s)" % str(bad), not files.is_empty() and bad.is_empty())


## The picture ids `--state` takes are the picture proof's own, each with its own scene, an overlay
## without one, and an id the proof does not draw without either.
func _test_layout_pack_states_are_the_proofs() -> void:
	var pack: GDScript = load("res://tools/layout_pack.gd")
	var proof: GDScript = load("res://tools/screen_proof.gd")
	var shots: Array = proof.get_script_constant_map()["SHOTS"]
	var ids: Array[String] = pack.state_ids()
	var same := ids.size() == shots.size()
	var scenes_agree := true
	for i in shots.size():
		if not same or ids[i] != shots[i]["id"]:
			same = false
			break
		var wanted: String = shots[i]["scene"] if shots[i].get("kind", "screen") == "screen" else ""
		if pack.state_scene(ids[i]) != wanted:
			scenes_agree = false
	_check("the packing helper's --state ids are the picture proof's, in its order", same and not ids.is_empty())
	_check("each id names the scene its picture is of, and an overlay names none", scenes_agree)
	_check("an id the proof does not draw names no scene and is not listed",
		pack.state_scene("no_such_picture") == "" and not "no_such_picture" in ids)
	_check("the ids the crown, the card reward and the relic reward are packed in are among them",
		"crown_decision" in ids and "card_reward" in ids and "relic_reward" in ids)


func _scene_files_everywhere(dir: String, found: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tscn"):
			found.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		if not d.begins_with("."):
			_scene_files_everywhere(dir.path_join(d), found)


func _scene_files(dir: String, found: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tscn"):
			found.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_scene_files(dir.path_join(d), found)



## The Sword's Bearer (Oct 2026): the flat +3 became a per-hit bonus that doubles on a doubling
## timer, capped at three doublings and reset per combat, so the title is weak in the first few
## turns where fights are decided and only reaches its ceiling in a long one. The escalation is
## Original tier only; a degraded sword keeps a flat bonus, since the one-integer tier schema
## can shrink a value but cannot reshape a curve.
func _test_swords_bearer_curve() -> void:
	var sb := TitlePool.get_title(&"swords_bearer")
	_check("The Sword's Bearer opens at +1 per hit (down from a flat +3)",
		sb != null and sb.original_value == 1
		and sb.passive_effect == TitleData.EffectType.DAMAGE_BONUS_FLAT)

	var had := RunManager.earned_title_ids.has(&"swords_bearer")
	RunManager.award_title(&"swords_bearer")
	RunManager.equip_title(0, &"swords_bearer")
	var eng := CombatEngine.new()
	add_child(eng)
	eng.start_combat([], 50, 50, [_dummy_attacker()])

	# turn -> expected bonus. The interval between steps doubles with the value, and the
	# fourth doubling never arrives: turn 16 pays the same +8 as turn 8.
	var schedule := {1: 1, 2: 2, 3: 2, 4: 4, 5: 4, 7: 4, 8: 8, 12: 8, 16: 8, 40: 8}
	var curve_ok := true
	var reported := ""
	for t in schedule:
		eng.turn_number = t
		var got: int = eng.sword_bonus()
		if got != schedule[t]:
			curve_ok = false
			reported += " t%d=%d(want %d)" % [t, got, schedule[t]]
	_check("the sword doubles on turns 2, 4 and 8, then stops (+1/+2/+4/+8)%s" % reported,
		curve_ok)

	# Per HIT, not per card: the whole reason the curve opens at +1 instead of +3.
	eng.turn_number = 8
	var dummy := eng.enemies[0].stats
	var before := dummy.current_hp
	for _i in 4:
		eng.deal_damage(dummy, 3, eng.player_stats)
	_check("the bonus lands per hit (four hits of 3 at +8 take 44)",
		before - dummy.current_hp == 44)

	# A degraded sword (worn outside Camelot) keeps a flat bonus at its own tier value.
	var saved_realm := RunManager.current_realm_id
	RunManager.current_realm_id = &"yggdrasil"
	var flat_eng := CombatEngine.new()
	add_child(flat_eng)
	flat_eng.start_combat([], 50, 50, [_dummy_attacker()])
	flat_eng.turn_number = 8
	var degraded_bonus: int = flat_eng.sword_bonus()
	flat_eng.turn_number = 1
	var degraded_opening: int = flat_eng.sword_bonus()
	_check("a degraded sword stays flat (no doubling outside its realm)",
		degraded_bonus == sb.degraded_value and degraded_opening == sb.degraded_value)
	flat_eng.free()
	RunManager.current_realm_id = saved_realm

	eng.free()
	RunManager.equip_title(0, &"")
	if not had:
		RunManager.earned_title_ids.erase(&"swords_bearer")


var _losses_seen := 0


func _count_loss() -> void:
	_losses_seen += 1


## The screen answers combat_lost by ending the run and the sound answers it with a cue, so a
## fight's loss must be announced once however many paths find the player dead: the lethal blow,
## the poison tick at the start of a turn, a cost the player paid themselves, and the end-of-fight
## check that follows each of them.
func _test_combat_lost_once() -> void:
	Events.combat_lost.connect(_count_loss)

	# A lethal hit from an enemy, then the enemy turn's own check, then check_battle_end.
	_losses_seen = 0
	var heng := CombatEngine.new()
	heng.instant = true
	add_child(heng)
	heng.start_combat([], 5, 50, [_dummy_attacker()])
	await heng.start_enemy_turn()
	heng.check_battle_end()
	_check("a lethal hit from an enemy emits combat_lost once",
		heng.phase == CombatEngine.Phase.BATTLE_LOST and _losses_seen == 1)
	heng.free()

	# A lethal poison tick as the player's turn begins.
	_losses_seen = 0
	var peng := CombatEngine.new()
	add_child(peng)
	peng.start_combat([], 10, 50, [_dummy_attacker()])
	peng.apply_status_effect(peng.player_stats, StatusEffects.POISON, 20)
	peng.start_player_turn()
	peng.check_battle_end()
	_check("a lethal poison tick emits combat_lost once",
		peng.phase == CombatEngine.Phase.BATTLE_LOST and _losses_seen == 1)
	peng.free()

	# A lethal cost the player pays themselves, then the check a card play ends with.
	_losses_seen = 0
	var seng := CombatEngine.new()
	add_child(seng)
	seng.start_combat([], 10, 50, [_dummy_attacker()])
	seng.self_damage(seng.player_stats, 999)
	seng.check_battle_end()
	_check("a lethal self-cost emits combat_lost once",
		seng.phase == CombatEngine.Phase.BATTLE_LOST and _losses_seen == 1)

	# The same engine fighting again announces its next loss, so the guard is per fight.
	seng.start_combat([], 10, 50, [_dummy_attacker()])
	seng.self_damage(seng.player_stats, 999)
	seng.check_battle_end()
	_check("a second fight on the same engine announces its own loss once",
		_losses_seen == 2)
	seng.free()

	Events.combat_lost.disconnect(_count_loss)


var _wins_seen := 0


func _count_win() -> void:
	_wins_seen += 1


## The win is guarded as the loss is: check_battle_end runs after every card and every enemy turn,
## so a fight whose last enemy has died and which is then checked again must say combat_won once and
## pay its combat-end relics once. The Brass of Sir Aldric pays 15 gold and heals 6 at a fight's end.
func _test_combat_won_once() -> void:
	var saved_relics := RunManager.relics.duplicate()
	var saved_gold := RunManager.gold
	var saved_hp := RunManager.current_hp
	var saved_max := RunManager.max_hp
	Events.combat_won.connect(_count_win)
	var brass := RelicPool.get_relic_by_name("The Brass of Sir Aldric")
	_check("the Brass of Sir Aldric pays at a fight's end", brass != null
		and brass.trigger == RelicData.RelicTrigger.ON_COMBAT_END)
	if brass == null:
		Events.combat_won.disconnect(_count_win)
		return
	RunManager.relics = [brass]
	RunManager.max_hp = 50
	RunManager.current_hp = 30
	RunManager.gold = 100
	_wins_seen = 0

	var eng := CombatEngine.new()
	add_child(eng)
	eng.start_combat([], 30, 50, [_dummy_attacker()])
	eng.enemies[0].stats.current_hp = 0
	eng.check_battle_end()
	eng.check_battle_end()
	eng.check_battle_end()
	_check("a won fight checked again emits combat_won once",
		eng.phase == CombatEngine.Phase.BATTLE_WON and _wins_seen == 1)
	_check("a won fight checked again pays its combat-end relics once",
		RunManager.gold == 115 and RunManager.current_hp == 36)

	# The same engine fighting again announces its own win, so the guard is per fight.
	RunManager.current_hp = 30
	RunManager.gold = 100
	eng.start_combat([], 30, 50, [_dummy_attacker()])
	eng.enemies[0].stats.current_hp = 0
	eng.check_battle_end()
	eng.check_battle_end()
	_check("a second fight on the same engine announces its own win once",
		_wins_seen == 2 and RunManager.gold == 115 and RunManager.current_hp == 36)
	eng.free()

	Events.combat_won.disconnect(_count_win)
	RunManager.relics = saved_relics
	RunManager.gold = saved_gold
	RunManager.current_hp = saved_hp
	RunManager.max_hp = saved_max


var _deaths_seen := 0
var _mends_seen := 0
var _phases_seen := 0


func _count_death(_enemy) -> void:
	_deaths_seen += 1


func _count_mend(_amount: int, _hp: int) -> void:
	_mends_seen += 1


func _count_phase(_enemy, _index: int, _line: String) -> void:
	_phases_seen += 1


## An enemy's death is announced once however many paths find it dead. The combat screen plays the
## death, the audio manager the sound, and The Merciful mends the player, all off enemy_died, so a
## poison tick that kills at the start of the enemy's turn, which the damage handler announces and
## the enemy turn's own check saw again, must not say it twice. A boss whose bar breaks changes
## phase and is not dead.
## A hand's five draw sounds are spaced 80 ms apart, a burst stops at six, and a draw after
## a pause plays at once. The scheduling is a pure function, so no audio needs to be on.
func _test_draw_sound_spacing() -> void:
	var slot := -10.0
	var now := 100.0
	var delays: Array[float] = []
	for i in 7:
		var d: float = AudioManager.draw_delay(now, slot)
		delays.append(d)
		if d >= 0.0:
			slot = now + d
	var ms: Array[int] = []
	for d in delays:
		ms.append(roundi(d * 1000.0))
	_check("five draws in one frame play at 0, 80, 160, 240 and 320 ms", ms.slice(0, 5) == [0, 80, 160, 240, 320])
	_check("a sixth still plays at 400 ms and a seventh is skipped", ms[5] == 400 and delays[6] < 0.0)
	_check("a draw after a long pause plays at once", AudioManager.draw_delay(now + 5.0, slot) == 0.0)
	_check("a draw 30 ms after the last slot waits for the next one", roundi(AudioManager.draw_delay(slot + 0.03, slot) * 1000.0) == 50)

	# With audio off nothing is scheduled, so no timer is made for either delayed sound.
	AudioManager._on_card_drawn(null)
	AudioManager._on_enemy_died(null)
	_check("with audio off a draw or a death schedules nothing", AudioManager._last_draw_slot == -10.0)


## Two relics acquired in one frame, the liaison gifts a first play starts with, chime once, and
## relics a frame apart chime each. The chime is 6 dB under the file's own level. The count is kept
## whether or not audio is on, so the check runs with the sound off like the rest.
func _test_relic_chime() -> void:
	var relic := RelicPool.get_relic_by_name("Neve's Kit")
	AudioManager._last_relic_chime_frame = -1
	AudioManager.relic_chimes_asked = 0
	await get_tree().process_frame
	Events.relic_acquired.emit(relic)
	Events.relic_acquired.emit(relic)
	_check("two relics acquired in one frame ask for one chime", AudioManager.relic_chimes_asked == 1)
	await get_tree().process_frame
	Events.relic_acquired.emit(relic)
	_check("a relic a frame later asks for another", AudioManager.relic_chimes_asked == 2)
	await get_tree().process_frame
	Events.relic_acquired.emit(relic)
	await get_tree().process_frame
	Events.relic_acquired.emit(relic)
	_check("relics in different frames ask for a chime each", AudioManager.relic_chimes_asked == 4)
	_check("the chime asks for 6 dB under the file's level",
		AudioManager.last_relic_chime_db == -6.0 and AudioManager.RELIC_CHIME_DB == -6.0)


func _test_enemy_died_once() -> void:
	Events.enemy_died.connect(_count_death)
	Events.player_healed.connect(_count_mend)
	Events.enemy_phase_changed.connect(_count_phase)

	# Poison kills one of two enemies as its turn begins; The Merciful (3) is armed.
	_deaths_seen = 0
	_mends_seen = 0
	var peng := CombatEngine.new()
	peng.instant = true
	add_child(peng)
	peng.start_combat([], 40, 50, [_dummy_attacker(), _dummy_attacker()])
	peng._mercy_heal = 3
	Events.enemy_died.connect(peng._on_enemy_died_mercy)
	peng.enemies[0].stats.current_hp = 3
	peng.apply_status_effect(peng.enemies[0].stats, StatusEffects.POISON, 10)
	await peng.start_enemy_turn()
	_check("a poison kill at the start of an enemy's turn emits enemy_died once (%d)" % _deaths_seen,
		peng.enemies[0].stats.is_dead() and _deaths_seen == 1)
	_check("The Merciful mends once for that kill (%d)" % _mends_seen, _mends_seen == 1)
	peng.free()

	# An ordinary killing hit, then more damage on the corpse and the end-of-fight check.
	_deaths_seen = 0
	var heng := CombatEngine.new()
	heng.instant = true
	add_child(heng)
	heng.start_combat([], 40, 50, [_dummy_attacker(), _dummy_attacker()])
	heng.deal_damage(heng.enemies[0].stats, 999, heng.player_stats)
	_check("a killing hit emits enemy_died once (%d)" % _deaths_seen, _deaths_seen == 1)
	heng.deal_damage(heng.enemies[0].stats, 5, heng.player_stats)
	heng.check_battle_end()
	_check("damage on the dead and the end-of-fight check say nothing more (%d)" % _deaths_seen,
		_deaths_seen == 1)
	heng.free()

	# A boss whose bar breaks to a poison tick changes phase and does not die.
	_deaths_seen = 0
	_phases_seen = 0
	var beng := CombatEngine.new()
	beng.instant = true
	add_child(beng)
	beng.start_combat([], 400, 400, [EnemyPool.sir_caedmon()])
	var boss: EnemyCombatState = beng.enemies[0]
	beng.apply_status_effect(boss.stats, StatusEffects.POISON, boss.stats.current_hp)
	await beng.start_enemy_turn()
	_check("a bar broken by poison changes phase once and does not die (%d, %d)" % [_phases_seen, _deaths_seen],
		_phases_seen == 1 and _deaths_seen == 0 and boss.phase_index == 1 and not boss.stats.is_dead())
	beng.free()

	Events.enemy_died.disconnect(_count_death)
	Events.player_healed.disconnect(_count_mend)
	Events.enemy_phase_changed.disconnect(_count_phase)


## The big number on a card is the number the next hit lands: the title's bonus, Momentum built
## earlier in the turn, and a pending Blooded Edge or Blade Oil are in it, and it moves as cards
## are played. The face and the card's words both read DamageEffect.modified_value, which reads
## the engine's flat_bonus_now, the sum deal_damage adds, so each case plays the card and compares.
func _face_number(card: CardData, eng: CombatEngine) -> int:
	var slab: Dictionary = CardFace._slab_value(card, eng.player_stats, eng.enemies[0].stats)
	return int(slab.get("number", -1))


func _landed(card: CardData, eng: CombatEngine) -> int:
	var enemy := eng.enemies[0].stats
	var before := enemy.current_hp
	eng.play_card(card, enemy)
	return before - enemy.current_hp


func _flat_fight(card_name: String, dmg: int, count: int) -> CombatEngine:
	var cards: Array = []
	for i in count:
		cards.append(_neutral_attack(card_name, 0, dmg))
	return _policy_fight(cards, 50, [_dummy_attacker()])


func _test_card_number_counts_flat_bonuses() -> void:
	var saved_relics := RunManager.relics.duplicate()
	var saved_realm := RunManager.current_realm_id
	var had_sword := RunManager.earned_title_ids.has(&"swords_bearer")
	RunManager.relics.clear()
	RunManager.consumables.clear()
	RunManager.current_realm_id = &"camelot"

	# The title: the Sword's Bearer adds +1 a hit on turn 1, so a printed 6 reads 7 and lands 7,
	# and it sits after Strength and Weak the way the engine puts it (6+2 = 8, x0.75 = 6, +1 = 7).
	RunManager.award_title(&"swords_bearer")
	RunManager.equip_title(0, &"swords_bearer")
	var teng := _flat_fight("Jab", 6, 2)
	var tcard: CardData = teng.piles.hand[0]
	var t_face := _face_number(tcard, teng)
	var t_rules: String = tcard.get_face_text(teng.player_stats, teng.enemies[0].stats)["rules"]
	_check("a title's bonus is in the card's number and in its words (6 prints 7, shows [7])",
		t_face == 7 and t_rules.find("[7]") != -1)
	_check("and the hit lands what the card said", _landed(tcard, teng) == t_face)
	teng.apply_status_effect(teng.player_stats, StatusEffects.STRENGTH, 2)
	teng.apply_status_effect(teng.player_stats, StatusEffects.WEAK, 1)
	var t_face2 := _face_number(teng.piles.hand[0], teng)
	_check("with Strength and Weak on the player the title's number still equals the hit",
		t_face2 == _landed(teng.piles.hand[0], teng))
	teng.free()
	RunManager.equip_title(0, &"")
	if not had_sword:
		RunManager.earned_title_ids.erase(&"swords_bearer")

	# Momentum: the number climbs as the turn's hits land, and each one is what the next hit takes.
	RunManager.relics.clear()
	RunManager.add_relic(RelicPool.get_relic_by_name("Momentum"))
	var meng := _flat_fight("Jab", 6, 3)
	var m_ok := true
	var m_seen := ""
	for expected in [6, 7, 8]:
		var card: CardData = meng.piles.hand[0]
		var shown := _face_number(card, meng)
		var landed := _landed(card, meng)
		m_seen += " %d/%d" % [shown, landed]
		m_ok = m_ok and shown == expected and landed == expected
	_check("Momentum raises a card's number as the turn goes on (6, 7, 8, each landing so)%s" % m_seen, m_ok)
	meng.free()

	# A pending Blooded Edge reads in the first card's number and is gone from the next one's.
	RunManager.relics.clear()
	var edge := RelicPool.get_relic_by_name("Blooded Edge")
	RunManager.add_relic(edge)
	var beng := _flat_fight("Jab", 6, 2)
	var first_face := _face_number(beng.piles.hand[0], beng)
	var first_landed := _landed(beng.piles.hand[0], beng)
	var second_face := _face_number(beng.piles.hand[0], beng)
	var second_landed := _landed(beng.piles.hand[0], beng)
	_check("a pending Blooded Edge is in the card's number until a hit spends it",
		first_face == 6 + edge.value and first_landed == first_face
		and second_face == 6 and second_landed == 6)
	beng.free()

	# Blade Oil, poured mid-turn, shows at once.
	RunManager.relics.clear()
	var oil := ConsumablePool.get_consumable(&"blade_oil")
	RunManager.add_consumable(oil)
	var oeng := _flat_fight("Jab", 6, 2)
	var before_oil := _face_number(oeng.piles.hand[0], oeng)
	var poured := oeng.use_consumable(oil)
	var after_oil := _face_number(oeng.piles.hand[0], oeng)
	_check("Blade Oil poured raises the card's number by its value, and the hit lands it",
		poured and before_oil == 6 and after_oil == 6 + oil.value
		and _landed(oeng.piles.hand[0], oeng) == after_oil)
	oeng.free()
	RunManager.consumables.clear()

	# A multi-hit card shows the NEXT hit's number: a first-hit-only bonus is in it, Momentum is
	# the climb of the later hits, and the "(N total)" in the words is the sum of what lands.
	RunManager.relics.clear()
	RunManager.add_relic(edge)
	RunManager.add_relic(RelicPool.get_relic_by_name("Momentum"))
	var xeng := _flat_fight("Triple", 3, 2)
	var tri: CardData = xeng.piles.hand[0]
	(tri.effects[0] as DamageEffect).hits = 3
	var x_face := _face_number(tri, xeng)
	var x_rules: String = tri.get_face_text(xeng.player_stats, xeng.enemies[0].stats)["rules"]
	var x_landed := _landed(tri, xeng)
	var x_want := 3 + edge.value + 4 + 5
	_check("a multi-hit card's number is its first hit (a spent-once bonus included)",
		x_face == 3 + edge.value)
	_check("and its total is every hit as it lands (Blooded Edge once, Momentum climbing)",
		x_landed == x_want and x_rules.find("(%d total)" % x_want) != -1)
	xeng.free()

	# Outside a fight, or for anyone but the fight's player, a card shows its printed number.
	var plain := _neutral_attack("Jab", 0, 6)
	var stranger := CombatantStats.new(10, 10)
	_check("a card drawn outside a fight, or for another combatant, shows its printed number",
		int(CardFace._slab_value(plain, null, null).get("number", -1)) == 6
		and int(CardFace._slab_value(plain, stranger, null).get("number", -1)) == 6)

	RunManager.relics.assign(saved_relics)
	RunManager.current_realm_id = saved_realm


func _test_cooldown() -> void:
	# Hollow Blow has cooldown 2: it must not fire on consecutive enemy turns.
	var golem := EnemyPool.siege_golem()
	var st := EnemyCombatState.new(golem)
	var last_was_slam := false
	var double_slam := false
	for i in 40:
		st.select_intent()
		var is_slam := st.current_intent.move_name == "Hollow Blow"
		if is_slam and last_was_slam:
			double_slam = true
		last_was_slam = is_slam
	_check("Hollow Blow (cd 2) never fires back-to-back", not double_slam)


## Inner Fire adds copies of itself. Its AddCardEffect used to point at the card carrying it,
## a card -> effect -> card cycle that refcounting never frees, so every build of the generic
## pool (each card reward, the boss reward, the shop) leaked one Inner Fire for the life of the
## process. The copy is built by id now. Checks that the copy is exactly what it was before (the
## base card, even off an upgraded one, and able to copy itself in turn) and that building the
## pool leaves nothing behind.
func _test_inner_fire_copies_itself() -> void:
	var fire := _card_by_name(CardPool._build_generic_pool(), "Inner Fire")
	var points_at_itself := false
	var add: AddCardEffect = null
	if fire:
		for e in fire.effects:
			if e is AddCardEffect:
				add = e
				points_at_itself = e.card_to_add == fire
	_check("Inner Fire carries a copy effect that does not point at the card itself",
		add != null and not points_at_itself)
	if add == null:
		return
	_check("Inner Fire's copy text is unchanged",
		add.get_description() == "Add a copy of Inner Fire to your discard pile.")

	var eng := CombatEngine.new()
	eng.piles = PileManager.new()
	eng.piles.setup([])
	add.apply(null, null, eng)
	var up := fire.duplicate_card()
	up.upgrade_card()
	for e in up.get_active_effects():
		if e is AddCardEffect:
			e.apply(null, null, eng)
	var copies := eng.piles.discard_pile
	var copies_copy := false
	if copies.size() == 2:
		for e in copies[0].effects:
			copies_copy = copies_copy or (e is AddCardEffect and e.card_id == &"inner_fire")
	_check("playing Inner Fire, or Inner Fire+, drops a base Inner Fire into discard",
		copies.size() == 2 and copies.all(func(c): return c.card_name == "Inner Fire" \
			and not c.upgraded and c.school == fire.school))
	_check("the copy can copy itself in turn", copies_copy)
	eng.free()

	var before := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	for i in 5:
		CardPool._build_generic_pool()
	var after := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	_check("building the generic pool 5 times leaves no objects behind (%d -> %d)" % [
		before, after], after == before)


## The batch harnesses run every trial inside one synchronous _ready, so whatever a finished
## combat leaves behind piles up over thousands of them; sound did, and took combat_harness to
## 6.9 GB. Fights a few real instant combats the way the harness does and checks the object
## count comes back to where it started. The first fight is a warm-up, since a first combat can
## build things once (caches, registries) that are meant to stay.
## The page shows only baked sheets, so a sheet added without its bake fails here and not on the frame.
func _test_every_sheet_is_baked() -> void:
	var scene_script: GDScript = load("res://scenes/combat/combat_scene.gd")
	var missing: Array[String] = []
	for key in scene_script.SPRITE_SETS:
		var sset: Dictionary = scene_script.SPRITE_SETS[key]
		if not sset.has("baked"):
			missing.append(key)
			continue
		for state in sset["anims"]:
			if not ResourceLoader.exists(sset["baked"] + sset["anims"][state][0]):
				missing.append("%s/%s" % [key, state])
	_check("every sprite set has its bake for the page %s" % str(missing), missing.is_empty())


## The side-by-side fight is one man twice: same numbers, same sheet, only the colour differs.
func _test_whole_and_hollow() -> void:
	var pair := EnemyPool.whole_and_hollow()
	var plain := EnemyPool.man_at_arms()
	var whole := pair[0]
	var hollow := pair[1]
	_check("whole and hollow are the shipped Man-at-Arms", whole.enemy_name == plain.enemy_name
		and hollow.enemy_name == plain.enemy_name and whole.max_health == plain.max_health
		and hollow.max_health == plain.max_health and hollow.moves.size() == plain.moves.size())
	_check("whole and hollow stand on the same sheet, and only one is drained",
		whole.sprite_set == hollow.sprite_set and whole.drained == 0.0 and hollow.drained == 1.0)
	var scene_script: GDScript = load("res://scenes/combat/combat_scene.gd")
	_check("their sheet is in the sprite sets", scene_script.SPRITE_SETS.has(whole.sprite_set))
	_check("a plain Man-at-Arms keeps the shipped look", plain.sprite_set == "" and plain.drained == 0.0)


func _test_combat_retains_nothing() -> void:
	var policy := HarnessCombat.new()
	_fight_instant_combat(policy)
	var before := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	for i in 5:
		_fight_instant_combat(policy)
	var after := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	_check("five finished instant combats leave no objects behind (%d -> %d)" % [before, after],
		after == before)


## One instant combat driven by the harness policy, in its own function so every local it
## made is gone when it returns and the caller's object count sees only what was kept.
func _fight_instant_combat(policy: HarnessCombat) -> void:
	var eng := CombatEngine.new()
	eng.instant = true
	add_child(eng)
	var deck: Array[CardData] = []
	for c in CharacterPool.emo_starting_deck():
		deck.append(c.duplicate_card())
	eng.start_combat(deck, 80, 80, [EnemyPool.corrupted_knight(), EnemyPool.realm_shade()])
	var turns := 0
	while eng.phase == CombatEngine.Phase.PLAYER_TURN and turns < 60:
		turns += 1
		policy.play_turn(eng, false, 50)
		if eng.phase != CombatEngine.Phase.PLAYER_TURN:
			break
		eng.end_player_turn()
	eng.free()


## Rewards are a function of the run seed. Card and relic rewards used to shuffle their pool
## with Array.shuffle(), which draws from Godot's global RNG, seeded fresh in every process, so
## the same run seed offered different rewards in every session and run_harness gave different
## numbers on every run of the same code. Rolls every reward table twice off the same run seed
## with the global RNG set to two different states, and requires the same offer both times.
func _test_rewards_follow_the_run_seed() -> void:
	var owned := RunManager.get_owned_relic_names()
	var offers: Array[String] = []
	for global_seed in [1, 987654321]:
		seed(global_seed)
		RngManager.setup_run(42)
		var names: PackedStringArray = []
		for c in CardPool.get_reward_choices(RngManager.loot_rng, 3):
			names.append(c.card_name)
		for c in CardPool.get_boss_reward_choices(RngManager.loot_rng):
			names.append(c.card_name)
		for r in RelicPool.get_reward_choices(RngManager.loot_rng, 3, owned):
			names.append(r.relic_name)
		for r in RelicPool.get_boss_reward_choices(RngManager.loot_rng, owned):
			names.append(r.relic_name)
		offers.append(", ".join(names))
	randomize()
	_check("the same run seed offers the same card + relic rewards whatever the global RNG holds",
		offers[0] == offers[1] and offers[0] != "")


## The harness player's copy of the fight against the engine itself. Each case sets up a real
## combat, predicts the enemy turn on the policy's copy, lets the engine run it, and compares
## the player's HP and the enemy's HP, Frozen and fall. (The per-card copy is also checked
## against the engine on every attack of whole harness runs.)
func _test_harness_copy_matches_engine() -> void:
	var policy := HarnessCombat.new()
	var saved_relics := RunManager.relics.duplicate()
	var saved_titles := RunManager.active_title_slots.duplicate()
	RunManager.relics.clear()
	RunManager.active_title_slots.assign([&"", &""])
	for case in [
		# label, player status, stacks, player block, pierce, enemy status, stacks, enemy HP
		["player Vulnerable 1 has worn off before the hit", StatusEffects.VULNERABLE, 1, 0, 0, null, 0, 100],
		["player Vulnerable 2 still amplifies it", StatusEffects.VULNERABLE, 2, 0, 0, null, 0, 100],
		["player Intangible 1 has worn off before the hit", StatusEffects.INTANGIBLE, 1, 0, 0, null, 0, 100],
		["player Intangible 2 holds each hit to 1", StatusEffects.INTANGIBLE, 2, 0, 0, null, 0, 100],
		["a pierce goes through block", null, 0, 30, 5, null, 0, 100],
		["a Frozen enemy forfeits its action", null, 0, 0, 0, StatusEffects.STUN, 1, 100],
		["Poison fells an enemy before it can act", null, 0, 0, 0, StatusEffects.POISON, 25, 20],
		["Chilled at 10 bites after the action and freezes", null, 0, 0, 0, StatusEffects.CHILLED, 10, 100],
	]:
		var foe := _one_move_enemy("Striker", 100, 11, 2, case[4])
		var eng := _policy_fight([], 80, [foe])
		var en: EnemyCombatState = eng.enemies[0]
		en.stats.current_hp = case[7]
		if case[1] != null:
			eng.player_stats.apply_status(case[1], case[2])
		eng.player_stats.block = case[3]
		if case[5] != null:
			en.stats.apply_status(case[5], case[6])
		var line := policy._line_copy(eng)
		policy._sim_enemy_turn(eng, policy._context(eng, false, 0), line)
		eng.end_player_turn()
		var f: Dictionary = line["foes"][0]
		var ok: bool = line["php"] == eng.player_stats.current_hp \
			and f["hp"] == en.stats.current_hp and f["dead"] == en.stats.is_dead() \
			and f["stun"] == en.stats.get_status_stacks(StatusEffects.STUN)
		_check("copy vs engine: %s (copy HP %d, engine %d)" % [case[0], line["php"],
			eng.player_stats.current_hp], ok)
		eng.free()
	RunManager.relics.assign(saved_relics)
	RunManager.active_title_slots.assign(saved_titles)


## The per-card copy on hands with known numbers: the title bonus once per hit, the lean zone,
## the Passion-distance rider, Vulnerable and Intangible targets, area attacks, Enraged lash only
## through block, Momentum's climb, Blooded Edge once, and a boss's lifebar breaking mid-card.
func _test_harness_copy_card_rules() -> void:
	var policy := HarnessCombat.new()
	var saved_relics := RunManager.relics.duplicate()
	var saved_titles := RunManager.active_title_slots.duplicate()
	var saved_passion: int = RunManager.passion.current_value
	RunManager.relics.clear()
	RunManager.active_title_slots.assign([&"", &""])
	RunManager.passion.current_value = 0
	var eng := _policy_fight([], 80, [_one_move_enemy("Target", 100, 0)])
	var target: EnemyCombatState = eng.enemies[0]
	var triple := _neutral_attack("Triple", 1, 4)
	triple.effects[0].hits = 3
	var big := _neutral_attack("Big", 2, 14)
	eng._sword_base = 2
	_check("the title bonus lands once per hit: 3 x (4+2) = 18, 1 x (14+2) = 16",
		_copy_strike(policy, eng, triple)[0] == 18 and _copy_strike(policy, eng, big)[0] == 16)
	eng._sword_base = 0
	RunManager.passion.current_value = 30  # Inspired for the test character
	var water := _neutral_attack("Water Ten", 1, 10)
	water.personality = CardData.PersonalityType.PRIMARY
	_check("an on-type card at Inspired gets x1.12: 10 -> 11", _copy_strike(policy, eng, water)[0] == 11)
	var carried := _neutral_attack("Carried", 1, 4)
	carried.effects[0].passion_bonus_divisor = 10
	_check("the Passion-distance rider adds 30 / 10 = 3: 4 -> 7", _copy_strike(policy, eng, carried)[0] == 7)
	RunManager.passion.current_value = 0
	target.stats.apply_status(StatusEffects.INTANGIBLE, 1)
	_check("an Intangible target takes 1 per hit: Triple deals 3", _copy_strike(policy, eng, triple)[0] == 3)
	target.stats.remove_status(StatusEffects.INTANGIBLE)
	target.stats.apply_status(StatusEffects.ENRAGED, 3)
	target.stats.block = 5
	_check("Enraged 3 behind block 5: the first hit is absorbed, two lash for 6 HP",
		_copy_strike(policy, eng, triple)[1] == 6)
	target.stats.remove_status(StatusEffects.ENRAGED)
	target.stats.block = 0
	eng._momentum_per_hit = 1
	var line := policy._line_copy(eng)
	var ctx := policy._context(eng, false, 0)
	policy._sim_card(eng, ctx, triple, line)
	policy._sim_card(eng, ctx, big, line)
	_check("Momentum climbs every hit: 4+5+6 then 14+3 = 32", 100 - line["foes"][0]["hp"] == 32)
	eng._momentum_per_hit = 0
	eng._blooded_edge_pending = 6
	line = policy._line_copy(eng)
	policy._sim_card(eng, policy._context(eng, false, 0), triple, line)
	_check("Blooded Edge lands once, on the first hit: 4+6 then 4, 4 = 18", 100 - line["foes"][0]["hp"] == 18)
	eng.free()

	var pair := _policy_fight([], 80, [_one_move_enemy("Low", 40, 0), _one_move_enemy("High", 40, 0)])
	pair.enemies[0].stats.apply_status(StatusEffects.VULNERABLE, 1)
	var sweep := _neutral_attack("Sweep", 1, 5)
	sweep.target_type = CardData.TargetType.ALL_ENEMIES
	_check("an area attack lands on every enemy: 7 (Vulnerable) + 5 = 12", _copy_strike(policy, pair, sweep)[0] == 12)
	pair.free()

	var boss_data := _one_move_enemy("Bars", 10, 0)
	boss_data.phase_hps.assign([10, 50])
	boss_data.phase_enter_enraged.assign([0, 1])
	boss_data.phase_enter_damage.assign([0, 18])
	var beng := _policy_fight([], 80, [boss_data])
	var quad := _neutral_attack("Quad", 1, 4)
	quad.effects[0].hits = 4
	line = policy._line_copy(beng)
	policy._sim_card(beng, policy._context(beng, false, 0), quad, line)
	_check("a bar breaking mid-card: the third 4 breaks the 10-HP bar (2 past it lost), the fourth lands on the fresh 50; entry lash 18, and the breaking hit and the fourth each lash 1",
		line["foes"][0]["phase"] == 1 and line["foes"][0]["hp"] == 46 and line["php"] == 80 - 18 - 1 - 1)
	beng.free()
	RunManager.passion.current_value = saved_passion
	RunManager.relics.assign(saved_relics)
	RunManager.active_title_slots.assign(saved_titles)


## What the engine gained since the planner was written, each locked to the engine. The
## companion's Stoop (ignores Block, a flag bonus spent once), Bind (strips Block), Wait On (raises
## the flag), the oil, the ward, the girdle, the clutch mend, the scabbard, the Merciful's mend and
## the Unfading's echo. Enemy-turn rules are compared against a real end_player_turn.
func _test_harness_copy_new_rules() -> void:
	var policy := HarnessCombat.new()
	var saved_relics := RunManager.relics.duplicate()
	var saved_titles := RunManager.active_title_slots.duplicate()
	var saved_passion: int = RunManager.passion.current_value
	RunManager.relics.clear()
	RunManager.active_title_slots.assign([&"", &""])
	RunManager.passion.current_value = 0
	var hawk := PetPool.build_cards(&"hawk")
	var stoop := _card_by_name(hawk, "Stoop")
	var bind := _card_by_name(hawk, "Bind")
	var wait_on := _card_by_name(hawk, "Wait On")

	var eng := _policy_fight([], 80, [_one_move_enemy("Target", 100, 0)])
	eng.enemies[0].stats.block = 10
	_check("Stoop ignores Block: 8 lands whole on a target holding 10 Block",
		_copy_strike(policy, eng, stoop)[0] == 8)
	var line := policy._line_copy(eng)
	var ctx := policy._context(eng, false, 0)
	policy._sim_card(eng, ctx, wait_on, line)
	_check("Wait On raises the flag on the copy and not on the engine",
		line["flags"].get(&"waiting_on", false) == true and eng.combat_flags.is_empty())
	var flag: StringName = line["flags"].keys()[0] if line["flags"].size() > 0 else &""
	policy._sim_card(eng, ctx, stoop, line)
	_check("with the flag up Stoop deals 16 and spends it (copy: %d lost, flag %s)" % [
			100 - line["foes"][0]["hp"], str(line["flags"].has(flag))],
		100 - line["foes"][0]["hp"] == 16 and not line["flags"].has(flag))
	line = policy._line_copy(eng)
	policy._sim_card(eng, ctx, bind, line)
	_check("Bind strips the 10 Block and deals 4: the copy's block is 0, HP 96",
		line["foes"][0]["block"] == 0 and line["foes"][0]["hp"] == 96)
	eng.enemies[0].stats.block = 0
	eng._blade_oil_pending = 8
	var triple := _neutral_attack("Triple", 1, 4)
	triple.effects[0].hits = 3
	_check("Blade Oil lands once, on the first hit: 4+8 then 4, 4 = 20", _copy_strike(policy, eng, triple)[0] == 20)
	eng._blade_oil_pending = 0
	var echo_line := policy._line_copy(eng)
	eng._unfading_pending = true
	echo_line = policy._line_copy(eng)
	var first_back := policy._sim_card(eng, ctx, triple, echo_line)
	var second_back := policy._sim_card(eng, ctx, triple, echo_line)
	_check("the Unfading's echo: the first card goes back, the second does not", first_back and not second_back)
	var exhausts := _neutral_attack("Burn", 1, 4)
	exhausts.exhaust = true
	echo_line = policy._line_copy(eng)
	echo_line["echo"] = true
	_check("an exhausting card is spent and does not come back", not policy._sim_card(eng, ctx, exhausts, echo_line))
	eng._unfading_pending = false
	eng.free()

	# Enemy-turn rules against the real engine: a 3 x 11 mover into a player on 40 HP.
	for case in [
		["the Scabbard takes 1 off every blow", "scabbard", 1],
		["a Favour turns the first blow", "ward", 1],
		["the Girdle leaves a felled player on 1 HP", "girdle", 6],
		["the Compassionate mends the first drop below half", "clutch", 8],
	]:
		var foe := _one_move_enemy("Striker", 100, 11, 1 if case[1] == "girdle" else 3)
		var fe := _policy_fight([], 40, [foe])
		match case[1]:
			"scabbard": fe._scabbard_guard = case[2]
			"ward": fe._favour_ward = true
			"girdle":
				fe.player_stats.current_hp = 9
				fe._girdle_hp = 1
				fe._girdle_ward = true
			"clutch":
				fe._clutch_heal = case[2]
				fe._clutch_used = false
		var l := policy._line_copy(fe)
		policy._sim_enemy_turn(fe, policy._context(fe, false, 0), l)
		fe.end_player_turn()
		_check("copy vs engine: %s (copy HP %d, engine %d)" % [case[0], l["php"],
			fe.player_stats.current_hp], l["php"] == fe.player_stats.current_hp)
		fe.free()

	# The Merciful: a kill mends, in the copy as in the engine.
	var mend_eng := _policy_fight([], 60, [_one_move_enemy("Frail", 3, 0)])
	mend_eng.player_stats.current_hp = 50
	mend_eng._mercy_heal = 5
	var ml := policy._line_copy(mend_eng)
	policy._sim_card(mend_eng, policy._context(mend_eng, false, 0), _neutral_attack("Jab", 1, 9), ml)
	_check("a kill mends 5 on the copy: 50 -> 55", ml["php"] == 55)
	mend_eng.free()
	RunManager.passion.current_value = saved_passion
	RunManager.relics.assign(saved_relics)
	RunManager.active_title_slots.assign(saved_titles)


## What the engine hands a copy of its fight (snapshot): each field reads true on a fight built to
## hold it, and reads spent once the fight has spent it. Nothing is held, nothing reads.
func _test_engine_snapshot() -> void:
	var saved_relics := RunManager.relics.duplicate()
	var saved_titles := RunManager.active_title_slots.duplicate()
	var saved_pack := RunManager.consumables.duplicate()
	var saved_passion: int = RunManager.passion.current_value
	RunManager.relics.clear()
	RunManager.consumables.clear()
	RunManager.active_title_slots.assign([&"", &""])
	RunManager.passion.current_value = 0

	var bare := _policy_fight([], 80, [_one_move_enemy("Target", 100, 0)])
	var s := bare.snapshot()
	var all_clear := true
	for k in s:
		var v = s[k]
		all_clear = all_clear and (v == false if v is bool else v == 0)
	_check("the snapshot of a fight holding nothing reads nothing (%d fields)" % s.size(), all_clear and s.size() == 10)
	bare.free()

	# Blooded Edge and Momentum: owed to the first hit, climbing a hit at a time, gone with the turn.
	var blooded := RelicPool.get_relic_by_name("Blooded Edge")
	var momentum := RelicPool.get_relic_by_name("Momentum")
	RunManager.add_relic(blooded)
	RunManager.add_relic(momentum)
	var eng := _policy_fight([], 80, [_one_move_enemy("Striker", 100, 6)])
	s = eng.snapshot()
	_check("snapshot: Blooded Edge owes its value (%d) and Momentum its rise (%d) a hit, nothing climbed yet" % [
		blooded.value, momentum.value],
		s["blooded_edge"] == blooded.value and s["momentum_per_hit"] == momentum.value and s["momentum"] == 0)
	var twice := _neutral_attack("Twice", 1, 4)
	twice.effects[0].hits = 2
	eng.piles.hand.append(twice)
	eng.play_card(twice, eng.enemies[0].stats)
	s = eng.snapshot()
	_check("snapshot: after a two-hit attack Blooded Edge is spent and Momentum has climbed twice (%d)" % s["momentum"],
		s["blooded_edge"] == 0 and s["momentum"] == 2 * momentum.value)
	eng.end_player_turn()
	_check("snapshot: Momentum starts the next turn at 0, the rise a hit stays",
		eng.snapshot()["momentum"] == 0 and eng.snapshot()["momentum_per_hit"] == momentum.value)
	eng.free()
	RunManager.relics.clear()

	# The Scabbard's guard, the Girdle's stand and the Merciful's mend are read off what is worn.
	var girdle := RelicPool.get_relic_by_name("The Green Girdle")
	var scabbard := RelicPool.get_relic_by_name("Excalibur's Scabbard")
	RunManager.add_relic(girdle)
	RunManager.add_relic(scabbard)
	RunManager.active_title_slots.assign([&"the_merciful", &""])
	var mercy: int = RunManager.get_title_passive_total(TitleData.EffectType.HEAL_ON_ENEMY_DEATH)
	var heavy := _policy_fight([], 9, [_one_move_enemy("Heavy", 100, 40)])
	s = heavy.snapshot()
	_check("snapshot: the Scabbard's guard (%d), the Girdle's stand (%d) and the Merciful's mend (%d)" % [
		scabbard.value2, girdle.value2, mercy],
		s["scabbard"] == scabbard.value2 and s["girdle"] == girdle.value2 and s["mercy"] == mercy
		and mercy > 0 and girdle.value2 > 0 and scabbard.value2 > 0)
	heavy.end_player_turn()
	s = heavy.snapshot()
	_check("snapshot: the blow the Girdle turned spends it (the player stands, on %d), the rest stays" %
		heavy.player_stats.current_hp,
		s["girdle"] == 0 and heavy.player_stats.current_hp > 0 and s["scabbard"] == scabbard.value2
		and s["mercy"] == mercy)
	heavy.free()
	RunManager.relics.clear()

	# The Compassionate's mend: held, then spent on the first drop below half.
	RunManager.active_title_slots.assign([&"the_compassionate", &""])
	var clutch: int = RunManager.get_title_passive_total(TitleData.EffectType.CLUTCH_HEAL)
	var hard := _policy_fight([], 40, [_one_move_enemy("Hard", 100, 30)])
	_check("snapshot: the Compassionate's mend reads %d before the drop" % clutch,
		clutch > 0 and hard.snapshot()["clutch"] == clutch)
	hard.end_player_turn()
	_check("snapshot: the first drop below half spends it (player on %d)" % hard.player_stats.current_hp,
		hard.snapshot()["clutch"] == 0)
	hard.free()

	# The Unfading's echo: until the first card of the fight is played.
	RunManager.active_title_slots.assign([&"the_unfading", &""])
	var echo := _policy_fight([], 80, [_one_move_enemy("Target", 100, 0)])
	_check("snapshot: the Unfading's echo is waiting at the start", echo.snapshot()["unfading"] == true)
	var jab := _neutral_attack("Jab", 1, 4)
	echo.piles.hand.append(jab)
	echo.play_card(jab, echo.enemies[0].stats)
	_check("snapshot: the first card played spends the echo", echo.snapshot()["unfading"] == false)
	echo.free()
	RunManager.active_title_slots.assign([&"", &""])

	# Blade Oil and a Favour: armed by using them, spent by the hit and the blow they meet.
	var oil_item := ConsumablePool.get_consumable(&"blade_oil")
	var favour_item := ConsumablePool.get_consumable(&"champions_favour")
	RunManager.consumables.append(oil_item)
	RunManager.consumables.append(favour_item)
	var arm := _policy_fight([], 80, [_one_move_enemy("Striker", 100, 6)])
	_check("snapshot: no oil poured and no Favour armed before the pack is used",
		arm.snapshot()["blade_oil"] == 0 and arm.snapshot()["favour"] == false)
	arm.use_consumable(oil_item)
	arm.use_consumable(favour_item)
	s = arm.snapshot()
	_check("snapshot: the oil reads %d and the Favour is armed" % oil_item.value,
		s["blade_oil"] == oil_item.value and oil_item.value > 0 and s["favour"] == true)
	var stab := _neutral_attack("Stab", 1, 4)
	arm.piles.hand.append(stab)
	arm.play_card(stab, arm.enemies[0].stats)
	_check("snapshot: the first hit spends the oil", arm.snapshot()["blade_oil"] == 0 and arm.snapshot()["favour"] == true)
	arm.end_player_turn()
	_check("snapshot: the first blow that lands on the player spends the Favour", arm.snapshot()["favour"] == false)
	arm.free()

	RunManager.passion.current_value = saved_passion
	RunManager.relics.assign(saved_relics)
	RunManager.active_title_slots.assign(saved_titles)
	RunManager.consumables.assign(saved_pack)


## One enemy turn and the player's next turn opening after it, foretold by the planner's copy and then
## played by the engine, as --verify does: [the fields it called a mismatch, the copy's line].
func _foretell(policy: HarnessCombat, eng: CombatEngine) -> Array:
	policy.verify_mismatches = {}
	var line := policy.verify_enemy_turn_before(eng, false, 0)
	eng.end_player_turn()
	policy.verify_enemy_turn_after(eng, line)
	return [policy.verify_mismatches.keys(), line]


## A relic of the turn's start made up for a check: one effect, or two on the one trigger.
func _turn_relic(effect: RelicData.RelicEffect, value: int,
		effect2: RelicData.RelicEffect = RelicData.RelicEffect.NONE, value2: int = 0) -> RelicData:
	var r := RelicData.new()
	r.relic_name = "Made-up turn relic"
	r.trigger = RelicData.RelicTrigger.ON_TURN_START
	r.effect = effect
	r.value = value
	r.effect2 = effect2
	r.value2 = value2
	return r


## An enemy whose one move plays the given effects in order.
func _effects_enemy(enemy_name: String, hp: int, effects: Array) -> EnemyData:
	var e := EnemyData.new()
	e.enemy_name = enemy_name
	e.max_health = hp
	var m := EnemyMove.new()
	m.move_name = "Move"
	m.intent_type = EnemyMove.IntentType.ATTACK
	for fx in effects:
		m.effects.append(fx)
	e.moves.append(m)
	return e


func _strike_effect(dmg: int) -> DamageEffect:
	var d := DamageEffect.new()
	d.value = dmg
	return d


## How the player's next turn opens, copy against engine, one small fight for each rule of the turn's
## start: energy, Momentum and Block reset, Poison, each relic effect and both slots of one relic in
## order, the Thurible either way, a title's Block, and the three powers with the tier as it stands
## when they begin. Each case is compared field by field and its value is pinned, so a copy and an
## engine that agree on the wrong thing still fail.
func _test_harness_foretells_the_opening() -> void:
	var policy := HarnessCombat.new()
	var saved_relics := RunManager.relics.duplicate()
	var saved_titles := RunManager.active_title_slots.duplicate()
	var saved_passion: int = RunManager.passion.current_value
	var saved_heal: int = RunManager.current_character.control_heal
	var saved_mode: int = RunManager.thurible_mode
	RunManager.relics.clear()
	RunManager.active_title_slots.assign([&"", &""])
	RunManager.passion.current_value = 0

	# Energy, Momentum and Block fall as the turn opens.
	RunManager.add_relic(RelicPool.get_relic_by_name("Momentum"))
	var jab := _neutral_attack("Jab", 1, 4)
	var wall := _block_card("Wall", 1, 7)
	var eng := _policy_fight([jab, wall], 80, [_one_move_enemy("Dummy", 100, 0)])
	eng.play_card(jab, eng.enemies[0].stats)
	eng.play_card(wall, eng.player_stats)
	var held: Array = [eng.energy, eng.player_stats.block, eng.snapshot()["momentum"]]
	var r := _foretell(policy, eng)
	_check("the opening: energy back to 3, Momentum and Block gone, as the engine has them (held %s, copy %d/%d/%d, engine %d/%d/%d)" % [
			str(held), r[1]["energy"], r[1]["pblock"], r[1]["momentum"], eng.energy, eng.player_stats.block,
			eng.snapshot()["momentum"]],
		r[0].is_empty() and held[0] == 1 and held[1] == 7 and held[2] > 0
		and r[1]["energy"] == 3 and r[1]["pblock"] == 0 and r[1]["momentum"] == 0
		and eng.energy == 3 and eng.player_stats.block == 0 and eng.snapshot()["momentum"] == 0)
	eng.free()
	RunManager.relics.clear()

	# Poison ticks as the turn opens, before the relics, and is counted down.
	eng = _policy_fight([], 80, [_one_move_enemy("Dummy", 100, 0)])
	eng.player_stats.apply_status(StatusEffects.POISON, 3)
	r = _foretell(policy, eng)
	_check("the opening: Poison 3 takes 3 HP and leaves 2 (copy %d HP, %d Poison; engine %d, %d)" % [
			r[1]["php"], r[1]["ppoison"], eng.player_stats.current_hp,
			eng.player_stats.get_status_stacks(StatusEffects.POISON)],
		r[0].is_empty() and eng.player_stats.current_hp == 77
		and eng.player_stats.get_status_stacks(StatusEffects.POISON) == 2)
	eng.free()

	# Each effect a relic of the turn's start can have, on a keeper who is hurt, with two enemies.
	RunManager.current_character.control_heal = 2
	for case in [
		["Chained Folio gives 5 Block", RelicPool.get_relic_by_name("Chained Folio"), "pblock", 5],
		["Gilt Spurs gives 1 Strength", RelicPool.get_relic_by_name("Gilt Spurs"), "pstr", 1],
		["a relic of Poise gives 2 Poise", _turn_relic(RelicData.RelicEffect.GAIN_DEXTERITY, 2), "pdex", 2],
		["Wellspring of Resolve gives 2 Passion", RelicPool.get_relic_by_name("Wellspring of Resolve"), "passion", 12],
		["Leaden Vow takes 2 Passion", RelicPool.get_relic_by_name("Leaden Vow"), "passion", 8],
		["a mend gives back 2 HP", RelicPool.get_relic_by_name("A Bare Scabbard"), "php", 52],
		["a relic that makes every enemy Vulnerable (1 on each)", _turn_relic(RelicData.RelicEffect.APPLY_VULNERABLE_ALL, 1),
			"foe vuln", 2],
		["a relic that makes every enemy Weak (1 on each) mends the keeper for each (control heal 2)",
			_turn_relic(RelicData.RelicEffect.APPLY_WEAK_ALL, 1), "php", 54],
		["a draw is not predicted and changes nothing the copy holds", _turn_relic(RelicData.RelicEffect.DRAW_CARDS, 2),
			"php", 50],
	]:
		RunManager.relics.clear()
		RunManager.add_relic(case[1])
		var pair := _policy_fight([], 80, [_one_move_enemy("A", 100, 0), _one_move_enemy("B", 100, 0)])
		pair.player_stats.current_hp = 50
		pair.player_stats.statuses.clear()  # what the first turn's start gave, so the opening is the only one counted
		RunManager.passion.current_value = 10
		var out := _foretell(policy, pair)
		var line: Dictionary = out[1]
		var copy_value: int = (line["foes"][0]["vuln"] + line["foes"][1]["vuln"]) if case[2] == "foe vuln" else line[case[2]]
		var engine_value: int
		match case[2]:
			"pblock": engine_value = pair.player_stats.block
			"pstr": engine_value = pair.player_stats.get_status_stacks(StatusEffects.STRENGTH)
			"pdex": engine_value = pair.player_stats.get_status_stacks(StatusEffects.DEXTERITY)
			"passion": engine_value = RunManager.passion.current_value
			"php": engine_value = pair.player_stats.current_hp
			_: engine_value = pair.enemies[0].stats.get_status_stacks(StatusEffects.VULNERABLE) \
				+ pair.enemies[1].stats.get_status_stacks(StatusEffects.VULNERABLE)
		_check("the opening, %s (copy %d, engine %d)" % [case[0], copy_value, engine_value],
			out[0].is_empty() and copy_value == case[3] and engine_value == case[3])
		pair.free()
	RunManager.current_character.control_heal = saved_heal

	# One relic with two effects: its Block lands before the Poise that would have enlarged it.
	RunManager.relics.clear()
	RunManager.add_relic(_turn_relic(RelicData.RelicEffect.GAIN_BLOCK, 4, RelicData.RelicEffect.GAIN_DEXTERITY, 1))
	eng = _policy_fight([], 80, [_one_move_enemy("Dummy", 100, 0)])
	r = _foretell(policy, eng)
	_check("the opening: a relic's first slot is played before its second (4 Block, then 1 Poise; copy %d, engine %d)" % [
			r[1]["pblock"], eng.player_stats.block],
		r[0].is_empty() and eng.player_stats.block == 4 and r[1]["pdex"] == 1)
	eng.free()

	# The Thurible swings toward the pole chosen on the map, either way.
	RunManager.relics.clear()
	RunManager.add_relic(RelicPool.get_relic_by_name("The Thurible"))
	var swing: int = RunManager.get_relic("The Thurible").value
	for mode in [RunManager.ThuribleMode.BLAZING, RunManager.ThuribleMode.HOLLOW]:
		RunManager.thurible_mode = mode
		eng = _policy_fight([], 80, [_one_move_enemy("Dummy", 100, 0)])
		RunManager.passion.current_value = 5
		r = _foretell(policy, eng)
		var want: int = 5 + (swing if mode == RunManager.ThuribleMode.BLAZING else -swing)
		_check("the opening: the Thurible swings Passion %s by %d (copy %d, engine %d)" % [
				"up" if mode == RunManager.ThuribleMode.BLAZING else "down", swing, r[1]["passion"],
				RunManager.passion.current_value],
			r[0].is_empty() and r[1]["passion"] == want and RunManager.passion.current_value == want and swing > 0)
		eng.free()
	RunManager.thurible_mode = saved_mode
	RunManager.relics.clear()

	# A title's Block.
	RunManager.active_title_slots.assign([&"the_calculating", &""])
	var calc: int = RunManager.get_title_passive_total(TitleData.EffectType.BLOCK_ON_TURN_START)
	eng = _policy_fight([], 80, [_one_move_enemy("Dummy", 100, 0)])
	r = _foretell(policy, eng)
	_check("the opening: The Calculating gives %d Block (copy %d, engine %d)" % [
			calc, r[1]["pblock"], eng.player_stats.block],
		r[0].is_empty() and calc > 0 and eng.player_stats.block == calc and r[1]["pblock"] == calc)
	eng.free()
	RunManager.active_title_slots.assign([&"", &""])

	# The three powers: Detachment cools Passion and steels, Conviction pays at a pole, Grounded at Hollow.
	for case in [
		["Detachment at +30 drifts 8 toward the middle and adds 2 Strength", [[Powers.DETACHMENT, 2]], 30, 22, 2, 3, 0],
		["Detachment never crosses the middle (+5 goes to 0)", [[Powers.DETACHMENT, 1]], 5, 0, 1, 3, 0],
		["Conviction at Blazing gives 2 more energy", [[Powers.CONVICTION, 2]], 55, 55, 0, 5, 0],
		["Conviction short of a pole gives none", [[Powers.CONVICTION, 2]], 30, 30, 0, 3, 0],
		["Grounded at Hollow gives 5 Block a stack", [[Powers.GROUNDED, 2]], -55, -55, 0, 3, 10],
		["Grounded short of Hollow gives none", [[Powers.GROUNDED, 2]], -30, -30, 0, 3, 0],
		["Detachment and Conviction from Blazing: the tier is read before the drift, so Conviction still pays",
			[[Powers.DETACHMENT, 1], [Powers.CONVICTION, 1]], 55, 47, 1, 4, 0],
	]:
		RunManager.passion.current_value = case[2]
		eng = _policy_fight([], 80, [_one_move_enemy("Dummy", 100, 0)])
		for p in case[1]:
			eng.player_stats.add_power(p[0], p[1])
		r = _foretell(policy, eng)
		var got := [RunManager.passion.current_value, eng.player_stats.get_status_stacks(StatusEffects.STRENGTH),
			eng.energy, eng.player_stats.block]
		_check("the opening, %s (copy %s, engine %s)" % [case[0],
				str([r[1]["passion"], r[1]["pstr"], r[1]["energy"], r[1]["pblock"]]), str(got)],
			r[0].is_empty() and got == [case[3], case[4], case[5], case[6]]
			and [r[1]["passion"], r[1]["pstr"], r[1]["energy"], r[1]["pblock"]] == got)
		eng.free()

	RunManager.passion.current_value = saved_passion
	RunManager.relics.assign(saved_relics)
	RunManager.active_title_slots.assign(saved_titles)


## What an enemy's move does to the keeper beyond a hit, foretold against the engine: a Passion change,
## the pull toward the middle with the enemy's Zealotry growing it, and a strip of Block. And what the
## price of a plan never takes: the same turn on the copy without the foretelling leaves Passion where it
## was and the Block standing, so no plan is priced with them.
func _test_harness_foretells_the_enemy_moves() -> void:
	var policy := HarnessCombat.new()
	var saved_relics := RunManager.relics.duplicate()
	var saved_titles := RunManager.active_title_slots.duplicate()
	var saved_passion: int = RunManager.passion.current_value
	RunManager.relics.clear()
	RunManager.active_title_slots.assign([&"", &""])

	var pushes := PassionEffect.new()
	pushes.value = -5
	RunManager.passion.current_value = 20
	var eng := _policy_fight([], 80, [_effects_enemy("Pusher", 100, [pushes])])
	var priced := policy._line_copy(eng)
	policy._sim_enemy_turn(eng, policy._context(eng, false, 0), priced)
	var r := _foretell(policy, eng)
	_check("an enemy's Passion move: foretold 20 -> 15 as the engine has it (copy %d, engine %d); the price of a plan leaves it at %d" % [
			r[1]["passion"], RunManager.passion.current_value, priced["passion"]],
		r[0].is_empty() and r[1]["passion"] == 15 and RunManager.passion.current_value == 15 and priced["passion"] == 20)
	eng.free()

	# The pull toward the middle: Zealotry 2 grows it by 24%, so 40 keeps (1 - 0.248) of itself, 30.
	var zeal := StatusApplyEffect.new()
	zeal.status_effect = StatusEffects.ZEALOTRY
	zeal.value = 2
	zeal.apply_to_source = true
	var pull := PassionCenterEffect.new()
	pull.strength = 0.2
	RunManager.passion.current_value = 40
	eng = _policy_fight([], 80, [_effects_enemy("Preacher", 100, [zeal, pull])])
	priced = policy._line_copy(eng)
	policy._sim_enemy_turn(eng, policy._context(eng, false, 0), priced)
	r = _foretell(policy, eng)
	var first_turn: int = RunManager.passion.current_value
	_check("an enemy's pull with Zealotry: 40 -> 30 as the engine has it (copy %d, engine %d, Zealotry %d); the price of a plan leaves it at %d" % [
			r[1]["passion"], first_turn, r[1]["foes"][0]["zeal"], priced["passion"]],
		r[0].is_empty() and first_turn == 30 and r[1]["passion"] == 30 and r[1]["foes"][0]["zeal"] == 2
		and priced["passion"] == 40)
	r = _foretell(policy, eng)
	_check("the pull's second turn, Zealotry 4, takes it further than the first (copy %d, engine %d, Zealotry %d)" % [
			r[1]["passion"], RunManager.passion.current_value, r[1]["foes"][0]["zeal"]],
		r[0].is_empty() and RunManager.passion.current_value == r[1]["passion"] and r[1]["foes"][0]["zeal"] == 4
		and r[1]["passion"] < first_turn)
	eng.free()

	# The cap on the pull: Zealotry 20 would take 0.3 to 1.02, and the pull never passes 0.85, so 40 keeps 6.
	var heavy_pull := PassionCenterEffect.new()
	heavy_pull.strength = 0.3
	var zealot := _effects_enemy("Zealot", 100, [heavy_pull])
	zealot.starting_statuses.append([StatusEffects.ZEALOTRY, 20])
	RunManager.passion.current_value = 40
	eng = _policy_fight([], 80, [zealot])
	r = _foretell(policy, eng)
	_check("an enemy's pull is capped at 0.85: 40 -> 6 as the engine has it (copy %d, engine %d)" % [
			r[1]["passion"], RunManager.passion.current_value],
		r[0].is_empty() and RunManager.passion.current_value == 6 and r[1]["passion"] == 6)
	eng.free()
	RunManager.passion.current_value = saved_passion
	RunManager.relics.assign(saved_relics)
	RunManager.active_title_slots.assign(saved_titles)


## The first Block of a fight and a strip, against a made-up enemy whose move strips and then strikes
## for 5: The Oath-Ring keeps all of it, Guest of the Hall at home half and abroad a quarter, neither
## nothing, and none of it once the Block has fallen. Copy against engine, and the HP each leaves.
func _test_strip_keeps_the_first_block() -> void:
	var policy := HarnessCombat.new()
	var saved_relics := RunManager.relics.duplicate()
	var saved_titles := RunManager.active_title_slots.duplicate()
	var saved_realm: StringName = RunManager.current_realm_id
	RunManager.relics.clear()
	RunManager.active_title_slots.assign([&"", &""])
	var wall := _block_card("Wall", 1, 10)
	for case in [
		["The Oath-Ring keeps all 10 of the first Block, so the blow of 5 is soaked", "ring", &"camelot", 80],
		["Guest of the Hall at home keeps half, 5, so the blow is soaked", "guest", &"yggdrasil", 80],
		["Guest of the Hall abroad keeps a quarter, 2, so 3 of the blow lands", "guest", &"camelot", 77],
		["with neither the strip takes all 10 and the blow lands whole", "none", &"camelot", 75],
	]:
		RunManager.relics.clear()
		RunManager.active_title_slots.assign([&"", &""])
		RunManager.current_realm_id = case[2]
		if case[1] == "ring":
			RunManager.add_relic(RelicPool.get_relic_by_name("The Oath-Ring"))
		elif case[1] == "guest":
			RunManager.active_title_slots.assign([&"guest_of_the_hall", &""])
		var stripper := _effects_enemy("Stripper", 100, [StripBlockEffect.new(), _strike_effect(5)])
		var eng := _policy_fight([wall.duplicate_card()], 80, [stripper])
		eng.play_card(eng.piles.hand[0], eng.player_stats)
		var r := _foretell(policy, eng)
		_check("a strip then a blow: %s (copy %d HP, engine %d)" % [case[0], r[1]["php"], eng.player_stats.current_hp],
			r[0].is_empty() and eng.player_stats.current_hp == case[3] and r[1]["php"] == case[3])
		eng.free()

	# The Block that falls is not the first again: a ring keeps the first Block through one strip, and the
	# Block gained after the turn's reset is stripped whole.
	RunManager.relics.clear()
	RunManager.current_realm_id = &"camelot"
	RunManager.add_relic(RelicPool.get_relic_by_name("The Oath-Ring"))
	var second := _block_card("Wall", 1, 10)
	var stripper2 := _effects_enemy("Stripper", 100, [StripBlockEffect.new(), _strike_effect(5)])
	var eng2 := _policy_fight([wall.duplicate_card(), second], 80, [stripper2])
	eng2.play_card(eng2.piles.hand[0], eng2.player_stats)
	var r1 := _foretell(policy, eng2)
	var after_first: int = eng2.player_stats.current_hp
	var kept_after_fall: int = eng2.first_block_standing()
	eng2.play_card(eng2.piles.hand[0] if eng2.piles.hand.size() > 0 else second, eng2.player_stats)
	var r2 := _foretell(policy, eng2)
	_check("after the first Block has fallen the ring keeps nothing: HP %d then %d, the first Block standing after the fall is %d (copy %d, engine %d)" % [
			after_first, eng2.player_stats.current_hp, kept_after_fall, r2[1]["php"], eng2.player_stats.current_hp],
		r1[0].is_empty() and r2[0].is_empty() and after_first == 80 and kept_after_fall == 0
		and eng2.player_stats.current_hp == 75 and r2[1]["php"] == 75)
	eng2.free()
	RunManager.current_realm_id = saved_realm
	RunManager.relics.assign(saved_relics)
	RunManager.active_title_slots.assign(saved_titles)


## What the foretelling leaves out of a plan's price. With the prediction taken before a turn, the plan
## for one fixed hand and what each plan costs are what they were without it, and a copy of the turn that
## is not foretold has no pull on Passion, no strip, no next turn.
func _test_foretelling_does_not_move_the_plan() -> void:
	var saved_relics := RunManager.relics.duplicate()
	var saved_titles := RunManager.active_title_slots.duplicate()
	var saved_passion: int = RunManager.passion.current_value
	RunManager.relics.clear()
	RunManager.active_title_slots.assign([&"", &""])
	RunManager.passion.current_value = 0
	RunManager.add_relic(RelicPool.get_relic_by_name("Wellspring of Resolve"))
	var pulls := PassionCenterEffect.new()
	pulls.strength = 0.3
	var hand: Array = [_neutral_attack("Jab", 1, 6), _neutral_attack("Cut", 1, 9), _block_card("Wall", 1, 7)]
	var eng := _policy_fight(hand, 80, [_effects_enemy("Preacher", 100, [pulls, _strike_effect(8)])])
	var costs := []
	var plans := []
	for foretold_first in [false, true]:
		var policy := HarnessCombat.new()
		if foretold_first:
			policy.verify_enemy_turn_before(eng, true, 50)
		var ctx := policy._context(eng, true, 50)
		var plan: Array = policy._plan_turn(eng, ctx, eng.piles.hand.duplicate())
		var names: PackedStringArray = []
		for c in plan:
			names.append(c.card_name)
		plans.append(",".join(names))
		var best := {"nodes": 0, "any": [], "any_cost": INF, "any_won": false,
			"pole": [], "pole_cost": INF, "pole_progress": -1}
		policy._weigh(eng, ctx, policy._line_copy(eng), plan, best)
		costs.append(best["any_cost"])
	_check("the plan for one hand and its price are the same with the next turn foretold first (%s at %s, then %s at %s)" % [
			plans[0], str(costs[0]), plans[1], str(costs[1])],
		plans[0] == plans[1] and plans[0] != "" and costs[0] == costs[1])
	eng.free()
	RunManager.passion.current_value = saved_passion
	RunManager.relics.assign(saved_relics)
	RunManager.active_title_slots.assign(saved_titles)


## The registry set of --verify is built from the registries, with no fight played: from what the plan
## holds, every card, relic, title, held item, companion and enemy the registries hold is in at least one
## fight; each card of the deck index but the starting deck's is in a plain deck and an upgraded one;
## every encounter comes round at least as often as asked; and Excalibur and the Thurible are each met
## on both sides of their choice.
func _test_registry_set_is_built_from_the_registries() -> void:
	var character := CharacterPool.build_emo_hybrid()
	var plan := CombatHarness.registry_plan(character)
	var loadouts: Array = plan["loadouts"]
	var encounters: Array = plan["encounters"]
	var seen := {}
	var excalibur_modes := {}
	var thurible_modes := {}
	var rounds := {}
	var poles := {}
	var decks := {"plain": {}, "upgraded": {}}
	var starter := CharacterPool.emo_starting_deck()
	for lo in loadouts:
		for c in starter:
			seen["card:" + c.card_name] = true
		for n in lo["cards"]:
			seen["card:" + n] = true
			decks["upgraded" if lo["upgraded"] else "plain"][n] = decks["upgraded" if lo["upgraded"] else "plain"].get(n, 0) + 1
		for n in lo["relics"]:
			seen["relic:" + n] = true
			if n == "Excalibur":
				excalibur_modes[lo["excalibur"]] = true
				if lo["excalibur"] == RunManager.ExcaliburMode.SWORD:
					seen["card:" + CardPool.build_excalibur_card().card_name] = true
			if n == "The Thurible":
				thurible_modes[lo["thurible"]] = true
		for id in lo["titles"]:
			seen["title:" + String(id)] = true
		for id in lo["items"]:
			seen["item:" + String(id)] = true
		if lo["pet"] != &"":
			seen["pet:" + String(lo["pet"])] = true
			for c in PetPool.build_cards(lo["pet"]):
				seen["played:" + c.card_name] = true  # a companion's card arrives every turn
		for fight in lo["fights"]:
			rounds[fight["slot"]] = rounds.get(fight["slot"], 0) + 1
			poles[[fight["commit"], fight["target"]]] = true
			for en in CombatHarness.registry_group(encounters[fight["slot"]]):
				seen["enemy:" + en.enemy_name] = true
	var found := CombatHarness.holes(seen, CombatHarness.registry_kinds(character))
	var missing := 0
	for label in found:
		missing += found[label].size()
	_check("the registry set's loadouts reach every card, relic, title, item, companion and enemy the registries hold (%d loadouts; missing %s)" % [
		loadouts.size(), str(found)], missing == 0 and loadouts.size() > 10)
	var index := CardPool.build_card_index(character)
	var starter_names := {}
	for c in starter:
		starter_names[c.card_name] = true
	var once_each := true
	var wanted := 0
	for n in index:
		if starter_names.has(n):
			continue
		wanted += 1
		once_each = once_each and decks["plain"].get(n, 0) == 1 and decks["upgraded"].get(n, 0) == 1
	_check("each of the %d cards of the deck index beside the starting deck's is in one plain deck and one upgraded deck" % wanted,
		once_each and decks["plain"].size() == wanted and decks["upgraded"].size() == wanted)
	var least := 1000000
	for i in encounters.size():
		least = mini(least, rounds.get(i, 0))
	_check("the %d encounters (every key of the tables and every event fight) each come round at least %d times (fewest %d)" % [
		encounters.size(), CombatHarness.REGISTRY_ENCOUNTER_TURNS, least],
		least >= CombatHarness.REGISTRY_ENCOUNTER_TURNS and encounters.size() >= 29)
	_check("Excalibur is met in both its modes and the Thurible on both its sides (%d, %d)" % [excalibur_modes.size(),
		thurible_modes.size()], excalibur_modes.size() == 2 and thurible_modes.size() == 2)
	_check("the player commits to Blazing, to Hollow and to neither (%s)" % str(poles.keys()),
		poles.has([true, 50]) and poles.has([true, -50]) and poles.has([false, 0]))
	var sets: Array = CombatHarness.VERIFY_SETS
	_check("the sets --verify plays are %s, the registry set last" % str(sets),
		sets == ["fixed", "sampled", "registry"])


## A name the registries hold that no fight met fails the run, and the check plays no fight: the holes
## function is handed a made-up registry and what a made-up run saw. A card met only by a compared play
## is met, a name nothing saw is not, a card held and never played counts against a run, and a card that
## cannot be played does not.
func _test_a_name_no_fight_met_fails() -> void:
	var kinds := [["cards", "card:", ["Alpha", "Beta"]], ["relics", "relic:", ["Gamma"]],
		["enemies", "enemy:", ["Delta"]]]
	var seen := {"card:Alpha": true, "played:Beta": true, "relic:Gamma": true}
	var found := CombatHarness.holes(seen, kinds)
	var fails := CombatHarness.hole_failures(found, [])
	_check("a registry with a name no fight met is a failure naming it (%s)" % str(fails),
		found["enemies"] == ["Delta"] and found["cards"].is_empty() and found["relics"].is_empty()
		and fails.size() == 1 and fails[0].contains("Delta") and fails[0].contains("enemies"))
	seen["enemy:Delta"] = true
	_check("once a fight has met every name nothing fails",
		CombatHarness.hole_failures(CombatHarness.holes(seen, kinds), []).is_empty())
	var character := CharacterPool.build_emo_hybrid()
	var held := {"card:Strike": true, "card:Clinging Grief": true, "card:Defend": true, "played:Defend": true}
	var never := CombatHarness.unplayed(held, character)
	_check("a card held and never played is a failure, one played is not, and a curse that cannot be played is not (%s)" % str(never),
		never == ["Strike"] and CombatHarness.hole_failures({}, never).size() == 1
		and CombatHarness.hole_failures({}, []).is_empty())


## The fights --verify samples are the run harness's own walk, driven by a tool: one seed, player and
## pledge walk the same run twice, with the same fights met and the same cards and enemy turns
## compared; checking changes nothing about the run; and the three players walk three different runs.
func _test_sampled_walk_repeats() -> void:
	var first := _sampled_walk(1004, "court", "physical", true)
	var again := _sampled_walk(1004, "court", "physical", true)
	_check("a sampled run on one seed meets the same fights and compares the same cards and turns twice (%s)" % str(first["compared"]),
		first == again and first["compared"][0] > 3 and first["compared"][1] > 20)
	var unchecked := _sampled_walk(1004, "court", "physical", false)
	_check("checking a run's fights changes nothing about the run (%s)" % str(first["end"]), first["end"] == unchecked["end"])
	var water := _sampled_walk(1004, "court", "water", true)
	var rand := _sampled_walk(1004, "court", "random", true)
	_check("the three players walk three different runs from one seed",
		first["end"] != water["end"] and first["end"] != rand["end"] and water["end"] != rand["end"])


## An enemy turn that ends the fight is compared by its outcome: a copy that has the player standing
## when the engine has them down, or an enemy standing when the engine has it down, is a mismatch, and
## one that agrees is not. An upgraded card counts as met under the name of the card it upgrades.
func _test_verify_reads_the_end() -> void:
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 5158)
	var deck: Array[CardData] = CharacterPool.emo_starting_deck()
	deck[0].upgrade_card()
	var eng := CombatEngine.new()
	eng.instant = true
	add_child(eng)
	var foes: Array[EnemyData] = [EnemyPool.corrupted_knight()]
	eng.start_combat(deck, 80, 80, foes)
	var planner := HarnessCombat.new()
	planner._verify_note_fight(eng)
	_check("an upgraded card a fight held is met under its own card's name",
		deck[0].card_name.ends_with("+") and planner.verify_seen.has("card:" + deck[0].card_name.trim_suffix("+"))
		and not planner.verify_seen.has("card:" + deck[0].card_name))
	var standing := planner._line_copy(eng)
	var fallen := planner._copy_line(standing)
	fallen["php"] = 0
	var won := planner._copy_line(standing)
	for f in won["foes"]:
		f["dead"] = true
	var phase_before := eng.phase
	var found: Array[int] = []
	for case in [[fallen, CombatEngine.Phase.BATTLE_LOST], [won, CombatEngine.Phase.BATTLE_WON],
			[standing, CombatEngine.Phase.BATTLE_LOST], [won, CombatEngine.Phase.BATTLE_LOST],
			[standing, CombatEngine.Phase.BATTLE_WON]]:
		planner.verify_mismatches = {}
		eng.phase = case[1]
		planner.verify_enemy_turn_after(eng, case[0])
		found.append(planner.verify_mismatches.size())
	eng.phase = phase_before
	_check("an enemy turn that ends the fight is compared by who it left standing (%s)" % str(found),
		found == [0, 0, 1, 1, 1] and planner.verify_enemy_turns == 5)
	eng.free()


## The figures the README and the architecture notes state are read and compared by tools/doc_facts.gd.
## Made-up sentences: a figure as digits, with commas, as a word and as a fraction word, each kind of
## comparison on either side of its edge, a sentence nothing matches, and one truth stated twice.
func _test_doc_facts_reading() -> void:
	var read := [DocFacts.parse_value("1,300"), DocFacts.parse_value("three"), DocFacts.parse_value("Eleven"),
		DocFacts.parse_value("none"), DocFacts.parse_value("quarter"), DocFacts.parse_value("1,000,000"),
		DocFacts.parse_value("eleventy")]
	_check("a figure is read as digits, with commas, as a word, as a fraction word, and not otherwise",
		read.slice(0, 6) == [1300.0, 3.0, 11.0, 0.0, 0.25, 1000000.0] and is_nan(read[6]))
	var sentence := "It has more than 40 relics, about 60 cards, 20 enemies and more than a quarter of the code."
	var forms := [DocFacts.form_before(sentence, sentence.find("40")), DocFacts.form_before(sentence, sentence.find("60")),
		DocFacts.form_before(sentence, sentence.find("20")), DocFacts.form_before(sentence, sentence.find("quarter"))]
	_check("the words before a figure give how it is stated (%s)" % str(forms),
		forms == ["more_than", "about", "exact", "more_than"])
	_check("'more than' holds while the truth is above it and not at it",
		DocFacts.compare("more_than", 1300, 1301) and not DocFacts.compare("more_than", 1300, 1300)
		and not DocFacts.compare("more_than", 1300, 1299) and DocFacts.compare("more_than", 0.25, 0.289)
		and not DocFacts.compare("more_than", 0.25, 0.25))
	_check("'about' holds within a tenth of the truth, either way",
		DocFacts.compare("about", 60, 66) and not DocFacts.compare("about", 60, 67)
		and DocFacts.compare("about", 60, 55) and not DocFacts.compare("about", 60, 54))
	_check("anything else holds exactly", DocFacts.compare("exact", 12, 12) and not DocFacts.compare("exact", 12, 13))
	var rows := [
		DocFacts.make_row("apples", "made.md", "(\\w+) apples", "apples", DocFacts.LINTER),
		DocFacts.make_row("pears", "made.md", "more than ([\\d,]+) pears", "pears", DocFacts.LINTER),
		DocFacts.make_row("plums", "made.md", "about ([\\d,]+) plums", "plums", DocFacts.LINTER),
		DocFacts.make_row("fruit", "made.md", "fruit: ([^.]+)\\.", "fruit", DocFacts.LINTER, "names"),
		DocFacts.make_row("melons", "made.md", "(?:about )?[\\d,]+ grapes and ([\\d,]+) melons", "melons", DocFacts.LINTER),
	]
	var text := "We hold three apples, more than 1,300 pears and about 60 plums. The fruit: a, b and c. Also about 60 grapes and 20 melons."
	var truths := {"apples": 3, "pears": 1301, "plums": 64, "fruit": ["a", "b", "c"], "melons": 21}
	var base := DocFacts.check_rows(rows, {"docs": {"made.md": text}, "truths": truths}, DocFacts.LINTER)
	_check("sentences that agree with their truths leave nothing (%s)" % str(base), base.is_empty())
	var cases: Array = [
		["a figure in words that is wrong", {"apples": 4}, text],
		["a figure with commas that the truth fell under", {"pears": 1300}, text],
		["an 'about' figure outside a tenth", {"plums": 67}, text],
		["a list of names in another order", {"fruit": ["a", "c", "b"]}, text],
		["a second figure that an 'about' at the start of its sentence covers, outside a tenth", {"melons": 25}, text],
		["a sentence that was reworded so nothing matches", {}, text.replace("pears", "fruits of that kind")],
	]
	for c in cases:
		var t := truths.duplicate()
		t.merge(c[1], true)
		var found := DocFacts.check_rows(rows, {"docs": {"made.md": c[2]}, "truths": t}, DocFacts.LINTER)
		_check("the check finds %s" % c[0], found.size() == 1)
	var twice := rows.duplicate()
	twice.append(DocFacts.make_row("apples again", "other.md", "(\\w+) apples", "apples", DocFacts.LINTER))
	var both := DocFacts.check_rows(twice, {"docs": {"made.md": text, "other.md": "We hold 4 apples"},
		"truths": truths}, DocFacts.LINTER)
	var said := ""
	for f in both:
		said += f
	_check("one truth stated in two places must read the same in both",
		said.contains("stated in more than one place") and said.contains("made.md says 3") and said.contains("other.md says 4"))
	var not_mine := DocFacts.check_rows(rows, {"docs": {"made.md": text}, "truths": {}}, DocFacts.ROSTER)
	_check("a check run for one tool leaves the other tools' rows alone", not_mine.is_empty())


## Headings, anchors, links and the folder's own listing, on a made-up document and a made-up folder.
func _test_doc_facts_links() -> void:
	var fence := "`".repeat(3)
	var doc := "# Title\n\n## Run it\n\nSee [x](#run-it), [y](a/b.md#second), ![i](pics/one.png) and [w](https://x.org/a#b).\n\n" \
		+ fence + "\n# not a heading\n[z](nowhere.md)\n" + fence + "\n\n## Run it\n\n### The planner, and `its` model?\n"
	var found := DocFacts.anchors(doc)
	_check("a document's anchors follow GitHub's rule, a repeated heading gets a number, code is no heading (%s)" % str(found),
		found == ["title", "run-it", "run-it-1", "the-planner-and-its-model"])
	var made := DocFacts.links("docs/x.md", doc)
	_check("a link is resolved from its own document's folder, a web address and fenced code are left out (%s)" % str(made),
		made == [["", "run-it", "#run-it"], ["docs/a/b.md", "second", "a/b.md#second"],
			["docs/pics/one.png", "", "pics/one.png"]])
	var up := DocFacts.links("docs/x.md", "[r](../README.md)")
	_check("a link up a folder is settled", up == [["README.md", "", "../README.md"]])
	var listing := {
		"": {"files": ["README.md"], "dirs": ["docs"]},
		"docs": {"files": ["x.md"], "dirs": ["pics"]},
		"docs/pics": {"files": ["one.png"], "dirs": []},
	}
	_check("a path exists only under its own letters, in every part of it",
		DocFacts.exists_exactly(listing, "docs/pics/one.png") and DocFacts.exists_exactly(listing, "docs/pics")
		and not DocFacts.exists_exactly(listing, "docs/pics/One.png") and not DocFacts.exists_exactly(listing, "docs/Pics/one.png")
		and not DocFacts.exists_exactly(listing, "Docs/pics/one.png") and not DocFacts.exists_exactly(listing, "docs/missing.md")
		and not DocFacts.exists_exactly(listing, "docs/x.md/more"))
	var world := {"docs": {"README.md": "[a](docs/x.md) [b](docs/X.md) [c](#nothing) ![d](docs/pics/one.png) [f](docs/gone.md)\n# Real\n[e](#real)",
		"docs/ARCHITECTURE.md": ""}, "listing": listing}
	var wrong := DocFacts.check_links(world)
	var said := " ".join(wrong)
	_check("a missing file, a file in the wrong case and an anchor with no heading are three findings (%d)" % wrong.size(),
		wrong.size() == 3 and said.contains("docs/X.md") and said.contains("docs/gone.md") and said.contains("#nothing"))


## What the harness holds the documents to: counts that agree with the sentences leave nothing, and a
## count that does not is a finding, with no fight run. The counts are the documents' own figures,
## read off their sentences, so a rewording of a figure does not need this check changed.
func _test_harness_holds_its_figures() -> void:
	var docs := DocFacts.read_docs()
	var agree := {}
	for row in DocFacts.rows():
		if row["owner"] != DocFacts.HARNESS:
			continue
		for hit in DocFacts.find_all(row, docs.get(row["doc"], "")):
			agree[row["truth"]] = DocFacts.parse_value(hit["raw"])
	_check("the harness reads a figure for each count it holds the documents to (%s)" % str(agree.keys()),
		agree.size() == 6)
	_check("counts that agree with the documents leave no finding",
		CombatHarness.document_findings(agree, docs).is_empty())
	var missed := 0
	for key in agree:
		var off := agree.duplicate()
		off[key] = float(agree[key]) * 2.0 + 1.0
		if not CombatHarness.document_findings(off, docs).is_empty():
			missed += 1
	_check("a count that disagrees is a finding, for each of the six (%d)" % missed, missed == 6)


## The last check of the suite: how many checks passed, held to the figure the README and the
## architecture notes state for it. It runs after every other check and counts itself (the PASS line it
## is about to print is one of the passes), and is not compared once any check has failed, since a run
## that did not pass everything is not the suite the documents describe.
func _test_documents_state_the_checks() -> void:
	if _fails > 0:
		print("  (the documents' count of checks is not compared: a check failed, so this is not the whole suite)")
		return
	var found := DocFacts.check({"docs": DocFacts.read_docs(), "truths": {"checks": _passes + 1}}, DocFacts.ROSTER)
	for f in found:
		print("    " + f)
	_check("the documents' count of checks holds: %d pass, counting this one" % (_passes + 1), found.is_empty())


## One run of the sampled walk: what its planner compared and where the run stood at its end.
func _sampled_walk(seed_val: int, pledge: String, player: String, verify: bool) -> Dictionary:
	var planner := HarnessCombat.new()
	planner.verify_on = verify
	var walker = load("res://tools/run_harness.gd").new()
	walker.drive_with(planner)
	add_child(walker)
	walker.walk_sampled(seed_val, pledge, player)
	var deck: Array[String] = []
	for c in RunManager.current_deck:
		deck.append(c.card_name)
	var out := {"compared": [planner.verify_fights, planner.verify_cards, planner.verify_enemy_turns,
			planner.verify_mismatches.size()],
		"end": [RunManager.current_hp, RunManager.gold, deck]}
	walker.free()
	return out


## The planner reads the engine through its public functions and fields. A scan of tools/harness_combat:
## no line names a private variable or function of the engine behind a dot.
func _test_planner_reads_no_private_field() -> void:
	var engine_src := FileAccess.get_file_as_string("res://scripts/core/combat_engine.gd")
	var planner_src := FileAccess.get_file_as_string("res://tools/harness_combat.gd")
	var decl := RegEx.new()
	decl.compile("(?m)^(?:var|func|const|static var)\\s+(_[A-Za-z0-9_]+)")
	var private_names := {}
	for m in decl.search_all(engine_src):
		private_names[m.get_string(1)] = true
	var found: Array[String] = []
	var n := 0
	for raw in planner_src.split("\n"):
		n += 1
		var code: String = raw.split("#")[0]
		for name in private_names:
			if code.contains("." + name):
				found.append("line %d: .%s" % [n, name])
	_check("the engine declares private names to look for (%d)" % private_names.size(), private_names.size() > 20)
	_check("tools/harness_combat reads no private field or function of the engine %s" % str(found), found.is_empty())


## The harness player's choices on hands with a known best play under the one currency (HP
## lost over the fight): energy spent on the most damage, block against a light hitter and
## attack against a heavy one, the enemy whose death saves most hit first, a kill credited with
## the blow it prevents, lash weighed at the fight's own rate, Strength bought for a long fight
## and not for a short one, no plan that dies when one survives, the Passion pole, overkill,
## and Sight using the move it shows.
func _test_harness_policy_decides() -> void:
	var policy := HarnessCombat.new()
	var saved_relics := RunManager.relics.duplicate()
	var saved_titles := RunManager.active_title_slots.duplicate()
	var saved_passion: int = RunManager.passion.current_value
	RunManager.relics.clear()
	RunManager.active_title_slots.assign([&"", &""])
	RunManager.passion.current_value = 0

	var big := _neutral_attack("Big", 2, 14)
	var nines: Array = [_neutral_attack("Nine A", 1, 9), _neutral_attack("Nine B", 1, 9),
		_neutral_attack("Nine C", 1, 9)]
	var eng := _policy_fight([big] + nines, 80, [_one_move_enemy("Dummy", 100, 5)])
	var plan: Array = policy._plan_turn(eng, policy._context(eng, false, 0), eng.piles.hand.duplicate())
	_check("3 energy buys three 1-cost 9s (27), not the 2-cost 14 and a 9 (23)",
		plan.size() == 3 and not plan.has(big))
	eng.free()

	for case in [["a heavy hitter (20 a turn): the 6 shortens the fight by more than 8 block saves", 20, "Strike"],
			["a light hitter (5 a turn): 8 block saves more than the 6 shortens the fight", 5, "Guard"]]:
		var duel := _policy_fight([_block_card("Guard", 1, 8), _neutral_attack("Strike", 1, 6)], 80,
			[_one_move_enemy("Hitter", 100, case[1])])
		duel.energy = 1
		var pick := policy.choose_card(duel, false, 0)
		_check("against %s" % case[0], pick != null and pick.card_name == case[2])
		duel.free()

	var two := _policy_fight([_neutral_attack("Strike", 1, 6)], 80,
		[_one_move_enemy("Pest", 10, 4), _one_move_enemy("Brute", 30, 20)])
	_check("the Brute (20 a turn, 30 HP) is hit before the Pest (4 a turn, 10 HP): most damage per HP first",
		policy._focus_index(policy._line_copy(two)) == 1)
	two.free()

	var finish := _policy_fight([_block_card("Guard", 1, 8), _neutral_attack("Strike", 1, 6)], 80,
		[_one_move_enemy("Wounded", 6, 15)])
	finish.energy = 1
	var kill := policy.choose_card(finish, false, 0)
	_check("finishing a 6-HP enemy about to hit 15 beats blocking 8 of it", kill != null and kill.card_name == "Strike")
	finish.free()

	for case in [["a target hitting 2 a turn: 12 damage saves under 1 HP, the lash costs 9", 2, false],
			["a target hitting 40 a turn: 12 damage saves about 13 HP, more than the 9 lash", 40, true]]:
		var triple := _neutral_attack("Triple", 1, 4)
		triple.effects[0].hits = 3
		var raged := _policy_fight([triple], 80, [_one_move_enemy("Enraged", 100, case[1])])
		raged.enemies[0].stats.apply_status(StatusEffects.ENRAGED, 3)
		raged.energy = 1
		var p := policy.choose_card(raged, false, 0)
		_check("Enraged 3, %s" % case[0], (p != null) == case[2])
		raged.free()

	for case in [["a long fight (200 HP)", 200, "Whet"], ["a 6-HP enemy", 6, "Strike"]]:
		var deck: Array = [_self_buff("Whet", StatusEffects.STRENGTH, 2)]
		for i in 4:
			deck.append(_neutral_attack("Strike", 1, 6))
		var invest := _policy_fight(deck, 80, [_one_move_enemy("Wall", case[1], 10)])
		invest.energy = 1
		var p := policy.choose_card(invest, false, 0)
		_check("+2 Strength or a 6 against %s: %s" % [case[0], case[2]], p != null and p.card_name == case[2])
		invest.free()

	var brink := _policy_fight([_block_card("Guard", 1, 8), _neutral_attack("Strike", 1, 6)], 25,
		[_one_move_enemy("Killer", 100, 30)])
	brink.energy = 1
	var save := policy.choose_card(brink, false, 0)
	_check("at 25 HP facing 30, the block that survives is played over the attack that dies",
		save != null and save.card_name == "Guard")
	brink.free()

	var tide := _neutral_attack("Tide", 1, 6)
	var push := PassionEffect.new()
	push.value = 4
	tide.effects.append(push)
	var pole := _policy_fight([_neutral_attack("Strike", 1, 7), tide], 80, [_one_move_enemy("Dummy", 100, 5)])
	pole.energy = 1
	var free_pick := policy.choose_card(pole, false, 0)
	var committed := policy.choose_card(pole, true, 50)
	_check("uncommitted plays the bigger Strike; committed to +50 plays the Passion card",
		free_pick != null and free_pick.card_name == "Strike" and committed != null and committed.card_name == "Tide")
	pole.free()

	var small := _neutral_attack("Small", 1, 6)
	var over := _policy_fight([big, small], 80, [_one_move_enemy("Weak", 5, 10), _one_move_enemy("Tough", 30, 10)])
	plan = policy._plan_turn(over, policy._context(over, false, 0), over.piles.hand.duplicate())
	_check("the 6 finishes the 5-HP enemy and the 14 goes to the next, not 14 into 5 HP",
		plan == [small, big])
	over.free()

	var seer := _one_move_enemy("Seer", 100, 20)
	var rest := EnemyMove.new()
	rest.move_name = "Rest"
	seer.moves.append(rest)
	var sight := _policy_fight([_neutral_attack("Strike", 1, 6)], 80, [seer])
	sight.enemies[0].next_intent = rest
	var line := policy._line_copy(sight)
	var ctx := policy._context(sight, false, 0)
	var blind := policy._future_loss(sight, ctx, line)
	ctx["sight"] = true
	_check("Sight shows the next move is a rest, so the next turn costs less than the average says",
		policy._future_loss(sight, ctx, line) < blind)
	sight.free()

	RunManager.passion.current_value = saved_passion
	RunManager.relics.assign(saved_relics)
	RunManager.active_title_slots.assign(saved_titles)


## A real combat for the policy checks: the given cards as the whole deck (five or fewer are all
## in hand), each enemy telegraphing its first move and no next move rolled.
## An area card's Passion counts once for every enemy it struck, the ones its hit kills included;
## its other effects land only on the enemies still standing. Sweep (9 damage, 1 Weak, +2 Passion)
## is played on three enemies that all fall, some fall and none fall, and the harness's copy of the
## rules is held to the same Passion.
func _test_area_passion_counts_every_enemy_struck() -> void:
	var saved_passion: int = RunManager.passion.current_value
	var saved_relics := RunManager.relics.duplicate()
	var saved_titles := RunManager.active_title_slots.duplicate()
	RunManager.relics.clear()
	RunManager.active_title_slots.assign([&"", &""])
	var sweep := _card_by_name(CardPool._build_generic_pool(), "Sweep")
	var vol: float = RunManager.current_character.passion_volatility if RunManager.current_character else 1.0
	var each := int(2 * vol)
	var policy := HarnessCombat.new()
	for case in [["kills every enemy", [5, 5, 5], 0], ["kills some", [5, 5, 50], 1], ["kills none", [50, 50, 50], 3]]:
		RunManager.passion.current_value = 0
		var foes: Array = []
		for hp in case[1]:
			foes.append(_one_move_enemy("Foe", hp, 0))
		var eng := _policy_fight([], 80, foes)
		var line := policy._line_copy(eng)
		policy._sim_card(eng, policy._context(eng, false, 0), sweep, line)
		var card := sweep.duplicate_card()
		eng.piles.hand.append(card)
		eng.energy = 3
		eng.play_card(card, null)
		var standing := 0
		var weak_on_standing := true
		var weak_on_fallen := false
		for en in eng.enemies:
			if en.stats.is_dead():
				weak_on_fallen = weak_on_fallen or en.stats.has_status(StatusEffects.WEAK)
			else:
				standing += 1
				weak_on_standing = weak_on_standing and en.stats.has_status(StatusEffects.WEAK)
		_check("Sweep %s: the Passion counts all three struck (%d), Weak lands on the %d left standing and on no fallen one"
			% [case[0], 3 * each, case[2]],
			RunManager.passion.current_value == 3 * each and standing == case[2] and weak_on_standing and not weak_on_fallen)
		_check("Sweep %s: the harness's copy shifts the same Passion as the engine" % case[0],
			line["passion"] == RunManager.passion.current_value)
		eng.free()
	RunManager.passion.current_value = saved_passion
	RunManager.relics.assign(saved_relics)
	RunManager.active_title_slots.assign(saved_titles)


func _policy_fight(cards: Array, hp: int, foes: Array) -> CombatEngine:
	var eng := CombatEngine.new()
	eng.instant = true
	add_child(eng)
	var deck: Array[CardData] = []
	for c in cards:
		deck.append(c)
	var datas: Array[EnemyData] = []
	for f in foes:
		datas.append(f)
	eng.start_combat(deck, hp, 80, datas)
	for i in eng.enemies.size():
		eng.enemies[i].current_intent = datas[i].moves[0]
		eng.enemies[i].next_intent = null
	return eng


## [damage landed, HP the player lost] for one card played on the policy's copy.
func _copy_strike(policy: HarnessCombat, eng: CombatEngine, card: CardData) -> Array:
	var line := policy._line_copy(eng)
	var before := policy._pool_total(line)
	policy._sim_card(eng, policy._context(eng, false, 0), card, line)
	return [int(before - policy._pool_total(line)), eng.player_stats.current_hp - line["php"]]


## An enemy with a single move: an attack of `dmg` x `hits` (with `pierce`), or a do-nothing
## move when dmg is 0.
func _one_move_enemy(enemy_name: String, hp: int, dmg: int, hits: int = 1, pierce: int = 0) -> EnemyData:
	var e := EnemyData.new()
	e.enemy_name = enemy_name
	e.max_health = hp
	var m := EnemyMove.new()
	m.move_name = "Hit"
	m.intent_type = EnemyMove.IntentType.ATTACK
	if dmg > 0:
		var d := DamageEffect.new()
		d.value = dmg
		d.hits = hits
		d.pierce = pierce
		m.effects.append(d)
	e.moves.append(m)
	return e


func _block_card(card_name: String, cost: int, block: int) -> CardData:
	var c := CardData.new()
	c.card_name = card_name
	c.energy_cost = cost
	c.card_type = CardData.CardType.SKILL
	c.target_type = CardData.TargetType.SELF
	var e := BlockEffect.new()
	e.value = block
	c.effects.append(e)
	return c


func _self_buff(card_name: String, status: StatusEffectData, stacks: int) -> CardData:
	var c := CardData.new()
	c.card_name = card_name
	c.energy_cost = 1
	c.card_type = CardData.CardType.SKILL
	c.target_type = CardData.TargetType.SELF
	var e := StatusApplyEffect.new()
	e.status_effect = status
	e.value = stacks
	e.apply_to_source = true
	c.effects.append(e)
	return c


func _neutral_attack(card_name: String, cost: int, dmg: int) -> CardData:
	var c := CardData.new()
	c.card_name = card_name
	c.energy_cost = cost
	c.card_type = CardData.CardType.ATTACK
	c.target_type = CardData.TargetType.SINGLE_ENEMY
	var e := DamageEffect.new()
	e.value = dmg
	c.effects.append(e)
	return c


## The draw pile's popup lists the cards sorted by type then name, never in draw order, and says so;
## the discard and exhaust popups keep the order their cards went there; the map's deck viewer and the
## draw pile share one order.
func _test_draw_pile_popup() -> void:
	print("-- The draw pile is shown sorted --")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 140140)
	RunManager.pending_enemies.clear()
	RunManager.pending_enemies.append(EnemyPool.realm_shade())
	var scene = load("res://scenes/combat/combat_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	for i in 4:
		await get_tree().process_frame
	var eng: CombatEngine = scene.combat_engine

	# A pile with ties and a hand-upgraded copy that keeps its name, so only the face tells it apart.
	var base: Array[CardData] = CharacterPool.emo_starting_deck()
	var marked: CardData = base[0].duplicate_card()
	marked.upgraded = true
	base.append(marked)
	var plus: CardData = base[0].duplicate_card()
	plus.upgrade_card()
	base.append(plus)
	var orders: Array = []
	var forward: Array[CardData] = []
	forward.assign(base)
	orders.append(forward)
	var backward: Array[CardData] = []
	backward.assign(base)
	backward.reverse()
	orders.append(backward)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1400
	for i in 3:
		var shuffled: Array[CardData] = []
		shuffled.assign(base)
		RngManager.shuffle(shuffled, rng)
		orders.append(shuffled)

	var looks := func(a: Array, b: Array) -> bool:
		if a.size() != b.size():
			return false
		for i in a.size():
			if a[i].card_name != b[i].card_name or DeckOrder.compare(a[i], b[i]) != 0:
				return false
		return true
	var first_view: Array = []
	var same_for_every_order := true
	var sorted_ok := true
	var untouched := true
	var plain_first := true
	for pile in orders:
		eng.piles.draw_pile.assign(pile)
		var stored := _deck_names(eng.piles.draw_pile)
		var view: Dictionary = scene._draw_pile_view()
		untouched = untouched and _deck_names(eng.piles.draw_pile) == stored
		var cards: Array = view["cards"]
		if first_view.is_empty():
			first_view = cards
		elif not looks.call(first_view, cards):
			same_for_every_order = false
		for i in range(1, cards.size()):
			var a: CardData = cards[i - 1]
			var b: CardData = cards[i]
			if a.card_type > b.card_type or (a.card_type == b.card_type and a.card_name > b.card_name):
				sorted_ok = false
		# The hand-upgraded copy sits after the plain card of its own name, whatever the pile order.
		var plain_at := -1
		var marked_at := -1
		for i in cards.size():
			if cards[i].card_name == base[0].card_name:
				if cards[i].upgraded:
					marked_at = i
				elif plain_at < 0:
					plain_at = i
		plain_first = plain_first and plain_at >= 0 and marked_at > plain_at
	_check("the draw pile's view is the same list for five orders of one pile", same_for_every_order and not first_view.is_empty())
	_check("the draw pile's view is sorted by type, then name", sorted_ok)
	_check("an upgraded copy keeps its place after the plain card whatever the pile order", plain_first)
	_check("taking the view leaves the stored pile as it was", untouched)
	_check("the view carries the caption", scene._draw_pile_view()["caption"] == scene.DRAW_PILE_CAPTION
		and scene.DRAW_PILE_CAPTION != "" and scene.DRAW_PILE_CAPTION.find(String.chr(0x2014)) == -1)

	# The popups: the draw pile's caption and sorted list; the discard and exhaust pile's own order.
	var popup_names := func() -> PackedStringArray:
		var names := PackedStringArray()
		var grid: GridContainer = null
		for node in scene.pile_popup.find_children("*", "GridContainer", true, false):
			grid = node
		if grid == null:
			return names
		for panel in grid.get_children():
			var text: String = panel.get_child(0).get_child(0).text
			names.append(text.substr(text.find("] ") + 2))
		return names
	eng.piles.draw_pile.assign(backward)
	scene._on_pile_clicked("draw")
	var caption: Label = scene.pile_popup.find_child("PileCaption", true, false)
	_check("the draw pile popup carries the caption", caption != null and caption.text == scene.DRAW_PILE_CAPTION)
	var shown: PackedStringArray = popup_names.call()
	var want := PackedStringArray()
	for card in DeckOrder.sorted(backward):
		want.append(card.card_name)
	_check("the draw pile popup lists the sorted cards", shown == want and shown.size() == backward.size())
	scene._close_pile_popup()

	var scrambled: Array[CardData] = []
	for pick in [5, 0, 7, 2, 9]:
		scrambled.append(base[pick])
	eng.piles.discard_pile.assign(scrambled)
	eng.piles.exhaust_pile.assign(scrambled)
	for pile_name in ["discard", "exhaust"]:
		scene._on_pile_clicked(pile_name)
		var shown_here: PackedStringArray = popup_names.call()
		_check("the %s popup lists its cards in pile order" % pile_name, shown_here == _deck_names(scrambled))
		_check("the %s popup carries no caption" % pile_name, scene.pile_popup.find_child("PileCaption", true, false) == null)
		scene._close_pile_popup()
	scene.queue_free()
	await get_tree().process_frame

	# The map's deck viewer gives the same order as the draw pile for the same cards.
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 140141)
	RunManager.realm_config = RealmConfig.new()
	RunManager.current_map = null
	RunManager.current_deck.assign(backward)
	var map_scene = load("res://scenes/map/map_scene.tscn").instantiate()
	get_tree().root.add_child(map_scene)
	for i in 3:
		await get_tree().process_frame
	map_scene._show_deck_popup()
	var in_viewer: Array = []
	for grid in map_scene.popup_overlay.find_children("*", "GridContainer", true, false):
		for holder in grid.get_children():
			for link in holder.gui_input.get_connections():
				var bound: Array = link["callable"].get_bound_arguments()
				if not bound.is_empty() and bound[0] is CardData:
					in_viewer.append(bound[0])
	_check("the map's deck viewer lists every card of the deck", in_viewer.size() == backward.size())
	_check("the map's deck viewer and the draw pile give the same order",
		looks.call(in_viewer, first_view))
	map_scene.queue_free()
	await get_tree().process_frame


# ============================================================
# CONSUMABLES AND PETS
# ============================================================

## Clears the pack and the standing/passion state the consumable tests touch, so each block
## starts from the same place and leaves nothing behind for the next one.
func _reset_consumable_state() -> void:
	RunManager.consumables.clear()
	RunManager.pet_id = &""
	RunManager.realm_standing.clear()
	RunManager.active_quests = {}
	RunManager.current_map = null
	RunManager.current_realm_id = &"camelot"
	RunManager.max_hp = 80
	RunManager.current_hp = 80
	_setup_run_state()


## A fresh engine over the test dummy (a 20-damage attacker with 100 HP), the player at `hp`/50.
func _consumable_engine(hp: int = 50) -> CombatEngine:
	var eng := CombatEngine.new()
	add_child(eng)
	eng.start_combat([], hp, 50, [_dummy_attacker()])
	return eng


func _seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _test_consumables() -> void:
	_reset_consumable_state()

	# --- The pool: every id builds, shops stock priced items only (quest and event-only items
	# carry no price), and a realm's shop sells that realm's own items beside the generics.
	var all_built := true
	for id in ConsumablePool.all_ids():
		var c := ConsumablePool.get_consumable(id)
		if c == null or c.id != id or c.display_name == "" or c.description == "":
			all_built = false
	_check("every consumable id builds a named, described item", all_built)
	_check("an unknown consumable id builds nothing", ConsumablePool.get_consumable(&"nope") == null)
	_check("two fresh calls give two separate instances",
		ConsumablePool.get_consumable(&"traveller_salve") != ConsumablePool.get_consumable(&"traveller_salve"))
	var camelot_stock := ConsumablePool.shop_candidates(&"camelot")
	var other_stock := ConsumablePool.shop_candidates(&"yggdrasil")
	_check("a Camelot shop may sell Camelot's own items; another realm's shop may not",
		&"relic_water" in camelot_stock and &"indulgence" in camelot_stock
		and &"relic_water" not in other_stock and &"indulgence" not in other_stock)
	_check("shops never sell the quest item or the event-only courage",
		&"poisoned_chalice" not in camelot_stock and &"unspent_courage" not in camelot_stock)
	_check("gifts are never wares: no shop sells the favour, the writ or the loaf",
		&"champions_favour" not in camelot_stock and &"writ" not in camelot_stock
		and &"loaf" not in camelot_stock)
	var stock_a := ConsumablePool.get_shop_stock(_seeded(77), &"camelot", 2)
	var stock_b := ConsumablePool.get_shop_stock(_seeded(77), &"camelot", 2)
	_check("shop stock is two distinct items and follows the seed",
		stock_a.size() == 2 and stock_a[0].id != stock_a[1].id
		and stock_a[0].id == stock_b[0].id and stock_a[1].id == stock_b[1].id)
	var excluded := ConsumablePool.get_shop_stock(_seeded(77), &"camelot", 2, [stock_a[0].id])
	_check("a shop does not re-offer what the player already holds",
		excluded.size() == 2 and excluded[0].id != stock_a[0].id and excluded[1].id != stock_a[0].id)

	# --- The cap: two slots, no more, and a discard frees one.
	var first := ConsumablePool.get_consumable(&"traveller_salve")
	var second := ConsumablePool.get_consumable(&"cold_supper")
	var third := ConsumablePool.get_consumable(&"blade_oil")
	_check("the pack takes two consumables",
		RunManager.add_consumable(first) and RunManager.add_consumable(second))
	_check("a third is refused and the pack is unchanged",
		not RunManager.has_consumable_room() and not RunManager.add_consumable(third)
		and RunManager.consumables.size() == 2)
	_check("discarding frees the slot",
		RunManager.discard_consumable(first) and RunManager.has_consumable_room()
		and RunManager.add_consumable(third) and RunManager.consumables.size() == 2)
	_check("discarding something not held does nothing", not RunManager.discard_consumable(first))
	_check("a held item is found by id", RunManager.has_consumable(&"blade_oil")
		and not RunManager.has_consumable(&"traveller_salve"))
	RunManager.consumables.clear()

	# --- Map use: heals, the supper's map-only rule, standing swings, and the stray-click guard.
	var salve := ConsumablePool.get_consumable(&"traveller_salve")
	RunManager.add_consumable(salve)
	RunManager.current_hp = 80
	_check("a heal at full health is refused and the item is kept",
		not RunManager.use_consumable_on_map(salve) and RunManager.consumables.has(salve))
	RunManager.current_hp = 60
	_check("the salve heals 12 on the map and is spent",
		RunManager.use_consumable_on_map(salve) and RunManager.current_hp == 72
		and RunManager.consumables.is_empty())
	var supper := ConsumablePool.get_consumable(&"cold_supper")
	RunManager.add_consumable(supper)
	RunManager.current_hp = 50
	_check("the cold supper is map-only and heals 20",
		not supper.usable_in_combat and supper.usable_on_map
		and RunManager.use_consumable_on_map(supper) and RunManager.current_hp == 70)
	var oil := ConsumablePool.get_consumable(&"blade_oil")
	RunManager.add_consumable(oil)
	_check("a combat-only item cannot be used from the map",
		not RunManager.use_consumable_on_map(oil) and RunManager.consumables.has(oil))
	RunManager.consumables.clear()
	var water := ConsumablePool.get_consumable(&"relic_water")
	RunManager.add_consumable(water)
	RunManager.current_hp = 40
	RunManager.passion.current_value = 0
	RunManager.use_consumable_on_map(water)
	_check("relic-water heals 16 and drifts Passion 8 toward Hollow",
		RunManager.current_hp == 56 and RunManager.passion.current_value == -8)

	var writ := ConsumablePool.get_consumable(&"writ")
	var loaf := ConsumablePool.get_consumable(&"loaf")
	var pardon := ConsumablePool.get_consumable(&"indulgence")
	RunManager.consumables.clear()
	RunManager.add_consumable(writ)
	RunManager.add_consumable(loaf)
	RunManager.use_consumable_on_map(writ)
	_check("a writ swings standing 8 toward the court",
		RunManager.get_realm_standing(&"camelot") == -8)
	RunManager.use_consumable_on_map(loaf)
	_check("a loaf swings standing 8 toward the folk (back to even)",
		RunManager.get_realm_standing(&"camelot") == 0)
	RunManager.add_consumable(pardon)
	RunManager.use_consumable_on_map(pardon)
	_check("an indulgence swings standing 15 toward the court",
		RunManager.get_realm_standing(&"camelot") == -15 and RunManager.consumables.is_empty())
	_check("standing items are map-only",
		not writ.usable_in_combat and not loaf.usable_in_combat and not pardon.usable_in_combat)

	# --- Realm border: realm items leave the pack, generics stay.
	RunManager.consumables.clear()
	RunManager.add_consumable(ConsumablePool.get_consumable(&"relic_water"))
	RunManager.add_consumable(ConsumablePool.get_consumable(&"traveller_salve"))
	RunManager.set_current_realm(&"yggdrasil")
	_check("crossing a border expires Camelot's relic-water and keeps the generic salve",
		RunManager.consumables.size() == 1 and RunManager.consumables[0].id == &"traveller_salve")
	RunManager.set_current_realm(&"camelot")
	_check("re-entering the origin realm does not bring the expired item back",
		RunManager.consumables.size() == 1)
	RunManager.add_consumable(ConsumablePool.get_consumable(&"champions_favour"))
	RunManager.set_current_realm(&"camelot")
	_check("staying in the realm expires nothing", RunManager.consumables.size() == 2)

	# --- Combat use ---
	_reset_consumable_state()
	var eng := _consumable_engine(30)
	var csalve := ConsumablePool.get_consumable(&"traveller_salve")
	RunManager.add_consumable(csalve)
	_check("the salve heals 12 in combat, live, and is spent",
		eng.use_consumable(csalve) and eng.player_stats.current_hp == 42
		and RunManager.consumables.is_empty())
	var healthy := ConsumablePool.get_consumable(&"traveller_salve")
	RunManager.add_consumable(healthy)
	eng.player_stats.current_hp = 50
	_check("a combat heal at full health is refused",
		not eng.can_use_consumable(healthy) and not eng.use_consumable(healthy)
		and RunManager.consumables.has(healthy))
	RunManager.consumables.clear()
	var csupper := ConsumablePool.get_consumable(&"cold_supper")
	RunManager.add_consumable(csupper)
	eng.player_stats.current_hp = 10
	_check("a map-only item cannot be used in combat", not eng.use_consumable(csupper))
	RunManager.consumables.clear()

	# Blade Oil: the first hit of the next attack card deals +8, once.
	var coil := ConsumablePool.get_consumable(&"blade_oil")
	RunManager.add_consumable(coil)
	var strike := _neutral_attack("Test Strike", 1, 6)
	var strike2 := _neutral_attack("Test Strike B", 1, 6)
	eng.piles.hand.append(strike)
	eng.piles.hand.append(strike2)
	var dummy := eng.enemies[0].stats
	var hp0 := dummy.current_hp
	_check("blade oil is poured and spent",
		eng.use_consumable(coil) and RunManager.consumables.is_empty())
	eng.play_card(strike, dummy)
	var first_hit := hp0 - dummy.current_hp
	eng.play_card(strike2, dummy)
	var second_hit := (hp0 - first_hit) - dummy.current_hp
	_check("the next attack deals 6 + 8 = 14, then attacks return to 6 (one-shot)",
		first_hit == 14 and second_hit == 6)
	var oil2 := ConsumablePool.get_consumable(&"blade_oil")
	var oil3 := ConsumablePool.get_consumable(&"blade_oil")
	RunManager.add_consumable(oil2)
	RunManager.add_consumable(oil3)
	eng.use_consumable(oil2)
	_check("a second oil is refused while one is already waiting (no wasted click)",
		not eng.can_use_consumable(oil3))
	RunManager.consumables.clear()

	# Unspent Courage: the same fight-long Strength the Shade's queued boon gave, but held until
	# the player spends it. A fight with the item merely held starts at 0 Strength.
	_reset_consumable_state()
	var ceng := _consumable_engine()
	var courage := ConsumablePool.get_consumable(&"unspent_courage")
	RunManager.add_consumable(courage)
	_check("unspent courage gives +2 Strength for the fight when the player spends it",
		ceng.use_consumable(courage)
		and ceng.player_stats.get_status_stacks(StatusEffects.STRENGTH) == 2)
	_check("it is not auto-applied: a fight with the item merely held starts at 0 Strength",
		_held_courage_fight_starts_flat())

	# A Bottled Blessing pushes toward the pole the player already leans to.
	_reset_consumable_state()
	var beng := _consumable_engine()
	var blessing := ConsumablePool.get_consumable(&"bottled_blessing")
	RunManager.add_consumable(blessing)
	RunManager.passion.current_value = 10
	beng.use_consumable(blessing)
	_check("a blessing at +10 pushes toward Blazing (+12 to 22)",
		RunManager.passion.current_value == 22)
	var blessing2 := ConsumablePool.get_consumable(&"bottled_blessing")
	RunManager.add_consumable(blessing2)
	RunManager.passion.current_value = -10
	beng.use_consumable(blessing2)
	_check("a blessing at -10 pushes toward Hollow (-12 to -22)",
		RunManager.passion.current_value == -22)
	var blessing3 := ConsumablePool.get_consumable(&"bottled_blessing")
	RunManager.add_consumable(blessing3)
	RunManager.passion.current_value = 0
	beng.use_consumable(blessing3)
	_check("dead center leans Blazing", RunManager.passion.current_value == 12)
	RunManager.passion.current_value = 0

	# Relic-water in combat heals and drifts Passion; the favour turns the next blow only.
	var weng := _consumable_engine(30)
	var cwater := ConsumablePool.get_consumable(&"relic_water")
	RunManager.add_consumable(cwater)
	weng.use_consumable(cwater)
	_check("relic-water in combat heals 16 and drifts Passion 8 toward Hollow",
		weng.player_stats.current_hp == 46 and RunManager.passion.current_value == -8)
	RunManager.passion.current_value = 0
	var feng := _consumable_engine()
	var favour := ConsumablePool.get_consumable(&"champions_favour")
	RunManager.add_consumable(favour)
	_check("the favour is armed and spent",
		feng.use_consumable(favour) and RunManager.consumables.is_empty())
	feng.execute_enemy_turn(feng.enemies[0])
	_check("the next blow against the player does not land", feng.player_stats.current_hp == 50)
	feng.execute_enemy_turn(feng.enemies[0])
	_check("the blow after it does (the favour is spent by the one it turned)",
		feng.player_stats.current_hp == 30)
	# Used after a blow has already landed, it still turns the next one: it is the next blow,
	# not the fight's first, which is what the item's text says.
	var feng_late := _consumable_engine()
	feng_late.execute_enemy_turn(feng_late.enemies[0])
	var favour_late := ConsumablePool.get_consumable(&"champions_favour")
	RunManager.add_consumable(favour_late)
	feng_late.use_consumable(favour_late)
	feng_late.execute_enemy_turn(feng_late.enemies[0])
	_check("a favour used mid-fight turns the next blow, not only the first",
		feng_late.player_stats.current_hp == 30)
	var feng2 := _consumable_engine()
	var favour2 := ConsumablePool.get_consumable(&"champions_favour")
	RunManager.add_consumable(favour2)
	feng2.use_consumable(favour2)
	feng2.self_damage(feng2.player_stats, 5)
	_check("the player's own HP costs do not spend the favour",
		feng2.player_stats.current_hp == 45)
	feng2.execute_enemy_turn(feng2.enemies[0])
	_check("...and the favour still turns the next enemy blow", feng2.player_stats.current_hp == 45)

	# Nothing armed carries into the next fight, and combat items wait for the player's turn.
	var feng3 := _consumable_engine()
	feng3.execute_enemy_turn(feng3.enemies[0])
	_check("a new fight starts with no favour armed", feng3.player_stats.current_hp == 30)
	feng3.phase = CombatEngine.Phase.ENEMY_TURN
	var late_salve := ConsumablePool.get_consumable(&"traveller_salve")
	RunManager.add_consumable(late_salve)
	_check("combat consumables cannot be used off the player's turn",
		not feng3.can_use_consumable(late_salve))
	RunManager.consumables.clear()
	for e in [eng, ceng, beng, weng, feng, feng2, feng3]:
		e.free()

	# --- The chalice: a quest item with a slot cost, spent at its payoff, dead once it is passed.
	_reset_consumable_state()
	var chalice := ConsumablePool.get_consumable(&"poisoned_chalice")
	_check("the chalice is a quest item with no use button",
		chalice.is_quest_item() and not chalice.usable_in_combat and not chalice.usable_on_map
		and chalice.quest_id == &"raiders")
	_check("an unarmed chalice is already spent", RunManager.is_consumable_spent(chalice))
	var qmap: MapData = null
	var payoff_id := -1
	for seed_value in range(200, 260):
		var qrng := RandomNumberGenerator.new()
		qrng.seed = seed_value
		qmap = MapGenerator.generate(qrng, &"camelot", 1, 1.0, false)
		for id in qmap.nodes:
			if qmap.nodes[id].quest_payoff_id == &"raiders":
				payoff_id = id
		if payoff_id != -1:
			break
	_check("a seeded Camelot map places the raider payoff the chalice rides", payoff_id != -1)
	RunManager.current_map = qmap
	RunManager.arm_quest(&"raiders")
	_check("an armed chalice with the lair still ahead is live",
		not RunManager.is_consumable_spent(chalice))
	var boss_id := -1
	for id in qmap.nodes:
		if qmap.nodes[id].node_type == MapNode.NodeType.BOSS:
			boss_id = id
	var saved_pos := qmap.current_node_id
	qmap.current_node_id = boss_id
	_check("once the player has walked past the lair, the chalice is spent",
		RunManager.is_consumable_spent(chalice))
	qmap.current_node_id = saved_pos
	qmap.nodes[payoff_id].visited = true
	_check("a visited lair leaves the chalice spent", RunManager.is_consumable_spent(chalice))
	qmap.nodes[payoff_id].visited = false
	RunManager.complete_quest(&"raiders")
	_check("a completed questline leaves the chalice spent", RunManager.is_consumable_spent(chalice))
	_check("a spent quest item can still be dropped to free the slot",
		RunManager.add_consumable(chalice) and RunManager.discard_consumable(chalice)
		and RunManager.consumables.is_empty())

	# Delivered at the lair: every raider opens the fight with the chalice's Poison.
	var band := EnemyPool.get_raider_band_poisoned(chalice.value)
	var normal_band := EnemyPool.get_raider_band()
	var all_dosed := band.size() == 3
	for member in band:
		var dosed := false
		for pair in member.starting_statuses:
			if pair[0] == StatusEffects.POISON and pair[1] == chalice.value:
				dosed = true
		if not dosed:
			all_dosed = false
	_check("the poisoned band is the same three fighters, each carrying the chalice's Poison",
		all_dosed and band.size() == normal_band.size())
	var peng := CombatEngine.new()
	add_child(peng)
	peng.start_combat([], 50, 50, band)
	var started_poisoned := true
	for member in peng.enemies:
		if member.stats.get_status_stacks(StatusEffects.POISON) != chalice.value:
			started_poisoned = false
	_check("they open the fight Poisoned", started_poisoned)
	peng.free()
	var lair: EventData = SpecialEvents._build_raider_ambush_event()
	var plea: EventData = SpecialEvents._build_raider_plea_event()
	var cup: EventData.EventChoice = null
	for ch in lair.choices:
		if ch.requires_consumable == &"poisoned_chalice":
			cup = ch
	_check("the lair offers a chalice-gated option that spends it and launches the poisoned fight",
		cup != null and cup.spends_consumable == &"poisoned_chalice"
		and cup.starts_combat == &"raider_band_poisoned")
	_check("the plea hands over the chalice when the hunt is accepted",
		plea.choices[0].grants_consumable == &"poisoned_chalice"
		and plea.choices[0].arms_quest == &"raiders")

	# --- Every consumable has a grant site: an event choice, or the shop.
	var granted: Array[StringName] = []
	var events: Array[EventData] = EventPool._build_pool()
	events.append(SpecialEvents._build_reliquary_struck_event())
	events.append(plea)
	events.append(lair)
	for ev in events:
		for ch in ev.choices:
			if ch.grants_consumable != &"":
				granted.append(ch.grants_consumable)
	var orphans := PackedStringArray()
	for id in ConsumablePool.all_ids():
		var sold := id in camelot_stock
		if id not in granted and not sold:
			orphans.append(String(id))
	_check("every consumable is granted by an event or sold in a shop (orphans: %s)" % ", ".join(orphans),
		orphans.is_empty())
	var unknown_grant := false
	for id in granted:
		if ConsumablePool.get_consumable(id) == null:
			unknown_grant = true
	_check("no event grants a consumable id the pool does not know", not unknown_grant)

	# --- The shop's provisions follow the same rules.
	var shop: Control = load("res://scenes/shop/shop_scene.gd").new()
	shop._generate_shop()
	var priced: bool = shop.shop_consumables.size() == 2
	for item in shop.shop_consumables:
		priced = priced and shop.consumable_prices.get(item, 0) > 0
	_check("a shop rolls two priced provisions", priced)
	shop.free()

	_reset_consumable_state()


## Builds a fight with Unspent Courage merely HELD (not used) and reports whether the player starts
## at 0 Strength: the migration's point is that the held item never spends itself.
func _held_courage_fight_starts_flat() -> bool:
	RunManager.consumables.clear()
	RunManager.add_consumable(ConsumablePool.get_consumable(&"unspent_courage"))
	var held_eng := _consumable_engine()
	var flat: bool = held_eng.player_stats.get_status_stacks(StatusEffects.STRENGTH) == 0 \
		and RunManager.consumables.size() == 1
	held_eng.free()
	RunManager.consumables.clear()
	return flat


## R6: one panel for what a thing is. Hover shows it, a click on a chip pins it until a click
## elsewhere, a click on a button never pins, and the engine tooltip is gone from marked controls.
func _test_hover_note() -> void:
	var host := Control.new()
	host.size = Vector2(1920, 1080)
	add_child(host)
	var note := HoverNote.new()
	host.add_child(note)
	var chip := PanelContainer.new()
	chip.tooltip_text = "the old tooltip"
	chip.position = Vector2(100, 100)
	chip.size = Vector2(80, 30)
	host.add_child(chip)
	HoverNote.mark(chip, "Weak 2", "Deal 25% less attack damage.", "debuff", "Loses 1 each turn", true)
	var button := Button.new()
	button.position = Vector2(400, 100)
	button.size = Vector2(80, 30)
	host.add_child(button)
	HoverNote.mark(button, "Traveller's Salve", "Heal 12 HP.")
	_check("a marked control has no engine tooltip, so only one panel can show", chip.tooltip_text == "")
	_check("the panel finds what is under the mouse", note._source_at(Vector2(120, 110)) == chip)
	_check("and nothing where nothing is marked", note._source_at(Vector2(300, 300)) == null)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(120, 110)
	note._input(click)
	_check("a click on a chip pins its panel", note.is_pinned() and note.shown_title() == "Weak 2")
	chip.free()
	_check("a pinned panel stays when its chip is rebuilt away", note.shown_title() == "Weak 2")
	click.position = Vector2(300, 300)
	note._input(click)
	_check("a click elsewhere takes the pin down", not note.is_pinned() and note.shown_title() == "")
	click.position = Vector2(420, 110)
	note._input(click)
	_check("a click on a button does not pin, so the button still gets it", not note.is_pinned())
	host.free()


## R8 and R12: the reward screen, the shop and the deck draw CardFace with CardSigil's coin, the
## shop's actions sit outside its scroll, and the detail view carries the inspect notes.
func _test_one_card_look() -> void:
	var probe := _neutral_attack("Probe", 1, 6)
	_check("a card with no school has no coin", CardSigil.build(probe) == null)
	probe.school = CardData.PersonalityType.PRIMARY
	var coin := CardSigil.build(probe)
	_check("a card with a school wears a coin", coin != null)
	if coin:
		coin.free()
	var sigil_label := CardSigil.label(CardData.PersonalityType.NEGATIVE)
	_check("the coin names a curse's pole", sigil_label == "Curse")

	var reward: Control = load("res://scenes/reward/card_reward_scene.gd").new()
	var reward_card: Control = reward._create_card_panel(probe)
	_check("a reward card is CardFace's", reward_card.find_child("CardDesc", true, false) != null)
	_check("and CardFace's size", reward_card.custom_minimum_size == CardFace.SIZE)
	reward_card.free()
	reward.free()

	RunManager.gold = 500
	var shop: Control = load("res://scenes/shop/shop_scene.gd").new()
	var held: Control = shop._create_shop_card(probe, 40)
	var ticket: Label = held.get_node_or_null("Ticket/Price")
	_check("a shop card is CardFace's with its price on a ticket under it",
		held.find_child("CardDesc", true, false) != null and ticket != null and ticket.text == "40 gold")
	_check("a card the gold can buy is whole, its price in ink",
		(held.get_meta("face") as Control).modulate.a == 1.0
		and ticket != null and ticket.get_theme_color("font_color") == StageSkin.c("ink"))
	held.free()
	var poor: Control = shop._create_shop_card(probe, 900)
	var poor_ticket: Label = poor.get_node_or_null("Ticket/Price")
	_check("a card too dear fades into the page and its price goes red",
		(poor.get_meta("face") as Control).modulate.a < 1.0
		and poor_ticket != null and poor_ticket.get_theme_color("font_color") == StageSkin.c("card_rubric_attack"))
	poor.free()
	shop.free()

	# R12 in spirit: Leave Shop is always in reach, on the screen and in no scroll; the stall's page
	# fits the screen and has no scroll at all.
	var live: Control = load("res://scenes/shop/shop_scene.gd").new()
	add_child(live)
	await get_tree().process_frame
	var leave: Button = null
	var all: Array = live.find_children("*", "Button", true, false)
	for b in all:
		if b.text == "Leave Shop":
			leave = b
	var in_scroll := false
	var up: Node = leave
	while up and up != live:
		if up is ScrollContainer:
			in_scroll = true
		up = up.get_parent()
	_check("the shop's Leave button is found", leave != null)
	# Its placed rect, not its laid-out one: headless, the title face reports twice its windowed
	# height (90 for 45 at size 30), so a button sized to its words grows only here.
	_check("and sits on the screen, outside any scroll", leave != null and not in_scroll
		and Rect2(0, 0, 1920, 1080).encloses(Rect2(leave.global_position, leave.custom_minimum_size)))
	_check("the shop's page fits the screen with no scroll",
		live.find_children("*", "ScrollContainer", true, false).is_empty())
	live.queue_free()

	var map: Control = load("res://scenes/map/map_scene.gd").new()
	var detail: Control = map._render_full_card(probe)
	_check("the deck's detail view is the face with the inspect notes beside it",
		detail.find_child("CardDesc", true, false) != null and detail.get_child_count() == 2)
	detail.free()
	map.free()
	RunManager.gold = 0


## The pack's UI logic without rendering: the bar's reasons and uses, and the full-pack prompt.
func _test_consumable_ui() -> void:
	_reset_consumable_state()
	var bar := ConsumableBar.new()
	add_child(bar)
	bar.setup(ConsumableBar.Mode.MAP)
	var salve := ConsumablePool.get_consumable(&"traveller_salve")
	var oil := ConsumablePool.get_consumable(&"blade_oil")
	var supper := ConsumablePool.get_consumable(&"cold_supper")
	var chalice := ConsumablePool.get_consumable(&"poisoned_chalice")
	RunManager.current_hp = 80
	_check("on the map, a salve at full health says why it waits",
		bar._why_unusable(salve, false) == "Already at full health.")
	RunManager.current_hp = 60
	RunManager.add_consumable(salve)
	_check("on the map, a salve at 60/80 is usable", bar._why_unusable(salve, false) == "")
	RunManager.discard_consumable(salve)
	_check("on the map, an oil says it is combat only",
		bar._why_unusable(oil, false) == "Combat only.")
	_check("a quest item says it is carried to its payoff",
		bar._why_unusable(chalice, false).begins_with("Carried"))
	_check("a spent quest item says to drop it",
		bar._why_unusable(chalice, true).find("Drop it") != -1)
	var cbar := ConsumableBar.new()
	add_child(cbar)
	var eng := _consumable_engine(30)
	cbar.setup(ConsumableBar.Mode.COMBAT, eng)
	_check("in combat, a supper says it is map only", cbar._why_unusable(supper, false) == "Map only.")
	RunManager.add_consumable(salve)
	_check("in combat, a wounded player can use a salve", cbar._why_unusable(salve, false) == "")
	var used: Array = []
	cbar.item_used.connect(func(item): used.append(item))
	cbar._on_use_pressed(salve)
	_check("pressing a usable item in combat uses it, spends it and tells the host",
		used.size() == 1 and eng.player_stats.current_hp == 42 and RunManager.consumables.is_empty())
	RunManager.add_consumable(supper)
	var map_used: Array = []
	bar.item_used.connect(func(item): map_used.append(item))
	RunManager.current_hp = 40
	bar._on_use_pressed(supper)
	_check("pressing a usable item on the map uses it",
		map_used.size() == 1 and RunManager.current_hp == 60)
	# R15/R23: a host refreshes the pack many times a frame (a boss's hit, a phase change). The
	# slots are rebuilt only when what they show changes, and old ones never linger in the row.
	RunManager.add_consumable(salve)
	bar.refresh()
	var shown := bar.get_child_count()
	var first_slot := bar.get_child(bar.get_child_count() - 1)
	for i in 7:
		bar.refresh()
	_check("refreshing an unchanged pack seven times in a frame rebuilds nothing",
		bar.get_child_count() == shown and bar.get_child(bar.get_child_count() - 1) == first_slot)
	RunManager.current_hp = 80
	bar.refresh()
	_check("a change in what is usable rebuilds the pack, with no old slot left in the row",
		bar.get_child_count() == shown and bar.get_child(bar.get_child_count() - 1) != first_slot)
	RunManager.discard_consumable(salve)
	# R13: a click on an item opens its menu; Use waits with the reason, Drop empties the slot.
	RunManager.add_consumable(salve)
	var salve_btn: Button = null
	for child in bar.get_children():
		if child is Button and child.text.begins_with(salve.display_name):
			salve_btn = child
	_check("a waiting item is still a live button, so it can be dropped",
		salve_btn != null and not salve_btn.disabled)
	salve_btn.pressed.emit()
	_check("a click on an item opens its menu", bar.is_menu_open() and bar.menu_item() == salve)
	var menu_use: Button = bar._menu.get_child(0).get_child(0)
	_check("at full health the menu's Use waits", menu_use.disabled)
	salve_btn.pressed.emit()
	_check("a second click on the item closes its menu", not bar.is_menu_open())
	salve_btn.pressed.emit()
	bar._on_menu_drop()
	_check("Drop empties the slot and closes the menu",
		not RunManager.consumables.has(salve) and not bar.is_menu_open())
	eng.free()
	bar.free()
	cbar.free()

	# The full-pack prompt: drop a held one to take the new one, or leave the new one.
	_reset_consumable_state()
	var held_a := ConsumablePool.get_consumable(&"traveller_salve")
	var held_b := ConsumablePool.get_consumable(&"cold_supper")
	RunManager.add_consumable(held_a)
	RunManager.add_consumable(held_b)
	var newcomer := ConsumablePool.get_consumable(&"blade_oil")
	var swap := ConsumableSwap.open(self, newcomer)
	var results: Array = []
	swap.resolved.connect(func(taken): results.append(taken))
	swap._on_drop_held(held_a)
	_check("dropping a held item takes the new one: the pack is the supper and the oil",
		results == [true] and RunManager.consumables.size() == 2
		and RunManager.consumables.has(held_b) and RunManager.consumables.has(newcomer)
		and not RunManager.consumables.has(held_a))
	var newcomer2 := ConsumablePool.get_consumable(&"bottled_blessing")
	var swap2 := ConsumableSwap.open(self, newcomer2)
	var results2: Array = []
	swap2.resolved.connect(func(taken): results2.append(taken))
	swap2._on_leave_new()
	_check("leaving the new item behind changes nothing in the pack",
		results2 == [false] and RunManager.consumables.size() == 2
		and not RunManager.consumables.has(newcomer2))
	_reset_consumable_state()


func _test_pets() -> void:
	_reset_consumable_state()
	# --- The three companions, each a deck of four Tricks with exactly one bankable card.
	var all_trick := true
	var all_four := true
	for id in PetPool.all_ids():
		var pet := PetPool.get_pet(id)
		_check("%s is a Camelot companion with a description" % id,
			pet != null and pet.realm_id == &"camelot" and pet.description != "")
		var deck := PetPool.build_cards(id)
		if deck.size() != 4:
			all_four = false
		var banked := 0
		for c in deck:
			if not c.trick:
				all_trick = false
			if c.retain:
				banked += 1
		_check("%s banks exactly one of its four cards" % id, banked == 1)
	_check("every companion deck is four Trick cards", all_trick and all_four)
	_check("an unknown pet, and no pet, are null",
		PetPool.get_pet(&"nope") == null and PetPool.get_pet(&"") == null)
	var hound := PetPool.build_cards(&"hound")
	var hawk := PetPool.build_cards(&"hawk")
	var ferret := PetPool.build_cards(&"ferret")
	_check("the hound's deck is Harry, Bay, Worry and Relay, and Bay is the one it banks",
		_deck_names(hound) == PackedStringArray(["Harry", "Bay", "Worry", "Relay"])
		and _card_by_name(hound, "Bay").retain)
	_check("the hawk's deck is Wait On, Stoop, Bind and Throw Up, and Wait On is the one it banks",
		_deck_names(hawk) == PackedStringArray(["Wait On", "Stoop", "Bind", "Throw Up"])
		and _card_by_name(hawk, "Wait On").retain)
	_check("the ferret's deck is Scurry, Filch, Bolt and Dig, and Dig is the one it banks",
		_deck_names(ferret) == PackedStringArray(["Scurry", "Filch", "Bolt", "Dig"])
		and _card_by_name(ferret, "Dig").retain)
	_check("each pet card is priced on its own: the free ones are Harry, Wait On, Scurry and Filch",
		_card_by_name(hound, "Harry").energy_cost == 0 and _card_by_name(hound, "Bay").energy_cost == 1
		and _card_by_name(hound, "Worry").energy_cost == 1 and _card_by_name(hound, "Relay").energy_cost == 1
		and _card_by_name(hawk, "Wait On").energy_cost == 0 and _card_by_name(hawk, "Stoop").energy_cost == 1
		and _card_by_name(hawk, "Bind").energy_cost == 1 and _card_by_name(hawk, "Throw Up").energy_cost == 1
		and _card_by_name(ferret, "Scurry").energy_cost == 0 and _card_by_name(ferret, "Filch").energy_cost == 0
		and _card_by_name(ferret, "Bolt").energy_cost == 1 and _card_by_name(ferret, "Dig").energy_cost == 1)
	var harry: CardData = _card_by_name(hound, "Harry")
	var bay: CardData = _card_by_name(hound, "Bay")
	_check("the Trick keyword carries reminder text on the card, and the bankable one says it stays",
		harry.get_generated_description().find("Trick.") != -1
		and harry.trick_reminder().find("leaves at end of turn") != -1
		and bay.trick_reminder().find("Stays in hand") != -1)
	_check("an ordinary card carries no Trick reminder",
		_neutral_attack("Plain", 1, 6).trick_reminder() == "")
	_check("a pet card copies its Trick flag when duplicated", harry.duplicate_card().trick)
	_check("different calls give separate card instances", PetPool.build_cards(&"hound")[0] != hound[0])
	_check("the Tiltyard's warm option grants the hound", _tiltyard_grants_hound())
	_check("the hawk's Stoop says it ignores Block and lands 16 while the hawk is waiting on",
		_card_by_name(hawk, "Stoop").get_generated_description().find("Ignores Block.") != -1
		and _card_by_name(hawk, "Stoop").get_generated_description().find(
			"16 instead while the hawk is waiting on") != -1)
	_check("Bind says it strips the guard before the hit, and Wait On says what the hawk does",
		_card_by_name(hawk, "Bind").get_generated_description().begins_with("Remove all of its Block. Deal 4")
		and _card_by_name(hawk, "Wait On").get_generated_description().begins_with("The hawk is waiting on."))

	# --- Arrival: a card every turn, the deck drawn without replacement, on the deck rng; no pet,
	# no draw and no rng.
	var eng := _consumable_engine()
	eng.piles.hand.clear()
	var rng_before: int = RngManager.deck_rng.state
	eng._pet_arrival()
	_check("with no companion nothing arrives and the deck rng is untouched",
		eng.piles.hand.is_empty() and RngManager.deck_rng.state == rng_before)
	RunManager.set_pet(&"hound")
	RngManager.setup_run(9001)
	var seen := PackedStringArray()
	var from_deck := true
	for _i in 40:
		eng.piles.hand.clear()
		eng._pet_arrival()
		for c in eng.piles.hand:
			seen.append(c.card_name)
			if not c.trick or c.card_name not in _deck_names(hound):
				from_deck = false
	_check("the hound brings a card on every one of 40 turns (got %d)" % seen.size(), seen.size() == 40)
	_check("every arrival is a Trick card from the hound's own deck", from_deck)
	var cycles_whole := true
	var orders := {}
	for i in range(0, 40, 4):
		var cycle := seen.slice(i, i + 4)
		var sorted := Array(cycle)
		sorted.sort()
		if sorted != ["Bay", "Harry", "Relay", "Worry"]:
			cycles_whole = false
		orders[",".join(cycle)] = true
	_check("each cycle of four turns is the whole deck once: drawn without replacement", cycles_whole)
	_check("the deck is reshuffled between cycles (%d orders over 10 cycles)" % orders.size(),
		orders.size() > 1)
	RunManager.set_pet(&"nope")
	_check("an unknown pet id is refused and the hound stays", RunManager.pet_id == &"hound")
	RunManager.set_pet(&"")
	_check("the empty pet id clears the companion", RunManager.pet_id == &"" and RunManager.get_pet() == null)
	RunManager.set_pet(&"hawk")
	RunManager.set_pet(&"nope")
	_check("an unknown id after a companion leaves the companion in place",
		RunManager.pet_id == &"hawk" and RunManager.get_pet() != null)
	RunManager.set_pet(&"hound")
	eng.free()

	# --- Arrival is seeded: two runs of the same seed see the same cards, for every pet.
	var replays := true
	for id in PetPool.all_ids():
		RngManager.setup_run(4242)
		var run_a := _pet_arrivals(id, 12)
		RngManager.setup_run(4242)
		var run_b := _pet_arrivals(id, 12)
		if run_a != run_b or run_a == "":
			replays = false
	_check("every pet's arrivals replay identically from the same run seed", replays)

	# --- The hound: the grind. Two free bites, Poison, a fresh hand, and a banked Bay.
	var peng := _consumable_engine()
	var h := PetPool.build_cards(&"hound")
	var p_harry: CardData = _card_by_name(h, "Harry")
	var p_bay: CardData = _card_by_name(h, "Bay")
	var p_worry: CardData = _card_by_name(h, "Worry")
	var p_relay: CardData = _card_by_name(h, "Relay")
	peng.piles.hand.clear()
	for c in h:
		peng.piles.hand.append(c)
	peng.piles.draw_pile.append(_neutral_attack("Deep A", 1, 6))
	peng.piles.draw_pile.append(_neutral_attack("Deep B", 1, 6))
	var enemy_stats := peng.enemies[0].stats
	var e_hp := enemy_stats.current_hp
	_check("a pet card obeys energy: Harry is free", peng.can_play_card(p_harry) and peng.energy == 3)
	peng.play_card(p_harry, enemy_stats)
	_check("Harry bites twice for 2 and leaves play (no pile, not exhausted, not discarded)",
		e_hp - enemy_stats.current_hp == 4 and peng.energy == 3 and p_harry not in peng.piles.hand
		and p_harry not in peng.piles.discard_pile and p_harry not in peng.piles.exhaust_pile)
	peng.play_card(p_worry, enemy_stats)
	_check("Worry lays 4 Poison for an energy",
		peng.energy == 2 and enemy_stats.get_status_stacks(StatusEffects.POISON) == 4)
	var hand_before := peng.piles.hand.size()
	peng.play_card(p_relay, peng.player_stats)
	_check("Relay draws two for an energy and leaves play",
		peng.energy == 1 and peng.piles.hand.size() == hand_before + 1
		and p_relay not in peng.piles.discard_pile)
	# Bay is bankable: it survives the end of the turn; an unplayed Harry would not.
	var spare_harry: CardData = _card_by_name(PetPool.build_cards(&"hound"), "Harry")
	peng.piles.hand.append(spare_harry)
	var plain := _neutral_attack("Plain Strike", 1, 6)
	peng.piles.hand.append(plain)
	peng.instant = true
	peng.end_player_turn()
	_check("at end of turn an unplayed Trick vanishes (not into the discard pile)",
		spare_harry not in peng.piles.hand and spare_harry not in peng.piles.discard_pile
		and spare_harry not in peng.piles.exhaust_pile)
	_check("a bankable Trick stays in hand across the turn", p_bay in peng.piles.hand)
	# (The next turn's draw may already have reshuffled it into the draw pile or the hand; what
	# matters is that an ordinary card is never lost the way a Trick is.)
	_check("an ordinary unplayed card is not lost the way a Trick is",
		plain in peng.piles.discard_pile or plain in peng.piles.hand or plain in peng.piles.draw_pile)
	peng.play_card(p_bay, enemy_stats)
	_check("Bay puts 2 Weak on its target and leaves play",
		enemy_stats.get_status_stacks(StatusEffects.WEAK) == 2 and p_bay not in peng.piles.hand
		and p_bay not in peng.piles.discard_pile)
	peng.free()

	# --- The hawk: the strike. The stoop goes through a guard, double while the hawk waits on.
	var heng := _consumable_engine()
	heng.change_energy(3)
	var hk := PetPool.build_cards(&"hawk")
	var k_wait: CardData = _card_by_name(hk, "Wait On")
	var k_stoop: CardData = _card_by_name(hk, "Stoop")
	var k_bind: CardData = _card_by_name(hk, "Bind")
	var k_throw: CardData = _card_by_name(hk, "Throw Up")
	heng.piles.hand.clear()
	for c in hk:
		heng.piles.hand.append(c)
	var guard := heng.enemies[0].stats
	guard.gain_block(10)
	var g_hp := guard.current_hp
	heng.play_card(k_stoop, guard)
	_check("Stoop ignores Block: 8 lands on HP through a guard of 10, which stays",
		g_hp - guard.current_hp == 8 and guard.block == 10 and heng.energy == 5)
	heng.play_card(k_wait, heng.player_stats)
	_check("Wait On is free and the hawk is waiting on",
		heng.energy == 5 and heng.has_flag(CardPool.HAWK_WAITING_ON))
	var spare_wait: CardData = _card_by_name(PetPool.build_cards(&"hawk"), "Wait On")
	heng.piles.hand.append(spare_wait)
	heng.play_card(spare_wait, heng.player_stats)
	_check("a second Wait On while one is up changes nothing",
		heng.has_flag(CardPool.HAWK_WAITING_ON) and heng.energy == 5)
	var spare_stoop: CardData = _card_by_name(PetPool.build_cards(&"hawk"), "Stoop")
	heng.piles.hand.append(spare_stoop)
	g_hp = guard.current_hp
	heng.play_card(spare_stoop, guard)
	_check("a Stoop while the hawk is waiting on lands 16 through the guard and spends the wait",
		g_hp - guard.current_hp == 16 and guard.block == 10
		and not heng.has_flag(CardPool.HAWK_WAITING_ON) and heng.energy == 4)
	g_hp = guard.current_hp
	heng.play_card(k_bind, guard)
	_check("Bind strips the guard and its 4 lands on HP",
		guard.block == 0 and g_hp - guard.current_hp == 4 and heng.energy == 3)
	g_hp = guard.current_hp
	heng.play_card(k_throw, guard)
	_check("Throw Up lands 5 and the hawk is waiting on again",
		g_hp - guard.current_hp == 5 and heng.has_flag(CardPool.HAWK_WAITING_ON) and heng.energy == 2)
	var fresh := _consumable_engine()
	_check("the wait does not carry between fights", not fresh.has_flag(CardPool.HAWK_WAITING_ON))
	fresh.free()
	heng.free()

	# --- The ferret: speed. It hurts nothing; the hand moves.
	var feng := _consumable_engine()
	var fr := PetPool.build_cards(&"ferret")
	var f_scurry: CardData = _card_by_name(fr, "Scurry")
	var f_filch: CardData = _card_by_name(fr, "Filch")
	var f_bolt: CardData = _card_by_name(fr, "Bolt")
	var f_dig: CardData = _card_by_name(fr, "Dig")
	feng.piles.hand.clear()
	for c in fr:
		feng.piles.hand.append(c)
	feng.piles.draw_pile.append(_neutral_attack("Deep", 1, 6))
	var thrown := _neutral_attack("Thrown Away", 1, 6)
	feng.piles.discard_pile.append(thrown)
	var quarry := feng.enemies[0].stats
	var q_hp := quarry.current_hp
	feng.play_card(f_filch, feng.player_stats)
	_check("Filch is free and gives an energy", feng.energy == 4)
	var f_before := feng.piles.hand.size()
	feng.play_card(f_scurry, feng.player_stats)
	_check("Scurry draws one for nothing", feng.energy == 4 and feng.piles.hand.size() == f_before)
	feng.play_card(f_bolt, quarry)
	_check("Bolt lays 2 Vulnerable for an energy",
		feng.energy == 3 and quarry.get_status_stacks(StatusEffects.VULNERABLE) == 2)
	feng.play_card(f_dig, feng.player_stats)
	_check("Dig brings the thrown-away card back up to hand for an energy",
		thrown in feng.piles.hand and thrown not in feng.piles.discard_pile and feng.energy == 2)
	_check("the ferret's four hurt nothing themselves", quarry.current_hp == q_hp)
	feng.free()
	RunManager.set_pet(&"hound")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 4242)
	_check("a new run begins with no companion", RunManager.pet_id == &"" and RunManager.get_pet() == null)
	_reset_consumable_state()


## The huntsman's node. The Master of Game is seated once on every Camelot act-1 map in
## the mid-act, as a scripted event node on no reserved node; the event sells every animal the
## keeper does not have at 75, a new one replaces the old, and leaving costs nothing.
func _test_master_of_game() -> void:
	_reset_consumable_state()
	var placed := 0
	var mid := true
	var clean := true
	for s in range(40):
		var rng := RandomNumberGenerator.new()
		rng.seed = 700 + s
		var map := MapGenerator.generate(rng, &"camelot", 1, 1.0, false)
		var found := 0
		for id in map.nodes:
			var n: MapNode = map.nodes[id]
			if n.scripted_event_id != MapGenerator.MASTER_OF_GAME_ID:
				continue
			found += 1
			if n.node_type != MapNode.NodeType.EVENT or n.quest_giver_id != &"" \
					or n.quest_payoff_id != &"":
				clean = false
			if n.floor_num < MapGenerator.HUNTSMAN_MIN_FLOOR \
					or n.floor_num > MapGenerator.HUNTSMAN_MAX_FLOOR:
				mid = false
		if found == 1:
			placed += 1
	_check("the Master of Game is seated exactly once on every seeded Camelot map (%d of 40)" % placed,
		placed == 40)
	_check("it sits mid-act, on an event node that is no quest node", mid and clean)

	var ev: EventData = SpecialEvents._build_master_of_game_event()
	var animals := 0
	var priced := true
	var leave: EventData.EventChoice = null
	for ch in ev.choices:
		if ch.grants_pet != &"":
			animals += 1
			if ch.gold_change != -75 or PetPool.get_pet(ch.grants_pet) == null:
				priced = false
		else:
			leave = ch
	_check("with no companion he offers all three animals at 75 each, and a leave",
		animals == 3 and priced and ev.choices.size() == 4 and leave != null
		and leave.gold_change == 0 and leave.grants_pet == &"")
	# The price is written once (PetPool.COMPANION_PRICE) and read by the three choices and the map's
	# tooltip; what a player reads is held here as literals, so a change to the constant that left a
	# line wrong would show.
	var said := {}
	var charges := true
	for ch in ev.choices:
		if ch.grants_pet != &"":
			said[ch.grants_pet] = ch.text
			charges = charges and ch.gold_change == -PetPool.COMPANION_PRICE
	_check("the three choices each charge the one companion price", charges and said.size() == 3)
	_check("the three choices read as they always have",
		said.get(&"hound") == "Take the hound. (75 gold)" and said.get(&"hawk") == "Take the hawk. (75 gold)"
		and said.get(&"ferret") == "Take the ferret. (75 gold)")
	var map_scene = load("res://scenes/map/map_scene.gd").new()
	var huntsman_node := MapNode.new()
	huntsman_node.node_type = MapNode.NodeType.EVENT
	huntsman_node.scripted_event_id = MapGenerator.MASTER_OF_GAME_ID
	var huntsman_btn: Button = map_scene._create_node_button(huntsman_node)
	_check("the map's tooltip for his node names the price as it always has",
		huntsman_btn.tooltip_text == "The Master of Game: a huntsman selling his lord's animals. A companion, 75 gold.")
	huntsman_btn.free()
	map_scene.free()
	RunManager.set_pet(&"hound")
	ev = SpecialEvents._build_master_of_game_event()
	var offered: Array[StringName] = []
	var hawk_choice: EventData.EventChoice = null
	for ch in ev.choices:
		if ch.grants_pet != &"":
			offered.append(ch.grants_pet)
		if ch.grants_pet == &"hawk":
			hawk_choice = ch
	_check("with the hound he offers only the hawk and the ferret, and says the hound stays fed",
		offered == [&"hawk", &"ferret"] and hawk_choice != null
		and hawk_choice.result_text.find("The Hound you came with") != -1
		and hawk_choice.result_text.find("see it fed") != -1)
	RunManager.gold = 100
	EventResolver.apply_effects(hawk_choice)
	_check("taking the hawk costs 75 and replaces the hound", RunManager.gold == 25
		and RunManager.pet_id == &"hawk")
	EventResolver.apply_effects(leave)
	_check("leaving them with him changes nothing", RunManager.gold == 25 and RunManager.pet_id == &"hawk")
	_reset_consumable_state()


## Both seats the generator fills on every Camelot act-1 map, swept over 300 seeds under each pledge
## setting the entry choice can leave: the neutral map, the court's and the folk's. A map that
## lacked either would be a silent gap, since the placers return without a word when no node
## qualifies.
func _test_act_one_seats_swept() -> void:
	var court := VNPool._court_config()
	var folk := VNPool._folk_config()
	var settings := [[1.0, false], [court.elite_frequency_mult, court.elite_weaken],
		[folk.elite_frequency_mult, folk.elite_weaken]]
	var maps := 0
	var no_huntsman := 0
	var no_record := 0
	for setting in settings:
		for s in range(300):
			var rng := RandomNumberGenerator.new()
			rng.seed = s
			var map := MapGenerator.generate(rng, &"camelot", 1, setting[0], setting[1])
			maps += 1
			var huntsman := false
			var record := false
			for id in map.nodes:
				var sid: StringName = map.nodes[id].scripted_event_id
				if sid == MapGenerator.MASTER_OF_GAME_ID:
					huntsman = true
				elif sid in MapGenerator.RECORD_SITE_IDS:
					record = true
			if not huntsman:
				no_huntsman += 1
			if not record:
				no_record += 1
	_check("every Camelot act-1 map seats the Master of Game and a record site (%d maps: %d without the one, %d without the other)"
		% [maps, no_huntsman, no_record], maps == 900 and no_huntsman == 0 and no_record == 0)


## The crossing's switch is off by default, and while it is off no map seats one, so no seed rolls a
## crossing in the game. The map is the same map either way, the seat aside.
func _test_crossing_switch() -> void:
	print("-- The crossing's switch --")
	_check("the crossing is switched off", not MapGenerator.crossing_enabled)
	var none_seated := true
	var same_map := true
	for s in range(20):
		var off_rng := RandomNumberGenerator.new()
		off_rng.seed = 900 + s
		var off_map := MapGenerator.generate(off_rng, &"camelot", 1)
		none_seated = none_seated and not _map_has_seat(off_map)
		MapGenerator.crossing_enabled = true
		var on_rng := RandomNumberGenerator.new()
		on_rng.seed = 900 + s
		var on_map := MapGenerator.generate(on_rng, &"camelot", 1)
		MapGenerator.crossing_enabled = false
		same_map = same_map and off_rng.state == on_rng.state and off_map.nodes.size() == on_map.nodes.size()
		for id in off_map.nodes:
			var a: MapNode = off_map.nodes[id]
			var b: MapNode = on_map.nodes[id]
			same_map = same_map and a.node_type == b.node_type and a.next_nodes == b.next_nodes \
				and a.scripted_event_id == b.scripted_event_id and a.quest_payoff_id == b.quest_payoff_id
	_check("with it off, no Camelot first map seats a crossing (20 seeds)", none_seated)
	_check("and each map is the one the switch on would roll, the seat aside", same_map)


## The crossing: one node on Camelot's first map, a far map of about five nodes, and a way back that
## puts everything where it was. tools/crossing_walk walks the same road through the real scenes.
func _test_crossing() -> void:
	print("-- The crossing --")
	_reset_consumable_state()

	# --- The seat ---
	var seated := 0
	var well_placed := true
	for s in range(20):
		var rng := RandomNumberGenerator.new()
		rng.seed = 900 + s
		var seat_map := MapGenerator.generate(rng, &"camelot", 1)
		var found := 0
		for id in seat_map.nodes:
			var n: MapNode = seat_map.nodes[id]
			if n.crossing_to == &"":
				continue
			found += 1
			if n.crossing_to != MapGenerator.CROSSING_REALM \
					or n.floor_num < MapGenerator.CROSSING_MIN_FLOOR or n.floor_num > MapGenerator.CROSSING_MAX_FLOOR \
					or n.node_type == MapNode.NodeType.BOSS or n.node_type == MapNode.NodeType.SWORD_IN_STONE \
					or n.quest_giver_id != &"" or n.quest_payoff_id != &"" or n.scripted_event_id != &"" \
					or n.next_nodes.is_empty() or seat_map.get_nodes_on_floor(n.floor_num).size() < 2:
				well_placed = false
		if found == 1:
			seated += 1
	_check("a crossing is seated exactly once on every Camelot first map (%d of 20)" % seated, seated == 20)
	_check("on floors 8 to 10, on an ordinary node nothing else claimed, with another way past it", well_placed)
	# Seed 7260 once had no free combat or event node on those floors, and so no crossing at all.
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 7260)
	var mystery_map := MapGenerator.generate(RngManager.map_rng, &"camelot", 1)
	var mystery_seat := -1
	for id in mystery_map.nodes:
		if mystery_map.nodes[id].crossing_to != &"":
			mystery_seat = id
	_check("a map with nothing plainer free seats it on a Mystery",
		mystery_seat != -1 and mystery_map.nodes[mystery_seat].node_type == MapNode.NodeType.MYSTERY)
	# Seed 22438 has no free Mystery either: elites, shops and rests only. It gives up an elite.
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 22438)
	var bare_map := MapGenerator.generate(RngManager.map_rng, &"camelot", 1)
	var bare_seat := -1
	for id in bare_map.nodes:
		if bare_map.nodes[id].crossing_to != &"":
			bare_seat = id
	_check("a map with no Mystery free gives up an elite, as a last resort",
		bare_seat != -1 and bare_map.nodes[bare_seat].node_type == MapNode.NodeType.ELITE)
	var plain_rng := RandomNumberGenerator.new()
	plain_rng.seed = 900
	_check("no other map has one", not _map_has_seat(MapGenerator.generate(plain_rng, &"camelot", 2))
		and not _map_has_seat(MapGenerator.generate(plain_rng, &"yggdrasil", 1)))

	# --- Setting out: what has to survive the trip ---
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 4259)
	var map := MapGenerator.generate(RngManager.map_rng, &"camelot", 1)
	RunManager.current_map = map
	var seat := -1
	for id in map.nodes:
		if map.nodes[id].crossing_to != &"":
			seat = id
	print("  (the ERROR lines in this block are crossings refused, on purpose)")
	_check("nobody crosses from off the map", not RunManager.cross_to(&"yggdrasil") and not RunManager.is_abroad())
	map.move_to(seat)
	_check("a realm with no far side cannot be crossed to", not RunManager.cross_to(&"journey_to_the_west"))
	_check("there is no way back when nobody left", not RunManager.return_from_crossing())
	RunManager.award_title(&"swords_bearer")
	RunManager.equip_title(0, &"swords_bearer")
	RunManager.add_consumable(ConsumablePool.get_consumable(&"relic_water"))
	RunManager.add_consumable(ConsumablePool.get_consumable(&"poisoned_chalice"))
	RunManager.arm_quest(MapGenerator.QUEST_ID)
	RunManager.set_realm_standing(&"camelot", 25)
	EnemyPool.get_elite_encounter()
	EnemyPool.get_combat_encounter(5)
	var home_config := RunManager.realm_config
	var quests_then := str(RunManager.active_quests)
	var last_key_then: String = EnemyPool._last_keys["camelot/base"]
	var bag_then: Array = EnemyPool._elite_bags["camelot/base"].duplicate()
	var map_rng_then: int = RngManager.map_rng.state
	var events_then := RunManager.ordinary_event_count
	var payoff_ahead := MapGenerator.quest_payoff_ahead(map, MapGenerator.QUEST_ID)

	# --- Across ---
	_check("stepping through lands on the far map", RunManager.cross_to(&"yggdrasil") and RunManager.is_abroad())
	var far: MapData = RunManager.current_map
	_check("the realm and route are the far side's, with the home map kept",
		RunManager.current_realm_id == &"yggdrasil" and RunManager.realm_config.route_id == RealmRoutes.BASE
		and RunManager.home_realm_id() == &"camelot" and RunManager.home_map() == map)
	_check("building the far map drew nothing from the run's map stream", RngManager.map_rng.state == map_rng_then)
	var way_back := -1
	var kinds := {}
	for id in far.nodes:
		if far.nodes[id].crossing_to != &"":
			way_back = id
		else:
			kinds[far.nodes[id].node_type] = true
	_check("it has about 5 nodes, no boss, no rest and no shop", far.nodes.size() == 5
		and not kinds.has(MapNode.NodeType.BOSS) and not kinds.has(MapNode.NodeType.REST) and not kinds.has(MapNode.NodeType.SHOP))
	_check("one way back, leading home", way_back != -1 and far.nodes[way_back].crossing_to == &"camelot")
	var from_landing := MapGenerator._reachable_from(far, far.starting_node_ids[0])
	_check("the road reaches the way back and no node is a dead end", from_landing.size() == 4
		and from_landing.has(way_back) and _dead_ends(far) == [way_back])
	_check("the arrival, the door and the mound are the authored events, and the gate is a fight",
		far.nodes[0].scripted_event_id == &"ygg_arrival" and far.nodes[1].scripted_event_id == &"ygg_door"
		and far.nodes[2].node_type == MapNode.NodeType.COMBAT and far.nodes[3].scripted_event_id == &"ygg_mound")
	var far_look: Dictionary = far.nodes[way_back].look()
	var slotted := MapGenerator.generate_edge(RandomNumberGenerator.new(), &"camelot", 9, false,
		[{"floor": 0, "column": 3, "type": MapNode.NodeType.EVENT, "next": [], "scripted": &"master_of_game"}])
	_check("an authored event in a slot stays an event on a route with no pool",
		slotted.nodes[0].node_type == MapNode.NodeType.EVENT and slotted.nodes[0].scripted_event_id == &"master_of_game")
	_check("each crossing wears the realm it opens on, and neither has a name",
		far_look == MapNode.CROSSING_LOOKS[&"camelot"] and map.nodes[seat].look() == MapNode.CROSSING_LOOKS[&"yggdrasil"]
		and far_look["name"] == "" and far_look["unnamed"] and far_look["glyph"] != map.nodes[seat].look()["glyph"])
	_check("a second jump is refused", not RunManager.cross_to(&"yggdrasil") and RunManager.current_map == far)

	# --- What the far side serves ---
	var depth: int = far.act_floor(far.nodes[0])
	_check("a far fight counts from just past the crossing", depth == map.nodes[seat].floor_num + 1)
	var gate := EnemyPool.get_combat_encounter(depth)
	_check("the fight at the gate is the þurs, and never Camelot's", gate.size() == 1 and gate[0].enemy_name == "Þurs")
	_check("the route has no elite and no boss, and names none", EnemyPool.get_elite_encounter().is_empty()
		and EnemyPool.get_boss().is_empty() and EnemyPool.boss_name(1) == "")
	_check("and no random event: everything out here is authored",
		not EventPool.has_events(RunManager.current_realm_id, RunManager.realm_config.route_id))
	_check("the home realm's encounter memory is untouched by the far fights",
		EnemyPool._last_keys["camelot/base"] == last_key_then and EnemyPool._elite_bags["camelot/base"] == bag_then)
	_check("a beat pinned at home neither fires nor counts abroad",
		RunManager.next_ordinary_event_script() == &"" and RunManager.ordinary_event_count == events_then)

	# --- The two holes, abroad ---
	_check("a hop is not a visit: the realm stays open to be sent to",
		not RunManager.has_visited_realm(&"yggdrasil") and RunManager.visited_realm_ids.size() == 1)
	_check("a realm title reads Degraded abroad, and its bonus stops escalating",
		RunManager.get_title_tier(&"swords_bearer") == TitleData.Tier.DEGRADED and not RunManager.title_damage_bonus_escalates())
	_check("a realm item stays in the pack", RunManager.has_consumable(&"relic_water"))
	_check("a quest item abroad still knows its payoff is ahead (this seed seats it past the crossing)",
		payoff_ahead and not RunManager.is_consumable_spent(RunManager.get_consumable_by_id(&"poisoned_chalice")))
	var carried := ConsumablePool.get_consumable(&"writ")
	RunManager.discard_consumable(RunManager.get_consumable_by_id(&"relic_water"))
	RunManager.add_consumable(carried)
	var standing_then := RunManager.get_realm_standing(&"camelot")
	RunManager.use_consumable_on_map(carried)
	_check("a standing item spent abroad moves the realm it came from",
		RunManager.get_realm_standing(&"camelot") == standing_then + carried.value
		and RunManager.get_realm_standing(&"yggdrasil") == 0)

	# --- The way back ---
	for id in [0, 1, 2, 3]:
		far.move_to(id)
	far.move_to(way_back)
	_check("the way back returns", RunManager.return_from_crossing() and not RunManager.is_abroad())
	_check("the same map, position and config come back, not copies",
		RunManager.current_map == map and map.current_node_id == seat and RunManager.realm_config == home_config)
	_check("the realm and route are home's", RunManager.current_realm_id == &"camelot"
		and RunManager.realm_config.route_id == RealmRoutes.BASE)
	_check("the road on from the crossing is open", map.get_available_next_ids() == map.nodes[seat].next_nodes
		and not map.get_available_next_ids().is_empty())
	_check("the quest state is as it was left", str(RunManager.active_quests) == quests_then)
	_check("the title comes home on its Returning tier", RunManager.get_title_tier(&"swords_bearer") == TitleData.Tier.RETURNING)
	_check("the trip is recorded for the beat to come", RunManager.last_crossing.get("from") == &"camelot"
		and RunManager.last_crossing.get("to") == &"yggdrasil" and RunManager.last_crossing.get("node_id") == seat
		and RunManager.last_crossing.get("floor") == map.nodes[seat].floor_num
		and RunManager.last_crossing.get("nodes_walked") == 5)

	# --- A run that ends abroad ---
	RunManager.cross_to(&"yggdrasil")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 4259)
	_check("a new run starts at home with no trip on record", not RunManager.is_abroad()
		and RunManager.current_realm_id == &"camelot" and RunManager.home_map() == null
		and RunManager.last_crossing.is_empty() and RunManager.visited_realm_ids.size() == 1)
	_check("and on the realm's first route", RunManager.realm_config.route_id == RealmRoutes.BASE)

	# start_run reset the run; restore the suite's baseline character + passion + encounter bag.
	EnemyPool.reset_encounter_state()
	_reset_consumable_state()
	RunManager.earned_title_ids.clear()
	RunManager.active_title_slots.assign([&"", &""])
	RunManager.relics.clear()


## The first config's edge: the hall under the root, a debt, and three ways to pay it.
func _test_yggdrasil_edge() -> void:
	print("-- Yggdrasil's edge --")
	_reset_consumable_state()
	RunManager.relics.clear()
	RunManager.realm_memory = {}
	var sets: Dictionary = load("res://scenes/combat/combat_scene.gd").SPRITE_SETS
	for e in [EnemyPool.thurs(), EnemyPool.wolf(), EnemyPool.haugbui()]:
		_check("%s stands on a real sprite slot, with moves" % e.enemy_name, sets.has(e.sprite_set) and not e.moves.is_empty())
	_check("the wolves are a pair, built for a second fight", EnemyPool._compose("wolves_farmyard", 1.0).size() == 2)
	var full := EnemyPool.get_haugbui()[0]
	var given := EnemyPool.get_haugbui(true)[0]
	_check("by gift he is the same man, shorter and Weak",
		given.enemy_name == full.enemy_name and given.max_health < full.max_health
		and given.starting_statuses.size() == 1 and given.starting_statuses[0][0] == StatusEffects.WEAK)

	var mound: EventData = SpecialEvents.build(&"ygg_mound")
	_check("with no relic to leave, the mound offers force, two gifts and your word", mound.choices.size() == 4)
	RunManager.relics.append(RelicPool.get_relic_by_name("Neve's Kit"))
	mound = SpecialEvents.build(&"ygg_mound")
	_check("carrying one, it names that relic as a gift", mound.choices.size() == 5
		and mound.choices[3].spends_relic == &"Neve's Kit" and mound.choices[3].text.contains("Neve's Kit"))
	_check("force and every gift start the guardian", mound.choices[0].starts_combat == &"haugbui_force"
		and mound.choices[1].starts_combat == &"haugbui_gift" and mound.choices[2].starts_combat == &"haugbui_gift"
		and mound.choices[3].starts_combat == &"haugbui_gift")
	var word: EventData.EventChoice = mound.choices[4]
	_check("your own word starts no fight and grants the title", word.starts_combat == &"" and word.awarded_title_id == &"guest_of_the_hall")
	_check("the realm remembers each way apart", mound.choices[0].remembered == &"oath_ring_force"
		and mound.choices[1].remembered == &"oath_ring_gift" and word.remembered == &"oath_ring_word")
	_check("force and gift both end in the ring",
		SpecialEvents.build(&"ygg_mound_broken").choices[0].granted_relic_id == &"The Oath-Ring"
		and SpecialEvents.build(&"ygg_mound_given").choices[0].granted_relic_id == &"The Oath-Ring"
		and RelicPool.get_relic_by_name("The Oath-Ring") != null)
	_check("a relic left behind is gone", RunManager.remove_relic("Neve's Kit") and not RunManager.has_relic("Neve's Kit")
		and not RunManager.remove_relic("Neve's Kit"))
	RunManager.current_realm_id = &"yggdrasil"
	RunManager.remember_in_realm(&"oath_ring_word")
	_check("what is remembered belongs to the realm it happened in", RunManager.realm_memory.get(&"yggdrasil") == &"oath_ring_word")
	RunManager.current_realm_id = &"camelot"

	# No line out here may name the way the keeper came. Names of the realm's own, no one's rot.
	var lines: PackedStringArray = []
	for id in [&"ygg_arrival", &"ygg_door", &"ygg_mound", &"ygg_mound_broken", &"ygg_mound_given"]:
		var ev: EventData = SpecialEvents.build(id)
		lines.append_array([ev.event_name, ev.description])
		for c in ev.choices:
			lines.append_array([c.text, c.result_text])
	var loose := 0
	for line in lines:
		var low: String = line.to_lower()
		for word_out in ["crossing", "portal", "chaos", "thin place", "rift", "camelot", "fable", "keeper"]:
			if low.contains(word_out):
				loose += 1
	_check("no line out here names the way in, or anywhere else (%d lines)" % lines.size(), loose == 0)

	# --- What the ring does ---
	var eng := CombatEngine.new()
	add_child(eng)
	eng.start_combat([], 50, 50, [_dummy_attacker()])
	eng.apply_block(eng.player_stats, 8)
	eng.apply_block(eng.player_stats, 5)
	eng.strip_block(eng.player_stats)
	_check("without the ring a strip takes all of it", eng.player_stats.block == 0)
	eng.free()
	RunManager.relics.append(RelicPool.get_relic_by_name("The Oath-Ring"))
	eng = CombatEngine.new()
	add_child(eng)
	eng.start_combat([], 50, 50, [_dummy_attacker()])
	eng.apply_block(eng.player_stats, 8)
	eng.apply_block(eng.player_stats, 5)
	eng.strip_block(eng.player_stats)
	_check("with the ring a strip leaves the first Block gained", eng.player_stats.block == 8)
	eng.strip_block(eng.player_stats)
	_check("and a second strip takes no more", eng.player_stats.block == 8)
	eng.free()
	RunManager.relics.clear()
	RunManager.realm_memory = {}
	_reset_consumable_state()


## The title rule across a crossing: a realm title degrades going out and comes home on its Returning
## tier, with the shipped names, and no fresh grant. Its wording moves with the tier and its look never
## does, since greying a title would put the rot's idiom on the keeper's own record.
func _test_title_round_trip() -> void:
	print("-- Titles across a crossing --")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 4259)
	var map := MapGenerator.generate(RngManager.map_rng, &"camelot", 1)
	RunManager.current_map = map
	for id in map.nodes:
		if map.nodes[id].crossing_to != &"":
			map.move_to(id)
	RunManager.award_title(&"camelots_champion")
	RunManager.award_title(&"swords_bearer")
	RunManager.award_title(&"the_merciful")
	RunManager.equip_title(0, &"camelots_champion")
	RunManager.equip_title(1, &"swords_bearer")
	var champion: TitleData = TitlePool.get_title(&"camelots_champion")
	var bearer: TitleData = TitlePool.get_title(&"swords_bearer")
	var home_hp := RunManager.max_hp
	var look_home: Array = _title_card_look(&"camelots_champion")
	_check("at home a realm title reads as itself", _title_card_words(&"camelots_champion") == champion.original_name
		and RunManager.get_title_tier(&"swords_bearer") == TitleData.Tier.ORIGINAL)

	var grants := [0]
	var on_grant := func(_id): grants[0] += 1
	Events.title_earned.connect(on_grant)
	RunManager.cross_to(&"yggdrasil")
	_check("abroad it degrades, in its own shipped words",
		RunManager.get_title_tier(&"camelots_champion") == TitleData.Tier.DEGRADED
		and _title_card_words(&"camelots_champion") == champion.degraded_name
		and _title_card_words(&"swords_bearer") == bearer.degraded_name)
	_check("its value moves with the tier", RunManager.max_hp == home_hp - champion.original_value + champion.degraded_value)
	_check("the wording changed and the image did not", _title_card_look(&"camelots_champion") == look_home)
	_check("a personality title does not care where you stand",
		RunManager.get_title_tier(&"the_merciful") == TitleData.Tier.ORIGINAL)
	RunManager.award_title(&"guest_of_the_hall")
	var guest: TitleData = TitlePool.get_title(&"guest_of_the_hall")
	_check("a title earned out here is at home out here", RunManager.get_title_tier(&"guest_of_the_hall") == TitleData.Tier.ORIGINAL
		and _title_card_words(&"guest_of_the_hall") == "Guest of the Hall")
	var look_guest: Array = _title_card_look(&"guest_of_the_hall")
	grants[0] = 0

	RunManager.return_from_crossing()
	_check("back home it regrades on the shipped Returning tier",
		RunManager.get_title_tier(&"camelots_champion") == TitleData.Tier.RETURNING
		and _title_card_words(&"camelots_champion") == "Returned Champion"
		and _title_card_words(&"swords_bearer") == "Returned Bearer")
	_check("its value follows", RunManager.max_hp == home_hp - champion.original_value + champion.returning_value)
	_check("the image never moved", _title_card_look(&"camelots_champion") == look_home)
	_check("and coming home is not a fresh grant", grants[0] == 0)
	_check("the title earned abroad now reads abroad", RunManager.get_title_tier(&"guest_of_the_hall") == TitleData.Tier.DEGRADED
		and _title_card_words(&"guest_of_the_hall") == guest.degraded_name and _title_card_look(&"guest_of_the_hall") == look_guest)
	Events.title_earned.disconnect(on_grant)
	RunManager.mark_title_reclaimed(&"camelots_champion")
	_check("a reclamation still brings a title back whole", RunManager.get_title_tier(&"camelots_champion") == TitleData.Tier.ORIGINAL)

	# What the guest's title keeps from a strip moves with its tier, as any title's value does.
	RunManager.equip_title(0, &"guest_of_the_hall")
	var eng := CombatEngine.new()
	add_child(eng)
	eng.start_combat([], 50, 50, [_dummy_attacker()])
	eng.apply_block(eng.player_stats, 8)
	eng.strip_block(eng.player_stats)
	_check("abroad the guest keeps a quarter of the first Block from a strip", eng.player_stats.block == 8 * guest.degraded_value / 100)
	eng.free()

	# start_run reset the run; restore the suite's baseline.
	EnemyPool.reset_encounter_state()
	_reset_consumable_state()
	RunManager.earned_title_ids.clear()
	RunManager.active_title_slots.assign([&"", &""])
	RunManager._title_applied_max_hp_bonus = 0
	RunManager.relics.clear()


## A title card as the map's popup builds it, equipped. Its name label is the card's first line.
func _title_card_label(id: StringName) -> Array:
	var scene = load("res://scenes/map/map_scene.gd").new()
	var panel: PanelContainer = scene._build_title_card_for_id(id, true)
	var label: Label = panel.get_child(0).get_child(0)
	var style: StyleBoxFlat = panel.get_theme_stylebox("panel")
	var out := [label.text, style.bg_color, style.border_color, label.get_theme_color("font_color")]
	panel.free()
	scene.free()
	return out


func _title_card_words(id: StringName) -> String:
	return _title_card_label(id)[0]


func _title_card_look(id: StringName) -> Array:
	return _title_card_label(id).slice(1)


func _map_has_seat(map: MapData) -> bool:
	for id in map.nodes:
		if map.nodes[id].crossing_to != &"":
			return true
	return false


## Nodes with nowhere onward.
func _dead_ends(map: MapData) -> Array:
	var out := []
	for id in map.nodes:
		if map.nodes[id].next_nodes.is_empty():
			out.append(id)
	return out


## The node painter, the map peek and the legend all read MapNode.look(), so what it returns is
## what the player can see. A payoff must be indistinguishable until armed.
func _test_map_node_looks() -> void:
	print("-- Map node looks --")
	var plain := MapNode.new()
	plain.node_type = MapNode.NodeType.COMBAT
	var payoff := MapNode.new()
	payoff.node_type = MapNode.NodeType.COMBAT
	payoff.quest_payoff_id = &"raiders"
	_check("an unarmed payoff reads as the ordinary node it sits on", payoff.look(false) == plain.look(false))
	_check("an armed payoff reads as the quest mark", payoff.look(true) == MapNode.QUEST_MARK_LOOK)
	_check("arming means nothing on a node with no payoff", plain.look(true) == plain.look(false))
	var giver := MapNode.new()
	giver.node_type = MapNode.NodeType.EVENT
	giver.quest_giver_id = &"raiders"
	_check("a quest giver reads as an ordinary event", giver.look() == MapNode.TYPE_LOOKS[MapNode.NodeType.EVENT])
	var huntsman := MapNode.new()
	huntsman.node_type = MapNode.NodeType.EVENT
	huntsman.scripted_event_id = MapGenerator.MASTER_OF_GAME_ID
	_check("the Master of Game shows as itself", huntsman.look()["glyph"] == "♞")
	var elite := MapNode.new()
	elite.node_type = MapNode.NodeType.ELITE
	elite.weakened = true
	_check("a weakened elite has its own drained look", elite.look() == MapNode.WEAKENED_ELITE_LOOK)
	var elite_look: Dictionary = MapNode.TYPE_LOOKS[MapNode.NodeType.ELITE]
	var huntsman_look := huntsman.look()
	_check("elites and the Master of Game stay lit while out of reach, drawn larger than an ordinary mark",
		elite_look.get("lit", false) and huntsman_look.get("lit", false)
		and elite_look.get("font", 20) > 20 and huntsman_look.get("font", 20) > 20
		and not elite_look.get("landmark", false) and not huntsman_look.get("landmark", false))
	for id in MapGenerator.RECORD_SITE_IDS:
		_check("record site %s has a look" % id, MapNode.SCRIPTED_LOOKS.has(id))
	var crossing := MapNode.new()
	crossing.node_type = MapNode.NodeType.COMBAT
	crossing.crossing_to = MapGenerator.CROSSING_REALM
	_check("a crossing wears the realm it opens on over the node it sits on, and has no name",
		crossing.look() == MapNode.CROSSING_LOOKS[MapGenerator.CROSSING_REALM]
		and crossing.look()["name"] == "" and crossing.look()["unnamed"] and crossing.look()["landmark"])


## The map's background colour is the window's clear colour, not an opaque full-screen layer filled
## over it: the layers under the horizon are the motif and the dawn glow, both translucent, and the
## clear colour goes back to what it was when the map leaves the tree.
func _test_map_backdrop() -> void:
	print("-- Map backdrop --")
	NodeFace.prime_for_map()
	if not NodeFace.is_settled():
		await NodeFace.settled
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 424242)
	var before: Color = RenderingServer.get_default_clear_color()
	var scene = load("res://scenes/map/map_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	var accent: Color = RunManager.get_current_realm().get_accent_for_act(RunManager.current_act)
	var want: Color = Color(0.07, 0.06, 0.15).lerp(accent, 0.14).darkened(0.45)
	_check("the map's background colour is the clear colour", RenderingServer.get_default_clear_color() == want)
	var opaque_fills := 0
	var layers_under_horizon := 0
	for child in scene.get_children():
		if child is TextureRect:
			break
		if child is ColorRect:
			layers_under_horizon += 1
			if child.material == null and child.color.a >= 1.0:
				opaque_fills += 1
	_check("no opaque full-screen fill sits under the motif", opaque_fills == 0)
	_check("Camelot's map draws only its motif and its dawn glow under the horizon", layers_under_horizon == 2)
	# The moon's texture depends on its radius alone, so it is built once and handed back: the same
	# object each time, and the same bytes a fresh build gives.
	var map_script = load("res://scenes/map/map_scene.gd")
	var moon_a: Texture2D = map_script._moon_texture(160)
	var moon_b: Texture2D = map_script._moon_texture(160)
	_check("the moon's texture is built once and handed back", moon_a == moon_b)
	_check("a moon of another radius is its own texture", map_script._moon_texture(100) != moon_a)
	var fresh: Texture2D = map_script._make_moon_texture(160)
	_check("the cached moon is the picture a fresh build draws", fresh != moon_a
		and moon_a.get_size() == fresh.get_size()
		and moon_a.get_image().get_data() == fresh.get_image().get_data())
	var hung_moons := 0
	for child in scene.get_children():
		if child is TextureRect and child.texture == moon_a:
			hung_moons += 1
	var moon_realm: bool = RunManager.get_current_realm().sky_body == RealmData.SkyBody.MOON
	_check("a map under a moon realm hangs the cached moon, and any other hangs none",
		hung_moons == (1 if moon_realm else 0))
	get_tree().root.remove_child(scene)
	scene.free()
	_check("the clear colour goes back when the map leaves", RenderingServer.get_default_clear_color() == before)


## The map's flourishes are presentation: however one ends, the map is left at rest, showing what the
## run says is true. A click carried over from the last screen cannot skip one, the pledge's reveal
## plays out the first time it is shown, and the click that does hurry one is used up, so it cannot
## also land on a node.
func _test_map_flourish() -> void:
	print("-- Map flourish --")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 424242)
	RunManager.realm_config.elite_frequency_mult = 1.4
	RunManager.current_map = null
	var scene = load("res://scenes/map/map_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	var map: MapData = RunManager.current_map
	var at_rest: int = scene.map_canvas.get_child_count()
	_check("a pledge changes nodes to show", not map.pledge_changes.is_empty())
	for id in map.pledge_changes:
		_check("a changed node keeps its old look until the ink reaches it",
			scene.node_buttons[id].get_meta("look") == MapNode.TYPE_LOOKS[MapNode.NodeType.COMBAT])
	_check("a flourish holds the map from its first frame", scene._pledge_anim_active)
	for i in 3:
		await get_tree().process_frame
	_check("the rewrite plays on a pledged map", scene._flourish != null)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	scene._input(click)
	_check("a click in the grace does not skip the flourish", scene._flourish != null)
	scene._flourish.advance_to(MapFlourish.HURRY_AFTER)
	scene._input(click)
	_check("a click after the grace does not skip the pledge's first showing", scene._flourish != null)
	# One move: the view climbs the map, with no zoom and no sideways pan, and every changed node
	# changes once it has come into sight under the header.
	var fl: MapFlourish = scene._flourish
	var view: ScrollContainer = scene.scroll_container
	var in_sight := true
	for id in map.pledge_changes:
		var y: float = scene._get_node_center(map.nodes[id]).y
		var on_screen: float = y - fl.rest_scroll() + fl.lift_at(fl.time_to_climb(fl.front_from() - y))
		in_sight = in_sight and on_screen >= 160.0 and on_screen <= view.size.y - scene.NODE_SIZE / 2.0
	_check("each changed node changes once it is in sight, under the header", in_sight)
	_check("the climb starts where the map rests", fl.rest_scroll() == float(view.scroll_vertical))
	_check("the climb reaches the top of the map", is_equal_approx(fl.lift_at(fl.climb_time()), fl.lift_max()))
	var climbed := false
	var flat := true
	# The span is 1.6 seconds of the flourish's own time from here (its age), not of the clock.
	var span_end: float = fl.age() + 1.6
	var cap := Time.get_ticks_msec() + WAIT_CAP_MSEC
	while scene._flourish != null and scene._flourish.age() < span_end and Time.get_ticks_msec() < cap:
		await get_tree().process_frame
		climbed = climbed or scene.map_canvas.position.y > 1.0
		flat = flat and scene.map_canvas.scale == Vector2.ONE and scene.map_canvas.position.x == 0.0
	_check("the reveal climbs the map", climbed)
	_check("the view only climbs: no zoom, no pan", flat)
	# The replay has been seen, so it can be hurried, and the map is left at rest however it ends.
	scene._prime_pledge_changes()
	for i in 3:
		await get_tree().process_frame
	_check("the rewrite replays", scene._flourish != null)
	scene._flourish.advance_to(MapFlourish.HURRY_AFTER)
	scene._input(click)
	_check("a click after the grace hurries the replay", scene._flourish == null)
	_check("the hurrying click is used up", get_viewport().is_input_handled())
	await get_tree().process_frame
	_check_map_at_rest(scene, at_rest, "hurried rewrite")

	var giver := -1
	var payoff := -1
	for id in map.nodes:
		if map.nodes[id].quest_giver_id == &"raiders":
			giver = id
		if map.nodes[id].quest_payoff_id == &"raiders":
			payoff = id
	var road := map.road_between(giver, payoff)
	var walkable := road.size() >= 2 and road[0] == giver and road[road.size() - 1] == payoff
	for i in road.size() - 1:
		walkable = walkable and map.nodes[road[i]].next_nodes.has(road[i + 1])
	_check("the road to a quest is one the player can walk", walkable)
	_check("no road runs back down the map", map.road_between(payoff, giver).is_empty())
	var from_start := map.road_between(-1, payoff)
	_check("before entering the map, a road starts on the opening row",
		from_start.size() >= 2 and map.starting_node_ids.has(from_start[0]))

	scene.queue_free()
	await get_tree().process_frame
	map.move_to(giver)
	RunManager.arm_quest(&"raiders")
	scene = load("res://scenes/map/map_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	_check("an armed payoff keeps its ordinary look until the glyph lands",
		scene.node_buttons[payoff].get_meta("look") == map.nodes[payoff].look(false))
	for i in 3:
		await get_tree().process_frame
	_check("the mark plays on returning armed", scene._flourish != null)
	_check("the mark plays once", RunManager.first_unrevealed_quest() == &"")
	# The same climb: the line's head stays in sight as the view goes up with it.
	var mark_view: ScrollContainer = scene.scroll_container
	var head_seen := true
	var inked := false
	# The span is 1.2 seconds of the flourish's own time from here (its age), not of the clock.
	var mark_end: float = scene._flourish.age() + 1.2
	var mark_cap := Time.get_ticks_msec() + WAIT_CAP_MSEC
	while scene._flourish != null and scene._flourish.age() < mark_end and Time.get_ticks_msec() < mark_cap:
		await get_tree().process_frame
		if scene._flourish == null:
			break
		var line: Line2D = scene._flourish.line_core()
		if line != null and line.points.size() > 1:
			inked = true
			var head_y: float = line.points[line.points.size() - 1].y - mark_view.scroll_vertical + scene.map_canvas.position.y
			head_seen = head_seen and head_y >= 150.0 and head_y <= mark_view.size.y
		head_seen = head_seen and scene.map_canvas.scale == Vector2.ONE
	_check("the quest's line is inked in sight as the map climbs", inked and head_seen)
	if scene._flourish != null:
		scene._flourish.finish_now()
	await get_tree().process_frame
	_check_map_at_rest(scene, at_rest, "hurried mark")
	_check("a hurried mark still shows its glyph", scene.node_buttons[payoff].get_meta("look") == MapNode.QUEST_MARK_LOOK)
	var shown := ""
	for child in scene.get_children():
		if child is CenterContainer and child.get_child(0) is Label:
			shown = child.get_child(0).text
	_check("a hurried mark still brings up the objective, in the toast's own words",
		shown.replace("\n", " ") == scene._quest_reveal_toast(&"raiders"))
	scene.queue_free()
	await get_tree().process_frame
	RunManager.current_map = null


## R5b: a single-target card plays on the release, a hover note lingers, a relic's keywords have notes,
## and the Realm Shade's Unwrite says what it does and shows the card landing.
func _test_r5b_fixes() -> void:
	print("-- R5b: release to play, linger, relic keywords, Unwrite --")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 515151)
	RunManager.pending_enemies.clear()
	RunManager.pending_enemies.append(EnemyPool.realm_shade())
	RunManager.pending_enemies.append(EnemyPool.realm_shade())
	var scene = load("res://scenes/combat/combat_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	for i in 4:
		await get_tree().process_frame
	var eng: CombatEngine = scene.combat_engine
	var single := _neutral_attack("Probe", 0, 6)
	var sweep := _neutral_attack("Sweep Probe", 0, 4)
	sweep.target_type = CardData.TargetType.ALL_ENEMIES
	var shield := CardData.new()
	shield.card_name = "Shield Probe"
	shield.energy_cost = 0
	shield.card_type = CardData.CardType.SKILL
	shield.target_type = CardData.TargetType.SELF
	var block := BlockEffect.new()
	block.value = 3
	shield.effects.append(block)

	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(500, 700)
	press.global_position = press.position
	var off_stage := Vector2(300.0, scene._player_bar.global_position.y + 40.0)

	# Two enemies standing, then one: the press only lifts the card.
	for stand in 2:
		var label := "two enemies" if stand == 0 else "one enemy"
		if stand == 1:
			eng.enemies[1].stats.current_hp = 0
		eng.piles.hand.clear()
		var card := single.duplicate_card()
		var other := single.duplicate_card()
		eng.piles.hand.append(card)
		eng.piles.hand.append(other)
		scene._refresh_ui()
		var target: EnemyCombatState = eng.enemies[0]
		var centre: Vector2 = scene.enemy_nodes[target].get_global_rect().get_center()
		scene._on_card_input(press, card)
		_check("%s: the press lifts a single-target card and plays nothing" % label,
			scene._dragging_card == card and card in eng.piles.hand)
		var hint: Label = scene._drag_hint
		var low_rect: Rect2 = scene._drag_panel.get_global_rect()
		var low_hint := Rect2(scene._drag_hint_pos(), hint.get_minimum_size())
		_check("%s: held low in the hand, the hint still clears the card" % label, not low_hint.intersects(low_rect))
		scene._drag_panel.global_position = scene._drag_card_pos(centre)  # as the pointer rides it up to the stage
		var held_rect: Rect2 = scene._drag_panel.get_global_rect()
		var hint_rect := Rect2(scene._drag_hint_pos(), hint.get_minimum_size())
		_check("%s: the cancel hint sits under the held card, clear of it, on a box of its own" % label,
			hint_rect.position.y >= held_rect.end.y and not hint_rect.intersects(held_rect)
			and hint.get_theme_stylebox("normal") is StyleBoxFlat
			and absf(hint_rect.get_center().x - held_rect.get_center().x) < 1.0)
		scene._complete_drag(centre)
		_check("%s: the release over an enemy plays it" % label,
			not (card in eng.piles.hand) and scene._dragging_card == null)
		scene._on_card_input(press, other)
		scene._complete_drag(off_stage)
		_check("%s: a release away from the enemies puts it back" % label,
			other in eng.piles.hand and scene._dragging_card == null)
		scene._on_card_input(press, other)
		var right := InputEventMouseButton.new()
		right.button_index = MOUSE_BUTTON_RIGHT
		right.pressed = true
		scene._input(right)
		_check("%s: a right-click puts it back" % label,
			other in eng.piles.hand and scene._dragging_card == null)

	# A card that hits everything, and one that needs no target, play on the press as before.
	var all_card := sweep.duplicate_card()
	var self_card := shield.duplicate_card()
	eng.piles.hand.clear()
	eng.piles.hand.append(all_card)
	eng.piles.hand.append(self_card)
	scene._refresh_ui()
	scene._on_card_input(press, all_card)
	_check("an all-enemies card still plays on the press",
		not (all_card in eng.piles.hand) and scene._dragging_card == null)
	scene._on_card_input(press, self_card)
	_check("a card with no target still plays on the press",
		not (self_card in eng.piles.hand) and scene._dragging_card == null)

	# The Shade's Unwrite says what it does, and the blank card's landing is announced.
	var unwrite: EnemyMove = null
	var strike: EnemyMove = null
	for move in EnemyPool.realm_shade().moves:
		if move.move_name == "Unwrite":
			unwrite = move
		elif move.move_name == "Fade Strike":
			strike = move
	var combat_script: GDScript = load("res://scenes/combat/combat_scene.gd")
	var tip: String = combat_script.added_card_tooltip(unwrite)
	_check("the Unwrite note names the card and the pile", tip.find("Unwritten") != -1 and tip.find("draw pile") != -1)
	_check("it names the card with the right article, and leaves what the card does to the face shown beside the note",
		tip.find("an Unwritten card") != -1 and tip.find("cannot be played") == -1)
	_check("a move that adds no card has no such note", combat_script.added_card_tooltip(strike) == "")
	var added: CardData = combat_script.added_card_of(unwrite)
	_check("the intent reads the card's name beside the skull", added != null and added.card_name == "Unwritten")
	var seen: Array = []
	var on_added := func(c: CardData, to_discard: bool) -> void: seen.append([c.card_name, to_discard])
	Events.card_added.connect(on_added)
	var draw_before: int = eng.piles.draw_pile.size()
	unwrite.effects[0].apply(eng.enemies[0].stats, eng.player_stats, eng)
	Events.card_added.disconnect(on_added)
	_check("the card landing is announced once, into the draw pile",
		seen.size() == 1 and seen[0][0] == "Unwritten" and seen[0][1] == false
		and eng.piles.draw_pile.size() == draw_before + 1)
	scene.queue_free()
	await get_tree().process_frame

	# The hover linger is a pure function of the time since the pointer left.
	_check("a note holds just after the pointer leaves", HoverNote.linger_holds(0.0) and HoverNote.linger_holds(1.9))
	_check("and goes once the linger has passed",
		not HoverNote.linger_holds(HoverNote.LINGER_SEC) and not HoverNote.linger_holds(30.0))
	_check("the linger is about two seconds", HoverNote.LINGER_SEC >= 1.5 and HoverNote.LINGER_SEC <= 2.5)
	var host := Control.new()
	host.size = Vector2(1920, 1080)
	add_child(host)
	var note := HoverNote.new()
	host.add_child(note)
	var chip := PanelContainer.new()
	chip.position = Vector2(100, 100)
	chip.size = Vector2(80, 30)
	host.add_child(chip)
	HoverNote.mark(chip, "Weak 2", "Deal 25% less attack damage.")
	note._show_for(chip)
	_check("a hover note is up", note.shown_title() == "Weak 2")
	var chip_below := PanelContainer.new()
	chip_below.position = Vector2(400, 300)
	chip_below.size = Vector2(200, 120)
	host.add_child(chip_below)
	HoverNote.mark(chip_below, "Iron Quill", "Strength: Deal additional damage equal to stacks.", "Keywords", "", false, true)
	note._show_for(chip_below)
	_check("a note marked to sit below goes under its control, not over it",
		note._panel.position.y >= chip_below.get_global_rect().end.y)
	note._show_for(chip)
	var away := InputEventMouseButton.new()
	away.button_index = MOUSE_BUTTON_LEFT
	away.pressed = true
	away.position = Vector2(900, 900)
	note._input(away)
	_check("a click elsewhere ends a lingering note at once", note.shown_title() == "")
	note._show_for(chip)
	note.dismiss()
	_check("a scene's dismiss ends it at once", note.shown_title() == "")
	host.free()

	# Every keyword a relic's words name has a note, and a relic naming none is left unmarked.
	var pools: Array = [RelicPool._build_pool(), RelicPool._build_woken_pool(), RelicPool._build_quest_pool(),
		RelicPool._build_bram_pool(), RelicPool._build_neve_pool()]
	var missing: Array = []
	var relics_seen := 0
	var with_keywords := 0
	var vocab: Array = RelicKeywords.vocabulary()
	for pool in pools:
		for relic in pool:
			relics_seen += 1
			var words := PackedStringArray()
			for word in relic.description.split(" ", false):
				words.append(word.strip_edges().trim_suffix(".").trim_suffix(",").trim_suffix(";"))
			var noted: Array = []
			for entry in RelicKeywords.for_relic(relic):
				noted.append(entry["name"])
			if not noted.is_empty():
				with_keywords += 1
			for entry in vocab:
				if entry["name"] in words and not (entry["name"] in noted):
					missing.append("%s: %s" % [relic.relic_name, entry["name"]])
	if not missing.is_empty():
		print("    missing: ", missing)
	_check("every keyword named in a relic's description has a note (%d relics, %d with keywords)" % [relics_seen, with_keywords],
		missing.is_empty() and relics_seen > 40 and with_keywords > 5)
	var margin: RelicData = RelicPool.get_relic_by_name("Ruled Margin")
	var margin_words: Array = []
	for entry in RelicKeywords.for_relic(margin):
		margin_words.append(entry["name"])
	_check("Ruled Margin's hover explains Poise", "Poise" in margin_words
		and RelicKeywords.body_for(margin).find("Gain additional block") != -1)
	var plain := RelicData.new()
	plain.relic_name = "Plain"
	plain.description = "Heal 6 HP after each combat. Weakness is not a keyword."
	var unmarked := Control.new()
	RelicKeywords.mark(unmarked, plain)
	_check("a relic naming no keyword is left unmarked, and Weakness is not Weak",
		not unmarked.is_in_group(HoverNote.GROUP) and RelicKeywords.for_relic(plain).is_empty())
	unmarked.free()
	var marked := Control.new()
	RelicKeywords.mark(marked, margin)
	_check("a relic that names one is marked with its keywords", marked.is_in_group(HoverNote.GROUP))
	marked.free()
	_check("the empty pack slot's note is one sentence",
		not FileAccess.get_file_as_string("res://scripts/ui/consumable_bar.gd").contains("nothing widens"))


## The glossary owns every term's words, read from where each is defined: the status registry lists
## every status once, the glossary has each with the registry's own words, and the two readers that
## existed before it (the relic notes, the card inspect's keyword list) give exactly what they gave,
## for every relic and every card. The old logic is kept below as the reference.
func _test_glossary() -> void:
	print("-- The glossary --")
	var ten: Array = [StatusEffects.VULNERABLE, StatusEffects.WEAK, StatusEffects.STRENGTH,
		StatusEffects.POISON, StatusEffects.DEXTERITY, StatusEffects.INTANGIBLE,
		StatusEffects.STUN, StatusEffects.CHILLED, StatusEffects.ENRAGED, StatusEffects.ZEALOTRY]
	var registry_names := {}
	for status in StatusEffects.ALL:
		registry_names[status.effect_name] = true
	_check("the registry list holds the ten statuses, each once, in the order they are made",
		StatusEffects.ALL.size() == 10 and registry_names.size() == 10
		and Array(StatusEffects.ALL) == ten)

	var same_words := true
	for status in StatusEffects.ALL:
		var entry: Dictionary = Glossary.find(status.effect_name)
		if entry.is_empty() or entry["text"] != status.description or entry["kind"] != status.kind_label() \
				or entry["aside"] != status.decay_note():
			same_words = false
	_check("the glossary has each status, with the registry's own words, tag and fade line", same_words
		and Glossary.statuses().size() == 10)
	_check("the glossary has Block, Exhaust and Trick, and not a word that only looks like a status",
		Glossary.has("Block") and Glossary.has("Exhaust") and Glossary.has("Trick")
		and not Glossary.has("Weakness"))
	_check("Exhaust's words are the card's own reminder, read",
		Glossary.exhaust()["text"] == CardData.EXHAUST_REMINDER)
	var stays := CardData.new()
	stays.trick = true
	stays.retain = true
	var leaves := CardData.new()
	leaves.trick = true
	_check("Trick's words come from the card: one that stays says so, one that leaves says so",
		Glossary.trick(stays)["text"] == stays.trick_reminder()
		and Glossary.trick(leaves)["text"] == leaves.trick_reminder()
		and Glossary.trick(stays)["text"] != Glossary.trick(leaves)["text"])

	_check("the relic vocabulary is the ten statuses as listed, then Block, as it was",
		RelicKeywords.vocabulary() == _old_vocabulary())

	var relic_pools: Array = [RelicPool._build_pool(), RelicPool._build_woken_pool(),
		RelicPool._build_quest_pool(), RelicPool._build_bram_pool(), RelicPool._build_neve_pool()]
	var relic_drift: Array = []
	var relics_seen := 0
	var relics_noted := 0
	for pool in relic_pools:
		for relic in pool:
			relics_seen += 1
			var before: Array = _old_in_text(relic.description)
			if not before.is_empty():
				relics_noted += 1
			var lines: PackedStringArray = []
			for entry in before:
				lines.append("%s: %s" % [entry["name"], entry["text"]])
			if RelicKeywords.for_relic(relic) != before or RelicKeywords.body_for(relic) != "\n".join(lines):
				relic_drift.append(relic.relic_name)
	if not relic_drift.is_empty():
		print("    relics that read differently: ", relic_drift)
	_check("every relic's keywords and note body read as they did (%d relics, %d with keywords)" % [relics_seen, relics_noted],
		relic_drift.is_empty() and relics_seen > 40 and relics_noted > 5)

	var card_drift: Array = []
	var cards_seen := 0
	var cards_noted := 0
	for card in _glossary_cards():
		for variant in [card, _upgraded_copy(card)]:
			cards_seen += 1
			var before: Array = _old_keywords(variant)
			if not before.is_empty():
				cards_noted += 1
			if CardInspect._keywords(variant) != before or Glossary.for_card(variant) != before:
				card_drift.append(variant.card_name)
	if not card_drift.is_empty():
		print("    cards that read differently: ", card_drift)
	_check("every card's keyword list reads as it did, base and upgraded (%d cards, %d with keywords)" % [cards_seen, cards_noted],
		card_drift.is_empty() and cards_seen > 100 and cards_noted > 20)

	_glossary_gather()


## A copy of `card` upgraded, so the face an upgraded card shows is read as well.
func _upgraded_copy(card: CardData) -> CardData:
	var copy := card.duplicate_card()
	copy.upgrade_card()
	return copy


## Every card a run can hold or be given, as the gamebreak hunt and the linter gather them: the
## character pools, the generic pool, the memory cards, the curses, the cards built by id, the
## keeper's starting deck and the pets' decks, each name once.
func _glossary_cards() -> Array:
	var out: Array = []
	out.append_array(CardPool.build_emo_primary_pool())
	out.append_array(CardPool.build_emo_secondary_pool())
	out.append_array(CardPool._build_generic_pool())
	out.append_array(CardPool.build_memory_cards())
	out.append_array(CardPool.build_curse_cards())
	out.append(CardPool.build_card(&"inner_fire"))
	out.append_array(CharacterPool.build_emo_hybrid().starting_deck)
	for id in PetPool.all_ids():
		out.append_array(PetPool.build_cards(id))
	var once: Array = []
	var seen := {}
	for card in out:
		if not seen.has(card.card_name):
			seen[card.card_name] = true
			once.append(card)
	return once


# The relic note's and the card inspect's logic as it stood before the glossary, kept whole so the
# glossary is held to it: ten statuses as listed, then Block.
func _old_vocabulary() -> Array:
	var out: Array = []
	for status in [StatusEffects.VULNERABLE, StatusEffects.WEAK, StatusEffects.STRENGTH,
			StatusEffects.POISON, StatusEffects.DEXTERITY, StatusEffects.INTANGIBLE,
			StatusEffects.STUN, StatusEffects.CHILLED, StatusEffects.ENRAGED, StatusEffects.ZEALOTRY]:
		out.append({"name": status.effect_name, "text": status.description})
	out.append({"name": "Block",
		"text": "Absorbs damage before your HP does, and falls away when your next turn begins. Poison goes around it."})
	return out


func _old_in_text(text: String) -> Array:
	var out: Array = []
	for entry in _old_vocabulary():
		var word := RegEx.new()
		word.compile("\\b" + String(entry["name"]) + "\\b")
		if word.search(text) != null:
			out.append(entry)
	return out


func _old_keywords(card: CardData) -> Array:
	var out: Array = []
	var seen := {}
	if card.trick:
		out.append({"name": "Trick", "text": card.trick_reminder()})
	if card.exhaust:
		out.append({"name": "Exhaust", "text": CardData.EXHAUST_REMINDER})
	for effect in card.get_active_effects():
		if effect is StatusApplyEffect and effect.status_effect != null:
			var status: StatusEffectData = effect.status_effect
			if status.effect_name == "" or seen.has(status.effect_name):
				continue
			seen[status.effect_name] = true
			if status.description != "":
				out.append({"name": status.effect_name, "text": status.description})
	return out


## Prints, and fails nothing, every capitalised word the game's card, relic, power and status text
## uses anywhere but at a sentence's start, less the game's own names, set against the glossary.
## A card's text is what its face shows out of combat (CardData.get_face_text: its rules, its Passion
## sentences, its Trick reminder), for the card as printed and, where it differs, upgraded. Flavor
## is not read: the face does not carry it.
func _glossary_gather(extra_sources: Array = [], quiet := false) -> Dictionary:
	var sources: Array = []  # [label, text]
	var cards := _glossary_cards()
	for card in cards:
		var base := _face_words(card)
		sources.append(["card " + card.card_name, base])
		var up := _upgraded_copy(card)
		var up_words := _face_words(up)
		if up_words != base:
			sources.append(["card " + up.card_name, up_words])
	sources.append_array(extra_sources)
	var relic_count := 0
	var names := {}
	for pool in [RelicPool._build_pool(), RelicPool._build_woken_pool(), RelicPool._build_quest_pool(),
			RelicPool._build_bram_pool(), RelicPool._build_neve_pool()]:
		for relic in pool:
			relic_count += 1
			sources.append(["relic " + relic.relic_name, relic.description])
			names[relic.relic_name] = true
			if relic.short_name != "":
				names[relic.short_name] = true
	var powers: Array = Powers.ALL
	for power in powers:
		sources.append(["power " + power.power_name, power.description])
		names[power.power_name] = true
	for status in StatusEffects.ALL:
		sources.append(["status " + status.effect_name, status.description])
	# The game's own names: cards, relics and powers above, then the enemies, consumables, pets and the keeper.
	for card in cards:
		names[card.card_name] = true
	for id in ConsumablePool.all_ids():
		names[ConsumablePool.get_consumable(id).display_name] = true
	for id in PetPool.all_ids():
		names[PetPool.get_pet(id).display_name] = true
	var keeper := CharacterPool.build_emo_hybrid()
	names[keeper.character_name] = true
	if keeper.work_name != "":
		names[keeper.work_name] = true
	for group in _glossary_fights():
		for enemy in group:
			names[enemy.enemy_name] = true
	for term in Glossary.terms():
		names.erase(term["name"])
	names.erase("")

	var ordered: Array = names.keys()
	ordered.sort_custom(func(a, b): return String(a).length() > String(b).length())
	var escaped: PackedStringArray = []
	for n in ordered:
		escaped.append(_regex_escaped(String(n)))
	var name_re := RegEx.new()
	name_re.compile("\\b(?:" + "|".join(escaped) + ")\\b")
	var word_re := RegEx.new()
	word_re.compile("[A-Za-z]+(?:-[A-Za-z]+)*")

	var found := {}  # word -> {"texts": int, "example": String}
	for source in sources:
		var text: String = name_re.sub(String(source[1]), " ", true)
		var in_this := {}
		for hit in word_re.search_all(text):
			var word: String = hit.get_string()
			if word.length() < 2 or word[0] != word[0].to_upper() or word[0] == word[0].to_lower():
				continue
			if _opens_sentence(text, hit.get_start()):
				continue
			in_this[word] = true
		for word in in_this:
			if not found.has(word):
				found[word] = {"texts": 0, "example": String(source[0])}
			found[word]["texts"] += 1

	if quiet:
		return found
	var rows: Array = found.keys()
	rows.sort_custom(func(a, b):
		if found[a]["texts"] != found[b]["texts"]:
			return found[a]["texts"] > found[b]["texts"]
		return String(a) < String(b))
	print("-- glossary: terms named in the game's text --")
	print("  read: %d cards (as printed, and upgraded where the words differ), %d relics, %d powers, %d statuses; %d of the game's own names set aside" % [
		cards.size(), relic_count, powers.size(), StatusEffects.ALL.size(), names.size()])
	var lacking: PackedStringArray = []
	for word in rows:
		var has_it := Glossary.has(word)
		if not has_it:
			lacking.append(word)
		print("  %-14s %4d texts  glossary: %-3s  e.g. %s" % [word, found[word]["texts"],
			"yes" if has_it else "NO", found[word]["example"]])
	print("  %d words named, %d in the glossary, %d lacking: %s" % [
		rows.size(), rows.size() - lacking.size(), lacking.size(), ", ".join(lacking)])
	return found


## The face's words in one string: rules, Passion sentences, Trick reminder.
func _face_words(card: CardData) -> String:
	var face: Dictionary = card.get_face_text()
	var parts: PackedStringArray = []
	for key in ["rules", "passion", "trick"]:
		if String(face[key]) != "":
			parts.append(String(face[key]))
	return " ".join(parts)


## True when the word starting at `index` opens its text or a sentence (only spaces, then nothing or
## a full stop, mark, colon or line break, before it).
func _opens_sentence(text: String, index: int) -> bool:
	var i := index - 1
	while i >= 0 and text[i] == " ":
		i -= 1
	return i < 0 or text[i] in [".", "!", "?", ":", "\n"]


func _regex_escaped(text: String) -> String:
	var out := ""
	for ch in text:
		if ch in ["\\", ".", "^", "$", "*", "+", "?", "(", ")", "[", "]", "{", "}", "|"]:
			out += "\\"
		out += ch
	return out


## Every enemy group the game can field: each table's combat, elite and boss keys, and the event fights.
func _glossary_fights() -> Array:
	var keys := EnemyPool.table_keys()
	var groups: Array = []
	for key in keys["combat"]:
		groups.append(EnemyPool._compose(key, 1.0))
	for key in keys["elites"]:
		groups.append([EnemyPool._elite(key, 1.0)])
	for key in keys["bosses"]:
		groups.append(EnemyPool._boss(key, 1.0))
	groups.append(EnemyPool.get_sword_guardian())
	groups.append(EnemyPool.get_raider_band())
	groups.append(EnemyPool.get_raider_band_poisoned(4))
	groups.append(EnemyPool.get_barrow_warden())
	groups.append([EnemyPool.the_shattered_choir()])
	groups.append(EnemyPool.get_haugbui(false))
	groups.append(EnemyPool.get_haugbui(true))
	return groups


## Every element of the combat screen that needs a note carries one, worded from the glossary; an
## enemy's intent is told in the glossary's sentences from the move's own effects, and its number is
## what the blow lands for; a hovered hand card shows one box for each term it uses, clear of the
## enemies at both window sizes; and a note can carry linked boxes, one level deep.
func _test_combat_notes() -> void:
	print("-- Combat notes --")
	_test_note_links()
	_check("the power registry lists the five powers, each once, in the order they are made",
		Powers.ALL.size() == 5 and Powers.ALL[0] == Powers.DETACHMENT and Powers.ALL[4] == Powers.WHIPLASH)

	var window_before := get_window().size
	var scene: Control = await _combat_scene_in(Vector2i(1920, 1080), 616161)
	var eng: CombatEngine = scene.combat_engine
	var foe: EnemyCombatState = eng.enemies[0]

	# Marked elements read the glossary's words.
	var titles := {}
	for node in get_tree().get_nodes_in_group(HoverNote.GROUP):
		if scene.is_ancestor_of(node):
			titles[String(HoverNote.note_of(node).get("title", ""))] = node
	var named := true
	for title in ["Map", "Log", "Draw pile", "Discard pile", "Exhaust pile", "Block", "Energy", "End Turn"]:
		named = named and titles.has(title)
	_check("the piles, Block, Energy, End Turn, Map and Log are each marked", named)
	var energy_note: Dictionary = HoverNote.note_of(scene.energy_label)
	_check("Energy says what the glossary says, with its aside",
		energy_note["body"] == Glossary.ENERGY_TEXT and energy_note["aside"] == Glossary.ENERGY_ASIDE)
	_check("your Block is the glossary's Block",
		HoverNote.note_of(scene.block_label)["body"] == Glossary.BLOCK_TEXT)
	var enemy_block: Label = scene.enemy_nodes[foe].get_child(0).get_node("HPBarContainer/Block")
	_check("an enemy's Block says its own words",
		HoverNote.note_of(enemy_block)["body"] == Glossary.ENEMY_BLOCK_TEXT)
	var pile_ok := true
	for pair in [[scene.draw_label, &"draw_pile"], [scene.discard_label, &"discard_pile"],
			[scene.exhaust_label, &"exhaust_pile"], [scene.end_turn_btn, &"end_turn"]]:
		var shown: Dictionary = HoverNote.note_of(pair[0])
		pile_ok = pile_ok and shown["title"] == Glossary.SCREEN[pair[1]]["title"] \
			and shown["body"] == Glossary.SCREEN[pair[1]]["body"] \
			and not pair[0].get_meta("note_pins", false)
	_check("each pile and End Turn read the glossary's words, and none pins, so a click still presses it", pile_ok)
	var spine: Dictionary = HoverNote.note_of(scene._passion_gauge)
	_check("the Passion spine names the tier you stand in, with Passion's box beside it",
		spine["title"] == "Steady" and spine["body"] == Glossary.tier(PassionState.Tier.STEADY)["text"]
		and HoverNote.linked_terms(spine)[0]["name"] == "Passion")
	RunManager.passion.current_value = 55
	_check("and the Blazing tier when you are at +55, with its live thresholds",
		HoverNote.note_of(scene._passion_gauge)["title"] == "Blazing"
		and HoverNote.note_of(scene._passion_gauge)["body"].begins_with("Passion at +50 or more. Water cards deal 25% more damage"))
	RunManager.passion.current_value = 0
	_check("the Passion readout takes the mouse, so its overview and page can open, and has no engine tooltip",
		scene.passion_label.mouse_filter == Control.MOUSE_FILTER_STOP and scene.passion_label.tooltip_text == "")
	var lbl: Label = scene.enemy_nodes[foe].get_child(0).get_node("IntentRow/Intent")
	_check("the intent labels ignore the mouse again, and carry no engine tooltip",
		lbl.mouse_filter == Control.MOUSE_FILTER_IGNORE and lbl.tooltip_text == "")

	_test_intent_sentences(scene, foe)
	await _test_intent_numbers(scene, foe)
	_test_card_terms(scene)
	await _test_hand_and_inspect(scene)
	scene.queue_free()
	await get_tree().process_frame

	# The same at the smaller window: a 1280 by 720 view of the same 1920 by 1080 canvas.
	var small: Control = await _combat_scene_in(Vector2i(1280, 720), 616162)
	_check("a 1280 by 720 window draws the same canvas", small.get_viewport().get_visible_rect().size == Vector2(1920, 1080))
	await _test_hand_and_inspect(small)
	small.queue_free()
	await get_tree().process_frame
	get_window().size = window_before


## A combat scene in a window of `size`, against the pikeman, the acolyte and the shade. The game
## stretches its 1920 by 1080 canvas to the window, so a smaller window changes no placed rect.
func _combat_scene_in(size: Vector2i, seed_value: int) -> Control:
	get_window().size = size
	RunManager.start_run(CharacterPool.build_emo_hybrid(), seed_value)
	RunManager.pending_enemies.clear()
	RunManager.pending_enemies.append(EnemyPool.corrupted_pikeman())
	RunManager.pending_enemies.append(EnemyPool.prophets_acolyte())
	RunManager.pending_enemies.append(EnemyPool.realm_shade())
	var scene: Control = load("res://scenes/combat/combat_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	for i in 4:
		await get_tree().process_frame
	return scene


## A note's linked boxes: its own list and the terms its body names (whole words, any case), each
## once, never the note's own title, and each box one level only.
func _test_note_links() -> void:
	var host := Control.new()
	host.size = Vector2(1920, 1080)
	add_child(host)
	var note := HoverNote.new()
	host.add_child(note)
	var target := Control.new()
	target.position = Vector2(700, 600)
	target.size = Vector2(100, 40)
	host.add_child(target)
	HoverNote.mark(target, "Gore", "Gives you 3 Poison. It ignores your block and the energy you hold. Poison again.",
		"Attack", "", false, false, [Glossary.pierce()], true)
	note._show_for(target)
	var names: PackedStringArray = note.linked_titles()
	_check("a note links its own terms first, then each one its body names, once each, in any case",
		Array(names) == ["Pierce", "Poison", "Block", "Energy"])
	_check("each linked box is a box of its own and opens no box of its own, so there are five in all",
		note.all_boxes().size() == 5)
	HoverNote.mark(target, "Block", "Absorbs damage. Poison goes around the block.", "", "", false, false, [], true)
	note._show_for(target)
	_check("a note never links its own title", Array(note.linked_titles()) == ["Poison"])
	HoverNote.mark(target, "Plain", "Gives you 3 Poison.")
	note._show_for(target)
	_check("a note not marked to link its body links nothing", note.linked_titles().is_empty())
	HoverNote.mark_live(target, func() -> Dictionary: return {})
	_check("a live mark with no note now is not a source", note._source_at(Vector2(720, 610)) == null)
	HoverNote.mark_live(target, func() -> Dictionary: return {"title": "Live", "body": "Now."})
	_check("a live mark with a note is found, and its words are made as it is hovered",
		note._source_at(Vector2(720, 610)) == target and HoverNote.note_of(target)["title"] == "Live")

	# The delay: nothing at first, the note after SHOW_DELAY_SEC, the next at once while one is up,
	# and the delay again once the linger has ended.
	note.dismiss()
	var other := Control.new()
	other.position = Vector2(900, 600)
	other.size = Vector2(100, 40)
	host.add_child(other)
	HoverNote.mark(other, "Other", "Another.")
	var d := int(HoverNote.SHOW_DELAY_SEC * 1000.0)
	note.tick(target, 10000)
	note.tick(target, 10000 + d - 50)
	_check("nothing shows before the pointer has rested for the delay", note.shown_title() == "")
	note.tick(target, 10000 + d)
	_check("the note shows once it has", note.shown_title() == "Live")
	note.tick(other, 10000 + d + 10)
	_check("moving straight to another marked control shows its note at once", note.shown_title() == "Other")
	note.tick(null, 11000)
	note.tick(null, 11000 + int(HoverNote.LINGER_SEC * 1000.0) - 10)
	note.tick(target, 11000 + int(HoverNote.LINGER_SEC * 1000.0) - 5)
	_check("the note is still up (lingering) and the next shows at once", note.shown_title() == "Live")
	note.tick(null, 20000)
	note.tick(null, 20000 + int(HoverNote.LINGER_SEC * 1000.0))
	_check("the linger ends the note", note.shown_title() == "")
	note.tick(target, 30000)
	note.tick(target, 30000 + d - 1)
	_check("and the delay is back after it", note.shown_title() == "")
	note.tick(target, 30000 + d)
	_check("and it shows when it has passed", note.shown_title() == "Live")
	note.dismiss()
	note.tick(target, 40000)
	note.tick(other, 40000 + d - 100)
	note.tick(other, 40000 + d + 100)
	_check("a pointer that moves to another control starts the wait again", note.shown_title() == "")
	note.tick(other, 40000 + d - 100 + d)
	_check("and the note comes when that wait is done", note.shown_title() == "Other")

	# A linked entry can be a card: its face, drawn small, beside the note, with nothing linked from it.
	var unwritten := CardPool.get_curse_card(&"clinging_grief")
	HoverNote.mark(target, "Unwrite", "Shuffles a card.", "Debuff", "", false, false, [unwritten], false)
	note.dismiss()
	note._show_for(target)
	var face_box: Control = note.linked_boxes()[0] if not note.linked_boxes().is_empty() else null
	_check("a linked card is drawn as a card face of its own, one level only",
		face_box != null and face_box.get_meta("title", "") == unwritten.card_name and face_box.get_child(0) is PanelContainer
		and note.all_boxes().size() == 2)
	host.free()


## An intent's note, for each kind of move, in the glossary's sentences with the live numbers.
func _test_intent_sentences(scene: Control, foe: EnemyCombatState) -> void:
	var eng: CombatEngine = scene.combat_engine
	var hit := func(effect: DamageEffect) -> int: return eng.intent_hit_on_player(effect, foe.stats)
	var body_of := func(move: EnemyMove) -> Dictionary: return Glossary.intent_note(move, foe.stats, hit)
	var attack := _enemy_move("Cut", EnemyMove.IntentType.ATTACK, [EnemyPool._dmg(6)])
	var note: Dictionary = body_of.call(attack)
	_check("an attack reads 'Deals 6 damage to you.', is an Attack, and needs no bracket line",
		note["title"] == "Cut" and note["kind"] == "Attack" and note["body"] == "Deals 6 damage to you." and note["aside"] == "")
	note = body_of.call(_enemy_move("Flurry", EnemyMove.IntentType.ATTACK, [EnemyPool._dmg_x(4, 3)]))
	_check("a multi-hit says each hit, the count and the total", note["body"] == "Deals 4 damage 3 times to you, 12 in all.")
	note = body_of.call(_enemy_move("Thrust", EnemyMove.IntentType.ATTACK, [EnemyPool._dmg_pierce(6, 2)]))
	_check("a one-hit blow that pierces says how much of it ignores your Block, and links Pierce",
		note["body"] == "Deals 6 damage to you. 2 of it ignores your Block." and note["linked"][0]["name"] == "Pierce")
	var pierce_many := EnemyPool._dmg_pierce(4, 1)
	pierce_many.hits = 2
	_check("several hits that pierce keep 'of each hit'",
		body_of.call(_enemy_move("Skewer", EnemyMove.IntentType.ATTACK, [pierce_many]))["body"]
		== "Deals 4 damage 2 times to you, 8 in all. 1 of each hit ignores your Block.")
	var poison := _status_effect(StatusEffects.POISON, 3, false)
	note = body_of.call(_enemy_move("Venom", EnemyMove.IntentType.DEBUFF, [poison]))
	_check("a debuff says how much it gives you, and is a Debuff",
		note["body"] == "Gives you 3 Poison." and note["kind"] == "Debuff")
	note = body_of.call(_enemy_move("Rouse", EnemyMove.IntentType.BUFF, [_status_effect(StatusEffects.STRENGTH, 2, true)]))
	_check("a buff says what it gains, and is a Buff", note["body"] == "Gains 2 Strength." and note["kind"] == "Buff")
	var heal := HealEffect.new()
	heal.value = 8
	heal.apply_to_source = true
	note = body_of.call(_enemy_move("Mend", EnemyMove.IntentType.BUFF, [heal]))
	_check("a heal says how much, and is a Heal", note["body"] == "Heals 8 HP." and note["kind"] == "Heal")
	var pull := PassionEffect.new()
	pull.value = -4
	note = body_of.call(_enemy_move("Whisper", EnemyMove.IntentType.DEBUFF, [pull]))
	_check("a Passion pull says by how much, and is Passion",
		note["body"] == "Pulls your Passion down by 4." and note["kind"] == "Passion")
	pull.value = 4
	_check("a Passion push says up", body_of.call(_enemy_move("Stoke", EnemyMove.IntentType.DEBUFF, [pull]))["body"] == "Pushes your Passion up by 4.")
	note = body_of.call(_enemy_move("Sermon", EnemyMove.IntentType.DEBUFF, [PassionCenterEffect.new()]))
	_check("a pull to the center says so", note["body"] == "Pulls your Passion toward the center.")
	var guard := BlockEffect.new()
	guard.value = 7
	note = body_of.call(_enemy_move("Brace", EnemyMove.IntentType.DEFEND, [guard]))
	_check("a defend says the Block it gains, and is a Defend", note["body"] == "Gains 7 Block." and note["kind"] == "Defend")
	_check("a move with a Block and a status names both, in the move's order",
		body_of.call(_enemy_move("Guard Up", EnemyMove.IntentType.DEFEND, [guard, _status_effect(StatusEffects.STRENGTH, 1, true)]))["body"]
		== "Gains 7 Block.\nGains 1 Strength.")
	var cost := EnemyPool._self_dmg(5)
	note = body_of.call(_enemy_move("Breaking Blow", EnemyMove.IntentType.ATTACK, [EnemyPool._dmg(12), cost]))
	_check("a blow that costs its user says so, in the words the tooltip had",
		note["body"] == "Deals 12 damage to you.\n%s Costs him 5 HP, flat. The blow breaks the body that throws it." % Glossary.SELF_COST_GLYPH)
	var unwrite: EnemyMove = null
	for move in EnemyPool.realm_shade().moves:
		if move.move_name == "Unwrite":
			unwrite = move
	note = body_of.call(unwrite)
	_check("a move that adds a card says which card and which pile", note["body"].find("Unwritten") != -1 and note["body"].find("draw pile") != -1)
	var live: EnemyMove = _enemy_move("Cut", EnemyMove.IntentType.ATTACK, [EnemyPool._dmg(6)])
	foe.current_intent = live
	var made: Dictionary = scene._intent_note(foe)
	_check("the scene's intent note is the glossary's, asked as it is hovered, and links the words in it",
		made["body"] == "Deals 6 damage to you." and made["link_body"] == true)
	eng.apply_status_effect(eng.player_stats, StatusEffects.VULNERABLE, 1)
	note = body_of.call(live)
	_check("a bracket shows when what lands differs from the move, and its words come with it",
		note["body"] == "Deals 9 damage to you." and note["aside"] == Glossary.BRACKET_INTENT_TEXT)
	eng.player_stats.remove_status(StatusEffects.VULNERABLE)
	var shown_pair := HoverNote.linked_terms({"title": "Venom", "body": "Gives you 3 Poison. 2 of each hit ignores your Block.",
		"linked": [Glossary.pierce()], "link_body": true})
	var shown_names: Array = []
	for term in shown_pair:
		shown_names.append(term["name"])
	_check("a debuff intent shows the status's own box beside it, and Block's, and Pierce's",
		shown_names == ["Pierce", "Poison", "Block"])
	var rally := _status_effect(StatusEffects.STRENGTH, 1, true)
	rally.apply_to_allies = true
	_check("a status every enemy gets says so, and is a Buff",
		Glossary.intent_sentence(rally, foe.stats, hit) == "Every enemy gains 1 Strength."
		and body_of.call(_enemy_move("Rally", EnemyMove.IntentType.BUFF, [rally]))["kind"] == "Buff")
	# A Block named from an enemy's note is the enemy's, never yours.
	var gain := BlockEffect.new()
	gain.value = 7
	var gains: Dictionary = body_of.call(_enemy_move("Brace", EnemyMove.IntentType.DEFEND, [gain]))
	var blocks: Array = HoverNote.linked_terms(gains.merged({"link_body": true}))
	_check("an enemy's 'Gains 7 Block.' links the enemy's Block line, not yours",
		blocks.size() == 1 and blocks[0]["text"] == Glossary.ENEMY_BLOCK_TEXT)
	var yours: Dictionary = body_of.call(_enemy_move("Thrust", EnemyMove.IntentType.ATTACK, [EnemyPool._dmg_pierce(6, 2)]))
	_check("a blow that ignores your Block links yours",
		HoverNote.linked_terms(yours.merged({"link_body": true})).any(
			func(e) -> bool: return e is Dictionary and e["name"] == "Block" and e["text"] == Glossary.BLOCK_TEXT))
	var shade_note: Dictionary = body_of.call(unwrite)
	var shade_linked: Array = HoverNote.linked_terms(shade_note.merged({"link_body": true}))
	_check("a move that adds a card links that card, drawn as a card, and no more than that",
		shade_linked.size() == 1 and shade_linked[0] is CardData and shade_linked[0].card_name == "Unwritten")


func _enemy_move(move_name: String, intent: EnemyMove.IntentType, effects: Array) -> EnemyMove:
	return EnemyPool._move(move_name, intent, effects, 1.0)


func _status_effect(status: StatusEffectData, stacks: int, on_self: bool) -> StatusApplyEffect:
	var e := StatusApplyEffect.new()
	e.status_effect = status
	e.value = stacks
	e.apply_to_source = on_self
	return e


## The number on an intent is what a real hit takes off the player, with Block at 0, for each of
## these set-ups; a Champion's Favour is not a number and is left out.
func _test_intent_numbers(scene: Control, foe: EnemyCombatState) -> void:
	var eng: CombatEngine = scene.combat_engine
	var player := eng.player_stats
	var label: Label = scene.enemy_nodes[foe].get_child(0).get_node("IntentRow/Intent")
	# name, the enemy's Strength, the enemy's Weak, your Vulnerable, the Scabbard's guard, your Intangible
	var setups: Array = [
		["no modifier", 0, 0, 0, 0, 0],
		["the enemy's Strength", 3, 0, 0, 0, 0],
		["the enemy's Weak", 0, 1, 0, 0, 0],
		["your Vulnerable", 0, 0, 2, 0, 0],
		["the Scabbard", 0, 0, 0, 2, 0],
		["your Intangible", 0, 0, 0, 0, 1],
		["Strength, Weak and Vulnerable together", 3, 1, 1, 0, 0],
		["Vulnerable and the Scabbard", 0, 0, 1, 2, 0],
		["Vulnerable, the Scabbard and Intangible", 0, 0, 1, 2, 1],
	]
	var all_match := true
	for setup in setups:
		for hits in [1, 3]:
			foe.stats.statuses.clear()
			player.statuses.clear()
			eng._scabbard_guard = 0
			if setup[1] > 0:
				foe.stats.apply_status(StatusEffects.STRENGTH, setup[1])
			if setup[2] > 0:
				foe.stats.apply_status(StatusEffects.WEAK, setup[2])
			if setup[3] > 0:
				player.apply_status(StatusEffects.VULNERABLE, setup[3])
			eng._scabbard_guard = setup[4]
			if setup[5] > 0:
				player.apply_status(StatusEffects.INTANGIBLE, setup[5])
			var effect := EnemyPool._dmg_x(6, hits)
			foe.current_intent = _enemy_move("Cut", EnemyMove.IntentType.ATTACK, [effect])
			scene._update_enemy_panel(foe)
			var hp := player.current_hp
			var block := player.block
			player.block = 0
			var per_hit := 0
			var total := 0
			for i in hits:
				var before := player.current_hp
				eng.deal_damage(player, effect.value, foe.stats, 0)
				var lost := before - player.current_hp
				per_hit = lost if i == 0 else per_hit
				total += lost
			player.current_hp = hp
			player.block = block
			var glyph: String = scene._stage_glyph("⚔")
			var expected := ""
			if hits > 1:
				expected = (" %d [%d]×%d (%d)" % [6, per_hit, hits, total]) if per_hit != 6 else (" %d×%d (%d)" % [6, hits, total])
			else:
				expected = (" %d [%d]" % [6, per_hit]) if per_hit != 6 else " %d" % 6
			expected = (glyph + expected).strip_edges()
			if label.text != expected or eng.intent_hit_on_player(effect, foe.stats) != per_hit:
				all_match = false
				print("    intent number differs under %s, %d hits: shows '%s', expected '%s', function %d, landed %d" % [
					setup[0], hits, label.text, expected, eng.intent_hit_on_player(effect, foe.stats), per_hit])
	_check("the intent's number, per hit and in all, is what a real hit takes off you under every set-up above", all_match)
	foe.stats.statuses.clear()
	player.statuses.clear()
	eng._scabbard_guard = 0
	await get_tree().process_frame


## The terms a card uses, read from its effects and flags.
func _test_card_terms(scene: Control) -> void:
	var player: CombatantStats = scene.combat_engine.player_stats
	var plain := _neutral_attack("Plain", 1, 6)
	_check("a plain attack with no school uses no term and gives no card",
		Glossary.card_terms(plain, player).is_empty() and Glossary.card_links(plain).is_empty())
	var trick := _neutral_attack("Trickster", 1, 6)
	trick.trick = true
	trick.exhaust = true
	trick.effects.append(_status_effect(StatusEffects.WEAK, 2, false))
	var names := _term_names(Glossary.card_terms(trick, player))
	_check("a Trick that exhausts and applies Weak lists Trick, Exhaust, Weak in that order", names == ["Trick", "Exhaust", "Weak"])
	var every := _neutral_attack("Everything", 1, 6)
	var block := BlockEffect.new()
	block.value = 4
	var energy := EnergyEffect.new()
	energy.value = 1
	var passion := PassionEffect.new()
	passion.value = 3
	var pierce := EnemyPool._dmg_pierce(5, 2)
	every.effects.append_array([block, energy, passion, pierce])
	every.personality = CardData.PersonalityType.PRIMARY
	every.card_type = CardData.CardType.POWER
	player.apply_status(StatusEffects.STRENGTH, 2)
	var all_names := _term_names(Glossary.card_terms(every, player))
	player.statuses.clear()
	_check("Block, Energy, Passion and Pierce read from the effects, then Power, then the bracket, then the school coin",
		all_names == ["Block", "Energy", "Passion", "Pierce", "Power", "The number in brackets", "Water"])
	_check("with nothing changing its number a card shows no bracket term",
		not ("The number in brackets" in _term_names(Glossary.card_terms(every, player))))
	var words_only := _neutral_attack("Words", 1, 6)
	words_only.description = "Gain 5 block. Gain 1 energy."
	var ignores := EnemyPool._dmg_pierce(4, 2)
	words_only.effects.assign([ignores])
	_check("the terms are read from the effects, never the text: 'Ignores 2 block' is Pierce and not Block",
		_term_names(Glossary.card_terms(words_only, player)) == ["Pierce"])
	RunManager.passion.current_value = 55  # a pole card at its pole is Resonant, its words open with the zone
	var coin: Dictionary = Glossary.card_terms(every, player).back()
	_check("the school box is titled with the pole and carries the coin's words without the pole's name, read through the one function",
		coin["name"] == "Water" and coin["text"] == CardSigil.words(every, false)
		and CardSigil.words(every).begins_with("Water. ") and not coin["text"].begins_with("Water"))
	RunManager.passion.current_value = 0
	var flat: Dictionary = Glossary.card_terms(every, player).back()
	var neutral_school := _neutral_attack("Neutral School", 1, 6)
	neutral_school.school = CardData.PersonalityType.PRIMARY
	var neutral_coin: Dictionary = Glossary.card_terms(neutral_school, player).back()
	_check("the school box never repeats its title: in the flat and the neutral zones too",
		flat["text"] == "Commit to its Passion pole for +25% damage."
		and neutral_coin["text"] == "A neutral card, so no zone bonus or penalty."
		and CardSigil.words(every).begins_with("Water card. Commit"))
	_check("Passion and the number in brackets carry their chosen words, and the delay is half a second",
		Glossary.passion()["text"] == "Passion is a measure of what side of your personality is dominant at that moment in time. The further you lean, the harder that pole's cards hit and the softer the other's. It also affects event options and endings."
		and Glossary.BRACKET_CARD_TEXT == "A number in brackets is the card's number after every bonus and penalty now in play. The plain number is the card's own."
		and HoverNote.SHOW_DELAY_SEC == 0.5)
	# The map's deck viewer keeps the list it always showed: a Trick, Exhaust and the statuses, not the new terms.
	var deck_card := trick.duplicate_card()
	deck_card.effects.append(block)
	deck_card.effects.append(passion)
	var deck_side := CardInspect.notes(deck_card)
	var deck_texts: Array = []
	for child in deck_side.get_child(0).get_children():
		if child is Label:
			deck_texts.append(child.text)
	var deck_names: Array = []
	var deck_words: Array = []
	for i in range(1, deck_texts.size() - 1, 2):
		deck_names.append(deck_texts[i])
		deck_words.append(deck_texts[i + 1])
	var old_names: Array = []
	var old_words: Array = []
	for entry in Glossary.for_card(deck_card):
		old_names.append(entry["name"])
		old_words.append(entry["text"])
	_check("the map's deck viewer lists a card's Trick, Exhaust and statuses and nothing the card's Block and Passion would add",
		old_names == ["Trick", "Exhaust", "Weak"] and deck_names == old_names and deck_words == old_words)
	deck_side.free()
	var fire := CardPool.build_card(&"inner_fire")
	var given := Glossary.card_links(fire)
	_check("a card that adds a card links the card it adds, read from the effect: Inner Fire gives an Inner Fire",
		given.size() == 1 and given[0].card_name == "Inner Fire")


func _term_names(entries: Array) -> Array:
	var out: Array = []
	for entry in entries:
		out.append(entry["name"])
	return out


## A hovered hand card carries no note. The right-click view holds each term of the card in a box of
## its own, and each card it gives as a face, inside the screen, apart from one another and from the
## card and its notes, for the cards with the most terms and for Inner Fire.
func _test_hand_and_inspect(scene: Control) -> void:
	var eng: CombatEngine = scene.combat_engine
	var cards: Array = _glossary_cards()
	cards.sort_custom(func(a, b) -> bool:
		return Glossary.card_terms(a, eng.player_stats).size() > Glossary.card_terms(b, eng.player_stats).size())
	var picks: Array = cards.slice(0, 6)
	picks.append(CardPool.build_card(&"inner_fire"))
	eng.piles.hand.clear()
	for card in picks.slice(0, 4):
		eng.piles.hand.append(card.duplicate_card())
	scene._refresh_ui()
	for i in 3:
		await get_tree().process_frame
	var unmarked := true
	for card in eng.piles.hand:
		unmarked = unmarked and not scene.card_nodes[card].is_in_group(HoverNote.GROUP)
	_check("a hovered hand card carries no note, so nothing comes up over the hand", unmarked)

	var screen := Rect2(Vector2.ZERO, scene.get_viewport().get_visible_rect().size)
	var worst := ""
	var fire_faces := 0
	for card in picks:
		var face := CardFace.build(card, eng.player_stats, CardSigil.build(card))
		var overlay: Control = CardInspect.build(card, face, func() -> void: pass, eng.player_stats)
		scene.add_child(overlay)
		for i in 4:
			await get_tree().process_frame
		var area: Control = overlay.find_child("InspectTerms", true, false)
		var expected := Glossary.card_terms(card, eng.player_stats).size() + Glossary.card_links(card).size()
		if area == null or area.get_child_count() != expected:
			worst = "%s: the view holds %d boxes, the glossary has %d" % [card.card_name,
				area.get_child_count() if area != null else 0, expected]
			overlay.queue_free()
			continue
		var group: Control = overlay.get_child(1)
		var fixed: Array[Rect2] = [group.get_child(0).get_global_rect()]
		var rarity: Control = overlay.find_child("Rarity", true, false)
		if rarity == null or rarity.get_global_rect().end.y > face.global_position.y + 1.0:
			worst = "%s: the rarity is not above the card" % card.card_name
		var flavor: Control = overlay.find_child("Flavor", true, false)
		if (flavor != null) != (card.flavor_text != ""):
			worst = "%s: the flavor line is %s" % [card.card_name, "missing" if flavor == null else "there with no flavor"]
		elif flavor != null and (flavor.get_global_rect().position.y < face.global_position.y + CardFace.SIZE.y * CardInspect.SCALE - 1.0
				or not screen.encloses(flavor.get_global_rect())):
			worst = "%s: the flavor line is not under the card, on the screen" % card.card_name
		var rects: Array[Rect2] = []
		for box in area.get_children():
			rects.append(box.get_global_rect())
		for i in rects.size():
			if not screen.encloses(rects[i]):
				worst = "%s: a box leaves the screen %s" % [card.card_name, rects[i]]
			for other in fixed:
				if rects[i].intersects(other):
					worst = "%s: a box covers the card or its notes %s" % [card.card_name, rects[i]]
			for j in range(i + 1, rects.size()):
				if rects[i].intersects(rects[j]):
					worst = "%s: boxes overlap %s %s" % [card.card_name, rects[i], rects[j]]
		if card.card_name == "Inner Fire":
			for box in area.get_children():
				if box.get_meta("title", "") == "Inner Fire" and box.get_child(0) is PanelContainer:
					fire_faces += 1
		overlay.queue_free()
		await get_tree().process_frame
	if worst != "":
		print("    ", worst)
	_check("the right-click view of the %d cards with the most terms, and of Inner Fire, has the rarity above the card, its flavor under it, and every term in a box on the screen, apart and clear of the card" % picks.size(),
		worst == "")
	_check("Inner Fire's right-click view holds the face of the card it adds, once, and that face carries no links of its own",
		fire_faces == 1)


# -- Coverage: a new element, status, power, term or effect without a note fails the suite ----------

## Words the game's card, relic, power and status text use mid-sentence that are not terms, each with
## why. (The words in the text that the glossary does not explain.)
const NOT_TERMS := {
	"HP": "the number on screen, read off itself",
	"Gold": "the run's money, shown on the map's header",
	"ALL": "emphasis in 'ALL enemies'",
	"Max": "part of 'Max HP'",
	"Sight": "one of Excalibur's two modes, named by the relic's own page",
	"Sword": "one of Excalibur's two modes, named by the relic's own page",
	"Neve": "a name: a person",
	"Camelot": "a name: a realm",
	"Records": "a name: Bram's records",
}

## What on the combat screen needs no note, each with why: [label, reason, matcher(scene, control)].
## A control that has a note (it, or something above it, is marked) is not listed here.
func _needs_none() -> Array:
	return [
		["the Powers:, Effects: and Pack: captions", "each names the row beside it",
			func(_scene: Node, c: Control) -> bool: return c is Label and c.text in ["Powers:", "Effects:", "Pack:"]],
		["your HP", "it reads off itself",
			func(scene: Node, c: Control) -> bool: return c == scene.hp_label],
		["the Passion readout", "its hover overview and its click-through page are its note",
			func(scene: Node, c: Control) -> bool: return c == scene.passion_label],
		["an enemy's name", "it reads off itself",
			func(_scene: Node, c: Control) -> bool: return _inside_named(c, "EnemyName")],
		["an enemy's HP bar and its numbers", "they read off themselves",
			func(_scene: Node, c: Control) -> bool: return _inside_named(c, "HPBarContainer") and c.name != "Block"],
		["an enemy's body", "it has no words of its own, and aiming is taught by the drag",
			func(_scene: Node, c: Control) -> bool: return _inside_named(c, "Place")],
		["the stage", "scenery: nothing to point at",
			func(scene: Node, c: Control) -> bool: return scene._stage != null and scene._stage.is_ancestor_of(c)],
		["a hand card", "no note, by design: its terms are in the right-click view",
			func(scene: Node, c: Control) -> bool:
				for panel in scene.card_nodes.values():
					if panel == c or panel.is_ancestor_of(c):
						return true
				return false],
		["the combat log, the turn banner, damage numbers, a boss's line and the drag hint",
			"nothing to point at: each is itself the words",
			func(scene: Node, c: Control) -> bool:
				return c == scene.log_text or c == scene._stage_line or c == scene._drag_hint \
					or (c is Label and c.get_parent() == scene and c.z_index == 20)],
	]


func _inside_named(c: Node, node_name: String) -> bool:
	var n: Node = c
	while n != null:
		if n.name == node_name:
			return true
		n = n.get_parent()
	return false


## Whether `c` shows words or a picture.
func _speaks(c: Control) -> bool:
	if c is Label:
		return c.text != ""
	if c is Button:
		return c.text != "" or c.icon != null
	if c is RichTextLabel:
		return c.text != ""
	if c is TextureRect:
		return c.texture != null
	return false


## The words and pictures of the live screen that have neither a note nor an entry on the needs-none
## list, one description each, and how many each entry of the list matched (into `matched`).
func _uncovered_controls(scene: Node, matched: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	var rules := _needs_none()
	var stack: Array = [scene]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child in node.get_children():
			stack.append(child)
		if not (node is Control) or not node.is_visible_in_tree() or not _speaks(node):
			continue
		var marked := false
		var n: Node = node
		while n != null and n != scene.get_parent():
			if n.is_in_group(HoverNote.GROUP):
				marked = true
				break
			n = n.get_parent()
		matched["marked"] = matched.get("marked", 0) + (1 if marked else 0)
		if marked:
			continue
		var found_rule := false
		for rule in rules:
			if rule[2].call(scene, node):
				matched[rule[0]] = matched.get(rule[0], 0) + 1
				found_rule = true
				break
		if not found_rule:
			out.append("%s (%s)" % [node.get_path(), node.text if "text" in node else node.get_class()])
	return out


## The statuses and powers the game's cards and enemy moves carry that the glossary has no entry for
## (a status or power that is not in the registry has none), and the words it does have for each.
func _uncovered_statuses_and_powers(extra_cards: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	var statuses: Array = StatusEffects.ALL.duplicate()
	var powers: Array = Powers.ALL.duplicate()
	var cards: Array = _glossary_cards()
	cards.append_array(extra_cards)
	var effect_lists: Array = []
	for card in cards:
		effect_lists.append(card.get_active_effects())
		effect_lists.append(_upgraded_copy(card).get_active_effects())
	for group in _glossary_fights():
		for enemy in group:
			for move in enemy.moves:
				effect_lists.append(move.effects)
			for pair in enemy.starting_statuses:
				statuses.append(pair[0])
	for effects in effect_lists:
		for effect in effects:
			if effect is StatusApplyEffect and effect.status_effect != null:
				statuses.append(effect.status_effect)
			elif effect is GainPowerEffect and effect.power != null:
				powers.append(effect.power)
	for status in statuses:
		var entry: Dictionary = Glossary.find(status.effect_name)
		if entry.is_empty() or entry["text"] != status.description:
			if not (status.effect_name in out):
				out.append(status.effect_name)
	for power in powers:
		var entry: Dictionary = Glossary.find(power.power_name)
		if entry.is_empty() or entry["text"] != power.description:
			if not (power.power_name in out):
				out.append(power.power_name)
	return out


## Every effect class a move or a card can carry, with whether an enemy's move can say it in a
## sentence and what the card shows for it.
const EFFECT_COVERAGE := {
	"AddCardEffect": [true, "the card it gives is a face in the right-click view"],
	"BlockEffect": [true, "Block's box"],
	"DamageEffect": [true, "its words are on the face; a pierce adds Pierce's box"],
	"StatusApplyEffect": [true, "the status's own box"],
	"HealEffect": [true, "its words are on the face: Heal N HP"],
	"PassionEffect": [true, "Passion's box"],
	"PassionCenterEffect": [true, "Passion's box"],
	"EnergyEffect": [false, "Energy's box when it gives Energy"],
	"GainPowerEffect": [false, "Power's box, and the power's own words are on the face"],
	"DrawEffect": [false, "its words are on the face, in plain words with no term to explain"],
	"CombatFlagEffect": [false, "its words are on the face, in plain words with no term to explain"],
	"StripBlockEffect": [false, "its words are on the face, in plain words with no term to explain"],
	"DiscardToHandEffect": [false, "its words are on the face, in plain words with no term to explain"],
	"ExhaustToHandEffect": [false, "its words are on the face, in plain words with no term to explain"],
}


## The effect classes (by name) that nothing covers: files in the effects folder with no entry above,
## effects on an enemy's move with no sentence, and effects on a card whose class has no entry.
func _uncovered_effects(extra_names: Array, extra_moves: Array, extra_cards: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	var names: Array = extra_names.duplicate()
	for file in DirAccess.get_files_at("res://scripts/core/effects"):
		if file.ends_with(".gd"):
			var text := FileAccess.get_file_as_string("res://scripts/core/effects/" + file)
			var declared := RegEx.create_from_string("class_name\\s+(\\w+)").search(text)
			if declared != null:
				names.append(declared.get_string(1))
	for effect_class in names:
		if not EFFECT_COVERAGE.has(effect_class) and not (effect_class in out):
			out.append(effect_class)
	var stats := CombatantStats.new()
	var hit := func(effect: DamageEffect) -> int: return effect.value
	var moves: Array = extra_moves.duplicate()
	for group in _glossary_fights():
		for enemy in group:
			moves.append_array(enemy.moves)
	for move in moves:
		for effect in move.effects:
			var effect_class: String = effect.get_script().get_global_name()
			var sentence := Glossary.intent_sentence(effect, stats, hit)
			if sentence == "" and effect is AddCardEffect:
				sentence = Glossary.added_card_line(move)
			if (sentence == "" or not EFFECT_COVERAGE.get(effect_class, [false])[0]) and not (effect_class in out):
				out.append(effect_class)
	var cards: Array = _glossary_cards()
	cards.append_array(extra_cards)
	for card in cards:
		for effect in card.get_active_effects():
			var effect_class: String = effect.get_script().get_global_name()
			if not EFFECT_COVERAGE.has(effect_class) and not (effect_class in out):
				out.append(effect_class)
	return out


## The four coverage checks, each with a planted gap that fails it and is then taken away.
func _test_coverage() -> void:
	print("-- coverage: every element, term, status, power and effect has a note or a reason --")
	# (a) every capitalised word the game's text uses is a glossary term or on the not-a-term list.
	var found: Dictionary = _glossary_gather([], true)
	var uncovered_words := _uncovered_words(found)
	var planted_words := _uncovered_words(_glossary_gather([["card Planted", "Deal 5 damage. Gain Zeal."]], true))
	var stale := PackedStringArray()
	for word in NOT_TERMS:
		if not found.has(word):
			stale.append(word)
	print("  (a) %d words named in card, relic, power and status text; %d are glossary terms, %d are not terms:" % [
		found.size(), found.size() - NOT_TERMS.size(), NOT_TERMS.size()])
	for word in NOT_TERMS:
		print("      %-8s not a term: %s" % [word, NOT_TERMS[word]])
	_check("every word the game's text names is a glossary term or on the not-a-term list; a planted word fails, and the list holds only words still used",
		uncovered_words.is_empty() and Array(planted_words) == ["Zeal"] and stale.is_empty())

	# (b) every word and picture on a live combat screen has a note or is on the needs-none list.
	var scene: Control = await _combat_scene_in(Vector2i(1920, 1080), 777001)
	var eng: CombatEngine = scene.combat_engine
	_set_up_the_walk(scene, eng)
	for i in 3:
		await get_tree().process_frame
	var matched := {}
	var loose := _uncovered_controls(scene, matched)
	var stray := Label.new()
	stray.text = "Stray"
	scene.add_child(stray)
	var planted_loose := _uncovered_controls(scene, {})
	stray.free()
	print("  (b) the live screen: %d words and pictures with a note above them; the rest by the needs-none list:" % matched.get("marked", 0))
	for rule in _needs_none():
		print("      %-60s %3d  (%s)" % [rule[0], matched.get(rule[0], 0), rule[1]])
	if not loose.is_empty():
		print("    uncovered: ", loose)
	_check("every word and picture on a live combat screen is marked or on the needs-none list; a planted unmarked label fails",
		loose.is_empty() and planted_loose.size() == 1 and planted_loose[0].find("Stray") != -1
		and matched.get("marked", 0) > 10)
	scene.queue_free()
	await get_tree().process_frame

	# (c) every status and power the cards, moves and registries carry has a glossary entry.
	var phantom_status := StatusEffectData.new()
	phantom_status.effect_name = "Planted"
	phantom_status.description = "Not in the registry."
	var plant_card := _neutral_attack("Plant", 1, 3)
	plant_card.effects.append(_status_effect(phantom_status, 1, false))
	var phantom_power := PowerData.new()
	phantom_power.power_name = "Phantom"
	phantom_power.description = "Not in the registry."
	var power_effect := GainPowerEffect.new()
	power_effect.power = phantom_power
	plant_card.effects.append(power_effect)
	var lacking := _uncovered_statuses_and_powers([])
	var planted_lacking := _uncovered_statuses_and_powers([plant_card])
	print("  (c) %d statuses and %d powers in the registries, and every one on a card or a move, have an entry with their own words" % [
		StatusEffects.ALL.size(), Powers.ALL.size()])
	_check("every status and power on a card, a move or in a registry has a glossary entry with its own words; a planted status and a planted power fail",
		lacking.is_empty() and Array(planted_lacking) == ["Planted", "Phantom"])

	# (d) every effect class a move or a card can carry has a sentence or a reason.
	var bare_move := _enemy_move("Bare", EnemyMove.IntentType.ATTACK, [CardEffect.new()])
	var bare_card := _neutral_attack("Bare Card", 1, 3)
	bare_card.effects.append(CardEffect.new())
	var effects_open := _uncovered_effects([], [], [])
	print("  (d) the effect classes, with whether a move says them and what a card shows:")
	for effect_class in EFFECT_COVERAGE:
		print("      %-22s move sentence: %-3s  card: %s" % [effect_class,
			"yes" if EFFECT_COVERAGE[effect_class][0] else "no", EFFECT_COVERAGE[effect_class][1]])
	_check("every effect class has an entry, every effect on an enemy's move has a sentence, and every card's effect class is covered",
		effects_open.is_empty())
	_check("a planted effect class with no entry, a planted move effect with no sentence and a planted card effect each fail",
		Array(_uncovered_effects(["PhantomEffect"], [], [])) == ["PhantomEffect"]
		and Array(_uncovered_effects([], [bare_move], [])) == ["CardEffect"]
		and Array(_uncovered_effects([], [], [bare_card])) == ["CardEffect"])


## A screen for the walk: an attack, a debuff and a Defend intent; Block on both sides; a status on
## each side and a power; a hand with a Trick, an Exhaust and a pole card.
func _set_up_the_walk(scene: Control, eng: CombatEngine) -> void:
	var intents := ["Pike Thrust", "Sap Will", "Shroud"]
	for i in 3:
		var foe: EnemyCombatState = eng.enemies[i]
		for move in foe.enemy_data.moves:
			if move.move_name == intents[i]:
				foe.current_intent = move
	eng.enemies[0].stats.apply_status(StatusEffects.WEAK, 1)
	eng.enemies[1].stats.block = 4
	eng.player_stats.block = 5
	eng.player_stats.apply_status(StatusEffects.VULNERABLE, 1)
	eng.player_stats.add_power(Powers.DETACHMENT, 1)
	var trick := _neutral_attack("Trick Probe", 1, 4)
	trick.trick = true
	var exhaust := _neutral_attack("Exhaust Probe", 1, 4)
	exhaust.exhaust = true
	eng.piles.hand.clear()
	eng.piles.hand.append(trick)
	eng.piles.hand.append(exhaust)
	for card in CardPool.build_emo_primary_pool():
		if card.personality == CardData.PersonalityType.PRIMARY:
			eng.piles.hand.append(card.duplicate_card())
			break
	scene._refresh_ui()


## The words of `found` that are neither a glossary term nor on the not-a-term list.
func _uncovered_words(found: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	for word in found:
		if not Glossary.has(word) and not NOT_TERMS.has(word):
			out.append(word)
	return out


## Caedmon's phase change is restaged, and the fight is held for it (decided 10 Nov): from
## the break until he is up, no card is played, nothing in the pack is used and the turn does not
## end; an enemy turn under a hold resolves no intent until it lifts. Then the fight goes on.
func _test_restage_holds() -> void:
	print("-- The restage holds the fight --")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 424242)
	RunManager.add_consumable(ConsumablePool.get_consumable(&"traveller_salve"))
	RunManager.pending_enemies.clear()
	RunManager.pending_enemies.append(EnemyPool.sir_caedmon())
	var scene = load("res://scenes/combat/combat_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	for i in 4:
		await get_tree().process_frame
	var eng: CombatEngine = scene.combat_engine
	var boss: EnemyCombatState = eng.enemies[0]
	eng.player_stats.current_hp = eng.player_stats.max_hp - 20  # so the salve would have work to do
	scene.trigger_boss_break(boss)
	_check("the break brings in his next phase", boss.phase_index == 1)
	_check("the break holds the fight", eng.is_held())
	var anim: Dictionary = scene._enemy_anims[boss]
	_check("he goes down on his death strip", anim["state"] == "fall" and anim["staged"])
	var card: CardData = eng.piles.hand[0]
	var hand_before := eng.piles.hand.size()
	_check("no card plays while he is down",
		not eng.can_play_card(card) and not eng.play_card(card, boss.stats) and eng.piles.hand.size() == hand_before)
	_check("nothing in the pack is used while he is down", not eng.can_use_consumable(RunManager.consumables[0]))
	scene._on_end_turn_pressed()
	_check("the turn does not end while he is down",
		eng.phase == CombatEngine.Phase.PLAYER_TURN and scene.end_turn_btn.disabled)
	scene._enemy_play(boss, "hit")
	_check("a flinch does not cut into the fall", anim["state"] == "fall")
	var chips: Control = scene.enemy_nodes[boss].get_child(0).get_node("Place/Statuses")
	var hide_by := Time.get_ticks_msec() + WAIT_CAP_MSEC
	while chips.visible and eng.is_held() and Time.get_ticks_msec() < hide_by:
		await get_tree().process_frame
	_check("his statuses leave with his name while he is down", not chips.visible and eng.is_held())
	var seen := {}
	Engine.time_scale = 4.0
	var until := Time.get_ticks_msec() + WAIT_CAP_MSEC
	while eng.is_held() and Time.get_ticks_msec() < until:
		seen[anim["state"]] = true
		await get_tree().process_frame
	Engine.time_scale = 1.0
	_check("he gets up on the strip played backwards", seen.has("fall") and seen.has("rise"))
	_check("the hold lifts once he is up", not eng.is_held() and not anim["staged"])
	await get_tree().process_frame
	var words_back := true
	for child in scene.enemy_nodes[boss].get_child(0).get_children():
		if child is CanvasItem and child.name != &"Place":
			words_back = words_back and child.modulate.a > 0.99
	_check("his name, bar and intent are back", words_back)
	_check("and his statuses with them", chips.visible and chips.modulate.a > 0.99)
	_check("then the fight is the keeper's again",
		eng.can_play_card(card) and not scene.end_turn_btn.disabled)
	scene.queue_free()
	await get_tree().process_frame

	# An enemy turn under a hold: nobody acts until it lifts, then the turn plays out as before.
	var e2 := CombatEngine.new()
	add_child(e2)
	e2.start_combat([], 80, 80, [EnemyPool.sir_caedmon()])
	var caed: EnemyCombatState = e2.enemies[0]
	for move in caed.enemy_data.phase_movesets[0]:
		if move.move_name == "Vanguard Strike":
			caed.current_intent = move
	e2.player_stats.block = 0
	var hp_before := e2.player_stats.current_hp
	e2.hold()
	e2.end_player_turn()
	_check("a held turn does not end", e2.phase == CombatEngine.Phase.PLAYER_TURN)
	e2.start_enemy_turn()
	Engine.time_scale = 4.0
	var wait := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < wait:
		await get_tree().process_frame
	_check("no intent resolves while the fight is held",
		e2.player_stats.current_hp == hp_before and e2.phase == CombatEngine.Phase.ENEMY_TURN)
	e2.release()
	wait = Time.get_ticks_msec() + WAIT_CAP_MSEC
	while e2.phase != CombatEngine.Phase.PLAYER_TURN and Time.get_ticks_msec() < wait:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	_check("once it lifts, the intent resolves and the turn comes back",
		e2.player_stats.current_hp < hp_before and e2.phase == CombatEngine.Phase.PLAYER_TURN)
	e2.free()
	RunManager.consumables.clear()


func _check_map_at_rest(scene: Node, canvas_children: int, tag: String) -> void:
	_check("%s: the canvas is back at rest" % tag,
		scene.map_canvas.scale == Vector2.ONE and scene.map_canvas.position == Vector2.ZERO)
	_check("%s: the map takes clicks again" % tag, not scene._pledge_anim_active)
	_check("%s: nothing of the flourish is left on the canvas" % tag,
		scene.map_canvas.get_child_count() == canvas_children)
	var settled := true
	var map: MapData = RunManager.current_map
	for id in scene.node_buttons:
		var btn: Button = scene.node_buttons[id]
		var node: MapNode = map.nodes[id]
		settled = settled and btn.scale == Vector2.ONE and btn.z_index == 0 \
			and btn.get_meta("look") == node.look(scene._is_quest_payoff_armed(node))
	_check("%s: every node is its own size, on its layer, showing its real look" % tag, settled)


## The crossing is staged for the clip: it names nothing, changes no map data, and gives the map back
## as it found it. A word or a legend entry on it would be a name it has not been given.
func _test_crossing_stage() -> void:
	print("-- Crossing stage --")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 424242)
	RunManager.current_map = null
	var scene = load("res://scenes/map/map_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	for i in 3:
		await get_tree().process_frame
	var map: MapData = RunManager.current_map
	var at_rest: int = scene.map_canvas.get_child_count()
	var data_before := _map_fingerprint(map)
	var legend_before := _legend_words(scene)

	var crossing := CrossingStage.play(scene)
	var picked: MapNode = crossing._pick_node(map)
	_check("it stands on an ordinary node on floors 8 to 10",
		picked != null and picked.floor_num >= 8 and picked.floor_num <= 10 and picked.quest_payoff_id == &""
		and picked.quest_giver_id == &"" and picked.scripted_event_id == &"")
	_check("it holds the map while it plays", scene._pledge_anim_active)
	_check("the other map waits for the step", crossing._cold_mat.get_shader_parameter("reach") == 0.0)
	var sky := CrossingStage._cold_layer(CrossingStage.COLD_LAYERS[0][0])
	_check("a copy without the pack's layers draws the cold side plain, at the layers' size",
		sky == null or crossing._plain_cold_picture().get_size() == sky.get_size())
	await get_tree().process_frame
	await get_tree().process_frame
	_check("it adds nothing to the legend", _legend_words(scene) == legend_before)
	_check("it changes no map data", _map_fingerprint(map) == data_before)
	_check("the other map never reaches the run", RunManager.current_map == map)
	var cold_ids: Array = crossing._cold_nodes
	_check("the other map has nodes of its own", cold_ids.size() >= 10)
	var colours := {}
	var whole := true
	for destination in CrossingStage.CROSSING_LOOKS:
		var look: Dictionary = CrossingStage.CROSSING_LOOKS[destination]
		whole = whole and look.has("glyph") and look.has("color")
		colours[look.get("color")] = true
	_check("every destination has a look of its own colour",
		whole and colours.size() == CrossingStage.CROSSING_LOOKS.size())
	_check("the crossing shown wears its destination's colour",
		crossing._node_btn.get_theme_stylebox("normal").border_color
		== CrossingStage.CROSSING_LOOKS[CrossingStage.SWAP_REALM]["color"])
	var icon_look: Dictionary = crossing._node_btn.get_meta("look")
	_check("the icon's face leaves its look and legend entry alone", icon_look == picked.look())

	crossing.step_through()
	for i in 3:
		await get_tree().process_frame
	_check("the swap is one call", crossing._cold_mat.get_shader_parameter("reach") > 0.0)
	var worded := false
	for prop in crossing._props:
		worded = worded or prop is Label
	_check("nothing on the stage carries a word", not worded)
	_check("nothing is left to say where you were", crossing._header != null)
	# A clone of the repository has no layer folder at all (the pack's licence keeps the layers out of
	# it); where the folder is, every layer has to be in it.
	if DirAccess.dir_exists_absolute(CrossingStage.COLD_DIR):
		for layer in CrossingStage.COLD_LAYERS:
			_check("the other map's layer exists: %s" % layer[0], ResourceLoader.exists(CrossingStage.COLD_DIR + layer[0]))
	else:
		print("  NOTE the pack's layers are not in this copy, so the other map was drawn plain")

	crossing.close()
	await get_tree().process_frame
	_check_map_at_rest(scene, at_rest, "closed crossing")
	var all_back := true
	for id in scene.node_buttons:
		all_back = all_back and scene.node_buttons[id].modulate.a > 0.0
	_check("every node it hid is back", all_back)
	_check("the icon is an ordinary node again", crossing_node_text(scene, picked))
	_check("the header and the key are back",
		scene._header.modulate.a == 1.0 and scene._legend_plate.modulate.a == 1.0)
	_check("the map's data is still as it was", _map_fingerprint(map) == data_before)

	# Each look of the light, and the road the ink-fading one has to give back.
	for light in CrossingStage.Light.values():
		var look := CrossingStage.play(scene, -1, light)
		await get_tree().process_frame
		look.step_through()
		look.close()
		await get_tree().process_frame
		_check_map_at_rest(scene, at_rest, "closed crossing, light %d" % light)
		var inked := false
		var all_visible := true
		for child in scene.map_canvas.get_children():
			inked = inked or (child is Line2D and child.gradient != null)
		for id in scene.node_buttons:
			all_visible = all_visible and scene.node_buttons[id].modulate.a > 0.0
		_check("light %d gives the roads and nodes back" % light, not inked and all_visible)
	scene.queue_free()
	await get_tree().process_frame
	RunManager.current_map = null


## The Master of Game's choices show what they would bring. Hovering (or focusing) a companion's choice
## draws that companion's deck as card faces at the foot of the page, exactly the cards the fight would
## deal, and leaving the choice takes them away. A choice that is not affordable still shows them, the
## "Leave them" choice shows nothing, and a look draws from no random stream.
func _test_master_of_game_peek() -> void:
	print("-- Master of Game: the companions' cards on hover --")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 515151)
	RunManager.gold = 300
	RunManager.pending_special_event = &"master_of_game"
	var scene: Control = load("res://scenes/event/event_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	var faces := func() -> Array:
		return [] if scene._peek_row == null else scene._peek_row.get_children()
	var names_of := func(row: Array) -> Array:
		var out: Array = []
		for face in row:
			var title: RichTextLabel = face.find_children("*", "RichTextLabel", true, false)[0]
			out.append(title.get_parsed_text())
		return out
	_check("before any look the page shows no companion cards", faces.call().is_empty())
	var streams_before := RngManager.get_save_state()
	var shown_all := true
	var cleared_all := true
	var button_of: Dictionary = {}
	for i in scene.event.choices.size():
		var choice: EventData.EventChoice = scene.event.choices[i]
		if choice.grants_pet != &"":
			button_of[choice.grants_pet] = scene.choice_container.get_child(i)
	for id in PetPool.all_ids():
		var btn: Button = button_of[id]
		btn.mouse_entered.emit()
		var deck := PetPool.build_cards(id)
		var expected: Array = []
		for card in deck:
			expected.append(card.card_name)
		var row: Array = faces.call()
		var ok: bool = row.size() == deck.size() and names_of.call(row) == expected
		_check("hovering the %s shows exactly its %d cards, %s" % [id, deck.size(), ", ".join(expected)], ok)
		btn.mouse_exited.emit()
		_check("leaving the %s clears them" % id, faces.call().is_empty())
	_check("a look at every companion's cards draws from no random stream",
		RngManager.get_save_state() == streams_before)

	var hawk_btn: Button = button_of[&"hawk"]
	var ferret_btn: Button = button_of[&"ferret"]
	hawk_btn.mouse_entered.emit()
	ferret_btn.mouse_exited.emit()
	hawk_btn.mouse_exited.emit()
	ferret_btn.mouse_entered.emit()
	_check("moving from one choice to the next leaves only the second one's cards",
		names_of.call(faces.call()) == PetPool.build_cards(&"ferret").map(func(c): return c.card_name))
	ferret_btn.mouse_exited.emit()
	hawk_btn.focus_entered.emit()
	_check("focus on a companion's choice shows its cards, as the pointer does",
		names_of.call(faces.call()) == PetPool.build_cards(&"hawk").map(func(c): return c.card_name))
	hawk_btn.focus_exited.emit()
	_check("and focus leaving clears them", faces.call().is_empty())

	var leave_btn: Button = scene.choice_container.get_child(scene.event.choices.size() - 1)
	leave_btn.mouse_entered.emit()
	_check("hovering \"Leave them\" shows nothing", faces.call().is_empty())
	leave_btn.mouse_exited.emit()
	scene.queue_free()
	await get_tree().process_frame

	# Too poor to buy: the choice is shut, but its cards can still be read.
	RunManager.gold = 10
	RunManager.pending_special_event = &"master_of_game"
	var poor: Control = load("res://scenes/event/event_scene.tscn").instantiate()
	get_tree().root.add_child(poor)
	await get_tree().process_frame
	var poor_btn: Button = poor.choice_container.get_child(0)
	poor_btn.mouse_entered.emit()
	_check("a choice that cannot be afforded is shut, and still shows its cards",
		poor_btn.disabled and poor._peek_row.get_child_count() == PetPool.build_cards(&"hound").size())
	poor_btn.mouse_exited.emit()
	poor.queue_free()
	await get_tree().process_frame
	RunManager.gold = 100


## The seed catalogue meets every special event through the list the linter gathers from
## SpecialEvents.build's own text. Each id on that list must open the real screen on an event the
## rules build for it, and the list must hold no id twice, so the catalogue never meets an event twice
## or misses one. The same ids are built again with no screen loaded.
func _test_catalogue_special_ids() -> void:
	print("-- Seed catalogue: the special event ids --")
	var ids: Array = load("res://tools/content_linter.gd").special_event_ids()
	var unique := {}
	for id in ids:
		unique[id] = true
	_check("the gathered list of special event ids is whole: no id twice, and the first and last are there",
		ids.size() > 10 and unique.size() == ids.size() and ids.has("sword_in_stone") and ids.has("ygg_mound_given"))
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 515152)
	var opened := true
	for id in ids:
		RunManager.pending_special_event = StringName(id)
		var drawn_before: int = RngManager.event_rng.state
		var scene: Control = load("res://scenes/event/event_scene.tscn").instantiate()
		get_tree().root.add_child(scene)
		await get_tree().process_frame
		# An id the screen does not build falls back to a draw from the pool, which moves the event stream.
		opened = opened and scene.event.event_name != "" and scene.event.choices.size() > 0 \
			and RunManager.pending_special_event == &"" and RngManager.event_rng.state == drawn_before
		scene.queue_free()
		await get_tree().process_frame
	_check("each special event id on the list opens the real event screen on a built event, never a draw from the pool",
		opened)
	RunManager.pending_special_event = &""
	var stream_before: int = RngManager.event_rng.state
	var built_whole := true
	for id in ids:
		var built: EventData = SpecialEvents.build(StringName(id))
		built_whole = built_whole and built != null and built.event_name != "" and built.choices.size() > 0
	_check("SpecialEvents.build answers every id on the list with no screen loaded, and draws nothing",
		built_whole and RngManager.event_rng.state == stream_before)
	var fallback: EventData = SpecialEvents.build(&"no_such_special_event")
	_check("an id it does not build falls back to a draw from the pool on the event stream, noted as seen",
		fallback != null and RngManager.event_rng.state != stream_before
		and RunManager.events_seen.has(fallback.event_name))


## The event rules answer with no screen loaded. An unknown fight key answers false and leaves nothing
## pending; each known key sets its enemies and its follow-up beat and no reward; the keys the fight
## table scans out of its own text are the keys of the follow-up table; a wager draws once, from the
## loot stream and no other; and the scans that hand the tools their lists find what they should.
func _test_event_resolver() -> void:
	print("-- Event resolver --")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 515153)
	RunManager.pending_enemies.clear()
	RunManager.pending_event_combat = false
	RunManager.pending_special_event = &""
	_check("an unknown fight key answers false and leaves nothing pending",
		not EventResolver.start_fight(&"no_such_fight") and RunManager.pending_enemies.is_empty()
		and not RunManager.pending_event_combat and RunManager.pending_special_event == &"")
	var keys: Array = load("res://tools/content_linter.gd").event_fight_keys()
	var table_keys: Array = []
	for k in EventResolver.FIGHT_FOLLOW_UP:
		table_keys.append(String(k))
	var sorted_scan := keys.duplicate()
	sorted_scan.sort()
	table_keys.sort()
	_check("the fight table's own arms and its follow-up table name the same fights, seven of them",
		sorted_scan == table_keys and keys.size() == 7)
	var every_fight_set := true
	for k in EventResolver.FIGHT_FOLLOW_UP:
		RunManager.pending_enemies.clear()
		RunManager.pending_special_event = &""
		RunManager.pending_gold_reward = 99
		var started := EventResolver.start_fight(k)
		every_fight_set = every_fight_set and started and not RunManager.pending_enemies.is_empty() \
			and RunManager.pending_event_combat and RunManager.pending_gold_reward == 0 \
			and not RunManager.pending_relic_reward \
			and RunManager.pending_special_event == EventResolver.FIGHT_FOLLOW_UP[k] \
			and SpecialEvents.build(RunManager.pending_special_event) != null
	RunManager.pending_enemies.clear()
	RunManager.pending_event_combat = false
	RunManager.pending_special_event = &""
	_check("each known fight sets enemies, no reward and the beat its victory returns to, and that beat is built",
		every_fight_set)
	# A wager: one draw from the loot stream and none from the other four, and the roll decides the gold.
	var wager := EventData.EventChoice.new()
	wager.gamble_win_gold = 40
	wager.gamble_lose_gold = -20
	wager.gamble_win_text = "won"
	wager.gamble_lose_text = "lost"
	var others_before: Array = [RngManager.deck_rng.state, RngManager.enemy_rng.state,
		RngManager.event_rng.state, RngManager.map_rng.state]
	var probe := RandomNumberGenerator.new()
	probe.seed = RngManager.loot_rng.seed
	probe.state = RngManager.loot_rng.state
	var expect_win := probe.randf() < wager.gamble_chance
	EventResolver.roll_choice(wager)
	_check("a wager draws once from the loot stream, and from no other",
		RngManager.loot_rng.state == probe.state
		and others_before == [RngManager.deck_rng.state, RngManager.enemy_rng.state,
			RngManager.event_rng.state, RngManager.map_rng.state]
		and wager.gold_change == (40 if expect_win else -20)
		and wager.result_text == ("won" if expect_win else "lost"))
	var plain := EventData.EventChoice.new()
	var loot_before: int = RngManager.loot_rng.state
	EventResolver.roll_choice(plain)
	_check("a choice with no roll draws nothing", RngManager.loot_rng.state == loot_before)
	var ids: Array = load("res://tools/content_linter.gd").special_event_ids()
	_check("the scans that hand the tools their lists find the special ids and the fight keys",
		ids.has("sword_in_stone") and ids.has("ygg_mound_given") and keys.has("sword_guardian")
		and keys.has("haugbui_gift"))


## A move as one line: its name, its intent, its weight, and each effect's value in order.
func _move_words(move: EnemyMove) -> String:
	var parts: PackedStringArray = []
	for fx in move.effects:
		if fx is DamageEffect:
			parts.append("damage %d" % fx.value)
		elif fx is BlockEffect:
			parts.append("block %d" % fx.value)
		elif fx is StatusApplyEffect:
			parts.append("%s %d%s" % [fx.status_effect.effect_name, fx.value, " self" if fx.apply_to_source else ""])
	return "%s|%s|%s|%s" % [move.move_name, EnemyMove.IntentType.keys()[move.intent_type], move.weight, ", ".join(parts)]


## What a room opens into, with no screen loaded. A Mystery's kind follows its roll at each edge and the
## roll is one draw on the event stream and no other; a fight pays its base and two a floor and says what
## follows it; a weakened elite is the same elite at less health and Weak; an empty table leaves nothing
## pending; an event node on a route with no events is a fight; an armed payoff opens its ambush until
## it is done; the later acts' bosses are the ones the map screen once built; a Mystery's repaint hook
## runs after the roll and before the room.
func _test_room_rules() -> void:
	print("-- Room rules --")
	var kind_at := {0.0: MapNode.NodeType.COMBAT, 0.399: MapNode.NodeType.COMBAT,
		0.4: MapNode.NodeType.EVENT, 0.599: MapNode.NodeType.EVENT, 0.6: MapNode.NodeType.REST,
		0.799: MapNode.NodeType.REST, 0.8: MapNode.NodeType.SHOP, 0.999: MapNode.NodeType.SHOP}
	var edges_hold := true
	for roll in kind_at:
		edges_hold = edges_hold and RoomRules.mystery_kind(roll) == kind_at[roll]
	_check("a Mystery's kind follows its roll: fight below 0.4, event below 0.6, rest below 0.8, shop above",
		edges_hold)

	RunManager.start_run(CharacterPool.build_emo_hybrid(), 62162)
	RunManager.current_map = MapGenerator.generate(RngManager.map_rng, RunManager.current_realm_id, 1)
	var map: MapData = RunManager.current_map
	var node: MapNode = map.get_nodes_on_floor(5)[0]
	node.node_type = MapNode.NodeType.MYSTERY
	var probe := RandomNumberGenerator.new()
	probe.seed = RngManager.event_rng.seed
	probe.state = RngManager.event_rng.state
	var expected := RoomRules.mystery_kind(probe.randf())
	var others: Array = [RngManager.deck_rng.state, RngManager.enemy_rng.state, RngManager.loot_rng.state,
		RngManager.map_rng.state]
	RoomRules.roll_mystery(node)
	_check("a Mystery's roll is one draw on the event stream and none on the others, and sets its kind",
		node.node_type == expected and RngManager.event_rng.state == probe.state
		and others == [RngManager.deck_rng.state, RngManager.enemy_rng.state, RngManager.loot_rng.state,
			RngManager.map_rng.state])

	# The repaint hook: a seed whose roll is a fight, so the room that follows has enemies to field.
	var fight_seed := 1
	while true:
		probe.seed = fight_seed
		if RoomRules.mystery_kind(probe.randf()) == MapNode.NodeType.COMBAT:
			break
		fight_seed += 1
	node.node_type = MapNode.NodeType.MYSTERY
	RngManager.event_rng.seed = fight_seed
	RunManager.pending_enemies.clear()
	var seen := {}
	var opened := RoomRules.open(node, func() -> void:
		seen["type"] = node.node_type
		seen["pending"] = RunManager.pending_enemies.size())
	_check("a Mystery calls its repaint after it is a fight and before the fight is set up, then opens it",
		seen.get("type") == MapNode.NodeType.COMBAT and seen.get("pending") == 0
		and opened == RoomRules.Opens.COMBAT and not RunManager.pending_enemies.is_empty())

	# What each fight pays at a floor, and what follows it.
	var pays := true
	var floors := [0, 5]
	for f in floors:
		var at: MapNode = map.get_nodes_on_floor(f)[0]
		for case in [[MapNode.NodeType.COMBAT, 16, false, false], [MapNode.NodeType.ELITE, 34, true, false],
				[MapNode.NodeType.BOSS, 50, true, true]]:
			at.node_type = case[0]
			RunManager.pending_act_complete = false
			var answer := RoomRules.open(at)
			pays = pays and answer == RoomRules.Opens.COMBAT and RunManager.pending_gold_reward == case[1] + 2 * f \
				and RunManager.pending_relic_reward == case[2] and RunManager.pending_relic_is_boss == case[3] \
				and RunManager.pending_act_complete == case[3] and not RunManager.pending_enemies.is_empty()
	_check("a hallway fight pays 16, an elite 34 and the boss 50, and two more a floor; the elite and the boss add a relic and the boss ends the act",
		pays)
	map.floor_base = 10
	node.node_type = MapNode.NodeType.COMBAT
	RoomRules.open(node)
	_check("a far map's depth counts: the same room on a map ten floors in pays two a floor more",
		RunManager.pending_gold_reward == 16 + 2 * (10 + node.floor_num))
	map.floor_base = 0

	# A weakened elite is the same elite, with less health and Weak 2 to start.
	EnemyPool.reset_encounter_state()
	RngManager.enemy_rng.seed = 5150
	var plain := RoomRules.elite_encounter(false)
	EnemyPool.reset_encounter_state()
	RngManager.enemy_rng.seed = 5150
	var weak := RoomRules.elite_encounter(true)
	_check("a weakened elite is the same elite at less health, with Weak 2 to start and a plain one with nothing",
		plain.size() == 1 and weak.size() == 1 and plain[0].enemy_name == weak[0].enemy_name
		and weak[0].max_health < plain[0].max_health and plain[0].starting_statuses.is_empty()
		and weak[0].starting_statuses.size() == 1 and weak[0].starting_statuses[0][0] == StatusEffects.WEAK
		and weak[0].starting_statuses[0][1] == 2)

	# An empty table: nothing pending, the act unfinished, the room not left open.
	RunManager.pending_enemies.clear()
	RunManager.pending_act_complete = true
	RunManager.pending_gold_reward = 0
	RunManager.room_open = true
	var empty: Array[EnemyData] = []
	_check("an empty table opens nothing and leaves no fight pending, the act unfinished and the room closed",
		RoomRules.start_combat(empty, 30, true, true) == RoomRules.Opens.NOTHING
		and RunManager.pending_enemies.is_empty() and not RunManager.pending_act_complete
		and not RunManager.room_open and RunManager.pending_gold_reward == 0)

	# Event nodes: a giver's plea, a scripted beat, a route with events, one with none.
	var ev: MapNode = map.get_nodes_on_floor(3)[0]
	ev.node_type = MapNode.NodeType.EVENT
	ev.quest_giver_id = &"raiders"
	RunManager.pending_special_event = &""
	var plea := RoomRules.open(ev)
	var plea_id := RunManager.pending_special_event
	ev.quest_giver_id = &""
	ev.scripted_event_id = &"master_of_game"
	RunManager.pending_special_event = &""
	var scripted := RoomRules.open(ev)
	var scripted_id := RunManager.pending_special_event
	ev.scripted_event_id = &""
	RunManager.pending_special_event = &""
	var plain_event := RoomRules.open(ev)
	_check("an event node opens its giver's plea, its scripted beat, or an event from the pool with none pending",
		plea == RoomRules.Opens.EVENT and plea_id == &"raider_plea" and scripted == RoomRules.Opens.EVENT
		and scripted_id == &"master_of_game" and plain_event == RoomRules.Opens.EVENT
		and RunManager.pending_special_event == &"")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 62162, &"yggdrasil")
	RunManager.current_map = MapGenerator.generate(RngManager.map_rng, RunManager.current_realm_id, 1)
	var far_event: MapNode = RunManager.current_map.get_nodes_on_floor(2)[0]
	far_event.node_type = MapNode.NodeType.EVENT
	RunManager.pending_enemies.clear()
	_check("an event node on a route with no events is a fight, paying as a hallway fight does",
		RoomRules.open(far_event) == RoomRules.Opens.COMBAT and not RunManager.pending_enemies.is_empty()
		and RunManager.pending_gold_reward == 16 + 2 * far_event.floor_num)
	var stone: MapNode = RunManager.current_map.get_nodes_on_floor(3)[0]
	stone.node_type = MapNode.NodeType.SWORD_IN_STONE
	RunManager.pending_special_event = &""
	_check("the Sword opens its event, a rest a rest and a shop a shop",
		RoomRules.open(stone) == RoomRules.Opens.EVENT and RunManager.pending_special_event == &"sword_in_stone"
		and RoomRules.open(_node_of(MapNode.NodeType.REST)) == RoomRules.Opens.REST
		and RoomRules.open(_node_of(MapNode.NodeType.SHOP)) == RoomRules.Opens.SHOP)

	# An armed payoff routes to its ambush until the hunt is done.
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 62162)
	RunManager.current_map = MapGenerator.generate(RngManager.map_rng, RunManager.current_realm_id, 1)
	var payoff: MapNode = RunManager.current_map.get_nodes_on_floor(4)[0]
	payoff.node_type = MapNode.NodeType.COMBAT
	payoff.quest_payoff_id = &"raiders"
	var unarmed := not RoomRules.is_payoff_armed(payoff)
	RunManager.arm_quest(&"raiders")
	RunManager.pending_special_event = &""
	var armed := RoomRules.is_payoff_armed(payoff)
	var ambush := RoomRules.open(payoff)
	var ambush_id := RunManager.pending_special_event
	RunManager.complete_quest(&"raiders")
	RunManager.pending_special_event = &""
	var done := RoomRules.open(payoff)
	_check("an armed payoff opens its ambush event, and the node is its own kind again once the hunt is done",
		unarmed and armed and ambush == RoomRules.Opens.EVENT and ambush_id == &"raider_ambush"
		and done == RoomRules.Opens.COMBAT and RunManager.pending_special_event == &""
		and RoomRules.ambush_event(&"campfire") == &"campfire_ambush" and RoomRules.ambush_event(&"x") == &"")

	# The act bosses: Sir Caedmon in act one, the map screen's placeholders in acts two and three.
	var boss1 := RoomRules.boss_encounter()
	RunManager.current_act = 2
	var boss2 := RoomRules.boss_encounter()
	RunManager.current_act = 3
	var boss3 := RoomRules.boss_encounter()
	RunManager.current_act = 1
	var warden := ["Soul Rend|ATTACK|2.0|damage 12", "Dark Barrier|DEFEND|1.0|block 18, Strength 2 self",
		"Annihilate|ATTACK|0.3|damage 30", "Wither|DEBUFF|0.7|Weak 2, Poison 4"]
	var ends := ["Unravel|ATTACK|2.0|damage 15", "Rewrite|DEFEND|0.8|block 25, Strength 3 self",
		"Erase|ATTACK|0.25|damage 40", "Silence|DEBUFF|0.6|Weak 3, Vulnerable 2"]
	var warden_moves: Array = []
	for m in boss2[0].moves:
		warden_moves.append(_move_words(m))
	var end_moves: Array = []
	for m in boss3[0].moves:
		end_moves.append(_move_words(m))
	_check("act one's boss is Sir Caedmon; act two's is the Hollow Warden and act three's Fable's End, with the moves they had",
		boss1.size() == 1 and boss1[0].enemy_name == "Sir Caedmon"
		and boss2.size() == 1 and boss2[0].enemy_name == "Hollow Warden" and boss2[0].max_health == 180
		and warden_moves == warden
		and boss3.size() == 1 and boss3[0].enemy_name == "Fable's End" and boss3[0].max_health == 250
		and end_moves == ends)
	RunManager.pending_enemies.clear()
	RunManager.pending_special_event = &""
	RunManager.pending_act_complete = false
	RunManager.pending_gold_reward = 0
	RunManager.pending_relic_reward = false
	RunManager.pending_relic_is_boss = false
	RunManager.room_open = false


## A bare node of a kind, for a check that only needs the room's kind.
func _node_of(kind: MapNode.NodeType) -> MapNode:
	var n := MapNode.new()
	n.node_type = kind
	return n


## R9: an event's page keeps its story. The opening stays when a choice is taken, the choice stays as a
## marked line with its result and summary under it, and the Reliquary's next stage goes on below in
## the same scene. Across the chapel beast's fight the page is carried to the stage it returns to,
## taken once, and a page left for some other id is dropped.
func _test_event_page() -> void:
	print("-- Event page --")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 424242)
	var entry := EventPool._reliquary()
	RunManager.pending_special_event = &"reliquary"
	var scene: Control = load("res://scenes/event/event_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	await get_tree().process_frame
	_check("an event opens on its description with its choices under it",
		scene._told.size() == 1 and scene._told[0].text == entry.description
		and scene.choice_container.get_child_count() == entry.choices.size())
	scene._on_choice_selected(0)  # cross the yard: -6 HP, then the struck stage
	await get_tree().process_frame
	var kinds: Array = []
	for part in scene._parts:
		kinds.append(part["kind"])
	_check("the opening, the choice taken, its result and summary stay, then the next stage",
		kinds == ["text", "choice", "text", "summary", "rule", "text"]
		and scene._parts[1]["text"] == entry.choices[0].text
		and scene._parts[2]["text"] == entry.choices[0].result_text
		and scene._parts[3]["text"] == "-6 HP")
	_check("what has been read steps back, and the choice taken stays bright",
		scene._told[0].self_modulate == scene.STORY_PAST and scene._told[1].self_modulate == Color.WHITE)
	var struck: EventData = SpecialEvents.build(&"reliquary_struck")
	_check("the struck stage plays in the same scene, with its own choices",
		scene.desc_label.text == struck.description and RunManager.pending_special_event == &""
		and scene.choice_container.get_child_count() == struck.choices.size())

	# Staying with her starts the chapel beast's fight. The fight is not launched here: the hand-off is
	# checked on its own, with the id the fight sets.
	var stay: EventData.EventChoice = scene.event.choices[1]
	scene._take_choice(stay)
	RunManager.pending_special_event = &"reliquary_won"
	scene._carry_story_into_fight()
	var carried_parts: int = scene._parts.size()
	_check("the page goes with the fight to the stage it returns to, ending on the choice that started it",
		RunManager.event_story.get("resume") == &"reliquary_won"
		and RunManager.event_story["parts"].size() == carried_parts
		and RunManager.event_story["parts"][-1]["text"] == stay.text)
	scene.queue_free()
	await get_tree().process_frame
	var won: Control = load("res://scenes/event/event_scene.tscn").instantiate()
	get_tree().root.add_child(won)
	await get_tree().process_frame
	_check("after the fight the page opens on the story so far, then the won stage under a rule",
		won._parts.size() == carried_parts + 2 and won._parts[carried_parts]["kind"] == "rule"
		and won._parts[0]["text"] == entry.description
		and won.desc_label.text == won.event.description and won._told[0].self_modulate == won.STORY_PAST)
	_check("the carried page is taken once", RunManager.event_story.is_empty())
	won.queue_free()
	await get_tree().process_frame

	# A page left for another id is dropped, never shown on the next event.
	RunManager.event_story = {"resume": &"raider_victory", "parts": [{"kind": "text", "text": "stale"}]}
	RunManager.pending_special_event = &"reliquary"
	var other: Control = load("res://scenes/event/event_scene.tscn").instantiate()
	get_tree().root.add_child(other)
	await get_tree().process_frame
	_check("a page left for another stage is dropped", other._parts.size() == 1 and RunManager.event_story.is_empty())
	# A one-stage outcome appends too: heed the warning, and the description stays above the result.
	other._on_choice_selected(1)
	await get_tree().process_frame
	var leave_found := false
	for c in other._story.get_children():
		if c is Button and c.text == "Continue":
			leave_found = true
	_check("a one-stage event keeps its description above the result, with Continue at the foot",
		other._parts.size() >= 3 and other._parts[0]["text"] == entry.description
		and other._parts[2]["text"] == entry.choices[1].result_text and leave_found)
	other.queue_free()
	await get_tree().process_frame
	RunManager.pending_special_event = &""


func crossing_node_text(scene: Node, node: MapNode) -> bool:
	return scene.node_buttons[node.id].text == node.look()["glyph"]


func _map_fingerprint(map: MapData) -> String:
	var parts: PackedStringArray = []
	for id in map.nodes:
		var n: MapNode = map.nodes[id]
		parts.append("%d:%d:%s:%s:%s:%s:%s" % [id, n.node_type, n.weakened, n.quest_giver_id, n.quest_payoff_id,
			n.scripted_event_id, n.next_nodes])
	parts.append("at %d, %d changes" % [map.current_node_id, map.pledge_changes.size()])
	return "|".join(parts)


func _legend_words(scene: Node) -> PackedStringArray:
	var words: PackedStringArray = []
	for row in scene._legend_key.get_children():
		if not row.is_queued_for_deletion():
			words.append(row.get_child(1).text)
	return words


## R3: the node key sits in the left margin clear of every node and names what the map shows, once a
## kind. Pointing at an entry rings every node of that kind and steps the rest back, the pulse waits
## while it does, and leaving the entry gives every node its light back.
func _test_map_key() -> void:
	print("-- Map key --")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 424242)
	RunManager.realm_config = RealmConfig.new()
	RunManager.current_map = null
	var scene = load("res://scenes/map/map_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	for i in 3:
		await get_tree().process_frame
	var kinds := {}
	var leftmost := INF
	for id in scene.node_buttons:
		var btn: Button = scene.node_buttons[id]
		kinds[btn.get_meta("look")["name"]] = true
		leftmost = minf(leftmost, btn.global_position.x)
	var rows: Array = scene._legend_key.get_children()
	_check("the key sits in the left margin, clear of every node",
		scene._legend_plate.get_parent() == scene and scene._legend_plate.get_global_rect().end.x < leftmost)
	_check("the key names every kind the map shows, once", rows.size() == kinds.size() and rows.size() > 3)

	var kind: String = rows[0].get_child(1).text
	scene._update_node_states()
	var before := {}
	var matching := 0
	for id in scene.node_buttons:
		before[id] = scene.node_buttons[id].modulate
		if scene.node_buttons[id].get_meta("look")["name"] == kind:
			matching += 1
	var canvas_at_rest: int = scene.map_canvas.get_child_count()
	rows[0].mouse_entered.emit()
	var lit_right := true
	for id in scene.node_buttons:
		var btn: Button = scene.node_buttons[id]
		if btn.get_meta("look")["name"] == kind:
			lit_right = lit_right and btn.modulate == Color.WHITE
		else:
			lit_right = lit_right and is_equal_approx(btn.modulate.a, scene.LEGEND_DIM)
	_check("pointing at %s rings each of its %d nodes" % [kind, matching],
		scene._legend_rings.size() == matching and matching > 0)
	_check("and lights them while the rest step back", lit_right)
	await get_tree().process_frame
	var held := true
	for id in scene.node_buttons:
		if scene.node_buttons[id].get_meta("look")["name"] != kind:
			held = held and is_equal_approx(scene.node_buttons[id].modulate.a, scene.LEGEND_DIM)
	_check("the pulse waits while the key points", held)
	rows[0].mouse_exited.emit()
	var given_back := true
	for id in scene.node_buttons:
		given_back = given_back and scene.node_buttons[id].modulate == before[id]
	_check("leaving the entry gives every node its light back",
		given_back and scene._legend_rings.is_empty() and scene.map_canvas.get_child_count() == canvas_at_rest)
	scene.queue_free()
	await get_tree().process_frame
	RunManager.current_map = null


## The card face moves sentences between zones and must never lose or change one: for every shipped
## card, its zones hold exactly the words of its description, printed and in combat.
## The end screen, with no Steam page yet, asks the player to follow the game: a heading and two
## buttons to the site and the Discord, and no wishlist block.
func _test_end_screen_follow() -> void:
	var saved_titles := RunManager.earned_title_ids.duplicate()
	var script = load("res://scenes/demo/demo_end_scene.gd")
	var scene: Node = load("res://scenes/demo/demo_end_scene.tscn").instantiate()
	add_child(scene)
	var texts: Array = []
	for n in scene.find_children("*", "", true, false):
		if n is Label or n is Button:
			texts.append(n.text)
	_check("the end screen with no Steam page shows the follow block: its heading and both links",
		script.WISHLIST_URL == "" and texts.has("Follow Mythworn as it grows")
		and texts.has("mythworn.com") and texts.has("Join the Discord"))
	_check("the end screen shows no wishlist words while there is no Steam page",
		not texts.has("Wishlist Mythworn on Steam") and not texts.has("Wishlist: coming soon"))
	_check("the follow links point at the site and the Discord invite",
		script.SITE_URL == "https://mythworn.com" and script.DISCORD_URL.begins_with("https://discord.gg/"))
	scene.queue_free()
	RunManager.earned_title_ids.assign(saved_titles)


## Every character outside ASCII that the game's scripts write into a string can be drawn by every
## font the game draws words with: each holds it itself or through the symbol font set under it at
## startup. A browser build has no system fonts to borrow from, so a character none of them holds is
## an empty box there; this keeps a new symbol from shipping that way.
func _test_every_drawn_symbol_has_a_font() -> void:
	var symbol_font = load("res://scripts/autoloads/symbol_font.gd")
	var fonts := {"Godot's default font": ThemeDB.fallback_font}
	for path in symbol_font.DRAWING_FONT_PATHS:
		fonts[path.get_file()] = load(path)
	var symbols: Font = load(symbol_font.SYMBOL_FONT_PATH)
	var wired := true
	for key in fonts:
		wired = wired and fonts[key] != null and fonts[key].fallbacks.has(symbols)
	_check("the symbol font sits under Godot's default font and every bundled face but the numerals'", wired)

	var found := {}  # character -> the first "file:line" that writes it
	for root in ["res://scripts", "res://scenes"]:
		_collect_string_chars(root, found)
	var missing: PackedStringArray = []
	for c in found:
		for key in fonts:
			if not _font_draws(fonts[key], c.unicode_at(0)):
				missing.append("U+%04X in %s, not drawn by %s" % [c.unicode_at(0), found[c], key])
	_check("every one of the %d characters outside ASCII in the game's strings has a font that draws it%s"
		% [found.size(), "" if missing.is_empty() else ": " + "; ".join(missing)], missing.is_empty() and found.size() > 20)
	var numerals: Font = load(CardFace.NUMERAL_FONT_PATH)
	var held := true
	for c in "0123456789X×":
		held = held and numerals.has_char(c.unicode_at(0))
	_check("Castoro, which has no symbol font under it, holds every numeral it prints, × included", held)


func _font_draws(font: Font, code: int) -> bool:
	if font.has_char(code):
		return true
	for fb in font.fallbacks:
		if fb and fb.has_char(code):
			return true
	return false


## The characters outside ASCII inside the string literals of every .gd file under `dir`, comments
## skipped.
func _collect_string_chars(dir: String, found: Dictionary) -> void:
	for sub in DirAccess.get_directories_at(dir):
		_collect_string_chars(dir.path_join(sub), found)
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() != "gd":
			continue
		var path := dir.path_join(file)
		var text := FileAccess.get_file_as_string(path)
		var quote := ""  # the open string's delimiter, "" outside a string
		var line := 1
		var i := 0
		while i < text.length():
			var c := text[i]
			if c == "\n":
				line += 1
				if quote.length() == 1:
					quote = ""
				i += 1
				continue
			if quote == "":
				if c == "#":
					while i < text.length() and text[i] != "\n":
						i += 1
					continue
				if c == "\"" or c == "'":
					quote = c.repeat(3) if text.substr(i, 3) == c.repeat(3) else c
					i += quote.length()
					continue
			else:
				if c == "\\":
					i += 2
					continue
				if text.substr(i, quote.length()) == quote:
					i += quote.length()
					quote = ""
					continue
				if c.unicode_at(0) > 127 and not found.has(c):
					found[c] = "%s:%d" % [path.trim_prefix("res://"), line]
			i += 1


## The title's version label says the build is an early one.
func _test_title_says_early_build() -> void:
	var scene: Node = load("res://scenes/title/title_screen.tscn").instantiate()
	add_child(scene)
	var found := false
	for n in scene.find_children("*", "Label", true, false):
		if n.text == "The Camelot Demo · Early build · v0.1":
			found = true
	_check("the title's version label says early build", found)
	scene.queue_free()


func _test_card_face_words() -> void:
	print("-- Card face words --")
	var sets: Array = [CharacterPool.emo_starting_deck(), CardPool._build_generic_pool(),
		CardPool.build_emo_primary_pool(), CardPool.build_emo_secondary_pool(),
		CardPool.build_memory_cards(), [CardPool.get_curse_card(&"clinging_grief")],
		[CardPool.build_excalibur_card()], CardPool.build_hound_cards(), CardPool.build_hawk_cards(),
		CardPool.build_ferret_cards()]
	var stats := CombatantStats.new(80, 80)
	stats.apply_status(StatusEffects.STRENGTH, 2)
	var total := 0
	var printed_ok := 0
	var modified_ok := 0
	for pile in sets:
		for card in pile:
			total += 1
			if _same_words(card.get_face_text(), card.get_generated_description()):
				printed_ok += 1
			else:
				print("   printed differs: %s" % card.card_name)
			if _same_words(card.get_face_text(stats), card.get_modified_description(stats)):
				modified_ok += 1
			else:
				print("   in combat differs: %s" % card.card_name)
	_check("all %d cards' zones hold their printed words" % total, printed_ok == total and total > 50)
	_check("all %d cards' zones hold their words in combat" % total, modified_ok == total and total > 50)
	# The slab's numeral is the bracket: the same function answers both.
	var hit := DamageEffect.new()
	hit.value = 5
	_check("the numeral is the bracket's number", hit.modified_value(stats) == 7 \
		and hit.get_modified_description(stats).begins_with("Deal 5 [7] damage"))
	# An all-enemies card's Passion counts once for every enemy it hits, so its foot says so with
	# the card's own number; a single-target card's foot is as it was, and the rules keep their line.
	var generic: Array[CardData] = CardPool._build_generic_pool()
	var area: Dictionary = {"Sweep": 2, "Whirlwind": 2, "Ripple": 3}
	var area_ok := true
	for area_name in area:
		var area_card: CardData = _card_by_name(generic, area_name)
		if area_card == null:
			area_card = _card_by_name(CardPool.build_emo_primary_pool(), area_name)
		var want := "+%d Passion per enemy." % area[area_name]
		var face_printed: Dictionary = area_card.get_face_text()
		var face_combat: Dictionary = area_card.get_face_text(stats)
		if face_printed["passion"] != want or face_combat["passion"] != want \
				or area_card.get_generated_description().find(want) == -1 \
				or area_card.get_modified_description(stats).find(want) == -1 \
				or face_printed["rules"].find("Hits all enemies.") == -1 \
				or face_printed["passion_total"] != area[area_name]:
			area_ok = false
			print("   area foot wrong: %s -> '%s'" % [area_name, face_printed["passion"]])
	_check("Sweep, Whirlwind and Ripple read +N Passion per enemy. with their own numbers", area_ok)
	var single_ok := 0
	var single_total := 0
	for pile in sets:
		for card in pile:
			if card.target_type == CardData.TargetType.ALL_ENEMIES:
				continue
			for effect in card.get_active_effects():
				if effect is PassionEffect:
					single_total += 1
					if card.get_face_text()["passion"].find(effect.get_description()) != -1 \
							and card.get_face_text()["passion"].find("per enemy") == -1:
						single_ok += 1
	_check("a single-target card's Passion foot is unchanged (%d cards)" % single_total,
		single_total > 10 and single_ok == single_total)
	var shield_wall: CardData = _card_by_name(generic, "Shield Wall")
	_check("Shield Wall's foot still reads +2 Passion.", shield_wall.get_face_text()["passion"] == "+2 Passion.")


func _same_words(face: Dictionary, whole: String) -> bool:
	var a: PackedStringArray = (face["rules"] + " " + face["passion"] + " " + face["trick"]).split(" ", false)
	var b: PackedStringArray = whole.replace("\n", " ").split(" ", false)
	a.sort()
	b.sort()
	return a == b


## The forgotten relics. Six dormant forms roll in the reward pool, each naming a woken
## form one rarity up that never rolls; the offer is guaranteed while the keeper carries none; a
## record site builds one waking option per dormant relic carried and none otherwise; waking
## replaces the relic in place; the engine applies a woken relic's second effect, the girdle's
## ward and the scabbard's guard; and a record site is seated late in every act.
func _test_forgotten_relics() -> void:
	_reset_consumable_state()
	RunManager.relics.clear()
	var dormant := ["A Plain Shield", "An Unpicked Banner", "A Rubbed Brass",
		"A Faded Girdle", "A Bare Scabbard", "A Bone Comb"]
	var woken := ["The Hart's Shield", "The Oak Banner", "The Brass of Sir Aldric",
		"The Green Girdle", "Excalibur's Scabbard", "Harja"]
	var pool_names := PackedStringArray()
	for r in RelicPool._build_pool():
		pool_names.append(r.relic_name)
	var pairs_ok := true
	var dormant_roll := true
	var woken_never := true
	var up_one := true
	var tells := true
	var lines := true
	var second := true
	for i in 6:
		var d := RelicPool.get_relic_by_name(dormant[i])
		var w := RelicPool.get_relic_by_name(woken[i])
		if d == null or w == null:
			pairs_ok = false
			continue
		if String(d.wakes_into) != woken[i] or String(w.woken_from) != dormant[i] \
				or not d.is_dormant() or d.is_woken() or not w.is_woken() or w.is_dormant():
			pairs_ok = false
		if dormant[i] not in pool_names:
			dormant_roll = false
		if woken[i] in pool_names:
			woken_never = false
		if int(w.rarity) != int(d.rarity) + 1 or w.trigger != d.trigger or w.effect != d.effect:
			up_one = false
		if d.description.find(" once.") == -1 and d.description.find("still show") == -1 \
				and d.description.find("worn smooth") == -1 \
				and d.description.find("no one here can read") == -1:
			tells = false
		if d.wake_line == "" or d.short_name == "" or d.wake_line.find(String.chr(0x2014)) != -1:
			lines = false
		if w.effect2 == RelicData.RelicEffect.NONE and w.value2 <= 0:
			second = false
	_check("six dormant relics each name a woken form, and the woken form names it back", pairs_ok)
	_check("every dormant form rolls in the reward pool and no woken form ever does",
		dormant_roll and woken_never)
	_check("each woken form keeps its trigger and effect, one rarity up, with a second effect or an engine number",
		up_one and second)
	_check("each dormant text carries one line of absence, and each has a short name and a wake line",
		tells and lines)
	_check("the dormant names are known in a stable order", RelicPool.dormant_names().size() == 6)
	var brass := RelicPool.get_relic_by_name("A Rubbed Brass")
	var aldric := RelicPool.get_relic_by_name("The Brass of Sir Aldric")
	var bookmark := RelicPool.get_relic_by_name("Gilded Bookmark")
	_check("the rubbed brass rolls at Common under the Gilded Bookmark, and wakes at the Bookmark's rarity",
		brass != null and aldric != null and bookmark != null
		and brass.rarity == RelicData.RelicRarity.COMMON
		and bookmark.rarity == RelicData.RelicRarity.UNCOMMON
		and aldric.rarity == bookmark.rarity
		and brass.value < bookmark.value and aldric.value >= bookmark.value)

	# --- Carrying and waking: in place, once, only the one named.
	var shield := RelicPool.get_relic_by_name("A Plain Shield")
	var comb := RelicPool.get_relic_by_name("A Bone Comb")
	var quill := RelicPool.get_relic_by_name("Iron Quill")
	_check("with no relics the keeper carries no forgotten relic",
		not RunManager.carries_forgotten_relic() and RunManager.get_forgotten_relics().is_empty())
	RunManager.add_relic(quill)
	RunManager.add_relic(shield)
	RunManager.add_relic(comb)
	_check("the dormant relics carried are listed in pickup order, and an ordinary one is not",
		RunManager.get_forgotten_relics().size() == 2 and RunManager.get_forgotten_relics()[0] == shield
		and RunManager.carries_forgotten_relic())
	var hart := RunManager.wake_relic_by_name("A Plain Shield")
	_check("waking the shield puts The Hart's Shield in its slot and leaves the comb asleep",
		hart != null and hart.relic_name == "The Hart's Shield" and RunManager.relics[1] == hart
		and RunManager.relics[2] == comb and RunManager.get_forgotten_relics().size() == 1
		and RunManager.has_relic("The Hart's Shield") and not RunManager.has_relic("A Plain Shield"))
	_check("a woken relic cannot be woken again, and a name not carried wakes nothing",
		RunManager.wake_relic_by_name("The Hart's Shield") == null
		and RunManager.wake_relic_by_name("A Faded Girdle") == null)
	_check("a keeper holding a woken relic still counts as carrying a forgotten one",
		RunManager.carries_forgotten_relic())

	# --- The offer: with none carried every pick holds a dormant relic; with one, the roll is
	# ordinary; the dormant form of a woken relic is never offered again.
	RunManager.relics.clear()
	var offered_each_time := true
	for s in 20:
		var picks := RelicPool.get_reward_choices(_seeded(900 + s), 3, [])
		var has_dormant := false
		for r in picks:
			if r.is_dormant():
				has_dormant = true
		if not has_dormant:
			offered_each_time = false
	_check("while the keeper carries no forgotten relic, every relic pick of three includes a dormant one",
		offered_each_time)
	RunManager.add_relic(hart)
	var never_again := true
	var ordinary_sometimes := false
	for s in 20:
		var picks := RelicPool.get_reward_choices(_seeded(900 + s), 3, RunManager.get_owned_relic_names())
		var has_dormant := false
		for r in picks:
			if r.relic_name == "A Plain Shield":
				never_again = false
			if r.is_dormant():
				has_dormant = true
		if not has_dormant:
			ordinary_sometimes = true
	_check("with The Hart's Shield carried A Plain Shield never rolls, and the roll is ordinary again",
		never_again and ordinary_sometimes)
	_check("a seeded roll with the offer is the same roll twice",
		_relic_names(RelicPool.get_reward_choices(_seeded(77), 3, []))
		== _relic_names(RelicPool.get_reward_choices(_seeded(77), 3, [])))

	# --- The engine: the second effect, the girdle's ward, the scabbard's guard.
	var deck: Array[CardData] = []
	for i in 10:
		deck.append(_neutral_attack("Card %d" % i, 1, 6))
	RunManager.relics.clear()
	RunManager.add_relic(hart)
	var eng := CombatEngine.new()
	add_child(eng)
	eng.start_combat(deck, 50, 50, [_dummy_attacker()])
	_check("The Hart's Shield opens a fight with 8 Block and 1 Poise, the Block landing first",
		eng.player_stats.block == 8 and eng.player_stats.get_status_stacks(StatusEffects.DEXTERITY) == 1)
	eng.free()
	RunManager.relics.clear()
	RunManager.add_relic(RelicPool.get_relic_by_name("The Oak Banner"))
	RunManager.add_relic(RelicPool.get_relic_by_name("Harja"))
	eng = CombatEngine.new()
	add_child(eng)
	eng.start_combat(deck, 50, 50, [_dummy_attacker()])
	_check("The Oak Banner and Harja: 1 Strength, 1 Poise and two extra cards in the opening hand",
		eng.player_stats.get_status_stacks(StatusEffects.STRENGTH) == 1
		and eng.player_stats.get_status_stacks(StatusEffects.DEXTERITY) == 1
		and eng.piles.hand.size() == 7)
	eng.free()
	RunManager.relics.clear()
	RunManager.add_relic(RelicPool.get_relic_by_name("The Brass of Sir Aldric"))
	RunManager.max_hp = 50
	RunManager.current_hp = 40
	RunManager.gold = 0
	eng = CombatEngine.new()
	add_child(eng)
	eng.start_combat(deck, 40, 50, [_dummy_attacker()])
	eng.deal_damage(eng.enemies[0].stats, 999, eng.player_stats)
	eng.check_battle_end()
	_check("The Brass of Sir Aldric pays 15 gold and mends 6 when a fight ends",
		RunManager.gold == 15 and RunManager.current_hp == 46)
	eng.free()
	RunManager.relics.clear()
	RunManager.add_relic(RelicPool.get_relic_by_name("The Green Girdle"))
	eng = CombatEngine.new()
	add_child(eng)
	eng.start_combat(deck, 10, 50, [_dummy_attacker()])
	var foe := eng.enemies[0].stats
	eng.deal_damage(eng.player_stats, 30, foe)
	_check("The Green Girdle turns a felling blow into 1 HP, once, and the fight goes on",
		eng.player_stats.current_hp == 1 and eng.phase != CombatEngine.Phase.BATTLE_LOST)
	eng.deal_damage(eng.player_stats, 30, foe)
	_check("the second felling blow lands", eng.player_stats.current_hp == 0
		and eng.phase == CombatEngine.Phase.BATTLE_LOST)
	eng.free()
	RunManager.relics.clear()
	RunManager.add_relic(RelicPool.get_relic_by_name("Excalibur's Scabbard"))
	eng = CombatEngine.new()
	add_child(eng)
	eng.start_combat(deck, 50, 50, [_dummy_attacker()])
	foe = eng.enemies[0].stats
	var hp0 := eng.player_stats.current_hp
	eng.deal_damage(eng.player_stats, 20, foe)
	_check("Excalibur's Scabbard takes 1 off an enemy's 20 (after its turn-start mend of 2)",
		hp0 - eng.player_stats.current_hp == 19 and hp0 == 50)
	eng.self_damage(eng.player_stats, 5)
	_check("a cost the player pays themselves is not softened",
		hp0 - eng.player_stats.current_hp == 24)
	eng.free()
	var bare := CombatEngine.new()
	add_child(bare)
	RunManager.relics.clear()
	bare.start_combat(deck, 10, 50, [_dummy_attacker()])
	bare.deal_damage(bare.player_stats, 30, bare.enemies[0].stats)
	_check("without the girdle a felling blow fells", bare.phase == CombatEngine.Phase.BATTLE_LOST)
	bare.free()

	# --- The sites: one waking option per dormant relic carried, none otherwise, and the relic's
	# own wake line in the outcome.
	RunManager.relics.clear()
	var scrip_none: EventData = EventPool._scriptorium()
	var tourn_none: EventData = EventPool._the_tourney()
	var struck_none: EventData = SpecialEvents._build_reliquary_struck_event()
	_check("with no dormant relic the three sites show no waking (4, 3 and 2 options)",
		scrip_none.choices.size() == 4 and tourn_none.choices.size() == 3
		and struck_none.choices.size() == 2 and _wakings(scrip_none) == 0)
	RunManager.add_relic(RelicPool.get_relic_by_name("A Plain Shield"))
	RunManager.add_relic(RelicPool.get_relic_by_name("A Bone Comb"))
	var scrip: EventData = EventPool._scriptorium()
	var tourn: EventData = EventPool._the_tourney()
	var struck: EventData = SpecialEvents._build_reliquary_struck_event()
	_check("with two dormant relics each site shows two wakings, one per relic",
		_wakings(scrip) == 2 and _wakings(tourn) == 2 and _wakings(struck) == 2)
	var shield_wake: EventData.EventChoice = null
	for ch in scrip.choices:
		if ch.wakes_relic == &"A Plain Shield":
			shield_wake = ch
	_check("the Scriptorium names the thing and tells its waking in the outcome",
		shield_wake != null and shield_wake.text.find("the plain shield") != -1
		and shield_wake.result_text.find("a hart, lying down") != -1
		and shield_wake.gold_change == 0 and shield_wake.awarded_title_id == &"")
	EventResolver.apply_effects(shield_wake)
	_check("taking it wakes the shield in place and leaves the comb asleep",
		RunManager.has_relic("The Hart's Shield") and RunManager.get_forgotten_relics().size() == 1)
	_check("the sites resolve as scripted events by id",
		SpecialEvents.build(&"scriptorium").event_name == "The Scriptorium"
		and SpecialEvents.build(&"tourney").event_name == "The Tourney"
		and SpecialEvents.build(&"reliquary").event_name == "The Reliquary")

	# --- The seated record site: once a map, late, one of the three, beside the huntsman.
	var seated := 0
	var late := true
	var ids_ok := true
	var apart := true
	for s in range(40):
		var rng := RandomNumberGenerator.new()
		rng.seed = 1100 + s
		var map := MapGenerator.generate(rng, &"camelot", 1, 1.0, false)
		var found := 0
		var huntsman := -1
		var site := -1
		for id in map.nodes:
			var n: MapNode = map.nodes[id]
			if n.scripted_event_id == MapGenerator.MASTER_OF_GAME_ID:
				huntsman = id
			if n.scripted_event_id in MapGenerator.RECORD_SITE_IDS:
				found += 1
				site = id
				if n.node_type != MapNode.NodeType.EVENT:
					ids_ok = false
				if n.floor_num < MapGenerator.RECORD_SITE_MIN_FLOOR \
						or n.floor_num > MapGenerator.RECORD_SITE_MAX_FLOOR:
					late = false
		if found == 1:
			seated += 1
		if site != -1 and site == huntsman:
			apart = false
	_check("a record site is seated exactly once on every seeded map (%d of 40), late, as an event, never on the huntsman"
		% seated, seated == 40 and late and ids_ok and apart)
	RunManager.relics.clear()
	_reset_consumable_state()


## The number of waking options an event offers.
func _wakings(ev: EventData) -> int:
	var n := 0
	for ch in ev.choices:
		if ch.wakes_relic != &"":
			n += 1
	return n


func _relic_names(relics: Array[RelicData]) -> PackedStringArray:
	var names := PackedStringArray()
	for r in relics:
		names.append(r.relic_name)
	return names


## The names of a companion deck, in its built order.
func _deck_names(deck: Array[CardData]) -> PackedStringArray:
	var names := PackedStringArray()
	for c in deck:
		names.append(c.card_name)
	return names


## True if the Tiltyard's quiet option (the warm mundane one) hands over the hound.
func _tiltyard_grants_hound() -> bool:
	for ev in EventPool._build_pool():
		if ev.event_name == "The Tiltyard":
			for ch in ev.choices:
				if ch.grants_pet == &"hound":
					return true
	return false


## The names of the cards a companion brings over `turns` consecutive player turns, as one string.
func _pet_arrivals(id: StringName, turns: int) -> String:
	RunManager.set_pet(id)
	var eng := _consumable_engine()
	var seen := PackedStringArray()
	for _i in turns:
		eng.piles.hand.clear()
		eng._pet_arrival()
		for c in eng.piles.hand:
			seen.append(c.card_name)
	eng.free()
	return ",".join(seen)


## The Neve collisions: the six generic-fantasy relic names are gone, the pool reads as
## one family, every reward relic says what it is before it says what it does, and no description
## promises a drawback the engine does not apply.
func _test_relic_names() -> void:
	var retired := ["Heartfruit", "Worn Talisman", "Guardian's Sigil", "Seer's Lens",
		"Brand of Fury", "Diadem of Grace", "Field Dressing", "Marching Tonic"]
	var renamed := ["Oak Boards", "Ruled Margin", "Chained Folio", "The Index", "Rubric",
		"Flourish", "Linen Roll", "Hobnails"]
	var none_left := true
	for name in retired:
		if RelicPool.get_relic_by_name(name) != null:
			none_left = false
	var all_resolve := true
	for name in renamed:
		if RelicPool.get_relic_by_name(name) == null:
			all_resolve = false
	_check("the eight retired relic names resolve to nothing", none_left)
	_check("the eight new relic names resolve, in the reward pool and Neve's pool", all_resolve)

	# Every reward relic opens with a sentence about the thing, then the mechanic: the description
	# is longer than a bare mechanic line and ends on one (Catchword and Gilt Spurs set the pattern).
	var bare: PackedStringArray = []
	var uses_old_term: PackedStringArray = []
	for relic in RelicPool._build_pool():
		if relic.description.count(". ") < 1 and relic.description.count(".") < 2:
			bare.append(relic.relic_name)
		if relic.description.find("Dexterity") != -1:
			uses_old_term.append(relic.relic_name)
	_check("every reward relic has a leading line before its mechanic (bare: %s)" % ", ".join(bare),
		bare.is_empty())
	_check("no relic text says Dexterity where the game says Poise (%s)" % ", ".join(uses_old_term),
		uses_old_term.is_empty())

	# Rubric used to say it also made you Vulnerable, which was never applied. The text now says only
	# what the relic does, and the effect matches.
	var rubric := RelicPool.get_relic_by_name("Rubric")
	_check("Rubric gives 2 Strength and promises no drawback it does not apply",
		rubric != null and rubric.effect == RelicData.RelicEffect.GAIN_STRENGTH and rubric.value == 2
		and rubric.description.find("Vulnerable") == -1)
	var flourish := RelicPool.get_relic_by_name("Flourish")
	var margin := RelicPool.get_relic_by_name("Ruled Margin")
	_check("the two Poise relics say Poise and give it (1 and 3)",
		flourish != null and margin != null and flourish.effect == RelicData.RelicEffect.GAIN_DEXTERITY
		and flourish.value == 3 and flourish.description.find("Poise") != -1
		and margin.value == 1 and margin.description.find("Poise") != -1)


## What a shop stocks and charges, with no screen loaded. The discount is held to its cap and a price
## never reaches zero; removing a card costs 50 and the title's share off; and a stock rolled by the
## rules is the stock the shop screen rolls on the same loot seed, ware for ware and price for price,
## leaving the loot stream where the screen leaves it and touching no other.
func _test_shop_stock() -> void:
	print("-- Shop stock --")
	_check("a discount total is held to 0 through 50",
		ShopStock.capped_discount(80) == 50 and ShopStock.capped_discount(50) == 50
		and ShopStock.capped_discount(30) == 30 and ShopStock.capped_discount(-5) == 0)
	_check("a discount takes its share off, never below one gold, and a price with none is itself",
		ShopStock.apply_discount(40, 30) == 28 and ShopStock.apply_discount(1, 50) == 1
		and ShopStock.apply_discount(100, 0) == 100 and ShopStock.apply_discount(100, -5) == 100)
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 70707)
	var plain_cost := ShopStock.removal_cost()
	RunManager.award_title(&"king_of_camelot")
	_check("removing a card costs 50, and 35 with the Camelot title's 30 percent off",
		plain_cost == 50 and ShopStock.discount_percent() == 30 and ShopStock.removal_cost() == 35)

	var script: GDScript = load("res://scenes/shop/shop_scene.gd")
	var same := true
	var same_stream := true
	var pledge := VNPool.build_camelot_entry().choices[0].config
	for worn in [false, true]:
		RunManager.start_run(CharacterPool.build_emo_hybrid(), 70707)
		RunManager.apply_realm_config(pledge)
		if worn:
			RunManager.award_title(&"king_of_camelot")
		RngManager.loot_rng.seed = 4040
		var stock := ShopStock.roll()
		var rules_state: int = RngManager.loot_rng.state
		var others: Array = [RngManager.deck_rng.state, RngManager.enemy_rng.state,
			RngManager.event_rng.state, RngManager.map_rng.state]
		var shop: Control = script.new()
		RngManager.loot_rng.seed = 4040
		shop._generate_shop()
		same_stream = same_stream and RngManager.loot_rng.state == rules_state \
			and others == [RngManager.deck_rng.state, RngManager.enemy_rng.state,
				RngManager.event_rng.state, RngManager.map_rng.state]
		same = same and stock.cards.size() == 3 and stock.relics.size() == 2 \
			and stock.consumables.size() == 2 and shop.shop_cards.size() == 3 \
			and shop.shop_relics.size() == 2 and shop.shop_consumables.size() == 2
		for i in stock.cards.size():
			same = same and stock.cards[i].card_name == shop.shop_cards[i].card_name \
				and stock.card_prices[stock.cards[i]] == shop.card_prices[shop.shop_cards[i]]
		for i in stock.relics.size():
			same = same and stock.relics[i].relic_name == shop.shop_relics[i].relic_name \
				and stock.relic_prices[stock.relics[i]] == shop.relic_prices[shop.shop_relics[i]]
		for i in stock.consumables.size():
			same = same and stock.consumables[i].id == shop.shop_consumables[i].id \
				and stock.consumable_prices[stock.consumables[i]] == shop.consumable_prices[shop.shop_consumables[i]]
		same = same and ShopStock.removal_cost() == shop._effective_remove_cost()
		shop.free()
	_check("the stock and prices the rules roll are the shop screen's on the same loot seed, under the court pledge with and without the title",
		same)
	_check("rolling a shop's stock leaves the loot stream where the screen leaves it and moves no other",
		same_stream)


## What a reward offers, with no screen loaded. A card reward shows three cards and a fourth with The
## Gracious worn, from the boss pool after a boss and the hallway pool otherwise; the cards an event
## page offers follow its school; a relic reward shows three, or the boss's; and each is the offer the
## reward screen rolls on the same loot seed. Asking whether a relic remains costs the one draw the
## fight screen has always spent on it, and is false once every relic is carried.
func _test_reward_offers() -> void:
	print("-- Reward offers --")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 80808)
	_check("a card reward offers three cards before anything widens it",
		RewardOffers.card_count() == 3 and RewardOffers.card_choices(false).size() == 3)
	var card_scene: PackedScene = load("res://scenes/reward/card_reward_scene.tscn")
	var relic_scene: PackedScene = load("res://scenes/reward/relic_reward_scene.tscn")
	var cards_match := true
	for worn in [false, true]:
		RunManager.start_run(CharacterPool.build_emo_hybrid(), 80808)
		if worn:
			RunManager.award_title(&"the_gracious")
		cards_match = cards_match and RewardOffers.card_count() == (4 if worn else 3)
		for boss in [false, true]:
			RngManager.loot_rng.seed = 6161
			var offer := RewardOffers.card_choices(boss)
			var state_after: int = RngManager.loot_rng.state
			RunManager.pending_act_complete = boss
			RunManager.pending_gold_reward = 0
			RngManager.loot_rng.seed = 6161
			var screen: Control = card_scene.instantiate()
			get_tree().root.add_child(screen)
			var names: Array = []
			for c in offer:
				names.append(c.card_name)
			var screen_names: Array = []
			for c in screen.card_choices:
				screen_names.append(c.card_name)
			cards_match = cards_match and names == screen_names and offer.size() == RewardOffers.card_count() \
				and RngManager.loot_rng.state == state_after
			screen.free()
			RunManager.pending_act_complete = false
	_check("the card offer is the card reward screen's on the same loot seed, hallway and boss, with and without The Gracious",
		cards_match)

	RunManager.start_run(CharacterPool.build_emo_hybrid(), 80808)
	var schools_hold := true
	for school in [&"", &"primary", &"secondary"]:
		RngManager.loot_rng.seed = 7272
		var offer := RewardOffers.school_card_choices(school)
		RngManager.loot_rng.seed = 7272
		var direct: Array[CardData]
		if school == &"primary":
			direct = CardPool.get_school_reward_choices(RngManager.loot_rng, CardData.PersonalityType.PRIMARY, 3)
		elif school == &"secondary":
			direct = CardPool.get_school_reward_choices(RngManager.loot_rng, CardData.PersonalityType.SECONDARY, 3)
		else:
			direct = CardPool.get_reward_choices(RngManager.loot_rng, 3)
		var same_cards := offer.size() == direct.size()
		for i in mini(offer.size(), direct.size()):
			same_cards = same_cards and offer[i].card_name == direct[i].card_name
		schools_hold = schools_hold and same_cards and offer.size() == 3
	_check("an event page's card offer follows its school, and is mixed for none",
		schools_hold)

	RunManager.start_run(CharacterPool.build_emo_hybrid(), 80808)
	var relics_match := true
	for boss in [false, true]:
		RngManager.loot_rng.seed = 5353
		var offer := RewardOffers.relic_choices(boss)
		var state_after: int = RngManager.loot_rng.state
		RunManager.pending_relic_is_boss = boss
		RngManager.loot_rng.seed = 5353
		var screen: Control = relic_scene.instantiate()
		get_tree().root.add_child(screen)
		var names: Array = []
		for r in offer:
			names.append(r.relic_name)
		var screen_names: Array = []
		for r in screen.relic_choices:
			screen_names.append(r.relic_name)
		var all_boss := true
		for r in offer:
			all_boss = all_boss and r.rarity == RelicData.RelicRarity.BOSS
		relics_match = relics_match and names == screen_names and RngManager.loot_rng.state == state_after \
			and offer.size() == 3 and all_boss == boss
		screen.free()
		RunManager.pending_relic_is_boss = false
	_check("a relic reward offers three relics, the boss's from the boss pool, and is the relic screen's on the same loot seed",
		relics_match)

	# Asking whether a relic remains rolls one offer and keeps none.
	RngManager.loot_rng.seed = 9494
	var probe := RandomNumberGenerator.new()
	probe.seed = 9494
	RelicPool.get_reward_choices(probe, 3, RunManager.get_owned_relic_names())
	var others: Array = [RngManager.deck_rng.state, RngManager.enemy_rng.state, RngManager.event_rng.state,
		RngManager.map_rng.state]
	var asked := RewardOffers.has_relic_offer(false)
	_check("asking whether a relic remains spends one offer's draws on the loot stream, and no other",
		asked and RngManager.loot_rng.state == probe.state
		and others == [RngManager.deck_rng.state, RngManager.enemy_rng.state, RngManager.event_rng.state,
			RngManager.map_rng.state])
	for relic in RelicPool._build_pool():
		RunManager.relics.append(relic)
	_check("with every relic carried there is no relic offer, hallway or boss",
		not RewardOffers.has_relic_offer(false) and not RewardOffers.has_relic_offer(true))
	RunManager.relics.clear()


## The numbers around the rooms, with no screen loaded. A rest restores 30 percent of max HP and no more
## than is missing, and the heal asks for the whole share; which liaison sees a returning run off is
## one coin on the event stream and nothing else, and both come up.
func _test_room_numbers() -> void:
	print("-- Rest and send-off --")
	var kept_hp: int = RunManager.current_hp
	var kept_max: int = RunManager.max_hp
	var heals := true
	for case in [[80, 40, 24], [80, 56, 24], [80, 70, 10], [80, 76, 4], [80, 80, 0], [75, 30, 22],
			[75, 60, 15], [75, 74, 1], [75, 75, 0]]:
		RunManager.max_hp = case[0]
		RunManager.current_hp = case[1]
		heals = heals and RoomRules.rest_heal_amount() == case[2] \
			and RoomRules.rest_heal_ask() == int(case[0] * 0.3)
	_check("a rest shows 30 percent of max HP, held to what is missing, and asks the heal for the whole share",
		heals)
	RunManager.current_hp = kept_hp
	RunManager.max_hp = kept_max

	var seen := {}
	var by_coin := true
	var others_still := true
	for seed_value in range(1, 13):
		RngManager.event_rng.seed = seed_value
		var probe := RandomNumberGenerator.new()
		probe.seed = seed_value
		var expect: StringName = &"neve" if probe.randi() % 2 == 0 else &"bram"
		var others: Array = [RngManager.deck_rng.state, RngManager.enemy_rng.state, RngManager.loot_rng.state,
			RngManager.map_rng.state]
		var chosen := RoomRules.send_off_liaison()
		seen[chosen] = true
		by_coin = by_coin and chosen == expect and RngManager.event_rng.state == probe.state
		others_still = others_still and others == [RngManager.deck_rng.state, RngManager.enemy_rng.state,
			RngManager.loot_rng.state, RngManager.map_rng.state]
	_check("the liaison who sees a returning run off is one coin on the event stream, and either can come up",
		by_coin and others_still and seen.size() == 2)


## The run harness's walk of the game's own maps. Its route is drawn from a generator of its own, so
## making the map and walking the route cost no draw on any game stream: the map's own stream moves
## for the map and no stream moves for the route. The route steps only along the map's edges, from the
## opening row to the boss, one node a floor, and the same seed walks the same route again.
func _test_harness_route() -> void:
	print("-- The run harness's route --")
	var harness: GDScript = load("res://tools/run_harness.gd")
	var reaches := true
	var edges_only := true
	var route_costs_nothing := true
	var map_only_moves_its_stream := true
	var repeats := true
	for seed_value in range(1000, 1008):
		for pledge in ["neutral", "court", "folk"]:
			RunManager.start_run(CharacterPool.build_emo_hybrid(), seed_value)
			RunManager.apply_realm_config(harness.pledge_config(pledge))
			var before := _stream_states()
			var map: MapData = harness.make_map()
			var after_map := _stream_states()
			map_only_moves_its_stream = map_only_moves_its_stream \
				and before[0] == after_map[0] and before[1] == after_map[1] \
				and before[3] == after_map[3] and before[4] == after_map[4] \
				and before[2] != after_map[2]
			var visited: Array[int] = []
			var step := func(node: MapNode) -> bool:
				visited.append(node.id)
				return true
			harness.walk_route(map, seed_value, step)
			route_costs_nothing = route_costs_nothing and _stream_states() == after_map
			reaches = reaches and visited.size() == map.floor_count \
				and map.get_node(visited[visited.size() - 1]).node_type == MapNode.NodeType.BOSS \
				and visited[0] in map.starting_node_ids
			for i in range(1, visited.size()):
				edges_only = edges_only and map.get_node(visited[i - 1]).next_nodes.has(visited[i]) \
					and map.get_node(visited[i]).floor_num == i
			var again: Array[int] = []
			map.current_node_id = -1
			harness.walk_route(map, seed_value, func(node: MapNode) -> bool:
				again.append(node.id)
				return true)
			repeats = repeats and again == visited
	_check("the harness's route reaches the boss on every seed under every pledge, one node a floor",
		reaches)
	_check("and steps only along the map's own edges", edges_only)
	_check("and the same seed walks the same route again", repeats)
	_check("making the map moves the map's stream and no other", map_only_moves_its_stream)
	_check("and walking the route moves none of the five game streams", route_costs_nothing)
	# The opening: one liaison's gift, by the coin the character select tosses, and the pledge taken.
	var opens := true
	var gifts := {}
	for seed_value in range(1000, 1012):
		RunManager.start_run(CharacterPool.build_emo_hybrid(), seed_value)
		var expect: String = "Neve's Kit" if RoomRules.send_off_liaison() == &"neve" else "Bram's Briefing"
		var after_coin := _stream_states()
		var plain := RunManager.get_owned_relic_names()
		harness.open_run(CharacterPool.build_emo_hybrid(), seed_value, "court")
		var owned := RunManager.get_owned_relic_names()
		opens = opens and _stream_states() == after_coin and owned.has(expect) \
			and owned.size() == plain.size() + 1 and RunManager.has_court_favor()
		gifts[expect] = true
	_check("a run opens with the one gift the character select's coin would give, and the pledge taken",
		opens and gifts.size() == 2)


## The run harness's pages, shops and quests are the game's rules and the keeper's choices. A page is
## played in the order the event screen plays it: a wager rolls on the loot stream and moves the purse
## as the choice does when the game takes it; a choice that offers a card and a removal takes the offer
## and nothing else; the next beat is played when no offer or removal comes first; a choice behind a
## gate the run lacks is never taken; a plea is accepted and arms its quest. A stall is asked of the
## rules, and the keeper's greeting costs the one loot draw it costs on the screen.
func _test_harness_pages() -> void:
	print("-- The run harness's pages, shops and quests --")
	var script: GDScript = load("res://tools/run_harness.gd")
	var harness: Node = script.new()
	var wager_alike := true
	var seen_win := false
	var seen_loss := false
	for loot_seed in range(1, 9):
		var after: Array = []
		for by_harness in [true, false]:
			RunManager.start_run(CharacterPool.build_emo_hybrid(), 5150)
			RunManager.gold = 100
			RngManager.loot_rng.seed = loot_seed
			var wager := EventData.EventChoice.new()
			wager.text = "Stake it."
			wager.gamble_win_gold = 40
			wager.gamble_lose_gold = -25
			wager.gamble_chance = 0.5
			var event_state: int = RngManager.event_rng.state
			if by_harness:
				var page := EventData.new()
				page.choices.append(wager)
				harness._play_page(page, false, "t")
			else:
				EventResolver.roll_choice(wager)
				EventResolver.apply_effects(wager)
			after.append([RunManager.gold, RngManager.loot_rng.state, RngManager.event_rng.state == event_state,
				RunManager.run_stats.get("gold_earned", -1)])
		wager_alike = wager_alike and after[0] == after[1] and after[0][2]
		seen_win = seen_win or after[0][0] == 140
		seen_loss = seen_loss or after[0][0] == 75
	_check("a wager on a page rolls on the loot stream and moves the purse and the gold earned as the game's own choice does",
		wager_alike and seen_win and seen_loss)

	RunManager.start_run(CharacterPool.build_emo_hybrid(), 5151)
	var deck_before: int = RunManager.current_deck.size()
	var both := EventData.EventChoice.new()
	both.card_reward = true
	both.remove_card = true
	var page := EventData.new()
	page.choices.append(both)
	harness._play_page(page, false, "t")
	_check("a choice with a card offer and a removal takes the offer and the removal waits: one follow-up",
		RunManager.current_deck.size() == deck_before + 1)
	var strip := EventData.EventChoice.new()
	strip.remove_card = true
	strip.next_event_id = &"campfire_victory"
	page = EventData.new()
	page.choices.append(strip)
	var gold_before: int = RunManager.gold
	harness._play_page(page, false, "t")
	_check("a removal comes before the next beat, which is not played when a removal came first",
		RunManager.current_deck.size() == deck_before and RunManager.gold == gold_before)
	var onward := EventData.EventChoice.new()
	onward.next_event_id = &"campfire_victory"
	page = EventData.new()
	page.choices.append(onward)
	harness._play_page(page, false, "t")
	_check("with no offer or removal the next beat of the page is played to its end",
		RunManager.gold == gold_before + 55 and RunManager.has_relic("Barrow-Warden's Mail"))

	RunManager.start_run(CharacterPool.build_emo_hybrid(), 5152)
	var needs_favor := EventData.EventChoice.new()
	needs_favor.requires_favor = &"folk"
	needs_favor.gold_change = 500
	var plain := EventData.EventChoice.new()
	plain.gold_change = 1
	page = EventData.new()
	page.choices.assign([needs_favor, plain])
	var purse: int = RunManager.gold
	harness._play_page(page, false, "t")
	_check("a choice behind a favor the run has not won is never taken, however well it pays",
		RunManager.gold == purse + 1)

	RunManager.start_run(CharacterPool.build_emo_hybrid(), 5153)
	var survived: bool = harness._play_page(SpecialEvents.build(&"raider_plea"), false, "t")
	_check("the plea is accepted, which arms its questline and puts the village's cup in the pack",
		survived and RunManager.is_quest_active(&"raiders")
		and RunManager.has_consumable(&"poisoned_chalice"))

	RunManager.start_run(CharacterPool.build_emo_hybrid(), 5154)
	var fatal := EventData.EventChoice.new()
	fatal.hp_change = -(RunManager.current_hp + 5)
	fatal.gold_change = 50
	page = EventData.new()
	page.choices.assign([fatal])
	_check("a keeper left with no HP by the only choice has died there",
		not harness._play_page(page, false, "t") and RunManager.current_hp <= 0)

	# A full pack: the new thing is left behind, unless it is one the keeper uses and a standing item can go.
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 5155)
	var salve := ConsumablePool.get_consumable(&"traveller_salve")
	var writ := ConsumablePool.get_consumable(&"writ")
	var loaf := ConsumablePool.get_consumable(&"loaf")
	RunManager.consumables.assign([salve, salve])
	harness._take_item(salve)
	_check("a full pack of things the keeper uses leaves what a page hands over behind",
		RunManager.consumables.size() == 2 and RunManager.consumables[0] == salve and RunManager.consumables[1] == salve)
	RunManager.consumables.assign([salve, writ])
	harness._take_item(loaf)
	_check("a full pack leaves a standing item a page hands over behind too: it is not one the keeper uses",
		RunManager.consumables.size() == 2 and RunManager.consumables[1] == writ)
	harness._take_item(salve)
	_check("a standing item is thrown away, and only then, for an item the keeper uses",
		RunManager.consumables.size() == 2 and RunManager.consumables[0] == salve
		and RunManager.consumables[1] == salve)
	RunManager.consumables.clear()
	harness._take_item(writ)
	harness._take_item(loaf)
	_check("a page's item goes in the pack whatever its kind while there is room",
		RunManager.consumables.size() == 2 and RunManager.consumables[0] == writ)
	harness.free()
	_reset_consumable_state()


## A rest in the harness gives what the rest screen gives: one of its two choices, or both when The
## People's Champion was worn on the way in, and not when the rest itself put it on. And a fight in the
## harness is fought with the run's own cards, so a memory that forgets as it is played has forgotten by
## the next fight.
func _test_harness_rest_and_deck() -> void:
	print("-- The run harness's rest and its deck --")
	var harness: Node = load("res://tools/run_harness.gd").new()
	var seen: Array = []
	for case in ["none", "worn", "earned"]:
		RunManager.start_run(CharacterPool.build_emo_hybrid(), 5156)
		if case != "none":
			RunManager.award_title(&"peoples_champion")
		if case == "earned":
			RunManager.equip_title(0, &"")
			RunManager.equip_title(1, &"")
		RunManager.current_hp = 20
		harness._rest_action()
		var upgraded := RunManager.current_deck.filter(func(c: CardData) -> bool: return c.upgraded).size()
		seen.append([RunManager.current_hp - 20, upgraded])
	var heal := RoomRules.rest_heal_ask()
	_check("a wounded keeper's rest in the harness heals and upgrades nothing", seen[0] == [heal, 0])
	_check("with The People's Champion worn on the way in it does both", seen[1] == [heal, 1])
	_check("and one, when the rest is where the title is put on", seen[2] == [heal, 0])

	RunManager.start_run(CharacterPool.build_emo_hybrid(), 5157)
	RunManager.current_deck.clear()
	RunManager.add_card_to_deck(CardPool.get_memory_card(&"name_i_gave_myself"))
	for i in 4:
		RunManager.add_card_to_deck(CharacterPool.emo_starting_deck()[0])
	var memory: DrawEffect = RunManager.current_deck[0].effects[0]
	var fresh := memory.value
	var foes: Array[EnemyData] = [EnemyPool.corrupted_knight()]
	harness._run_combat(foes)
	_check("The Name I Gave Myself has forgotten on the run's own deck after a fight in the harness (%d to %d)" % [
		fresh, memory.value], fresh == 4 and memory.value < fresh)
	harness.free()
	_reset_consumable_state()


## The harness's stall is the rules' stock, and the keeper's greeting costs the one loot draw the shop
## screen's costs, so what the loot stream gives after a shop is what the game gives. The same loot
## seed on the real screen and on the harness gives the same wares, the same prices and the same
## stream, under each pledge and with a discount title worn.
func _test_harness_shop() -> void:
	print("-- The run harness's shop --")
	var script: GDScript = load("res://tools/run_harness.gd")
	var shop_script: GDScript = load("res://scenes/shop/shop_scene.gd")
	var greetings: int = shop_script.SHOPKEEPER_GREETINGS.size()
	var same := true
	var same_stream := true
	var one_draw := true
	for pledge in ["neutral", "court", "folk"]:
		for worn in [false, true]:
			var screen_view: Array = []
			var harness_view: Array = []
			for on_screen in [true, false]:
				RunManager.start_run(CharacterPool.build_emo_hybrid(), 70708)
				RunManager.apply_realm_config(script.pledge_config(pledge))
				if worn:
					RunManager.award_title(&"king_of_camelot")
				RngManager.loot_rng.seed = 6060
				var wares: Array = []
				if on_screen:
					var shop: Control = shop_script.new()
					add_child(shop)
					await get_tree().process_frame
					for card in shop.shop_cards:
						wares.append("%s %d" % [card.card_name, shop.card_prices[card]])
					for relic in shop.shop_relics:
						wares.append("%s %d" % [relic.relic_name, shop.relic_prices[relic]])
					for item in shop.shop_consumables:
						wares.append("%s %d" % [item.id, shop.consumable_prices[item]])
					shop.free()
				else:
					var stock: ShopStock.Stock = script.visit_shop()
					for card in stock.cards:
						wares.append("%s %d" % [card.card_name, stock.card_prices[card]])
					for relic in stock.relics:
						wares.append("%s %d" % [relic.relic_name, stock.relic_prices[relic]])
					for item in stock.consumables:
						wares.append("%s %d" % [item.id, stock.consumable_prices[item]])
				var view := [wares, RngManager.loot_rng.state, RngManager.event_rng.state,
					RngManager.enemy_rng.state, RngManager.deck_rng.state, RngManager.map_rng.state]
				if on_screen:
					screen_view = view
				else:
					harness_view = view
			same = same and screen_view[0] == harness_view[0] and screen_view[0].size() == 7
			same_stream = same_stream and screen_view.slice(1) == harness_view.slice(1)
			# The harness's stall draws the stock and then exactly one more.
			RunManager.start_run(CharacterPool.build_emo_hybrid(), 70708)
			RunManager.apply_realm_config(script.pledge_config(pledge))
			RngManager.loot_rng.seed = 6060
			ShopStock.roll()
			RngManager.loot_rng.randi_range(0, greetings - 1)
			var rolled_then_one: int = RngManager.loot_rng.state
			RunManager.start_run(CharacterPool.build_emo_hybrid(), 70708)
			RunManager.apply_realm_config(script.pledge_config(pledge))
			RngManager.loot_rng.seed = 6060
			script.visit_shop()
			one_draw = one_draw and RngManager.loot_rng.state == rolled_then_one
	_check("the harness's stall holds the wares and prices the shop screen's does on the same loot seed, under each pledge, with and without a discount title",
		same)
	_check("and leaves the loot stream, and every other stream, where the screen leaves it",
		same_stream)
	_check("the greeting's draw is the one a stall costs after its stock, off the screen's own list",
		one_draw)
	_reset_consumable_state()


## The state of the five game streams: enemy, event, map, loot, deck.
func _stream_states() -> Array:
	return [RngManager.enemy_rng.state, RngManager.event_rng.state, RngManager.map_rng.state,
		RngManager.loot_rng.state, RngManager.deck_rng.state]


## The shop as a stall. The upper shelf lays out the three cards a shop offers, and would lay out a
## fourth, inside its span; a sale keeps the other wares in their places and fades what
## the gold left cannot buy, a provision bought lands in the pack on the desk, the removal grid holds
## the whole deck, and every greeting is one line with no em dash.
func _test_shop_stall() -> void:
	print("-- The shop's stall --")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 424242)
	var script: GDScript = load("res://scenes/shop/shop_scene.gd")
	var one_line := true
	for g in script.SHOPKEEPER_GREETINGS:
		one_line = one_line and g.find(char(0x2014)) == -1 and g.find(char(10)) == -1
	_check("every greeting is one line with no em dash", one_line)
	_check("the second greeting is the approved line", script.SHOPKEEPER_GREETINGS[1]
		== "Step closer, friend. These shelves hold more than trinkets. They hold the difference between life and death.")

	var card_w: float = CardFace.SIZE.x * script.CARD_SCALE
	for count in [3, 4]:
		var fits := true
		var last_right := -INF
		for i in count:
			var left: float = script.card_centre(i, count) - card_w / 2.0
			fits = fits and left >= script.SHELF_LEFT - 0.5 and left + card_w <= script.SHELF_LEFT + script.SHELF_SPAN + 0.5 \
				and left - last_right >= 20.0
			last_right = left + card_w
		_check("%d cards fit the upper shelf, apart and inside its span" % count, fits)

	RunManager.gold = 120
	var shop: Control = script.new()
	add_child(shop)
	await get_tree().process_frame
	_check("the shop opens with its three cards on the upper shelf",
		shop.shop_cards.size() == 3 and shop.card_shelf.get_child_count() == 3)
	_check("and two artifacts, two provisions and the removal on the lower shelf",
		shop.slip_shelf.get_child_count() == shop.shop_relics.size() + shop.shop_consumables.size() + 1
		and shop.slip_shelf.get_child_count() == 5)
	var keeper_start: float = shop._keeper.region.position.x
	var idle_by := Time.get_ticks_msec() + WAIT_CAP_MSEC
	while shop._keeper.region.position.x == keeper_start and Time.get_ticks_msec() < idle_by:
		await get_tree().process_frame
	_check("the keeper idles on his strip", shop._keeper.region.position.x != keeper_start)

	# A fourth card, which a shop does not roll today: laid out on the page, none over another.
	var extra: CardData = shop.shop_cards[0].duplicate_card()
	shop.shop_cards.append(extra)
	shop.card_prices[extra] = 40
	shop._slot[extra] = 3
	shop._card_slots = 4
	shop._refresh_wares()
	var on_page: bool = shop.card_shelf.get_child_count() == 4
	var prev_right := -INF
	for ware in shop.card_shelf.get_children():
		var r: Rect2 = ware.get_global_rect()
		on_page = on_page and Rect2(0, 0, 1920, 1080).encloses(r) and r.position.x > prev_right
		prev_right = r.end.x
	_check("four cards sit on the shelf, on the page and apart", on_page)

	# A sale: the gold left is a coin short of the cheapest other ware, so every one fades.
	var first: CardData = shop.shop_cards[0]
	var cheapest := 1000000
	for c in shop.shop_cards:
		if c != first:
			cheapest = mini(cheapest, shop.card_prices[c])
	for r in shop.shop_relics:
		cheapest = mini(cheapest, shop.relic_prices[r])
	for item in shop.shop_consumables:
		cheapest = mini(cheapest, shop.consumable_prices[item])
	cheapest = mini(cheapest, shop._effective_remove_cost())
	RunManager.gold = shop.card_prices[first] + cheapest - 1
	var second_pos: Vector2 = shop.card_shelf.get_child(1).position
	var deck_before := RunManager.current_deck.size()
	shop._buy_card(first)
	var all_faded := true
	for ware in shop.card_shelf.get_children():
		all_faded = all_faded and (ware.get_meta("face") as Control).modulate.a < 1.0
	for ware in shop.slip_shelf.get_children():
		all_faded = all_faded and (ware.get_node("Slip") as Control).modulate.a < 1.0
	_check("a sale takes the card off the shelf and into the deck",
		shop.card_shelf.get_child_count() == 3 and RunManager.current_deck.size() == deck_before + 1
		and RunManager.gold == cheapest - 1)
	_check("the others keep their places", shop.card_shelf.get_child(0).position == second_pos)
	_check("and every ware the gold left cannot buy fades", all_faded)
	_check("the gold on the desk says what is left", shop.gold_label.text == "Gold: %d" % (cheapest - 1))

	# A provision bought goes into the pack on the desk.
	RunManager.gold = 500
	var item: ConsumableData = shop.shop_consumables[0]
	shop._buy_consumable(item)
	var in_pack := false
	for b in shop.consumable_bar.find_children("*", "Button", true, false):
		in_pack = in_pack or b.text.begins_with(item.display_name)
	_check("a provision bought shows in the pack on the desk", RunManager.consumables.has(item) and in_pack)

	# The removal: the whole deck in the grid; a click removes one, pays, and the page comes back.
	shop._on_remove_pressed()
	var grid: Node = shop._removal.find_child("Grid", true, false) if is_instance_valid(shop._removal) else null
	_check("the removal grid shows the whole deck", grid != null and grid.get_child_count() == RunManager.current_deck.size())
	var deck_n := RunManager.current_deck.size()
	var gold_n := RunManager.gold
	shop._on_remove_card(0)
	_check("a removal takes one card, pays, and closes the grid",
		RunManager.current_deck.size() == deck_n - 1 and RunManager.gold == gold_n - shop._effective_remove_cost()
		and not is_instance_valid(shop._removal))
	var kind: Label = shop.slip_shelf.get_node("RemoveSlip").find_child("Kind", true, false)
	_check("and the removal's slip counts the deck again", kind.text == "Your Deck (%d cards)" % RunManager.current_deck.size())
	shop.queue_free()
	await get_tree().process_frame

	# A title's discount is said on the desk.
	RunManager.award_title(&"king_of_camelot")
	RunManager.equip_title(0, &"king_of_camelot")
	var kind_shop: Control = script.new()
	add_child(kind_shop)
	await get_tree().process_frame
	var discount: Label = kind_shop.find_child("Discount", true, false)
	_check("a title's discount is said on the desk", discount != null and discount.text.find("30% off") != -1)
	kind_shop.queue_free()
	RunManager.equip_title(0, &"")
	await get_tree().process_frame


## Stops the scene change a room just asked for, so a test can open a room on a map it holds without
## the test scene being swapped out. SceneTransition's fade has not run a frame yet, so killing the
## tweens leaves nothing half done; the overlay hands the mouse back.
func _hold_scene_change() -> void:
	for t in get_tree().get_processed_tweens():
		t.kill()
	SceneTransition._overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE


## A Mystery turns into a room of another kind and opens it, and the player steps onto its node once:
## one move and one floor counted, not two.
func _test_mystery_steps_once() -> void:
	print("-- Mystery --")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 31337)
	RunManager.current_map = null
	var scene = load("res://scenes/map/map_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	var map: MapData = RunManager.current_map
	var node: MapNode = map.get_node(map.starting_node_ids[0])
	node.node_type = MapNode.NodeType.MYSTERY
	var floors_before: int = RunManager.run_stats.get("floors_cleared", 0)
	scene._enter_node(node)
	_hold_scene_change()
	_check("a Mystery counts one floor when it is entered",
		RunManager.run_stats.get("floors_cleared", 0) == floors_before + 1)
	_check("a Mystery leaves the player on its node, turned into another kind",
		map.current_node_id == node.id and node.node_type != MapNode.NodeType.MYSTERY)
	RunManager.pending_enemies.clear()
	RunManager.pending_special_event = &""
	scene.queue_free()
	await get_tree().process_frame


# ============================================================
# The run save
# ============================================================

const RUN_SAVE_TEST_PATH := "user://run_test.cfg"


## The run save, on a file of its own: a run saved and read back holds every field it had; a run
## continued from its save rolls what the same run unbroken rolls; a save taken on the step onto each
## kind of room opens that room again with the same rolls; a file that is corrupt or from another
## version is refused, with a reason and nothing changed; and every way a run ends erases the save.
func _test_run_save() -> void:
	print("-- Run save --")
	RunSave.path = RUN_SAVE_TEST_PATH
	RunSave.erase()
	_test_run_save_round_trip()
	_test_run_save_decaying_draw()
	_test_run_save_events_seen()
	_test_run_save_renames()
	_test_run_save_continues_the_same_run()
	await _test_run_save_each_room()
	_test_run_save_refusals()
	await _test_run_save_ends()
	await _test_title_continue()
	await _test_title_shows_what_applies()
	_test_pause_save_and_quit()
	await _test_failed_save_reported()
	_test_save_fault_reasons()
	RunSave.erase()
	RunSave.path = RunSave.DEFAULT_PATH


## A run with something in every field a save carries.
func _run_with_everything() -> void:
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 4242)
	var config := RealmConfig.new()
	config.elite_frequency_mult = 1.4
	config.enemy_difficulty_mult = 1.15
	config.shop_price_mult = 0.9
	RunManager.realm_config = config
	RunManager.current_map = MapGenerator.generate(RngManager.map_rng, &"camelot", 1, 1.4, false)
	var map: MapData = RunManager.current_map
	map.move_to(map.starting_node_ids[0])
	var ahead: MapNode = map.get_node(map.get_node(map.current_node_id).next_nodes[0])
	ahead.node_type = MapNode.NodeType.REST  # a Mystery's roll, written on the map
	ahead.quest_payoff_id = &"campfire"  # the Campfire cache seats its payoff at runtime
	RunManager.arm_quest(&"raiders")
	RunManager.mark_quest_revealed(&"raiders")
	var woken: RelicData = RelicPool._build_woken_pool()[0]
	RunManager.add_relic(RelicPool.get_relic_by_name(String(woken.woken_from)))
	RunManager.add_relic(RelicPool.get_relic_by_name(String(RelicPool._build_woken_pool()[1].woken_from)))
	RunManager.wake_relic_by_name(String(RelicPool._build_woken_pool()[1].woken_from))
	RunManager.current_deck[0].upgrade_card()
	RunManager.add_card_to_deck(CardPool.get_memory_card(&"house_that_was"))
	RunManager.add_card_to_deck(CardPool.get_memory_card(&"name_i_gave_myself"))
	_play_the_draw(RunManager.current_deck[RunManager.current_deck.size() - 1])  # it forgets one: 4 -> 3
	_play_the_draw(RunManager.current_deck[RunManager.current_deck.size() - 1])  # 3 -> 2
	RunManager.add_card_to_deck(CardPool.get_curse_card(&"clinging_grief"))
	RunManager.add_consumable(ConsumablePool.get_consumable(&"traveller_salve"))
	RunManager.add_consumable(ConsumablePool.get_consumable(&"blade_oil"))
	RunManager.set_pet(&"hound")
	for t in TitlePool.get_all_titles():
		if t.has_active_effect():
			RunManager.award_title(t.title_id)
			RunManager.equip_title(0, t.title_id)
			RunManager.spend_title_charge(t.title_id)
			break
	RunManager.award_title(&"peoples_champion")
	RunManager.change_realm_standing(&"camelot", 37)
	RunManager.pending_combat_boon = &"wandering_vigor"
	RunManager.next_ordinary_event_script()
	RunManager.change_passion(17)
	RunManager.add_gold(73)
	RunManager.current_hp -= 9
	RunManager.toggle_excalibur_mode()
	RunManager.remember_in_realm(&"oath_ring_word")
	RunManager.run_stats["floors_cleared"] = 4
	EnemyPool.get_combat_encounter(3, config.enemy_difficulty_mult)  # the anti-repeat remembers it
	EnemyPool.get_elite_encounter(config.enemy_difficulty_mult)  # the elite bag is part spent
	RunManager.note_event_seen(EventPool._build_pool()[1])  # an event the run has been shown


## A draw that forgets itself as it is played (The Name I Gave Myself) keeps its count through a save:
## the entry carries the counts, an upgrade taken after some decay comes back the same, a save written
## without them still loads at the full count, and a malformed count is refused.
func _test_run_save_decaying_draw() -> void:
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 4243)
	RunManager.add_card_to_deck(CardPool.get_memory_card(&"name_i_gave_myself"))
	RunManager.add_card_to_deck(CardPool.get_memory_card(&"name_i_gave_myself"))
	var plain: CardData = RunManager.current_deck[RunManager.current_deck.size() - 2]
	var later: CardData = RunManager.current_deck[RunManager.current_deck.size() - 1]
	_play_the_draw(plain)
	_play_the_draw(plain)
	_play_the_draw(later)
	later.upgrade_card()  # 4 -> 3 by the play, then 3 -> 4 by the upgrade (a fresh upgraded one draws 5)
	_check("the decayed draws stand at 2 and 4 before the save",
		_draw_count(plain) == 2 and _draw_count(later) == 4 and later.upgraded)
	_check("a card with no decaying draw saves as its name and its upgrade alone",
		RunSave.card_to_dict(RunManager.current_deck[0]).size() == 2)
	_check("a card with a decaying draw saves the count it holds",
		RunSave.card_to_dict(plain).has("draws") and RunSave.card_to_dict(plain)["draws"] == [2])
	RunManager.save_run()
	var read := RunSave.read()
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 7)
	RunManager.restore_state(read["run"])
	var back_plain: CardData = null
	var back_later: CardData = null
	for c in RunManager.current_deck:
		if c.card_name == "The Name I Gave Myself":
			back_plain = c
		elif c.card_name == "The Name I Gave Myself+":
			back_later = c
	_check("a continued run draws the count the card had when it was saved",
		back_plain != null and _draw_count(back_plain) == 2 and _drawn_by_playing(back_plain) == 2)
	_check("an upgraded card decayed before the save comes back at the same count",
		back_later != null and _draw_count(back_later) == 4 and back_later.upgraded)
	# A save written before the counts were kept has no such field.
	var old_run: Dictionary = read["run"].duplicate(true)
	for entry in old_run["deck"]:
		entry.erase("draws")
	_check("a save with no draw counts is accepted by the check", RunSave.check(old_run) == "")
	var old_cards := RunSave.deck_from_list([{"name": "The Name I Gave Myself", "upgraded": false},
		{"name": "The Name I Gave Myself", "upgraded": true}], CharacterPool.build_emo_hybrid())
	_check("a deck entry with no draw counts loads at the full draw, upgraded or not",
		_draw_count(old_cards[0]) == 4 and _draw_count(old_cards[1]) == 5)
	for bad in [[-1], [1.5], ["2"], 2]:
		var run: Dictionary = read["run"].duplicate(true)
		for entry in run["deck"]:
			if entry.has("draws"):
				entry["draws"] = bad
		_check("a draw count of %s is refused by the check" % str(bad), RunSave.check(run) != "")
	_check("the unmodified save is accepted by the check", RunSave.check(read["run"]) == "")


## A save from before a card or relic was renamed is read by the name it now has: the old name is carried
## over by the alias table before the check, the card keeps its upgrade and its decayed draw count, and a
## name in no table is left alone. The checks run the rewrite on test tables; the real tables are
## checked for being sound.
func _test_run_save_renames() -> void:
	_run_with_everything()
	RunManager.save_run()
	var read := RunSave.read()
	var run: Dictionary = read["run"]
	var card_name := "The Name I Gave Myself"
	var relic_name := String(run["relics"][0])
	var old_card := "A Name Nobody Gave Anything"
	var old_relic := "A Relic Nobody Made"
	var old_run: Dictionary = run.duplicate(true)
	old_run["deck"].append({"name": old_card, "upgraded": true, "draws": [3]})
	old_run["relics"].append(old_relic)
	_check("a deck holding a card name the game does not have is refused as saved",
		RunSave.check(old_run) == "no card is called %s" % old_card)
	var cards := {old_card: card_name}
	var relics := {old_relic: relic_name}
	var carried := RunSave.renamed(old_run, cards, {})
	_check("a card's old name is carried to its new one, and the run then passes the check",
		carried["deck"][carried["deck"].size() - 1]["name"] == card_name and carried["relics"] == old_run["relics"]
		and RunSave.check(carried) == "no relic is called %s" % old_relic)
	var both := RunSave.renamed(old_run, cards, relics)
	_check("a relic's old name is carried to its new one, and the run then passes the check",
		both["relics"][both["relics"].size() - 1] == relic_name and RunSave.check(both) == "")
	var last: Dictionary = both["deck"][both["deck"].size() - 1]
	_check("a carried card keeps its upgrade and its draw count",
		last["upgraded"] == true and last["draws"] == [3] and old_run["deck"][old_run["deck"].size() - 1]["name"] == old_card)
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 7)
	RunManager.restore_state(both)
	var back: CardData = RunManager.current_deck[RunManager.current_deck.size() - 1]
	_check("a continued run holds the renamed card, upgraded, with its draw count, and the renamed relic",
		back.card_name == card_name + "+" and _draw_count(back) == 3
		and RunManager.get_owned_relic_names().count(relic_name) == 2)
	var untouched := RunSave.renamed(run, cards, relics)
	_check("a run whose names are in no table is left as it was",
		_same_value(untouched, run) and RunSave.check(untouched) == "")
	_check("a run with a deck or relics of the wrong shape is left for the check to refuse",
		RunSave.renamed({"deck": 5, "relics": "x"}, cards, relics) == {"deck": 5, "relics": "x"}
		and RunSave.renamed({"deck": [5, {"name": 5}], "relics": [5]}, cards, relics)["deck"] == [5, {"name": 5}])
	var index := CardPool.build_card_index(CharacterPool.build_emo_hybrid())
	var tables_sound := true
	for old in RunSave.CARD_ALIASES:
		tables_sound = tables_sound and index.has(RunSave.CARD_ALIASES[old]) and not index.has(old)
	for old in RunSave.RELIC_ALIASES:
		tables_sound = tables_sound and RelicPool.get_relic_by_name(RunSave.RELIC_ALIASES[old]) != null and RelicPool.get_relic_by_name(old) == null
	_check("every name in the real alias tables is a current name, and no old name is one", tables_sound)


## The events a run has been shown go through a save: the list comes back as it was, a save from
## before the list was kept loads with an empty one, and a list that is not names is refused.
func _test_run_save_events_seen() -> void:
	_run_with_everything()
	var shown: String = EventPool._build_pool()[1].event_name
	RunManager.save_run()
	var read := RunSave.read()
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 7)
	RunManager.restore_state(read["run"])
	_check("a continued run has been shown the events it had been shown",
		RunManager.events_seen == [shown])
	var old_run: Dictionary = read["run"].duplicate(true)
	old_run.erase("events_seen")
	_check("a save with no events seen is accepted by the check", RunSave.check(old_run) == "")
	RunManager.note_event_seen(EventPool._build_pool()[0])
	RunManager.restore_state(old_run)
	_check("a save with no events seen loads with an empty list", RunManager.events_seen.is_empty())
	for bad in [[5], "Rain", [["a"]]]:
		var run: Dictionary = read["run"].duplicate(true)
		run["events_seen"] = bad
		_check("events seen of %s are refused by the check" % str(bad), RunSave.check(run) != "")


## A title earned while a slot is empty is worn at once, into the first empty slot, so its passive
## counts from that moment; with both slots full it is earned and not worn; earned twice changes nothing.
func _test_title_earned_is_worn() -> void:
	print("-- Titles earned --")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 4260)
	var worn_when_announced := [false]
	var on_earned := func(id): worn_when_announced[0] = RunManager.active_title_slots.has(id)
	Events.title_earned.connect(on_earned)
	RunManager.award_title(&"the_gracious")
	Events.title_earned.disconnect(on_earned)
	_check("a title earned with both slots empty goes into the first",
		RunManager.active_title_slots == [&"the_gracious", &""])
	_check("its passive counts the moment it is earned", RunManager.get_card_reward_bonus() == 1)
	_check("it is already worn when the announcement fires", worn_when_announced[0])
	RunManager.award_title(&"swords_bearer")
	_check("with the first slot taken, a title earned lands in the second",
		RunManager.active_title_slots == [&"the_gracious", &"swords_bearer"])
	var slots_before: Array = RunManager.active_title_slots.duplicate()
	RunManager.award_title(&"the_merciful")
	_check("with both slots full, a title earned is kept and not worn",
		RunManager.earned_title_ids.has(&"the_merciful") and RunManager.active_title_slots == slots_before)
	_check("a title earned a second time changes nothing",
		not RunManager.award_title(&"the_gracious") and RunManager.active_title_slots == slots_before
		and RunManager.earned_title_ids.count(&"the_gracious") == 1)
	RunManager.equip_title(0, &"")
	RunManager.award_title(&"the_compassionate")
	_check("a title earned with only the second slot taken lands in the first",
		RunManager.active_title_slots == [&"the_compassionate", &"swords_bearer"])
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 4260)
	RunManager.award_title(&"swords_bearer")
	_check("a realm title earned at home is worn at its original tier",
		RunManager.active_title_slots[0] == &"swords_bearer"
		and RunManager.get_title_tier(&"swords_bearer") == TitleData.Tier.ORIGINAL)
	# The popup says a title was kept and not worn, and says nothing for one that was put on.
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 4260)
	var live_before = TitleEarnedPopup._live_card
	var showing_before: bool = TitleEarnedPopup._showing
	TitleEarnedPopup.hold()
	RunManager.award_title(&"the_gracious")
	RunManager.award_title(&"swords_bearer")
	RunManager.award_title(&"the_merciful")
	var cards: Array = []
	for id in [&"the_gracious", &"the_merciful"]:
		TitleEarnedPopup._present_card(id)
		cards.append(TitleEarnedPopup._live_card)
	var worn_line = cards[0].find_child("KeptLine", true, false)
	var kept_line = cards[1].find_child("KeptLine", true, false)
	_check("a title put on at once has no line under its name", worn_line == null)
	_check("a title kept for want of a slot says so, under its name and always visible",
		kept_line != null and kept_line.visible and kept_line.text == TitleEarnedPopup.KEPT_LINE
		and kept_line.get_index() == 2)
	_check("the kept line holds no em dash", not TitleEarnedPopup.KEPT_LINE.contains(String.chr(0x2014)))
	for card in cards:
		card.queue_free()
	TitleEarnedPopup._queue.clear()
	TitleEarnedPopup._held = false
	TitleEarnedPopup._live_card = live_before
	TitleEarnedPopup._showing = showing_before
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 4260)


## An event drawn at random does not come up again in a run while the route holds one the run has
## not been shown; once it has been shown all, the draw falls back to the whole pool.
func _test_events_seen_draws() -> void:
	print("-- Events seen --")
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 5151)
	var pool := EventPool._build_pool()
	var names := {}
	for e in pool:
		names[e.event_name] = true
	_check("the pool holds no two events of one name", names.size() == pool.size())
	_check("a new run has been shown no event", RunManager.events_seen.is_empty())
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var drawn := {}
	var once := true
	for i in pool.size():
		var e := EventPool.get_random_event(rng)
		once = once and not drawn.has(e.event_name)
		drawn[e.event_name] = true
		RunManager.note_event_seen(e)
	_check("drawing as many times as the pool holds gives each event once",
		once and drawn.size() == pool.size())
	_check("with every event seen, the next draw still returns one of the pool",
		names.has(EventPool.get_random_event(rng).event_name))
	RunManager.note_event_seen(pool[0])
	_check("noting an event twice records it once", RunManager.events_seen.size() == pool.size())
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 5151)
	_check("start_run clears the events seen", RunManager.events_seen.is_empty())
	# The treasure gate still holds with the list: only the gate's events are unseen, and it asks
	# for the events it lets through; allowed, the unseen one is the one drawn.
	var gated: EventData = null
	for e in pool:
		if e.requires_treasure_payoff:
			gated = e
		else:
			RunManager.note_event_seen(e)
	_check("with every ungated event seen, a draw that bars the gated one falls back to the ungated",
		not EventPool.get_random_event_filtered(rng, false).requires_treasure_payoff)
	_check("with every ungated event seen, a draw that allows the gated one finds it unseen",
		gated != null and EventPool.get_random_event_filtered(rng, true).event_name == gated.event_name)
	# One draw is one randi_range, whatever the list holds.
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 5151)
	RunManager.note_event_seen(pool[0])
	RunManager.note_event_seen(pool[1])
	var a := RandomNumberGenerator.new()
	var b := RandomNumberGenerator.new()
	a.seed = 9
	b.seed = 9
	EventPool.get_random_event(a)
	b.randi_range(0, pool.size() - 3)
	_check("a draw takes one randi_range from its rng, over the events not yet seen", a.state == b.state)
	var c := RandomNumberGenerator.new()
	var d := RandomNumberGenerator.new()
	c.seed = 9
	d.seed = 9
	EventPool.get_random_event_filtered(c, true)
	d.randi_range(0, pool.size() - 3)
	_check("the filtered draw takes one randi_range too", c.state == d.state)
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 5151)


## Plays a card's decaying draw the way a play resolves it, against a stand-in that takes the draw.
func _play_the_draw(card: CardData) -> void:
	for e in card.get_active_effects():
		if e is DrawEffect:
			e.apply(null, null, DrawProbe.new())


func _draw_count(card: CardData) -> int:
	for e in card.get_active_effects():
		if e is DrawEffect:
			return e.value
	return -1


## How many cards a play of the card's draw asks for (on a copy, so the count does not move).
func _drawn_by_playing(card: CardData) -> int:
	var probe := DrawProbe.new()
	for e in card.duplicate_card().get_active_effects():
		if e is DrawEffect:
			e.apply(null, null, probe)
	return probe.drawn


## A stand-in for the combat a draw resolves against: it counts the cards asked for.
class DrawProbe:
	extends RefCounted
	var drawn := 0

	func draw_cards(n: int) -> void:
		drawn += n


## Two saved runs as plain values are the same, floats within a hair (text round trips them).
func _same_value(a, b) -> bool:
	if typeof(a) == TYPE_FLOAT or typeof(b) == TYPE_FLOAT:
		return (typeof(a) == TYPE_FLOAT or typeof(a) == TYPE_INT) \
			and (typeof(b) == TYPE_FLOAT or typeof(b) == TYPE_INT) and is_equal_approx(float(a), float(b))
	if typeof(a) == TYPE_DICTIONARY and typeof(b) == TYPE_DICTIONARY:
		if a.size() != b.size():
			return false
		for k in a:
			if not b.has(k) or not _same_value(a[k], b[k]):
				return false
		return true
	if typeof(a) == TYPE_ARRAY and typeof(b) == TYPE_ARRAY:
		if a.size() != b.size():
			return false
		for i in a.size():
			if not _same_value(a[i], b[i]):
				return false
		return true
	if (typeof(a) == TYPE_STRING or typeof(a) == TYPE_STRING_NAME) \
			and (typeof(b) == TYPE_STRING or typeof(b) == TYPE_STRING_NAME):
		return String(a) == String(b)
	return typeof(a) == typeof(b) and a == b


## A card's printed numbers, so a rebuilt card can be held against the one that was saved.
func _card_print(card: CardData) -> String:
	var parts: PackedStringArray = [card.card_name, str(card.energy_cost), str(card.upgraded)]
	for e in card.get_active_effects():
		parts.append("%s:%s" % [e.get_script().resource_path.get_file(), str(e.get("value"))])
	return "|".join(parts)


func _test_run_save_round_trip() -> void:
	_run_with_everything()
	var before := RunManager.save_state()
	var deck_before: PackedStringArray = []
	for c in RunManager.current_deck:
		deck_before.append(_card_print(c))
	var relics_before := RunManager.get_owned_relic_names()
	var tiers_before: Array = []
	for id in RunManager.earned_title_ids:
		tiers_before.append(RunManager.get_title_tier(id))
	_check("a run saves to its file", RunManager.save_run() and RunSave.exists())
	var read := RunSave.read()
	_check("a saved run reads back as one that can be continued", read["status"] == RunSave.Status.OK)
	# A different run in between, so nothing carries over by accident.
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 7)
	RunManager.restore_state(read["run"])
	var after := RunManager.save_state()
	for key in before:
		if key == "elapsed":
			_check("a saved run comes back with its time played",
				absi(int(after[key]) - int(before[key])) <= 1)
			continue
		_check("a saved run comes back with the same %s" % key, _same_value(before[key], after[key]))
	var deck_after: PackedStringArray = []
	for c in RunManager.current_deck:
		deck_after.append(_card_print(c))
	_check("each card comes back with its numbers, an upgraded one with its upgrade",
		deck_after == deck_before and RunManager.current_deck[0].upgraded)
	var dormant := 0
	var awake := 0
	for r in RunManager.relics:
		dormant += 1 if r.is_dormant() else 0
		awake += 1 if r.is_woken() else 0
	_check("a dormant relic comes back dormant and a woken one woken",
		RunManager.get_owned_relic_names() == relics_before and dormant >= 1 and awake == 1)
	var tiers_after: Array = []
	for id in RunManager.earned_title_ids:
		tiers_after.append(RunManager.get_title_tier(id))
	_check("the titles come back on the same tiers", tiers_after == tiers_before and not tiers_before.is_empty())
	_check("the typed lists stay typed", RunManager.active_title_slots.is_typed()
		and RunManager.visited_realm_ids.is_typed() and RunManager.current_deck.is_typed())
	_check("a continued run has a save and no room open", RunManager.has_save and not RunManager.room_open)


## What the next stretch of a run rolls on every stream: two fights (the anti-repeat), two elites
## (the bag), the boss, a card and a relic reward, an event, a shop's stock, a fight's opening hand,
## a Mystery's roll and the next act's map.
func _roll_the_road() -> PackedStringArray:
	var out: PackedStringArray = []
	var mult: float = RunManager.realm_config.enemy_difficulty_mult
	for f in [4, 5]:
		for e in EnemyPool.get_combat_encounter(f, mult):
			out.append(e.enemy_name)
	for i in 2:
		for e in EnemyPool.get_elite_encounter(mult):
			out.append(e.enemy_name)
	for e in EnemyPool.get_boss(mult):
		out.append(e.enemy_name)
	for c in CardPool.get_reward_choices(RngManager.loot_rng, 3):
		out.append(c.card_name)
	for r in RelicPool.get_reward_choices(RngManager.loot_rng, 3, RunManager.get_owned_relic_names()):
		out.append(r.relic_name)
	var ev := EventPool.get_random_event(RngManager.event_rng)
	out.append(ev.event_name if ev else "")
	for c in ConsumablePool.get_shop_stock(RngManager.loot_rng, RunManager.current_realm_id):
		out.append(String(c.id))
	var piles := PileManager.new()
	piles.setup(RunManager.current_deck)
	for i in 5:
		out.append(piles.draw_pile[i].card_name)
	out.append(str(RngManager.event_rng.randf()))
	var next_map := MapGenerator.generate(RngManager.map_rng, &"camelot", 2, 1.0, false)
	var kinds := ""
	for id in next_map.nodes:
		kinds += str(next_map.nodes[id].node_type)
	out.append(kinds)
	return out


func _test_run_save_continues_the_same_run() -> void:
	_run_with_everything()
	RunManager.save_run()
	var unbroken := _roll_the_road()
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 7)
	RunManager.restore_state(RunSave.read()["run"])
	var continued := _roll_the_road()
	_check("a run continued from its save rolls what the same run unbroken rolls (%d rolls)" % unbroken.size(),
		continued == unbroken and unbroken.size() > 20)
	# The encounter memory is part of that: put back without it, the elites need not match.
	RunManager.restore_state(RunSave.read()["run"])
	var bag_before: Dictionary = EnemyPool.get_encounter_state()
	_check("the elite bag and the anti-repeat come back as they were saved",
		not bag_before["elite_bags"].is_empty() and not bag_before["last_keys"].is_empty()
		and _same_value(bag_before, RunSave.read()["run"]["encounters"]))


## What a room has rolled by the time it hands over to its scene, and what each stream rolls next.
func _room_print() -> String:
	var parts: PackedStringArray = []
	for e in RunManager.pending_enemies:
		parts.append(e.enemy_name)
	parts.append(String(RunManager.pending_special_event))
	var map: MapData = RunManager.current_map
	parts.append(str(map.current_node_id))
	parts.append(str(map.get_node(map.current_node_id).node_type))
	for rng in [RngManager.deck_rng, RngManager.enemy_rng, RngManager.loot_rng, RngManager.event_rng]:
		parts.append(str(rng.state))
	return "|".join(parts)


func _test_run_save_each_room() -> void:
	var kinds := {
		"a fight": MapNode.NodeType.COMBAT, "an elite": MapNode.NodeType.ELITE, "an event": MapNode.NodeType.EVENT,
		"a shop": MapNode.NodeType.SHOP, "a rest site": MapNode.NodeType.REST, "a Mystery": MapNode.NodeType.MYSTERY,
		"the Sword in the Stone": MapNode.NodeType.SWORD_IN_STONE, "the boss": MapNode.NodeType.BOSS,
	}
	for label in kinds:
		RunManager.start_run(CharacterPool.build_emo_hybrid(), 5150)
		RunManager.current_map = null
		var scene = load("res://scenes/map/map_scene.tscn").instantiate()
		get_tree().root.add_child(scene)
		var arrived := RunSave.read()
		var map: MapData = RunManager.current_map
		var node: MapNode = map.get_node(map.starting_node_ids[0])
		node.node_type = kinds[label]
		node.quest_giver_id = &""
		node.scripted_event_id = &""
		node.crossing_to = &""
		scene._enter_node(node)
		_hold_scene_change()
		var opened := _room_print()
		var saved := RunSave.read()
		var at: int = saved["run"]["map"]["at"] if saved["status"] == RunSave.Status.OK else -2
		scene.queue_free()
		await get_tree().process_frame
		RunManager.pending_enemies.clear()
		RunManager.pending_special_event = &""
		RunManager.start_run(CharacterPool.build_emo_hybrid(), 7)
		RunManager.restore_state(saved["run"])
		scene = load("res://scenes/map/map_scene.tscn").instantiate()
		get_tree().root.add_child(scene)
		await get_tree().process_frame
		_hold_scene_change()
		_check("arriving on the map saves the run, before %s" % label,
			arrived["status"] == RunSave.Status.OK and not arrived["run"]["room_open"])
		_check("stepping onto %s saves the run there, with its room open" % label,
			at == node.id and saved["run"]["room_open"] and saved["run"]["map"]["nodes"][at]["type"] == kinds[label])
		_check("%s continued from its save opens again with the same rolls" % label,
			_room_print() == opened and not RunManager.resume_room)
		RunManager.pending_enemies.clear()
		RunManager.pending_special_event = &""
		RunManager.pending_act_complete = false
		scene.queue_free()
		await get_tree().process_frame


func _write_test_file(text: String) -> void:
	var f := FileAccess.open(RunSave.path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _test_run_save_refusals() -> void:
	_run_with_everything()
	RunManager.save_run()
	var good := FileAccess.get_file_as_string(RunSave.path)
	var gold := RunManager.gold
	var cases := {
		"a file that is not a save": ["{{{ this is not a save", RunSave.Status.CORRUPT],
		"a save from another version": [good.replace("version=%d" % RunSave.VERSION, "version=%d" % (RunSave.VERSION + 1)),
			RunSave.Status.OTHER_VERSION],
		"a save missing a field": [good.replace("\"gold\": %d," % gold, ""), RunSave.Status.CORRUPT],
		"a save naming a card the game does not have": [good.replace("\"Clinging Grief\"", "\"No Such Card\""),
			RunSave.Status.CORRUPT],
		"an empty file": ["", RunSave.Status.CORRUPT],
	}
	for label in cases:
		var text: String = cases[label][0]
		_write_test_file(text)
		var read := RunSave.read()
		_check("%s is refused, with a reason (%s)" % [label, read["reason"]],
			text != good and read["status"] == cases[label][1] and read["reason"] != "" and read["run"].is_empty())
	_check("a refused save changes nothing in the run", RunManager.gold == gold and RunManager.run_active)
	RunSave.erase()
	_check("no file reads as no save", RunSave.read()["status"] == RunSave.Status.NONE)
	_run_with_everything()
	RunManager.save_run()
	DirAccess.rename_absolute(RunSave.path, RunSave.path + ".tmp")
	_check("a save cut off between its two steps is taken up whole", RunSave.read()["status"] == RunSave.Status.OK)


func _test_run_save_ends() -> void:
	_run_with_everything()
	RunManager.save_run()
	RunManager.end_run(false)
	_check("a loss erases the save", not RunSave.exists() and not RunManager.has_save)
	_run_with_everything()
	RunManager.save_run()
	RunManager.close_run()
	_check("an abandon erases the save", not RunSave.exists())
	_run_with_everything()
	RunManager.save_run()
	var scene = load("res://scenes/demo/demo_end_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	_check("the demo's end erases the save", not RunSave.exists() and not RunManager.run_active)
	scene.queue_free()
	await get_tree().process_frame
	_run_with_everything()
	RunManager.save_run()
	RunManager.leave_run()
	_check("leaving a run for the title keeps its save", RunSave.exists())


func _open_title() -> Node:
	var scene: Node = load("res://scenes/title/title_screen.tscn").instantiate()
	get_tree().root.add_child(scene)
	return scene


## The title with a run saved, with one it cannot use, and with none.
func _test_title_continue() -> void:
	_run_with_everything()
	RunManager.save_run()
	var map: MapData = RunManager.current_map
	var expected: Array = [RealmRegistry.get_realm(&"camelot").display_name,
		"Act 1 · Floor %d" % (map.get_node(map.current_node_id).floor_num + 1),
		"HP %d / %d" % [RunManager.current_hp, RunManager.max_hp], "Gold %d" % RunManager.gold]
	var run_line := "Deck %d · Relics %d · Played " % [RunManager.current_deck.size(), RunManager.relics.size()]
	var gold := RunManager.gold
	RunManager.leave_run()
	var title := _open_title()
	var btn: Button = title._continue_btn
	_check("with a run saved, the title offers Continue above Begin",
		btn != null and btn.text == "Continue" and btn.get_parent().get_children().find(btn) >= 0
		and _button_above(btn, "Begin"))
	var shown: Array = []
	if title._stand_panel:
		for lbl in title._stand_panel.find_children("*", "Label", true, false):
			shown.append(lbl.text)
	var all_there := title._stand_panel != null
	for words in expected:
		all_there = all_there and shown.has(words)
	var run_shown := false
	for words in shown:
		run_shown = run_shown or String(words).begins_with(run_line)
	all_there = all_there and run_shown
	var sigils: Array = title._stand_panel.find_children("*", "TextureRect", true, false) if title._stand_panel else []
	all_there = all_there and sigils.size() == 1
	_check("under Continue, a framed report says where the run stands (%s)" % ", ".join(PackedStringArray(shown)),
		all_there and title._stand_panel.find_children("*", "PanelContainer", true, false).size() == 1)
	var start: Dictionary = title_script().stand_labels({"realm": "Camelot", "realm_id": "camelot", "act": 1,
		"floor": 0, "hp": 80, "max_hp": 80, "gold": 50, "deck": 11, "relics": 2, "elapsed": 3725})
	_check("before the first step the report says the start of the act, and the time played reads in hours",
		start["place"] == "Start of Act 1" and start["run"] == "Deck 11 · Relics 2 · Played 1:02:05")
	title._on_start()
	_check("Begin over a saved run asks first", title._confirm.visible and RunSave.exists())
	title._on_confirm_back()
	_check("Back keeps the saved run", not title._confirm.visible and RunSave.exists())
	title._on_continue()
	_hold_scene_change()
	_check("Continue puts the saved run back", RunManager.run_active and RunManager.gold == gold)
	title._on_start()
	title._on_confirm_begin()
	_hold_scene_change()
	_check("Begin, confirmed, deletes the saved run", not RunSave.exists())
	title.queue_free()
	await get_tree().process_frame

	for case in [["{{{ not a save", title_script().REFUSED_CORRUPT, "a save it cannot read"],
			["[save]
version=99
run={}
", title_script().REFUSED_VERSION, "a save from another version"]]:
		_write_test_file(case[0])
		title = _open_title()
		_check("with %s, the title says so in Continue's place" % case[2],
			title._continue_btn == null and title._notice_label != null and title._notice_label.text == case[1])
		title._on_start()
		_hold_scene_change()
		_check("with %s, Begin replaces it without asking" % case[2], not title._confirm.visible and not RunSave.exists())
		title.queue_free()
		await get_tree().process_frame
	title = _open_title()
	_check("with no save, the title has no Continue and no notice",
		title._continue_btn == null and title._notice_label == null)
	title.queue_free()
	await get_tree().process_frame
	var t = title_script()
	_check("a browser that keeps nothing gets the title's line, and only that browser",
		t.storage_line(true, false) == t.BROWSER_KEEPS_NOTHING and t.storage_line(true, true) == ""
		and t.storage_line(false, false) == "")


## The title's scene file holds the nodes that come and go, hidden, and everything at full strength. Opened
## with a run saved it shows Continue and the report; with a save it refuses, the refusal in Continue's
## place; with nothing saved, neither; and in each the entrance begins with the text clear.
func _test_title_shows_what_applies() -> void:
	var base := "Center/Content/"
	var comes_and_goes := [base + "ContinueButton", base + "StandPanel", base + "NoticeLabel", base + "StorageLabel"]
	var file: Control = load("res://scenes/title/title_screen.tscn").instantiate()
	var hidden := true
	for node_path in comes_and_goes:
		hidden = hidden and not file.get_node(node_path).visible
	_check("the title's file holds Continue, its report, the refusal and the browser's line hidden, and its confirm question",
		hidden and not file.get_node("Confirm").visible and file.get_node(base + "BeginButton").visible
		and file.get_node(base + "SettingsButton").visible)
	_check("the title's file shows its text and buttons at full strength",
		file.get_node(base + "Title").modulate.a == 1.0 and file.get_node(base + "BeginButton").modulate.a == 1.0
		and file.get_node(base + "StandPanel").modulate.a == 1.0)
	file.free()

	_run_with_everything()
	RunManager.save_run()
	RunManager.leave_run()
	var title := _open_title()
	var shown := _title_shows(title, comes_and_goes)
	_check("with a run saved, the title shows Continue and its report and neither line (%s)" % str(shown),
		shown == [true, true, false, false] and title._continue_btn == title.get_node(comes_and_goes[0])
		and title._stand_panel == title.get_node(comes_and_goes[1]) and title._notice_label == null
		and not title._confirm.visible)
	_check("the title's text begins its entrance clear, and the report's words come from the save",
		title.get_node(base + "Title").modulate.a == 0.0 and title._stand_panel.modulate.a == 0.0
		and title.get_node(base + "BeginButton").modulate.a == 0.0
		and title._realm_label.text == RealmRegistry.get_realm(&"camelot").display_name)
	title.queue_free()
	await get_tree().process_frame

	_write_test_file("{{{ not a save")
	title = _open_title()
	shown = _title_shows(title, comes_and_goes)
	_check("with a save it cannot read, the title shows the refusal in Continue's place (%s)" % str(shown),
		shown == [false, false, true, false] and title._continue_btn == null and title._stand_panel == null
		and title._notice_label == title.get_node(comes_and_goes[2])
		and title._notice_label.text == title_script().REFUSED_CORRUPT)
	title.queue_free()
	await get_tree().process_frame

	RunSave.erase()
	title = _open_title()
	shown = _title_shows(title, comes_and_goes)
	_check("with nothing saved, the title shows Begin and Settings alone (%s)" % str(shown),
		shown == [false, false, false, false] and title._continue_btn == null and title._stand_panel == null
		and title._notice_label == null and title.get_node(base + "BeginButton").visible)
	title.queue_free()
	await get_tree().process_frame


## Whether each of the title's nodes shows, in the order given.
func _title_shows(title: Node, paths: Array) -> Array:
	var out := []
	for node_path in paths:
		out.append((title.get_node(node_path) as CanvasItem).visible)
	return out


func title_script() -> GDScript:
	return load("res://scenes/title/title_screen.gd")


func _button_above(btn: Button, other_text: String) -> bool:
	var siblings := btn.get_parent().get_children()
	for i in siblings.size():
		if siblings[i] is Button and siblings[i].text == other_text:
			return siblings.find(btn) < i
	return false


## The pause menu's Save and Quit: offered once the run has a save, it keeps the map's latest on the
## map and the step's save inside a room; the abandon says the save goes too.
func _test_pause_save_and_quit() -> void:
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 99)
	PauseMenu._show_menu()
	var before_first_map: bool = PauseMenu._save_quit_btn.visible
	PauseMenu._hide_menu()
	_run_with_everything()
	RunManager.save_run()
	PauseMenu._show_menu()
	var with_save: bool = PauseMenu._save_quit_btn.visible
	PauseMenu._hide_menu()
	_check("Save and Quit is offered once the run has a save, and not before",
		with_save and not before_first_map)
	RunManager.add_gold(5)
	var gold := RunManager.gold
	PauseMenu._on_save_and_quit()
	_hold_scene_change()
	var on_map := RunSave.read()
	_check("Save and Quit on the map saves the run as it stands and keeps it",
		on_map["status"] == RunSave.Status.OK and on_map["run"]["gold"] == gold and not RunManager.run_active)
	RunManager.restore_state(on_map["run"])
	RunManager.room_open = true
	RunManager.save_run()
	RunManager.add_gold(40)
	PauseMenu._on_save_and_quit()
	_hold_scene_change()
	_check("Save and Quit inside a room keeps the save from the step onto it",
		RunSave.read()["run"]["gold"] == gold)
	_check("the abandon says the run's save goes with it",
		PauseMenu._confirm_msg.text.ends_with("The run and its save will be deleted."))


## A save that fails is said: on the map a notice under the header, and in the pause menu Save and
## Quit holds with the choice to quit anyway or go back. The test points the save into a folder that
## does not exist, so the write fails as a full disk or a refused folder would.
## The music: every file of MUSIC_TABLE loads with its loop settings, the intro plays until the
## act's first step and carries on into the map, a list never plays one file twice in a row, the
## elite and boss slots follow the fight, the victory theme plays once, and choosing a track never
## moves a run's random streams.
func _test_music() -> void:
	var am := AudioManager
	am.enabled = true
	am.stop_music()
	var loops := {
		"medieval_exploration": 32.65, "pippin_the_hunchback": 34.226, "angevin_b": 27.957,
		"lord_of_the_land": 64.969, "a_knights_challenge": 6.64, "laments_of_the_war": 29.211,
		"minstrel_guild": 24.474, "medieval_rondo": 37.57, "teller_of_the_tales": 69.939,
	}
	var in_table := {}
	for slot in am.MUSIC_TABLE:
		for realm in am.MUSIC_TABLE[slot]:
			var found = am.MUSIC_TABLE[slot][realm]
			var lists: Array = found.values() if found is Dictionary else [found]
			for list in lists:
				for entry in list:
					in_table[entry["file"]] = true
	var all_load := true
	for file in in_table:
		all_load = all_load and load(am.MUSIC_DIR + file + ".ogg") is AudioStreamOggVorbis
	_check("every file of the music table exists and loads as an Ogg stream", in_table.size() == 10 and all_load)
	var loop_ok := true
	for file in loops:
		var s := load(am.MUSIC_DIR + file + ".ogg") as AudioStreamOggVorbis
		loop_ok = loop_ok and s != null and s.loop and absf(s.loop_offset - loops[file]) < 0.0005
	_check("each looping track loops from the point it was cut at", loop_ok)
	var victory := load(am.MUSIC_DIR + "medieval_victory_theme.ogg") as AudioStreamOggVorbis
	_check("the victory theme does not loop", victory != null and not victory.loop)
	_check("the intro plays 4 dB under the rest",
		am.MUSIC_TABLE["intro"]["camelot"][0]["db"] == -10.0 and am.MUSIC_TABLE["map"]["camelot"][0]["db"] == -6.0)
	_check("a file that is not there loads as nothing", am._music_stream(am.MUSIC_DIR + "no_such_track.ogg") == null)

	# The intro: no run, then a run before its first step, then after it.
	RunManager.run_active = false
	RunManager.pending_act_complete = false
	RunManager.pending_event_combat = false
	RunManager.pending_special_event = &""
	RunManager.current_realm_id = &"camelot"
	RunManager.current_act = 1
	am.play_music("map")
	_check("with no run the map slot plays Exploration", am.current_music.ends_with("medieval_exploration.ogg"))
	var map := MapData.new()
	var first := MapNode.new()
	first.id = 0
	map.nodes[0] = first
	var elite := MapNode.new()
	elite.id = 1
	elite.node_type = MapNode.NodeType.ELITE
	map.nodes[1] = elite
	RunManager.current_map = map
	RunManager.run_active = true
	map.current_node_id = -1
	am.play_music("map")
	_check("before the act's first step the map slot still plays Exploration, carried on",
		am.current_music.ends_with("medieval_exploration.ogg") and am.music_player.playing)
	map.current_node_id = 0
	am.play_music("map")
	_check("after the first step the map slot plays the realm's map track", am.current_music.ends_with("pippin_the_hunchback.ogg"))
	RunManager.current_realm_id = &"yggdrasil"
	am.stop_music()
	am.play_music("map")
	_check("a realm with no entry plays Camelot's", am.current_music.ends_with("pippin_the_hunchback.ogg"))
	RunManager.current_realm_id = &"camelot"

	# A list never plays one file twice in a row, and plays both.
	for slot in ["combat", "shop"]:
		var seen := {}
		var twice := false
		var last := ""
		for i in 100:
			am.play_music("map" if slot == "combat" else "rest")
			am.play_music(slot)
			twice = twice or am.current_music == last
			last = am.current_music
			seen[last] = true
		_check("the %s slot plays both of its files and never one twice running" % slot, seen.size() == 2 and not twice)

	# Elite and boss.
	map.current_node_id = 1
	am.play_music("map")
	am.play_music("combat")
	_check("an elite node plays A Knight's Challenge", am.current_music.ends_with("a_knights_challenge.ogg"))
	map.current_node_id = 0
	var guardians_ok := true
	for beat in [&"campfire_victory", &"sword_guardian_won"]:
		am.play_music("map")
		RunManager.pending_event_combat = true
		RunManager.pending_special_event = beat
		am.play_music("combat")
		guardians_ok = guardians_ok and am.current_music.ends_with("a_knights_challenge.ogg")
	_check("the Barrow-Warden and the Beast at the Stone play A Knight's Challenge", guardians_ok)
	RunManager.pending_special_event = &"raider_hunt_won"
	am.play_music("map")
	am.play_music("combat")
	_check("another event's fight plays the ordinary fight list",
		am.current_music.ends_with("angevin_b.ogg") or am.current_music.ends_with("lord_of_the_land.ogg"))
	RunManager.pending_event_combat = false
	RunManager.pending_special_event = &""
	RunManager.pending_act_complete = true
	am.play_music("map")
	Events.combat_started.emit()
	_check("a boss fight plays Laments of the War", am.current_music.ends_with("laments_of_the_war.ogg"))
	RunManager.current_act = 2
	am.play_music("map")
	Events.combat_started.emit()
	_check("an act with no boss entry plays Act 1's", am.current_music.ends_with("laments_of_the_war.ogg"))
	RunManager.current_act = 1
	RunManager.pending_act_complete = false

	# Victory plays once.
	am.play_music("victory")
	var playing_victory: bool = am.current_music.ends_with("medieval_victory_theme.ogg")
	am.music_player.finished.emit()
	_check("the victory theme is not started again when it ends",
		playing_victory and am.current_music == "" and am.current_slot == "")
	am.play_music("no_such_slot")
	_check("a slot the table does not have plays nothing", am.current_music == "")

	# Choosing music never moves a run's streams.
	RngManager.setup_run(4242)
	var plain: Array = []
	for i in 40:
		plain.append(RngManager.enemy_rng.randi())
		plain.append(RngManager.event_rng.randi())
	var plain_state := RngManager.get_save_state()
	RngManager.setup_run(4242)
	var with_music: Array = []
	for i in 40:
		am.play_music("map")
		am.play_music("combat")
		am.play_music("shop")
		with_music.append(RngManager.enemy_rng.randi())
		with_music.append(RngManager.event_rng.randi())
	_check("a run rolls the same with the music on or off", plain == with_music and plain_state == RngManager.get_save_state())

	am.stop_music()
	am.enabled = false
	RunManager.run_active = false
	RunManager.current_map = null


func _test_failed_save_reported() -> void:
	var good_path := RunSave.path
	RunSave.path = "user://no_such_folder_r6b/run.cfg"
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 777)
	RunManager.current_map = null
	var scene = load("res://scenes/map/map_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	var notice: PanelContainer = scene._save_notice
	var said: Array = []
	if notice:
		for lbl in notice.find_children("*", "Label", true, false):
			said.append(lbl.text)
	_check("a save that fails on the map is said there, under the header, with why between its two sentences",
		notice != null and notice.visible and said.size() == 3
		and said[0] + " " + said[2] == scene.SAVE_FAILED_LINE
		and said[1] == RunSave.fault_line(RunSave.Fault.NO_FOLDER))
	scene._save_notice.hide()
	RunManager.add_consumable(ConsumablePool.get_consumable(&"traveller_salve"))
	await get_tree().process_frame
	_check("a change made on the map whose save fails is said too",
		scene._save_notice.visible and scene._save_notice.modulate.a == 1.0)
	scene.queue_free()
	await get_tree().process_frame

	RunManager.has_save = true
	RunManager.room_open = false
	PauseMenu._show_menu()
	PauseMenu._on_save_and_quit()
	_hold_scene_change()
	_check("Save and Quit whose save fails holds, and says so in the pause menu",
		RunManager.run_active and PauseMenu._save_failed_container.visible
		and not PauseMenu._main_buttons_container.visible)
	_check("the pause menu says why the save failed, between its two sentences",
		PauseMenu._save_failed_reason.text == RunSave.fault_line(RunSave.Fault.NO_FOLDER)
		and PauseMenu._save_failed_msg.text + " " + PauseMenu._save_failed_after.text == PauseMenu.SAVE_FAILED_LINE)
	PauseMenu._on_save_failed_back()
	_check("Back from a failed save returns to the pause menu's buttons",
		not PauseMenu._save_failed_container.visible and PauseMenu._main_buttons_container.visible
		and RunManager.run_active)
	PauseMenu._on_save_and_quit()
	PauseMenu._on_quit_anyway()
	_hold_scene_change()
	_check("Quit Anyway leaves the run for the title", not RunManager.run_active)

	RunSave.path = good_path
	RunManager.start_run(CharacterPool.build_emo_hybrid(), 777)
	RunManager.current_map = null
	scene = load("res://scenes/map/map_scene.tscn").instantiate()
	get_tree().root.add_child(scene)
	_check("a save that succeeds says nothing", scene._save_notice == null)
	scene.queue_free()
	await get_tree().process_frame
	RunManager.has_save = true
	PauseMenu._show_menu()
	PauseMenu._on_save_and_quit()
	_hold_scene_change()
	_check("Save and Quit whose save succeeds leaves at once",
		not RunManager.run_active and not PauseMenu._save_failed_container.visible and RunSave.exists())


## Why a save failed, told apart by the step that failed and the old save's read-only flag. Each case is
## made for real on the test's own save file: a missing folder, a folder where the new file goes, the
## old save held open (Godot's own handle stops its removal, as another program's would), the old save
## set to read-only, and a drive with less room than the threshold, which the test raises.
func _test_save_fault_reasons() -> void:
	var good_path := RunSave.path
	_run_with_everything()
	RunSave.path = "user://no_such_folder_r6b/run.cfg"
	_check("a save into a missing folder fails as a missing folder",
		not RunSave.write() and RunSave.last_fault == RunSave.Fault.NO_FOLDER)
	RunSave.path = good_path
	DirAccess.make_dir_absolute(RunSave.path + ".tmp")
	_check("a save that cannot write its new file fails as a refused folder",
		not RunSave.write() and RunSave.last_fault == RunSave.Fault.FOLDER_REFUSED)
	var threshold := RunSave.low_space_bytes
	RunSave.low_space_bytes = 1 << 62
	_check("any failed save on a drive under the threshold is put down to a full drive",
		not RunSave.write() and RunSave.last_fault == RunSave.Fault.DRIVE_FULL)
	RunSave.low_space_bytes = threshold
	DirAccess.remove_absolute(RunSave.path + ".tmp")
	_check("a save that succeeds leaves no fault", RunSave.write() and RunSave.last_fault == RunSave.Fault.NONE)
	var held := FileAccess.open(RunSave.path, FileAccess.READ)
	var held_fails := not RunSave.write() and RunSave.last_fault == RunSave.Fault.OLD_SAVE_HELD
	held.close()
	_check("an old save held open fails as held, and the save is whole again once it is let go",
		held_fails and RunSave.write() and RunSave.read()["status"] == RunSave.Status.OK)
	FileAccess.set_read_only_attribute(RunSave.path, true)
	var read_only_fails := not RunSave.write() and RunSave.last_fault == RunSave.Fault.READ_ONLY
	FileAccess.set_read_only_attribute(RunSave.path, false)
	_check("an old save set to read-only fails as read-only", read_only_fails)
	var lines := {}
	for fault in RunSave.Fault.values():
		if fault != RunSave.Fault.NONE:
			lines[RunSave.fault_line(fault)] = true
	_check("each reason has its own line", lines.size() == RunSave.Fault.size() - 1)
	RunSave.erase()


## A hand holds at most PileManager.HAND_LIMIT cards: a draw into a full hand stops and leaves
## the card on the draw pile, a card made or returned into a full hand goes to the discard, and
## a companion's Trick is not brought (it stays in the pet's deck). With a companion the turn's
## draw leaves the last place for the Trick. Every size below follows the constant.
func _test_hand_limit() -> void:
	var limit: int = PileManager.HAND_LIMIT
	var fill := func(n: int, tag: String) -> Array[CardData]:
		var cards: Array[CardData] = []
		for i in n:
			cards.append(_neutral_attack("%s%d" % [tag, i], 1, 1))
		return cards
	var names_to := func(n: int) -> PackedStringArray:
		var out := PackedStringArray()
		for i in n:
			out.append("D%d" % i)
		return out

	# --- The pile: a full hand draws nothing, and a draw that cannot land reshuffles nothing.
	var pm := PileManager.new()
	pm.hand.assign(fill.call(limit, "H"))
	pm.draw_pile.assign(fill.call(5, "D"))
	var before_names := _deck_names(pm.draw_pile)
	var drawn_full := pm.draw_cards(3)
	_check("a full hand drawing stays at the limit with the draw pile unchanged and in order",
		pm.hand.size() == limit and drawn_full.is_empty() and _deck_names(pm.draw_pile) == before_names)
	pm.draw_pile.clear()
	pm.discard_pile.assign(fill.call(3, "X"))
	var rng_state: int = RngManager.deck_rng.state
	pm.draw_cards(2)
	_check("a draw into a full hand does not reshuffle the discard",
		pm.discard_pile.size() == 3 and pm.draw_pile.is_empty() and RngManager.deck_rng.state == rng_state)
	var pm2 := PileManager.new()
	pm2.hand.assign(fill.call(limit - 2, "H"))
	pm2.draw_pile.assign(fill.call(8, "D"))
	var got := pm2.draw_cards(5)
	_check("a hand two short of the limit drawing 5 takes 2, fills up and leaves six in order",
		got.size() == 2 and pm2.hand.size() == limit and _deck_names(pm2.draw_pile) == names_to.call(6))
	var pm5 := PileManager.new()
	pm5.hand.assign(fill.call(limit - 5, "H"))
	pm5.draw_pile.assign(fill.call(8, "D"))
	pm5.draw_cards(5)
	_check("a hand five short of the limit drawing 5 fills up and leaves three in order",
		pm5.hand.size() == limit and _deck_names(pm5.draw_pile) == names_to.call(3))

	# --- The turn's draw: five without a companion, one short of the limit with one so the Trick
	# takes the last place, and nothing when retained cards fill the hand.
	RunManager.set_pet(&"")
	var eng := _consumable_engine()
	eng.piles.hand.assign(fill.call(limit - 5, "R"))
	eng.piles.draw_pile.assign(fill.call(12, "D"))
	eng.start_player_turn()
	_check("without a companion a hand with room for five draws five and stops at the limit",
		eng.piles.hand.size() == limit and eng.piles.draw_pile.size() == 7)
	eng.piles.hand.assign(fill.call(limit - 2, "R"))
	eng.piles.draw_pile.assign(fill.call(12, "D"))
	eng.start_player_turn()
	_check("without a companion a hand two short of the limit draws two and stops there",
		eng.piles.hand.size() == limit and eng.piles.draw_pile.size() == 10)
	RunManager.set_pet(&"hound")
	RngManager.setup_run(9102)
	eng._pet_deck.clear()
	eng.piles.hand.assign(fill.call(limit - 5, "R"))
	eng.piles.draw_pile.assign(fill.call(12, "D"))
	eng.start_player_turn()
	_check("with a companion the draw leaves the last place: 4 drawn, then the Trick (%d held)" % limit,
		eng.piles.hand.size() == limit and eng.piles.draw_pile.size() == 8 and eng.piles.hand[limit - 1].trick)
	var kept_deck: int = eng._pet_deck.size()
	eng.piles.hand.assign(fill.call(limit, "R"))
	eng.piles.draw_pile.assign(fill.call(12, "D"))
	eng.start_player_turn()
	_check("with a companion and retained cards filling the hand nothing is drawn and the Trick waits",
		eng.piles.hand.size() == limit and eng.piles.draw_pile.size() == 12 and eng._pet_deck.size() == kept_deck)
	RunManager.set_pet(&"")

	# --- An echoing card into a full hand lands in the discard.
	var echo := _neutral_attack("Echo", 0, 1)
	var echo_draw := DrawEffect.new()
	echo_draw.value = 3
	echo.effects.append(echo_draw)
	eng.piles.hand.assign(fill.call(limit - 1, "E"))
	eng.piles.hand.append(echo)
	eng.piles.draw_pile.assign(fill.call(5, "D"))
	eng.piles.discard_pile.clear()
	eng._unfading_pending = true
	eng.play_card(echo, eng.enemies[0].stats)
	_check("an echoing card into a full hand lands in the discard",
		eng.piles.hand.size() == limit and echo not in eng.piles.hand and echo in eng.piles.discard_pile)

	# --- Dig into a full hand moves nothing and draws no rng.
	eng.piles.hand.assign(fill.call(limit, "H"))
	eng.piles.discard_pile.assign(fill.call(3, "X"))
	var dig_state: int = RngManager.deck_rng.state
	eng.recall_from_discard(2)
	_check("the discard recall into a full hand moves nothing and draws no rng",
		eng.piles.hand.size() == limit and eng.piles.discard_pile.size() == 3
		and RngManager.deck_rng.state == dig_state)
	eng.piles.hand.assign(fill.call(limit - 1, "H"))
	eng.recall_from_discard(2)
	_check("the discard recall takes only what the hand has room for",
		eng.piles.hand.size() == limit and eng.piles.discard_pile.size() == 2)

	# --- The exhaust recall into a full hand lands in the discard.
	eng.piles.hand.assign(fill.call(limit, "H"))
	eng.piles.discard_pile.clear()
	var spent: Array[CardData] = fill.call(2, "S")
	eng.piles.exhaust_pile.assign(spent)
	eng.recall_from_exhaust(1)
	_check("the exhaust recall into a full hand moves the card to the discard",
		eng.piles.hand.size() == limit and eng.piles.exhaust_pile.size() == 1
		and eng.piles.discard_pile.size() == 1)

	# --- The Trick is not brought into a full hand and stays in the pet's deck.
	RunManager.set_pet(&"hound")
	RngManager.setup_run(9101)
	eng.piles.hand.clear()
	eng._pet_deck.clear()
	eng._pet_arrival()
	var deck_left: int = eng._pet_deck.size()
	eng.piles.hand.assign(fill.call(limit, "H"))
	var trick_state: int = RngManager.deck_rng.state
	eng._pet_arrival()
	_check("a Trick is not brought into a full hand: the hand holds, its deck keeps the card, no rng",
		deck_left > 0 and eng.piles.hand.size() == limit and eng._pet_deck.size() == deck_left
		and RngManager.deck_rng.state == trick_state)
	eng.piles.hand.assign(fill.call(limit - 1, "H"))
	eng._pet_arrival()
	_check("the Trick arrives once the hand has room",
		eng.piles.hand.size() == limit and eng._pet_deck.size() == deck_left - 1)
	RunManager.set_pet(&"")
	eng.free()

	# --- One number: the engine adds no limit of its own, and its adds ask the pile.
	var src := FileAccess.get_file_as_string("res://scripts/core/combat_engine.gd")
	_check("the engine reads the pile's limit at every add and defines none of its own",
		src.count("piles.hand_full()") >= 4 and src.find("const HAND_LIMIT") == -1)


## A rest heals what is missing up to 30% of max HP, and says so: the button prints that number and the
## message reports the HP the heal really restored.
func _test_rest_heal() -> void:
	var kept_hp: int = RunManager.current_hp
	var kept_max: int = RunManager.max_hp
	RunManager.max_hp = 80
	var cases := [[40, 24, 24], [70, 10, 10], [76, 4, 4], [80, 0, 0]]
	for case in cases:
		RunManager.current_hp = case[0]
		var scene: Control = load("res://scenes/rest/rest_scene.tscn").instantiate()
		get_tree().root.add_child(scene)
		var button_says: bool = scene.heal_btn.text.ends_with("Heal %d HP" % case[1])
		scene._on_heal()
		_check("a rest at %d of 80 prints Heal %d on its button and reports %d healed" % [
				case[0], case[1], case[2]],
			button_says and RunManager.current_hp == case[0] + case[2]
			and scene.info_label.text.begins_with("Healed %d HP!" % case[2]))
		scene.free()
	RunManager.current_hp = kept_hp
	RunManager.max_hp = kept_max


## Gold a choice pays counts toward the run's gold earned, as a fight's does; gold it costs lowers the
## purse (never under nothing) and counts for nothing.
func _test_event_gold_counts() -> void:
	var kept_gold: int = RunManager.gold
	var kept_active: bool = RunManager.run_active
	var kept_stats: Dictionary = RunManager.run_stats.duplicate()
	RunManager.run_active = true
	RunManager.run_stats["gold_earned"] = 0
	RunManager.gold = 100
	var pays := EventData.EventChoice.new()
	pays.gold_change = 30
	EventResolver.apply_effects(pays)
	_check("a choice that pays 30 raises the purse and the gold earned by 30",
		RunManager.gold == 130 and RunManager.run_stats.get("gold_earned", -1) == 30)
	var costs := EventData.EventChoice.new()
	costs.gold_change = -30
	EventResolver.apply_effects(costs)
	_check("a choice that costs 30 lowers the purse and leaves the gold earned",
		RunManager.gold == 100 and RunManager.run_stats.get("gold_earned", -1) == 30)
	RunManager.gold = 10
	EventResolver.apply_effects(costs)
	_check("a cost larger than the purse leaves nothing and the gold earned as it was",
		RunManager.gold == 0 and RunManager.run_stats.get("gold_earned", -1) == 30)
	RunManager.gold = kept_gold
	RunManager.run_active = kept_active
	RunManager.run_stats = kept_stats


## What shuts a choice, asked of the rules with no screen: each of the five gates answers its own name
## when the run lacks it and nothing once the run has it, and a choice behind several answers for the
## first in the order gold, the people, the court, the pack, the relic.
func _test_event_missing_for() -> void:
	var kept_gold: int = RunManager.gold
	var kept_standing: Dictionary = RunManager.realm_standing.duplicate()
	var kept_pack: Array[ConsumableData] = RunManager.consumables.duplicate()
	var kept_relics: Array[RelicData] = RunManager.relics.duplicate()
	var realm: StringName = RunManager.current_realm_id
	RunManager.consumables.clear()
	RunManager.relics.clear()
	RunManager.realm_standing.clear()
	var free := EventData.EventChoice.new()
	var toll := EventData.EventChoice.new()
	toll.gold_change = -30
	var folk := EventData.EventChoice.new()
	folk.requires_favor = &"folk"
	var court := EventData.EventChoice.new()
	court.requires_favor = &"court"
	var salve := EventData.EventChoice.new()
	salve.requires_consumable = &"traveller_salve"
	var ink := EventData.EventChoice.new()
	ink.requires_relic = &"Crimson Ink"
	var all := EventData.EventChoice.new()
	all.gold_change = -30
	all.requires_favor = &"folk"
	all.requires_consumable = &"traveller_salve"
	all.requires_relic = &"Crimson Ink"
	RunManager.gold = 29
	_check("a choice with no gate is never missing anything",
		EventResolver.missing_for(free) == &"")
	_check("a cost the purse cannot meet is missing gold, and 30 of 30 is enough",
		EventResolver.missing_for(toll) == &"gold" and _gold_then(toll, 30) == &"")
	_check("a favor the run has not won is missing it, the people's and the court's each by its own name",
		EventResolver.missing_for(folk) == &"folk" and EventResolver.missing_for(court) == &"court")
	RunManager.realm_standing[realm] = RunManager.FAVOR_THRESHOLD
	var folk_open: bool = EventResolver.missing_for(folk) == &"" and EventResolver.missing_for(court) == &"court"
	RunManager.realm_standing[realm] = -RunManager.FAVOR_THRESHOLD
	var court_open: bool = EventResolver.missing_for(court) == &"" and EventResolver.missing_for(folk) == &"folk"
	RunManager.realm_standing[realm] = RunManager.FAVOR_THRESHOLD - 1
	var short_of_it: bool = EventResolver.missing_for(folk) == &"folk"
	_check("the people's favor opens the people's choice at the threshold and the court's the court's at the negative of it",
		folk_open and court_open and short_of_it)
	RunManager.realm_standing.clear()
	_check("an item not in the pack is missing the consumable, and open once it is held",
		EventResolver.missing_for(salve) == &"consumable"
		and _held_then(salve, ConsumablePool.get_consumable(&"traveller_salve")) == &"")
	_check("a relic not carried is missing the relic, and open once it is carried",
		EventResolver.missing_for(ink) == &"relic"
		and _carried_then(ink, RelicPool.get_relic_by_name("Crimson Ink")) == &"")
	RunManager.consumables.clear()
	RunManager.relics.clear()
	RunManager.gold = 0
	var chain: Array[StringName] = [EventResolver.missing_for(all)]
	RunManager.gold = 30
	chain.append(EventResolver.missing_for(all))
	RunManager.realm_standing[realm] = RunManager.FAVOR_THRESHOLD
	chain.append(EventResolver.missing_for(all))
	RunManager.consumables.append(ConsumablePool.get_consumable(&"traveller_salve"))
	chain.append(EventResolver.missing_for(all))
	RunManager.relics.append(RelicPool.get_relic_by_name("Crimson Ink"))
	chain.append(EventResolver.missing_for(all))
	_check("a choice behind four gates names the first shut one in the page's order, then the next as each is met",
		chain == [&"gold", &"folk", &"consumable", &"relic", &""])
	RunManager.gold = kept_gold
	RunManager.realm_standing = kept_standing
	RunManager.consumables.assign(kept_pack)
	RunManager.relics.assign(kept_relics)


func _gold_then(choice: EventData.EventChoice, gold: int) -> StringName:
	RunManager.gold = gold
	return EventResolver.missing_for(choice)


func _held_then(choice: EventData.EventChoice, item: ConsumableData) -> StringName:
	RunManager.consumables.append(item)
	var answer := EventResolver.missing_for(choice)
	RunManager.consumables.clear()
	return answer


func _carried_then(choice: EventData.EventChoice, relic: RelicData) -> StringName:
	RunManager.relics.append(relic)
	var answer := EventResolver.missing_for(choice)
	RunManager.relics.clear()
	return answer


## The label reads energy over the turn's own refill: Conviction at a pole is a standing gain that
## widens the refill, off a pole it is the plain three, and a one-off gain (an Energy card) raises
## the energy and leaves the refill where it was.
func _test_energy_refill() -> void:
	var kept_character = RunManager.current_character
	var kept_passion = RunManager.passion
	RunManager.current_character = CharacterPool.build_emo_hybrid()
	RunManager.passion = PassionState.new()
	var eng := _consumable_engine()
	eng.player_stats.powers[Powers.CONVICTION] = 1
	RunManager.passion.current_value = 0
	eng.start_player_turn()
	_check("with Conviction off a pole the refill is 3 and the turn starts at 3",
		eng.energy_refill == 3 and eng.energy == 3)
	RunManager.passion.current_value = 60
	eng.start_player_turn()
	_check("with Conviction at a pole the refill is 4 and the turn starts at 4",
		eng.energy_refill == 4 and eng.energy == 4)
	var spark := CardData.new()
	spark.card_name = "Spark"
	spark.energy_cost = 0
	spark.card_type = CardData.CardType.SKILL
	spark.target_type = CardData.TargetType.SELF
	var gain := EnergyEffect.new()
	gain.value = 2
	spark.effects.append(gain)
	eng.piles.hand.append(spark)
	eng.play_card(spark, eng.player_stats)
	_check("an Energy card raises the energy to 6 and leaves the refill at 4",
		eng.energy == 6 and eng.energy_refill == 4)
	eng.free()
	RunManager.current_character = kept_character
	RunManager.passion = kept_passion


## The notes a full hand gives, one per effect and word for word: a stopped draw, a card sent to the
## discard, and a companion's card that waits.
func _test_hand_limit_notes() -> void:
	var limit: int = PileManager.HAND_LIMIT
	var word: String = CombatEngine.hand_limit_word(limit)
	var base := "You can hold only %s cards" % word
	var fill := func(n: int, tag: String) -> Array[CardData]:
		var cards: Array[CardData] = []
		for i in n:
			cards.append(_neutral_attack("%s%d" % [tag, i], 1, 1))
		return cards
	var notes: Array = []
	var grab := func(text: String) -> void:
		notes.append(text)
	Events.combat_note.connect(grab)
	RunManager.set_pet(&"")
	var eng := _consumable_engine()
	notes.clear()

	_check("the limit is spelled out as a word, with digits past twelve",
		CombatEngine.hand_limit_word(5) == "five" and CombatEngine.hand_limit_word(7) == "seven"
		and CombatEngine.hand_limit_word(12) == "twelve" and CombatEngine.hand_limit_word(13) == "13")
	eng.piles.hand.clear()
	eng.piles.draw_pile.assign(fill.call(8, "D"))
	eng.draw_cards(3)
	_check("a draw that lands in the hand gives no note", notes.is_empty())
	eng.piles.hand.assign(fill.call(limit - 1, "H"))
	eng.draw_cards(3)
	_check("a draw that stops at the limit gives one note: " + base + ".",
		notes == [base + "."])

	var echo := _neutral_attack("Echo", 0, 1)
	var echo_draw := DrawEffect.new()
	echo_draw.value = 3
	echo.effects.append(echo_draw)
	eng.piles.hand.assign(fill.call(limit - 1, "E"))
	eng.piles.hand.append(echo)
	eng.piles.draw_pile.assign(fill.call(8, "D"))
	notes.clear()
	eng._unfading_pending = true
	eng.play_card(echo, eng.enemies[0].stats)
	_check("an echo sent to the discard gives the note naming the card",
		notes.has(base + ", so Echo goes to your discard pile."))

	eng.piles.hand.assign(fill.call(limit, "H"))
	var spent: Array[CardData] = fill.call(3, "S")
	eng.piles.exhaust_pile.assign(spent)
	notes.clear()
	eng.recall_from_exhaust(2)
	_check("a recall of two cards from the exhaust pile into a full hand gives one note",
		notes.size() == 1 and notes[0].begins_with(base + ", so ") and notes[0].ends_with(" goes to your discard pile."))

	eng.piles.hand.assign(fill.call(limit, "H"))
	eng.piles.discard_pile.assign(fill.call(3, "X"))
	notes.clear()
	eng.recall_from_discard(2)
	_check("a recall from the discard pile that stops gives one note", notes == [base + "."])

	RunManager.set_pet(&"hound")
	RngManager.setup_run(9103)
	eng._pet_deck.clear()
	eng.piles.hand.clear()
	eng._pet_arrival()
	eng.piles.hand.assign(fill.call(limit, "H"))
	notes.clear()
	eng._pet_arrival()
	_check("a companion's card that waits gives one note naming the companion",
		notes == [base + ", so %s keeps its card for later." % RunManager.get_pet().display_name])

	eng.piles.hand.assign(fill.call(limit - 5, "R"))
	eng.piles.draw_pile.assign(fill.call(12, "D"))
	notes.clear()
	eng.start_player_turn()
	var arrival := "%s brings you" % RunManager.get_pet().display_name
	var stopped := 0
	for line in notes:
		if line == base + ".":
			stopped += 1
	_check("a turn that gives the Trick the last place says once that the draw stopped",
		stopped == 1 and notes.size() == 2 and notes.any(func(t): return t.begins_with(arrival)))
	RunManager.set_pet(&"")
	Events.combat_note.disconnect(grab)
	eng.free()
