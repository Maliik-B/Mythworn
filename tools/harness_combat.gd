class_name HarnessCombat
extends RefCounted
## Shared "decent player" combat policy for the balance harnesses. Drives the REAL
## CombatEngine (instant mode), so combat_harness (single fights) and run_harness (whole
## runs) share ONE policy that can't diverge.
##
## The player plans each turn as a whole and counts everything in one currency: the HP it
## expects to lose over the rest of the fight. A candidate plan is played out on a copy of
## the fight exactly as the engine would resolve it, the enemy turn after it included, and
## what is left of the fight beyond that is priced by a race estimate (_future_loss). The
## cheapest plan wins; its first card is played and the rest is followed while the hand
## still matches it. A committing player below its Passion target first makes all the progress
## toward it the turn allows.
##
## Instance-based (not static) so it can carry what it has seen this combat. Make one and
## reuse it across trials; it notices a new combat by the engine it is handed.

const PLAN_NODE_BUDGET := 800  # plans weighed per decision before the search stops
const DEATH_COST := 100000.0   # a plan the player does not survive ranks below every one it does
## Between two plans that cost the same HP, the one leaving less enemy HP standing: a hundredth
## of an HP per point. It only breaks ties, such as an enemy whose attacks have been weakened to 0,
## where HP alone would leave the player no reason to finish the fight.
const PROGRESS_EPS := 0.01

## Memory ceiling for the batch harnesses. They run every trial inside one synchronous _ready,
## so --quit-after (which counts frames) and the failsafe timer cannot stop them, and anything
## a trial leaves behind piles up until the run ends. A healthy combat_harness run holds about
## 2,000 objects and 26 MB of static memory from its first trial to its last; run_harness sits
## close to that. The bounds are about five times that: never reached by a healthy run, and
## crossed within the first couple of hundred trials by the audio leak that once took a full run
## to 6.9 GB.
const CEILING_OBJECTS := 10000
const CEILING_STATIC_MB := 128

var peak_objects := 0
var peak_static_mb := 0.0


## Verification mode (combat_harness --verify): before each card the copy predicts the state after
## it, and before each enemy turn both sides as they stand when the player's next turn opens; both are
## compared with what the engine then did. A mismatch is a place the model does not know the engine, counted by card and field.
var verify_on := false
var verify_cards := 0
var verify_enemy_turns := 0
var verify_mismatches: Dictionary = {}  # "card: field" -> [count, example]
## Where the fight now playing comes from, when a tool knows (a sampled run's player, pledge, seed
## and room); a mismatch's first example carries it, so the smallest fight that shows it can be rebuilt.
var verify_where := ""
## What the checked fights held and played, by kind: "card:", "relic:", "title:", "item:", "pet:" and
## "enemy:" for what a fight began with, "played:" for a card or a companion's card whose play was
## compared. An upgraded card counts as the card it is an upgrade of. Kept so a net can say what it
## never met.
var verify_seen: Dictionary = {}
var verify_fights := 0  # fights begun while verifying
## Predictions not made, by the rule that skipped them: rule -> how many.
var verify_skipped: Dictionary = {}


func _verify_skip(rule: String) -> void:
	verify_skipped[rule] = verify_skipped.get(rule, 0) + 1


func _verify_note(label: String, field: String, predicted, real) -> void:
	var key := "%s: %s" % [label, field]
	if not verify_mismatches.has(key):
		verify_mismatches[key] = [0, "predicted %s, engine %s%s" % [str(predicted), str(real),
			"   (%s)" % verify_where if verify_where != "" else ""]]
	verify_mismatches[key][0] += 1


## What a fight began with, noted into verify_seen when the fight's first turn is played.
func _verify_note_fight(eng: CombatEngine) -> void:
	verify_fights += 1
	for pile in [eng.piles.hand, eng.piles.draw_pile, eng.piles.discard_pile]:
		for c in pile:
			verify_seen["card:" + c.card_name.trim_suffix("+")] = true
	for en in eng.enemies:
		verify_seen["enemy:" + en.enemy_data.enemy_name] = true
	for r in RunManager.relics:
		verify_seen["relic:" + r.relic_name] = true
	for t in RunManager.active_title_slots:
		if t != &"":
			verify_seen["title:" + String(t)] = true
	for item in RunManager.consumables:
		verify_seen["item:" + String(item.id)] = true
	if RunManager.pet_id != &"":
		verify_seen["pet:" + String(RunManager.pet_id)] = true


func _verify_line(label: String, pred: Dictionary, real: Dictionary, real_energy: int) -> void:
	verify_cards += 1
	verify_seen["played:" + label.trim_suffix("+")] = true
	for k in ["php", "pblock", "pstr", "pweak", "pvuln", "pdex", "passion", "oil", "blooded",
			"momentum", "ward", "girdle", "clutch", "echo"]:
		if pred[k] != real[k]:
			_verify_note(label, k, pred[k], real[k])
	if pred["energy"] != real_energy:
		_verify_note(label, "energy", pred["energy"], real_energy)
	if pred["powers"] != real["powers"]:
		_verify_note(label, "powers", pred["powers"], real["powers"])
	if pred["flags"] != real["flags"]:
		_verify_note(label, "flags", pred["flags"], real["flags"])
	for i in pred["foes"].size():
		var p: Dictionary = pred["foes"][i]
		var r: Dictionary = real["foes"][i]
		for k in ["hp", "block", "dead", "vuln", "weak", "intangible", "enraged", "strength",
				"poison", "chilled", "stun", "dex", "phase"]:
			if p[k] != r[k]:
				_verify_note(label, "enemy " + k, p[k], r[k])


## What the copy expects when the player's next turn opens, taken before end_player_turn: the enemy
## turn, then the turn's start in the engine's own order (energy, Momentum and Block reset, Poison, the
## relics of the turn's start, the Thurible's swing, a title's Block, the powers).
##
## This prediction is made by a path the search never takes: an enemy's pull on Passion, a strip of
## Block, Zealotry's growth and the next turn's start are predicted only when ctx["foretell"] is set,
## and no plan is priced with any of them. Pricing the Thurible, Wellspring, Leaden Vow or Detachment's
## drift, or an enemy's pull, would move every number the harness has reported.
func verify_enemy_turn_before(eng: CombatEngine, commit: bool, commit_target: int) -> Dictionary:
	var line := _line_copy(eng)
	var ctx := _context(eng, commit, commit_target)
	ctx["foretell"] = true
	# The share of the first Block a strip cannot take: all of it with The Oath-Ring, else a title's.
	ctx["first_share"] = 100 if RunManager.has_relic("The Oath-Ring") \
		else RunManager.get_title_passive_total(TitleData.EffectType.FIRST_BLOCK_KEPT)
	_sim_enemy_turn(eng, ctx, line)
	_sim_next_turn_opening(ctx, line)
	return line


## The keeper's fields compared after an enemy turn, as [field in a line, name in a mismatch]: every
## one the engine's next turn start can move, and what a fight carries.
const KEEPER_FIELDS := [["php", "player HP"], ["pblock", "player Block"], ["passion", "Passion"],
	["energy", "energy"], ["pstr", "player Strength"], ["pweak", "player Weak"],
	["pvuln", "player Vulnerable"], ["pint", "player Intangible"], ["pdex", "player Poise"],
	["ppoison", "player Poison"], ["momentum", "Momentum"], ["oil", "Blade Oil"],
	["blooded", "Blooded Edge"], ["ward", "Favour"], ["girdle", "Girdle"], ["clutch", "clutch mend"],
	["echo", "echo"], ["powers", "powers"], ["flags", "flags"]]

## The enemy fields compared after an enemy turn: all that the per-card comparison reads, and Zealotry.
const FOE_FIELDS := ["hp", "block", "dead", "vuln", "weak", "intangible", "enraged", "strength",
	"poison", "chilled", "stun", "dex", "phase", "zeal"]


## Compares that prediction with the engine after end_player_turn, which has begun the next player
## turn. An enemy with an unseen move (a bar just broke) is skipped by the copy's own flag: its move is
## an average, not a prediction.
func verify_enemy_turn_after(eng: CombatEngine, pred: Dictionary) -> void:
	for f in pred["foes"]:
		if f["unknown_intent"]:
			_verify_skip("an enemy with an unseen move (a lifebar just broke)")
			return
	# A turn that ended the fight has no next turn to compare, but it has an outcome: the copy must
	# have the player down in a loss, and up with every enemy down in a win.
	if eng.phase == CombatEngine.Phase.BATTLE_WON or eng.phase == CombatEngine.Phase.BATTLE_LOST:
		verify_enemy_turns += 1
		var foretold := "lost" if pred["php"] <= 0 else ("won" if _all_down(pred) else "still fighting")
		var ended := "lost" if eng.phase == CombatEngine.Phase.BATTLE_LOST else "won"
		if foretold != ended:
			_verify_note("enemy turn", "the fight's end", foretold, ended)
		return
	verify_enemy_turns += 1
	var real := _line_copy(eng)
	for pair in KEEPER_FIELDS:
		if pred[pair[0]] != real[pair[0]]:
			_verify_note("enemy turn", pair[1], pred[pair[0]], real[pair[0]])
	for i in pred["foes"].size():
		var p: Dictionary = pred["foes"][i]
		var r: Dictionary = real["foes"][i]
		for k in FOE_FIELDS:
			if p[k] != r[k]:
				_verify_note("enemy turn", "enemy " + k, p[k], r[k])


## The day's seed: the UTC date as YYYYMMDD. The same number for everyone running that day. The batch harnesses multiply it by 1000 to give every trial its own seed.
static func daily_seed() -> int:
	var d := Time.get_date_dict_from_system(true)
	return int(d["year"]) * 10000 + int(d["month"]) * 100 + int(d["day"])

# What the player has dealt this combat, for the race estimate's damage rate.
var _combat_id := 0
var _dealt := 0.0
var _turns_seen := 0

# Each enemy's moveset digested once per combat (see _moves_of); reset with the combat so the
# freshly built enemies of every trial are not kept.
var _move_info := {}

# This turn's plan, followed card by card while the hand still matches it.
var _plan_combat := 0
var _plan_turn_no := -1
var _plan_hand: Array = []
var _plan_rest: Array = []


## Samples the process against the memory ceiling and keeps the peak for memory_summary().
## Returns false, after a push_error naming where it happened, once either bound is passed;
## the caller stops its trials and quits non-zero.
func within_memory_ceiling(where: String) -> bool:
	var objects := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var static_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	peak_objects = maxi(peak_objects, objects)
	peak_static_mb = maxf(peak_static_mb, static_mb)
	if objects <= CEILING_OBJECTS and static_mb <= CEILING_STATIC_MB:
		return true
	push_error("memory ceiling passed at %s: %d objects (ceiling %d), %.1f MB static (ceiling %d MB). Something a trial creates is being kept; aborting instead of letting it grow." % [
		where, objects, CEILING_OBJECTS, static_mb, CEILING_STATIC_MB])
	return false


func memory_summary() -> String:
	return "memory: peak %d objects, %.1f MB static (ceiling %d objects, %d MB)" % [
		peak_objects, peak_static_mb, CEILING_OBJECTS, CEILING_STATIC_MB]


## Play one full player turn: keep choosing and playing cards until the plan is spent or
## nothing is worth playing. commit_target is the Passion (>=) a "committing" player tries to
## reach and hold, making progress toward it each turn. Also records the damage this turn
## dealt, which feeds the race estimate's idea of how fast this player kills.
func play_turn(eng: CombatEngine, commit: bool, commit_target: int) -> void:
	if eng.get_instance_id() != _combat_id:
		_combat_id = eng.get_instance_id()
		_dealt = 0.0
		_turns_seen = 0
		_move_info = {}
		if verify_on:
			_verify_note_fight(eng)
	use_consumables(eng, commit, commit_target)
	var before := _pool_total(_line_copy(eng))
	var guard := 0
	while eng.phase == CombatEngine.Phase.PLAYER_TURN and guard < 30:
		guard += 1
		var play := choose_play(eng, commit, commit_target)
		if play.is_empty():
			break
		var predicted := {}
		if verify_on:
			predicted = _line_copy(eng)
			_sim_card(eng, _context(eng, commit, commit_target), play[0], predicted)
		var card_name: String = play[0].card_name
		if not eng.play_card(play[0], play[1]):
			break
		if verify_on:
			_verify_line(card_name, predicted, _line_copy(eng), eng.energy)
	_dealt += maxf(0.0, before - _pool_total(_line_copy(eng)))
	_turns_seen += 1
	# The plan belongs to this turn; holding its cards past it would keep them alive.
	_plan_hand = []
	_plan_rest = []


## What a decent player does with the pack at the top of a turn, one rule per kind of item. Items
## are used at the moment they are worth the most, not at the first chance:
##   a restorative when it is mostly not wasted and the fight is turning, or when death is near;
##   Blade Oil and Unspent Courage on the opening turns of a fight worth spending them on;
##   a Blessing toward the pole the player is committing to, never against it;
##   a Favour ahead of the largest single blow the enemies have telegraphed.
## Items with no combat use (a map-only meal, a standing swing) are left to the run harness.
func use_consumables(eng: CombatEngine, commit: bool, commit_target: int) -> void:
	if RunManager.consumables.is_empty():
		return
	var ps := eng.player_stats
	var hp_frac := float(ps.current_hp) / maxf(1.0, ps.max_hp)
	var missing := ps.max_hp - ps.current_hp
	var foe_hp := 0
	for en in _living(eng):
		foe_hp += en.stats.current_hp
	for item in RunManager.consumables.duplicate():
		if not eng.can_use_consumable(item):
			continue
		var use := false
		match item.effect:
			ConsumableData.Effect.HEAL:
				use = (hp_frac <= 0.45 and missing >= int(0.75 * item.value)) or hp_frac <= 0.25
			ConsumableData.Effect.HEAL_DRIFT_HOLLOW:
				# The drift toward Hollow is a cost to a player committing to Blazing.
				var against_pole := commit and commit_target > 0
				use = (hp_frac <= 0.45 and missing >= int(0.75 * item.value) and not against_pole) \
					or hp_frac <= 0.25
			ConsumableData.Effect.NEXT_ATTACK_BONUS:
				use = eng.turn_number <= 2 and foe_hp >= 30
			ConsumableData.Effect.STRENGTH_THIS_FIGHT:
				use = eng.turn_number <= 2 and foe_hp >= 45
			ConsumableData.Effect.PASSION_TOWARD_POLE:
				if commit and RunManager.passion != null:
					var dir := 1 if RunManager.passion.current_value >= RunManager.passion_center() else -1
					use = signi(commit_target) == dir and eng.turn_number <= 3 \
						and (RunManager.passion.current_value - commit_target) * dir < 0
			ConsumableData.Effect.WARD_NEXT_BLOW:
				use = _biggest_telegraphed_blow(eng) >= 14
		if use:
			eng.use_consumable(item)


## The largest single hit any living enemy has telegraphed for the coming turn, at its Strength.
func _biggest_telegraphed_blow(eng: CombatEngine) -> int:
	var biggest := 0
	for en in _living(eng):
		if en.current_intent == null or en.stats.has_status(StatusEffects.STUN):
			continue
		for e in en.current_intent.effects:
			if e is DamageEffect and not e.apply_to_source:
				biggest = maxi(biggest, e.value + en.stats.get_status_stacks(StatusEffects.STRENGTH))
	return biggest


## The next card to play, or null to end the turn.
func choose_card(eng: CombatEngine, commit: bool, commit_target: int) -> CardData:
	var play := choose_play(eng, commit, commit_target)
	return play[0] if not play.is_empty() else null


## The next card and its target as [card, target stats], or [] to end the turn. An attack
## whose Enraged lash alone would finish the player is never played.
func choose_play(eng: CombatEngine, commit: bool, commit_target: int) -> Array:
	if _living(eng).is_empty():
		return []
	var ctx := _context(eng, commit, commit_target)
	var enraged := false
	for en in eng.enemies:
		if not en.stats.is_dead() and en.stats.has_status(StatusEffects.ENRAGED):
			enraged = true
	var playable: Array = []
	for c in eng.piles.hand:
		if c.unplayable or c.energy_cost > eng.energy:
			continue
		if enraged and c.card_type == CardData.CardType.ATTACK:
			var line := _line_copy(eng)
			_sim_card(eng, ctx, c, line)
			if line["php"] <= 0:
				continue
		playable.append(c)
	if playable.is_empty():
		return []
	var card := _follow_plan(eng, playable)
	if card == null:
		var plan := _plan_turn(eng, ctx, playable)
		_plan_combat = eng.get_instance_id()
		_plan_turn_no = eng.turn_number
		_plan_hand = eng.piles.hand.duplicate()
		if plan.is_empty():
			_plan_rest = []
			return []
		card = plan[0]
		_plan_rest = plan.slice(1)
	return [card, _target_for(eng, card)]


## The plan's next card, if this turn's plan still fits the hand: a card the plan never saw (a
## draw, an injected copy) or a planned card that can no longer be played means re-planning.
func _follow_plan(eng: CombatEngine, playable: Array) -> CardData:
	if _plan_combat != eng.get_instance_id() or _plan_turn_no != eng.turn_number \
			or _plan_rest.is_empty():
		return null
	for c in eng.piles.hand:
		if not _plan_hand.has(c):
			return null
	var next: CardData = _plan_rest[0]
	if not playable.has(next):
		return null
	_plan_rest = _plan_rest.slice(1)
	return next


## Where a card is aimed: a single-target attack at the focus enemy (_focus_index), anything
## else at the player, which play_card ignores for self and area cards.
func _target_for(eng: CombatEngine, card: CardData) -> CombatantStats:
	if card.target_type == CardData.TargetType.SINGLE_ENEMY:
		var i := _focus_index(_line_copy(eng))
		if i >= 0:
			return eng.enemies[i].stats
	return eng.player_stats


# ============================================================
# PLANNING
# ============================================================

## The cheapest plan for this turn, as cards in the order to play them: every affordable set of
## the playable cards, each played in a sensible fixed order (_canonical_order) and then, when a
## kill is in reach and order decides what is wasted, with the attacks smallest first as well.
## A committing player below its target first makes all the Passion progress toward its pole the
## turn allows (up to the target), as the archetype always has, and only then the cheapest such
## plan; it gives that up only when every such plan loses the fight this turn and another does
## not, and a plan that wins the fight outright needs no progress.
func _plan_turn(eng: CombatEngine, ctx: Dictionary, playable: Array) -> Array:
	var start := _line_copy(eng)
	var best := {"nodes": 0, "any": [], "any_cost": INF, "any_won": false,
		"pole": [], "pole_cost": INF, "pole_progress": -1}
	_plan_search(eng, ctx, _canonical_order(eng, playable, false), 0, _copy_line(start), [], best)
	var total_attack := 0.0
	for c in playable:
		total_attack += _neutral_damage(eng, c)[0]
	for f in start["foes"]:
		var reach: float = total_attack * (1.5 if f["vuln"] > 0 else 1.0)
		if not f["dead"] and reach >= f["hp"] + f["block"]:
			_plan_search(eng, ctx, _canonical_order(eng, playable, true), 0, _copy_line(start), [],
				best)
			break
	if ctx["pole_dir"] == 0 or best["any_won"] or best["pole_cost"] == INF:
		return best["any"]
	if best["pole_cost"] >= DEATH_COST and best["any_cost"] < DEATH_COST:
		return best["any"]
	return best["pole"]


## Every set of cards in canonical order, depth first, each prefix weighed as a plan that stops
## there. Two copies of the same card are interchangeable, so only the first is tried at a step.
## A node is weighed after its extensions, because weighing plays the enemy turn on the line.
func _plan_search(eng: CombatEngine, ctx: Dictionary, cards: Array, from: int, line: Dictionary,
		plan: Array, best: Dictionary) -> void:
	for i in range(from, cards.size()):
		if best["nodes"] >= PLAN_NODE_BUDGET:
			break
		var c: CardData = cards[i]
		if i > from and c.card_name == cards[i - 1].card_name:
			continue
		if not c.x_cost and c.energy_cost > line["energy"]:
			continue
		var next := _copy_line(line)
		var echoed := _sim_card(eng, ctx, c, next)
		if next["php"] <= 0:
			continue
		if echoed:
			# The Unfading's first card comes back to the hand: it is offered again, once.
			var again := cards.duplicate()
			again.insert(i + 1, c)
			_plan_search(eng, ctx, again, i + 1, next, plan + [c], best)
		else:
			_plan_search(eng, ctx, cards, i + 1, next, plan + [c], best)
	_weigh(eng, ctx, line, plan, best)


## Prices one plan, consuming its line: the HP lost by the end of the coming enemy turn, plus
## what the rest of the fight is expected to cost from there, plus PROGRESS_EPS for every point
## of enemy HP left standing. A plan that wins the fight costs only what it lost getting there;
## one the player does not survive costs DEATH_COST, less the further it got.
func _weigh(eng: CombatEngine, ctx: Dictionary, line: Dictionary, plan: Array,
		best: Dictionary) -> void:
	best["nodes"] += 1
	var cost: float
	var won := _all_down(line)
	if won:
		cost = ctx["start_hp"] - line["php"]
	else:
		_sim_enemy_turn(eng, ctx, line)
		if line["php"] <= 0:
			cost = DEATH_COST + _pool_total(line)
		else:
			cost = ctx["start_hp"] - line["php"] + _future_loss(eng, ctx, line) \
				+ PROGRESS_EPS * _pool_total(line)
	if cost < best["any_cost"]:
		best["any_cost"] = cost
		best["any"] = plan
		best["any_won"] = won
	if ctx["pole_dir"] != 0:
		var progress: int = clampi((line["passion"] - ctx["passion0"]) * ctx["pole_dir"], 0,
			absi(ctx["pole_target"] - ctx["passion0"]))
		if progress > best["pole_progress"] \
				or (progress == best["pole_progress"] and cost < best["pole_cost"]):
			best["pole_progress"] = progress
			best["pole_cost"] = cost
			best["pole"] = plan


## The order a set of cards is played in: energy, draw, powers, self-buffs and Passion first, so
## what they enable or raise is in place; then skills that debuff enemies; then attacks, those
## applying Vulnerable first and the rest biggest first (or smallest first, when asked, so a
## small card can finish an enemy and save a big one for the next); then block and healing; X-
## cost cards last, since they spend whatever energy is left. Ties keep identical cards adjacent.
func _canonical_order(eng: CombatEngine, cards: Array, small_first: bool) -> Array:
	var keyed: Array = []
	for i in cards.size():
		var c: CardData = cards[i]
		var dmg: int = _neutral_damage(eng, c)[0]
		var rank: int
		if c.x_cost:
			rank = 5
		elif c.card_type == CardData.CardType.ATTACK:
			rank = 2 if _applies_to_enemy(c, StatusEffects.VULNERABLE) else 3
		elif _debuffs_enemies(c):
			rank = 1
		elif _blocks_or_heals(c):
			rank = 4
		else:
			rank = 0
		var size := float(dmg) if small_first else -float(dmg)
		keyed.append([rank, size if rank == 3 else 0.0, c.card_name, i, c])
	keyed.sort_custom(func(a, b):
		if a[0] != b[0]: return a[0] < b[0]
		if a[1] != b[1]: return a[1] < b[1]
		if a[2] != b[2]: return a[2] < b[2]
		return a[3] < b[3])
	var out: Array = []
	for k in keyed:
		out.append(k[4])
	return out


# ============================================================
# THE FIGHT, COPIED: what a plan does this turn
# ============================================================

## A copy of everything a card or an enemy action reads or changes: each enemy's HP, block,
## statuses, lifebar, telegraphed and pre-rolled moves; the player's HP, block, statuses and
## powers; and the turn's energy, Passion, Momentum, Blooded Edge and cards drawn.
func _line_copy(eng: CombatEngine) -> Dictionary:
	var foes: Array = []
	for en in eng.enemies:
		var s := en.stats
		foes.append({
			"hp": s.current_hp, "max": s.max_hp, "block": s.block,
			"vuln": s.get_status_stacks(StatusEffects.VULNERABLE),
			"weak": s.get_status_stacks(StatusEffects.WEAK),
			"intangible": s.get_status_stacks(StatusEffects.INTANGIBLE),
			"enraged": s.get_status_stacks(StatusEffects.ENRAGED),
			"strength": s.get_status_stacks(StatusEffects.STRENGTH),
			"poison": s.get_status_stacks(StatusEffects.POISON),
			"chilled": s.get_status_stacks(StatusEffects.CHILLED),
			"stun": s.get_status_stacks(StatusEffects.STUN),
			"dex": s.get_status_stacks(StatusEffects.DEXTERITY),
			"zeal": s.get_status_stacks(StatusEffects.ZEALOTRY),
			"phase": en.phase_index, "data": en.enemy_data, "intent": en.current_intent,
			"next": en.next_intent, "dead": s.is_dead(), "unknown_intent": false,
		})
	var ps := eng.player_stats
	var powers := {}
	for p in ps.powers:
		powers[p.id] = ps.powers[p]
	var carried := eng.snapshot()
	return {
		"foes": foes, "php": ps.current_hp, "pmax": ps.max_hp, "pblock": ps.block,
		"pstr": ps.get_status_stacks(StatusEffects.STRENGTH),
		"pweak": ps.get_status_stacks(StatusEffects.WEAK),
		"pvuln": ps.get_status_stacks(StatusEffects.VULNERABLE),
		"pint": ps.get_status_stacks(StatusEffects.INTANGIBLE),
		"pdex": ps.get_status_stacks(StatusEffects.DEXTERITY),
		"ppoison": ps.get_status_stacks(StatusEffects.POISON),
		"powers": powers, "energy": eng.energy,
		"passion": RunManager.passion.current_value if RunManager.passion else 0,
		"momentum": carried["momentum"], "blooded": carried["blooded_edge"], "draws": 0,
		# What the engine carries beyond the first model, read through its snapshot: a Blade Oil
		# poured and waiting, a Favour armed, the Girdle's and the Compassionate's one-time saves
		# (the HP they leave you at, the mend; 0 once spent), the Unfading's echo not yet used, and
		# the combat flags a card raised for another to spend (the hawk's Wait On).
		"oil": carried["blade_oil"], "ward": carried["favour"],
		"girdle": carried["girdle"], "clutch": carried["clutch"],
		"echo": carried["unfading"], "flags": eng.combat_flags.duplicate(),
		# The first Block of the fight as it was gained, while it stands (a strip leaves a share of it).
		"first": eng.first_block_standing(),
	}


## A copy of a line deep enough that changing one cannot change the other: each enemy's and the
## powers' dictionaries are copied, the resources they point at (enemy data, moves) are shared.
func _copy_line(line: Dictionary) -> Dictionary:
	var c := line.duplicate()
	var foes: Array = []
	for f in line["foes"]:
		foes.append(f.duplicate())
	c["foes"] = foes
	c["powers"] = line["powers"].duplicate()
	c["flags"] = line["flags"].duplicate()
	return c


## Plays one card on the copied line the way play_card and the effects' apply() would, effect
## by effect: damage hit by hit through deal_damage's order (with lifebars, overkill, hits on a
## fallen enemy, Enraged lash, Momentum and Blooded Edge), block, statuses (and Water's control-
## heal), healing, Passion, energy, draws and powers. A single-target card strikes the focus
## enemy; an area card every enemy still standing when each of its effects resolves, except its
## Passion, which counts once for every enemy standing when the card was played. Returns true
## when the card goes back to the hand (the Unfading's echo on the first card of the combat), which
## the plan search then offers once more.
func _sim_card(eng: CombatEngine, ctx: Dictionary, card: CardData, line: Dictionary) -> bool:
	var echoed: bool = line["echo"]
	line["echo"] = false
	var x := 0
	if card.x_cost:
		x = line["energy"]
		line["energy"] = 0
	else:
		line["energy"] -= card.energy_cost
	var foes: Array = line["foes"]
	var single := -1
	if card.target_type == CardData.TargetType.SINGLE_ENEMY:
		single = _focus_index(line)
	var struck: Array = []  # an area card's foes standing when it is played
	if card.target_type == CardData.TargetType.ALL_ENEMIES:
		for i in foes.size():
			if not foes[i]["dead"]:
				struck.append(i)
	for e in card.get_active_effects():
		var targets: Array = []  # foe indices; -1 is the player
		match card.target_type:
			CardData.TargetType.SELF, CardData.TargetType.NONE:
				targets = [-1]
			CardData.TargetType.SINGLE_ENEMY:
				if single >= 0:
					targets = [single]
			CardData.TargetType.ALL_ENEMIES:
				for i in struck:
					if e is PassionEffect or not foes[i]["dead"]:
						targets.append(i)
		for t in targets:
			_sim_effect(eng, ctx, card, e, t, x, line)
	return echoed and not card.exhaust and not card.trick \
		and card.card_type != CardData.CardType.POWER


func _sim_effect(eng: CombatEngine, ctx: Dictionary, card: CardData, e, t: int,
		x: int, line: Dictionary) -> void:
	var foes: Array = line["foes"]
	if e is DamageEffect:
		if e.apply_to_source:
			# A cost the card's user pays (a player card that says "lose HP"): flat, past block.
			if t < 0:
				_player_loses(line, e.value)
			return
		if t < 0:
			return
		var hits: int = e.hits
		if e.x_scaled:
			hits = x
		var tier: int = RunManager.get_passion_tier_for_value(line["passion"])
		if hits > 1 and tier == PassionState.Tier.BLAZING:
			hits += line["powers"].get(&"overflow", 0)
		var f: Dictionary = foes[t]
		var zone := _zone_at(card.personality, tier)
		var bonus_on: bool = e.bonus_value != 0 and e.bonus_flag != &"" \
			and line["flags"].get(e.bonus_flag, false)
		for h in hits:
			_player_hit(ctx, e, zone, f, line, bonus_on)
		if bonus_on:
			line["flags"].erase(e.bonus_flag)  # spent once, after all the card's hits
		if e.energy_on_kill > 0 and f["dead"]:
			line["energy"] += e.energy_on_kill
	elif e is BlockEffect:
		line["pblock"] += e.value + line["pdex"]
	elif e is StatusApplyEffect:
		if e.apply_to_allies:
			for i in foes.size():
				if not foes[i]["dead"]:
					_apply_status(ctx, line, i, e.status_effect, e.value)
		elif e.apply_to_source:
			_apply_status(ctx, line, -1, e.status_effect, e.value)
		else:
			_apply_status(ctx, line, t, e.status_effect, e.value)
	elif e is HealEffect:
		if e.apply_to_source and line["php"] > 0:
			line["php"] = mini(line["pmax"], line["php"] + maxi(0, e.value))
	elif e is PassionEffect:
		_move_passion(ctx, line, int(e.value * ctx["volatility"]))
	elif e is EnergyEffect:
		line["energy"] = maxi(0, line["energy"] + e.value)
	elif e is DrawEffect:
		line["draws"] += e.value
	elif e is DiscardToHandEffect or e is ExhaustToHandEffect:
		line["draws"] += e.value  # a random card back from a pile: a card drawn, for the estimate
	elif e is CombatFlagEffect:
		if e.flag != &"":
			line["flags"][e.flag] = true
	elif e is StripBlockEffect:
		if t >= 0:
			foes[t]["block"] = 0
	elif e is PassionCenterEffect:
		var eff := clampf(e.strength * ctx["volatility"], 0.0, 1.0)
		_move_passion(ctx, line, int(round(line["passion"] * (1.0 - eff))) - line["passion"])
	elif e is GainPowerEffect:
		if e.power:
			line["powers"][e.power.id] = line["powers"].get(e.power.id, 0) + e.stacks


## One player hit on a copied enemy, in deal_damage's order. The zone is the card's at the tier
## when its damage effect resolves.
func _player_hit(ctx: Dictionary, e: DamageEffect, zone: float, f: Dictionary,
		line: Dictionary, bonus_on: bool = false) -> void:
	var amount: int = e.value
	if e.passion_bonus_divisor > 0:
		amount += absi(line["passion"] - ctx["center"]) / e.passion_bonus_divisor
	if bonus_on:
		amount += e.bonus_value
	amount += line["pstr"]
	if line["pweak"] > 0:
		amount = int(amount * 0.75)
	amount += ctx["sword"] + line["momentum"]
	if line["blooded"] > 0:
		amount += line["blooded"]
		line["blooded"] = 0
	if line["oil"] > 0:
		amount += line["oil"]
		line["oil"] = 0
	amount = int(amount * zone)
	if f["vuln"] > 0:
		amount = int(amount * 1.5)
	amount = maxi(0, amount)
	if amount > 0 and f["intangible"] > 0:
		amount = 1
	var direct := mini(9999 if e.ignores_block else e.pierce, amount)
	var absorbed: int = mini(f["block"], amount - direct)
	f["block"] -= absorbed
	var through: int = amount - absorbed
	f["hp"] = maxi(0, f["hp"] - through)
	if f["hp"] == 0 and not f["dead"]:
		_bar_down(ctx, line, f)
	line["momentum"] += ctx["momentum_per_hit"]
	if through > 0 and f["enraged"] > 0:
		_player_loses(line, f["enraged"])


## An enemy brought to 0: a boss with another lifebar starts it full, with no block, its
## statuses cleared, its entry Strength and Enraged, and lashes the player on entering; it
## rolls a new move the player has not seen. Anything else falls.
func _bar_down(ctx: Dictionary, line: Dictionary, f: Dictionary) -> void:
	var data: EnemyData = f["data"]
	if data.phase_hps.size() > f["phase"] + 1:
		f["phase"] += 1
		var p: int = f["phase"]
		f["hp"] = data.phase_hps[p]
		f["max"] = data.phase_hps[p]
		f["block"] = 0
		for k in ["vuln", "weak", "intangible", "enraged", "strength", "poison", "chilled",
				"stun", "dex", "zeal"]:
			f[k] = 0
		if data.phase_enter_self_strength.size() > p:
			f["strength"] = data.phase_enter_self_strength[p]
		if data.phase_enter_enraged.size() > p:
			f["enraged"] = data.phase_enter_enraged[p]
		if data.phase_enter_damage.size() > p:
			_player_loses(line, data.phase_enter_damage[p])
		f["intent"] = null
		f["next"] = null
		f["unknown_intent"] = true
	else:
		f["dead"] = true
		# The Merciful: a body down mends the player while the fight goes on.
		if ctx["mercy"] > 0 and line["php"] > 0:
			line["php"] = mini(line["pmax"], line["php"] + ctx["mercy"])


## HP the player loses to anything that is not an enemy's blow through Block (a lash, a phase
## entry, Poison, a cost they paid), then the two saves in the engine's order: the Compassionate's
## mend the first time they drop below half, then the Girdle's stand at 1 HP if that left them
## felled. Enemy blows reach here after the scabbard, the ward and Block have had their say.
func _player_loses(line: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	line["php"] = maxi(0, line["php"] - amount)
	if line["clutch"] > 0 and line["php"] < line["pmax"] / 2:
		line["php"] = mini(line["pmax"], line["php"] + line["clutch"])
		line["clutch"] = 0
	if line["php"] <= 0 and line["girdle"] > 0:
		line["php"] = line["girdle"]
		line["girdle"] = 0


## A status landing on a copied combatant (index -1 is the player), stacked as the engine
## stacks it, with Water's control-heal when Weak or Frozen lands on an enemy.
func _apply_status(ctx: Dictionary, line: Dictionary, t: int, status: StatusEffectData,
		stacks: int) -> void:
	var key := _status_key(status)
	if key == "":
		return
	if t < 0:
		var pkey: String = {"vuln": "pvuln", "weak": "pweak", "intangible": "pint",
			"strength": "pstr", "dex": "pdex", "poison": "ppoison"}.get(key, "")
		if pkey != "":
			line[pkey] += stacks
		return
	var f: Dictionary = line["foes"][t]
	if key == "stun":
		f["stun"] = maxi(f["stun"], stacks)
	else:
		f[key] += stacks
	if (key == "weak" or key == "stun") and line["php"] > 0 and ctx["control_heal"] > 0:
		line["php"] = mini(line["pmax"], line["php"] + ctx["control_heal"])


func _status_key(status: StatusEffectData) -> String:
	if status == StatusEffects.VULNERABLE: return "vuln"
	if status == StatusEffects.WEAK: return "weak"
	if status == StatusEffects.INTANGIBLE: return "intangible"
	if status == StatusEffects.ENRAGED: return "enraged"
	if status == StatusEffects.STRENGTH: return "strength"
	if status == StatusEffects.POISON: return "poison"
	if status == StatusEffects.CHILLED: return "chilled"
	if status == StatusEffects.STUN: return "stun"
	if status == StatusEffects.DEXTERITY: return "dex"
	return ""


## Passion moves on the copy as it would on the meter, clamped; crossing into a new tier draws
## Whiplash's cards.
func _move_passion(ctx: Dictionary, line: Dictionary, amount: int) -> void:
	var before: int = line["passion"]
	line["passion"] = clampi(before + amount, ctx["pmin"], ctx["pmax_passion"])
	if RunManager.get_passion_tier_for_value(before) \
			!= RunManager.get_passion_tier_for_value(line["passion"]):
		line["draws"] += line["powers"].get(&"whiplash", 0) * Powers.WHIPLASH_DRAW


## The enemy turn after the plan, on the copy, as the engine runs it: the player's statuses tick
## first, every enemy's block resets, then enemy by enemy: Poison ticks (and can fell it before it
## acts), a Frozen enemy forfeits its action, otherwise its move resolves (an unseen move, after
## a lifebar broke, at the moveset's average), then Chilled bites or freezes and its statuses tick.
## Last, any Poison on the player ticks, as it does when the next player turn starts.
func _sim_enemy_turn(_eng: CombatEngine, ctx: Dictionary, line: Dictionary) -> void:
	for k in ["pvuln", "pweak", "pint", "pdex"]:
		line[k] = maxi(0, line[k] - 1)
	var foes: Array = line["foes"]
	for f in foes:
		if not f["dead"]:
			f["block"] = 0
	for f in foes:
		if f["dead"] or line["php"] <= 0:
			continue
		if f["poison"] > 0:
			var tick: int = 1 if f["intangible"] > 0 else f["poison"]
			f["hp"] = maxi(0, f["hp"] - tick)
			f["poison"] -= 1
			if f["hp"] == 0:
				_bar_down(ctx, line, f)
				if f["dead"]:
					continue
		if f["stun"] > 0:
			f["stun"] -= 1
		elif f["unknown_intent"] or f["intent"] == null:
			_enemy_strikes(ctx, line, f, _moves_of(f, f["phase"], 0, _hp_frac(f))["damage"], 0)
		else:
			for e in f["intent"].effects:
				_enemy_effect(ctx, line, f, e)
				if line["php"] <= 0:
					return
		if f["chilled"] > 0:
			var chip: int = 1 if f["intangible"] > 0 else CombatEngine.CHILL_CHIP
			f["hp"] = maxi(0, f["hp"] - chip)
			if f["hp"] == 0:
				_bar_down(ctx, line, f)
			# A chip that fells the enemy ends Chilled's turn, but its statuses still tick below.
			if f["dead"]:
				pass
			elif f["chilled"] >= CombatEngine.CHILL_FREEZE_THRESHOLD:
				f["stun"] = maxi(f["stun"], 1)
				f["chilled"] = 0
				if line["php"] > 0 and ctx["control_heal"] > 0:
					line["php"] = mini(line["pmax"], line["php"] + ctx["control_heal"])
			elif f["chilled"] > 0:
				f["chilled"] -= 1
		for k in ["vuln", "weak", "intangible", "dex"]:
			f[k] = maxi(0, f[k] - 1)
	if line["php"] > 0 and line["ppoison"] > 0:
		var tick: int = 1 if line["pint"] > 0 else line["ppoison"]
		_player_loses(line, tick)
		line["ppoison"] -= 1


## The player's next turn as it opens, on the copy, in the engine's own order (start_player_turn): energy
## to its base, Momentum to nothing, Block to nothing (the first Block falls with it), Poison's tick
## (already taken with the enemy turn), each relic of the turn's start with both its slots, the
## Thurible's swing, a title's Block, then the powers. The powers read the tier as it stands when they
## begin, so Detachment's drift does not change what Conviction and Grounded see. A draw is not
## predicted. Nothing opens after a turn that ended the fight.
func _sim_next_turn_opening(ctx: Dictionary, line: Dictionary) -> void:
	if line["php"] <= 0 or _all_down(line):
		return
	line["energy"] = CombatEngine.MAX_ENERGY
	line["momentum"] = 0
	line["pblock"] = 0
	for r in RunManager.relics:
		if r.trigger != RelicData.RelicTrigger.ON_TURN_START:
			continue
		for slot in [[r.effect, r.value], [r.effect2, r.value2]]:
			_sim_relic_slot(ctx, line, slot[0], slot[1])
	var thurible := RunManager.get_relic("The Thurible")
	if thurible != null and thurible.value > 0:
		var dir := 1 if RunManager.thurible_mode == RunManager.ThuribleMode.BLAZING else -1
		_move_passion(ctx, line, int(dir * thurible.value * ctx["volatility"]))
	var title_block := RunManager.get_title_passive_total(TitleData.EffectType.BLOCK_ON_TURN_START)
	if title_block > 0:
		line["pblock"] += title_block + line["pdex"]
	var tier: int = RunManager.get_passion_tier_for_value(line["passion"])
	var extreme := tier == PassionState.Tier.BLAZING or tier == PassionState.Tier.HOLLOW
	for id in line["powers"]:
		var stacks: int = line["powers"][id]
		if stacks <= 0:
			continue
		if id == Powers.DETACHMENT.id:
			var cur: int = line["passion"]
			var drift := mini(int(Powers.DETACHMENT_DRIFT * ctx["volatility"]), absi(cur))
			_move_passion(ctx, line, -signi(cur) * drift)
			line["pstr"] += Powers.DETACHMENT_STRENGTH * stacks
		elif id == Powers.CONVICTION.id:
			if extreme:
				line["energy"] += Powers.CONVICTION_ENERGY * stacks
		elif id == Powers.GROUNDED.id:
			if tier == PassionState.Tier.HOLLOW:
				line["pblock"] += Powers.GROUNDED_BLOCK * stacks + line["pdex"]


## One slot of a relic that fires at the turn's start, on the copy.
func _sim_relic_slot(ctx: Dictionary, line: Dictionary, effect: RelicData.RelicEffect, value: int) -> void:
	match effect:
		RelicData.RelicEffect.GAIN_BLOCK:
			line["pblock"] += value + line["pdex"]
		RelicData.RelicEffect.GAIN_STRENGTH:
			line["pstr"] += value
		RelicData.RelicEffect.GAIN_DEXTERITY:
			line["pdex"] += value
		RelicData.RelicEffect.APPLY_VULNERABLE_ALL, RelicData.RelicEffect.APPLY_WEAK_ALL:
			var status: StatusEffectData = StatusEffects.VULNERABLE \
				if effect == RelicData.RelicEffect.APPLY_VULNERABLE_ALL else StatusEffects.WEAK
			for i in line["foes"].size():
				if not line["foes"][i]["dead"]:
					_apply_status(ctx, line, i, status, value)
		RelicData.RelicEffect.GAIN_PASSION:
			_move_passion(ctx, line, int(value * ctx["volatility"]))
		RelicData.RelicEffect.HEAL:
			line["php"] = mini(line["pmax"], line["php"] + value)


func _enemy_effect(ctx: Dictionary, line: Dictionary, f: Dictionary, e) -> void:
	if e is DamageEffect:
		# A blow that costs its user (the Beast at the Stone's Breaking Blow): a flat loss off
		# its own HP, as CombatEngine.self_damage resolves it, breaking a bar the same way.
		if e.apply_to_source:
			f["hp"] = maxi(0, f["hp"] - e.value)
			if f["hp"] == 0 and not f["dead"]:
				_bar_down(ctx, line, f)
			return
		var base: int = e.value
		for h in e.hits:
			_enemy_strikes(ctx, line, f, base, e.pierce)
			if line["php"] <= 0:
				return
	elif e is BlockEffect:
		f["block"] += e.value + f["dex"]
	elif e is StatusApplyEffect:
		var foes: Array = line["foes"]
		if e.apply_to_allies:
			for i in foes.size():
				if not foes[i]["dead"]:
					_apply_status(ctx, line, i, e.status_effect, e.value)
		elif e.apply_to_source:
			var key := _status_key(e.status_effect)
			if key == "stun":
				f["stun"] = maxi(f["stun"], e.value)
			elif key != "":
				f[key] += e.value
			elif ctx.get("foretell", false) and e.status_effect == StatusEffects.ZEALOTRY:
				f["zeal"] += e.value
		else:
			_apply_status(ctx, line, -1, e.status_effect, e.value)
	elif e is HealEffect:
		if e.apply_to_source:
			f["hp"] = mini(f["max"], f["hp"] + maxi(0, e.value))
	elif not ctx.get("foretell", false):
		return  # what follows is predicted for the verification only, never priced into a plan
	elif e is PassionEffect:
		_move_passion(ctx, line, int(e.value * ctx["volatility"]))
	elif e is PassionCenterEffect:
		# The pull toward the middle, grown by the enemy's Zealotry and capped, as the effect applies it.
		var pull: float = e.strength
		if f["zeal"] > 0:
			pull *= 1.0 + f["zeal"] * PassionCenterEffect.ZEAL_SCALE
		var eff := clampf(minf(pull, PassionCenterEffect.MAX_PULL) * ctx["volatility"], 0.0, 1.0)
		_move_passion(ctx, line, int(round(line["passion"] * (1.0 - eff))) - line["passion"])
	elif e is StripBlockEffect:
		# Every point of Block but what the first Block's share keeps, as CombatEngine.strip_block leaves it.
		line["pblock"] = mini(line["pblock"], line["first"] * ctx["first_share"] / 100)


## One enemy hit on the player, in deal_damage's order: Strength, Weak, the player's Vulnerable,
## the Scabbard's point off, Intangible, a Favour armed, then block (less any pierce) before HP.
func _enemy_strikes(ctx: Dictionary, line: Dictionary, f: Dictionary, base: float, pierce: int) -> void:
	var amount: int = int(base) + f["strength"]
	if f["weak"] > 0:
		amount = int(amount * 0.75)
	if line["pvuln"] > 0:
		amount = int(amount * 1.5)
	amount = maxi(0, amount)
	if ctx["scabbard"] > 0 and amount > 0:
		amount = maxi(0, amount - ctx["scabbard"])
	if amount > 0 and line["pint"] > 0:
		amount = 1
	if line["ward"] and amount > 0:
		line["ward"] = false
		amount = 0
	var direct := mini(pierce, amount)
	var absorbed: int = mini(line["pblock"], amount - direct)
	line["pblock"] -= absorbed
	_player_loses(line, amount - absorbed)


# ============================================================
# THE REST OF THE FIGHT: the race estimate
# ============================================================

## What the rest of the fight is expected to cost in HP, from the state after the enemy turn.
## The player kills at its damage rate (_context), and kills enemies in the order that loses
## least: the most damage per point of HP first (Smith's rule for weighted completion time),
## each enemy hitting every turn until it falls, a boss at each lifebar's own rate and its entry
## lash on top. Enemies escalate as their movesets do, on average: Strength an enemy gains, or
## its allies rally into it, makes every later hit harder; block and healing it gains each turn
## slow the kill; cards it shuffles into the player's deck dilute the player's damage. What the
## plan leaves behind adjusts it: Weak and Frozen spare attacks, Poison and Chilled take HP on
## their own, Vulnerable speeds the first kill, Strength and powers raise the rate or give block,
## and cards drawn with energy left to play them count as damage now. With Excalibur in Sight
## mode the next move is known and used. Block and healing per turn from relics and powers come
## off the total.
func _future_loss(_eng: CombatEngine, ctx: Dictionary, line: Dictionary) -> float:
	var foes: Array = []
	for f in line["foes"]:
		if not f["dead"]:
			foes.append(f)
	if foes.is_empty():
		return 0.0
	var tier: int = RunManager.get_passion_tier_for_value(line["passion"])
	var extreme := tier == PassionState.Tier.BLAZING or tier == PassionState.Tier.HOLLOW
	var powers: Dictionary = line["powers"]
	var p0: Dictionary = ctx["powers0"]
	var rate: float = ctx["D"] + (line["pstr"] - ctx["str0"]) * ctx["hits_turn"]
	if tier == PassionState.Tier.BLAZING:
		rate += (powers.get(&"overflow", 0) - p0.get(&"overflow", 0)) \
			* ctx["multi_turn"] * ctx["multi_hit_dmg"]
	if extreme:
		rate += (powers.get(&"conviction", 0) - p0.get(&"conviction", 0)) \
			* Powers.CONVICTION_ENERGY * ctx["dpe"]
	var str_turn: float = ctx["str_turn"] \
		+ (powers.get(&"detachment", 0) - p0.get(&"detachment", 0)) * Powers.DETACHMENT_STRENGTH
	var block_turn: float = ctx["block_turn"]
	if tier == PassionState.Tier.HOLLOW:
		block_turn += (powers.get(&"grounded", 0) - p0.get(&"grounded", 0)) * Powers.GROUNDED_BLOCK
	# Rallies reach every living enemy; cards shuffled in pile up in the player's deck.
	var rally := 0.0
	var curses := 0.0
	for f in foes:
		var m := _moves_of(f, f["phase"], f["strength"], _hp_frac(f))
		rally += m["rally"]
		curses += m["curses"]
	var pool := 0.0
	var order: Array = []  # [kill-order key, enemy, its segments]
	for f in foes:
		var segs := _segments(f, rally)
		for seg in segs:
			pool += seg[0]
		order.append([segs[0][1] / maxf(1.0, segs[0][0]), f, segs])
	rate = maxf(1.0, rate)
	var length := pool / rate
	# Strength gained every turn raises the rate as the fight goes on: use its average.
	rate += str_turn * ctx["hits_turn"] * (length + 1.0) / 2.0
	if curses > 0.0:
		rate *= ctx["deck_size"] / (ctx["deck_size"] + curses * length / 2.0)
	if line["pweak"] > 0:
		rate *= 1.0 - 0.25 * minf(line["pweak"], length) / maxf(1.0, length)
	rate = maxf(1.0, rate)
	# Drawn cards are worth something now only if energy is left to play them.
	var drawn_damage: float = minf(line["draws"] * ctx["avg_cost"], line["energy"]) * ctx["dpe"]
	order.sort_custom(func(a, b): return a[0] > b[0])
	var clock := 0.0
	var loss := 0.0
	var incoming := 0.0
	var first := true
	for entry in order:
		var f: Dictionary = entry[1]
		var segs: Array = entry[2]
		for si in segs.size():
			var seg: Array = segs[si]
			var hp_left: float = seg[0]
			if si == 0:
				hp_left = maxf(0.0, hp_left - _dot_damage(f))
				if first:
					hp_left = maxf(0.0, hp_left - drawn_damage)
			var kill_rate := maxf(0.25 * rate, rate - seg[3])
			var t: float
			if si == 0 and first and f["vuln"] > 0:
				var fast: float = 1.5 * kill_rate * f["vuln"]
				t = hp_left / (1.5 * kill_rate) if hp_left <= fast \
					else f["vuln"] + (hp_left - fast) / kill_rate
			else:
				t = hp_left / kill_rate
			var seg_start := clock
			clock += t
			var a: float = seg[1]
			var growth: float = seg[2]
			var attacks: float
			if si == 0:
				attacks = maxf(0.0, clock - 0.5)
				var spared: float = minf(f["stun"], attacks)
				loss -= a * spared
				loss -= 0.25 * a * minf(maxf(0.0, f["weak"] - spared), attacks - spared)
				if ctx["sight"] and f["next"] != null and f["stun"] == 0:
					loss += (_move_damage(f["next"], f["strength"]) - a) * minf(1.0, attacks)
				incoming += a
			else:
				attacks = maxf(0.0, clock - 0.5) - maxf(0.0, seg_start - 0.5)
				loss += seg[4]
			loss += a * attacks + growth * maxf(0.0, attacks * (attacks - 1.0) / 2.0)
		first = false
	var turns := maxf(0.0, clock - 0.5)
	var pp: int = line["ppoison"]
	loss += pp * (pp + 1) / 2.0
	loss -= minf(block_turn, incoming) * turns
	loss -= ctx["heal_turn"] * turns
	return maxf(0.0, loss)


## An enemy's remaining lifebars as [[HP, damage per turn, growth of that per turn, block and
## healing per turn, entry lash]]: the current bar with its block, then each bar still to come at
## that phase's moveset and entry Strength. Growth is the Strength it gains each turn, its own and
## rallied, times its hits per turn.
func _segments(f: Dictionary, rally: float) -> Array:
	var data: EnemyData = f["data"]
	var m := _moves_of(f, f["phase"], f["strength"], _hp_frac(f))
	var segs: Array = [[float(f["hp"] + f["block"]), m["damage"], (m["self_strength"] + rally) * m["hits"],
		m["block"] + m["heal"], 0.0]]
	for p in range(f["phase"] + 1, data.phase_hps.size()):
		var strength: int = data.phase_enter_self_strength[p] \
			if data.phase_enter_self_strength.size() > p else 0
		var lash: float = float(data.phase_enter_damage[p]) \
			if data.phase_enter_damage.size() > p else 0.0
		var mp := _moves_of(f, p, strength, 1.0)
		segs.append([float(data.phase_hps[p]), mp["damage"], (mp["self_strength"] + rally) * mp["hits"],
			mp["block"] + mp["heal"], lash])
	return segs


## Damage Poison and Chilled will take off an enemy on their own: Poison's falling ticks, and
## Chilled's chip each turn while it melts (a new freeze needs more chill, which is not assumed).
func _dot_damage(f: Dictionary) -> float:
	var p: int = f["poison"]
	return p * (p + 1) / 2.0 + CombatEngine.CHILL_CHIP * f["chilled"]


## The kill-order key: damage per turn per point of HP left. Highest goes first.
func _smith(f: Dictionary) -> float:
	return _attack_rate(f) / maxf(1.0, f["hp"] + f["block"])


## The enemy a single-target card goes at: the living one with the most damage per point of HP
## left, so the player removes damage as fast as it can; ties go to the one closest to falling.
func _focus_index(line: Dictionary) -> int:
	var foes: Array = line["foes"]
	var best := -1
	for i in foes.size():
		var f: Dictionary = foes[i]
		if f["dead"]:
			continue
		if best < 0:
			best = i
			continue
		var b: Dictionary = foes[best]
		var sf := _smith(f)
		var sb := _smith(b)
		if sf > sb or (sf == sb and f["hp"] + f["block"] < b["hp"] + b["block"]):
			best = i
	return best


## An enemy's average damage per turn at its current HP and Strength.
func _attack_rate(f: Dictionary) -> float:
	return _moves_of(f, f["phase"], f["strength"], _hp_frac(f))["damage"]


func _hp_frac(f: Dictionary) -> float:
	return float(f["hp"]) / maxf(1.0, f["max"])


## An enemy's moveset in a phase, averaged by weight over the moves it could pick at that HP, as a
## row of named figures: "damage" per turn at that Strength, "hits" per turn, "self_strength" it
## gains, "rally" (Strength it gives every ally, itself included), "block", "heal" and "curses" (cards
## it shuffles into the player's deck). A moveset with no HP-gated moves gives the same answer at any
## HP, so it is kept per Strength. Rows are dictionaries, not objects: the memo outlives the combat
## that filled it, and the suite's count of objects a finished combat leaves behind must not depend on
## which Strengths that combat happened to see.
func _moves_of(f: Dictionary, phase: int, strength: int, hp_frac: float) -> Dictionary:
	var digest: Dictionary = _digest(f["data"], phase)
	var memo: Dictionary = digest["memo"]
	if not digest["banded"] and memo.has(strength):
		return memo[strength]
	var out := {"damage": 0.0, "hits": 0.0, "self_strength": 0.0, "rally": 0.0, "block": 0.0,
		"heal": 0.0, "curses": 0.0}
	var weight := 0.0
	for d in digest["moves"]:
		if hp_frac < d["min_hp"] - 0.0001 or hp_frac > d["max_hp"] + 0.0001:
			continue
		var w: float = d["weight"]
		weight += w
		var dmg := 0.0
		for part in d["parts"]:
			dmg += maxi(0, part.x + strength) * part.y
		out["damage"] += w * dmg
		out["hits"] += w * d["hits"]
		out["self_strength"] += w * d["self_strength"]
		out["rally"] += w * d["ally_strength"]
		out["block"] += w * d["block"]
		out["heal"] += w * d["heal"]
		out["curses"] += w * d["curses"]
	if weight > 0.0:
		for k in out:
			out[k] /= weight
	if not digest["banded"]:
		memo[strength] = out
	return out


## A phase's moves read once per combat: whether any move is HP-gated, each move as a row of named
## figures ("weight", "min_hp" and "max_hp" as fractions, "parts" as Vector2i of damage and hits,
## "hits", "self_strength", "ally_strength", "block", "heal", "curses"), and a memo of averages by
## Strength.
func _digest(data: EnemyData, phase: int) -> Dictionary:
	if not _move_info.has(data):
		_move_info[data] = {}
	var by_phase: Dictionary = _move_info[data]
	if by_phase.has(phase):
		return by_phase[phase]
	var moves: Array = data.phase_movesets[phase] if data.phase_movesets.size() > phase else data.moves
	var out: Array = []
	var banded := false
	for m in moves:
		if m.min_hp_percent > 0.0 or m.max_hp_percent < 1.0:
			banded = true
		var row := {"weight": m.weight, "min_hp": m.min_hp_percent, "max_hp": m.max_hp_percent,
			"parts": [], "hits": 0, "self_strength": 0, "ally_strength": 0, "block": 0, "heal": 0,
			"curses": 0}
		for e in m.effects:
			if e is DamageEffect:
				if e.apply_to_source:
					# A blow that costs its user: HP it loses each turn it throws it, which the
					# race counts as healing below zero on its own bar.
					row["heal"] -= e.value
				else:
					row["parts"].append(Vector2i(e.value, e.hits))
					row["hits"] += e.hits
			elif e is StatusApplyEffect and e.status_effect == StatusEffects.STRENGTH:
				if e.apply_to_allies:
					row["ally_strength"] += e.value
				elif e.apply_to_source:
					row["self_strength"] += e.value
			elif e is BlockEffect:
				row["block"] += e.value
			elif e is HealEffect and e.apply_to_source:
				row["heal"] += e.value
			elif e is AddCardEffect:
				row["curses"] += 1
			elif e is StatusApplyEffect and e.status_effect == StatusEffects.POISON \
					and not e.apply_to_source and not e.apply_to_allies:
				row["parts"].append(Vector2i(e.value * (e.value + 1) / 2, 1))  # every tick it will deal
		out.append(row)
	var digest := {"banded": banded, "moves": out, "memo": {}}
	by_phase[phase] = digest
	return digest


func _move_damage(m: EnemyMove, strength: int) -> float:
	var d := 0.0
	for e in m.effects:
		if e is DamageEffect and not e.apply_to_source:
			d += maxi(0, e.value + strength) * e.hits
	return d


## What does not change while a turn is planned: where HP starts, the Passion meter's shape,
## the player's damage rate for the race estimate, and what relics and powers already give
## each turn. The damage rate is the deck's: every attack's damage per energy at the current
## Strength, zone and title bonus, against an unguarded target (a free card counts as half an
## energy), spent at a turn's full energy. Once the player has turns behind it in this combat,
## what it actually dealt is blended in, the deck's figure weighing as one turn. The deck's
## figures are read once per turn (_turn_rates); the rest is current.
func _context(eng: CombatEngine, commit: bool, commit_target: int) -> Dictionary:
	var ps := eng.player_stats
	var ctx: Dictionary = _turn_rates(eng).duplicate()
	var passion0: int = RunManager.passion.current_value if RunManager.passion else 0
	var pole_dir := 0
	if commit and RunManager.passion:
		if commit_target >= 0 and passion0 < commit_target:
			pole_dir = 1
		elif commit_target < 0 and passion0 > commit_target:
			pole_dir = -1
		if pole_dir != 0:
			var any := false
			for c in eng.piles.hand:
				if signi(_passion_gain(c)) == pole_dir and not c.unplayable \
						and c.energy_cost <= eng.energy:
					any = true
			if not any:
				pole_dir = 0
	var character := RunManager.current_character
	ctx["start_hp"] = float(ps.current_hp)
	ctx["sight"] = RunManager.has_excalibur() \
		and RunManager.excalibur_mode == RunManager.ExcaliburMode.SIGHT
	ctx["control_heal"] = character.control_heal if character else 0
	ctx["volatility"] = character.passion_volatility if character else 1.0
	ctx["pmin"] = RunManager.passion.min_value if RunManager.passion else -100
	ctx["pmax_passion"] = RunManager.passion.max_value if RunManager.passion else 100
	ctx["center"] = RunManager.passion_center()
	ctx["sword"] = eng.sword_bonus()
	var carried := eng.snapshot()
	ctx["scabbard"] = carried["scabbard"]
	ctx["mercy"] = carried["mercy"]
	ctx["momentum_per_hit"] = carried["momentum_per_hit"]
	ctx["pole_dir"] = pole_dir
	ctx["pole_target"] = commit_target
	ctx["passion0"] = passion0
	return ctx


var _rates_combat := 0
var _rates_turn := -1
var _rates := {}
## The companion's expected damage a turn for the race estimate, read once per combat.
var _pet_rate_combat := 0
var _pet_dmg := 0.0
## How much of the companion's attack arrivals a decent player turns into damage.
const PET_PLAY_SHARE := 0.6


func _turn_rates(eng: CombatEngine) -> Dictionary:
	if _rates_combat == eng.get_instance_id() and _rates_turn == eng.turn_number:
		return _rates
	var ps := eng.player_stats
	var tier := RunManager.get_passion_tier()
	var extreme := tier == PassionState.Tier.BLAZING or tier == PassionState.Tier.HOLLOW
	var deck: Array = []
	deck.append_array(eng.piles.hand)
	deck.append_array(eng.piles.draw_pile)
	deck.append_array(eng.piles.discard_pile)
	var total_cost := 0.0
	var dmg := 0.0
	var hits := 0.0
	var multi_cards := 0.0
	var multi_hit := 0.0
	var count := 0
	for c in deck:
		# A companion's card is not the deck's: it is priced separately below, as an arrival a turn.
		if c.unplayable or c.trick:
			continue
		count += 1
		total_cost += CombatEngine.MAX_ENERGY if c.x_cost else maxf(0.5, c.energy_cost)
		if c.card_type != CardData.CardType.ATTACK:
			continue
		var r := _neutral_damage(eng, c)
		dmg += r[0]
		hits += r[1]
		if r[1] > 1:
			multi_cards += 1.0
			multi_hit += float(r[0]) / r[1]
	var energy: float = CombatEngine.MAX_ENERGY
	if extreme:
		energy += ps.get_power_stacks(Powers.CONVICTION) * Powers.CONVICTION_ENERGY
	var dpe := dmg / total_cost if total_cost > 0.0 else 0.0
	var d0 := energy * dpe
	var block_turn := 0.0
	var heal_turn := 0.0
	var str_turn: float = ps.get_power_stacks(Powers.DETACHMENT) * Powers.DETACHMENT_STRENGTH
	if tier == PassionState.Tier.HOLLOW:
		block_turn += ps.get_power_stacks(Powers.GROUNDED) * Powers.GROUNDED_BLOCK
	for r in RunManager.relics:
		if r.trigger != RelicData.RelicTrigger.ON_TURN_START:
			continue
		# A woken relic carries a second effect on the same trigger; the scabbard's guard is read
		# by name (effect2 NONE) and enters through the enemy strikes instead.
		for slot in [[r.effect, r.value], [r.effect2, r.value2]]:
			match slot[0]:
				RelicData.RelicEffect.GAIN_BLOCK: block_turn += slot[1]
				RelicData.RelicEffect.HEAL: heal_turn += slot[1]
				RelicData.RelicEffect.GAIN_STRENGTH: str_turn += slot[1]
	# The companion hands over one card a turn. Its damage is priced at the average of its deck's
	# attacks, with a share of the arrivals played (the rest compete with the hand for energy).
	if _pet_rate_combat != eng.get_instance_id():
		_pet_rate_combat = eng.get_instance_id()
		_pet_dmg = 0.0
		var pet := RunManager.get_pet()
		if pet != null:
			var pet_deck := PetPool.build_cards(pet.id)
			var pd := 0.0
			for c in pet_deck:
				pd += _neutral_damage(eng, c)[0]
			_pet_dmg = PET_PLAY_SHARE * pd / maxf(1.0, pet_deck.size())
	var powers0 := {}
	for p in ps.powers:
		powers0[p.id] = ps.powers[p]
	_rates = {
		"D": (d0 + _pet_dmg + _dealt) / (1.0 + _turns_seen) if eng.get_instance_id() == _combat_id else d0 + _pet_dmg,
		"dpe": dpe,
		"hits_turn": energy * hits / total_cost if total_cost > 0.0 else 0.0,
		"multi_turn": energy * multi_cards / total_cost if total_cost > 0.0 else 0.0,
		"multi_hit_dmg": multi_hit / multi_cards if multi_cards > 0.0 else 0.0,
		"avg_cost": total_cost / count if count > 0 else 1.0,
		"deck_size": float(maxi(1, count)),
		"str0": ps.get_status_stacks(StatusEffects.STRENGTH),
		"powers0": powers0, "block_turn": block_turn, "heal_turn": heal_turn,
		"str_turn": str_turn,
	}
	_rates_combat = eng.get_instance_id()
	_rates_turn = eng.turn_number
	return _rates


## An attack's [damage, hits] against an unguarded, unafflicted target at the current state, for
## the deck's damage rate and the canonical play order.
func _neutral_damage(eng: CombatEngine, card: CardData) -> Array:
	if card.card_type != CardData.CardType.ATTACK:
		return [0, 0]
	var ps := eng.player_stats
	var tier := RunManager.get_passion_tier()
	var dmg := 0
	var hits := 0
	for e in card.get_active_effects():
		if not e is DamageEffect:
			continue
		var n: int = e.hits
		if e.x_scaled:
			n = CombatEngine.MAX_ENERGY
		if n > 1 and tier == PassionState.Tier.BLAZING:
			n += ps.get_power_stacks(Powers.OVERFLOW)
		var per: int = e._effective_value() + ps.get_status_stacks(StatusEffects.STRENGTH)
		if ps.has_status(StatusEffects.WEAK):
			per = int(per * 0.75)
		per = int((per + eng.sword_bonus()) * _zone_at(card.personality, tier))
		dmg += maxi(0, per) * n
		hits += n
	return [dmg, hits]


## CombatEngine.zone_multiplier at a given tier rather than the meter's current one.
func _zone_at(pers: CardData.PersonalityType, tier: int) -> float:
	if pers == CardData.PersonalityType.NEUTRAL or pers == CardData.PersonalityType.NEGATIVE:
		return 1.0
	var primary_favored := false
	var lean := false
	match tier:
		PassionState.Tier.BLAZING:
			primary_favored = true
		PassionState.Tier.INSPIRED:
			primary_favored = true
			lean = true
		PassionState.Tier.HOLLOW:
			primary_favored = false
		PassionState.Tier.WAVERING:
			primary_favored = false
			lean = true
		_:
			return 1.0
	var on_type := (pers == CardData.PersonalityType.PRIMARY) == primary_favored
	if on_type:
		return CombatEngine.ZONE_LEAN_BONUS if lean else CombatEngine.ZONE_EXTREME_BONUS
	return CombatEngine.ZONE_LEAN_PENALTY if lean else CombatEngine.ZONE_EXTREME_PENALTY


# ============================================================
# SMALL HELPERS
# ============================================================

## The HP and block still standing between the player and a win: every enemy's current bar and
## every bar to come.
func _pool_total(line: Dictionary) -> float:
	var total := 0.0
	for f in line["foes"]:
		if f["dead"]:
			continue
		total += f["hp"] + f["block"]
		var data: EnemyData = f["data"]
		for p in range(f["phase"] + 1, data.phase_hps.size()):
			total += data.phase_hps[p]
	return total


func _all_down(line: Dictionary) -> bool:
	for f in line["foes"]:
		if not f["dead"]:
			return false
	return true


func _blocks_or_heals(c: CardData) -> bool:
	for e in c.get_active_effects():
		if e is BlockEffect or e is HealEffect:
			return true
	return false


func _applies_to_enemy(c: CardData, status: StatusEffectData) -> bool:
	for e in c.get_active_effects():
		if e is StatusApplyEffect and not e.apply_to_source and e.status_effect == status:
			return true
	return false


func _debuffs_enemies(c: CardData) -> bool:
	for e in c.get_active_effects():
		if e is StatusApplyEffect and not e.apply_to_source:
			return true
	return false


func _passion_gain(c: CardData) -> int:
	var total := 0
	for e in c.get_active_effects():
		if e is PassionEffect:
			total += e.value
	return total


func _living(eng: CombatEngine) -> Array[EnemyCombatState]:
	var out: Array[EnemyCombatState] = []
	for en in eng.enemies:
		if not en.stats.is_dead():
			out.append(en)
	return out
