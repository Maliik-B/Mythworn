extends Control
## Narrative event scene. Shows story text, player choices, consequences,
## and optional card reward / card removal follow-ups.

var event: EventData
var main_vbox: VBoxContainer
var info_label: Label
var desc_label: RichTextLabel  # the description of the stage being played
var choice_container: VBoxContainer
var follow_up_container: VBoxContainer

# The event's page: everything that has happened in it, in order, so a player can scroll back to the
# story and what they chose. Choices and follow-ups sit at its foot; each new part goes above them.
const STORY_PAST := Color(1, 1, 1, 0.68)  # what has been read steps back a little
const STORY_TEXT := Color(0.8, 0.78, 0.7)
const KEPT_CHOICE := Color(0.8, 0.55, 0.9)
const STORY_FADE_IN := 0.3
const STORY_SCROLL_LEAD := 24.0
const STORY_SCROLL_TIME := 0.35
var _title_label: Label
var _story_scroll: ScrollContainer
var _story: VBoxContainer
var _told: Array[Control] = []  # the parts told so far, oldest first
var _parts: Array[Dictionary] = []  # the same parts as words, carried across a fight
var _story_open := false  # false while the page is first laid out, so its opening does not fade in
## Whether the consumable the last choice offered went into the pack. False when the player
## met a full pack and left the new thing behind. Read by the effect summary.
var _consumable_taken := true
## The deck of the companion a choice would take, drawn full size along the foot of the page while the
## pointer (or focus) is on that choice. Built fresh on each look and freed when it goes.
const PEEK_GAP := 24.0
const PEEK_FOOT := 50.0  # the page's own bottom margin
var _peek_row: HBoxContainer
## The capture rig sets this: a staged hold plays itself instead of waiting for a player.
var set_piece_camera_holds := false


func _ready() -> void:
	# Realm-signature events are hand-authored and route through this same scene
	# via RunManager.pending_special_event. The flag is consumed here so that
	# subsequent regular event nodes pull from the normal pool again.
	var special := RunManager.pending_special_event
	if special != &"":
		event = _build_special_event(special)
		RunManager.pending_special_event = &""
		# A record site is an event the pool draws too: once shown here, it is not drawn again.
		if special in MapGenerator.RECORD_SITE_IDS:
			RunManager.note_event_seen(event)
	else:
		# Ordinary event node. A scripted beat may be pinned to this visit's ordinal (e.g.
		# Cass's intro as the guaranteed 2nd event); otherwise draw from the random pool.
		var scripted := RunManager.next_ordinary_event_script()
		if scripted != &"":
			event = _build_special_event(scripted)
		else:
			# Gate out the Campfire's cache-reveal when there's nowhere downstream to seat it
			# (see EventData.requires_treasure_payoff) so "follow the map" is never a dead choice.
			var map = RunManager.current_map
			var treasure_ok := map != null \
				and MapGenerator.has_treasure_payoff(map, map.current_node_id)
			event = EventPool.get_random_event_filtered(RngManager.event_rng, treasure_ok)
			RunManager.note_event_seen(event)
	_build_ui()
	# A fight in the middle of an event (the Reliquary's chapel beast) left its page for the stage
	# it returns to: what came before is told again, then this stage goes on under it.
	var carried: Dictionary = RunManager.event_story
	RunManager.event_story = {}
	var resumed: bool = special != &"" and carried.get("resume", &"") == special
	if resumed:
		for part in carried.get("parts", []):
			_tell_part(part)
		_dim_story()
		_tell_part({"kind": "rule"})
	desc_label = _tell_part({"kind": "text", "text": event.description})
	_story_open = true
	_show_choices()
	if resumed:
		_scroll_to(desc_label)
	AudioManager.play_music("rest")


## Build a hand-authored event by id. New ids should be added here, not to EventPool
## (the pool is for randomly-drawn narrative events; signature quests have unique
## map placement and shouldn't be in the random rotation).
func _build_special_event(id: StringName) -> EventData:
	match id:
		&"sword_in_stone":
			return _build_sword_in_stone_event()
		&"sword_guardian_won":
			return _build_sword_guardian_won_event()
		&"raider_plea":
			return _build_raider_plea_event()
		&"raider_ambush":
			return _build_raider_ambush_event()
		&"raider_victory":
			return _build_raider_victory_event()
		&"campfire_ambush":
			return _build_campfire_ambush_event()
		&"campfire_victory":
			return _build_campfire_victory_event()
		&"room_that_isnt":
			return _build_room_that_isnt_event()
		&"reliquary_struck":
			return _build_reliquary_struck_event()
		&"reliquary_won":
			return _build_reliquary_won_event()
		&"master_of_game":
			return _build_master_of_game_event()
		# The record site seated late in every act (MapGenerator._place_record_site): one of the
		# three pool events that can wake a forgotten relic, shown on the map so a run can route
		# to it. The pool keeps drawing them too.
		&"scriptorium":
			return EventPool._scriptorium()
		&"tourney":
			return EventPool._the_tourney()
		&"reliquary":
			return EventPool._reliquary()
		# Yggdrasil's edge, seated by MapGenerator._EDGE_LAYOUT.
		&"ygg_arrival":
			return _build_ygg_arrival_event()
		&"ygg_door":
			return _build_ygg_door_event()
		&"ygg_mound":
			return _build_ygg_mound_event()
		&"ygg_mound_broken":
			return _build_ygg_mound_after("The Mound Broken", "The ring is out of the mound. The dead are "
				+ "left disturbed, and the hall's folk will remember you as the one who broke it.")
		&"ygg_mound_given":
			return _build_ygg_mound_after("The Gift Left", "The gift stays on the stone, and the ring comes out.")
		_:
			push_warning("Unknown special event id: %s" % id)
			var drawn := EventPool.get_random_event(RngManager.event_rng)
			RunManager.note_event_seen(drawn)
			return drawn


# Yggdrasil's edge: a hall under the root, a debt, and three ways to pay it. Every line here is a
# draft for review, taken from the realm's proposal wherever it has the words. Nobody in this realm
# knows anything of another's trouble, and no line names how the keeper got here.

func _build_ygg_arrival_event() -> EventData:
	var e = EventData.new()
	e.event_name = "The Hall Under the Root"
	e.description = ("A root the size of a hall. Clay-white bark going patchy over grey, snow driving "
		+ "flat, a sun like the moon with the aurora behind it, and the golden cord staked out across "
		+ "the snow and vanishing.\n\nThe long hall's roofline under the root, snow on the turf, the "
		+ "door open on red hangings and painted pillars, and one shield hung by the door with the "
		+ "empty hook beside it where the second should hang.\n\nThe folk are whole and leaving. "
		+ "Nobody sent for you.")
	var go = EventData.EventChoice.new()
	go.text = "Go to the door."
	go.result_text = "You are a stranger at the door in the snow."
	e.choices.append(go)
	return e


func _build_ygg_door_event() -> EventData:
	var e = EventData.new()
	e.event_name = "The Door"
	e.description = ("Seat, fire and food are set before you without a question.\n\nThe hangings are "
		+ "losing their red, the long fire is low, turf shows sky over the benches, and a moon goes "
		+ "backwards round the wall-panelling.\n\nThe widow waits until you have eaten, then names "
		+ "the ring. The high seat stands empty by her word. The hall's oath-ring went into the mound "
		+ "on her husband's arm, and no oath holds without the ring, so no seat can be taken, no man "
		+ "bound, no guest sworn.\n\nA guest owes the hall one deed before leaving by the door. Bring "
		+ "the ring out of the mound. Her own men cannot: the barrow-dweller rises against his own "
		+ "blood and his own oath-men, and a guest is neither.")
	var go = EventData.EventChoice.new()
	go.text = "Go to the mound."
	go.result_text = "A þurs has sat down in the gateway since the snow, and the hall's men will not go near it."
	e.choices.append(go)
	return e


## Gift costs: placeholders for the balance pass.
const YGG_GIFT_GOLD := 60
const YGG_GIFT_HP := 10


func _build_ygg_mound_event() -> EventData:
	var e = EventData.new()
	e.event_name = "The Mound"
	e.description = ("The barrow in the snow, the stone over its door, and the three ways open to a "
		+ "stranger: break it, leave a gift on it, or turn back and swear.\n\nThe dead keep to their "
		+ "mounds and take what is left on them.")

	var force = EventData.EventChoice.new()
	force.text = "Break in and take the ring."
	force.starts_combat = &"haugbui_force"
	force.remembered = &"oath_ring_force"
	e.choices.append(force)

	var gold = EventData.EventChoice.new()
	gold.text = "Leave a gift on it: gold. (Lose %d Gold)" % YGG_GIFT_GOLD
	gold.gold_change = -YGG_GIFT_GOLD
	gold.starts_combat = &"haugbui_gift"
	gold.remembered = &"oath_ring_gift"
	e.choices.append(gold)

	var health = EventData.EventChoice.new()
	health.text = "Leave a gift on it: a measure of your health. (Lose %d HP)" % YGG_GIFT_HP
	health.hp_change = -YGG_GIFT_HP
	health.starts_combat = &"haugbui_gift"
	health.remembered = &"oath_ring_gift"
	e.choices.append(health)

	# The relic on offer is the last one picked up, so the option can name what it costs.
	if not RunManager.relics.is_empty():
		var kept: RelicData = RunManager.relics.back()
		var relic = EventData.EventChoice.new()
		relic.text = "Leave a gift on it: %s." % kept.relic_name
		relic.spends_relic = StringName(kept.relic_name)
		relic.starts_combat = &"haugbui_gift"
		relic.remembered = &"oath_ring_gift"
		e.choices.append(relic)

	var word = EventData.EventChoice.new()
	word.text = "Take nothing from the dead. Turn back and swear."
	word.result_text = ("You go back and swear the guest's oath on your own blade at the empty seat. "
		+ "The widow accepts it. The hall gets a sworn guest instead of its ring, and the seat stays empty.")
	word.awarded_title_id = &"guest_of_the_hall"
	word.remembered = &"oath_ring_word"
	e.choices.append(word)
	return e


## What follows the guardian, by force or by gift: the ring, and the debt paid.
func _build_ygg_mound_after(title: String, description: String) -> EventData:
	var e = EventData.new()
	e.event_name = title
	e.description = description
	var take = EventData.EventChoice.new()
	take.text = "Take the ring."
	take.result_text = "The debt is paid, and you leave by the door."
	take.granted_relic_id = &"The Oath-Ring"
	e.choices.append(take)
	return e


func _build_sword_in_stone_event() -> EventData:
	var e = EventData.new()
	e.event_name = "The Sword in the Stone"
	e.description = ("A blade stands in a block of worn granite, sunk to the hilt. Something is hunched "
		+ "over it, and it lifts its head as you come near. A champion, once. The surcoat is plain cloth "
		+ "now. Whatever was on it has gone, and the cloth has not faded so much as been let go of."
		+ "\n\nThere is nothing in his face. His eyes are open and no one is looking out of them. He "
		+ "does not so much stand as brace, like a man holding a door shut from the inside who has "
		+ "forgotten which side of it he is on. When you move, he moves. The snarl comes up out of him "
		+ "from a long way down.\n\nThe sword's hilt catches the light, then goes dull. The metal settles deeper "
		+ "into the stone, the way a hand draws back from a thing it will not touch. The blade has "
		+ "not chosen him. It has been waiting.")

	var fight = EventData.EventChoice.new()
	fight.text = "Face the beast."
	fight.starts_combat = &"sword_guardian"
	e.choices.append(fight)

	var walk = EventData.EventChoice.new()
	walk.text = "Leave it to its vigil. The blade is not worth dying for."
	walk.result_text = ("You step back into the trees. Behind you the beast settles over its stone "
		+ "again, guarding a thing that will never answer to it. The choice not to reach is also a "
		+ "kind of weight, and you find you can carry it.")
	walk.passion_change = 3
	# Leaving the sword is the one refusal that rules out the crown (it needs Excalibur), so
	# this is where Outlander is earned: mid-act, with the fights left to pay it.
	walk.awarded_title_id = &"outlander_of_camelot"
	walk.set_piece = &"excalibur_leave"
	e.choices.append(walk)

	return e


## The follow-up beat after the guardian falls. The corruption lifts, he names the
## boss's nature (a hint at Sir Caedmon's compelled will, pointing at the Act-2 Puppeteer),
## and Excalibur frees itself from the stone.
func _build_sword_guardian_won_event() -> EventData:
	var e = EventData.new()
	e.event_name = "The Beast Unmade"
	e.description = ("As the last blow lands, something comes back into the cloth of his surcoat, faint, "
		+ "a shape you could almost read. His eyes find you. For one borrowed breath a man is left where "
		+ "the beast was, clear-eyed and frightened.\n\n\"Caedmon.\" He gets the name out like it costs "
		+ "him. \"I went to face Sir Caedmon. I had put down better men than him. I thought it would "
		+ "be quick.\" A wet laugh. \"But he does not fight like a man. Halfway through, something "
		+ "took the reins of him. His guard just dropped. He came at me like a thing with no fear "
		+ "left, and no one behind the eyes. Whatever has hold of him, it does not care if the body "
		+ "breaks getting to you.\"\n\nHis hand finds your arm. \"That is how it took me. Through "
		+ "him. Through every wound he opened. Do not stand there trading blows with the puppet. Wear "
		+ "his own will down first, until the thing moving him has to show itself. Then you put the "
		+ "sword in that.\"\n\nHe sags back against the stone. \"The blade would not have me. Maybe it "
		+ "will have you.\" He goes still. Behind you the granite gives, with a sound like a long-held "
		+ "breath let go, and the sword shifts in its seat. It sits loose in the stone now, waiting to "
		+ "be taken.")

	var take = EventData.EventChoice.new()
	take.text = "Take up Excalibur."
	take.result_text = ("You close your hand on the grip and pull. Excalibur comes free surprisingly "
		+ "easily, sliding out of the stone. It settles into your hand, impossibly light. Already you "
		+ "can feel it will answer to how you hold it: as an edge, or as an eye.")
	take.granted_relic_id = &"Excalibur"
	take.awarded_title_id = &"swords_bearer"
	take.set_piece = &"excalibur_take"
	take.passion_change = 3
	e.choices.append(take)

	return e


# ============================================================
# RAIDER QUESTLINE (cross-map: plea arms a payoff node elsewhere)
# ============================================================

## The quest-giver plea. Looks like any event node on the map; accepting ARMS the payoff
## node (see EventChoice.arms_quest). Beast-and-bandit coded: a reiver the countryside calls
## the Boar. Helping is the keeper's guard dropping, so it nudges Passion toward Water (+),
## matching the tithe plea and the 8 base events' mercy convention. Medieval flavor.
func _build_raider_plea_event() -> EventData:
	var e = EventData.new()
	e.event_name = "The Road Past the Ford"
	e.description = ("You push through a last snarl of hedge and briar where the track gives "
		+ "out, and the land opens onto a village in the hollow below. It backs against the "
		+ "treeline. Even from the rise it has the look of a place that keeps its doors barred by "
		+ "daylight. A barn has burned down to its blackened frame. The well is boarded over. The "
		+ "few people who come out to meet you move with the stiffness of the newly "
		+ "hurt.\n\nA man with his arm in a sling does the talking. \"You'll have heard of the Boar, "
		+ "if you came through the weald.\" He says the name like it tastes bad. \"Was a reiver once, "
		+ "with a reiver's sense. Now he just takes, and burns what he can't carry, and laughs doing "
		+ "it. They started calling him the Boar for how he fights. It stuck.\"\n\nHe nods at the "
		+ "trees. \"They lair up the old drovers' road, past the ford. We can't move him. You've got a "
		+ "sword, and you're going that way regardless.\"")

	var accept = EventData.EventChoice.new()
	accept.text = "Follow the drovers' road. Put an end to the Boar."
	accept.result_text = ("You tell him you'll take the road past the ford. He doesn't thank you. "
		+ "He's past thanking people for things that haven't happened yet. But he draws you a map in "
		+ "the dirt with the point of a stick, and marks where the trees close in. Then he sends a boy "
		+ "running to the house for a covered cup, the last of the village's wine gone cloudy, with "
		+ "the green smell of monkshood steeped in it. \"They drink anything,\" he says. \"Leave it "
		+ "where they'll find it.\" He looks at the trees again. \"They'll hear you before you see "
		+ "them. They always do.\"")
	accept.grants_consumable = &"poisoned_chalice"
	accept.arms_quest = &"raiders"
	accept.passion_change = 3
	accept.standing_change = 8  # taking up the people's fight earns their regard
	e.choices.append(accept)

	var decline = EventData.EventChoice.new()
	decline.text = "The Boar is not your fight. Take another road."
	decline.result_text = ("You tell him it isn't yours to settle, and his face doesn't change, "
		+ "because he expected nothing else. You take a road that bends away from the ford. For a "
		+ "while you can still smell the wet char of the barn on the wind. Then you can't.")
	decline.passion_change = -2
	decline.standing_change = -5  # refusing the raided village's plea costs you with the people
	e.choices.append(decline)

	return e


## The payoff node, armed. The keeper has tracked the band to its lair; the fight is the
## scripted raider band (The Boar + two Weald Raiders). Victory routes to the reward beat.
func _build_raider_ambush_event() -> EventData:
	var e = EventData.new()
	e.event_name = "The Lair Past the Ford"
	e.description = ("The drovers' road narrows until the trees meet overhead and the daylight goes "
		+ "green and thin. The man was right: you hear them first. A whistle, passed from one side of "
		+ "the track to the other, then the brush moving the way brush doesn't.\n\nThey come out onto "
		+ "the road ahead of you, unhurried, a handful of them with the wood at their backs. The big "
		+ "one in the middle doesn't carry himself like a man expecting trouble. He carries himself "
		+ "like he is the trouble. When he sees the sword, he grins, and it is not a nice thing to "
		+ "watch.")

	var fight = EventData.EventChoice.new()
	fight.text = "Draw, and make an end of it."
	fight.starts_combat = &"raider_band"
	e.choices.append(fight)

	# The chalice delivered: the cup the village sent with you is set where they will find it,
	# and every raider opens the fight with Poison. Disabled with "(Need: The Poisoned Chalice)"
	# for a keeper who dropped it, or never took it, so the road not carried is visible.
	var cup = EventData.EventChoice.new()
	cup.text = "Set the village's cup where they will find it, then draw."
	cup.requires_consumable = &"poisoned_chalice"
	cup.spends_consumable = &"poisoned_chalice"
	cup.starts_combat = &"raider_band_poisoned"
	e.choices.append(cup)

	return e


## The reward beat after the band falls. Pledge-agnostic: an immediate heal (the village binds
## your wounds) plus Blooded Edge (the one good thing they had left to give). Marking the quest
## complete here stops any re-trigger; the grant itself happens on the choice.
func _build_raider_victory_event() -> EventData:
	RunManager.complete_quest(&"raiders")

	var e = EventData.new()
	e.event_name = "What the Village Had Left"
	e.description = ("It ends the way these things end: all at once, and then quiet. The Boar is the "
		+ "last down, and he goes hard, swearing at you through the blood as though the insult is that "
		+ "it was you and not someone grander.\n\nBy the time you walk back, the smell of the burned "
		+ "barn has people out of their doors to meet you. The man with the sling comes out last, and "
		+ "slowest, and looks a long while at the road behind you before he looks at you. Whatever he "
		+ "sees there is enough. They feed you, and bind what needs binding, and press on you the one "
		+ "good thing they had left to give.")

	var take = EventData.EventChoice.new()
	take.text = "Take what the village offers."
	take.result_text = ("It is an old campaigner's knife, kept oiled through everything. \"First "
		+ "cut's the one that counts,\" the man says, closing your hand around it. \"He taught me "
		+ "that. Before the Boar got him.\" The edge of it seems to find the gap in a guard on its "
		+ "own.")
	take.hp_change = maxi(1, int(round(RunManager.max_hp * 0.28)))
	take.granted_relic_id = &"Blooded Edge"
	take.passion_change = 2
	e.choices.append(take)

	return e


# ============================================================
# CAMPFIRE TREASURE (a random fire exposes a cache down the road)
# ============================================================

## The treasure payoff, armed. The dead campers' map led here: the barrow the warden came out
## of, and the cache they hid before they ran. Reaching for the gold rouses him. Victory routes
## to the reward beat. Fight-only, like the raider ambush: the player armed this knowingly and
## pathed to it, so there's no back-out at the cache.
func _build_campfire_ambush_event() -> EventData:
	var e = EventData.new()
	e.event_name = "The Cache on the Road"
	e.description = ("The map runs out at a fork where a cairn of grave-stones has been pulled "
		+ "half apart. The cache is where the journal promised: oilcloth bundles wedged under the "
		+ "stones, heavy with a lord's buried wealth. You have a hand on the first of them when the "
		+ "cold comes up out of the ground.\n\nHe was a knight once, laid here with his hoard the "
		+ "old way, and he has not stayed laid. The name that was cut on the barrow stone is gone, "
		+ "and so is whatever was on his shield; the gilt on his grave-mail has gone the dull of "
		+ "brass. He does not speak. He simply stands between you and a hoard he could not tell you "
		+ "whose it was, the way he has stood since before the road had a name.")

	var fight = EventData.EventChoice.new()
	fight.text = "Take the hoard. Put him back in the ground."
	fight.starts_combat = &"barrow_warden"
	e.choices.append(fight)

	return e


## The reward beat after the warden falls. The cache is the payoff: a purse of the lord's buried
## wealth (extra gold) and the warden's own grave-mail (Barrow-Warden's Mail). Marking the quest
## complete here stops any re-trigger; the grants happen on the choice.
func _build_campfire_victory_event() -> EventData:
	RunManager.complete_quest(&"campfire")

	var e = EventData.new()
	e.event_name = "What the Barrow Kept"
	e.description = ("He comes apart the way old things do, all at once, the cold going out of "
		+ "him, the grave-mail folding empty to the road. For a breath the barrow is only a barrow "
		+ "again, and the quiet is enormous.\n\nThe cache is where the dead men left it. The lord's "
		+ "wealth is real, and heavier than it looks. And the mail the warden wore has come away "
		+ "from him whole, the grave-cold still in it, fitted for a body about your size.")

	var take = EventData.EventChoice.new()
	take.text = "Take the hoard and the mail."
	take.result_text = ("You load the coin into your pack until the seams complain, and work "
		+ "yourself into the grave-mail. It settles cold against you and never warms, but little "
		+ "gets through it, and it is yours now, not his.")
	take.gold_change = 55
	take.granted_relic_id = &"Barrow-Warden's Mail"
	e.choices.append(take)

	return e


## Seats the Campfire treasure at a node downstream of the player, then arms the quest so the
## payoff reveals on the next return to the map. The event-selection gate already confirmed a
## candidate exists, so the pick normally succeeds; if it fails anyway the quest is left unarmed
## rather than marking a node that can't be reached. event_rng keeps the pick run-seed-stable.
func _arm_campfire_treasure() -> void:
	var map = RunManager.current_map
	if map == null:
		return
	var payoff_id := MapGenerator.pick_treasure_payoff(map, map.current_node_id, RngManager.event_rng)
	if payoff_id == -1:
		return
	map.nodes[payoff_id].quest_payoff_id = &"campfire"
	RunManager.arm_quest(&"campfire")


## The Room That Isn't: introduces Cass (Anomalies). Scheduled as the player's 2nd event
## (RunManager.scripted_event_schedule, set in start_run). A space that's wrong in a way that
## ISN'T the usual rot: a corridor longer inside than out, a window on a sky that isn't
## Camelot's. Stepping through is Proposal A: a deterministic trade, seen going in: a glimpse
## of a lost home (the memory card "The House That Was") for a cut of HP that the seeing takes.
## Cass names Anomalies and Fable without explaining what an anomaly is, and the lost home is
## only glimpsed. Her voice: flat, unimpressed, already tired of you being here.
func _build_room_that_isnt_event() -> EventData:
	var e = EventData.new()
	e.event_name = "The Room That Isn't"
	e.description = ("The corridor runs longer than the building it's in. You counted the windows "
		+ "from the yard, and there were four. In here there are seven, and the light coming through "
		+ "the last one is the wrong color for the hour, the wrong color for the season, maybe the "
		+ "wrong color for anywhere you've stood under a sky.\n\nThis isn't the rot. You know the rot "
		+ "by now, the shields gone plain, the faces with no one behind them, the grey. This is "
		+ "something else. Clean, and quiet, and wrong the way a word repeated too many times stops "
		+ "being a word.\n\nA woman is already there, leaning in a doorway that opens onto a room you "
		+ "are fairly sure the corridor does not have space for. She doesn't look up from her notes. "
		+ "\"Cass. Anomalies.\" She says it the way you'd say a department, because it is one. \"You're "
		+ "the one they sent for the sword. This isn't your file. It's mine.\" She finally looks at "
		+ "you, and something in your face makes her put the notes down. \"...you feel it pulling, "
		+ "don't you. Of course you do. Don't.\"")

	# Proposal A: the deterministic trade, cost shown up front. The glimpse of home grants the
	# memory card; the seeing takes a cut of HP. Cass warns you off, and lets you choose anyway.
	var step = EventData.EventChoice.new()
	step.text = "Step through the door that shouldn't fit. (Lose 8 HP)"
	step.result_text = ("Cass says your name once, flatly. The one you gave yourself. She "
		+ "doesn't try to stop you with her hands. You step through, and for a moment you are "
		+ "somewhere with a low roof and a particular light and the sense of a room you knew the "
		+ "shape of without looking. You can't keep it. It goes the way they all go. But your hands "
		+ "remember the shape of a door, and you come back carrying that much. It costs you. The "
		+ "seeing always costs something. Cass watches you sway and says, not unkindly, \"I told "
		+ "you.\" She writes something down. \"They never listen. I don't know why I still say it.\"")
	step.hp_change = -8
	step.granted_card_id = &"house_that_was"
	e.choices.append(step)

	# Look, don't cross: a smaller taste: the longing without the wound. A Passion nudge, no card.
	var look = EventData.EventChoice.new()
	look.text = "Stand at the threshold and only look."
	look.result_text = ("You stop at the edge of it and let yourself look and no further. It's "
		+ "enough to ache and not enough to keep. After a while the wrongness of the light stops "
		+ "feeling like an invitation and starts feeling like weather, and you can turn away from "
		+ "weather. Cass nods, once, like you passed something she doesn't bother grading out loud.")
	look.passion_change = 5
	e.choices.append(look)

	# The safe read: let her walk you out. Nothing gained, nothing lost; she's plainly relieved.
	var leave = EventData.EventChoice.new()
	leave.text = "Let Cass walk you back out."
	leave.result_text = ("\"Smart,\" she says, and means it, and walks you back down a corridor "
		+ "that takes fewer steps to leave than it did to enter. At the door she almost says "
		+ "something else, decides against it, and goes back to her notes. Behind you the room does "
		+ "whatever the room does when no one is looking at it.")
	e.choices.append(leave)

	return e


## The Reliquary, stage 2: struck at the lychgate (the HP cost rode the entry choice), a
## memory of a Fable colleague surfaces and starts to fade. The hold-or-stay choice. Reached
## via the entry event's next_event_id. The colleague is Neve (Dispatch, the run-start send-off
## liaison), remembered plainly as a coworker.
func _build_reliquary_struck_event() -> EventData:
	var e = EventData.new()
	e.event_name = "The Reliquary"
	e.description = ("The thing the chapel gives you is a memory, and it is not of home. It is the "
		+ "office. Fable, the ordinary grind of it, and Neve. Dispatch. The kit she always packs "
		+ "too carefully, the way she holds it a second longer than she needs to before she lets "
		+ "you take it. You can see her clearly. The line she gets between her eyes. The thing she "
		+ "is always saying that you'd stopped hearing. Come back in one piece. You're bad at that."
		+ "\n\nThen she begins to go. Not torn away. Just thinning at the edges while you reach for "
		+ "her, the way your oldest memories go, the way a whole home once went. You know this "
		+ "exactly. You can feel how much of her is left, and how fast, and that if you do nothing "
		+ "there will shortly have been no one there at all.")

	# Hold and leave: keep the memory, abandon the chapel, apologize. No fight, no title, a
	# quiet, dignified out. You keep what matters to you; you just don't fight for more.
	var hold = EventData.EventChoice.new()
	hold.text = "Hold the feeling. Let the chapel keep the rest, and go."
	hold.result_text = ("You stop reaching. You hold still and just have her, the whole shape of "
		+ "her, for as long as it lasts, and you don't fight the chapel for anything past that. "
		+ "Her face stays. Worn at the edges, but yours. On the way out you put a hand flat on the "
		+ "grey door. \"I'm sorry,\" you tell it, and you're not sure for what. For leaving it like "
		+ "this, maybe. It doesn't answer. The stoup in the porch has a little holy water standing in "
		+ "it, and you fill a flask from it on the way past, because it is there and because "
		+ "something ought to be taken out of a place that has taken that much. It is colder than "
		+ "it should be. You take the road with one more face kept than you came with, and a "
		+ "chapel at your back that you did not save.")
	hold.grants_consumable = &"relic_water"
	hold.passion_change = 5
	e.choices.append(hold)

	# Stay in contact: more damage (clamped to leave 1 HP), and the chapel's held memory tears
	# itself off the walls to make you stop. Launches the chapel-beast fight -> reliquary_won.
	var stay = EventData.EventChoice.new()
	stay.text = "Don't let her fade. Hold on, whatever it costs. (Lose 6 HP)"
	stay.hp_change = -6
	stay.starts_combat = &"chapel_beast"
	e.choices.append(stay)

	# A keeper carrying a forgotten relic can give the chapel the memory it wants for the one the
	# thing has lost: one option per dormant relic held, none when none is carried. The cost is
	# the hold and the fight, which is to say her. The chapel's trade, taken at its word.
	for relic in RunManager.get_forgotten_relics():
		var trade = EventData.EventChoice.new()
		trade.text = "Let her go. Hold up %s instead, and let the chapel have its trade." % relic.short_name
		trade.result_text = ("You stop reaching for her and hold the thing up instead, and the chapel "
			+ "takes what it takes. She goes the way the oldest things go, without a sound, and "
			+ "you will not be able to say afterward what the line between her eyes looked like. "
			+ "In your hands the thing you carried comes back to itself. " + relic.wake_line
			+ " You go out past the stoup without filling anything. The chapel is at your back "
			+ "with its memory, and the thing in your hand has its own, and you are short one.")
		trade.wakes_relic = StringName(relic.relic_name)
		e.choices.append(trade)

	return e


## The Reliquary, stage 3: the beast is unmade and the memory held. Reached only by winning the
## chapel-beast fight (pending_special_event after victory). The payoff: a heal, a Passion lift,
## The Thurible relic (the censer toggle, replacing the old Vigil Candle), and The Unfading title
## (the first card you play each combat returns to your hand: a thing you spend that refuses to
## be spent, for having refused to let a memory go). The Compassionate is the Last Cart Out's.
func _build_reliquary_won_event() -> EventData:
	var e = EventData.new()
	e.event_name = "The Reliquary"
	e.description = ("The shape comes apart the way glass finds its own cracks, all at once and "
		+ "then still. What tore off the walls is back to being walls: dim glass, grey gold, a "
		+ "saint worn faceless by weather and years. The chapel is only a chapel again.\n\nAnd the "
		+ "memory you would not let go of is still there. Whole. Clear. The kit, the saying, her "
		+ "face. You held on and it held. In the quiet the reliquary gives you one thing more, the "
		+ "way a place gives you something when you've paid it enough mind to be owed.")

	var take = EventData.EventChoice.new()
	take.text = "Take what the chapel leaves you, and go."
	take.result_text = ("It is a censer, a small chapel thurible of brass gone dark, its chain "
		+ "kinked from a lifetime of being swung, a coal still sleeping in its throat. When you "
		+ "lift it the thing swings on its own, and a thread of old incense lets go, and something "
		+ "in you tips with it, toward heat or toward quiet, depending on how you hold your hand. "
		+ "It steadies you to carry it, the way a kept rhythm steadies you. You go out through the "
		+ "lychgate lighter than you came, carrying a face, a slow-swinging weight, and the "
		+ "particular ache of having refused to let a thing be forgotten.")
	take.hp_change = maxi(1, int(round(RunManager.max_hp * 0.25)))
	take.passion_change = 5
	take.granted_relic_id = &"The Thurible"
	take.awarded_title_id = &"the_unfading"
	e.choices.append(take)

	return e


## The Master of Game: the huntsman's node, seated once a map by MapGenerator. His lord rode out
## with the rest and did not come back, and he sells the lord's animals to someone who will feed
## them. Every animal the keeper does not already have is a priced option (75 gold, flat: the
## choice is identity, not value; gold_change disables what you cannot afford), a new one replaces
## the old, which stays with him and is fed, and leaving them with him costs nothing. One
## companion a run; the Tiltyard's hound is the other way to one. Stage-free: a lord who rode out
## in the spring is any stage of the fall.
func _build_master_of_game_event() -> EventData:
	var e = EventData.new()
	e.event_name = "The Master of Game"
	e.description = ("The lodge sits where the forest road leaves the fields, and the kennels behind "
		+ "it are still full. A man is feeding them. He is the lord's master of game, by the coat and "
		+ "the horn at his hip, and his lord went up the king's road in the spring with the rest and "
		+ "has not come back down it. So he feeds the hounds and the mews and the warren out of what "
		+ "the lord left, and that will not see the winter out, and he knows it.\n\nHe does not ask "
		+ "who you are. He looks at your hands and your boots. \"They want working,\" he says, of the "
		+ "animals, \"and I am one man, and he is not coming back.\" He will sell to anyone who will "
		+ "feed them. Seventy-five, each, and he does not haggle, because the price was never the "
		+ "point of it.")

	var held := RunManager.get_pet()
	var stays := ""
	if held != null:
		stays = (" %s you came with goes to him, and he takes it without a word, and that is "
			+ "settled. He will see it fed.") % held.display_name

	if held == null or held.id != &"hound":
		var hound = EventData.EventChoice.new()
		hound.text = "Take the hound. (%d gold)" % PetPool.COMPANION_PRICE
		hound.result_text = ("He whistles one out of the kennel, a lean hound grey in the muzzle, "
			+ "and it comes to your hand as though it has been waiting for exactly this. \"That one "
			+ "knows the work,\" he says. He does not say goodbye to it. He goes back to the "
			+ "feeding. At the gate the hound looks back once, and then does not again." + stays)
		hound.gold_change = -PetPool.COMPANION_PRICE
		hound.grants_pet = &"hound"
		e.choices.append(hound)

	if held == null or held.id != &"hawk":
		var hawk = EventData.EventChoice.new()
		hawk.text = "Take the hawk. (%d gold)" % PetPool.COMPANION_PRICE
		hawk.result_text = ("He brings the peregrine out of the mews hooded and sets her on your "
			+ "fist, and shows you the jesses, and unhoods her. She looks at you the way they look "
			+ "at everything, as though you were a long way down. \"She'll wait on for a man who "
			+ "stands still,\" he says. \"Stand still.\"" + stays)
		hawk.gold_change = -PetPool.COMPANION_PRICE
		hawk.grants_pet = &"hawk"
		e.choices.append(hawk)

	if held == null or held.id != &"ferret":
		var ferret = EventData.EventChoice.new()
		ferret.text = "Take the ferret. (%d gold)" % PetPool.COMPANION_PRICE
		ferret.result_text = ("He reaches into a box by the door and comes out with a ferret, long "
			+ "and pale and already trying to go down his sleeve, and puts it in your hands, where "
			+ "it tries to go down yours. \"Keep it fed and it will keep you fed,\" he says, \"and "
			+ "keep your fingers out of the way of it.\" It is a smaller thing than the others, and "
			+ "he charges you the same, and does not explain." + stays)
		ferret.gold_change = -PetPool.COMPANION_PRICE
		ferret.grants_pet = &"ferret"
		e.choices.append(ferret)

	var leave = EventData.EventChoice.new()
	leave.text = "Leave them with him. They are fed."
	leave.result_text = ("You leave him to it. He does not argue, and he does not thank you for the "
		+ "consideration, because it was not for him. Behind you the kennel sets up a noise, and "
		+ "stops, and then the only sound is a man working through a stack of feeding in the order "
		+ "he has always done it in.")
	e.choices.append(leave)
	return e


# ============================================================
# UI
# ============================================================

func _build_ui() -> void:
	var bg = ColorRect.new()
	bg.color = Color(0.09, 0.05, 0.14)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Moody vignette for events
	var vignette = ColorRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat = ShaderMaterial.new()
	var shader = Shader.new()
	shader.code = """
shader_type canvas_item;
void fragment() {
	vec2 uv = UV - 0.5;
	float dist = length(uv) * 1.5;
	float vig = smoothstep(0.2, 1.0, dist);
	COLOR = vec4(0.02, 0.0, 0.04, vig * 0.6);
}
"""
	mat.shader = shader
	vignette.material = mat
	add_child(vignette)

	var margin = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 80)
	margin.add_theme_constant_override("margin_right", 80)
	margin.add_theme_constant_override("margin_top", 50)
	margin.add_theme_constant_override("margin_bottom", 50)
	add_child(margin)

	main_vbox = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 20)
	margin.add_child(main_vbox)

	# Title
	_title_label = Label.new()
	_title_label.text = event.event_name
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 34)
	_title_label.add_theme_color_override("font_color", Color(0.8, 0.55, 0.9))
	main_vbox.add_child(_title_label)

	# HP / Gold bar, fixed above the page with the map peek, so they stay put while it scrolls.
	info_label = Label.new()
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.add_theme_font_size_override("font_size", 18)
	info_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	main_vbox.add_child(info_label)
	_update_info()

	# Unobtrusive read-only map peek, stays available through the whole event and
	# never consumes it.
	var map_row = HBoxContainer.new()
	map_row.alignment = BoxContainer.ALIGNMENT_CENTER
	main_vbox.add_child(map_row)
	var map_btn = Button.new()
	map_btn.text = "View Map"
	map_btn.custom_minimum_size = Vector2(150, 34)
	map_btn.add_theme_font_size_override("font_size", 14)
	map_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	map_btn.pressed.connect(_on_view_map)
	map_row.add_child(map_btn)

	# The page: the story told so far, then the choices and the follow-ups at its foot.
	_story_scroll = ScrollContainer.new()
	_story_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_story_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_vbox.add_child(_story_scroll)
	_story = VBoxContainer.new()
	_story.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_story.add_theme_constant_override("separation", 18)
	_story_scroll.add_child(_story)

	# Choice buttons container
	choice_container = VBoxContainer.new()
	choice_container.add_theme_constant_override("separation", 12)
	_story.add_child(choice_container)

	# Follow-up area (card reward / removal)
	follow_up_container = VBoxContainer.new()
	follow_up_container.add_theme_constant_override("separation", 14)
	follow_up_container.visible = false
	_story.add_child(follow_up_container)


# ============================================================
# THE PAGE
# ============================================================

## Adds one part of the story above the choices: a paragraph, the choice that was taken, an effect
## summary, or the rule between two stages. Recorded as words too, so a fight can carry the page.
## Once the page is open, a new part fades in where it lands.
func _tell_part(part: Dictionary) -> Control:
	var node: Control
	match part.get("kind", ""):
		"text":
			var para := RichTextLabel.new()
			para.text = part["text"]
			para.bbcode_enabled = false
			para.fit_content = true
			para.scroll_active = false
			para.add_theme_font_size_override("normal_font_size", 18)
			para.add_theme_color_override("default_color", STORY_TEXT)
			node = para
		"choice":
			node = _kept_choice(part["text"])
		"summary":
			var summary := Label.new()
			summary.text = part["text"]
			summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			summary.add_theme_font_size_override("font_size", 20)
			summary.add_theme_color_override("font_color", Color(0.9, 0.8, 0.4))
			node = summary
		_:
			var row := CenterContainer.new()
			var rule := ColorRect.new()
			rule.color = Color(KEPT_CHOICE, 0.35)
			rule.custom_minimum_size = Vector2(520, 1)
			row.add_child(rule)
			node = row
	_story.add_child(node)
	_story.move_child(node, choice_container.get_index())
	_told.append(node)
	_parts.append(part)
	if _story_open:
		node.modulate.a = 0.0
		create_tween().tween_property(node, "modulate:a", 1.0, STORY_FADE_IN)
	return node


## The choice that was taken, kept in the flow: a lilac rule down its left and the words bright.
func _kept_choice(text: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.set_meta("kept", true)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_width_left = 3
	style.border_color = KEPT_CHOICE
	style.content_margin_left = 18
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", style)
	var words := Label.new()
	words.text = "▸ " + text
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_font_size_override("font_size", 17)
	words.add_theme_color_override("font_color", KEPT_CHOICE)
	panel.add_child(words)
	return panel


## What has been read steps back a little, so the newest part stands out. The choices taken stay
## bright: they are the page's spine.
func _dim_story() -> void:
	for node in _told:
		if not node.has_meta("kept"):
			node.self_modulate = STORY_PAST


## Brings a part near the top of the page, once the page has laid out the words just added. Short of
## the page's end, so a page that fits does not move at all.
func _scroll_to(node: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(node) or not is_instance_valid(_story_scroll):
		return
	var bar := _story_scroll.get_v_scroll_bar()
	var target := clampf(node.position.y - STORY_SCROLL_LEAD, 0.0, maxf(0.0, bar.max_value - bar.page))
	create_tween().tween_property(_story_scroll, "scroll_vertical", int(target), STORY_SCROLL_TIME)


func _update_info() -> void:
	info_label.text = "HP: %d / %d    Gold: %d" % [
		RunManager.current_hp, RunManager.max_hp, RunManager.gold]


func _on_view_map() -> void:
	MapPreviewOverlay.open(self)


# ============================================================
# CHOICES
# ============================================================

func _show_choices() -> void:
	choice_container.visible = true
	for i in event.choices.size():
		var choice = event.choices[i]
		var btn = _make_choice_button(choice, i)
		# Disable choices the player can't afford
		if choice.gold_change < 0 and RunManager.gold < -choice.gold_change:
			btn.disabled = true
			btn.text += " (Not enough gold)"
			btn.mouse_default_cursor_shape = Control.CURSOR_ARROW
		# Favor gate: a faction-aligned option the opposed/neutral player can see but not take.
		# Same option styling as any other, just disabled with the requirement appended.
		elif choice.requires_favor == &"folk" and not RunManager.has_folk_favor():
			btn.disabled = true
			btn.text += " (Need: Favor of the People)"
			btn.mouse_default_cursor_shape = Control.CURSOR_ARROW
		elif choice.requires_favor == &"court" and not RunManager.has_court_favor():
			btn.disabled = true
			btn.text += " (Need: Favor of the Court)"
			btn.mouse_default_cursor_shape = Control.CURSOR_ARROW
		# Pack gate: an option that wants an item the player is not carrying (the raider lair's
		# chalice) shows what it would have taken, the way a favor gate shows its faction.
		elif choice.requires_consumable != &"" and not RunManager.has_consumable(choice.requires_consumable):
			var needed := ConsumablePool.get_consumable(choice.requires_consumable)
			btn.disabled = true
			btn.text += " (Need: %s)" % (needed.display_name if needed else "an item")
			btn.mouse_default_cursor_shape = Control.CURSOR_ARROW
		# Relic gate: the relic is the key and the site is the lock, shown the same way.
		elif choice.requires_relic != &"" and not RunManager.has_relic(String(choice.requires_relic)):
			btn.disabled = true
			btn.text += " (Need: %s)" % choice.requires_relic
			btn.mouse_default_cursor_shape = Control.CURSOR_ARROW
		choice_container.add_child(btn)


func _make_choice_button(choice: EventData.EventChoice, index: int) -> Button:
	var btn = Button.new()
	btn.text = "[%d] %s" % [index + 1, choice.text]
	btn.custom_minimum_size = Vector2(0, 50)
	btn.add_theme_font_size_override("font_size", 17)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var style = StyleBoxFlat.new()
	style.set_corner_radius_all(8)
	style.set_border_width_all(2)
	style.bg_color = Color(0.14, 0.11, 0.2)
	style.border_color = Color(0.55, 0.4, 0.7)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	btn.add_theme_stylebox_override("normal", style)

	var hover_style = style.duplicate()
	hover_style.bg_color = Color(0.22, 0.16, 0.3)
	hover_style.border_color = Color(0.8, 0.55, 0.9)
	btn.add_theme_stylebox_override("hover", hover_style)

	var pressed_style = style.duplicate()
	pressed_style.bg_color = Color(0.1, 0.07, 0.14)
	btn.add_theme_stylebox_override("pressed", pressed_style)

	var disabled_style = style.duplicate()
	disabled_style.bg_color = Color(0.14, 0.11, 0.2)
	disabled_style.border_color = Color(0.3, 0.3, 0.3)
	btn.add_theme_stylebox_override("disabled", disabled_style)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	btn.pressed.connect(_on_choice_selected.bind(index))
	if choice.grants_pet != &"":
		btn.mouse_entered.connect(_peek_pet_deck.bind(choice.grants_pet))
		btn.focus_entered.connect(_peek_pet_deck.bind(choice.grants_pet))
		btn.mouse_exited.connect(_clear_pet_deck)
		btn.focus_exited.connect(_clear_pet_deck)
	return btn


## Shows the cards a companion brings, so the choice that takes it is made knowing them. They sit in
## the empty foot of the page, under the choices, and take no part in what the pointer does.
func _peek_pet_deck(pet_id: StringName) -> void:
	_clear_pet_deck()
	if _peek_row == null:
		_peek_row = HBoxContainer.new()
		_peek_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_peek_row.alignment = BoxContainer.ALIGNMENT_CENTER
		_peek_row.add_theme_constant_override("separation", int(PEEK_GAP))
		_peek_row.anchor_left = 0.0
		_peek_row.anchor_right = 1.0
		_peek_row.anchor_top = 1.0
		_peek_row.anchor_bottom = 1.0
		_peek_row.offset_left = 80.0
		_peek_row.offset_right = -80.0
		_peek_row.offset_bottom = -PEEK_FOOT
		_peek_row.offset_top = -PEEK_FOOT - CardFace.SIZE.y
		add_child(_peek_row)
	for card in PetPool.build_cards(pet_id):
		var face := CardFace.build(card, null, CardSigil.build(card))
		_ignore_mouse_recursive(face)
		_peek_row.add_child(face)


func _clear_pet_deck() -> void:
	if _peek_row == null:
		return
	for face in _peek_row.get_children():
		_peek_row.remove_child(face)
		face.queue_free()


func _on_choice_selected(index: int) -> void:
	AudioManager.play_sfx("button_click")
	_clear_pet_deck()
	var choice = event.choices[index]

	# A choice can launch a scripted fight instead of resolving in-scene (the
	# Sword-in-the-Stone guardian). Combat victory routes to the follow-up beat.
	if choice.starts_combat != &"":
		# A pre-fight HP cost (The Reliquary: staying in contact wounds you before the
		# beast reforms). Applied here since the combat launch skips _apply_effects, and
		# clamped to leave 1 HP; the fight is the real threat, not the reach.
		if choice.hp_change < 0:
			RunManager.current_hp = maxi(1, RunManager.current_hp + choice.hp_change)
		# A quest item delivered at the fight (the chalice left for the raiders) is spent
		# here for the same reason: the launch skips _apply_effects.
		if choice.spends_consumable != &"":
			RunManager.spend_consumable_by_id(choice.spends_consumable)
		# So is a gift left before a fight, and what the realm remembers of it.
		if choice.gold_change < 0:
			RunManager.gold = maxi(0, RunManager.gold + choice.gold_change)
		if choice.spends_relic != &"":
			RunManager.remove_relic(choice.spends_relic)
		if choice.remembered != &"":
			RunManager.remember_in_realm(choice.remembered)
		# The page goes with the fight to the stage it returns to, ending on the choice that started it.
		_take_choice(choice)
		_start_event_combat(choice.starts_combat)
		_carry_story_into_fight()
		return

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

	# A consumable grant resolves BEFORE the result shows: with both pack slots full the player
	# must leave something behind, and the summary below has to say what actually happened.
	_consumable_taken = true
	if choice.grants_consumable != &"":
		_consumable_taken = await _grant_consumable(choice.grants_consumable)

	# A staged moment covers the scene while everything below lands under it, so when the stage
	# lifts the result is already standing there. Its toast waits for the map.
	_open_set_piece(choice)

	_apply_effects(choice)

	# The result goes on the page under the choice that was taken, the story above it kept.
	var kept := _take_choice(choice)
	if choice.result_text != "":
		_tell_part({"kind": "text", "text": choice.result_text})
	_update_info()
	_show_effect_summary(choice)
	_scroll_to(kept)

	# Check if player died from event effects
	if RunManager.current_hp <= 0:
		_show_game_over()
		return

	# Handle follow-ups
	if choice.card_reward:
		_show_card_reward(choice.card_reward_school)
	elif choice.remove_card:
		_show_card_removal()
	elif choice.next_event_id != &"":
		# A multi-stage event: the next authored beat goes on under this outcome (The
		# Reliquary's warned -> struck -> fight chain).
		_show_next_beat(choice.next_event_id)
	else:
		_show_done()


## Leaves the page for the stage the fight returns to (the id the fight set), so that stage opens on
## the story so far. A fight that returns to no event carries nothing.
func _carry_story_into_fight() -> void:
	if RunManager.pending_special_event != &"":
		RunManager.event_story = {"resume": RunManager.pending_special_event, "parts": _parts.duplicate(true)}


## Clears the stage's buttons and keeps the one taken as a line in the flow, the story above it
## stepping back.
func _take_choice(choice: EventData.EventChoice) -> Control:
	# Hidden, not pulled out: the button that was pressed is still inside its own signal.
	for btn in choice_container.get_children():
		btn.visible = false
		btn.queue_free()
	choice_container.visible = false
	_dim_story()
	return _tell_part({"kind": "choice", "text": choice.text})


## Opens the stage this choice calls for, if any. Fire and forget: the stage shields the scene from
## input and frees itself.
func _open_set_piece(choice: EventData.EventChoice) -> void:
	if choice.wakes_relic != &"":
		AltarPiece.play(self, String(choice.wakes_relic))
		return
	match choice.set_piece:
		&"excalibur_take":
			TitleEarnedPopup.hold()
			ExcaliburPiece.play_take(self, choice, set_piece_camera_holds)
		&"excalibur_leave":
			TitleEarnedPopup.hold()
			ExcaliburPiece.play_leave(self, event.event_name, choice)


func _exit_tree() -> void:
	TitleEarnedPopup.release()


## Player-facing label for a queued next-combat boon (RunManager.pending_combat_boon). Mirror
## of the effect catalogue in CombatEngine._apply_pending_combat_boon: keep the ids in sync.
func _combat_boon_label(boon: StringName) -> String:
	match boon:
		&"wandering_vigor":
			return "Next combat: +2 Strength"
		_:
			return "Next combat: a boon"


## Hands the player a consumable, or raises the swap prompt when both slots are full. Returns
## whether the new item ended up in the pack. A coroutine: with a full pack it waits for the
## player's decision, so the caller can show an honest result afterward.
func _grant_consumable(id: StringName) -> bool:
	var item := ConsumablePool.get_consumable(id)
	if item == null:
		push_warning("Unknown consumable id on an event choice: %s" % id)
		return false
	if RunManager.add_consumable(item):
		return true
	var swap := ConsumableSwap.open(self, item)
	var taken: bool = await swap.resolved
	return taken


## Launches a scripted event fight. The Sword-in-the-Stone guardian is the Beast at the
## Stone (a champion who went to face Caedmon and came back hollowed).
## Combat victory routes back to the "beast unmade" beat via pending_event_combat +
## pending_special_event; the player gets no normal reward: Excalibur IS the reward.
func _start_event_combat(key: StringName) -> void:
	match key:
		&"sword_guardian":
			RunManager.pending_enemies.clear()
			for guardian in EnemyPool.get_sword_guardian():
				RunManager.pending_enemies.append(guardian)
			RunManager.pending_gold_reward = 0
			RunManager.pending_relic_reward = false
			RunManager.pending_relic_is_boss = false
			RunManager.pending_event_combat = true
			RunManager.pending_special_event = &"sword_guardian_won"
			SceneTransition.change_scene("res://scenes/combat/combat_scene.tscn")
		&"raider_band":
			RunManager.pending_enemies.clear()
			for enemy in EnemyPool.get_raider_band():
				RunManager.pending_enemies.append(enemy)
			RunManager.pending_gold_reward = 0
			RunManager.pending_relic_reward = false
			RunManager.pending_relic_is_boss = false
			RunManager.pending_event_combat = true
			RunManager.pending_special_event = &"raider_victory"
			SceneTransition.change_scene("res://scenes/combat/combat_scene.tscn")
		&"raider_band_poisoned":
			# The chalice was left where the band would find it: every raider opens the fight
			# with the chalice's Poison (its value, read from the consumable's own data so the
			# number lives in one place).
			var chalice := ConsumablePool.get_consumable(&"poisoned_chalice")
			RunManager.pending_enemies.clear()
			for enemy in EnemyPool.get_raider_band_poisoned(chalice.value if chalice else 4):
				RunManager.pending_enemies.append(enemy)
			RunManager.pending_gold_reward = 0
			RunManager.pending_relic_reward = false
			RunManager.pending_relic_is_boss = false
			RunManager.pending_event_combat = true
			RunManager.pending_special_event = &"raider_victory"
			SceneTransition.change_scene("res://scenes/combat/combat_scene.tscn")
		&"chapel_beast":
			RunManager.pending_enemies.clear()
			RunManager.pending_enemies.append(EnemyPool.the_shattered_choir())
			RunManager.pending_gold_reward = 0
			RunManager.pending_relic_reward = false
			RunManager.pending_relic_is_boss = false
			RunManager.pending_event_combat = true
			RunManager.pending_special_event = &"reliquary_won"
			SceneTransition.change_scene("res://scenes/combat/combat_scene.tscn")
		&"haugbui_force":
			_start_haugbui_fight(false)
		&"haugbui_gift":
			_start_haugbui_fight(true)
		&"barrow_warden":
			RunManager.pending_enemies.clear()
			for enemy in EnemyPool.get_barrow_warden():
				RunManager.pending_enemies.append(enemy)
			RunManager.pending_gold_reward = 0
			RunManager.pending_relic_reward = false
			RunManager.pending_relic_is_boss = false
			RunManager.pending_event_combat = true
			RunManager.pending_special_event = &"campfire_victory"
			SceneTransition.change_scene("res://scenes/combat/combat_scene.tscn")
		_:
			push_warning("Unknown event combat key: %s" % key)
			_show_done()


## The guardian at the mound: the full fight by force, a short and weakened one by gift.
func _start_haugbui_fight(by_gift: bool) -> void:
	RunManager.pending_enemies.clear()
	for enemy in EnemyPool.get_haugbui(by_gift):
		RunManager.pending_enemies.append(enemy)
	RunManager.pending_gold_reward = 0
	RunManager.pending_relic_reward = false
	RunManager.pending_relic_is_boss = false
	RunManager.pending_event_combat = true
	RunManager.pending_special_event = &"ygg_mound_given" if by_gift else &"ygg_mound_broken"
	SceneTransition.change_scene("res://scenes/combat/combat_scene.tscn")


# ============================================================
# APPLY EFFECTS
# ============================================================

func _apply_effects(choice: EventData.EventChoice) -> void:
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

	if choice.gold_change != 0:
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


func _show_effect_summary(choice: EventData.EventChoice) -> void:
	var parts: PackedStringArray = []
	if choice.hp_change > 0:
		parts.append("+%d HP" % choice.hp_change)
	elif choice.hp_change < 0:
		parts.append("%d HP" % choice.hp_change)
	if choice.max_hp_change > 0:
		parts.append("+%d Max HP" % choice.max_hp_change)
	elif choice.max_hp_change < 0:
		parts.append("%d Max HP" % choice.max_hp_change)
	if choice.gold_change > 0:
		parts.append("+%d Gold" % choice.gold_change)
	elif choice.gold_change < 0:
		parts.append("%d Gold" % choice.gold_change)
	if choice.passion_change > 0:
		parts.append("+%d Passion" % choice.passion_change)
	elif choice.passion_change < 0:
		parts.append("%d Passion" % choice.passion_change)
	if choice.standing_change > 0:
		parts.append("People's Favor +%d" % choice.standing_change)
	elif choice.standing_change < 0:
		parts.append("Court's Favor +%d" % -choice.standing_change)
	if choice.awarded_title_id != &"":
		var title_data := TitlePool.get_title(choice.awarded_title_id)
		if title_data:
			parts.append("Earned title: %s" % title_data.original_name)

	if choice.granted_relic_id != &"":
		var rel = RelicPool.get_relic_by_name(String(choice.granted_relic_id))
		if rel:
			parts.append("Acquired: %s" % rel.relic_name)

	if choice.granted_card_id != &"":
		var mem = CardPool.get_memory_card(choice.granted_card_id)
		if mem:
			parts.append("Remembered: %s" % mem.card_name)

	if choice.grants_combat_boon != &"":
		parts.append(_combat_boon_label(choice.grants_combat_boon))

	if choice.grants_consumable != &"":
		var offered := ConsumablePool.get_consumable(choice.grants_consumable)
		if offered:
			parts.append(("Acquired: %s" if _consumable_taken else "Left behind: %s") % offered.display_name)

	if choice.grants_pet != &"":
		var companion := PetPool.get_pet(choice.grants_pet)
		if companion:
			parts.append("%s joins you" % companion.display_name)

	if choice.wakes_relic != &"":
		var dormant := RelicPool.get_relic_by_name(String(choice.wakes_relic))
		if dormant and dormant.is_dormant():
			parts.append("Woken: %s" % dormant.wakes_into)

	if choice.skips_next_node:
		parts.append("Skip your next node")

	if choice.grants_curse != &"":
		var curse = CardPool.get_curse_card(choice.grants_curse)
		if curse:
			parts.append("Cursed: %s" % curse.card_name)

	if parts.size() > 0:
		_tell_part({"kind": "summary", "text": ", ".join(parts)})


# ============================================================
# CARD REWARD (pick 1 of 3)
# ============================================================

func _show_card_reward(school: StringName = &"") -> void:
	follow_up_container.visible = true
	for child in follow_up_container.get_children():
		child.queue_free()

	var header = Label.new()
	header.text = "Choose a card to add:"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 20)
	header.add_theme_color_override("font_color", Color(0.9, 0.8, 0.4))
	follow_up_container.add_child(header)

	# A tome choice biases the cards toward one school; otherwise a normal mixed reward.
	# The Gracious adds one more option to whichever offer this is.
	var pick_count := 3 + RunManager.get_card_reward_bonus()
	var cards: Array[CardData]
	if school == &"primary":
		cards = CardPool.get_school_reward_choices(
			RngManager.loot_rng, CardData.PersonalityType.PRIMARY, pick_count)
	elif school == &"secondary":
		cards = CardPool.get_school_reward_choices(
			RngManager.loot_rng, CardData.PersonalityType.SECONDARY, pick_count)
	else:
		cards = CardPool.get_reward_choices(RngManager.loot_rng, pick_count)

	# The 3 reward cards always fit, so center them across the full width. (A
	# ScrollContainer here pinned the row to the left, since it sizes its child to
	# content rather than stretching it, a CenterContainer that fills the width
	# centers the row to match the header above.)
	var center = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	follow_up_container.add_child(center)

	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	center.add_child(row)

	for card in cards:
		var panel = _create_card_panel(card)
		row.add_child(panel)

	var skip_btn = Button.new()
	skip_btn.text = "Skip"
	skip_btn.custom_minimum_size = Vector2(140, 40)
	skip_btn.add_theme_font_size_override("font_size", 16)
	skip_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	skip_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	skip_btn.pressed.connect(_on_skip_reward)
	follow_up_container.add_child(skip_btn)


func _create_card_panel(card: CardData) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(180, 180)

	var style = StyleBoxFlat.new()
	style.set_corner_radius_all(8)
	style.set_border_width_all(2)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 10
	style.content_margin_bottom = 10

	match card.card_type:
		CardData.CardType.ATTACK:
			style.bg_color = Color(0.3, 0.12, 0.1)
			style.border_color = Color(0.9, 0.25, 0.2)
		CardData.CardType.SKILL:
			style.bg_color = Color(0.1, 0.14, 0.3)
			style.border_color = Color(0.25, 0.45, 0.9)
		CardData.CardType.POWER:
			style.bg_color = Color(0.28, 0.24, 0.08)
			style.border_color = Color(0.9, 0.75, 0.15)

	panel.add_theme_stylebox_override("panel", style)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)

	var cost_lbl = Label.new()
	cost_lbl.text = card.cost_label()
	cost_lbl.add_theme_font_size_override("font_size", 22)
	cost_lbl.add_theme_color_override("font_color", Color(0.95, 0.9, 0.3))
	vbox.add_child(cost_lbl)

	var name_lbl = Label.new()
	name_lbl.text = card.card_name
	name_lbl.add_theme_font_size_override("font_size", 16)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(name_lbl)

	var desc_lbl = Label.new()
	desc_lbl.text = card.get_generated_description()
	desc_lbl.add_theme_font_size_override("font_size", 12)
	desc_lbl.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(desc_lbl)

	_ignore_mouse_recursive(vbox)

	panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			RunManager.add_card_to_deck(card)
			follow_up_container.visible = false
			info_label.text += "  (Added %s)" % card.card_name
			_show_done()
	)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	return panel


func _on_skip_reward() -> void:
	follow_up_container.visible = false
	_show_done()


# ============================================================
# CARD REMOVAL (pick 1 from deck)
# ============================================================

func _show_card_removal() -> void:
	if RunManager.current_deck.size() == 0:
		_show_done()
		return

	follow_up_container.visible = true
	for child in follow_up_container.get_children():
		child.queue_free()

	var header = Label.new()
	header.text = "Choose a card to remove:"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 20)
	header.add_theme_color_override("font_color", Color(0.9, 0.4, 0.4))
	follow_up_container.add_child(header)

	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size.y = 200
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	follow_up_container.add_child(scroll)

	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	scroll.add_child(row)

	for i in RunManager.current_deck.size():
		var card = RunManager.current_deck[i]
		var panel = _create_removal_panel(card, i)
		row.add_child(panel)

	var skip_btn = Button.new()
	skip_btn.text = "Skip"
	skip_btn.custom_minimum_size = Vector2(140, 40)
	skip_btn.add_theme_font_size_override("font_size", 16)
	skip_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	skip_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	skip_btn.pressed.connect(_on_skip_removal)
	follow_up_container.add_child(skip_btn)


func _create_removal_panel(card: CardData, index: int) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(160, 140)

	var style = StyleBoxFlat.new()
	style.set_corner_radius_all(8)
	style.set_border_width_all(2)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 10
	style.content_margin_bottom = 10

	match card.card_type:
		CardData.CardType.ATTACK:
			style.bg_color = Color(0.3, 0.12, 0.1)
			style.border_color = Color(0.9, 0.25, 0.2)
		CardData.CardType.SKILL:
			style.bg_color = Color(0.1, 0.14, 0.3)
			style.border_color = Color(0.25, 0.45, 0.9)
		CardData.CardType.POWER:
			style.bg_color = Color(0.28, 0.24, 0.08)
			style.border_color = Color(0.9, 0.75, 0.15)

	panel.add_theme_stylebox_override("panel", style)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	panel.add_child(vbox)

	var cost_lbl = Label.new()
	cost_lbl.text = card.cost_label()
	cost_lbl.add_theme_font_size_override("font_size", 20)
	cost_lbl.add_theme_color_override("font_color", Color(0.95, 0.9, 0.3))
	vbox.add_child(cost_lbl)

	var name_lbl = Label.new()
	name_lbl.text = card.card_name
	name_lbl.add_theme_font_size_override("font_size", 15)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(name_lbl)

	var desc_lbl = Label.new()
	desc_lbl.text = card.get_generated_description()
	desc_lbl.add_theme_font_size_override("font_size", 11)
	desc_lbl.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(desc_lbl)

	_ignore_mouse_recursive(vbox)

	panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			var removed_name = card.card_name
			RunManager.remove_card_from_deck(index)
			follow_up_container.visible = false
			info_label.text += "  (Removed %s)" % removed_name
			_show_done()
	)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	return panel


func _on_skip_removal() -> void:
	follow_up_container.visible = false
	_show_done()


# ============================================================
# DONE
# ============================================================

func _show_done() -> void:
	var leave_btn = Button.new()
	leave_btn.text = "Continue"
	leave_btn.custom_minimum_size = Vector2(200, 55)
	leave_btn.add_theme_font_size_override("font_size", 20)
	leave_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	leave_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	leave_btn.pressed.connect(_on_leave)
	_story.add_child(leave_btn)


## The next authored beat of a multi-stage event goes on the same page, under a rule, with its own
## choices at the foot. Nothing that came before is taken off.
func _show_next_beat(next_id: StringName) -> void:
	event = _build_special_event(next_id)
	_title_label.text = event.event_name
	_tell_part({"kind": "rule"})
	desc_label = _tell_part({"kind": "text", "text": event.description})
	_show_choices()


func _show_game_over() -> void:
	# The run is over the moment the keeper falls, so its save goes now, not on the button.
	RunManager.close_run()
	follow_up_container.visible = false
	info_label.text = "HP: 0 / %d" % RunManager.max_hp
	info_label.add_theme_color_override("font_color", Color(0.9, 0.2, 0.2))

	var death_label = Label.new()
	death_label.text = "You have perished."
	death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_label.add_theme_font_size_override("font_size", 28)
	death_label.add_theme_color_override("font_color", Color(0.9, 0.2, 0.2))
	_story.add_child(death_label)

	var game_over_btn = Button.new()
	game_over_btn.text = "Game Over"
	game_over_btn.custom_minimum_size = Vector2(200, 55)
	game_over_btn.add_theme_font_size_override("font_size", 20)
	game_over_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	game_over_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	game_over_btn.pressed.connect(_on_game_over)
	_story.add_child(game_over_btn)


func _on_game_over() -> void:
	RunManager.end_run(false)
	SceneTransition.change_scene("res://scenes/game_over/game_over_scene.tscn")


func _on_leave() -> void:
	AudioManager.play_sfx("button_click")
	SceneTransition.change_scene("res://scenes/map/map_scene.tscn")


func _ignore_mouse_recursive(control: Control) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in control.get_children():
		if child is Control:
			_ignore_mouse_recursive(child)
