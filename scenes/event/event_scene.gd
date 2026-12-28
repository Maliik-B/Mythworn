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
		event = SpecialEvents.build(special)
		RunManager.pending_special_event = &""
		# A record site is an event the pool draws too: once shown here, it is not drawn again.
		if special in MapGenerator.RECORD_SITE_IDS:
			RunManager.note_event_seen(event)
	else:
		# Ordinary event node. A scripted beat may be pinned to this visit's ordinal (e.g.
		# Cass's intro as the guaranteed 2nd event); otherwise draw from the random pool.
		var scripted := RunManager.next_ordinary_event_script()
		if scripted != &"":
			event = SpecialEvents.build(scripted)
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
	event = SpecialEvents.build(next_id)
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
