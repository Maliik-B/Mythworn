class_name DeckOrder
extends RefCounted
## The one order a list of cards is shown in when the list must not give away anything: by type, then
## name, then whatever else the card's face shows. The map's deck viewer and the combat draw pile both
## sort through here, so the two can never disagree.
##
## Two cards that sort equal look the same on the face (same type, name, upgrade, cost, school, rules
## text and so on), so their order in the list says nothing about where either sits in a pile. The
## engine's sort_custom is not stable, which is why the tie-break runs through everything the face
## draws rather than stopping at the name.


## A sorted copy of `cards`; the original is left as it was.
static func sorted(cards: Array) -> Array:
	var out: Array = cards.duplicate()
	out.sort_custom(less)
	return out


## True when `a` comes before `b`.
static func less(a: CardData, b: CardData) -> bool:
	return compare(a, b) < 0


## -1, 0 or 1. Zero means the two cards look the same on the face.
static func compare(a: CardData, b: CardData) -> int:
	var ka := _look_key(a)
	var kb := _look_key(b)
	for i in ka.size():
		if ka[i] < kb[i]:
			return -1
		if ka[i] > kb[i]:
			return 1
	return 0


## Everything the card's face draws, in the order it ranks: type, name, then the upgrade mark, the
## unplayable and memory marks, the cost, the school coin and its zone, Exhaust, and the three
## sentences of the face's words with the Passion total they add up to. A card's art is picked by its
## name, so the name already covers it.
static func _look_key(card: CardData) -> Array:
	var words := card.get_face_text()
	return [
		int(card.card_type),
		card.card_name,
		int(card.upgraded),
		int(card.unplayable),
		int(card.is_memory),
		int(card.x_cost),
		card.energy_cost,
		int(card.symbol_pole()),
		int(card.personality),
		int(card.exhaust),
		int(card.trick),
		int(card.retain),
		String(words["rules"]),
		String(words["passion"]),
		int(words["passion_total"]),
		String(words["trick"]),
	]
