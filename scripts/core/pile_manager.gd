class_name PileManager
extends RefCounted
## Manages the four card piles during combat: draw, hand, discard, exhaust.
## Pure data operations: no signals. The CombatEngine handles events.

var draw_pile: Array[CardData] = []
var hand: Array[CardData] = []
var discard_pile: Array[CardData] = []
var exhaust_pile: Array[CardData] = []


## Copy the run's deck into the draw pile and shuffle.
func setup(deck: Array[CardData]) -> void:
	draw_pile.clear()
	hand.clear()
	discard_pile.clear()
	exhaust_pile.clear()
	for card in deck:
		draw_pile.append(card)
	shuffle_draw_pile()


func shuffle_draw_pile() -> void:
	RngManager.shuffle(draw_pile, RngManager.deck_rng)


## The most cards a hand holds. A draw into a full hand stops and the card stays on the draw
## pile; a card made or returned into a full hand goes to the discard instead. Every site that
## adds to the hand reads this one number.
const HAND_LIMIT := 7


func hand_full() -> bool:
	return hand.size() >= HAND_LIMIT


## True when a draw would find a card, from the draw pile or from a discard it could reshuffle.
func has_drawable() -> bool:
	return not draw_pile.is_empty() or not discard_pile.is_empty()


## Draw a single card. Reshuffles discard into draw if empty. A full hand takes nothing: the
## draw pile is left as it is and nothing is reshuffled for a draw that cannot land.
func draw_card() -> CardData:
	if hand_full():
		return null
	if draw_pile.is_empty():
		reshuffle_discard_into_draw()
	if draw_pile.is_empty():
		return null
	var card = draw_pile.pop_back()
	hand.append(card)
	return card


func draw_cards(count: int) -> Array[CardData]:
	var drawn: Array[CardData] = []
	for i in count:
		var card = draw_card()
		if card:
			drawn.append(card)
	return drawn


func discard_card(card: CardData) -> void:
	hand.erase(card)
	discard_pile.append(card)


func discard_hand() -> void:
	# Retained cards persist into the next turn; everything else goes to discard.
	var kept: Array[CardData] = []
	for card in hand:
		if card.retain:
			kept.append(card)
		else:
			discard_pile.append(card)
	hand.assign(kept)


func exhaust_card(card: CardData) -> void:
	hand.erase(card)
	exhaust_pile.append(card)


func reshuffle_discard_into_draw() -> void:
	draw_pile.append_array(discard_pile)
	discard_pile.clear()
	shuffle_draw_pile()


## Shuffles a card into the draw pile at a random position (deterministic via
## deck_rng). Used by enemies that pollute your deck mid-combat (Realm Shade's
## Corruption). The card is per-combat only; it never touches the run deck.
func add_card_to_draw(card: CardData) -> void:
	var pos = RngManager.deck_rng.randi_range(0, draw_pile.size())
	draw_pile.insert(pos, card)


## Drops a card onto the discard pile. Used by Anger-style self-replication
## (Inner Fire): the fresh copy waits in discard until the next reshuffle rather
## than immediately re-entering the draw pile.
func add_card_to_discard(card: CardData) -> void:
	discard_pile.append(card)
