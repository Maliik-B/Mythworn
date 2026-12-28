class_name SpecialEvents
## The hand-authored events, built by id: the story's own beats (the sword in the stone and the
## beast it leaves, the raiders' ford, the campfire's cache, the Reliquary's three stages, the
## huntsman, the Room That Isn't) and Yggdrasil's hall, door and mound. An event node on the map
## names one by id (RunManager.pending_special_event, or a scripted beat for a visit's ordinal);
## the event screen asks for it here and draws what it finds. Nothing in this file touches a
## screen. A few builders read the run (the relics carried, the companion held, max HP) so an
## option can name what it costs, and two mark a quest done as they are built.


## Build a hand-authored event by id. New ids should be added here, not to EventPool
## (the pool is for randomly-drawn narrative events; signature quests have unique
## map placement and shouldn't be in the random rotation).
static func build(id: StringName) -> EventData:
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

static func _build_ygg_arrival_event() -> EventData:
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


static func _build_ygg_door_event() -> EventData:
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


static func _build_ygg_mound_event() -> EventData:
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
static func _build_ygg_mound_after(title: String, description: String) -> EventData:
	var e = EventData.new()
	e.event_name = title
	e.description = description
	var take = EventData.EventChoice.new()
	take.text = "Take the ring."
	take.result_text = "The debt is paid, and you leave by the door."
	take.granted_relic_id = &"The Oath-Ring"
	e.choices.append(take)
	return e


static func _build_sword_in_stone_event() -> EventData:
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
static func _build_sword_guardian_won_event() -> EventData:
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
static func _build_raider_plea_event() -> EventData:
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
static func _build_raider_ambush_event() -> EventData:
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
static func _build_raider_victory_event() -> EventData:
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
static func _build_campfire_ambush_event() -> EventData:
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
static func _build_campfire_victory_event() -> EventData:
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


## The Room That Isn't: introduces Cass (Anomalies). Scheduled as the player's 2nd event
## (RunManager.scripted_event_schedule, set in start_run). A space that's wrong in a way that
## ISN'T the usual rot: a corridor longer inside than out, a window on a sky that isn't
## Camelot's. Stepping through is Proposal A: a deterministic trade, seen going in: a glimpse
## of a lost home (the memory card "The House That Was") for a cut of HP that the seeing takes.
## Cass names Anomalies and Fable without explaining what an anomaly is, and the lost home is
## only glimpsed. Her voice: flat, unimpressed, already tired of you being here.
static func _build_room_that_isnt_event() -> EventData:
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
static func _build_reliquary_struck_event() -> EventData:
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
static func _build_reliquary_won_event() -> EventData:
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
static func _build_master_of_game_event() -> EventData:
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
