class_name ShopStock
## What a shop stocks and what it charges, apart from how the stall is drawn: the cards, artifacts and
## provisions on offer, each one's price, the discount the worn titles give and what removing a card
## costs. The shop screen asks for the stock here when it opens and draws the answer; the same code
## answers a harness and a check with no screen loaded.

const CARD_REMOVE_COST := 50
const CARD_COUNT := 3
const RELIC_COUNT := 2
const CONSUMABLE_COUNT := 2
## Stacking cap for shop discounts from titles + future relics.
const SHOP_DISCOUNT_CAP := 50


## One shop's stock. Each price dictionary is keyed by the ware it prices.
class Stock:
	var cards: Array[CardData] = []
	var card_prices: Dictionary = {} # CardData -> int
	var relics: Array[RelicData] = []
	var relic_prices: Dictionary = {} # RelicData -> int
	## Consumables on offer: the shop's second source after events. Realm-fitting stock (a Camelot
	## shop sells Camelot's own items beside the generics), never combat drops.
	var consumables: Array[ConsumableData] = []
	var consumable_prices: Dictionary = {} # ConsumableData -> int


## Rolls a shop's stock on the loot stream: the cards and then each one's price, the artifacts and
## then each one's price, the provisions and then each one's price, in that order.
static func roll() -> Stock:
	var stock := Stock.new()
	var discount := discount_percent()
	# Realm-config economy knob: a "greedy court" realm marks prices up, a "common folk"
	# realm down. Applied to the base before the title discount so both compose.
	var price_mult: float = RunManager.realm_config.shop_price_mult

	stock.cards = CardPool.get_reward_choices(RngManager.loot_rng, CARD_COUNT)
	for card in stock.cards:
		var base := 50
		match card.rarity:
			CardData.CardRarity.COMMON:
				base = 40 + RngManager.loot_rng.randi_range(-5, 5)
			CardData.CardRarity.UNCOMMON:
				base = 60 + RngManager.loot_rng.randi_range(-5, 10)
			CardData.CardRarity.RARE:
				base = 90 + RngManager.loot_rng.randi_range(-5, 15)
		stock.card_prices[card] = apply_discount(int(round(base * price_mult)), discount)

	var owned = RunManager.get_owned_relic_names()
	stock.relics = RelicPool.get_reward_choices(RngManager.loot_rng, RELIC_COUNT, owned)
	for relic in stock.relics:
		var base := 110
		match relic.rarity:
			RelicData.RelicRarity.COMMON:
				base = 75 + RngManager.loot_rng.randi_range(-10, 10)
			RelicData.RelicRarity.UNCOMMON:
				base = 110 + RngManager.loot_rng.randi_range(-10, 15)
			RelicData.RelicRarity.RARE:
				base = 150 + RngManager.loot_rng.randi_range(-10, 20)
		stock.relic_prices[relic] = apply_discount(int(round(base * price_mult)), discount)

	# Provisions are rolled LAST, so adding them leaves the cards and relics a seed already
	# produced exactly as they were. Items the player already carries are not offered again.
	var held_ids: Array[StringName] = []
	for held in RunManager.consumables:
		held_ids.append(held.id)
	stock.consumables = ConsumablePool.get_shop_stock(
		RngManager.loot_rng, RunManager.current_realm_id, CONSUMABLE_COUNT, held_ids)
	for item in stock.consumables:
		stock.consumable_prices[item] = apply_discount(int(round(item.price * price_mult)), discount)
	return stock


## Aggregates discount from all sources (titles, future relics) and applies the
## stacking cap. Returns an integer percentage in [0, SHOP_DISCOUNT_CAP].
static func discount_percent() -> int:
	return capped_discount(RunManager.get_title_passive_total(TitleData.EffectType.SHOP_DISCOUNT_PERCENT))


## A discount total held to [0, SHOP_DISCOUNT_CAP].
static func capped_discount(total: int) -> int:
	return clampi(total, 0, SHOP_DISCOUNT_CAP)


## Applies a percentage discount to a base price. Floors result to a minimum of 1 gold
## so generosity never produces free items.
static func apply_discount(base: int, percent: int) -> int:
	if percent <= 0:
		return base
	return maxi(1, base - int(round(base * percent / 100.0)))


## The effective cost of removing a card, after discount.
static func removal_cost() -> int:
	return apply_discount(CARD_REMOVE_COST, discount_percent())
