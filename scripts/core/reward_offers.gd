class_name RewardOffers
## What a reward offers, apart from how the screen lays it out: how many cards a card reward shows and
## from which pool, the cards an event page offers by school, and the relics a relic reward shows. The
## reward screens ask for the offer here when they open and draw the answer; the same code answers a
## harness and a check with no screen loaded. Every offer draws from the loot stream.

## The cards a reward offers before anything widens it, and the relics a hallway relic reward shows.
const CARD_OFFER := 3
const RELIC_OFFER := 3


## How many cards an offer shows: the base, and one more with The Gracious worn.
static func card_count() -> int:
	return CARD_OFFER + RunManager.get_card_reward_bonus()


## A fight's card reward. A boss's gets the richer offer, a guaranteed rare + uncommon-or-better,
## instead of the tier-split hallway reward.
static func card_choices(is_boss: bool) -> Array[CardData]:
	var count := card_count()
	if is_boss:
		return CardPool.get_boss_reward_choices(RngManager.loot_rng, count)
	return CardPool.get_reward_choices(RngManager.loot_rng, count)


## The cards an event page offers. A tome choice biases them toward one school; otherwise it is a
## normal mixed reward. The Gracious adds one more option to whichever offer this is.
static func school_card_choices(school: StringName) -> Array[CardData]:
	var count := card_count()
	if school == &"primary":
		return CardPool.get_school_reward_choices(
			RngManager.loot_rng, CardData.PersonalityType.PRIMARY, count)
	elif school == &"secondary":
		return CardPool.get_school_reward_choices(
			RngManager.loot_rng, CardData.PersonalityType.SECONDARY, count)
	return CardPool.get_reward_choices(RngManager.loot_rng, count)


## A relic reward's relics: the boss pool for a boss, else three from the reward pool, never one the
## player carries.
static func relic_choices(is_boss: bool) -> Array[RelicData]:
	var owned := RunManager.get_owned_relic_names()
	if is_boss:
		return RelicPool.get_boss_reward_choices(RngManager.loot_rng, owned)
	return RelicPool.get_reward_choices(RngManager.loot_rng, RELIC_OFFER, owned)


## Whether a relic reward has anything to show. It answers by rolling the offer, which draws from the
## loot stream and keeps nothing: the relic screen then rolls its own. Asking costs that draw, and the
## game spends it, so a walk through these rules spends it too.
static func has_relic_offer(is_boss: bool) -> bool:
	return relic_choices(is_boss).size() > 0
