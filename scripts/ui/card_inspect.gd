class_name CardInspect
extends RefCounted
## The enlarged card a right-click opens: the face, bigger, and beside it what the face no longer
## carries: its rarity above it and its flavor line under it, and to its right a box for each term the
## card uses and a small face for each card it gives. Every word comes from the card's own data: the flavor is
## CardData.flavor_text, a term is the glossary's (Glossary.card_terms), a given card is the one its
## AddCardEffect names. Nothing here is written for the view.
##
## It is a dim over the whole fight with the card and its notes on it. Any click on the dim closes
## it, which is how a second right-click and a click elsewhere both work; Escape is the scene's, so
## it can run before anything else sees the key.

const SCALE := 1.6
const GAP := 28.0
const NOTES_W := 330.0
const NOTES_PAD := 16.0
const NAME_SIZE := 24
const BODY_SIZE := 20
const FLAVOR_SIZE := 19
## The term boxes stand in columns to the right of the notes: this wide, this tall at most, this far
## apart.
const TERM_W := 290.0
const TERM_PAD := 12.0
const TERM_COLUMN_H := 640.0
const TERM_GAP := 10.0


## `face` is CardFace.build's panel for `card`, made by the caller with its CardSigil coin. The
## overlay owns it from here. `source` is the keeper's stats, for the term that explains a bracket.
static func build(card: CardData, face: PanelContainer, on_close: Callable,
		source: CombatantStats = null) -> Control:
	var overlay := Control.new()
	overlay.name = "CardInspect"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 90
	overlay.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			on_close.call()
			overlay.accept_event())

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.03, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dim)

	var card_size: Vector2 = CardFace.SIZE * SCALE
	var group := HBoxContainer.new()
	group.add_theme_constant_override("separation", int(GAP))
	group.alignment = BoxContainer.ALIGNMENT_CENTER
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(group)

	# The card, with its rarity above it and its flavor line under it, in a column of its own.
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.add_child(column)
	var rarity := _label(_rarity_line(card), CardFace.TITLE_FONT_PATH, NAME_SIZE,
		StageSkin.c(CardFace.RARITY_COLORS[card.rarity]), card_size.x - TERM_PAD * 2.0)
	rarity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_plate(card, rarity, "Rarity"))

	# The face is drawn at its own size and scaled, in a holder that has the room it will fill.
	var holder := Control.new()
	holder.custom_minimum_size = card_size
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.pivot_offset = Vector2.ZERO
	face.scale = Vector2(SCALE, SCALE)
	face.position = Vector2.ZERO
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(face)
	column.add_child(holder)
	if card.flavor_text != "":
		var flavor := _label(card.flavor_text, CardFace.RULES_FONT_PATH, FLAVOR_SIZE, StageSkin.c("card_dim"), card_size.x - TERM_PAD * 2.0)
		flavor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(_plate(card, flavor, "Flavor"))

	# Each term the card uses, and each card it gives, as a box of its own right of the notes. Their
	# heights are known once the labels have wrapped, so they are laid in columns two frames after the
	# overlay is up.
	var area := Control.new()
	area.name = "InspectTerms"
	area.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for entry in Glossary.card_terms(card, source):
		area.add_child(term_box(card, entry))
	for given in Glossary.card_links(card):
		area.add_child(HoverNote.card_face_box(given))
	if area.get_child_count() > 0:
		group.add_child(area)
		overlay.tree_entered.connect(func() -> void:
			var tree := overlay.get_tree()
			await tree.process_frame
			await tree.process_frame
			if is_instance_valid(area):
				_lay_terms(area, card_size.y))
	return overlay


## Lays the term boxes of `area` in columns, each no taller than TERM_COLUMN_H, and sizes the area to
## hold them, never shorter than `least_h`.
static func _lay_terms(area: Control, least_h: float) -> void:
	var x := 0.0
	var y := 0.0
	var tallest := 0.0
	for box in area.get_children():
		box.size = box.get_combined_minimum_size()
		if y > 0.0 and y + box.size.y > TERM_COLUMN_H:
			x += TERM_W + TERM_GAP
			y = 0.0
		box.position = Vector2(x, y)
		y += box.size.y + TERM_GAP
		tallest = maxf(tallest, y - TERM_GAP)
	area.custom_minimum_size = Vector2(x + TERM_W, maxf(least_h, tallest))


## One term as a box in the card notes' own style, the term's name over its words.
static func term_box(card: CardData, entry: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_meta("title", entry["name"])
	panel.add_theme_stylebox_override("panel", _style(card, TERM_PAD))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)
	column.add_child(_label(entry["name"], CardFace.TITLE_FONT_PATH, BODY_SIZE, StageSkin.c("card_ink"), TERM_W - TERM_PAD * 2.0))
	column.add_child(_label(entry["text"], CardFace.RULES_FONT_PATH, BODY_SIZE - 2, StageSkin.c("card_ink"), TERM_W - TERM_PAD * 2.0))
	return panel


## `label` on a plate in the card notes' own style, so it reads against the dim as the term boxes do.
static func _plate(card: CardData, label: Label, plate_name: String) -> PanelContainer:
	var plate := PanelContainer.new()
	plate.name = plate_name
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", _style(card, TERM_PAD))
	plate.add_child(label)
	return plate


static func _style(card: CardData, pad: float) -> StyleBoxFlat:
	var key: String = CardFace._colour_key(card)
	var style := StyleBoxFlat.new()
	style.bg_color = StageSkin.c("card_bg_" + key)
	style.border_color = StageSkin.c("card_edge_" + key)
	style.set_border_width_all(2)
	style.set_corner_radius_all(0 if StageSkin.is_page() else 10)
	style.set_content_margin_all(pad)
	return style


## The side panel the map's deck viewer hangs beside a card: the rarity always, then the flavor line
## and each keyword the card has (a Trick, Exhaust and the statuses it applies), as it always showed.
## The enlarged card draws its terms in boxes of its own instead (see build).
static func notes(card: CardData) -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = NOTES_W
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := _style(card, NOTES_PAD)
	panel.add_theme_stylebox_override("panel", style)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)

	var rarity := _rarity_line(card)
	column.add_child(_label(rarity, CardFace.TITLE_FONT_PATH, NAME_SIZE, StageSkin.c(CardFace.RARITY_COLORS[card.rarity])))

	if card.flavor_text != "":
		column.add_child(_rule(style))
		column.add_child(_label(card.flavor_text, CardFace.RULES_FONT_PATH, FLAVOR_SIZE, StageSkin.c("card_dim")))

	var keywords := _keywords(card)
	for entry in keywords:
		column.add_child(_rule(style))
		column.add_child(_label(entry["name"], CardFace.TITLE_FONT_PATH, BODY_SIZE, StageSkin.c("card_ink")))
		column.add_child(_label(entry["text"], CardFace.RULES_FONT_PATH, BODY_SIZE - 2, StageSkin.c("card_ink")))
	return panel


## The card's rarity as the game words it. A memory card is its own kind and has no rarity to show.
static func _rarity_line(card: CardData) -> String:
	if card.is_memory:
		return "Memory"
	return CardFace.RARITY_NAMES[card.rarity]


## Each keyword the card uses, once, as {name, text}: the glossary's words for it.
static func _keywords(card: CardData) -> Array:
	return Glossary.for_card(card)


static func _label(text: String, font_path: String, font_size: int, colour: Color,
		width := NOTES_W - NOTES_PAD * 2.0) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", load(font_path))
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	return label


static func _rule(style: StyleBoxFlat) -> ColorRect:
	var rule := ColorRect.new()
	rule.color = style.border_color.darkened(0.2)
	rule.custom_minimum_size = Vector2(0, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule
