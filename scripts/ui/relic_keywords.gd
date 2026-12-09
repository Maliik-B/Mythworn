class_name RelicKeywords
extends RefCounted
## The game's keywords a relic's description names, each with what it means, so a relic's hover can
## say what "Poise" is the way a status chip does. A status keyword is the status's own name and
## description (the registry owns the words); Block is the one other term a relic leans on.
##
## `mark(control, relic)` puts the note on a relic's panel through HoverNote, wherever a relic is
## shown. A relic that names no keyword is left unmarked, since its panel already says everything.

## Every keyword a relic can name, as {name, text}, in the order a note lists them: the statuses in
## the registry's order, then Block. The glossary owns the words.
static func vocabulary() -> Array:
	return _plain(Glossary.relic_terms())


## The keywords `text` names, once each, as {name, text}. A whole-word match, so "Weakness" is not
## "Weak".
static func in_text(text: String) -> Array:
	return _plain(Glossary.in_text(text, Glossary.relic_terms()))


## The glossary terms as the {name, text} a note reads, without the tag and the fade line a chip uses.
static func _plain(entries: Array) -> Array:
	var out: Array = []
	for entry in entries:
		out.append({"name": entry["name"], "text": entry["text"]})
	return out


## The keywords in a relic's description.
static func for_relic(relic: RelicData) -> Array:
	return in_text(relic.description)


## The note's body for a relic: one line for each keyword, "Name: what it does". "" with none.
static func body_for(relic: RelicData) -> String:
	var lines: PackedStringArray = []
	for entry in for_relic(relic):
		lines.append("%s: %s" % [entry["name"], entry["text"]])
	return "\n".join(lines)


## Marks `control` so hovering it shows the relic's keywords. A host needs a HoverNote that is not
## blocked over the control.
static func mark(control: Control, relic: RelicData) -> void:
	var body := body_for(relic)
	if body == "":
		return
	HoverNote.mark(control, relic.relic_name, body, "Keywords", "", false, true)
