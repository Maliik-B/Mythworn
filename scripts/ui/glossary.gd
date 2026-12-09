class_name Glossary
extends RefCounted
## The words of every game term, in one place. A status is read from the status registry
## (StatusEffects.ALL), so a status added there is a term here with no other edit; Block and the two
## card keywords, Exhaust and Trick, are the only terms written or read here. A term is a Dictionary:
## `name` and `text` always; a status also carries `kind` (buff or debuff, the chip's tag) and
## `aside` (how it fades, the chip's dim line); Trick carries `per_card`, since its words depend on
## whether the card stays in hand and so come from the card (see trick()).
##
## The relic notes and the card inspect read it, so each term's words are the same wherever the
## game says them.

const BLOCK_TEXT := "Absorbs damage before your HP does, and falls away when your next turn begins."
const TRICK := "Trick"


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


static func exhaust() -> Dictionary:
	return {"name": "Exhaust", "text": CardData.EXHAUST_REMINDER}


## Trick's term for `card`: its reminder is the card's own (a Trick that stays says so).
static func trick(card: CardData) -> Dictionary:
	return {"name": TRICK, "text": card.trick_reminder()}


## Every term the game has: the statuses, then Block, Exhaust and Trick. Trick's text is per card,
## so here it is empty and marked `per_card`; ask trick(card) for the words.
static func terms() -> Array:
	var out: Array = statuses()
	out.append(block())
	out.append(exhaust())
	out.append({"name": TRICK, "text": "", "per_card": true})
	return out


## The terms a relic's description can name by a plain word: the statuses, then Block. Exhaust and
## Trick are card keywords, so a relic's note does not carry them.
static func relic_terms() -> Array:
	var out: Array = statuses()
	out.append(block())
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
## "Weakness" is not "Weak". With no `among`, every term that has fixed words.
static func in_text(text: String, among: Array = []) -> Array:
	var pool: Array = among.duplicate()
	if pool.is_empty():
		for entry in terms():
			if not entry.has("per_card"):
				pool.append(entry)
	var out: Array = []
	for entry in pool:
		var word := RegEx.new()
		word.compile("\\b" + String(entry["name"]) + "\\b")
		if word.search(text) != null:
			out.append(entry)
	return out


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
