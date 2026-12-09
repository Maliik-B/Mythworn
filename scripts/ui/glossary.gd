class_name Glossary
extends RefCounted
## The words of every game term, in one place. A status is read from the status registry
## (StatusEffects.ALL), so a status added there is a term here with no other edit; Block, Energy,
## Passion and its five tiers, Pierce, Power, Exhaust and Trick are the other terms. A term is a
## Dictionary: `name` and `text` always; a status also carries `kind` (buff or debuff, the chip's
## tag) and `aside` (how it fades, the chip's dim line); Trick carries `per_card`, since its words
## depend on whether the card stays in hand and so come from the card (see trick()).
##
## The same file holds the sentences an enemy's intent is told in and the screen's own notes (the
## piles, End Turn), so every word a hover note says is written here once and read by whatever
## draws the note. Numbers are filled from live data by the caller; nothing here is drawn.

const BLOCK_TEXT := "Absorbs damage before your HP does, and falls away when your next turn begins. Poison goes around it."
const ENEMY_BLOCK_TEXT := "Absorbs damage before its HP does, and falls away when its next turn begins."
const TRICK := "Trick"
const ENERGY_TEXT := "Cards cost Energy to play. It refills at the start of your turn, and what you leave unspent does not carry over."
const ENERGY_ASIDE := "The first number is what you have now, the second what you refill to this turn."
const PIERCE_TEXT := "That many points of each hit ignore Block and go straight to HP."
const POWER_TEXT := "Played once, it stays in effect for the rest of the fight."
const BRACKET_CARD_TEXT := "A number in brackets is the card's number after every bonus and penalty now in play. The plain number is the card's own."
const BRACKET_INTENT_TEXT := "The number in brackets is what the blow comes to, with everything on it and on you counted."
const BRACKETS := "The number in brackets"
const PASSION_TEXT := "Passion is a measure of what side of your personality is dominant at that moment in time. The further you lean, the harder that pole's cards hit and the softer the other's. It also affects event options and endings."

const SELF_COST_GLYPH := "↯"
const INTENT_HIT := "Deals %d damage to you."
const INTENT_HITS := "Deals %d damage %d times to you, %d in all."
const INTENT_PIERCE := "%d of each hit ignores your Block."
const INTENT_PIERCE_ONE := "%d of it ignores your Block."
const INTENT_BLOCK := "Gains %d Block."
const INTENT_STATUS_ON_YOU := "Gives you %d %s."
const INTENT_STATUS_ON_IT := "Gains %d %s."
const INTENT_STATUS_ON_ALL := "Every enemy gains %d %s."
const INTENT_HEAL := "Heals %d HP."
const INTENT_PASSION_UP := "Pushes your Passion up by %d."
const INTENT_PASSION_DOWN := "Pulls your Passion down by %d."
const INTENT_PASSION_CENTER := "Pulls your Passion toward the center."
const INTENT_SELF_COST := "%s Costs him %d HP, flat. The blow breaks the body that throws it."

## The words of each screen note that is not a term: id -> {title, body, aside}.
const SCREEN := {
	&"draw_pile": {"title": "Draw pile", "body": "The cards you have yet to draw. When it runs out, your discard pile is shuffled to make a new one. Click to see what is in it."},
	&"discard_pile": {"title": "Discard pile", "body": "Cards you have played or discarded this fight. When your draw pile runs out, they are shuffled into it. Click to see them."},
	&"exhaust_pile": {"title": "Exhaust pile", "body": "Cards that have left for the rest of this fight. They are back in your deck for the next one. Click to see them."},
	&"end_turn": {"title": "End Turn", "body": "Ends your turn, and the enemies act. Space or Enter does the same, and the keys 1 to 9 pick a card from your hand."},
	&"map": {"title": "Map", "body": "Peek the map: your route so far and what lies ahead"},
	&"log": {"title": "Log", "body": "What has happened this fight"},
	&"sight": {"title": "Sight", "body": "Its move after this one, as Sight shows it, before any Strength or Weak."},
}

## An intent's small line under the move's name.
const INTENT_KINDS := {
	EnemyMove.IntentType.ATTACK: "Attack",
	EnemyMove.IntentType.ATTACK_DEBUFF: "Attack and debuff",
	EnemyMove.IntentType.DEFEND: "Defend",
	EnemyMove.IntentType.DEBUFF: "Debuff",
	EnemyMove.IntentType.BUFF: "Buff",
}


# -- The terms -----------------------------------------------------------------------------------

## A status as a term: its own name and description, plus the tag and the fade line its chip shows.
static func status_term(status: StatusEffectData) -> Dictionary:
	return {"name": status.effect_name, "text": status.description,
		"kind": status.kind_label(), "aside": status.decay_note()}


## Every status in the registry, in the order the registry made them.
static func statuses() -> Array:
	var out: Array = []
	for status in StatusEffects.ALL:
		out.append(status_term(status))
	return out


static func block() -> Dictionary:
	return {"name": "Block", "text": BLOCK_TEXT}


## An enemy's Block: the same word, with the words for its side of the fight.
static func enemy_block() -> Dictionary:
	return {"name": "Block", "text": ENEMY_BLOCK_TEXT}


static func exhaust() -> Dictionary:
	return {"name": "Exhaust", "text": CardData.EXHAUST_REMINDER}


## Trick's term for `card`: its reminder is the card's own (a Trick that stays says so).
static func trick(card: CardData) -> Dictionary:
	return {"name": TRICK, "text": card.trick_reminder()}


static func energy() -> Dictionary:
	return {"name": "Energy", "text": ENERGY_TEXT}


static func pierce() -> Dictionary:
	return {"name": "Pierce", "text": PIERCE_TEXT}


static func power() -> Dictionary:
	return {"name": "Power", "text": POWER_TEXT}


## The number in brackets, as a card wears it or as an enemy's intent does.
static func brackets(on_intent: bool) -> Dictionary:
	return {"name": BRACKETS, "text": BRACKET_INTENT_TEXT if on_intent else BRACKET_CARD_TEXT}


static func passion() -> Dictionary:
	return {"name": "Passion", "text": PASSION_TEXT}


## Every power in the registry as a term: its own name and description, as its chip shows them.
static func powers() -> Array:
	var out: Array = []
	for power in Powers.ALL:
		out.append({"name": power.power_name, "text": power.description, "kind": "Power"})
	return out


## One Passion tier as a term: where it starts and ends for this character, and what it does to each
## pole's cards (the percentages are CombatEngine's own constants).
static func tier(which: int) -> Dictionary:
	var t: Array = _thresholds()
	var primary := CardSigil.label(CardData.PersonalityType.PRIMARY)
	var secondary := CardSigil.label(CardData.PersonalityType.SECONDARY)
	var extreme_up := roundi((CombatEngine.ZONE_EXTREME_BONUS - 1.0) * 100.0)
	var extreme_down := roundi((1.0 - CombatEngine.ZONE_EXTREME_PENALTY) * 100.0)
	var lean_up := roundi((CombatEngine.ZONE_LEAN_BONUS - 1.0) * 100.0)
	var lean_down := roundi((1.0 - CombatEngine.ZONE_LEAN_PENALTY) * 100.0)
	var text := ""
	match which:
		PassionState.Tier.BLAZING:
			text = "Passion at +%d or more. %s cards deal %d%% more damage, and %s cards %d%% less." % [
				t[0], primary, extreme_up, secondary, extreme_down]
		PassionState.Tier.INSPIRED:
			text = "Passion from +%d to +%d. %s cards deal %d%% more damage, and %s cards %d%% less." % [
				t[1], t[0] - 1, primary, lean_up, secondary, lean_down]
		PassionState.Tier.STEADY:
			text = "Passion from %d to +%d. No card deals more or less for it." % [t[2], t[1] - 1]
		PassionState.Tier.WAVERING:
			text = "Passion from %d to %d. %s cards deal %d%% more damage, and %s cards %d%% less." % [
				t[3], t[2] - 1, secondary, lean_up, primary, lean_down]
		PassionState.Tier.HOLLOW:
			text = "Passion at %d or less. %s cards deal %d%% more damage, and %s cards %d%% less." % [
				t[3] - 1, secondary, extreme_up, primary, extreme_down]
	return {"name": PassionState.tier_name(which), "text": text}


static func _thresholds() -> Array:
	if RunManager.current_character != null:
		return RunManager.current_character.passion_thresholds
	return CharacterData.new().passion_thresholds


## Every term the game has: the statuses, then Block, Exhaust and Trick, then Energy, Passion and its
## five tiers, Pierce, Power and each power in the registry. Trick's text is per card, so here it is empty and marked `per_card`;
## ask trick(card) for the words.
static func terms() -> Array:
	var out: Array = statuses()
	out.append(block())
	out.append(exhaust())
	out.append({"name": TRICK, "text": "", "per_card": true})
	out.append(energy())
	out.append(passion())
	for which in [PassionState.Tier.BLAZING, PassionState.Tier.INSPIRED, PassionState.Tier.STEADY,
			PassionState.Tier.WAVERING, PassionState.Tier.HOLLOW]:
		out.append(tier(which))
	out.append(pierce())
	out.append(power())
	out.append_array(powers())
	return out


## The terms a relic's description can name by a plain word: the statuses, then Block. Exhaust and
## Trick are card keywords, so a relic's note does not carry them.
static func relic_terms() -> Array:
	var out: Array = statuses()
	out.append(block())
	return out


## The terms a note's body is searched for, to show each one's box beside the note: the statuses,
## Block, Exhaust, Energy, Passion and Pierce. Not the tiers or Power, whose names are common words.
## A note an enemy speaks (`for_enemy`) links the enemy's Block, never yours.
static func linkable(for_enemy := false) -> Array:
	var out: Array = statuses()
	out.append(enemy_block() if for_enemy else block())
	out.append_array([exhaust(), energy(), passion(), pierce()])
	return out


## The term called `term_name`, or an empty Dictionary when the glossary has none.
static func find(term_name: String) -> Dictionary:
	for entry in terms():
		if entry["name"] == term_name:
			return entry
	return {}


static func has(term_name: String) -> bool:
	return not find(term_name).is_empty()


## The terms of `among` that `text` names, once each, in `among`'s order. A whole-word match, so
## "Weakness" is not "Weak". With no `among`, every term that has fixed words. A note's body is
## searched ignoring case, since a card writes "block" and "energy" in lower case in places.
static func in_text(text: String, among: Array = [], ignore_case := false) -> Array:
	var pool: Array = among.duplicate()
	if pool.is_empty():
		for entry in terms():
			if not entry.has("per_card"):
				pool.append(entry)
	var out: Array = []
	for entry in pool:
		var word := RegEx.new()
		word.compile(("(?i)" if ignore_case else "") + "\\b" + String(entry["name"]) + "\\b")
		if word.search(text) != null:
			out.append(entry)
	return out


# -- A card's terms --------------------------------------------------------------------------------

## Each keyword `card` uses, once, as {name, text}: a Trick's reminder, Exhaust, and the name and
## description of every status it applies.
static func for_card(card: CardData) -> Array:
	var out: Array = []
	var seen := {}
	if card.trick:
		out.append(trick(card))
	if card.exhaust:
		out.append(exhaust())
	for effect in card.get_active_effects():
		if effect is StatusApplyEffect and effect.status_effect != null:
			var status: StatusEffectData = effect.status_effect
			if status.effect_name == "" or seen.has(status.effect_name):
				continue
			seen[status.effect_name] = true
			if status.description != "":
				out.append({"name": status.effect_name, "text": status.description})
	return out


## Every term `card` uses, read from its effects and flags and never from its text: for_card's, then
## Block, Energy, Passion, Pierce (when an effect gives, moves or pierces), Power (a Power card),
## the number in brackets (when the face shows one against `source` now) and the school coin's own
## words. The hovered card's boxes and the enlarged card's side notes both read this.
static func card_terms(card: CardData, source: CombatantStats = null) -> Array:
	var out: Array = for_card(card)
	var gives_block := false
	var gives_energy := false
	var moves_passion := false
	var pierces := false
	for effect in card.get_active_effects():
		if effect is BlockEffect:
			gives_block = true
		elif effect is EnergyEffect and effect.value > 0:
			gives_energy = true
		elif effect is PassionEffect or effect is PassionCenterEffect:
			moves_passion = true
		elif effect is DamageEffect and (effect.pierce > 0 or effect.ignores_block):
			pierces = true
	if gives_block:
		out.append(block())
	if gives_energy:
		out.append(energy())
	if moves_passion:
		out.append(passion())
	if pierces:
		out.append(pierce())
	if card.card_type == CardData.CardType.POWER:
		out.append(power())
	if source != null and card.get_face_text(source)["rules"] != card.get_face_text()["rules"]:
		out.append(brackets(false))
	if CardSigil.glyph(card.symbol_pole()) != "":
		out.append({"name": CardSigil.label(card.symbol_pole()), "text": CardSigil.words(card, false)})
	return out


## The cards `card` gives (an AddCardEffect: Inner Fire adds a copy of itself), read from its effects.
static func card_links(card: CardData) -> Array:
	var out: Array = []
	for effect in card.get_active_effects():
		if effect is AddCardEffect:
			var added := added_card_of_effect(effect)
			if added != null:
				out.append(added)
	return out


# -- The screen's own notes --------------------------------------------------------------------------

## The note for a screen element named by `id` (see SCREEN), or for a live one: the player's Block,
## an enemy's Block, Energy, or a Passion tier.
static func screen_note(id: StringName) -> Dictionary:
	match id:
		&"block":
			return {"title": "Block", "body": BLOCK_TEXT}
		&"enemy_block":
			return {"title": "Block", "body": ENEMY_BLOCK_TEXT}
		&"energy":
			return {"title": "Energy", "body": ENERGY_TEXT, "aside": ENERGY_ASIDE}
	return SCREEN.get(id, {}).duplicate()


## The Passion spine's note: the tier you stand in, with Passion's own box beside it.
static func tier_note(which: int) -> Dictionary:
	var entry := tier(which)
	return {"title": entry["name"], "body": entry["text"], "linked": [passion()]}


# -- An enemy's intent --------------------------------------------------------------------------------

## The sentence for a move that puts a card in your piles, "" for any other move.
static func added_card_tooltip(move: EnemyMove) -> String:
	var line := added_card_line(move)
	return "" if line == "" else "%s\n%s" % [move.move_name, line]


## The card an AddCardEffect puts in your piles, or null.
static func added_card_of_effect(effect: AddCardEffect) -> CardData:
	var card: CardData = effect.card_to_add
	if card == null and effect.card_id != &"":
		card = CardPool.build_card(effect.card_id)
	return card


## The card a move puts in your piles (the Realm Shade's Unwrite), or null.
static func added_card_of(move: EnemyMove) -> CardData:
	for e in move.effects:
		if e is AddCardEffect:
			return added_card_of_effect(e)
	return null


static func added_card_line(move: EnemyMove) -> String:
	for e in move.effects:
		if e is AddCardEffect:
			var card := added_card_of_effect(e)
			if card == null:
				return ""
			# The card's face stands beside the note, so the sentence only names it.
			var article := "an" if card.card_name.substr(0, 1).to_lower() in ["a", "e", "i", "o", "u"] else "a"
			if e.to_discard:
				return "Adds %s %s card to your discard pile." % [article, card.card_name]
			return "Shuffles %s %s card into your draw pile." % [article, card.card_name]
	return ""


## One effect of an enemy's move in a sentence, "" when the effect has none. `hit_of` gives the
## damage one hit of a DamageEffect lands on you now.
static func intent_sentence(effect: CardEffect, enemy_stats: CombatantStats, hit_of: Callable) -> String:
	if effect is DamageEffect:
		if effect.apply_to_source:
			return INTENT_SELF_COST % [SELF_COST_GLYPH, effect.value]
		var per: int = hit_of.call(effect)
		var line := INTENT_HITS % [per, effect.hits, per * effect.hits] if effect.hits > 1 else INTENT_HIT % per
		if effect.pierce > 0:
			line += " " + (INTENT_PIERCE if effect.hits > 1 else INTENT_PIERCE_ONE) % effect.pierce
		return line
	if effect is BlockEffect:
		return INTENT_BLOCK % block_shown(effect, enemy_stats)
	if effect is StatusApplyEffect:
		if effect.status_effect == null:
			return ""
		if effect.apply_to_allies:
			return INTENT_STATUS_ON_ALL % [effect.value, effect.status_effect.effect_name]
		var sentence := INTENT_STATUS_ON_IT if effect.apply_to_source else INTENT_STATUS_ON_YOU
		return sentence % [effect.value, effect.status_effect.effect_name]
	if effect is HealEffect:
		return INTENT_HEAL % effect.value if effect.apply_to_source else ""
	if effect is PassionEffect:
		return INTENT_PASSION_UP % effect.value if effect.value > 0 else INTENT_PASSION_DOWN % -effect.value
	if effect is PassionCenterEffect:
		return INTENT_PASSION_CENTER
	return ""


## The Block a move's BlockEffect gives the enemy making it: its own number and that enemy's Poise.
static func block_shown(effect: BlockEffect, enemy_stats: CombatantStats) -> int:
	return effect.value + enemy_stats.get_status_stacks(StatusEffects.DEXTERITY)


## The small line under a move's name: Passion when it moves Passion, Heal when it heals its user,
## else the kind the move was built with. "" for a move of no known kind.
static func intent_kind(move: EnemyMove) -> String:
	for effect in move.effects:
		if effect is PassionEffect or effect is PassionCenterEffect:
			return "Passion"
	for effect in move.effects:
		if effect is HealEffect and effect.apply_to_source:
			return "Heal"
	return INTENT_KINDS.get(move.intent_type, "")


## An enemy's move as a note: the move's name, its kind, one sentence for each effect in the move's
## order, and the bracket's meaning when a number in brackets shows. The statuses it names, Block and
## Passion are linked by the note's body (the enemy's Block when the move gains Block); Pierce is
## linked by name, and the card a move adds is linked as a card.
static func intent_note(move: EnemyMove, enemy_stats: CombatantStats, hit_of: Callable) -> Dictionary:
	var lines: PackedStringArray = []
	var bracket := false
	var pierces := false
	var gains_block := false
	var self_cost := ""
	for effect in move.effects:
		if effect is DamageEffect and not effect.apply_to_source:
			bracket = bracket or int(hit_of.call(effect)) != effect.value
			pierces = pierces or effect.pierce > 0
		elif effect is BlockEffect:
			gains_block = true
			bracket = bracket or block_shown(effect, enemy_stats) != effect.value
		if effect is AddCardEffect:
			var added := added_card_line(move)
			if added != "":
				lines.append(added)
			continue
		var sentence := intent_sentence(effect, enemy_stats, hit_of)
		if effect is DamageEffect and effect.apply_to_source:
			self_cost = sentence
		elif sentence != "":
			lines.append(sentence)
	if self_cost != "":
		lines.append(self_cost)
	var linked: Array = [pierce()] if pierces else []
	var added := added_card_of(move)
	if added != null:
		linked.append(added)
	return {"title": move.move_name, "kind": intent_kind(move), "body": "\n".join(lines),
		"aside": BRACKET_INTENT_TEXT if bracket else "",
		"linked": linked, "enemy_block": gains_block}
